class_name Citizen10
extends Node3D
## One creature of Hallow Harbour: feet at 0, facing -z. Rough bodies built from simple shapes, each joint welded into one mesh, so
## a crowd is cheap. Every design is our own. It walks by itself when it is moved, blinks, and turns its head to what it looks at.
##   Citizen10.new("moth", 1.3, coat colour, {"fur": Color, ...})
## They are soft-toy sized (Gabriel, 2027-01-02): from Boubou, 0.75 of Sheepy's height, to William, 1.75. Big heads, short legs, low
## to the ground; foxes, goats and dandelion lions go on all fours with their bags on their backs. None of them is a person in a mask.
## Kinds: walrus (Marrow), bird (Tilda's family), ox (Osk), moth (the sisters), newt (toadstool cap), dandelion (a lion whose mane
## is a seed clock), shell (a mole with a spiral shell), and goat, fox, hare, crow.

const BONE := Color(0.80, 0.76, 0.66)
const FOURS := ["fox", "goat", "dandelion"]
const DROP := 0.137  # how much lower the body sits on its short legs
const INK := Color(0.045, 0.042, 0.050)

var tall := 1.5
var kind := ""
var head: Node3D
var arms: Array = []
var legs: Array = []
var tail: Node3D
var lids: Node3D
var gaze = null
var nod := 0.0
var was := Vector3.INF
var stride := randf() * TAU
var walk := 0.0
var blink := randf_range(1.0, 4.0)
var reach := [0.0, 0.0]  # how far each arm is raised forward; swinging is added when walking
var _w := {}  # joint -> [points, normals, colours, corners], until it is welded
var _rng := RandomNumberGenerator.new()
static var _skin: StandardMaterial3D
static var _stock := {}


func _init(what: String, h: float, coat: Color, look := {}) -> void:
	kind = what
	tall = h
	_rng.seed = hash(what) + int(h * 1000.0)
	var wide: float = {"walrus": 1.35, "ox": 1.5, "bird": 1.1, "moth": 0.85, "newt": 1.0, "dandelion": 1.1, "shell": 1.15, "crow": 1.0}.get(what, 0.95)
	head = _joint(self, Vector3(0, 0.80, 0) * h)
	if what in ["ox", "walrus"]:
		head.position = Vector3(0, 0.76, -0.07) * h
	elif what == "shell":
		head.position = Vector3(0, 0.74, -0.06) * h
	lids = _joint(head, Vector3.ZERO)
	tail = _joint(self, Vector3(0, 0.38, 0.10 * wide) * h)
	for s in [-1.0, 1.0]:
		var a := _joint(self, Vector3(s * 0.135 * wide, 0.745, 0) * h)
		a.rotation.z = s * 0.10
		arms.append(a)
		legs.append(_joint(self, Vector3(s * 0.062 * wide, 0.36, 0) * h))
	var four := what in FOURS
	head.scale = Vector3.ONE * (1.30 if four else (1.22 if what == "ox" else 1.42))
	if four:
		head.position = Vector3(0, 0.60, -0.27) * h
		tail.position = Vector3(0, 0.50, 0.25) * h
		for i in 2:
			var s := i * 2.0 - 1.0
			arms[i].position = Vector3(s * 0.085, 0.36, -0.17) * h
			arms[i].rotation.z = 0.0
			legs[i].position = Vector3(s * 0.085, 0.36, 0.19) * h
	var fur: Color = look.get("fur", Color(0.42, 0.34, 0.27))
	var pale: Color = look.get("pale", fur.lerp(Color(0.85, 0.80, 0.70), 0.55))
	if four:
		_four(coat, fur, pale)
	else:
		_coat(coat, wide, what in ["walrus", "ox", "shell"], look.get("bare", false), fur, pale)
	match what:
		"walrus": _walrus(fur, pale)
		"bird", "crow": _bird(fur, pale, look)
		"ox": _ox(fur, pale)
		"moth": _moth(fur, pale, look.get("wing", fur))
		"newt": _newt(fur, pale, look.get("cap", Color(0.50, 0.20, 0.17)))
		"dandelion": _dandelion(fur, pale)
		"shell": _shell(fur, pale, look.get("cap", Color(0.52, 0.42, 0.30)))
		_: _beast(what, fur, pale)
	_weld()
	if not four:
		for c in get_children():
			if not c in legs:
				c.position.y -= DROP * h
		for l in legs:
			l.position.y = (0.36 - DROP) * h
			l.scale = Vector3(1.2, (0.36 - DROP) / 0.36, 1.2)


