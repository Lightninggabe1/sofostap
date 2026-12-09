extends RefCounted
## Chapter 6: the windmill and the farm dressed by hand (design/ch6-mill-plan.md, approved).
## A working farm the family left an hour ago: the roof's on fire, the dog won't leave the gate,
## the pigs have bolted, the hens don't care. The windmill is the fire team's climb. Small shapes
## go through PalaceLife's batches; buildings and big pieces get colliders.

const Land := preload("res://scripts/land6.gd")
const LifeScript := preload("res://scripts/palace_life.gd")
const F := "glenwood"

const WOOD := Color(0.56, 0.4, 0.26)
const WOOD_DK := Color(0.36, 0.25, 0.16)
const STONE := Color(0.6, 0.58, 0.54)
const STONE_DK := Color(0.44, 0.43, 0.41)
const HAY := Color(0.86, 0.72, 0.38)
const THATCH := Color(0.62, 0.5, 0.3)
const FLOUR := Color(0.92, 0.9, 0.84)
const LEAF := Color(0.36, 0.52, 0.24)
const MUD := Color(0.3, 0.22, 0.15)
const IRON := Color(0.22, 0.22, 0.24)
const REED := Color(0.48, 0.56, 0.3)

var ch  # chapter6.gd
var L  # PalaceLife: the batches
var land  # land6.gd


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	L = LifeScript.new(ch)
	L.rng.seed = 6636


