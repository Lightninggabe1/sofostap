extends RefCounted
## Chapter 5: fills every room, garden and yard of the palace with stuff and working folk, so
## wherever you look there are at least a few things to see.
##
## Each area is a rectangle with a theme. Furniture goes on a jittered grid, skipping:
## - anything already there (an occupancy map of every collider and coloured bit built so far);
## - aisles every few metres, so you can always walk between the islands of furniture;
## - guards' beats, job spots, doors, team starts and the convoy's road.
## Things against the walls are always solid; in the open, solid unless small.
## Everything is drawn as coloured bits (MultiMeshes), split into 90 m pieces so far ones
## are culled, and colliders are boxes on one StaticBody per area.

const CHAT := 0
const HOP := 3
const STILL := 5
const MARCH := 6
const STROLL := 2

var L  # PalaceLife
var ch  # Chapter 5
var rng := RandomNumberGenerator.new()
var occ := {}  # Vector2i (1 m cell) -> Array of Vector2(y_min, y_max)
var bodies := {}  # floor -> StaticBody3D for the furniture colliders
var placed := 0
var lanes: Array = LANES  # Chapter 5's; other chapters pass their own to build_areas()
var clear: Array = CLEAR
var no_soldiers := false

const GOLD := Color(1.0, 0.8, 0.32)
const WOODS := [Color(0.55, 0.4, 0.25), Color(0.45, 0.3, 0.18), Color(0.62, 0.46, 0.3), Color(0.38, 0.25, 0.15)]
const CLOTHS := [Color(0.62, 0.2, 0.22), Color(0.2, 0.42, 0.32), Color(0.25, 0.3, 0.55), Color(0.85, 0.75, 0.45), Color(0.55, 0.35, 0.6), Color(0.9, 0.88, 0.82)]
const FLOWERS := [Color(0.95, 0.35, 0.5), Color(1.0, 0.85, 0.3), Color(0.7, 0.5, 0.95), Color(1.0, 0.98, 0.95), Color(0.95, 0.5, 0.25)]
const VEG := [Color(0.9, 0.5, 0.15), Color(0.85, 0.15, 0.15), Color(0.4, 0.7, 0.25), Color(0.6, 0.35, 0.6), Color(0.95, 0.85, 0.4)]

## Guards' beats and the convoy's road: [floor, a, b, half-width].
const LANES := [
	["bailey", Vector2(-250, 320), Vector2(-250, 280), 1.8], ["bailey", Vector2(-230, 290), Vector2(-200, 290), 1.8],
	["bailey", Vector2(0, 600), Vector2(0, 420), 4.5], ["bailey", Vector2(0, 420), Vector2(40, 335), 5.0], ["bailey", Vector2(0, 420), Vector2(0, 262), 6.0],
	["bailey", Vector2(-266, 305), Vector2(-276.8, 303), 3.0],
	["hall", Vector2(80, 70), Vector2(150, 70), 1.8], ["hall", Vector2(100, 5), Vector2(185, 5), 1.8], ["hall", Vector2(60, 40), Vector2(198, 40), 2.5],
	["hall", Vector2(-160, 70), Vector2(-80, 70), 1.8], ["hall", Vector2(-170, 20), Vector2(-170, 65), 1.8], ["hall", Vector2(-198, 40), Vector2(-60, 40), 2.5],
	["hall", Vector2(-45, 10), Vector2(-45, 80), 1.8], ["hall", Vector2(45, 80), Vector2(45, 10), 1.8], ["hall", Vector2(-20, 60), Vector2(20, 60), 1.8],
	["hall", Vector2(0, 100), Vector2(0, 262), 5.0], ["hall", Vector2(155, 90), Vector2(155, 100), 3.0],
	["cellars", Vector2(20, 0), Vector2(20, 85), 1.8], ["cellars", Vector2(52, 30), Vector2(8, 30), 1.8],
	["cellars", Vector2(-20, 0), Vector2(-20, 85), 1.8], ["cellars", Vector2(-52, 50), Vector2(-8, 50), 1.8],
	["cellars", Vector2(54, 80), Vector2(56, -8), 2.5], ["cellars", Vector2(54, 80), Vector2(3.5, 40), 2.5],
]
## Spots kept clear: [floor, x, z, radius].
const CLEAR := [
	["bailey", -262, 270, 2.5], ["bailey", 7, 404, 3.0], ["bailey", 40, 335, 8.0],
	["hall", 110, 70, 2.0], ["hall", 170, 30, 2.5], ["hall", 140, 5, 2.0], ["hall", 90, 40, 2.5], ["hall", -150, 40, 2.5], ["hall", 0, 90, 3.0],
	["hall", -12, -9, 3.0], ["hall", 12, -9, 3.0], ["hall", 155, 97, 4.0], ["hall", -130, 90, 4.0], ["hall", 0, 100, 9.0],
	["cellars", 40, 60, 2.5], ["cellars", -35, 80, 2.5], ["cellars", 54, 80, 4.0],
]


func _init(life) -> void:
	L = life
	ch = life.ch
	rng.seed = 7311


func build() -> void:
	var t0 := Time.get_ticks_msec()
	_map_colliders()
	_map_bits()
	L.bit_cell = "fill"
	# indoors
	_area("hall", Rect2(62, -8, 136, 96), 0.0, "kitchen", true)
	_area("hall", Rect2(-198, -8, 136, 96), 0.0, "study", true)
	_area("hall", Rect2(-58, -18, 116, 116), 0.0, "hall", true, 6.0)
	_area("roofs", Rect2(-198, -86, 276, 62), 0.0, "gallery", true)
	_area("cellars", Rect2(-58, -18, 116, 116), -16.0, "cellar", true)
	# outdoors
	_area("hall", Rect2(-95, 102, 190, 154), 0.0, "garden", false)
	_area("hall", Rect2(-276, 94, 177, 162), 0.0, "orchard", false)
	_area("hall", Rect2(99, 94, 177, 162), 0.0, "stable", false)
	_area("hall", Rect2(84, -96, 192, 82), 0.0, "veg", false)
	_area("hall", Rect2(204, -8, 72, 98), 0.0, "drying", false)
	_area("hall", Rect2(-276, -96, 72, 122), 0.0, "yard", false)
	_area("hall", Rect2(-198, -96, 276, 6), 0.0, "yard", false)
	_area("bailey", Rect2(-165, 268, 123, 128), 0.0, "market", false)
	_area("bailey", Rect2(42, 268, 123, 128), 0.0, "training", false)
	_area("bailey", Rect2(-276, 264, 110, 134), 0.0, "yard", false)
	_area("bailey", Rect2(166, 264, 110, 134), 0.0, "yard", false)
	_area("bailey", Rect2(-40, 268, 80, 128), 0.0, "market", false)
	_area("bailey", Rect2(-60, 404, 120, 150), 0.0, "road", false)
	L.bit_cell = ""
	_folk()
	print("PALACE FILL %d things in %d ms" % [placed, Time.get_ticks_msec() - t0])


## Any other chapter: fill these areas ([floor, Rect2 in world x/z, y, theme, indoor, edge_only,
## density])
## the same way, with no folk. Keeps clear of the lanes and spots given, plus every job spot,
## team start and guard (where it stands and the beat it walks), found by itself.
func build_areas(areas: Array, extra_lanes: Array, extra_clear: Array) -> void:
	var t0 := Time.get_ticks_msec()
	no_soldiers = true
	lanes = extra_lanes.duplicate()
	clear = extra_clear.duplicate()
	for f in ch.floors:
		if ch.stairs.has(f):
			var st: Vector3 = ch.stairs[f]
			clear.append([f, st.x, st.z, 5.0])
		for n in ch.floors[f].find_children("*", "", true, false):
			if not ("patrol" in n) or not (n is Node3D):
				continue
			var gp: Vector3 = (n as Node3D).global_position
			clear.append([f, gp.x, gp.z, 2.5])
			var prev := Vector2(gp.x, gp.z)
			for q in n.patrol:
				var qp: Vector3 = q
				lanes.append([f, prev, Vector2(qp.x, qp.z), 1.8])
				prev = Vector2(qp.x, qp.z)
	_map_colliders()
	_map_bits()
	L.bit_cell = "fill"
	for a in areas:
		_area(a[0], a[1], a[2], a[3], a[4], a[5] if a.size() > 5 else 0.0, a[6] if a.size() > 6 else 0.8)
	L.bit_cell = ""
	print("CHAPTER FILL %d things in %d ms" % [placed, Time.get_ticks_msec() - t0])


# ---------- the occupancy map ----------

func _mark(a: AABB) -> void:
	var x0 := floori(a.position.x)
	var x1 := floori(a.end.x)
	var z0 := floori(a.position.z)
	var z1 := floori(a.end.z)
	if (x1 - x0 + 1) * (z1 - z0 + 1) > 6000:
		return  # floors, roofs, the ground: never in the way
	var span := Vector2(a.position.y, a.end.y)
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var k := Vector2i(x, z)
			if not occ.has(k):
				occ[k] = []
			occ[k].append(span)


