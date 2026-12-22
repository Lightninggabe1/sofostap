class_name Hats
extends RefCounted
## Hats for free roam (design/roam.md): bought once with gold, worn by any of your toys. Looks only.
## Each is built from simple felt shapes, measured in head-widths, so one hat fits every toy.

## [id, name, price]
const LIST := [
	["bow", "Big bow", 35], ["party", "Party hat", 40], ["beanie", "Bobble hat", 50],
	["straw", "Straw hat", 60], ["chef", "Chef's hat", 60], ["flowers", "Flower crown", 70],
	["sailor", "Sailor's cap", 75], ["topper", "Top hat", 90], ["pirate", "Pirate hat", 100],
	["wizard", "Wizard's hat", 120], ["frog", "Froggy hood", 130], ["crown", "Royal crown", 250],
]
static var _tops := {}  # scanned mesh -> [top, how wide], worked out once


static func row(id: String) -> Array:
	for r in LIST:
		if r[0] == id:
			return r
	return []


static func worn(toy: String) -> String:
	return str((Stash.d["wears"] as Dictionary).get(toy, ""))


## Put on (or take off) whatever this toy should be wearing. `model` is what Plush or ToyModel built.
static func dress(model: Node3D, toy: String) -> void:
	var old = model.get_meta("hat") if model.has_meta("hat") else null
	if old != null and is_instance_valid(old):
		(old as Node).free()
	model.remove_meta("hat")
	var id := worn(toy)
	if id == "" or row(id).is_empty():
		return
	var head = model.get_meta("head") if model.has_meta("head") else null
	var hat := make(id)
	if head != null and (head as Node3D).get_child_count() > 0:
		var skull: Node3D = (head as Node3D).get_child(0)
		(head as Node3D).add_child(hat)
		hat.position = skull.position + Vector3(0, skull.scale.y * 0.8, skull.scale.z * 0.06)
		hat.scale = Vector3.ONE * skull.scale.x
	else:
		var body: Node3D = model.get_meta("body")
		var t := _scan_top(body)
		if t.is_empty():
			hat.free()
			return
		body.add_child(hat)
		hat.position = t[0]
		hat.scale = Vector3.ONE * float(t[1])
	hat.rotation = Vector3(0.05, 0, -0.09)  # a little to one side
	model.set_meta("hat", hat)


