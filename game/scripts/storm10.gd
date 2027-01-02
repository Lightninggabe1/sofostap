extends Node3D
## CALL THE STORM: Chapter 10's lightning. Thor stands on the lighthouse's gallery with the Royalist fleet coming in. Nothing else in the game uses
## it yet. The rules are the ones first tried out in grey; what you see is harbour10.gd (places) and storm_fx.gd (weather, lightning, fire).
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
var sky_cloud: MeshInstance3D
var see_through := 1.0
var wound := 0.0  # the cloud as you see it, which never jumps
var turned := 0.0
var flick_at := Vector2.ZERO
var storm_sun: DirectionalLight3D
var moon: DirectionalLight3D
var thor: Node3D
var thor_arms: Array = []
var hammer: Node3D
var forks: Array = []
var hand_light: OmniLight3D
var climb_light: OmniLight3D  # picks the climbers out of the dark and touches nothing else
var bolt_light: OmniLight3D
var fire_lights: Array = []
var water_glow: Array = []
var corposant: Array = []  # St Elmo's fire: it burns on the masts the lightning wants
var chips: MultiMeshInstance3D
var spray: MultiMeshInstance3D
var burst_age := 9.0
var rain: MultiMeshInstance3D
var pour := 0.0
var shake := 0.0
var list := []  # how far each ship has gone over
var branches: Array = []
var struck_ships: Array = []
var stroke := 0.0  # the moment the whole channel lights up, dying away
var arcs: Array = []
var arc_t := 0.0
var jab := 0.0
var jab_at := Vector3.ZERO
var falling := {}
var rng := RandomNumberGenerator.new()
var heaviest := {}
var ended_at := 0.0
var ring: Node3D
var far_light: MeshInstance3D
var banks: Array = []
var bolt_mesh: ImmediateMesh
var bodies: Array = []
var ui: Control
var font: Font
var pk := 1.0
var stick_id := -99
var stick_c := Vector2.ZERO
var light_id := -99
var bot := ""
var shots := ""
var _angle := INF


func build() -> void:
	rng.seed = 11
	font = ThemeDB.fallback_font
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Harbour10.sky()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.56, 0.74)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.065, 0.072, 0.105)
	env.fog_density = 0.0014
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.rotation = Vector3(-0.62, 0.95, 0)
	moon.light_color = Color(0.66, 0.74, 1.0)
	moon.light_energy = 0.55
	add_child(moon)
	storm_sun = DirectionalLight3D.new()  # what a flash in the cloud does to everything under it
	storm_sun.rotation = Vector3(-1.05, 2.7, 0)
	storm_sun.light_color = BOLT
	storm_sun.light_specular = 0.2
	storm_sun.visible = false
	add_child(storm_sun)
	_places()
	_fleet()
	_weather()
	_players()
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.2
	cam.far = 3600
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


func _places() -> void:
	var sea := PlaneMesh.new()
	sea.size = Vector2(6000, 6000)
	StormFx.thing(self, sea, Harbour10.sea()).position = Vector3(0, 0, -300)
	Harbour10.stand(self, "lighthouse")
	# Hallow Harbour behind him, dark: everybody has gone. One lantern is left on the slip, and Snorlax is holding it
	var town := Node3D.new()
	town.position = Vector3(44, 1.4, 131.9)
	add_child(town)
	Harbour10.town(town, [])
	Harbour10.quayside(town, [])
	Harbour10.stand(town, "headland")
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = 2.6
	l.omni_range = 9.0
	l.position = Vector3(0, 1.3, -3.9)
	town.add_child(l)
	StormFx.glow(town, Color(1.0, 0.58, 0.24), 9.0).position = Vector3(0, 1.6, -4.4)
	StormFx.glow(town, Color(1.0, 0.86, 0.62), 2.0).position = Vector3(0, 1.6, -4.6)


