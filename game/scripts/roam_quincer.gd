extends "res://scripts/roam.gd"
## Free roam in Quincer: Chapter 2's valley on a quiet day. The castle courtyard with its never-
## ending feast, the town and its market, the old battlefield, and the two camps Rivett left
## behind, where the soldiers nobody relieved are still following the timetable. Everything
## that isn't the land itself comes from roam.gd; this kingdom's tables are in
## roam_quincer_data.gd.

const TIN := Color(0.62, 0.65, 0.72)


## Stands in for every guard Chapter 2 would post.
class Nobody extends RefCounted:
	signal died(e)


## Chapter 2's own building code, run without its war: no ram, ox, ladders, fires, guards or jobs.
class Valley extends "res://scripts/chapter2.gd":
	func _ready() -> void:
		set_process(false)

	func _process(_d: float) -> void:
		pass

	func build() -> void:
		Perf.pbr = true
		Perf.lite = main.lite
		Perf.dry = true
		_make_areas()
		_build_valley()
		_build_castle()
		_build_camp()
		_build_tent()
		_clutter()
		siege.queue_free()
		gate_label.queue_free()
		courier.queue_free()
		clock_label.text = "6:15"
		for f in floors:
			Perf.merge_static(floors[f], 128.0, true)

	## Only the fields, the stables and what the armies left: the courtyard and the town are
	## dressed by hand below.
	func _clutter() -> void:
		preload("res://scripts/palace_life.gd").new(self).build_fill([
			["castle", Rect2(26, -24, 40, 76), 0.0, "veg", false],
			["castle", Rect2(-20, 26, 40, 28), 0.0, "stable", false],
			["castle", Rect2(-62, -100, 50, 66), 0.0, "road", false, 0.0, 0.22],
			["castle", Rect2(8, -100, 52, 66), 0.0, "road", false, 0.0, 0.22],
			["camp", Rect2(-62, -140, 56, 46), 0.0, "training", false, 0.0, 0.7],
			["tent", Rect2(23, -164, 34, 24), 0.0, "training", false, 0.0, 0.7],
		], [
			["castle", Vector2(0, -16), Vector2(0, -84), 7.0], ["castle", Vector2(-4, -86), Vector2(-34, -100), 5.0],
			["castle", Vector2(8, -86), Vector2(32, -140), 4.0], ["castle", Vector2(-40, -26), Vector2(40, -26), 4.0],
			["camp", Vector2(-34, -89), Vector2(-34, -130), 3.0], ["tent", Vector2(40, -137), Vector2(40, -160), 3.0],
		], [])

	func _build_ram() -> void:
		pass

	func _build_ox() -> void:
		pass

	func _build_ladder(_side: String, _x: float) -> void:
		pass

	func _build_town_fire() -> void:
		pass

	func _guard(_f: String, _local: Vector3, _rank: int, _yaw: float, _route := [], _kind := "melee"):
		return Nobody.new()

	func _named(e, _title: String, _c := Color.WHITE):
		return e

	func _spot(_id: String, _f: String, _local: Vector3, _verb: String, _text: String, _who: String, _secs: float, _ready_: Callable, _done: Callable, _col := Color.WHITE) -> void:
		pass

	func _glow(col: Color, energy := 3.0) -> StandardMaterial3D:
		if col.is_equal_approx(Color(1.0, 0.45, 0.12)):
			return Perf.mat(Color(0.9, 0.76, 0.42), 0.9)  # the haystacks aren't on fire any more
		return super(col, energy)

	func _light(f: String, pos: Vector3, col: Color, energy := 2.0, reach := 9.0) -> OmniLight3D:
		if col.is_equal_approx(Color(1.0, 0.55, 0.25)):
			return null
		return super(f, pos, col, energy, reach)


var valley


func kingdom() -> String:
	return "quincer"


func _lookouts() -> Array:
	return [Vector3(0, 3, 2), Vector3(-44, 3, 2), Vector3(0, 3, -50), Vector3(-34, 3, -108), Vector3(40, 3, -146)]


