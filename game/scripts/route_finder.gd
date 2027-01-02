extends RefCounted
## The minimap's route: a walkable path to the objective round the walls and furniture, through
## the doorways, instead of a straight line through everything.
##
## Once per level it collects every solid box (the static colliders) a few thousand a frame, so
## a phone doesn't stall. For a route it lays a 1 m walking grid over the stretch between you and
## the goal, at your height (anything that would block a toy's body there is solid), finds the
## way with A*, and straightens it into a few corners. If the goal is on another floor, the
## route goes to the foot of the stair that leads the right way (stairs are tagged "ramp").
##
## The same boxes, near you and at your height, are the walls the minimap draws on phones,
## which get no top-down picture.

const BUCKET := 16.0  # metres: boxes are filed in 16 m squares for quick lookups
const BODY_LO := 0.3  # a box blocks the way if it reaches above your feet + this...
const BODY_HI := 1.5  # ...and starts below your feet + this
const MARGIN := 40  # metres of grid round you and the goal, so the way can go round
const MAX_CELLS := 160000  # the biggest grid we lay (400 x 400 m)

var boxes: Array[AABB] = []
var props := PackedByteArray()  # 1 for each box that is only a barrel or a bench: routes go round it, the map leaves it out
var buckets := {}  # Vector2i -> PackedInt32Array of box indices
var ramps: Array = []  # [low end, high end]
var ready := false
var _todo: Array = []
var _scan := 0
var _stamp := PackedInt32Array()
var _stamp_n := 0

var grid: AStarGrid2D
var grid_y := INF
var grid_rect := Rect2i()


func start(root: Node) -> void:
	boxes.clear()
	props.clear()
	buckets.clear()
	ramps.clear()
	ready = false
	grid = null
	grid_y = INF
	_todo = root.find_children("*", "CollisionShape3D", true, false)
	_scan = 0


## Collect up to `budget` shapes; true once everything is in.
func step(budget := 2500) -> bool:
	if ready:
		return true
	var end := mini(_scan + budget, _todo.size())
	while _scan < end:
		var cs = _todo[_scan]
		_scan += 1
		if not is_instance_valid(cs) or cs.disabled:
			continue
		var body = cs.get_parent()
		if not (body is StaticBody3D):
			continue  # toys, soldiers, triggers
		if body.has_meta("ramp"):
			var r: Array = body.get_meta("ramp")
			ramps.append([r[0], r[1]] if (r[0] as Vector3).y < (r[1] as Vector3).y else [r[1], r[0]])
			continue  # the slope itself isn't in the way: it's the way
		var sh: Shape3D = cs.shape
		var ext := Vector3.ZERO
		if sh is BoxShape3D:
			ext = (sh as BoxShape3D).size * 0.5
		elif sh is CylinderShape3D:
			ext = Vector3((sh as CylinderShape3D).radius, (sh as CylinderShape3D).height * 0.5, (sh as CylinderShape3D).radius)
		elif sh is CapsuleShape3D:
			ext = Vector3((sh as CapsuleShape3D).radius, (sh as CapsuleShape3D).height * 0.5, (sh as CapsuleShape3D).radius)
		else:
			continue
		var b: AABB = (cs as CollisionShape3D).global_transform * AABB(-ext, ext * 2.0)
		if b.size.x * b.size.z > 40000.0:
			continue  # the ground, the sea
		var i := boxes.size()
		boxes.append(b)
		props.append(1 if body.has_meta("prop") else 0)
		for bx in range(floori(b.position.x / BUCKET), floori(b.end.x / BUCKET) + 1):
			for bz in range(floori(b.position.z / BUCKET), floori(b.end.z / BUCKET) + 1):
				var k := Vector2i(bx, bz)
				if not buckets.has(k):
					buckets[k] = PackedInt32Array()
				buckets[k].append(i)
	if _scan >= _todo.size():
		_todo.clear()
		_stamp.resize(boxes.size())
		_stamp.fill(0)
		ready = true
	return ready


static func blocks(b: AABB, y: float) -> bool:
	return b.position.y < y + BODY_HI and b.end.y > y + BODY_LO


## Every box touching the rectangle (world x/z), each once.
func near(r: Rect2, walls_only := false) -> Array[AABB]:
	var out: Array[AABB] = []
	if not ready:
		return out
	_stamp_n += 1
	for bx in range(floori(r.position.x / BUCKET), floori(r.end.x / BUCKET) + 1):
		for bz in range(floori(r.position.y / BUCKET), floori(r.end.y / BUCKET) + 1):
			var k := Vector2i(bx, bz)
			if not buckets.has(k):
				continue
			for i in buckets[k]:
				if _stamp[i] == _stamp_n:
					continue
				_stamp[i] = _stamp_n
				if walls_only and props[i] == 1:
					continue
				var b: AABB = boxes[i]
				if b.end.x >= r.position.x and b.position.x <= r.end.x and b.end.z >= r.position.y and b.position.z <= r.end.y:
					out.append(b)
	return out