func _fleet() -> void:
	for i in SHIPS.size():
		var big := _big(i)
		var s := Harbour10.stand(self, "warship", SHIPS[i], PI + 0.42 * sin(i * 2.4 + 0.6))
		s.scale = Vector3.ONE * big
		s.set_instance_shader_parameter("lamps", Vector4(1, 0, 0, 0))
		ships.append(s)
		list.append(0.0)
		fires.append(StormFx.fire(s, i * 0.137))
		var w := PlaneMesh.new()
		w.size = Vector2(22, 52)
		var f := StormFx.thing(self, w, StormFx.mat(StormFx.FOAM))
		f.position = SHIPS[i] + Vector3(0, 0.06, 0)
		f.rotation.y = s.rotation.y
		f.scale = s.scale
		f.translate_object_local(Vector3(0, 0, 12))
		(f.material_override as ShaderMaterial).set_shader_parameter("hull", Vector2(2.3, 20.0))
		var g := StormFx.glow(self, Color(0.52, 0.19, 0.045), 52.0 * big, true)
		g.position = SHIPS[i] + Vector3(0, 0.12, 3)
		g.visible = false
		water_glow.append(g)
		var c := StormFx.glow(s, Color(0.55, 0.46, 0.95), 5.0)
		c.position = Vector3(0, MAST, 0.3)
		c.visible = false
		corposant.append(c)
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.50, 0.20)
		l.omni_range = 34.0
		l.visible = false
		add_child(l)
		fire_lights.append(l)


func _big(i: int) -> float:
	return 1.5 if i == 3 else 1.0


func _mast(i: int) -> Vector3:
	return (ships[i] as Node3D).to_global(Vector3(0, MAST, 0.3))


func _weather() -> void:
	sky_cloud = StormFx.cloud(self)
	sky_cloud.position = Vector3(0, SKY + 14, -130)
	# the ring of rain: when it reaches the lighthouse, that is the thunder
	ring = Node3D.new()
	ring.visible = false
	add_child(ring)
	var wall := CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 1.0
	wall.cap_top = false
	wall.cap_bottom = false
	wall.radial_segments = 64
	wall.rings = 1
	for k in 2:
		var m := StormFx.mat(StormFx.CURTAIN)
		m.set_shader_parameter("layer", float(k))
		var w := StormFx.thing(ring, wall, m)
		w.scale = Vector3(1.0 + 0.07 * k, 1, 1.0 + 0.07 * k)
		w.sorting_offset = -200.0
	# far out: the flash that starts the count
	var far_mesh := ImmediateMesh.new()
	far_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var eye := Vector3(0, TOP, 0)
	var way := StormFx.crooked(Vector3(-78, 104, -330), Vector3(-66, 0, -336), 0.10, rng, 6)
	StormFx.ribbon(far_mesh, way, 7.0, 1.3, eye)
	for k in [14, 25, 38]:
		StormFx.ribbon(far_mesh, StormFx.crooked(way[k], way[k] + Vector3(rng.randf_range(-34, 34), -26, 0), 0.14, rng, 4), 4.0, 0.6, eye, true)
	far_mesh.surface_end()
	far_light = StormFx.thing(self, far_mesh, StormFx.mat(StormFx.BOLT))
	far_light.visible = false
	for i in 3:
		var q := QuadMesh.new()
		q.size = Vector2(264, 30)
		var b := StormFx.thing(self, q, StormFx.mat(StormFx.BANK))
		(b.material_override as ShaderMaterial).set_shader_parameter("half_gap", GAP_HALF)
		b.set_instance_shader_parameter("seed", i * 0.31)
		b.rotation.x = -0.5
		b.visible = false
		banks.append(b)
	bolt_mesh = ImmediateMesh.new()
	StormFx.thing(self, bolt_mesh, StormFx.mat(StormFx.BOLT)).extra_cull_margin = 500.0
	bolt_light = OmniLight3D.new()
	bolt_light.light_color = BOLT
	bolt_light.omni_range = 75.0
	bolt_light.visible = false
	add_child(bolt_light)
	chips = StormFx.burst(self, true)
	spray = StormFx.burst(self, false)
	var b := BoxMesh.new()
	b.size = Vector3(0.0045, 0.42, 0.0045)
	rain = Harbour10.drops(self, Harbour10.RAIN, b, 300)


