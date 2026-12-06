extends RefCounted
## Chapter 5's hand-designed rooms (design/ch5-architecture-plan.md, design/plans/*.svg):
##   hall(): the Hourglass Hall: colonnades, a red processional axis, a dance floor round the
##     hourglass, tables for eight in four mirrored blocks, the bar and buffet on the kitchen
##     side, the orchestra and a lounge on the other;
##   east(): the staff wing: the old 140 x 100 m box split into 12 rooms off a staff corridor,
##     with a modern kitchen of a sensible size.
## Everything is placed by hand from the plans (no dice), and the folk sit in real chairs, work
## at real counters, or walk drawn routes through the doors. Coordinates are world metres.

const F := "hall"
const WALL_H := 7.0  # the staff wing's inner walls (open above: the roof is a skylight)
const DOOR_H := 3.4

const STROLL := 2
const WALTZ := 1
const HOP := 3
const STILL := 5
const WORK := 7
const SIT := 8
const CHAT := 0

const SCRUB := 0
const CHOP := 1
const REACH := 2
const STIR := 3
const BEND := 4
const SWEEP := 5
const WRITE := 6
const ADMIRE := 7
const IDLE := 11
const DRINK := 14

const GOLD := Color(1.0, 0.8, 0.32)
const STEEL := Color(0.72, 0.75, 0.78)
const STEEL_DK := Color(0.42, 0.45, 0.48)
const WOOD := Color(0.55, 0.38, 0.24)
const WOOD_DK := Color(0.32, 0.2, 0.12)
const WHITE := Color(0.96, 0.95, 0.92)
const RED := Color(0.6, 0.1, 0.14)
const WARM := Color(1.0, 0.78, 0.45)
const COOL := Color(0.85, 0.93, 1.0)

var ch  # chapter5.gd
var L  # PalaceLife
var rng := RandomNumberGenerator.new()


func _init(chapter) -> void:
	ch = chapter
	L = chapter.life
	rng.seed = 5150


# ---------- small helpers ----------

## A box standing on the floor: centre (x, z), size (w, h, d), sitting on y0.
func box(x: float, z: float, size: Vector3, col: Color, yaw := 0.0, y0 := 0.0, glow := 0.0) -> void:
	L.bit(F, "box", Vector3(x, y0 + size.y * 0.5, z), col, size, yaw, glow, col if glow > 0.0 else Color.BLACK)


## A box between two corners on the floor plan, h tall from y0.
func slab(x0: float, z0: float, x1: float, z1: float, h: float, col: Color, y0 := 0.0, glow := 0.0) -> void:
	box((x0 + x1) * 0.5, (z0 + z1) * 0.5, Vector3(absf(x1 - x0), h, absf(z1 - z0)), col, 0.0, y0, glow)


func model(name: String, x: float, z: float, yaw := 0.0, scl = 1.0, col := Color.WHITE, y := 0.0) -> void:
	L.model(F, name, Vector3(x, y, z), yaw, scl, col)


## Kenney furniture (heist5's helper: centred whatever its pivot; front faces +Z before yaw).
func k(name: String, x: float, z: float, yaw := 0.0, s := 2.0, y := 0.0) -> void:
	ch.heist._k(F, name, Vector3(x, y, z), yaw, s)


func lamp(x: float, y: float, z: float, col := WARM) -> void:
	L.bit(F, "ball", Vector3(x, y, z), col, Vector3.ONE * 0.4, 0.0, 3.0, col)


## A real light (only a few per room: a phone draws every one).
func light(x: float, y: float, z: float, col: Color, energy: float, rng_m: float) -> void:
	var l: OmniLight3D = ch._light(F, Vector3(x, y, z) - ch.ORIGIN[F], col, energy, rng_m)
	l.shadow_enabled = false


func floor_area(x0: float, z0: float, x1: float, z1: float, mat: Material) -> void:
	ch._bx(F, Vector3(x1 - x0, 0.06, z1 - z0), Vector3((x0 + x1) * 0.5, 0.06, (z0 + z1) * 0.5), mat, false)


## The way a folk faces: yaw 0 looks north (-z). Models face +z at yaw 0.
func face(dx: float, dz: float) -> float:
	return atan2(-dx, -dz)


func mface(dx: float, dz: float) -> float:
	return atan2(dx, dz)


func folk(look: String, x: float, z: float, yaw: float, mode: int, size := 0.0, y := 0.0, spd := -1.0) -> void:
	L.folk(F, look, Vector3(x, y, z), yaw, mode, size, spd if spd > 0.0 else rng.randf_range(0.8, 1.2))


## A walker on a drawn route: out along the points and back the same way, pausing at each end.
## Each stop: [x, z, pause, job, carry]
func route(look: String, stops: Array, spd := 1.1, carry := false, form := 0) -> void:
	var pts: Array = []
	for s in stops:
		pts.append([Vector2(s[0], s[1]), s[2], s[3], s[4] if s.size() > 4 else false, NAN])
	for i in range(stops.size() - 2, 0, -1):
		var s: Array = stops[i]
		pts.append([Vector2(s[0], s[1]), 0.0, IDLE, false, NAN])
	var row: int = L.add_path(pts, spd)
	if row >= 0:
		L.on_path(F, look, row, 0.0, rng.randf(), -1, -1.0, carry, form)


## A wall on the plan with door gaps [[from, to], ...]: plaster both sides, a lintel over each
## door, a dark skirting and a door frame.
func wall(along_x: bool, fixed: float, a: float, b: float, gaps: Array, mat: Material, t := 0.5, h := WALL_H) -> void:
	var cur := a
	for g in gaps:
		ch._wall_seg(F, along_x, fixed, cur, g[0], 0.0, h, mat, t)
		ch._wall_seg(F, along_x, fixed, g[0], g[1], DOOR_H, h, mat, t)
		# the frame: two posts and a head, a little proud of the wall
		for e in [g[0], g[1]]:
			if along_x:
				box(e, fixed, Vector3(0.18, DOOR_H, t + 0.12), WOOD_DK)
			else:
				box(fixed, e, Vector3(t + 0.12, DOOR_H, 0.18), WOOD_DK)
		cur = g[1]
	ch._wall_seg(F, along_x, fixed, cur, b, 0.0, h, mat, t)
	# skirting both sides (too low to be solid) and a picture rail at 2.6 m
	for s in [-1.0, 1.0]:
		var o: float = s * (t * 0.5 + 0.03)
		var c := a
		for g in gaps + [[b, b]]:
			if g[0] - c > 0.1:
				if along_x:
					L.bit(F, "box", Vector3((c + g[0]) * 0.5, 0.09, fixed + o), Color(0.2, 0.17, 0.15), Vector3(g[0] - c, 0.18, 0.06))
					L.bit(F, "box", Vector3((c + g[0]) * 0.5, 2.6, fixed + o), Color(0.85, 0.83, 0.78), Vector3(g[0] - c, 0.08, 0.05))
				else:
					L.bit(F, "box", Vector3(fixed + o, 0.09, (c + g[0]) * 0.5), Color(0.2, 0.17, 0.15), Vector3(0.06, 0.18, g[0] - c))
					L.bit(F, "box", Vector3(fixed + o, 2.6, (c + g[0]) * 0.5), Color(0.85, 0.83, 0.78), Vector3(0.05, 0.08, g[0] - c))
			c = g[1]


## Cladding on one face of a wall (tiles, panelling): thin, so it never gets a collider.
func clad(along_x: bool, fixed: float, a: float, b: float, y0: float, y1: float, col: Color) -> void:
	if along_x:
		L.bit(F, "box", Vector3((a + b) * 0.5, (y0 + y1) * 0.5, fixed), col, Vector3(b - a, y1 - y0, 0.06))
	else:
		L.bit(F, "box", Vector3(fixed, (y0 + y1) * 0.5, (a + b) * 0.5), col, Vector3(0.06, y1 - y0, b - a))


func sign_text(text: String, x: float, y: float, z: float, yaw: float, col := Color(0.25, 0.22, 0.2)) -> void:
	ch._sign(F, text, Vector3(x, y, z) - ch.ORIGIN[F], yaw, col, 40)


# =====================================================================================
# The Hourglass Hall
# =====================================================================================

const COLZ := [-8.0, 4.0, 16.0, 28.0, 52.0, 64.0, 76.0, 88.0]

