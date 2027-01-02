extends Node3D
## Chapter 10, scene 2: The Last Ferry, sixteen shots. The harbour is models_src/harbour.py, put up by harbour10.gd; the citizens are
## citizen10.gd; Sheepy and Snorlax are themselves. The shots are in _first() and _second(),
## in film.gd's form. The town climbs away from the sea along +z, the ferry lies at the quay, and the black ships are far out at -z.

const WARM := Color(1.0, 0.72, 0.40)
const STEP_L := 1.5
const STEP_H := 0.22
const TOP_Z := 60.0
const ROOM := Vector3(200, 0, 0)
const KITCHEN := Vector3(300, 0, 0)
const FERRY := Vector3(0, 0, -8.2)
const STOOL := 0.42  # Wren stands on one to reach the window
const QUAY := -4.2  # the quay's edge


var main
var film: Film
var cam: Camera3D
var ui: Control
var font: Font
var pk := 1.0
var env: Environment
var half := 1
var card := ""
var card_t := 0.0
var over := false
var clock := 0.0

var windows: Array = []  # [house, its z], far to near, three to a house
var uphill: Array = []  # the houses on the terraces behind
var street_warm: OmniLight3D  # what all those windows add up to
var shades: MultiMeshInstance3D  # a soft dark patch under everybody
var splash: MultiMeshInstance3D
var wren_pane: MeshInstance3D
var ferry: Node3D
var aboard: Array = []
var crowd: Array = []
var bell: Node3D
var rope: MeshInstance3D
var mooring: MeshInstance3D
var gate: Node3D
var marrow: Citizen10
var tilda: Citizen10
var boy: Citizen10
var wren: Citizen10
var osk: Citizen10
var sisters: Array = []
var sheepy: Node3D
var snorlax: Node3D
var claw: Node3D
var bag: MeshInstance3D
var coat: MeshInstance3D
var worn: Node3D
var lantern: Node3D
var lamp: OmniLight3D
var holder: Callable  # where the lantern hangs from
var swing := Vector3.ZERO
var steam: Array = []
var door_light: OmniLight3D
var ferry_light: OmniLight3D
var gate_lamp: OmniLight3D
var gate_pane: MeshInstance3D
var street_lamp: OmniLight3D
var street_pane: MeshInstance3D
var rain: MultiMeshInstance3D
var engine: AudioStreamPlayer
var steps: AudioStreamPlayer
var engine_want := 0.0
var steps_want := 0.0
var solid: Array = []  # [AABB] of the walls, so the test can tell if the camera went through one

var shots_to := ""
var ran: Array = []
var bad: Array = []
var pictured := {}


# ---------- the grey harbour ----------

func _flat(c: Color) -> Material:  # far away: its own colour, whatever the light and the fog do
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = c
	return m


func _light(p: Node3D, at: Vector3, far: float, power: float, col := WARM) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = power
	l.omni_range = far
	l.position = at
	p.add_child(l)
	return l


func ground(z: float) -> float:
	return 0.0 if z < 6.0 else (floorf((minf(z, TOP_Z) - 6.0) / STEP_L) + 1.0) * STEP_H


func _stand(n: Node3D, x: float, z: float, yaw: float) -> void:
	n.position = Vector3(x, ground(z), z)
	n.rotation = Vector3(0, yaw, 0)


func _walk_to(n: Node3D, x: float, z: float) -> void:  # feet on the steps, without popping up each one
	var y := ground(z)
	if z > 6.0:
		y = lerpf(y, (z - 6.0) / STEP_L * STEP_H + STEP_H * 0.5, 0.6)
	n.position = Vector3(x, y, z)


func _toy(id: String) -> Node3D:
	var n: Node3D = load("res://scripts/portraits.gd").make(load("res://scripts/toy.gd").KITS[id])
	add_child(n)
	return n


func _part(n: Node3D, what: String):
	return n.get_child(0).get_meta(what)


func build() -> void:
	font = ThemeDB.fallback_font
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Harbour10.sky()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.56, 0.74)
	env.ambient_light_energy = 0.40
	env.fog_enabled = true
	env.fog_light_color = Color(0.065, 0.072, 0.105)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.62, PI - 0.75, 0)  # from the pale strip of sky over the sea, onto the town
	moon.light_color = Color(0.66, 0.74, 1.0)
	moon.light_energy = 0.50
	add_child(moon)
	_town()
	_quay()
	_kitchen()
	_wrens_room()
	_people()
	_rain()
	cam = Camera3D.new()
	cam.far = 500
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	layer.add_child(ui)
	engine = _loop("ferry_engine")
	steps = _loop("steps_crowd")
	SFX.music("")
	SFX.ambience("amb_rain")
	shots_to = OS.get_environment("SOFO_FILMTEST")
	film = Film.new()
	add_child(film)
	film.cut.connect(_on_cut)
	film.ended.connect(_on_ended)
	film.play(cam, _first())