func _players() -> void:
	thor = load("res://scripts/portraits.gd").make(load("res://scripts/toy.gd").KITS["thor"])
	thor.position = Vector3(0, TOP, -0.9)
	add_child(thor)
	thor_arms = thor.get_child(0).get_meta("arms")
	hammer = thor.find_child("PropHammer", true, false)  # it hangs at his side: here it has to go up with his arm
	hammer.reparent(thor_arms[1], false)
	hammer.position = Vector3(0.0, -0.17, -0.03)
	hand_light = OmniLight3D.new()
	hand_light.light_color = BOLT
	hand_light.omni_range = 7.0
	hand_light.light_specular = 0.1  # wet stone would throw it straight back at you
	hand_light.visible = false
	add_child(hand_light)
	for i in CLIMBERS:
		var b: Node3D = Trooper.make("tonkinese", 0, "melee", [0, 2, 4][i])
		b.visible = false
		add_child(b)
		for m in b.find_children("*", "VisualInstance3D", true, false):
			m.layers = 4
		bodies.append(b)
	climb_light = OmniLight3D.new()
	climb_light.light_color = BOLT
	climb_light.light_cull_mask = 4
	climb_light.omni_range = 8.0
	climb_light.position = Vector3(0.4, TOP + 1.9, -0.6)
	climb_light.visible = false
	add_child(climb_light)


func _hammer() -> Vector3:
	return hammer.to_global(Vector3(0, -0.16, 0))


func _home_cam(k: float) -> void:  # over the right shoulder, as everywhere else in the game
	var want := Transform3D(Basis.IDENTITY, Vector3(1.05, TOP + 1.75, 2.0)).looking_at(Vector3(1.0, TOP + 8.0 if phase == "gather" else TOP - 6.0, -40), Vector3.UP)
	if phase == "intro":  # before you begin: the light, the one who stands on it, and the harbour it is for
		var a := 0.05 * sin(clock * 0.25)
		want = Transform3D(Basis.IDENTITY, Vector3(-34.0 + 12.0 * a, TOP + 9.0, -24.0)).looking_at(Vector3(9.0, TOP - 3.0, 40.0), Vector3.UP)
	elif phase == "end":  # and after: what you have done to them
		want = Transform3D(Basis.IDENTITY, Vector3(1.25, TOP + 1.7 + minf(clock - ended_at, 9.0) * 0.03, 2.2)).looking_at(Vector3(0.9, TOP - 5.0, -40), Vector3.UP)
	cam.global_transform = cam.global_transform.interpolate_with(want, k)
	cam.fov = lerpf(cam.fov, {"intro": 44.0, "end": 40.0}.get(phase, 62.0), k)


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
			ended_at = clock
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
	if phase == "landed":
		_after(delta)
	elif phase != "strike":
		_home_cam(1.0 - exp(-(1.3 if phase == "end" else 3.0) * delta))
	_show(delta)
	ui.queue_redraw()


func _keys() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length(1.0)


