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
var one_map := false  # every area is part of one connected map: all of it shows and runs at once
var ambience := ""  # one_map: the background sound for the whole map
var assault_jobs: Array = []  # jobs that must all be done before _start_assault()
# Chapter 5 onwards (all off unless a chapter turns them on):
var reflex := false  # spotted: time slows for 1.5 s so you can drop the guard before he warns anyone
var reflex_cd := 0.0
var rekindles := -1  # Rekindle pool (-1 = off): knocked-out toys nobody reaches become stars
var stars: Array = []  # toys waiting as stars for Little Bright's beacon
var live_chunks := 0  # broken-wall pieces tumbling right now (capped for phones)


# ---------- hooks a chapter overrides ----------

## Which area you're in. On one connected map everything stays visible and running; this
## only says where you are.
func _show_floor(f: String) -> void:
	cur_floor = f
	if not one_map:
		return
	for k in floors:
		floors[k].visible = true
		floors[k].process_mode = Node.PROCESS_MODE_INHERIT
	if ambience != "":
		SFX.ambience(ambience)


## A hiding place guards can't see into.
func in_lobby(_t) -> bool:
	return false


func team_status(_i: int) -> String:
	return ""


func _locked_reason(_id: String) -> String:
	return "Not yet"


## The final fight, once every job in assault_jobs is done.
func _start_assault() -> void:
	pass


## Reinforcements in area f (number i of a group): a plain grunt from the area's stairs.
func _reinforcement(f: String, _i: int) -> void:
	_trainee(f, 0)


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
	if (f != cur_floor and not one_map) or main.player == null or in_lobby(main.player):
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
	if tm["def"].has("yaw") and not tm.get("seen", false):
		main.camera_rig.yaw = tm["def"]["yaw"]  # the first time: look toward the team's job
	tm["seen"] = true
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
		# full size from 7 m away; nearer than that it shrinks, so it never fills a phone screen
		l.pixel_size = 0.005 * clampf(l.global_position.distance_to(main.camera_rig.cam.global_position) / 7.0, 0.3, 1.0)
		l.modulate = s["col"] if ready else Color(0.6, 0.6, 0.7, 0.6)
		l.text = ("◆ " + s["verb"]) if ready else ("◇ " + s["verb"] + " (LOCKED)")
		var d: float = (p.global_position - s["pos"]).length()
		if d > REACH or prompt != null:
			continue
		prompt = s
		if s["who"] != "" and p.kit_id != s["who"]:
			prompt_text = "Only %s can do this" % main.ToyScript.KITS[s["who"]]["name"]
		elif not ready:
			prompt_text = _locked_reason(s["id"])
		else:
			prompt_text = s["text"]
			prompt_usable = p.finisher_target == null or not p.finisher_target.is_staggered()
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

## Interactables that move (keys, ladders): put the spot somewhere else.
func _move_spot(id: String, pos: Vector3) -> void:
	for s in spots:
		if s["id"] == id:
			s["pos"] = pos
			(s["label"] as Label3D).global_position = pos + Vector3(0, 1.6, 0)


## Start the final fight if every job it waits for is done.
func _check_assault() -> void:
	if stage != "infiltrate":
		return
	for j in assault_jobs:
		if not jobs.get(j, false):
			return
	_start_assault()


## A name tag over a soldier's head (officers, bosses, named allies). Returns the soldier.
func _named(e, title: String, col := Color(0.85, 0.9, 1.0)):
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = false  # a name over a head stays behind walls (it read as a glitch through them)
	tag.visibility_range_end = 45.0
	tag.font_size = 40
	tag.outline_size = 10
	tag.modulate = col
	tag.pixel_size = 0.005
	tag.position.y = 2.35
	e.add_child(tag)
	return e


## Call for help: count soldiers turn up in the area nearest pos.
func reinforce(pos: Vector3, count: int) -> void:
	var f := _nearest_area(pos)
	for i in count:
		_reinforcement(f, i)


