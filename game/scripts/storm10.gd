extends Node3D
## CALL THE STORM: Chapter 10's lightning, in grey, to find out whether it's fun. Nothing else in the game uses it yet.
## QUESTION  Does gathering, timing and steering one bolt of lightning feel good enough to carry a chapter?
## KEEP IF   a new player lands a bolt in round 1 without being told how, and wants another go at the end.
## KILL IF   it only makes sense once explained, or the timing feels like luck.
## RESULT    not played by Gabriel yet.
## SOFO_LEVEL=storm10. Test: SOFO_STORMTEST=<folder>, SOFO_BOT=good|clumsy|idle.

# ---------- tune here ----------
const PACE_SLOW := 0.7  # turns of the stick per second: below this the wind drops
const PACE_FAST := 2.0  # above this the cloud tears
const GATHER_SECS := 7.0  # of steady turning
const DRIFT := 0.03  # the cloud fills this much a second by itself, so nobody is ever stuck
const TEAR := 0.07
const ROUNDS := [  # gap: flash to thunder. window: seconds either side that still count
	{"gap": 3.0, "window": 0.35, "ships": [0], "title": "THE LANDING SHIP"},
	{"gap": 2.0, "window": 0.25, "ships": [1, 2], "title": "TWO TOGETHER"},
	{"gap": 1.0, "window": 0.20, "ships": [3], "title": "THE FLAGSHIP"},
]
const PERFECT := 0.4  # this much of the window is Perfect
const KINDER := 1.6  # the window grows by this after two misses in a row
const TRIES := 4  # then the storm breaks by itself, with a thin bolt
const FALL_SECS := 5.5
const STEER := [26.0, 32.0, 40.0]  # Early, Good, Perfect
const WIDTH := [6.0, 9.0, 13.0]  # how far from a mast still hits
const GAP_HALF := 11.0  # half the width of a gap in the rain
const CLIMBERS := 3
const FLASH_REST := 0.6  # never two flashes closer than this

const TOP := 34.0  # the lighthouse gallery
const SKY := 110.0
const MAST := 15.0
const SHIPS := [Vector3(-16, 0, -150), Vector3(8, 0, -160), Vector3(26, 0, -160), Vector3(2, 0, -175), Vector3(-48, 0, -185), Vector3(-34, 0, -215), Vector3(52, 0, -195), Vector3(38, 0, -230), Vector3(-66, 0, -235)]
const BOLT := Color(0.93, 0.89, 1.0)
const WORDS := ["EARLY", "GOOD", "PERFECT"]

var main
var phase := "intro"
var t := 0.0
var round_i := 0
var stick := Vector2.ZERO
var holding := false
var held_since := -1.0
var pace := 0.0
var cloud := 0.0
var wait := 0.0
var flashed := false
var err := 0.0
var misses := 0
var tries := 0
var grade := 0
var points := 0.0
var most := 0.0
var clean := 0
var fork := false
var log_rows: Array = []
var word := ""
var word_t := 0.0
var word_col := Color.WHITE
var flash := 0.0
var last_flash := -9.0
var clock := 0.0
var flash_times: Array = []
var burned := {}
var to_burn: Array = []
var climb: Array = []
var knocked := 0
var bolt := Vector3.ZERO
var bolt_v := 0.0
var trail: PackedVector3Array = []
var gaps: Array = []

var cam: Camera3D
var env: Environment
var ships: Array = []
var fires: Array = []
var swirl: Node3D
var ring: MeshInstance3D
var far_light: MeshInstance3D
var sheets: Array = []
var bolt_mesh: ImmediateMesh
var bolt_mat: StandardMaterial3D
var bodies: Array = []
var arm: Node3D
var ui: Control
var font: Font
var pk := 1.0
var stick_id := -99
var stick_c := Vector2.ZERO
var light_id := -99
var bot := ""
var shots := ""
var _angle := INF


