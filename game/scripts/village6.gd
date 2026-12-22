extends RefCounted
## Chapter 6: Glenwood Village dressed by hand (design/ch6-village-plan.md, approved).
## Eleven spaces, each with one job this stormy morning: getting everyone out. Every prop is
## placed on purpose (5–10 a room), nothing scattered. Props and small shapes are drawn through
## PalaceLife's batches (a handful of draw calls for the whole village); the big pieces get
## invisible colliders so you can't walk through a table or a forge.

const Land := preload("res://scripts/land6.gd")
const LifeScript := preload("res://scripts/palace_life.gd")
const F := "glenwood"

const WOOD := Color(0.62, 0.44, 0.28)
const WOOD_DK := Color(0.42, 0.29, 0.18)
const STONE := Color(0.62, 0.6, 0.56)
const STRAW := Color(0.86, 0.74, 0.42)
const SOIL := Color(0.3, 0.22, 0.15)
const LEAF := Color(0.34, 0.52, 0.24)
const FIRE := Color(1.0, 0.5, 0.15)
const BREAD := Color(0.82, 0.58, 0.3)
const CLOTH := [Color(0.72, 0.22, 0.24), Color(0.25, 0.4, 0.72), Color(0.9, 0.78, 0.35), Color(0.36, 0.6, 0.4), Color(0.64, 0.42, 0.72)]

var ch  # chapter6.gd
var L  # PalaceLife: the batches
var land  # land6.gd


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	L = LifeScript.new(ch)
	L.rng.seed = 6606


## A point inside one of the walk-in rooms (land6 ENTER), in the room's own frame: x across,
## z from the back wall (-) to the door (+).
func at(room: String, lx: float, lz: float, y := 0.0) -> Vector3:
	var e: Array = Land.ENTER[room]
	return (e[0] as Vector3) + Basis(Vector3.UP, e[1]) * Vector3(lx, y, lz)


func yaw_of(room: String, local_yaw := 0.0) -> float:
	return (Land.ENTER[room][1] as float) + local_yaw


func m(name: String, p: Vector3, yaw := 0.0, scl = 1.0, col := Color.WHITE, roll := 0.0) -> void:
	L.model(F, name, p, yaw, scl, col, roll)


func b(kind: String, p: Vector3, col: Color, scl: Vector3, yaw := 0.0, glow := 0.0, roll := 0.0) -> void:
	L.bit(F, kind, p, col, scl, yaw, glow, Color.BLACK, roll)


func solid(size: Vector3, center: Vector3, yaw := 0.0) -> void:
	land.block(size, center + Vector3(0, size.y * 0.5, 0), yaw)


func build() -> void:
	_gate_square()
	_high_street()
	_green()
	_family()
	_weaver()
	_bakery()
	_smithy()
	_chapel()
	_orchard()
	_barricade()
	_plots()
	L._flush()


# 1 ---------- the gate square: where everyone ends up safe ----------

func _gate_square() -> void:
	ch._box(F, Vector3(28, 0.05, 15), Vector3(0, 0.035, -141.5), land.m("cobble"), false)
	# two carts loaded with what people could carry
	for c in [[Vector3(-8.5, 0, -144.7), 0.1], [Vector3(8.4, 0, -145.6), -0.15]]:
		var p: Vector3 = c[0]
		m("Stall_Cart_Empty", p + Basis(Vector3.UP, c[1]) * Vector3(0.6, 0, 0), c[1], 1.0, WOOD)
		m("Chest_Wood", p + Vector3(-0.3, 0.75, 0), c[1], 0.7, WOOD_DK)
		m("Bag", p + Vector3(0.6, 0.75, 0.1), c[1] + 0.6, 0.9)
		m("Crate_Wooden", p + Vector3(1.2, 0.75, -0.1), c[1], 0.6, WOOD)
		solid(Vector3(3.2, 1.6, 1.2), p, c[1])
	# the home-guard sergeant's table and his list of names
	m("Table_Large", Vector3(-3.0, 0, -138.4), 0.0, 1.0, WOOD)
	m("Scroll_1", Vector3(-3.4, 0.82, -138.4), 0.3, 1.2)
	m("Mug", Vector3(-2.2, 0.82, -138.6))
	m("Stool", Vector3(-3.0, 0, -137.2), 0.0, 1.0, WOOD)
	solid(Vector3(2.9, 0.85, 1.1), Vector3(-3.0, 0, -138.4))
	L.folk(F, "soldier", Vector3(-3.0, 0, -136.9), 0.0, L.WORK, L.WRITE)
	# what people brought along the wall
	for p in [Vector3(-12.2, 0, -147.8), Vector3(-11.4, 0, -147.9), Vector3(12.0, 0, -147.6)]:
		m("Bag", p, randf() * TAU, 1.0)
	m("Crate_Wooden", Vector3(12.9, 0, -146.6), 0.2, 0.9, WOOD)
	m("Barrel", Vector3(-13.0, 0, -146.6), 0.0, 1.0, WOOD)