func _loop(id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://audio/%s.wav" % id)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p


func _town() -> void:
	Harbour10.stand(self, "steps")
	Harbour10.stand(self, "hill")
	for k in range(8, -1, -1):  # far to near, so the windows come out in the order they light
		var z := 9.0 + k * 5.8
		for s in [-1.0, 1.0]:
			var kind: String = ["a", "b", "d", "c", "a", "d", "b", "c", "d"][(k + (4 if s > 0.0 else 0)) % 9]
			# its door is uphill, so a house on the right is a mirrored one
			var h := Harbour10.stand(self, "house_" + kind + ("r" if s > 0.0 else "l"), Vector3(s * 3.72, ground(z - 2.6), z), s * PI * 0.5)
			for i in 3:
				windows.append([h, z])
			solid.append(AABB(Vector3(3.72 if s > 0.0 else -7.52, -1, z - 2.85), Vector3(3.8, 15, 5.7)))
	var at := [[], [], [], []]  # the town on its terraces, looking at the sea
	for t in 4:
		for j in 6:
			for s in [-1, 1]:
				if (t * 5 + j * 3 + (1 if s > 0 else 0)) % 7 < 2:
					continue
				var turn := Basis(Vector3.UP, 0.06 * sin(t * 3.1 + j * 1.7 + s))
				at[(t + j * 2 + (1 if s > 0 else 0)) % 4].append(Transform3D(turn, Vector3(s * (11.8 + 6.1 * j + 0.5 * sin(j * 2.3 + t)), 1.15 + 1.9 * t, 17.6 + 11.5 * t + 0.6 * sin(j * 4.0))))
	for k in 4:
		uphill.append(Harbour10.row(self, ["house_al", "house_br", "house_cl", "house_dr"][k], at[k]))
	# Wren's house, at the head of the steps: its window looks down the whole street and out to sea
	var y := ground(TOP_Z)
	Harbour10.stand(self, "wren_house", Vector3(0, y, TOP_Z + 2.5))
	wren_pane = Harbour10.stand(self, "wren_window", Vector3(0, y + 4.7, TOP_Z + 2.5))
	solid.append(AABB(Vector3(-3.9, y, TOP_Z + 2.5), Vector3(7.8, 8, 5)))
	street_warm = _light(self, Vector3(0, ground(20) + 2.6, 20), 11.0, 1.1)


func _quay() -> void:
	Harbour10.stand(self, "quay")
	for x in [-12.65, -22.7, 12.65, 22.7]:
		Harbour10.stand(self, "warehouse", Vector3(x, 0, 5.5))
		solid.append(AABB(Vector3(x - 5, -1, 5.5), Vector3(10, 10, 8)))
	Harbour10.stand(self, "crane", Vector3(-15.5, 0, -0.15))
	Harbour10.stand(self, "seawall", Vector3(0, -0.6, 0))
	Harbour10.stand(self, "stall", Vector3(-7.4, 0, 2.9), 0.10)
	Harbour10.stand(self, "stall", Vector3(8.2, 0, 2.7), -0.14)
	Harbour10.stand(self, "fishboxes", Vector3(-5.1, 0, 2.5), 0.4)
	Harbour10.stand(self, "fishboxes", Vector3(5.6, 0, 1.6), 2.2)
	Harbour10.stand(self, "fishboxes", Vector3(-9.6, 0, 1.9), 1.3)
	Harbour10.stand(self, "creels", Vector3(-6.6, 0, -2.2), 0.15)
	Harbour10.stand(self, "creels", Vector3(5.4, 0, -2.3), -0.2)
	Harbour10.stand(self, "drums", Vector3(-8.6, 0, 4.6), 0.3)
	Harbour10.stand(self, "drums", Vector3(6.3, 0, 4.9), 1.9)
	var car := Street.stand(self, "saloon", Color(0.10, 0.13, 0.16))
	car.position = Vector3(-10.8, 0, 3.6)
	car.rotation.y = 0.35
	# the sea, and the black ships on it
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1000, 640)
	sea.mesh = pm
	sea.material_override = Harbour10.sea()
	sea.position = Vector3(0, -1.4, QUAY - 319.9)
	add_child(sea)
	var fleet: Array = []
	for k in 21:
		var turn := Basis(Vector3.UP, (1.0 if k % 3 else -1.0) * (1.15 + 0.25 * sin(k * 2.9))).scaled(Vector3.ONE * (1.0 + 0.25 * sin(k * 1.9)))
		fleet.append(Transform3D(turn, Vector3((k - 10) * 21.0 + sin(k * 2.3) * 6.0, -1.4, -235.0 - 22.0 * absf(sin(k * 1.7)))))
	Harbour10.row(self, "ship", fleet, _flat(Color(0.030, 0.034, 0.050)))
	# the ferry: everything on it is its child, so it can leave
	ferry = Node3D.new()
	ferry.position = FERRY
	add_child(ferry)
	_on(Harbour10.stand(ferry, "ferry"), true)
	bell = Harbour10.stand(ferry, "bell", Vector3(2.4, 2.42, 2.2))
	rope = Harbour10.stand(ferry, "rope", Vector3(2.4, 1.62, 2.2))
	ferry_light = _light(ferry, Vector3(0.5, 2.7, 1.6), 8.5, 2.6)
	# the slip: gangway, gate posts, the gate Sheepy holds, a lamp, and the iron post the rope goes round
	Harbour10.stand(self, "gangway", Vector3(0, 0, QUAY - 0.45))
	for s in [-1.0, 1.0]:
		Harbour10.stand(self, "gatepost", Vector3(s * 1.35, 0, -3.3))
	gate = Harbour10.stand(self, "gate", Vector3(-1.35, 0, -3.3), -1.9)
	gate_pane = Harbour10.stand(self, "lamppost", Vector3(-2.4, 0, -3.2))
	gate_lamp = _light(self, Vector3(-2.15, 3.0, -2.9), 9.0, 2.8)
	street_pane = Harbour10.stand(self, "lamppost", Vector3(-3.35, ground(27.0), 27))
	street_lamp = _light(self, Vector3(-3.0, ground(27.0) + 2.9, 27), 8.5, 2.4)
	Harbour10.stand(self, "bollard", Vector3(1.66, 0, -3.72))
	mooring = Harbour10.stand(self, "mooring", Vector3(1.66, 0.40, -4.52))
	mooring.rotation.x = -0.10


func _kitchen() -> void:
	var k := Node3D.new()
	k.position = KITCHEN
	add_child(k)
	_on(Harbour10.stand(k, "kitchen", Vector3.ZERO, 0.0, false), true)
	for x in [-0.38, 0.34]:
		for i in 4:
			var q := QuadMesh.new()
			q.size = Vector2(0.15, 0.24)
			var s := MeshInstance3D.new()
			s.mesh = q
			var sm := StandardMaterial3D.new()
			sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			sm.albedo_texture = _puff()
			s.material_override = sm
			k.add_child(s)
			steam.append([s, Vector3(x, 0.88, 0.25), i / 4.0 + x])
	_light(k, Vector3(-0.1, 1.88, 0.2), 4.8, 1.5)


func _puff() -> Texture2D:  # a soft round edge
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t


func _wrens_room() -> void:
	var k := Node3D.new()
	k.position = ROOM
	add_child(k)
	Harbour10.stand(k, "room", Vector3.ZERO, 0.0, false)
	door_light = _light(k, Vector3(0.3, 2.3, 6.6), 4.2, 0.9, Color(0.62, 0.72, 1.0))