func hall() -> void:
	L.tag = "ball"
	var marble := Perf.surface("plaster", Color(0.93, 0.89, 0.81), 0.55)
	# the colonnades: 2.4 m columns every 12 m, a gap at the cross axis, gold bases and capitals
	for x in [-42.0, 42.0]:
		for z in COLZ:
			ch._cy(F, 1.2, 30.0, Vector3(x, 15, z), marble, 14)
			ch._cy(F, 1.7, 0.9, Vector3(x, 0.45, z), ch._mat(GOLD, 0.35, 0.7), 14, false)
			ch._cy(F, 1.6, 1.0, Vector3(x, 8.6, z), ch._mat(GOLD, 0.35, 0.7), 14, false)
			ch._cy(F, 1.7, 1.2, Vector3(x, 29.2, z), ch._mat(GOLD, 0.35, 0.7), 14, false)
	# the balconies over the side aisles, carried by the columns, guests at the rail
	for s in [-1.0, 1.0]:
		ch._bx(F, Vector3(16, 0.6, 116), Vector3(s * 50, 9.3, 40), marble)
		ch._bx(F, Vector3(0.2, 1.1, 116), Vector3(s * 42.4, 10.15, 40), ch._mat(GOLD, 0.35, 0.7), false)
		for z in range(-16, 98, 2):
			L.bit(F, "cyl", Vector3(s * 42.4, 10.05, z), Color(0.95, 0.92, 0.85), Vector3(0.12, 0.9, 0.12))
		for z in COLZ:
			lamp(s * 42.4, 11.0, z)
	# the walls: a marble dado, pilasters lined up with the columns, mirrors between them under
	# the balconies, a cornice at 24 m; drapes above the balconies
	for s in [-1.0, 1.0]:
		var wx: float = s * 58.96
		clad(false, wx, -18, 98, 0.0, 1.2, Color(0.78, 0.72, 0.64))
		for z in COLZ:
			box(s * 58.5, z, Vector3(0.9, 9.0, 1.6), Color(0.95, 0.92, 0.85))
			box(s * 58.45, z, Vector3(1.0, 0.5, 1.8), GOLD, 0.0, 8.5)
			lamp(s * 57.8, 4.2, z)
		for seg in [[-6.0, 2.0], [6.0, 14.0], [18.0, 26.0], [54.0, 62.0], [66.0, 74.0], [78.0, 86.0]]:
			var zc: float = (seg[0] + seg[1]) * 0.5
			L.bit(F, "box", Vector3(s * 58.9, 4.8, zc), GOLD, Vector3(0.08, 6.6, seg[1] - seg[0] + 0.3))
			L.bit(F, "box", Vector3(s * 58.84, 4.8, zc), Color(0.7, 0.8, 0.88), Vector3(0.08, 6.2, seg[1] - seg[0] - 0.1), 0.0, 0.5, Color(0.55, 0.65, 0.75))
		L.bit(F, "box", Vector3(s * 58.7, 24.0, 40), Color(0.95, 0.92, 0.85), Vector3(0.6, 0.8, 116))
	for z in [-18.7, 98.7]:
		L.bit(F, "box", Vector3(0, 24.0, z), Color(0.95, 0.92, 0.85), Vector3(116, 0.8, 0.6))
	var drape_cols := [Color(0.55, 0.08, 0.12), Color(0.85, 0.68, 0.25), Color(0.38, 0.06, 0.1)]
	var k := 0
	for z in range(-10, 96, 12):
		for s in [-1.0, 1.0]:
			L.bit(F, "box", Vector3(s * 58.85, 17.5, z), drape_cols[k % 3], Vector3(0.2, 12, 4))
			L.bit(F, "box", Vector3(s * 58.75, 23.4, z), GOLD, Vector3(0.25, 0.5, 4.3))
		k += 1
	# the north wall: portraits of old kings, banners behind the throne, the hourglass sun
	for x in [-36.0, -24.0, 24.0, 36.0]:
		L.bit(F, "box", Vector3(x, 7.0, -18.85), GOLD, Vector3(6.4, 8.4, 0.2))
		L.bit(F, "box", Vector3(x, 7.0, -18.7), [Color(0.3, 0.22, 0.3), Color(0.22, 0.3, 0.28)][int(absf(x)) % 2], Vector3(5.6, 7.6, 0.12))
		lamp(x, 11.8, -18.2)
	for x in [-9.0, -6.0, 6.0, 9.0]:
		L.bit(F, "box", Vector3(x, 10.0, -18.85), RED, Vector3(1.8, 14, 0.15))
		L.bit(F, "box", Vector3(x, 3.4, -18.8), GOLD, Vector3(1.9, 0.4, 0.17))
	L.bit(F, "box", Vector3(0, 16, -18.8), RED, Vector3(8, 20, 0.2))
	L.bit(F, "ball", Vector3(0, 19, -18.6), GOLD, Vector3(5, 5, 0.2), 0.0, 1.0, GOLD)
	# the south wall: sconces either side of the doors
	for x in [-36.0, -24.0, -12.0, 12.0, 24.0, 36.0]:
		lamp(x, 4.2, 98.2)
	# the throne's canopy on four gold posts
	for x in [-5.0, 5.0]:
		for z in [-18.0, -11.0]:
			ch._cy(F, 0.18, 8.0, Vector3(x, 5.0, z), ch._mat(GOLD, 0.35, 0.7), 8)
	L.bit(F, "box", Vector3(0, 9.1, -14.5), RED, Vector3(10.6, 0.5, 7.6))
	L.bit(F, "box", Vector3(0, 8.7, -11.0), GOLD, Vector3(10.6, 0.3, 0.2))
	# the dance floor: an inlay round the hourglass, a compass star, a gold ring
	L.bit(F, "cyl", Vector3(0, 0.1, 40), Color(0.98, 0.94, 0.85), Vector3(36, 0.02, 36))
	L.bit(F, "ring", Vector3(0, 0.12, 40), GOLD, Vector3(36, 0.2, 36), 0.0, 0.6, GOLD)
	L.bit(F, "ring", Vector3(0, 0.12, 40), Color(0.82, 0.66, 0.4), Vector3(30, 0.2, 30))
	for i in 16:
		var a := i * TAU / 16
		var r1 := 15.0 if i % 2 == 0 else 11.0
		var mid := (6.0 + r1) * 0.5
		L.bit(F, "box", Vector3(cos(a) * mid, 0.115, 40 + sin(a) * mid), Color(0.82, 0.66, 0.4), Vector3(0.25, 0.02, r1 - 6.0), -a + PI * 0.5)
	# tables for eight: VIP blocks by the throne, guest blocks by the doors
	for sx in [-1.0, 1.0]:
		for x in [24.0, 33.0]:
			for z in [2.0, 11.0, 68.0, 76.0, 84.0]:
				_round_table(sx * x, z)
	# the champagne bar (east aisle, north) and the buffet (east aisle, south): next to the kitchen door
	slab(55.5, -2, 57.5, 22, 1.1, Color(0.4, 0.24, 0.14))
	slab(55.4, -2.1, 57.6, 22.1, 0.08, Color(0.9, 0.88, 0.84), 1.1)
	slab(58.4, -2, 58.9, 22, 2.4, Color(0.3, 0.2, 0.12), 0.0)
	for z in range(-1, 22, 1):
		L.bit(F, "cyl", Vector3(58.65, 1.3 + (z % 2) * 0.55, z + 0.4), [Color(0.6, 0.9, 0.6), Color(1.0, 0.85, 0.5), Color(0.95, 0.5, 0.55)][z % 3], Vector3(0.14, 0.42, 0.14), 0.0, 0.5, Color(0.4, 0.3, 0.2))
	for z in [0.0, 5.0, 10.0, 15.0, 20.0]:
		model("Mug", 55.9, z, 0.0, 1.0, Color(0.95, 0.95, 1.0), 1.18)
	for z in [2.0, 10.0, 18.0]:
		folk("waiter", 58.0, z, PI * 0.5, WORK, DRINK, 0.0)
	folk("suit", 53.6, 6.0, -PI * 0.5, CHAT, 0.0)
	folk("gown", 53.6, 7.2, -PI * 0.5, CHAT, 0.0)
	folk("suit", 53.6, 14.0, -PI * 0.5, WORK, DRINK, 0.0)
	light(52.0, 6.0, 10.0, WARM, 1.6, 14.0)
	for zz in [[50.0, 66.0], [70.0, 86.0]]:
		var a := Vector3(52, 0, zz[0])
		var b := Vector3(52, 0, zz[1])
		slab(51, zz[0], 53, zz[1], 0.95, WHITE)
		L.feast(F, a + Vector3(0, 0, 0.6), b - Vector3(0, 0, 0.6), 0.95)
		for z in [zz[0] + 4.0, zz[1] - 4.0]:
			folk("waiter", 54.6, z, PI * 0.5, WORK, REACH, 0.0)
		folk("gown", 49.4, (zz[0] + zz[1]) * 0.5, -PI * 0.5, WORK, REACH, 0.0)
	# the orchestra on a raised stage in the west aisle, players in two arcs facing the conductor
	slab(-58.5, -4, -47.5, 26, 0.6, Color(0.42, 0.28, 0.16))
	slab(-58.6, -4.1, -47.4, 26.1, 0.05, Color(0.55, 0.38, 0.22), 0.6)
	for arc in [[4.5, 5], [8.0, 7]]:
		var r: float = arc[0]
		var n: int = arc[1]
		for i in n:
			var a := deg_to_rad(125.0 + 110.0 * i / float(n - 1))
			var px := -47.8 + cos(a) * r
			var pz := 11.0 + sin(a) * r
			folk("musician", px, pz, face(-46.2 - px, 11.0 - pz), HOP, 0.0, 0.6, 2.2)
			L.bit(F, "cyl", Vector3(px + cos(a) * -0.7, 1.4, pz + sin(a) * -0.7), Color(0.15, 0.12, 0.1), Vector3(0.06, 1.0, 0.06))
	folk("suit", -46.2, 11.0, PI * 0.5, HOP, 0.0, 0.0, 3.0)
	box(-47.0, 11.0, Vector3(0.4, 1.2, 0.4), Color(0.2, 0.15, 0.1))
	model("Shelf_Simple", -58.2, 0.0, PI * 0.5, 1.0, Color(0.6, 0.45, 0.3), 0.6)
	light(-53.0, 6.0, 11.0, WARM, 1.8, 16.0)
	# the lounge: three conversation groups on rugs, sofas facing each other
	for z in [60.0, 72.0, 84.0]:
		L.bit(F, "box", Vector3(-52, 0.11, z), Color(0.55, 0.16, 0.2), Vector3(10, 0.02, 8))
		L.bit(F, "box", Vector3(-52, 0.115, z), Color(0.75, 0.58, 0.3), Vector3(9.2, 0.02, 7.2))
		k("loungeSofa", -55.3, z, PI * 0.5, 2.2)
		k("loungeSofa", -48.7, z, -PI * 0.5, 2.2)
		k("tableCoffeeGlass", -52.0, z, 0.0, 2.2)
		k("lampSquareFloor", -57.4, z + 3.2, 0.0, 2.2)
		lamp(-57.4, 3.2, z + 3.2)
		folk(["gown", "suit"][int(z) % 2], -55.0, z - 0.7, -PI * 0.5, SIT, 2.0, 0.17)
		folk("suit", -49.0, z + 0.7, PI * 0.5, SIT, 0.0, 0.17)
		folk("gown", -55.0, z + 0.9, -PI * 0.5, SIT, 0.0, 0.17)
	for z in [66.0, 78.0]:
		k("pottedPlant", -47.6, z, 0.0, 2.6)
	# dancers: couples turning on two rings round the hourglass
	for ring in [[11.0, 10], [15.0, 14]]:
		var rr: float = ring[0]
		var nn: int = ring[1]
		for i in nn:
			var a := i * TAU / nn + (0.0 if rr < 12.0 else 0.11)
			var c := Vector3(cos(a) * rr, 0, 40 + sin(a) * rr)
			var ph := rng.randf()
			var sp := rng.randf_range(1.1, 1.5)
			L.folk(F, "gown", c, 0.0, WALTZ, 0.45, sp, ph)
			L.folk(F, "suit", c, 0.0, WALTZ, 0.45, sp, fmod(ph + 0.5, 1.0))
	# guests standing in small circles where the floor is open
	for c in [Vector3(-12, 0, 64), Vector3(12, 0, 64), Vector3(-13, 0, 16), Vector3(13, 0, 16), Vector3(-36, 0, 46), Vector3(36, 0, 34)]:
		var n := 4
		for i in n:
			var a := i * TAU / n + 0.4
			var p: Vector3 = c + Vector3(cos(a), 0, sin(a)) * 1.1
			L.folk(F, ["gown", "suit"][i % 2], p, face(c.x - p.x, c.z - p.z), CHAT, 0.0, rng.randf_range(0.7, 1.1))
	# courtiers before the king, his guard of honour on the dais
	for i in 8:
		L.folk(F, ["gown", "suit"][i % 2], Vector3(-7 + i * 2, 0, -3.6), 0.0, CHAT, 0.0, 0.6)
	for x in [-14.0, -10.0, 10.0, 14.0]:
		L.folk(F, "soldier", Vector3(x, 1.0, -12), PI, STILL, 0.0, 1.0, -1.0, 0, 1.15)
	# on the balconies: guests at the rail looking down
	for s in [-1.0, 1.0]:
		var z := -14.0
		while z < 94.0:
			z += rng.randf_range(4.0, 8.0)
			for i in rng.randi_range(2, 3):
				L.folk(F, ["gown", "suit"][rng.randi() % 2], Vector3(s * 43.4, 9.6, z + i * 0.8), PI * 0.5 if s < 0 else -PI * 0.5, CHAT)
	# walkers: waiters from the staff-wing door to the buffet and round the tables, couples
	# strolling the aisles under the balconies
	for i in 3:
		route("waiter", [[66.0, 40.0, 2.0, IDLE, true], [55.5, 44.0, 0.0, IDLE], [55.5, 52.0 + i * 12.0, 3.0, REACH]], 1.4, true)
	route("waiter", [[66.0, 40.0, 2.0, IDLE, true], [44.0, 40.0, 0.0, IDLE], [36.0, 58.0, 0.0, IDLE], [19.0, 62.0, 0.0, IDLE], [19.0, 90.0, 3.0, REACH]], 1.4, true)
	route("waiter", [[66.0, 40.0, 2.0, IDLE, true], [44.0, 40.0, 0.0, IDLE], [36.0, 22.0, 0.0, IDLE], [19.0, 18.0, 0.0, IDLE], [19.0, -2.0, 3.0, REACH]], 1.4, true)
	route("waiter", [[66.0, 40.0, 2.0, IDLE, true], [44.0, 40.0, 0.0, IDLE], [36.0, 58.0, 0.0, IDLE], [-19.0, 60.0, 0.0, IDLE], [-19.0, 90.0, 3.0, REACH]], 1.4, true)
	route("waiter", [[66.0, 40.0, 2.0, IDLE, true], [44.0, 40.0, 0.0, IDLE], [36.0, 22.0, 0.0, IDLE], [-19.0, 20.0, 0.0, IDLE], [-19.0, -2.0, 3.0, REACH]], 1.4, true)
	for s in [-1.0, 1.0]:
		route("gown", [[s * 44.6, -12.0, 4.0, ADMIRE], [s * 44.6, 34.0, 0.0, IDLE], [s * 44.6, 92.0, 4.0, ADMIRE]], 0.8, false, 1)
		route("suit", [[s * 44.6, -12.0, 4.0, ADMIRE], [s * 44.6, 34.0, 0.0, IDLE], [s * 44.6, 92.0, 4.0, ADMIRE]], 0.8, false, 2)
	_hall_details()
	L.tag = ""