func _nearest_area(pos: Vector3) -> String:
	var f := cur_floor
	var best := INF
	for k in floors:
		var d: float = (pos - origin[k]).length()
		if d < best:
			best = d
			f = k
	return f


## Music level while sneaking: rises with the most suspicious guard in the area.
func _worry(f: String) -> float:
	var worry := 0.0
	for e in _area_enemies(f):
		worry = maxf(worry, e.suspicion)
	return 0.15 + worry * 0.5


func hold_ratio() -> float:
	if prompt == null or not prompt_usable:
		return 0.0
	return clampf(hold / float(prompt["hold"]), 0.0, 1.0)

func on_spotted(e) -> void:
	if loud[e.floor_id]:
		return
	warnings.append({"enemy": e, "t": GRACE})
	main.hud.show_banner("SPOTTED!", "Take him down before he rings for help", 2.0)
	if reflex and reflex_cd <= 0.0:
		_reflex()


## Reflex moment (after Metal Gear Solid V): the world slows for 1.5 real seconds and the screen
## edges flush red, so a spotted guard can still be dropped before he warns anyone.
func _reflex() -> void:
	reflex_cd = 12.0
	Engine.time_scale = 0.3
	main.hud.flash(Color(1.0, 0.2, 0.15))
	main.hud.show_banner("REFLEX!", "Drop him NOW", 1.2)
	await get_tree().create_timer(1.5, true, false, true).timeout
	Engine.time_scale = 1.0


func _reflex_tick(delta: float) -> void:
	reflex_cd = maxf(reflex_cd - delta, 0.0)


# ---------- Rekindle (after Helldivers 2's Reinforce) ----------

## A toy left knocked out for 12 s with nobody reviving it becomes a little star that floats to
## Little Bright. Her beacon (a hold spot that follows her) brings every star back down in a
## rainbow, using one Rekindle each. With the pool empty the stars still come back, but only at
## the next checkpoint (nobody is ever lost).
func _rekindle_tick(delta: float) -> void:
	if rekindles < 0:
		return
	var lb = _toy("littlebright")
	for t in everyone:
		if t.is_down() and not t.spark and t.down_t > 12.0 and t != lb:
			t.spark = true
			t.model.visible = false
			t.tag.text = "★ STAR"
			t.tag.modulate = Color(1.0, 0.95, 0.6)
			var star := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.18
			sm.height = 0.36
			star.mesh = sm
			star.material_override = _glow(Color(1.0, 0.92, 0.55), 4.0)
			star.set_meta("keep", true)
			t.add_child(star)
			star.position.y = 1.0
			star.name = "Star"
			stars.append(t)
			radio("LITTLE BRIGHT", "%s's gone starry! I'll bring them back with the beacon." % t.display_name().capitalize(), 3.0)
	for t in stars:
		if not is_instance_valid(t):
			continue
		var s: Node3D = t.get_node_or_null("Star")
		if s and lb:
			# the star drifts to Little Bright and circles over her head
			var k := 1.0 - exp(-1.5 * delta)
			var aim: Vector3 = lb.global_position + Vector3(cos(Time.get_ticks_msec() * 0.002 + stars.find(t)) * 0.8, 2.2, sin(Time.get_ticks_msec() * 0.002 + stars.find(t)) * 0.8)
			s.global_position = s.global_position.lerp(aim, k)
	if lb:
		_move_spot("beacon", lb.global_position)


## Little Bright's Rainbow Beacon: every star comes down beside her.
func _do_beacon() -> void:
	var lb = _toy("littlebright")
	var n := 0
	for t in stars:
		if not is_instance_valid(t):
			continue
		if rekindles <= 0:
			break
		rekindles -= 1
		n += 1
		var s: Node3D = t.get_node_or_null("Star")
		if s:
			s.queue_free()
		t.global_position = lb.global_position + Vector3(cos(n * 1.3) * 1.4, 0.2, sin(n * 1.3) * 1.4)
		t.revive(0.7)
		MFX.bolt(t.global_position + Vector3(0, 12, 0), t.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.6, 0.9))
	stars = stars.filter(func(t): return is_instance_valid(t) and t.spark)
	FX.big_moment(Color(1.0, 0.75, 0.95))
	radio("LITTLE BRIGHT", "Rainbow beacon! Welcome back, everyone. (%d Rekindles left)" % rekindles, 3.5, true)
	_rearm("beacon")


