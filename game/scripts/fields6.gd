extends RefCounted
## Chapter 6: the bridge and the fields dressed by hand (design/ch6-fields-plan.md, approved).
## One story: Moonlit's army falls back through three hedgerows, and the stone bridge is the
## line nobody crosses. Ten spaces. The crash field's middle stays empty for Thump's charges;
## only the things he crashes into are dressed. Small shapes go through PalaceLife's batches.
## The mill and the farm (x < -48, z -2..50) have their own plan and are left alone here.

const Land := preload("res://scripts/land6.gd")
const LifeScript := preload("res://scripts/palace_life.gd")
const F := "glenwood"

const WOOD := Color(0.56, 0.4, 0.26)
const WOOD_DK := Color(0.36, 0.25, 0.16)
const STONE := Color(0.6, 0.58, 0.54)
const STONE_DK := Color(0.44, 0.43, 0.41)
const SLATE := Color(0.3, 0.32, 0.36)
const HAY := Color(0.86, 0.72, 0.38)
const WHEAT := Color(0.82, 0.7, 0.38)
const BLUE := Color(0.24, 0.32, 0.72)  # Moonlit
const CANVAS := Color(0.62, 0.68, 0.86)
const MOON := Color(0.95, 0.92, 0.7)
const REED := Color(0.48, 0.56, 0.3)
const FIRE := Color(1.0, 0.55, 0.2)

var ch  # chapter6.gd
var L  # PalaceLife: the batches
var land  # land6.gd


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	L = LifeScript.new(ch)
	L.rng.seed = 6626


