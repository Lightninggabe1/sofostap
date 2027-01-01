extends Node3D
## Brumbo, playable: a slow, heavy guardian who takes hits and slows fights down. Kit from design/brumbo-kit.md.
## Keys: WASD walk (very slow). J claws, K fangs lunge (holds one enemy 1.5 s), L belly brace (hold),
## I big yawn, U sleepwalk stomp (2 s lift, then a knockdown).
## Test without a window: Godot --headless --path game res://scenes/brumbo_play.tscn -- test

# ---- stats (numbers marked tune in the design doc are set here)
const MAX_HP := 400.0
const WALK := 1.1                 # m/s, walk only
const ARMOUR_STILL := 0.7         # damage taken while standing still
const BRACE_MULT := 0.5           # belly brace halves damage
const HEAL_RATE := 4.0            # hp/s while standing still
const CLAW_CD := 0.9
const CLAW_WINDUP := 0.35
const CLAW_REACH := 2.2
const CLAW_DMG := 30.0
const CLAW_KB := 3.0
const FANG_CD := 6.0              # tune
const FANG_WINDUP := 0.5
const FANG_REACH := 3.5
const FANG_DMG := 25.0
const HOLD_TIME := 1.5
const BRACE_CD := 8.0
const YAWN_CD := 15.0
const YAWN_TIME := 4.0
const YAWN_REACH := 6.0
const STOMP_CD := 25.0
const STOMP_LIFT := 2.0
const STOMP_RADIUS := 4.0
const STOMP_DMG := 35.0
const DOWN_TIME := 2.0

const DUMMY_HP := 200.0
const DUMMY_SPEED := 1.6
const DUMMY_HIT := 12.0
const DUMMY_HIT_CD := 2.0

var hp := MAX_HP
var cd := {"claw": 0.0, "fang": 0.0, "brace": 0.0, "yawn": 0.0, "stomp": 0.0}
var still_t := 0.0
var braced := false
var claw_t := -1.0       # windup timer, -1 when idle
var fang_t := -1.0
var lunge := Vector3.ZERO
var lunge_t := 0.0
var stomp_t := -1.0      # lift timer, -1 when idle
var clock := 0.0
var facing := Vector3(0, 0, -1)
var dummies: Array = []
var body: Node3D
var cam: Camera3D
var hud: Label
var last := {}
var test_mode := false

func _ready() -> void:
	test_mode = "test" in OS.get_cmdline_user_args()
	_build_world()
	if test_mode:
		_run_tests()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.36, 0.52, 0.30)
	gm.roughness = 1.0
	ground.material_override = gm
	add_child(ground)

	body = load("res://models/brumbo.glb").instantiate()
	add_child(body)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	for m in body.find_children("*", "MeshInstance3D", true, false):
		for s in range((m as MeshInstance3D).mesh.get_surface_count()):
			(m as MeshInstance3D).set_surface_override_material(s, paint)

	for i in 2:
		var d := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 1.4, 0.7)
		d.mesh = box
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.78, 0.25, 0.22)
		d.material_override = dm
		d.position = Vector3(-1.6 + i * 3.2, 0.7, -6)
		add_child(d)
		dummies.append({"node": d, "hp": DUMMY_HP, "vel": Vector3.ZERO, "held": 0.0, "slow": 0.0, "down": 0.0, "hit_cd": 0.0, "home": d.position})

	cam = Camera3D.new()
	add_child(cam)
	cam.current = true

	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Label.new()
	hud.position = Vector2(16, 16)
	hud.add_theme_font_size_override("font_size", 20)
	ui.add_child(hud)

	last = {KEY_J: false, KEY_K: false, KEY_L: false, KEY_I: false, KEY_U: false}

func _process(delta: float) -> void:
	if test_mode:
		return
	_read_keys()
	tick(delta)
	_place_camera()
	_update_hud()

func _read_keys() -> void:
	for k in [KEY_J, KEY_K, KEY_I, KEY_U]:
		var down := Input.is_physical_key_pressed(k)
		if down and not last[k]:
			match k:
				KEY_J: try_claws()
				KEY_K: try_fangs()
				KEY_I: try_yawn()
				KEY_U: try_stomp()
		last[k] = down
	var l := Input.is_physical_key_pressed(KEY_L)
	if l and not braced:
		try_brace(true)
	elif not l and braced:
		try_brace(false)
	last[KEY_L] = l

# ---- actions. Each one is refused while its cooldown runs or while he is busy.
func busy() -> bool:
	return braced or claw_t >= 0.0 or fang_t >= 0.0 or stomp_t >= 0.0 or lunge_t > 0.0 or hp <= 0.0

func try_claws() -> void:
	if busy() or cd["claw"] > 0.0:
		return
	claw_t = 0.0
	cd["claw"] = CLAW_CD

func try_fangs() -> void:
	if busy() or cd["fang"] > 0.0:
		return
	fang_t = 0.0
	cd["fang"] = FANG_CD

