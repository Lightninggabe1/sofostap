extends RefCounted
## Chapter 7 dressed by hand, to the approved plans (design/plans/ch7-*.svg):
## Galbraith's Plot gate, the woodcutter's shack and its clearing, the deep wood, and the
## Beasts' castle. Small shapes and props go through PalaceLife's batches (a few draws each);
## anything you could walk into gets a collider. Gameplay spots (lanterns, lookouts, portals,
## the winch, the barricades, the cage, the bonfires) stay exactly where land7 puts them.

const Land := preload("res://scripts/land7.gd")
const LifeScript := preload("res://scripts/palace_life.gd")
const F := "orlov"

const BARK := Color(0.3, 0.22, 0.15)
const BARK_DK := Color(0.2, 0.14, 0.1)
const WOOD := Color(0.5, 0.36, 0.22)
const WOOD_DK := Color(0.34, 0.24, 0.15)
const STONE := Color(0.5, 0.5, 0.52)
const STONE_DK := Color(0.32, 0.32, 0.36)
const MOSS := Color(0.26, 0.4, 0.2)
const LEAF := Color(0.22, 0.38, 0.18)
const BONE := Color(0.86, 0.82, 0.7)
const BONE_DK := Color(0.66, 0.62, 0.5)
const STEEL := Color(0.42, 0.45, 0.5)
const CONCRETE := Color(0.62, 0.62, 0.6)
const SAFETY := Color(0.95, 0.72, 0.15)
const GLOW_GOLD := Color(1.0, 0.7, 0.32)
const GLOW_GREEN := Color(0.45, 1.0, 0.5)
const SHROOM := Color(0.4, 0.95, 0.85)
const WILDEN_GOLD := Color(0.85, 0.7, 0.25)

var ch  # chapter7.gd
var L  # PalaceLife: the batches
var land  # land7.gd


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	L = LifeScript.new(ch)
	L.rng.seed = 7707