func m(name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(F, name, p, yaw, scl, col, roll)


func b(kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(F, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


func solid(size: Vector3, center: Vector3, yaw := 0.0) -> void:
	land.block(size, center + Vector3(0, size.y * 0.5, 0), yaw)


## A pole lying along yaw (0: east-west).
func pole(p: Vector3, len: float, r: float, yaw := 0.0, col := WOOD) -> void:
	b("cyl", p, col, Vector3(r * 2.0, len, r * 2.0), yaw, 0.0, PI * 0.5)


func build() -> void:
	_farmhouse()
	_yard()
	_barn()
	_ricks()
	_pond()
	_mill()
	_mill_yard()
	_gates()
	L._flush()


# 1 ---------- the farmhouse (its roof burns: storm6's "farm_roof") ----------

func _farmhouse() -> void:
	# the path from the door (north side, z 9) to the farm gate in the hedge
	b("box", Vector3(-90, 0.03, 5.9), Color(0.6, 0.52, 0.4), Vector3(2.0, 0.04, 6.2))
	# the kitchen garden either side of the path: rows of cabbages and beans
	for side in [[-93.85, 5.3], [-86.95, 2.9]]:
		for k in 3:
			var z := 4.3 + k * 1.6
			b("box", Vector3(side[0], 0.1, z), MUD, Vector3(side[1], 0.2, 1.0))
			var n := int(side[1] / 0.6)
			for j in n:
				var p := Vector3(side[0] - side[1] * 0.5 + 0.3 + j * 0.6, 0.32, z)
				if k == 1:  # beans up canes
					b("cyl", p + Vector3(0, 0.45, 0), WOOD, Vector3(0.04, 1.3, 0.04))
					b("ball", p + Vector3(0, 0.6, 0), LEAF.darkened(0.1), Vector3(0.3, 0.8, 0.3))
				else:
					b("ball", p, LEAF.lightened((j % 2) * 0.08), Vector3(0.45, 0.32, 0.45))
	# the bench by the door, the water butt on the corner
	m("Bench", Vector3(-92.4, 0, 8.5), 0.0, 0.8, WOOD)
	solid(Vector3(2.2, 0.6, 0.5), Vector3(-92.4, 0, 8.5))
	m("Barrel", Vector3(-84.9, 0, 8.6), 0.0, 1.0, WOOD_DK)
	solid(Vector3(0.8, 1.0, 0.8), Vector3(-84.9, 0, 8.6))
	# buckets dropped when they gave up on the roof
	m("Bucket_Wooden_1", Vector3(-89.6, 0, 8.2), 0.0, 1.0, WOOD)
	m("Bucket_Wooden_1", Vector3(-90.5, 0.12, 7.4), 0.6, 1.0, WOOD, PI * 0.5)
	# the woodpile against the west wall, the chopping block and the axe
	for j in 4:
		for k in 5 - j:
			pole(Vector3(-95.2, 0.17 + j * 0.3, 10.4 + k * 0.62 + j * 0.31), 1.1, 0.15, 0.0, WOOD.darkened(0.04 * ((j + k) % 3)))
	solid(Vector3(1.2, 1.3, 3.4), Vector3(-95.2, 0, 11.6))
	b("cyl", Vector3(-97.2, 0.3, 15.6), WOOD_DK, Vector3(0.7, 0.6, 0.7))
	m("Axe_Bronze", Vector3(-97.2, 0.6, 15.6), 0.5, 1.0, Color.WHITE, 0.35)
	for k in 4:
		b("box", Vector3(-97.2 + randf_range(-0.9, 0.9), 0.06, 15.6 + randf_range(-0.9, 0.9)), WOOD, Vector3(0.12, 0.1, 0.4), randf() * TAU)
	# the dog: it won't leave the gate
	L.folk(F, "dog", Vector3(-88.0, 0, 0.6), 0.0, L.STILL)


# 2 ---------- the farmyard ----------

func _yard() -> void:
	# a packed-earth floor, muddier toward the sty
	b("box", Vector3(-81, 0.025, 22), Color(0.5, 0.42, 0.3), Vector3(9.4, 0.03, 11.6))
	b("ball", Vector3(-79, 0.04, 26.4), MUD, Vector3(5.0, 0.05, 2.8))
	# the hand pump with its bucket
	var pp := Vector3(-84.2, 0, 18)
	b("box", pp + Vector3(0, 0.7, 0), IRON, Vector3(0.3, 1.4, 0.3))
	b("cyl", pp + Vector3(0.3, 1.2, 0), IRON, Vector3(0.08, 0.5, 0.08), 0.0, 0.0, PI * 0.5)
	b("cyl", pp + Vector3(-0.3, 1.5, 0), IRON, Vector3(0.06, 0.8, 0.06), 0.0, 0.0, 0.9)
	m("Bucket_Wooden_1", pp + Vector3(0.5, 0, 0), 0.0, 1.0, WOOD)
	solid(Vector3(0.4, 1.4, 0.4), pp)
	# water in the trough land6 built, a pitchfork against the west wall
	b("box", Vector3(-79, 0.58, 20), Color(0.24, 0.3, 0.32), Vector3(1.9, 0.04, 0.55), 0.0, 0.3)
	b("cyl", Vector3(-85.55, 0.85, 23.0), WOOD, Vector3(0.05, 1.7, 0.05), 0.0, 0.0, -0.18)
	for k in 3:
		b("cyl", Vector3(-85.4 - k * 0.0, 1.8, 22.85 + k * 0.15), IRON, Vector3(0.025, 0.35, 0.025), 0.0, 0.0, -0.18)
	# the pigsty in the south-east corner: low stone walls, a lean-to roof, the gate swung wide
	var s := Vector3(-78.4, 0, 25.65)
	b("box", Vector3(-80.5, 0.45, 25.65), STONE, Vector3(0.4, 0.9, 4.1))  # west wall
	solid(Vector3(0.4, 0.9, 4.1), Vector3(-80.5, 0, 25.65))
	b("box", Vector3(-77.6, 0.45, 23.6), STONE, Vector3(2.6, 0.9, 0.4))  # north wall, the gate gap to its west
	solid(Vector3(2.6, 0.9, 0.4), Vector3(-77.6, 0, 23.6))
	b("box", Vector3(-80.3, 0.5, 22.6), WOOD, Vector3(0.08, 0.8, 1.6))  # the gate, swung open
	b("box", s + Vector3(0, 1.15, 1.15), THATCH, Vector3(1.9, 0.2, 4.3), PI * 0.5, 0.0, -0.25)  # lean-to, high at the wall
	for x in [-80.2, -76.6]:
		b("cyl", Vector3(x, 0.5, 25.95), WOOD_DK, Vector3(0.1, 1.0, 0.1))
	b("box", s + Vector3(0.8, 0.15, 0.2), Color(0.6, 0.5, 0.36), Vector3(1.2, 0.3, 0.5))  # the feeding trough, licked clean
	# trotter prints out through the gate and off through the gap in the yard wall
	for k in 9:
		var t := k / 8.0
		var q := Vector3(-80.9, 0.05, 23.2).lerp(Vector3(-81.8, 0.05, 29.5), t)
		b("ball", q + Vector3((0.18 if k % 2 == 0 else -0.18), 0, 0), MUD.darkened(0.25), Vector3(0.14, 0.03, 0.18))
	# the hens, who don't care at all
	for p in [Vector3(-83, 0, 21), Vector3(-81.5, 0, 24.5), Vector3(-84, 0, 25.5), Vector3(-79.5, 0, 18.5)]:
		L.folk(F, "hen", p, randf() * TAU, L.WANDER, 2.0)


# 3 ---------- the barn and cart shed (open to the east, toward the house) ----------

func _barn() -> void:
	var c := Vector3(-106, 0, 18)  # 12 x 8
	var walls := [[Vector3(12, 3.2, 0.3), Vector3(0, 1.6, -4)], [Vector3(12, 3.2, 0.3), Vector3(0, 1.6, 4)], [Vector3(0.3, 3.2, 8), Vector3(-6, 1.6, 0)]]
	for w in walls:
		land.box(w[0], c + w[1], land.m("planks"))
	for x in [-3.0, 0.0, 3.0]:  # posts along the open front
		b("box", c + Vector3(6, 1.6, x * 1.2), WOOD_DK, Vector3(0.3, 3.2, 0.3))
		solid(Vector3(0.3, 3.2, 0.3), c + Vector3(6, 0, x * 1.2))
	b("box", c + Vector3(6, 3.15, 0), WOOD_DK, Vector3(0.3, 0.3, 8.3))
	# a pitched roof, ridge east-west
	for sd in [-1.0, 1.0]:
		b("box", c + Vector3(0, 3.95, sd * 2.2), THATCH, Vector3(4.8, 0.22, 12.8), PI * 0.5, 0.0, sd * 0.42)
	for e in [-1.0, 1.0]:
		b("cone", c + Vector3(e * 5.95, 4.1, 0), WOOD.darkened(0.1), Vector3(0.12, 1.8, 8.0))
	# the hay heap in the back corner
	for k in 4:
		b("ball", c + Vector3(-4.4 + (k % 2) * 1.2, 0.6 + (k / 2) * 0.5, -2.4 + (k % 2) * 0.4), HAY.lightened(k * 0.03), Vector3(2.4, 1.5, 2.2))
	solid(Vector3(3.0, 1.6, 2.6), c + Vector3(-3.9, 0, -2.4))
	# the hay wagon
	m("Stall_Cart_Empty", c + Vector3(1.7, 0, -1.6), 0.0, 1.15, WOOD_DK)
	for k in 3:
		b("ball", c + Vector3(0.4 + k * 0.7, 1.2, -1.6), HAY, Vector3(1.0, 0.6, 1.4))
	solid(Vector3(3.6, 1.6, 2.0), c + Vector3(1.1, 0, -1.6))
	# the horse's stall: a rail partition, a manger, the horse looking out
	b("box", c + Vector3(-1.6, 0.6, 2.0), WOOD, Vector3(0.12, 0.1, 3.4))
	b("box", c + Vector3(-1.6, 1.1, 2.0), WOOD, Vector3(0.12, 0.1, 3.4))
	b("box", c + Vector3(-1.6, 0.55, 0.6), WOOD_DK, Vector3(0.14, 1.1, 0.14))
	solid(Vector3(0.2, 1.2, 3.4), c + Vector3(-1.6, 0, 2.0))
	b("box", c + Vector3(-5.4, 0.8, 2.0), WOOD_DK, Vector3(0.7, 0.5, 2.0))
	b("ball", c + Vector3(-5.4, 1.05, 2.0), HAY, Vector3(0.6, 0.3, 1.8))
	L.folk(F, "horse", c + Vector3(-3.4, 0, 2.0), -PI * 0.5, L.STILL)
	solid(Vector3(2.2, 1.6, 1.0), c + Vector3(-3.4, 0, 2.0))
	# harness pegs on the south wall, the plough against it, sacks
	m("Peg_Rack", c + Vector3(3.0, 1.3, 3.75), PI, 1.0, WOOD_DK)
	pole(c + Vector3(3.6, 0.45, 2.9), 2.4, 0.07, 0.0, WOOD_DK)
	b("box", c + Vector3(4.7, 0.3, 2.9), IRON, Vector3(0.5, 0.35, 0.06), 0.0, 0.0, 0.4)
	for k in 3:
		m("Bag", c + Vector3(-0.2 + k * 0.6, 0, -3.3), k * 1.1, 1.0, Color(0.75, 0.66, 0.5))


# 4 ---------- the rick yard ----------

func _ricks() -> void:
	for x in [-111.0, -104.0]:
		var r := Vector3(x, 0, 27)
		for k in 4:  # stone staddles keep the rats out
			var a := k * PI * 0.5 + PI * 0.25
			var q := r + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5)
			b("cyl", q + Vector3(0, 0.25, 0), STONE_DK, Vector3(0.25, 0.5, 0.25))
			b("ball", q + Vector3(0, 0.55, 0), STONE, Vector3(0.55, 0.2, 0.55))
		b("cyl", r + Vector3(0, 0.66, 0), WOOD_DK, Vector3(4.0, 0.12, 4.0))
		b("ball", r + Vector3(0, 1.9, 0), HAY, Vector3(4.4, 2.8, 4.4))
		b("ball", r + Vector3(0, 1.4, 0), HAY.darkened(0.06), Vector3(4.2, 1.4, 4.2), 0.4)
		b("cone", r + Vector3(0, 3.45, 0), THATCH, Vector3(3.6, 1.3, 3.6), 0.3)
		b("ring", r + Vector3(0, 2.6, 0), WOOD, Vector3(4.0, 0.5, 4.0))  # a twine band
		b("ball", r + Vector3(0, 4.15, 0), THATCH.darkened(0.15), Vector3(0.4, 0.3, 0.4))
		solid(Vector3(3.6, 4.0, 3.6), r)
	# the ladder left against one, a rake in the grass
	for s in [-0.3, 0.3]:
		b("cyl", Vector3(-104 + s, 1.3, 29.6), WOOD, Vector3(0.06, 2.8, 0.06), PI * 0.5, 0.0, -0.35)
	for k in 6:
		b("box", Vector3(-104, 0.25 + k * 0.42, 29.95 - k * 0.15), WOOD, Vector3(0.6, 0.05, 0.05))
	pole(Vector3(-107.5, 0.05, 31.0), 2.2, 0.03, 0.3, WOOD)
	b("box", Vector3(-106.5, 0.06, 31.3), WOOD_DK, Vector3(0.6, 0.06, 0.08), 0.3)


# 5 ---------- the pond ----------

func _pond() -> void:
	var c := Vector3(-68, 0, 22)
	ch._cyl(F, 3.6, 3.6, 0.06, c + Vector3(0, 0.04, 0), land.m("water"), 20, false)
	for k in 18:
		var a := k * TAU / 18.0 + randf_range(-0.1, 0.1)
		if k % 6 == 2:
			b("ball", c + Vector3(cos(a) * 3.9, 0.12, sin(a) * 3.9), STONE, Vector3(0.6, 0.3, 0.5), a)
			continue
		var q := c + Vector3(cos(a) * 3.7, 0, sin(a) * 3.7)
		for j in 3:
			b("cyl", q + Vector3(j * 0.15 - 0.15, 0.5 + j * 0.1, 0), REED.lightened(j * 0.05), Vector3(0.05, 1.0 + j * 0.2, 0.05), a, 0.0, (j - 1) * 0.15)
	m("Bucket_Wooden_1", c + Vector3(3.2, 0.1, -2.6), 0.3, 1.0, WOOD, 0.5)


# 6 ---------- the windmill: door, ladder, brake lever, weather vane ----------

func _mill() -> void:
	var p := Land.MILL
	var top := Land.MILL_TOP
	# the door on the south side (the wall leans in, so the door does too)
	b("box", p + Vector3(0, 1.15, 4.12), WOOD_DK, Vector3(0.1, 2.3, 1.5), PI * 0.5, 0.0, -0.1)
	b("box", p + Vector3(0, 2.4, 4.06), STONE_DK, Vector3(0.2, 0.25, 1.9), PI * 0.5, 0.0, -0.1)  # the lintel
	b("ball", p + Vector3(0.45, 1.15, 4.2), IRON, Vector3.ONE * 0.1)
	# two small windows up the tower
	for y in [4.0, 7.2]:
		b("box", p + Vector3(0, y, 4.2 - y * 0.1), Color(0.12, 0.12, 0.14), Vector3(0.1, 0.8, 0.6), PI * 0.5, 0.0, -0.1)
	# the ladder up the south side to the gallery (the climb itself is the CLIMB THE MILL spot)
	for x in [-0.4, 0.4]:
		b("cyl", p + Vector3(x - 1.2, (top + 1.2) * 0.5, 4.85), WOOD, Vector3(0.08, top + 1.2, 0.08))
	for k in 27:
		b("box", p + Vector3(-1.2, 0.35 + k * 0.4, 4.85), WOOD, Vector3(0.8, 0.05, 0.05))
	# the brake lever on the gallery, where Thor turns the wind: a big post and a long arm up
	var lv := p + Vector3(1.6, top + 0.3, 3.4)
	b("box", lv + Vector3(0, 0.45, 0), WOOD_DK, Vector3(0.45, 0.9, 0.45))
	b("cyl", lv + Vector3(0, 1.4, 0), WOOD, Vector3(0.1, 2.0, 0.1), 0.0, 0.0, -0.35)
	b("ball", lv + Vector3(0.35, 2.35, 0), Color(0.75, 0.18, 0.14), Vector3.ONE * 0.24)
	b("cyl", lv + Vector3(-0.6, 0.6, -0.3), IRON, Vector3(0.05, 1.4, 0.05), 0.0, 0.0, 1.2)  # the rope to the brake
	# sacks on the gallery, waiting to be hoisted
	m("Bag", p + Vector3(-2.6, top + 0.3, 3.0), 0.4, 1.0, FLOUR)
	# the weather vane on the cap: a rod, an arrow, a moon
	var v := p + Vector3(0, top + 6.3, 0)
	b("cyl", v + Vector3(0, 0.6, 0), IRON, Vector3(0.06, 1.2, 0.06))
	b("box", v + Vector3(0, 1.1, 0), IRON, Vector3(1.4, 0.06, 0.06))
	b("cone", v + Vector3(0.8, 1.1, 0), IRON, Vector3(0.18, 0.3, 0.06), 0.0, 0.0, -PI * 0.5)
	b("ball", v + Vector3(-0.6, 1.25, 0), Color(0.86, 0.8, 0.5), Vector3(0.36, 0.36, 0.05))


# 6 ---------- the mill yard ----------

func _mill_yard() -> void:
	var p := Land.MILL
	# flour sacks by the door, the miller took the rest
	for k in 6:
		m("Bag", p + Vector3(3.6 + (k % 3) * 0.5, (0.5 if k >= 3 else 0.0), 3.4 + (k % 2) * 0.3), k * 0.9, 1.0, FLOUR)
	solid(Vector3(1.6, 1.0, 1.0), p + Vector3(4.1, 0, 3.55))
	# the empty sack barrow
	var bw := p + Vector3(8.2, 0, 0.1)
	b("box", bw + Vector3(0, 0.55, 0), WOOD, Vector3(1.2, 0.08, 0.8))
	b("box", bw + Vector3(0.6, 0.85, 0), WOOD_DK, Vector3(0.06, 0.6, 0.8))
	b("cyl", bw + Vector3(-0.7, 0.3, 0), IRON, Vector3(0.6, 0.08, 0.6), PI * 0.5, 0.0, PI * 0.5)
	for z in [-0.3, 0.3]:
		pole(bw + Vector3(0.9, 0.55, z), 1.2, 0.04, 0.0, WOOD_DK)
	# the spare millstone leaning on the tower
	b("cyl", p + Vector3(-3.7, 0.95, 3.2), STONE, Vector3(1.9, 0.35, 1.9), PI * 0.75, 0.0, PI * 0.5 - 0.2)
	b("cyl", p + Vector3(-3.7, 0.95, 3.2), STONE_DK, Vector3(0.4, 0.37, 0.4), PI * 0.75, 0.0, PI * 0.5 - 0.2)
	solid(Vector3(1.0, 1.9, 1.0), p + Vector3(-3.7, 0, 3.2))
	# grain bins with lids
	for k in 2:
		var g := p + Vector3(-7.8, 0, -2.0 + k * 1.3)
		b("box", g + Vector3(0, 0.55, 0), WOOD, Vector3(1.1, 1.1, 1.1))
		b("box", g + Vector3(0, 1.13, 0), WOOD_DK, Vector3(1.2, 0.08, 1.2), 0.0, 0.0, (0.0 if k == 0 else 0.25))
	solid(Vector3(1.2, 1.2, 2.5), p + Vector3(-7.8, 0, -1.35))
	# cart ruts: the miller's cart went north along the track to the road
	for x in [-0.6, 0.6]:
		b("box", Vector3(-56.0 + x, 0.05, 44.7), MUD, Vector3(0.18, 0.03, 8.6))
		b("box", Vector3(-30.0, 0.05, 39.0 + x), MUD, Vector3(52.0, 0.03, 0.18))


# ---------- farm gates in the two hedge gaps at x -88 ----------

func _gates() -> void:
	for hz in [2.0, 36.0]:
		for s in [-1.0, 1.0]:
			b("box", Vector3(-88.0 + s * 3.0, 0.75, hz), WOOD_DK, Vector3(0.25, 1.5, 0.25))
			# each leaf swung open toward the farm (south)
			var a := 1.3
			var hinge := Vector3(-88.0 + s * 3.0, 0, hz)
			var dir := Vector3(-s * cos(a), 0, sin(a))
			var yaw := -a if s < 0.0 else PI + a
			var mid := hinge + dir * 1.45
			for y in [0.35, 0.75, 1.15]:
				b("box", mid + Vector3(0, y, 0), WOOD, Vector3(2.8, 0.1, 0.06), yaw)
			b("box", mid + Vector3(0, 0.75, 0), WOOD_DK, Vector3(2.9, 0.08, 0.05), yaw, 0.0, 0.3)
