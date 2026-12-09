extends RefCounted
## Chapter 6: the Wilden camp dressed by hand (design/ch6-camp-plan.md, approved).
## Nine spaces. Wilden grows everything, nothing is made: woven-leaf tents on bent saplings,
## hollow-log drums with leaf skins, a thorn hedge for a wall, gourds for pots, glowing
## mushrooms for lamps. It's a stealth space, so the cover sits where the sneaking routes cross
## the guard beats. Small shapes go through PalaceLife's batches; big pieces get colliders.

const Land := preload("res://scripts/land6.gd")
const LifeScript := preload("res://scripts/palace_life.gd")
const F := "glenwood"

const BARK := Color(0.36, 0.26, 0.17)
const BARK_DK := Color(0.24, 0.17, 0.11)
const LEAF := Color(0.32, 0.5, 0.22)
const LEAF_DK := Color(0.2, 0.34, 0.15)
const MOSS := Color(0.3, 0.42, 0.2)
const SOIL := Color(0.24, 0.18, 0.12)
const GOURD := Color(0.78, 0.62, 0.3)
const RESIN := Color(1.0, 0.55, 0.12)
const SHROOM := Color(0.66, 0.95, 0.4)
const PETAL := [Color(0.92, 0.45, 0.62), Color(0.95, 0.8, 0.3), Color(0.85, 0.35, 0.3), Color(0.7, 0.5, 0.9)]
const SKIN := Color(0.42, 0.62, 0.3)  # chapter6 WILDEN

var ch  # chapter6.gd
var L  # PalaceLife: the batches
var land  # land6.gd


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	L = LifeScript.new(ch)
	L.rng.seed = 6616


