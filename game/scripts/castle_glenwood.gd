extends RefCounted
## Glenwood castle from the outside (Gabriel chose "Observatory", 2027-01-01): a palace 160 m wide under a great copper moon dome, for a kingdom
## of six and a half million. The gate, the wall-walk over it and the court inside it are where they always were, because Chapter 6 is fought there.
## Floor plan: design/plans/glenwood-castle-ground.png. x runs west to east; y in the plan is -(z - GATE_Z) here.

const F := "glenwood"
const GATE_Z := -149.0
const FRONT := GATE_Z - 50.0  # the palace's south front
const BACK := GATE_Z - 145.0
const DOME := Vector3(0, 30.4, -235.0)
const TURRET := Vector3(0, 0, -303.0)
const DOORS := Vector3(0, 1.44, -197.6)  # the great doors, at the top of the steps
const COPPER := Color(0.416, 0.612, 0.502)
const PALE := Color(0.851, 0.796, 0.682)
const TRIM := Color(0.925, 0.882, 0.788)
const S := Vector3(0, 0, 1)
const N := Vector3(0, 0, -1)
const E := Vector3(1, 0, 0)
const W := Vector3(-1, 0, 0)

var land
var K: CastleKit
var st: SurfaceTool


func _init(the_land) -> void:
	land = the_land
	K = CastleKit.new(land.ch.floors[F], Vector3.ZERO)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func build() -> void:
	_gate()
	_ward()
	_palace()
	_portico()
	_dome()
	_north()
	K.add_built(st)
	K.flush()


func _solid(a: Vector3, b: Vector3) -> void:  # from corner to corner
	land.block((b - a).abs(), (a + b) * 0.5)


func _bar(size: Vector3, at: Vector3, col := TRIM, kind := 0.35) -> void:
	CastleKit.block(st, size, at, col, kind)


# ---------- the gate court: Chapter 6's ground, walls where they were ----------

func _gate() -> void:
	K.put("g_gate", Vector3(0, 0, GATE_Z))
	for s in [-1.0, 1.0]:
		K.put("g_gate_tower", Vector3(s * 6.1, 0, GATE_Z + 1.7))
		K.row(["g_rampart_gun"], Vector3(s * 8.0, 0, GATE_Z), Vector3(s * 18.0, 0, GATE_Z), 3, 4.0, S)
		K.put("g_tower", Vector3(s * 20.6, 0, GATE_Z - 0.5))
		_solid(Vector3(s * 2.9, 0, GATE_Z - 1.1), Vector3(s * 9.2, 16, GATE_Z + 4.6))
		_solid(Vector3(s * 2.05, 0, GATE_Z - 0.8), Vector3(s * 18.0, 6, GATE_Z + 0.8))
		_solid(Vector3(s * 16.3, 0, GATE_Z - 4.4), Vector3(s * 24.8, 16, GATE_Z + 3.8))
		# the service wings: stables east, bakehouse and stores west, each an arcade with rooms over it
		var x: float = s * 16.0
		K.row(["g_range"], Vector3(x, 0, GATE_Z - 4.0), Vector3(x, 0, -185.0), 8, 4.0, W * s)
		K.row(["g_range"], Vector3(s * 25.0, 0, GATE_Z - 4.0), Vector3(s * 25.0, 0, -185.0), 8, 4.0, E * s)
		K.row(["g_range"], Vector3(x, 0, -185.0), Vector3(s * 25.0, 0, -185.0), 2, 4.0, N)
		CastleKit.hip(st, Vector3(s * 20.5, 6.1, (GATE_Z - 4.0 - 185.0) * 0.5), 9.8, 33.0, 3.0, COPPER)
		_solid(Vector3(x, 0, GATE_Z - 3.0), Vector3(s * 25.0, 7, -185.0))


# ---------- the great ward: walls and towers 156 m from end to end ----------

func _ward() -> void:
	for s in [-1.0, 1.0]:
		K.row(["g_rampart"], Vector3(s * 24.0, 0, GATE_Z), Vector3(s * 49.0, 0, GATE_Z), 6, 4.0, S)
		K.row(["g_rampart"], Vector3(s * 49.0, 0, GATE_Z), Vector3(s * 78.0, 0, GATE_Z), 7, 4.0, S)
		K.row(["g_rampart"], Vector3(s * 78.0, 0, GATE_Z), Vector3(s * 78.0, 0, FRONT + 2.0), 12, 4.0, E * s)
		for x in [49.0, 78.0]:
			K.put("g_tower", Vector3(s * x, 0, GATE_Z))
			_solid(Vector3(s * x - 4.2, 0, GATE_Z - 4.2), Vector3(s * x + 4.2, 16, GATE_Z + 4.2))
		_solid(Vector3(s * 24.0, 0, GATE_Z - 0.9), Vector3(s * 78.0, 6.5, GATE_Z + 0.9))
		_solid(Vector3(s * 77.1, 0, GATE_Z), Vector3(s * 78.9, 6.5, FRONT + 2.0))