func _box(parent: Node3D, size: Vector3, at: Vector3, grey: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = Perf.mat(Color(grey, grey, grey * 1.04))
	m.position = at
	parent.add_child(m)
	return m


func build() -> void:
	font = ThemeDB.fallback_font
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.15, 0.16, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.72)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.17, 0.18, 0.215)
	env.fog_density = 0.0022
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.9, 2.6, 0)
	moon.light_energy = 0.7
	add_child(moon)
	# sea, lighthouse, and the one who calls the storm
	_box(self, Vector3(900, 1, 900), Vector3(0, -0.5, -250), 0.19)
	var tower := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 3.4
	c.bottom_radius = 5.0
	c.height = TOP
	c.radial_segments = 20
	tower.mesh = c
	tower.material_override = Perf.mat(Color(0.48, 0.48, 0.5))
	tower.position.y = TOP * 0.5
	add_child(tower)
	for i in 14:
		var a := TAU * i / 14.0
		_box(self, Vector3(0.1, 0.6, 0.1), Vector3(cos(a) * 3.2, TOP + 0.3, sin(a) * 3.2), 0.35)
	_box(self, Vector3(0.5, 0.7, 0.35), Vector3(0, TOP + 0.5, -0.9), 0.66)
	_box(self, Vector3(0.36, 0.36, 0.34), Vector3(0, TOP + 1.03, -0.9), 0.72)
	arm = Node3D.new()
	arm.position = Vector3(0.32, TOP + 0.75, -0.9)
	add_child(arm)
	_box(arm, Vector3(0.14, 0.6, 0.14), Vector3(0, -0.25, 0), 0.72)
	for i in CLIMBERS:
		var b := _box(self, Vector3(0.5, 0.95, 0.4), Vector3.ZERO, 0.24)
		b.visible = false
		bodies.append(b)
	for i in SHIPS.size():
		var s := Node3D.new()
		s.position = SHIPS[i]
		add_child(s)
		var big := 1.5 if i == 3 else 1.0
		_box(s, Vector3(5, 3, 15) * big, Vector3(0, 1.2, 0), 0.34)
		_box(s, Vector3(0.5, MAST, 0.5) * big, Vector3(0, MAST * 0.5, 0), 0.45)
		_box(s, Vector3(8, 6, 0.3) * big, Vector3(0, 9 * big, 0), 0.36)
		ships.append(s)
		var f := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 2.6 * big
		fm.height = 9.0 * big
		fm.radial_segments = 10
		fm.rings = 6
		f.mesh = fm
		f.material_override = Perf.glow(Color(1.0, 0.5, 0.18), 2.4)
		f.position.y = 6
		f.visible = false
		s.add_child(f)
		fires.append(f)
	# the cloud: a slow wheel of slabs over the sea
	swirl = Node3D.new()
	swirl.position = Vector3(0, SKY + 14, -130)
	add_child(swirl)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var slab := BoxMesh.new()
	slab.size = Vector3(34, 5, 15)
	mm.mesh = slab
	mm.instance_count = 72
	for i in 72:
		var a := i * 0.41
		var r := 16.0 + i * 1.7
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + 0.25), Vector3(cos(a) * r, sin(i * 2.1) * 3.0, sin(a) * r)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Perf.mat(Color(0.27, 0.275, 0.32))
	swirl.add_child(mi)
	# the ring of rain: when it reaches the lighthouse, that is the thunder
	ring = MeshInstance3D.new()
	var wall := CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 1.0
	wall.cap_top = false
	wall.cap_bottom = false
	wall.radial_segments = 64
	wall.rings = 1
	ring.mesh = wall
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.disable_fog = true
	rm.albedo_color = Color(0.66, 0.67, 0.80, 0.55)
	ring.material_override = rm
	ring.visible = false
	add_child(ring)
	far_light = MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(2.5, 120, 2.5)
	far_light.mesh = q
	far_light.material_override = Perf.glow(BOLT, 2.5)
	far_light.position = Vector3(-70, 60, -330)
	far_light.visible = false
	add_child(far_light)
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color = Color(0.55, 0.57, 0.68, 0.5)
	for i in 6:
		var w := _box(self, Vector3(120, 5, 1), Vector3.ZERO, 0.5)
		w.material_override = wet
		w.visible = false
		sheets.append(w)
	bolt_mesh = ImmediateMesh.new()
	var bm := MeshInstance3D.new()
	bm.mesh = bolt_mesh
	bolt_mat = StandardMaterial3D.new()
	bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bolt_mat.albedo_color = BOLT
	bm.material_override = bolt_mat
	bm.extra_cull_margin = 500.0
	add_child(bm)
	cam = Camera3D.new()
	cam.fov = 62
	cam.far = 900
	add_child(cam)
	_home_cam(1.0)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	layer.add_child(ui)
	SFX.music("")
	SFX.ambience("amb_rain")
	shots = OS.get_environment("SOFO_STORMTEST")
	if shots != "":
		bot = OS.get_environment("SOFO_BOT") if OS.get_environment("SOFO_BOT") != "" else "good"
	_go("intro")