func _map_colliders() -> void:
	for f in ch.floors:
		for n in ch.floors[f].find_children("*", "CollisionShape3D", true, false):
			var cs := n as CollisionShape3D
			var sh := cs.shape
			var ext := Vector3.ZERO
			if sh is BoxShape3D:
				ext = (sh as BoxShape3D).size * 0.5
			elif sh is CylinderShape3D:
				ext = Vector3((sh as CylinderShape3D).radius, (sh as CylinderShape3D).height * 0.5, (sh as CylinderShape3D).radius)
			else:
				continue
			if ext.y * 2.0 < 0.5 and ext.x * ext.z > 25.0:
				continue  # a floor slab
			_mark(cs.global_transform * AABB(-ext, ext * 2.0))


func _map_bits() -> void:
	for key in L.bit_groups:
		for xf in L.bit_groups[key]["xf"]:
			var t: Transform3D = xf
			_mark(t * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE))
	for key in L.groups:
		var g: Dictionary = L.groups[key]
		for i in g["xf"].size():
			var mode := int(g["cd"][i].g)
			if mode == CHAT or mode == STILL or mode == HOP:
				var p: Vector3 = g["xf"][i].origin
				_mark(AABB(p - Vector3(0.4, 0, 0.4), Vector3(0.8, 1.8, 0.8)))


## Is this footprint (centre, half size, height) free?
func _free(p: Vector3, half: Vector2, h: float) -> bool:
	for x in range(floori(p.x - half.x), floori(p.x + half.x) + 1):
		for z in range(floori(p.z - half.y), floori(p.z + half.y) + 1):
			var k := Vector2i(x, z)
			if occ.has(k):
				for s in occ[k]:
					var sp: Vector2 = s
					if sp.x < p.y + h and sp.y > p.y + 0.06:
						return false
	return true


func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _keep_clear(f: String, p: Vector2, pad: float) -> bool:
	for l in lanes:
		if l[0] == f and _seg_d(p, l[1], l[2]) < l[3] + pad:
			return true
	for c in clear:
		if c[0] == f and p.distance_to(Vector2(c[1], c[2])) < c[3] + pad:
			return true
	for s in ch.spots:
		var sp: Vector3 = s["pos"]
		if s["floor"] == f and p.distance_to(Vector2(sp.x, sp.z)) < 3.0 + pad:
			return true
	return false


# ---------- placing ----------

func _area(f: String, r: Rect2, y: float, theme: String, indoor: bool, edge_only := 0.0, density := 0.8) -> void:
	if not bodies.has(f):
		var sb := StaticBody3D.new()
		sb.set_meta("keep", true)
		ch.floors[f].add_child(sb)
		sb.global_transform = Transform3D.IDENTITY
		bodies[f] = sb
	var step := 3.4 if indoor else 4.0
	var aisle := 9.0 if indoor else 13.0
	# along the walls first (indoors): shelves, cupboards, cabinets, crates
	if indoor:
		for side in 4:
			var along_x := side < 2
			var a0: float = r.position.x if along_x else r.position.y
			var a1: float = r.end.x if along_x else r.end.y
			var a := a0 + 1.5
			while a < a1 - 1.5:
				var w := rng.randf_range(1.6, 3.2)
				var c := Vector3(a + w * 0.5, y, r.position.y + 0.8) if side == 0 else (Vector3(a + w * 0.5, y, r.end.y - 0.8) if side == 1 else (Vector3(r.position.x + 0.8, y, a + w * 0.5) if side == 2 else Vector3(r.end.x - 0.8, y, a + w * 0.5)))
				var yaw: float = [0.0, PI, -PI * 0.5, PI * 0.5][side]
				if rng.randf() < 0.85 and not _keep_clear(f, Vector2(c.x, c.z), 2.5):
					_wall_item(f, theme, c, yaw, w)
				a += w + rng.randf_range(0.3, 1.2)
	# the floor: islands of furniture between the aisles
	var x := r.position.x + 2.0
	while x < r.end.x - 1.5:
		var z := r.position.y + 2.0
		while z < r.end.y - 1.5:
			var p := Vector3(x + rng.randf_range(-0.9, 0.9), y, z + rng.randf_range(-0.9, 0.9))
			z += step
			if edge_only > 0.0:
				var inner := r.grow(-edge_only)
				if inner.has_point(Vector2(p.x, p.z)):
					continue
			var ax := fposmod(p.x - r.position.x, aisle)
			var az := fposmod(p.z - r.position.y, aisle)
			if ax < 1.8 or az < 1.8:
				continue  # an aisle
			if rng.randf() > density:
				continue
			if _keep_clear(f, Vector2(p.x, p.z), 1.2):
				continue
			_floor_item(f, theme, p, rng.randf() * TAU)
		x += step


## Reserve a footprint, add its collider if solid, and say whether it went in.
func _take(f: String, p: Vector3, size: Vector3, yaw: float, solid: bool) -> bool:
	var half := Vector2(size.x, size.z) * 0.5
	var big := maxf(half.x, half.y)
	if not _free(p, Vector2(big, big), size.y):
		return false
	_mark(AABB(p - Vector3(big, 0, big), Vector3(big * 2.0, size.y, big * 2.0)))
	if solid:
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		bodies[f].add_child(col)
		col.transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, size.y * 0.5, 0))
	placed += 1
	return true


