class_name Detail
extends RefCounted
## Detailed hand-built models shared by the chapters: cottages, the Glimmora Star's fittings,
## the Tonkinese gunboat's, army tents. Each builder returns a Node3D of plain meshes in its
## own local space; put it in the scene, place it, then flatten() it into the area so
## Perf.merge_static bakes all the little parts into a handful of draw calls.


## Moves every mesh under holder into `into`, keeping where it is, and frees the holder.
## holder must already be in the tree and placed.
static func flatten(holder: Node3D, into: Node3D) -> void:
	for mi in holder.find_children("*", "MeshInstance3D", true, false) + holder.find_children("*", "StaticBody3D", true, false):
		var xf: Transform3D = mi.global_transform
		mi.get_parent().remove_child(mi)
		into.add_child(mi)
		mi.global_transform = xf
	holder.queue_free()


# ---------- little shape helpers (all local to their parent) ----------

static func _m(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	return Perf.mat(col, rough, metal)


static func _add(p: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi


static func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _add(p, b, pos, mat, rot)


static func _cyl(p: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, sides := 10, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return _add(p, c, pos, mat, rot)


static func _ball(p: Node3D, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 4
	return _add(p, s, pos, mat)


static func _prism(p: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var pm := PrismMesh.new()
	pm.size = size
	return _add(p, pm, pos, mat, rot)


static func _ring(p: Node3D, r_in: float, r_out: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = 12
	t.ring_segments = 6
	return _add(p, t, pos, mat, rot)


## Something long from a to b: a round rod (rope, pole, pipe) or, with square, a beam.
static func _rod(p: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, square := false) -> MeshInstance3D:
	var mi: MeshInstance3D
	var len := (b - a).length()
	if square:
		mi = _box(p, Vector3(r * 2.0, len, r * 2.0), (a + b) * 0.5, mat)
	else:
		mi = _cyl(p, r, r, len, (a + b) * 0.5, mat, 6)
	var dir := (b - a) / maxf(len, 0.0001)
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.0001:
		mi.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	elif dir.y < 0.0:
		mi.basis = Basis(Vector3.RIGHT, PI)
	return mi


## A child node turned to face along -z after a yaw, for building one wall's details.
static func _face(p: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	p.add_child(n)
	return n


# ---------- cottages ----------

## A timber-framed cottage, w wide (x) and d deep (z), front facing -z, standing on y = 0.
## seed varies the shutters, flowers, door side and the odds and ends round it.
static func cottage(w: float, d: float, wall: Material, roof: Material, storeys := 1, seed := 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var root := Node3D.new()
	var h := 3.0 * storeys
	var base := 0.5 + h  # top of the walls
	var stone := Perf.surface("rock", Color(0.58, 0.55, 0.5), 0.95)
	var timber := _m(Color(0.32, 0.22, 0.15), 0.85)
	var dark := _m(Color(0.2, 0.14, 0.1), 0.9)
	var iron := _m(Color(0.16, 0.16, 0.17), 0.5, 0.6)
	var roof_col: Color = roof.albedo_color if roof is StandardMaterial3D else Color(0.6, 0.3, 0.2)
	# a stone plinth with a lip, the walls, and a damp-darkened band at the foot of them
	_box(root, Vector3(w + 0.3, 0.5, d + 0.3), Vector3(0, 0.25, 0), stone)
	_box(root, Vector3(w + 0.4, 0.08, d + 0.4), Vector3(0, 0.5, 0), stone)
	_box(root, Vector3(w, h, d), Vector3(0, 0.5 + h * 0.5, 0), wall)
	# the timber frame: corner posts, a rail at every floor, braces on the side walls
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(0.24, h, 0.24), Vector3(sx * w * 0.5, 0.5 + h * 0.5, sz * d * 0.5), timber)
	for k in storeys + 1:
		var y := 0.58 + k * 3.0 - (0.08 if k == storeys else 0.0)
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(w + 0.06, 0.18, 0.1), Vector3(0, y, sz * (d * 0.5 + 0.03)), timber)
		for sx in [-1.0, 1.0]:
			_box(root, Vector3(0.1, 0.18, d + 0.06), Vector3(sx * (w * 0.5 + 0.03), y, 0), timber)
	for k in storeys:
		var y0 := 0.6 + k * 3.0
		for sx in [-1.0, 1.0]:
			var x: float = sx * (w * 0.5 + 0.04)
			for sz in [-1.0, 1.0]:
				_rod(root, Vector3(x, y0 + 0.1, sz * (d * 0.5 - 0.15)), Vector3(x, y0 + 1.3, sz * (d * 0.5 - 0.75)), 0.07, timber, true)
		if k > 0:
			# beam ends poking out under the upper floor
			var n := int(w / 0.9)
			for i in n:
				var x := -w * 0.5 + (i + 0.5) * w / n
				for sz in [-1.0, 1.0]:
					_box(root, Vector3(0.16, 0.16, 0.18), Vector3(x, y0 - 0.25, sz * (d * 0.5 + 0.12)), dark)
	# the door (in the middle of a wide house, off to one side of a narrow one) and windows
	var wide := w >= 5.0
	var door_x := 0.0 if wide else -w * 0.24 * (1.0 if rng.randf() < 0.5 else -1.0)
	var shades := [Color(0.25, 0.42, 0.32), Color(0.24, 0.34, 0.52), Color(0.55, 0.22, 0.2), Color(0.42, 0.5, 0.36), Color(0.5, 0.42, 0.28)]
	var shut_col: Color = shades[rng.randi() % shades.size()]
	_door(_face(root, Vector3(door_x, 0, -d * 0.5), 0.0), roof, rng)
	var ground: Array = [-(w * 0.5 - 0.85), w * 0.5 - 0.85] if wide else [-door_x * 0.9]
	for k in storeys:
		var wy := 2.0 + k * 3.0
		var front: Array = ground if k == 0 else ([-w * 0.25, w * 0.25] if w >= 4.0 else [0.0])
		for wx in front:
			_window(_face(root, Vector3(wx, wy, -d * 0.5), 0.0), shut_col, k == 0, rng)
		# the back, and one on each side
		for wx in ([-w * 0.25, w * 0.25] if w >= 4.0 else [0.0]):
			_window(_face(root, Vector3(wx, wy, d * 0.5), PI), shut_col, false, rng)
		for sx in [-1.0, 1.0]:
			_window(_face(root, Vector3(sx * w * 0.5, wy, 0), -sx * PI * 0.5), shut_col, false, rng)
	_roof(root, w, d, base, wall, roof, roof_col, timber, dark, iron, stone)
	# odds and ends: a rain barrel at a back corner, a log pile or a bench by the side
	var sx2 := 1.0 if rng.randf() < 0.5 else -1.0
	if rng.randf() < 0.7:
		var bp := Vector3(sx2 * (w * 0.5 + 0.55), 0, d * 0.5 - 0.5)
		var wood := _m(Color(0.45, 0.31, 0.19), 0.85)
		_cyl(root, 0.34, 0.3, 0.85, bp + Vector3(0, 0.425, 0), wood, 10)
		for y in [0.18, 0.66]:
			_cyl(root, 0.35, 0.35, 0.05, bp + Vector3(0, y, 0), iron, 10)
		_cyl(root, 0.3, 0.3, 0.02, bp + Vector3(0, 0.84, 0), _m(Color(0.12, 0.2, 0.24), 0.1), 10)
		var sb := StaticBody3D.new()  # solid, so nobody walks through it
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.34
		sh.height = 0.85
		cs.shape = sh
		sb.add_child(cs)
		root.add_child(sb)
		sb.position = bp + Vector3(0, 0.425, 0)
	if rng.randf() < 0.6:
		var lp := Vector3(-sx2 * (w * 0.5 + 0.45), 0, -d * 0.1)
		var log_mat := _m(Color(0.5, 0.36, 0.22), 0.9)
		for row in 3:
			for i in 3 - row:
				var z := lp.z + (i - (2 - row) * 0.5) * 0.3
				_cyl(root, 0.13, 0.13, 1.1, Vector3(lp.x, 0.14 + row * 0.24, z), log_mat, 7, Vector3(0, 0, PI * 0.5))
	elif wide:
		var bx := door_x + 1.6
		_box(root, Vector3(1.3, 0.08, 0.38), Vector3(bx, 0.46, -d * 0.5 - 0.45), timber)
		for lx in [-0.5, 0.5]:
			_box(root, Vector3(0.08, 0.44, 0.32), Vector3(bx + lx, 0.22, -d * 0.5 - 0.45), dark)
	return root


## A window facing -z at the origin of p (the wall face): frame, glazing bars, sill, lintel,
## and on the ground floor a flower box; shutters if there's room.
static func _window(p: Node3D, shut_col: Color, flowers: bool, rng: RandomNumberGenerator) -> void:
	var frame := _m(Color(0.93, 0.91, 0.85), 0.8)
	var glass := _m(Color(0.3, 0.4, 0.48), 0.12, 0.45)
	var timber := _m(Color(0.32, 0.22, 0.15), 0.85)
	var stone := _m(Color(0.66, 0.63, 0.58), 0.9)
	_box(p, Vector3(0.96, 1.06, 0.08), Vector3(0, 0, -0.03), frame)
	_box(p, Vector3(0.76, 0.86, 0.04), Vector3(0, 0, -0.06), glass)
	_box(p, Vector3(0.05, 0.86, 0.04), Vector3(0, 0, -0.1), frame)
	_box(p, Vector3(0.76, 0.05, 0.04), Vector3(0, 0.08, -0.1), frame)
	_box(p, Vector3(1.14, 0.09, 0.24), Vector3(0, -0.57, -0.1), stone)
	_box(p, Vector3(1.16, 0.16, 0.12), Vector3(0, 0.6, -0.06), timber)
	var shutter := _m(shut_col, 0.8)
	var batten := _m(shut_col.darkened(0.3), 0.8)
	for sx in [-1.0, 1.0]:
		var x: float = sx * 0.66
		_box(p, Vector3(0.34, 1.0, 0.05), Vector3(x, 0, -0.05), shutter)
		for y in [-0.3, 0.3]:
			_box(p, Vector3(0.3, 0.07, 0.03), Vector3(x, y, -0.09), batten)
		_rod(p, Vector3(x - 0.13, -0.3, -0.1), Vector3(x + 0.13, 0.3, -0.1), 0.025, batten, true)
	if flowers:
		_box(p, Vector3(1.0, 0.24, 0.28), Vector3(0, -0.74, -0.24), timber)
		_box(p, Vector3(0.92, 0.04, 0.22), Vector3(0, -0.61, -0.24), _m(Color(0.25, 0.17, 0.12)))
		var petals := [Color(0.92, 0.3, 0.42), Color(1.0, 0.82, 0.3), Color(0.95, 0.95, 0.92), Color(0.62, 0.4, 0.85), Color(1.0, 0.55, 0.3)]
		var leaf := _m(Color(0.3, 0.5, 0.25), 0.9)
		var col: Color = petals[rng.randi() % petals.size()]
		for i in 5:
			var fx := -0.38 + i * 0.19
			_ball(p, 0.09, Vector3(fx, -0.55, -0.24 + rng.randf_range(-0.05, 0.05)), leaf)
			_ball(p, 0.065, Vector3(fx + rng.randf_range(-0.04, 0.04), -0.47 + rng.randf() * 0.06, -0.26), _m(col if i % 2 == 0 else col.lightened(0.25), 0.8))


## A plank door facing -z, its foot at the origin of p (ground level): stone step, timber
## frame, iron straps and a ring handle, a little gabled canopy and a lantern.
static func _door(p: Node3D, roof: Material, rng: RandomNumberGenerator) -> void:
	var timber := _m(Color(0.32, 0.22, 0.15), 0.85)
	var dark := _m(Color(0.18, 0.12, 0.08), 0.9)
	var iron := _m(Color(0.16, 0.16, 0.17), 0.5, 0.6)
	var stone := Perf.surface("rock", Color(0.62, 0.59, 0.54), 0.95)
	var paints := [Color(0.42, 0.26, 0.16), Color(0.2, 0.32, 0.26), Color(0.5, 0.18, 0.16), Color(0.22, 0.28, 0.42)]
	var door := _m(paints[rng.randi() % paints.size()], 0.75)
	_box(p, Vector3(1.6, 0.25, 0.55), Vector3(0, 0.125, -0.38), stone)
	_box(p, Vector3(1.0, 1.95, 0.08), Vector3(0, 0.5 + 0.975, -0.06), door)
	for x in [-0.25, 0.0, 0.25]:
		_box(p, Vector3(0.025, 1.9, 0.02), Vector3(x, 1.475, -0.105), dark)
	for y in [0.85, 2.05]:
		_box(p, Vector3(0.72, 0.07, 0.025), Vector3(-0.1, y, -0.115), iron)
	_ring(p, 0.05, 0.08, Vector3(0.33, 1.45, -0.13), iron)
	for sx in [-1.0, 1.0]:
		_box(p, Vector3(0.14, 2.1, 0.16), Vector3(sx * 0.57, 0.5 + 1.05, -0.05), timber)
	_box(p, Vector3(1.32, 0.18, 0.18), Vector3(0, 2.62, -0.06), timber)
	# the canopy over the door, on two brackets
	_prism(p, Vector3(1.6, 0.5, 0.95), Vector3(0, 3.05, -0.5), roof)
	for sx in [-1.0, 1.0]:
		_rod(p, Vector3(sx * 0.68, 2.45, -0.05), Vector3(sx * 0.68, 2.82, -0.85), 0.05, timber, true)
	# a wall lantern beside it
	_box(p, Vector3(0.05, 0.05, 0.32), Vector3(0.78, 2.35, -0.16), iron)
	_box(p, Vector3(0.24, 0.04, 0.24), Vector3(0.78, 1.94, -0.34), iron)
	_box(p, Vector3(0.17, 0.26, 0.17), Vector3(0.78, 2.09, -0.34), Perf.glow(Color(1.0, 0.75, 0.4), 1.2))
	_prism(p, Vector3(0.28, 0.14, 0.28), Vector3(0.78, 2.29, -0.34), iron)


## A pitched roof (ridge front to back) of two tiled slabs that overhang the walls, with
## plastered gable ends, bargeboards, fascia, gutters and a downpipe, ridge tiles, finials,
## and a brick chimney with pots.
static func _roof(root: Node3D, w: float, d: float, base: float, wall: Material, roof: Material, roof_col: Color,
		timber: Material, dark: Material, iron: Material, stone: Material) -> void:
	const SLOPE := 1.15
	const OVER := 0.45  # overhang past the side walls
	const T := 0.18  # slab thickness
	var run := w * 0.5 + OVER
	var apex := base + w * 0.5 * SLOPE
	var eave := base - OVER * SLOPE
	var len := run * sqrt(1.0 + SLOPE * SLOPE)
	var ang := atan(SLOPE)
	var nrm := Vector2(SLOPE, 1.0).normalized()
	var deep := d + 0.8
	for sx in [-1.0, 1.0]:
		var mid := Vector3(sx * run * 0.5 + sx * nrm.x * T * 0.5, (apex + eave) * 0.5 + nrm.y * T * 0.5, 0)
		_box(root, Vector3(len + 0.05, T, deep), mid, roof, Vector3(0, 0, -sx * ang))
		# bargeboards on both gable ends
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(len + 0.1, 0.3, 0.08), mid + Vector3(0, -0.02, sz * (deep * 0.5 + 0.04)), timber, Vector3(0, 0, -sx * ang))
		# fascia, a gutter along the eave
		var ex: float = sx * (run + 0.04)
		_box(root, Vector3(0.07, 0.26, deep + 0.05), Vector3(ex, eave - 0.02, 0), timber)
		_cyl(root, 0.07, 0.07, deep - 0.1, Vector3(sx * (run + 0.12), eave - 0.12, 0), iron, 8, Vector3(PI * 0.5, 0, 0))
	# the gable ends are wall, not roof
	for sz in [-1.0, 1.0]:
		_prism(root, Vector3(w, w * 0.5 * SLOPE, 0.12), Vector3(0, base + w * 0.25 * SLOPE, sz * (d * 0.5 - 0.06)), wall)
		_box(root, Vector3(0.12, w * 0.5 * SLOPE * 0.7, 0.1), Vector3(0, base + w * 0.18 * SLOPE, sz * (d * 0.5 + 0.02)), timber)
	# a downpipe from the gutter at the front right corner to the ground
	var px := run + 0.14
	var pz := -d * 0.5 + 0.15
	_rod(root, Vector3(px, eave - 0.15, pz), Vector3(w * 0.5 + 0.12, eave - 0.55, pz), 0.05, iron)
	_rod(root, Vector3(w * 0.5 + 0.12, eave - 0.55, pz), Vector3(w * 0.5 + 0.12, 0.55, pz), 0.05, iron)
	_box(root, Vector3(0.12, 0.05, 0.3), Vector3(w * 0.5 + 0.12, 0.53, pz - 0.1), iron)
	# ridge tiles and a finial at each end
	var ridge := _m(roof_col.darkened(0.25), 0.85)
	_cyl(root, 0.17, 0.17, deep + 0.1, Vector3(0, apex + 0.12, 0), ridge, 8, Vector3(PI * 0.5, 0, 0))
	for sz in [-1.0, 1.0]:
		_ball(root, 0.13, Vector3(0, apex + 0.32, sz * (deep * 0.5 + 0.02)), ridge)
	# brick chimney through the right-hand slope, with a stone cap and two pots
	var cx := w * 0.22
	var cz := d * 0.18
	var roof_y := apex - cx * SLOPE
	var top := apex + 0.75
	var brick := Perf.surface("bricks", Color(0.66, 0.36, 0.28), 0.9)
	_box(root, Vector3(0.8, top - roof_y + 0.6, 0.65), Vector3(cx, (top + roof_y - 0.6) * 0.5, cz), brick)
	_box(root, Vector3(0.94, 0.12, 0.79), Vector3(cx, top + 0.06, cz), stone)
	for k in [-0.18, 0.18]:
		_cyl(root, 0.1, 0.12, 0.34, Vector3(cx + k, top + 0.29, cz), _m(Color(0.7, 0.4, 0.28), 0.85), 8)


# ---------- the Glimmora Star (ship area local space) ----------

## Fittings for the Balarian ship: deck 9 x 26 m round (0, 0, 1), bow at -z, masts at z -6 and 6,
## the cabin at the stern. Rails, masts and sails are built by the chapter; this adds the rest.
static func ship_fittings(hull: Material, trim: Material) -> Node3D:
	var root := Node3D.new()
	var dark := _m(Color(0.14, 0.12, 0.1), 0.9)
	var rope := _m(Color(0.55, 0.46, 0.32), 0.95)
	var wood := _m(Color(0.45, 0.32, 0.2), 0.8)
	var deckwood := _m(Color(0.36, 0.25, 0.16), 0.85)
	var iron := _m(Color(0.18, 0.18, 0.2), 0.4, 0.8)
	var gold := _m(Color(0.95, 0.78, 0.35), 0.3, 0.85)
	var sailcloth := _m(Color(0.86, 0.83, 0.74), 0.95)
	# hull: sides sloping in to a keel, a gold stripe, portholes with brass rims, a wooden cap rail
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.4, 2.8, 26.0), Vector3(side * 3.9, -2.6, 1), hull, Vector3(0, 0, side * 0.35))
		_box(root, Vector3(0.1, 0.25, 26.2), Vector3(side * 4.72, -0.9, 1), trim)
		_box(root, Vector3(0.1, 0.12, 26.2), Vector3(side * 4.72, -0.45, 1), trim)
		for k in 8:
			var pz := -8.0 + k * 2.6
			_cyl(root, 0.22, 0.22, 0.06, Vector3(side * 4.73, -1.6, pz), dark, 10, Vector3(0, 0, PI * 0.5))
			_ring(root, 0.2, 0.27, Vector3(side * 4.76, -1.6, pz), gold, Vector3(0, 0, PI * 0.5))
		_box(root, Vector3(0.42, 0.1, 26.0), Vector3(side * 4.4, 1.05, 1), wood)
		# rope ladders up to the tops: ratlines between the outer shrouds
		for z in [-6.0, 6.0]:
			var top := Vector3(0, 11.8, z)
			for dz in [-2.5, 0.0, 2.5]:
				_rod(root, top, Vector3(side * 4.3, 1.0, z + dz), 0.025, dark)
			for i in 9:
				var t := 0.12 + i * 0.075
				var a := Vector3(side * 4.3, 1.0, z - 2.5).lerp(top, t)
				var b := Vector3(side * 4.3, 1.0, z + 2.5).lerp(top, t)
				_rod(root, a, b, 0.015, rope)
	_box(root, Vector3(2.4, 1.0, 27.0), Vector3(0, -3.6, 1), hull)
	# stern windows, lit, with a carved gold frame and two stern lanterns
	for x in [-1.8, 0.0, 1.8]:
		_box(root, Vector3(0.9, 0.9, 0.08), Vector3(x, 1.4, 13.28), Perf.glow(Color(1.0, 0.8, 0.45), 1.4))
		_box(root, Vector3(1.04, 1.04, 0.05), Vector3(x, 1.4, 13.25), gold)
		_box(root, Vector3(0.05, 0.9, 0.04), Vector3(x, 1.4, 13.33), dark)
	_box(root, Vector3(6.2, 0.2, 0.15), Vector3(0, 0.85, 13.3), trim)
	for sx in [-1.0, 1.0]:
		_rod(root, Vector3(sx * 3.9, 1.0, 13.6), Vector3(sx * 3.9, 3.4, 14.2), 0.06, iron)
		_box(root, Vector3(0.36, 0.5, 0.36), Vector3(sx * 3.9, 3.1, 14.3), Perf.glow(Color(1.0, 0.82, 0.5), 1.8))
		_prism(root, Vector3(0.5, 0.25, 0.5), Vector3(sx * 3.9, 3.48, 14.3), iron)
	# spars: yards across the masts, a crow's nest with a rail, a bowsprit and stays
	for z in [-6.0, 6.0]:
		_rod(root, Vector3(-3.6, 8.6, z + 0.15), Vector3(3.6, 8.6, z + 0.15), 0.1, wood)
		_rod(root, Vector3(-2.6, 11.7, z + 0.15), Vector3(2.6, 11.7, z + 0.15), 0.08, wood)
		_rod(root, Vector3(-3.2, 4.5, z + 0.15), Vector3(3.2, 4.5, z + 0.15), 0.09, wood)
		# boltropes round the sails, two reef bands each, and sheets down to the rails
		for s in [[6.5, 4.0, 6.5], [4.5, 2.6, 10.3]]:
			var sw: float = s[0]
			var sh: float = s[1]
			var sy: float = s[2]
			var zf: float = z + 0.24
			_rod(root, Vector3(-sw * 0.5, sy - sh * 0.5, zf), Vector3(sw * 0.5, sy - sh * 0.5, zf), 0.035, rope)
			for sx in [-1.0, 1.0]:
				_rod(root, Vector3(sx * sw * 0.5, sy - sh * 0.5, zf), Vector3(sx * sw * 0.5, sy + sh * 0.5, zf), 0.035, rope)
			for r in [0.28, 0.5]:
				_box(root, Vector3(sw - 0.1, 0.06, 0.03), Vector3(0, sy + sh * 0.5 - sh * r, zf), sailcloth)
			for sx in [-1.0, 1.0]:
				_rod(root, Vector3(sx * sw * 0.5, sy - sh * 0.5, zf), Vector3(sx * 4.1, 1.05, z + 2.0), 0.02, dark)
		_box(root, Vector3(0.3, 0.4, 0.3), Vector3(0, 3.0, z - 0.3), Perf.glow(Color(1.0, 0.82, 0.5), 1.6))
		_ring(root, 0.2, 0.26, Vector3(0, 2.2, z), iron)
	_cyl(root, 0.75, 0.6, 0.6, Vector3(0, 12.6, 6.0), wood, 12)
	_ring(root, 0.74, 0.82, Vector3(0, 13.1, 6.0), wood)
	for k in 8:
		var a := TAU * k / 8.0
		_rod(root, Vector3(cos(a) * 0.78, 12.9, 6.0 + sin(a) * 0.78), Vector3(cos(a) * 0.78, 13.1, 6.0 + sin(a) * 0.78), 0.025, wood)
	_rod(root, Vector3(0, 0.8, -15.6), Vector3(0, 2.8, -21.5), 0.16, wood)
	_rod(root, Vector3(0, 2.8, -21.5), Vector3(0, 11.8, -6.0), 0.025, dark)
	_rod(root, Vector3(0, 2.6, -20.8), Vector3(0, 8.6, -6.0), 0.02, dark)
	_rod(root, Vector3(0, 11.8, -6.0), Vector3(0, 11.8, 6.0), 0.025, dark)
	_rod(root, Vector3(0, 11.8, 6.0), Vector3(0, 2.9, 13.2), 0.025, dark)
	# a pennant streaming from the main top
	_prism(root, Vector3(0.45, 2.2, 0.03), Vector3(1.15, 13.6, 6.0), Plush.fabric(Color(0.35, 0.55, 0.95)), Vector3(0, 0, -PI * 0.5))
	_rod(root, Vector3(0, 12.9, 6.0), Vector3(0, 14.0, 6.0), 0.05, wood)
	# the ship's star on the prow
	_ball(root, 0.28, Vector3(0, 1.3, -16.0), gold)
	for k in 5:
		var a := TAU * k / 5.0
		_rod(root, Vector3(0, 1.3, -16.0), Vector3(sin(a) * 0.62, 1.3 + cos(a) * 0.62, -16.05), 0.07, gold)
	# an anchor hung on the starboard bow
	var ap := Vector3(3.35, -0.6, -11.6)
	_rod(root, ap + Vector3(0.15, 0.9, 0), ap + Vector3(0.15, -0.9, 0), 0.07, iron)
	_rod(root, ap + Vector3(0.15, -0.9, 0), ap + Vector3(0.15, -0.5, -0.6), 0.06, iron)
	_rod(root, ap + Vector3(0.15, -0.9, 0), ap + Vector3(0.15, -0.5, 0.6), 0.06, iron)
	_rod(root, ap + Vector3(0.15, 0.7, -0.4), ap + Vector3(0.15, 0.7, 0.4), 0.05, iron)
	_ring(root, 0.1, 0.16, ap + Vector3(0.15, 1.0, 0), iron, Vector3(0, 0, PI * 0.5))
	# deck: the ship's wheel before the cabin, a capstan, a hatch grating, coiled ropes
	_box(root, Vector3(0.25, 1.1, 0.25), Vector3(0, 0.55, 9.3), wood)
	_ring(root, 0.44, 0.52, Vector3(0, 1.35, 9.12), wood, Vector3(PI * 0.5, 0, 0))
	_cyl(root, 0.1, 0.1, 0.16, Vector3(0, 1.35, 9.12), gold, 8, Vector3(PI * 0.5, 0, 0))
	for k in 8:
		var a := TAU * k / 8.0
		_rod(root, Vector3(0, 1.35, 9.06), Vector3(sin(a) * 0.68, 1.35 + cos(a) * 0.68, 9.06), 0.03, wood)
	_cyl(root, 0.42, 0.5, 0.75, Vector3(0, 0.37, 3.2), wood, 12)
	_cyl(root, 0.55, 0.55, 0.1, Vector3(0, 0.78, 3.2), deckwood, 12)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		_rod(root, Vector3(0, 0.82, 3.2), Vector3(sin(a) * 1.3, 0.82, 3.2 + cos(a) * 1.3), 0.05, wood)
	_box(root, Vector3(2.4, 0.16, 1.8), Vector3(0, 0.08, -1.2), deckwood)
	for i in 5:
		_box(root, Vector3(0.06, 0.04, 1.6), Vector3(-0.9 + i * 0.45, 0.18, -1.2), dark)
	for i in 4:
		_box(root, Vector3(2.2, 0.04, 0.06), Vector3(0, 0.18, -1.8 + i * 0.4), dark)
	for c in [Vector3(-1.6, 0.08, -9.5), Vector3(2.0, 0.08, 6.8), Vector3(-2.2, 0.08, 4.0)]:
		for r in 3:
			_ring(root, 0.14 + r * 0.1, 0.22 + r * 0.1, c + Vector3(0, r * 0.03, 0), rope)
	# deck guns on wheeled carriages, poking through the rails
	for g in [Vector3(-3.5, 0, 1.0), Vector3(-3.5, 0, -7.0), Vector3(3.5, 0, 0.0), Vector3(3.5, 0, -4.0)]:
		var out: float = signf(g.x)
		_box(root, Vector3(1.0, 0.4, 0.8), g + Vector3(-out * 0.2, 0.32, 0), wood)
		for wz in [-0.42, 0.42]:
			for wx in [-0.55, 0.15]:
				_cyl(root, 0.17, 0.17, 0.08, g + Vector3(out * wx, 0.17, wz), dark, 10, Vector3(PI * 0.5, 0, 0))
		_rod(root, g + Vector3(-out * 0.7, 0.66, 0), g + Vector3(out * 1.25, 0.7, 0), 0.17, iron)
		_cyl(root, 0.22, 0.22, 0.12, g + Vector3(out * 1.2, 0.7, 0), iron, 10, Vector3(0, 0, PI * 0.5))
		_ball(root, 0.12, g + Vector3(-out * 0.78, 0.66, 0), iron)
	return root


## Extra fittings for the Tonkinese gunboat (its own local space: hull 6 x 2.4 x 18 round
## y -0.6, so the deck is at y 0.6, bow at -z).
static func gunboat_fittings(tonk: Color) -> Node3D:
	var root := Node3D.new()
	var gdark := Plush.fabric(Color(0.18, 0.24, 0.2))
	var giron := _m(Color(0.22, 0.24, 0.24), 0.5, 0.7)
	var rail := _m(Color(0.3, 0.32, 0.3), 0.5, 0.6)
	var stripe := Perf.glow(tonk, 0.6)
	_box(root, Vector3(4.24, 2.4, 4.24), Vector3(0, -0.6, -9.0), gdark, Vector3(0, PI * 0.25, 0))
	_box(root, Vector3(6.1, 0.25, 18.1), Vector3(0, 0.3, 0), stripe)
	# iron railings along both sides
	for sx in [-1.0, 1.0]:
		_rod(root, Vector3(sx * 2.85, 1.5, -8.0), Vector3(sx * 2.85, 1.5, 8.8), 0.04, rail)
		_rod(root, Vector3(sx * 2.85, 1.05, -8.0), Vector3(sx * 2.85, 1.05, 8.8), 0.03, rail)
		for i in 9:
			var z := -8.0 + i * 2.1
			_rod(root, Vector3(sx * 2.85, 0.6, z), Vector3(sx * 2.85, 1.5, z), 0.04, rail)
		for i in 6:
			var z := -6.0 + i * 2.6
			_cyl(root, 0.18, 0.18, 0.06, Vector3(sx * 3.02, -0.4, z), Perf.glow(Color(1.0, 0.8, 0.45), 0.9), 8, Vector3(0, 0, PI * 0.5))
	# a banded funnel with a puff of smoke, a gun turret, the flag
	_cyl(root, 0.6, 0.7, 3.6, Vector3(0, 2.4, 1.5), giron, 12)
	for y in [3.4, 3.8]:
		_cyl(root, 0.62, 0.62, 0.14, Vector3(0, y, 1.5), stripe, 12)
	_cyl(root, 0.72, 0.62, 0.2, Vector3(0, 4.25, 1.5), giron, 12)
	var smoke := _m(Color(0.45, 0.45, 0.47), 1.0)
	_ball(root, 0.6, Vector3(0.2, 4.9, 1.8), smoke)
	_ball(root, 0.8, Vector3(0.6, 5.7, 2.6), smoke)
	_ball(root, 1.0, Vector3(1.2, 6.6, 3.8), smoke)
	_cyl(root, 1.0, 1.2, 0.9, Vector3(0, 1.05, -5.0), giron, 12)
	_box(root, Vector3(1.0, 0.5, 0.9), Vector3(0, 1.4, -5.3), giron)
	_cyl(root, 0.16, 0.22, 2.6, Vector3(0, 1.3, -6.6), giron, 10, Vector3(PI * 0.5, 0, 0))
	# a wheelhouse window band and a lifebelt
	_box(root, Vector3(4.05, 0.4, 0.05), Vector3(0, 1.6, 2.98), Perf.glow(Color(1.0, 0.85, 0.55), 0.8))
	_ring(root, 0.2, 0.32, Vector3(2.05, 1.5, 4.5), _m(Color(0.95, 0.45, 0.3)), Vector3(0, 0, PI * 0.5))
	return root


# ---------- camp ----------

## A soldiers' ridge tent, door to +z: canvas, a ridge pole and two uprights, guy ropes to
## pegs, one door flap tied back, and a bedroll inside.
static func tent(canvas_col: Color) -> Node3D:
	var root := Node3D.new()
	var canvas := _m(canvas_col, 1.0)
	var hem := _m(canvas_col.darkened(0.3), 1.0)
	var inside := _m(canvas_col.darkened(0.6), 1.0)
	var pole := _m(Color(0.35, 0.26, 0.18), 0.85)
	var rope := _m(Color(0.62, 0.55, 0.42), 0.95)
	_prism(root, Vector3(3.6, 2.4, 4.0), Vector3(0, 1.2, 0), canvas)
	# the dark doorway, and a flap folded back beside it
	_prism(root, Vector3(1.5, 1.6, 0.04), Vector3(0, 0.8, 2.01), inside)
	_prism(root, Vector3(0.9, 1.5, 0.05), Vector3(0.85, 0.75, 2.06), canvas, Vector3(0, -0.4, 0))
	_box(root, Vector3(0.6, 0.18, 1.4), Vector3(-0.6, 0.09, 1.1), _m(Color(0.55, 0.3, 0.22)))
	# a darker hem along the foot of each side, and seams down the slopes
	var slope := atan2(2.4, 1.8)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.03, 0.3, 4.02), Vector3(sx * 1.71, 0.15, 0), hem, Vector3(0, 0, sx * (PI * 0.5 - slope)))
		for sz in [-0.7, 0.7]:
			_rod(root, Vector3(sx * 0.02, 2.4, sz), Vector3(sx * 1.79, 0.02, sz), 0.02, hem)
	_rod(root, Vector3(0, 2.42, -2.3), Vector3(0, 2.42, 2.3), 0.05, pole)
	for sz in [-1.0, 1.0]:
		_rod(root, Vector3(0, 0, sz * 2.08), Vector3(0, 2.6, sz * 2.08), 0.05, pole)
		# guy ropes from the pole tops out to pegs
		var peg := Vector3(0, 0.12, sz * 3.2)
		_rod(root, Vector3(0, 2.55, sz * 2.1), peg, 0.015, rope)
		_box(root, Vector3(0.06, 0.25, 0.06), peg, pole)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(0.05, 0.2, 0.05), Vector3(sx * 1.85, 0.1, sz * 1.7), pole)
	return root