func m(name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(F, name, p, yaw, scl, col, roll)


func b(kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(F, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


func solid(size: Vector3, center: Vector3, yaw := 0.0) -> void:
	land.block(size, center + Vector3(0, size.y * 0.5, 0), yaw)


## A log lying on its side, along yaw (0: east-west).
func log_(p: Vector3, len: float, r: float, yaw := 0.0, col := BARK) -> void:
	b("cyl", p, col, Vector3(r * 2.0, len, r * 2.0), yaw, 0.0, PI * 0.5)


func gourd(p: Vector3, s := 1.0, glow := 0.0) -> void:
	var c := RESIN if glow > 0.0 else GOURD.darkened(randf() * 0.15)
	b("ball", p + Vector3(0, 0.22 * s, 0), c, Vector3(0.46, 0.42, 0.46) * s, 0.0, glow)
	b("ball", p + Vector3(0, 0.5 * s, 0), c, Vector3(0.28, 0.26, 0.28) * s, 0.0, glow)
	b("cyl", p + Vector3(0, 0.68 * s, 0), BARK_DK, Vector3(0.05, 0.14, 0.05) * s)


func mushrooms(p: Vector3) -> void:
	for k in 3:
		var a := k * 2.1 + p.x
		var q := p + Vector3(cos(a) * 0.35, 0, sin(a) * 0.35)
		var s := 0.7 + 0.25 * k
		b("cyl", q + Vector3(0, 0.15 * s, 0), Color(0.85, 0.9, 0.75), Vector3(0.08, 0.3, 0.08) * s)
		b("ball", q + Vector3(0, 0.32 * s, 0), SHROOM, Vector3(0.36, 0.16, 0.36) * s, 0.0, 1.2)


func build() -> void:
	_palisade()
	_arch()
	_parade_ground()
	_catapult_yard()
	_drum_stage()
	_tent()
	_cookery()
	_sleeping_lines()
	_fern_hide()
	_mud_bank()
	_cover()
	for p in [Vector3(-20, 0, 130), Vector3(-10, 0, 156), Vector3(10, 0, 156), Vector3(20, 0, 141), Vector3(36, 0, 150), Vector3(-40, 0, 156), Vector3(44, 0, 138)]:
		mushrooms(p)
	L._flush()


# ---------- the thorn palisade: a low grown hedge, three ways in (plus the gap at the bank) ----------

func _palisade() -> void:
	var runs := [
		[Vector2(-60, 128), Vector2(-60, 180)], [Vector2(-60, 180), Vector2(60, 180)], [Vector2(60, 180), Vector2(60, 132)],
		[Vector2(-60, 118), Vector2(-38, 118)], [Vector2(-30, 118), Vector2(-14, 118)],  # the bank gap: Lasagna's way out
		[Vector2(14, 118), Vector2(60, 118)], [Vector2(60, 118), Vector2(60, 122)],
	]
	for r in runs:
		var a: Vector2 = r[0]
		var c: Vector2 = r[1]
		var mid := (a + c) * 0.5
		var len := a.distance_to(c)
		var yaw := atan2(c.x - a.x, c.y - a.y) + PI * 0.5
		land.box(Vector3(len, 1.5, 1.2), Vector3(mid.x, 0.75, mid.y), land.m("hedge"), yaw)
		# thorns poking out of the top and sides
		var n := int(len / 1.4)
		for k in n:
			var p := a.lerp(c, (k + 0.5) / n)
			var j := Vector3(p.x, 1.45, p.y)
			b("cone", j, BARK_DK, Vector3(0.12, 0.55, 0.12), 0.0, 0.0, (0.35 if k % 2 == 0 else -0.35))
			b("ball", Vector3(p.x, 1.25, p.y), LEAF_DK.lightened((k % 3) * 0.06), Vector3(1.1, 0.5, 1.4), yaw)


# 1 ---------- the parade arch over the road in ----------

func _arch() -> void:
	for x in [-6.0, 6.0]:
		# two bent saplings, bark bound with vine
		b("cyl", Vector3(x, 2.4, 118), BARK, Vector3(0.7, 4.8, 0.7))
		solid(Vector3(1.0, 4.8, 1.0), Vector3(x, 0, 118))
		for k in 4:
			b("ring", Vector3(x, 0.8 + k * 1.1, 118), LEAF_DK, Vector3(0.85, 0.5, 0.85))
	# the bow across, built of seed pods
	for k in 25:
		var t := k / 24.0
		var x := lerpf(-6.0, 6.0, t)
		var y := 4.8 + sin(t * PI) * 1.6
		b("ball", Vector3(x, y, 118), BARK.lightened(0.1), Vector3(0.9, 0.7, 0.9))
		if k % 2 == 0:
			b("ball", Vector3(x, y + 0.1, 118.42), PETAL[(k / 2) % PETAL.size()], Vector3.ONE * 0.42)
			b("ball", Vector3(x, y + 0.1, 117.58), PETAL[(k / 2 + 2) % PETAL.size()], Vector3.ONE * 0.42)
		b("ball", Vector3(x, y - 0.3, 118), LEAF, Vector3(0.6, 0.35, 1.0))
	# leaf banners hung from the posts
	for x in [-6.9, 6.9]:
		b("box", Vector3(x, 3.4, 118), LEAF, Vector3(0.05, 2.0, 0.9))
		b("cone", Vector3(x, 2.2, 118), LEAF, Vector3(0.05, 0.5, 0.9), 0.0, 0.0, PI)


# 2 ---------- the parade ground: where the Grand Bloom stood ----------

func _parade_ground() -> void:
	var c := Vector3(0, 0, 138)
	# the torn-up hollow: overlapping patches of dark turned earth
	for q in [Vector3(0, 0, 0), Vector3(-2.6, 0, 1.2), Vector3(2.4, 0, -1.0), Vector3(0.8, 0, 2.4), Vector3(-1.4, 0, -2.2)]:
		b("ball", c + q + Vector3(0, 0.02, 0), SOIL.lightened(absf(q.x) * 0.01), Vector3(6.0, 0.12, 4.8), q.x)
	# the roots it tore out when it walked: thick, snapped, pointing out from the middle
	for k in 9:
		var a := k * TAU / 9.0 + 0.3
		var d := 3.2 + (k % 3) * 0.6
		var p := c + Vector3(cos(a) * d, 0.18, sin(a) * d * 0.8)
		b("cyl", p, BARK_DK, Vector3(0.36, 2.6 + (k % 2), 0.36), -a + PI * 0.5, 0.0, PI * 0.5 - 0.2)
		b("ball", p + Vector3(cos(a) * 1.5, 0.05, sin(a) * 1.2), SOIL.lightened(0.08), Vector3(0.9, 0.35, 0.9))
	# eight leaf banners on poles, four a side
	for z in [124.0, 152.0]:
		for x in [-12.0, -6.0, 6.0, 12.0]:
			var p := Vector3(x, 0, z)
			b("cyl", p + Vector3(0, 2.0, 0), BARK, Vector3(0.18, 4.0, 0.18))
			solid(Vector3(0.3, 4.0, 0.3), p)
			var col: Color = PETAL[int(absf(x) / 6.0) % PETAL.size()]
			b("box", p + Vector3(0, 3.0, 0), LEAF.lightened(0.05), Vector3(1.1, 1.7, 0.05))
			b("ball", p + Vector3(0, 3.1, 0.06), col, Vector3(0.5, 0.5, 0.12))
			b("cone", p + Vector3(0, 1.9, 0), LEAF.lightened(0.05), Vector3(1.1, 0.5, 0.05), 0.0, 0.0, PI)
			b("ball", p + Vector3(0, 4.1, 0), col, Vector3.ONE * 0.32)


# 3 ---------- the catapult yard: what's being thrown at the village ----------

func _catapult_yard() -> void:
	for at in Land.CATAPULTS:
		var p: Vector3 = at
		# two piles of glowing resin gourds, ready
		for q in [p + Vector3(4.2, 0, 1.5), p + Vector3(5.2, 0, 2.8)]:
			for k in 4:
				gourd(q + Vector3((k % 2) * 0.55 - 0.27, 0, (k / 2) * 0.55 - 0.27), 0.8, 1.2)
			gourd(q + Vector3(0, 0.55, 0), 0.75, 1.2)
		solid(Vector3(1.4, 1.1, 2.6), p + Vector3(4.7, 0, 2.15))
		# a wicker basket of more, and a coil of vine rope
		b("cyl", p + Vector3(-3.6, 0.35, 1.8), Color(0.62, 0.5, 0.3), Vector3(0.9, 0.7, 0.9))
		for k in 3:
			b("ball", p + Vector3(-3.6 + (k - 1) * 0.25, 0.72, 1.8), GOURD, Vector3.ONE * 0.3)
		b("ring", p + Vector3(-3.0, 0.08, -1.4), Color(0.45, 0.55, 0.25), Vector3(0.9, 0.6, 0.9))
		b("ring", p + Vector3(-3.0, 0.16, -1.4), Color(0.45, 0.55, 0.25), Vector3(0.75, 0.6, 0.75))


# 4 ---------- the drum stage ----------

func _drum_stage() -> void:
	var d := Land.DRUMS
	# leaf skins on the four big drums, lashed with vine
	for k in 4:
		var p := d + Vector3(-3.6 + k * 2.4, 2.32, 0.8)
		b("cyl", p, Color(0.62, 0.72, 0.42), Vector3(1.62, 0.04, 1.62))
		b("ring", p + Vector3(0, -0.05, 0), Color(0.3, 0.42, 0.18), Vector3(1.7, 0.4, 1.7))
		# drumsticks: knobbed twigs left on top
		for s in [-1.0, 1.0]:
			b("cyl", p + Vector3(s * 0.25, 0.06, 0.1), BARK.lightened(0.15), Vector3(0.06, 0.8, 0.06), s * 0.4, 0.0, PI * 0.5)
	# log steps up to the stage at the front
	log_(d + Vector3(0, 0.25, -3.9), 4.0, 0.25)
	log_(d + Vector3(0, 0.5, -3.6), 4.0, 0.25)
	# spare drums stacked to the west
	for p in [Vector3(-34, 0, 149), Vector3(-34, 0, 151.2), Vector3(-34, 1.1, 150.1)]:
		b("cyl", p + Vector3(0, 0.55, 0), BARK.lightened(0.05), Vector3(1.4, 1.1, 1.4))
		b("cyl", p + Vector3(0, 1.11, 0), Color(0.62, 0.72, 0.42), Vector3(1.3, 0.03, 1.3))
	solid(Vector3(1.6, 2.2, 3.8), Vector3(-34, 0, 150.1))
	# the reed pipe rack: a frame of saplings, reed pipes leaning in it
	var r := Vector3(-19.4, 1.0, 152.5)
	for x in [-1.0, 1.0]:
		b("cyl", r + Vector3(x, 0.6, 0), BARK, Vector3(0.1, 1.2, 0.1))
	b("cyl", r + Vector3(0, 1.1, 0), BARK, Vector3(0.08, 2.1, 0.08), PI * 0.5, 0.0, PI * 0.5)
	for k in 6:
		b("cyl", r + Vector3(-0.8 + k * 0.32, 0.6, 0.12), Color(0.72, 0.68, 0.42), Vector3(0.07, 1.25, 0.07), 0.0, 0.0, 0.12)


# 5 ---------- Hask's grand tent: office and vanity ----------

func _tent() -> void:
	var t := Land.TENT  # door north at z 155.5, back flap south at x 32
	# woven-leaf texture: ribs of bent saplings over the roof and down the walls
	for k in 5:
		var x := t.x - 4.8 + k * 2.4
		b("box", Vector3(x, 1.7, 155.25), BARK, Vector3(0.14, 3.4, 0.1))
		b("box", Vector3(x, 1.7, 164.75), BARK, Vector3(0.14, 3.4, 0.1))
	# overlapping leaves woven over the walls, rows of them like scales (gaps at the door and flap)
	for row in 3:
		var y := 0.75 + row * 1.05
		for i in 8:
			var x := 22.7 + i * 1.5 + (0.75 if row % 2 == 1 else 0.0)
			var col := LEAF_DK.lightened(((i + row) % 3) * 0.05)
			if x < 33.4 and absf(x - 28.0) > 1.4:
				b("ball", Vector3(x, y, 155.32), col, Vector3(1.6, 1.25, 0.2))
			if x < 33.4 and absf(x - 32.0) > 1.4:
				b("ball", Vector3(x, y, 164.68), col, Vector3(1.6, 1.25, 0.2))
		for i in 6:
			var z := 156.2 + i * 1.5 + (0.75 if row % 2 == 1 else 0.0)
			if z < 164.2:
				var col := LEAF_DK.lightened(((i + row + 1) % 3) * 0.05)
				b("ball", Vector3(21.82, y, z), col, Vector3(0.2, 1.25, 1.6))
				b("ball", Vector3(34.18, y, z), col, Vector3(0.2, 1.25, 1.6))
	# the door: two leaf banners either side, a flower crown hung over it
	for x in [-1.3, 1.3]:
		b("box", t + Vector3(x, 1.8, -4.7), Color(0.92, 0.45, 0.62), Vector3(0.6, 2.6, 0.05))
	b("ring", t + Vector3(0, 2.7, -4.7), PETAL[1], Vector3(0.8, 0.6, 0.8), 0.0, 0.0, PI * 0.5)
	# the writing table (land6 built it): the plan scroll, a seed-ink gourd, a reed pen
	b("box", t + Vector3(0, 0.92, 1.7), Color(0.9, 0.86, 0.72), Vector3(1.2, 0.02, 0.8), 0.1)
	b("ball", t + Vector3(0.85, 1.0, 1.9), GOURD, Vector3(0.2, 0.2, 0.2))
	b("cyl", t + Vector3(0.6, 0.94, 1.5), Color(0.7, 0.66, 0.4), Vector3(0.03, 0.5, 0.03), 0.5, 0.0, PI * 0.5)
	# his throne of woven roots, in the back corner, facing the door
	var th := Vector3(32.5, 0, 163.2)
	b("box", th + Vector3(0, 0.3, 0), BARK_DK, Vector3(1.4, 0.6, 1.2))
	b("box", th + Vector3(0, 1.3, 0.5), BARK_DK, Vector3(1.4, 2.0, 0.25))
	for k in 5:
		b("cyl", th + Vector3(-0.6 + k * 0.3, 2.5, 0.5), BARK, Vector3(0.12, 0.9 - absf(k - 2) * 0.2, 0.12), 0.0, 0.0, (k - 2) * 0.25)
	b("box", th + Vector3(0, 0.65, 0), MOSS, Vector3(1.2, 0.12, 1.0))
	solid(Vector3(1.5, 1.4, 1.4), th)
	# the mirror pool, ringed with stones and a lip of moss: he checks himself before every parade
	var mp := Vector3(24.6, 0, 158.4)
	for k in 10:
		var a := k * TAU / 10.0
		b("ball", mp + Vector3(cos(a) * 1.55, 0.1, sin(a) * 1.55), Color(0.55, 0.55, 0.52), Vector3(0.45, 0.3, 0.45))
	b("ring", mp + Vector3(0, 0.05, 0), MOSS, Vector3(3.0, 0.4, 3.0))
	# the flower-crown stand: a forked branch, three crowns on it
	var cs := Vector3(23.3, 0, 163.3)
	b("cyl", cs + Vector3(0, 0.8, 0), BARK, Vector3(0.12, 1.6, 0.12))
	for k in 3:
		var y := 0.7 + k * 0.45
		b("cyl", cs + Vector3(0.3 * (1 - 2 * (k % 2)), y, 0), BARK, Vector3(0.06, 0.6, 0.06), 0.0, 0.0, 0.9 * (1 - 2 * (k % 2)))
		b("ring", cs + Vector3(0.55 * (1 - 2 * (k % 2)), y + 0.25, 0), PETAL[k], Vector3(0.45, 0.6, 0.45))
	solid(Vector3(0.5, 1.6, 0.5), cs)
	# parade banners rolled up against the east wall
	for k in 3:
		b("cyl", Vector3(33.4, 1.1, 157.2 + k * 0.5), LEAF.lightened(0.1 * k), Vector3(0.25, 2.2, 0.25), 0.0, 0.0, -0.18)
	# a moss bedroll, his slippers of folded leaves
	b("box", Vector3(23.6, 0.12, 161.0), MOSS, Vector3(1.0, 0.2, 2.1))
	# the mushroom lamp: a tall glowing cap on a stalk (the tent's one real light)
	var lp := Vector3(31.0, 0, 156.6)
	b("cyl", lp + Vector3(0, 0.6, 0), Color(0.85, 0.9, 0.75), Vector3(0.18, 1.2, 0.18))
	b("ball", lp + Vector3(0, 1.3, 0), SHROOM, Vector3(0.9, 0.42, 0.9), 0.0, 3.0)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 1.0, 0.5)
	l.light_energy = 1.2
	l.omni_range = 7.5
	ch.floors[F].add_child(l)
	l.global_position = lp + Vector3(0, 1.6, 0)


# 6 ---------- the resin cookery ----------

func _cookery() -> void:
	var c := Land.COOKERY
	# the fire under the pot, and the pot itself: a huge gourd, cut open, resin bubbling
	for k in 6:
		var a := k * TAU / 6.0
		log_(c + Vector3(cos(a) * 0.6, 0.5, sin(a) * 0.6), 1.2, 0.12, -a, BARK_DK)
	b("cone", c + Vector3(0, 0.75, 0), Color(1.0, 0.45, 0.1), Vector3(0.9, 0.8, 0.9), 0.0, 3.0)
	b("ball", c + Vector3(0, 1.45, 0), GOURD.darkened(0.2), Vector3(1.6, 1.1, 1.6))
	b("cyl", c + Vector3(0, 1.98, 0), RESIN, Vector3(1.25, 0.06, 1.25), 0.0, 3.0)
	for k in 4:
		b("ball", c + Vector3(cos(k * 1.7) * 0.35, 2.02, sin(k * 1.7) * 0.35), RESIN.lightened(0.2), Vector3.ONE * 0.18, 0.0, 3.0)
	# a stirring branch left in it
	b("cyl", c + Vector3(0.3, 2.3, 0.1), BARK, Vector3(0.07, 1.6, 0.07), 0.4, 0.0, 0.5)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 2.0
	l.omni_range = 9.0
	ch.floors[F].add_child(l)
	l.global_position = c + Vector3(0, 1.4, 0)
	# gourd caps on the five log stools (land6 built the stools)
	for k in 5:
		var a := k * TAU / 5.0
		b("cyl", c + Vector3(cos(a) * 3.0, 0.83, sin(a) * 3.0), MOSS, Vector3(0.8, 0.06, 0.8))
	# the drying racks: sapling frames, filled gourds hanging from them
	for z in [140.6, 142.4]:
		var r := Vector3(54.5, 0, z)
		for x in [-1.5, 1.5]:
			b("cyl", r + Vector3(x, 0.9, 0), BARK, Vector3(0.1, 1.8, 0.1))
		b("cyl", r + Vector3(0, 1.75, 0), BARK, Vector3(0.08, 3.1, 0.08), PI * 0.5, 0.0, PI * 0.5)
		for k in 5:
			b("cyl", r + Vector3(-1.2 + k * 0.6, 1.55, 0), Color(0.45, 0.55, 0.25), Vector3(0.02, 0.4, 0.02))
			b("ball", r + Vector3(-1.2 + k * 0.6, 1.2, 0), GOURD.lightened((k % 2) * 0.08), Vector3(0.32, 0.4, 0.32))
	solid(Vector3(3.4, 1.8, 2.6), Vector3(54.5, 0, 141.5))
	# the firewood stack
	for j in 3:
		for k in 4 - j:
			log_(Vector3(41.0, 0.18 + j * 0.32, 143.0 + (k - (3 - j) * 0.5) * 0.36), 1.8, 0.17, PI * 0.5, BARK.darkened(0.05 * k))
	solid(Vector3(1.9, 1.0, 1.6), Vector3(41.0, 0, 142.9))
	# empty gourds waiting to be filled, by the recipe stone
	for k in 5:
		gourd(Vector3(43.2 + (k % 3) * 0.5, 0, 139.8 + (k / 3) * 0.6), 0.7)
	# two cooks at the pot, one stirring, one carrying
	_wilden(Vector3(45.6, 0, 148.6), atan2(48.0 - 45.6, 146.0 - 148.6) + PI)
	_wilden(Vector3(50.6, 0, 148.6), atan2(48.0 - 50.6, 146.0 - 148.6) + PI)


## A Wilden soldier as scenery (cooks): the trooper body, moss-green, leaf ears. One shared skin
## so the merge can batch them.
var _skin: StandardMaterial3D

func _wilden(p: Vector3, yaw: float) -> void:
	var mdl: Node3D = Plush.make_guard(0)
	if _skin == null:
		_skin = (mdl.get_meta("skin") as StandardMaterial3D).duplicate()
		_skin.albedo_color = SKIN
	var old = mdl.get_meta("skin")
	for mi in mdl.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override == old:
			(mi as MeshInstance3D).material_override = _skin
	var head: Node3D = mdl.get_meta("head") if mdl.has_meta("head") else null
	if head:
		for side in [-1.0, 1.0]:
			var ear := Plush.blob(head, land.m("leaf"), Vector3(side * 0.17, 0.12, 0.02), Vector3(0.05, 0.13, 0.03), 8)
			ear.rotation.z = side * -0.6
	ch.floors[F].add_child(mdl)
	mdl.global_position = p
	mdl.rotation.y = yaw
	solid(Vector3(0.7, 1.3, 0.7), p)


# 7 ---------- the sleeping lines ----------

func _sleeping_lines() -> void:
	for k in 6:
		var x := -11.5 + k * 4.2
		# a lean-to: two forked saplings, a ridge pole, a sloped roof of big leaves to the north
		for z in [166.2, 171.8]:
			b("cyl", Vector3(x, 1.0, z), BARK, Vector3(0.12, 2.0, 0.12))
		b("cyl", Vector3(x, 2.0, 169.0), BARK, Vector3(0.1, 5.8, 0.1), PI * 0.5, 0.0, PI * 0.5)
		b("box", Vector3(x - 0.85, 1.05, 169.0), LEAF_DK.lightened((k % 3) * 0.05), Vector3(0.08, 2.3, 6.0), 0.0, 0.0, -0.75)
		for j in 4:  # big leaves laid over the roof
			b("ball", Vector3(x - 0.8, 1.15, 166.8 + j * 1.45), LEAF.darkened(0.05 * (j % 2)), Vector3(0.25, 1.9, 1.7), 0.0, 0.0, -0.75)
		solid(Vector3(0.6, 2.0, 6.0), Vector3(x - 1.4, 0, 169.0))
		# moss beds, two sleepers each, snoring under leaf blankets
		for s in [[-0.1, 168.0], [0.8, 170.2]]:
			var p := Vector3(x + s[0], 0, s[1])
			b("box", p + Vector3(0, 0.1, 0), MOSS, Vector3(0.9, 0.2, 1.8))
			b("ball", p + Vector3(0, 0.32, 0.15), LEAF_DK, Vector3(0.75, 0.35, 1.3))
			b("ball", p + Vector3(0, 0.38, -0.7), SKIN, Vector3.ONE * 0.42)
			for side in [-1.0, 1.0]:
				b("ball", p + Vector3(side * 0.16, 0.58, -0.75), LEAF, Vector3(0.08, 0.22, 0.06), 0.0, 0.0, side * -0.6)
	# the dead campfire they sat round last night
	var f := Vector3(-1.0, 0, 175.0)
	for k in 8:
		var a := k * TAU / 8.0
		b("ball", f + Vector3(cos(a) * 1.1, 0.12, sin(a) * 1.1), Color(0.5, 0.5, 0.48), Vector3(0.4, 0.28, 0.4))
	for k in 3:
		log_(f + Vector3(0, 0.12, 0), 1.4, 0.1, k * 1.05, Color(0.12, 0.1, 0.09))
	b("cyl", f + Vector3(0, 0.03, 0), Color(0.3, 0.3, 0.3), Vector3(1.6, 0.04, 1.6))
	for k in 3:
		log_(f + Vector3(cos(k * 2.1) * 2.3, 0.2, sin(k * 2.1) * 2.3), 1.6, 0.2, k * 2.1 + PI * 0.5)
	# the lone tent: someone wanted to be on their own to write the letter home
	var lt := Vector3(-42.0, 0, 168.0)
	for s in [-1.0, 1.0]:
		b("box", lt + Vector3(s * 1.05, 1.0, 0), LEAF.darkened(0.05), Vector3(0.08, 2.7, 5.0), 0.0, 0.0, s * 0.68)
		solid(Vector3(0.3, 1.0, 5.0), lt + Vector3(s * 1.9, 0, 0))
	b("cyl", lt + Vector3(0, 2.05, 0), BARK, Vector3(0.1, 5.4, 0.1), PI * 0.5, 0.0, PI * 0.5)
	b("box", lt + Vector3(0, 0.1, 0.6), MOSS, Vector3(0.9, 0.2, 1.8))
	gourd(lt + Vector3(0.7, 0, -1.5), 0.5)


# 8 ---------- the fern hide: the forest team's start ----------

func _fern_hide() -> void:
	var h := Land.FOREST_HIDE
	for p in [h + Vector3(-4, 0, -4), h + Vector3(3, 0, -5), h + Vector3(-5, 0, 3), h + Vector3(4.5, 0, 3.5), h + Vector3(0, 0, 6), h + Vector3(-1.5, 0, -6.5)]:
		ch._prop(F, "nature/Fern_1.gltf", p, p.x, 1.8)
	# the fallen log they crouch behind
	log_(h + Vector3(6.0, 0.4, 0.5), 6.0, 0.4, PI * 0.5 + 0.2, BARK)
	solid(Vector3(0.9, 0.8, 6.0), h + Vector3(6.0, 0, 0.5), 0.2)
	b("ball", h + Vector3(6.0, 0.72, -1.0), MOSS, Vector3(0.7, 0.2, 1.8), 0.2)


# 9 ---------- the mud bank ----------

func _mud_bank() -> void:
	var mb := Land.MUD_BANK
	for p in [mb + Vector3(-2.5, 0.02, -3.2), mb + Vector3(2.0, 0.02, -4.4), mb + Vector3(0.6, 0.02, -2.2)]:
		b("cyl", p, Color(0.2, 0.17, 0.12), Vector3(1.6, 0.03, 1.1))
	# roots sticking out of the slope, and a slither mark down it
	for k in 4:
		var x := -4.2 + k * 2.8
		b("cyl", mb + Vector3(x, 0.4, 4.6), BARK_DK, Vector3(0.18, 1.6, 0.18), 0.0, 0.0, 1.0 * (1 - 2 * (k % 2)))
	b("box", mb + Vector3(0, 0.25, 1.6), Color(0.28, 0.2, 0.13), Vector3(1.1, 0.02, 6.0), 0.0, 0.0, 0.0)


# ---------- cover along the sneaking routes: log piles, leaf heaps, gourd stacks ----------

func _cover() -> void:
	# [centre, width (x), depth (z), kind]
	var spots := [
		[Vector3(-78, 0, 118), 3.0, 2.0, "logs"], [Vector3(-68, 0, 124), 3.0, 2.0, "leaves"],
		[Vector3(-50, 0, 136), 2.5, 2.0, "gourds"], [Vector3(-38, 0, 143.2), 3.0, 1.5, "logs"],
		[Vector3(-24, 0, 162), 3.0, 2.0, "leaves"], [Vector3(8, 0, 160), 2.5, 2.0, "gourds"],
		[Vector3(16, 0, 172), 3.0, 1.5, "logs"], [Vector3(38, 0, 172), 2.5, 2.0, "leaves"],
		[Vector3(41, 0, 161), 2.0, 2.0, "gourds"],
	]
	for s in spots:
		var p: Vector3 = s[0]
		var w: float = s[1]
		var d: float = s[2]
		match s[3]:
			"logs":
				for j in 3:
					for k in 3 - j:
						log_(p + Vector3(0, 0.24 + j * 0.42, (k - (2 - j) * 0.5) * 0.46), w, 0.23, 0.0, BARK.darkened(0.04 * (j + k)))
				solid(Vector3(w, 1.3, d), p)
			"leaves":
				b("ball", p + Vector3(0, 0.55, 0), LEAF_DK.lightened(0.04), Vector3(w, 1.3, d))
				b("ball", p + Vector3(w * 0.25, 0.9, -0.1), LEAF.darkened(0.08), Vector3(w * 0.6, 0.8, d * 0.7))
				b("ball", p + Vector3(-w * 0.3, 0.3, d * 0.3), Color(0.5, 0.38, 0.2), Vector3(w * 0.5, 0.5, d * 0.5))
				solid(Vector3(w * 0.9, 1.3, d * 0.9), p)
			"gourds":
				for k in 6:
					gourd(p + Vector3((k % 3 - 1) * 0.65, 0, (k / 3 - 0.5) * 0.7), 0.95)
				for k in 2:
					gourd(p + Vector3((k - 0.5) * 0.65, 0.65, 0), 0.9)
				solid(Vector3(w, 1.3, d), p)