## Everything that only has to look right: the sky turning, Thor, the ships on the swell, the light a flash throws.
func _show(delta: float) -> void:
	wound = lerpf(wound, 1.0 if phase in ["charge", "climb", "strike"] else cloud, 1.0 - exp(-1.6 * delta))
	turned = fposmod(turned + delta * (0.02 + 0.30 * wound), TAU)
	var m: ShaderMaterial = sky_cloud.material_override
	m.set_shader_parameter("turn", turned)
	m.set_shader_parameter("wind", wound)
	m.set_shader_parameter("flick", flash * 1.5)
	see_through = lerpf(see_through, 0.10 if phase in ["strike", "landed"] else 1.0, 1.0 - exp(-4.0 * delta))
	m.set_shader_parameter("solid", see_through)
	m.set_shader_parameter("flick_at", flick_at)
	storm_sun.visible = flash > 0.01
	storm_sun.light_energy = flash * 2.0
	env.ambient_light_energy = 0.45 + flash * 0.5
	pour = maxf(pour - delta * 0.8, 0.0)
	(rain.material_override as ShaderMaterial).set_shader_parameter("tone", Color(0.66, 0.73, 0.88, 0.22 + 0.30 * pour + 0.06 * wound))
	shake = maxf(shake - delta * 1.6, 0.0)
	cam.h_offset = shake * shake * 0.16 * sin(clock * 61.0)
	cam.v_offset = shake * shake * 0.16 * sin(clock * 47.0 + 1.0)
	# Thor: he breathes, leans into the wind, and lifts the hammer when you hold LIGHT
	var up := 1.0 if holding or phase in ["strike", "landed"] else 0.0
	jab = maxf(jab - delta * 3.2, 0.0)
	var a: Node3D = thor_arms[1]
	a.rotation.x = lerp_angle(a.rotation.x, 2.75 * up if jab <= 0.0 else 1.5, 1.0 - exp(-13.0 * delta))
	if phase == "gather":
		a.rotation.x = lerp_angle(a.rotation.x, 2.2 + 0.25 * stick.y, 1.0 - exp(-8.0 * delta))
		a.rotation.z = lerpf(a.rotation.z, 0.45 * stick.x, 1.0 - exp(-8.0 * delta))
	(thor_arms[0] as Node3D).rotation.x = 0.10 * sin(clock * 1.7)
	thor.rotation.x = -0.05 - 0.02 * sin(clock * 1.7)
	thor.scale.y = 1.0 + 0.012 * sin(clock * 1.7)
	_sparks(delta)
	for i in bodies.size():
		if falling.has(i):
			falling[i][0] += Vector3(0, -11.0, 0) * delta
			bodies[i].position += falling[i][0] * delta
			bodies[i].rotation.x += falling[i][1] * delta
			if bodies[i].position.y < TOP - 16.0:
				bodies[i].visible = false
				falling.erase(i)
	for i in ships.size():
		var s: Node3D = ships[i]
		list[i] = lerpf(list[i], 0.17 if burned.has(i) else 0.0, 1.0 - exp(-0.9 * delta))
		s.rotation.z = list[i] + 0.030 * sin(clock * 0.62 + i * 1.9)
		s.rotation.x = 0.022 * sin(clock * 0.81 + i * 2.7)
		s.position.y = 0.22 * sin(clock * 0.7 + i) - 3.2 * list[i]
		if burned.has(i):
			var g := minf((clock - burned[i]) / 1.3, 1.0)
			fires[i].set_instance_shader_parameter("grow", g)
			var f := 0.84 + 0.16 * sin(clock * 11.0 + i * 3.0) * sin(clock * 7.3 + i)
			s.set_instance_shader_parameter("lamps", Vector4(0.0, 1.5 * f, 0, 0))
			water_glow[i].material_override.albedo_color = Color(0.52, 0.19, 0.045) * g * f
			for l in fire_lights:
				if l.get_meta("ship", -1) == i:
					l.light_energy = 5.5 * g * f
	burst_age += delta
	for b in [chips, spray]:
		b.visible = b.visible and burst_age < 2.6
		b.set_instance_shader_parameter("age", burst_age)
	var tag := phase + str(round_i + 1)
	if bot != "":
		heaviest[tag] = maxi(heaviest.get(tag, 0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		heaviest["triangles"] = maxi(heaviest.get("triangles", 0), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))


## Small lightning: what gathers on the hammer while you hold, the jab that throws a climber off, and the masts answering as the bolt comes down.
func _sparks(delta: float) -> void:
	var at := _hammer()
	var held := clampf((clock - held_since) * 0.9, 0.0, 1.0) if holding and phase == "charge" and held_since >= 0.0 else 0.0
	climb_light.visible = phase == "climb"
	climb_light.light_energy = 8.0 + jab * 3.0
	hand_light.visible = held > 0.0
	hand_light.position = at + Vector3(0, 0.5, -0.5)
	hand_light.light_energy = held * (0.55 + 0.12 * sin(clock * 31.0))
	arc_t -= delta
	if arc_t <= 0.0:
		arc_t = 0.055
		arcs = []
		for k in int(1 + 4 * held) if held > 0.0 else 0:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-1, 1)).normalized()
			arcs.append([StormFx.crooked(at, at + d * rng.randf_range(0.25, 0.45 + 0.5 * held), 0.22, rng, 3), 0.055, 0.5 + 0.5 * held, true])
		if jab > 0.35:
			arcs.append([StormFx.crooked(at, jab_at, 0.16, rng, 4), 0.13, jab * 1.3, false])
		if phase == "strike":
			var near := clampf(1.0 - (bolt.y - MAST) / (SKY - MAST), 0.0, 1.0)
			for s in ROUNDS[round_i]["ships"]:
				var top := _mast(s)
				var tall := (2.5 + 9.0 * near) * _big(s)
				arcs.append([StormFx.crooked(top, top + Vector3(rng.randf_range(-1, 1), tall, rng.randf_range(-1, 1)), 0.13, rng, 4), 1.5, 0.45 + 0.5 * near, true])
			if t < 0.3:
				arcs.append([StormFx.crooked(at, Vector3(0, SKY + 4, -60), 0.08, rng, 6), 1.0, 1.0 - t / 0.3, false])
	for s in corposant.size():
		corposant[s].visible = phase == "strike" and ROUNDS[round_i]["ships"].has(s)
		if corposant[s].visible:
			corposant[s].scale = Vector3.ONE * (0.9 + 0.25 * sin(clock * 23.0 + s) * sin(clock * 9.0))
	if phase not in ["strike", "landed"]:
		bolt_mesh.clear_surfaces()
		if not arcs.is_empty():
			bolt_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			_draw_arcs()
			bolt_mesh.surface_end()