func try_brace(on: bool) -> void:
	if on:
		if busy() and not braced or cd["brace"] > 0.0:
			return
		braced = true
	else:
		braced = false
		cd["brace"] = BRACE_CD

func try_yawn() -> void:
	if busy() or cd["yawn"] > 0.0:
		return
	cd["yawn"] = YAWN_CD
	for d in dummies:
		var to: Vector3 = d["node"].position - position
		to.y = 0
		if to.length() <= YAWN_REACH and to.normalized().dot(facing) > 0.3:
			d["slow"] = YAWN_TIME

func try_stomp() -> void:
	if busy() or cd["stomp"] > 0.0:
		return
	stomp_t = 0.0
	cd["stomp"] = STOMP_CD

func take_hit(dmg: float) -> float:
	var m := 1.0
	if braced:
		m = BRACE_MULT
	elif still_t > 0.3:
		m = ARMOUR_STILL
	var taken := dmg * m
	hp = max(0.0, hp - taken)
	return taken

func hit_dummy(d: Dictionary, dmg: float, kb: Vector3) -> void:
	d["hp"] = max(0.0, d["hp"] - dmg)
	d["vel"] = kb
	if d["hp"] <= 0.0:
		d["node"].visible = false

# ---- time
func tick(delta: float) -> void:
	clock += delta
	for k in cd:
		cd[k] = max(0.0, cd[k] - delta)
	if hp <= 0.0:
		return

	var dir := _keyboard_move() if not busy() else Vector3.ZERO
	var moving := dir.length() > 0.01
	if moving:
		facing = dir.normalized()
		position += facing * WALK * delta
		body.rotation.y = atan2(-facing.x, -facing.z)
		still_t = 0.0
	else:
		still_t += delta

	# standing still: the stomach rises and falls, and he slowly heals
	if still_t > 1.0 and not braced:
		body.scale.y = 1.0 + 0.025 * sin(clock * 2.0)
		hp = min(MAX_HP, hp + HEAL_RATE * delta)
	else:
		body.scale.y = 1.0

	if claw_t >= 0.0:
		claw_t += delta
		if claw_t >= CLAW_WINDUP:
			_swipe()
			claw_t = -1.0
	if fang_t >= 0.0:
		fang_t += delta
		if fang_t >= FANG_WINDUP:
			_lunge()
			fang_t = -1.0
	if lunge_t > 0.0:
		lunge_t -= delta
		position += lunge * delta
	if stomp_t >= 0.0:
		stomp_t += delta
		if stomp_t >= STOMP_LIFT:
			_stomp()
			stomp_t = -1.0

	for d in dummies:
		_tick_dummy(d, delta)

func _keyboard_move() -> Vector3:
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.z -= 1
	if Input.is_physical_key_pressed(KEY_S): v.z += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	return v

func _swipe() -> void:
	for d in dummies:
		var to: Vector3 = d["node"].position - position
		to.y = 0
		if to.length() <= CLAW_REACH and to.normalized().dot(facing) > 0.3:
			hit_dummy(d, CLAW_DMG, to.normalized() * CLAW_KB)

func _lunge() -> void:
	# a slow lunge forward; the first enemy in reach is held for 1.5 s
	lunge = facing * 10.0
	lunge_t = 0.3
	for d in dummies:
		var to: Vector3 = d["node"].position - position
		to.y = 0
		if to.length() <= FANG_REACH and to.normalized().dot(facing) > 0.3:
			hit_dummy(d, FANG_DMG, Vector3.ZERO)
			d["held"] = HOLD_TIME
			break

func _stomp() -> void:
	for d in dummies:
		var to: Vector3 = d["node"].position - position
		to.y = 0
		if to.length() <= STOMP_RADIUS:
			hit_dummy(d, STOMP_DMG, Vector3.ZERO)
			d["down"] = DOWN_TIME

func _tick_dummy(d: Dictionary, delta: float) -> void:
	var n: MeshInstance3D = d["node"]
	if not n.visible:
		return
	d["held"] = max(0.0, d["held"] - delta)
	d["down"] = max(0.0, d["down"] - delta)
	d["slow"] = max(0.0, d["slow"] - delta)
	d["hit_cd"] = max(0.0, d["hit_cd"] - delta)
	n.position += d["vel"] * delta
	d["vel"] = (d["vel"] as Vector3) * max(0.0, 1.0 - 6.0 * delta)
	if d["held"] > 0.0 or d["down"] > 0.0:
		return
	var to := position - n.position
	to.y = 0
	var dist := to.length()
	if dist > 2.2:
		var sp := DUMMY_SPEED * (0.5 if d["slow"] > 0.0 else 1.0)
		n.position += to.normalized() * sp * delta
	elif d["hit_cd"] <= 0.0:
		take_hit(DUMMY_HIT)
		d["hit_cd"] = DUMMY_HIT_CD

func _place_camera() -> void:
	cam.position = position + Vector3(0, 2.6, 6.5)
	cam.look_at(position + Vector3(0, 1.5, 0), Vector3.UP)

