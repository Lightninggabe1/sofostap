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
var modern := true  # Chapter 5 is present-day; build_areas() (Quincer, Glenwood) stays medieval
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
	cur_area = -1
	_folk()
	print("PALACE FILL %d things in %d ms" % [placed, Time.get_ticks_msec() - t0])


## Any other chapter: fill these areas ([floor, Rect2 in world x/z, y, theme, indoor, edge_only,
## density])
## the same way, with no folk. Keeps clear of the lanes and spots given, plus every job spot,
## team start and guard (where it stands and the beat it walks), found by itself.
func build_areas(areas: Array, extra_lanes: Array, extra_clear: Array) -> void:
	var t0 := Time.get_ticks_msec()
	no_soldiers = true
	modern = false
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
			var mode := int(g["cd"][i].g) % 16
			if mode in [CHAT, STILL, HOP, WORK, SIT]:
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
	areas_list.append({"f": f, "r": r, "y": y, "theme": theme, "indoor": indoor})
	cur_area = areas_list.size() - 1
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
	_rec_site(f, p, size, yaw)
	return true


func _b(f: String, kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(f, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


## A real model (assets/props) in place of boxes. Models face +Z; scl may be a Vector3.
func _m(f: String, name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(f, name, p, yaw, scl, col, roll)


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
	cur_kind = "shelves"
	var h := rng.randf_range(2.2, 3.2)
	if not _take(f, c, Vector3(w, h, 0.7), yaw, true):
		return
	match fill:
		"books":  # tall bookcases side by side, a stack or two on top
			var n := maxi(1, roundi(w / 1.46))
			var bw := w / n
			for k in n:
				var q := _o(c, yaw, Vector3(-w * 0.5 + bw * (k + 0.5), 0, 0))
				_m(f, "Bookcase_2", q, yaw, Vector3(bw / 1.46, h / 2.53, 1.5))
				if rng.randf() < 0.5:
					_m(f, _pick(["Book_Stack_1", "Book_Stack_2"]), q + Vector3(0, h, 0), yaw + rng.randf_range(-0.5, 0.5), 1.6)
		"jars":  # a wooden back with plank shelves, bottles and pots on them; one row of the fancy bottle shelf
			var wood := _wood()
			_b(f, "box", _o(c, yaw, Vector3(0, h * 0.5, -0.28)), wood.darkened(0.3), Vector3(w, h, 0.08), yaw)
			var rows := int(h / 0.6)
			for i in rows:
				var y := 0.35 + i * 0.6
				if i == 1:
					_m(f, "Shelf_Small_Bottles", _o(c, yaw, Vector3(0, y - 0.02, -0.24)), yaw, Vector3(w / 1.14, 0.9, 1.6))
					continue
				_m(f, "Shelf_Simple", _o(c, yaw, Vector3(0, y, -0.26)), yaw, Vector3(w / 1.18, 1.0, 1.6))
				var x := -w * 0.5 + 0.2
				while x < w * 0.5 - 0.15:
					var q := _o(c, yaw, Vector3(x, y + 0.11, 0.05))
					match rng.randi() % 4:
						0: _m(f, "Bottle_1", q, rng.randf() * TAU, 0.8, _pick([Color.WHITE, Color(0.7, 1.0, 0.8), Color(1.0, 0.8, 0.6)]))
						1: _m(f, "Pot_1", q, rng.randf() * TAU, 0.9)
						2: _m(f, "Mug", q, rng.randf() * TAU, 1.2)
						3: _m(f, "Vase_4", q, rng.randf() * TAU, 0.55)
					x += rng.randf_range(0.22, 0.4)
		"kegs":  # barrels in their cradles, two high
			var n := maxi(1, roundi(w / 1.4))
			var kw := w / n
			for k in n:
				var q := _o(c, yaw, Vector3(-w * 0.5 + kw * (k + 0.5), 0, 0))
				_m(f, "Barrel_Holder", q, yaw, Vector3(kw / 1.36, 1.0, 1.0))
				if h > 2.6:
					_m(f, "Barrel_Holder", q + Vector3(0, 1.24, 0), yaw, Vector3(kw / 1.36, 1.0, 1.0))


func _dresser(f: String, c: Vector3, yaw: float, w: float) -> void:
	cur_kind = "dresser"
	if not _take(f, c, Vector3(w, 2.6, 0.7), yaw, true):
		return
	var wood := _wood()
	_m(f, "Cabinet", c, yaw, Vector3(w / 1.36, 1.0, 1.9))
	_b(f, "box", _o(c, yaw, Vector3(0, 1.8, -0.2)), wood.darkened(0.2), Vector3(w, 1.6, 0.08), yaw)
	for y in [1.45, 2.05]:
		_m(f, "Shelf_Simple", _o(c, yaw, Vector3(0, y, -0.18)), yaw, Vector3(w / 1.18, 1.0, 1.0))
	for k in int(w / 0.35):
		var px := -w * 0.5 + 0.2 + k * 0.35
		_m(f, "Table_Plate", _o(c, yaw, Vector3(px, 1.0, 0.05)), rng.randf() * TAU, 1.0)
		_m(f, "Table_Plate", _o(c, yaw, Vector3(px, 1.7, -0.02)), yaw + PI * 0.5, 0.9, Color.WHITE, PI * 0.42)
		if k % 2 == 0:
			_m(f, "Mug", _o(c, yaw, Vector3(px + 0.1, 2.16, 0.0)), rng.randf() * TAU, 1.1)
	# pans hanging off the front
	for k in 3:
		_b(f, "cyl", _o(c, yaw, Vector3(-w * 0.3 + k * w * 0.3, 2.3, 0.25)), Color(0.55, 0.35, 0.2), Vector3(0.36, 0.05, 0.36), yaw, 0.0, PI * 0.5)


func _side_table(f: String, c: Vector3, yaw: float, w: float) -> void:
	cur_kind = "side_table"
	if not _take(f, c, Vector3(w, 1.6, 0.8), yaw, true):
		return
	_b(f, "box", c + Vector3(0, 0.45, 0), Color(0.92, 0.88, 0.8), Vector3(w, 0.9, 0.8), yaw)
	_b(f, "box", c + Vector3(0, 0.92, 0), GOLD, Vector3(w + 0.1, 0.06, 0.9), yaw)
	_m(f, "Vase_4", c + Vector3(0, 0.95, 0), rng.randf() * TAU, 1.1, _pick([Color.WHITE, Color(0.75, 0.85, 1.0)]))
	for k in 5:
		_b(f, "ball", c + Vector3(rng.randf_range(-0.15, 0.15), 1.5 + rng.randf() * 0.2, rng.randf_range(-0.15, 0.15)), _pick(FLOWERS), Vector3.ONE * 0.18)
	for s in [-0.35, 0.35]:
		_b(f, "cyl", _o(c, yaw, Vector3(s * w, 1.15, 0)), GOLD, Vector3(0.06, 0.4, 0.06))
		_b(f, "ball", _o(c, yaw, Vector3(s * w, 1.42, 0)), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.09, 0.0, 3.0)


func _palm(f: String, c: Vector3, _yaw: float) -> void:
	cur_kind = "palm"
	if not _take(f, c, Vector3(1.4, 2.8, 1.4), 0.0, true):
		return
	_b(f, "cyl", c + Vector3(0, 0.4, 0), Color(0.8, 0.5, 0.35), Vector3(0.9, 0.8, 0.9))
	_b(f, "cyl", c + Vector3(0, 1.3, 0), Color(0.45, 0.32, 0.2), Vector3(0.14, 1.2, 0.14))
	for k in 6:
		var a := TAU * k / 6.0
		_b(f, "box", c + Vector3(cos(a) * 0.55, 2.0, sin(a) * 0.55), Color(0.2, 0.5, 0.25), Vector3(1.2, 0.05, 0.3), -a, 0.0, 0.4)


func _pedestal(f: String, c: Vector3, yaw: float) -> void:
	cur_kind = "pedestal"
	if not _take(f, c, Vector3(0.9, 2.2, 0.9), yaw, true):
		return
	_b(f, "box", c + Vector3(0, 0.6, 0), Color(0.9, 0.88, 0.84), Vector3(0.8, 1.2, 0.8), yaw)
	if rng.randf() < 0.5:
		_b(f, "ball", c + Vector3(0, 1.55, 0), Color(0.82, 0.8, 0.76), Vector3(0.45, 0.55, 0.45))
		_b(f, "box", c + Vector3(0, 1.3, 0), Color(0.82, 0.8, 0.76), Vector3(0.5, 0.2, 0.3), yaw)
	else:
		_m(f, _pick(["Vase_2", "Vase_4"]), c + Vector3(0, 1.2, 0), rng.randf() * TAU, 1.4, _pick([Color.WHITE, Color(0.7, 0.8, 1.0), GOLD.lightened(0.3)]))


func _cabinet(f: String, c: Vector3, yaw: float, w: float) -> void:
	cur_kind = "cabinet"
	if not _take(f, c, Vector3(w, 2.0, 0.6), yaw, true):
		return
	_m(f, "Cabinet", c, yaw, Vector3(w / 1.36, 1.0, 1.6))
	_b(f, "box", _o(c, yaw, Vector3(0, 1.5, 0)), Color(0.6, 0.8, 0.9), Vector3(w - 0.1, 1.0, 0.5), yaw, 0.5)
	for k in int(w / 0.4):
		var q := _o(c, yaw, Vector3(-w * 0.5 + 0.3 + k * 0.4, 1.0, 0))
		match rng.randi() % 3:
			0: _m(f, "Vase_4", q, rng.randf() * TAU, 0.7, _pick([Color.WHITE, Color(0.7, 0.8, 1.0)]))
			1: _m(f, "Coin_Pile", q, rng.randf() * TAU, 1.6)
			2: _m(f, "Book_Stack_2", q, rng.randf() * TAU, 1.0)


func _crates(f: String, c: Vector3, yaw: float) -> void:
	cur_kind = "crates"
	var n := 1 + rng.randi() % 3
	if not _take(f, c, Vector3(1.2 * n * 0.8 + 0.4, 1.1 * (1 + int(n > 2)), 1.2), yaw, true):
		return
	for i in n:
		var o := Vector3(-0.6 * (n - 1) * 0.5 + i * 0.6, 0, 0) if i < 2 else Vector3(0, 1.02, 0)
		_m(f, "Crate_Wooden", _o(c, yaw, o), yaw + rng.randf_range(-0.1, 0.1) + PI * 0.5 * (rng.randi() % 4), Vector3(1.2, 1.12, 1.15), Color.WHITE.lerp(_wood().lightened(0.4), 0.4))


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
	cur_kind = "table"
	var w := rng.randf_range(2.0, 3.2)
	if not _take(f, p, Vector3(w + 1.2, 1.4, 2.2), yaw, true):
		return
	var top := 0.82
	if what == "party":  # a long white cloth down to the floor
		_b(f, "box", p + Vector3(0, 0.82, 0), Color(0.95, 0.94, 0.9), Vector3(w, 0.08, 1.1), yaw)
		_b(f, "box", p + Vector3(0, 0.6, 0), Color(0.95, 0.94, 0.9), Vector3(w + 0.04, 0.45, 1.14), yaw)
		_m(f, "Table_Large", p, yaw, Vector3(w / 2.84, 0.95, 1.0))
		top = 0.86
	else:
		_m(f, "Table_Large", p, yaw, Vector3(w / 2.84, 1.0, 1.0))
	for k in int(w * 2.5):
		var o := Vector3(rng.randf_range(-w * 0.45, w * 0.45), top, rng.randf_range(-0.38, 0.38))
		var q := _o(p, yaw, o)
		match rng.randi() % 6:
			0: _m(f, "Table_Plate", q, rng.randf() * TAU, 1.0)
			1:
				_m(f, "Table_Plate", q, rng.randf() * TAU, 1.0)
				_b(f, "ball", q + Vector3(0, 0.08, 0), _pick(VEG), Vector3.ONE * 0.18)
			2: _m(f, "Bottle_1", q, rng.randf() * TAU, 0.8, _pick([Color(0.6, 0.95, 0.7), Color(1.0, 0.8, 0.6), Color(1.0, 0.5, 0.55)]))
			3: _b(f, "ball", q + Vector3(0, 0.08, 0), Color(0.85, 0.65, 0.35), Vector3(0.35, 0.16, 0.22), yaw)
			4: _m(f, "Mug", q, rng.randf() * TAU, 1.2)
			5: _m(f, "Pot_1", q, rng.randf() * TAU, 1.0)
	# chairs round it, facing in
	for s in [-1.0, 1.0]:
		for k in 2:
			var o2 := Vector3(-w * 0.25 + k * w * 0.5, 0, s * 0.95)
			_m(f, "Chair_1", _o(p, yaw, o2), yaw + (PI if s > 0 else 0.0) + rng.randf_range(-0.12, 0.12), 1.0, GOLD.lightened(0.3) if what == "party" else Color.WHITE)
	if what == "party":
		_b(f, "cyl", p + Vector3(0, 1.1, 0), GOLD, Vector3(0.08, 0.5, 0.08))
		_b(f, "ball", p + Vector3(0, 1.4, 0), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.12, 0.0, 3.0)


func _sacks(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "sacks"
	if not _take(f, p, Vector3(1.6, 0.9, 1.6), yaw, false):
		return
	for i in 4:
		var q := p + Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.45, 0.45))
		if i == 3:  # one lying across the others
			_m(f, "Bag", p + Vector3(0, 0.5, 0), rng.randf() * TAU, 0.9, Color.WHITE, PI * 0.45)
		else:
			_m(f, "Bag", q, rng.randf() * TAU, rng.randf_range(0.9, 1.1), Color.WHITE.lerp(Color(0.85, 0.8, 0.7), rng.randf()))


func _barrels(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "barrels"
	var n := 1 + rng.randi() % 4
	if not _take(f, p, Vector3(2.0, 1.1 * (2 if n == 4 else 1), 2.0), yaw, true):
		return
	for i in n:
		var q := p + (Vector3(cos(yaw + i * 2.1), 0, sin(yaw + i * 2.1)) * 0.55 if n > 1 and i < 3 else Vector3.ZERO)
		if i == 3:
			q = p + Vector3(0, 1.04, 0)
		var kind := "Barrel_Apples" if rng.randf() < 0.15 and i < 3 else "Barrel"
		_m(f, kind, q, rng.randf() * TAU, Vector3(1.25, 1.15, 1.25))


func _veg_crates(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "veg_crates"
	if not _take(f, p, Vector3(2.2, 0.9, 1.0), yaw, false):
		return
	for k in 2:
		var q := _o(p, yaw, Vector3(-0.55 + k * 1.1, 0, 0))
		_m(f, _pick(["FarmCrate_Apple", "FarmCrate_Carrot"]), q, yaw + rng.randf_range(-0.1, 0.1), 1.45)
		if rng.randf() < 0.4:
			_m(f, _pick(["FarmCrate_Empty", "FarmCrate_Apple"]), q + Vector3(0, 0.34, 0), yaw + rng.randf_range(-0.3, 0.3), 1.4)


func _chopping(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "chopping"
	if not _take(f, p, Vector3(1.2, 1.2, 1.2), yaw, true):
		return
	_b(f, "cyl", p + Vector3(0, 0.45, 0), Color(0.55, 0.38, 0.22), Vector3(0.9, 0.9, 0.9))
	_b(f, "box", p + Vector3(0.1, 0.95, 0), Color(0.8, 0.82, 0.85), Vector3(0.35, 0.18, 0.03), yaw)
	_b(f, "ball", p + Vector3(-0.2, 0.98, 0.15), _pick(VEG), Vector3.ONE * 0.2)
	_b(f, "cyl", p + Vector3(0.9, 0.3, 0.3), Color(0.5, 0.45, 0.4), Vector3(0.5, 0.6, 0.5))


func _pots(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "pots"
	if not _take(f, p, Vector3(1.6, 1.3, 1.6), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.35, 0), Color(0.22, 0.22, 0.24), Vector3(1.4, 0.7, 1.0), yaw)
	_b(f, "box", p + Vector3(0, 0.72, 0), Color(1.0, 0.45, 0.15), Vector3(1.2, 0.04, 0.8), yaw, 2.0)
	_m(f, "Cauldron", _o(p, yaw, Vector3(-0.3, 0.72, 0)), rng.randf() * TAU, 0.62)
	_m(f, "Pot_1", _o(p, yaw, Vector3(0.38, 0.72, 0)), rng.randf() * TAU, 1.3)


func _desk(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "desk"
	if not _take(f, p, Vector3(2.4, 1.4, 1.8), yaw, true):
		return
	_m(f, "Table_Large", p, yaw, Vector3(0.7, 1.1, 0.92))
	_b(f, "box", p + Vector3(0, 0.915, 0), Color(0.2, 0.4, 0.25), Vector3(1.6, 0.02, 0.7), yaw)
	for k in 4:
		_b(f, "box", _o(p, yaw, Vector3(rng.randf_range(-0.7, 0.7), 0.935, rng.randf_range(-0.3, 0.3))), Color(0.95, 0.92, 0.82), Vector3(0.3, 0.01, 0.4), yaw + rng.randf_range(-0.4, 0.4))
	_b(f, "cyl", _o(p, yaw, Vector3(0.7, 1.05, -0.2)), Color(0.95, 0.92, 0.85), Vector3(0.06, 0.25, 0.06))
	_b(f, "ball", _o(p, yaw, Vector3(0.7, 1.22, -0.2)), Color(1.0, 0.8, 0.4), Vector3.ONE * 0.07, 0.0, 3.0)
	_m(f, _pick(["Book_Stack_1", "Book_Stack_2"]), _o(p, yaw, Vector3(-0.55, 0.92, 0.15)), yaw + rng.randf_range(-0.4, 0.4), 1.3)
	_m(f, "Chair_1", _o(p, yaw, Vector3(0, 0, 0.8)), yaw + PI, 1.0)


func _armchairs(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "armchairs"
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
	cur_kind = "globe"
	if not _take(f, p, Vector3(1.0, 1.7, 1.0), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 0.4, 0), _wood(), Vector3(0.5, 0.8, 0.5))
	_b(f, "ball", p + Vector3(0, 1.2, 0), Color(0.3, 0.5, 0.75), Vector3.ONE * 0.75)
	_b(f, "ball", p + Vector3(0.15, 1.3, -0.2), Color(0.4, 0.65, 0.35), Vector3(0.35, 0.3, 0.35))
	_b(f, "ring", p + Vector3(0, 1.2, 0), GOLD, Vector3(0.9, 0.9, 0.9), 0.0, 0.0, PI * 0.5)


func _book_piles(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "book_piles"
	if not _take(f, p, Vector3(1.2, 0.8, 1.2), yaw, false):
		return
	for s in 2:
		var q := _o(p, yaw, Vector3(s * 0.6 - 0.3, 0, 0))
		for k in rng.randi_range(1, 3):
			_m(f, _pick(["Book_Stack_1", "Book_Stack_2"]), q + Vector3(0, k * 0.27, 0), yaw + rng.randf_range(-0.5, 0.5), 1.35)


func _rug(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "rug"
	if not _take(f, p, Vector3(3.0, 0.1, 2.0), yaw, false):
		return
	var c: Color = _pick(CLOTHS)
	_b(f, "box", p + Vector3(0, 0.02, 0), c, Vector3(3.0, 0.02, 2.0), yaw)
	_b(f, "box", p + Vector3(0, 0.03, 0), c.lightened(0.3), Vector3(2.4, 0.02, 1.4), yaw)
	_b(f, "box", p + Vector3(0, 0.04, 0), GOLD, Vector3(1.0, 0.02, 0.6), yaw)


func _candelabra(f: String, p: Vector3) -> void:
	cur_kind = "candelabra"
	if not _take(f, p, Vector3(0.8, 2.4, 0.8), 0.0, true):
		return
	_m(f, "CandleStick_Stand", p, rng.randf() * TAU, Vector3(1.1, 1.65, 1.1), GOLD.lightened(0.4))
	_b(f, "ball", p + Vector3(0, 2.05, 0), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.16, 0.0, 3.0)


func _bench(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "bench"
	if not _take(f, p, Vector3(2.2, 1.0, 0.8), yaw, true):
		return
	var col := Color.WHITE if f != "roofs" else Color(1.3, 1.3, 1.3)
	_m(f, "Bench", p, yaw, Vector3(0.75, 0.9, 1.0), col)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.75, 0.24)), _wood() if f != "roofs" else Color(0.9, 0.88, 0.84), Vector3(2.0, 0.42, 0.06), yaw)


func _easel(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "easel"
	if not _take(f, p, Vector3(1.2, 2.2, 1.0), yaw, true):
		return
	_b(f, "box", _o(p, yaw, Vector3(0, 1.0, 0.2)), _wood(), Vector3(0.08, 2.0, 0.08), yaw, 0.0, 0.0)
	_b(f, "box", _o(p, yaw, Vector3(-0.4, 0.9, 0)), _wood(), Vector3(0.06, 1.8, 0.06), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0.4, 0.9, 0)), _wood(), Vector3(0.06, 1.8, 0.06), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 1.4, -0.05)), GOLD, Vector3(1.0, 0.8, 0.05), yaw)
	_b(f, "box", _o(p, yaw, Vector3(0, 1.4, -0.08)), _pick(CLOTHS), Vector3(0.85, 0.65, 0.02), yaw, 0.35)


func _armour(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "armour"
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
	cur_kind = "kegs"
	if not _take(f, p, Vector3(1.8, 1.4, 1.8), 0.0, true):
		return
	for i in 6:
		var row := 0 if i < 3 else (1 if i < 5 else 2)
		var k := i if i < 3 else (i - 3 if i < 5 else 0)
		var n := 3 - row
		var x := (k - (n - 1) * 0.5) * 0.55
		# lying on its side: the barrel's height runs along x
		_m(f, "Barrel", p + Vector3(x - 0.0, 0.26 + row * 0.45, -0.4), PI * 0.5, Vector3(0.74, 0.95, 0.74), Color(0.8, 1.0, 0.85), PI * 0.5)
	_b(f, "box", p + Vector3(0, 0.45, 0.5), Color(0.6, 1.0, 0.7), Vector3(0.2, 0.2, 0.02), 0.0, 1.2)


func _lantern_post(f: String, p: Vector3) -> void:
	if not modern:
		_lantern_post_old(f, p)
		return
	cur_kind = "lantern_post"
	if not _take(f, p, Vector3(0.5, 2.6, 0.5), 0.0, true):
		return
	# a slim bollard light
	_b(f, "cyl", p + Vector3(0, 0.55, 0), Color(0.3, 0.31, 0.33), Vector3(0.22, 1.1, 0.22))
	_b(f, "cyl", p + Vector3(0, 1.15, 0), Color(0.95, 0.97, 1.0), Vector3(0.2, 0.14, 0.2), 0.0, 3.0)


func _hedge(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "hedge"
	var w := rng.randf_range(2.4, 4.0)
	if not _take(f, p, Vector3(w, 1.3, 1.0), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.6, 0), Color(0.18, 0.4, 0.2), Vector3(w, 1.2, 0.9), yaw)
	_b(f, "box", p + Vector3(0, 1.22, 0), Color(0.22, 0.48, 0.24), Vector3(w - 0.1, 0.06, 0.8), yaw)
	for k in 4:
		_b(f, "ball", _o(p, yaw, Vector3(rng.randf_range(-w * 0.45, w * 0.45), rng.randf_range(0.3, 1.1), -0.46)), _pick(FLOWERS), Vector3.ONE * 0.14)


func _topiary(f: String, p: Vector3) -> void:
	cur_kind = "topiary"
	if not _take(f, p, Vector3(1.2, 2.6, 1.2), 0.0, true):
		return
	_b(f, "box", p + Vector3(0, 0.35, 0), Color(0.75, 0.72, 0.66), Vector3(0.9, 0.7, 0.9))
	if rng.randf() < 0.5:
		_b(f, "cone", p + Vector3(0, 1.6, 0), Color(0.18, 0.42, 0.22), Vector3(1.1, 1.8, 1.1))
	else:
		_b(f, "ball", p + Vector3(0, 1.2, 0), Color(0.2, 0.45, 0.22), Vector3.ONE * 1.0)
		_b(f, "ball", p + Vector3(0, 2.0, 0), Color(0.2, 0.45, 0.22), Vector3.ONE * 0.65)


func _flowerbed(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "flowerbed"
	if not _take(f, p, Vector3(2.6, 0.6, 1.4), yaw, false):
		return
	_b(f, "box", p + Vector3(0, 0.15, 0), Color(0.36, 0.26, 0.18), Vector3(2.4, 0.3, 1.2), yaw)
	_b(f, "box", p + Vector3(0, 0.2, 0), Color(0.7, 0.68, 0.62), Vector3(2.6, 0.2, 1.4), yaw)
	for k in 12:
		var q := _o(p, yaw, Vector3(rng.randf_range(-1.1, 1.1), 0.0, rng.randf_range(-0.5, 0.5)))
		_b(f, "box", q + Vector3(0, 0.38, 0), Color(0.25, 0.5, 0.25), Vector3(0.04, 0.3, 0.04))
		_b(f, "ball", q + Vector3(0, 0.55, 0), _pick(FLOWERS), Vector3.ONE * 0.16)


func _lamp_post(f: String, p: Vector3) -> void:
	if not modern:
		_lamp_post_old(f, p)
		return
	cur_kind = "lamp_post"
	if not _take(f, p, Vector3(0.6, 3.4, 0.6), 0.0, true):
		return
	# a modern street light: a pole and a flat LED head
	_b(f, "cyl", p + Vector3(0, 1.6, 0), Color(0.3, 0.31, 0.33), Vector3(0.12, 3.2, 0.12))
	_b(f, "box", p + Vector3(0, 3.25, 0), Color(0.3, 0.31, 0.33), Vector3(0.9, 0.1, 0.3))
	_b(f, "box", p + Vector3(0, 3.18, 0), Color(0.95, 0.97, 1.0), Vector3(0.7, 0.04, 0.24), 0.0, 3.0)


func _urn(f: String, p: Vector3) -> void:
	cur_kind = "urn"
	if not _take(f, p, Vector3(1.0, 1.8, 1.0), 0.0, true):
		return
	_b(f, "box", p + Vector3(0, 0.4, 0), Color(0.8, 0.78, 0.72), Vector3(0.8, 0.8, 0.8))
	_b(f, "cyl", p + Vector3(0, 1.05, 0), Color(0.8, 0.78, 0.72), Vector3(0.7, 0.5, 0.7))
	for k in 6:
		_b(f, "ball", p + Vector3(rng.randf_range(-0.3, 0.3), 1.4 + rng.randf() * 0.3, rng.randf_range(-0.3, 0.3)), _pick(FLOWERS + [Color(0.25, 0.5, 0.25)]), Vector3.ONE * 0.25)


func _birdbath(f: String, p: Vector3) -> void:
	cur_kind = "birdbath"
	if not _take(f, p, Vector3(1.0, 1.3, 1.0), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 0.5, 0), Color(0.78, 0.76, 0.72), Vector3(0.25, 1.0, 0.25))
	_b(f, "cyl", p + Vector3(0, 1.05, 0), Color(0.78, 0.76, 0.72), Vector3(1.0, 0.12, 1.0))
	_b(f, "cyl", p + Vector3(0, 1.1, 0), Color(0.4, 0.6, 0.75), Vector3(0.85, 0.04, 0.85), 0.0, 0.5)
	L.folk(f, "bird", p + Vector3(0.4, 1.12, 0), rng.randf() * TAU, HOP, 0.0, 1.0)


func _arch(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "arch"
	if not _take(f, p, Vector3(2.6, 3.0, 0.6), yaw, false):
		return
	for s in [-1.1, 1.1]:
		_b(f, "box", _o(p, yaw, Vector3(s, 1.3, 0)), Color(0.95, 0.95, 0.92), Vector3(0.12, 2.6, 0.12), yaw)
	_b(f, "ring", p + Vector3(0, 2.6, 0), Color(0.22, 0.48, 0.24), Vector3(2.4, 1.4, 1.2), yaw + PI * 0.5, 0.0, PI * 0.5)
	for k in 10:
		var a := PI * k / 9.0
		_b(f, "ball", _o(p, yaw, Vector3(cos(a) * 1.15, 2.6 + sin(a) * 0.6, 0)), _pick(FLOWERS), Vector3.ONE * 0.2)


func _wheelbarrow(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "wheelbarrow"
	if not _take(f, p, Vector3(1.8, 0.9, 0.9), yaw, false):
		return
	_b(f, "box", p + Vector3(0, 0.5, 0), Color(0.55, 0.38, 0.22), Vector3(1.0, 0.35, 0.7), yaw, 0.0, 0.1)
	_b(f, "cyl", _o(p, yaw, Vector3(0.65, 0.22, 0)), Color(0.25, 0.22, 0.2), Vector3(0.44, 0.08, 0.44), yaw, 0.0, PI * 0.5)
	for s in [-0.25, 0.25]:
		_b(f, "box", _o(p, yaw, Vector3(-0.8, 0.45, s)), Color(0.4, 0.3, 0.2), Vector3(0.7, 0.05, 0.05), yaw)
	for k in 4:
		_b(f, "ball", _o(p, yaw, Vector3(rng.randf_range(-0.3, 0.3), 0.72, rng.randf_range(-0.2, 0.2))), _pick(VEG + [Color(0.36, 0.26, 0.18)]), Vector3.ONE * 0.25)


func _fruit_tree(f: String, p: Vector3) -> void:
	cur_kind = "fruit_tree"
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
	cur_kind = "apple_baskets"
	if not _take(f, p, Vector3(1.8, 0.8, 1.0), yaw, false):
		return
	for k in 3:
		var q := _o(p, yaw, Vector3(-0.6 + k * 0.6, 0, rng.randf_range(-0.2, 0.2)))
		_b(f, "cyl", q + Vector3(0, 0.22, 0), Color(0.7, 0.55, 0.32), Vector3(0.5, 0.44, 0.5))
		var c: Color = _pick([Color(0.9, 0.15, 0.15), Color(0.95, 0.75, 0.2), Color(0.5, 0.75, 0.25)])
		for j in 4:
			_b(f, "ball", q + Vector3(rng.randf_range(-0.12, 0.12), 0.47, rng.randf_range(-0.12, 0.12)), c, Vector3.ONE * 0.16)


func _ladder(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "ladder"
	if not _take(f, p, Vector3(0.8, 3.0, 1.4), yaw, false):
		return
	for s in [-0.25, 0.25]:
		_b(f, "box", _o(p, yaw, Vector3(s, 1.4, 0)), _wood(), Vector3(0.06, 3.0, 0.06), yaw, 0.0, 0.0)
	for k in 7:
		_b(f, "box", _o(p, yaw, Vector3(0, 0.3 + k * 0.4, 0)), _wood(), Vector3(0.5, 0.04, 0.04), yaw)


func _hay(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "hay"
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
	cur_kind = "trough"
	if not _take(f, p, Vector3(2.6, 0.8, 1.0), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.35, 0), _wood(), Vector3(2.4, 0.7, 0.8), yaw)
	_b(f, "box", p + Vector3(0, 0.62, 0), Color(0.35, 0.55, 0.65), Vector3(2.2, 0.04, 0.6), yaw, 0.5)
	_b(f, "cyl", _o(p, yaw, Vector3(1.6, 0.3, 0)), Color(0.5, 0.45, 0.4), Vector3(0.5, 0.6, 0.5))


## A parked car or a delivery van (the palace is present-day: no carts).
func _cart(f: String, p: Vector3, yaw: float) -> void:
	if not modern:
		_cart_old(f, p, yaw)
		return
	cur_kind = "cart"
	if not _take(f, p, Vector3(1.8, 1.8, 3.2), yaw, true):
		return
	var paint: Color = _pick([Color(0.1, 0.1, 0.12), Color(0.85, 0.86, 0.88), Color(0.2, 0.3, 0.5), Color(0.55, 0.1, 0.12), Color(0.25, 0.4, 0.3), Color(0.6, 0.6, 0.62)])
	var glass := Color(0.15, 0.2, 0.26)
	var van := rng.randf() < 0.35
	if van:
		_b(f, "box", p + Vector3(0, 1.05, 0), paint, Vector3(1.6, 1.5, 3.1), yaw)
		_b(f, "box", _o(p, yaw, Vector3(0, 1.35, -1.56)), glass, Vector3(1.4, 0.6, 0.04), yaw)
	else:
		_b(f, "box", p + Vector3(0, 0.6, 0), paint, Vector3(1.6, 0.6, 3.1), yaw)
		_b(f, "box", _o(p, yaw, Vector3(0, 1.12, 0.15)), paint, Vector3(1.4, 0.5, 1.6), yaw)
		_b(f, "box", _o(p, yaw, Vector3(0, 1.12, 0.15)), glass, Vector3(1.44, 0.4, 1.5), yaw)
	for s2 in [Vector3(-0.8, 0.32, -1.0), Vector3(0.8, 0.32, -1.0), Vector3(-0.8, 0.32, 1.0), Vector3(0.8, 0.32, 1.0)]:
		_b(f, "cyl", _o(p, yaw, s2), Color(0.08, 0.08, 0.09), Vector3(0.62, 0.22, 0.62), yaw, 0.0, PI * 0.5)
	for x in [-0.55, 0.55]:
		_b(f, "box", _o(p, yaw, Vector3(x, 0.7, -1.56)), Color(1.0, 0.97, 0.85), Vector3(0.3, 0.12, 0.04), yaw, 1.2)
		_b(f, "box", _o(p, yaw, Vector3(x, 0.7, 1.56)), Color(1.0, 0.15, 0.1), Vector3(0.3, 0.12, 0.04), yaw, 1.2)


func _fence(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "fence"
	if not _take(f, p, Vector3(4.0, 1.2, 0.3), yaw, true):
		return
	for k in 5:
		_b(f, "box", _o(p, yaw, Vector3(-2.0 + k, 0.55, 0)), _wood(), Vector3(0.1, 1.1, 0.1), yaw)
	for y in [0.4, 0.85]:
		_b(f, "box", _o(p, yaw, Vector3(0, y, 0)), _wood(), Vector3(4.0, 0.1, 0.06), yaw)


func _saddle_rack(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "saddle_rack"
	if not _take(f, p, Vector3(2.0, 1.4, 0.8), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 0.9, 0), _wood(), Vector3(2.0, 0.1, 0.2), yaw)
	for s in [-0.9, 0.9]:
		_b(f, "box", _o(p, yaw, Vector3(s, 0.45, 0)), _wood(), Vector3(0.1, 0.9, 0.5), yaw)
	for s in [-0.5, 0.5]:
		_b(f, "ball", _o(p, yaw, Vector3(s, 1.05, 0)), _pick([Color(0.45, 0.25, 0.12), Color(0.3, 0.18, 0.1)]), Vector3(0.6, 0.3, 0.7), yaw)
		_b(f, "box", _o(p, yaw, Vector3(s, 0.75, 0.32)), _pick(CLOTHS), Vector3(0.5, 0.5, 0.03), yaw)


func _veg_row(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "veg_row"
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
	cur_kind = "scarecrow"
	if not _take(f, p, Vector3(1.4, 2.4, 0.6), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 1.0, 0), _wood(), Vector3(0.08, 2.0, 0.08), yaw)
	_b(f, "box", p + Vector3(0, 1.6, 0), _wood(), Vector3(1.4, 0.08, 0.08), yaw)
	_b(f, "box", p + Vector3(0, 1.4, 0), _pick(CLOTHS), Vector3(0.7, 0.7, 0.3), yaw)
	_b(f, "ball", p + Vector3(0, 2.05, 0), Color(0.9, 0.8, 0.55), Vector3.ONE * 0.4)
	_b(f, "cone", p + Vector3(0, 2.35, 0), Color(0.8, 0.65, 0.3), Vector3(0.7, 0.35, 0.7))
	L.folk(f, "bird", p + Vector3(0.6, 1.66, 0), yaw, HOP, 0.0, 1.0)


func _compost(f: String, p: Vector3) -> void:
	cur_kind = "compost"
	if not _take(f, p, Vector3(1.8, 1.0, 1.8), 0.0, true):
		return
	_b(f, "box", p + Vector3(0, 0.45, 0), _wood(), Vector3(1.6, 0.9, 1.6))
	_b(f, "ball", p + Vector3(0, 0.85, 0), Color(0.3, 0.22, 0.12), Vector3(1.4, 0.5, 1.4))


func _laundry(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "laundry"
	if not _take(f, p, Vector3(4.4, 2.4, 0.6), yaw, false):
		return
	for s in [-2.0, 2.0]:
		_b(f, "box", _o(p, yaw, Vector3(s, 1.2, 0)), Color(0.4, 0.3, 0.2), Vector3(0.1, 2.4, 0.1), yaw)
	_b(f, "box", p + Vector3(0, 2.3, 0), Color(0.85, 0.85, 0.8), Vector3(4.0, 0.03, 0.03), yaw)
	for k in 6:
		_b(f, "box", _o(p, yaw, Vector3(-1.7 + k * 0.68, 1.9, 0)), _pick(CLOTHS + [Color(0.95, 0.95, 0.92)]), Vector3(0.55, rng.randf_range(0.5, 0.9), 0.03), yaw)


func _wash_tubs(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "wash_tubs"
	if not _take(f, p, Vector3(2.0, 0.8, 1.2), yaw, false):
		return
	for k in 2:
		var q := _o(p, yaw, Vector3(-0.55 + k * 1.1, 0, 0))
		_m(f, "Bucket_Wooden_1", q, rng.randf() * TAU, Vector3(2.1, 2.0, 2.1))
		_b(f, "cyl", q + Vector3(0, 0.5, 0), Color(0.75, 0.85, 0.9), Vector3(0.8, 0.03, 0.8), 0.0, 0.4)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.5, 0.55)), Color(0.6, 0.6, 0.62), Vector3(0.5, 0.7, 0.04), yaw, 0.0, 0.3)


func _baskets(f: String, p: Vector3) -> void:
	cur_kind = "baskets"
	if not _take(f, p, Vector3(1.4, 0.7, 1.4), 0.0, false):
		return
	for k in 3:
		var q := p + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		_b(f, "cyl", q + Vector3(0, 0.2, 0), Color(0.7, 0.55, 0.32), Vector3(0.6, 0.4, 0.45))
		_b(f, "box", q + Vector3(0, 0.42, 0), _pick(CLOTHS + [Color(0.95, 0.95, 0.92)]), Vector3(0.5, 0.1, 0.38), rng.randf())


func _woodpile(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "woodpile"
	if not _take(f, p, Vector3(2.4, 1.2, 1.0), yaw, true):
		return
	for row in 3:
		for k in 5 - row:
			_b(f, "cyl", _o(p, yaw, Vector3(0, 0.18 + row * 0.32, -0.65 + k * 0.33 + row * 0.16)), Color(0.5, 0.36, 0.22), Vector3(0.3, 2.2, 0.3), yaw, 0.0, PI * 0.5)
	_b(f, "box", _o(p, yaw, Vector3(0.8, 0.35, 0.8)), Color(0.45, 0.32, 0.2), Vector3(0.5, 0.7, 0.5), yaw)


func _stall(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "stall"
	if not _take(f, p, Vector3(3.2, 2.8, 2.4), yaw, true):
		return
	var cloth: Color = _pick(CLOTHS)
	if not modern:
		_m(f, "Stall_Empty", p, yaw + PI, Vector3(1.6, 1.0, 1.3), Color.WHITE.lerp(cloth.lightened(0.3), 0.35))
	else:
		# a white pop-up marquee over a clothed table (present-day: no wooden stalls)
		for s2 in [Vector3(-1.5, 0, -1.1), Vector3(1.5, 0, -1.1), Vector3(-1.5, 0, 1.1), Vector3(1.5, 0, 1.1)]:
			_b(f, "box", _o(p, yaw, s2 + Vector3(0, 1.2, 0)), Color(0.8, 0.81, 0.83), Vector3(0.06, 2.4, 0.06), yaw)
		_b(f, "box", p + Vector3(0, 2.45, 0), Color(0.96, 0.96, 0.95), Vector3(3.2, 0.12, 2.4), yaw)
		_b(f, "box", p + Vector3(0, 2.75, 0), Color(0.96, 0.96, 0.95), Vector3(2.2, 0.5, 1.6), yaw)
		_b(f, "box", p + Vector3(0, 2.32, 0), cloth, Vector3(3.22, 0.2, 2.42), yaw)
		_b(f, "box", _o(p, yaw, Vector3(0, 0.42, -0.2)), Color.WHITE.lerp(cloth.lightened(0.3), 0.35), Vector3(2.6, 0.84, 0.9), yaw)
	var goods := rng.randi() % 4
	for k in 10:
		var q := _o(p, yaw, Vector3(rng.randf_range(-1.2, 1.2), 0.84, rng.randf_range(-0.4, 0.4)))
		match goods:
			0: _b(f, "ball", q + Vector3(0, 0.1, 0), _pick(VEG), Vector3.ONE * 0.22)
			1: _b(f, "box", q + Vector3(0, 0.06, 0), _pick(CLOTHS), Vector3(0.4, 0.12, 0.3), rng.randf())
			2: _m(f, "Bottle_1", q, rng.randf() * TAU, 0.9, _pick([Color(0.6, 0.95, 0.7), Color(1.0, 0.8, 0.6), Color(1.0, 0.5, 0.55)]))
			3: _m(f, _pick(["Pot_1", "Mug", "Vase_4"]), q, rng.randf() * TAU, 0.8)
	_b(f, "ball", _o(p, yaw, Vector3(1.2, 2.2, -0.6)), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.2, 0.0, 3.0)
	if not L.defer_walks:
		L.folk(f, "porter", _o(p, yaw, Vector3(0, 0, 1.0)), yaw + PI, CHAT, 0.0, rng.randf_range(0.8, 1.3))


func _dummy(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "dummy"
	if not _take(f, p, Vector3(1.0, 2.0, 1.0), yaw, true):
		return
	_m(f, "Dummy", p, yaw, 1.05)


func _target(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "target"
	if not _take(f, p, Vector3(1.4, 2.0, 0.8), yaw, true):
		return
	for s in [-0.4, 0.4]:
		_b(f, "box", _o(p, yaw, Vector3(s, 0.7, 0.2)), _wood(), Vector3(0.08, 1.4, 0.08), yaw, 0.0, 0.0)
	_b(f, "cyl", p + Vector3(0, 1.3, 0), Color(0.95, 0.94, 0.9), Vector3(1.1, 0.1, 1.1), yaw, 0.0, PI * 0.5)
	_b(f, "cyl", _o(p, yaw, Vector3(0, 1.3, -0.04)), Color(0.85, 0.15, 0.15), Vector3(0.7, 0.04, 0.7), yaw, 0.0, PI * 0.5)
	_b(f, "cyl", _o(p, yaw, Vector3(0, 1.3, -0.07)), GOLD, Vector3(0.3, 0.04, 0.3), yaw, 0.0, PI * 0.5)


func _weapon_rack(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "weapon_rack"
	if not _take(f, p, Vector3(2.2, 2.2, 0.8), yaw, true):
		return
	_m(f, "WeaponStand", p, yaw, Vector3(1.4, 1.45, 0.85))
	_m(f, "Shield_Wooden", _o(p, yaw, Vector3(1.3, 0.42, 0)), yaw + PI * 0.5, 1.3, Color.WHITE, -0.25)


func _tent(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "tent"
	if not _take(f, p, Vector3(3.2, 2.4, 3.4), yaw, true):
		return
	var c: Color = _pick([Color(0.9, 0.88, 0.8), Color(0.75, 0.7, 0.55), Color(0.62, 0.2, 0.22)])
	_b(f, "cone", p + Vector3(0, 1.2, 0), c, Vector3(3.2, 2.4, 3.2), yaw + PI * 0.25)
	_b(f, "box", _o(p, yaw, Vector3(0, 0.6, -1.15)), Color(0.15, 0.12, 0.1), Vector3(0.8, 1.2, 0.05), yaw)
	_b(f, "box", p + Vector3(0, 2.7, 0), _pick(CLOTHS), Vector3(0.5, 0.3, 0.02), yaw)


func _campfire(f: String, p: Vector3) -> void:
	cur_kind = "campfire"
	if not _take(f, p, Vector3(2.0, 1.0, 2.0), 0.0, false):
		return
	for k in 8:
		var a := TAU * k / 8.0
		_b(f, "ball", p + Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), Color(0.45, 0.43, 0.42), Vector3(0.3, 0.2, 0.3))
	_b(f, "cone", p + Vector3(0, 0.35, 0), Color(1.0, 0.55, 0.15), Vector3(0.5, 0.7, 0.5), 0.0, 3.0)
	for k in (0 if no_soldiers else 3):  # other chapters: real soldiers only, no pretend ones
		var a := TAU * k / 3.0
		var q := p + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5)
		_b(f, "cyl", q + Vector3(0, 0.2, 0), Color(0.4, 0.28, 0.16), Vector3(0.35, 0.4, 0.35))  # a log to sit on
		L.folk(f, "soldier", q + Vector3(0, -0.02, 0), L._yaw_to(p - q), SIT, [0.0, 2.0, 4.0][k], 0.8)


func _signpost(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "signpost"
	if not _take(f, p, Vector3(1.4, 2.6, 0.4), yaw, true):
		return
	_b(f, "box", p + Vector3(0, 1.2, 0), _wood(), Vector3(0.12, 2.4, 0.12))
	for k in 3:
		_b(f, "box", p + Vector3(0, 1.6 + k * 0.32, 0), Color(0.85, 0.78, 0.6), Vector3(1.2, 0.24, 0.05), yaw + k * 0.7)


# ---------- folk at work ----------

const WORK := 7
const SIT := 8
const WANDER := 9
const SCRUB := 0
const CHOP := 1
const REACH := 2
const STIR := 3
const BEND := 4
const SWEEP := 5
const WRITE := 6
const ADMIRE := 7
const AIM := 8
const BECKON := 9
const GRAZE := 10
const IDLE := 11
const CLIP := 12
const PLAY := 15

## What people do at each kind of thing, by area: [look, job, weight].
const JOBS := {
	"kitchen": {"table": [["cook", SCRUB, 2], ["cook", CHOP, 2], ["maid", SCRUB, 1]], "chopping": [["cook", CHOP, 1]], "pots": [["cook", STIR, 1]],
		"sacks": [["porter", BEND, 1], ["maid", BEND, 1]], "barrels": [["porter", BEND, 1]], "veg_crates": [["cook", BEND, 1], ["maid", BEND, 1]],
		"shelves": [["maid", REACH, 1], ["cook", REACH, 1]], "dresser": [["maid", REACH, 1], ["maid", SCRUB, 1]]},
	"study": {"shelves": [["scribe", REACH, 1], ["maid", REACH, 1]], "globe": [["suit", ADMIRE, 1], ["scribe", ADMIRE, 1]],
		"book_piles": [["maid", BEND, 1], ["scribe", BEND, 1]], "rug": [["maid", SWEEP, 1]], "palm": [["maid", REACH, 1]]},
	"hall": {"side_table": [["footman", STIR, 1], ["maid", SCRUB, 1]], "candelabra": [["footman", REACH, 1]], "palm": [["maid", REACH, 1]]},
	"gallery": {"pedestal": [["gown", ADMIRE, 2], ["suit", ADMIRE, 2], ["maid", REACH, 1]], "easel": [["gown", ADMIRE, 1], ["suit", ADMIRE, 1], ["scribe", WRITE, 1]],
		"armour": [["maid", SCRUB, 1], ["suit", ADMIRE, 1]], "cabinet": [["maid", REACH, 1], ["gown", ADMIRE, 1]], "rug": [["maid", SWEEP, 1]]},
	"cellar": {"barrels": [["porter", BEND, 1], ["porter", SCRUB, 1]], "crates": [["porter", BEND, 1]], "sacks": [["porter", BEND, 1]], "kegs": [["porter", STIR, 1]], "shelves": [["porter", REACH, 1]]},
	"garden": {"hedge": [["gardener", CLIP, 1]], "topiary": [["gardener", CLIP, 1]], "flowerbed": [["gardener", BEND, 2], ["gown", ADMIRE, 1]], "urn": [["gown", ADMIRE, 1], ["suit", ADMIRE, 1]],
		"birdbath": [["gown", ADMIRE, 1], ["kid", PLAY, 1]], "arch": [["gown", ADMIRE, 1], ["suit", ADMIRE, 1]], "wheelbarrow": [["gardener", BEND, 1]]},
	"orchard": {"fruit_tree": [["gardener", REACH, 2], ["towna", REACH, 1]], "apple_baskets": [["gardener", BEND, 1], ["towna", BEND, 1]], "ladder": [["gardener", REACH, 1]],
		"wheelbarrow": [["gardener", BEND, 1]], "flowerbed": [["gardener", BEND, 1]]},
	"stable": {"hay": [["groom", CHOP, 2]], "trough": [["groom", SCRUB, 1]], "cart": [["porter", BEND, 1], ["groom", REACH, 1]], "barrels": [["porter", BEND, 1]],
		"saddle_rack": [["groom", SCRUB, 1]], "crates": [["porter", BEND, 1]], "fence": [["towns", ADMIRE, 1]]},
	"veg": {"veg_row": [["gardener", CHOP, 1], ["gardener", BEND, 2], ["towna", BEND, 1]], "wheelbarrow": [["gardener", BEND, 1]], "veg_crates": [["towna", BEND, 1]], "compost": [["gardener", CHOP, 1]]},
	"drying": {"laundry": [["maid", REACH, 2], ["towna", REACH, 1]], "wash_tubs": [["maid", SCRUB, 2], ["towna", SCRUB, 1]], "baskets": [["maid", BEND, 1]]},
	"yard": {"crates": [["porter", BEND, 1]], "barrels": [["porter", BEND, 1]], "cart": [["porter", BEND, 1]], "hay": [["groom", CHOP, 1]], "woodpile": [["porter", CHOP, 2], ["towns", CHOP, 1]], "sacks": [["porter", BEND, 1]]},
	"market": {"barrels": [["towns", BEND, 1]], "cart": [["porter", BEND, 1]], "crates": [["towns", BEND, 1]], "veg_crates": [["towna", BEND, 1]]},
	"training": {"dummy": [["soldier", CHOP, 1]], "target": [["soldier", AIM, 1]], "weapon_rack": [["soldier", SCRUB, 1]], "barrels": [["soldier", BEND, 1]], "hay": [["soldier", CHOP, 1]]},
	"road": {"cart": [["towns", BEND, 1], ["porter", BEND, 1]], "fence": [["towns", ADMIRE, 1]], "crates": [["porter", BEND, 1]], "signpost": [["towns", ADMIRE, 1], ["towna", ADMIRE, 1]]},
}
## Who strolls about each area between jobs, and who sits down in it.
const STROLLERS := {
	"kitchen": ["cook", "maid", "porter", "cook"], "study": ["scribe", "suit", "maid", "gown"], "hall": ["footman", "maid"],
	"gallery": ["gown", "suit", "maid", "footman"], "cellar": ["porter"], "garden": ["gown", "suit", "gardener", "kid"],
	"orchard": ["gardener", "towna", "gown", "suit"], "stable": ["groom", "porter", "towns"], "veg": ["gardener", "towna"],
	"drying": ["maid", "towna"], "yard": ["porter", "groom", "towns"], "market": ["towns", "towna", "towns", "towna", "kid", "gown", "suit", "porter"],
	"training": ["soldier"], "road": ["towns", "towna", "porter"],
}
const SITTERS := {"study": ["suit", "gown", "scribe"], "gallery": ["gown", "suit"], "hall": ["gown", "suit"], "garden": ["gown", "suit", "towna"],
	"orchard": ["towna", "gardener"], "drying": ["maid", "towna"], "kitchen": ["cook", "maid"]}

var cur_kind := ""
var cur_theme := ""
var cur_area := -1
var areas_list: Array = []  # {f, r, y, theme, indoor}
var sites: Array = []  # every placed thing: {f, p, size, yaw, kind, area}
var navs := {}
var used := {}  # cells a worker already stands on
var routes_made := 0
var t_nav := 0
var t_way := 0
var t_astar := 0
var fails := 0


func _rec_site(f: String, p: Vector3, size: Vector3, yaw: float) -> void:
	if cur_area < 0:
		return
	sites.append({"f": f, "p": p, "size": size, "yaw": yaw, "kind": cur_kind, "area": cur_area})


## The walkable grid of a rectangle of a floor, from the occupancy map.
func _nav(f: String, y: float, r: Rect2) -> AStarGrid2D:
	var key := "%s|%d|%s" % [f, roundi(y), str(r)]
	if navs.has(key):
		return navs[key]
	var tn := Time.get_ticks_usec()
	var g := AStarGrid2D.new()
	g.region = Rect2i(floori(r.position.x), floori(r.position.y), ceili(r.size.x) + 1, ceili(r.size.y) + 1)
	g.cell_size = Vector2.ONE
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for x in range(g.region.position.x, g.region.end.x):
		for z in range(g.region.position.y, g.region.end.y):
			var k := Vector2i(x, z)
			if occ.has(k):
				for s in occ[k]:
					var sp: Vector2 = s
					if sp.x < y + 1.6 and sp.y > y + 0.15:
						g.set_point_solid(k)
						break
	navs[key] = g
	t_nav += Time.get_ticks_usec() - tn
	return g


func _snap(g: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i(floori(p.x), floori(p.y))
	for rad in 5:
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dz)) != rad:
					continue
				var k := c + Vector2i(dx, dz)
				if g.region.has_point(k) and not g.is_point_solid(k):
					return k
	return Vector2i(-999999, -999999)


## Can someone walk straight from a to b (with a little room either side)?
func _los(g: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var side := d.orthogonal().normalized() * 0.3
	var n := int(d.length() / 0.5) + 1
	for i in n + 1:
		var q := a + d * (float(i) / n)
		for o in [Vector2.ZERO, side, -side]:
			var k := Vector2i(floori(q.x + o.x), floori(q.y + o.y))
			if not g.region.has_point(k) or g.is_point_solid(k):
				return false
	return true


## The corners of a walk from a to b round everything in the way (empty: no way through).
func _way(g: AStarGrid2D, a: Vector2, b: Vector2) -> Array:
	var ca := _snap(g, a)
	var cb := _snap(g, b)
	if ca.x < -99999 or cb.x < -99999:
		return []
	var ta := Time.get_ticks_usec()
	var ids := g.get_id_path(ca, cb)
	t_astar += Time.get_ticks_usec() - ta
	if ids.is_empty():
		fails += 1
		return []
	var pts: Array = []
	for k in ids.size():
		# only where it turns
		if k > 0 and k < ids.size() - 1 and ids[k] - ids[k - 1] == ids[k + 1] - ids[k]:
			continue
		pts.append(Vector2(ids[k]) + Vector2(0.5, 0.5))
	var out: Array = [pts[0]]
	var i := 0
	while i < pts.size() - 1:
		var j := i + 1
		while j + 1 < pts.size() and _los(g, pts[i], pts[j + 1]):
			j += 1
		out.append(pts[j])
		i = j
	return out


## A looping route through stops ({pos, pause, job, carry, face}), walking round things.
func _route(f: String, y: float, r: Rect2, stops: Array, spd: float) -> int:
	if stops.size() < 2:
		return -1
	var g := _nav(f, y, r)
	var pts: Array = []
	for i in stops.size():
		var s: Dictionary = stops[i]
		var nxt: Dictionary = stops[(i + 1) % stops.size()]
		pts.append([s["pos"], s["pause"], s["job"], s["carry"], s["face"]])
		var tw := Time.get_ticks_usec()
		var way := _way(g, s["pos"], nxt["pos"])
		t_way += Time.get_ticks_usec() - tw
		if way.is_empty():
			return -1
		for q in way:
			var qv: Vector2 = q
			if qv.distance_to(s["pos"]) > 0.5 and qv.distance_to(nxt["pos"]) > 0.5:
				pts.append([qv, 0.0, 0, s["carry"], NAN])
	if pts.size() > 31:
		return -1
	routes_made += 1
	return L.add_path(pts, spd)


func _stop(pos: Vector2, pause: float, job: int, carry := false, face := NAN) -> Dictionary:
	return {"pos": pos, "pause": pause, "job": job, "carry": carry, "face": face}


## Where someone stands to work at a site, facing it ({} if nowhere free).
func _spot(s: Dictionary, reach := 0.45) -> Dictionary:
	var size: Vector3 = s["size"]
	var p: Vector3 = s["p"]
	var a: Dictionary = areas_list[s["area"]]
	var sides := [Vector3(0, 0, -(size.z * 0.5 + reach)), Vector3(0, 0, size.z * 0.5 + reach), Vector3(size.x * 0.5 + reach, 0, 0), Vector3(-(size.x * 0.5 + reach), 0, 0)]
	if s["kind"] == "target":
		sides = [Vector3(0, 0, -7.0), Vector3(0, 0, -6.0)]
	var k0 := rng.randi() % sides.size()
	for i in sides.size():
		var w: Vector3 = p + Basis(Vector3.UP, s["yaw"]) * sides[(k0 + i) % sides.size()]
		var c := Vector2i(floori(w.x), floori(w.z))
		if used.has(c) or not (a["r"] as Rect2).grow(-0.4).has_point(Vector2(w.x, w.z)):
			continue
		if _keep_clear(s["f"], Vector2(w.x, w.z), 0.0) or not _free_but(s, w):
			continue
		used[c] = true
		return {"pos": Vector2(w.x, w.z), "face": atan2(-(p.x - w.x), -(p.z - w.z))}
	return {}


## Is this cell free of everything except the site's own reserved square?
func _free_but(s: Dictionary, w: Vector3) -> bool:
	var own := Vector2((s["p"] as Vector3).y, (s["p"] as Vector3).y + (s["size"] as Vector3).y)
	var k := Vector2i(floori(w.x), floori(w.z))
	if not occ.has(k):
		return true
	for sp in occ[k]:
		var v: Vector2 = sp
		if v.x < w.y + 1.6 and v.y > w.y + 0.15 and not (absf(v.x - own.x) < 0.01 and absf(v.y - own.y) < 0.01):
			return false
	return true


func _pick_w(opts: Array) -> Array:
	var tot := 0.0
	for o in opts:
		tot += o[2]
	var r := rng.randf() * tot
	for o in opts:
		r -= o[2]
		if r <= 0.0:
			return o
	return opts[0]


## The seats on a site: [{pos, face, y}].
func _seats(s: Dictionary) -> Array:
	var p: Vector3 = s["p"]
	var yaw: float = s["yaw"]
	var size: Vector3 = s["size"]
	var out: Array = []
	match s["kind"]:
		"bench":
			for x in [-0.5, 0.5]:
				out.append({"pos": _o(p, yaw, Vector3(x, 0, -0.02)), "face": yaw, "y": 0.02})
		"armchairs":
			for x in [-1.0, 1.0]:
				out.append({"pos": _o(p, yaw, Vector3(x, 0, -0.05)), "face": yaw, "y": 0.17})
		"desk":
			out.append({"pos": _o(p, yaw, Vector3(0, 0, 0.62)), "face": yaw, "y": 0.06, "job": 3})
		"table":
			var w := size.x - 1.2
			for sz in [-1.0, 1.0]:
				for k in 2:
					out.append({"pos": _o(p, yaw, Vector3(-w * 0.25 + k * w * 0.5, 0, sz * 0.95)), "face": yaw + (PI if sz < 0 else 0.0), "y": 0.04})
	return out


func _area_sites(i: int) -> Array:
	var out: Array = []
	for s in sites:
		if s["area"] == i:
			out.append(s)
	return out


## A free spot in an area that nothing stands on.
func _open_spot(a: Dictionary, tries := 20) -> Vector3:
	var r: Rect2 = a["r"]
	for k in tries:
		var p := Vector3(rng.randf_range(r.position.x + 1, r.end.x - 1), a["y"], rng.randf_range(r.position.y + 1, r.end.y - 1))
		var c := Vector2i(floori(p.x), floori(p.z))
		if not used.has(c) and _free(p, Vector2(0.45, 0.45), 1.6) and not _keep_clear(a["f"], Vector2(p.x, p.z), 0.0):
			used[c] = true
			return p
	return Vector3.INF


func _folk() -> void:
	var t0 := Time.get_ticks_msec()
	var n_folk := 0
	for i in areas_list.size():
		var a: Dictionary = areas_list[i]
		var f: String = a["f"]
		var theme: String = a["theme"]
		var y: float = a["y"]
		var r: Rect2 = a["r"]
		L.tag = "ball" if theme == "hall" and f == "hall" else ""
		var asites := _area_sites(i)
		asites.shuffle()
		var jobs: Dictionary = JOBS.get(theme, {})
		# people at work by the things they work at
		var budget := mini(int(r.get_area() / (90.0 if a["indoor"] else 160.0)), 60)
		var placed_here := 0
		for s in asites:
			if placed_here >= budget:
				break
			if s["kind"] == "stall":
				_stall_folk(f, s)
				continue
			if not jobs.has(s["kind"]) or rng.randf() < 0.35:
				continue
			var o := _pick_w(jobs[s["kind"]])
			var sp := _spot(s)
			if sp.is_empty():
				continue
			var look: String = o[0]
			L.folk(f, look, Vector3(sp["pos"].x, y, sp["pos"].y), sp["face"], WORK, float(o[1]), rng.randf_range(0.7, 1.3), -1.0, -1, -1.0, -1, false)
			placed_here += 1
			n_folk += 1
			# sparring partners at the dummies' yard
			if theme == "training" and s["kind"] == "dummy" and rng.randf() < 0.3:
				var q: Vector2 = sp["pos"] + Vector2(-sin(sp["face"]), -cos(sp["face"])) * -1.8
				if not used.has(Vector2i(floori(q.x), floori(q.y))) and _free(Vector3(q.x, y, q.y), Vector2(0.4, 0.4), 1.6):
					L.folk(f, "soldier", Vector3(q.x, y, q.y), sp["face"] + PI, WORK, CHOP, 1.0, 0.5)
		# people sitting down
		if SITTERS.has(theme):
			for s in asites:
				if not (s["kind"] in ["bench", "armchairs", "desk"]) and not (s["kind"] == "table" and theme in ["kitchen", "hall"]):
					continue
				for seat in _seats(s):
					if rng.randf() < (0.75 if s["kind"] == "desk" else 0.45):
						var look: String = "scribe" if s["kind"] == "desk" else _pick(SITTERS[theme])
						var job: int = seat.get("job", [0, 0, 1, 2, 4, 5][rng.randi() % 6] if theme != "kitchen" else 4)
						var sp3: Vector3 = seat["pos"]
						L.folk(f, look, Vector3(sp3.x, y + seat["y"], sp3.z), seat["face"], SIT, float(job), rng.randf_range(0.6, 1.2))
						n_folk += 1
						if theme == "study" and job == 1:
							_b(f, "box", _o(sp3, seat["face"], Vector3(0, 0.75 + seat["y"], -0.32)), _pick(CLOTHS), Vector3(0.3, 0.05, 0.22), seat["face"], 0.0, 0.4)
		# errands: walking between jobs with things to carry, round the furniture
		var n_routes := mini(int(r.get_area() / (220.0 if a["indoor"] else 420.0)), 26)
		var walkers: Array = STROLLERS.get(theme, ["towns"])
		for k in n_routes:
			var look: String = _pick(walkers)
			var stops: Array = []
			var n_stops := rng.randi_range(2, 4)
			var carry: bool = look in L.CARRIERS
			for j in n_stops * 3:
				if stops.size() >= n_stops or asites.is_empty():
					break
				var s: Dictionary = asites[rng.randi() % asites.size()]
				var sp := _spot(s, 0.5)
				if sp.is_empty():
					continue
				var job := IDLE
				if jobs.has(s["kind"]):
					var o2 := _pick_w(jobs[s["kind"]])
					job = o2[1]
				if look in ["gown", "suit", "kid"]:
					job = PLAY if look == "kid" else ADMIRE
				stops.append(_stop(sp["pos"], rng.randf_range(3.0, 8.0), job, carry and stops.size() % 2 == 0, sp["face"]))
				used.erase(Vector2i(floori(sp["pos"].x), floori(sp["pos"].y)))  # a stop, not a post
			if stops.size() < 2:
				continue
			var spd := rng.randf_range(0.9, 1.4) if look != "kid" else 2.0
			var row := _route(f, y, r.grow(1.0), stops, spd)
			if row < 0:
				continue
			if look in ["gown", "suit", "towns", "towna"] and rng.randf() < 0.35:
				# a couple walking together
				L.on_path(f, look, row, y, -1.0, -1, -1.0, false, 1)
				L.on_path(f, "suit" if look == "gown" else ("gown" if look == "suit" else ("towns" if look == "towna" else "towna")), row, y, -1.0, -1, -1.0, false, 2)
				n_folk += 2
			else:
				L.on_path(f, look, row, y, -1.0, -1, 0.65 if look == "kid" else -1.0, carry)
				n_folk += 1
			if not a["indoor"] and rng.randf() < 0.2:
				L.on_path(f, "dog", row, y, -1.0, -1, 0.7, false, 6)  # and the dog
		# animals, children, a performer
		n_folk += _animals(i, asites)
		if theme == "gallery":
			n_folk += _tours(i, asites)
	L.tag = ""
	n_folk += _waiters()
	n_folk += _pending()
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
	# a few on the east wall walk their stretch
	for z in range(-60, 380, 90):
		L.folk("bailey", "soldier", Vector3(280, 18, z + 15), PI * 0.5, MARCH, 24.0, 1.1, -1.0, -1, -1.0, 2 | 1)
	print("PALACE FOLK %d placed, %d routes in %d ms (grids %d ms, paths %d ms, a* %d ms, %d fails, %d grids)" % [n_folk, routes_made, Time.get_ticks_msec() - t0, t_nav / 1000, t_way / 1000, t_astar / 1000, fails, navs.size()])
	navs.clear()


func _stall_folk(f: String, s: Dictionary) -> void:
	var p: Vector3 = s["p"]
	var yaw: float = s["yaw"]
	L.folk(f, _pick(["towns", "towna"]), _o(p, yaw, Vector3(0, 0, 1.0)), yaw + PI, WORK, BECKON if rng.randf() < 0.5 else STIR, rng.randf_range(0.8, 1.3))
	if rng.randf() < 0.6:
		var q := _o(p, yaw, Vector3(rng.randf_range(-0.8, 0.8), 0, -1.25))
		L.folk(f, _pick(["towns", "towna", "gown", "suit", "kid"]), q, yaw, WORK, ADMIRE, 1.0, -1.0, -1, -1.0)


func _sentry(f: String, p: Vector3, yaw: float) -> void:
	L.folk(f, "soldier", p, yaw, STILL, 0.0, 1.0, -1.0, -1, -1.0, 2 | (1 if rng.randf() < 0.6 else 0) | (4 if rng.randf() < 0.4 else 0))


## Hens, dogs, cats and horses where they belong; children playing chase.
func _animals(i: int, asites: Array) -> int:
	var a: Dictionary = areas_list[i]
	var f: String = a["f"]
	var y: float = a["y"]
	var theme: String = a["theme"]
	var n := 0
	if theme in ["yard", "veg", "stable", "market", "road"]:
		for k in (8 if theme != "market" else 4):
			var c := _open_spot(a)
			if c == Vector3.INF:
				continue
			for j in rng.randi_range(3, 7):
				L.folk(f, "hen", c + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)), 0.0, WANDER, rng.randf_range(1.5, 3.5) + 100.0 * BEND, rng.randf_range(0.4, 0.8), -1.0, -1, rng.randf_range(0.28, 0.34))
				n += 1
	if theme in ["yard", "stable", "market", "garden", "orchard", "road", "training"]:
		for k in 3:
			var c := _open_spot(a)
			if c != Vector3.INF:
				L.folk(f, "dog", c, 0.0, WANDER, rng.randf_range(3.0, 6.0) + 100.0 * BEND, rng.randf_range(0.9, 1.4), -1.0, -1, rng.randf_range(0.6, 0.8))
				n += 1
	if theme == "stable":
		for s in asites:
			if s["kind"] in ["trough", "hay"] and rng.randf() < 0.7:
				var sp := _spot(s, 0.9)
				if not sp.is_empty():
					var pos: Vector2 = sp["pos"]
					L.folk(f, "horse", Vector3(pos.x, y, pos.y), sp["face"], WORK, GRAZE, rng.randf_range(0.6, 1.1), -1.0, -1, rng.randf_range(0.95, 1.1))
					n += 1
	# cats on top of the crates and barrels, and by the stoves
	for s in asites:
		if s["kind"] in ["crates", "barrels", "sacks", "hay"] and rng.randf() < 0.06:
			var p: Vector3 = s["p"]
			L.folk(f, "cat", p + Vector3(rng.randf_range(-0.2, 0.2), (s["size"] as Vector3).y * (0.92 if s["kind"] != "sacks" else 0.7), rng.randf_range(-0.2, 0.2)), rng.randf() * TAU, WORK, IDLE, rng.randf_range(0.4, 0.8), -1.0, -1, 0.42)
			n += 1
	# children chasing each other round something
	if theme in ["garden", "market", "orchard", "yard", "drying"]:
		for k in (4 if theme in ["garden", "market"] else 2):
			if asites.is_empty():
				break
			var s: Dictionary = asites[rng.randi() % asites.size()]
			var c: Vector3 = s["p"]
			var rad: float = maxf((s["size"] as Vector3).x, (s["size"] as Vector3).z) * 0.5 + 1.0
			var g := _nav(f, y, (a["r"] as Rect2).grow(1.0))
			var stops: Array = []
			var ok := true
			for j in 10:
				var ang := TAU * j / 10.0
				var q := Vector2(c.x + cos(ang) * rad, c.z + sin(ang) * rad)
				var ck := Vector2i(floori(q.x), floori(q.y))
				if not g.region.has_point(ck) or g.is_point_solid(ck):
					ok = false
					break
				stops.append([q, 0.0, 0, false, NAN])
			if not ok:
				continue
			var row: int = L.add_path(stops, 2.4)
			var ph := rng.randf()
			for j in rng.randi_range(2, 4):
				L.on_path(f, "kid", row, y, fmod(ph + j * 0.07, 1.0), -1, rng.randf_range(0.6, 0.7))
				n += 1
	if theme == "market":
		for k in 2:
			var c := _open_spot(a)
			if c == Vector3.INF:
				continue
			L.folk(f, "jester", c, rng.randf() * TAU, HOP, 0.0, rng.randf_range(1.2, 1.6))
			for j in 7:
				var ang := TAU * j / 7.0 + rng.randf_range(-0.2, 0.2)
				var q: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(2.0, 2.6)
				if _free(q, Vector2(0.3, 0.3), 1.6):
					L.folk(f, _pick(["towns", "towna", "kid", "gown", "suit"]), q, L._yaw_to(c - q), CHAT if rng.randf() < 0.6 else WORK, 0.0 if rng.randf() < 0.5 else PLAY, rng.randf_range(0.8, 1.4), -1.0, -1, 0.65 if j == 0 else -1.0)
					n += 1
	return n


## Gallery tours: a footman leads a line of guests from one treasure to the next.
func _tours(i: int, asites: Array) -> int:
	var a: Dictionary = areas_list[i]
	var n := 0
	var arts: Array = []
	for s in asites:
		if s["kind"] in ["pedestal", "easel", "armour", "cabinet"]:
			arts.append(s)
	for k in 6:
		var stops: Array = []
		for j in 12:
			if stops.size() >= 4 or arts.is_empty():
				break
			var sp := _spot(arts[rng.randi() % arts.size()], 1.2)
			if not sp.is_empty():
				stops.append(_stop(sp["pos"], rng.randf_range(6.0, 9.0), BECKON, false, sp["face"]))
				used.erase(Vector2i(floori(sp["pos"].x), floori(sp["pos"].y)))
		var row := _route(a["f"], a["y"], (a["r"] as Rect2).grow(1.0), stops, 0.8)
		if row < 0:
			continue
		var ph := rng.randf()
		L.on_path(a["f"], _pick(["footman", "scribe"]), row, a["y"], ph)
		for form in [3, 4, 5, 8].slice(0, rng.randi_range(2, 4)):
			L.on_path(a["f"], _pick(["gown", "suit"]), row, a["y"], ph, -1, -1.0, false, form)
			n += 1
		n += 1
	return n


## Waiters carrying trays from the kitchen to the ball and back.
func _waiters() -> int:
	var kitchen := -1
	var hall := -1
	for i in areas_list.size():
		if areas_list[i]["theme"] == "kitchen":
			kitchen = i
		elif areas_list[i]["theme"] == "hall":
			hall = i
	if kitchen < 0 or hall < 0:
		return 0
	var ks: Array = []
	var hs: Array = []
	for s in sites:
		if s["area"] == kitchen and s["kind"] in ["table", "pots"]:
			ks.append(s)
		elif s["area"] == hall and s["kind"] in ["table", "side_table"]:
			hs.append(s)
	if ks.is_empty() or hs.is_empty():
		return 0
	var big := (areas_list[kitchen]["r"] as Rect2).merge(areas_list[hall]["r"]).grow(2.0)
	var n := 0
	L.tag = "ball"
	for k in 16:
		var a := _spot(ks[rng.randi() % ks.size()], 0.5)
		var b := _spot(hs[rng.randi() % hs.size()], 0.5)
		if a.is_empty() or b.is_empty():
			continue
		used.erase(Vector2i(floori(a["pos"].x), floori(a["pos"].y)))
		used.erase(Vector2i(floori(b["pos"].x), floori(b["pos"].y)))
		var row := _route("hall", 0.0, big, [_stop(a["pos"], 3.0, STIR, true, a["face"]), _stop(b["pos"], 4.0, STIR, false, b["face"])], 1.6)
		if row >= 0:
			L.on_path("hall", _pick(["waiter", "waiter", "footman"]), row, 0.0, -1.0, -1, -1.0, true)
			n += 1
	L.tag = ""
	return n


## The life layer's walkers: turned into routes round the furniture, with stops along them.
func _pending() -> int:
	var n := 0
	for w in L.pending_walks:
		var p: Vector3 = w["p"]
		var area := -1
		for i in areas_list.size():
			var a: Dictionary = areas_list[i]
			if a["f"] == w["f"] and absf(a["y"] - p.y) < 0.5 and (a["r"] as Rect2).has_point(Vector2(p.x, p.z)):
				area = i
				break
		var look: String = w["look"]
		L.tag = w["tag"]
		if area < 0:
			L.folk(w["f"], look, p, w["yaw"], L.STROLL, w["len"], w["spd"])
			continue
		var a2: Dictionary = areas_list[area]
		var r: Rect2 = (a2["r"] as Rect2).grow(1.0)
		var dir := Vector3(cos(w["yaw"]), 0, -sin(w["yaw"]))
		var ends: Array = []
		for e in [-0.5, 0.5]:
			var q: Vector3 = p + dir * w["len"] * e
			ends.append(Vector2(clampf(q.x, r.position.x + 1, r.end.x - 1), clampf(q.z, r.position.y + 1, r.end.y - 1)))
		var job := IDLE
		match look:
			"gown", "suit":
				job = [ADMIRE, IDLE, 14][rng.randi() % 3]
			"waiter", "footman", "cook":
				job = STIR
			"porter", "gardener":
				job = BEND
			"maid":
				job = [REACH, SCRUB, SWEEP][rng.randi() % 3]
			"scribe":
				job = WRITE
		var carry: bool = look in L.CARRIERS
		var stops := [_stop(ends[0], rng.randf_range(2.0, 6.0), job, carry), _stop(ends[1], rng.randf_range(2.0, 6.0), job, false)]
		var row := _route(w["f"], p.y, r, stops, w["spd"])
		if row < 0:
			L.folk(w["f"], look, p, w["yaw"], L.STROLL, w["len"], w["spd"])
			continue
		if look in ["gown", "suit"] and rng.randf() < 0.4:
			L.on_path(w["f"], look, row, p.y, -1.0, -1, -1.0, false, 1)
			L.on_path(w["f"], "suit" if look == "gown" else "gown", row, p.y, -1.0, -1, -1.0, false, 2)
			n += 2
		else:
			L.on_path(w["f"], look, row, p.y, -1.0, -1, -1.0, carry)
			n += 1
	L.tag = ""
	L.pending_walks.clear()
	return n


# ---------- the medieval versions (Quincer and Glenwood, through build_areas) ----------

func _lantern_post_old(f: String, p: Vector3) -> void:
	cur_kind = "lantern_post"
	if not _take(f, p, Vector3(0.5, 2.6, 0.5), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 1.2, 0), Color(0.2, 0.2, 0.22), Vector3(0.1, 2.4, 0.1))
	_b(f, "box", p + Vector3(0, 2.5, 0), Color(0.2, 0.2, 0.22), Vector3(0.36, 0.06, 0.36))
	_b(f, "box", p + Vector3(0, 2.3, 0), Color(1.0, 0.78, 0.45), Vector3(0.26, 0.34, 0.26), 0.0, 3.0)


func _lamp_post_old(f: String, p: Vector3) -> void:
	cur_kind = "lamp_post"
	if not _take(f, p, Vector3(0.6, 3.4, 0.6), 0.0, true):
		return
	_b(f, "cyl", p + Vector3(0, 1.6, 0), Color(0.15, 0.15, 0.17), Vector3(0.12, 3.2, 0.12))
	_b(f, "cone", p + Vector3(0, 3.55, 0), Color(0.15, 0.15, 0.17), Vector3(0.5, 0.3, 0.5))
	_b(f, "box", p + Vector3(0, 3.25, 0), Color(1.0, 0.8, 0.5), Vector3(0.34, 0.4, 0.34), 0.0, 3.0)


func _cart_old(f: String, p: Vector3, yaw: float) -> void:
	cur_kind = "cart"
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