func _rain() -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.0045, 0.42, 0.0045)
	rain = Harbour10.drops(self, Harbour10.RAIN, b, 300)
	var q := PlaneMesh.new()
	q.size = Vector2(0.13, 0.13)
	splash = Harbour10.drops(self, Harbour10.SPLASH, q, 110)
	# a soft dark patch under everybody, so they stand on the ground
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	mm.mesh = p
	mm.instance_count = 48
	shades = MultiMeshInstance3D.new()
	shades.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0, 0.62)
	m.albedo_texture = _puff()
	m.render_priority = -1
	shades.material_override = m
	shades.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	add_child(shades)


func _shade_everybody() -> void:
	var k := 0
	for n in crowd + aboard + sisters + [tilda, boy, wren, osk, marrow, sheepy, snorlax]:
		if not n.is_visible_in_tree() or k >= 48:
			continue
		var wide: float = n.tall * (0.95 if n.fours else 0.72) if n is Citizen10 else (0.95 if n == sheepy else 1.25)
		var g: Vector3 = n.global_position
		shades.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), Vector3(g.x, maxf(g.y, 0.0) + 0.035, g.z)))
		k += 1
	shades.multimesh.visible_instance_count = k


## One of the crowd: most come from nowhere but Moonlit (a newt under its own toadstool, a lion with a dandelion's mane, a mole with a shell).
func _somebody(k: int, r: RandomNumberGenerator, stands := false) -> Citizen10:
	var who: String = ["newt", "ram", "seedlion", "fernfox", "mole", "hare", "inkcrow", "owl", "newt", "hare"][k % 10]
	var coat: Color = [Color(0.17, 0.22, 0.31), Color(0.36, 0.16, 0.14), Color(0.22, 0.29, 0.21), Color(0.44, 0.35, 0.17), Color(0.22, 0.20, 0.24), Color(0.30, 0.35, 0.37)][(k * 5 + 1) % 6]
	var size: Array = {"newt": [0.85, 1.05], "ram": [0.95, 1.20], "seedlion": [1.15, 1.40], "fernfox": [0.85, 1.05], "mole": [0.75, 0.90], "hare": [0.95, 1.20], "inkcrow": [0.80, 0.95], "owl": [0.95, 1.25]}[who]
	var h := r.randf_range(size[0], size[1]) if k % 9 != 1 else 1.60  # now and then somebody as big as William
	return Citizen10.new(who, h, coat, k / 3, stands)


func _people() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for k in 20:
		var p := _somebody(k, r)
		add_child(p)
		if k % 2 == 0 and not p.fours:
			Harbour10.stand(p.arms[0], "suitcase", Vector3(0, -0.50, -0.10))
		crowd.append(p)
	for k in 13:
		var p := _somebody(k + 3, r, true)
		ferry.add_child(p)
		p.position = Vector3(-1.3 + (k % 7) * 1.25 + r.randf_range(-0.2, 0.2), 0, -2.2 + floorf(k / 7.0) * 1.1 + r.randf_range(-0.2, 0.2))
		p.rotation.y = PI + r.randf_range(-0.6, 0.6)
		aboard.append(p)
	marrow = Citizen10.new("marrow", 1.45)
	ferry.add_child(marrow)
	# Tilda's family: the same bird three times over, and their tails stand up like a real wren's
	tilda = Citizen10.new("tilda", 1.25)
	ferry.add_child(tilda)
	boy = Citizen10.new("boy", 0.90)
	ferry.add_child(boy)
	wren = Citizen10.new("wren", 0.72)
	add_child(wren)
	worn = wren.wear("raincoat", Color(0.56, 0.40, 0.11))  # the little coat, once it is on
	osk = Citizen10.new("osk", 1.72)
	add_child(osk)
	for k in 2:
		var s := Citizen10.new(["sister_a", "sister_b"][k], 1.02 - 0.06 * k)
		add_child(s)
		sisters.append(s)
	sheepy = _toy("sheepy")
	snorlax = _toy("snorlax")
	claw = Node3D.new()
	claw.position = Vector3(0.045, -0.185, -0.235)
	(_part(snorlax, "arms")[1] as Node3D).add_child(claw)
	bag = Harbour10.stand(self, "duffel")
	coat = Harbour10.stand(self, "little_coat")
	lantern = Harbour10.stand(self, "lantern", Vector3.ZERO, 0.0, false)
	_on(lantern, true)
	_on(Harbour10.stand(lantern, "flame", Vector3(0, -0.225, 0), 0.0, false), true)
	lamp = _light(lantern, Vector3(0, -0.2, 0), 5.5, 1.7)


# ---------- who is where ----------

func _hide_all() -> void:
	for n in crowd + aboard + sisters + [tilda, boy, wren, osk, sheepy, snorlax, bag, coat, lantern, worn]:
		n.visible = false
	ferry.position = FERRY
	rain.visible = true
	street_warm.position = Vector3(0, ground(20) + 2.6, 20)
	lamp.light_energy = 1.7
	lamp.omni_range = 5.5
	engine_want = 0.0
	steps_want = 0.0
	mooring.visible = true
	_lamps(true, true)


func _lamps(gate_on: bool, street_on: bool) -> void:
	gate_lamp.visible = gate_on
	_on(gate_pane, gate_on)
	street_lamp.visible = street_on
	_on(street_pane, street_on)


func _on(m: GeometryInstance3D, on: bool) -> void:
	m.set_instance_shader_parameter("lamps", Vector4.ONE if on else Vector4.ZERO)


func _windows(on: int) -> void:  # how many are lit, counting from the far end
	var from := 999.0
	for k in range(0, windows.size(), 3):
		var l := Vector4.ZERO
		for i in 3:
			l[i] = 1.0 if k + i < on else 0.0
		if l.x > 0.0:
			from = windows[k][1] - 2.9
		windows[k][0].set_instance_shader_parameter("lamps", l)
	for k in uphill.size():
		uphill[k].set_instance_shader_parameter("lamps", [Vector4(1, 0, 1, 0), Vector4(0, 1, 0, 0), Vector4(1, 1, 0, 0), Vector4(0, 0, 1, 0)][k] if on > 54 else Vector4.ZERO)
	Harbour10.mat().set_shader_parameter("lit_from", from)
	street_warm.visible = on > 20


