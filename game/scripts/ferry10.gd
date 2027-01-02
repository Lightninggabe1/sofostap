extends Node3D
## Chapter 10, scene 2: The Last Ferry, in grey. All sixteen shots with timing and sound, to settle the cuts before anything is
## made pretty. The people are plain grey figures; Sheepy and Snorlax are themselves. The shots are in _first() and _second(),
## in film.gd's form. The town climbs away from the sea along +z, the ferry lies at the quay, and the black ships are far out at -z.

const WARM := Color(1.0, 0.72, 0.40)
const STEP_L := 1.5
const STEP_H := 0.22
const TOP_Z := 60.0
const ROOM := Vector3(200, 0, 0)
const KITCHEN := Vector3(300, 0, 0)
const FERRY := Vector3(0, 0, -8.2)
const QUAY := -4.2  # the quay's edge


## One grey person: feet at 0, facing -z. Walks by itself when it is moved, and turns its head to what it is looking at.
class Soul extends Node3D:
	var tall := 1.5
	var head: Node3D
	var arms: Array = []
	var legs: Array = []
	var gaze = null
	var nod := 0.0
	var eyes: Array = []
	var was := Vector3.INF
	var stride := randf() * TAU
	var walk := 0.0
	var blink := randf_range(1.0, 4.0)
	var reach := [0.0, 0.0]  # how far each arm is raised forward; swinging is added when walking

	func _init(h: float, cloth: float, wide := 1.0) -> void:
		tall = h
		var c := Perf.mat(Color(cloth, cloth, cloth * 1.05))
		var skin := Perf.mat(Color(0.70, 0.68, 0.66))
		_cap(self, c, Vector3(0, 0.58 * h, 0), 0.115 * h * wide, 0.46 * h)
		_cap(self, c, Vector3(0, 0.44 * h, 0), 0.125 * h * wide, 0.32 * h)
		head = Node3D.new()
		head.position = Vector3(0, 0.82 * h, 0)
		add_child(head)
		_ball(head, skin, Vector3(0, 0.09 * h, 0), Vector3(0.088, 0.105, 0.095) * h)
		_ball(head, skin, Vector3(0, 0.08 * h, -0.095 * h), Vector3(0.016, 0.022, 0.02) * h)
		for s in [-1.0, 1.0]:
			eyes.append(_ball(head, Perf.mat(Color(0.05, 0.05, 0.06), 0.3), Vector3(s * 0.034 * h, 0.105 * h, -0.084 * h), Vector3(0.011, 0.014, 0.008) * h))
			var a := Node3D.new()
			a.position = Vector3(s * 0.145 * h * wide, 0.765 * h, 0)
			a.rotation.z = s * 0.10
			add_child(a)
			_cap(a, c, Vector3(0, -0.14 * h, 0), 0.036 * h, 0.32 * h)
			_ball(a, skin, Vector3(0, -0.32 * h, 0), Vector3.ONE * 0.036 * h)
			arms.append(a)
			var l := Node3D.new()
			l.position = Vector3(s * 0.06 * h, 0.36 * h, 0)
			add_child(l)
			_cap(l, Perf.mat(Color(cloth, cloth, cloth) * 0.6), Vector3(0, -0.17 * h, 0), 0.046 * h, 0.38 * h)
			legs.append(l)

	static func _cap(p: Node3D, m: Material, at: Vector3, r: float, l: float) -> MeshInstance3D:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = maxf(l, r * 2.0)
		c.radial_segments = 12
		c.rings = 3
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = m
		mi.position = at
		p.add_child(mi)
		return mi

	static func _ball(p: Node3D, m: Material, at: Vector3, r: Vector3) -> MeshInstance3D:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 14
		s.rings = 8
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = m
		mi.position = at
		mi.scale = r
		p.add_child(mi)
		return mi

	func hand(i: int) -> Vector3:
		return arms[i].global_transform * Vector3(0, -0.34 * tall, 0)

	func _process(d: float) -> void:
		if d <= 0.0 or not is_visible_in_tree():
			was = Vector3.INF
			return
		var v := 0.0
		if was != Vector3.INF:
			v = Vector2(global_position.x - was.x, global_position.z - was.z).length() / d
		was = global_position
		if v > 12.0:
			v = 0.0
		walk = lerpf(walk, clampf(v / 1.1, 0.0, 1.0), 1.0 - exp(-10.0 * d))
		stride += d * 7.0 * walk / (tall / 1.5)
		for i in 2:
			legs[i].rotation.x = sin(stride + PI * i) * 0.5 * walk
			arms[i].rotation.x = lerpf(arms[i].rotation.x, reach[i] + (sin(stride + PI * (1 - i)) * 0.35 * walk if reach[i] == 0.0 else 0.0), 1.0 - exp(-9.0 * d))
		var want := Vector2(nod, sin(stride * 0.1) * 0.06)
		if gaze != null:
			var g: Vector3 = gaze.global_position if gaze is Node3D else gaze
			var to := (global_transform.affine_inverse() * g) - head.position - Vector3(0, 0.1 * tall, 0)
			want = Vector2(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 0.6), clampf(atan2(-to.x, -to.z), -1.25, 1.25))
		head.rotation.x = lerpf(head.rotation.x, want.x, 1.0 - exp(-5.0 * d))
		head.rotation.y = lerpf(head.rotation.y, want.y, 1.0 - exp(-6.0 * d))
		blink -= d
		for e in eyes:
			e.scale.y = (0.002 if blink < 0.0 else 0.014) * tall
		if blink < -0.12:
			blink = randf_range(1.8, 4.5)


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