func _home_cam(k: float) -> void:  # over the right shoulder, as everywhere else in the game
	var want := Transform3D(Basis.IDENTITY, Vector3(1.05, TOP + 1.75, 2.0)).looking_at(Vector3(1.0, TOP + 2.5 if phase == "gather" else TOP - 6.0, -40), Vector3.UP)
	cam.global_transform = cam.global_transform.interpolate_with(want, k)


func _go(p: String) -> void:
	phase = p
	t = 0.0
	match p:
		"gather":
			cloud = 0.0
			_angle = INF
		"climb":
			climb = []
			knocked = 0
			for i in CLIMBERS:
				climb.append(-i * 0.55)
		"charge":
			flashed = false
			wait = randf_range(1.0, 1.9)
			ring.visible = false
			held_since = -1.0
		"strike":
			_start_bolt()
		"end":
			_count_up()


# ---------- what your thumbs do ----------

func _press() -> void:
	if holding:
		return
	holding = true
	held_since = clock
	match phase:
		"intro":
			if t > 0.4:
				_go("gather")
		"climb":
			_swing()


func _release() -> void:
	if not holding:
		return
	holding = false
	if phase == "charge" and flashed:
		_judge(t - ROUNDS[round_i]["gap"])


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_finger(e.index, e.position, e.pressed)
	elif e is InputEventScreenDrag:
		_slide(e.index, e.position)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		_finger(-1, e.position, e.pressed)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		_slide(-1, e.position)
	elif e is InputEventKey and not e.echo:
		if e.keycode in [KEY_J, KEY_SPACE]:
			if e.pressed:
				_press()
			else:
				_release()
		elif e.pressed and e.keycode == KEY_ESCAPE:
			_leave()
		elif e.pressed and e.keycode == KEY_ENTER and phase == "end":
			_again()


func _finger(id: int, at: Vector2, down: bool) -> void:
	if not down:
		if id == stick_id:
			stick_id = -99
			stick = Vector2.ZERO
		if id == light_id:
			light_id = -99
			_release()
		return
	if _back_rect().grow(8 * pk).has_point(at):
		_leave()
	elif phase == "end" and t > 1.0 and _again_rect().has_point(at):
		_again()
	elif at.x < ui.size.x * 0.5:
		stick_id = id
		stick_c = at
		stick = Vector2.ZERO
	else:
		light_id = id
		_press()