func _marrow_at_bell() -> void:
	marrow.visible = true
	marrow.position = Vector3(2.84, 0, 2.52)
	marrow.rotation.y = PI * 0.5
	marrow.reach = [0.0, 2.10]
	marrow.gaze = null
	marrow.nod = 0.0


func _ring(t: float, pull: float) -> void:  # the rope goes down, the bell swings and settles
	var d := t - pull
	var k := clampf(d / 0.35, 0.0, 1.0) * clampf(1.0 - (d - 0.5) / 0.7, 0.0, 1.0) if d > 0.0 else 0.0
	marrow.reach[1] = 2.10 - 0.36 * k
	rope.position.y = 1.62 - 0.13 * k
	bell.rotation.z = 0.5 * sin(maxf(d - 0.1, 0.0) * 5.2) * exp(-maxf(d, 0.0) * 0.55) if d > 0.1 else 0.0


func _crowd(from: float, apart: float) -> void:
	for k in crowd.size():
		crowd[k].visible = true
		crowd[k].set_meta("x", sin(k * 2.4) * 2.5)
		crowd[k].set_meta("z", from + k * apart + 0.5 * sin(k * 5.1))
		crowd[k].set_meta("v", 1.0 + 0.16 * sin(k * 3.7))
		_stand(crowd[k], crowd[k].get_meta("x"), crowd[k].get_meta("z"), 0.0)


func _crowd_goes(t: float, stop := -99.0) -> void:
	for p in crowd:
		_walk_to(p, p.get_meta("x"), maxf(p.get_meta("z") - t * p.get_meta("v"), stop + absf(p.get_meta("x")) * 0.4))


func _everyone_aboard() -> void:
	_hide_all()
	_windows(0)
	_lamps(true, false)
	_on(wren_pane, true)
	for p in aboard:
		p.visible = true
	for n in [tilda, boy]:
		n.visible = true
	marrow.visible = true
	marrow.position = Vector3(2.0, 0, 2.5)
	marrow.rotation.y = PI
	marrow.reach = [0.0, 0.0]
	marrow.gaze = null
	tilda.position = Vector3(-1.5, 0, 1.55)
	tilda.rotation.y = PI * 0.72
	tilda.reach = [0.0, 0.0]
	tilda.gaze = null
	boy.position = Vector3(-1.95, 0, 2.25)
	boy.rotation.y = 0.35
	boy.gaze = tilda
	gate.rotation.y = -1.9


func _in_room() -> void:
	_everyone_aboard()
	rain.visible = false
	wren.visible = true
	wren.position = ROOM + Vector3(0, STOOL, 0.55)
	wren.rotation.y = 0.0
	wren.gaze = null
	wren.nod = 0.0
	wren.reach = [0.0, 1.75]
	lantern.visible = true
	holder = func(): return wren.hand(1) + Vector3(0, 0.02, 0)
	lamp.light_energy = 1.5
	lamp.omni_range = 4.6
	snorlax.visible = true
	snorlax.position = ROOM + Vector3(0, 0, 6.4)
	snorlax.rotation = Vector3.ZERO
	_snor_arm(0.0, 0.0)


func _snor_arm(l: float, r: float) -> void:
	var a: Array = _part(snorlax, "arms")
	a[0].rotation.x = l
	a[1].rotation.x = r


func _kneel(k: float) -> void:  # down on his knees: his eyes come level with Wren's
	snorlax.position.y = -0.32 * k
	snorlax.rotation.x = -0.10 * k


func _ease(t: float, from: float, secs: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / secs, 0.0, 1.0))


# ---------- the sixteen shots ----------

