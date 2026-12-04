extends Node3D
## What every squad chapter shares (Chapter 2 onwards): areas side by side in one world, of
## which only the one you're looking at runs; teams you switch between with the tabs; radio
## chatter; hold-to-use jobs that only one toy can do; guards who give you a few seconds after
## spotting you before they raise the alarm; building blocks for scenery; and test helpers.
## A chapter extends this, sets origin / floor_names / cur_floor in _init, builds its areas
## and fills teams, then overrides the hooks at the bottom.

const EnemyScript := preload("res://scripts/enemy.gd")
const GRACE := 3.0  # seconds a guard who spotted you takes to warn everyone
const REACH := 1.8

var main
var origin := {}  # area -> Vector3 where it is built (far apart, side by side)
var floor_names := {}  # area -> the name shown when you arrive there
var floors := {}  # area -> Node3D holding that area's scenery, toys and soldiers
var cur_floor := ""
var stage := "arrive"  # team tabs show while this is "infiltrate"
var teams: Array = []  # {def, toys, floor, idx}
var team_i := -1
var everyone: Array = []
var jobs := {}
var spots: Array = []
var prompt = null
var prompt_text := ""
var prompt_usable := false
var hold := 0.0
var loud := {}
var warnings: Array = []
var stairs := {}  # area -> where reinforcements come from
var area_lights := {}
var radio_q: Array = []
var radio_t := 0.0
var fade: ColorRect
var env: Environment
var marked := false
var brawl := false  # big fights: squadmates spread out and each take their own opponent


# ---------- hooks a chapter overrides ----------

func _show_floor(f: String) -> void:
	cur_floor = f


## A hiding place guards can't see into.
func in_lobby(_t) -> bool:
	return false


func team_status(_i: int) -> String:
	return ""


func _locked_reason(_id: String) -> String:
	return "Not yet"


## Dress a soldier in this chapter's colours.
func _dress(_e) -> void:
	pass


## Make the areas and the fade cover. Call from build() after making origin's areas.
func _make_areas() -> void:
	for f in origin:
		var n := Node3D.new()
		n.name = f
		add_child(n)
		floors[f] = n
		loud[f] = false
		area_lights[f] = []


func _make_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)


# ---------- shared ----------

func warm_up(cam: Camera3D) -> void:
	var home := cur_floor
	var wc := Camera3D.new()
	wc.far = 200.0
	add_child(wc)
	wc.make_current()
	for f in origin:
		_show_floor(f)
		floors[f].process_mode = Node.PROCESS_MODE_DISABLED
		for yaw in [0.0, PI * 0.5, PI, PI * 1.5]:
			# one frame per view is enough to get its materials ready
			wc.global_transform = Transform3D(Basis(Vector3.UP, yaw), origin[f] + Vector3(0, 2.5, 6))
			await get_tree().process_frame
		main.load_step(floor_names[f].capitalize())
	if cam:
		cam.make_current()
	wc.queue_free()
	_show_floor(home)

func _toy(id: String):
	for t in everyone:
		if t.kit_id == id:
			return t
	return null

## Who the guards in an area can see: only the toy you're playing, unless it's hiding.
func watch_targets(f: String) -> Array:
	if f != cur_floor or main.player == null or in_lobby(main.player):
		return []
	return [main.player]

func switch_team(i: int) -> void:
	if stage != "infiltrate" or i < 0 or i >= teams.size():
		return
	if team_i >= 0:
		teams[team_i]["idx"] = maxi(main.toys.find(main.player), 0)
	team_i = i
	var tm: Dictionary = teams[i]
	_show_floor(tm["floor"])
	main.toys = tm["toys"]
	for t in main.toys:
		if t.is_down():
			t.revive(0.5)
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(tm["idx"])
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	main.hud.show_banner(tm["def"]["name"], floor_names[tm["floor"]], 1.8)
	SFX.play("ui_select")
	_objective(team_status(i))