# 2 ---------- the high street and the abandoned market ----------

func _high_street() -> void:
	# market stalls left in a hurry: one still has its apples, one tipped them into the road
	for s in [[Vector3(-7.0, 0, -80.5), PI * 0.5], [Vector3(-7.0, 0, -74.5), PI * 0.5], [Vector3(7.0, 0, -72.5), -PI * 0.5]]:
		m("Stall_Empty", s[0], s[1], 1.0, WOOD)
		solid(Vector3(1.9, 2.0, 1.0), s[0], s[1])
	m("FarmCrate_Apple", Vector3(-6.8, 0.9, -80.5), PI * 0.5)
	m("FarmCrate_Carrot", Vector3(-6.8, 0.9, -74.5), PI * 0.5)
	m("Barrel_Apples", Vector3(-8.4, 0, -79.2), 0.0, 1.0, WOOD)
	m("FarmCrate_Apple", Vector3(-4.6, 0.02, -78.6), 0.4, 1.0, Color.WHITE, 0.4)
	for k in 9:
		b("ball", Vector3(-4.0 + randf_range(-1.4, 1.6), 0.09, -78.0 + randf_range(-1.2, 1.5)), Color(0.8, 0.14, 0.12), Vector3.ONE * 0.16)
	# a cart tipped over by the road, its crates spilt
	m("Stall_Cart_Empty", Vector3(7.4, 0.55, -64.8), 0.3, 1.0, WOOD_DK, 1.25)
	m("Crate_Wooden", Vector3(5.2, 0, -63.4), 0.7, 0.8, WOOD)
	m("Crate_Wooden", Vector3(5.9, 0, -66.4), -0.3, 0.7, WOOD, 0.4)
	solid(Vector3(3.2, 1.4, 1.6), Vector3(7.0, 0, -64.8), 0.3)
	# bunting strung across the street on poles (the herald did say it was encouraged)
	for z in [-100.0, -78.0, -54.0]:
		for x in [-5.0, 5.0]:
			b("cyl", Vector3(x, 2.25, z), WOOD_DK, Vector3(0.18, 4.5, 0.18))
		for k in 13:
			var u := (k + 0.5) / 13.0
			var sag := sin(u * PI) * 0.55
			b("cone", Vector3(-5.0 + u * 10.0, 4.1 - sag, z), CLOTH[k % CLOTH.size()], Vector3(0.34, 0.42, 0.05), 0.0, 0.0, PI)
	# lamp posts (unlit in the day; a little glow in the storm)
	for p in [Vector3(-4.0, 0, -128), Vector3(4.0, 0, -112), Vector3(-4.0, 0, -66), Vector3(4.0, 0, -52)]:
		b("cyl", p + Vector3(0, 1.6, 0), Color(0.18, 0.17, 0.16), Vector3(0.14, 3.2, 0.14))
		b("ball", p + Vector3(0, 3.3, 0), Color(1.0, 0.8, 0.45), Vector3.ONE * 0.32, 0.0, 0.5)


# 3 ---------- the green: the well, the bucket chain, first aid ----------