## The second layer: what a real state ball has within reach. Each thing belongs to a group
## (a table, the carpet, an aisle end, a door) and none of it stands on a walking line.
func _hall_details() -> void:
	# rugs under each block of tables, so the blocks read as rooms within the room
	for sx in [-1.0, 1.0]:
		for b in [[6.5, 19.0], [76.0, 25.0]]:
			L.bit(F, "box", Vector3(sx * 28.5, 0.1, b[0]), Color(0.4, 0.08, 0.12), Vector3(19.0, 0.02, b[1]))
			L.bit(F, "box", Vector3(sx * 28.5, 0.105, b[0]), Color(0.8, 0.62, 0.3), Vector3(18.2, 0.02, b[1] - 0.8))
			L.bit(F, "box", Vector3(sx * 28.5, 0.11, b[0]), Color(0.34, 0.07, 0.1), Vector3(17.6, 0.02, b[1] - 1.4))
	# torchères lining the red carpet, in pairs, the way a guest walks up to the king
	for s in [-1.0, 1.0]:
		for z in [4.0, 12.0, 20.0, 62.0, 70.0, 78.0, 86.0, 94.0]:
			L.bit(F, "cyl", Vector3(s * 4.6, 0.12, z), GOLD, Vector3(0.7, 0.24, 0.7))
			L.bit(F, "cyl", Vector3(s * 4.6, 1.6, z), GOLD, Vector3(0.16, 3.0, 0.16))
			L.bit(F, "cyl", Vector3(s * 4.6, 3.15, z), GOLD, Vector3(0.6, 0.12, 0.6))
			lamp(s * 4.6, 3.45, z, Color(1.0, 0.82, 0.5))
	# palms in pots between the columns, framing the aisles; the cross-axis gaps stay open
	for s in [-1.0, 1.0]:
		for z in [-2.0, 22.0, 58.0, 82.0]:
			_palm(s * 42.0, z)
		_palm(s * 17.0, -8.4)  # at the front corners of the dais
	# at the north end of each aisle a king of old on a plinth, where the strollers stop to look
	for s in [-1.0, 1.0]:
		_statue(s * 51.5, -15.0)
	# the south wall: two tapestries over the guest tables
	for x in [-30.0, 30.0]:
		L.bit(F, "box", Vector3(x, 14.0, 98.85), GOLD, Vector3(10.4, 12.4, 0.2))
		L.bit(F, "box", Vector3(x, 14.0, 98.7), Color(0.28, 0.2, 0.32) if x < 0 else Color(0.2, 0.28, 0.3), Vector3(9.6, 11.6, 0.12))
		L.bit(F, "ball", Vector3(x, 14.6, 98.6), GOLD, Vector3(3.2, 3.2, 0.1))
	# the cloakroom by the south-west door: a counter, two rails of coats, an attendant
	slab(-57.5, 90.6, -50.0, 91.6, 1.05, Color(0.4, 0.24, 0.14))
	slab(-57.6, 90.5, -49.9, 91.7, 0.06, Color(0.9, 0.88, 0.84), 1.05)
	L.bit(F, "box", Vector3(-51.0, 1.14, 91.1), Color(0.95, 0.85, 0.4), Vector3(0.5, 0.06, 0.4))  # the ticket book
	for z in [94.6, 96.8]:
		L.bit(F, "box", Vector3(-53.8, 2.4, z), STEEL, Vector3(7.4, 0.08, 0.08))
		for i in 12:
			L.bit(F, "box", Vector3(-57.2 + i * 0.6, 1.65, z), [Color(0.12, 0.12, 0.14), Color(0.35, 0.1, 0.14), Color(0.25, 0.22, 0.2)][i % 3], Vector3(0.14, 1.4, 0.7))
	folk("footman", -53.5, 92.7, 0.0, WORK, WRITE, 0.0)
	sign_text("CLOAKS", -53.8, 3.2, 90.5, 0.0, GOLD)
	# the gift table by the south-east door: wrapped presents for the king, the guest book on a stand
	slab(49.0, 92.4, 56.0, 94.2, 0.9, WHITE)
	for i in 7:
		var gx := 49.6 + i * 0.95
		box(gx, 93.3, Vector3(0.7, 0.4 + (i % 3) * 0.2, 0.7), [RED, GOLD, Color(0.25, 0.4, 0.7), WHITE][i % 4], 0.3 * i, 0.9)
		L.bit(F, "box", Vector3(gx, 1.12 + (i % 3) * 0.2, 93.3), GOLD, Vector3(0.74, 0.04, 0.12), 0.3 * i)
	L.bit(F, "cyl", Vector3(47.4, 0.6, 93.0), WOOD_DK, Vector3(0.14, 1.2, 0.14))
	L.bit(F, "box", Vector3(47.4, 1.25, 93.0), Color(0.95, 0.93, 0.88), Vector3(0.7, 0.06, 0.5), 0.0)
	folk("gown", 47.4, 91.8, PI, WORK, WRITE, 0.0)  # signing the book
	folk("suit", 52.0, 91.0, PI, CHAT, 0.0)
	# on every table: a glass at each place and a low bowl of flowers under the candelabra
	# (done in _round_table)


func _palm(x: float, z: float) -> void:
	L.bit(F, "cyl", Vector3(x, 0.45, z), Color(0.9, 0.88, 0.84), Vector3(1.2, 0.9, 1.2))
	L.bit(F, "ring", Vector3(x, 0.88, z), GOLD, Vector3(1.25, 0.08, 1.25))
	L.bit(F, "cyl", Vector3(x, 1.8, z), Color(0.45, 0.32, 0.2), Vector3(0.14, 2.0, 0.14))
	for i in 7:
		var a := i * TAU / 7
		L.bit(F, "box", Vector3(x + cos(a) * 0.7, 2.75 - (i % 2) * 0.15, z + sin(a) * 0.7), Color(0.22, 0.45, 0.2), Vector3(1.6, 0.04, 0.4), -a)


func _statue(x: float, z: float) -> void:
	var stone := Color(0.9, 0.88, 0.84)
	box(x, z, Vector3(2.4, 1.6, 2.4), Color(0.78, 0.72, 0.64))
	box(x, z, Vector3(2.6, 0.2, 2.6), GOLD, 0.0, 1.6)
	L.bit(F, "cyl", Vector3(x, 2.9, z), stone, Vector3(1.2, 2.4, 1.0))  # robed body
	L.bit(F, "ball", Vector3(x, 4.5, z), stone, Vector3(0.9, 0.9, 0.9))  # head
	L.bit(F, "ring", Vector3(x, 5.0, z), GOLD, Vector3(0.6, 0.18, 0.6), 0.0, 0.4, GOLD)  # crown
	L.bit(F, "cyl", Vector3(x + 0.7, 3.4, z + 0.3), stone, Vector3(0.14, 3.2, 0.14))  # sceptre


## A round table for eight: a cloth to the floor, eight chairs facing in, a candelabra and
## dinner; three or four guests seated.
func _round_table(x: float, z: float) -> void:
	L.bit(F, "cyl", Vector3(x, 0.42, z), WHITE, Vector3(3.0, 0.84, 3.0))
	L.bit(F, "cyl", Vector3(x, 0.86, z), Color(0.99, 0.98, 0.95), Vector3(3.1, 0.04, 3.1))
	L.bit(F, "cyl", Vector3(x, 1.15, z), GOLD, Vector3(0.12, 0.55, 0.12))
	for i in 3:
		lamp(x + (i - 1) * 0.28, 1.48, z, Color(1.0, 0.85, 0.55))
	# a low ring of flowers round the candelabra's foot
	for i in 6:
		var fa := i * TAU / 6
		L.bit(F, "ball", Vector3(x + cos(fa) * 0.32, 0.96, z + sin(fa) * 0.32), [Color(0.95, 0.75, 0.8), WHITE, Color(0.85, 0.2, 0.3)][i % 3], Vector3(0.22, 0.16, 0.22))
	var seated := [0, 3, 5] if rng.randf() < 0.5 else [1, 2, 4, 6]
	for i in 8:
		var a := i * TAU / 8 + PI / 8
		var cx := x + cos(a) * 2.25
		var cz := z + sin(a) * 2.25
		model("Chair_1", cx, cz, mface(x - cx, z - cz), 1.0, GOLD.lightened(0.35))
		var px := x + cos(a) * 1.05
		var pz := z + sin(a) * 1.05
		model("Table_Plate", px, pz, 0.0, 1.0, Color.WHITE, 0.88)
		var a2 := a + 0.3
		L.bit(F, "cyl", Vector3(x + cos(a2) * 1.15, 1.0, z + sin(a2) * 1.15), Color(0.85, 0.92, 0.95), Vector3(0.12, 0.26, 0.12), 0.0, 0.3, Color(0.4, 0.45, 0.5))
		if i in seated:
			L.folk(F, ["gown", "suit"][i % 2], Vector3(cx, 0.04, cz), face(x - cx, z - cz), SIT, [0.0, 2.0, 4.0][i % 3], rng.randf_range(0.6, 1.1))


# =====================================================================================
# The staff wing (east wing)
# =====================================================================================

func east() -> void:
	var plaster: Material = ch._arch("plaster", Color(0.9, 0.88, 0.84), 0.85)
	_east_floors()
	_east_walls(plaster)
	_kitchen()
	_servery()
	_butlers_pantry()
	_cold_room()
	_quarters()
	_chef_office()
	_washroom()
	_canteen()
	_anteroom()
	_general()
	_changing()
	_housekeeper()
	_laundry()
	_corridors()
	_east_details()