## Where a scanned toy's head ends: the middle of its highest slice, in the body's space.
static func _scan_top(body: Node3D) -> Array:
	var big: MeshInstance3D = null
	var most := 0.0
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var v: float = (mi as MeshInstance3D).get_aabb().get_volume() * absf((mi as MeshInstance3D).scale.x)
		if (mi as MeshInstance3D).mesh is ArrayMesh and v > most:
			most = v
			big = mi
	if big == null:
		return []
	var key := big.mesh.get_rid()
	if not _tops.has(key):
		var to := Transform3D.IDENTITY
		var n: Node = big
		while n != body:
			to = (n as Node3D).transform * to
			n = n.get_parent()
		var pts: PackedVector3Array = PackedVector3Array()
		for s in big.mesh.get_surface_count():
			pts.append_array(big.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
		var hi := -INF
		var lo := INF
		for i in range(0, pts.size(), 3):
			var y := (to * pts[i]).y
			hi = maxf(hi, y)
			lo = minf(lo, y)
		var cut := hi - (hi - lo) * 0.1
		var sum := Vector3.ZERO
		var c := 0
		for i in range(0, pts.size(), 3):
			var p := to * pts[i]
			if p.y > cut:
				sum += p
				c += 1
		var mid := sum / maxf(c, 1.0)
		_tops[key] = [Vector3(mid.x, hi - (hi - lo) * 0.035, mid.z), (hi - lo) * 0.19]
	return _tops[key]


static func _b(n: Node3D, col: Color, at: Vector3, size: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := Plush.blob(n, Plush.fabric(col), at, size, 14)
	mi.rotation = rot
	return mi


static func _cone(n: Node3D, col: Color, y: float, h: float, r0: float, r1: float, rot := Vector3.ZERO, z := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	mi.mesh = c
	mi.material_override = Plush.fabric(col)
	mi.position = Vector3(0, y + h * 0.5, z)
	mi.rotation = rot
	n.add_child(mi)
	return mi


## One hat: 1 unit is the head's half-width, y 0 the top of the head.
static func make(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Hat"
	match id:
		"bow":
			var red := Color(0.92, 0.25, 0.38)
			for s in [-1.0, 1.0]:
				_b(n, red, Vector3(s * 0.48, 0.32, -0.1), Vector3(0.44, 0.34, 0.18), Vector3(0, 0, s * 0.35))
				_b(n, red.darkened(0.12), Vector3(s * 0.26, 0.02, -0.16), Vector3(0.13, 0.32, 0.07), Vector3(0, 0, s * 0.5))
			_b(n, red.darkened(0.2), Vector3(0, 0.28, -0.12), Vector3(0.17, 0.19, 0.2))
		"party":
			for k in 5:
				_cone(n, [Color(1.0, 0.82, 0.3), Color(0.35, 0.7, 0.95)][k % 2], k * 0.27, 0.271, 0.68 - k * 0.13, 0.55 - k * 0.13)
			_b(n, Color(1.0, 0.45, 0.6), Vector3(0, 1.42, 0), Vector3(0.2, 0.2, 0.2))
		"beanie":
			_b(n, Color(0.85, 0.3, 0.3), Vector3(0, -0.04, 0), Vector3(0.94, 0.72, 0.94))
			_cone(n, Color(0.97, 0.94, 0.88), -0.2, 0.3, 0.98, 0.95)
			_b(n, Color(0.97, 0.94, 0.88), Vector3(0, 0.76, 0), Vector3(0.26, 0.26, 0.26))
		"straw":
			_cone(n, Color(0.93, 0.8, 0.5), -0.06, 0.07, 1.55, 1.5)
			_cone(n, Color(0.86, 0.28, 0.26), 0.0, 0.2, 0.83, 0.81)
			_b(n, Color(0.95, 0.83, 0.54), Vector3(0, 0.18, 0), Vector3(0.8, 0.5, 0.8))
		"chef":
			_cone(n, Color(0.98, 0.98, 0.96), -0.08, 0.6, 0.72, 0.76)
			for k in 6:
				_b(n, Color(1.0, 1.0, 0.98), Vector3(cos(k * TAU / 6.0) * 0.46, 0.74, sin(k * TAU / 6.0) * 0.46), Vector3(0.44, 0.4, 0.44))
			_b(n, Color(1.0, 1.0, 0.98), Vector3(0, 0.92, 0), Vector3(0.5, 0.4, 0.5))
		"flowers":
			for k in 11:
				var a := k * TAU / 11.0
				var at := Vector3(cos(a) * 0.86, -0.08, sin(a) * 0.86)
				_b(n, Color(0.32, 0.56, 0.28), at, Vector3(0.2, 0.09, 0.2))
				_b(n, [Color(1.0, 0.6, 0.72), Color(1.0, 0.9, 0.5), Color(0.75, 0.68, 1.0)][k % 3], at + Vector3(0, 0.1, 0), Vector3(0.2, 0.13, 0.2))
				_b(n, Color(1.0, 0.98, 0.9), at + Vector3(0, 0.2, 0), Vector3(0.08, 0.06, 0.08))
		"sailor":
			_cone(n, Color(0.97, 0.97, 0.95), -0.05, 0.34, 0.8, 0.9)
			_cone(n, Color(0.16, 0.26, 0.5), -0.07, 0.14, 0.83, 0.84)
			_b(n, Color(0.97, 0.97, 0.95), Vector3(0, 0.29, 0), Vector3(0.88, 0.16, 0.88))
			for s in [-1.0, 1.0]:
				_b(n, Color(0.16, 0.26, 0.5), Vector3(s * 0.09, -0.16, 0.86), Vector3(0.07, 0.28, 0.03), Vector3(0.3, 0, s * 0.2))
		"topper":
			_cone(n, Color(0.13, 0.12, 0.17), -0.05, 0.07, 1.2, 1.2)
			_cone(n, Color(0.13, 0.12, 0.17), 0.0, 1.05, 0.7, 0.78)
			_cone(n, Color(0.62, 0.2, 0.55), 0.02, 0.2, 0.73, 0.735)
		"pirate":
			var black := Color(0.14, 0.13, 0.17)
			_b(n, black, Vector3(0, 0.16, 0), Vector3(0.85, 0.5, 0.8))
			_b(n, black, Vector3(0, 0.3, -0.5), Vector3(1.35, 0.55, 0.2), Vector3(0.25, 0, 0))
			_b(n, black, Vector3(0, 0.22, 0.45), Vector3(1.25, 0.45, 0.2), Vector3(-0.25, 0, 0))
			_b(n, Color(0.96, 0.95, 0.9), Vector3(0, 0.42, -0.68), Vector3(0.2, 0.19, 0.08))
			_b(n, Color(0.96, 0.95, 0.9), Vector3(0, 0.26, -0.7), Vector3(0.12, 0.1, 0.07))
			for s in [-1.0, 1.0]:
				_b(n, black, Vector3(s * 0.08, 0.43, -0.755), Vector3(0.05, 0.055, 0.03))
		"wizard":
			_cone(n, Color(0.3, 0.24, 0.6), -0.06, 0.08, 1.45, 1.42)
			_cone(n, Color(0.95, 0.76, 0.32), 0.0, 0.17, 0.8, 0.75)
			_cone(n, Color(0.3, 0.24, 0.6), 0.0, 1.0, 0.78, 0.36)
			_cone(n, Color(0.3, 0.24, 0.6), 0.93, 0.75, 0.37, 0.04, Vector3(0.42, 0, 0.2), 0.12)
			for k in 5:
				_b(n, Color(1.0, 0.88, 0.45), Vector3(cos(k * 2.4) * (0.68 - k * 0.07), 0.3 + k * 0.14, sin(k * 2.4) * (0.68 - k * 0.07)), Vector3(0.08, 0.08, 0.08))
		"frog":
			var green := Color(0.42, 0.72, 0.32)
			_b(n, green, Vector3(0, -0.16, 0.06), Vector3(1.06, 0.7, 1.0))
			for s in [-1.0, 1.0]:
				_b(n, green, Vector3(s * 0.48, 0.52, -0.24), Vector3(0.32, 0.32, 0.3))
				_b(n, Color(1.0, 1.0, 0.96), Vector3(s * 0.48, 0.55, -0.4), Vector3(0.21, 0.21, 0.17))
				_b(n, Color(0.08, 0.08, 0.1), Vector3(s * 0.48, 0.55, -0.53), Vector3(0.1, 0.12, 0.06))
		"crown":
			var gold := Perf.mat(Color(1.0, 0.76, 0.28), 0.3)
			_cone(n, Color.WHITE, -0.06, 0.4, 0.74, 0.8).material_override = gold
			_b(n, Color(0.62, 0.12, 0.26), Vector3(0, 0.26, 0), Vector3(0.7, 0.34, 0.7))
			for k in 8:
				var a := k * TAU / 8.0
				var spike := _cone(n, Color.WHITE, 0.32, 0.34, 0.2, 0.02)
				spike.material_override = gold
				spike.position += Vector3(cos(a) * 0.76, 0, sin(a) * 0.76)
				Plush.blob(n, gold, Vector3(cos(a) * 0.76, 0.7, sin(a) * 0.76), Vector3(0.09, 0.09, 0.09), 8)
				if k % 2 == 0:
					Plush.blob(n, Perf.glow([Color(1.0, 0.3, 0.4), Color(0.4, 0.8, 1.0)][k / 2 % 2], 0.6), Vector3(cos(a + 0.39) * 0.77, 0.12, sin(a + 0.39) * 0.77), Vector3(0.1, 0.1, 0.1), 8)
	return n