func _slide(id: int, at: Vector2) -> void:
	if id == stick_id:
		stick = ((at - stick_c) / (58.0 * pk)).limit_length(1.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		stick_id = -99
		light_id = -99
		stick = Vector2.ZERO
		holding = false


func _leave() -> void:
	FX.next_level = "title"
	get_tree().reload_current_scene()


func _again() -> void:
	FX.next_level = "storm10"
	get_tree().reload_current_scene()


# ---------- the three moves ----------

func _process(delta: float) -> void:
	clock += delta
	t += delta
	word_t = maxf(word_t - delta, 0.0)
	flash = maxf(flash - delta * 2.2, 0.0)
	if bot != "":
		_bot()
	elif stick_id == -99:
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if InputMap.has_action("move_left") and InputMap.has_action("move_forward") else _keys()
	match phase:
		"gather": _gather(delta)
		"climb": _climb(delta)
		"charge": _charge()
		"strike": _strike(delta)
		"end": _burn_more()
	if phase != "strike":
		_home_cam(1.0 - exp(-3.0 * delta))
	swirl.rotation.y -= delta * (0.03 + 0.5 * cloud)
	swirl.scale = Vector3.ONE.lerp(Vector3(0.72, 1.3, 0.72), cloud)
	arm.rotation.x = lerp_angle(arm.rotation.x, 2.9 if holding or phase == "strike" else 0.3, 1.0 - exp(-14.0 * delta))
	env.background_color = Color(0.15, 0.16, 0.19).lerp(Color(0.085, 0.085, 0.115), cloud)
	env.ambient_light_energy = 0.55 + flash * 0.9
	for i in fires.size():
		if fires[i].visible:
			fires[i].scale = Vector3(1, 1.0 + 0.18 * sin(clock * 9.0 + i), 1)
	ui.queue_redraw()


func _keys() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length(1.0)


func _gather(delta: float) -> void:
	var w := 0.0
	if stick.length() > 0.35:
		var a := stick.angle()
		if _angle != INF:
			w = absf(angle_difference(_angle, a)) / TAU / maxf(delta, 0.001)
		_angle = a
	else:
		_angle = INF
	pace = lerpf(pace, w, 1.0 - exp(-4.0 * delta))
	var gain := DRIFT
	if pace > PACE_FAST:
		gain = -TEAR
	elif pace >= PACE_SLOW:
		gain = 1.0 / GATHER_SECS
	cloud = clampf(cloud + gain * delta, 0.0, 1.0)
	if cloud >= 1.0:
		pace = 0.0
		_go("climb" if round_i == 2 else "charge")


func _climb(delta: float) -> void:
	var left := false
	for i in climb.size():
		if climb[i] > 5.0:
			bodies[i].visible = false
			continue
		left = true
		climb[i] += delta * 0.62
		var u := clampf(climb[i], 0.0, 1.0)
		bodies[i].visible = climb[i] > 0.0
		bodies[i].position = Vector3(-1.5 + i * 1.5, TOP - 1.3 + 1.8 * u, -3.5 + 1.2 * maxf(u - 0.7, 0.0) / 0.3)
		if climb[i] > 1.5:  # he got to you: a shove, and the wind drops a little
			climb[i] = 9.0
			_say("SHOVED", Color(1.0, 0.6, 0.5))
			SFX.play("hit")
	if not left:
		_go("charge")


func _swing() -> void:
	var best := -1
	for i in climb.size():
		if climb[i] > 0.45 and climb[i] < 5.0 and (best < 0 or climb[i] > climb[best]):
			best = i
	if best >= 0:
		climb[best] = 9.0
		knocked += 1
		SFX.play("hit_heavy")


func _charge() -> void:
	var r: Dictionary = ROUNDS[round_i]
	if not flashed:
		if t >= wait:
			flashed = true
			t = 0.0
			_flash(0.55)
			far_light.visible = true
			ring.visible = true
		return
	far_light.visible = t < 0.18
	var k := clampf(t / float(r["gap"]), 0.0, 1.0)
	var rad := lerpf(330.0, 4.0, k)
	var tall := 62.0  # well over your head, so it rears up as it comes
	ring.scale = Vector3(rad, tall, rad)
	ring.position = Vector3(0, tall * 0.5, 0)
	ring.visible = k < 1.0
	if t >= r["gap"] and t - get_process_delta_time() < r["gap"]:
		SFX.play("thunder", -2.0)
		Input.vibrate_handheld(45)
	if t > float(r["gap"]) + _window() + 0.15:
		_judge(t - float(r["gap"]), not holding)


func _window() -> float:
	return float(ROUNDS[round_i]["window"]) * (KINDER if misses >= 2 else 1.0)


func _judge(e: float, never_held := false) -> void:
	err = e
	ring.visible = false
	far_light.visible = false
	var w := _window()
	tries += 1
	if absf(e) <= w and not never_held:
		grade = 2 if absf(e) <= w * PERFECT else 1
		_say(WORDS[grade], Color(1.0, 0.86, 0.5) if grade == 2 else Color(0.8, 0.95, 0.85))
		_struck()
		return
	misses += 1
	_say("HOLD, THEN LET GO" if never_held else ("TOO EARLY" if e < 0.0 else "TOO LATE"), Color(1.0, 0.72, 0.6))
	if tries >= TRIES:
		grade = 0
		_struck()
	else:
		holding = false
		_go("charge")


func _struck() -> void:
	misses = 0
	log_rows.append([round_i + 1, WORDS[grade], snappedf(err, 0.01), tries])
	tries = 0
	_go("strike")


func _start_bolt() -> void:
	var z: float = SHIPS[ROUNDS[round_i]["ships"][0]].z
	bolt = Vector3(0, SKY, z)
	bolt_v = 0.0
	clean = 0
	fork = false
	trail = PackedVector3Array([Vector3(0, SKY + 14, z), bolt])
	gaps = []
	for s in ROUNDS[round_i]["ships"]:  # the ones to aim for show pale sails
		(ships[s].get_child(2) as MeshInstance3D).material_override = Perf.glow(Color(0.85, 0.85, 0.9), 0.7)
	var mid := 0.0
	for s in ROUNDS[round_i]["ships"]:
		mid += SHIPS[s].x / ROUNDS[round_i]["ships"].size()
	for i in 3:  # the way down swings out to one side and back, and the last gap opens over the target
		var x: float = [mid + 20.0, mid - 15.0, mid][i] * (1.0 if round_i != 1 else 1.0)
		if round_i == 1:
			x = [mid - 22.0, mid + 14.0, mid][i]
		gaps.append({"x": x, "y": SKY - 28.0 - i * 24.0, "done": false})
		for side in 2:
			var w: MeshInstance3D = sheets[i * 2 + side]
			w.visible = true
			w.position = Vector3(x + (GAP_HALF + 60.0) * (1 if side else -1), gaps[i]["y"], z)


func _strike(delta: float) -> void:
	bolt_v = lerpf(bolt_v, stick.x * STEER[grade], 1.0 - exp(-9.0 * delta))
	bolt.x = clampf(bolt.x + bolt_v * delta, -60.0, 60.0)
	bolt.y -= (SKY - MAST) / FALL_SECS * delta
	if trail[trail.size() - 1].y - bolt.y > 2.2:
		trail.append(bolt + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.9)
	for g in gaps:
		if not g["done"] and bolt.y <= g["y"]:
			g["done"] = true
			if absf(bolt.x - g["x"]) <= GAP_HALF:
				clean += 1
			else:
				bolt_v *= 0.2
				SFX.play("hit", -8.0)
	_draw_bolt([])
	var at := Transform3D(Basis.IDENTITY, bolt + Vector3(0, 15, 44)).looking_at(bolt + Vector3(0, -24, 0), Vector3.UP)
	cam.global_transform = cam.global_transform.interpolate_with(at, 1.0 - exp(-7.0 * delta))
	if bolt.y <= MAST:
		_land()


func _land() -> void:
	var hit: Array = []
	var reach: float = WIDTH[grade] + clean  # every gap you thread keeps the bolt strong
	for s in ROUNDS[round_i]["ships"]:
		if absf(SHIPS[s].x - bolt.x) <= reach + (3.0 if round_i == 1 else 0.0):
			hit.append(s)
	fork = hit.size() > 1
	_draw_bolt(hit)
	for s in hit:
		_burn(s)
	_flash(0.8)
	SFX.play("thunder", 2.0)
	SFX.play("hit_heavy")
	Input.vibrate_handheld(90)
	points += grade + clean / 3.0 + (2.0 * hit.size() / ROUNDS[round_i]["ships"].size())
	most += 5.0
	log_rows[log_rows.size() - 1].append_array([clean, hit.size()])
	_say("THE BOLT FORKS" if fork else ("STRUCK" if not hit.is_empty() else "INTO THE SEA"), Color.WHITE)
	phase = "landed"
	t = 0.0
	if bot != "" and shots != "":
		_shot("land%d" % (round_i + 1))
	await get_tree().create_timer(1.7).timeout
	bolt_mesh.clear_surfaces()
	for w in sheets:
		w.visible = false
	cloud = 0.0
	round_i += 1
	_go("gather" if round_i < ROUNDS.size() else "end")
	round_i = mini(round_i, ROUNDS.size() - 1)


func _draw_bolt(hit: Array) -> void:
	bolt_mesh.clear_surfaces()
	bolt_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := trail.duplicate()
	pts.append(bolt)
	var w: float = [0.45, 0.75, 1.15][grade]
	for i in pts.size() - 1:
		_ribbon(pts[i], pts[i + 1], w)
	for s in hit:
		var from := bolt + Vector3(0, 12, 0) if hit.size() > 1 else bolt
		var to: Vector3 = SHIPS[s] + Vector3(0, MAST, 0)
		var mid := (from + to) * 0.5 + Vector3(1.5, 1.0, 0)
		_ribbon(from, mid, w * 0.8)
		_ribbon(mid, to, w * 0.7)
	bolt_mesh.surface_end()


func _ribbon(a: Vector3, b: Vector3, w: float) -> void:
	var s := Vector3(w, 0, 0)
	for p in [a - s, a + s, b + s, a - s, b + s, b - s]:
		bolt_mesh.surface_add_vertex(p)


func _burn(i: int) -> void:
	if burned.has(i):
		return
	burned[i] = true
	fires[i].visible = true
	ships[i].rotation.z = 0.16


func _count_up() -> void:  # how well you called it decides how many of the others catch
	var want := clampi(3 + roundi(4.0 * points / maxf(most, 1.0)), 3, 7)
	for i in SHIPS.size():
		if burned.size() + to_burn.size() < want and not burned.has(i):
			to_burn.append(i)


func _burn_more() -> void:
	if not to_burn.is_empty() and t > 0.7:
		t = 0.0
		_burn(to_burn.pop_front())
		_flash(0.25)
		SFX.play("thunder", -10.0)


## One flash at a time, never closer than FLASH_REST, never a white screen; softer if the player asked for it.
func _flash(k: float) -> void:
	if clock - last_flash < FLASH_REST:
		return
	last_flash = clock
	flash_times.append(clock)
	flash = k * (0.4 if int(Settings.value("flashes")) == 1 else 1.0)


func _say(s: String, col: Color) -> void:
	word = s
	word_col = col
	word_t = 1.5


# ---------- on the glass ----------

func _back_rect() -> Rect2:
	return Rect2(Vector2(ui.size.x - 122 * pk, 18 * pk), Vector2(80, 30) * pk)


func _again_rect() -> Rect2:
	return Rect2(Vector2(ui.size.x * 0.5 - 80 * pk, ui.size.y * 0.66), Vector2(160, 46) * pk)


func _mid(y: float, s: String, size: float, col: Color) -> void:
	ui.draw_string_outline(font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, ui.size.x, int(size * pk), int(5 * pk), Color(0, 0, 0, 0.6 * col.a))
	ui.draw_string(font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, ui.size.x, int(size * pk), col)


func _draw_ui() -> void:
	var sz := ui.size
	pk = sz.y / 428.0
	if flash > 0.0:
		ui.draw_rect(Rect2(Vector2.ZERO, sz), Color(BOLT, flash * 0.42))
	var pale := Color(0.93, 0.93, 0.96)
	var b := _back_rect()
	ui.draw_rect(b, Color(0, 0, 0, 0.4))
	ui.draw_string(font, b.position + Vector2(0, 20 * pk), "LEAVE", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, int(13 * pk), pale)
	# the stick and the button, where they always are
	var home := Vector2(152 * pk, sz.y - 110 * pk)
	var c := stick_c if stick_id != -99 else home
	var need_stick := phase in ["gather", "strike"]
	ui.draw_circle(c, 58 * pk, Color(0, 0, 0, 0.3))
	ui.draw_arc(c, 58 * pk, 0, TAU, 48, Color(pale, 0.8 if need_stick else 0.25), 2 * pk, true)
	ui.draw_circle(c + stick * 58 * pk, 24 * pk, Color(pale, 0.85 if need_stick else 0.35))
	var l := Vector2(sz.x - 120 * pk, sz.y - 85 * pk)
	var need_light := phase in ["charge", "climb", "intro"]
	ui.draw_circle(l, 38 * pk, Color(pale, 0.55 if holding else (0.25 if need_light else 0.1)))
	ui.draw_arc(l, 38 * pk, 0, TAU, 48, Color(pale, 0.9 if need_light else 0.25), 2.5 * pk, true)
	ui.draw_string(font, l + Vector2(-38, 5) * pk, "LIGHT", HORIZONTAL_ALIGNMENT_CENTER, 76 * pk, int(13 * pk), pale)
	match phase:
		"intro":
			_mid(sz.y * 0.36, "CALL THE STORM", 34, pale)
			_mid(sz.y * 0.36 + 28 * pk, "Three bolts. Press LIGHT to begin.", 15, pale)
		"gather":
			_mid(60 * pk, "TURN THE STICK IN CIRCLES", 17, pale)
			if t < 3.0 and round_i < ROUNDS.size():
				_mid(86 * pk, "%d of 3  ·  %s" % [round_i + 1, ROUNDS[round_i]["title"]], 13, Color(pale, 0.7))
			_draw_pace(c)
		"climb":
			_mid(60 * pk, "CLIMBERS!  TAP LIGHT", 17, Color(1.0, 0.75, 0.6))
		"charge":
			if not flashed:
				_mid(60 * pk, "WATCH THE SEA", 17, Color(pale, 0.8))
			else:
				_mid(60 * pk, "HOLD LIGHT  ·  LET GO WHEN THE RAIN REACHES YOU" if not holding else "HOLD...", 17, pale)
		"strike":
			_mid(60 * pk, "STEER THE BOLT INTO THE MAST" if round_i != 1 else "STEER BETWEEN THE TWO MASTS", 17, pale)
		"end":
			_mid(sz.y * 0.36, "%d SHIPS BURN" % burned.size(), 34, Color(1.0, 0.82, 0.5))
			if to_burn.is_empty() and t > 1.0:
				var a := _again_rect()
				ui.draw_rect(a, Color(0, 0, 0, 0.5))
				ui.draw_rect(a, Color(pale, 0.8), false, 2 * pk)
				ui.draw_string(font, a.position + Vector2(0, 30 * pk), "AGAIN", HORIZONTAL_ALIGNMENT_CENTER, a.size.x, int(18 * pk), pale)
	if word_t > 0.0:
		_mid(sz.y * 0.30, word, 28, Color(word_col, clampf(word_t / 0.4, 0, 1)))
	# the numbers being tried out
	var n := "round %d  %s\npace %.2f  (%.1f to %.1f)\ncloud %d%%\nlast release %+.2f s\nwindow %.2f s\npoints %.1f" % [round_i + 1, phase, pace, PACE_SLOW, PACE_FAST, int(cloud * 100), err, _window(), points]
	ui.draw_multiline_string(font, Vector2(46, 32) * pk, n, HORIZONTAL_ALIGNMENT_LEFT, 260 * pk, int(10 * pk), -1, Color(pale, 0.55))


func _draw_pace(c: Vector2) -> void:  # round the stick: how full the cloud is, and whether the pace is right
	var ok := pace >= PACE_SLOW and pace <= PACE_FAST
	var col := Color(0.75, 0.95, 0.8) if ok else (Color(1.0, 0.6, 0.5) if pace > PACE_FAST else Color(0.7, 0.7, 0.78))
	ui.draw_arc(c, 70 * pk, -PI * 0.5, -PI * 0.5 + TAU * maxf(cloud, 0.005), 64, col, 7 * pk, true)
	ui.draw_string(font, c + Vector2(-90, 96) * pk, "STEADY" if ok else ("TOO FAST" if pace > PACE_FAST else "FASTER"), HORIZONTAL_ALIGNMENT_CENTER, 180 * pk, int(13 * pk), col)


# ---------- the test: three players, all through the same thumbs as you ----------

var _bot_word := ""

func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/storm_%s_%s.png" % [shots, bot, name])


func _bot() -> void:
	var tag := "%s%d" % [phase, round_i + 1]
	if tag != _bot_word and t > (1.6 if phase in ["gather", "strike"] else 0.5) and (phase != "charge" or (flashed and t > ROUNDS[round_i]["gap"] * 0.85)):
		_bot_word = tag
		_shot(tag)
	if phase == "charge" and flashed and round_i == 0:
		for k in [0.35, 0.7, 0.93]:
			if t >= 3.0 * k and t - get_process_delta_time() < 3.0 * k:
				_shot("rain%d" % int(k * 100))
	match phase:
		"intro":
			if t > 1.0:
				_press()
				_release()
		"gather":
			var speed := 1.2 if bot == "good" else 2.6
			stick = Vector2.ZERO if bot == "idle" or (bot == "clumsy" and fmod(t, 3.0) > 1.2) else Vector2.from_angle(clock * TAU * speed)
		"climb":
			if bot == "good" and fmod(t, 0.5) < 0.05:
				_press()
			elif holding:
				_release()
		"charge":
			stick = Vector2.ZERO
			if bot == "idle" or not flashed:
				return
			if not holding and t < 0.3:
				_press()
			elif holding and t >= float(ROUNDS[round_i]["gap"]) + (0.0 if bot == "good" else -0.33):
				_release()
		"strike":
			stick = Vector2.ZERO
			if bot == "good":
				var to := 0.0
				for s in ROUNDS[round_i]["ships"]:
					to += SHIPS[s].x / ROUNDS[round_i]["ships"].size()
				for i in range(2, -1, -1):
					if not gaps[i]["done"]:
						to = gaps[i]["x"]
				stick = Vector2(clampf((to - bolt.x) / 4.0, -1, 1), 0)
			elif bot == "clumsy":
				stick = Vector2(sin(t * 1.3), 0)
		"end":
			if to_burn.is_empty() and t > 1.2:
				_bot_done()


func _bot_done() -> void:
	set_process(false)
	_shot("end")
	var close := 9.0
	for i in range(1, flash_times.size()):
		close = minf(close, flash_times[i] - flash_times[i - 1])
	print("STORM %s: %.0f s, rounds [round, grade, error, tries, gaps, hits] %s, knocked %d, points %.1f of %.0f, ships burned %d, closest flashes %.2f s" % [bot, clock, log_rows, knocked, points, most, burned.size(), close])
	var bad: Array = []
	if log_rows.size() != 3: bad.append("not three bolts")
	if burned.size() < 3 or burned.size() > 7: bad.append("ships burned %d" % burned.size())
	if close < 0.5: bad.append("flashes too close")
	if bot == "good" and (burned.size() != 7 or knocked != CLIMBERS): bad.append("a good player should burn 7 and knock off every climber")
	if bot == "idle" and burned.size() > 4: bad.append("doing nothing pays too well")
	for b in bad:
		print("STORM TEST FAILED: ", b)
	if bad.is_empty():
		print("STORM TEST PASSED")
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(0 if bad.is_empty() else 1)