func _green() -> void:
	var g := Land.GREEN
	# the well: stone ring (land6), roof posts and crossbar (land6), plus rope, bucket and roof
	b("cyl", g + Vector3(0, 1.6, 0), Color(0.75, 0.65, 0.45), Vector3(0.05, 0.9, 0.05))
	m("Bucket_Wooden_1", g + Vector3(0, 1.05, 0), 0.0, 1.2)
	b("box", g + Vector3(0, 2.45, 0), Color(0.5, 0.34, 0.2), Vector3(2.6, 0.12, 1.5), 0.0, 0.0, 0.0)
	# the bucket pile for the chain
	for k in 5:
		m("Bucket_Wooden_1", g + Vector3(1.6 + (k % 3) * 0.45, (k / 3) * 0.28, 1.0 + (k % 2) * 0.3), k * 0.7)
	# straw beds for the wounded home guard
	for p in ([] if ch.peace else ch.WOUNDED):
		b("box", (p as Vector3) + Vector3(0, 0.12, 0), STRAW, Vector3(2.2, 0.24, 1.2))
		b("box", (p as Vector3) + Vector3(-0.75, 0.3, 0), Color(0.92, 0.9, 0.84), Vector3(0.5, 0.14, 0.8))  # a pillow
	m("Bag", Vector3(-21.5, 0, -101.6), 0.4)  # bandages
	m("Bucket_Metal", Vector3(-15.6, 0, -100.3))
	# the notice board on the west side of the green
	var nb := Vector3(-29.0, 0, -102.6)
	for x in [-0.9, 0.9]:
		b("cyl", nb + Vector3(x, 1.0, 0), WOOD_DK, Vector3(0.12, 2.0, 0.12))
	b("box", nb + Vector3(0, 1.45, 0), WOOD, Vector3(2.0, 1.0, 0.08))
	for k in 4:
		b("box", nb + Vector3(-0.6 + k * 0.4, 1.45 + (k % 2) * 0.18, 0.06), Color(0.95, 0.92, 0.82), Vector3(0.3, 0.38, 0.01))
	m("Bench", Vector3(-24.5, 0, -103.4), 0.0, 0.9, WOOD)
	solid(Vector3(2.6, 0.5, 0.5), Vector3(-24.5, 0, -103.4))


# 4 ---------- the family cottage: a home left in a hurry ----------

func _family() -> void:
	var r := "family"
	# the hearth on the left wall, still glowing
	var h := at(r, -3.55, -0.4)
	b("box", h + Vector3(0, 0.5, 0), STONE, Vector3(0.7, 1.0, 1.8), yaw_of(r))
	b("box", h + Vector3(-0.15, 2.0, 0), STONE.darkened(0.1), Vector3(0.45, 2.0, 1.3), yaw_of(r))
	b("box", h + Vector3(0.36, 0.42, 0), Color(0.08, 0.06, 0.05), Vector3(0.02, 0.6, 1.0), yaw_of(r))  # the fireplace mouth
	b("ball", h + Vector3(0.5, 0.22, 0), FIRE, Vector3(0.3, 0.24, 0.7), yaw_of(r), 3.0)
	for k in 3:
		b("cyl", h + Vector3(0.55, 0.1, -0.25 + k * 0.25), WOOD_DK, Vector3(0.1, 0.55, 0.1), 0.0, 0.0, PI * 0.5)  # logs
	m("Pot_1", h + Vector3(0, 1.0, 0.4))
	solid(Vector3(0.8, 1.0, 1.8), h, yaw_of(r))
	# the table where the diary was left open
	m("Table_Large", at(r, -1.2, -1.5), yaw_of(r), 1.0, WOOD)
	solid(Vector3(2.85, 0.82, 1.1), at(r, -1.2, -1.5), yaw_of(r))
	m("Chair_1", at(r, -2.0, -0.55), yaw_of(r, PI), 0.95, WOOD)
	m("Chair_1", at(r, -0.4, -0.55), yaw_of(r, PI + 0.3), 0.95, WOOD)
	m("Stool", at(r, 0.7, -1.5), 0.0, 1.0, WOOD)
	m("Table_Plate", at(r, -2.2, -1.5, 0.82))
	m("Mug", at(r, -0.3, -1.7, 0.82))
	# beds on the right wall, a cradle at the foot
	m("Bed_Twin1", at(r, 2.9, -1.6), yaw_of(r), 1.0, Color(0.85, 0.75, 0.7))
	solid(Vector3(1.9, 0.8, 2.4), at(r, 2.9, -1.6), yaw_of(r))
	b("box", at(r, 2.9, 0.7, 0.25), WOOD, Vector3(0.9, 0.5, 0.55), yaw_of(r))
	b("box", at(r, 2.9, 0.7, 0.45), Color(0.9, 0.85, 0.95), Vector3(0.7, 0.1, 0.4), yaw_of(r))
	m("Shelf_Arch", at(r, 0.7, -2.82, 1.0), yaw_of(r), 1.0, WOOD)
	m("Vase_2", at(r, 0.3, -2.7, 1.38), 0.0, 0.4)
	b("box", at(r, -1.0, 1.2, 0.01), Color(0.6, 0.22, 0.2), Vector3(2.2, 0.02, 1.4), yaw_of(r))  # the rug
	L.folk(F, "cat", at(r, 2.6, 3.5), PI, L.SIT, 5.0)  # on the doorstep