var windows: Array = []  # [mesh, z], far to near
var lit: Material
var dim: Material
var wren_pane: MeshInstance3D
var ferry: Node3D
var aboard: Array = []
var crowd: Array = []
var bell: Node3D
var rope: MeshInstance3D
var mooring: MeshInstance3D
var gate: Node3D
var marrow: Soul
var tilda: Soul
var boy: Soul
var wren: Soul
var osk: Soul
var sisters: Array = []
var sheepy: Node3D
var snorlax: Node3D
var claw: Node3D
var bag: MeshInstance3D
var coat: MeshInstance3D
var worn: MeshInstance3D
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

func _mat(g: float) -> Material:
	return Perf.mat(Color(g, g, g * 1.06))


func _box(p: Node3D, size: Vector3, at: Vector3, g: float, wall := false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = _mat(g)
	m.position = at
	p.add_child(m)
	if wall:
		solid.append(AABB(at - size * 0.5, size))
	return m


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
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.050, 0.056, 0.080)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.56, 0.74)
	env.ambient_light_energy = 0.52
	env.fog_enabled = true
	env.fog_light_color = Color(0.065, 0.072, 0.105)
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.95, 0.7, 0)
	moon.light_color = Color(0.66, 0.74, 1.0)
	moon.light_energy = 0.42
	add_child(moon)
	lit = Perf.glow(WARM, 1.5)
	dim = _mat(0.07)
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
	for k in int((TOP_Z - 6.0) / STEP_L):
		_box(self, Vector3(7.4, 3.0, STEP_L), Vector3(0, (k + 1) * STEP_H - 1.5, 6.0 + (k + 0.5) * STEP_L), 0.30 + 0.025 * (k % 2))
	_box(self, Vector3(30, 3, 14), Vector3(0, ground(TOP_Z) - 1.5, TOP_Z + 7), 0.3)
	var r := RandomNumberGenerator.new()
	r.seed = 10
	for k in range(8, -1, -1):  # far to near, so the windows come out in the order they light
		var z := 9.0 + k * 5.8
		for s in [-1.0, 1.0]:
			var h := r.randf_range(4.6, 6.6)
			var y := ground(z - 2.6)
			_box(self, Vector3(6, h + 3, 5.6), Vector3(s * 6.7, y + h * 0.5 - 1.5, z), r.randf_range(0.20, 0.30), true)
			var roof := PrismMesh.new()
			roof.size = Vector3(5.9, 1.7, 6.3)
			var m := MeshInstance3D.new()
			m.mesh = roof
			m.material_override = _mat(0.15)
			m.position = Vector3(s * 6.7, y + h + 0.85, z)
			m.rotation.y = PI * 0.5
			add_child(m)
			_box(self, Vector3(0.1, 1.9, 1.0), Vector3(s * 3.68, y + 1.25, z + 1.6), 0.11)
			for w in [[-1.2, 1.75], [-1.2, 3.75], [1.3, 3.75]]:
				var at := Vector3(s * 3.66, y + w[1], z + w[0])
				_box(self, Vector3(0.14, 1.3, 1.15), at + Vector3(s * 0.05, 0, 0), 0.36)
				windows.append(_box(self, Vector3(0.14, 1.1, 0.95), at, 0.07))
	# Wren's house, at the head of the steps: its window looks down the whole street and out to sea
	var y := ground(TOP_Z)
	_box(self, Vector3(8, 7.5, 5), Vector3(0, y + 3.75, TOP_Z + 5), 0.27, true)
	var top := PrismMesh.new()
	top.size = Vector3(8.8, 2.6, 5.8)
	var tm := MeshInstance3D.new()
	tm.mesh = top
	tm.material_override = _mat(0.15)
	tm.position = Vector3(0, y + 8.8, TOP_Z + 5)
	add_child(tm)
	_box(self, Vector3(1.75, 1.75, 0.14), Vector3(0, y + 4.7, TOP_Z + 2.48), 0.36)
	wren_pane = _box(self, Vector3(1.45, 1.45, 0.14), Vector3(0, y + 4.7, TOP_Z + 2.43), 0.07)