func next_team() -> void:
	switch_team((team_i + 1) % teams.size())

func _objective(text: String) -> void:
	if main.hud:
		main.hud.objective = text

func _refresh_objective() -> void:
	if team_i >= 0:
		_objective(team_status(team_i))

func radio(who: String, text: String, secs := 3.5, urgent := false) -> void:
	if urgent:
		radio_q.clear()
		radio_t = 0.0
	radio_q.append([who, text, secs])

func _radio_tick(delta: float) -> void:
	radio_t -= delta
	if radio_t <= 0.0 and not radio_q.is_empty():
		var r: Array = radio_q.pop_front()
		radio_t = r[2]
		main.hud.radio(r[0], r[1], r[2])

func _spot(id: String, f: String, local: Vector3, verb: String, text: String, who: String, secs: float, ready: Callable, done: Callable, col := Color(1.0, 0.85, 0.35)) -> void:
	var pos: Vector3 = origin[f] + local
	var l := Label3D.new()
	l.text = "◆ " + verb
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 52
	l.outline_size = 12
	l.outline_modulate = Color(0.03, 0.03, 0.08)
	l.modulate = col
	l.pixel_size = 0.005
	floors[f].add_child(l)
	l.global_position = pos + Vector3(0, 1.6, 0)
	spots.append({"id": id, "floor": f, "pos": pos, "text": text, "verb": verb, "who": who, "hold": secs, "ready": ready, "done": done, "label": l, "finished": false, "col": col})

func _prompt_tick(delta: float) -> void:
	var p = main.player
	prompt = null
	prompt_text = ""
	prompt_usable = false
	for s in spots:
		if s["finished"] or s["floor"] != cur_floor:
			continue
		var ready: bool = s["ready"].call()
		var l: Label3D = s["label"]
		l.visible = ready or s["who"] != ""
		l.modulate = s["col"] if ready else Color(0.6, 0.6, 0.7, 0.6)
		l.text = ("◆ " + s["verb"]) if ready else ("◇ " + s["verb"] + " (LOCKED)")
		var d: float = (p.global_position - s["pos"]).length()
		if d > REACH or prompt != null:
			continue
		prompt = s
		if s["who"] != "" and p.kit_id != s["who"]:
			prompt_text = "Only %s can do this" % s["who"].to_upper()
		elif not ready:
			prompt_text = _locked_reason(s["id"])
		else:
			prompt_text = s["text"]
			prompt_usable = p.finisher_target == null
	var held: bool = main.hud.use_held or Input.is_action_pressed("finisher")
	if prompt_usable and held and not p.is_down():
		hold += delta
		p.velocity.x = 0.0
		p.velocity.z = 0.0
		if hold >= prompt["hold"]:
			hold = 0.0
			prompt["finished"] = true
			(prompt["label"] as Label3D).visible = false
			SFX.play("ui_order")
			prompt["done"].call()
	else:
		hold = 0.0

func hold_ratio() -> float:
	if prompt == null or not prompt_usable:
		return 0.0
	return clampf(hold / float(prompt["hold"]), 0.0, 1.0)

func on_spotted(e) -> void:
	if loud[e.floor_id]:
		return
	warnings.append({"enemy": e, "t": GRACE})
	main.hud.show_banner("SPOTTED!", "Take him down before he rings for help", 2.0)

func scientist_alarm(e) -> void:
	_area_alarm(e.floor_id)

func _warnings_tick(delta: float) -> void:
	for w in warnings.duplicate():
		var e = w["enemy"]
		if not is_instance_valid(e) or not e.is_alive():
			warnings.erase(w)
			main.hud.show_banner("PHEW", "Nobody else noticed", 1.4)
			continue
		w["t"] -= delta
		if w["t"] <= 0.0:
			warnings.erase(w)
			_area_alarm(e.floor_id)