func _beacon_ready() -> bool:
	return not stars.is_empty() and rekindles > 0


## Checkpoints: every star comes back for free.
func _rekindle_all() -> void:
	for t in stars:
		if is_instance_valid(t):
			var s: Node3D = t.get_node_or_null("Star")
			if s:
				s.queue_free()
			t.revive(0.6)
	stars.clear()


func _rearm(id: String) -> void:
	for s in spots:
		if s["id"] == id:
			s["finished"] = false
			(s["label"] as Label3D).visible = true


# ---------- breakable walls (after Red Faction Guerrilla) ----------

## A wall built from cols x rows blocks that bursts apart when smashed. No real structural
## simulation (far too costly on a phone): the pieces just fly, settle and fade.
## Returns {node, body, pieces, size, broken}.
func _breakable(f: String, local: Vector3, size: Vector3, mat: Material, yaw := 0.0, cols := 4, rows := 3) -> Dictionary:
	var n := Node3D.new()
	n.set_meta("keep", true)
	floors[f].add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw), origin[f] + local)
	var pieces: Array = []
	var cw := size.x / cols
	var rh := size.y / rows
	var crack := _mat(Color(0.25, 0.2, 0.18))
	for r in rows:
		for c in cols:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(cw - 0.03, rh - 0.03, size.z)
			mi.mesh = b
			mi.material_override = mat
			n.add_child(mi)
			mi.position = Vector3(-size.x * 0.5 + cw * (c + 0.5) + (rh * 0.1 if r % 2 == 1 else 0.0), rh * (r + 0.5), 0)
			pieces.append(mi)
	# painted cracks so you can see it's weak
	for k in 3:
		var cr := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.05, size.y * 0.5, size.z + 0.02)
		cr.mesh = cb
		cr.material_override = crack
		n.add_child(cr)
		cr.position = Vector3(-0.6 + k * 0.6, size.y * (0.35 + k * 0.1), 0)
		cr.rotation.z = 0.4 - k * 0.35
		pieces.append(cr)
	var sb := StaticBody3D.new()
	n.add_child(sb)
	sb.position = Vector3(0, size.y * 0.5, 0)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	sb.add_to_group("noclimb")
	return {"node": n, "body": sb, "pieces": pieces, "size": size, "broken": false}


func _smash(w: Dictionary, from: Vector3) -> void:
	if w["broken"]:
		return
	w["broken"] = true
	(w["body"] as Node).queue_free()
	var n: Node3D = w["node"]
	FX.shake(0.6)
	SFX.at("el_dust", n.global_position, 2.0)
	FX.burst(n.global_position + Vector3(0, 1.2, 0), "dust", true)
	for mi in w["pieces"]:
		var m: MeshInstance3D = mi
		if live_chunks >= 40 or not (m.mesh is BoxMesh) or (m.mesh as BoxMesh).size.x < 0.1:
			m.queue_free()
			continue
		live_chunks += 1
		var rb := RigidBody3D.new()
		rb.collision_layer = 0
		rb.collision_mask = 1
		rb.mass = 2.0
		n.get_parent().add_child(rb)
		rb.global_transform = m.global_transform
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (m.mesh as BoxMesh).size
		cs.shape = bs
		rb.add_child(cs)
		m.get_parent().remove_child(m)
		rb.add_child(m)
		m.transform = Transform3D()
		var away: Vector3 = rb.global_position - from
		away.y = 0.0
		rb.apply_central_impulse(away.normalized() * randf_range(5.0, 9.0) + Vector3(0, randf_range(2.0, 5.0), 0))
		rb.apply_torque_impulse(Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)))
		var tw := rb.create_tween()
		tw.tween_interval(2.6)
		tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.5)
		tw.tween_callback(func():
			live_chunks -= 1
			rb.queue_free())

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