func m(name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(F, name, p, yaw, scl, col, roll)


func b(kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(F, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


func solid(size: Vector3, center: Vector3, yaw := 0.0) -> void:
	land.block(size, center + Vector3(0, size.y * 0.5, 0), yaw)


## A pole lying along yaw (0: east-west), like camp6's logs.
func pole(p: Vector3, len: float, r: float, yaw := 0.0, col := WOOD) -> void:
	b("cyl", p, col, Vector3(r * 2.0, len, r * 2.0), yaw, 0.0, PI * 0.5)


func in_mill_area(x: float, z: float) -> bool:
	return x < -48.0 and z > -2.0 and z < 50.0


## A Moonlit soldier standing still (scenery), in Moonlit blue.
func soldier(p: Vector3, yaw: float, mode := 5, size := 0.0, scl := -1.0) -> void:
	L.dress_override = BLUE
	L.folk(F, "soldier", p, yaw, mode, size, 1.0, -1.0, -1, scl)
	L.dress_override = Color(0, 0, 0, 0)


func build() -> void:
	_bridge()
	_banks()
	_crash_field()
	_aid_post()
	_hedge_lines()
	_middle_field()
	_firebreak()
	_command_post()
	_lookout()
	_approach()
	_wheat_fringe()
	L._flush()


# 1 ---------- the stone bridge: the last line ----------

func _bridge() -> void:
	var z := Land.STREAM_Z
	var hx := Land.BRIDGE_HALF + 0.3
	for x in [-hx, hx]:
		# coping stones along the parapet, a pier cap at each end
		for k in 7:
			b("box", Vector3(x, 1.56, z - 6.0 + k * 2.0), STONE.lightened((k % 2) * 0.05), Vector3(0.8, 0.14, 1.9))
		for e in [-7.0, 7.0]:
			b("box", Vector3(x, 1.7, z + e), STONE_DK, Vector3(0.9, 0.45, 0.9))
			# lamp posts at the four corners (they glow; no real light)
			var lp := Vector3(x + signf(x) * 0.3, 0, z + e)
			b("cyl", lp + Vector3(0, 1.95, 0), Color(0.15, 0.15, 0.17), Vector3(0.12, 1.5, 0.12))
			b("box", lp + Vector3(0, 2.85, 0), Color(1.0, 0.82, 0.5), Vector3(0.32, 0.4, 0.32), 0.0, 1.2)
			b("cone", lp + Vector3(0, 3.18, 0), Color(0.15, 0.15, 0.17), Vector3(0.5, 0.25, 0.5))
		# Moonlit banners hung over the outside of the parapet
		for bz in [z - 3.0, z + 3.0]:
			var bx: float = x + signf(x) * 0.36
			b("box", Vector3(bx, 0.95, bz), BLUE, Vector3(0.04, 1.3, 1.1))
			b("ball", Vector3(bx + signf(x) * 0.03, 1.05, bz), MOON, Vector3(0.04, 0.42, 0.42))
			b("cone", Vector3(bx, 0.18, bz), BLUE, Vector3(0.04, 0.3, 1.1), 0.0, 0.0, PI)
	# the cart barricade across the north end, a gap left on the road
	var bz := -53.3
	m("Stall_Cart_Empty", Vector3(-5.4, 0, bz), 0.0, 1.0, WOOD_DK)
	solid(Vector3(3.1, 1.5, 1.1), Vector3(-6.0, 0, bz))
	for p in [Vector3(4.2, 0, bz), Vector3(5.1, 0, bz - 0.1), Vector3(4.65, 0.92, bz)]:
		m("Crate_Wooden", p, randf_range(-0.2, 0.2), 1.0, WOOD)
	m("Barrel", Vector3(6.2, 0, bz + 0.2), 0.0, 1.0, WOOD)
	m("Barrel", Vector3(7.0, 0, bz - 0.2), 0.0, 1.0, WOOD)
	solid(Vector3(3.4, 1.8, 1.1), Vector3(5.6, 0, bz))
	for x in [-3.6, 3.6]:
		m("Bag", Vector3(x, 0, bz + 0.3), randf() * TAU, 1.0, Color(0.7, 0.62, 0.48))
	m("WeaponStand", Vector3(-9.6, 0, bz + 0.6), 0.0, 1.0, WOOD_DK)
	solid(Vector3(1.4, 1.6, 0.6), Vector3(-9.6, 0, bz + 0.6))
	# two sentries at the gap, looking south over the bridge
	soldier(Vector3(-3.8, 0, -51.5), PI)
	soldier(Vector3(3.8, 0, -51.5), PI)


# 2 ---------- the stream banks ----------

func _banks() -> void:
	# reed beds near the bridge, both banks
	for side in [-1.0, 1.0]:
		for bank in [-4.9, 4.9]:
			var x := 8.5
			while x < 40.0:
				var p := Vector3(side * x, 0, Land.STREAM_Z + bank + randf_range(-0.3, 0.3))
				for k in 3:
					b("cyl", p + Vector3(k * 0.22 - 0.22, 0.55 + k * 0.1, 0), REED.lightened(k * 0.06), Vector3(0.06, 1.1 + k * 0.2, 0.06), 0.0, 0.0, (k - 1) * 0.15)
				b("cyl", p + Vector3(0.05, 1.35, 0), Color(0.42, 0.3, 0.2), Vector3(0.1, 0.28, 0.1))  # a bulrush head
				x += randf_range(1.2, 2.4)
	# willows either side of each ford
	for p in [Vector3(-78, 0, -50), Vector3(-66, 0, -34), Vector3(66, 0, -50), Vector3(78, 0, -34)]:
		ch._prop(F, "nature/CommonTree_3.gltf", p, p.x * 0.1, 0.8)
		land.block(Vector3(0.8, 3.0, 0.8), p + Vector3(0, 1.5, 0))
	# a jetty on the north bank, the rowboat tied to it
	var j := Vector3(21.5, 0, -46.0)
	b("box", j + Vector3(0, 0.32, 0), WOOD, Vector3(2.4, 0.12, 4.2))
	for k in 4:
		b("box", j + Vector3(-0.9 + k * 0.6, 0.39, 0), WOOD_DK, Vector3(0.04, 0.02, 4.2))
	for p in [Vector3(-1.1, 0, -1.9), Vector3(1.1, 0, -1.9), Vector3(-1.1, 0, 1.9), Vector3(1.1, 0, 1.9)]:
		b("cyl", j + p + Vector3(0, 0.3, 0), WOOD_DK, Vector3(0.18, 0.9, 0.18))
	var r := Vector3(24.0, 0.12, -44.6)
	b("box", r, WOOD_DK, Vector3(1.1, 0.35, 2.6))
	b("box", r + Vector3(0, 0.22, 0), WOOD, Vector3(1.2, 0.1, 2.7))
	b("box", r + Vector3(0, 0.28, 0.2), WOOD, Vector3(1.0, 0.06, 0.3))  # the seat
	b("box", r + Vector3(0, 0.12, -1.45), WOOD_DK, Vector3(0.7, 0.3, 0.5))  # the bow, narrower
	pole(r + Vector3(0.2, 0.34, -0.3), 2.2, 0.04, PI * 0.5 + 0.2, WOOD)  # an oar
	b("cyl", Vector3(22.5, 0.4, -44.2), Color(0.7, 0.62, 0.4), Vector3(0.03, 1.6, 0.03), PI * 0.5, 0.0, 1.2)  # the mooring rope


# 3 ---------- the crash field: only what Thump crashes into ----------

func _crash_field() -> void:
	for c in Land.CRASH:
		var at: Vector3 = c[0]
		var r: float = c[1]
		if absf(at.z + 34.0) < 0.5:
			continue  # the bridge piers
		if r >= 3.0:
			_byre(at)
		elif r >= 2.4:
			_hay_cart(at)
		else:
			_haystack(at, r)


func _haystack(at: Vector3, r: float) -> void:
	# a round stack: a fat drum of hay, a dome on top, the stack pole sticking out
	b("cyl", at + Vector3(0, 0.8, 0), HAY, Vector3(r * 1.7, 1.6, r * 1.7))
	b("ball", at + Vector3(0, 1.6, 0), HAY.lightened(0.05), Vector3(r * 1.75, 1.8, r * 1.75))
	b("cone", at + Vector3(0, 2.6, 0), HAY.darkened(0.08), Vector3(r * 0.9, 0.8, r * 0.9))
	b("cyl", at + Vector3(0, 2.6, 0), WOOD_DK, Vector3(0.1, 1.6, 0.1))
	# twine bands and loose hay at the foot
	b("ring", at + Vector3(0, 1.2, 0), WOOD, Vector3(r * 1.78, 0.4, r * 1.78))
	for k in 5:
		var a := k * TAU / 5.0 + at.x
		b("ball", at + Vector3(cos(a) * r * 0.95, 0.08, sin(a) * r * 0.95), HAY.darkened(0.05), Vector3(0.8, 0.18, 0.6), a)


func _hay_cart(at: Vector3) -> void:
	m("Stall_Cart_Empty", at + Vector3(0.6, 0, 0), 0.0, 1.15, WOOD_DK)
	for k in 5:
		b("ball", at + Vector3(-1.2 + k * 0.6, 1.15 + (k % 2) * 0.15, randf_range(-0.2, 0.2)), HAY, Vector3(1.0, 0.7, 1.6))
	b("ball", at + Vector3(0, 1.6, 0), HAY.lightened(0.05), Vector3(2.4, 0.6, 1.4))
	pole(at + Vector3(2.4, 0.5, 0.0), 1.8, 0.05, 0.0, WOOD_DK)  # the shafts, propped down
	m("Bucket_Wooden_1", at + Vector3(-2.0, 0, 1.2), 0.3, 1.0, WOOD)


func _byre(at: Vector3) -> void:
	# a low stone byre: rubble walls, a slate roof, a plank door on the west (facing the field)
	var w := 6.0
	var d := 4.5
	b("box", at + Vector3(0, 1.3, 0), STONE, Vector3(w, 2.6, d))
	for k in 6:  # quoins and big stones so it isn't one grey block
		b("box", at + Vector3(-w * 0.5 + (k % 2) * w, 0.4 + (k / 2) * 0.85, d * 0.5 - (k % 2) * d), STONE_DK, Vector3(0.7, 0.5, 0.7))
	for k in 8:
		b("box", at + Vector3(-2.4 + k * 0.7, 0.35 + (k % 3) * 0.7, d * 0.5 + 0.03), STONE_DK.lightened((k % 2) * 0.06), Vector3(0.55, 0.32, 0.04))
	# the roof: two slate slopes meeting at the ridge (a slab turned to run east-west, then tilted)
	for s in [-1.0, 1.0]:
		b("box", at + Vector3(0, 3.2, s * 1.2), SLATE.lightened(0.04 if s > 0 else 0.0), Vector3(2.75, 0.16, w + 0.5), PI * 0.5, 0.0, s * 0.45)
	# gable ends filling the triangle under the roof
	for e in [-1.0, 1.0]:
		b("cone", at + Vector3(e * (w * 0.5 - 0.1), 2.6, 0), STONE, Vector3(0.2, 1.25, d), 0.0, 0.0, 0.0)
	b("box", at + Vector3(0, 3.85, 0), SLATE.darkened(0.1), Vector3(w + 0.6, 0.22, 0.4))  # the ridge
	b("box", at + Vector3(-w * 0.5 - 0.03, 1.0, 0.4), WOOD_DK, Vector3(0.06, 2.0, 1.3))  # the door
	b("box", at + Vector3(-w * 0.5 - 0.04, 1.2, 0.4), WOOD, Vector3(0.06, 0.12, 1.3), 0.0, 0.0, 0.0)
	# the trough and a hay heap by the east wall
	var t := at + Vector3(w * 0.5 + 1.0, 0, 1.4)
	b("box", t + Vector3(0, 0.3, 0), STONE_DK, Vector3(0.8, 0.6, 1.8))
	b("box", t + Vector3(0, 0.58, 0), Color(0.2, 0.26, 0.28), Vector3(0.6, 0.04, 1.6), 0.0, 0.3)
	b("ball", at + Vector3(w * 0.5 + 0.9, 0.3, -1.2), HAY, Vector3(1.4, 0.7, 1.2))


# 4 ---------- the aid post behind the last hedge ----------

func _aid_post() -> void:
	var c := Vector3(52, 0, -12)
	# four poles, a pitched Moonlit-canvas roof, open sides
	for p in [Vector3(-6, 0, -4), Vector3(6, 0, -4), Vector3(-6, 0, 4), Vector3(6, 0, 4)]:
		b("cyl", c + p + Vector3(0, 1.3, 0), WOOD_DK, Vector3(0.14, 2.6, 0.14))
		solid(Vector3(0.25, 2.6, 0.25), c + p)
	for s in [-1.0, 1.0]:
		b("box", c + Vector3(0, 2.85, s * 2.1), CANVAS, Vector3(4.4, 0.06, 12.4), PI * 0.5, 0.0, s * 0.3)
	b("cyl", c + Vector3(0, 3.5, 0), WOOD_DK, Vector3(0.1, 12.4, 0.1), 0.0, 0.0, PI * 0.5)
	b("box", c + Vector3(0, 2.4, -4.05), BLUE, Vector3(1.4, 0.7, 0.04))
	b("box", c + Vector3(0, 2.4, -4.08), Color(0.95, 0.95, 0.95), Vector3(0.5, 0.16, 0.02))  # a white cross on blue
	b("box", c + Vector3(0, 2.4, -4.08), Color(0.95, 0.95, 0.95), Vector3(0.16, 0.5, 0.02))
	# three stretchers, two with wounded under blankets
	for k in 3:
		var p := c + Vector3(-3.4 + k * 3.4, 0, -0.5)
		for x in [-0.32, 0.32]:
			pole(p + Vector3(x, 0.3, 0), 2.4, 0.04, PI * 0.5, WOOD)
		b("box", p + Vector3(0, 0.32, 0), Color(0.86, 0.84, 0.78), Vector3(0.62, 0.03, 1.9))
		if k < 2:
			b("ball", p + Vector3(0, 0.45, 0.2), BLUE.lightened(0.25), Vector3(0.55, 0.28, 1.3))
			b("ball", p + Vector3(0, 0.5, -0.65), Color(0.85, 0.75, 0.6), Vector3.ONE * 0.36)
			b("ring", p + Vector3(0, 0.6, -0.65), Color(0.96, 0.96, 0.94), Vector3(0.38, 0.5, 0.38))  # a bandage
	m("Barrel", c + Vector3(4.6, 0, 3.0), 0.0, 1.0, WOOD)
	m("Bucket_Wooden_1", c + Vector3(3.8, 0, 3.4), 0.0, 1.0, WOOD)
	b("cyl", c + Vector3(-4.6, 0.3, 3.0), Color(0.62, 0.5, 0.3), Vector3(0.7, 0.6, 0.7))  # the bandage basket
	for k in 3:
		b("cyl", c + Vector3(-4.6 + (k - 1) * 0.18, 0.62, 3.0), Color(0.95, 0.95, 0.92), Vector3(0.14, 0.14, 0.14), 0.0, 0.0, PI * 0.5)
	m("Bench", c + Vector3(0, 0, 3.0), 0.0, 1.0, WOOD)
	solid(Vector3(2.8, 0.6, 0.6), c + Vector3(0, 0, 3.0))
	soldier(c + Vector3(-3.4, 0, 1.3), 0.0, L.WORK, L.BEND, 1.0)  # the medic, bending over the first stretcher


# 5 ---------- the hedge lines ----------

func _hedge_lines() -> void:
	for hz in Land.HEDGES:
		# sharpened stakes leaning out of the forest side
		var x := -128.0
		while x <= 128.0:
			var near_gap := false
			for g in Land.HEDGE_GAPS:
				if absf(x - g) < 5.0:
					near_gap = true
			if not near_gap and not in_mill_area(x, hz):
				var tilt := 0.62
				var dir := Vector3(0, cos(tilt), sin(tilt))
				var foot := Vector3(x + randf_range(-0.3, 0.3), 0, hz + 1.3)
				b("cyl", foot + dir * 0.8, WOOD_DK, Vector3(0.12, 1.6, 0.12), PI * 0.5, 0.0, tilt)
				b("cone", foot + dir * 1.75, WOOD.lightened(0.15), Vector3(0.13, 0.32, 0.13), PI * 0.5, 0.0, tilt)
			x += 3.0
		# the field gates swung open toward the village (the road gap has none)
		for g in Land.HEDGE_GAPS:
			if g == 0.0 or in_mill_area(g, hz):
				continue
			var a := 1.35
			for side in [-1.0, 1.0]:
				var hinge := Vector3(g + side * 3.0, 0, hz)
				var dir := Vector3(-side * cos(a), 0, -sin(a))
				var yaw := a if side < 0.0 else PI - a
				var mid := hinge + dir * 1.45
				for y in [0.35, 0.75, 1.15]:
					b("box", mid + Vector3(0, y, 0), WOOD, Vector3(2.8, 0.1, 0.06), yaw)
				b("box", mid + Vector3(0, 0.75, 0), WOOD_DK, Vector3(2.9, 0.08, 0.05), yaw, 0.0, 0.3)
		# a Moonlit pennant every 20 m on the village side
		x = -120.0
		while x <= 120.0:
			if not in_mill_area(x, hz) and absf(x) > 4.0:
				var p := Vector3(x, 0, hz - 1.4)
				b("cyl", p + Vector3(0, 1.6, 0), WOOD_DK, Vector3(0.08, 3.2, 0.08))
				b("box", p + Vector3(0.45, 2.85, 0), BLUE, Vector3(0.9, 0.5, 0.03))
				b("cone", p + Vector3(1.05, 2.85, 0), BLUE, Vector3(0.5, 0.3, 0.03), 0.0, 0.0, -PI * 0.5)
			x += 20.0
		# a line of Moonlit soldiers standing behind the hedge, facing the forest
		var xs: Array = [-30.0, -20.0, -12.0, 12.0, 20.0, 30.0, 60.0, 70.0, 100.0, 110.0]
		if hz > 60.0:
			xs.append_array([-60.0, -70.0, -100.0, -110.0])
		for sx in xs:
			soldier(Vector3(sx + randf_range(-0.6, 0.6), 0, hz - 3.0 + randf_range(-0.4, 0.4)), PI + randf_range(-0.2, 0.2))


# 6 ---------- the middle field ----------

func _middle_field() -> void:
	# a lone oak with a bench under it
	var o := Vector3(40, 0, 19)
	ch._prop(F, "nature/CommonTree_1.gltf", o, 0.7, 0.95)
	land.block(Vector3(1.0, 3.0, 1.0), o + Vector3(0, 1.5, 0))
	b("cyl", o + Vector3(0, 0.04, 0), Color(0.36, 0.42, 0.24), Vector3(8.0, 0.06, 8.0))  # the shade has kept the grass
	m("Bench", o + Vector3(0, 0, 4.9), PI, 1.0, WOOD)
	solid(Vector3(2.8, 0.6, 0.6), o + Vector3(0, 0, 4.9))
	# the scarecrow, with a Moonlit-blue scarf someone tied on for luck
	var sc := Vector3(-20, 0, 18)
	b("cyl", sc + Vector3(0, 1.0, 0), WOOD_DK, Vector3(0.1, 2.0, 0.1))
	b("box", sc + Vector3(0, 1.5, 0), WOOD_DK, Vector3(1.4, 0.08, 0.08))
	b("box", sc + Vector3(0, 1.25, 0), Color(0.5, 0.36, 0.26), Vector3(0.55, 0.65, 0.3))
	b("ball", sc + Vector3(0, 1.85, 0), HAY, Vector3.ONE * 0.4)
	b("ring", sc + Vector3(0, 1.62, 0), BLUE, Vector3(0.38, 0.5, 0.38))
	b("cone", sc + Vector3(0, 2.2, 0), Color(0.4, 0.3, 0.2), Vector3(0.6, 0.4, 0.6))
	# an abandoned hay wain, one wheel off
	var w := Vector3(24, 0, 27.2)
	m("Stall_Cart_Empty", w + Vector3(0.6, 0, 0), 0.0, 1.15, WOOD_DK, 0.12)
	for k in 4:
		b("ball", w + Vector3(-1.0 + k * 0.65, 1.2, 0), HAY, Vector3(1.0, 0.6, 1.5))
	b("cyl", w + Vector3(2.0, 0.45, 1.6), WOOD_DK, Vector3(0.9, 0.1, 0.9), 0.3, 0.0, 0.0)  # the lost wheel, flat in the wheat
	solid(Vector3(3.6, 1.6, 2.0), w)


# 7 ---------- the firebreak: what Rocket has to do, before doing it ----------

func _firebreak() -> void:
	# the ploughed strip across the wheat (land6 cut the wheat for it at z 53.4..54.6)
	for side in [-1.0, 1.0]:
		var cx: float = side * 69.0
		b("box", Vector3(cx, 0.03, 54.0), Color(0.32, 0.24, 0.16), Vector3(130.0, 0.05, 1.2))
		for k in 3:
			b("box", Vector3(cx, 0.1, 53.6 + k * 0.4), Color(0.4, 0.3, 0.2), Vector3(130.0, 0.1, 0.14))
	for at in Land.FIREBREAK:
		var p: Vector3 = at
		# three oil jars, a coil of fuse, a red flag on a stick
		for k in 3:
			m("Vase_4", p + Vector3(2.5 + (k % 2) * 0.5, 0, 1.5 + (k / 2) * 0.5), k * 0.7, 0.9, Color(0.55, 0.38, 0.25))
		b("ring", p + Vector3(2.0, 0.06, -1.3), Color(0.28, 0.22, 0.16), Vector3(0.7, 0.5, 0.7))
		b("ring", p + Vector3(2.0, 0.12, -1.3), Color(0.28, 0.22, 0.16), Vector3(0.55, 0.5, 0.55))
		b("cyl", p + Vector3(-1.4, 1.1, 1.2), WOOD_DK, Vector3(0.06, 2.2, 0.06))
		b("box", p + Vector3(-1.05, 1.95, 1.2), Color(0.86, 0.16, 0.12), Vector3(0.7, 0.42, 0.03))


# 8 ---------- Rai's command post ----------

func _command_post() -> void:
	var c := Vector3(11, 0, 60)  # the tent: 10 x 8, open to the south
	for p in [Vector3(-5, 0, -4), Vector3(5, 0, -4), Vector3(-5, 0, 4), Vector3(5, 0, 4)]:
		b("cyl", c + p + Vector3(0, 1.5, 0), WOOD_DK, Vector3(0.15, 3.0, 0.15))
		solid(Vector3(0.25, 3.0, 0.25), c + p)
	for s in [-1.0, 1.0]:
		b("box", c + Vector3(0, 3.2, s * 2.05), CANVAS, Vector3(4.4, 0.06, 10.4), PI * 0.5, 0.0, s * 0.36)
	b("box", c + Vector3(0, 1.5, -4.0), CANVAS.darkened(0.06), Vector3(10.0, 3.0, 0.06))  # the back wall
	solid(Vector3(10.0, 3.0, 0.3), c + Vector3(0, 0, -4.0))
	for x in [-5.0, 5.0]:  # side walls, half-rolled
		b("box", c + Vector3(x, 1.9, -1.5), CANVAS.darkened(0.06), Vector3(0.06, 2.2, 5.0))
		solid(Vector3(0.3, 2.2, 5.0), c + Vector3(x, 0.8, -1.5))
	b("box", c + Vector3(0, 3.35, 4.03), BLUE, Vector3(10.4, 0.5, 0.05))  # the valance, Moonlit blue
	b("ball", c + Vector3(0, 3.35, 4.07), MOON, Vector3(0.6, 0.6, 0.04))
	# the map table: a map of Glenwood held down with stones, blue and green markers
	m("Table_Large", c + Vector3(0, 0, 0), 0.0, 1.0, WOOD)
	solid(Vector3(2.85, 0.9, 1.1), c)
	b("box", c + Vector3(0, 0.93, 0), Color(0.9, 0.85, 0.68), Vector3(2.2, 0.02, 0.9))
	for k in 6:
		var blue := k < 3
		b("cyl", c + Vector3(-0.8 + k * 0.32, 1.0, (-0.2 if blue else 0.25)), BLUE if blue else Color(0.3, 0.5, 0.2), Vector3(0.1, 0.12, 0.1))
	for x in [-1.0, 1.0]:
		b("ball", c + Vector3(x, 0.98, 0.35), STONE_DK, Vector3(0.14, 0.1, 0.14))
	# chests and a stool at the back
	m("Chest_Wood", c + Vector3(-3.4, 0, -3.2), 0.0, 1.0, WOOD_DK)
	m("Stool", c + Vector3(0.6, 0, 1.0), 0.0, 1.0, WOOD)
	soldier(c + Vector3(0, 0, -1.2), 0.0, L.WORK, L.WRITE)  # the officer at the map, back to the wall
	soldier(Vector3(-1.0, 0, 62.0), PI, L.STILL, 0.0, 1.2)  # Rai, under the moon banner, watching the hedge
	# supply wagons east of the tent
	for z in [58.2, 62.2]:
		m("Stall_Cart_Empty", Vector3(20.6, 0, z), 0.0, 1.0, WOOD_DK)
		solid(Vector3(3.1, 1.5, 1.1), Vector3(20.0, 0, z))
	for p in [Vector3(19.4, 0.9, 58.2), Vector3(20.3, 0.9, 58.2), Vector3(19.6, 0.9, 62.2)]:
		m("Crate_Wooden", p, randf_range(-0.2, 0.2), 0.8, WOOD)
	m("Bag", Vector3(20.6, 0.9, 62.3), 0.4, 1.0, Color(0.7, 0.62, 0.48))
	# spear rack and the horn stand
	m("WeaponStand", Vector3(-28, 0, 63.4), 0.0, 1.0, WOOD_DK)
	solid(Vector3(1.4, 1.6, 0.6), Vector3(-28, 0, 63.4))
	var h := Vector3(4.6, 0, 64.6)
	b("cyl", h + Vector3(0, 0.8, 0), WOOD_DK, Vector3(0.1, 1.6, 0.1))
	b("cone", h + Vector3(0.3, 1.65, 0), Color(0.9, 0.82, 0.6), Vector3(0.22, 0.8, 0.22), 0.0, 0.0, -PI * 0.5)


# 9 ---------- the lookout by the front gate ----------

func _lookout() -> void:
	var c := Vector3(-8, 0, 68)
	var top := 2.4
	for p in [Vector3(-1.3, 0, -1.3), Vector3(1.3, 0, -1.3), Vector3(-1.3, 0, 1.3), Vector3(1.3, 0, 1.3)]:
		b("cyl", c + p + Vector3(0, (top + 1.1) * 0.5, 0), WOOD_DK, Vector3(0.18, top + 1.1, 0.18))
		solid(Vector3(0.25, top, 0.25), c + p)
	b("box", c + Vector3(0, top, 0), WOOD, Vector3(3.0, 0.16, 3.0))
	land.block(Vector3(3.0, 0.16, 3.0), c + Vector3(0, top, 0))
	for s in [-1.0, 1.0]:
		b("box", c + Vector3(s * 1.4, top + 0.9, 0), WOOD, Vector3(0.08, 0.1, 2.9))
		b("box", c + Vector3(0, top + 0.9, s * 1.4), WOOD, Vector3(2.9, 0.1, 0.08))
	# the ladder, on the village side
	for x in [-0.35, 0.35]:
		b("cyl", c + Vector3(x, top * 0.5, -1.75), WOOD_DK, Vector3(0.07, top + 0.2, 0.07), 0.0, 0.0, 0.0)
	for k in 6:
		b("box", c + Vector3(0, 0.3 + k * 0.4, -1.75), WOOD, Vector3(0.7, 0.05, 0.05))
	soldier(c + Vector3(0.3, top + 0.08, 0.3), PI, L.STILL)
	b("cone", c + Vector3(-0.9, top + 1.0, 1.1), Color(0.9, 0.82, 0.6), Vector3(0.2, 0.7, 0.2), 0.0, 0.0, -PI * 0.5)


# 10 ---------- the approach: where Wilden comes from ----------

func _approach() -> void:
	# the marching lanes (land6 cut the wheat at x ±46): trampled straw, hoof-and-foot prints
	for x in [-46.0, 46.0]:
		b("box", Vector3(x, 0.03, 93.0), Color(0.6, 0.5, 0.3), Vector3(3.0, 0.05, 30.0))
		for k in 14:
			b("box", Vector3(x + randf_range(-1.1, 1.1), 0.08, 79.0 + k * 2.1), WHEAT.darkened(0.15), Vector3(0.9, 0.06, 0.25), randf_range(-0.6, 0.6))
	# scorched stalks round the two wheat fires
	for f in [Vector3(-70, 0, 96), Vector3(60, 0, 88)]:
		for k in 14:
			var a := k * TAU / 14.0
			var d := 3.0 + (k % 3) * 1.4
			b("cone", f + Vector3(cos(a) * d, 0.5, sin(a) * d), Color(0.12, 0.1, 0.09), Vector3(0.6, 1.0, 0.6))
	# a plough someone left in the furrow when the drums started
	var p := Vector3(29.5, 0, 96.6)
	pole(p + Vector3(0, 0.55, 0), 2.6, 0.08, 0.25, WOOD_DK)
	for s in [-1.0, 1.0]:
		b("cyl", p + Vector3(-1.4, 0.95, s * 0.3), WOOD, Vector3(0.07, 1.0, 0.07), 0.25, 0.0, 0.6)
	b("box", p + Vector3(1.2, 0.35, 0.3), Color(0.45, 0.45, 0.48), Vector3(0.6, 0.4, 0.06), 0.25, 0.0, 0.4)


# ---------- the wheat: a fringe of stalks along every edge, so the blocks read as wheat ----------

func _wheat_fringe() -> void:
	var step := 0.42
	for r in land.wheat_boxes:
		var rect: Rect2 = r
		var edges := [
			[Vector2(rect.position.x, rect.position.y), Vector2(rect.end.x, rect.position.y)],
			[Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y)],
			[Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x, rect.end.y)],
			[Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.end.y)],
		]
		for e in edges:
			var a: Vector2 = e[0]
			var c: Vector2 = e[1]
			var n := int(a.distance_to(c) / step)
			for k in n:
				var q := a.lerp(c, (k + randf()) / n)
				if in_mill_area(q.x, q.y):
					continue
				var h := randf_range(0.8, 1.05)
				b("cone", Vector3(q.x, h * 0.5, q.y), WHEAT.lightened(randf() * 0.12), Vector3(0.16, h, 0.16), randf() * TAU, 0.0, randf_range(-0.15, 0.15))