func _b(f: String, kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(f, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


func _o(p: Vector3, yaw: float, local: Vector3) -> Vector3:
	return p + Basis(Vector3.UP, yaw) * local


func _wood() -> Color:
	return WOODS[rng.randi() % WOODS.size()].lerp(Color(0.7, 0.55, 0.38), rng.randf() * 0.3)


func _pick(a: Array):
	return a[rng.randi() % a.size()]


# ---------- what goes against the walls ----------

func _wall_item(f: String, theme: String, c: Vector3, yaw: float, w: float) -> void:
	match theme:
		"kitchen":
			if rng.randf() < 0.5:
				_shelves(f, c, yaw, w, "jars")
			else:
				_dresser(f, c, yaw, w)
		"study":
			_shelves(f, c, yaw, w, "books")
		"hall":
			if rng.randf() < 0.5:
				_side_table(f, c, yaw, w)
			else:
				_palm(f, c, yaw)
		"gallery":
			if rng.randf() < 0.5:
				_pedestal(f, c, yaw)
			else:
				_cabinet(f, c, yaw, w)
		"cellar":
			if rng.randf() < 0.6:
				_shelves(f, c, yaw, w, "kegs")
			else:
				_crates(f, c, yaw)


func _shelves(f: String, c: Vector3, yaw: float, w: float, fill: String) -> void:
	var h := rng.randf_range(2.2, 3.2)
	if not _take(f, c, Vector3(w, h, 0.7), yaw, true):
		return
	var wood := _wood()
	_b(f, "box", c + Vector3(0, h * 0.5, 0), wood.darkened(0.25), Vector3(w, h, 0.65), yaw)
	var rows := int(h / 0.6)
	for i in rows:
		var y := 0.35 + i * 0.6
		_b(f, "box", _o(c, yaw, Vector3(0, y - 0.04, -0.34)), wood, Vector3(w, 0.06, 0.06), yaw)
		var n := int(w / 0.22)
		var x := -w * 0.5 + 0.12
		match fill:
			"books":
				while x < w * 0.5 - 0.1:
					var bw := rng.randf_range(0.06, 0.12)
					var bh := rng.randf_range(0.3, 0.46)
					_b(f, "box", _o(c, yaw, Vector3(x, y + bh * 0.5, -0.3)), _pick(CLOTHS).darkened(rng.randf() * 0.3), Vector3(bw, bh, 0.28), yaw)
					x += bw + 0.01
			"jars":
				for k in n / 2:
					var jc: Color = _pick([Color(0.95, 0.85, 0.6), Color(0.8, 0.3, 0.2), Color(0.5, 0.7, 0.4), Color(0.9, 0.9, 0.95), Color(0.6, 0.4, 0.25)])
					_b(f, "cyl", _o(c, yaw, Vector3(-w * 0.5 + 0.25 + k * 0.44, y + 0.15, -0.32)), jc, Vector3(0.22, 0.3, 0.22))
			"kegs":
				for k in int(w / 0.6):
					_b(f, "cyl", _o(c, yaw, Vector3(-w * 0.5 + 0.35 + k * 0.6, y + 0.22, -0.32)), Color(0.4, 0.28, 0.16), Vector3(0.45, 0.5, 0.45), yaw, 0.0, PI * 0.5)


func _dresser(f: String, c: Vector3, yaw: float, w: float) -> void:
	if not _take(f, c, Vector3(w, 2.6, 0.7), yaw, true):
		return
	var wood := _wood()
	_b(f, "box", c + Vector3(0, 0.5, 0), wood, Vector3(w, 1.0, 0.7), yaw)
	_b(f, "box", c + Vector3(0, 1.8, 0), wood.darkened(0.15), Vector3(w, 1.6, 0.3), yaw)
	for k in int(w / 0.35):
		var px := -w * 0.5 + 0.2 + k * 0.35
		_b(f, "cyl", _o(c, yaw, Vector3(px, 1.12, -0.05)), Color(0.85, 0.85, 0.9), Vector3(0.3, 0.04, 0.3))
		_b(f, "cyl", _o(c, yaw, Vector3(px, 1.75, -0.2)), _pick([Color(0.95, 0.95, 0.98), Color(0.4, 0.55, 0.85)]), Vector3(0.28, 0.28, 0.04), yaw, 0.0, PI * 0.5)
	# pans hanging off the front
	for k in 3:
		_b(f, "cyl", _o(c, yaw, Vector3(-w * 0.3 + k * w * 0.3, 2.3, -0.25)), Color(0.55, 0.35, 0.2), Vector3(0.36, 0.05, 0.36), yaw, 0.0, PI * 0.5)


func _side_table(f: String, c: Vector3, yaw: float, w: float) -> void:
	if not _take(f, c, Vector3(w, 1.6, 0.8), yaw, true):
		return
	_b(f, "box", c + Vector3(0, 0.45, 0), Color(0.92, 0.88, 0.8), Vector3(w, 0.9, 0.8), yaw)
	_b(f, "box", c + Vector3(0, 0.92, 0), GOLD, Vector3(w + 0.1, 0.06, 0.9), yaw)
	_b(f, "cyl", c + Vector3(0, 1.2, 0), Color(0.85, 0.85, 0.9), Vector3(0.35, 0.5, 0.35))
	for k in 5:
		_b(f, "ball", c + Vector3(rng.randf_range(-0.15, 0.15), 1.5 + rng.randf() * 0.2, rng.randf_range(-0.15, 0.15)), _pick(FLOWERS), Vector3.ONE * 0.18)
	for s in [-0.35, 0.35]:
		_b(f, "cyl", _o(c, yaw, Vector3(s * w, 1.15, 0)), GOLD, Vector3(0.06, 0.4, 0.06))
		_b(f, "ball", _o(c, yaw, Vector3(s * w, 1.42, 0)), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.09, 0.0, 3.0)


func _palm(f: String, c: Vector3, _yaw: float) -> void:
	if not _take(f, c, Vector3(1.4, 2.8, 1.4), 0.0, true):
		return
	_b(f, "cyl", c + Vector3(0, 0.4, 0), Color(0.8, 0.5, 0.35), Vector3(0.9, 0.8, 0.9))
	_b(f, "cyl", c + Vector3(0, 1.3, 0), Color(0.45, 0.32, 0.2), Vector3(0.14, 1.2, 0.14))
	for k in 6:
		var a := TAU * k / 6.0
		_b(f, "box", c + Vector3(cos(a) * 0.55, 2.0, sin(a) * 0.55), Color(0.2, 0.5, 0.25), Vector3(1.2, 0.05, 0.3), -a, 0.0, 0.4)


func _pedestal(f: String, c: Vector3, yaw: float) -> void:
	if not _take(f, c, Vector3(0.9, 2.2, 0.9), yaw, true):
		return
	_b(f, "box", c + Vector3(0, 0.6, 0), Color(0.9, 0.88, 0.84), Vector3(0.8, 1.2, 0.8), yaw)
	if rng.randf() < 0.5:
		_b(f, "ball", c + Vector3(0, 1.55, 0), Color(0.82, 0.8, 0.76), Vector3(0.45, 0.55, 0.45))
		_b(f, "box", c + Vector3(0, 1.3, 0), Color(0.82, 0.8, 0.76), Vector3(0.5, 0.2, 0.3), yaw)
	else:
		_b(f, "cyl", c + Vector3(0, 1.5, 0), _pick([Color(0.25, 0.4, 0.7), Color(0.85, 0.85, 0.9), GOLD]), Vector3(0.4, 0.6, 0.4))
		_b(f, "ball", c + Vector3(0, 1.45, 0), _pick([Color(0.25, 0.4, 0.7), Color(0.85, 0.85, 0.9), GOLD]), Vector3(0.5, 0.45, 0.5))


func _cabinet(f: String, c: Vector3, yaw: float, w: float) -> void:
	if not _take(f, c, Vector3(w, 2.0, 0.6), yaw, true):
		return
	_b(f, "box", c + Vector3(0, 1.0, 0), _wood().darkened(0.2), Vector3(w, 2.0, 0.6), yaw)
	_b(f, "box", _o(c, yaw, Vector3(0, 1.2, -0.31)), Color(0.6, 0.8, 0.9), Vector3(w - 0.2, 1.2, 0.02), yaw, 0.5)
	for k in int(w / 0.4):
		_b(f, "ball", _o(c, yaw, Vector3(-w * 0.5 + 0.3 + k * 0.4, 1.2, -0.1)), _pick([GOLD, Color(0.85, 0.85, 0.9), Color(0.7, 0.3, 0.3)]), Vector3.ONE * 0.16, 0.0, 0.5)


func _crates(f: String, c: Vector3, yaw: float) -> void:
	var n := 1 + rng.randi() % 3
	if not _take(f, c, Vector3(1.2 * n * 0.8 + 0.4, 1.1 * (1 + int(n > 2)), 1.2), yaw, true):
		return
	for i in n:
		var o := Vector3(-0.6 * (n - 1) * 0.5 + i * 0.6, 0, 0) if i < 2 else Vector3(0, 1.05, 0)
		_b(f, "box", _o(c, yaw, o) + Vector3(0, 0.52, 0), _wood(), Vector3.ONE * 1.04, yaw + rng.randf_range(-0.1, 0.1))
		_b(f, "box", _o(c, yaw, o) + Vector3(0, 0.52, 0), Color(0.3, 0.22, 0.14), Vector3(1.08, 0.1, 1.08), yaw)


# ---------- what goes in the middle ----------

func _floor_item(f: String, theme: String, p: Vector3, yaw: float) -> void:
	var r := rng.randf()
	match theme:
		"kitchen":
			if r < 0.35: _table(f, p, yaw, "food")
			elif r < 0.5: _sacks(f, p, yaw)
			elif r < 0.65: _barrels(f, p, yaw)
			elif r < 0.78: _veg_crates(f, p, yaw)
			elif r < 0.9: _chopping(f, p, yaw)
			else: _pots(f, p, yaw)
		"study":
			if r < 0.35: _desk(f, p, yaw)
			elif r < 0.5: _armchairs(f, p, yaw)
			elif r < 0.62: _globe(f, p)
			elif r < 0.75: _book_piles(f, p, yaw)
			elif r < 0.88: _rug(f, p, yaw)
			else: _palm(f, p, yaw)
		"hall":
			if r < 0.45: _table(f, p, yaw, "party")
			elif r < 0.7: _palm(f, p, yaw)
			else: _candelabra(f, p)
		"gallery":
			if r < 0.3: _pedestal(f, p, yaw)
			elif r < 0.5: _bench(f, p, yaw)
			elif r < 0.65: _easel(f, p, yaw)
			elif r < 0.8: _armour(f, p, yaw)
			elif r < 0.9: _palm(f, p, yaw)
			else: _rug(f, p, yaw)
		"cellar":
			if r < 0.35: _barrels(f, p, yaw)
			elif r < 0.6: _crates(f, p, yaw)
			elif r < 0.75: _sacks(f, p, yaw)
			elif r < 0.88: _kegs(f, p)
			else: _lantern_post(f, p)
		"garden":
			if r < 0.22: _hedge(f, p, yaw)
			elif r < 0.38: _topiary(f, p)
			elif r < 0.52: _flowerbed(f, p, yaw)
			elif r < 0.62: _bench(f, p, yaw)
			elif r < 0.7: _lamp_post(f, p)
			elif r < 0.78: _urn(f, p)
			elif r < 0.85: _birdbath(f, p)
			elif r < 0.92: _arch(f, p, yaw)
			else: _wheelbarrow(f, p, yaw)
		"orchard":
			if r < 0.5: _fruit_tree(f, p)
			elif r < 0.62: _apple_baskets(f, p, yaw)
			elif r < 0.7: _ladder(f, p, yaw)
			elif r < 0.8: _bench(f, p, yaw)
			elif r < 0.9: _wheelbarrow(f, p, yaw)
			else: _flowerbed(f, p, yaw)
		"stable":
			if r < 0.25: _hay(f, p, yaw)
			elif r < 0.38: _trough(f, p, yaw)
			elif r < 0.52: _cart(f, p, yaw)
			elif r < 0.65: _fence(f, p, yaw)
			elif r < 0.78: _barrels(f, p, yaw)
			elif r < 0.88: _saddle_rack(f, p, yaw)
			else: _crates(f, p, yaw)
		"veg":
			if r < 0.5: _veg_row(f, p, yaw)
			elif r < 0.6: _scarecrow(f, p, yaw)
			elif r < 0.7: _wheelbarrow(f, p, yaw)
			elif r < 0.8: _veg_crates(f, p, yaw)
			elif r < 0.9: _fence(f, p, yaw)
			else: _compost(f, p)
		"drying":
			if r < 0.5: _laundry(f, p, yaw)
			elif r < 0.7: _wash_tubs(f, p, yaw)
			elif r < 0.85: _baskets(f, p)
			else: _bench(f, p, yaw)
		"yard":
			if r < 0.25: _crates(f, p, yaw)
			elif r < 0.45: _barrels(f, p, yaw)
			elif r < 0.58: _cart(f, p, yaw)
			elif r < 0.7: _hay(f, p, yaw)
			elif r < 0.8: _woodpile(f, p, yaw)
			elif r < 0.9: _lantern_post(f, p)
			else: _sacks(f, p, yaw)
		"market":
			if r < 0.4: _stall(f, p, yaw)
			elif r < 0.55: _barrels(f, p, yaw)
			elif r < 0.68: _cart(f, p, yaw)
			elif r < 0.8: _crates(f, p, yaw)
			elif r < 0.9: _lantern_post(f, p)
			else: _veg_crates(f, p, yaw)
		"training":
			if r < 0.25: _dummy(f, p, yaw)
			elif r < 0.42: _target(f, p, yaw)
			elif r < 0.55: _weapon_rack(f, p, yaw)
			elif r < 0.68: _tent(f, p, yaw)
			elif r < 0.78: _campfire(f, p)
			elif r < 0.9: _barrels(f, p, yaw)
			else: _hay(f, p, yaw)
		"road":
			if r < 0.25: _cart(f, p, yaw)
			elif r < 0.45: _fence(f, p, yaw)
			elif r < 0.6: _hay(f, p, yaw)
			elif r < 0.75: _lantern_post(f, p)
			elif r < 0.88: _crates(f, p, yaw)
			else: _signpost(f, p, yaw)


func _table(f: String, p: Vector3, yaw: float, what: String) -> void:
	var w := rng.randf_range(2.0, 3.2)
	if not _take(f, p, Vector3(w + 1.2, 1.4, 2.2), yaw, true):
		return
	var top: Color = Color(0.95, 0.94, 0.9) if what == "party" else _wood()
	_b(f, "box", p + Vector3(0, 0.82, 0), top, Vector3(w, 0.08, 1.1), yaw)
	for s in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		_b(f, "box", _o(p, yaw, Vector3(s.x * (w * 0.5 - 0.1), 0.4, s.z * 0.45)), Color(0.35, 0.25, 0.15), Vector3(0.08, 0.8, 0.08), yaw)
	if what == "party":
		_b(f, "box", p + Vector3(0, 0.6, 0), Color(0.95, 0.94, 0.9), Vector3(w + 0.04, 0.45, 1.14), yaw)
	for k in int(w * 2.5):
		var o := Vector3(rng.randf_range(-w * 0.45, w * 0.45), 0.9, rng.randf_range(-0.4, 0.4))
		var q := _o(p, yaw, o)
		match rng.randi() % 5:
			0: _b(f, "cyl", q + Vector3(0, 0.02, 0), Color(0.95, 0.95, 0.98), Vector3(0.3, 0.03, 0.3))
			1: _b(f, "ball", q + Vector3(0, 0.1, 0), _pick(VEG), Vector3.ONE * 0.18)
			2: _b(f, "cyl", q + Vector3(0, 0.12, 0), _pick([Color(0.6, 0.95, 0.7), Color(0.95, 0.75, 0.5), Color(0.8, 0.2, 0.3)]), Vector3(0.08, 0.24, 0.08))
			3: _b(f, "ball", q + Vector3(0, 0.08, 0), Color(0.85, 0.65, 0.35), Vector3(0.35, 0.16, 0.22), yaw)
			4: _b(f, "cyl", q + Vector3(0, 0.1, 0), Color(0.55, 0.35, 0.2), Vector3(0.3, 0.2, 0.3))
	# chairs or stools round it
	for s in [-1.0, 1.0]:
		for k in 2:
			var o2 := Vector3(-w * 0.25 + k * w * 0.5, 0, s * 0.95)
			_b(f, "box", _o(p, yaw, o2) + Vector3(0, 0.45, 0), _wood(), Vector3(0.45, 0.06, 0.45), yaw)
			_b(f, "box", _o(p, yaw, o2) + Vector3(0, 0.22, 0), Color(0.3, 0.22, 0.14), Vector3(0.38, 0.44, 0.38), yaw)
			if what == "party":
				_b(f, "box", _o(p, yaw, o2 + Vector3(0, 0, s * 0.22)) + Vector3(0, 0.8, 0), GOLD, Vector3(0.45, 0.7, 0.06), yaw)
	if what == "party":
		_b(f, "cyl", p + Vector3(0, 1.1, 0), GOLD, Vector3(0.08, 0.5, 0.08))
		_b(f, "ball", p + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.12, 0.0, 3.0)


func _sacks(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.6, 0.9, 1.6), yaw, false):
		return
	for i in 5:
		_b(f, "ball", p + Vector3(rng.randf_range(-0.55, 0.55), 0.28 + (0.38 if i == 4 else 0.0), rng.randf_range(-0.55, 0.55)), Color(0.85, 0.78, 0.6).lerp(Color(0.6, 0.55, 0.45), rng.randf()), Vector3(0.75, 0.55, 0.6), rng.randf() * TAU)


func _barrels(f: String, p: Vector3, yaw: float) -> void:
	var n := 1 + rng.randi() % 4
	if not _take(f, p, Vector3(2.0, 1.1 * (2 if n == 4 else 1), 2.0), yaw, true):
		return
	for i in n:
		var q := p + (Vector3(cos(yaw + i * 2.1), 0, sin(yaw + i * 2.1)) * 0.55 if n > 1 and i < 3 else Vector3.ZERO)
		if i == 3:
			q = p + Vector3(0, 1.0, 0)
		var c: Color = _pick([Color(0.45, 0.3, 0.18), Color(0.38, 0.25, 0.14), Color(0.5, 0.36, 0.22)])
		_b(f, "cyl", q + Vector3(0, 0.5, 0), c, Vector3(0.9, 1.0, 0.9))
		_b(f, "cyl", q + Vector3(0, 0.22, 0), Color(0.22, 0.2, 0.2), Vector3(0.95, 0.06, 0.95))
		_b(f, "cyl", q + Vector3(0, 0.78, 0), Color(0.22, 0.2, 0.2), Vector3(0.95, 0.06, 0.95))


func _veg_crates(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.2, 0.9, 1.0), yaw, false):
		return
	for k in 2:
		var q := _o(p, yaw, Vector3(-0.55 + k * 1.1, 0, 0))
		_b(f, "box", q + Vector3(0, 0.3, 0), _wood(), Vector3(1.0, 0.6, 0.8), yaw)
		var vc: Color = _pick(VEG)
		for j in 6:
			_b(f, "ball", q + _o(Vector3.ZERO, yaw, Vector3(rng.randf_range(-0.35, 0.35), 0.66, rng.randf_range(-0.28, 0.28))), vc, Vector3.ONE * 0.2)