# ---------- the palace: 160 m by 97 m, a pavilion on every corner ----------

func _palace() -> void:
	var bays := ["g_bay_a", "g_bay_b"]
	var mid := [11]  # the middle bay of the south front is the doors'
	K.row(bays, Vector3(-58, 0, FRONT), Vector3(58, 0, FRONT), 23, 5.0, S, mid)
	K.row(bays, Vector3(-58, 0, BACK), Vector3(58, 0, BACK), 23, 5.0, N, mid)
	for s in [-1.0, 1.0]:
		K.row(bays, Vector3(s * 78.0, 0, FRONT - 20.0), Vector3(s * 78.0, 0, BACK + 20.0), 11, 5.0, E * s)
		for q in [[FRONT + 2.0, FRONT - 20.0], [BACK + 20.0, BACK - 2.0]]:
			var z0: float = q[0]
			var z1: float = q[1]
			var x0: float = s * 58.0
			var x1: float = s * 80.0
			var front: bool = q[0] == FRONT + 2.0
			K.row(bays, Vector3(x0, 0, z0 if front else z1), Vector3(x1, 0, z0 if front else z1), 4, 5.0, S if front else N)
			K.row(bays, Vector3(x1, 0, z0), Vector3(x1, 0, z1), 4, 5.0, E * s)
			for side in [[Vector3(x0, 21.6, z0), Vector3(x1, 21.6, z0), S], [Vector3(x0, 21.6, z1), Vector3(x1, 21.6, z1), N], [Vector3(x1, 21.6, z0), Vector3(x1, 21.6, z1), E * s], [Vector3(x0, 21.6, z0), Vector3(x0, 21.6, z1), W * s]]:
				K.row(["g_upper"], side[0], side[1], 4, 5.0, side[2])
			_bar(Vector3(22, 0.5, 22), Vector3((x0 + x1) * 0.5, 30.6, (z0 + z1) * 0.5))
			K.put("g_cap", Vector3((x0 + x1) * 0.5, 30.8, (z0 + z1) * 0.5))
			for c in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z1)]:  # corner piers close the joints
				_bar(Vector3(0.9, 30.4, 0.9), c + Vector3(0, 15.2, 0), PALE, 0.5)
	# roofs behind the balustrades, and a deck over what they leave
	_bar(Vector3(155, 0.4, 92), Vector3(0, 19.6, (FRONT + BACK) * 0.5), Color(0.45, 0.43, 0.4), 0.35)
	for z in [FRONT - 11.0, BACK + 11.0]:
		CastleKit.hip(st, Vector3(0, 19.8, z), 114.0, 20.0, 5.2, COPPER)
	for s in [-1.0, 1.0]:
		CastleKit.hip(st, Vector3(s * 67.0, 19.8, (FRONT + BACK) * 0.5), 20.0, 56.0, 5.2, COPPER)
	_solid(Vector3(-58, 0, FRONT), Vector3(58, 24, FRONT - 20.0))
	_solid(Vector3(-58, 0, BACK + 20.0), Vector3(58, 24, BACK))
	for s in [-1.0, 1.0]:
		_solid(Vector3(s * 58.0, 0, FRONT + 2.0), Vector3(s * 80.0, 24, BACK - 2.0))