func _quay() -> void:
	_box(self, Vector3(60, 4, 10.2), Vector3(0, -2, QUAY + 5.1), 0.30)
	for s in [-1.0, 1.0]:
		_box(self, Vector3(20, 4.5, 6), Vector3(s * 17.5, 2.25, 8.5), 0.22, true)
	_box(self, Vector3(900, 1, 600), Vector3(0, -1.9, QUAY - 300), 0.10)
	var band := _box(self, Vector3(900, 46, 1), Vector3(0, 10, -330), 0.1)
	band.material_override = _flat(Color(0.105, 0.125, 0.185))
	var high := _box(self, Vector3(900, 26, 1), Vector3(0, 44, -329), 0.1)
	high.material_override = _flat(Color(0.075, 0.088, 0.130))
	var from := get_child_count()
	for k in 21:  # the black ships
		var x := (k - 10) * 21.0 + sin(k * 2.3) * 6.0
		var z := -235.0 - 22.0 * absf(sin(k * 1.7))
		_box(self, Vector3(4.5, 5, 13), Vector3(x, 0.4, z), 0.025)
		_box(self, Vector3(0.5, 19, 0.5), Vector3(x, 10, z), 0.025)
		_box(self, Vector3(9, 10, 0.4), Vector3(x, 12, z), 0.03)
	for k in range(from, get_child_count()):
		(get_child(k) as MeshInstance3D).material_override = _flat(Color(0.016, 0.018, 0.028))
	# the ferry: everything on it is its child, so it can leave
	ferry = Node3D.new()
	ferry.position = FERRY
	add_child(ferry)
	_box(ferry, Vector3(15, 2.2, 6.4), Vector3(0, -1.1, 0), 0.24)
	_box(ferry, Vector3(15.2, 0.16, 6.6), Vector3(0, -0.05, 0), 0.38)
	_box(ferry, Vector3(5, 2.5, 2.8), Vector3(-4.6, 1.25, -1.2), 0.44)
	_box(ferry, Vector3(3, 1.5, 2.2), Vector3(-4.6, 3.2, -1.2), 0.38)
	_box(ferry, Vector3(0.9, 2.0, 0.9), Vector3(-6.2, 4.6, -1.2), 0.2)
	for x in [-7.3, -5.0, -2.7, 2.0, 4.6, 7.3]:
		_box(ferry, Vector3(0.07, 1.0, 0.07), Vector3(x, 0.5, 3.15), 0.5)
		_box(ferry, Vector3(0.07, 1.0, 0.07), Vector3(x, 0.5, -3.15), 0.5)
	_box(ferry, Vector3(4.6, 0.06, 0.06), Vector3(-5.0, 1.0, 3.15), 0.5)
	_box(ferry, Vector3(5.3, 0.06, 0.06), Vector3(4.65, 1.0, 3.15), 0.5)
	_box(ferry, Vector3(14.6, 0.06, 0.06), Vector3(0, 1.0, -3.15), 0.5)
	_box(ferry, Vector3(0.1, 2.5, 0.1), Vector3(1.75, 1.25, 1.75), 0.4)
	_box(ferry, Vector3(0.85, 0.08, 0.08), Vector3(2.08, 2.45, 1.98), 0.4).rotation.y = -0.6
	bell = Node3D.new()
	bell.position = Vector3(2.4, 2.42, 2.2)
	ferry.add_child(bell)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.07
	cone.bottom_radius = 0.17
	cone.height = 0.26
	cone.radial_segments = 20
	var cm := MeshInstance3D.new()
	cm.mesh = cone
	cm.material_override = Perf.mat(Color(0.55, 0.50, 0.42), 0.4, 0.5)
	cm.position.y = -0.18
	bell.add_child(cm)
	rope = _box(ferry, Vector3(0.025, 1.1, 0.025), Vector3(2.4, 1.62, 2.2), 0.62)
	ferry_light = _light(ferry, Vector3(0.6, 2.9, 1.4), 7.5, 1.5)
	_box(ferry, Vector3(0.22, 0.22, 0.22), Vector3(0.6, 3.0, 1.4), 0.5).material_override = lit
	_box(ferry, Vector3(0.07, 3.0, 0.07), Vector3(0.6, 1.5, 1.28), 0.4)
	# the slip: gangway, gate posts, the gate Sheepy holds, a lamp, and the iron post the rope goes round
	_box(self, Vector3(2.2, 0.08, 1.4), Vector3(0, 0.02, QUAY - 0.45), 0.42)
	for s in [-1.0, 1.0]:
		_box(self, Vector3(0.16, 1.5, 0.16), Vector3(s * 1.35, 0.75, -3.3), 0.42)
	gate = Node3D.new()
	gate.position = Vector3(-1.35, 0, -3.3)
	gate.rotation.y = -1.9
	add_child(gate)
	for h in [0.35, 0.75, 1.15]:
		_box(gate, Vector3(1.9, 0.07, 0.06), Vector3(1.0, h, 0), 0.5)
	_box(self, Vector3(0.1, 3.4, 0.1), Vector3(-2.4, 1.7, -3.2), 0.3)
	gate_pane = _box(self, Vector3(0.28, 0.3, 0.28), Vector3(-2.4, 3.4, -3.2), 0.5)
	gate_lamp = _light(self, Vector3(-2.2, 3.1, -2.9), 8.5, 1.9)
	var mid := ground(27.0)
	_box(self, Vector3(0.1, 3.2, 0.1), Vector3(-3.35, mid + 1.6, 27), 0.3)
	street_pane = _box(self, Vector3(0.26, 0.3, 0.26), Vector3(-3.35, mid + 3.2, 27), 0.5)
	street_lamp = _light(self, Vector3(-3.0, mid + 2.9, 27), 8.0, 1.5)
	var post := CylinderMesh.new()
	post.top_radius = 0.17
	post.bottom_radius = 0.13
	post.height = 0.5
	post.radial_segments = 14
	var pm := MeshInstance3D.new()
	pm.mesh = post
	pm.material_override = _mat(0.16)
	pm.position = Vector3(1.66, 0.25, -3.72)
	add_child(pm)
	mooring = _box(self, Vector3(0.06, 0.06, 1.5), Vector3(1.66, 0.42, -4.5), 0.62)
	mooring.rotation.x = -0.12