# 5 ---------- the weaver's workshop ----------

func _weaver() -> void:
	var r := "weaver"
	# the loom: two side frames, beams, the half-made cloth
	var lo := at(r, -2.0, -1.5)
	for x in [-1.4, 1.4]:
		b("box", lo + Vector3(x, 0.9, 0), WOOD_DK, Vector3(0.12, 1.8, 1.3))
	b("box", lo + Vector3(0, 1.8, -0.5), WOOD_DK, Vector3(2.9, 0.12, 0.12))
	b("box", lo + Vector3(0, 0.85, 0.55), WOOD_DK, Vector3(2.9, 0.12, 0.12))
	b("box", lo + Vector3(0, 1.3, 0.05), CLOTH[1], Vector3(2.6, 0.95, 0.03), 0.0, 0.0, 0.0)
	b("cyl", lo + Vector3(0, 0.75, 0.55), CLOTH[1].darkened(0.2), Vector3(0.22, 2.6, 0.22), 0.0, 0.0, PI * 0.5)
	m("Stool", lo + Vector3(0, 0, 1.2), 0.0, 1.0, WOOD)
	solid(Vector3(3.0, 1.9, 1.4), lo)
	# the spinning wheel by the door
	var sw := at(r, 2.5, 1.0)
	b("ring", sw + Vector3(0, 0.85, 0), WOOD, Vector3(0.75, 0.75, 0.75), PI * 0.5, 0.0, PI * 0.5)
	b("box", sw + Vector3(0, 0.3, 0), WOOD_DK, Vector3(0.9, 0.12, 0.3))
	for x in [-0.35, 0.35]:
		b("box", sw + Vector3(x, 0.15, 0), WOOD_DK, Vector3(0.08, 0.3, 0.08))
	# cloth bolts on the cabinet, yarn baskets
	m("Cabinet", at(r, 2.4, -2.65), yaw_of(r), 1.0, WOOD)
	solid(Vector3(1.4, 1.0, 0.4), at(r, 2.4, -2.65), yaw_of(r))
	for k in 3:
		b("cyl", at(r, 1.95 + k * 0.45, -2.65, 1.12), CLOTH[k + 2], Vector3(0.3, 1.0, 0.3), 0.0, 0.0, PI * 0.5)
	for k in 3:
		var bp := at(r, 0.2 + k * 0.7, -1.9)
		b("cyl", bp + Vector3(0, 0.15, 0), Color(0.6, 0.45, 0.25), Vector3(0.55, 0.3, 0.55))
		for j in 3:
			b("ball", bp + Vector3(-0.12 + j * 0.12, 0.35, (j % 2) * 0.1 - 0.05), CLOTH[(k + j) % CLOTH.size()], Vector3.ONE * 0.18)


# 6 ---------- the bakery: the oven still warm ----------