func _lamp_posts() -> Array:
	return [Vector3(-3.6, 2.4, -17.6), Vector3(3.6, 2.4, -17.6), Vector3(0, 2.6, 8.0), Vector3(-38, 2.6, 5), Vector3(-50, 2.6, 5), Vector3(-50, 2.6, -8)]


func _welcome() -> void:
	radio("KING ALDWYN", "SOFOSTAP! You're back! Sit! Eat! There's a small matter of some soldiers, but EAT first!", 5.0)
	radio("SHEEPY", "Notice board, by the gate. The king pays well. He pays in actual gold, not cheese. I checked.", 5.0)


func _build_land() -> void:
	land = Land.new(self)  # only for its materials
	valley = Valley.new()
	valley.main = main
	add_child(valley)
	valley.build()
	stairs[F] = Vector3(0, 0, -74)
	_dress_courtyard()
	_dress_town()
	_life()


const WOOD := Color(0.62, 0.44, 0.28)
const WOOD_DK := Color(0.42, 0.29, 0.18)
const STONE := Color(0.7, 0.66, 0.58)
const STONE_DK := Color(0.52, 0.48, 0.43)
const LEAF := Color(0.3, 0.5, 0.24)
const CHEESE := Color(0.98, 0.78, 0.3)
const CLOTH := [Color(0.85, 0.62, 0.25), Color(0.72, 0.22, 0.24), Color(0.95, 0.92, 0.84), Color(0.36, 0.5, 0.36)]


## The castle courtyard: the king's fountain in the middle of two lawns, a practice yard for the
## knights on the east side, the feast at the south end (Chapter 2's) and Snowy on the west.
func _dress_courtyard() -> void:
	var L := PalaceLife.new(self)
	var c := Vector3(0, 0, -5.0)
	L.bit(F, "cyl", c + Vector3(0, 0.3, 0), STONE, Vector3(4.2, 0.6, 4.2))
	L.bit(F, "cyl", c + Vector3(0, 0.57, 0), Color(0.32, 0.55, 0.68), Vector3(3.7, 0.06, 3.7), 0.0, 0.3)
	L.bit(F, "cyl", c + Vector3(0, 1.0, 0), STONE_DK, Vector3(0.5, 1.4, 0.5))
	L.bit(F, "cyl", c + Vector3(0, 1.7, 0), STONE, Vector3(1.7, 0.16, 1.7))
	L.bit(F, "ball", c + Vector3(0, 1.98, 0), CHEESE, Vector3(0.9, 0.5, 0.9), 0.0, 0.3)  # King Aldwyn chose the design himself: a cheese
	for k in 6:  # water running over the rim
		var a := k * TAU / 6.0
		L.bit(F, "cyl", c + Vector3(cos(a) * 0.82, 1.14, sin(a) * 0.82), Color(0.62, 0.8, 0.92), Vector3(0.07, 1.1, 0.07), 0.0, 0.4)
	land.block(Vector3(3.6, 0.7, 3.6), c + Vector3(0, 0.35, 0))
	# two lawns with a clipped hedge along the outside and a flower bed at each end
	for s in [-1.0, 1.0]:
		var g := Vector3(s * 7.4, 0, -5.0)
		_box(F, Vector3(5.6, 0.05, 9.6), g + Vector3(0, 0.05, 0), Perf.surface("grass", Color(0.44, 0.6, 0.3), 0.95), false)
		for q in [[Vector3(0, 0.07, -4.9), Vector3(5.9, 0.14, 0.22)], [Vector3(0, 0.07, 4.9), Vector3(5.9, 0.14, 0.22)], [Vector3(-2.9, 0.07, 0), Vector3(0.22, 0.14, 10.0)], [Vector3(2.9, 0.07, 0), Vector3(0.22, 0.14, 10.0)]]:
			L.bit(F, "box", g + q[0], STONE, q[1])
		L.bit(F, "box", g + Vector3(s * 2.3, 0.42, 0), LEAF, Vector3(0.7, 0.75, 8.6))
		land.block(Vector3(0.7, 0.8, 8.6), g + Vector3(s * 2.3, 0.4, 0))
		for z in [-4.1, 4.1]:
			for k in 7:
				var p := g + Vector3(-1.9 + k * 0.55 - s * 0.3, 0.1, z + (0.16 if k % 2 else -0.16))
				L.bit(F, "cyl", p + Vector3(0, 0.12, 0), LEAF, Vector3(0.04, 0.26, 0.04))
				L.bit(F, "ball", p + Vector3(0, 0.29, 0), [Color(0.95, 0.75, 0.25), Color(0.85, 0.28, 0.3), Color(0.98, 0.95, 0.88)][k % 3], Vector3(0.18, 0.13, 0.18))
	# the practice yard: sand underfoot, three dummies, a rack and a bench to sit and be told off on
	var y := Vector3(15.4, 0, -10.4)
	_box(F, Vector3(6.4, 0.05, 6.4), y + Vector3(0, 0.05, 0), Perf.surface("sand", Color(0.86, 0.74, 0.52), 0.95), false)
	for k in 3:
		L.model(F, "Dummy", y + Vector3(-1.9 + k * 1.9, 0.06, -1.6), 0.0, 0.8)
		land.block(Vector3(0.7, 1.6, 0.5), y + Vector3(-1.9 + k * 1.9, 0.8, -1.6))
	L.model(F, "WeaponStand", y + Vector3(2.8, 0.05, 1.0), -PI * 0.5, 1.0, WOOD)
	L.model(F, "Bench", y + Vector3(-1.6, 0.05, 2.7), PI, 0.8, WOOD)
	L.folk(F, "soldier", y + Vector3(-1.9, 0.05, -0.4), 0.0, L.WORK, L.CHOP)
	L.folk(F, "soldier", y + Vector3(1.9, 0.05, -0.4), 0.0, L.WORK, L.CHOP)
	# round the feast: barrels of cider, the cook's pot over its fire
	L.model(F, "Cauldron", Vector3(-9.4, 0.1, 13.6), 0.0, 1.5)
	L.bit(F, "ball", Vector3(-9.4, 0.15, 13.6), Color(1.0, 0.5, 0.15), Vector3(0.8, 0.3, 0.8), 0.0, 2.5)
	land.block(Vector3(1.3, 1.2, 1.3), Vector3(-9.4, 0.6, 13.6))
	for k in 3:
		L.model(F, "Barrel", Vector3(9.6 + k * 1.0, 0, 14.4), k * 0.7, 1.0, WOOD)
	land.block(Vector3(3.0, 1.1, 1.0), Vector3(10.6, 0.55, 14.4))
	# the feast has been going on for days: bunting from the hall to the walls
	_bunting(L, Vector3(-9, 5.6, 13.2), Vector3(-19, 5.2, 4.0), 13)
	_bunting(L, Vector3(9, 5.6, 13.2), Vector3(19, 5.2, 4.0), 13)
	L._flush()