func _draw_arcs() -> void:
	for a in arcs:
		StormFx.ribbon(bolt_mesh, a[0], a[1], a[2], cam.global_position, a[3])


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
			continue
		left = true
		climb[i] += delta * 0.62
		bodies[i].visible = climb[i] > 0.0
		_haul(bodies[i], [-2.5, 0.8, 2.2][i], climb[i])  # where he can see them come
		if climb[i] > 1.5:  # he got to you: a shove, and the wind drops a little
			climb[i] = 9.0
			shake = 0.8
			_throw(i)
			_say("SHOVED", Color(1.0, 0.6, 0.5))
			SFX.play("hit")
	if not left:
		_go("charge")


## Hand over hand up the outside, over the rail, and at him. u: 0 below the floor, 1 on the rail, 1.5 in reach.
func _haul(b: Node3D, x: float, u: float) -> void:
	var way := [[0.0, -1.9, -3.20], [0.45, -0.80, -3.16], [0.8, -0.16, -3.00], [1.0, 0.34, -2.62], [1.25, 0.04, -2.05], [1.5, 0.0, -1.72]]
	for k in way.size() - 1:
		if u >= way[k][0] and u <= way[k + 1][0]:
			var f: float = (u - way[k][0]) / (way[k + 1][0] - way[k][0])
			b.position = Vector3(x * (1.0 - 0.35 * maxf(u - 1.0, 0.0) / 0.5), TOP + lerpf(way[k][1], way[k + 1][1], f), lerpf(way[k][2], way[k + 1][2], f) + 0.07 * x * x)
	b.rotation = Vector3(0.10 if u < 1.0 else -0.18, PI - 0.25 * x, 0.06 * sin(u * 22.0))
	var arms: Array = b.get_meta("arms")
	var legs: Array = b.get_meta("legs")
	for k in 2:
		var s := sin(u * 20.0 + PI * k)
		arms[k].rotation.x = 2.45 + 0.45 * s if u < 0.95 else 1.5 + 0.2 * s
		legs[k].rotation.x = 0.55 - 0.45 * s if u < 1.25 else 0.35 * s


func _throw(i: int) -> void:
	falling[i] = [Vector3(rng.randf_range(-1.2, 1.2), 2.6, -6.5), rng.randf_range(3.0, 5.0)]


func _swing() -> void:
	var best := -1
	for i in climb.size():
		if climb[i] > 0.45 and climb[i] < 5.0 and (best < 0 or climb[i] > climb[best]):
			best = i
	if best >= 0:
		climb[best] = 9.0
		knocked += 1
		jab = 1.0
		jab_at = bodies[best].position + Vector3(0, 0.7, 0)
		arc_t = 0.0
		_throw(best)
		SFX.play("hit_heavy")


func _charge() -> void:
	var r: Dictionary = ROUNDS[round_i]
	if not flashed:
		if t >= wait:
			flashed = true
			t = 0.0
			_flash(0.55)
			flick_at = Vector2(-74, -195)
			far_light.visible = true
			ring.visible = true
		return
	far_light.visible = t < 0.55
	far_light.set_instance_shader_parameter("dim", 1.0 if t < 0.14 else maxf(1.0 - (t - 0.14) / 0.4, 0.0) * 0.7)
	var k := clampf(t / float(r["gap"]), 0.0, 1.0)
	var rad := lerpf(330.0, 4.0, k)
	var tall := 62.0  # well over your head, so it rears up as it comes
	ring.scale = Vector3(rad, tall, rad)
	ring.position = Vector3(0, tall * 0.5, 0)
	ring.visible = k < 1.0
	if t >= r["gap"] and t - get_process_delta_time() < r["gap"]:
		pour = 1.0
		shake = 0.7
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
	branches = []
	forks = []
	struck_ships = []
	stroke = 0.0
	bolt_light.visible = true
	var mid := 0.0
	for s in ROUNDS[round_i]["ships"]:
		mid += SHIPS[s].x / ROUNDS[round_i]["ships"].size()
	for i in 3:  # the way down swings out to one side and back, and the last gap opens over the target
		var x: float = [mid + 20.0, mid - 15.0, mid][i] * (1.0 if round_i != 1 else 1.0)
		if round_i == 1:
			x = [mid - 22.0, mid + 14.0, mid][i]
		gaps.append({"x": x, "y": SKY - 28.0 - i * 24.0, "done": false})
		banks[i].visible = true
		banks[i].position = Vector3(x, gaps[i]["y"], z)