func _bakery() -> void:
	var r := "baker"
	var ov := at(r, 2.3, -2.1)
	b("box", ov + Vector3(0, 0.7, 0), Color(0.62, 0.36, 0.26), Vector3(2.0, 1.4, 1.4), yaw_of(r))
	b("ball", ov + Vector3(0, 1.4, 0), Color(0.6, 0.35, 0.25), Vector3(1.8, 1.2, 1.3), yaw_of(r))
	b("box", at(r, 2.3, -1.38, 0.75), FIRE, Vector3(0.7, 0.45, 0.04), yaw_of(r), 3.0)
	solid(Vector3(2.0, 1.9, 1.4), ov, yaw_of(r))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 1.6
	l.omni_range = 6.0
	ch.floors[F].add_child(l)
	l.global_position = at(r, 2.3, -0.9, 0.9)
	# the counter by the door, loaves on it
	var co := Vector3(17.8, 0, -85.05)
	m("Workbench", co, 0.0, 1.0, WOOD)
	solid(Vector3(2.0, 0.9, 1.0), co)
	for k in 5:
		b("ball", co + Vector3(-0.8 + k * 0.4, 0.97, randf_range(-0.2, 0.2)), BREAD, Vector3(0.32, 0.2, 0.22), randf() * PI)
	# bread racks on the back wall
	for y in [1.1, 1.7]:
		m("Shelf_Simple", at(r, -1.5, -2.85, y), yaw_of(r), 1.0, WOOD)
		for k in 4:
			b("ball", at(r, -2.0 + k * 0.32, -2.7, y + 0.12), BREAD.darkened(0.08 * k), Vector3(0.26, 0.16, 0.2))
	# flour sacks and barrels
	for k in 3:
		m("Bag", at(r, -3.4, 2.4 - k * 0.5), k * 1.1, 1.0, Color(0.95, 0.93, 0.88))
	m("Barrel", at(r, -3.3, -2.4), 0.0, 1.0, WOOD)


# 7 ---------- the smithy: the forge ----------

func _smithy() -> void:
	var r := "smithy"
	var fo := at(r, 3.0, -2.0)
	b("box", fo + Vector3(0, 0.5, 0), STONE.darkened(0.15), Vector3(2.0, 1.0, 2.0))
	b("box", fo + Vector3(0, 1.02, 0), FIRE, Vector3(1.4, 0.06, 1.4), 0.0, 3.0)
	b("box", fo + Vector3(0, 1.85, 0), STONE.darkened(0.25), Vector3(1.9, 0.45, 1.9))  # the hood
	b("box", fo + Vector3(0, 2.65, 0), STONE.darkened(0.25), Vector3(0.9, 1.2, 0.9))  # its chimney, up through the roof
	for x in [-0.85, 0.85]:
		b("box", fo + Vector3(x, 1.3, -0.85), STONE.darkened(0.2), Vector3(0.2, 0.7, 0.2))  # the hood's back legs
	solid(Vector3(2.0, 1.0, 2.0), fo)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 1.8
	l.omni_range = 6.5
	ch.floors[F].add_child(l)
	l.global_position = fo + Vector3(0, 1.4, 0)
	m("Anvil_Log", at(r, -0.6, -0.9), yaw_of(r, 0.3), 1.0)
	solid(Vector3(0.9, 1.0, 0.8), at(r, -0.6, -0.9))
	m("Barrel", at(r, 1.4, -2.6), 0.0, 1.0, WOOD)  # the quench barrel
	b("cyl", at(r, 1.4, -2.6, 0.86), Color(0.25, 0.35, 0.42), Vector3(0.6, 0.02, 0.6))
	m("Bucket_Wooden_1", at(r, 0.6, -2.7))
	m("WeaponStand", at(r, -3.2, -2.5), yaw_of(r), 1.0, WOOD_DK)
	solid(Vector3(1.4, 1.1, 1.0), at(r, -3.2, -2.5), yaw_of(r))
	m("Peg_Rack", Vector3(-25.68, 1.5, -80.5), -PI * 0.5, 1.0, WOOD)
	m("Workbench", Vector3(-26.2, 0, -81.4), PI * 0.5, 1.0, WOOD)
	solid(Vector3(1.0, 0.9, 2.0), Vector3(-26.2, 0, -81.4))
	m("Whetstone", at(r, 1.8, 2.4), yaw_of(r, 0.5), 0.9)


# 8 ---------- the chapel and its churchyard ----------