func _east_floors() -> void:
	var tiles_w := Perf.surface("tiles", Color(0.86, 0.87, 0.88), 0.45)
	var tiles_g := Perf.surface("tiles", Color(0.6, 0.6, 0.58), 0.6)
	var planks := Perf.surface("planks", Color(0.6, 0.45, 0.32), 0.7)
	var carpet_b := Perf.surface("carpet", Color(0.32, 0.4, 0.52), 0.95)
	var carpet_r := Perf.surface("carpet", Color(0.42, 0.12, 0.15), 0.95)
	var carpet_g := Perf.surface("carpet", Color(0.28, 0.4, 0.32), 0.95)
	var concrete := Perf.surface("concrete", Color(0.62, 0.63, 0.64), 0.8)
	floor_area(60, -10, 96, 18, planks)  # butler's pantry
	floor_area(96, -10, 126, 18, concrete)  # cold room
	floor_area(126, -10, 152, 18, carpet_b)  # quarters
	floor_area(60, 18, 96, 48, tiles_w)  # servery
	floor_area(96, 18, 126, 48, tiles_w)  # kitchen
	floor_area(126, 18, 152, 48, tiles_w)  # chef's office, washroom
	floor_area(60, 48, 162, 56, tiles_g)  # staff corridor
	floor_area(152, -10, 162, 90, tiles_g)  # back corridor
	floor_area(60, 56, 96, 90, planks)  # canteen
	floor_area(96, 56, 116, 90, carpet_r)  # anteroom
	floor_area(116, 56, 152, 90, planks)  # general's office (a rug on top)
	floor_area(162, -10, 200, 30, tiles_g)  # changing room
	floor_area(162, 30, 200, 60, carpet_g)  # housekeeper
	floor_area(162, 60, 200, 90, concrete)  # laundry


func _east_walls(plaster: Material) -> void:
	wall(true, 18, 60, 152, [[76, 80], [122, 125.5]], plaster)
	wall(false, 96, -10, 18, [], plaster)
	wall(false, 126, -10, 18, [], plaster)
	# the servery/kitchen wall is the pass: a counter-high opening, not a wall
	wall(false, 96, 18, 23, [], plaster)
	wall(false, 96, 43, 48, [], plaster)
	ch._wall_seg(F, false, 96, 23, 43, 3.2, WALL_H, plaster, 0.5)
	wall(false, 126, 18, 48, [[23, 26], [40, 43]], plaster)
	wall(true, 32, 126, 152, [], plaster)
	wall(true, 48, 60, 152, [[80, 85], [108, 113], [142, 146]], plaster)
	wall(true, 56, 60, 152, [[76, 80], [104, 108], [140, 144]], plaster)
	wall(false, 96, 56, 90, [], plaster)
	wall(false, 116, 56, 90, [[66, 69]], plaster)
	wall(false, 152, -10, 48, [[2, 6], [24, 27], [38, 42]], plaster)
	wall(false, 152, 56, 90, [[58, 61]], plaster)
	wall(false, 162, -10, 90, [[14, 18], [44, 48], [66, 70]], plaster)
	wall(true, 30, 162, 200, [], plaster)
	wall(true, 60, 162, 200, [], plaster)
	# white tiles to 2.4 m in the kitchen, servery, washroom and laundry
	var tile := Color(0.93, 0.94, 0.95)
	clad(true, 18.3, 96.3, 125.7, 0.0, 2.4, tile)
	clad(true, 47.7, 96.3, 125.7, 0.0, 2.4, tile)
	clad(false, 125.7, 18.3, 47.7, 0.0, 2.4, tile)
	clad(true, 32.3, 126.3, 151.7, 0.0, 2.2, tile)
	clad(true, 60.3, 162.3, 198.9, 0.0, 2.2, tile)
	# dark oak panelling in the general's office and the anteroom
	for seg in [[true, 56.3, 96.3, 151.7], [true, 88.95, 96.3, 151.7]]:
		clad(seg[0], seg[1], seg[2], seg[3], 0.0, 1.4, Color(0.34, 0.22, 0.14))
	clad(false, 151.7, 56.3, 88.9, 0.0, 1.4, Color(0.34, 0.22, 0.14))
	clad(false, 116.3, 56.3, 88.9, 0.0, 1.4, Color(0.34, 0.22, 0.14))
	# name plates by each door
	sign_text("KITCHEN", 110.5, 4.2, 48.3, 0.0)
	sign_text("CANTEEN", 78.0, 4.2, 55.7, PI)
	sign_text("GENERAL", 142.0, 4.2, 55.7, PI)
	sign_text("STAFF ONLY", 157.0, 4.0, 88.9, PI)


# ---- the kitchen (x 96–126, z 18–48): modern, steel, bright
func _kitchen() -> void:
	# the cook line along the north wall: induction ranges, a grill, fryers, under one hood
	slab(97, 18.6, 121, 21.2, 0.95, STEEL_DK)
	slab(96.9, 18.5, 121.1, 21.3, 0.06, STEEL, 0.95)
	for i in 6:
		var x := 99.0 + i * 3.8
		L.bit(F, "box", Vector3(x, 1.0, 20.0), Color(0.08, 0.08, 0.09), Vector3(2.6, 0.03, 1.6))
		L.bit(F, "ring", Vector3(x - 0.6, 1.02, 19.7), Color(1.0, 0.35, 0.1), Vector3(0.6, 0.02, 0.6), 0.0, 1.2, Color(1.0, 0.35, 0.1))
		L.bit(F, "ring", Vector3(x + 0.6, 1.02, 20.3), Color(1.0, 0.35, 0.1), Vector3(0.6, 0.02, 0.6), 0.0, 1.2, Color(1.0, 0.35, 0.1))
		model(["Pot_1", "Cauldron", "Pot_1"][i % 3], x - 0.6, 19.7, 0.0, 0.7 if i % 3 == 1 else 1.0, Color(0.8, 0.82, 0.85), 1.02)
	# the hood: one long steel box with lights under it
	L.bit(F, "box", Vector3(109, 3.9, 20.1), STEEL, Vector3(24.4, 0.9, 3.4))
	L.bit(F, "box", Vector3(109, 5.6, 19.0), STEEL_DK, Vector3(6, 2.6, 1.2))
	for x in [100.0, 106.0, 112.0, 118.0]:
		L.bit(F, "box", Vector3(x, 3.42, 20.6), COOL, Vector3(2.0, 0.05, 0.3), 0.0, 1.2, COOL)
	# the plating island with heat lamps, the prep island with boards and knives
	slab(101, 25.2, 119, 27.2, 0.95, STEEL_DK)
	slab(100.9, 25.1, 119.1, 27.3, 0.06, STEEL, 0.95)
	for x in range(102, 119, 2):
		model("Table_Plate", x + 0.5, 26.2, 0.0, 1.0, Color.WHITE, 1.01)
	L.bit(F, "box", Vector3(110, 2.7, 26.2), STEEL_DK, Vector3(18, 0.12, 0.5))
	for x in range(102, 119, 4):
		L.bit(F, "box", Vector3(x + 1.0, 2.6, 26.2), Color(1.0, 0.6, 0.3), Vector3(1.0, 0.06, 0.35), 0.0, 1.2, Color(1.0, 0.5, 0.2))
	slab(101, 33, 117, 35, 0.95, STEEL_DK)
	slab(100.9, 32.9, 117.1, 35.1, 0.06, STEEL, 0.95)
	for x in [103.0, 107.0, 111.0, 115.0]:
		L.bit(F, "box", Vector3(x, 1.03, 34.0), Color(0.86, 0.72, 0.5), Vector3(1.2, 0.05, 0.8))
		L.bit(F, "ball", Vector3(x + 0.3, 1.1, 34.1), [Color(0.9, 0.5, 0.15), Color(0.35, 0.65, 0.25), Color(0.85, 0.15, 0.15), Color(0.95, 0.85, 0.4)][int(x) % 4], Vector3(0.3, 0.2, 0.3))
	# the chef's tasting table, the sinks and dishwasher line, tall fridges on the east wall
	slab(118.5, 37.6, 123.5, 39.4, 0.95, STEEL_DK)
	slab(118.4, 37.5, 123.6, 39.5, 0.06, STEEL, 0.95)
	for x in [119.5, 121.0, 122.5]:
		model("Mug", x, 38.5, 0.0, 1.0, Color.WHITE, 1.01)
	# the sink line and the dishwasher either side of the door to the corridor (x 108–113)
	slab(97.2, 45.0, 106.5, 47.4, 0.95, STEEL_DK)
	slab(97.1, 44.9, 106.6, 47.5, 0.06, STEEL, 0.95)
	slab(114.5, 45.0, 121, 47.4, 0.95, STEEL_DK)
	slab(114.4, 44.9, 121.1, 47.5, 0.06, STEEL, 0.95)
	for x in [99.0, 103.0]:
		L.bit(F, "box", Vector3(x, 0.98, 46.2), Color(0.55, 0.62, 0.68), Vector3(2.4, 0.04, 1.4))
	L.bit(F, "box", Vector3(117.5, 1.6, 46.2), STEEL, Vector3(3.0, 1.3, 2.0))  # the pass-through dishwasher
	for z in [28.0, 31.0, 34.0]:
		slab(124.2, z - 1.4, 125.7, z + 1.4, 2.6, STEEL)
		L.bit(F, "box", Vector3(124.15, 1.9, z), Color(0.3, 0.32, 0.34), Vector3(0.04, 0.12, 2.0))
	# cool, bright task light: strips over the islands
	for x in [102.0, 108.0, 114.0, 120.0]:
		L.bit(F, "box", Vector3(x, 6.7, 30.5), COOL, Vector3(3.0, 0.08, 0.4), 0.0, 1.2, COOL)
	light(110.0, 6.0, 32.0, COOL, 2.2, 22.0)
	# the cooks, each at a station
	for i in 4:
		folk("cook", 100.0 + i * 6.0, 22.6, 0.0, WORK, STIR)
	folk("cook", 104.0, 28.4, 0.0, WORK, REACH)
	folk("cook", 114.0, 28.4, 0.0, WORK, REACH)
	folk("cook", 105.0, 36.4, 0.0, WORK, CHOP)
	folk("cook", 111.0, 31.6, PI, WORK, CHOP)
	folk("maid", 101.0, 43.6, PI, WORK, SCRUB)
	folk("maid", 105.0, 43.6, PI, WORK, SCRUB)
	route("cook", [[123.0, 31.0, 4.0, REACH], [118.0, 30.4, 0.0, IDLE], [104.0, 30.4, 3.0, REACH, true]], 1.0)