func _strike(delta: float) -> void:
	bolt_v = lerpf(bolt_v, stick.x * STEER[grade], 1.0 - exp(-9.0 * delta))
	bolt.x = clampf(bolt.x + bolt_v * delta, -60.0, 60.0)
	bolt.y -= (SKY - MAST) / FALL_SECS * delta
	if trail[trail.size() - 1].y - bolt.y > 2.2:
		trail.append(bolt + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (1.5 if trail.size() % 3 == 0 else 0.7))
		if trail.size() % 4 == 0:  # it feels its way down, and most of what it tries comes to nothing
			var side := 1.0 if rng.randf() > 0.5 else -1.0
			var from := trail[trail.size() - 1]
			branches.append([StormFx.crooked(from, from + Vector3(side * rng.randf_range(5, 15), -rng.randf_range(5, 14), rng.randf_range(-5, 5)), 0.17, rng, 4), clock])
	for g in gaps:
		if not g["done"] and bolt.y <= g["y"]:
			g["done"] = true
			if absf(bolt.x - g["x"]) <= GAP_HALF:
				clean += 1
			else:
				bolt_v *= 0.2
				SFX.play("hit", -8.0)
	for i in 3:
		banks[i].set_instance_shader_parameter("near", exp(-absf(bolt.y - gaps[i]["y"]) / 13.0))
		banks[i].set_instance_shader_parameter("bolt_x", bolt.x - gaps[i]["x"])
	bolt_light.position = bolt + Vector3(0, 1, 3)
	bolt_light.light_energy = 5.0 + 1.2 * sin(clock * 37.0)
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
	struck_ships = hit
	forks = []
	for s in hit:
		var to := _mast(s)
		var from := Vector3(bolt.x, to.y + (11.0 if fork else 5.0) + 1.0, bolt.z)
		for p in trail:
			if p.y > to.y + (11.0 if fork else 5.0):
				from = p
		var way := StormFx.crooked(from, to, 0.11, rng, 4)
		way.append(to - Vector3(0, 7.0 * _big(s), 0))  # and on down the mast
		forks.append(way)
	stroke = 1.0
	shake = 1.0
	burst_age = 0.0
	flick_at = Vector2(bolt.x, bolt.z + 130)
	var b: Node3D = spray if hit.is_empty() else chips
	b.visible = true
	b.position = Vector3(bolt.x, 0, bolt.z) if hit.is_empty() else _mast(hit[0]) - Vector3(0, 6.0 * _big(hit[0]), 0)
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
	bolt_light.visible = false
	for w in banks:
		w.visible = false
	cloud = 0.0
	round_i += 1
	_go("gather" if round_i < ROUNDS.size() else "end")
	round_i = mini(round_i, ROUNDS.size() - 1)


## The moment after: the channel fades from the outside in, and you go on down a little towards what you hit.
func _after(delta: float) -> void:
	stroke = maxf(stroke - delta * 1.5, 0.0)
	bolt_light.light_energy = 16.0 * stroke * stroke
	bolt_light.visible = stroke > 0.01
	_draw_bolt(struck_ships)
	for w in banks:
		w.set_instance_shader_parameter("near", stroke)
	var what := Vector3(bolt.x, 2.0, bolt.z) if struck_ships.is_empty() else (ships[struck_ships[0]] as Node3D).position.lerp((ships[struck_ships[-1]] as Node3D).position, 0.5) + Vector3(0, 6, 0)
	var far := 1.0 + 0.28 * (struck_ships.size() - 1) + (0.25 if round_i == 2 else 0.0)
	var at := Transform3D(Basis.IDENTITY, what + Vector3(3, 15, 37) * far).looking_at(what, Vector3.UP)
	cam.global_transform = cam.global_transform.interpolate_with(at, 1.0 - exp(-2.2 * delta))