var _lap_t := 0

## With ?SOFO_EXP=times: prints how long the build has taken since the last lap.
func lap(what: String) -> void:
	if not "times" in main.env("SOFO_EXP"):
		return
	var now := Time.get_ticks_msec()
	print("LAP %s %d ms" % [what, now - _lap_t if _lap_t else 0])
	_lap_t = Time.get_ticks_msec()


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

## Real grass, sun shadows and soft shadows under everyone (nature.gd). nature_start goes before
## the areas are merged, nature_grow after; land is the ground it covers, seen from above.
var nature: Nature

func nature_start(the_sun: DirectionalLight3D) -> void:
	nature = Nature.new(the_sun, main.lite)
	add_child(nature)


func nature_grow(area: Rect2, roots: Array) -> void:
	nature.toys = main.toys
	nature.grow(area)
	for r in roots:
		nature.cast(r)


## A clipped hedge (along x before the turn) standing at local, solid.
func _hedge(f: String, size: Vector3, local: Vector3, yaw := 0.0) -> void:
	var body: Node3D = _box(f, size, local + Vector3(0, size.y * 0.5, 0), Nature.hedge_mat())
	body.rotation.y = yaw
	for mi in [body] + body.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D:
			mi.mesh = Nature.hedge(size)
			mi.position.y -= size.y * 0.5


## A far hill or mountain for the horizon (no collision): a dome of rings, its outline and
## slopes broken up by noise into ridges and gullies, so it doesn't read as a cone. `flat`
## takes the top off (a headland); the material is mapped in world space, so real rock and
## grass sets sit on it at the right size. Shared meshes are cached by seed.
static var _peak_meshes := {}