## The way from `from` to `to`: world points, the first is `from`. Empty until the boxes are in.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if not ready:
		return out
	var target := to
	var after := PackedVector3Array()
	if absf(to.y - from.y) > 2.5:
		# another floor: via the stair whose near end is on your floor and whose far end heads
		# the goal's way, shortest overall
		var best := INF
		for r in ramps:
			var lo: Vector3 = r[0]
			var hi: Vector3 = r[1]
			var near_end := lo if to.y > from.y else hi
			var far_end := hi if to.y > from.y else lo
			if absf(near_end.y - from.y) > 2.0:
				continue
			var cost := _flat(from, near_end) + _flat(far_end, to) + absf(far_end.y - to.y) * 4.0
			if cost < best:
				best = cost
				target = near_end
				after = PackedVector3Array([far_end])
	var y := from.y
	var a := Vector2(from.x, from.z)
	var b := Vector2(target.x, target.z)
	_ensure_grid(y, a, b)
	var ca := _snap(a)
	var cb := _snap(b)
	if ca.x == -999999 or cb.x == -999999:
		return _straight(from, target, after)
	var ids := grid.get_id_path(ca, cb, true)
	if ids.size() < 2:
		return _straight(from, target, after)
	var pts: Array[Vector2] = [a]
	var corners: Array[Vector2] = []
	for k in ids.size():
		if k > 0 and k < ids.size() - 1 and ids[k] - ids[k - 1] == ids[k + 1] - ids[k]:
			continue  # only where it turns
		corners.append(Vector2(ids[k]) + Vector2(0.5, 0.5))
	# straighten: from each corner, skip ahead to the furthest one in plain sight
	var i := 0
	var last := corners.size() - 1
	while i < last:
		var j := i + 1
		while j + 1 <= last and _clear(corners[i], corners[j + 1]):
			j += 1
		pts.append(corners[j])
		i = j
	if ids[ids.size() - 1] == cb:
		pts.append(b)  # reached: end on the goal itself, not its cell's middle
	for p in pts:
		out.append(Vector3(p.x, y, p.y))
	out.append_array(after)
	return out


func _flat(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length()


func _straight(from: Vector3, target: Vector3, after: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([from, target])
	out.append_array(after)
	return out


## A grid at height y covering a and b (and room to go round), reused while it still fits.
func _ensure_grid(y: float, a: Vector2, b: Vector2) -> void:
	var lo := Vector2i(floori(minf(a.x, b.x)) - MARGIN, floori(minf(a.y, b.y)) - MARGIN)
	var hi := Vector2i(ceili(maxf(a.x, b.x)) + MARGIN, ceili(maxf(a.y, b.y)) + MARGIN)
	var want := Rect2i(lo, hi - lo)
	if want.get_area() > MAX_CELLS:
		# a long way off: grid the stretch nearest you; the route heads for the goal's direction
		var side := int(sqrt(float(MAX_CELLS)))
		var c := Vector2i(a) + Vector2i((b - a).limit_length(side * 0.5 - MARGIN))
		want = Rect2i(c - Vector2i(side, side) / 2, Vector2i(side, side))
	var inner := Rect2i(Vector2i(a) - Vector2i(10, 10), Vector2i(20, 20)).merge(Rect2i(Vector2i(b) - Vector2i(10, 10), Vector2i(20, 20)))
	if grid != null and absf(grid_y - y) < 1.0 and grid_rect.encloses(inner.intersection(want)):
		return
	grid = AStarGrid2D.new()
	grid.region = want
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for bx in near(Rect2(Vector2(want.position), Vector2(want.size))):
		if not blocks(bx, y):
			continue
		var r := Rect2i(floori(bx.position.x), floori(bx.position.z), 0, 0)
		r.end = Vector2i(ceili(bx.end.x), ceili(bx.end.z))
		r = r.intersection(want)
		if r.has_area():
			grid.fill_solid_region(r, true)
	grid_y = y
	grid_rect = want


## The nearest open cell to p (it may stand in a desk or a doorpost).
func _snap(p: Vector2) -> Vector2i:
	var c := Vector2i(floori(p.x), floori(p.y))
	for rad in 6:
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if maxi(absi(dx), absi(dz)) != rad:
					continue
				var k := c + Vector2i(dx, dz)
				if grid.region.has_point(k) and not grid.is_point_solid(k):
					return k
	return Vector2i(-999999, -999999)


## Can you walk straight from a to b (with a little room either side)?
func _clear(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var side := d.orthogonal().normalized() * 0.35
	var n := int(d.length() / 0.5) + 1
	for i in n + 1:
		var q := a + d * (float(i) / n)
		for o in [Vector2.ZERO, side, -side]:
			var k := Vector2i(floori(q.x + o.x), floori(q.y + o.y))
			if not grid.region.has_point(k) or grid.is_point_solid(k):
				return false
	return true