func _bunting(L, a: Vector3, b: Vector3, n: int) -> void:
	var yaw := atan2(-(b.z - a.z), b.x - a.x)
	for k in n:
		var t := (k + 0.5) / n
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.7, 0)
		L.bit(F, "cone", p, CLOTH[k % CLOTH.size()], Vector3(0.4, 0.5, 0.05), yaw, 0.0, Color.BLACK, PI)


## Quincer town: cobbled lanes between the rows of houses, and the cheese market in the shade of
## the castle wall, which is the only reason anybody built a town here.
func _dress_town() -> void:
	var L := PalaceLife.new(self)
	var cob := Perf.surface("cobble", Color(0.7, 0.65, 0.57), 0.9)
	for z in [12.5, 1.5, -9.5]:
		_box(F, Vector3(45.0, 0.04, 3.4), Vector3(-46.0, 0.021, z), cob, false)
	for x in [-24.6, -68.6]:
		_box(F, Vector3(3.6, 0.04, 36.0), Vector3(x, 0.024, 0.5), cob, false)
	_box(F, Vector3(26.0, 0.04, 3.4), Vector3(-13.6, 0.018, -25.4), cob, false)  # round to the castle gate
	_box(F, Vector3(3.6, 0.04, 9.0), Vector3(-24.6, 0.027, -21.6), cob, false)
	# four stalls in a row, each with its own trade
	var trades := [["cheese", 9.6], ["apples", 5.6], ["cheese", -2.6], ["pots", -6.6]]
	for t in trades:
		var p := Vector3(-22.0, 0, t[1])
		L.model(F, "Stall_Empty", p, -PI * 0.5, 1.0, WOOD)
		land.block(Vector3(1.0, 2.0, 1.9), p + Vector3(0, 1.0, 0))
		match t[0]:
			"cheese":
				for k in 5:
					L.bit(F, "cyl", p + Vector3(-0.1 + (k % 2) * 0.12, 1.0 + (k / 3) * 0.2, -0.6 + (k % 3) * 0.6), CHEESE.darkened(0.12 * (k % 3)), Vector3(0.46, 0.18, 0.46))
				L.bit(F, "cyl", p + Vector3(-0.9, 0.42, 1.2), CHEESE, Vector3(0.84, 0.24, 0.84), 0.0, 0.0, Color.BLACK, PI * 0.5)  # the prize cheese, on its edge
			"apples":
				L.model(F, "FarmCrate_Apple", p + Vector3(-0.05, 0.9, -0.4), PI * 0.5)
				L.model(F, "FarmCrate_Carrot", p + Vector3(-0.05, 0.9, 0.45), PI * 0.5)
				L.model(F, "Barrel_Apples", p + Vector3(-0.2, 0, 1.7), 0.0, 1.0, WOOD)
			_:
				for k in 4:
					L.model(F, ["Vase_2", "Pot_1", "Vase_4", "Pot_1"][k], p + Vector3(-0.05, 0.92, -0.65 + k * 0.42), k * 0.8, 0.7)
		L.folk(F, "towns" if t[1] > 0.0 else "towna", p + Vector3(-1.5, 0, -0.2), -PI * 0.5, L.CHAT)
	# washing lines and bunting across the lanes
	for q in [[-37.0, 1.5], [-55.0, 12.5], [-46.0, -9.5]]:
		_bunting(L, Vector3(q[0], 4.6, q[1] - 2.8), Vector3(q[0] + 1.2, 4.6, q[1] + 2.8), 9)
	# firewood and flower tubs by the doors, at the ends of the rows where nobody trips on them
	for p in [Vector3(-27.0, 0, 9.4), Vector3(-27.0, 0, -6.4), Vector3(-66.4, 0, 9.6), Vector3(-66.4, 0, -1.0)]:
		L.bit(F, "cyl", p + Vector3(0, 0.22, 0), WOOD_DK, Vector3(0.8, 0.44, 0.8))
		for k in 5:
			L.bit(F, "ball", p + Vector3(cos(k * 1.26) * 0.22, 0.52, sin(k * 1.26) * 0.22), [Color(0.95, 0.5, 0.6), Color(0.98, 0.85, 0.4)][k % 2], Vector3(0.22, 0.18, 0.22))
		land.block(Vector3(0.8, 0.6, 0.8), p + Vector3(0, 0.3, 0))
	L._flush()