func _area_alarm(f: String) -> void:
	if loud[f]:
		return
	loud[f] = true
	for e in _area_enemies(f):
		e.alert()
	for l in area_lights[f]:
		(l as OmniLight3D).light_color = Color(1.0, 0.55, 0.45)
	SFX.play("alarm", -4.0)
	main.hud.show_banner("THEY KNOW YOU'RE HERE", "Fight them off. More are coming out of the tents.", 3.0)
	_trainee(f, 0)
	_trainee(f, 0)

func _loud_tick() -> void:
	for f in loud:
		if not loud[f]:
			continue
		if _area_enemies(f).is_empty():
			loud[f] = false
			for l in area_lights[f]:
				(l as OmniLight3D).light_color = Color(1.0, 0.75, 0.45)
			if f == cur_floor:
				main.hud.show_banner("QUIET AGAIN", "Back to sneaking", 1.8)

func _area_enemies(f: String) -> Array:
	var out: Array = []
	if not floors.has(f):
		return out
	for c in floors[f].get_children():
		if c.is_in_group("enemies") and c.is_alive():
			out.append(c)
	return out

func _guard(f: String, local: Vector3, rank: int, yaw: float, route := [], kind := "melee"):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors[f].add_child(e)
	_dress(e)
	e.global_position = origin[f] + local + Vector3(0, 0.1, 0)
	var pts: Array = []
	for r in route:
		pts.append(origin[f] + Vector3(r.x, 0, r.y))
	e.setup_stealth(self, f, pts, yaw)
	e.died.connect(_on_enemy_died)
	return e

func _trainee(f: String, rank: int) -> void:
	var e = EnemyScript.new()
	e.setup(rank, main, "melee")
	floors[f].add_child(e)
	_dress(e)
	e.floor_id = f
	e.mission = self
	e.global_position = stairs[f] + Vector3(randf_range(-1.2, 1.2), 0.1, randf_range(-1.2, 1.2))
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.88, 0.95), 14, 0.06)
	if marked:
		e.set_marked(true)

func _on_enemy_died(_e) -> void:
	main.kills += 1