func _peak(f: String, local: Vector3, rad: float, h: float, mat: Material, seed := 0, flat := 0.0) -> MeshInstance3D:
	var key := [seed % 6, flat > 0.0]
	var mesh: ArrayMesh = _peak_meshes.get(key)
	if mesh == null:
		var n := FastNoiseLite.new()
		n.seed = 31 + key[0]
		n.frequency = 1.6
		n.fractal_octaves = 4
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const RINGS := 9
		const SEGS := 26
		var pts := []
		for i in RINGS + 1:
			var t := float(i) / RINGS  # 0 = the foot, 1 = the top
			var row := []
			for j in SEGS:
				var a := float(j) / SEGS * TAU
				var d := Vector2(cos(a), sin(a))
				var wob := n.get_noise_2d(d.x * 0.6, d.y * 0.6)
				var r := (1.0 - t) * (1.0 + 0.28 * wob)
				var y := pow(t, 0.8) * (1.0 + 0.18 * n.get_noise_2d(d.x * r * 2.0 + 5.0, d.y * r * 2.0))
				y += 0.07 * n.get_noise_2d(d.x * 3.0 * (1.0 - t) + 9.0, d.y * 3.0 * (1.0 - t))  # gullies
				if key[1]:
					y = minf(y, 0.82)
				row.append(Vector3(d.x * r, maxf(y, 0.0) if i > 0 else -0.05, d.y * r))
			pts.append(row)
		for i in RINGS:
			for j in SEGS:
				var a: Vector3 = pts[i][j]
				var b: Vector3 = pts[i][(j + 1) % SEGS]
				var c: Vector3 = pts[i + 1][j]
				var d: Vector3 = pts[i + 1][(j + 1) % SEGS]
				for v in [a, b, c, b, d, c]:  # clockwise from outside = the front face
					st.add_vertex(v)
		st.generate_normals()
		mesh = st.commit()
		_peak_meshes[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = Vector3(rad, h, rad)
	mi.rotation.y = float(seed) * 1.7
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

# ---------- test helpers ----------

func _t_wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _t_shot(folder: String, tag: String, name: String) -> void:
	main._save_shot("%s/%s.png" % [folder, name])
	print(tag, " shot ", name, " area=", cur_floor, " stage=", stage, " obj=", main.hud.objective)


## Pictures only (SOFO_AREASHOTS=1 with SOFO_CHTEST=<folder>, in a window): a camera over each
## shot's spot ([name, camera at, look at]), no HUD, then quit.
func _area_shots(folder: String, tag: String, shots: Array) -> void:
	AudioServer.set_bus_mute(0, true)
	main.hud.visible = false
	main.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	cam.make_current()
	await _t_wait(3.0)
	for s in shots:
		cam.global_position = s[1]
		cam.look_at(s[2])
		for k in 20:
			await get_tree().process_frame
		_t_shot(folder, tag, s[0])
		print("AREASHOT %s draw_calls=%d objects=%d" % [s[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	get_tree().quit()


## Flow tests only: knock out everyone in an area at once.
func _t_kill_all(f: String) -> void:
	for e in _area_enemies(f):
		e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})


func _test_job(toy_id: String, spot_id: String) -> void:
	var t = _toy(toy_id)
	if t and t.is_down():
		t.revive(1.0)
	var idx: int = main.toys.find(t)
	if idx >= 0:
		main.switch_to(idx)
	await _test_use(spot_id)

## Tests: walk up to a spot and hold USE. follow keeps the toy on a spot that moves.
func _test_use(id: String, follow := false) -> void:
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
			if s["id"] == id:
				done = s["finished"]
				if follow and not done:
					main.player.global_position = s["pos"] + Vector3(0.6, 0.1, 0.0)
		if done:
			break
	main.hud.use_held = false
	var gap := -1.0
	for s in spots:
		if s["id"] == id:
			gap = (main.player.global_position - s["pos"]).length()
	print("used ", id, " after %.1fs prompt='%s' as=%s gap=%.1f" % [t, prompt_text, main.player.kit_id, gap])

## A storybook cottage: stone plinth, timber-framed plaster walls, a pitched roof with an
## overhang and a chimney, a door, framed windows with flower boxes. Faces -Z before yaw.
## Every piece uses shared materials, so a whole town merges into a few draw calls.
func _house(f: String, at: Vector3, w: float, d: float, wall: Material, roof: Material, yaw := 0.0, storeys := 1) -> void:
	var holder := Detail.cottage(w, d, wall, roof, storeys, int(absf(at.x * 13.0 + at.z * 7.0)))
	floors[f].add_child(holder)
	holder.global_transform = Transform3D(Basis(Vector3.UP, yaw), origin[f] + at)
	Detail.flatten(holder, floors[f])
	_wall_box(f, at, Vector3(w, 3.0 * storeys + 0.5, d), yaw)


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
		Perf.stone_kit(out, path)
		floors[f].add_child(out)
		out.global_transform = m.global_transform
	if not keep:
		holder.queue_free()
	else:
		holder.set_meta("keep", true)
		Perf.stone_kit(inst, path)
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


# ---------- shared building blocks for big set pieces (Chapter 4 onwards) ----------

## A ready-made model under parent, which can move, fall or swap later as a whole.
## flat puts its meshes straight under parent instead (one material each), so
## Perf.merge_static(parent) can bake a whole moving piece into a few draw calls.
func _kit(parent: Node3D, path: String, pos: Vector3, yaw := 0.0, scl := 1.0, flat := false) -> Node3D:
	var ps: PackedScene = _prop_scenes.get(path)
	if ps == null:
		ps = load("res://assets/" + path)
		_prop_scenes[path] = ps
	var inst: Node3D = ps.instantiate()
	parent.add_child(inst)
	inst.position = pos
	inst.rotation.y = yaw
	inst.scale = Vector3.ONE * scl
	if not flat:
		Perf.stone_kit(inst, path)
		return inst
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var out := MeshInstance3D.new()
		out.mesh = m.mesh
		if m.mesh.get_surface_count() == 1:
			out.material_override = m.get_active_material(0)
		Perf.stone_kit(out, path)
		parent.add_child(out)
		out.global_transform = m.global_transform
	parent.remove_child(inst)
	inst.free()
	return parent


## Bake a model that never animates (a display plush, a prop) into a few meshes: every
## one-material mesh inside it moves up to it and gets merged.
func _bake(root: Node3D, cell := 64.0) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.get_parent() == root:
			continue
		if m.material_override == null and m.mesh and m.mesh.get_surface_count() == 1:
			m.material_override = m.get_active_material(0)
		var xf := m.global_transform
		m.get_parent().remove_child(m)
		root.add_child(m)
		m.global_transform = xf
	Perf.merge_static(root, cell)


## A soldier who turns up ready to fight (not sneaking) at a world position.
func _soldier(f: String, rank: int, at: Vector3, kind := "melee", puff := Color(0.85, 0.88, 0.95)):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors[f].add_child(e)
	_dress(e)
	e.floor_id = f
	e.mission = self
	e.global_position = at + Vector3(0, 0.1, 0)
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), puff, 10, 0.05)
	if marked:
		e.set_marked(true)
	return e