func _first() -> Array:
	var out: Array = []
	out.append({"n": 1, "secs": 5.2, "a": [Vector3(1.75, 1.30, -4.55), Vector3(2.25, 1.15, -6.0)], "b": [Vector3(1.70, 1.40, -4.45), Vector3(2.46, 1.84, -6.0)], "fov": [10.5, 38.0], "dark": [1.4, 0.0],
		"see": [rope],
		"start": func():
			_hide_all()
			_windows(0)
			_on(wren_pane, false)
			_marrow_at_bell(),
		"act": func(t, _u): _ring(t, 2.5),
		"cues": [[2.75, "harbour_bell", 0.0]]})
	out.append({"n": 2, "secs": 6.5, "a": [Vector3(0.6, 4.0, 7.2), Vector3(-0.1, 6.0, 40)], "b": [Vector3(0.4, 3.5, 6.6), Vector3(-0.1, 5.2, 40)], "fov": 50.0,
		"see": [windows[20][0], windows[45][0], crowd[4]],
		"start": func():
			_hide_all()
			_marrow_at_bell()
			steps_want = 0.5
			_crowd(20.0, 2.1),
		"act": func(t, _u):
			var on := mini(int(pow(clampf(t / 4.6, 0.0, 1.0), 1.25) * windows.size()), windows.size())
			if on > 0 and on % 5 == 0:
				SFX.play("shutter", -16.0 + on * 0.16, 0.12, 0.2)
			_windows(on)
			_on(wren_pane, t > 0.3)
			for p in crowd:
				p.visible = t > 0.6 + (58.0 - p.get_meta("z")) * 0.06
			_crowd_goes(maxf(t - 1.0, 0.0)),
		"cues": [[0.9, "harbour_bell", -7.0], [4.6, "harbour_bell", -7.0]]})
	out.append({"n": 3, "secs": 4.6, "a": [KITCHEN + Vector3(-1.15, 1.45, -1.9), KITCHEN + Vector3(0.15, 0.72, 0.4)], "b": [KITCHEN + Vector3(-0.85, 1.32, -1.45), KITCHEN + Vector3(0.25, 0.72, 0.5)], "fov": 46.0,
		"start": func():
			_hide_all()
			rain.visible = false
			steps_want = 0.16,
		"cues": [[1.8, "harbour_bell", -15.0]]})
	out.append({"n": 4, "secs": 7.0, "hand": 1.6, "fov": [40.0, 30.0], "on": sisters[0], "a": [Vector3(0.33, 0.86, -2.0), Vector3(0.23, 0.80, 0)], "b": [Vector3(0.40, 0.58, -1.30), Vector3(0.22, 0.36, 0)],
		"see": [sisters[0], sisters[1]],
		"start": func():
			_hide_all()
			_windows(99)
			steps_want = 1.0
			_crowd(18.5, 1.15)
			for p in crowd:  # the sisters have the middle of the steps
				var x: float = p.get_meta("x")
				p.set_meta("x", x + (1.15 if x > 0.0 else -1.15) * (1.0 - absf(x) / 3.4))
			for k in 2:
				sisters[k].visible = true
				_stand(sisters[k], 0.46 * k - 0.23, 30.0, 0.0)
				sisters[k].reach = [0.0, 0.30] if k == 0 else [0.30, 0.0],
		"act": func(t, _u):
			street_warm.position = Vector3(-2.7, sisters[0].position.y + 1.9, sisters[0].position.z - 1.3)  # from the windows they pass
			for k in 2:
				_walk_to(sisters[k], 0.46 * k - 0.23, 30.0 - t * 0.85)
				(sisters[k].arms[1 - k] as Node3D).rotation.z = (0.34 if k == 0 else -0.34)
				sisters[k].gaze = sisters[1 - k] if t > 1.2 + k * 0.7 and t < 3.4 else null
			_crowd_goes(t),
		"cues": [[3.2, "harbour_bell", -9.0]]})
	out.append({"n": 5, "secs": 5.6, "hand": 0.8, "a": [Vector3(2.3, 1.20, -1.75), Vector3(-0.75, 0.92, -2.15)], "b": [Vector3(2.0, 1.15, -1.85), Vector3(-0.75, 0.96, -2.15)], "fov": 38.0,
		"see": [sheepy, osk],
		"start": func():
			_at_the_gate()
			_stand(osk, -0.45, 0.9, 0.0),
		"act": func(t, _u):
			_walk_to(osk, -0.45, lerpf(0.9, -1.35, _ease(t, 0.0, 1.9)))
			_carry_osk()
			osk.gaze = _part(sheepy, "head")
			_crowd_goes(t * 0.5, 1.2),
		"say": [[2.5, "OSK", "They came here for you.", 2.7]]})
	out.append({"n": 6, "secs": 3.4, "a": [Vector3(-0.62, 0.98, -1.62), Vector3(-0.98, 0.80, -3.0)], "b": [Vector3(-0.66, 0.96, -1.78), Vector3(-0.98, 0.80, -3.0)], "fov": 34.0,
		"see": [sheepy],
		"start": func():
			_at_the_gate()
			steps_want = 0.15
			_stand(osk, -0.45, -1.35, 0.0)
			_carry_osk(),
		"act": func(t, _u):
			_carry_osk()
			osk.visible = false  # he is where the camera is
			bag.visible = false
			(_part(sheepy, "head") as Node3D).rotation = Vector3(lerpf(0.16, -0.20, _ease(t, 1.5, 0.7)), lerpf(0.0, -0.32, _ease(t, 1.5, 0.7)), 0)})
	out.append({"n": 6, "secs": 5.4, "a": [Vector3(2.5, 1.35, -0.1), Vector3(-0.50, 0.72, -2.3)], "b": [Vector3(1.9, 1.40, -0.2), Vector3(-0.15, 0.72, -4.6)], "fov": [44.0, 40.0], "hand": 0.5,
		"see": [sheepy, osk, bag],
		"start": func():
			_at_the_gate()
			_stand(osk, -0.45, -1.35, 0.0)
			_carry_osk(),
		"act": func(t, _u): _takes_the_bag(t)})
	out.append({"n": 7, "secs": 5.6, "a": [Vector3(-1.5, 1.75, -5.3), Vector3(0.1, 1.5, 8)], "b": [Vector3(0.52, 1.32, -4.35), Vector3(0.42, 1.06, 1.5)], "fov": [44.0, 60.0],
		"see": [sheepy, crowd[6]],
		"start": func():
			_hide_all()
			_windows(99)
			steps_want = 0.9
			_crowd(6.0, 2.0)
			for p in crowd:
				var x: float = p.get_meta("x")
				p.set_meta("x", x + (0.9 if x > 0.0 else -0.9) * (1.0 - absf(x) / 3.4))
			sheepy.visible = true
			_stand(sheepy, 0.0, -2.35, PI)
			_marrow_at_bell(),
		"act": func(t, _u):
			_crowd_goes(t * 0.9, 0.9)
			_ring(t, 0.2),
		"cues": [[0.4, "harbour_bell", -3.0]],
		"say": [[2.0, "MARROW", "Ten minutes. No more.", 2.8]]})
	return out


func _at_the_gate() -> void:
	_hide_all()
	_windows(99)
	steps_want = 0.6
	engine_want = 0.25
	_crowd(3.4, 1.1)
	_marrow_at_bell()
	sheepy.visible = true
	_stand(sheepy, -0.98, -3.0, PI)
	osk.visible = true
	osk.reach = [0.0, 0.0]
	osk.gaze = _part(sheepy, "head")
	bag.visible = true
	bag.rotation = Vector3.ZERO


func _carry_osk() -> void:
	bag.position = osk.hand(1) + Vector3(0.0, -0.20, 0)


func _takes_the_bag(t: float) -> void:
	var there := Vector3(0.02, 0, -1.95)
	var ramp := Vector3(0.05, 0, -3.4)
	var on_board := Vector3(0.35, 0.05, -6.4)
	var p := Vector3(-0.98, 0, -3.0).lerp(there, _ease(t, 0.3, 1.1))
	var yaw := lerpf(PI, PI + 0.55, _ease(t, 0.2, 0.5))
	if t > 2.3:
		p = there.lerp(ramp, clampf((t - 2.3) / 1.1, 0.0, 1.0)) if t < 3.4 else ramp.lerp(on_board, clampf((t - 3.4) / 2.0, 0.0, 1.0))
		yaw = lerpf(PI + 0.55, TAU, _ease(t, 1.9, 0.6))
	sheepy.position = p
	sheepy.rotation.y = yaw
	var up := _ease(t, 1.4, 0.45)
	var arms: Array = _part(sheepy, "arms")
	for a in arms:
		a.rotation.x = 1.25 * up
	var mine := sheepy.global_transform * Vector3(0, 0.50, -0.34)
	_carry_osk()
	bag.position = bag.position.lerp(mine, up)
	bag.rotation = Vector3(0, yaw + PI * 0.5 * up, 0)
	osk.gaze = _part(sheepy, "head")
	osk.rotation.y = lerp_angle(0.0, -0.25, _ease(t, 2.6, 1.0))
	_crowd_goes(0.0)


