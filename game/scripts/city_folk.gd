extends RefCounted
## Minnashore's citizens, out for the evening in Chapter 1. It's a rich, shady city and it isn't Tonkinese: nobody guards
## its streets. Everybody has a place to be: the cafe, the jeweller's window, the casino door, the fountain, the stalls.
## They're PalaceLife crowds (moved by the graphics chip), so the whole city costs a few draw calls and no thinking.

const F := "city"
const MEN := "citycoat"
const WOMEN := "citydress"
const WOOD := Color(0.30, 0.20, 0.13)
const IRON := Color(0.12, 0.12, 0.15)

var m  # mission.gd
var L: PalaceLife
var people: Array = []  # what disappears when they run indoors
var solids: Array = []


func _init(mission) -> void:
	m = mission
	L = PalaceLife.new(m)
	L.rng.seed = 77


func build() -> void:
	_casino()
	_jeweller()
	_pavements()
	_cafe()
	_fountain()
	_stalls()
	_shady_side()
	L._flush()
	for n in L.all_mmis:
		if n.has_meta("walks"):
			people.append(n)


## The bank's alarm has gone off and there's about to be a battle: everybody's indoors.
func run_indoors() -> void:
	for n in people:
		n.visible = false
	for b in solids:
		b.queue_free()
	solids.clear()


## Somebody standing (or sitting) still, whom you walk round rather than through.
func _one(look: String, p: Vector3, yaw: float, mode: int, size := 0.0, spd := 1.0, bits := -1) -> void:
	L.folk(F, look, p, yaw, mode, size, spd, -1.0, -1, -1.0, bits)
	solids.append(_block(p + Vector3(0, 0.7, 0), 0.28, 1.4))