## People at peace: the feast, the guard on the walls, market day in the town.
func _life() -> void:
	var L := PalaceLife.new(self)
	# the feast: guests along both tables, the cook and two waiters
	for z in [4.6, 6.4, 8.2, 9.8]:
		L.folk(F, "towns", Vector3(-5.2, 0, z), -PI * 0.5, L.SIT, 4.0)
		L.folk(F, "towna", Vector3(5.2, 0, z), PI * 0.5, L.SIT, 4.0)
	L.folk(F, "cook", Vector3(-9.4, 0, 12.6), 0.0, L.WORK, L.STIR)
	L.walker(F, ["waiter"], Vector3(-2.0, 0, 7.0), 0.0, 6.0, 1.0)
	L.folk(F, "jester", Vector3(0.4, 0, 3.0), PI, L.HOP)
	L.folk(F, "musician", Vector3(8.6, 0, 11.6), 0.9, L.CHAT)
	# market day: shoppers down the middle street, children in the back lane
	L.cluster(F, ["towna", "towns"], Vector3(-42.0, 0, 3.4), 3, 1.0)
	L.cluster(F, ["towns", "kid"], Vector3(-54.0, 0, 2.6), 3, 1.0)
	L.walker(F, ["towna"], Vector3(-47.0, 0, 0.6), PI * 0.5, 30.0, 0.9)
	L.walker(F, ["porter"], Vector3(-45.0, 0, 12.4), PI * 0.5, 26.0, 1.1)
	L.walker(F, ["towns"], Vector3(-46.0, 0, -9.6), PI * 0.5, 26.0, 1.0)
	for k in 4:
		L.folk(F, "kid", Vector3(-62.0 + cos(k * 1.6) * 2.0, 0, 6.6 + sin(k * 1.6) * 1.8), k * 1.6, L.WANDER, 1.8)
	L.folk(F, "dog", Vector3(-59.0, 0, 5.0), 0.5, L.WANDER, 2.4)
	# the king's fields
	for q in [Vector3(34.0, 0, -6.0), Vector3(44.0, 0, 10.0), Vector3(54.0, 0, 26.0)]:
		L.folk(F, "gardener", q, q.z * 0.2, L.WORK, L.BEND)
	L.folk(F, "horse", Vector3(24.8, 0, 44.0), 1.2, L.WORK, L.GRAZE)
	# clearing up the battlefield
	L.folk(F, "gardener", Vector3(-16.0, 0, -30.0), 0.0, L.WORK, L.CHOP)
	L.walker(F, ["porter"], Vector3(-2.2, 0, -40.0), 0.0, 24.0, 1.0)
	L._flush()