func _chopping(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.2, 1.2, 1.2), yaw, true):
		return
	_b(f, "cyl", p + Vector3(0, 0.45, 0), Color(0.55, 0.38, 0.22), Vector3(0.9, 0.9, 0.9))
	_b(f, "box", p + Vector3(0.1, 0.95, 0), Color(0.8, 0.82, 0.85), Vector3(0.35, 0.18, 0.03), yaw)
	_b(f, "ball", p + Vector3(-0.2, 0.98, 0.15), _pick(VEG), Vector3.ONE * 0.2)
	_b(f, "cyl", p + Vector3(0.9, 0.3, 0.3), Color(0.5, 0.45, 0.4), Vector3(0.5, 0.6, 0.5))


func _pots(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.6, 1.3, 1.6), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.35, 0), Color(0.22, 0.22, 0.24), Vector3(1.4, 0.7, 1.0), yaw)
	_b(f, "box", p + Vector3(0, 0.72, 0), Color(1.0, 0.45, 0.15), Vector3(1.2, 0.04, 0.8), yaw, 2.0)
	_b(f, "cyl", _o(p, yaw, Vector3(-0.3, 0.95, 0)), Color(0.3, 0.3, 0.32), Vector3(0.55, 0.45, 0.55))
	_b(f, "cyl", _o(p, yaw, Vector3(0.35, 0.85, 0)), Color(0.6, 0.4, 0.25), Vector3(0.45, 0.25, 0.45))


func _desk(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.4, 1.4, 1.8), yaw, true):
		return
	var wood := _wood().darkened(0.2)
	_b(f, "box", p + Vector3(0, 0.45, 0), wood, Vector3(2.0, 0.9, 1.0), yaw)
	_b(f, "box", p + Vector3(0, 0.92, 0), Color(0.2, 0.4, 0.25), Vector3(1.8, 0.03, 0.8), yaw)
	for k in 4:
		_b(f, "box", _o(p, yaw, Vector3(rng.randf_range(-0.7, 0.7), 0.95, rng.randf_range(-0.3, 0.3))), Color(0.95, 0.92, 0.82), Vector3(0.3, 0.01, 0.4), yaw + rng.randf_range(-0.4, 0.4))
	_b(f, "cyl", _o(p, yaw, Vector3(0.7, 1.05, -0.2)), Color(0.95, 0.92, 0.85), Vector3(0.06, 0.25, 0.06))
	_b(f, "ball", _o(p, yaw, Vector3(0.7, 1.22, -0.2)), Color(1.0, 0.8, 0.4), Vector3.ONE * 0.07, 0.0, 3.0)
	_b(f, "box", _o(p, yaw, Vector3(-0.5, 1.02, 0.2)), _pick(CLOTHS), Vector3(0.45, 0.12, 0.3), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.5, 0.85)), wood, Vector3(0.55, 1.0, 0.1), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.45, 0.65)), _pick(CLOTHS), Vector3(0.55, 0.1, 0.5), yaw)