# ---- the servery (x 60–96, z 18–48): where waiters pick up plates and go out to the hall
func _servery() -> void:
	# the pass: a heated shelf in the opening to the kitchen, heat lamps over it
	slab(91.6, 22, 95.6, 44, 1.0, Color(0.85, 0.78, 0.62))
	slab(91.5, 21.9, 95.7, 44.1, 0.06, STEEL, 1.0)
	for z in range(23, 44, 2):
		model("Table_Plate", 93.6, z + 0.5, 0.0, 1.0, Color.WHITE, 1.07)
	for z in [25.0, 33.0, 41.0]:
		L.bit(F, "box", Vector3(93.6, 2.9, z), Color(1.0, 0.55, 0.25), Vector3(1.4, 0.08, 0.4), 0.0, 3.0, Color(1.0, 0.5, 0.2))
	light(93.0, 3.0, 33.0, WARM, 1.6, 12.0)
	# tray and glass racks on the north wall, the waiters' station in the middle
	slab(64, 18.5, 84, 20.3, 2.2, Color(0.62, 0.62, 0.6))
	for x in range(65, 84, 2):
		for y in [0.5, 1.2, 1.9]:
			L.bit(F, "box", Vector3(x + 0.5, y, 19.4), [WHITE, Color(0.75, 0.85, 0.92)][int(y * 10) % 2], Vector3(1.4, 0.06, 1.2))
	slab(72, 30, 82, 34, 1.0, Color(0.5, 0.36, 0.24))
	for x in [73.5, 76.5, 79.5]:
		L.bit(F, "cyl", Vector3(x, 1.05, 32.0), Color(0.75, 0.75, 0.78), Vector3(0.9, 0.04, 0.9))
	model("Bottle_1", 80.5, 31.0, 0.0, 0.8, Color(0.6, 0.95, 0.7), 1.0)
	for x in [66.0, 86.0]:
		L.bit(F, "box", Vector3(x, 6.7, 33.0), WARM, Vector3(2.4, 0.08, 0.5), 0.0, 1.2, WARM)
	folk("waiter", 89.2, 26.0, -PI * 0.5, WORK, REACH, 0.0)
	folk("waiter", 89.2, 33.0, -PI * 0.5, WORK, REACH, 0.0)
	folk("maid", 77.0, 35.6, 0.0, WORK, WRITE, 0.0)
	route("waiter", [[88.8, 40.0, 3.0, REACH, true], [70.0, 40.0, 0.0, IDLE], [62.0, 40.0, 1.0, IDLE]], 1.5, true)
	route("waiter", [[88.8, 28.0, 3.0, REACH], [80.0, 26.0, 0.0, IDLE], [70.0, 22.0, 2.0, REACH, true]], 1.2)


# ---- the butler's pantry (x 60–96, z -10..18): silver, china, glassware behind glass
func _butlers_pantry() -> void:
	for z0 in [-8.0, 4.0]:
		_glass_cabinet(61.1, z0, 62.9, z0 + 10.0)
	_glass_cabinet(93.2, -8.0, 95.0, 14.0)
	slab(72, -1, 86, 5, 0.95, Color(0.48, 0.32, 0.2))
	for x in range(73, 86, 2):
		L.bit(F, "cyl", Vector3(x + 0.5, 1.0, 2.0), Color(0.82, 0.84, 0.88), Vector3(0.5, 0.06, 0.5))
	model("Vase_2", 79.0, 0.0, 0.0, 1.0, Color(0.85, 0.85, 0.9), 0.95)
	L.bit(F, "box", Vector3(79, 6.6, 2), WARM, Vector3(3, 0.08, 1), 0.0, 1.2, WARM)
	folk("footman", 76.0, -2.4, PI, WORK, SCRUB, 0.0)
	folk("maid", 82.0, 6.4, 0.0, WORK, SCRUB, 0.0)


func _glass_cabinet(x0: float, z0: float, x1: float, z1: float) -> void:
	slab(x0, z0, x1, z1, 2.6, Color(0.38, 0.25, 0.16))
	var front: float = x1 + 0.03 if x0 < 80.0 else x0 - 0.03
	L.bit(F, "box", Vector3(front, 1.45, (z0 + z1) * 0.5), Color(0.7, 0.85, 0.92), Vector3(0.04, 2.1, z1 - z0 - 0.3), 0.0, 0.5, Color(0.3, 0.4, 0.45))
	for z in range(int(z0) + 1, int(z1), 1):
		for y in [0.8, 1.5, 2.1]:
			L.bit(F, "cyl", Vector3(front + (0.25 if x0 < 80.0 else -0.25), y, z + 0.2), WHITE, Vector3(0.4, 0.05, 0.4))


# ---- the cold room and dry store (x 96–126, z -10..18)
func _cold_room() -> void:
	for xs in [[98.0, 109.0], [111.0, 124.0]]:
		slab(xs[0], -8.5, xs[1], 6.0, 3.2, Color(0.88, 0.91, 0.93))
		L.bit(F, "box", Vector3((xs[0] + xs[1]) * 0.5, 1.4, 6.03), Color(0.75, 0.82, 0.88), Vector3(2.2, 2.6, 0.05))
		L.bit(F, "box", Vector3((xs[0] + xs[1]) * 0.5 + 0.8, 1.4, 6.08), STEEL_DK, Vector3(0.1, 0.5, 0.08))
		L.bit(F, "box", Vector3((xs[0] + xs[1]) * 0.5, 2.3, 6.06), Color(0.6, 0.85, 1.0), Vector3(0.8, 0.4, 0.04), 0.0, 1.2, Color(0.5, 0.8, 1.0))
	slab(98, 13, 124, 16.6, 2.4, Color(0.55, 0.45, 0.32))
	for x in range(99, 124, 2):
		for y in [0.55, 1.25, 1.95]:
			if (x + int(y * 10)) % 3 != 0:
				model(["Bag", "Crate_Wooden", "Barrel_Apples"][(x / 2) % 3], x + 0.5, 14.0, 0.0, 0.45, Color.WHITE, y)
	folk("porter", 104.0, 10.0, PI, WORK, REACH, 0.0)
	L.bit(F, "box", Vector3(111, 6.6, 9.5), COOL, Vector3(4, 0.08, 0.6), 0.0, 1.2, COOL)


# ---- the staff quarters (x 126–152, z -10..18): a bunk room
func _quarters() -> void:
	for x in [128.0, 134.0, 140.0, 146.0]:
		for z in [-7.6, 15.9]:
			_bunk(x + 2.3, z, 0.0 if z < 0 else PI)
	slab(134, 3, 144, 7, 0.82, Color(0.5, 0.36, 0.24))
	for x in [135.5, 142.5]:
		model("Chair_1", x, 2.2, 0.0, 1.0)
		model("Chair_1", x, 7.8, PI, 1.0)
	model("Mug", 138.0, 5.0, 0.0, 1.0, Color.WHITE, 0.82)
	model("Book_Stack_1", 140.0, 4.4, 0.4, 1.0, Color.WHITE, 0.82)
	slab(150.85, -6.0, 151.7, 1.2, 2.2, Color(0.45, 0.48, 0.5))  # lockers, clear of the door (z 2–6) and the last bunk
	L.bit(F, "box", Vector3(139, 0.11, 5), Color(0.62, 0.42, 0.3), Vector3(12, 0.02, 7))
	for x in [129.0, 137.0, 145.0]:
		L.bit(F, "box", Vector3(x, 2.6, -8.95), [Color(0.3, 0.5, 0.7), Color(0.75, 0.4, 0.3), Color(0.4, 0.6, 0.35)][int(x) % 3], Vector3(1.6, 2.0, 0.04))
	light(139.0, 4.5, 4.0, WARM, 1.2, 14.0)
	folk("maid", 131.0, -7.6, PI * 0.5, SIT, 5.0, 0.6)
	folk("footman", 143.0, 15.9, -PI * 0.5, SIT, 1.0, 0.6)
	folk("cook", 135.5, 2.2, PI, SIT, 2.0, 0.04)
	folk("maid", 142.5, 7.8, 0.0, SIT, 4.0, 0.04)


func _bunk(x: float, z: float, yaw: float) -> void:
	box(x, z, Vector3(4.6, 0.5, 2.4), WOOD, 0.0, 0.0)
	box(x, z, Vector3(4.4, 0.18, 2.2), Color(0.85, 0.85, 0.9), 0.0, 0.5)
	box(x - 1.8, z, Vector3(0.7, 0.16, 1.6), WHITE, 0.0, 0.68)
	box(x + 0.6, z, Vector3(2.6, 0.12, 2.25), [Color(0.3, 0.45, 0.7), Color(0.7, 0.3, 0.3), Color(0.35, 0.55, 0.4)][int(x) % 3], 0.0, 0.66)
	lamp(x - 2.0, 1.6, z + (1.0 if yaw == 0.0 else -1.0), WARM)


# ---- the head chef's office and the washroom
func _chef_office() -> void:
	slab(140, 22, 148, 25, 0.82, WOOD)
	k("computerScreen", 144.0, 23.0, PI, 1.6, 0.82)
	k("chairDesk", 144.0, 26.2, 0.0, 1.8)
	L.bit(F, "box", Vector3(151.6, 2.0, 25.0), Color(0.95, 0.92, 0.82), Vector3(0.04, 1.6, 8.0))
	for z in range(21, 30, 1):
		L.bit(F, "box", Vector3(151.55, 1.6 + (z % 3) * 0.45, z + 0.5), WHITE, Vector3(0.03, 0.35, 0.25))
	k("bookcaseClosedWide", 128.6, 22.0, PI * 0.5, 1.8)
	folk("cook", 144.0, 26.6, 0.0, SIT, 3.0, 0.06)
	lamp(144.0, 1.5, 22.6)
	light(140.0, 4.0, 25.0, WARM, 0.9, 10.0)


func _washroom() -> void:
	for x in [128.0, 132.0, 136.0]:
		slab(x, 32.5, x + 0.08, 38, 2.2, Color(0.75, 0.8, 0.84))
		slab(x + 0.08, 37.9, x + 3.4, 38.0, 2.2, Color(0.75, 0.8, 0.84))
	slab(139.5, 32.5, 139.58, 38, 2.2, Color(0.75, 0.8, 0.84))
	slab(140, 46, 150, 47.4, 0.9, WHITE)
	for x in [142.0, 145.0, 148.0]:
		L.bit(F, "box", Vector3(x, 0.92, 46.7), Color(0.75, 0.85, 0.92), Vector3(1.4, 0.04, 0.9))
		L.bit(F, "box", Vector3(x, 2.0, 47.65), Color(0.75, 0.85, 0.92), Vector3(1.2, 1.0, 0.04), 0.0, 0.5, Color(0.4, 0.5, 0.55))
	L.bit(F, "box", Vector3(139, 6.6, 40), COOL, Vector3(4, 0.08, 0.6), 0.0, 1.2, COOL)