func _kitchen() -> void:
	var k := Node3D.new()
	k.position = KITCHEN
	add_child(k)
	_box(k, Vector3(6, 0.1, 6), Vector3(0, -0.05, 0), 0.30)
	_box(k, Vector3(6, 3, 0.1), Vector3(0, 1.5, 2.4), 0.38)
	_box(k, Vector3(0.1, 3, 6), Vector3(-2.6, 1.5, 0), 0.34)
	_box(k, Vector3(1.0, 1.95, 0.05), Vector3(1.35, 0.98, 2.36), 0.03)  # the front door, left open on the dark
	var leaf := _box(k, Vector3(0.06, 1.95, 0.95), Vector3(1.88, 0.98, 1.88), 0.24)
	leaf.rotation.y = 0.35
	_box(k, Vector3(1.5, 0.06, 0.95), Vector3(0, 0.74, 0.3), 0.46)
	for x in [-0.66, 0.66]:
		for z in [-0.1, 0.7]:
			_box(k, Vector3(0.07, 0.72, 0.07), Vector3(x, 0.36, z), 0.4)
	for x in [-0.38, 0.34]:
		var c := CylinderMesh.new()
		c.top_radius = 0.125
		c.bottom_radius = 0.07
		c.height = 0.08
		c.radial_segments = 20
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = _mat(0.72)
		m.position = Vector3(x, 0.81, 0.25)
		k.add_child(m)
		_box(k, Vector3(0.02, 0.015, 0.19), Vector3(x + 0.2, 0.78, 0.25), 0.75)
		for i in 4:
			var q := QuadMesh.new()
			q.size = Vector2(0.09, 0.16)
			var s := MeshInstance3D.new()
			s.mesh = q
			var sm := StandardMaterial3D.new()
			sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			s.material_override = sm
			k.add_child(s)
			steam.append([s, Vector3(x, 0.86, 0.25), i / 4.0 + x])
	var chair := Node3D.new()  # knocked over
	chair.position = Vector3(0.75, 0.22, -0.55)
	chair.rotation = Vector3(0, 0.5, PI * 0.5)
	k.add_child(chair)
	_box(chair, Vector3(0.42, 0.05, 0.42), Vector3.ZERO, 0.5)
	_box(chair, Vector3(0.05, 0.5, 0.42), Vector3(-0.2, 0.28, 0), 0.5)
	for x in [-0.17, 0.17]:
		for z in [-0.17, 0.17]:
			_box(chair, Vector3(0.045, 0.42, 0.045), Vector3(x, -0.23, z), 0.45)
	_light(k, Vector3(-0.1, 2.0, 0.2), 4.5, 1.6)


