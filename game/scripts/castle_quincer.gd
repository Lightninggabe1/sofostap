extends RefCounted
## Quincer castle (Gabriel chose "Rings", 2027-01-01): the archaic kingdom's seat, walls inside walls, rising to a square keep 70 m tall, with a city of
## five million stacked up the hill behind it. The outer court stands exactly where Chapter 2's siege needs it: the gate at z = -20, side walls at
## x = -20 and 20. Nobody ever gets past the hall's great doors, so there is nothing behind them.

const CLAY := Color(0.604, 0.29, 0.204)
const SAND := Color(0.702, 0.612, 0.471)
const DARK := Color(0.486, 0.416, 0.306)
const S := Vector3(0, 0, 1)
const N := Vector3(0, 0, -1)
const E := Vector3(1, 0, 0)
const W := Vector3(-1, 0, 0)

var ch
var f: String
var K: CastleKit
var st: SurfaceTool


func _init(chapter, area: String) -> void:
	ch = chapter
	f = area
	K = CastleKit.new(ch.floors[f], ch.origin[f], true)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func build() -> void:
	_court_walls()
	_hall()
	_inner_ring()
	_keep()
	_city()
	_court()
	K.add_built(st)
	K.flush()


func _solid(a: Vector3, b: Vector3) -> void:
	ch._wall_box(f, (a + b) * 0.5, (b - a).abs())


func _bar(size: Vector3, at: Vector3, col := SAND, kind := 0.5) -> void:
	CastleKit.block(st, size, at, col, kind, 0.9)


func _court_walls() -> void:
	K.put("q_gate", Vector3(0, 0, -20), N)
	_solid(Vector3(-4, 6.2, -22.1), Vector3(4, 16, -17.9))
	for s in [-1.0, 1.0]:
		K.put("q_gate_tower", Vector3(s * 6.7, 0, -20), N, Vector3(0.6, 0.86, 0.6))
		_solid(Vector3(s * 3.3, 0, -22.9), Vector3(s * 9.8, 20, -17.1))
		K.row(["q_curtain"], Vector3(s * 9.6, 0, -20), Vector3(s * 17.6, 0, -20), 2, 4.0, N)
		_solid(Vector3(s * 9.6, 0, -20.7), Vector3(s * 20.0, 6, -19.3))
		K.put("q_tower", Vector3(s * 20.6, 0, -20.4), N, Vector3(0.6, 0.82, 0.6))
		_solid(Vector3(s * 17.6, 0, -23.4), Vector3(s * 23.6, 18, -17.4))
		K.row(["q_curtain"], Vector3(s * 20, 0, -17), Vector3(s * 20, 0, 16.5), 8, 4.0, E * s)
		_solid(Vector3(s * 19.3, 0, -18), Vector3(s * 20.7, 6, 18))
		K.put("q_tower", Vector3(s * 20.0, 0, 21.0), N, Vector3(0.78, 1.15, 0.78))
		_solid(Vector3(s * 15.9, 0, 16.9), Vector3(s * 24.1, 24, 25.1))


func _hall() -> void:
	K.put("q_hall", Vector3(0, 0, 20.0), N)
	for s in [-1.0, 1.0]:
		K.row(["q_keep"], Vector3(s * 12.0, 0, 22.0), Vector3(s * 12.0, 0, 58.0), 7, 5.0, E * s, [], 1.38)
	_solid(Vector3(-12.1, 0, 19.3), Vector3(12.1, 20, 58.5))
	for k in 3:  # worn steps up to doors nobody opens
		_bar(Vector3(9.0 - k * 1.2, 0.3, 1.0), Vector3(0, 0.15 + k * 0.3, 17.9 + k * 0.7), DARK, 0.35)
	_solid(Vector3(-4.5, 0, 17.4), Vector3(4.5, 0.3, 19.5))


## The second ring: 20 m of wall behind the town and the fields, six towers on it.
func _inner_ring() -> void:
	const Z := 61.0
	for s in [-1.0, 1.0]:
		K.row(["q_inner"], Vector3(s * 12.0, 0, Z), Vector3(s * 74.0, 0, Z), 15, 4.0, N)
		for x in [27.0, 50.5, 74.0]:
			K.put("q_inner_tower", Vector3(s * x, 0, Z), N)
		K.row(["q_inner"], Vector3(s * 74.0, 0, Z + 4.0), Vector3(s * 74.0, 0, 116.0), 12, 4.0, E * s)
		K.put("q_inner_tower", Vector3(s * 74.0, 0, 118.0), N)


func _keep() -> void:
	const C := Vector3(0, 0, 82.0)
	const H := 17.0
	for q in [[N, Vector3(-H, 0, C.z - H), Vector3(H, 0, C.z - H)], [W, Vector3(-H, 0, C.z - H), Vector3(-H, 0, C.z + H)], [E, Vector3(H, 0, C.z - H), Vector3(H, 0, C.z + H)]]:
		for y in 6:
			if y > 1 or q[0] != N:
				K.row(["q_keep"], q[1] + Vector3(0, y * 10.0, 0), q[2] + Vector3(0, y * 10.0, 0), 7, 5.0, q[0])
		K.row(["q_crown"], q[1] + Vector3(0, 60, 0), q[2] + Vector3(0, 60, 0), 7, 5.0, q[0])
	_bar(Vector3(H * 2.0, 1.0, H * 2.0), C + Vector3(0, 60.5, 0), DARK, 0.35)
	CastleKit.hip(st, C + Vector3(0, 61, 0), H * 1.8, H * 1.8, 11.0, CLAY, 0.8, 0.9)
	for c in [Vector3(-H, 0, -H), Vector3(H, 0, -H), Vector3(-H, 0, H), Vector3(H, 0, H)]:
		K.put("q_keep_tower", C + c, N, Vector3(1.0, 1.14, 1.0))