func _second() -> Array:
	var out: Array = []
	var spot := Vector3(-1.05, 0, 2.45)  # beside the boy: where Wren should be standing
	out.append({"n": 8, "secs": 6.6, "on": ferry, "a": [Vector3(0.9, 1.15, 3.9), Vector3(-1.5, 0.78, 1.9)], "b": [Vector3(0.55, 1.08, 3.7), Vector3(-1.45, 0.78, 1.95)], "fov": [38.0, 32.0], "hand": 0.8, "dark": [0.5, 0.0],
		"see": [tilda, boy],
		"start": func():
			_everyone_aboard()
			engine_want = 1.0,
		"act": func(t, _u):
			var on_boy: bool = (t > 0.7 and t < 1.7) or (t > 3.9 and t < 4.9)
			var on_gap: bool = (t >= 1.7 and t < 3.4) or t >= 4.9
			tilda.gaze = boy if on_boy else ((ferry.global_transform * (spot + Vector3(0, 0.5, 0))) if on_gap else null)
			tilda.rotation.y = lerp_angle(tilda.rotation.y, PI * 0.78 if on_boy else (PI * 1.14 if on_gap else PI * 0.9), 0.12)
			tilda.reach = [0.0, 0.95 if on_boy or on_gap else 0.0]
			if t > 5.6:
				tilda.reach = [0.0, 0.0]})
	out.append({"n": 9, "secs": 3.8, "a": [Vector3(-0.35, 0.80, -4.95), Vector3(-1.22, 0.56, -6.3)], "b": [Vector3(-0.45, 0.66, -5.10), Vector3(-1.22, 0.44, -6.3)], "fov": 27.0,
		"see": [coat],
		"start": func():
			_everyone_aboard()
			tilda.rotation.y = PI * 1.1
			tilda.gaze = ferry.global_transform * (spot + Vector3(0, 0.3, 0))
			engine_want = 1.0
			tilda.reach = [0.95, 0.0]
			coat.visible = true,
		"act": func(t, _u):
			engine_want = 1.0 - _ease(t, 0.2, 2.2)
			coat.position = tilda.hand(0) + Vector3(0, -0.17, 0)
			coat.rotation = Vector3(0, tilda.rotation.y + 0.25, 0.05 * sin(t * 1.4))})
	out.append({"n": 10, "secs": 5.4, "a": [Vector3(-0.55, 1.30, -8.1), Vector3(-0.1, 6.0, 30)], "b": [Vector3(-0.50, 1.36, -7.9), Vector3(0.0, 9.6, 55)], "fov": [44.0, 17.0],
		"see": [wren_pane],
		"start": func():
			_everyone_aboard()
			marrow.visible = false
			boy.visible = false
			tilda.position = Vector3(-1.15, 0, 1.55)
			tilda.rotation.y = PI
			tilda.gaze = wren_pane,
		"say": [[2.9, "TILDA", "Wren.", 1.9]]})
	out.append({"n": 11, "secs": 6.4, "a": [Vector3(2.35, 1.35, -2.1), Vector3(0.95, 1.24, -8.0)], "b": [Vector3(2.75, 1.25, -2.1), Vector3(1.05, 0.80, -6.0)], "fov": [30.0, 38.0],
		"see": [marrow],
		"start": func():
			_everyone_aboard()
			mooring.visible = false
			for p in aboard:
				p.visible = p.position.x < 0.2
			tilda.position = Vector3(0.15, 0, 2.2)
			tilda.rotation.y = -PI * 0.5
			tilda.gaze = marrow
			marrow.position = Vector3(1.45, 0, 2.75)
			marrow.rotation.y = 0.15,
		"act": func(t, _u):
			marrow.gaze = Vector3(-10, 6, -230) if t < 2.0 else (tilda.head if t < 3.6 else Vector3(1.66, 0.3, -4.0))
			marrow.rotation.y = lerpf(0.15, PI * 0.55, _ease(t, 1.9, 0.8)) if t < 3.5 else lerpf(PI * 0.55, PI, _ease(t, 3.5, 0.6))
			var tie := _ease(t, 4.0, 0.5) * (1.0 - _ease(t, 5.3, 0.7))
			marrow.reach = [0.75 * tie, 0.75 * tie]
			mooring.visible = t > 4.7,
		"cues": [[4.35, "rope_iron", -2.0]]})
	out.append({"n": 12, "secs": 6.2, "a": [ROOM + Vector3(0.50, 1.18, -1.75), ROOM + Vector3(0.02, 1.02, 1.5)], "b": [ROOM + Vector3(0.42, 1.18, -1.5), ROOM + Vector3(0.02, 1.02, 1.5)], "fov": 42.0,
		"see": [wren, lantern, snorlax],
		"start": func(): _in_room(),
		"act": func(t, _u):
			var into := _ease(t, 2.5, 1.5)
			snorlax.position = ROOM + Vector3(lerpf(3.2, 0.0, into), 0, lerpf(5.0, 4.25, _ease(t, 3.4, 1.2)))
			snorlax.rotation.y = lerpf(PI * 0.5, 0.0, _ease(t, 3.3, 0.9))
			if t > 4.7:
				wren.gaze = ROOM + Vector3(1.0, 1.2, 3.0)
				wren.rotation.y = lerpf(0.0, -0.7, _ease(t, 4.7, 0.9)),
		"cues": [[2.7, "giant_step", -3.0], [3.7, "giant_step", 1.0]]})
	out.append({"n": 13, "secs": 7.4, "a": [ROOM + Vector3(2.35, 1.05, 1.15), ROOM + Vector3(-0.1, 0.92, 1.45)], "b": [ROOM + Vector3(2.15, 0.88, 1.15), ROOM + Vector3(-0.1, 0.78, 1.45)], "fov": 46.0,
		"see": [wren, snorlax, lantern],
		"start": func():
			_in_room()
			wren.rotation.y = PI
			wren.reach = [0.0, 0.85]
			wren.gaze = _part(snorlax, "head")
			snorlax.position = ROOM + Vector3(0, 0, 2.5),
		"act": func(t, _u):
			_kneel(_ease(t, 0.7, 1.7))
			_snor_arm(0.0, 0.62 * _ease(t, 2.9, 1.1))
			(_part(snorlax, "head") as Node3D).rotation = Vector3(-0.10, 0, 0.02 * sin(t)),
		"cues": [[1.9, "giant_step", -8.0]],
		"say": [[4.4, "WREN", "The boats can't see without it.", 2.9]]})
	out.append({"n": 14, "secs": 6.8, "a": [ROOM + Vector3(-0.66, 1.10, 0.02), ROOM + Vector3(0.16, 0.70, 2.4)], "b": [ROOM + Vector3(-0.56, 1.06, 0.20), ROOM + Vector3(0.20, 0.70, 2.4)], "fov": 45.0,
		"see": [snorlax, lantern],
		"start": func():
			_in_room()
			wren.rotation.y = PI
			wren.gaze = _part(snorlax, "head")
			wren.reach = [0.0, 0.95]
			snorlax.position = ROOM + Vector3(0, 0, 2.5)
			_kneel(1.0)
			_snor_arm(0.0, 0.62),
		"act": func(t, _u):
			_kneel(1.0)
			var given := _ease(t, 1.7, 0.9)
			holder = func(): return (wren.hand(1) + Vector3(0, 0.02, 0)).lerp(claw.global_position, given)
			wren.reach = [0.0, lerpf(0.95, 1.25, _ease(t, 1.3, 0.6)) * (1.0 - _ease(t, 2.7, 0.6))]
			_snor_arm(0.0, 0.62 + 0.10 * _ease(t, 2.7, 0.9))
			var down := _ease(t, 0.3, 0.9) * (1.0 - _ease(t, 3.3, 0.9))
			(_part(snorlax, "head") as Node3D).rotation = Vector3(-0.08 - 0.20 * down, -0.22 * down, 0),
		"cues": [[2.55, "pick", -14.0]],
		"say": [[4.3, "SNORLAX", "Then bring it.", 2.3]]})
	out.append({"n": 15, "secs": 8.5, "a": [Vector3(-1.5, 1.9, 8.0), Vector3(0.1, 4.9, 27)], "b": [Vector3(-1.5, 1.9, 8.0), Vector3(0.1, 2.9, 17)], "fov": [32.0, 36.0],
		"see": [snorlax, wren],
		"start": func():
			_everyone_aboard()
			_on(wren_pane, false)
			_lamps(false, false)
			_down_the_steps(0.0),
		"act": func(t, _u): _down_the_steps(t),
		"cues": [[0.8, "war_drum", -24.0], [2.6, "war_drum", -23.0], [4.4, "war_drum", -22.0], [6.2, "war_drum", -20.0], [8.0, "war_drum", -18.0]]})
	out.append({"n": 16, "secs": 11.0, "on": ferry, "a": [Vector3(-1.05, 0.98, 1.20), Vector3(0.10, 0.66, 5.2)], "b": [Vector3(-1.25, 1.05, 0.65), Vector3(0.05, 0.50, 5.2)], "fov": [42.0, 27.0], "dark": [0.0, 1.5],
		"see": [wren, snorlax, lantern],
		"start": func():
			_everyone_aboard()
			_on(wren_pane, false)
			mooring.visible = false
			tilda.visible = false
			boy.visible = false
			for p in aboard:
				p.visible = false
			wren.visible = true
			worn.visible = true
			snorlax.visible = true
			_lamps(false, false)
			_stand(snorlax, 0.25, -3.0, 0.0)
			_kneel(0.0)
			lantern.visible = true
			lamp.light_energy = 2.6
			lamp.omni_range = 7.0
			holder = func(): return claw.global_position
			engine_want = 0.9,
		"act": func(t, _u):
			ferry.position.z = FERRY.z - 12.0 * pow(clampf(t / 11.0, 0.0, 1.0), 1.7)
			wren.position = ferry.position + Vector3(-0.62, 0, 2.75)
			wren.rotation.y = PI
			wren.gaze = _part(snorlax, "head")
			wren.reach = [0.0, 0.0] if t < 3.2 else [0.0, 0.7]
			_snor_arm(0.0, 0.75)
			(_part(snorlax, "head") as Node3D).rotation = Vector3(-0.04, 0.10, 0),
		"cues": [[7.0, "harbour_bell", -4.0]]})
	return out