func _armchairs(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(3.0, 1.2, 1.6), yaw, true):
		return
	var cloth: Color = _pick(CLOTHS)
	for s in [-1.0, 1.0]:
		var q := _o(p, yaw, Vector3(s * 1.0, 0, 0))
		_b(f, "box", q + Vector3(0, 0.3, 0), cloth, Vector3(0.9, 0.6, 0.9), yaw)
		_b(f, "box", _o(q, yaw, Vector3(0, 0.75, 0.38)), cloth.darkened(0.15), Vector3(0.9, 0.9, 0.2), yaw)
		_b(f, "box", _o(q, yaw, Vector3(0.42, 0.5, 0)), cloth.darkened(0.1), Vector3(0.15, 0.4, 0.9), yaw)
		_b(f, "box", _o(q, yaw, Vector3(-0.42, 0.5, 0)), cloth.darkened(0.1), Vector3(0.15, 0.4, 0.9), yaw)
	_b(f, "cyl", p + Vector3(0, 0.3, 0), _wood(), Vector3(0.6, 0.6, 0.6))
	_b(f, "cyl", p + Vector3(0, 0.66, 0), Color(0.9, 0.9, 0.95), Vector3(0.12, 0.12, 0.12))


func _globe(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.0, 1.7, 1.0), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 0.4, 0), _wood(), Vector3(0.5, 0.8, 0.5))
	_b(f, "ball", p + Vector3(0, 1.2, 0), Color(0.3, 0.5, 0.75), Vector3.ONE * 0.75)
	_b(f, "ball", p + Vector3(0.15, 1.3, -0.2), Color(0.4, 0.65, 0.35), Vector3(0.35, 0.3, 0.35))
	_b(f, "ring", p + Vector3(0, 1.2, 0), GOLD, Vector3(0.9, 0.9, 0.9), 0.0, 0.0, PI * 0.5)


func _book_piles(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.2, 0.8, 1.2), yaw, false):
		return
	for s in 2:
		var q := _o(p, yaw, Vector3(s * 0.6 - 0.3, 0, 0))
		for k in rng.randi_range(3, 7):
			_b(f, "box", q + Vector3(0, 0.06 + k * 0.1, 0), _pick(CLOTHS), Vector3(0.4, 0.09, 0.3), yaw + rng.randf_range(-0.3, 0.3))


func _rug(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(3.0, 0.1, 2.0), yaw, false):
		return
	var c: Color = _pick(CLOTHS)
	_b(f, "box", p + Vector3(0, 0.02, 0), c, Vector3(3.0, 0.02, 2.0), yaw)
	_b(f, "box", p + Vector3(0, 0.03, 0), c.lightened(0.3), Vector3(2.4, 0.02, 1.4), yaw)
	_b(f, "box", p + Vector3(0, 0.04, 0), GOLD, Vector3(1.0, 0.02, 0.6), yaw)


func _candelabra(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(0.8, 2.4, 0.8), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 1.0, 0), GOLD, Vector3(0.1, 2.0, 0.1))
	_b(f, "cyl", p + Vector3(0, 0.05, 0), GOLD, Vector3(0.6, 0.1, 0.6))
	for k in 5:
		var a := TAU * k / 5.0
		_b(f, "ball", p + Vector3(cos(a) * 0.3, 2.15, sin(a) * 0.3), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.1, 0.0, 3.0)
	_b(f, "ring", p + Vector3(0, 2.0, 0), GOLD, Vector3(0.7, 0.7, 0.7))


func _bench(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.2, 1.0, 0.8), yaw, true):
		return
	var c := _wood() if f != "roofs" else Color(0.9, 0.88, 0.84)
	_b(f, "box", p + Vector3(0, 0.45, 0), c, Vector3(2.0, 0.08, 0.5), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.75, 0.22)), c, Vector3(2.0, 0.5, 0.06), yaw)
	for s in [-0.85, 0.85]:
		_b(f, "box", _o(p, yaw, Vector3(s, 0.22, 0)), Color(0.2, 0.2, 0.22), Vector3(0.08, 0.44, 0.45), yaw)


func _easel(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.2, 2.2, 1.0), yaw, true):
		return
	_b(f, "box", _o(p, yaw, Vector3(0, 1.0, 0.2)), _wood(), Vector3(0.08, 2.0, 0.08), yaw, 0.0, 0.0)
	_b(f, "box", _o(p, yaw, Vector3(-0.4, 0.9, 0)), _wood(), Vector3(0.06, 1.8, 0.06), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0.4, 0.9, 0)), _wood(), Vector3(0.06, 1.8, 0.06), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 1.4, -0.05)), GOLD, Vector3(1.0, 0.8, 0.05), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 1.4, -0.08)), _pick(CLOTHS), Vector3(0.85, 0.65, 0.02), yaw, 0.35)


func _armour(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(0.9, 2.2, 0.9), yaw, true):
		return
	var steel := Color(0.72, 0.74, 0.78)
	_b(f, "box", p + Vector3(0, 0.08, 0), Color(0.3, 0.25, 0.2), Vector3(0.8, 0.16, 0.8), yaw)
	_b(f, "cyl", p + Vector3(-0.15, 0.6, 0), steel, Vector3(0.2, 0.9, 0.2))
	_b(f, "cyl", p + Vector3(0.15, 0.6, 0), steel, Vector3(0.2, 0.9, 0.2))
	_b(f, "box", p + Vector3(0, 1.35, 0), steel, Vector3(0.6, 0.7, 0.35), yaw)
	_b(f, "ball", p + Vector3(0, 1.9, 0), steel, Vector3(0.38, 0.45, 0.38))
	_b(f, "box", _o(p, yaw, Vector3(0.45, 1.2, 0)), Color(0.5, 0.35, 0.2), Vector3(0.06, 1.8, 0.06), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 1.95, -0.18)), Color(0.75, 0.15, 0.15), Vector3(0.1, 0.25, 0.04), yaw)


func _kegs(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.8, 1.4, 1.8), 0.0, true):
		return
	for i in 6:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var k := i if i < 3 else (i - 3 if i < 5 else 0)
		var n := 3 - row
		var x := (k - (n - 1) * 0.5) * 0.55
		_b(f, "cyl", p + Vector3(x, 0.25 + row * 0.45, 0), Color(0.3, 0.45, 0.32), Vector3(0.5, 0.6, 0.5), 0.0, 0.0, PI * 0.5)
	_b(f, "box", p + Vector3(0, 0.45, 0.5), Color(0.6, 1.0, 0.7), Vector3(0.2, 0.2, 0.02), 0.0, 1.2)


func _lantern_post(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(0.5, 2.6, 0.5), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 1.2, 0), Color(0.2, 0.2, 0.22), Vector3(0.1, 2.4, 0.1))
	_b(f, "box", p + Vector3(0, 2.5, 0), Color(0.2, 0.2, 0.22), Vector3(0.36, 0.06, 0.36))
	_b(f, "box", p + Vector3(0, 2.3, 0), Color(1.0, 0.78, 0.45), Vector3(0.26, 0.34, 0.26), 0.0, 3.0)


func _hedge(f: String, p: Vector3, yaw: float) -> void:
	var w := rng.randf_range(2.4, 4.0)
	if not _take(f, p, Vector3(w, 1.3, 1.0), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.6, 0), Color(0.18, 0.4, 0.2), Vector3(w, 1.2, 0.9), yaw)
	_b(f, "box", p + Vector3(0, 1.22, 0), Color(0.22, 0.48, 0.24), Vector3(w - 0.1, 0.06, 0.8), yaw)
	for k in 4:
		_b(f, "ball", _o(p, yaw, Vector3(rng.randf_range(-w * 0.45, w * 0.45), rng.randf_range(0.3, 1.1), -0.46)), _pick(FLOWERS), Vector3.ONE * 0.14)


func _topiary(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.2, 2.6, 1.2), 0.0, true):
		return
	_b(f, "box", p + Vector3(0, 0.35, 0), Color(0.75, 0.72, 0.66), Vector3(0.9, 0.7, 0.9))
	if rng.randf() < 0.5:
		_b(f, "cone", p + Vector3(0, 1.6, 0), Color(0.18, 0.42, 0.22), Vector3(1.1, 1.8, 1.1))
	else:
		_b(f, "ball", p + Vector3(0, 1.2, 0), Color(0.2, 0.45, 0.22), Vector3.ONE * 1.0)
		_b(f, "ball", p + Vector3(0, 2.0, 0), Color(0.2, 0.45, 0.22), Vector3.ONE * 0.65)


func _flowerbed(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.6, 0.6, 1.4), yaw, false):
		return
	_b(f, "box", p + Vector3(0, 0.15, 0), Color(0.36, 0.26, 0.18), Vector3(2.4, 0.3, 1.2), yaw)
	_b(f, "box", p + Vector3(0, 0.2, 0), Color(0.7, 0.68, 0.62), Vector3(2.6, 0.2, 1.4), yaw)
	for k in 12:
		var q := _o(p, yaw, Vector3(rng.randf_range(-1.1, 1.1), 0.0, rng.randf_range(-0.5, 0.5)))
		_b(f, "box", q + Vector3(0, 0.38, 0), Color(0.25, 0.5, 0.25), Vector3(0.04, 0.3, 0.04))
		_b(f, "ball", q + Vector3(0, 0.55, 0), _pick(FLOWERS), Vector3.ONE * 0.16)


