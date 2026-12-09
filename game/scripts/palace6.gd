extends RefCounted
## Chapter 6: the Moonlit palace dressed by hand (design/ch6-palace-plan.md, approved).
## Flattened in Chapter 4, rebuilt in a hundred days, and today it holds: the gate open for the
## villagers, a kitchen feeding them, the home guard drilling, gunners on the wall-walk (which you
## can climb). Small shapes go through PalaceLife's batches; big pieces get colliders.

const Land := preload("res://scripts/land6.gd")
const LifeScript := preload("res://scripts/palace_life.gd")
const F := "glenwood"

const WOOD := Color(0.56, 0.4, 0.26)
const WOOD_DK := Color(0.36, 0.25, 0.16)
const STONE := Color(0.72, 0.7, 0.66)
const STONE_DK := Color(0.52, 0.5, 0.47)
const IRON := Color(0.2, 0.2, 0.22)
const BLUE := Color(0.24, 0.32, 0.72)  # Moonlit
const MOON := Color(0.86, 0.88, 1.0)
const HAY := Color(0.86, 0.72, 0.38)
const LEAF := Color(0.36, 0.52, 0.24)
const FIRE := Color(1.0, 0.55, 0.2)

const WALK_Y := 6.0  # the wall-walk's deck, level with the top of the south wall
const WALK_Z0 := 11.5  # its inner edge (palace-local z); it runs to the wall at 15.2
const STAIR_X := 13.6  # the two stairs, west and east, against the side walls

var ch  # chapter6.gd
var L  # PalaceLife: the batches
var land  # land6.gd
var P := Land.PALACE


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	L = LifeScript.new(ch)
	L.rng.seed = 6616