## The notice board: Glenwood has one on its green, Quincer's stands inside the gate.
func _brew_corner() -> void:
	super()
	var wood: Material = land.m("planks")
	var b := BOARD + Vector3(0, 0, -1.0)
	for x in [-1.0, 1.0]:
		_cyl(F, 0.08, 0.1, 2.3, b + Vector3(x, 1.15, 0), wood, 8, false)
	_box(F, Vector3(2.4, 1.3, 0.12), b + Vector3(0, 1.45, 0), wood)
	_box(F, Vector3(2.7, 0.12, 0.5), b + Vector3(0, 2.3, 0), wood, false)
	var i := 0
	for q in [Vector3(-0.75, 1.6, 0), Vector3(-0.1, 1.35, 0), Vector3(0.6, 1.62, 0), Vector3(0.75, 1.1, 0), Vector3(-0.7, 1.08, 0)]:
		var p := _box(F, Vector3(0.42, 0.5, 0.02), b + q + Vector3(0, 0, 0.08), _mat(Color(0.95, 0.9, 0.76).darkened(0.05 * i)), false)
		p.rotation.z = [0.06, -0.08, 0.03, -0.05, 0.1][i]
		i += 1


## The king talks too, from behind his dinner.
const KING := ["More gravy! No, not for me. For the TABLE. It looks hungry.", "A siege is no excuse for skipping pudding. I didn't.", "That Rivett. Punctual fellow. I've never trusted a punctual fellow.",
	"Have you tried the cheese? The town makes it. The town is mostly cheese, really.", "They took my spoon, you know. My GOLDEN spoon. I've been eating soup with a fork."]
var _king_line := 0


func _fixed_spots() -> void:
	super()
	_spot("king", F, Vector3(0, 0, 9.8), "KING ALDWYN", "Talk to the king", "", 0.2,
		func() -> bool: return not director.busy() and _near(Vector3(0, 0, 10), 9.0),
		func() -> void:
			radio("KING ALDWYN", KING[_king_line % KING.size()], 4.6, true)
			_king_line += 1
			_rearm_soon("king"), Color(1.0, 0.85, 0.35))


## Tinselnee's soldiers: silver felt and a steel helmet, as in Chapter 2.
func _dress(e) -> void:
	valley._dress(e)


func boss(at: Vector3):
	var e = _wilden(at, 2, "melee")
	e.max_hp = 300.0
	e.hp = 300.0
	e.stagger_max = 160.0
	e.windup_time = 1.1
	e.damage = 24.0
	e.speed *= 0.85
	e.model.scale *= 1.35
	_named(e, "SERGEANT OVERTIME", Color(0.85, 0.92, 1.0))
	return e


func boss_text() -> Array:
	return ["SERGEANT OVERTIME", "He's never late. Dodge early, then hit back"]


func _exit_tree() -> void:
	Perf.pbr = false
	Perf.dry = false