func _down_the_steps(t: float) -> void:
	snorlax.visible = true
	wren.visible = true
	lantern.visible = true
	lamp.light_energy = 2.4
	lamp.omni_range = 7.0
	var z := 26.5 - t * 1.15
	_walk_to(snorlax, 0.55, z)
	snorlax.rotation = Vector3.ZERO
	_walk_to(wren, -0.26, z - 0.18)
	wren.rotation.y = 0.0
	wren.gaze = null
	wren.reach = [0.0, 0.55]  # holding on to his other paw
	_snor_arm(0.05, 0.42 + 0.07 * sin(t * 4.0))
	holder = func(): return claw.global_position


# ---------- running it ----------

func _on_cut(s: Dictionary) -> void:
	ran.append(s["n"])
	swing = Vector3.ZERO


func _on_ended(skipped: bool) -> void:
	if half == 1:
		half = 2
		card = "YOU PLAY HERE"
		card_t = 2.6
		engine_want = 0.0
		steps_want = 0.0
	else:
		over = true
		card = "THE LAST FERRY"
		engine_want = 0.0
	if shots_to != "" and over:
		_test_done(skipped)


func _process(delta: float) -> void:
	clock += delta
	if card_t > 0.0:
		card_t -= delta
		if card_t <= 0.0:
			card = ""
			film.play(cam, _second())
	if lantern.visible and holder.is_valid():
		var at: Vector3 = holder.call()
		var moved := at - lantern.global_position
		swing = swing.lerp(Vector3.ZERO if moved.length() > 1.0 else -moved / maxf(delta, 0.001) * 0.16, 1.0 - exp(-4.0 * delta))
		lantern.global_position = at
		lantern.rotation = Vector3(clampf(swing.z, -0.4, 0.4) + 0.06 * sin(clock * 2.1), 0, clampf(-swing.x, -0.4, 0.4) + 0.05 * sin(clock * 1.7))
	for s in steam:
		var k := fposmod(clock * 0.28 + s[2], 1.0)
		s[0].position = s[1] + Vector3(0.03 * sin(k * 6.0 + s[2] * 9.0), k * 0.42, 0)
		s[0].scale = Vector3.ONE * (0.6 + k)
		(s[0].material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.88, 0.85, 0.10 * sin(k * PI))
	splash.visible = rain.visible
	(splash.material_override as ShaderMaterial).set_shader_parameter("ferry_z", ferry.position.z)
	_shade_everybody()
	_fade(engine, engine_want, -7.0, delta)
	_fade(steps, steps_want, -8.0, delta)
	ui.queue_redraw()
	if shots_to != "":
		_watch()