func _draw_bolt(hit: Array) -> void:
	var eye := cam.global_position
	var landed := phase == "landed" or stroke > 0.0
	var wide: float = [2.3, 3.5, 5.0][grade] * (1.0 + 0.5 * stroke)
	var k := 1.7 * stroke if landed else 0.72
	bolt_mesh.clear_surfaces()
	if k <= 0.004:
		return
	bolt_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	var stop := -99.0  # where the main channel gives way to the fork, or to the mast
	for s in hit:
		stop = maxf(stop, _mast(s).y + (11.0 if hit.size() > 1 else 5.0))
	for p in trail:
		if p.y > stop:
			pts.append(p)
	if hit.is_empty():
		pts.append(bolt)
		if landed:
			pts.append(Vector3(bolt.x + 0.8, bolt.y * 0.5, bolt.z))
			pts.append(Vector3(bolt.x, 0, bolt.z))
	var bright := PackedFloat32Array()
	for i in pts.size():  # before it lands, the end that is moving is the bright one
		bright.append(k * (1.0 if landed else lerpf(0.45, 1.5, pow(float(i) / pts.size(), 4.0))) * (0.9 + 0.1 * sin(clock * 50.0 + i)))
	StormFx.ribbon(bolt_mesh, pts, wide, bright, eye)
	for b in branches:
		var old: float = clock - b[1]
		StormFx.ribbon(bolt_mesh, b[0], wide * 0.55, k * (stroke if landed else maxf(0.9 - old * 0.9, 0.16)), eye, true)
	for way in forks:
		StormFx.ribbon(bolt_mesh, way, wide * 0.85, k, eye)
	_draw_arcs()
	bolt_mesh.surface_end()


func _burn(i: int) -> void:
	if burned.has(i):
		return
	burned[i] = clock
	fires[i].visible = true
	water_glow[i].visible = true
	(ships[i] as MeshInstance3D).mesh = Harbour10.mesh("warship_hit")
	var l: OmniLight3D = fire_lights[(burned.size() - 1) % fire_lights.size()]  # three real lights at most: the newest fires have them
	l.set_meta("ship", i)
	l.visible = true
	l.position = SHIPS[i] + Vector3(0, 7.0 * _big(i), 4.0)


func _count_up() -> void:  # how well you called it decides how many of the others catch
	var want := clampi(3 + roundi(4.0 * points / maxf(most, 1.0)), 3, 7)
	for i in SHIPS.size():
		if burned.size() + to_burn.size() < want and not burned.has(i):
			to_burn.append(i)


func _burn_more() -> void:
	if not to_burn.is_empty() and t > 0.7:
		t = 0.0
		flick_at = Vector2(SHIPS[to_burn[0]].x, SHIPS[to_burn[0]].z + 130)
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
		ui.draw_rect(Rect2(Vector2.ZERO, sz), Color(BOLT, flash * 0.10))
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
			_mid(sz.y * 0.20, "CALL THE STORM", 34, pale)
			_mid(sz.y * 0.20 + 28 * pk, "Three bolts. Press LIGHT to begin.", 15, pale)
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
			_mid(sz.y * 0.24, "%d SHIPS BURN" % burned.size(), 34, Color(1.0, 0.82, 0.5))
			if to_burn.is_empty() and t > 1.0:
				var a := _again_rect()
				ui.draw_rect(a, Color(0, 0, 0, 0.5))
				ui.draw_rect(a, Color(pale, 0.8), false, 2 * pk)
				ui.draw_string(font, a.position + Vector2(0, 30 * pk), "AGAIN", HORIZONTAL_ALIGNMENT_CENTER, a.size.x, int(18 * pk), pale)
	if word_t > 0.0:
		_mid(sz.y * 0.30, word, 28, Color(word_col, clampf(word_t / 0.4, 0, 1)))
	if OS.get_environment("SOFO_STORMNUMBERS") == "":
		return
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
	print("STORM COST, most drawing calls in each part: ", heaviest)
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