func m(name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(F, name, P + p, yaw, scl, col, roll)


## A bit at palace-local p.
func b(kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(F, kind, P + p, col, scl, yaw, glow, Color.BLACK, roll)


## A collider standing on palace-local p (its foot).
func solid(size: Vector3, p: Vector3, yaw := 0.0) -> void:
	land.block(size, P + p + Vector3(0, size.y * 0.5, 0), yaw)


## A sloped collider from a to b (palace-local), width w, for a stair or its handrail.
func slope(a: Vector3, c: Vector3, w: float, thick: float) -> void:
	var d := c - a
	var sb := StaticBody3D.new()
	ch.floors[F].add_child(sb)
	var basis := Basis(Vector3(1, 0, 0), -atan2(d.y, absf(d.z)) * signf(d.z))
	sb.global_transform = Transform3D(basis, P + (a + c) * 0.5)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, thick, d.length())
	col.shape = sh
	sb.add_child(col)


func soldier(p: Vector3, yaw: float, mode := 5, job := 0.0) -> void:
	L.dress_override = BLUE
	L.folk(F, "soldier", P + p, yaw, mode, job)
	L.dress_override = Color(0, 0, 0, 0)


func build() -> void:
	_gatehouse()
	_wall_walk()
	_fountain()
	_kitchen()
	_muster()
	_keep()
	_builders()
	_stable()
	L._flush()


# 1 ---------- the gatehouse: open for everyone ----------

func _gatehouse() -> void:
	# the two gate leaves, swung wide outward
	for s in [-1.0, 1.0]:
		var hinge := Vector3(s * 2.0, 0, 16.9)
		var dir := Vector3(s * sin(0.55), 0, cos(0.55))  # swung most of the way open
		var mid := hinge + dir * 1.0
		var yaw := atan2(dir.x, dir.z) + PI * 0.5
		b("box", mid + Vector3(0, 2.2, 0), WOOD_DK, Vector3(2.0, 4.4, 0.16), yaw)
		for y in [0.8, 2.2, 3.6]:
			b("box", mid + Vector3(0, y, 0) + Vector3(-dir.z, 0, dir.x) * -0.1 * s, IRON, Vector3(2.0, 0.12, 0.05), yaw)
		solid(Vector3(2.0, 4.4, 0.2), mid, yaw)
	# the portcullis, raised into the arch
	for k in 7:
		b("box", Vector3(-1.8 + k * 0.6, 5.0, 16.0), IRON, Vector3(0.08, 1.0, 0.08))
		b("cone", Vector3(-1.8 + k * 0.6, 4.4, 16.0), IRON, Vector3(0.1, 0.25, 0.1), 0.0, 0.0, PI)
	b("box", Vector3(0, 4.8, 16.0), IRON, Vector3(4.0, 0.08, 0.08))
	# torches either side of the arch, outside
	for s in [-1.0, 1.0]:
		m("Torch_Metal", Vector3(s * 2.3, 3.0, 18.1), PI, 1.0)
		b("ball", Vector3(s * 2.3, 3.55, 18.2), FIRE, Vector3(0.22, 0.34, 0.22), 0.0, 2.5)
	# the two guards waving people in
	soldier(Vector3(-3.2, 0, 19.8), 0.3)
	soldier(Vector3(3.2, 0, 19.8), -0.3)


# 2 ---------- the wall-walk: stairs up, cannons, the beacon ----------

func _wall_walk() -> void:
	var z1 := 15.2
	var zc := (WALK_Z0 + z1) * 0.5
	var xw := STAIR_X + 1.0
	# the deck and its supports
	b("box", Vector3(0, WALK_Y - 0.15, zc), WOOD, Vector3(xw * 2.0, 0.3, z1 - WALK_Z0))
	for k in 14:
		b("box", Vector3(-xw + 0.3 + k * 2.0, WALK_Y - 0.15, zc), WOOD_DK, Vector3(0.08, 0.32, z1 - WALK_Z0))
	solid(Vector3(xw * 2.0, 0.3, z1 - WALK_Z0), Vector3(0, WALK_Y - 0.3, zc))
	for x in [-10.0, -6.0, 6.0, 10.0]:
		b("box", Vector3(x, (WALK_Y - 0.3) * 0.5, WALK_Z0 + 0.25), WOOD_DK, Vector3(0.3, WALK_Y - 0.3, 0.3))
		b("box", Vector3(x, WALK_Y - 1.0, WALK_Z0 + 1.0), WOOD_DK, Vector3(0.14, 0.14, 2.0), 0.0, 0.0, 0.0)
		solid(Vector3(0.3, WALK_Y - 0.3, 0.3), Vector3(x, 0, WALK_Z0 + 0.25))
	# the handrail along the inner edge, open where the stairs arrive
	var rx := STAIR_X - 1.0
	for k in 13:
		b("box", Vector3(-rx + k * rx / 6.0, WALK_Y + 0.5, WALK_Z0 + 0.1), WOOD_DK, Vector3(0.12, 1.0, 0.12))
	for y in [0.55, 1.0]:
		b("box", Vector3(0, WALK_Y + y, WALK_Z0 + 0.1), WOOD, Vector3(rx * 2.0, 0.08, 0.1))
	solid(Vector3(rx * 2.0, 1.1, 0.2), Vector3(0, WALK_Y, WALK_Z0 + 0.1))
	# the stairs: stone flights against the side walls, from the courtyard up to the deck
	for s in [-1.0, 1.0]:
		var x: float = s * STAIR_X
		var n := 12
		var run := WALK_Z0 / n
		for k in n:
			var h := (k + 1) * WALK_Y / n
			b("box", Vector3(x, h * 0.5, run * (k + 0.5)), STONE.darkened(0.04 * (k % 2)), Vector3(2.0, h, run))
		slope(Vector3(x, 0.0, 0.0), Vector3(x, WALK_Y, WALK_Z0), 2.0, 0.3)
		# a handrail on the open side
		var ix: float = x - s * 1.0
		for k in 5:
			var z := WALK_Z0 * (k + 0.5) / 5.0
			b("box", Vector3(ix, z / WALK_Z0 * WALK_Y + 0.5, z), WOOD_DK, Vector3(0.1, 1.0, 0.1))
		slope(Vector3(ix, 0.6, 0.0), Vector3(ix, WALK_Y + 0.6, WALK_Z0), 0.2, 1.2)
	# the rail itself: a sloped bar
	for s in [-1.0, 1.0]:
		var ix: float = s * (STAIR_X - 1.0)
		var ang := atan2(WALK_Y, WALK_Z0)
		b("cyl", Vector3(ix, WALK_Y * 0.5 + 1.0, WALK_Z0 * 0.5), WOOD, Vector3(0.09, Vector2(WALK_Z0, WALK_Y).length(), 0.09), PI * 0.5, 0.0, PI * 0.5 - ang)
	# 4 cannons on carriages, pointing south over the wall
	for x in [-11.0, -7.0, 7.0, 11.0]:
		var c := Vector3(x, WALK_Y, 15.6)
		b("cyl", c + Vector3(0, 0.6, 0.6), IRON, Vector3(0.7, 2.2, 0.7), PI * 0.5, 0.0, PI * 0.5)
		b("box", c + Vector3(0, 0.25, -0.2), WOOD_DK, Vector3(0.9, 0.5, 1.6))
		for s in [-1.0, 1.0]:
			b("cyl", c + Vector3(s * 0.5, 0.3, -0.2), WOOD, Vector3(0.6, 0.1, 0.6), 0.0, 0.0, PI * 0.5)
		# shot in a little pyramid, a powder keg
		for k in 4:
			b("ball", c + Vector3(1.1 + (k % 2) * 0.24, 0.12 + (k / 3) * 0.2, -1.3 + (k % 3) * 0.12), IRON, Vector3.ONE * 0.24)
		m("Barrel", c + Vector3(-1.2, 0, -1.5), 0.3, 0.7, WOOD_DK)
	# the gunners
	soldier(Vector3(-9.0, WALK_Y, 13.0), 0.0, L.STILL)
	soldier(Vector3(9.0, WALK_Y, 13.0), 0.0, L.STILL)
	# the beacon and the signal flags on the gatehouse roof
	var bt := Vector3(0, 7.0, 16.0)
	b("cyl", bt + Vector3(0, 0.35, 0), IRON, Vector3(1.0, 0.7, 1.0))
	b("ball", bt + Vector3(0, 0.8, 0), FIRE, Vector3(0.9, 0.9, 0.9), 0.0, 2.5)
	b("cone", bt + Vector3(0, 1.3, 0), Color(1.0, 0.8, 0.35), Vector3(0.5, 0.9, 0.5), 0.0, 3.0)
	for s in [-1.0, 1.0]:
		b("cyl", bt + Vector3(s * 2.4, 1.5, 0), WOOD_DK, Vector3(0.08, 3.0, 0.08))
		for k in 2:
			b("box", bt + Vector3(s * 2.4 + s * 0.5, 2.6 - k * 0.8, 0), [BLUE, Color(0.95, 0.85, 0.3)][(k + int(s > 0)) % 2], Vector3(0.9, 0.6, 0.04))


# 3 ---------- the moon fountain ----------

func _fountain() -> void:
	var c := Vector3(0, 0, 5)
	b("cyl", c + Vector3(0, 0.3, 0), STONE, Vector3(4.4, 0.6, 4.4))
	b("cyl", c + Vector3(0, 0.56, 0), Color(0.3, 0.45, 0.55), Vector3(3.9, 0.06, 3.9), 0.0, 0.3)
	b("cyl", c + Vector3(0, 1.2, 0), STONE_DK, Vector3(0.5, 1.8, 0.5))
	b("cyl", c + Vector3(0, 0.9, 0), STONE, Vector3(1.4, 0.15, 1.4))
	b("cyl", c + Vector3(0, 2.55, 0), MOON, Vector3(1.1, 0.14, 1.1), PI * 0.5, 0.6, PI * 0.5)  # the moon, a full disc
	b("ring", c + Vector3(0, 2.55, 0), STONE_DK, Vector3(1.2, 0.18, 1.2), PI * 0.5, 0.0, PI * 0.5)
	for k in 4:  # water falling from the bowl
		var a := k * PI * 0.5 + PI * 0.25
		b("cyl", c + Vector3(cos(a) * 0.62, 0.72, sin(a) * 0.62), Color(0.6, 0.75, 0.85), Vector3(0.06, 0.32, 0.06), 0.0, 0.4)
	solid(Vector3(4.0, 0.6, 4.0), c)


# 4 ---------- the field kitchen (west) ----------

func _kitchen() -> void:
	var cp := Vector3(-8.5, 0, 0)
	for k in 4:  # the fire under the cauldron
		var a := k * PI * 0.5 + 0.3
		b("cyl", cp + Vector3(cos(a) * 0.4, 0.12, sin(a) * 0.4), WOOD_DK, Vector3(0.14, 1.0, 0.14), -a, 0.0, PI * 0.5)
	b("ball", cp + Vector3(0, 0.25, 0), FIRE, Vector3(0.8, 0.45, 0.8), 0.0, 2.5)
	m("Cauldron", cp + Vector3(0, 0.2, 0), 0.0, 1.5)
	b("cyl", cp + Vector3(0, 1.08, 0), Color(0.62, 0.42, 0.22), Vector3(0.9, 0.04, 0.9), 0.0, 0.3)  # the soup
	solid(Vector3(1.4, 1.2, 1.4), cp)
	# two trestle tables: bread, bowls, mugs
	for z in [3.0, 6.0]:
		for x in [-9.9, -7.1]:
			m("Table_Large", Vector3(x, 0, z), 0.0, 1.0, WOOD)
			for j in 3:
				var q := Vector3(x - 0.7 + j * 0.7, 0.82, z + (0.2 if j % 2 == 0 else -0.2))
				if (j + int(z)) % 3 == 0:
					b("ball", q + Vector3(0, 0.08, 0), Color(0.78, 0.56, 0.3), Vector3(0.4, 0.2, 0.26), j * 0.7)
				else:
					m("Mug", q)
		solid(Vector3(5.6, 0.9, 1.1), Vector3(-8.5, 0, z))
		for x in [-10.4, -8.5, -6.6]:  # benches either side
			m("Bench", Vector3(x, 0, z - 0.95), 0.0, 0.75, WOOD)
	# blankets folded in piles
	for k in 3:
		for j in 4:
			b("box", Vector3(-12.6 + k * 1.2, 0.1 + j * 0.16, 8.8), [Color(0.6, 0.3, 0.26), Color(0.4, 0.5, 0.7), Color(0.7, 0.62, 0.45)][(k + j) % 3], Vector3(1.0, 0.15, 0.8), (j - 1.5) * 0.06)
	solid(Vector3(3.6, 0.7, 0.9), Vector3(-11.4, 0, 8.8))
	# water barrels and buckets
	m("Barrel", Vector3(-5.9, 0, -0.5), 0.0, 1.0, WOOD_DK)
	m("Barrel", Vector3(-5.1, 0, -0.1), 0.8, 1.0, WOOD_DK)
	m("Bucket_Wooden_1", Vector3(-5.4, 0, 0.7), 0.0, 1.0, WOOD)
	solid(Vector3(1.8, 1.0, 1.0), Vector3(-5.5, 0, -0.3))
	# the two villagers helping
	L.folk(F, "cook", P + Vector3(-7.4, 0, 0.6), -1.6, L.WORK, L.BEND)
	L.folk(F, "towna", P + Vector3(-10.0, 0, 1.6), 0.4, L.WORK)


# 5 ---------- the muster ground (east) ----------

func _muster() -> void:
	for p in [Vector3(9, 0, -1), Vector3(11, 0, -1), Vector3(9, 0, 2.5), Vector3(11, 0, 2.5)]:
		m("Dummy", p, -PI * 0.5, 1.0)
		solid(Vector3(0.6, 1.6, 0.6), p)
	for x in [6.0, 7.8]:
		m("WeaponStand", Vector3(x, 0, 7.0), 0.0, 1.0)
	m("Shield_Wooden", Vector3(5.3, 0.5, 7.2), 0.3, 1.0, Color.WHITE, 0.3)
	solid(Vector3(3.2, 1.6, 0.8), Vector3(6.9, 0, 7.0))
	# the powder store: a little timber shed, kegs at the door
	var ps := Vector3(11.4, 0, 7.2)
	b("box", ps + Vector3(0, 1.1, 0), WOOD, Vector3(2.4, 2.2, 3.2))
	b("box", ps + Vector3(0, 2.35, 0), WOOD_DK, Vector3(2.8, 0.3, 3.6))
	b("box", ps + Vector3(-1.21, 0.9, 0), WOOD_DK, Vector3(0.04, 1.8, 0.9))
	b("box", ps + Vector3(-1.23, 1.7, 0), Color(0.75, 0.15, 0.12), Vector3(0.03, 0.3, 0.3))  # keep flames away
	solid(Vector3(2.4, 2.2, 3.2), ps)
	for k in 3:
		m("Barrel", ps + Vector3(-1.8, (0.75 if k == 2 else 0.0), -0.8 + (k % 2) * 0.75 + (0.37 if k == 2 else 0.0)), k * 0.7, 0.7, WOOD_DK)
	solid(Vector3(0.8, 0.8, 1.6), ps + Vector3(-1.8, 0, -0.4))
	# the guard drilling
	soldier(Vector3(7.0, 0, 0.8), PI * 0.5 + 0.2, L.WANDER, 1.2)


# 6 ---------- the keep's front ----------

func _keep() -> void:
	for k in 3:  # a low stoop, too shallow to stop anyone
		b("box", Vector3(0, 0.06 + k * 0.06, -4.0 + k * 0.4 - 0.4), STONE, Vector3(4.8 - k * 0.6, 0.12 + k * 0.12, 1.9 - k * 0.6))
	for s in [-1.0, 1.0]:
		m("Banner_1", Vector3(s * 2.6, 3.6, -4.35), 0.0, 1.2, Color(0.55, 0.6, 0.95))
		# planters with clipped bushes
		b("box", Vector3(s * 5.2, 0.35, -3.9), STONE_DK, Vector3(1.2, 0.7, 1.2))
		b("ball", Vector3(s * 5.2, 1.0, -3.9), LEAF, Vector3(1.1, 0.9, 1.1))
		solid(Vector3(1.2, 0.7, 1.2), Vector3(s * 5.2, 0, -3.9))
		m("Lantern_Wall", Vector3(s * 1.9, 3.2, -4.4), 0.0, 1.0)
	soldier(Vector3(-2.8, 0, -3.2), 0.0)
	soldier(Vector3(2.8, 0, -3.2), 0.0)


# 7 ---------- the builders' corner: finished just in time ----------

func _builders() -> void:
	for k in 3:  # stacks of cut stone
		var p := Vector3(-13.4, 0, -13.0 + k * 2.6)
		for j in 2 + (k % 2):
			b("box", p + Vector3(randf_range(-0.1, 0.1), 0.4 + j * 0.8, 0), STONE.lightened(0.05), Vector3(1.6, 0.78, 1.2), randf_range(-0.08, 0.08))
		solid(Vector3(1.7, 0.8 * (2 + k % 2), 1.3), p)
	# a mortar tub with its trowel, a barrow
	b("cyl", Vector3(-11.6, 0.3, -6.3), WOOD, Vector3(1.1, 0.6, 1.1))
	b("cyl", Vector3(-11.6, 0.58, -6.3), Color(0.82, 0.8, 0.74), Vector3(0.95, 0.04, 0.95))
	b("box", Vector3(-11.3, 0.66, -6.2), IRON, Vector3(0.3, 0.02, 0.16), 0.4, 0.0, 0.3)
	solid(Vector3(1.1, 0.6, 1.1), Vector3(-11.6, 0, -6.3))
	# the scaffold still up on the keep's west wall: poles, two lifts of planks, a ladder
	for z in [-12.5, -9.0, -5.5]:
		for x in [-10.4, -11.6]:
			b("cyl", Vector3(x, 4.5, z), WOOD, Vector3(0.12, 9.0, 0.12))
		solid(Vector3(1.4, 9.0, 0.2), Vector3(-11.0, 0, z))
	for y in [3.4, 6.8]:
		b("box", Vector3(-11.0, y, -9.0), WOOD, Vector3(1.4, 0.08, 7.4))
		for z in [-12.5, -5.5]:
			b("box", Vector3(-11.0, y - 0.1, z), WOOD_DK, Vector3(1.5, 0.1, 0.1))
		b("cyl", Vector3(-11.65, y + 0.9, -9.0), WOOD, Vector3(0.06, 7.0, 0.06), PI * 0.5, 0.0, PI * 0.5)
	for x in [-12.0, -12.5]:
		b("cyl", Vector3(x, 1.8, -7.6), WOOD, Vector3(0.06, 3.8, 0.06), 0.0, 0.0, 0.0)
	for k in 9:
		b("box", Vector3(-12.25, 0.3 + k * 0.4, -7.6), WOOD, Vector3(0.55, 0.05, 0.05))


# 8 ---------- the messenger stable (east, behind the keep) ----------

func _stable() -> void:
	var c := Vector3(12.9, 0, -10.0)
	# a lean-to against the east wall: posts at the front, a roof sloping down to them
	for z in [-4.4, -1.4, 1.4, 4.4]:
		b("box", c + Vector3(-2.2, 1.4, z), WOOD_DK, Vector3(0.22, 2.8, 0.22))
		solid(Vector3(0.22, 2.8, 0.22), c + Vector3(-2.2, 0, z))
	b("box", c + Vector3(-0.1, 3.25, 0), WOOD, Vector3(9.4, 0.18, 4.8), PI * 0.5, 0.0, 0.22)
	b("box", c + Vector3(-2.2, 2.85, 0), WOOD_DK, Vector3(0.2, 0.2, 9.2))
	b("box", c + Vector3(0.0, 0.03, 0), Color(0.6, 0.5, 0.34), Vector3(4.6, 0.04, 9.0))  # straw floor
	# the stall partition between the two horses
	b("box", c + Vector3(0, 0.7, 0), WOOD, Vector3(3.6, 0.1, 0.1))
	b("box", c + Vector3(0, 1.2, 0), WOOD, Vector3(3.6, 0.1, 0.1))
	solid(Vector3(3.6, 1.3, 0.2), c + Vector3(0.2, 0, 0))
	for z in [-2.4, 2.4]:
		L.folk(F, "horse", P + c + Vector3(0.2, 0, z), -PI * 0.5, L.STILL)
		solid(Vector3(1.0, 1.6, 2.2), c + Vector3(0.2, 0, z), PI * 0.5)
		# the trough and the hay at the back wall
		b("box", c + Vector3(1.8, 0.4, z), WOOD_DK, Vector3(0.6, 0.4, 1.6))
		b("box", c + Vector3(1.8, 0.58, z), Color(0.3, 0.4, 0.45), Vector3(0.5, 0.04, 1.5), 0.0, 0.3)
		b("ball", c + Vector3(1.8, 1.1, z + 1.0), HAY, Vector3(0.7, 0.5, 0.7))
	# saddles waiting on the rack by the front post
	m("Peg_Rack", c + Vector3(-2.0, 1.4, -4.3), 0.0, 1.0, WOOD_DK)
	for k in 2:
		b("box", c + Vector3(-1.6 + k * 0.7, 1.15, -4.2), Color(0.45, 0.25, 0.14), Vector3(0.5, 0.25, 0.55))