func _chapel() -> void:
	# pews either side of the aisle, facing the altar (east)
	for i in 4:
		var x := 25.0 + i * 3.0
		for z in [-114.6, -109.4]:
			m("Bench", Vector3(x, 0, z), PI * 0.5, 1.0, WOOD)
			solid(Vector3(0.55, 0.5, 2.8), Vector3(x, 0, z))
	# the altar, candles, a banner
	b("box", Vector3(36.6, 0.5, -112), Color(0.85, 0.82, 0.76), Vector3(1.2, 1.0, 2.4))
	b("box", Vector3(36.6, 1.01, -112), Color(0.7, 0.2, 0.25), Vector3(1.25, 0.02, 1.0))
	solid(Vector3(1.2, 1.0, 2.4), Vector3(36.6, 0, -112))
	m("CandleStick_Triple", Vector3(36.6, 1.02, -112), PI * 0.5)
	for z in [-114.4, -109.6]:
		m("CandleStick_Stand", Vector3(36.9, 0, z))
		b("ball", Vector3(36.9, 1.35, z), Color(1.0, 0.8, 0.45), Vector3(0.12, 0.18, 0.12), 0.0, 3.0)
	m("Banner_1", Vector3(37.8, 3.9, -112), -PI * 0.5, 1.0, Color(0.55, 0.6, 0.95))
	# the bell in its tower
	b("cone", Vector3(20.8, 6.6, -112), Color(0.85, 0.66, 0.28), Vector3(1.0, 0.9, 1.0))
	# the churchyard: gravestones and yews
	for p in [Vector3(24, 0, -121), Vector3(27, 0, -121.2), Vector3(30, 0, -120.8), Vector3(33, 0, -121), Vector3(36, 0, -121.1)]:
		b("box", p + Vector3(0, 0.4, 0), Color(0.6, 0.6, 0.58), Vector3(0.6, 0.8, 0.15), randf_range(-0.08, 0.08), 0.0, randf_range(-0.06, 0.06))
	for p in [Vector3(39.5, 0, -120), Vector3(40, 0, -104.5), Vector3(20.6, 0, -120.5)]:
		ch._prop(F, "nature/Pine_3.gltf", p, randf() * TAU, 0.7)
		land.block(Vector3(0.8, 3.0, 0.8), p + Vector3(0, 1.5, 0))


# 9 ---------- the orchard and the beehives ----------

func _orchard() -> void:
	for i in 3:
		for j in 3:
			var p := Vector3(-66.0 + i * 7.0, 0, -110.0 + j * 7.0)
			ch._prop(F, "nature/CommonTree_%d.gltf" % (1 + (i + j) % 3), p, (i * 3 + j) * 1.3, 0.55)
			land.block(Vector3(0.7, 3.0, 0.7), p + Vector3(0, 1.5, 0))
			for k in 3:  # windfalls under each tree
				b("ball", p + Vector3(randf_range(-1.5, 1.5), 0.08, randf_range(-1.5, 1.5)), Color(0.78, 0.18, 0.14), Vector3.ONE * 0.15)
	# the beehives at the orchard edge
	for p in [Vector3(-48.0, 0, -108.0), Vector3(-48.0, 0, -105.4)]:
		b("box", p + Vector3(0, 0.25, 0), WOOD_DK, Vector3(0.7, 0.5, 0.7))
		for k in 3:
			b("box", p + Vector3(0, 0.6 + k * 0.28, 0), Color(0.93, 0.78, 0.32).darkened(k * 0.05), Vector3(0.62, 0.26, 0.62))
		b("cone", p + Vector3(0, 1.55, 0), Color(0.5, 0.38, 0.22), Vector3(0.95, 0.35, 0.95), PI * 0.25)
		solid(Vector3(0.7, 1.7, 0.7), p)
	# a low rail fence, open on the lane side
	for seg in [[Vector3(-70, 0, -114), Vector3(-46, 0, -114)], [Vector3(-70, 0, -114), Vector3(-70, 0, -92.5)], [Vector3(-46, 0, -114), Vector3(-46, 0, -100)]]:
		var a: Vector3 = seg[0]
		var c: Vector3 = seg[1]
		var n := int(a.distance_to(c) / 2.4)
		for k in n + 1:
			b("box", a.lerp(c, float(k) / n) + Vector3(0, 0.45, 0), WOOD_DK, Vector3(0.12, 0.9, 0.12))
		var mid := (a + c) * 0.5
		var ry := atan2(c.x - a.x, c.z - a.z)
		b("box", mid + Vector3(0, 0.7, 0), WOOD, Vector3(0.06, 0.08, a.distance_to(c)), ry)
		b("box", mid + Vector3(0, 0.35, 0), WOOD, Vector3(0.06, 0.08, a.distance_to(c)), ry)
	for k in 3:
		m("FarmCrate_Apple", Vector3(-60.0 + k * 0.85, 0, -93.6), 0.1 * k)
	for k in 4:
		L.folk(F, "hen", Vector3(-60.0 + k * 2.5, 0, -103.0 + (k % 2) * 3.0), k * 1.6, L.WANDER, 2.5)