func _wrens_room() -> void:
	var k := Node3D.new()
	k.position = ROOM
	add_child(k)
	_box(k, Vector3(5, 0.1, 9), Vector3(0, -0.05, 3.5), 0.30)
	for s in [-1.0, 1.0]:
		_box(k, Vector3(1.75, 2.8, 0.14), Vector3(s * 1.6, 1.4, 0), 0.34)  # either side of the window
		_box(k, Vector3(1.7, 2.8, 0.14), Vector3(s * 1.62, 1.4, 3.6), 0.34)  # either side of the door
	_box(k, Vector3(1.5, 0.55, 0.14), Vector3(0, 0.27, 0), 0.34)
	_box(k, Vector3(1.5, 0.7, 0.14), Vector3(0, 2.45, 0), 0.34)
	_box(k, Vector3(1.6, 0.85, 0.14), Vector3(0, 2.38, 3.6), 0.34)
	_box(k, Vector3(0.14, 2.8, 3.6), Vector3(-2.3, 1.4, 1.8), 0.32)
	_box(k, Vector3(1.5, 0.04, 0.05), Vector3(0, 1.45, 0), 0.42)
	_box(k, Vector3(0.95, 0.4, 1.7), Vector3(-1.7, 0.2, 2.4), 0.42)  # a small bed
	_box(k, Vector3(0.8, 0.12, 0.4), Vector3(-1.7, 0.45, 3.0), 0.62)
	_box(k, Vector3(4, 2.8, 0.1), Vector3(0, 1.4, 7.6), 0.2)
	door_light = _light(k, Vector3(0.3, 2.3, 6.6), 4.2, 0.9, Color(0.62, 0.72, 1.0))


func _rain() -> void:
	var q := BoxMesh.new()
	q.size = Vector3(0.006, 0.34, 0.006)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 260
	rain = MultiMeshInstance3D.new()
	rain.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.78, 0.92, 0.26)
	rain.material_override = m
	rain.extra_cull_margin = 50.0
	add_child(rain)