func _lamp_post(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(0.6, 3.4, 0.6), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 1.6, 0), Color(0.15, 0.15, 0.17), Vector3(0.12, 3.2, 0.12))
	_b(f, "cone", p + Vector3(0, 3.55, 0), Color(0.15, 0.15, 0.17), Vector3(0.5, 0.3, 0.5))
	_b(f, "box", p + Vector3(0, 3.25, 0), Color(1.0, 0.8, 0.5), Vector3(0.34, 0.4, 0.34), 0.0, 3.0)


func _urn(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.0, 1.8, 1.0), 0.0, true):
		return
	_b(f, "box", p + Vector3(0, 0.4, 0), Color(0.8, 0.78, 0.72), Vector3(0.8, 0.8, 0.8))
	_b(f, "cyl", p + Vector3(0, 1.05, 0), Color(0.8, 0.78, 0.72), Vector3(0.7, 0.5, 0.7))
	for k in 6:
		_b(f, "ball", p + Vector3(rng.randf_range(-0.3, 0.3), 1.4 + rng.randf() * 0.3, rng.randf_range(-0.3, 0.3)), _pick(FLOWERS + [Color(0.25, 0.5, 0.25)]), Vector3.ONE * 0.25)


func _birdbath(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.0, 1.3, 1.0), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 0.5, 0), Color(0.78, 0.76, 0.72), Vector3(0.25, 1.0, 0.25))
	_b(f, "cyl", p + Vector3(0, 1.05, 0), Color(0.78, 0.76, 0.72), Vector3(1.0, 0.12, 1.0))
	_b(f, "cyl", p + Vector3(0, 1.1, 0), Color(0.4, 0.6, 0.75), Vector3(0.85, 0.04, 0.85), 0.0, 0.5)
	L.folk(f, "bird", p + Vector3(0.4, 1.12, 0), rng.randf() * TAU, HOP, 0.0, 1.0)


func _arch(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.6, 3.0, 0.6), yaw, false):
		return
	for s in [-1.1, 1.1]:
		_b(f, "box", _o(p, yaw, Vector3(s, 1.3, 0)), Color(0.95, 0.95, 0.92), Vector3(0.12, 2.6, 0.12), yaw)
	_b(f, "ring", p + Vector3(0, 2.6, 0), Color(0.22, 0.48, 0.24), Vector3(2.4, 1.4, 1.2), yaw + PI * 0.5, 0.0, PI * 0.5)
	for k in 10:
		var a := PI * k / 9.0
		_b(f, "ball", _o(p, yaw, Vector3(cos(a) * 1.15, 2.6 + sin(a) * 0.6, 0)), _pick(FLOWERS), Vector3.ONE * 0.2)


func _wheelbarrow(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.8, 0.9, 0.9), yaw, false):
		return
	_b(f, "box", p + Vector3(0, 0.5, 0), Color(0.55, 0.38, 0.22), Vector3(1.0, 0.35, 0.7), yaw, 0.0, 0.1)
	_b(f, "cyl", _o(p, yaw, Vector3(0.65, 0.22, 0)), Color(0.25, 0.22, 0.2), Vector3(0.44, 0.08, 0.44), yaw, 0.0, PI * 0.5)
	for s in [-0.25, 0.25]:
		_b(f, "box", _o(p, yaw, Vector3(-0.8, 0.45, s)), Color(0.4, 0.3, 0.2), Vector3(0.7, 0.05, 0.05), yaw)
	for k in 4:
		_b(f, "ball", _o(p, yaw, Vector3(rng.randf_range(-0.3, 0.3), 0.72, rng.randf_range(-0.2, 0.2))), _pick(VEG + [Color(0.36, 0.26, 0.18)]), Vector3.ONE * 0.25)


func _fruit_tree(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.0, 4.5, 1.0), 0.0, true):
		return
	var h := rng.randf_range(1.6, 2.4)
	_b(f, "cyl", p + Vector3(0, h * 0.5, 0), Color(0.4, 0.28, 0.18), Vector3(0.32, h, 0.32))
	var leaf := Color(0.22, 0.45, 0.2).lerp(Color(0.35, 0.55, 0.25), rng.randf())
	for k in 4:
		_b(f, "ball", p + Vector3(rng.randf_range(-0.8, 0.8), h + 0.7 + rng.randf() * 0.7, rng.randf_range(-0.8, 0.8)), leaf, Vector3.ONE * rng.randf_range(1.4, 2.0))
	var fruit: Color = _pick([Color(0.9, 0.15, 0.15), Color(0.95, 0.75, 0.2), Color(0.95, 0.5, 0.15), Color(0.5, 0.2, 0.5)])
	for k in 10:
		var a := rng.randf() * TAU
		_b(f, "ball", p + Vector3(cos(a) * 1.15, h + 0.4 + rng.randf() * 1.2, sin(a) * 1.15), fruit, Vector3.ONE * 0.16)
	for k in 3:
		_b(f, "ball", p + Vector3(rng.randf_range(-1.3, 1.3), 0.08, rng.randf_range(-1.3, 1.3)), fruit, Vector3.ONE * 0.16)


func _apple_baskets(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.8, 0.8, 1.0), yaw, false):
		return
	for k in 3:
		var q := _o(p, yaw, Vector3(-0.6 + k * 0.6, 0, rng.randf_range(-0.2, 0.2)))
		_b(f, "cyl", q + Vector3(0, 0.22, 0), Color(0.7, 0.55, 0.32), Vector3(0.5, 0.44, 0.5))
		var c: Color = _pick([Color(0.9, 0.15, 0.15), Color(0.95, 0.75, 0.2), Color(0.5, 0.75, 0.25)])
		for j in 4:
			_b(f, "ball", q + Vector3(rng.randf_range(-0.12, 0.12), 0.47, rng.randf_range(-0.12, 0.12)), c, Vector3.ONE * 0.16)


func _ladder(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(0.8, 3.0, 1.4), yaw, false):
		return
	for s in [-0.25, 0.25]:
		_b(f, "box", _o(p, yaw, Vector3(s, 1.4, 0)), _wood(), Vector3(0.06, 3.0, 0.06), yaw, 0.0, 0.0)
	for k in 7:
		_b(f, "box", _o(p, yaw, Vector3(0, 0.3 + k * 0.4, 0)), _wood(), Vector3(0.5, 0.04, 0.04), yaw)


func _hay(f: String, p: Vector3, yaw: float) -> void:
	var stack := rng.randf() < 0.4
	if not _take(f, p, Vector3(2.4, 1.8 if stack else 0.9, 1.2), yaw, true):
		return
	var c := Color(0.85, 0.72, 0.38)
	for k in 2:
		_b(f, "box", _o(p, yaw, Vector3(-0.6 + k * 1.2, 0.42, 0)), c.lerp(Color(0.75, 0.62, 0.3), rng.randf()), Vector3(1.15, 0.84, 1.0), yaw)
	if stack:
		_b(f, "box", p + Vector3(0, 1.26, 0), c, Vector3(1.15, 0.84, 1.0), yaw + 0.2)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.45, -0.51)), Color(0.6, 0.45, 0.25), Vector3(2.2, 0.05, 0.02), yaw)


func _trough(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.6, 0.8, 1.0), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.35, 0), _wood(), Vector3(2.4, 0.7, 0.8), yaw)
	_b(f, "box", p + Vector3(0, 0.62, 0), Color(0.35, 0.55, 0.65), Vector3(2.2, 0.04, 0.6), yaw, 0.5)
	_b(f, "cyl", _o(p, yaw, Vector3(1.6, 0.3, 0)), Color(0.5, 0.45, 0.4), Vector3(0.5, 0.6, 0.5))


func _cart(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.8, 1.8, 3.2), yaw, true):
		return
	var wood := _wood()
	_b(f, "box", p + Vector3(0, 0.9, 0), wood, Vector3(1.6, 0.5, 2.6), yaw)
	for s in [Vector3(-0.9, 0, -0.8), Vector3(0.9, 0, -0.8), Vector3(-0.9, 0, 0.8), Vector3(0.9, 0, 0.8)]:
		_b(f, "cyl", _o(p, yaw, s + Vector3(0, 0.45, 0)), Color(0.3, 0.22, 0.15), Vector3(0.9, 0.1, 0.9), yaw, 0.0, PI * 0.5)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.7, -2.0)), wood.darkened(0.2), Vector3(0.08, 0.08, 1.6), yaw)
	match rng.randi() % 3:
		0:
			for k in 4:
				_b(f, "cyl", _o(p, yaw, Vector3(-0.4 + (k % 2) * 0.8, 1.55, -0.6 + (k / 2) * 1.2)), Color(0.45, 0.3, 0.18), Vector3(0.7, 0.8, 0.7))
		1:
			_b(f, "box", p + Vector3(0, 1.55, 0), Color(0.85, 0.72, 0.38), Vector3(1.5, 0.8, 2.4), yaw)
		2:
			for k in 6:
				_b(f, "ball", _o(p, yaw, Vector3(rng.randf_range(-0.5, 0.5), 1.4, rng.randf_range(-1.0, 1.0))), Color(0.85, 0.78, 0.6), Vector3(0.7, 0.5, 0.55), rng.randf() * TAU)