# 10 ---------- the east barricade toward the ford ----------

func _barricade() -> void:
	m("Stall_Cart_Empty", Vector3(33.6, 0, -68.5), 0.0, 1.0, WOOD_DK)
	solid(Vector3(3.1, 1.5, 1.1), Vector3(33.0, 0, -68.5))
	for p in [Vector3(40.8, 0, -68.6), Vector3(41.8, 0, -68.4), Vector3(41.3, 0.92, -68.5)]:
		m("Crate_Wooden", p, randf_range(-0.2, 0.2), 1.0, WOOD)
	solid(Vector3(2.0, 1.8, 1.0), Vector3(41.3, 0, -68.5))
	for p in [Vector3(53.0, 0, -68.6), Vector3(53.8, 0, -68.3)]:
		m("Barrel", p, 0.0, 1.0, WOOD)
	m("Chest_Wood", Vector3(55.6, 0, -68.5), 0.0, 1.0, WOOD_DK)
	# sacks of earth packed along the gaps' edges, a bench tipped on its side
	for x in [35.2, 35.8, 39.3, 46.0, 46.6, 51.2, 51.8]:
		m("Bag", Vector3(x, 0, -68.3 + randf_range(-0.2, 0.2)), randf() * TAU, 1.0, Color(0.7, 0.62, 0.48))
	m("Bench", Vector3(48.7, 0.27, -68.6), 0.0, 1.0, WOOD, PI * 0.5)
	solid(Vector3(2.8, 0.6, 0.6), Vector3(48.7, 0, -68.6))
	m("Barrel", Vector3(30.6, 0, -68.0), 0.0, 1.0, WOOD)
	solid(Vector3(3.6, 1.0, 1.0), Vector3(54.4, 0, -68.5))
	# two of the home guard keep watch (the healed ones join them)
	L.folk(F, "soldier", Vector3(44.0, 0, -71.0), PI, L.STILL)
	L.folk(F, "soldier", Vector3(49.0, 0, -71.5), PI + 0.3, L.STILL)


# 11 ---------- the vegetable plots behind the cottages ----------

func _plots() -> void:
	for z in [-67.0, -62.0, -57.0]:
		b("box", Vector3(-33.5, 0.12, z), SOIL, Vector3(21.0, 0.24, 1.2))
		for k in 16:
			b("ball", Vector3(-43.0 + k * 1.27, 0.32, z + randf_range(-0.2, 0.2)), LEAF.lightened(randf() * 0.15), Vector3(0.5, 0.35, 0.5))
	# the scarecrow, in a leaf hat (he'd fit right in with Wilden)
	var sc := Vector3(-30.0, 0, -59.5)
	b("cyl", sc + Vector3(0, 1.0, 0), WOOD_DK, Vector3(0.1, 2.0, 0.1))
	b("box", sc + Vector3(0, 1.5, 0), WOOD_DK, Vector3(1.4, 0.08, 0.08))
	b("box", sc + Vector3(0, 1.25, 0), Color(0.55, 0.3, 0.25), Vector3(0.55, 0.65, 0.3))
	b("ball", sc + Vector3(0, 1.85, 0), STRAW, Vector3.ONE * 0.4)
	b("cone", sc + Vector3(0, 2.2, 0), Color(0.4, 0.3, 0.2), Vector3(0.6, 0.4, 0.6))
	# washing lines, the washing still out
	for z in [-72.5]:
		for x in [-44.0, -26.0]:
			b("cyl", Vector3(x, 1.0, z), WOOD_DK, Vector3(0.1, 2.0, 0.1))
		b("box", Vector3(-35.0, 1.9, z), Color(0.85, 0.85, 0.8), Vector3(18.0, 0.02, 0.02))
		for k in 10:
			b("box", Vector3(-42.5 + k * 1.6, 1.55, z), CLOTH[k % CLOTH.size()].lightened(0.25), Vector3(0.7, 0.7, 0.03), 0.0, 0.0, randf_range(-0.12, 0.12))