func _mat(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	return Perf.mat(col, rough, metal)  # shared: never change what this returns

func _glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	return Perf.glow(col, energy)  # shared: never change what this returns

func _box(f: String, size: Vector3, local: Vector3, mat: Material, solid := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	if solid:
		var sb := StaticBody3D.new()
		floors[f].add_child(sb)
		sb.global_position = origin[f] + local
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		sb.add_child(col)
		sb.add_child(mi)
		return sb
	floors[f].add_child(mi)
	mi.global_position = origin[f] + local
	return mi

func _cyl(f: String, r_top: float, r_bot: float, h: float, local: Vector3, mat: Material, sides := 12, solid := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	if solid:
		var sb := StaticBody3D.new()
		floors[f].add_child(sb)
		sb.global_position = origin[f] + local
		var col := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(r_top, r_bot)
		sh.height = h
		col.shape = sh
		sb.add_child(col)
		sb.add_child(mi)
		return sb
	floors[f].add_child(mi)
	mi.global_position = origin[f] + local
	return mi

## A thin pole or rope from a to b (area-local points), for rigging, posts and spars.
func _rod(f: String, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := _cyl(f, r, r, (b - a).length(), (a + b) * 0.5, mat, 6, false) as MeshInstance3D
	var dir := (b - a).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.0001:
		mi.global_basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	return mi

func _light(f: String, local: Vector3, col: Color, energy := 2.0, rng := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	floors[f].add_child(l)
	l.global_position = origin[f] + local
	area_lights[f].append(l)
	return l

func _sign(f: String, text: String, local: Vector3, yaw: float, col: Color, size := 64) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.7)
	floors[f].add_child(l)
	l.global_position = origin[f] + local
	l.rotation.y = yaw

func _ground(f: String, size: Vector2, col: Color, center := Vector2.ZERO) -> void:
	_box(f, Vector3(size.x, 1, size.y), Vector3(center.x, -0.5, center.y), _mat(col, 0.95))

func _banner(f: String, local: Vector3, col: Color, yaw := 0.0) -> void:
	var mi := _box(f, Vector3(1.0, 2.2, 0.06), local, Plush.fabric(col), false)
	mi.rotation.y = yaw
	var trim := _box(f, Vector3(1.1, 0.14, 0.1), local + Vector3(0, 1.1, 0), _mat(Color(0.3, 0.2, 0.12)), false)
	trim.rotation.y = yaw

func _tent(f: String, local: Vector3, size: float, col: Color) -> void:
	# a four-sided felt tent with a pole on top
	var mi := _cyl(f, 0.0, size, size * 1.3, local + Vector3(0, size * 0.65, 0), Plush.fabric(col), 4)
	mi.rotation.y = PI * 0.25
	_cyl(f, 0.04, 0.04, 0.8, local + Vector3(0, size * 1.3 + 0.3, 0), _mat(Color(0.35, 0.25, 0.15)), 6, false)

func _torch(f: String, local: Vector3) -> void:
	_cyl(f, 0.06, 0.08, 1.8, local + Vector3(0, 0.9, 0), _mat(Color(0.3, 0.2, 0.12)), 6, false)
	_box(f, Vector3(0.22, 0.3, 0.22), local + Vector3(0, 1.95, 0), _glow(Color(1.0, 0.6, 0.2), 3.5), false)

func _fade(out: bool) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0 if out else 0.0, 0.45)
	await tw.finished

func _test_job(toy_id: String, spot_id: String) -> void:
	var t = _toy(toy_id)
	var idx: int = main.toys.find(t)
	if idx >= 0:
		main.switch_to(idx)
	await _test_use(spot_id)

func _test_use(id: String) -> void:
	for s in spots:
		if s["id"] == id:
			main.player.global_position = s["pos"] + Vector3(0.6, 0.1, 0.0)
			break
	await get_tree().create_timer(0.3).timeout
	main.hud.use_held = true
	var t := 0.0
	while t < 4.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var done := false
		for s in spots:
			if s["id"] == id and s["finished"]:
				done = true
		if done:
			break
	main.hud.use_held = false
	print("C2 used ", id, " after %.1fs prompt='%s'" % [t, prompt_text])

## A storybook cottage: stone plinth, timber-framed plaster walls, a pitched roof with an
## overhang and a chimney, a door, framed windows with flower boxes. Faces -Z before yaw.
## Every piece uses shared materials, so a whole town merges into a few draw calls.
func _house(f: String, at: Vector3, w: float, d: float, wall: Material, roof: Material, yaw := 0.0, storeys := 1) -> void:
	var h := 3.0 * storeys
	var holder := Node3D.new()
	floors[f].add_child(holder)
	holder.global_transform = Transform3D(Basis(Vector3.UP, yaw), origin[f] + at)
	var part := func(size: Vector3, pos: Vector3, mat: Material, mesh: Mesh = null) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		if mesh == null:
			var b := BoxMesh.new()
			b.size = size
			mesh = b
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		holder.add_child(mi)
		return mi
	var stone := Perf.surface("rock", Color(0.58, 0.55, 0.5), 0.95)
	var timber := _mat(Color(0.32, 0.22, 0.15), 0.85)
	var glass := _mat(Color(0.36, 0.44, 0.5), 0.15, 0.4)
	var frame := _mat(Color(0.92, 0.9, 0.84), 0.8)
	var shades := [Color(0.25, 0.42, 0.32), Color(0.24, 0.34, 0.52), Color(0.55, 0.22, 0.2), Color(0.42, 0.5, 0.36)]
	var shutter := _mat(shades[int(absf(at.x * 3.0 + at.z * 7.0)) % shades.size()], 0.8)
	part.call(Vector3(w + 0.3, 0.5, d + 0.3), Vector3(0, 0.25, 0), stone)
	part.call(Vector3(w, h, d), Vector3(0, 0.5 + h * 0.5, 0), wall)
	# timber frame: corner posts, a beam per floor, and cross braces on the front
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			part.call(Vector3(0.22, h, 0.22), Vector3(sx * w * 0.5, 0.5 + h * 0.5, sz * d * 0.5), timber)
	for k in storeys + 1:
		var y := 0.5 + k * 3.0
		part.call(Vector3(w + 0.06, 0.18, 0.08), Vector3(0, y, -d * 0.5 - 0.02), timber)
		part.call(Vector3(w + 0.06, 0.18, 0.08), Vector3(0, y, d * 0.5 + 0.02), timber)
		part.call(Vector3(0.08, 0.18, d + 0.06), Vector3(-w * 0.5 - 0.02, y, 0), timber)
		part.call(Vector3(0.08, 0.18, d + 0.06), Vector3(w * 0.5 + 0.02, y, 0), timber)
	# door and windows on the front, windows on the sides
	part.call(Vector3(1.0, 1.9, 0.1), Vector3(0, 1.45, -d * 0.5 - 0.04), timber)
	part.call(Vector3(1.2, 0.14, 0.14), Vector3(0, 2.45, -d * 0.5 - 0.06), timber)
	part.call(Vector3(1.4, 0.2, 0.6), Vector3(0, 0.1, -d * 0.5 - 0.3), stone)
	part.call(Vector3(0.2, 0.3, 0.2), Vector3(0.75, 2.2, -d * 0.5 - 0.15), _glow(Color(1.0, 0.75, 0.4), 1.2))
	for k in storeys:
		var wy := 2.0 + k * 3.0
		for wx in ([-w * 0.3, w * 0.3] if w > 3.6 else [w * 0.28]):
			part.call(Vector3(0.9, 0.9, 0.06), Vector3(wx, wy, -d * 0.5 - 0.04), frame)
			part.call(Vector3(0.72, 0.72, 0.06), Vector3(wx, wy, -d * 0.5 - 0.07), glass)
			# glazing bars and a pair of shutters
			part.call(Vector3(0.06, 0.72, 0.04), Vector3(wx, wy, -d * 0.5 - 0.11), frame)
			part.call(Vector3(0.72, 0.06, 0.04), Vector3(wx, wy, -d * 0.5 - 0.11), frame)
			for sh in [-1.0, 1.0]:
				part.call(Vector3(0.36, 0.92, 0.06), Vector3(wx + sh * 0.66, wy, -d * 0.5 - 0.06), shutter)
			if k == 0:
				part.call(Vector3(1.0, 0.25, 0.3), Vector3(wx, wy - 0.6, -d * 0.5 - 0.18), timber)
				part.call(Vector3(0.9, 0.2, 0.22), Vector3(wx, wy - 0.42, -d * 0.5 - 0.18), Plush.fabric(Color(0.85, 0.3, 0.4)))
		for sx in [-1.0, 1.0]:
			part.call(Vector3(0.06, 0.9, 0.9), Vector3(sx * (w * 0.5 + 0.04), wy, 0), frame)
			part.call(Vector3(0.06, 0.72, 0.72), Vector3(sx * (w * 0.5 + 0.07), wy, 0), glass)
	# pitched roof (ridge front to back) with an overhang, gable ends filled in
	var rh := w * 0.62
	var pm := PrismMesh.new()
	pm.size = Vector3(w + 0.9, rh, d + 0.8)
	part.call(Vector3.ZERO, Vector3(0, 0.5 + h + rh * 0.5, 0), roof, pm)
	part.call(Vector3(0.2, 0.2, d + 0.9), Vector3(0, 0.5 + h + rh, 0), timber)
	# bargeboards along the gable ends so the roof has a visible edge
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var run := (w + 0.9) * 0.5
			var bb := part.call(Vector3(sqrt(run * run + rh * rh), 0.22, 0.12), Vector3(sx * run * 0.5, 0.5 + h + rh * 0.5 + 0.06, sz * (d * 0.5 + 0.42)), timber) as MeshInstance3D
			bb.rotation.z = -sx * atan2(rh, run)
	part.call(Vector3(0.7, rh + 0.8, 0.7), Vector3(w * 0.25, 0.5 + h + rh * 0.6, d * 0.2), stone)
	# hand the pieces to the area so they merge with everything else
	for c in holder.get_children():
		var xf: Transform3D = c.global_transform
		holder.remove_child(c)
		floors[f].add_child(c)
		c.global_transform = xf
	holder.queue_free()
	_wall_box(f, at, Vector3(w, h + 0.5, d), yaw)


## An invisible solid block (for buildings made of many visual parts).
func _wall_box(f: String, at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var sb := StaticBody3D.new()
	floors[f].add_child(sb)
	sb.global_transform = Transform3D(Basis(Vector3.UP, yaw), origin[f] + at + Vector3(0, size.y * 0.5, 0))
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)


## Set dressing: many copies of one small model (grass, flowers, pebbles, bushes) drawn in a
## single batch (MultiMesh), spread over a size.x by size.y area round center (area-local x,z),
## skipping spots where skip(Vector2) is true. Cheap enough to fill a whole valley.
func _scatter(f: String, path: String, center: Vector2, size: Vector2, count: int, smin := 0.8, smax := 1.2, skip := Callable(), seed := 1) -> void:
	var ps: PackedScene = _prop_scenes.get(path)
	if ps == null:
		ps = load("res://assets/" + path)
		_prop_scenes[path] = ps
	var inst: Node3D = ps.instantiate()
	var parts := inst.find_children("*", "MeshInstance3D", true, false)
	if parts.is_empty():
		inst.free()
		return
	var src: MeshInstance3D = parts[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var xfs: Array[Transform3D] = []
	var tries := 0
	while xfs.size() < count and tries < count * 4:
		tries += 1
		var p := center + Vector2(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y)
		if skip.is_valid() and skip.call(p):
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(smin, smax))
		xfs.append(Transform3D(b, Vector3(p.x, 0, p.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = src.mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i] * src.transform)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if src.mesh.get_surface_count() == 1:
		mmi.material_override = src.get_active_material(0)
	floors[f].add_child(mmi)
	mmi.global_position = origin[f]
	inst.free()


## A ready-made model from game/assets (CC0 packs: KayKit, Kenney, Quaternius).
## Normally its meshes go straight into the area so Perf.merge_static bakes them into a few
## draw calls. keep=true leaves it as one node instead (returned) so it can move later.
## solid adds a box collider round it.
static var _prop_scenes := {}

func _prop(f: String, path: String, local: Vector3, yaw := 0.0, scl := 1.0, solid := false, keep := false) -> Node3D:
	var ps: PackedScene = _prop_scenes.get(path)
	if ps == null:
		ps = load("res://assets/" + path)
		_prop_scenes[path] = ps
	var inst: Node3D = ps.instantiate()
	var holder := Node3D.new()
	floors[f].add_child(holder)
	holder.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl), origin[f] + local)
	holder.add_child(inst)
	var box := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
		if keep:
			continue
		var out := MeshInstance3D.new()
		out.mesh = m.mesh
		if m.mesh.get_surface_count() == 1:
			out.material_override = m.get_active_material(0)
		if path.begins_with("nature/"):
			out.set_meta("keep", true)  # trees keep their distance LODs instead of merging
		floors[f].add_child(out)
		out.global_transform = m.global_transform
	if not keep:
		holder.queue_free()
	else:
		holder.set_meta("keep", true)
	if solid and not first:
		var sb := StaticBody3D.new()
		(holder if keep else floors[f]).add_child(sb)
		sb.global_transform = Transform3D(Basis(), box.get_center())
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box.size
		col.shape = sh
		sb.add_child(col)
	return holder if keep else null