## The city climbs the hill on both sides of the keep, street above street.
func _city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for s in [-1.0, 1.0]:
		for r in 9:
			var z := 72.0 + r * 10.5
			var y := 5.0 + r * 6.4
			var x0 := 24.0 if r < 4 else 6.0
			var x1 := 112.0 - r * 5.0
			_bar(Vector3(x1 - x0 + 8.0, y, 11.5), Vector3(s * (x0 + x1) * 0.5, y * 0.5, z + 1.5), DARK, 0.5)
			var x := x0
			while x < x1:
				var k := rng.randf_range(0.9, 1.35)
				K.put("q_house", Vector3(s * x, y - 0.1, z + rng.randf_range(-1.2, 1.2)), Vector3(rng.randf_range(-0.12, 0.12), 0, -1) if rng.randf() < 0.6 else Vector3(s * -1, 0, rng.randf_range(-0.2, 0.2)), Vector3(k, k * rng.randf_range(0.95, 1.35), k))
				x += 6.6 * k + rng.randf_range(0.0, 1.6)
			if r in [2, 5, 7]:
				K.put("q_steeple", Vector3(s * (x0 + (x1 - x0) * [0.0, 0.0, 0.62, 0.0, 0.0, 0.3, 0.0, 0.7][r]), y, z + 4.0), N)


## The court itself: a flagged way from the gate to the hall, a smithy and a woodstore leaning on the walls, two standing stones older than the castle.
func _court() -> void:
	ch._box(f, Vector3(5.0, 0.05, 36.0), Vector3(0, 0.045, 0), Perf.surface("ashlar", Color(0.55, 0.49, 0.4), 0.95), false)
	ch._box(f, Vector3(34.0, 0.05, 4.4), Vector3(0, 0.05, 14.8), Perf.surface("ashlar", Color(0.52, 0.46, 0.38), 0.95), false)
	var wood := Color(0.29, 0.2, 0.13)
	for q in [[1.0, -4.0, 12.0], [-1.0, 7.0, 16.0]]:
		var s: float = q[0]
		var n := int((q[2] - q[1]) / 4.0)
		for i in n + 1:
			var z := lerpf(q[1], q[2], float(i) / n)
			_bar(Vector3(0.3, 3.0, 0.3), Vector3(s * 16.3, 1.5, z), wood, 0.85)
			_solid(Vector3(s * 16.3 - 0.15, 0, z - 0.15), Vector3(s * 16.3 + 0.15, 3, z + 0.15))
		var mid: float = (q[1] + q[2]) * 0.5
		var long: float = q[2] - q[1] + 1.0
		_bar(Vector3(0.3, 0.3, long), Vector3(s * 16.3, 3.1, mid), wood, 0.85)
		var slab := BoxMesh.new()
		slab.size = Vector3(4.0, 0.22, long)
		CastleKit.add_mesh(st, slab, Transform3D(Basis(Vector3.BACK, s * 0.33), Vector3(s * 17.7, 3.75, mid)), CLAY, 0.75, 0.85)
	# the smithy: a stone forge with a fire in it, an anvil on a block, a water butt
	_bar(Vector3(1.5, 1.0, 2.2), Vector3(18.3, 0.5, 2.0), DARK, 0.5)
	_bar(Vector3(1.2, 2.4, 1.0), Vector3(18.5, 2.2, 2.0), DARK, 0.5)
	_solid(Vector3(17.5, 0, 0.9), Vector3(19.2, 3, 3.1))
	ch._box(f, Vector3(1.0, 0.2, 1.2), Vector3(18.0, 1.05, 2.0), ch._glow(Color(1.0, 0.4, 0.1), 2.6), false)
	_bar(Vector3(0.6, 0.6, 0.6), Vector3(16.9, 0.3, 4.2), wood, 0.85)
	_bar(Vector3(0.9, 0.24, 0.3), Vector3(16.9, 0.74, 4.2), Color(0.12, 0.12, 0.14), 0.0)
	_solid(Vector3(16.5, 0, 3.8), Vector3(17.3, 0.9, 4.6))
	# split logs, stacked to the eaves
	var log := CylinderMesh.new()
	log.top_radius = 0.17
	log.bottom_radius = 0.17
	log.height = 1.1
	log.radial_segments = 7
	log.rings = 0
	for r in 6:
		for k in 20 - r % 2:
			CastleKit.add_mesh(st, log, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-18.6, 0.17 + r * 0.3, 8.0 + k * 0.345 + (r % 2) * 0.17)), Color(0.5, 0.36, 0.22).darkened(0.1 * ((k * 7 + r) % 4)), 0.85, 0.95)
	_solid(Vector3(-19.2, 0, 7.8), Vector3(-18.0, 1.9, 15.0))
	# the old stones: Quincer was sacred ground before it was a castle
	for s in [-1.0, 1.0]:
		var stone := CylinderMesh.new()
		stone.top_radius = 0.34
		stone.bottom_radius = 0.72
		stone.height = 4.4
		stone.radial_segments = 6
		stone.rings = 1
		CastleKit.add_mesh(st, stone, Transform3D(Basis(Vector3.BACK, s * 0.05).rotated(Vector3.UP, s), Vector3(s * 7.6, 2.1, 17.0)), Color(0.42, 0.4, 0.36), 0.35, 0.95)
		_solid(Vector3(s * 7.6 - 0.6, 0, 16.4), Vector3(s * 7.6 + 0.6, 4, 17.6))