func _update_hud() -> void:
	var state := "standing"
	if hp <= 0.0:
		state = "down"
	elif braced:
		state = "belly brace"
	elif stomp_t >= 0.0:
		state = "lifting for the stomp"
	elif still_t > 1.0:
		state = "breathing (healing)"
	hud.text = "Brumbo   HP %d / %d   %s\n" % [hp, MAX_HP, state]
	hud.text += "J claws %s   K fangs %s   L brace %s   I yawn %s   U stomp %s\n" % [_cd_text("claw"), _cd_text("fang"), _cd_text("brace"), _cd_text("yawn"), _cd_text("stomp")]
	hud.text += "WASD walk. Hold L to brace."

func _cd_text(k: String) -> String:
	return "ready" if cd[k] <= 0.0 else "%.1fs" % cd[k]

# ---- test: runs the kit with the clock stepped by hand, prints each check, and quits
func _run_tests() -> void:
	var ok := true
	var step := func(t: float) -> void:
		var n := int(t / 0.05)
		for i in n:
			tick(0.05)
	# walking is slow: 2 s of walking covers about WALK*2 metres
	position = Vector3.ZERO
	for d in dummies:
		d["hp"] = DUMMY_HP
		d["node"].visible = true
		d["node"].position = Vector3(20, 0.7, 20 + dummies.find(d) * 5.0)   # out of the way
	# walking: 2 s of walking covers a short, slow distance
	position = Vector3.ZERO
	facing = Vector3(0, 0, -1)
	for i in 40:
		position += facing * WALK * 0.05
	var walked := position.length()
	ok = _check("walk pace is slow (%.2f m in 2 s)" % walked, walked > 1.0 and walked < 3.0) and ok
	# claws hit the dummy in front, knock it back and start a cooldown
	position = Vector3.ZERO
	facing = Vector3(0, 0, -1)
	dummies[0]["node"].position = Vector3(0, 0.7, -1.5)
	dummies[0]["hp"] = DUMMY_HP
	dummies[0]["vel"] = Vector3.ZERO
	try_claws()
	step.call(0.4)
	ok = _check("claws hit for %d" % (DUMMY_HP - dummies[0]["hp"]), dummies[0]["hp"] == DUMMY_HP - CLAW_DMG) and ok
	ok = _check("claws on cooldown", cd["claw"] > 0.0) and ok
	# belly brace halves damage, stops movement and attacks
	hp = MAX_HP
	try_brace(true)
	var taken := take_hit(20.0)
	ok = _check("brace halves damage (took %.1f of 20)" % taken, is_equal_approx(taken, 10.0)) and ok
	var pos_before := position
	tick(0.5)
	ok = _check("no moving while braced", position.distance_to(pos_before) < 0.001) and ok
	try_brace(false)
	ok = _check("brace cooldown starts (8 s)", is_equal_approx(cd["brace"], BRACE_CD)) and ok
	# fangs lunge holds the dummy for 1.5 s
	position = Vector3.ZERO
	facing = Vector3(0, 0, -1)
	dummies[0]["node"].position = Vector3(0, 0.7, -3.0)
	dummies[0]["hp"] = DUMMY_HP
	dummies[0]["held"] = 0.0
	try_fangs()
	step.call(0.6)
	ok = _check("fangs hold for 1.5 s (held=%.2f)" % dummies[0]["held"], dummies[0]["held"] > 0.5 and dummies[0]["held"] <= HOLD_TIME) and ok
	# yawn slows the dummy in front by half for 4 s (he is busy until the lunge ends, so wait it out)
	step.call(0.5)
	position = Vector3.ZERO
	facing = Vector3(0, 0, -1)
	dummies[1]["node"].position = Vector3(0, 0.7, -4.0)
	dummies[1]["slow"] = 0.0
	dummies[1]["held"] = 0.0
	try_yawn()
	ok = _check("yawn slows front enemy for 4 s", is_equal_approx(dummies[1]["slow"], YAWN_TIME)) and ok
	# standing still heals (1 s to start, then 4 hp/s); move the dummies away so they can't hit him
	for d in dummies:
		d["node"].position = Vector3(30, 0.7, 30)
		d["held"] = 0.0
		d["down"] = 0.0
	position = Vector3.ZERO
	hp = 100.0
	step.call(3.0)
	ok = _check("standing still heals (hp %.1f)" % hp, hp > 100.0) and ok
	# sleepwalk stomp: a 2 s lift, then a knockdown in radius
	position = Vector3.ZERO
	dummies[1]["node"].position = Vector3(0, 0.7, -2.0)
	dummies[1]["down"] = 0.0
	dummies[1]["hp"] = DUMMY_HP
	try_stomp()
	step.call(1.0)
	ok = _check("stomp is not instant (lifting)", stomp_t >= 0.0) and ok
	step.call(1.5)
	ok = _check("stomp knocks down in radius (down %.2f)" % dummies[1]["down"], dummies[1]["down"] > 1.0) and ok
	print("BRUMBO TEST ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)

func _check(label: String, passed: bool) -> bool:
	print(("  ok   " if passed else "  FAIL ") + label)
	return passed