# ---- the staff canteen (x 60–96, z 56–90): long tables, the tea urn, off-duty staff
func _canteen() -> void:
	for z in [64.0, 73.0, 82.0]:
		slab(68, z - 1.2, 90, z + 1.2, 0.82, Color(0.58, 0.42, 0.28))
		for x in [70.0, 74.0, 78.0, 82.0, 86.0]:
			model("Chair_1", x, z - 2.0, 0.0, 1.0)
			model("Chair_1", x, z + 2.0, PI, 1.0)
		for x in [71.0, 77.0, 83.0, 89.0]:
			model(["Mug", "Table_Plate", "Bottle_1"][int(x) % 3], x, z + rng.randf_range(-0.4, 0.4), 0.0, 1.0, Color.WHITE, 0.82)
		L.bit(F, "cyl", Vector3(79, 4.6, z), WARM, Vector3(1.2, 0.5, 1.2), 0.0, 1.2, WARM)
		L.bit(F, "cyl", Vector3(79, 5.8, z), Color(0.2, 0.2, 0.2), Vector3(0.04, 2.0, 0.04))
	light(79.0, 4.0, 73.0, WARM, 1.4, 20.0)
	# the self-service counter on the west wall, the tea urn on its own stand
	slab(61.1, 58, 63.4, 88, 1.0, Color(0.72, 0.66, 0.56))
	slab(61.05, 57.9, 63.5, 88.1, 0.06, STEEL, 1.0)
	for z in range(59, 88, 3):
		model(["Pot_1", "Table_Plate", "Bucket_Wooden_1"][z % 3], 62.2, z + 0.5, 0.0, 0.9, Color(0.85, 0.85, 0.88), 1.06)
	slab(77.6, 70.0, 82.4, 70.6, 1.0, Color(0.5, 0.36, 0.24))  # the urn's stand, north of the spot
	L.bit(F, "cyl", Vector3(80, 1.45, 70.3), Color(0.78, 0.78, 0.8), Vector3(0.8, 0.9, 0.5))
	folk("cook", 74.0, 62.0, PI, SIT, 4.0, 0.04)
	folk("maid", 82.0, 66.0, 0.0, SIT, 2.0, 0.04)
	folk("porter", 70.0, 75.0, PI, SIT, 4.0, 0.04)
	folk("waiter", 86.0, 71.0, 0.0, SIT, 0.0, 0.04)
	folk("maid", 74.0, 84.0, 0.0, SIT, 1.0, 0.04)
	folk("gardener", 86.0, 80.0, PI, SIT, 5.0, 0.04)
	route("maid", [[64.4, 60.0, 3.0, REACH], [66.0, 69.0, 0.0, IDLE], [66.0, 78.0, 0.0, IDLE], [64.4, 86.0, 3.0, REACH, true]], 0.9)


# ---- the aide's anteroom (x 96–116, z 56–90)
func _anteroom() -> void:
	slab(100, 63, 110, 66, 0.82, WOOD_DK)
	# the aide sits facing the door, so whoever comes in meets him first
	k("computerScreen", 105.0, 65.0, PI, 1.6, 0.82)
	k("chairDesk", 105.0, 67.6, 0.0, 1.8)
	folk("scribe", 105.0, 68.0, 0.0, SIT, 3.0, 0.06)
	for z in [74.0, 78.0, 82.0]:
		model("Chair_1", 98.0, z, PI * 0.5, 1.0, Color(0.55, 0.25, 0.3))
	k("pottedPlant", 113.6, 86.8, 0.0, 2.4)
	k("coatRackStanding", 98.0, 58.0, 0.0, 2.2)
	lamp(108.5, 1.5, 64.0)
	light(106.0, 4.0, 70.0, WARM, 1.0, 14.0)


# ---- the general's office (x 116–152, z 56–90): dark wood, the map wall, the desk under the flag
func _general() -> void:
	L.bit(F, "box", Vector3(134, 0.11, 73), Color(0.48, 0.12, 0.16), Vector3(24, 0.02, 22))
	L.bit(F, "box", Vector3(134, 0.115, 73), Color(0.78, 0.6, 0.3), Vector3(22.6, 0.02, 20.6))
	L.bit(F, "box", Vector3(134, 0.12, 73), Color(0.42, 0.1, 0.14), Vector3(21.6, 0.02, 19.6))
	# the desk faces the door; the flag and the crest behind it on the south wall
	slab(126, 77, 142, 80.6, 0.95, Color(0.3, 0.18, 0.1))
	slab(125.9, 76.9, 142.1, 80.7, 0.06, Color(0.2, 0.12, 0.07), 0.95)
	k("laptop", 134.0, 78.4, PI, 1.6, 1.01)
	model("Book_Stack_2", 128.0, 78.6, 0.3, 1.0, Color.WHITE, 1.01)
	L.bit(F, "cyl", Vector3(140.0, 1.4, 78.4), GOLD, Vector3(0.12, 0.8, 0.12))
	lamp(140.0, 1.9, 78.4)
	k("chairDesk", 134.0, 82.4, PI, 2.2)
	L.bit(F, "box", Vector3(134, 4.0, 88.92), Color(0.75, 0.12, 0.12), Vector3(4.0, 5.6, 0.06))
	L.bit(F, "box", Vector3(134, 4.0, 88.87), GOLD, Vector3(1.2, 1.2, 0.04))
	ch._cy(F, 0.08, 6.0, Vector3(131.6, 3.0, 88.5), ch._mat(GOLD, 0.35, 0.7), 8)
	for x in [130.0, 138.0]:
		k("chairDesk", x, 74.0, 0.0, 2.0)
	# the map table: the palace plans, lit from above
	slab(127, 64, 141, 69, 0.9, Color(0.25, 0.3, 0.26))
	L.bit(F, "box", Vector3(134, 0.93, 66.5), Color(0.55, 0.7, 0.5), Vector3(13.4, 0.02, 4.4), 0.0, 0.5, Color(0.3, 0.4, 0.3))
	for p in [Vector2(130, 65.5), Vector2(133.5, 67.2), Vector2(137.8, 65.8)]:
		L.bit(F, "box", Vector3(p.x, 0.98, p.y), RED, Vector3(0.4, 0.1, 0.4))
	L.bit(F, "box", Vector3(134, 4.6, 66.5), WARM, Vector3(6, 0.08, 0.5), 0.0, 1.2, WARM)
	# the map wall (west), bookcases (east), a sideboard with decanters
	L.bit(F, "box", Vector3(116.4, 3.0, 73), Color(0.25, 0.3, 0.26), Vector3(0.06, 3.6, 24))
	L.bit(F, "box", Vector3(116.45, 3.0, 73), Color(0.82, 0.78, 0.62), Vector3(0.05, 3.2, 22.6))
	for z in range(64, 84, 4):
		L.bit(F, "box", Vector3(116.5, 3.0, z), Color(0.45, 0.4, 0.3), Vector3(0.03, 2.6, 0.08))
	for z in [60.5, 70.0, 79.5]:
		k("bookcaseClosedWide", 150.4, z + 3.0, -PI * 0.5, 2.0)
	slab(118, 86.2, 124, 88.9, 1.0, WOOD_DK)
	for x in [119.5, 121.0, 122.5]:
		model("Bottle_1", x, 87.5, 0.0, 0.9, Color(0.8, 0.55, 0.25), 1.0)
	k("pottedPlant", 148.5, 87.5, 0.0, 2.6)
	light(134.0, 4.5, 72.0, WARM, 1.6, 20.0)
	folk("soldier", 134.0, 82.2, PI, SIT, 3.0, 0.06)  # the general at his desk
	folk("soldier", 133.0, 70.2, PI, WORK, ADMIRE, 0.0)  # an officer over the map
	folk("soldier", 146.6, 53.4, 0.0, STILL, 0.0)  # his guard, outside the door in the corridor


# ---- the staff changing room (x 162–200, z -10..30): lockers, benches, the uniform wardrobe
func _changing() -> void:
	for z0 in [2.0, 12.0]:
		slab(166, z0, 180, z0 + 1.6, 2.2, Color(0.45, 0.5, 0.56))
		slab(166, z0 + 1.6, 180, z0 + 3.2, 2.2, Color(0.5, 0.55, 0.6))
		for x in range(166, 180, 1):
			L.bit(F, "box", Vector3(x + 0.5, 1.5, z0 - 0.03), STEEL_DK, Vector3(0.05, 0.08, 0.04))
			L.bit(F, "box", Vector3(x + 0.5, 1.5, z0 + 3.23), STEEL_DK, Vector3(0.05, 0.08, 0.04))
		slab(167, z0 + 4.4, 179, z0 + 5.2, 0.5, WOOD)
	slab(186.5, 10.6, 189.5, 13.4, 3.4, Color(0.36, 0.22, 0.12))  # the uniform wardrobe
	L.bit(F, "box", Vector3(186.47, 1.8, 12.0), GOLD, Vector3(0.04, 0.3, 0.1))
	slab(198.3, -8, 198.95, 6, 2.6, Color(0.7, 0.82, 0.9))  # mirrors
	slab(197.3, -8, 198.3, 6, 0.9, Color(0.8, 0.8, 0.8))  # the counter under them
	slab(180, 26.0, 184, 28.6, 1.1, Color(0.85, 0.87, 0.9))  # the linen trolley, south of the spot
	for x in [180.8, 182.0, 183.2]:
		L.bit(F, "box", Vector3(x, 1.3, 27.3), WHITE, Vector3(1.0, 0.3, 2.2))
	k("coatRackStanding", 192.0, 20.0, 0.0, 2.2)
	L.bit(F, "box", Vector3(181, 6.6, 8), COOL, Vector3(6, 0.08, 0.6), 0.0, 1.2, COOL)
	light(181.0, 5.0, 10.0, COOL, 1.0, 16.0)
	folk("footman", 172.0, 16.9, 0.0, SIT, 0.0, 0.5)  # on the bench, facing his locker
	folk("maid", 176.0, 9.6, PI, WORK, REACH, 0.0)
	folk("waiter", 196.3, 0.0, -PI * 0.5, WORK, ADMIRE, 0.0)


# ---- the housekeeper's office (x 162–200, z 30–60): the desk, the key cabinet, filing
func _housekeeper() -> void:
	slab(172, 40, 184, 43.4, 0.82, WOOD)
	k("computerScreen", 178.0, 41.2, PI, 1.6, 0.82)
	k("chairDesk", 178.0, 44.8, 0.0, 2.0)
	folk("maid", 178.0, 45.0, 0.0, SIT, 3.0, 0.06)
	# the key cabinet: a steel board on a stand, hooks and keys, the spot in front of it
	slab(191.0, 52.0, 197.0, 53.0, 2.4, Color(0.4, 0.42, 0.44))
	for x in range(191, 197, 1):
		for y in [1.2, 1.6, 2.0]:
			L.bit(F, "box", Vector3(x + 0.5, y, 51.95), GOLD, Vector3(0.08, 0.16, 0.04))
	for z in [33.0, 37.0]:
		slab(163.0, z, 165.4, z + 3.0, 1.6, STEEL_DK)
	L.bit(F, "box", Vector3(190, 0.11, 38), Color(0.6, 0.25, 0.28), Vector3(5, 0.02, 5))
	k("loungeSofa", 190.0, 39.5, 0.0, 1.8)
	k("lampSquareFloor", 193.0, 36.0, 0.0, 2.2)
	lamp(193.0, 3.0, 36.0)
	lamp(181.5, 1.5, 40.6)
	light(182.0, 4.0, 44.0, WARM, 1.1, 16.0)