func _fence(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(4.0, 1.2, 0.3), yaw, true):
		return
	for k in 5:
		_b(f, "box", _o(p, yaw, Vector3(-2.0 + k, 0.55, 0)), _wood(), Vector3(0.1, 1.1, 0.1), yaw)
	for y in [0.4, 0.85]:
		_b(f, "box", _o(p, yaw, Vector3(0, y, 0)), _wood(), Vector3(4.0, 0.1, 0.06), yaw)


func _saddle_rack(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.0, 1.4, 0.8), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.9, 0), _wood(), Vector3(2.0, 0.1, 0.2), yaw)
	for s in [-0.9, 0.9]:
		_b(f, "box", _o(p, yaw, Vector3(s, 0.45, 0)), _wood(), Vector3(0.1, 0.9, 0.5), yaw)
	for s in [-0.5, 0.5]:
		_b(f, "ball", _o(p, yaw, Vector3(s, 1.05, 0)), _pick([Color(0.45, 0.25, 0.12), Color(0.3, 0.18, 0.1)]), Vector3(0.6, 0.3, 0.7), yaw)
		_b(f, "box", _o(p, yaw, Vector3(s, 0.75, 0.32)), _pick(CLOTHS), Vector3(0.5, 0.5, 0.03), yaw)


func _veg_row(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(3.6, 0.6, 1.0), yaw, false):
		return
	_b(f, "box", p + Vector3(0, 0.08, 0), Color(0.32, 0.22, 0.14), Vector3(3.6, 0.16, 0.9), yaw)
	var vc: Color = _pick(VEG)
	for k in 8:
		var q := _o(p, yaw, Vector3(-1.6 + k * 0.45, 0, 0))
		_b(f, "ball", q + Vector3(0, 0.3, 0), Color(0.25, 0.55, 0.22), Vector3(0.36, 0.3, 0.36))
		if rng.randf() < 0.7:
			_b(f, "ball", q + Vector3(0.1, 0.22, 0.12), vc, Vector3.ONE * 0.16)


func _scarecrow(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.4, 2.4, 0.6), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 1.0, 0), _wood(), Vector3(0.08, 2.0, 0.08), yaw)
	_b(f, "box", p + Vector3(0, 1.6, 0), _wood(), Vector3(1.4, 0.08, 0.08), yaw)
	_b(f, "box", p + Vector3(0, 1.4, 0), _pick(CLOTHS), Vector3(0.7, 0.7, 0.3), yaw)
	_b(f, "ball", p + Vector3(0, 2.05, 0), Color(0.9, 0.8, 0.55), Vector3.ONE * 0.4)
	_b(f, "cone", p + Vector3(0, 2.35, 0), Color(0.8, 0.65, 0.3), Vector3(0.7, 0.35, 0.7))
	L.folk(f, "bird", p + Vector3(0.6, 1.66, 0), yaw, HOP, 0.0, 1.0)


func _compost(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.8, 1.0, 1.8), 0.0, true):
		return
	_b(f, "box", p + Vector3(0, 0.45, 0), _wood(), Vector3(1.6, 0.9, 1.6))
	_b(f, "ball", p + Vector3(0, 0.85, 0), Color(0.3, 0.22, 0.12), Vector3(1.4, 0.5, 1.4))


func _laundry(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(4.4, 2.4, 0.6), yaw, false):
		return
	for s in [-2.0, 2.0]:
		_b(f, "box", _o(p, yaw, Vector3(s, 1.2, 0)), Color(0.4, 0.3, 0.2), Vector3(0.1, 2.4, 0.1), yaw)
	_b(f, "box", p + Vector3(0, 2.3, 0), Color(0.85, 0.85, 0.8), Vector3(4.0, 0.03, 0.03), yaw)
	for k in 6:
		_b(f, "box", _o(p, yaw, Vector3(-1.7 + k * 0.68, 1.9, 0)), _pick(CLOTHS + [Color(0.95, 0.95, 0.92)]), Vector3(0.55, rng.randf_range(0.5, 0.9), 0.03), yaw)


func _wash_tubs(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.0, 0.8, 1.2), yaw, false):
		return
	for k in 2:
		var q := _o(p, yaw, Vector3(-0.55 + k * 1.1, 0, 0))
		_b(f, "cyl", q + Vector3(0, 0.3, 0), Color(0.55, 0.4, 0.25), Vector3(0.9, 0.6, 0.9))
		_b(f, "cyl", q + Vector3(0, 0.56, 0), Color(0.75, 0.85, 0.9), Vector3(0.8, 0.04, 0.8), 0.0, 0.4)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.5, 0.55)), Color(0.6, 0.6, 0.62), Vector3(0.5, 0.7, 0.04), yaw, 0.0, 0.3)


func _baskets(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(1.4, 0.7, 1.4), 0.0, false):
		return
	for k in 3:
		var q := p + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		_b(f, "cyl", q + Vector3(0, 0.2, 0), Color(0.7, 0.55, 0.32), Vector3(0.6, 0.4, 0.45))
		_b(f, "box", q + Vector3(0, 0.42, 0), _pick(CLOTHS + [Color(0.95, 0.95, 0.92)]), Vector3(0.5, 0.1, 0.38), rng.randf())


func _woodpile(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.4, 1.2, 1.0), yaw, true):
		return
	for row in 3:
		for k in 5 - row:
			_b(f, "cyl", _o(p, yaw, Vector3(0, 0.18 + row * 0.32, -0.65 + k * 0.33 + row * 0.16)), Color(0.5, 0.36, 0.22), Vector3(0.3, 2.2, 0.3), yaw, 0.0, PI * 0.5)
	_b(f, "box", _o(p, yaw, Vector3(0.8, 0.35, 0.8)), Color(0.45, 0.32, 0.2), Vector3(0.5, 0.7, 0.5), yaw)


func _stall(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(3.2, 2.8, 2.4), yaw, true):
		return
	var cloth: Color = _pick(CLOTHS)
	_b(f, "box", p + Vector3(0, 0.5, 0), _wood(), Vector3(3.0, 1.0, 1.2), yaw)
	for s in [Vector3(-1.45, 0, -0.55), Vector3(1.45, 0, -0.55), Vector3(-1.45, 0, 0.9), Vector3(1.45, 0, 0.9)]:
		_b(f, "box", _o(p, yaw, s + Vector3(0, 1.3, 0)), Color(0.35, 0.25, 0.15), Vector3(0.1, 2.6, 0.1), yaw)
	for k in 5:
		_b(f, "box", _o(p, yaw, Vector3(-1.2 + k * 0.6, 2.6, 0.15)), cloth if k % 2 == 0 else Color(0.95, 0.94, 0.9), Vector3(0.6, 0.06, 1.8), yaw, 0.0, 0.0)
	var goods := rng.randi() % 4
	for k in 10:
		var q := _o(p, yaw, Vector3(rng.randf_range(-1.3, 1.3), 1.08, rng.randf_range(-0.45, 0.45)))
		match goods:
			0: _b(f, "ball", q, _pick(VEG), Vector3.ONE * 0.22)
			1: _b(f, "box", q, _pick(CLOTHS), Vector3(0.4, 0.12, 0.3), rng.randf())
			2: _b(f, "cyl", q + Vector3(0, 0.1, 0), _pick([Color(0.6, 0.95, 0.7), Color(0.95, 0.75, 0.5), Color(0.8, 0.2, 0.3)]), Vector3(0.12, 0.3, 0.12))
			3: _b(f, "ball", q, Color(0.85, 0.65, 0.35), Vector3(0.4, 0.2, 0.25), rng.randf())
	_b(f, "ball", _o(p, yaw, Vector3(1.2, 2.2, -0.6)), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.2, 0.0, 3.0)
	L.folk(f, "porter", _o(p, yaw, Vector3(0, 0, 1.0)), yaw + PI, CHAT, 0.0, rng.randf_range(0.8, 1.3))


func _dummy(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.0, 2.0, 1.0), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.6, 0), _wood(), Vector3(0.12, 1.2, 0.12))
	_b(f, "ball", p + Vector3(0, 1.3, 0), Color(0.85, 0.75, 0.5), Vector3(0.6, 0.8, 0.5))
	_b(f, "ball", p + Vector3(0, 1.85, 0), Color(0.85, 0.75, 0.5), Vector3.ONE * 0.4)
	_b(f, "box", p + Vector3(0, 1.4, 0), _wood(), Vector3(1.2, 0.1, 0.1), yaw)


func _target(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.4, 2.0, 0.8), yaw, true):
		return
	for s in [-0.4, 0.4]:
		_b(f, "box", _o(p, yaw, Vector3(s, 0.7, 0.2)), _wood(), Vector3(0.08, 1.4, 0.08), yaw, 0.0, 0.0)
	_b(f, "cyl", p + Vector3(0, 1.3, 0), Color(0.95, 0.94, 0.9), Vector3(1.1, 0.1, 1.1), yaw, 0.0, PI * 0.5)
	_b(f, "cyl", _o(p, yaw, Vector3(0, 1.3, -0.04)), Color(0.85, 0.15, 0.15), Vector3(0.7, 0.04, 0.7), yaw, 0.0, PI * 0.5)
	_b(f, "cyl", _o(p, yaw, Vector3(0, 1.3, -0.07)), GOLD, Vector3(0.3, 0.04, 0.3), yaw, 0.0, PI * 0.5)