func _block(c: Vector3, r: float, h: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	col.shape = s
	b.add_child(col)
	b.set_meta("keep", true)
	m.floors[F].add_child(b)
	b.global_position = m.ORIGIN[F] + c
	return b


func _facing(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


## People stood talking: each at their own spot, all turned to the middle.
func _chat(looks: Array, c: Vector3, spots: Array) -> void:
	for i in looks.size():
		var p: Vector3 = c + spots[i]
		_one(looks[i], p, _facing(p, c), L.CHAT, 0.0, 0.8 + 0.2 * i)


## The casino: lit doors, a red carpet between brass posts, the doorman, and three people deciding whether to go in.
func _casino() -> void:
	var d := Vector3(-7.92, 0, -14.0)
	m._box(F, Vector3(0.1, 2.7, 2.6), d + Vector3(0, 1.35, 0), m._mat(Color(0.35, 0.10, 0.14), 0.4), false)
	for z in [-0.6, 0.6]:
		m._box(F, Vector3(0.06, 2.3, 1.05), d + Vector3(0.05, 1.2, z), m._glow(Color(1.0, 0.72, 0.42), 1.1), false)
	m._box(F, Vector3(1.9, 0.02, 2.2), d + Vector3(0.98, 0.02, 0), m._mat(Color(0.48, 0.05, 0.08), 0.95), false)
	for z in [-1.25, 1.25]:
		m._cyl(F, 0.03, 0.03, 0.95, d + Vector3(1.5, 0.48, z), m._mat(Color(0.85, 0.65, 0.3), 0.3, 0.8), 8, false)
		m._cyl(F, 0.14, 0.16, 0.05, d + Vector3(1.5, 0.03, z), m._mat(Color(0.85, 0.65, 0.3), 0.3, 0.8), 10, false)
	_one(MEN, d + Vector3(0.5, 0, 1.55), -PI * 0.5, L.STILL, 0.0, 0.6, 0)
	_chat([WOMEN, MEN, WOMEN], Vector3(-6.7, 0, -10.6), [Vector3(-0.55, 0, 0.45), Vector3(0.55, 0, 0.3), Vector3(0, 0, -0.65)])


## Opal Jewellers: a bright window with velvet stands, and a couple who have been looking at it for a while.
func _jeweller() -> void:
	var w := Vector3(7.92, 0, -4.4)
	m._box(F, Vector3(0.1, 1.7, 3.2), w + Vector3(0, 1.45, 0), m._glow(Color(0.40, 0.62, 0.68), 0.35), false)
	m._box(F, Vector3(0.24, 0.12, 3.5), w + Vector3(-0.06, 2.36, 0), m._mat(IRON, 0.4, 0.6), false)
	m._box(F, Vector3(0.34, 0.5, 3.4), w + Vector3(-0.1, 0.3, 0), m._mat(Color(0.16, 0.16, 0.22), 0.5), false)
	for z in [-1.1, -0.35, 0.4, 1.15]:
		L.bit(F, "cone", w + Vector3(-0.12, 0.76, z), Color(0.10, 0.08, 0.20), Vector3(0.22, 0.34, 0.22))
		L.bit(F, "ball", w + Vector3(-0.14, 0.95, z), Color(0.95, 0.98, 1.0), Vector3(0.09, 0.09, 0.09), 0.0, 1.5)
	_one(WOMEN, Vector3(6.95, 0, -4.9), -PI * 0.5, L.WORK, L.ADMIRE, 0.8)
	_one(MEN, Vector3(6.9, 0, -4.1), -PI * 0.5 + 0.5, L.CHAT, 0.0, 0.7)


## Evening strollers. The pavement is narrow: they keep to the shop side and step round every tree and lamp.
func _pavements() -> void:
	for side in [-1.0, 1.0]:
		var line: Array = []
		for z0 in [14.0, -2.0, -18.0, -34.0, -54.0]:
			var tree: float = z0 + (2.0 if side > 0.0 else -2.0)
			line.append(Vector2(side * 7.35, tree + 6.0))
			line.append(Vector2(side * 6.0, tree + 4.3))
			line.append(Vector2(side * 6.0, tree - 1.5))
			line.append(Vector2(side * 7.35, tree - 3.0))
		for leg in [[0, 8], [8, 20]]:  # two stretches a side: nobody walks the whole street to and fro
			var there: Array = []
			for i in range(leg[0], leg[1]):
				there.append(line[i])
			var stops: Array = []
			for i in there.size():
				stops.append([there[i], 4.0 if i == there.size() - 1 else 0.0, L.IDLE, false, NAN])
			for i in range(there.size() - 2, 0, -1):
				stops.append([there[i], 0.0, L.IDLE, false, NAN])
			var row := L.add_path(stops, 1.05)
			for k in 3:
				L.on_path(F, WOMEN if (k + leg[0] / 8) % 2 == 0 else MEN, row, 0.0, k / 3.0 + 0.08)
	# a few crossing the square between the cafe, the street and the stalls, round the outside of the fountain
	var round := L.add_path([[Vector2(-4.5, -79), 0.0, L.IDLE, false, NAN], [Vector2(-11, -91), 0.0, L.IDLE, false, NAN], [Vector2(-18.4, -106), 7.0, L.ADMIRE, false, PI * 0.5],
		[Vector2(-11, -110), 0.0, L.IDLE, false, NAN], [Vector2(4, -112), 0.0, L.IDLE, false, NAN], [Vector2(11.5, -103), 0.0, L.IDLE, false, NAN],
		[Vector2(18.2, -91.5), 7.0, L.ADMIRE, false, -PI * 0.5], [Vector2(12, -87), 0.0, L.IDLE, false, NAN], [Vector2(4.5, -79), 0.0, L.IDLE, false, NAN]], 1.1)
	for k in 5:
		L.on_path(F, [WOMEN, MEN, MEN, WOMEN, MEN][k], round, 0.0, k / 5.0)


## The cafe's tables outside, a candle on each, and a waiter with an eye on them.
func _cafe() -> void:
	var tables := [[Vector3(-24.8, 0, -82.6), 0.3, [WOMEN, MEN]], [Vector3(-24.4, 0, -86.2), -0.5, [WOMEN, WOMEN]], [Vector3(-25.0, 0, -89.8), 0.2, [MEN]]]
	for t in tables:
		var c: Vector3 = t[0]
		L.bit(F, "cyl", c + Vector3(0, 0.66, 0), Color(0.85, 0.83, 0.78), Vector3(0.95, 0.05, 0.95))
		L.bit(F, "cyl", c + Vector3(0, 0.33, 0), IRON, Vector3(0.08, 0.66, 0.08))
		L.bit(F, "cyl", c + Vector3(0, 0.02, 0), IRON, Vector3(0.5, 0.04, 0.5))
		L.bit(F, "cyl", c + Vector3(0.1, 0.74, 0.05), Color(1.0, 0.75, 0.4), Vector3(0.09, 0.12, 0.09), 0.0, 2.2)
		for k in 2:
			var side := Vector3.RIGHT.rotated(Vector3.UP, t[1]) * (0.85 if k == 0 else -0.85)
			var yaw := _facing(c + side, c)
			L.bit(F, "box", c + side + Vector3(0, 0.36, 0), WOOD, Vector3(0.44, 0.05, 0.44), yaw)
			L.bit(F, "box", c + side * 1.24 + Vector3(0, 0.62, 0), WOOD, Vector3(0.44, 0.5, 0.05), yaw)
			for q in [Vector3(-0.18, 0, -0.18), Vector3(0.18, 0, -0.18), Vector3(-0.18, 0, 0.18), Vector3(0.18, 0, 0.18)]:
				L.bit(F, "box", c + side + q.rotated(Vector3.UP, yaw) + Vector3(0, 0.18, 0), IRON, Vector3(0.04, 0.36, 0.04), yaw)
			if k < t[2].size():
				_one(t[2][k], c + side, yaw, L.SIT, 2.0 if k == 0 else 0.0, 0.8)
		_block(c + Vector3(0, 0.35, 0), 0.42, 0.7)
	m._box(F, Vector3(0.1, 2.4, 9.6), Vector3(-27.92, 1.4, -86.2), m._glow(Color(1.0, 0.72, 0.42), 0.8), false)
	m._box(F, Vector3(1.9, 0.1, 10.0), Vector3(-27.0, 2.9, -86.2), Plush.fabric(Color(0.45, 0.10, 0.12)), false)
	_one("waiter", Vector3(-26.9, 0, -84.4), -PI * 0.5, L.STILL, 0.0, 0.7)


## The fountain: a child watching the water with a parent beside them, and somebody reading on a bench.
func _fountain() -> void:
	_one("kid", Vector3(-3.4, 0, -92.4), _facing(Vector3(-3.4, 0, -92.4), Vector3(0, 0, -96)), L.WORK, L.ADMIRE, 1.0)
	_one(WOMEN, Vector3(-4.3, 0, -92.0), _facing(Vector3(-4.3, 0, -92.0), Vector3(-3.4, 0, -92.4)), L.CHAT, 0.0, 0.7)
	_one(MEN, Vector3(7.6, 0.14, -88.0), PI, L.SIT, 1.0, 0.7)
	_chat([MEN, MEN, WOMEN, MEN], Vector3(7.0, 0, -108.6), [Vector3(-0.8, 0, 0.1), Vector3(0.1, 0, 0.8), Vector3(0.8, 0, -0.1), Vector3(-0.1, 0, -0.8)])


## Two evening stalls, each with its keeper behind the counter.
func _stalls() -> void:
	for s in [[Vector3(-21, 0, -108), 1.0], [Vector3(21, 0, -90), -1.0]]:
		var c: Vector3 = s[0]
		_one(MEN if s[1] > 0.0 else WOMEN, c + Vector3(-s[1] * 2.1, 0, 0), _facing(Vector3.ZERO, Vector3(s[1], 0, 0)), L.CHAT, 0.0, 0.9)
		for k in 6:
			L.bit(F, "ball", c + Vector3(-1.1 + k * 0.44, 1.0, 0.3 if k % 2 == 0 else -0.25), [Color(0.75, 0.22, 0.18), Color(0.85, 0.6, 0.2), Color(0.45, 0.55, 0.2)][k % 3], Vector3(0.24, 0.22, 0.24))


## And Minnashore's other side: two people outside the pawn shop who stop talking when you come near, a cat in the alley.
func _shady_side() -> void:
	_chat([MEN, MEN], Vector3(25.8, 0, -113.6), [Vector3(-0.5, 0, 0.35), Vector3(0.5, 0, -0.35)])
	L.folk(F, "cat", Vector3(15.2, 0, -58.6), 2.4, L.SIT)