# ---- the laundry and plant room (x 162–200, z 60–90): machines, the boiler, the fuse box
func _laundry() -> void:
	for x in range(165, 190, 4):
		slab(x, 61, x + 3.2, 64, 1.8, Color(0.9, 0.91, 0.92))
		L.bit(F, "cyl", Vector3(x + 1.6, 1.0, 64.03), Color(0.35, 0.45, 0.55), Vector3(1.4, 0.04, 1.4), PI * 0.5)
	slab(166, 76, 180, 80, 0.95, Color(0.6, 0.55, 0.48))
	for x in [168.0, 171.0, 174.0, 177.0]:
		L.bit(F, "box", Vector3(x, 1.08, 78.0), [WHITE, Color(0.7, 0.8, 0.95), Color(0.95, 0.85, 0.7)][int(x) % 3], Vector3(1.6, 0.25, 1.4))
	ch._cy(F, 3.2, 4.4, Vector3(192, 2.2, 84), ch._mat(Color(0.55, 0.57, 0.6), 0.5, 0.6), 16)
	L.bit(F, "box", Vector3(192, 1.0, 80.7), Color(1.0, 0.4, 0.1), Vector3(0.8, 0.3, 0.05), 0.0, 3.0, Color(1.0, 0.4, 0.1))
	L.bit(F, "box", Vector3(198.8, 1.8, 75.0), Color(0.3, 0.32, 0.3), Vector3(0.3, 1.6, 1.6))  # the fuse box
	L.bit(F, "box", Vector3(198.62, 2.2, 75.0), Color(1.0, 0.25, 0.2), Vector3(0.05, 0.12, 0.12), 0.0, 3.0, Color(1.0, 0.25, 0.2))
	L.bit(F, "box", Vector3(172, 0.11, 72), Color(0.25, 0.25, 0.27), Vector3(2.0, 0.03, 2.0))  # the vent hatch
	L.bit(F, "box", Vector3(181, 6.6, 70), COOL, Vector3(8, 0.08, 0.5), 0.0, 1.2, COOL)
	light(178.0, 4.5, 72.0, COOL, 1.0, 16.0)
	folk("maid", 170.0, 81.6, PI, WORK, SWEEP, 0.0)
	folk("maid", 174.0, 74.4, PI, WORK, SCRUB, 0.0)
	route("maid", [[168.0, 66.0, 4.0, BEND], [176.0, 66.0, 0.0, IDLE], [186.0, 66.0, 4.0, BEND, true]], 0.9)


# ---- the corridors: notice boards, the bell board, lights, people going about
func _corridors() -> void:
	L.bit(F, "box", Vector3(161.6, 2.2, 52.3), Color(0.35, 0.25, 0.15), Vector3(0.1, 1.6, 4.6))
	for i in 12:
		L.bit(F, "ball", Vector3(161.5, 1.7 + (i / 4) * 0.45, 50.6 + (i % 4) * 1.1), Color(1.0, 0.7, 0.3), Vector3.ONE * 0.18, 0.0, 1.2 if i % 5 == 0 else 0.0, Color(1.0, 0.6, 0.2))
	L.bit(F, "box", Vector3(90.0, 2.2, 55.7), Color(0.7, 0.6, 0.45), Vector3(4.0, 1.4, 0.05))
	for x in [70.0, 90.0, 110.0, 130.0, 145.0]:
		L.bit(F, "box", Vector3(x, 6.6, 52.0), WARM, Vector3(3.0, 0.08, 0.5), 0.0, 1.2, WARM)
	for z in [0.0, 20.0, 40.0, 70.0, 84.0]:
		L.bit(F, "box", Vector3(157.0, 6.6, z), WARM, Vector3(0.5, 0.08, 3.0), 0.0, 1.2, WARM)
	light(110.0, 4.0, 52.0, WARM, 0.9, 30.0)
	light(157.0, 4.0, 40.0, WARM, 0.9, 30.0)
	# people going about: through the doors, never through a wall
	route("footman", [[157.0, 86.0, 2.0, IDLE], [157.0, 52.0, 0.0, IDLE], [157.0, 16.0, 0.0, IDLE], [170.0, 16.0, 3.0, REACH, true]], 1.1)
	route("maid", [[157.0, 86.0, 2.0, IDLE], [157.0, 46.0, 0.0, IDLE], [168.0, 46.0, 3.0, IDLE]], 1.0)
	route("porter", [[157.0, 86.0, 3.0, IDLE, true], [157.0, 52.0, 0.0, IDLE], [110.5, 52.0, 0.0, IDLE], [110.5, 44.0, 3.0, REACH]], 1.0, true)
	route("waiter", [[66.0, 52.0, 2.0, IDLE], [82.5, 52.0, 0.0, IDLE], [82.5, 44.0, 2.0, REACH]], 1.3)
	route("maid", [[78.0, 52.0, 2.0, IDLE], [78.0, 60.0, 2.0, IDLE], [70.0, 69.0, 3.0, REACH]], 1.0)
	route("cook", [[124.0, 52.0, 2.0, IDLE], [142.0, 52.0, 0.0, IDLE], [157.0, 52.0, 0.0, IDLE], [157.0, 25.5, 0.0, IDLE], [150.0, 25.5, 0.0, IDLE], [147.0, 27.5, 3.0, WRITE]], 1.0)


# =====================================================================================
# The staff wing's second layer: what each room's people keep within reach. Everything stands
# against a wall or belongs to a furniture group; doors, routes and the gameplay spots stay clear.
# =====================================================================================