func _weapon_rack(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(2.2, 2.2, 0.8), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.3, 0), _wood(), Vector3(2.0, 0.1, 0.5), yaw)
	_b(f, "box", p + Vector3(0, 1.4, 0), _wood(), Vector3(2.0, 0.1, 0.2), yaw)
	for k in 6:
		_b(f, "box", _o(p, yaw, Vector3(-0.85 + k * 0.34, 1.0, 0)), Color(0.45, 0.32, 0.2), Vector3(0.05, 2.0, 0.05), yaw)
		_b(f, "cone", _o(p, yaw, Vector3(-0.85 + k * 0.34, 2.1, 0)), Color(0.8, 0.82, 0.85), Vector3(0.1, 0.25, 0.1))
	_b(f, "cyl", _o(p, yaw, Vector3(1.4, 0.5, 0)), Color(0.75, 0.15, 0.15), Vector3(0.7, 0.08, 0.7), yaw, 0.0, PI * 0.5)


func _tent(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(3.2, 2.4, 3.4), yaw, true):
		return
	var c: Color = _pick([Color(0.9, 0.88, 0.8), Color(0.75, 0.7, 0.55), Color(0.62, 0.2, 0.22)])
	_b(f, "cone", p + Vector3(0, 1.2, 0), c, Vector3(3.2, 2.4, 3.2), yaw + PI * 0.25)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.6, -1.15)), Color(0.15, 0.12, 0.1), Vector3(0.8, 1.2, 0.05), yaw)
	_b(f, "box", p + Vector3(0, 2.7, 0), _pick(CLOTHS), Vector3(0.5, 0.3, 0.02), yaw)


func _campfire(f: String, p: Vector3) -> void:
	if not _take(f, p, Vector3(2.0, 1.0, 2.0), 0.0, false):
		return
	for k in 8:
		var a := TAU * k / 8.0
		_b(f, "ball", p + Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), Color(0.45, 0.43, 0.42), Vector3(0.3, 0.2, 0.3))
	_b(f, "cone", p + Vector3(0, 0.35, 0), Color(1.0, 0.55, 0.15), Vector3(0.5, 0.7, 0.5), 0.0, 3.0)
	for k in (0 if no_soldiers else 3):  # other chapters: real soldiers only, no pretend ones
		var a := TAU * k / 3.0
		L.folk(f, "soldier", p + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5), a + PI * 0.5, CHAT, 0.0, 0.8)


func _signpost(f: String, p: Vector3, yaw: float) -> void:
	if not _take(f, p, Vector3(1.4, 2.6, 0.4), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 1.2, 0), _wood(), Vector3(0.12, 2.4, 0.12))
	for k in 3:
		_b(f, "box", p + Vector3(0, 1.6 + k * 0.32, 0), Color(0.85, 0.78, 0.6), Vector3(1.2, 0.24, 0.05), yaw + k * 0.7)


# ---------- folk at work ----------

func _walk(f: String, looks: Array, r: Rect2, y: float, n: int, spd := 1.0) -> void:
	for i in n:
		for k in 12:
			var p := Vector3(rng.randf_range(r.position.x, r.end.x), y, rng.randf_range(r.position.y, r.end.y))
			if not _keep_clear(f, Vector2(p.x, p.z), 0.0):
				L.walker(f, looks, p, rng.randf() * TAU, rng.randf_range(6.0, 18.0), spd)
				break


func _workers(f: String, looks: Array, r: Rect2, y: float, n: int, mode := CHAT) -> void:
	for i in n:
		for k in 16:
			var p := Vector3(rng.randf_range(r.position.x, r.end.x), y, rng.randf_range(r.position.y, r.end.y))
			if _free(p, Vector2(0.4, 0.4), 1.6) and not _keep_clear(f, Vector2(p.x, p.z), 0.0):
				L.folk(f, looks[rng.randi() % looks.size()], p, rng.randf() * TAU, mode, 0.0, rng.randf_range(0.7, 1.4))
				_mark(AABB(p - Vector3(0.4, 0, 0.4), Vector3(0.8, 1.8, 0.8)))
				break


func _sentry(f: String, p: Vector3, yaw: float) -> void:
	L.folk(f, "soldier", p, yaw, STILL, 0.0, 1.0)


func _folk() -> void:
	# kitchen: cooks at work, maids and porters running about, footmen waiting for the next tray
	_workers("hall", ["cook"], Rect2(64, -6, 132, 92), 0.0, 40)
	_walk("hall", ["maid", "maid", "porter"], Rect2(64, -6, 132, 92), 0.0, 30, 1.3)
	_workers("hall", ["footman"], Rect2(62, 30, 10, 20), 0.0, 6)
	# study: scribes, clerks, maids dusting, footmen at the doors
	_workers("hall", ["suit", "maid", "footman"], Rect2(-196, -6, 132, 92), 0.0, 30)
	_walk("hall", ["maid", "footman", "suit"], Rect2(-196, -6, 132, 92), 0.0, 18)
	# the ball: footmen and maids round the edges (they leave with the guests)
	L.tag = "ball"
	_workers("hall", ["footman", "footman", "maid"], Rect2(-57, -17, 114, 8), 0.0, 14)
	_workers("hall", ["footman", "footman", "maid"], Rect2(-57, 88, 114, 9), 0.0, 14)
	_workers("hall", ["footman", "maid"], Rect2(-57, -10, 8, 100), 0.0, 10)
	_workers("hall", ["footman", "maid"], Rect2(49, -10, 8, 100), 0.0, 10)
	L.tag = ""
	# the gallery: maids dusting, footmen showing guests round
	_workers("roofs", ["maid", "footman"], Rect2(-196, -84, 272, 58), 0.0, 40)
	_walk("roofs", ["maid", "footman"], Rect2(-196, -84, 272, 58), 0.0, 20)
	# the cellars: porters hauling powder
	_walk("cellars", ["porter"], Rect2(-56, -16, 112, 112), -16.0, 24, 1.2)
	_workers("cellars", ["porter"], Rect2(-56, -16, 112, 112), -16.0, 14)
	# gardens: gardeners in every bed, guests taking the air
	_workers("hall", ["gardener"], Rect2(-95, 102, 190, 154), 0.0, 40)
	_walk("hall", ["gown", "suit", "gardener"], Rect2(-95, 102, 190, 154), 0.0, 40, 0.9)
	_workers("hall", ["gardener", "gardener", "porter"], Rect2(-276, 94, 177, 162), 0.0, 36)
	_walk("hall", ["gardener", "gown", "suit"], Rect2(-276, 94, 177, 162), 0.0, 20)
	_workers("hall", ["porter", "porter", "gardener"], Rect2(99, 94, 177, 162), 0.0, 36)
	_walk("hall", ["porter", "cart"], Rect2(99, 94, 177, 162), 0.0, 16, 1.4)
	_workers("hall", ["gardener"], Rect2(84, -96, 192, 82), 0.0, 36)
	_workers("hall", ["maid"], Rect2(204, -8, 72, 98), 0.0, 24)
	_walk("hall", ["maid", "porter"], Rect2(204, -8, 72, 98), 0.0, 10)
	_workers("hall", ["porter", "gardener"], Rect2(-276, -96, 72, 122), 0.0, 14)
	# the bailey: market folk, townsfolk, soldiers off duty
	_walk("bailey", ["porter", "gown", "suit", "maid", "cart"], Rect2(-165, 268, 123, 128), 0.0, 50)
	_workers("bailey", ["porter", "gown", "suit", "maid"], Rect2(-165, 268, 123, 128), 0.0, 40)
	_workers("bailey", ["soldier"], Rect2(42, 268, 123, 128), 0.0, 30)
	_walk("bailey", ["soldier"], Rect2(42, 268, 123, 128), 0.0, 16, 1.2)
	_walk("bailey", ["porter", "cart", "maid"], Rect2(-276, 264, 110, 134), 0.0, 16)
	_walk("bailey", ["porter", "cart", "maid"], Rect2(166, 264, 110, 134), 0.0, 16)
	_workers("bailey", ["porter", "suit"], Rect2(-60, 404, 120, 150), 0.0, 20)
	# sentries: at the gates, on the gatehouse, at the palace doors, along the east wall-walk
	for p in [Vector3(-7, 0, 404.5), Vector3(-12, 0, 396), Vector3(12, 0, 396), Vector3(-6, 18, 400), Vector3(6, 18, 400),
			Vector3(-16, 0, 255), Vector3(16, 0, 255), Vector3(-14, 18, 260), Vector3(14, 18, 260)]:
		_sentry("bailey", p, 0.0 if p.z > 300 else PI)
	for p in [Vector3(-10, 0, 103), Vector3(10, 0, 103), Vector3(57, 0, 33), Vector3(57, 0, 47)]:
		_sentry("hall", p, PI if p.z > 100 else -PI * 0.5)
	for z in range(-80, 390, 30):
		_sentry("bailey", Vector3(280, 18, z), PI * 0.5)
	for x in range(-260, 261, 40):
		if absf(x) > 20:
			_sentry("bailey", Vector3(x, 18, 400), 0.0)