func _people() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for k in 20:
		var p := Soul.new(r.randf_range(1.38, 1.62) if k % 5 != 4 else r.randf_range(0.9, 1.05), r.randf_range(0.22, 0.46), r.randf_range(0.9, 1.15))
		add_child(p)
		if k % 3 == 0:
			_box(p.arms[0], Vector3(0.16, 0.26, 0.36), Vector3(0, -0.62, 0), 0.2)
		crowd.append(p)
	for k in 13:
		var p := Soul.new(r.randf_range(1.38, 1.62) if k % 4 != 3 else 1.0, r.randf_range(0.22, 0.46), r.randf_range(0.9, 1.15))
		ferry.add_child(p)
		p.position = Vector3(-2.2 + (k % 7) * 1.15 + r.randf_range(-0.2, 0.2), 0, -2.2 + floorf(k / 7.0) * 1.1 + r.randf_range(-0.2, 0.2))
		p.rotation.y = PI + r.randf_range(-0.6, 0.6)
		aboard.append(p)
	marrow = Soul.new(1.55, 0.20, 1.1)
	ferry.add_child(marrow)
	_box(marrow.head, Vector3(0.30, 0.09, 0.30), Vector3(0, 0.27, 0), 0.12)
	_box(marrow.head, Vector3(0.22, 0.02, 0.12), Vector3(0, 0.23, -0.18), 0.08)
	tilda = Soul.new(1.5, 0.34, 1.05)
	ferry.add_child(tilda)
	_box(tilda, Vector3(0.30, 0.46, 0.04), Vector3(0, 0.66, -0.185), 0.24)
	Soul._ball(tilda.head, _mat(0.14), Vector3(0, 0.19, 0.08), Vector3(0.14, 0.13, 0.13))
	boy = Soul.new(1.12, 0.42)
	ferry.add_child(boy)
	wren = Soul.new(0.92, 0.66)
	add_child(wren)
	Soul._ball(wren.head, _mat(0.16), Vector3(0, 0.105, 0.025), Vector3(0.094, 0.105, 0.09))
	worn = Soul._cap(wren, _mat(0.80), Vector3(0, 0.50, 0), 0.155, 0.50)
	osk = Soul.new(1.62, 0.28, 1.3)
	add_child(osk)
	Soul._ball(osk.head, _mat(0.66), Vector3(0, 0.215, 0.01), Vector3(0.158, 0.125, 0.170))
	_box(osk.head, Vector3(0.30, 0.02, 0.38), Vector3(0, 0.215, -0.03), 0.60)
	for k in 2:
		var s := Soul.new(1.32 - 0.05 * k, 0.40 + 0.12 * k)
		add_child(s)
		Soul._ball(s.head, _mat(0.80), Vector3(0, 0.145, 0.03), Vector3(0.118, 0.13, 0.11))
		Soul._cap(s, _mat(0.56 - 0.14 * k), Vector3(0, 0.90, 0), 0.19, 0.38)
		sisters.append(s)
	sheepy = _toy("sheepy")
	snorlax = _toy("snorlax")
	claw = Node3D.new()
	claw.position = Vector3(0.045, -0.185, -0.235)
	(_part(snorlax, "arms")[1] as Node3D).add_child(claw)
	bag = _box(self, Vector3(0.34, 0.36, 0.56), Vector3.ZERO, 0.17)
	coat = _box(self, Vector3(0.24, 0.36, 0.06), Vector3.ZERO, 0.80)
	_box(coat, Vector3(0.13, 0.05, 0.08), Vector3(0, 0.19, 0), 0.62)
	for y in [0.10, 0.0, -0.10]:
		_box(coat, Vector3(0.022, 0.022, 0.08), Vector3(0.02, y, 0), 0.12)
	for s in [-1.0, 1.0]:
		var sl := _box(coat, Vector3(0.075, 0.28, 0.05), Vector3(s * 0.15, 0.02, 0), 0.72)
		sl.rotation.z = s * 0.22
	lantern = Node3D.new()
	add_child(lantern)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.058
	ring.rings = 16
	ring.ring_segments = 6
	var rm := MeshInstance3D.new()
	rm.mesh = ring
	rm.material_override = _mat(0.10)
	rm.rotation.x = PI * 0.5
	rm.position.y = -0.04
	lantern.add_child(rm)
	for y in [-0.11, -0.33]:
		_box(lantern, Vector3(0.17, 0.03, 0.17), Vector3(0, y, 0), 0.10)
	for x in [-0.07, 0.07]:
		for z in [-0.07, 0.07]:
			_box(lantern, Vector3(0.014, 0.2, 0.014), Vector3(x, -0.22, z), 0.10)
	Soul._ball(lantern, Perf.glow(WARM, 3.2), Vector3(0, -0.22, 0), Vector3(0.042, 0.062, 0.042))
	lamp = _light(lantern, Vector3(0, -0.2, 0), 5.5, 1.7)


# ---------- who is where ----------

func _hide_all() -> void:
	for n in crowd + aboard + sisters + [tilda, boy, wren, osk, sheepy, snorlax, bag, coat, lantern, worn]:
		n.visible = false
	ferry.position = FERRY
	rain.visible = true
	env.background_color = Color(0.050, 0.056, 0.080)
	lamp.light_energy = 1.7
	lamp.omni_range = 5.5
	engine_want = 0.0
	steps_want = 0.0
	mooring.visible = true
	_lamps(true, true)