## A friendly fighter (kit marked "ally") who fights beside the squad.
func _ally(kit_id: String, f: String, pos: Vector3):
	var t = main.ToyScript.new()
	t.setup(kit_id, main)
	t.ally = true
	floors[f].add_child(t)
	t.global_position = pos
	t.camera_rig = main.camera_rig
	main.camera_rig.arm.add_excluded_object(t.get_rid())
	t.ai_post = pos
	main.allies.append(t)
	return t


## A background army: count little soldier shapes in one draw call. They look like a crowd
## from a distance but don't fight, so a battle can look huge and still run on a phone.
## Returns the node so it can be moved, shown or hidden.
func _crowd(f: String, center: Vector3, size: Vector2, count: int, col: Color, yaw := 0.0, seed := 7) -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := CapsuleMesh.new()
	body.radius = 0.24
	body.height = 0.85
	body.radial_segments = 6
	body.rings = 2
	st.append_from(body, 0, Transform3D(Basis(), Vector3(0, 0.45, 0)))
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.38
	head.radial_segments = 6
	head.rings = 3
	st.append_from(head, 0, Transform3D(Basis(), Vector3(0, 1.02, 0)))
	var ears := PrismMesh.new()
	ears.size = Vector3(0.36, 0.22, 0.06)
	st.append_from(ears, 0, Transform3D(Basis(), Vector3(0, 1.25, 0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var p := Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0, rng.randf_range(-0.5, 0.5) * size.y)
		var b := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.15))
		mm.set_instance_transform(i, Transform3D(b, p))
		mm.set_instance_color(i, col.darkened(rng.randf_range(0.0, 0.25)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := StandardMaterial3D.new()  # its own: _mat() materials are shared
	mat.roughness = 0.9
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	mi.set_meta("keep", true)
	floors[f].add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), origin[f] + center)
	return mi


## Fight tests: drive the toy you're playing like a (simple) player: walk to the nearest
## soldier, attack, use abilities, finish staggered soldiers. Call every frame or so.
func _bot_fight(delta: float, focus = null) -> void:
	var p = main.player
	if p == null or p.is_down():
		return
	var target = focus if focus != null and is_instance_valid(focus) and focus.is_alive() else null
	if target == null:
		var best := INF
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_alive() or not e.is_visible_in_tree():
				continue
			var d: float = (e.global_position - p.global_position).length()
			if d < best:
				best = d
				target = e
	if target == null:
		p.move_input = Vector2.ZERO
		return
	var to: Vector3 = target.global_position - p.global_position
	to.y = 0.0
	main.camera_rig.yaw = atan2(-to.x, -to.z)  # the toy you play faces where the camera looks
	if to.length() > 1.4:
		p.move_input = Vector2(0, -1)
	else:
		p.move_input = Vector2.ZERO
		if p.finisher_target != null:
			p.press("finisher")
		elif randf() < delta * 1.2:
			p.press(["ability_1", "ability_2", "ultimate"].pick_random())
		else:
			p.press("heavy" if target.get("kind") == "shield" and randf() < 0.4 else "light")