func _east_details() -> void:
	# ---- kitchen: the pastry bench, a pan rail over the prep island, plate shelves over the
	# sinks, speed racks by the fridges, the ticket rail at the pass, a bin, an extinguisher
	slab(99, 39.4, 106, 41.4, 0.95, STEEL_DK)
	slab(98.9, 39.3, 106.1, 41.5, 0.06, STEEL, 0.95)
	L.bit(F, "box", Vector3(101.0, 1.03, 40.4), Color(0.92, 0.9, 0.84), Vector3(1.6, 0.04, 1.2))  # rolled-out pastry
	L.bit(F, "cyl", Vector3(103.2, 1.1, 40.4), Color(0.82, 0.68, 0.48), Vector3(0.14, 0.9, 0.14), 0.0)  # rolling pin
	for x in [104.4, 105.3]:
		L.bit(F, "cyl", Vector3(x, 1.12, 40.2), WHITE, Vector3(0.6, 0.3, 0.6))  # mixing bowls
	folk("cook", 101.2, 38.2, PI, WORK, STIR)
	L.bit(F, "box", Vector3(109, 2.7, 34.0), STEEL, Vector3(14.0, 0.06, 0.06))
	for x in range(103, 116, 2):
		L.bit(F, "cyl", Vector3(x + 0.5, 2.45, 34.0), STEEL_DK, Vector3(0.04, 0.5, 0.04))
		L.bit(F, "cyl", Vector3(x + 0.5, 2.15, 34.0), [STEEL, Color(0.7, 0.4, 0.25)][x % 2], Vector3(0.5, 0.08, 0.5))
	for x0 in [97.4, 114.6]:
		var x1: float = x0 + (8.8 if x0 < 100.0 else 6.2)
		for y in [2.55, 3.15]:
			L.bit(F, "box", Vector3((x0 + x1) * 0.5, y, 47.5), STEEL, Vector3(x1 - x0, 0.04, 0.4))
			for i in int((x1 - x0) / 0.9):
				L.bit(F, "cyl", Vector3(x0 + 0.4 + i * 0.9, y + 0.12, 47.5), WHITE, Vector3(0.36, 0.2, 0.36))
	for z in [36.1, 37.5]:
		box(124.9, z, Vector3(1.0, 2.0, 0.12), STEEL)
	for y in [0.4, 0.8, 1.2, 1.6]:
		L.bit(F, "box", Vector3(124.9, y, 36.8), STEEL_DK, Vector3(0.9, 0.04, 1.3))
	L.bit(F, "box", Vector3(96.35, 2.95, 33.0), STEEL, Vector3(0.05, 0.06, 16.0))  # the ticket rail
	for z in range(26, 41, 2):
		L.bit(F, "box", Vector3(96.4, 2.75, z + 0.3), WHITE, Vector3(0.02, 0.35, 0.22))
	k("trashcan", 122.3, 46.5, 0.0, 2.0)
	_extinguisher(114.0, 47.55, PI)
	# ---- servery: the coffee station and the ice machine on the south wall, folded tray stands
	# by the racks, the evening's orders on a board
	slab(63.0, 46.0, 75.0, 47.6, 0.95, Color(0.5, 0.36, 0.24))
	slab(62.9, 45.9, 75.1, 47.7, 0.06, Color(0.85, 0.82, 0.76), 0.95)
	k("kitchenCoffeeMachine", 65.0, 46.8, PI, 2.0, 1.01)
	k("kitchenCoffeeMachine", 67.4, 46.8, PI, 2.0, 1.01)
	for i in 8:
		L.bit(F, "cyl", Vector3(69.4 + (i % 4) * 0.5, 1.1 + (i / 4) * 0.12, 46.6 + (i / 4) * 0.4), WHITE, Vector3(0.3, 0.12, 0.3))
	L.bit(F, "cyl", Vector3(73.6, 1.3, 46.8), STEEL, Vector3(0.7, 0.6, 0.7))  # the milk urn
	L.bit(F, "box", Vector3(69.0, 2.9, 47.68), Color(0.12, 0.13, 0.12), Vector3(6.0, 1.6, 0.05))
	for i in 5:
		L.bit(F, "box", Vector3(67.0 + (i % 3) * 2.0, 3.3 - (i / 3) * 0.6, 47.64), WHITE, Vector3(1.4, 0.05, 0.02))
	slab(86.4, 46.0, 89.6, 47.7, 1.7, Color(0.85, 0.87, 0.9))  # the ice machine
	L.bit(F, "box", Vector3(88.0, 1.25, 45.97), Color(0.6, 0.85, 1.0), Vector3(1.2, 0.3, 0.04), 0.0, 1.2, Color(0.5, 0.8, 1.0))
	for x in [86.2, 87.4]:
		box(x, 19.6, Vector3(0.9, 0.95, 0.5), Color(0.35, 0.25, 0.16))
		L.bit(F, "cyl", Vector3(x, 1.0, 19.6), Color(0.75, 0.75, 0.78), Vector3(0.9, 0.04, 0.9))
	# ---- quarters: a nightstand between the bunks, a suitcase at each end, the TV corner
	for x in [133.3, 139.3, 145.3]:
		for z in [-8.4, 16.7]:
			box(x, z, Vector3(1.0, 0.8, 0.9), WOOD_DK)
			model("Mug" if int(x) % 2 == 0 else "Book_Stack_1", x, z, 0.0, 0.8, Color.WHITE, 0.8)
	for z in [-7.0, 15.0]:
		box(127.0, z, Vector3(0.5, 0.8, 1.1), [Color(0.55, 0.3, 0.2), Color(0.25, 0.35, 0.5)][int(absf(z)) % 2])
	slab(147.2, 7.6, 149.8, 8.4, 0.7, WOOD_DK)
	L.bit(F, "box", Vector3(148.5, 1.4, 8.0), Color(0.08, 0.08, 0.1), Vector3(2.2, 1.3, 0.08))
	L.bit(F, "box", Vector3(148.5, 1.4, 8.05), Color(0.35, 0.55, 0.8), Vector3(2.0, 1.1, 0.02), 0.0, 0.8, Color(0.3, 0.5, 0.8))
	k("loungeSofa", 148.5, 12.4, PI, 1.6)
	folk("porter", 148.0, 12.2, 0.0, SIT, 0.0, 0.17)
	# ---- canteen: a TV and a sofa in the east corner, a drinks fridge and a water cooler by the
	# door, the rota board, coats on hooks, two plants
	L.bit(F, "box", Vector3(95.65, 2.4, 80.0), Color(0.08, 0.08, 0.1), Vector3(0.08, 1.4, 2.4))
	L.bit(F, "box", Vector3(95.6, 2.4, 80.0), Color(0.4, 0.6, 0.35), Vector3(0.02, 1.2, 2.2), 0.0, 0.8, Color(0.3, 0.55, 0.3))
	k("loungeSofa", 92.2, 80.0, PI * 0.5, 1.8)
	folk("cook", 92.5, 79.4, -PI * 0.5, SIT, 0.0, 0.17)
	folk("footman", 92.5, 80.8, -PI * 0.5, SIT, 2.0, 0.17)
	slab(64.2, 56.3, 66.4, 57.7, 2.4, STEEL)  # the drinks fridge
	L.bit(F, "box", Vector3(65.3, 1.3, 57.73), Color(0.7, 0.9, 1.0), Vector3(1.8, 1.9, 0.03), 0.0, 0.6, Color(0.5, 0.7, 0.8))
	for i in 12:
		L.bit(F, "cyl", Vector3(64.6 + (i % 4) * 0.45, 0.7 + (i / 4) * 0.55, 57.6), [Color(0.9, 0.3, 0.2), Color(0.3, 0.7, 0.3), Color(0.95, 0.8, 0.3)][i % 3], Vector3(0.18, 0.4, 0.18))
	_water_cooler(68.2, 57.0)
	L.bit(F, "box", Vector3(87.0, 2.4, 56.3), Color(0.6, 0.45, 0.3), Vector3(6.0, 2.0, 0.05))
	for i in 9:
		L.bit(F, "box", Vector3(84.8 + (i % 5) * 1.1, 2.0 + (i / 5) * 0.8, 56.35), [WHITE, Color(1.0, 0.95, 0.6), Color(0.7, 0.85, 1.0)][i % 3], Vector3(0.7, 0.55, 0.02))
	L.bit(F, "box", Vector3(73.0, 2.3, 56.32), WOOD_DK, Vector3(4.0, 0.12, 0.08))
	for i in 5:
		L.bit(F, "box", Vector3(71.4 + i * 0.8, 1.7, 56.5), [Color(0.2, 0.2, 0.25), Color(0.5, 0.15, 0.15), Color(0.85, 0.85, 0.82)][i % 3], Vector3(0.5, 1.1, 0.14))
	for p in [Vector2(94.4, 57.6), Vector2(94.4, 88.4)]:
		k("pottedPlant", p.x, p.y, 0.0, 2.4)
	# ---- the general's office: the medal cabinet, a globe, a seating group, filing
	slab(117.0, 56.4, 122.0, 57.6, 2.2, Color(0.3, 0.18, 0.1))
	L.bit(F, "box", Vector3(119.5, 1.3, 57.63), Color(0.7, 0.85, 0.92), Vector3(4.6, 1.6, 0.03), 0.0, 0.4, Color(0.3, 0.4, 0.45))
	for i in 10:
		L.bit(F, "ball", Vector3(117.8 + (i % 5) * 0.85, 0.9 + (i / 5) * 0.7, 57.5), GOLD, Vector3(0.2, 0.2, 0.05), 0.0, 0.4, GOLD)
	L.bit(F, "cyl", Vector3(121.0, 0.5, 80.0), WOOD_DK, Vector3(0.6, 1.0, 0.6))
	L.bit(F, "ball", Vector3(121.0, 1.5, 80.0), Color(0.3, 0.5, 0.65), Vector3(1.0, 1.0, 1.0))
	L.bit(F, "ring", Vector3(121.0, 1.5, 80.0), GOLD, Vector3(1.15, 0.06, 1.15), 0.4)
	k("loungeSofa", 148.0, 67.5, -PI * 0.5, 1.8)
	L.bit(F, "box", Vector3(145.6, 0.25, 67.5), Color(0.25, 0.15, 0.08), Vector3(1.4, 0.5, 2.4))
	model("Vase_2", 145.6, 67.5, 0.0, 0.7, Color(0.85, 0.8, 0.6), 0.5)
	for x in [143.6, 145.4]:
		slab(x, 87.6, x + 1.6, 88.9, 1.4, Color(0.4, 0.4, 0.38))
	# ---- anteroom: a low table of papers by the waiting chairs, a water cooler, filing behind the aide
	slab(99.6, 75.6, 100.8, 80.4, 0.45, WOOD_DK)
	for z in [76.4, 78.0, 79.6]:
		L.bit(F, "box", Vector3(100.2, 0.48, z), [Color(0.9, 0.3, 0.3), WHITE, Color(0.3, 0.5, 0.8)][int(z) % 3], Vector3(0.6, 0.03, 0.8), 0.2)
	_water_cooler(114.6, 80.0)
	for x in [101.0, 103.0, 107.0, 109.0]:
		slab(x, 70.6, x + 1.6, 71.8, 1.4, Color(0.4, 0.4, 0.38))
	# ---- changing room: lockers along the north wall, stools at the mirrors, a rail of jackets
	slab(166.0, -9.7, 195.0, -8.5, 2.2, Color(0.45, 0.5, 0.56))
	for x in range(166, 195, 1):
		L.bit(F, "box", Vector3(x + 0.5, 1.5, -8.47), STEEL_DK, Vector3(0.05, 0.08, 0.04))
	for z in [-5.0, 4.0]:
		model("Stool", 196.4, z, 0.0, 1.0, Color(0.6, 0.45, 0.3))
	L.bit(F, "box", Vector3(198.4, 2.3, 15.0), STEEL, Vector3(0.06, 0.06, 9.0))
	for i in 12:
		L.bit(F, "box", Vector3(198.2, 1.6, 10.9 + i * 0.75), [Color(0.12, 0.12, 0.14), WHITE, Color(0.55, 0.1, 0.12)][i % 3], Vector3(0.5, 1.3, 0.14))
	# ---- housekeeper: linen shelves on the north wall, the rota on the east wall, the
	# assistant's desk by the door, tea beside the sofa
	slab(168.0, 30.3, 186.0, 31.3, 2.4, Color(0.62, 0.5, 0.36))
	for x in range(168, 186, 1):
		for y in [0.6, 1.3, 2.0]:
			L.bit(F, "box", Vector3(x + 0.5, y, 31.35), [WHITE, Color(0.92, 0.88, 0.8), Color(0.8, 0.85, 0.95)][(x + int(y * 10)) % 3], Vector3(0.8, 0.4, 0.05))
	L.bit(F, "box", Vector3(198.9, 2.4, 45.0), WHITE, Vector3(0.05, 1.8, 6.0))
	for i in 18:
		L.bit(F, "box", Vector3(198.85, 1.8 + (i / 6) * 0.45, 42.6 + (i % 6) * 0.95), [Color(1.0, 0.6, 0.6), Color(0.6, 0.85, 0.6), Color(0.6, 0.75, 1.0)][i % 3], Vector3(0.02, 0.3, 0.7))
	slab(166.0, 52.2, 171.4, 54.0, 0.82, WOOD)
	k("laptop", 168.7, 53.0, PI, 1.4, 0.82)
	k("chairDesk", 168.7, 55.4, 0.0, 1.8)
	folk("maid", 168.7, 55.8, 0.0, SIT, 3.0, 0.06)
	L.bit(F, "cyl", Vector3(186.4, 0.35, 39.5), WOOD_DK, Vector3(1.0, 0.7, 1.0))
	model("Pot_1", 186.4, 39.5, 0.0, 0.5, WHITE, 0.7)
	# ---- laundry: ironing, sheets drying on the south wall, a cart, detergent shelves
	L.bit(F, "box", Vector3(184.5, 0.92, 75.0), Color(0.85, 0.88, 0.92), Vector3(2.4, 0.06, 0.8))
	for dx in [-0.8, 0.8]:
		box(184.5 + dx, 75.0, Vector3(0.12, 0.9, 0.6), STEEL_DK)
	L.bit(F, "box", Vector3(184.0, 1.05, 75.0), STEEL, Vector3(0.5, 0.18, 0.3))  # the iron
	folk("maid", 184.5, 76.2, 0.0, WORK, SCRUB, 0.0)
	for x in [166.0, 181.0]:
		box(x, 88.6, Vector3(0.12, 2.4, 0.12), STEEL_DK)
	L.bit(F, "box", Vector3(173.5, 2.4, 88.6), STEEL_DK, Vector3(15.0, 0.06, 0.06))
	for i in 6:
		L.bit(F, "box", Vector3(167.4 + i * 2.4, 1.7, 88.6), [WHITE, Color(0.92, 0.9, 0.84), Color(0.8, 0.88, 0.95)][i % 3], Vector3(2.0, 1.4, 0.04))
	slab(187.4, 67.6, 189.8, 69.6, 0.9, Color(0.75, 0.6, 0.45))
	L.bit(F, "box", Vector3(188.6, 1.0, 68.6), WHITE, Vector3(2.2, 0.3, 1.8))
	slab(162.3, 76.0, 163.3, 86.0, 2.2, Color(0.62, 0.62, 0.6))
	for z in range(76, 86, 1):
		for y in [0.6, 1.3, 2.0]:
			L.bit(F, "box", Vector3(163.45, y, z + 0.5), [Color(0.3, 0.55, 0.9), Color(0.95, 0.95, 0.95), Color(0.9, 0.5, 0.2)][(z + int(y * 10)) % 3], Vector3(0.25, 0.4, 0.3))
	# ---- the corridors: a bench and family photos, water and an extinguisher at the corner,
	# a parked trolley
	slab(92.0, 54.8, 96.0, 55.6, 0.5, WOOD)
	for x in [124.0, 127.0, 130.0, 133.0, 136.0]:
		L.bit(F, "box", Vector3(x, 2.4, 48.3), WOOD_DK, Vector3(1.2, 0.9, 0.05))
		L.bit(F, "box", Vector3(x, 2.4, 48.33), [Color(0.6, 0.55, 0.45), Color(0.45, 0.55, 0.6)][int(x) % 2], Vector3(1.0, 0.7, 0.02))
	_water_cooler(161.2, 34.0)
	_extinguisher(152.4, 12.0, PI * 0.5)
	slab(152.8, 29.6, 154.4, 32.4, 1.0, STEEL)
	for z in [30.2, 31.0, 31.8]:
		L.bit(F, "cyl", Vector3(153.6, 1.08, z), WHITE, Vector3(0.5, 0.12, 0.5))


func _water_cooler(x: float, z: float) -> void:
	box(x, z, Vector3(0.7, 1.1, 0.7), Color(0.9, 0.9, 0.9))
	L.bit(F, "cyl", Vector3(x, 1.45, z), Color(0.55, 0.8, 1.0), Vector3(0.55, 0.7, 0.55), 0.0, 0.3, Color(0.3, 0.5, 0.7))


## A red extinguisher on a bracket against a wall, its sign facing the room (yaw 0 faces +z).
func _extinguisher(x: float, z: float, yaw: float) -> void:
	L.bit(F, "cyl", Vector3(x, 1.0, z), Color(0.85, 0.08, 0.06), Vector3(0.26, 0.7, 0.26))
	L.bit(F, "box", Vector3(x, 1.42, z), Color(0.1, 0.1, 0.1), Vector3(0.12, 0.14, 0.12))
	sign_text("FIRE", x, 1.9, z, yaw, Color(0.85, 0.08, 0.06))