func _lamps(gate_on: bool, street_on: bool) -> void:
	gate_lamp.visible = gate_on
	gate_pane.material_override = lit if gate_on else dim
	street_lamp.visible = street_on
	street_pane.material_override = lit if street_on else dim


func _windows(on: int) -> void:  # how many are lit, counting from the far end
	for k in windows.size():
		windows[k].material_override = lit if k < on else dim


func _marrow_at_bell() -> void:
	marrow.visible = true
	marrow.position = Vector3(2.925, 0, 2.425)
	marrow.rotation.y = PI * 0.5
	marrow.reach = [0.0, 1.72]
	marrow.gaze = null
	marrow.nod = 0.0


func _ring(t: float, pull: float) -> void:  # the rope goes down, the bell swings and settles
	var d := t - pull
	var k := clampf(d / 0.35, 0.0, 1.0) * clampf(1.0 - (d - 0.5) / 0.7, 0.0, 1.0) if d > 0.0 else 0.0
	marrow.reach[1] = 1.72 - 0.38 * k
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
	wren_pane.material_override = lit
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
	wren.position = ROOM + Vector3(0, 0, 0.55)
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


func _kneel(k: float) -> void:  # down on his knees: his eyes come level with a child's
	snorlax.position.y = -0.50 * k
	snorlax.rotation.x = -0.10 * k


func _ease(t: float, from: float, secs: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / secs, 0.0, 1.0))


# ---------- the sixteen shots ----------