func _joint(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n


# ---------- shapes. Sizes are in body heights ----------

static func _shape(id: String) -> Mesh:
	if not _stock.has(id):
		var m: PrimitiveMesh
		if id == "box":
			m = BoxMesh.new()
		elif id.begins_with("cone"):
			var c := CylinderMesh.new()
			c.top_radius = int(id.substr(4)) / 100.0
			c.bottom_radius = 1.0
			c.height = 1.0
			c.radial_segments = 9
			c.rings = 1
			m = c
		else:
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = 16 if id == "ball" else 7
			s.rings = 9 if id == "ball" else 4
			m = s
		_stock[id] = m.get_mesh_arrays() if m.has_method("get_mesh_arrays") else m.surface_get_arrays(0)
		_stock[id + "_"] = m
	return _stock[id + "_"]


func _add(j: Node3D, id: String, xf: Transform3D, col: Color) -> void:
	_shape(id)
	var src: Array = _stock[id]
	if not _w.has(j):
		_w[j] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	var w: Array = _w[j]
	var first: int = w[0].size()
	var nb := xf.basis.inverse().transposed()
	var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	for k in v.size():
		w[0].append(xf * v[k])
		w[1].append((nb * n[k]).normalized())
		w[2].append(col)
	for k in src[Mesh.ARRAY_INDEX]:
		w[3].append(first + k)


func _ball(j: Node3D, at: Vector3, r: Vector3, col: Color, turn := Vector3.ZERO, small := false) -> void:
	_add(j, "bead" if small else "ball", Transform3D(Basis.from_euler(turn) * Basis.from_scale(r * tall), at * tall), col)


func _box(j: Node3D, at: Vector3, size: Vector3, col: Color, turn := Vector3.ZERO) -> void:
	_add(j, "box", Transform3D(Basis.from_euler(turn) * Basis.from_scale(size * tall), at * tall), col)


## A tapering stick from a to b: limbs, horns, beaks, quills. flat squashes it sideways into a feather or a leaf.
func _cone(j: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, flat := 1.0) -> void:
	var y := (b - a) * tall
	var side := y.cross(Vector3.RIGHT if absf(y.normalized().x) < 0.9 else Vector3.UP).normalized()
	var x := side.cross(y).normalized()
	var k := clampi(int(rb / maxf(ra, 0.0001) * 4.0) * 25, 0, 100)
	_add(j, "cone%d" % k, Transform3D(Basis(x * ra * tall * flat, y, -side * ra * tall), (a + b) * 0.5 * tall), col)


func _chain(j: Node3D, pts: Array, ra: float, rb: float, col: Color) -> void:
	for k in pts.size() - 1:
		var n := float(pts.size() - 1)
		_cone(j, pts[k], pts[k + 1], lerpf(ra, rb, k / n), lerpf(ra, rb, (k + 1) / n), col)
		if k > 0:
			_ball(j, pts[k], Vector3.ONE * lerpf(ra, rb, k / n), col, Vector3.ZERO, true)


func _eyes(at: Vector3, r: float, ring := Color.TRANSPARENT) -> void:
	lids.position = Vector3(0, at.y, 0) * tall
	for s in [-1.0, 1.0]:
		if ring.a > 0.0:
			_ball(head, Vector3(s * at.x, at.y, at.z + r * 0.35), Vector3(r, r, r * 0.6) * 1.45, ring)
		_ball(lids, Vector3(s * at.x, 0, at.z), Vector3(r, r * 1.1, r * 0.8), INK)
		_ball(lids, Vector3(s * at.x - r * 0.3, r * 0.4, at.z - r * 0.72), Vector3.ONE * r * 0.22, Color(0.92, 0.92, 0.95), Vector3.ZERO, true)


func _weld() -> void:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.vertex_color_use_as_albedo = true
		_skin.vertex_color_is_srgb = true
		_skin.roughness = 0.95
		_skin.metallic_specular = 0.25
	for j in _w:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _w[j][0]
		arr[Mesh.ARRAY_NORMAL] = _w[j][1]
		arr[Mesh.ARRAY_COLOR] = _w[j][2]
		arr[Mesh.ARRAY_INDEX] = _w[j][3]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = _skin
		j.add_child(mi)
	_w.clear()


# ---------- what they have in common ----------

func _four(c: Color, fur: Color, pale: Color) -> void:  # a body on four legs, a blanket over it, and two bags
	_ball(self, Vector3(0, 0.47, -0.10), Vector3(0.118, 0.135, 0.160), fur)
	_ball(self, Vector3(0, 0.48, 0.10), Vector3(0.112, 0.125, 0.175), fur)
	_ball(self, Vector3(0, 0.44, -0.15), Vector3(0.096, 0.120, 0.115), pale)
	_cone(self, Vector3(0, 0.50, -0.18), Vector3(0, 0.63, -0.265), 0.085, 0.064, fur)
	_ball(self, Vector3(0, 0.495, 0.02), Vector3(0.126, 0.130, 0.120), c)
	_ball(self, Vector3(0, 0.555, -0.215), Vector3(0.090, 0.030, 0.075), c.lightened(0.12), Vector3(-0.75, 0, 0))
	for s in [-1.0, 1.0]:
		_box(self, Vector3(s * 0.142, 0.475, 0.03), Vector3(0.060, 0.130, 0.170), Color(0.24, 0.19, 0.14), Vector3(0, 0, s * 0.10))
		_box(self, Vector3(s * 0.150, 0.535, 0.03), Vector3(0.066, 0.030, 0.176), Color(0.17, 0.13, 0.10), Vector3(0, 0, s * 0.10))


func _coat(c: Color, wide: float, heavy: bool, bare: bool, fur: Color, pale: Color) -> void:  # its own fur and a scarf, or a short plain jacket
	if bare:
		_ball(self, Vector3(0, 0.62, 0), Vector3(0.112 * wide, 0.165, 0.105), fur)
		_ball(self, Vector3(0, 0.47, -0.01), Vector3(0.138 * wide, 0.160, 0.132), fur)
		_ball(self, Vector3(0, 0.50, -0.040), Vector3(0.100 * wide, 0.170, 0.112), pale)
		_ball(self, Vector3(0, 0.755, 0), Vector3(0.092 * wide, 0.038, 0.094), c)
		_box(self, Vector3(0.045, 0.66, -0.112), Vector3(0.050, 0.17, 0.018), c.darkened(0.1), Vector3(0.12, 0, 0.12))
		return
	var d := c.darkened(0.25)
	_ball(self, Vector3(0, 0.62, 0), Vector3(0.118 * wide, 0.165, 0.105 * (1.25 if heavy else 1.0)), c)
	_ball(self, Vector3(0, 0.48, -0.01), Vector3(0.128 * wide, 0.140, 0.122 * (1.25 if heavy else 1.0)), c)
	_ball(self, Vector3(0, 0.40, 0.0), Vector3(0.120 * wide, 0.095, 0.116), fur)
	_ball(self, Vector3(0, 0.765, 0), Vector3(0.075 * wide, 0.035, 0.078), d)
	for k in 3:
		_ball(self, Vector3(0.012, 0.64 - 0.075 * k, -(0.112 + 0.012 * k) * (1.22 if heavy else 1.0)), Vector3.ONE * 0.010, d.darkened(0.3), Vector3.ZERO, true)


func _sleeves(c: Color, skin: Color, r: float, claws := true) -> void:
	if kind in FOURS:
		return
	for a in arms:
		_ball(a, Vector3(0, -0.01, 0), Vector3.ONE * r * 1.25, c)
		_cone(a, Vector3.ZERO, Vector3(0, -0.155, 0.012), r * 1.15, r * 0.95, c)
		_cone(a, Vector3(0, -0.15, 0.012), Vector3(0, -0.285, 0), r, r * 0.9, c.darkened(0.1))
		_ball(a, Vector3(0, -0.315, -0.004), Vector3(r * 0.95, r * 1.15, r * 0.95), skin)
		if claws:
			for k in 3:
				_cone(a, Vector3((k - 1) * r * 0.55, -0.335, -r * 0.5), Vector3((k - 1) * r * 0.62, -0.372, -r * 0.8), r * 0.26, 0.0, INK)


func _paws(fur: Color, dark: Color, r: float, hoof := false) -> void:  # an animal's leg: knee forward, heel up, a broad foot
	for l in (legs + arms if kind in FOURS else legs):
		_cone(l, Vector3(0, 0.03, 0), Vector3(0, -0.16, -0.030), r * 1.5, r, dark)
		_cone(l, Vector3(0, -0.155, -0.030), Vector3(0, -0.285, 0.030), r, r * 0.72, fur)
		_cone(l, Vector3(0, -0.28, 0.030), Vector3(0, -0.335, -0.005), r * 0.75, r * 0.9, fur)
		_ball(l, Vector3(0, -0.335, -0.035), Vector3(r * 1.2, 0.025, r * 1.9), INK.lightened(0.08) if hoof else fur.darkened(0.15))


# ---------- the people with names ----------

func _walrus(fur: Color, pale: Color) -> void:
	_sleeves(Color(0.13, 0.15, 0.20), fur, 0.050)
	_paws(fur, Color(0.10, 0.11, 0.14), 0.050)
	_ball(head, Vector3(0, 0.085, 0.01), Vector3(0.120, 0.112, 0.118), fur)
	_ball(head, Vector3(0, 0.005, 0.02), Vector3(0.130, 0.075, 0.115), fur.darkened(0.06))  # folds of neck
	for s in [-1.0, 1.0]:
		_ball(head, Vector3(s * 0.040, 0.045, -0.105), Vector3(0.052, 0.044, 0.050), pale)
		for k in 6:  # the moustache: ropes of kelp
			var x: float = s * (0.014 + k * 0.014)
			_cone(head, Vector3(x, 0.035, -0.142 + k * 0.006), Vector3(x * 1.55, -0.085 + 0.008 * absf(k - 2.0) * 2.0, -0.135 + k * 0.010), 0.011, 0.003, Color(0.25, 0.30, 0.17).darkened(0.10 * (k % 3)))
		var long := 0.085 if s > 0.0 else 0.040  # one tusk broken long ago
		_cone(head, Vector3(s * 0.034, 0.018, -0.135), Vector3(s * 0.040, 0.018 - long, -0.150), 0.014, 0.004 if s > 0.0 else 0.012, BONE)
		for k in 4:  # barnacles on his shoulders
			var at := Vector3(s * (0.120 + 0.016 * (k % 2)), 0.735 - 0.022 * k, 0.03 - 0.034 * k)
			_cone(self, at, at + Vector3(s * 0.020, 0.012, 0), 0.017 - 0.002 * k, 0.008, Color(0.66, 0.66, 0.62))
	_ball(head, Vector3(0, 0.072, -0.150), Vector3(0.026, 0.017, 0.014), INK)
	_eyes(Vector3(0.058, 0.118, -0.088), 0.0125, fur.darkened(0.25))
	_box(head, Vector3(0, 0.185, 0.005), Vector3(0.20, 0.050, 0.20), Color(0.09, 0.11, 0.17))  # the ferryman's cap
	_ball(head, Vector3(0, 0.210, 0.008), Vector3(0.122, 0.030, 0.122), Color(0.11, 0.13, 0.20))
	_box(head, Vector3(0, 0.163, -0.118), Vector3(0.15, 0.012, 0.075), INK, Vector3(-0.25, 0, 0))
	_ball(tail, Vector3(0, -0.14, 0.11), Vector3(0.095, 0.022, 0.120), fur.darkened(0.1), Vector3(0.75, 0, 0))


func _bird(fur: Color, pale: Color, look: Dictionary) -> void:
	var beak: Color = look.get("beak", Color(0.62, 0.46, 0.22))
	var crow := kind == "crow"
	for a in arms:  # a wing that ends in three long feathers it can hold things with
		_ball(a, Vector3(0, -0.07, 0.01), Vector3(0.036, 0.115, 0.064), fur)
		_ball(a, Vector3(0, -0.20, 0.012), Vector3(0.030, 0.110, 0.055), fur.darkened(0.14))
		for k in 3:
			_ball(a, Vector3(0, -0.285, -0.022 + k * 0.024), Vector3(0.011, 0.066, 0.018), fur.darkened(0.30 + 0.06 * k), Vector3((k - 1) * 0.16, 0, 0))
		for k in 3:
			_ball(a, Vector3(0.024 if a == arms[1] else -0.024, -0.10 - 0.05 * k, 0.012), Vector3(0.014, 0.008, 0.042), pale)
	for l in legs:
		_ball(l, Vector3(0, -0.04, 0), Vector3(0.056, 0.085, 0.062), fur.darkened(0.1))
		_cone(l, Vector3(0, -0.09, 0), Vector3(0, -0.215, 0.030), 0.017, 0.013, beak.darkened(0.25))
		_cone(l, Vector3(0, -0.21, 0.030), Vector3(0, -0.345, 0), 0.014, 0.012, beak.darkened(0.25))
		for k in [-1, 0, 1, 3]:
			_cone(l, Vector3(0, -0.342, 0), Vector3(k * 0.034, -0.352, -0.075) if k < 3 else Vector3(0, -0.352, 0.050), 0.011, 0.004, beak.darkened(0.3))
	_ball(head, Vector3(0, 0.085, 0), Vector3(0.108, 0.108, 0.112), fur)
	_ball(head, Vector3(0, 0.000, 0), Vector3(0.082, 0.070, 0.082), fur.darkened(0.05))
	_ball(head, Vector3(0, 0.045, -0.042), Vector3(0.078, 0.062, 0.070), pale if not crow else fur)
	var long := 0.135 if crow else 0.085
	_cone(head, Vector3(0, 0.080, -0.088), Vector3(0, 0.055, -0.088 - long), 0.032, 0.002, beak)
	_cone(head, Vector3(0, 0.062, -0.085), Vector3(0, 0.048, -0.080 - long * 0.8), 0.022, 0.002, beak.darkened(0.25))
	for s in [-1.0, 1.0]:  # the pale brow a wren has
		if not crow:
			_ball(head, Vector3(s * 0.066, 0.136, -0.066), Vector3(0.012, 0.010, 0.044), pale.lightened(0.12), Vector3(0.1, s * -0.55, 0))
	_eyes(Vector3(0.058, 0.103, -0.087), 0.0165 if not crow else 0.014, pale if not crow else Color(0.55, 0.52, 0.48))
	var crest: int = look.get("crest", 3)
	for k in crest:
		_cone(head, Vector3(0, 0.180 - 0.016 * k, 0.000 + 0.032 * k), Vector3(0, 0.272 - 0.036 * k, 0.085 + 0.030 * k), 0.022, 0.003, look.get("tip", fur.darkened(0.3)), 0.45)
	var up: float = look.get("cock", -0.2)  # a wren's tail stands straight up
	for k in [-2, -1, 0, 1, 2]:
		var dir := Vector3(k * 0.16, sin(up), cos(up)).normalized()
		_ball(tail, dir * 0.105, Vector3(0.019, 0.007, 0.115), fur.darkened(0.16 + 0.07 * absi(k)), Vector3(-up, k * 0.16, 0))


func _ox(fur: Color, pale: Color) -> void:
	var stone := Color(0.36, 0.37, 0.38)
	var vest := Color(0.62, 0.36, 0.13)
	_sleeves(Color(0.20, 0.23, 0.28), fur, 0.062, false)
	for a in arms:
		for k in 2:
			_ball(a, Vector3((k - 0.5) * 0.044, -0.345, -0.016), Vector3(0.022, 0.026, 0.030), INK.lightened(0.1))
	_paws(fur, Color(0.17, 0.19, 0.23), 0.056, true)
	_ball(self, Vector3(0, 0.60, 0.0), Vector3(0.192, 0.170, 0.150), vest)  # his harbour vest
	for s in [-1.0, 1.0]:
		_box(self, Vector3(s * 0.085, 0.60, -0.134), Vector3(0.026, 0.23, 0.030), Color(0.66, 0.66, 0.60), Vector3(0.05, 0, s * 0.06))
		for k in 4:  # slabs of stone where his shoulders should be
			_box(self, Vector3(s * (0.100 + 0.040 * k), 0.800 - 0.026 * k * k * 0.55, 0.020 + 0.012 * (k % 2)), Vector3(0.074, 0.046, 0.165 - 0.018 * k), stone.darkened(0.07 * (k % 2)), Vector3(0.10 * (k % 2), s * 0.14 * k, s * (-0.12 - 0.22 * k)))
	_ball(self, Vector3(0, 0.765, 0.05), Vector3(0.130, 0.085, 0.110), fur)
	_ball(head, Vector3(0, 0.095, 0), Vector3(0.100, 0.100, 0.108), fur)
	_ball(head, Vector3(0, 0.045, -0.090), Vector3(0.070, 0.064, 0.086), fur.lerp(pale, 0.35))
	_ball(head, Vector3(0, 0.028, -0.148), Vector3(0.060, 0.046, 0.032), pale.darkened(0.25))
	for s in [-1.0, 1.0]:
		_ball(head, Vector3(s * 0.026, 0.036, -0.176), Vector3(0.011, 0.014, 0.008), INK)
		_ball(head, Vector3(s * 0.122, 0.098, 0.020), Vector3(0.052, 0.014, 0.030), fur.darkened(0.15), Vector3(0, 0, s * -0.40))
		var horn: Array = [Vector3(s * 0.070, 0.160, 0.010), Vector3(s * 0.150, 0.172, -0.005), Vector3(s * 0.200, 0.215, -0.040), Vector3(s * 0.205, 0.285, -0.070)]
		if s < 0.0:  # chipped
			horn = horn.slice(0, 3)
		_chain(head, horn, 0.033, 0.006 if s > 0.0 else 0.020, BONE.darkened(0.15))
	_box(head, Vector3(0, 0.150, -0.080), Vector3(0.130, 0.040, 0.050), stone, Vector3(0.35, 0, 0))
	_eyes(Vector3(0.060, 0.108, -0.088), 0.0125, fur.darkened(0.3))
	_ball(head, Vector3(0, 0.200, 0.015), Vector3(0.082, 0.060, 0.092), Color(0.72, 0.70, 0.62))  # hard hat, between the horns
	_ball(head, Vector3(0, 0.178, -0.005), Vector3(0.096, 0.008, 0.120), Color(0.66, 0.64, 0.56))
	_chain(tail, [Vector3(0, 0.07, -0.05), Vector3(0, 0.02, 0.03), Vector3(0, -0.10, 0.045)], 0.018, 0.011, fur)
	_ball(tail, Vector3(0, -0.125, 0.046), Vector3(0.024, 0.042, 0.024), fur.darkened(0.45))


func _moth(fur: Color, pale: Color, wing: Color) -> void:
	_sleeves(fur.darkened(0.1), fur.darkened(0.3), 0.030, false)
	for a in arms:
		for k in 2:
			_cone(a, Vector3((k - 0.5) * 0.022, -0.325, 0), Vector3((k - 0.5) * 0.030, -0.362, -0.018), 0.009, 0.003, fur.darkened(0.45))
	for l in legs:
		_cone(l, Vector3(0, 0.02, 0), Vector3(0, -0.18, -0.022), 0.042, 0.024, fur.darkened(0.25))
		_cone(l, Vector3(0, -0.18, -0.022), Vector3(0, -0.335, 0.012), 0.024, 0.016, fur.darkened(0.4))
		_ball(l, Vector3(0, -0.343, -0.018), Vector3(0.022, 0.014, 0.045), fur.darkened(0.45))
	for k in 11:  # the ruff
		var a := TAU * k / 11.0
		_ball(self, Vector3(sin(a) * 0.078, 0.765 + 0.016 * cos(a), cos(a) * 0.074), Vector3(0.044, 0.050, 0.044), pale.darkened(0.05 * (k % 2)))
	_ball(head, Vector3(0, 0.085, 0), Vector3(0.090, 0.092, 0.088), fur.lightened(0.1))
	_ball(head, Vector3(0, 0.165, 0.005), Vector3(0.058, 0.034, 0.056), pale)
	_eyes(Vector3(0.056, 0.092, -0.062), 0.030)
	_chain(head, [Vector3(0, 0.040, -0.078), Vector3(0, 0.014, -0.098), Vector3(0, 0.022, -0.116), Vector3(0, 0.036, -0.106)], 0.007, 0.004, fur.darkened(0.4))
	for s in [-1.0, 1.0]:
		var bow: Array = [Vector3(s * 0.030, 0.165, -0.030), Vector3(s * 0.066, 0.240, -0.062), Vector3(s * 0.118, 0.292, -0.066), Vector3(s * 0.176, 0.306, -0.044)]
		_chain(head, bow, 0.0075, 0.003, fur.darkened(0.25))
		for k in 7:  # antennae like feathers
			var f := 0.18 + k * 0.125
			var at: Vector3 = bow[0].lerp(bow[1], f * 3.0) if f < 0.3334 else (bow[1].lerp(bow[2], f * 3.0 - 1.0) if f < 0.6667 else bow[2].lerp(bow[3], minf(f * 3.0 - 2.0, 1.0)))
			var l := 0.050 * sin(0.5 + f * 2.3)
			for o in [-1.0, 1.0]:
				_cone(head, at, at + Vector3(s * 0.35 * l, o * l * 0.8, o * l * -0.4), 0.0048, 0.002, pale.darkened(0.15))
		# wings folded round her like a shawl
		_ball(self, Vector3(s * 0.108, 0.520, 0.050), Vector3(0.118, 0.250, 0.036), wing, Vector3(0.06, s * 0.98, s * 0.16))
		_ball(self, Vector3(s * 0.098, 0.365, 0.078), Vector3(0.100, 0.130, 0.026), wing.darkened(0.16), Vector3(0.14, s * 0.60, s * 0.26))
		_ball(self, Vector3(s * 0.132, 0.580, 0.082), Vector3(0.032, 0.038, 0.018), pale, Vector3(0.06, s * 0.98, 0))
		_ball(self, Vector3(s * 0.139, 0.580, 0.088), Vector3(0.017, 0.021, 0.016), fur.darkened(0.55), Vector3(0.06, s * 0.98, 0))


# ---------- the crowd ----------

func _newt(skin: Color, pale: Color, cap: Color) -> void:  # its toadstool keeps the rain off
	_sleeves(skin.darkened(0.25), skin, 0.034, false)
	for a in arms:
		for k in 3:
			_cone(a, Vector3((k - 1) * 0.014, -0.325, 0), Vector3((k - 1) * 0.030, -0.368, -0.012), 0.009, 0.009, skin)
	_paws(skin, skin.darkened(0.3), 0.036)
	_ball(head, Vector3(0, 0.070, -0.010), Vector3(0.118, 0.082, 0.112), skin)
	_ball(head, Vector3(0, 0.042, -0.045), Vector3(0.108, 0.048, 0.090), pale)
	_eyes(Vector3(0.082, 0.098, -0.076), 0.018, skin.lightened(0.1))
	_cone(head, Vector3(0, 0.130, 0.01), Vector3(0, 0.185, 0.015), 0.070, 0.055, BONE)
	_ball(head, Vector3(0, 0.188, 0.015), Vector3(0.212, 0.016, 0.212), BONE.darkened(0.25))
	_ball(head, Vector3(0, 0.198, 0.015), Vector3(0.222, 0.092, 0.222), cap)
	for k in 7:
		var a := k * 2.4
		var r := 0.07 + 0.018 * k
		var y := 0.092 * sqrt(maxf(1.0 - pow(r / 0.222, 2.0), 0.0))
		_ball(head, Vector3(cos(a) * r, 0.196 + y, 0.015 + sin(a) * r), Vector3(0.024, 0.010, 0.024) * (1.0 - 0.06 * k), BONE, Vector3(sin(a) * r * 3.0, 0, -cos(a) * r * 3.0), true)
	_chain(tail, [Vector3(0, 0, 0), Vector3(0, -0.14, 0.12), Vector3(0, -0.25, 0.27), Vector3(0, -0.24, 0.40)], 0.050, 0.008, skin.darkened(0.08))


func _dandelion(fur: Color, pale: Color) -> void:  # a lion whose mane is a dandelion clock
	_sleeves(fur.darkened(0.15), fur, 0.044)
	_paws(fur, fur.darkened(0.3), 0.044)
	_ball(head, Vector3(0, 0.085, 0), Vector3(0.096, 0.094, 0.092), fur)
	_ball(head, Vector3(0, 0.050, -0.070), Vector3(0.056, 0.044, 0.050), pale)
	_ball(head, Vector3(0, 0.074, -0.116), Vector3(0.022, 0.014, 0.012), INK)
	_eyes(Vector3(0.044, 0.108, -0.078), 0.0135)
	for k in 46:
		var y := 1.0 - 2.0 * (k + 0.5) / 46.0
		var a := k * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.z < -0.50 or d.y < -0.75:
			continue
		var c := Vector3(0, 0.085, 0.015)
		_cone(head, c + d * 0.08, c + d * 0.185, 0.0035, 0.0035, Color(0.52, 0.54, 0.38))
		_ball(head, c + d * 0.197, Vector3.ONE * 0.029, Color(0.84, 0.84, 0.80).darkened(0.10 * (k % 3)), Vector3.ZERO, true)
	_chain(tail, [Vector3(0, 0, 0), Vector3(0, -0.10, 0.14), Vector3(0, -0.02, 0.27)], 0.014, 0.010, fur)
	for k in 8:
		var a := TAU * k / 8.0
		_ball(tail, Vector3(cos(a) * 0.030, 0.015 + sin(a) * 0.030, 0.30), Vector3.ONE * 0.022, Color(0.80, 0.80, 0.76), Vector3.ZERO, true)


func _shell(fur: Color, pale: Color, shell: Color) -> void:  # a stooped mole with its house on its back
	_sleeves(fur.darkened(0.15), pale.darkened(0.15), 0.046)
	_paws(fur, fur.darkened(0.3), 0.046)
	for s in [-1.0, 1.0]:
		for k in 15:
			var a := k * 0.50
			var r := 0.150 * exp(-k * 0.125)
			_ball(self, Vector3(s * (0.018 + 0.0040 * k), 0.60 + sin(a) * r, 0.190 + cos(a) * r), Vector3(0.060, 0.072, 0.072) * (exp(-k * 0.085) * 1.06), shell.darkened(0.16 * (k % 2)).lerp(BONE, 0.02 * k))
	_ball(head, Vector3(0, 0.080, 0), Vector3(0.094, 0.088, 0.100), fur)
	_cone(head, Vector3(0, 0.070, -0.060), Vector3(0, 0.040, -0.185), 0.058, 0.018, fur.lerp(pale, 0.3))
	for k in 5:  # a soft star of a nose
		var a := TAU * k / 5.0 + 0.3
		_ball(head, Vector3(cos(a) * 0.018, 0.038 + sin(a) * 0.018, -0.192), Vector3.ONE * 0.012, Color(0.60, 0.36, 0.36), Vector3.ZERO, true)
	_eyes(Vector3(0.048, 0.104, -0.078), 0.0095)
	_ball(tail, Vector3(0, -0.06, 0.05), Vector3(0.020, 0.060, 0.020), fur.darkened(0.1), Vector3(-0.5, 0, 0))


func _beast(what: String, fur: Color, pale: Color) -> void:
	_sleeves(fur.darkened(0.3), fur, 0.036, what != "goat")
	_paws(fur, fur.darkened(0.45), 0.036, what == "goat")
	_ball(head, Vector3(0, 0.090, 0), Vector3(0.088, 0.088, 0.092), fur)
	var long: float = {"goat": 0.165, "fox": 0.170, "hare": 0.120}[what]
	_cone(head, Vector3(0, 0.078, -0.045), Vector3(0, 0.045, -long), 0.060, 0.024, fur.lerp(pale, 0.45))
	_ball(head, Vector3(0, 0.046, -long), Vector3(0.026, 0.024, 0.022), pale)
	_ball(head, Vector3(0, 0.058, -long - 0.016), Vector3(0.015, 0.011, 0.010), INK)
	_eyes(Vector3(0.054, 0.112, -0.064), 0.0135)
	for s in [-1.0, 1.0]:
		match what:
			"goat":
				_ball(head, Vector3(s * 0.112, 0.100, 0.02), Vector3(0.050, 0.014, 0.026), fur.darkened(0.1), Vector3(0, 0, s * -0.45))
				_chain(head, [Vector3(s * 0.034, 0.165, -0.010), Vector3(s * 0.050, 0.245, 0.030), Vector3(s * 0.078, 0.275, 0.095), Vector3(s * 0.100, 0.245, 0.145)], 0.020, 0.004, BONE.darkened(0.35))
			"fox":
				_cone(head, Vector3(s * 0.055, 0.145, 0.01), Vector3(s * 0.082, 0.265, 0.020), 0.038, 0.002, fur.darkened(0.35), 0.5)
				_ball(head, Vector3(s * 0.046, 0.055, -0.030), Vector3(0.040, 0.038, 0.052), pale)
			"hare":
				_ball(head, Vector3(s * 0.052, 0.255, 0.045), Vector3(0.026, 0.115, 0.014), fur.darkened(0.08), Vector3(0.35, 0, s * -0.16))
				_ball(head, Vector3(s * 0.052, 0.252, 0.034), Vector3(0.016, 0.090, 0.008), pale, Vector3(0.35, 0, s * -0.16))
	if what == "goat":
		_cone(head, Vector3(0, 0.030, -0.120), Vector3(0, -0.060, -0.125), 0.018, 0.002, pale)
		_cone(tail, Vector3(0, 0, 0), Vector3(0, 0.03, 0.08), 0.026, 0.006, fur)
	elif what == "fox":
		_ball(tail, Vector3(0, -0.10, 0.10), Vector3(0.042, 0.120, 0.046), fur, Vector3(-0.60, 0, 0))
		_ball(tail, Vector3(0, -0.20, 0.17), Vector3(0.032, 0.055, 0.034), pale, Vector3(-0.60, 0, 0))
	else:
		_ball(tail, Vector3(0, -0.01, 0.04), Vector3.ONE * 0.038, pale)


# ---------- alive ----------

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
	blink -= d
	for i in 2:
		legs[i].rotation.x = sin(stride + PI * i) * 0.5 * walk
		arms[i].rotation.x = lerpf(arms[i].rotation.x, reach[i] + (sin(stride + PI * (1 - i)) * (0.5 if kind in FOURS else 0.35) * walk if reach[i] == 0.0 else 0.0), 1.0 - exp(-9.0 * d))
	tail.rotation.y = sin(stride * 0.5 + blink * 0.3) * (0.06 + 0.14 * walk)
	var want := Vector2(nod, sin(stride * 0.1) * 0.06)
	if gaze != null:
		var g: Vector3 = gaze.global_position if gaze is Node3D else gaze
		var to := (global_transform.affine_inverse() * g) - head.position - Vector3(0, 0.1 * tall, 0)
		want = Vector2(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 0.6), clampf(atan2(-to.x, -to.z), -1.25, 1.25))
	head.rotation.x = lerpf(head.rotation.x, want.x, 1.0 - exp(-5.0 * d))
	head.rotation.y = lerpf(head.rotation.y, want.y, 1.0 - exp(-6.0 * d))
	lids.scale.y = 0.08 if blink < 0.0 else 1.0
	if blink < -0.12:
		blink = randf_range(1.8, 4.5)