func _fade(p: AudioStreamPlayer, want: float, full: float, d: float) -> void:
	var w := 0.0 if SFX.muted else want * SFX.sfx_vol
	p.volume_db = linear_to_db(maxf(move_toward(db_to_linear(p.volume_db - full), w, d * 0.9), 0.0005)) + full


func _unhandled_input(e: InputEvent) -> void:
	var at := Vector2.INF
	if e is InputEventScreenTouch and e.pressed:
		at = e.position
	elif e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		at = e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			_go("title")
		elif over and e.keycode == KEY_ENTER:
			_go("ferry10")
		elif e.keycode == KEY_SPACE:
			film.tap()
		return
	if at == Vector2.INF:
		return
	if over:
		if _button(0).has_point(at):
			_go("ferry10")
		elif _button(1).has_point(at):
			_go("title")
	else:
		film.tap()


func _go(to: String) -> void:
	FX.next_level = to
	get_tree().reload_current_scene()


func _button(k: int) -> Rect2:
	return Rect2(Vector2(ui.size.x * 0.5 + (-170 if k == 0 else 10) * pk, ui.size.y * 0.62), Vector2(160, 46) * pk)


func _mid(y: float, s: String, size: float, col: Color) -> void:
	ui.draw_string_outline(font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, ui.size.x, int(size * pk), int(5 * pk), Color(0, 0, 0, 0.7 * col.a))
	ui.draw_string(font, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, ui.size.x, int(size * pk), col)


func _draw_ui() -> void:
	var sz := ui.size
	pk = sz.y / 428.0
	var pale := Color(0.93, 0.93, 0.96)
	if card != "":
		ui.draw_rect(Rect2(Vector2.ZERO, sz), Color.BLACK)
		_mid(sz.y * 0.44, card, 28, pale)
		_mid(sz.y * 0.44 + 28 * pk, "Ten minutes to empty the docks" if not over else "Chapter 10, scene 2", 15, Color(pale, 0.7))
		if over:
			for k in 2:
				var b := _button(k)
				ui.draw_rect(b, Color(pale, 0.8), false, 2 * pk)
				ui.draw_string(font, b.position + Vector2(0, 30 * pk), ["WATCH AGAIN", "LEAVE"][k], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, int(16 * pk), pale)
		return
	if film.black > 0.0:
		ui.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, film.black))
	if not film.line.is_empty():
		_mid(sz.y - 66 * pk, film.line[0], 12, Color(pale, 0.65))
		_mid(sz.y - 42 * pk, film.line[1], 20, pale)
	if film.skip_t > 0.0:
		ui.draw_string(font, Vector2(sz.x - 210 * pk, 38 * pk), "TAP AGAIN TO SKIP", HORIZONTAL_ALIGNMENT_RIGHT, 164 * pk, int(13 * pk), Color(pale, minf(film.skip_t, 1.0)))
	if film.playing:  # so you can say which shot you mean
		ui.draw_string(font, Vector2(46, 32) * pk, "shot %d" % film.shots[film.i]["n"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * pk), Color(pale, 0.5))


# ---------- the test ----------

func _watch() -> void:
	if not film.playing:
		return
	var s: Dictionary = film.shots[film.i]
	for b in solid:
		if (b as AABB).grow(0.05).has_point(cam.global_position):
			_wrong("shot %d: the camera is inside a wall" % s["n"])
	var key := "%d_%d" % [half, film.i]
	for part in [0.18, 0.5, 0.86]:
		var id := "%s_%d" % [key, int(part * 100)]
		if film.t / s["secs"] < part or pictured.has(id):
			continue
		pictured[id] = true
		if part == 0.5:
			for n in s.get("see", []):
				if not n.is_visible_in_tree():
					_wrong("shot %d: %s is hidden" % [s["n"], n])
				elif not cam.is_position_in_frustum(_middle(n)):
					_wrong("shot %d: %s is out of the picture" % [s["n"], n])
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if part == 0.5:  # what it costs to draw; the phone's limit is 350 calls and 600k triangles
				print("COST shot %02d: %d calls, %d k triangles" % [s["n"], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			get_viewport().get_texture().get_image().save_jpg("%s/ferry_%s.jpg" % [shots_to, id])


func _middle(n: Node3D) -> Vector3:
	if n is Citizen10:
		return n.global_position + Vector3(0, n.tall * 0.8, 0)
	return n.global_position + (Vector3(0, 0.7, 0) if n == sheepy else (Vector3(0, 1.15, 0) if n == snorlax else Vector3.ZERO))


func _wrong(s: String) -> void:
	if not s in bad:
		bad.append(s)


func _test_done(skipped: bool) -> void:
	var long := [0.0, 0.0]
	for h in 2:
		for s in (_first() if h == 0 else _second()):
			long[h] += s["secs"]
			for l in s.get("say", []):
				if l[2].split(" ").size() >= 10:
					_wrong("shot %d: a line of ten words or more" % s["n"])
				if l[0] + l[3] > s["secs"]:
					_wrong("shot %d: cut before the line is over" % s["n"])
	for n in range(1, 17):
		if not n in ran:
			_wrong("shot %d never played" % n)
	if skipped:
		_wrong("it was skipped")
	print("FERRY: %.0f s, then %.0f s, %d cuts" % [long[0], long[1], ran.size()])
	for b in bad:
		print("FERRY TEST FAILED: ", b)
	if bad.is_empty():
		print("FERRY TEST PASSED")
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0 if bad.is_empty() else 1)