func m(name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(F, name, p, yaw, scl, col, roll)


func b(kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(F, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


func solid(size: Vector3, center: Vector3, yaw := 0.0) -> void:
	land.block(size, center + Vector3(0, size.y * 0.5, 0), yaw)


## A log lying on its side along yaw (0: along x).
func log_(p: Vector3, len: float, r: float, yaw := 0.0, col := BARK) -> void:
	b("cyl", p, col, Vector3(r * 2.0, len, r * 2.0), yaw, 0.0, PI * 0.5)


func mushrooms(p: Vector3, n := 3, s := 1.0, glow := 1.2) -> void:
	for k in n:
		var a := k * 2.1 + p.x * 0.7
		var q := p + Vector3(cos(a) * 0.3, 0, sin(a) * 0.3) * s
		var ss := (0.7 + 0.22 * k) * s
		b("cyl", q + Vector3(0, 0.14 * ss, 0), Color(0.85, 0.9, 0.8), Vector3(0.07, 0.28, 0.07) * ss)
		b("ball", q + Vector3(0, 0.3 * ss, 0), SHROOM, Vector3(0.32, 0.14, 0.32) * ss, 0.0, glow)


func mushroom_ring(c: Vector3, r: float, n: int) -> void:
	for k in n:
		var a := k * TAU / n
		var q := c + Vector3(cos(a) * r, 0, sin(a) * r)
		var ss := 0.75 + 0.3 * fmod(k * 0.37, 1.0)
		b("cyl", q + Vector3(0, 0.12 * ss, 0), Color(0.85, 0.9, 0.8), Vector3(0.06, 0.24, 0.06) * ss)
		b("ball", q + Vector3(0, 0.26 * ss, 0), SHROOM, Vector3(0.28, 0.12, 0.28) * ss, 0.0, 1.2)


func rock(p: Vector3, s: float, yaw := 0.0, col := STONE_DK) -> void:
	b("ball", p + Vector3(0, s * 0.3, 0), col, Vector3(s * 1.2, s * 0.75, s), yaw)
	b("ball", p + Vector3(0, s * 0.62, 0), MOSS, Vector3(s * 0.8, s * 0.22, s * 0.7), yaw)


func bones(p: Vector3, yaw := 0.0, s := 1.0) -> void:
	log_(p + Vector3(0, 0.07 * s, 0), 0.9 * s, 0.06 * s, yaw, BONE)
	b("ball", p + Vector3(cos(yaw) * 0.45 * s, 0.08 * s, -sin(yaw) * 0.45 * s), BONE, Vector3(0.18, 0.14, 0.18) * s)
	b("ball", p + Vector3(-cos(yaw) * 0.45 * s, 0.08 * s, sin(yaw) * 0.45 * s), BONE, Vector3(0.18, 0.14, 0.18) * s)


func skull(p: Vector3, yaw := 0.0, s := 1.0) -> void:
	b("ball", p + Vector3(0, 0.16 * s, 0), BONE, Vector3(0.34, 0.3, 0.4) * s, yaw)
	b("box", p + Vector3(0, 0.06 * s, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 0.12 * s, BONE_DK, Vector3(0.24, 0.1, 0.2) * s, yaw)
	for side in [-1.0, 1.0]:
		var e := Vector3(cos(yaw) * side * 0.08, 0.2, -sin(yaw) * side * 0.08) * s + Vector3(sin(yaw), 0, cos(yaw)) * 0.17 * s
		b("ball", p + e, Color(0.05, 0.05, 0.05), Vector3(0.08, 0.08, 0.05) * s, yaw)


## A green Beast fire: a stone ring, logs and green flame blobs that glow (no light).
func green_fire(p: Vector3, r := 1.2) -> void:
	for k in 9:
		var a := k * TAU / 9.0
		rock(p + Vector3(cos(a) * r, 0, sin(a) * r), 0.42, a, STONE_DK)
	for k in 3:
		log_(p + Vector3(0, 0.18, 0), r * 1.3, 0.12, k * 1.05, BARK_DK)
	b("cone", p + Vector3(0, 0.75, 0), GLOW_GREEN, Vector3(0.9, 1.3, 0.9) * r, 0.0, 3.0)
	b("cone", p + Vector3(0.25, 0.5, 0.15) * r, Color(0.7, 1.0, 0.6), Vector3(0.5, 0.8, 0.5) * r, 0.0, 3.0)
	solid(Vector3(r * 2.2, 0.8, r * 2.2), p)


func build() -> void:
	_plot()
	_shack()
	_clearing()
	_deep_wood()
	_castle_outside()
	_yard()
	_hall()
	L._flush()


# ======================================================================== 1. Galbraith's Plot

func _plot() -> void:
	# 1 the factory gate: two open steel leaves, posts with lamps, the gatehouse dressed
	for side in [-1.0, 1.0]:
		var post := Vector3(side * 3.5, 0, Land.FENCE_Z)
		b("box", post + Vector3(0, 1.8, 0), STEEL.darkened(0.2), Vector3(0.4, 3.6, 0.4))
		b("ball", post + Vector3(0, 3.75, 0), GLOW_GOLD, Vector3(0.36, 0.36, 0.36), 0.0, 3.0)
		# the leaf swung open, inward (north), at 40 degrees
		var hinge := post
		var yaw: float = side * 0.7
		var dir := Vector3(-side * cos(0.7), 0, -sin(0.7))
		for k in 5:
			b("box", hinge + dir * (0.35 + k * 0.7) + Vector3(0, 1.3, 0), STEEL, Vector3(0.08, 2.4, 0.08), yaw)
		b("box", hinge + dir * 1.75 + Vector3(0, 2.45, 0), STEEL, Vector3(3.4, 0.1, 0.1), -yaw)
		b("box", hinge + dir * 1.75 + Vector3(0, 0.2, 0), STEEL, Vector3(3.4, 0.1, 0.1), -yaw)
		solid(Vector3(3.4, 2.6, 0.3), hinge + dir * 1.75, -yaw)
	# the gatehouse: a window, a door, a sign, a barrier arm raised
	var gh := Vector3(-6, 0, Land.FENCE_Z + 2.5)
	b("box", gh + Vector3(0, 1.6, -2.02), Color(0.55, 0.75, 0.9), Vector3(2.2, 1.0, 0.05), 0.0, 0.5)
	b("box", gh + Vector3(2.02, 1.0, 0), Color(0.3, 0.32, 0.36), Vector3(0.05, 2.0, 0.9))
	b("box", gh + Vector3(0, 3.5, 0), Color(0.3, 0.3, 0.32), Vector3(4.4, 0.2, 4.4))
	b("box", Vector3(-2.6, 1.0, Land.FENCE_Z - 0.4), Color(0.85, 0.2, 0.2), Vector3(0.2, 2.0, 0.2))
	b("box", Vector3(-2.6, 2.6, Land.FENCE_Z - 0.4), Color(0.95, 0.95, 0.95), Vector3(0.12, 3.2, 0.12), 0.0, 0.0, 0.1)
	ch._sign(F, "GATE 3 · SHIFT ENDS 18:00", Vector3(-6, 2.6, Land.FENCE_Z + 0.25), PI, Color(1, 1, 1), 40)
	# 2 the loading yard (east): pallets, crates, a cart, a forklift worker
	b("box", Vector3(11.5, 0.04, 135.5), Color(0.55, 0.55, 0.52), Vector3(13, 0.02, 7))
	for x in [5.2, 17.8]:  # painted bay lines
		b("box", Vector3(x, 0.06, 135.5), SAFETY, Vector3(0.12, 0.02, 7))
	for p in [Vector3(6.5, 0, 133.5), Vector3(8.3, 0, 133.5), Vector3(6.5, 0, 135.3)]:
		b("box", p + Vector3(0, 0.07, 0), WOOD, Vector3(1.5, 0.14, 1.5))
		m("Crate_Wooden", p + Vector3(0, 0.14, 0), 0.1 * p.x, 1.1)
	m("Crate_Wooden", Vector3(6.6, 1.25, 133.5), 0.4, 1.0)
	solid(Vector3(3.6, 1.4, 3.6), Vector3(7.4, 0, 134.4))
	for p in [Vector3(14, 0, 136.5), Vector3(15.8, 0, 136.5)]:
		m("Crate_Metal", p, 0.0, 1.1)
	solid(Vector3(3.6, 1.2, 1.8), Vector3(14.9, 0, 136.5))
	m("Stall_Cart_Empty", Vector3(12.3, 0, 134.1), PI * 0.5, 1.1)
	solid(Vector3(3.0, 1.4, 2.2), Vector3(12.3, 0, 134.1))
	m("Barrel", Vector3(17.2, 0, 132.8), 0.0, 1.0)
	m("Barrel", Vector3(17.2, 0, 134.0), 0.6, 1.0)
	solid(Vector3(1.2, 1.2, 2.4), Vector3(17.2, 0, 133.4))
	# 3 the send-off: the notice board, a bench, a lamp-post
	var nb := Vector3(-13, 0, 133.7)
	b("box", nb + Vector3(-1.4, 1.0, 0), WOOD_DK, Vector3(0.15, 2.0, 0.15))
	b("box", nb + Vector3(1.4, 1.0, 0), WOOD_DK, Vector3(0.15, 2.0, 0.15))
	b("box", nb + Vector3(0, 1.45, 0), Color(0.62, 0.48, 0.3), Vector3(3.0, 1.0, 0.1))
	for k in 4:  # pinned papers
		b("box", nb + Vector3(-1.0 + k * 0.65, 1.45 + (0.18 if k % 2 else -0.12), -0.06), Color(0.95, 0.93, 0.85), Vector3(0.45, 0.5, 0.02), 0.0, 0.0, 0.05 * (k - 1.5))
	solid(Vector3(3.2, 2.0, 0.4), nb)
	ch._sign(F, "DO NOT ENTER THE FOREST\nAFTER DARK", nb + Vector3(0, 2.2, -0.1), 0.0, Color(1.0, 0.75, 0.6), 34)
	m("Bench", Vector3(-12.5, 0, 129.5), PI, 1.1)
	solid(Vector3(2.0, 0.6, 0.7), Vector3(-12.5, 0, 129.5))
	# 4 the magical gate: runes, rune stones round its foot, a brass sun on top
	var g := Land.MAGIC_GATE
	for side in [-1.0, 1.0]:
		for k in 4:
			b("box", g + Vector3(side * 2.2, 1.0 + k * 1.2, 0.47), Color(0.75, 0.55, 1.0), Vector3(0.36, 0.36, 0.04), PI * 0.25, 1.2)
		rock(g + Vector3(side * 3.1, 0, 0.6), 0.55, side, Color(0.42, 0.4, 0.5))
	b("cyl", g + Vector3(0, 6.6, 0), Color(0.82, 0.62, 0.25), Vector3(1.2, 0.2, 1.2), 0.0, 0.5, PI * 0.5)
	b("ring", g + Vector3(0, 3.0, 0), Color(0.6, 0.45, 0.9), Vector3(3.6, 3.6, 3.6), 0.0, 0.5, PI * 0.5)
	# the trees close in to the north: a fringe of ferns and two rocks either side of the path
	for p in [Vector3(-3.2, 0, 119), Vector3(3.6, 0, 117.5)]:
		rock(p, 0.8, p.x)
	# people: Mr Galbraith waving, the gate guard, a worker going home
	L.folk(F, "scribe", Vector3(3.6, 0, 131.0), PI + 0.5, LifeScript.CHAT, 0.0, 1.0, -1.0, -1, 1.05)
	L.folk(F, "soldier", Vector3(-7, 0, 140.6) + Vector3(0, 0, -1.0), PI, LifeScript.STILL, 0.0, 1.0, -1.0, -1, 1.0)
	L.folk(F, "porter", Vector3(16.5, 0, 133.6) + Vector3(0, 0, 1.6), PI * 0.5, LifeScript.WORK, 1.0)


# ======================================================================== 2. the shack

func _shack() -> void:
	var c := Land.SHACK
	# --- front room: hearth, table and benches, coat hooks, shelf
	var h := Land.HEARTH
	b("box", h + Vector3(-0.9, 1.9, 0), STONE_DK, Vector3(0.9, 1.4, 1.4))  # the chimney breast
	b("box", h + Vector3(-0.55, 1.25, 0), WOOD_DK, Vector3(0.4, 0.12, 1.9))  # mantel
	m("CandleStick", h + Vector3(-0.55, 1.32, -0.6), 0.0, 1.0)
	m("Pot_1", h + Vector3(-0.3, 0.0, 0.6), 0.0, 1.0)
	m("Bucket_Wooden_1", h + Vector3(0.2, 0.0, -0.9), 0.0, 1.0)
	for k in 3:
		log_(h + Vector3(0.1, 0.1 + k * 0.14, 1.1), 0.7, 0.07, PI * 0.5, BARK)
	var t := c + Vector3(0, 0, 1.2)  # the table, centred in the front room
	m("Table_Large", t, 0.0, Vector3(0.9, 1.0, 0.75))
	m("Bench", t + Vector3(-0.95, 0, 0), 0.0, 1.0)  # the table and benches run north-south
	m("Bench", t + Vector3(0.95, 0, 0), PI, 1.0)
	solid(Vector3(2.4, 0.8, 3.0), t)
	m("Mug", t + Vector3(0.1, 0.82, -0.6), 0.0, 1.0)
	m("Mug", t + Vector3(-0.2, 0.82, 0.4), 1.0, 1.0)
	m("Table_Plate", t + Vector3(0.25, 0.82, -0.1), 0.0, 1.0)
	# a small table lantern: a base, a glowing glass, a cap and a handle
	b("box", t + Vector3(0.25, 0.84, 0.45), WOOD_DK, Vector3(0.22, 0.04, 0.22))
	b("box", t + Vector3(0.25, 0.97, 0.45), GLOW_GOLD, Vector3(0.16, 0.22, 0.16), 0.0, 3.0)
	b("cone", t + Vector3(0.25, 1.13, 0.45), WOOD_DK, Vector3(0.24, 0.1, 0.24))
	b("ring", t + Vector3(0.25, 1.22, 0.45), Color(0.3, 0.3, 0.3), Vector3(0.12, 0.12, 0.12), 0.0, 0.0, PI * 0.5)
	m("Peg_Rack", c + Vector3(4.82, 1.6, 0.8), -PI * 0.5, 1.0)  # coat hooks, east wall
	for k in 3:  # coats on the hooks
		b("box", c + Vector3(4.7, 1.05, 0.2 + k * 0.55), [Color(0.5, 0.2, 0.18), Color(0.25, 0.3, 0.45), Color(0.35, 0.4, 0.25)][k], Vector3(0.12, 0.9, 0.42))
	m("Shelf_Simple", c + Vector3(1.8, 1.6, 3.85), PI, 1.0)
	m("Bottle_1", c + Vector3(1.5, 1.72, 3.8), 0.0, 1.0)
	m("Pot_1", c + Vector3(2.2, 1.72, 3.8), 0.0, 0.7)
	m("Rope_1", c + Vector3(3.9, 0.0, 3.4), 0.0, 1.0)
	m("Axe_Bronze", c + Vector3(4.6, 0.8, 3.6), 0.0, 1.0, Color.WHITE, 0.2)
	b("box", c + Vector3(-1.5, 0.07, 2.1), Color(0.55, 0.22, 0.18), Vector3(2.4, 0.02, 1.6))  # a rag rug by the fire
	# --- back room: bunks get blankets and pillows, a chest, a candle
	var blankets := [Color(0.6, 0.25, 0.2), Color(0.3, 0.4, 0.55), Color(0.45, 0.5, 0.3), Color(0.55, 0.45, 0.3)]
	for i in Land.BUNKS.size():
		var bk: Vector3 = Land.BUNKS[i]
		b("box", bk + Vector3(0, 0.44, 0.15), blankets[i], Vector3(0.86, 0.08, 1.4))
		b("box", bk + Vector3(0, 0.48, -0.7), Color(0.9, 0.88, 0.82), Vector3(0.6, 0.12, 0.35))
		for corner in [Vector3(-0.42, 0, -0.92), Vector3(0.42, 0, -0.92), Vector3(-0.42, 0, 0.92), Vector3(0.42, 0, 0.92)]:
			b("box", bk + corner + Vector3(0, 0.35, 0), WOOD_DK, Vector3(0.08, 0.7, 0.08))
	m("Chest_Wood", c + Vector3(-4.2, 0, -3.3), PI * 0.5, 0.9)
	m("Nightstand_Shelf", c + Vector3(4.3, 0, -1.4), -PI * 0.5, 0.9)
	m("Candle_1", c + Vector3(4.3, 0.72, -1.4), 0.0, 1.0)
	b("ball", c + Vector3(4.3, 0.95, -1.4), GLOW_GOLD, Vector3(0.06, 0.1, 0.06), 0.0, 3.0)
	# the loft ladder (north-east corner of the back room) and the loft floor above
	for side in [-0.3, 0.3]:
		b("box", c + Vector3(3.8 + side, 1.5, -3.5), WOOD_DK, Vector3(0.07, 3.0, 0.07))
	for k in 8:
		b("box", c + Vector3(3.8, 0.3 + k * 0.36, -3.5), WOOD, Vector3(0.6, 0.05, 0.06))
	b("box", c + Vector3(0, 3.02, -2.6), WOOD_DK, Vector3(9.4, 0.1, 2.6))
	m("Crate_Wooden", c + Vector3(-2.6, 3.07, -2.8), 0.3, 0.8)
	m("Bag", c + Vector3(-1.2, 3.07, -2.6), 0.0, 1.0)
	# --- the porch: posts, a rail, a lantern hook, boots by the door
	for x in [-4.8, -1.6, 1.6, 4.8]:
		b("cyl", c + Vector3(x, 1.5, Land.SHACK_D * 0.5 + 2.1), WOOD_DK, Vector3(0.18, 3.0, 0.18))
	b("box", c + Vector3(-3.2, 0.75, Land.SHACK_D * 0.5 + 2.1), WOOD, Vector3(3.2, 0.08, 0.08))
	b("box", c + Vector3(3.2, 0.75, Land.SHACK_D * 0.5 + 2.1), WOOD, Vector3(3.2, 0.08, 0.08))
	b("box", c + Vector3(1.2, 0.12, Land.SHACK_D * 0.5 + 0.5), BARK_DK, Vector3(0.18, 0.24, 0.32))
	b("box", c + Vector3(1.45, 0.12, Land.SHACK_D * 0.5 + 0.5), BARK_DK, Vector3(0.18, 0.24, 0.32))
	# Smanbow and Fizz's bedrolls under the eaves (east end of the porch)
	for p in Land.OUTSIDE_BEDS:
		b("box", (p as Vector3) + Vector3(0, 0.08, 0), Color(0.42, 0.32, 0.55), Vector3(0.8, 0.12, 1.7), 0.4)
		b("box", (p as Vector3) + Vector3(-0.2, 0.15, -0.62), Color(0.85, 0.82, 0.75), Vector3(0.45, 0.12, 0.3), 0.4)
	# the chimney on the roof, and smoke-stained stones round it
	b("box", c + Vector3(-4.2, 4.6, 1.6), STONE_DK, Vector3(0.9, 2.2, 0.9))


# ======================================================================== the clearing

func _clearing() -> void:
	var c := Land.SHACK
	# the woodpile (west of the path, by the yard) and the chopping block with its axe
	var wp := Vector3(-16, 0, 35.8)
	for row in 4:
		for k in 5 - row:
			log_(wp + Vector3(-1.2 + k * 0.6 + row * 0.3, 0.18 + row * 0.32, 0), 2.6, 0.17, PI * 0.5, BARK if (k + row) % 2 else WOOD)
	b("box", wp + Vector3(0, 1.75, 0), WOOD_DK, Vector3(3.6, 0.08, 3.0), 0.0)  # a little roof over it
	for x in [-1.7, 1.7]:
		b("box", wp + Vector3(x, 0.85, -1.3), WOOD_DK, Vector3(0.12, 1.7, 0.12))
		b("box", wp + Vector3(x, 0.85, 1.3), WOOD_DK, Vector3(0.12, 1.7, 0.12))
	solid(Vector3(3.6, 1.7, 3.0), wp)
	var cb := Vector3(-12, 0, 41)
	b("cyl", cb + Vector3(0, 0.3, 0), WOOD, Vector3(0.9, 0.6, 0.9))
	b("cyl", cb + Vector3(0, 0.61, 0), Color(0.7, 0.55, 0.35), Vector3(0.86, 0.02, 0.86))
	m("Axe_Bronze", cb + Vector3(0, 0.62, 0), 0.6, 1.1, Color.WHITE, 0.5)
	for k in 5:  # split logs round it
		log_(cb + Vector3(cos(k * 1.3) * 1.0, 0.1, sin(k * 1.3) * 1.0), 0.5, 0.1, k * 0.9, WOOD)
	solid(Vector3(0.9, 0.6, 0.9), cb)
	# the well (north-east): stone ring, roof, bucket and rope
	var wl := Vector3(10.0, 0, 24.0)
	for x in [-0.95, 0.95]:
		b("box", wl + Vector3(x, 1.1, 0), WOOD_DK, Vector3(0.14, 2.2, 0.14))
	b("box", wl + Vector3(0, 2.25, 0), WOOD_DK, Vector3(2.2, 0.12, 0.14))
	b("box", wl + Vector3(0, 2.55, 0), Color(0.3, 0.24, 0.2), Vector3(2.6, 0.08, 1.6), 0.0, 0.0, 0.0)
	b("cyl", wl + Vector3(0, 1.4, 0), Color(0.6, 0.5, 0.35), Vector3(0.02, 1.7, 0.02))
	m("Bucket_Wooden_1", wl + Vector3(0, 0.95, 0), 0.0, 1.0)
	m("Bucket_Wooden_1", wl + Vector3(1.3, 0, 0.7), 0.0, 1.0)
	# a lookout post at each lookout (a short platform, a rail)
	for id in Land.LOOKOUTS:
		var p: Vector3 = Land.LOOKOUTS[id]
		var out := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
		var yaw := atan2(out.x, out.z)
		b("box", p + Vector3(0, 0.1, 0), WOOD, Vector3(2.0, 0.2, 2.0), yaw)
		b("box", p + out * 0.95 + Vector3(0, 0.6, 0), WOOD_DK, Vector3(2.0, 0.08, 0.1), yaw)
		for s in [-0.95, 0.95]:
			b("box", p + out * 0.95 + Vector3(out.z * s, 0.5, -out.x * s), WOOD_DK, Vector3(0.1, 1.0, 0.1), yaw)
		mushrooms(p + out * 2.4 + Vector3(out.z, 0, -out.x) * -1.6, 3, 1.1)
	# the clearing's edge: stumps of the trees the woodcutter felled, a sawhorse, a cart
	for p in [Vector3(-11, 0, 18), Vector3(14, 0, 43), Vector3(-20, 0, 40), Vector3(17, 0, 16), Vector3(-7, 0, 12)]:
		b("cyl", p + Vector3(0, 0.3, 0), BARK, Vector3(1.1, 0.6, 1.1))
		b("cyl", p + Vector3(0, 0.61, 0), Color(0.72, 0.58, 0.38), Vector3(1.0, 0.02, 1.0))
		mushrooms(p + Vector3(0.6, 0, 0.4), 2, 0.8)
		solid(Vector3(1.0, 0.6, 1.0), p)
	var saw := Vector3(-9, 0, 26)
	for k in 2:
		b("box", saw + Vector3(-0.6 + k * 1.2, 0.45, 0), WOOD_DK, Vector3(0.1, 0.9, 0.9), 0.0, 0.0, 0.0)
	log_(saw + Vector3(0, 0.95, 0), 2.4, 0.18, 0.0, BARK)
	solid(Vector3(2.4, 1.1, 0.9), saw)
	m("Stall_Cart_Empty", Vector3(15, 0, 36), -0.6, 1.0)
	solid(Vector3(2.6, 1.4, 2.0), Vector3(15, 0, 36), 0.6)
	# rocks and ferns hug the tree ring (never in the middle: the defence needs room)
	for k in 14:
		var a := k * TAU / 14.0 + 0.2
		var r := 20.5 + fmod(k * 1.7, 2.0)
		var p := Vector3(c.x + cos(a) * r, 0, c.z + 2 + sin(a) * r)
		if absf(p.x) < 5.0:
			continue  # the paths in, north and south
		if k % 3 == 0:
			rock(p, 0.9, a)
	# the castle's green glow, far off through the gap to the north (a soft green glimmer)
	b("ball", Vector3(2, 9, -60), GLOW_GREEN, Vector3(5, 3, 1), 0.0, 0.5)


# ======================================================================== 3. the deep wood

func _deep_wood() -> void:
	# 1 the stream: reeds, rocks and the stepping stones' mossy tops
	for k in 26:
		var x := -66.0 + k * 5.3 + fmod(k * 2.3, 2.0)
		if absf(x - 0.5) < 5.0:
			continue  # the crossing
		var side := 1.0 if k % 2 else -1.0
		var p := Vector3(x, 0, Land.STREAM_Z + side * 2.2)
		if k % 3 == 0:
			rock(p, 0.6, k)
		for r in 3:
			b("cyl", p + Vector3(0.3 * r - 0.3, 0.5, 0.2 * r), Color(0.35, 0.45, 0.25), Vector3(0.05, 1.0, 0.05), 0.0, 0.0, 0.1 * (r - 1))
	# 2 the fallen giant: bark ridges, a burst of roots at its foot, a branch, moss and shrooms
	var a: Vector3 = Land.LOG[0]
	var e: Vector3 = Land.LOG[1]
	var d := e - a
	var yaw := atan2(d.x, d.z)
	for k in 5:
		var q := a + d * (0.15 + k * 0.18)
		b("box", q + Vector3(0, 2.25, 0), MOSS, Vector3(1.4, 0.12, 2.2), yaw)
		if k % 2 == 0:
			mushrooms(q + Vector3(0, 2.3, 0) + Vector3(d.z, 0, -d.x).normalized() * 0.6, 3, 0.9)
	for k in 7:
		var ang := k * TAU / 7.0
		b("cyl", e + Vector3(cos(ang) * 1.6, 1.0 + sin(ang) * 1.2, 0) + d.normalized() * 0.5, BARK_DK, Vector3(0.35, 3.0, 0.35), yaw, 0.0, ang)
	b("cyl", a + d * 0.55 + Vector3(0, 3.2, 0), BARK, Vector3(0.4, 4.0, 0.4), yaw + 0.8, 0.0, 0.5)
	# 3 the moonlit glade: a mushroom ring round the moonbeam, flowers, a mossy stone seat
	var gl := Land.GLADE
	mushroom_ring(gl + Vector3(4.5, 0, 4.0), 1.5, 8)
	mushroom_ring(gl + Vector3(-5.0, 0, -4.5), 1.2, 6)
	for k in 12:
		var ang := k * TAU / 12.0
		var p := gl + Vector3(cos(ang) * 6.5, 0, sin(ang) * 6.0)
		b("ball", p + Vector3(0, 0.25, 0), Color(0.8, 0.85, 1.0), Vector3(0.2, 0.2, 0.2), 0.0, 0.5)  # moonflowers
		b("cyl", p + Vector3(0, 0.12, 0), LEAF, Vector3(0.04, 0.25, 0.04))
	rock(gl + Vector3(-6.5, 0, 2.5), 1.1, 0.3)
	rock(gl + Vector3(6.0, 0, -5.0), 0.9, 1.1)
	solid(Vector3(2.2, 1.0, 1.8), gl + Vector3(-6.5, 0, 2.5))
	# 4 the Wilden post: a thorn fence (with its gap to the east, toward the track), two braziers,
	# gold Tonkinese marks on the stone, a lean-to of woven leaves, a drum
	var po := Land.POST
	for k in 22:
		var ang := k * TAU / 22.0
		if absf(ang - 0.0) < 0.45 or absf(ang - TAU) < 0.45:
			continue  # the way in (east)
		var p := po + Vector3(cos(ang) * 7.5, 0, sin(ang) * 7.5)
		b("cone", p + Vector3(0, 0.7, 0), Color(0.24, 0.32, 0.16), Vector3(1.4, 1.4, 1.4), ang)
		b("cone", p + Vector3(0, 0.9, 0) + Vector3(-sin(ang), 0, cos(ang)) * 0.6, Color(0.3, 0.38, 0.2), Vector3(0.6, 1.4, 0.6), ang, 0.0, 0.6)
	for side in [-1.0, 1.0]:
		var br := po + Vector3(5.5, 0, side * 3.8)
		b("cyl", br + Vector3(0, 0.5, 0), STONE_DK, Vector3(0.7, 1.0, 0.7))
		b("cone", br + Vector3(0, 1.3, 0), GLOW_GOLD, Vector3(0.6, 0.9, 0.6), 0.0, 3.0)
		solid(Vector3(0.8, 1.2, 0.8), br)
	for k in 4:  # the stone's gold marks, on all four faces
		var ang := k * PI * 0.5
		b("box", po + Vector3(sin(ang) * 1.12, 1.4, cos(ang) * 1.12), WILDEN_GOLD, Vector3(0.9, 0.12, 0.04), ang, 1.2)
		b("box", po + Vector3(sin(ang) * 1.12, 1.0, cos(ang) * 1.12), WILDEN_GOLD, Vector3(0.12, 0.6, 0.04), ang, 1.2)
	m("Barrel", po + Vector3(-4.6, 0, -3.2), 0.0, 1.0)
	b("cyl", po + Vector3(3.0, 0.45, 3.4), BARK, Vector3(0.9, 0.9, 0.9))  # a hollow-log drum
	b("cyl", po + Vector3(3.0, 0.91, 3.4), Color(0.55, 0.65, 0.35), Vector3(0.86, 0.02, 0.86))
	# beasts' marks along the track: claw-scored trees, bones, a skull on a stake
	for p in [Vector3(-12, 0, -34), Vector3(18, 0, -64), Vector3(-6, 0, -74)]:
		bones(p, p.x, 1.0)
	b("cyl", Vector3(8, 1.0, -78), BARK_DK, Vector3(0.12, 2.0, 0.12))
	skull(Vector3(8, 1.95, -78), PI * 0.2, 1.0)
	# glowing mushrooms where the track bends, so the way reads at night
	for p in [Vector3(-2, 0, -12), Vector3(8, 0, -34), Vector3(15, 0, -44), Vector3(9, 0, -62), Vector3(2, 0, -80)]:
		mushrooms(p, 3, 1.1)


# ======================================================================== 4. the castle

func _castle_outside() -> void:
	# the gate group's hide in the trees: a torch stuck in the ground, ferns, a log to crouch by
	var gw := Land.GATE_WAIT
	b("cyl", gw + Vector3(-6, 0.7, -3), WOOD_DK, Vector3(0.1, 1.4, 0.1))
	b("cone", gw + Vector3(-6, 1.55, -3), GLOW_GOLD, Vector3(0.28, 0.4, 0.28), 0.0, 3.0)
	log_(gw + Vector3(3.5, 0.3, -2.0), 3.4, 0.3, 0.2, BARK)
	solid(Vector3(3.4, 0.6, 0.6), gw + Vector3(3.5, 0, -2.0), 0.2)
	# skulls on stakes either side of the gate: the Beasts' welcome
	for side in [-1.0, 1.0]:
		var s := Land.GATE + Vector3(side * 5.2, 0, 1.8)
		b("cyl", s + Vector3(0, 1.1, 0), BARK_DK, Vector3(0.12, 2.2, 0.12))
		skull(s + Vector3(0, 2.15, 0), 0.0, 1.3)
	# the root hollow: roots spilling out round its mouth, its lantern's mossy rock
	var ho := Land.HOLLOW_OUT
	for k in 6:
		var ang := -PI * 0.5 + k * PI / 5.0
		b("cyl", ho + Vector3(-1.2, 0.5, 0) + Vector3(0, sin(ang) * 1.8, cos(ang) * 1.8), BARK_DK, Vector3(0.3, 1.8, 0.3), 0.0, 0.0, 0.9)
	rock(ho + Vector3(-2.5, 0, 4.5), 0.8, 0.4)
	mushrooms(ho + Vector3(-3.5, 0, -2.5), 3, 1.0)
	# claw marks and bones round the palisade's foot (outside)
	for p in [Vector3(-20, 0, -112.5), Vector3(14, 0, -112.5), Vector3(-37.5, 0, -150), Vector3(37.5, 0, -136)]:
		bones(p, p.x * 0.3)


func _yard() -> void:
	# four green fire pits: the yard's only light; the ghosts turn solid near them
	var pits := [Vector3(-20, 0, -125), Vector3(20, 0, -127), Vector3(-22, 0, -150), Vector3(24, 0, -152)]
	for i in pits.size():
		green_fire(pits[i], 1.2)
		ch.night.glow_spot("pit_%d" % i, pits[i], 5.0)
	# gnawed logs (cover) and the bone pile
	for g in [[Vector3(-14, 0, -138), 0.4], [Vector3(14, 0, -122), -0.3], [Vector3(26, 0, -140), 1.2]]:
		var p: Vector3 = g[0]
		var yaw: float = g[1]
		log_(p + Vector3(0, 0.45, 0), 4.0, 0.45, yaw, BARK)
		for k in 3:  # tooth marks
			b("box", p + Vector3(cos(yaw) * (-1.0 + k), 0.88, -sin(yaw) * (-1.0 + k)), Color(0.62, 0.48, 0.3), Vector3(0.3, 0.06, 0.5), yaw)
		solid(Vector3(4.0, 0.9, 0.9), p, yaw)
	var bp := Vector3(29, 0, -123)
	for k in 14:
		var ang := k * 2.4
		bones(bp + Vector3(cos(ang) * (0.4 + k * 0.12), 0.1 * (k % 3), sin(ang) * (0.4 + k * 0.12)), ang, 1.2)
	skull(bp + Vector3(0, 0.5, 0), 0.6, 1.4)
	skull(bp + Vector3(1.2, 0.2, 0.8), 2.0, 1.1)
	b("ball", bp + Vector3(0, 0.3, 0), BONE_DK, Vector3(3.6, 0.9, 3.4))
	solid(Vector3(4.0, 1.0, 4.0), bp)
	# the barricades get their lashing: bones crossed on the boards
	for bc in Land.BARRICADES:
		for k in 3:
			b("box", (bc as Vector3) + Vector3(-2.4 + k * 2.4, 1.0, 0.55), BONE_DK, Vector3(0.14, 2.4, 0.08), 0.0, 0.0, 0.5 * (1 if k % 2 else -1))
	# the winch: a bone wheel and its chain up to the gate
	var w := Land.WINCH
	b("ring", w + Vector3(0, 1.4, 0), BONE, Vector3(1.6, 1.6, 1.6), 0.0, 0.0, PI * 0.5)
	for k in 4:
		b("box", w + Vector3(0, 1.4, 0), BONE_DK, Vector3(0.08, 1.5, 0.08), 0.0, 0.0, k * PI * 0.25)
	b("cyl", w + Vector3(-3.5, 3.6, 2.0), Color(0.3, 0.3, 0.32), Vector3(0.06, 6.4, 0.06), 0.0, 0.0, 1.1)
	# meat racks and a sleeping heap of furs by the north-east wall
	var mr := Vector3(26, 0, -162)
	for x in [-1.5, 1.5]:
		b("box", mr + Vector3(x, 1.0, 0), BARK_DK, Vector3(0.15, 2.0, 0.15))
	b("box", mr + Vector3(0, 1.9, 0), BARK_DK, Vector3(3.2, 0.1, 0.1))
	for k in 3:
		b("ball", mr + Vector3(-1.0 + k, 1.4, 0), Color(0.5, 0.2, 0.18), Vector3(0.4, 0.7, 0.3))
	solid(Vector3(3.2, 2.0, 0.4), mr)
	b("ball", Vector3(-26, 0.3, -163), Color(0.32, 0.25, 0.2), Vector3(4.5, 0.7, 3.0))
	b("ball", Vector3(-24.5, 0.55, -162.5), Color(0.42, 0.32, 0.24), Vector3(2.2, 0.5, 1.6))
	solid(Vector3(4.5, 0.8, 3.0), Vector3(-26, 0, -163))


func _hall() -> void:
	var c := Land.HALL
	var hw := Land.HALL_W * 0.5
	var hd := Land.HALL_D * 0.5
	# roots creep down the bark walls; the floor is packed earth with roots across it
	for k in 10:
		var x := -hw + 1.2 + k * (Land.HALL_W - 2.4) / 9.0
		b("cyl", c + Vector3(x, 3.5, -hd + 0.5), BARK_DK, Vector3(0.3, 7.0, 0.3), 0.0, 0.0, 0.15 * ((k % 3) - 1))
	for side in [-1.0, 1.0]:
		for k in 4:
			b("cyl", c + Vector3(side * (hw - 0.5), 3.5, -hd + 2.0 + k * 4.2), BARK_DK, Vector3(0.28, 7.0, 0.28), 0.0, 0.0, 0.12 * side)
	for p in [Vector3(-4, 0, -3), Vector3(4, 0, 2), Vector3(-1, 0, 5)]:
		log_(c + p + Vector3(0, 0.08, 0), 3.0, 0.12, p.x, BARK_DK)
	# the antler throne: a seat of roots, a back of antlers, furs over it, skulls at its feet
	var th := c + Vector3(-7.5, 0, -hd + 1.4)
	b("box", th + Vector3(0, 1.0, -0.3), Color(0.4, 0.3, 0.22), Vector3(2.4, 0.3, 1.4))  # the fur
	for k in 5:
		var ang := -0.9 + k * 0.45
		b("cyl", th + Vector3(sin(ang) * 1.4, 3.2, -0.8), BONE, Vector3(0.14, 2.6, 0.14), 0.0, 0.0, ang * 0.8)
		b("cyl", th + Vector3(sin(ang) * 2.0, 4.4, -0.8), BONE, Vector3(0.1, 1.2, 0.1), 0.0, 0.0, ang * 1.6)
	skull(th + Vector3(-1.2, 0, 1.4), 0.3, 1.2)
	skull(th + Vector3(1.0, 0, 1.6), -0.4, 1.0)
	# Grizzlemaw's trophies: a rack on the east side, a gnawed table, a cauldron
	m("WeaponStand", c + Vector3(hw - 1.4, 0, -4.5), -PI * 0.5, 1.4, Color(0.75, 0.7, 0.6))
	m("Cauldron", c + Vector3(7.5, 0, -hd + 1.6), 0.0, 1.4)
	b("ball", c + Vector3(7.5, 1.0, -hd + 1.6), GLOW_GREEN, Vector3(1.0, 0.2, 1.0), 0.0, 1.2)
	solid(Vector3(1.8, 1.2, 1.8), c + Vector3(7.5, 0, -hd + 1.6))
	m("Table_Large", c + Vector3(hw - 2.2, 0, 1.5), PI * 0.5, Vector3(1.0, 1.1, 0.8), Color(0.6, 0.5, 0.4))
	solid(Vector3(1.6, 0.9, 3.2), c + Vector3(hw - 2.2, 0, 1.5))
	for k in 3:
		bones(c + Vector3(hw - 2.2, 0.92, 0.6 + k * 0.8), k * 1.2, 0.8)
	# chains hanging from the roof round the cage, and the knot-hole the moonbeam falls through
	for k in 4:
		var ang := k * PI * 0.5 + PI * 0.25
		b("cyl", Land.CAGE + Vector3(cos(ang) * 2.6, 5.2, sin(ang) * 2.6), Color(0.3, 0.3, 0.32), Vector3(0.05, 3.6, 0.05))
	b("ring", Land.CAGE + Vector3(0, 6.95, 0), BARK_DK, Vector3(2.4, 2.4, 2.4))
	# a carpet of bones by the door (they crunch when you come in)
	for k in 8:
		bones(c + Vector3(-3.0 + k * 0.85, 0.02, hd - 1.6 + fmod(k * 0.7, 1.0)), k * 0.8, 0.9)