func _first() -> Array:
	var out: Array = []
	out.append({"n": 1, "secs": 5.2, "a": [Vector3(1.75, 1.42, -4.55), Vector3(2.39, 1.30, -6.0)], "b": [Vector3(1.70, 1.40, -4.45), Vector3(2.46, 1.84, -6.0)], "fov": [10.5, 38.0], "dark": [1.4, 0.0],
		"see": [rope],
		"start": func():
			_hide_all()
			_windows(0)
			wren_pane.material_override = dim
			_marrow_at_bell(),
		"act": func(t, _u): _ring(t, 2.5),
		"cues": [[2.75, "harbour_bell", 0.0]]})
	out.append({"n": 2, "secs": 6.5, "a": [Vector3(0.6, 4.0, 7.2), Vector3(-0.1, 6.0, 40)], "b": [Vector3(0.4, 3.5, 6.6), Vector3(-0.1, 5.2, 40)], "fov": 50.0,
		"see": [windows[20], windows[45], crowd[4]],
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
			wren_pane.material_override = lit if t > 0.3 else dim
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
	out.append({"n": 4, "secs": 7.0, "hand": 1.6, "fov": [40.0, 30.0], "on": sisters[0], "a": [Vector3(0.35, 1.05, -2.3), Vector3(0.28, 1.12, 0)], "b": [Vector3(0.45, 0.80, -1.55), Vector3(0.27, 0.56, 0)],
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
				_stand(sisters[k], 0.56 * k - 0.28, 30.0, 0.0)
				sisters[k].reach = [0.0, 0.30] if k == 0 else [0.30, 0.0],
		"act": func(t, _u):
			for k in 2:
				_walk_to(sisters[k], 0.56 * k - 0.28, 30.0 - t * 0.85)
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
	out.append({"n": 8, "secs": 6.6, "on": ferry, "a": [Vector3(0.9, 1.35, 3.9), Vector3(-1.5, 0.98, 1.9)], "b": [Vector3(0.55, 1.30, 3.7), Vector3(-1.45, 0.98, 1.95)], "fov": [38.0, 32.0], "hand": 0.8, "dark": [0.5, 0.0],
		"see": [tilda, boy],
		"start": func():
			_everyone_aboard()
			engine_want = 1.0,
		"act": func(t, _u):
			var on_boy: bool = (t > 0.7 and t < 1.7) or (t > 3.9 and t < 4.9)
			var on_gap: bool = (t >= 1.7 and t < 3.4) or t >= 4.9
			tilda.gaze = boy if on_boy else ((ferry.global_transform * (spot + Vector3(0, 0.75, 0))) if on_gap else null)
			tilda.rotation.y = lerp_angle(tilda.rotation.y, PI * 0.78 if on_boy else (PI * 1.14 if on_gap else PI * 0.9), 0.12)
			tilda.reach = [0.0, 0.95 if on_boy or on_gap else 0.0]
			if t > 5.6:
				tilda.reach = [0.0, 0.0]})
	out.append({"n": 9, "secs": 3.8, "a": [Vector3(-0.35, 0.86, -5.25), Vector3(-1.26, 0.72, -6.6)], "b": [Vector3(-0.45, 0.74, -5.45), Vector3(-1.26, 0.62, -6.6)], "fov": 27.0,
		"see": [coat],
		"start": func():
			_everyone_aboard()
			tilda.rotation.y = PI * 1.1
			tilda.gaze = ferry.global_transform * (spot + Vector3(0, 0.5, 0))
			engine_want = 1.0
			coat.visible = true,
		"act": func(t, _u):
			engine_want = 1.0 - _ease(t, 0.2, 2.2)
			coat.position = tilda.hand(0) + Vector3(0, -0.20, 0)
			coat.rotation = Vector3(0, tilda.rotation.y + 0.25, 0.05 * sin(t * 1.4))})
	out.append({"n": 10, "secs": 5.4, "a": [Vector3(-0.55, 1.62, -8.1), Vector3(-0.1, 6.2, 30)], "b": [Vector3(-0.50, 1.66, -7.9), Vector3(0.0, 9.6, 55)], "fov": [44.0, 17.0],
		"see": [wren_pane],
		"start": func():
			_everyone_aboard()
			marrow.visible = false
			boy.visible = false
			tilda.position = Vector3(-1.15, 0, 1.55)
			tilda.rotation.y = PI
			tilda.gaze = wren_pane,
		"say": [[2.9, "TILDA", "Wren.", 1.9]]})
	out.append({"n": 11, "secs": 6.4, "a": [Vector3(2.35, 1.42, -2.1), Vector3(0.95, 1.38, -8.0)], "b": [Vector3(2.75, 1.30, -2.1), Vector3(1.05, 0.88, -6.0)], "fov": [30.0, 38.0],
		"see": [marrow],
		"start": func():
			_everyone_aboard()
			mooring.visible = false
			for p in aboard:
				p.visible = p.position.x < -0.6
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
			wren_pane.material_override = dim
			_lamps(false, false)
			_down_the_steps(0.0),
		"act": func(t, _u): _down_the_steps(t),
		"cues": [[0.8, "war_drum", -24.0], [2.6, "war_drum", -23.0], [4.4, "war_drum", -22.0], [6.2, "war_drum", -20.0], [8.0, "war_drum", -18.0]]})
	out.append({"n": 16, "secs": 11.0, "on": ferry, "a": [Vector3(-1.05, 1.28, 1.15), Vector3(0.10, 0.92, 5.2)], "b": [Vector3(-1.25, 1.42, 0.75), Vector3(0.05, 1.0, 5.2)], "fov": [42.0, 27.0], "dark": [0.0, 1.5],
		"see": [wren, snorlax, lantern],
		"start": func():
			_everyone_aboard()
			wren_pane.material_override = dim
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
	_walk_to(wren, -0.34, z - 0.18)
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
		(s[0].material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.88, 0.85, 0.20 * sin(k * PI))
	if rain.visible:
		var c := cam.global_position - cam.global_transform.basis.z * 5.0
		for k in rain.multimesh.instance_count:
			var x := fposmod(k * 7.31, 11.0) - 5.5
			var z := fposmod(k * 3.77, 11.0) - 5.5
			var y := 4.0 - fposmod(k * 1.93 + clock * (8.5 + fposmod(k * 0.7, 2.0)), 8.0)
			var at := c + Vector3(x, y, z)
			if Vector2(at.x - cam.global_position.x, at.z - cam.global_position.z).length() < 2.0:
				at.y -= 50.0
			rain.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, at))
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
		_mid(sz.y * 0.44 + 28 * pk, "Ten minutes to empty the docks" if not over else "Chapter 10, scene 2, in grey", 15, Color(pale, 0.7))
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
			get_viewport().get_texture().get_image().save_jpg("%s/ferry_%s.jpg" % [shots_to, id])


func _middle(n: Node3D) -> Vector3:
	if n is Soul:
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