## Ten columns 15 m tall at the top of a flight of steps, the crescent of Moonlit over them.
func _portico() -> void:
	var z := FRONT + 9.0
	_bar(Vector3(50, 1.44, 13.0), Vector3(0, 0.72, FRONT + 5.5), TRIM, 0.35)
	K.put("g_steps", Vector3(0, 0, FRONT + 12.0))
	for i in 10:
		var x := -22.5 + i * 5.0
		K.put("g_column", Vector3(x, 1.44, z))
		_solid(Vector3(x - 0.95, 1.4, z - 0.95), Vector3(x + 0.95, 9, z + 0.95))
	for x in [-22.5, 22.5]:
		K.put("g_column", Vector3(x, 1.44, z - 5.0))
		_solid(Vector3(x - 0.95, 1.4, z - 5.95), Vector3(x + 0.95, 9, z - 4.05))
	_bar(Vector3(48.0, 1.3, 2.2), Vector3(0, 16.7, z), TRIM, 0.35)
	_bar(Vector3(48.4, 1.1, 2.5), Vector3(0, 17.9, z), TRIM, 0.35)
	_bar(Vector3(50.2, 0.6, 3.6), Vector3(0, 18.7, z + 0.3), TRIM, 0.35)
	for s in [-1.0, 1.0]:
		_bar(Vector3(2.2, 2.4, 9.0), Vector3(s * 22.9, 17.2, z - 4.5), TRIM, 0.35)
		_bar(Vector3(3.4, 0.6, 9.5), Vector3(s * 23.4, 18.7, z - 4.6), TRIM, 0.35)
	_bar(Vector3(46, 0.3, 8.5), Vector3(0, 16.3, z - 4.5), PALE, 0.35)  # its ceiling
	K.put("g_pediment", Vector3(0, 19.0, z + 0.9))
	K.put("g_door", Vector3(0, 1.44, FRONT), S, Vector3(1.01, 0.9, 1.0))
	_bar(Vector3(5.2, 8.5, 0.8), Vector3(0, 17.6, FRONT - 0.5), PALE, 0.5)
	_solid(Vector3(-25, 0, FRONT - 1.0), Vector3(25, 1.44, FRONT + 12.0))
	_ramp(Vector3(0, 0, FRONT + 15.9), Vector3(0, 1.44, FRONT + 11.9), 50.0)
	land.ch._box(F, Vector3(9.0, 0.04, 20.0), Vector3(0, 0.022, -177.5), land.m("cobble"), false)
	land.ch._box(F, Vector3(118.0, 0.04, 9.0), Vector3(0, 0.026, -187.2 + 1.0), land.m("cobble"), false)


func _ramp(a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var body := StaticBody3D.new()
	land.ch.floors[F].add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, 0.3, d.length())
	cs.shape = sh
	body.add_child(cs)
	body.global_transform = Transform3D(Basis(Vector3.RIGHT, -atan2(d.y, absf(d.z)) * signf(d.z)), (a + b) * 0.5 - Vector3(0, 0.14, 0))


## The great block in the middle, and the moon dome on it: every soft toy in the kingdom sleeps under there.
func _dome() -> void:
	var h := 22.0
	for q in [[S, Vector3(-h, 21.0, DOME.z + h), Vector3(h, 21.0, DOME.z + h)], [N, Vector3(-h, 21.0, DOME.z - h), Vector3(h, 21.0, DOME.z - h)], [E, Vector3(h, 21.0, DOME.z + h), Vector3(h, 21.0, DOME.z - h)], [W, Vector3(-h, 21.0, DOME.z + h), Vector3(-h, 21.0, DOME.z - h)]]:
		K.row(["g_upper"], q[1], q[2], 9, 5.0, q[0])
	_bar(Vector3(44, 0.5, 44), DOME - Vector3(0, 0.25, 0), PALE, 0.5)
	for c in [Vector3(-h, 0, h), Vector3(h, 0, h), Vector3(-h, 0, -h), Vector3(h, 0, -h)]:
		_bar(Vector3(0.9, 9.6, 0.9), DOME + c - Vector3(0, 4.6, 0), PALE, 0.5)
		_bar(Vector3(2.2, 3.4, 2.2), DOME + c * 0.9 + Vector3(0, 1.7, 0))
		var urn := SphereMesh.new()
		urn.radius = 1.1
		urn.height = 2.2
		urn.radial_segments = 14
		urn.rings = 7
		CastleKit.add_mesh(st, urn, Transform3D(Basis(), DOME + c * 0.9 + Vector3(0, 4.3, 0)), COPPER, 0.75)
	K.put("g_dome", DOME)


## The terrace over the gardens, and the North Turret, where the Girl Creatures Club meets.
func _north() -> void:
	for i in 6:
		K.put("g_turret", TURRET + Vector3(0, i * 7.05, 0))
	K.put("g_cap", TURRET + Vector3(0, 42.3, 0), S, Vector3.ONE * 0.96)
	land.block(Vector3(16.5, 42, 16.5), TURRET + Vector3(0, 21, 0))
	land.block(Vector3(12.5, 42, 18.4), TURRET + Vector3(0, 21, 0))
	_bar(Vector3(5.2, 20, 0.8), Vector3(0, 10, BACK + 0.5), PALE, 0.5)
