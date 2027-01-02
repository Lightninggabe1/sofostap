class_name Manor
extends Node3D
## The inside of Glenwood castle (design/castles-plan.md). Gabriel's brief: a huge free-roam palace, modern and elegant and vintage at the same time,
## with a training hall, armoury, lounge, ballroom, canteen and more, the Girl Creatures Club in the North Turret, and one dormitory for everybody.
## It stands 200 m under the real palace, so the map agrees with the outside, and is built the first time somebody goes in.
## Positions are the plan's: metres east of the gate, metres north of the gate, metres up. Only rooms you can see through a doorway are drawn.

const F := "in"
const O := Vector3(0, -200, -149)
const ENTRY := Vector3(0, 0.1, -52.4)  # just inside the great doors
const UP := 9.0  # the first floor
const BEDS := Vector3(0, 18, -86)  # the middle of the dormitory, under the moon dome
const CLUB := Vector3(0, 25, -154)

const PALE := Color(0.87, 0.82, 0.72)
const MIST := Color(0.66, 0.73, 0.72)
const SAGE := Color(0.60, 0.67, 0.55)
const NIGHT := Color(0.20, 0.27, 0.42)
const BLUSH := Color(0.84, 0.66, 0.62)
const SAND := Color(0.80, 0.70, 0.54)
const INKY := Color(0.13, 0.20, 0.35)
const MOSSY := Color(0.17, 0.29, 0.22)
const RUST := Color(0.55, 0.26, 0.15)
const PLUM := Color(0.35, 0.18, 0.30)
const CEMENT := Color(0.84, 0.80, 0.72)

## id: [name, west, south, east, north, floor, ceiling, look]
static var ROOMS: Dictionary = {
	"moon": ["MOON HALL", -14, 50, 14, 70, 0.0, 15.5, {"wall": PALE, "tread": 6, "ground": CEMENT, "above": 1}],
	"five": ["HALL OF THE ORIGINAL FIVE", -34, 50, -14, 70, 0.0, 7.5, {"wall": MIST, "tread": 1, "ground": CEMENT, "accent": INKY}],
	"briefing": ["BRIEFING ROOM", -56, 50, -34, 70, 0.0, 7.5, {"wall": SAGE, "dado": 2, "tread": 3, "ground": SAND, "accent": INKY}],
	"armoury": ["ARMOURY", -80, 50, -56, 70, 0.0, 7.5, {"wall": Color(0.56, 0.58, 0.58), "tread": 1, "ground": Color(0.55, 0.55, 0.53), "accent": MOSSY}],
	"lounge": ["LOUNGE", 14, 50, 44, 70, 0.0, 7.5, {"wall": BLUSH, "paper": 1}],
	"library": ["LIBRARY", 44, 50, 80, 70, 0.0, 15.5, {"wall": SAGE, "tread": 3, "ground": SAND, "accent": MOSSY}],
	"south": ["SOUTH GALLERY", -80, 70, 80, 75, 0.0, 7.5, {"wall": PALE, "tread": 1, "ground": CEMENT}],
	"west": ["WEST GALLERY", -55, 75, -50, 115, 0.0, 7.5, {"wall": PALE, "tread": 1, "ground": CEMENT}],
	"east": ["EAST GALLERY", 50, 75, 55, 115, 0.0, 7.5, {"wall": PALE, "tread": 1, "ground": CEMENT}],
	"north": ["NORTH GALLERY", -80, 115, 80, 120, 0.0, 7.5, {"wall": PALE, "tread": 1, "ground": CEMENT}],
	"fountain": ["FOUNTAIN COURT", -50, 75, -14, 115, 0.0, 17.0, {"wall": SAND, "dado": 0, "tread": 4, "above": 2}],
	"carrot": ["CARROT COURT", 14, 75, 50, 115, 0.0, 17.0, {"wall": SAND, "dado": 0, "tread": 4, "above": 2}],
	"stair": ["GRAND STAIR", -14, 75, 14, 95, 0.0, 16.5, {"wall": PALE, "tread": 2, "ground": Color(0.80, 0.76, 0.68), "accent": Color(0.20, 0.21, 0.24)}],
	"throne": ["THRONE ROOM", -14, 95, 14, 115, 0.0, 15.5, {"wall": NIGHT, "paper": 1, "tread": 2, "ground": Color(0.80, 0.76, 0.68), "accent": INKY, "above": 1}],
	"training": ["TRAINING HALL", -80, 75, -55, 115, 0.0, 8.4, {"wall": MIST, "tread": 7}],
	"canteen": ["CANTEEN", 55, 75, 80, 115, 0.0, 8.4, {"wall": SAGE, "paper": 2, "tread": 5, "ground": CEMENT, "accent": MOSSY}],
	"bath": ["BATH HOUSE", -80, 120, -55, 145, 0.0, 7.5, {"wall": MIST, "dado": 3, "tread": 5, "ground": CEMENT, "accent": Color(0.18, 0.40, 0.42)}],
	"lab": ["POTION LABORATORY", -55, 120, -30, 145, 0.0, 7.5, {"wall": PALE, "dado": 3, "tread": 1, "ground": CEMENT, "accent": MOSSY}],
	"ball": ["BALLROOM", -30, 120, 30, 145, 0.0, 15.5, {"wall": PALE, "paper": 1, "ground": Color(0.72, 0.54, 0.36)}],
	"conserv": ["CONSERVATORY", 30, 120, 55, 145, 0.0, 7.5, {"wall": PALE, "dado": 0, "tread": 2, "ground": Color(0.80, 0.76, 0.68), "accent": MOSSY, "above": 2}],
	"kitchen": ["KITCHENS", 55, 120, 80, 145, 0.0, 7.5, {"wall": PALE, "dado": 3, "tread": 5, "ground": CEMENT, "accent": Color(0.24, 0.36, 0.33)}],
	# the first floor
	"south1": ["UPPER SOUTH GALLERY", -80, 70, 80, 75, UP, 15.5, {"wall": PALE, "tread": 0}],
	"west1": ["UPPER WEST GALLERY", -55, 75, -50, 115, UP, 15.5, {"wall": PALE, "tread": 0}],
	"east1": ["UPPER EAST GALLERY", 50, 75, 55, 115, UP, 15.5, {"wall": PALE, "tread": 0}],
	"north1": ["UPPER NORTH GALLERY", -80, 115, 80, 120, UP, 15.5, {"wall": PALE, "tread": 0}],
	"signals": ["SIGNALS ROOM", -80, 50, -56, 70, UP, 15.5, {"wall": MIST, "dado": 2, "tread": 3, "ground": SAND, "accent": MOSSY}],
	"map": ["MAP ROOM", -56, 50, -34, 70, UP, 15.5, {"wall": SAND, "tread": 0}],
	"dragon": ["DRAGON'S OFFICE", -34, 50, -14, 70, UP, 15.5, {"wall": Color(0.5, 0.3, 0.26), "dado": 2, "tread": 3, "ground": Color(0.80, 0.60, 0.34), "accent": RUST}],
	"games": ["GAMES ROOM", 14, 50, 44, 70, UP, 15.5, {"wall": MOSSY.lightened(0.28), "paper": 1, "tread": 0}],
	"cinema": ["CINEMA", -80, 75, -55, 115, UP, 17.0, {"wall": PLUM, "paper": 1, "tread": 3, "ground": Color(0.72, 0.52, 0.34), "accent": PLUM, "above": 1}],
	"music": ["MUSIC ROOM", 55, 75, 80, 115, UP, 15.5, {"wall": BLUSH, "paper": 2, "tread": 0}],
	"infirmary": ["INFIRMARY", -80, 120, -55, 145, UP, 15.5, {"wall": PALE, "dado": 3, "tread": 5, "ground": CEMENT, "accent": Color(0.42, 0.56, 0.56)}],
	"king": ["KING GABRIEL'S ROOMS", -55, 120, -30, 145, UP, 15.5, {"wall": NIGHT.lightened(0.15), "paper": 1, "tread": 3, "ground": SAND, "accent": INKY}],
	"yours": ["YOUR OWN ROOM", 30, 120, 55, 145, UP, 15.5, {"wall": SAND, "paper": 2, "tread": 0}],
	"queen": ["QUEEN HANNAH'S ROOMS", 55, 120, 80, 145, UP, 15.5, {"wall": BLUSH, "paper": 1, "tread": 3, "ground": Color(0.86, 0.78, 0.66), "accent": Color(0.50, 0.26, 0.30)}],
	# up in the domes
	"beds": ["THE DORMITORY", -19, 67, 19, 105, 18.0, 41.0, {"wall": NIGHT, "paper": 1, "tread": 0, "ground": Color(0.60, 0.44, 0.30), "above": 1}],
	"landing": ["CLUB LANDING", -5, 134, 5, 144.7, 25.0, 30.0, {"wall": BLUSH, "tread": 0}],
	"club": ["GIRL CREATURES CLUB", -9, 145, 9, 163, 25.0, 38.0, {"wall": Color(0.72, 0.50, 0.50), "paper": 1, "tread": 0, "ground": Color(0.66, 0.48, 0.32), "above": 1}],
}
const ROUND := {"beds": 19.0, "club": 9.0}

## [room, room, east, north, wall runs ("h" east-west, "v" north-south), kind]. Kinds: 3 and 5 metres of open doorway, "glass" (you see through it),
## "rail" (an opening with a balustrade, looking down into a tall room), "club" (the one that's locked).
const DOORS := [
	["moon", "south", 0, 70, "h", "5"], ["moon", "five", -14, 60, "v", "3"], ["moon", "lounge", 14, 60, "v", "3"],
	["south", "stair", 0, 75, "h", "5"], ["stair", "throne", -8, 95, "h", "3"], ["stair", "throne", 8, 95, "h", "3"], ["throne", "north", 0, 115, "h", "5"],
	["north", "ball", 0, 120, "h", "5"], ["north", "ball", -19, 120, "h", "3"], ["north", "ball", 19, 120, "h", "3"],
	["south", "armoury", -68, 70, "h", "3"], ["south", "briefing", -45, 70, "h", "3"], ["south", "five", -24, 70, "h", "3"], ["south", "lounge", 29, 70, "h", "5"], ["south", "library", 62, 70, "h", "5"],
	["armoury", "briefing", -56, 60, "v", "3"],
	["south", "west", -52.5, 75, "h", "3"], ["south", "east", 52.5, 75, "h", "3"], ["north", "west", -52.5, 115, "h", "3"], ["north", "east", 52.5, 115, "h", "3"],
	["west", "training", -55, 95, "v", "5"], ["east", "canteen", 55, 95, "v", "5"], ["south", "training", -67.5, 75, "h", "3"], ["north", "training", -67.5, 115, "h", "3"],
	["south", "canteen", 67.5, 75, "h", "3"], ["north", "canteen", 67.5, 115, "h", "3"],
	["north", "bath", -67.5, 120, "h", "3"], ["north", "lab", -42.5, 120, "h", "3"], ["north", "conserv", 42.5, 120, "h", "5"], ["north", "kitchen", 67.5, 120, "h", "3"],
	["west", "fountain", -50, 95, "v", "3"], ["east", "carrot", 50, 95, "v", "3"], ["south", "fountain", -32, 75, "h", "3"], ["south", "carrot", 32, 75, "h", "3"],
	["north", "fountain", -32, 115, "h", "3"], ["north", "carrot", 32, 115, "h", "3"], ["ball", "conserv", 30, 132.5, "v", "3"], ["ball", "lab", -30, 132.5, "v", "3"],
	["south1", "stair", -11, 75, "h", "3"], ["south1", "stair", 11, 75, "h", "3"], ["south1", "moon", 0, 70, "h", "rail"], ["south1", "library", 62, 70, "h", "rail"],
	["south1", "west1", -52.5, 75, "h", "3"], ["south1", "east1", 52.5, 75, "h", "3"], ["north1", "west1", -52.5, 115, "h", "3"], ["north1", "east1", 52.5, 115, "h", "3"],
	["south1", "signals", -68, 70, "h", "3"], ["south1", "map", -45, 70, "h", "3"], ["south1", "dragon", -24, 70, "h", "3"], ["south1", "games", 29, 70, "h", "5"],
	["west1", "cinema", -55, 95, "v", "3"], ["east1", "music", 55, 95, "v", "3"], ["north1", "infirmary", -67.5, 120, "h", "3"], ["north1", "king", -42.5, 120, "h", "3"],
	["north1", "yours", 42.5, 120, "h", "3"], ["north1", "queen", 67.5, 120, "h", "3"], ["north1", "ball", 0, 120, "h", "rail"], ["north1", "ball", -18, 120, "h", "rail"], ["north1", "ball", 18, 120, "h", "rail"],
	["north1", "throne", 0, 115, "h", "rail"], ["landing", "club", 0, 145, "h", "club"],
]
const SIZES := {"3": [3.0, 4.2], "5": [5.0, 5.2], "rail": [5.0, 5.2], "glass": [3.6, 6.0], "club": [3.0, 4.2]}  # wide, high

const SOFT := ["chandelier", "crystal_chandelier", "tiered_chandelier", "hourglass", "pendant", "sconce2", "tablelamp", "drape_blue", "drape_cream", "drape_rust", "casing3", "casing5", "moonlamp", "bag"]
## Furniture is modelled a little small beside the toys, who stand 1.3 to 1.6 m tall: this much bigger, unless a line says otherwise.
const ROOMY := {"sofa_blue": 1.45, "sofa_moss": 1.45, "sofa_rust": 1.45, "tub_cream": 1.45, "tub_rust": 1.45, "tub_rose": 1.45, "coffee": 1.5, "sidet": 1.35, "arclamp": 1.5, "tablelamp": 1.35,
	"globe": 1.5, "gramophone": 1.5, "bust": 1.35, "bench2": 1.4, "palm": 1.45, "fern": 1.5, "desk2": 1.3, "hearth": 1.3, "piano": 1.35, "harp": 1.35, "sconce2": 1.5, "pendant": 1.5, "chandelier": 1.5,
	"dchair_moss": 1.25, "dchair_blue": 1.25, "longtable": 1.2, "readtable": 1.25, "radio": 1.3, "lounger": 1.3, "hospbed": 1.3, "rattan": 1.35, "stool": 1.2, "cabinet": 1.3, "armplinth": 1.25, "easel": 1.3, "chaise": 1.45, "wingback": 1.42, "secretary_desk": 1.4, "hourglass": 2.1, "crystal_chandelier": 4.4, "tiered_chandelier": 3.9, "billiard": 1.15, "roundmap": 1.15, "lift": 1.15}
const SLIM := {"arclamp": 0.5, "palm": 0.9, "fern": 0.55, "column7": 1.1, "column15": 1.5}  # how wide the part you bump into is

static var _meshes := {}

var ch  # roam.gd
var nodes := {}  # room -> Node3D
var here := ""  # the room the camera is in
var W: ManorWalls
var links := {}  # room -> [[other room, one end, other end]]
var doors: Array = []
var r := ""  # the room being furnished
var mid := Vector3.ZERO  # its middle, on the floor
var half := Vector2.ZERO
var body: StaticBody3D
var todo := {}  # piece -> [Transform3D]
var life: PalaceLife
var beds  # beds.gd
var stood := {}  # toy -> room, for the toys who live in here
var flames: Array = []
var club_door: Node3D


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sc: Node = (load("res://models/parts/manor.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		sc.free()
	if id in Fine.PIECES:
		return Fine.mesh(id)
	return _meshes[id] if _meshes.has(id) else Bank.mesh(id)


func _init(chapter) -> void:
	ch = chapter
	name = "Manor"


## From the plan (east, north) to the level.
static func at(x: float, y: float, h := 0.0) -> Vector3:
	return O + Vector3(x, h, -y)


func build() -> void:
	position = O
	ch.floors[F] = self
	ch.origin = ch.origin.duplicate()  # some levels keep it as a constant
	ch.origin[F] = O
	ch.loud[F] = false
	ch.area_lights[F] = []
	_glass_bays()
	for id in ROOMS:
		links[id] = []
	for d in doors:
		var w: float = SIZES[d[5]][0] * 0.5
		var a := Vector2(d[2], -d[3])
		var s := Vector2(w, 0) if d[4] == "h" else Vector2(0, w)
		links[d[0]].append([d[1], a - s, a + s])
		links[d[1]].append([d[0], a - s, a + s])
	life = PalaceLife.new(ch)
	for id in ROOMS:
		_shell(id)
	for id in ROOMS:
		_begin(id)
		var fill: String = "_" + str(id)
		if has_method(fill):
			call(fill)
		_end()
	life._flush()
	beds = preload("res://scripts/beds.gd").new(ch)
	nodes["beds"].add_child(beds)
	beds.build()
	_begin("beds")
	spot("m_ride", 4.2, -9.2, "FLY YOUR BED", "Climb in and take off", 0.3, func() -> void: ch.games.start_beds(), Color(1.0, 0.85, 0.5))
	spot("m_sleep", 1.8, -11.4, "SLEEP", "Sleep till morning, or till night", 0.5, func() -> void: ch.sleep(), Color(0.75, 0.85, 1.0))
	for id in ROOMS:
		ch.floors.erase("in:" + id)
		ch.origin.erase("in:" + id)
	_spots()


## Tall steel windows between the galleries and the two courts, upstairs and down.
func _glass_bays() -> void:
	doors = DOORS.duplicate()
	for q in [["fountain", -50, "west", -32], ["carrot", 50, "east", 32]]:
		for y in [80, 85, 90, 100, 105, 110]:
			doors.append([q[2], q[0], q[1], y, "v", "glass"])
		for y in [80, 87.5, 95, 102.5, 110]:
			doors.append([q[2] + "1", q[0], q[1], y, "v", "glass"])
		for k in [-12, -6, 6, 12]:
			doors.append(["south", q[0], q[3] + k, 75, "h", "glass"])
			doors.append(["north", q[0], q[3] + k, 115, "h", "glass"])
		for k in [-12, -4, 4, 12]:
			doors.append(["south1", q[0], q[3] + k, 75, "h", "glass"])
			doors.append(["north1", q[0], q[3] + k, 115, "h", "glass"])


# ---------- walls ----------

func _shell(id: String) -> void:
	var q: Array = ROOMS[id]
	var n := Node3D.new()
	n.name = id
	add_child(n)
	nodes[id] = n
	ch.floors["in:" + id] = n
	ch.origin["in:" + id] = O
	body = StaticBody3D.new()
	body.name = "Walls"
	n.add_child(body)
	W = ManorWalls.new()
	var h0: float = q[5]
	var tall: float = q[6] - h0
	if ROUND.has(id):
		_round(id, q, h0)
		n.add_child(W.done(ManorWalls.material(q[7])))
		return
	var x0: float = q[1]
	var x1: float = q[3]
	var z0: float = -q[2]
	var z1: float = -q[4]
	W.flat(x0 + 0.25, z0 - 0.25, x1 - 0.25, z1 + 0.25, h0, 1)
	W.flat(x0 + 0.25, z0 - 0.25, x1 - 0.25, z1 + 0.25, h0 + tall, 2, false)
	_box(Vector3((x0 + x1) * 0.5, h0 - 0.25, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.5, z0 - z1))
	for s in [["S", Vector3(x0, h0, z0 - 0.25), Vector3(x1, h0, z0 - 0.25), Vector3(0, 0, -1)], ["N", Vector3(x0, h0, z1 + 0.25), Vector3(x1, h0, z1 + 0.25), Vector3(0, 0, 1)],
			["W", Vector3(x0 + 0.25, h0, z0), Vector3(x0 + 0.25, h0, z1), Vector3(1, 0, 0)], ["E", Vector3(x1 - 0.25, h0, z0), Vector3(x1 - 0.25, h0, z1), Vector3(-1, 0, 0)]]:
		var a: Vector3 = s[1]
		var b: Vector3 = s[2]
		var dir := (b - a).normalized()
		var holes := []
		for d in doors:
			if d[0] != id and d[1] != id:
				continue
			var c := Vector3(d[2], 0, -d[3])
			if absf((c - Vector3(a.x, 0, a.z)).dot(s[3])) > 0.7:
				continue
			var other: Array = ROOMS[d[1] if d[0] == id else d[0]]
			var foot: float = maxf(h0, other[5]) - h0  # a balcony's opening sits high up in the tall room's wall
			var u := (c - a).dot(dir)
			var size: Array = SIZES[d[5]]
			var arch: bool = d[5] == "glass"
			var g := 0.0 if arch else 0.14
			holes.append([u - size[0] * 0.5 - g, u + size[0] * 0.5 + g, foot, foot + size[1] + g, arch])
			var mine: bool = d[0] == id
			if mine:
				var yaw := 0.0 if d[4] == "h" else PI * 0.5
				var p := Vector3(d[2], h0, -d[3])
				if arch:
					_keep("glazing", Transform3D(Basis(Vector3.UP, yaw), p))
					_box(p + Vector3(0, 3, 0), Vector3(3.6, 6, 0.3) if d[4] == "h" else Vector3(0.3, 6, 3.6))
				else:
					_keep("casing3" if size[0] < 4.0 else "casing5", Transform3D(Basis(Vector3.UP, yaw), p))
					if d[5] == "rail":
						_keep("rail4", Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.25, 1, 1)), p))
						_box(p + Vector3(0, 0.7, 0), Vector3(5, 1.4, 0.3) if d[4] == "h" else Vector3(0.3, 1.4, 5))
		W.wall(a, b, s[3], tall, holes)
		# solid everywhere but the openings: one strip of wall at a time
		var run := a.distance_to(b)
		var cuts := [0.0, run]
		for h in holes:
			cuts.append_array([h[0] + 0.14, h[1] - 0.14])
		cuts.sort()
		for i in cuts.size() - 1:
			var u0: float = cuts[i]
			var u1: float = cuts[i + 1]
			if u1 - u0 < 0.05:
				continue
			var over: Array = holes.filter(func(h): return (u0 + u1) * 0.5 > h[0] and (u0 + u1) * 0.5 < h[1])
			over.sort_custom(func(m, o): return m[2] < o[2])
			var from := 0.0
			for h in over + [[0, 0, tall, tall]]:
				if h[2] - from > 0.05:
					_box(a + dir * (u0 + u1) * 0.5 - s[3] * 0.24 + Vector3(0, (from + h[2]) * 0.5, 0), Vector3(absf(dir.x) * (u1 - u0) + absf(s[3].x) * 0.5, h[2] - from, absf(dir.z) * (u1 - u0) + absf(s[3].z) * 0.5))
				from = h[3]
	if id == "stair":
		_flights()
	n.add_child(W.done(ManorWalls.material(q[7])))
	_plant_pieces(n)


func _round(id: String, q: Array, h0: float) -> void:
	var rr: float = ROUND[id]
	var c := Vector3((q[1] + q[3]) * 0.5, h0, -(q[2] + q[4]) * 0.5)
	var gaps := [[0.0, 0.18, 4.4]] if id == "club" else []
	W.drum(c, rr, 9.0 if id == "beds" else 6.5, gaps, 13.0 if id == "beds" else 5.0)
	_box(c + Vector3(0, -0.25, 0), Vector3(rr * 2.0 + 1.0, 0.5, rr * 2.0 + 1.0))
	var n := 36
	for i in n:
		var a := TAU * i / n
		if gaps.size() > 0 and absf(angle_difference(a, 0.0)) < 0.19:
			continue
		var b := Basis(Vector3.UP, a)
		_box(c + b * Vector3(0, 4.0, rr + 0.25), Vector3(TAU * rr / n + 0.2, 8.0, 0.5), b)


func _box(c: Vector3, size: Vector3, b := Basis()) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = Transform3D(b, c)
	body.add_child(cs)


## The Grand Stair: one broad flight to a landing, then two that turn back along the walls to the bridge on the first floor.
func _flights() -> void:
	const LAND := 5.1
	var flight := func(x: float, y0: float, y1: float, h0: float, h1: float, w: float, n: int) -> void:
		for i in n:
			var a := lerpf(y0, y1, float(i) / n)
			var b := lerpf(y0, y1, float(i + 1) / n)
			var top := lerpf(h0, h1, float(i + 1) / n)
			W.block(Vector3(w, 0.55, absf(b - a) + 0.02), Vector3(x, top - 0.275, -(a + b) * 0.5))
			W.block(Vector3(w * 0.62, 0.3, absf(b - a) + 0.05), Vector3(x, top - 0.135, -(a + b) * 0.5), 5)
		var long := Vector2(y1 - y0, h1 - h0).length()
		var tilt := atan2(h1 - h0, y1 - y0) if y1 > y0 else -atan2(h1 - h0, y0 - y1)
		_box(Vector3(x, (h0 + h1) * 0.5 - 0.22, -(y0 + y1) * 0.5), Vector3(w, 0.5, long), Basis(Vector3.RIGHT, tilt))
		for s in [-1.0, 1.0]:  # the handrail climbs with the steps
			var m := int(round(absf(y1 - y0) / 4.0))
			for i in m:
				var c: float = lerpf(y0, y1, (i + 0.5) / m)
				var l: float = absf(y1 - y0) / m
				var rise: float = (h1 - h0) / (y1 - y0)
				var bs := Basis(Vector3(0, rise, -1) * (l / 4.0), Vector3.UP, Vector3(1, 0, 0))
				_keep("rail4", Transform3D(bs, Vector3(x + s * (w * 0.5 - 0.1), lerpf(h0, h1, (i + 0.5) / m) + 0.1, -c)))
			_box(Vector3(x + s * (w * 0.5 - 0.1), (h0 + h1) * 0.5 + 0.6, -(y0 + y1) * 0.5), Vector3(0.14, 1.2, long), Basis(Vector3.RIGHT, tilt))
	flight.call(0.0, 78.6, 90.6, 0.0, LAND, 7.0, 24)
	flight.call(-11.0, 90.6, 78.0, LAND, UP, 4.4, 20)
	flight.call(11.0, 90.6, 78.0, LAND, UP, 4.4, 20)
	W.block(Vector3(27.4, 0.5, 4.2), Vector3(0, LAND - 0.25, -92.7))  # the landing
	_box(Vector3(0, LAND - 0.25, -92.7), Vector3(27.4, 0.5, 4.2))
	W.block(Vector3(27.4, 0.5, 2.9), Vector3(0, UP - 0.25, -76.6))  # the bridge
	_box(Vector3(0, UP - 0.25, -76.6), Vector3(27.4, 0.5, 2.9))
	for x in [-6.6, -2.2, 2.2, 6.6]:
		_keep("rail4", Transform3D(Basis.from_scale(Vector3(1.1, 1, 1)), Vector3(x, UP, -77.95)))
	_box(Vector3(0, UP + 0.6, -77.95), Vector3(17.6, 1.2, 0.14))
	for s in [-1.0, 1.0]:
		_keep("rail4", Transform3D(Basis.from_scale(Vector3(1.3, 1, 1)), Vector3(s * 6.15, LAND, -90.65)))
		_box(Vector3(s * 6.15, LAND + 0.6, -90.65), Vector3(5.2, 1.2, 0.14))
		_keep("column7", Transform3D(Basis.from_scale(Vector3(0.8, LAND / 7.5 - 0.035, 0.8)), Vector3(s * 3.9, 0, -92.4)))
		_box(Vector3(s * 3.9, 2.4, -92.4), Vector3(0.9, 4.8, 0.9))


# ---------- putting things down ----------

func _keep(id: String, xf: Transform3D) -> void:
	if not todo.has(id):
		todo[id] = []
	todo[id].append(xf)


func _plant_pieces(n: Node3D) -> void:
	for id in todo:
		var list: Array = todo[id]
		for part in ["", "_g"]:
			var m: Mesh = beam if id == "beam" else mesh(id + part)
			if m == null or (id == "beam" and part != ""):
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.name = (id + part).capitalize().replace(" ", "")
			mi.material_override = ManorWalls.beam_material() if id == "beam" else _stuff(id, part != "")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("keep", true)
			mi.set_meta("spots", list)
			n.add_child(mi)
	todo = {}

static var beam: ArrayMesh


static func _stuff(id: String, pane: bool) -> Material:
	if id in Fine.PIECES:
		return Fine.glass() if pane else Fine.material()
	return Bank.glass() if pane else Bank.material()


func _begin(id: String) -> void:
	r = id
	var q: Array = ROOMS[id]
	mid = Vector3((q[1] + q[3]) * 0.5, q[5], -(q[2] + q[4]) * 0.5)
	half = Vector2(q[3] - q[1], q[4] - q[2]) * 0.5 - Vector2(0.25, 0.25)
	body = StaticBody3D.new()
	body.name = "Furniture"
	nodes[id].add_child(body)
	W = null


func _end() -> void:
	_plant_pieces(nodes[r])
	if W != null:
		nodes[r].add_child(W.done(ManorWalls.material(ROOMS[r][7])))


static func yaw_of(face) -> float:
	return {"N": 0.0, "S": PI, "W": PI * 0.5, "E": -PI * 0.5}[face] if face is String else float(face)


## Put a piece x metres east and y north of the room's middle, its front looking N, S, E or W (or an angle).
func p(id: String, x: float, y: float, face = "S", h := 0.0, scl := 1.0) -> void:
	scl *= ROOMY.get(id, 1.0)
	var b := Basis(Vector3.UP, yaw_of(face))
	var t := mid + Vector3(x, h, -y)
	_keep(id, Transform3D(b.scaled(Vector3.ONE * scl), t))
	if id in SOFT or h > 1.6:
		return
	var bb := mesh(id).get_aabb()
	var c := bb.get_center() * scl
	var size := bb.size * scl
	if SLIM.has(id):
		size = Vector3(SLIM[id] * scl, size.y, SLIM[id] * scl)
		c = Vector3(0, c.y, 0)
	_box(t + b * c, size, b)


const ACROSS := {"E": "W", "W": "E", "N": "N", "S": "S"}


## The same again on the other side of the room's middle line.
func two(id: String, x: float, y: float, face = "S", h := 0.0, scl := 1.0) -> void:
	p(id, x, y, face, h, scl)
	p(id, -x, y, ACROSS[face] if face is String else -face, h, scl)


func four(id: String, x: float, y: float, h := 0.0, scl := 1.0) -> void:
	for q in [[1, 1], [-1, 1], [1, -1], [-1, -1]]:
		p(id, x * q[0], y * q[1], 0.0, h, scl)


func line(id: String, x0: float, y0: float, x1: float, y1: float, n: int, face = "S", h := 0.0, scl := 1.0) -> void:
	for i in n:
		var t := (i + 0.5) / n
		p(id, lerpf(x0, x1, t), lerpf(y0, y1, t), face, h, scl)


## Windows along an outside wall: the frame and its seat, the view, curtains, and the sun coming in.
func windows(side: String, us: Array, drape := "", sun := true) -> void:
	_walls()
	for u in us:
		var x: float = u if side in "NS" else half.x * (1 if side == "E" else -1)
		var y: float = u if side in "EW" else half.y * (1 if side == "N" else -1)
		var face: String = {"N": "S", "S": "N", "E": "W", "W": "E"}[side]
		p("window", x, y, face)
		var b := Basis(Vector3.UP, yaw_of(face))
		var t := mid + Vector3(x, 0, -y)
		var n := b * Vector3(0, 0, -1)
		W.quad([t + b * Vector3(-0.95, 0.95, -0.015), t + b * Vector3(0.95, 0.95, -0.015), t + b * Vector3(0.95, 5.35, -0.015), t + b * Vector3(-0.95, 5.35, -0.015)], n, 4, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2.ONE)
		if drape != "":
			p(drape, x, y, face)
		if sun:
			if beam == null:
				beam = ManorWalls.beam_mesh()
			_keep("beam", Transform3D(b, t))


func _walls() -> void:
	if W == null:
		W = ManorWalls.new()


## Something made of plain blocks: part 3 pale stone, 5 carpet, 6 walnut.
func slab(size: Vector3, x: float, y: float, h: float, part := 3, solid := true) -> void:
	_walls()
	W.block(size, mid + Vector3(x, h, -y), part)
	if solid:
		_box(mid + Vector3(x, h, -y), size)


## A rug in the room's own colour.
func rug(x: float, y: float, w: float, d: float) -> void:
	slab(Vector3(w, 0.03, d), x, y, 0.015, 5, false)


func lamp(x: float, y: float, h: float, energy := 1.6, reach := 13.0, col := Color(1.0, 0.84, 0.62)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy * 1.35
	l.omni_range = reach
	l.omni_attenuation = 1.1
	nodes[r].add_child(l)
	l.position = mid + Vector3(x, h, -y)
	return l


func fire(x: float, y: float, h := 0.8) -> void:
	flames.append([lamp(x, y, h, 2.2, 8.0, Color(1.0, 0.56, 0.26)), r])


## One of the toys, at home. talk: what they say when you stop by.
func toy(id: String, x: float, y: float, face, talk: Array, h := 0.0) -> void:
	if not ch.main.ToyScript.KITS.has(id) or ch.friends.has(id) or stood.has(id):
		return
	var at_ := O + mid + Vector3(x, h, -y)
	var n: Node3D = ch.still_toy(id, nodes[r], at_, yaw_of(face))
	_box(mid + Vector3(x, h + 0.55, -y), Vector3(0.6, 1.1, 0.6))
	stood[id] = {"room": r, "node": n, "yaw": yaw_of(face), "line": 0, "phase": x}
	var who: String = ch.main.ToyScript.KITS[id]["name"]
	var room := r
	spot("m_" + id, x, y, who.to_upper(), "Talk to %s" % who.capitalize(), 0.15, func() -> void:
		var me: Dictionary = stood[id]
		ch.radio(who, talk[int(me["line"]) % talk.size()], 4.4, true)
		me["line"] += 1, Color(1.0, 0.93, 0.8), h + 0.2, room)


func spot(id: String, x: float, y: float, verb: String, text: String, hold: float, done: Callable, col := Color(1.0, 0.85, 0.35), h := 0.1, room := r) -> void:
	var local := mid + Vector3(x, h, -y)
	ch._spot(id, F, local, verb, text, "", hold,
		func() -> bool: return ch.in_castle and is_shown(room) and ch._near(O + local, 9.0) and absf(ch.main.player.global_position.y - O.y - local.y) < 3.0,
		func() -> void:
			ch._rearm_soon(id, 1.0)
			done.call(), col)


# ---------- the ground floor ----------

func _moon() -> void:
	four("column15", 11.2, 7.4)
	p("moonlamp", 0, 0, "S", 9.6)
	windows("S", [-8.5, 8.5], "drape_blue")
	_walls()
	# the great doors, from inside: tall walnut leaves under a fan of glass
	slab(Vector3(2.35, 5.4, 0.24), -1.2, -9.62, 2.7, 6)
	slab(Vector3(2.35, 5.4, 0.24), 1.2, -9.62, 2.7, 6)
	slab(Vector3(0.5, 6.4, 0.5), -2.65, -9.6, 3.2)
	slab(Vector3(0.5, 6.4, 0.5), 2.65, -9.6, 3.2)
	slab(Vector3(6.6, 0.5, 0.6), 0, -9.6, 6.6)
	two("sofa_blue", 12.6, -3.6, "W")
	two("bust", 12.8, 4.6, "W")
	two("palm", 12.4, -8.6)
	two("sconce2", 13.72, -6.0, "W", 2.6)
	two("sconce2", 13.72, 3.0, "W", 2.6)
	two("tiered_chandelier", 9.0, 0, "S", 11.5)
	lamp(0, 0, 8.0, 2.6, 19.0, Color(0.96, 0.92, 0.80))
	lamp(0, -7.0, 4.5, 1.2, 12.0)
	life.folk("in:moon", "footman", at(-3.6, 51.3) - O, PI, life.STILL)
	life.folk("in:moon", "footman", at(3.6, 51.3) - O, PI, life.STILL)
	spot("m_out", 0, -7.6, "OUTSIDE", "Out to the courtyard", 0.3, func() -> void: ch.leave_castle())


func _south() -> void:
	_gallery(74.0, [-60, -40, -20, 20, 40, 60])
	two("bench2", 38.0, -2.05, "N")
	two("bust", 48.6, -2.0, "N")
	two("bust", 74.0, -2.0, "N")
	two("palm", 78.6, 0)
	two("globe", 9.6, -1.9, "N")
	life.walker("in:south", ["maid"], at(-20, 72.9) - O, PI * 0.5, 40.0, 1.1)
	life.walker("in:south", ["footman"], at(40, 72.1) - O, PI * 0.5, 44.0, 1.2)


func _gallery(_w: float, xs: Array) -> void:
	for x in xs:
		p("pendant", x, 0, "S", ROOMS[r][6] - ROOMS[r][5])
	for x in [-52.0, -17.0, 17.0, 52.0]:
		lamp(x, 0, 5.4, 1.5, 15.0)


func _side() -> void:
	for y in [-12.0, 0.0, 12.0]:
		p("pendant", 0, y, "S", ROOMS[r][6] - ROOMS[r][5])
	lamp(0, 8, 5.4, 1.3, 14.0)
	lamp(0, -8, 5.4, 1.3, 14.0)


func _west() -> void:
	_side()
	p("bench2", -1.95, 9.5, "E")
	p("bench2", -1.95, -9.5, "E")
	p("bust", -1.9, 16.0, "E")
	p("bust", -1.9, -16.0, "E")


func _east() -> void:
	_side()
	p("bench2", 1.95, 9.5, "W")
	p("bench2", 1.95, -9.5, "W")
	p("bust", 1.9, 16.0, "W")
	p("bust", 1.9, -16.0, "W")


func _north() -> void:
	_gallery(74.0, [-60, -40, -20, 20, 40, 60])
	two("bench2", 30.0, 2.05, "S")
	two("bust", 52.5, 2.0, "S")
	two("palm", 78.6, 0)
	two("fern", 10.0, 1.9)
	life.walker("in:north", ["waiter"], at(54, 117.2) - O, PI * 0.5, 22.0, 1.3)
	life.walker("in:north", ["porter"], at(-30, 117.9) - O, PI * 0.5, 36.0, 1.1)


func _five() -> void:
	# one glass case for each of the first five, and a sixth plinth nobody has explained
	windows("S", [-6, 0, 6])
	for k in 5:
		var q: Array = [[-6.4, 3.4], [-3.4, -2.6], [0, 4.6], [3.4, -2.6], [6.4, 3.4]][k]
		p("cabinet", q[0], q[1], "S")
	p("armplinth", 0, -5.4, "S")
	p("bench2", 0, 0.6, "N")
	two("sconce2", 9.72, 6.5, "W", 2.4)
	two("sconce2", 9.72, -5.0, "W", 2.4)
	p("chandelier", 0, 1, "S", 7.5, 0.75)
	lamp(0, 1, 4.8, 1.9, 13.0)
	rug(0, 0.6, 5.4, 4.0)
	p("painting_a", -4.6, 9.74, "S", 3.4, 2.1)
	p("painting_b", 4.6, 9.74, "S", 3.4, 2.1)
	spot("m_five", 0, 2.6, "BADGES", "See what you've earned", 0.2, func() -> void: ch.open_panel("badges"))
	toy("bruno", 7.6, -6.6, "W", ["Five of them, there were. I kept the watch. Nobody wrote that down.", "That one with the dent? I did that. Don't ask.", "Sixth plinth's empty. It always has been. Move along."])


func _briefing() -> void:
	p("roundmap", 0, 0)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		p("dchair_blue", sin(a) * 3.5, cos(a) * 3.5, PI - a + PI)
	windows("S", [-6.5, 0, 6.5], "drape_blue")
	two("libbay", 7.4, 9.2, "S", 0.0, 1.0)
	p("desk2", -8.0, -5.0, "E")
	p("dchair_moss", -9.6, -5.0, "E")
	p("tablelamp", -8.0, -5.7, "E", 0.70)
	p("globe", 8.6, -6.6, "W")
	two("arclamp", 9.4, 4.6, "W")
	p("chandelier", 0, 0, "S", 7.5, 0.85)
	lamp(0, 0, 4.6, 2.2, 13.0)
	spot("m_jobs", 0, 3.2, "JOBS", "Pick a job at the map", 0.2, func() -> void: ch.open_panel("jobs"))


func _armoury() -> void:
	# weapons on lit walls, a plinth for each of the great ones down the middle
	for x in [-9.9, -6.5, 6.5, 9.9]:
		p("armwall", x, 9.7, "S")
	for y in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		p("armwall", -11.7, y, "E")
	p("armwall", 11.7, 7.0, "W")
	p("armwall", 11.7, -7.0, "W")
	windows("S", [-7.5, 0, 7.5])
	for k in 4:
		p("armplinth", -6.0 + k * 4.0, 0, "S", 0.0, 1.15)
	two("bench2", 3.2, -4.4, "N")
	two("bench2", 3.2, 4.4, "S")
	for x in [-6.0, 0.0, 6.0]:
		p("pendant", x, 0, "S", 7.5)
	lamp(-5.5, 0, 4.8, 1.8, 12.0, Color(1.0, 0.9, 0.76))
	lamp(5.5, 0, 4.8, 1.8, 12.0, Color(1.0, 0.9, 0.76))
	_weapons()
	spot("m_arms", 0, -1.6, "WEAPONS", "Choose who carries what", 0.2, func() -> void: ch.open_panel("squad"))
	toy("timmy", 9.0, 2.4, "W", ["Put it back where you found it.", "Everyone wants the big one. Nobody wants to oil the big one.", "Quiet in here. I like it. Don't spoil it."])


func _lounge() -> void:
	windows("S", [-11, -5.5, 0, 5.5, 11], "drape_rust")
	# by the fire
	p("hearth", -14.4, 0, "E")
	fire(-13.2, 0)
	rug(-8.6, 0, 9.4, 9.0)
	p("sofa_rust", -8.8, 3.4, "S")
	p("sofa_rust", -8.8, -3.4, "N")
	p("coffee", -8.8, 0)
	p("wingback", -5.0, 1.3, "W")
	p("wingback", -5.0, -1.3, "W")
	p("sidet", -11.4, 3.5)
	p("tablelamp", -11.4, 3.5, "S", 0.71)
	p("sidet", -11.4, -3.5)
	p("tablelamp", -11.4, -3.5, "S", 0.71)
	# the long room: four sofas round two tables, arc lamps leaning over them
	rug(8.0, 0.4, 12.4, 9.6)
	p("sofa_moss", 6.0, 4.3, "S")
	p("sofa_moss", 10.0, 4.3, "S")
	p("sofa_blue", 2.9, 0.4, "E")
	p("sofa_blue", 13.0, 0.4, "W")
	p("coffee", 6.3, 0.6)
	p("coffee", 9.6, 0.2, 1.0)
	p("tub_rust", 5.4, -3.4, "N")
	p("tub_rust", 10.4, -3.4, "N")
	p("sidet", 7.9, -3.6)
	p("arclamp", 2.9, 3.6, "W")
	p("arclamp", 13.3, -2.6, "E")
	p("sidet", 13.2, 3.7)
	p("tablelamp", 13.2, 3.7, "S", 0.71)
	for q in [[-8.6, "painting_a"], [8.6, "painting_b"]]:
		p(q[1], q[0], 9.74, "S", 3.9, 2.4)
	# along the back wall: writing, records, something green
	p("secretary_desk", -8.6, 9.2, "S")
	p("dchair_moss", -8.6, 7.8, "N")
	p("hourglass", -9.0, 9.35, "S", 1.54)
	p("gramophone", 13.9, 8.2, "W")
	p("globe", -3.2, 8.2, "S")
	p("palm", 13.4, -8.2)
	p("palm", -13.4, 8.2)
	p("bust", 5.0, 8.8, "S")
	p("bust", 10.0, 8.8, "S")
	two("sconce2", 14.72, 6.0, "W", 2.6)
	two("sconce2", 14.72, -6.0, "W", 2.6)
	p("tiered_chandelier", -8.6, 0, "S", 7.5)
	p("tiered_chandelier", 8.0, 0.4, "S", 7.5)
	lamp(-7.0, 0, 4.4, 1.5, 12.0)
	lamp(8.0, 0.4, 4.4, 1.7, 13.0)
	life.folk("in:lounge", "maid", at(25.5, 67.0) - O, 0.0, life.WORK, life.SWEEP)
	toy("snorlax", 12.0, -6.2, "N", ["Zzz... is it... dinner?", "Lounge good. Lounge very good.", "Snorlax guard sofa."])
	toy("chockles", -6.0, 6.6, "S", ["Sit down! Put your feet up! Mind the table.", "Best fire in the kingdom, this. I chop the wood myself.", "I had a go in the small chair. We don't talk about the small chair."])
	spot("m_gram", 12.4, 7.2, "GRAMOPHONE", "Put a record on", 0.3, func() -> void: tune("waltz", 13.9, 8.2))


func _library() -> void:
	for x in [-15.4, -11.4, -7.4, 7.4, 11.4, 15.4]:
		p("libbay", x, 9.4, "S")
		p("libbay", x, 9.4, "S", 7.7)
	for y in [-7.4, -3.4, 0.6, 4.6]:
		p("libbay", 17.4, y, "W")
		p("libbay", 17.4, y, "W", 7.7)
	for y in [-6.6, -2.6, 1.4, 5.4]:
		p("libbay", -17.4, y, "E")
		p("libbay", -17.4, y, "E", 7.7)
	windows("S", [-12, -6, 0, 6, 12], "drape_cream")
	p("ladder", 15.3, 4.6, "W")
	p("ladder", -11.4, 7.3, "S")
	for y in [-3.6, 2.6]:
		for x in [-7.0, 0.0, 7.0]:
			p("readtable", x, y)
			for s in [-0.8, 0.8]:
				p("dchair_moss", x + s, y + 1.15, "S")
				p("dchair_moss", x + s, y - 1.15, "N")
	p("globe", -12.4, -0.6, "E")
	p("globe", 12.4, -0.6, "W")
	two("wingback", 13.4, -6.4, "N")
	two("arclamp", 14.6, -5.0, "W")
	p("chandelier", -8.5, 0, "S", 15.5, 1.5)
	p("chandelier", 8.5, 0, "S", 15.5, 1.5)
	lamp(-8.5, 0, 7.0, 2.0, 17.0)
	lamp(8.5, 0, 7.0, 2.0, 17.0)
	spot("m_codex", 0, -0.5, "READ", "Read the files on everyone", 0.2, func() -> void: ch.open_panel("album"))
	toy("edith", 3.4, 6.6, "S", ["Shh.", "Third shelf, fifth book. No, leave it. I'm using that page.", "People say nothing ever happens in a library. That's how I like it reported."])
	life.folk("in:library", "scribe", at(54.2, 57.4) - O, 0.0, life.SIT, 3.0)
	life.folk("in:library", "scribe", at(69.8, 63.6) - O, PI, life.SIT, 1.0)


func _fountain() -> void:
	_court()
	# three basins of pale stone, one over the other
	for q in [[Vector3(4.4, 0.55, 4.4), 0.27], [Vector3(3.1, 0.4, 3.1), 0.75], [Vector3(0.8, 2.2, 0.8), 1.6], [Vector3(2.0, 0.24, 2.0), 2.5]]:
		slab(q[0], 0, 0, q[1])
	life.bit("in:fountain", "cyl", mid + Vector3(0, 0.98, 0), Color(0.3, 0.62, 0.68), Vector3(3.0, 0.04, 3.0), 0.0, 0.3)
	life.bit("in:fountain", "cyl", mid + Vector3(0, 2.64, 0), Color(0.3, 0.62, 0.68), Vector3(1.8, 0.04, 1.8), 0.0, 0.3)
	toy("lasagna", -5.2, -2.0, "E", ["Is the fountain for swimming? I'm going with yes.", "Jumper stays on. It's a good jumper.", "Three slides down the stairs today. New record."])


func _carrot() -> void:
	_court()
	# raised beds: the kitchen's carrots, in the only soil Vanilia trusts
	for q in [[-9.5, 11.0], [9.5, 11.0], [-9.5, -11.0], [9.5, -11.0]]:
		for k in 3:
			slab(Vector3(6.0, 0.5, 1.2), q[0], q[1] - 2.6 + k * 2.6, 0.25, 6)
			for i in 11:
				life.bit("in:carrot", "cone", mid + Vector3(q[0] - 2.6 + i * 0.52, 0.64, -(q[1] - 2.6 + k * 2.6)), Color(0.22, 0.42, 0.13).lightened(0.04 * (i % 3)), Vector3(0.28, 0.42, 0.28), i * 1.3)
				life.bit("in:carrot", "cyl", mid + Vector3(q[0] - 2.6 + i * 0.52, 0.5, -(q[1] - 2.6 + k * 2.6)), Color(0.86, 0.42, 0.12), Vector3(0.13, 0.07, 0.13))
	slab(Vector3(2.6, 0.5, 2.6), 0, 0, 0.25)
	p("bust", 0, 0, "S", 0.5, 1.3)
	life.folk("in:carrot", "gardener", at(24.0, 103.0) - O, 0.4, life.WORK, life.BEND)
	toy("vanilia", 4.6, -6.0, "N", ["Hands OFF. Those aren't ready.", "You can't hurry a carrot. You can throw one quickly, though.", "Kitchen gets half. I get half. That's maths."])


func _court() -> void:
	four("palm", 3.4, 8.6, 0.0, 1.4)
	for q in [[1, 1], [-1, 1], [1, -1], [-1, -1]]:
		p("bench2", q[0] * 7.6, q[1] * 2.8, "S" if q[1] > 0 else "N")
		p("fern", q[0] * 15.6, q[1] * 17.4, 0.0, 0.0, 1.4)
	lamp(0, 0, 9.0, 1.5, 26.0, Color(0.92, 0.95, 1.0))


func _stair() -> void:
	p("crystal_chandelier", 0, 1.5, "S", 16.5, 1.9)
	p("lift", -7.6, -5.0, "S")
	p("lift", 7.6, -5.0, "S")
	two("bust", 4.6, -6.4, "S", 0.0, 1.15)
	two("sconce2", 13.72, 0.0, "W", 2.6)
	two("sconce2", 13.72, 0.0, "W", 11.0)
	p("moonlamp", 0, 9.6, "S", 11.6, 0.45)
	lamp(0, 0, 11.0, 2.2, 18.0)
	lamp(0, -6.5, 3.6, 1.3, 12.0)
	spot("m_up", -7.6, -7.2, "LIFT: BEDS", "Ride up to the dormitory", 0.3, func() -> void: ch.travel_to(O + BEDS + Vector3(0, 0.2, 14.6), 0.0))
	spot("m_club", 7.6, -7.2, "LIFT: NORTH TURRET", "Ride up to the North Turret", 0.3, func() -> void: ch.travel_to(at(0, 138.0, 25.2), 0.0))


func _throne() -> void:
	# a dais of three steps at the south end, facing the doors to the ballroom
	for k in 3:
		slab(Vector3(13.0 - k * 1.6, 0.24, 5.4 - k * 0.9), 0, -6.9 - k * 0.1, 0.12 + k * 0.24)
	slab(Vector3(3.0, 0.03, 13.4), 0, 2.6, 0.015, 5, false)
	p("throne_king", -1.5, -7.6, "N", 0.72)
	p("throne_queen", 1.5, -7.6, "N", 0.72)
	p("moonlamp", 0, -9.0, "N", 7.8, 0.72)
	two("column15", 9.6, -7.2)
	two("column15", 9.6, 0.0)
	two("column15", 9.6, 7.2)
	two("sconce2", 13.72, 3.6, "W", 2.8)
	two("sconce2", 13.72, -3.6, "W", 2.8)
	two("bench2", 12.6, 3.6, "W")
	two("bench2", 12.6, -3.6, "W")
	p("crystal_chandelier", 0, 2.5, "S", 15.5, 1.8)
	lamp(0, 2.5, 8.0, 2.4, 19.0)
	lamp(0, -6.0, 5.0, 1.5, 11.0, Color(0.9, 0.88, 1.0))
	life.folk("in:throne", "footman", at(-4.6, 98.0) - O, PI, life.STILL)
	life.folk("in:throne", "footman", at(4.6, 98.0) - O, PI, life.STILL)


func _training() -> void:
	# the ring at the far end, its bags in front of it
	p("ring", 0, 11.0)
	for x in [-9.6, -6.6, 6.6, 9.6]:
		p("bag", x, 4.6)
	# three archery lanes down the east side, butts against the south wall
	for x in [5.0, 7.8, 10.6]:
		slab(Vector3(1.5, 0.03, 15.0), x, -9.2, 0.015, 5, false)
		p("target", x, -18.2, "N", 0.0, 1.2)
	p("bench2", 7.8, -0.9, "S")
	# two sparring mats down the west side, somebody always on them
	for y in [-12.6, -4.2]:
		rug(-5.4, y, 7.4, 7.2)
	for y in [-16.0, -12.4, -8.8, 8.8, 12.4, 16.0]:
		p("wallbars", -12.2, y, "E")
	windows("W", [0], "", false)
	windows("W", [-4.6, 4.6])
	p("bench2", 0.6, -8.4, "E")
	p("bench2", 0.6, -14.0, "E")
	p("armwall", 12.2, 9.0, "W")
	p("armwall", 12.2, 13.0, "W")
	for y in [9.0, 13.0]:
		for side in [-0.5, 0.0, 0.5]:
			blade("bostaff", 11.9, y + side * 1.6, 1.6, "W", PI * 0.5, 2.2)
	for y in [-11.0, 0.0, 11.0]:
		p("pendant", -5.0, y, "S", 8.4)
		p("pendant", 5.0, y, "S", 8.4)
	lamp(0, 10.5, 5.6, 2.0, 16.0, Color(1.0, 0.92, 0.80))
	lamp(0, -9.0, 5.6, 1.9, 16.0, Color(1.0, 0.92, 0.80))
	spot("m_train", 0, 5.6, "TRAIN", "Learn to fight", 0.3, func() -> void: ch.train())
	toy("flopsy", 3.4, 4.0, "W", ["Jump first. Worry on the way down.", "Ellen says my stance is 'enthusiastic'. Is that good?", "Race you to the top of the wall bars!"])
	for q in [[-6.6, -12.6, -PI * 0.5], [-4.2, -12.6, PI * 0.5], [7.8, -2.6, PI]]:
		life.folk("in:training", "soldier", mid + Vector3(q[0], 0, -q[1]), q[2], life.WORK, life.AIM if q[1] > -5.0 else life.CHOP)


func _canteen() -> void:
	p("counter", 10.3, 11.6, "W")
	p("counter", 10.3, 15.6, "W")
	p("counter", 10.3, 7.6, "W")
	p("backbar", 11.9, 11.6, "W")
	p("backbar", 11.9, 15.6, "W")
	p("backbar", 11.9, 7.6, "W")
	line("stool", 8.9, 6.0, 8.9, 17.2, 9, "E")
	for x in [-5.2, 2.6]:
		for y in [-14.0, -7.0]:
			p("longtable", x, y, "S")
			for i in 4:
				p("dchair_moss", x - 1.7 + i * 1.13, y + 1.0, "S")
				p("dchair_moss", x - 1.7 + i * 1.13, y - 1.0, "N")
	for y in [7.0, 14.0]:
		p("longtable", -1.0, y, "S")
		for i in 4:
			p("dchair_moss", -2.7 + i * 1.13, y + 1.0, "S")
			p("dchair_moss", -2.7 + i * 1.13, y - 1.0, "N")
	windows("E", [-15, -10, -5, 0], "drape_rust")
	two("palm", 11.0, -18.4)
	for y in [6.5, 10.0, 13.5, 17.0]:
		p("fern", -11.6, y)
	for q in [[-5.2, -14], [-5.2, -7], [2.6, -14], [2.6, -7], [-1, 7], [-1, 14]]:
		p("pendant", q[0], q[1], "S", 6.6)
	p("pendant", 9.9, 9.6, "S", 6.0)
	p("pendant", 9.9, 13.6, "S", 6.0)
	lamp(0, 10.5, 4.6, 1.9, 15.0)
	lamp(-1.0, -10.5, 4.6, 1.9, 15.0)
	life.folk("in:canteen", "cook", at(78.1, 106.6) - O, PI * 0.5, life.WORK, life.STIR)
	life.folk("in:canteen", "cook", at(78.1, 110.4) - O, PI * 0.5, life.WORK, life.REACH)
	life.walker("in:canteen", ["waiter"], at(70.9, 95.0) - O, 0.0, 26.0, 1.1)
	for q in [[60.6, 82.0, PI], [61.7, 82.0, PI], [70.1, 80.0, 0.0], [68.4, 89.0, PI]]:
		life.folk("in:canteen", ["towns", "towna", "suit", "gown"][int(q[0]) % 4], at(q[0], q[1]) - O, q[2], life.SIT, 4.0)
	spot("m_eat", 8.0, 11.6, "EAT", "A hot meal: everyone back to full health", 0.5, func() -> void: ch.feed("canteen"))
	toy("haneda", 8.0, 3.4, "W", ["Order what you like. I'll make what's good.", "A sharp knife is a kind knife.", "Waddle has been banned from the fish drawer. Again."])


func _kitchen() -> void:
	p("range", 0, 0)
	p("backbar", -11.9, -5.0, "E")
	p("backbar", -11.9, -1.0, "E")
	p("backbar", -11.9, 3.0, "E")
	p("backbar", -11.9, 7.0, "E")
	p("longtable", 6.6, 3.4, "W")
	p("longtable", 6.6, -4.4, "W")
	p("longtable", -6.2, 1.0, "W")
	p("counter", -2.2, 11.4, "S", 0.0, 0.85)
	p("counter", 2.2, 11.4, "S", 0.0, 0.85)
	for q in [[-10.6, 10.8], [-9.4, 10.9], [-10.5, -10.6], [10.8, -11.0]]:
		p("crate", q[0], q[1])
	windows("E", [-7.0, 0, 7.0], "", true)
	windows("N", [-6.0, 0, 6.0], "", false)
	two("pendant", 6.6, 2.0, "S", 6.4)
	lamp(0, -4.0, 4.6, 1.9, 14.0)
	lamp(0, 6.0, 4.0, 1.4, 12.0)
	life.folk("in:kitchen", "cook", at(67.0, 131.2) - O, PI, life.WORK, life.STIR)
	life.folk("in:kitchen", "cook", at(72.4, 133.4) - O, -PI * 0.5, life.WORK, life.CHOP)
	life.folk("in:kitchen", "cook", at(57.6, 135.2) - O, PI * 0.5, life.WORK, life.REACH)
	life.walker("in:kitchen", ["maid"], at(64.0, 124.0) - O, PI * 0.5, 9.0, 1.1)


func _bath() -> void:
	# one long pool let into a stone surround, steps at the near end
	for q in [[Vector3(13.0, 0.5, 0.7), 0.0, 9.15], [Vector3(13.0, 0.5, 0.7), 0.0, -4.15], [Vector3(0.7, 0.5, 12.6), 6.15, 2.5], [Vector3(0.7, 0.5, 12.6), -6.15, 2.5]]:
		slab(q[0], q[1], q[2], 0.25)
	var pool := MeshInstance3D.new()
	pool.mesh = PlaneMesh.new()
	(pool.mesh as PlaneMesh).size = Vector2(11.7, 12.7)
	pool.material_override = Nature.water_mat(Color(0.10, 0.42, 0.44), Color(0.46, 0.80, 0.78), Vector2(0.012, 0.008))
	pool.position = mid + Vector3(0, 0.34, -2.5)
	pool.set_meta("keep", true)
	nodes[r].add_child(pool)
	windows("W", [-7.0, 0, 7.0], "", true)
	windows("N", [-7.0, 0, 7.0], "", false)
	for y in [-1.0, 2.5, 6.0]:
		p("lounger", 9.6, y, "W")
	p("sidet", 9.6, 0.8)
	p("sidet", 9.6, 4.3)
	two("palm", 10.6, -10.2)
	p("palm", 10.6, 10.4)
	for q in [[-7.6, -5.4], [7.6, -5.4], [-7.6, 10.4], [7.6, 10.4]]:
		p("column7", q[0], q[1])
	for q in [[-3.5, 0.0], [3.5, 0.0], [0, 6.0]]:
		p("pendant", q[0], q[1], "S", 7.5)
	lamp(0, 2.5, 4.6, 2.0, 15.0, Color(0.86, 1.0, 0.96))
	toy("waddle", 0.0, -6.0, "N", ["Waddle bath!", "No soap. Soap is enemy.", "Waddle swim forty lengths. Waddle count: one, two, forty."])


func _lab() -> void:
	# the stove stands in the middle under its copper hood, and the day goes round it
	p("range", 0, 2.0)
	rug(0, 2.0, 7.6, 6.4)
	# south of it, two long benches for cutting and measuring
	for x in [-5.4, 5.4]:
		p("longtable", x, -5.4, "S", 0.0, 0.9)
		for i in 3:
			p("stool", x - 1.5 + i * 1.5, -6.8, "N")
	for y in [-7.4, -2.6, 2.2, 7.0]:
		p("backbar", -11.9, y, "E")
	p("medcab", 9.0, 11.9, "S")
	p("medcab", -9.0, 11.9, "S")
	windows("N", [-4.8, 0.0, 4.8], "", false)
	# a corner to write it all down in
	rug(9.0, 5.6, 5.0, 6.4)
	p("desk2", 8.6, 5.6, "W")
	p("dchair_moss", 10.0, 5.6, "W")
	p("tablelamp", 8.6, 6.4, "W", 0.92)
	p("easel", 10.6, 9.4, "S")
	var inks := [Color(0.4, 0.8, 0.9), Color(0.9, 0.5, 0.2), Color(0.5, 0.9, 0.5), Color(0.9, 0.75, 0.25), Color(0.7, 0.5, 0.95), Color(0.95, 0.45, 0.55)]
	for k in 12:  # the day's brews, in a row
		life.model("in:lab", "Bottle_1", mid + Vector3((-7.0 if k < 6 else 3.9) + (k % 6) * 0.5, 0.86, 5.1), k * 0.7, 1.5, inks[k % 6])
	p("fern", -10.6, -11.0)
	p("fern", 10.8, -11.0)
	p("fern", 4.6, 10.8)
	p("fern", -4.6, 10.8)
	for q in [[-5.4, -5.4], [5.4, -5.4], [8.8, 5.6]]:
		p("pendant", q[0], q[1], "S", 6.4)
	lamp(0, -2.0, 4.6, 2.3, 15.0)
	spot("m_brew", 0, -0.4, "BREW", "Brew a potion", 0.2, func() -> void: ch.open_panel("brew", "brew"))
	toy("smanbow", 2.8, 2.0, "W", ["Don't touch the purple one. Or the other purple one.", "Magic is only cooking that answers back.", "I fixed Snowy twice this week. He says thank you. He means 'please stop'."])


func _ball() -> void:
	for x in [-26.0, -18.0, -9.5, 9.5, 18.0, 26.0]:
		p("column15", x, -9.6)
		p("column15", x, 9.6)
	windows("N", [-22, -13.8, 13.8, 22], "drape_cream", false)
	# a low stage for the band in front of the turret wall
	slab(Vector3(15.0, 0.5, 5.0), 0, 9.6, 0.25, 6)
	p("piano", -4.0, 9.4, 2.4, 0.5)
	p("harp", 2.2, 9.8, "S", 0.5)
	p("bench2", 4.8, 9.8, "S", 0.5)
	p("drape_blue", -5.4, 11.9, "S", 1.0, 1.6)
	p("drape_blue", 0, 11.9, "S", 1.0, 1.6)
	p("drape_blue", 5.4, 11.9, "S", 1.0, 1.6)
	for x in [-26.6, 26.6]:
		p("sofa_blue", x, 3.4, "E" if x < 0 else "W")
		p("chaise", x, -4.0, "E" if x < 0 else "W")
		p("sidet", x, 5.4)
	two("palm", 28.2, 10.8)
	two("palm", 28.2, -10.8)
	for x in [-22.0, -13.8, 13.8, 22.0]:
		p("bench2", x, -11.4, "N")
	for x in [-17.0, 0.0, 17.0]:
		p("crystal_chandelier", x, 0, "S", 15.5, 2.1)
	lamp(-17.0, 0, 7.6, 2.5, 20.0)
	lamp(0.0, 0, 7.6, 2.5, 20.0)
	lamp(17.0, 0, 7.6, 2.5, 20.0)
	for k in 7:  # dancers, going round each other and round the floor
		var a := TAU * k / 7.0
		var c := at(cos(a) * 11.5, 131.6 + sin(a) * 5.2) - O
		life.folk("in:ball", "gown", c, a, life.WALTZ, 0.42, 1.0, a)
		life.folk("in:ball", "suit", c, a, life.WALTZ, 0.42, 1.0, a + PI)
	life.folk("in:ball", "musician", at(2.2, 141.4, 0.5) - O, PI, life.WORK, life.PLAY)
	life.folk("in:ball", "musician", at(4.9, 141.4, 0.5) - O, PI, life.HOP)
	life.cluster("in:ball", ["gown", "suit"], at(-23.0, 133.6) - O, 4, 1.1)
	life.cluster("in:ball", ["gown", "suit"], at(22.6, 133.0) - O, 4, 1.1)
	life.walker("in:ball", ["waiter"], at(0, 124.0) - O, PI * 0.5, 40.0, 1.0)
	toy("rudolph", 6.6, 6.0, "S", ["HO HO! May I have this dance? Mind your toes!", "I asked for fireworks. Indoors. They said no.", "The cake is on the left. I've checked it. Twice."])


func _conserv() -> void:
	four("column7", 7.8, 7.8)
	for q in [[-10.4, 10.4], [0, 10.8], [10.4, 10.4], [-10.6, 3.0], [10.6, 3.0], [10.6, -4.0], [-10.4, -10.4], [10.4, -10.4]]:
		p("palm", q[0], q[1], 0.7 * q[0], 0.0, 1.25)
	for q in [[-5.2, 10.6], [5.2, 10.6], [10.6, 6.8], [10.6, -0.4], [-10.6, -4.6], [-10.6, 6.8]]:
		p("fern", q[0], q[1], q[1], 0.0, 1.5)
	# tea in the middle, under glass
	p("coffee", 0, 0, "S", 0.0, 1.25)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		p("rattan", sin(a) * 2.1, cos(a) * 2.1, PI - a + PI)
	two("bench2", 6.0, -6.4, "N")
	lamp(0, 0, 5.6, 1.8, 16.0, Color(0.96, 1.0, 0.92))
	# the way to the gardens
	p("casing3", 0, 12.4)
	spot("m_garden", 0, 9.8, "GARDENS", "Out to the potion garden", 0.3, func() -> void: ch.leave_castle(true))
	toy("melon", -3.6, 3.6, "E", ["Mind the seedlings.", "The glass keeps the cold off. I keep the children off.", "Garden's just through there. Take a basket."])


# ---------- the first floor ----------

func _south1() -> void:
	_gallery(74.0, [-60, -36, 36, 60])
	two("bust", 17.0, -2.0, "N")
	two("bust", 56.5, -2.0, "N")
	two("fern", 78.8, 0.0)


func _north1() -> void:
	_gallery(74.0, [-60, -36, 36, 60])
	two("bench2", 30.0, 2.05, "S")
	two("bust", 55.0, 2.0, "S")
	two("fern", 78.8, 0.0)


func _west1() -> void:
	_side()
	p("bust", -1.9, 12.0, "E")
	p("bust", -1.9, -12.0, "E")


func _east1() -> void:
	_side()
	p("bust", 1.9, 12.0, "W")
	p("bust", 1.9, -12.0, "W")


func _signals() -> void:
	for x in [-9.6, -7.9]:
		p("radio", x, 9.4, "S")
	for y in [-6.0, -4.2, -2.4, 0.6, 2.4, 4.2]:
		p("radio", -11.3, y, "E")
	p("desk2", -4.0, 0.0, "S")
	p("dchair_moss", -4.0, 1.5, "S")
	p("radio", 2.4, 0.0, "S", 0.0, 1.2)
	p("desk2", 7.0, -3.5, "W")
	p("dchair_moss", 8.6, -3.5, "W")
	windows("S", [-7.5, 0, 7.5], "drape_rust")
	p("libbay", 9.6, 9.3, "S", 0.0, 0.94)
	p("sofa_moss", 8.0, 3.6, "W")
	p("coffee", 6.0, 3.6, "S", 0.0, 0.8)
	p("globe", -9.4, -7.4, "E")
	two("pendant", 5.0, 0, "S", 6.5)
	lamp(-3.0, 0, 4.4, 1.8, 14.0)
	spot("m_sig", 2.4, -1.4, "RADIO", "Ask for news", 0.2, func() -> void: ch.news())
	toy("paddington", -2.0, 2.6, "S", ["Glenwood to everywhere. Everywhere to Glenwood. Lovely and clear.", "I keep a sandwich behind the third dial. It's the warmest.", "If a bell rings, don't panic. If I panic, panic."])


func _map() -> void:
	p("roundmap", 0, 0, 0.6)
	windows("S", [-6.5, 0, 6.5], "drape_cream")
	two("libbay", 7.2, 9.3, "S", 0.0, 0.94)
	two("readtable", 8.4, -2.0, "W")
	two("globe", 8.6, 4.2)
	two("arclamp", 9.6, -6.6, "W")
	p("chandelier", 0, 0, "S", 6.5, 0.8)
	lamp(0, 0, 4.4, 2.0, 13.0)
	spot("m_map", 0, -3.2, "TRAVEL", "Pick somewhere to go", 0.2, func() -> void: ch.open_panel("travel"))


func _dragon() -> void:
	p("desk2", 0, 4.6, "S", 0.0, 1.45)
	p("throne_king", 0, 6.9, "S", 0.0, 0.85)
	p("hourglass", -1.6, 4.9, "S", 1.33)
	p("hearth", 9.4, -1.0, "W")
	fire(8.6, -1.0)
	p("sofa_rust", 5.0, 1.8, "S")
	p("sofa_rust", 5.0, -3.8, "N")
	p("coffee", 5.0, -1.0)
	windows("S", [-6, 0, 6], "drape_rust")
	p("libbay", -7.4, 9.3, "S", 0.0, 0.94)
	p("globe", -7.6, 0.4, "E")
	p("armwall", -9.6, 4.6, "E")
	p("tiered_chandelier", 0, 0, "S", 6.5, 0.9)
	lamp(-2.0, 0, 4.4, 1.7, 12.0)
	toy("dragon", -3.6, 1.0, "E", ["I had a plan for today. It's on fire. That was the plan.", "William says knock first. It's MY office.", "From the roof you can see the whole kingdom. I check on it every morning."])


func _games() -> void:
	p("billiard", -8.0, 0.4, "S", 0.0, 1.25)
	p("billiard", 0.4, 0.4, "S", 0.0, 1.25)
	windows("S", [-11, -5.5, 0, 5.5, 11], "drape_cream")
	for y in [-4.0, 3.6]:
		p("coffee", 9.4, y)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			p("tub_rust", 9.4 + sin(a) * 1.6, y + cos(a) * 1.6, PI - a + PI)
	p("counter", -12.0, 8.0, "S")
	p("backbar", -12.0, 9.5, "S")
	line("stool", -13.6, 6.5, -10.4, 6.5, 4, "N")
	p("target", 13.9, 8.6, "W", 0.6, 0.7)
	p("palm", 13.4, -8.6)
	p("pendant", 9.4, -4.0, "S", 6.5)
	p("pendant", 9.4, 3.6, "S", 6.5)
	lamp(-5.0, 0, 4.0, 1.8, 13.0)
	lamp(9.0, 0, 4.4, 1.5, 12.0)
	toy("sheepy", -4.0, 2.6, "S", ["Winner pays for dinner. That's how a business works.", "I don't cheat. I read the small print.", "Blue corner pocket. Watch. No, watch."])


func _cinema() -> void:
	p("screen", 0, 19.2, "S", 0.0, 1.9)
	for row in 7:  # stepped rows, an aisle up the middle
		var y := 10.0 - row * 3.2
		var h := row * 0.34
		if row > 0:
			for s in [-1.0, 1.0]:
				slab(Vector3(9.4, h, 3.2), s * 6.2, y - 0.3, h * 0.5, 6)
			slab(Vector3(3.0, h, 3.2), 0, y - 0.3, h * 0.5, 5, true)
		for s in [-1.0, 1.0]:
			line("cinseat", s * 6.2 - 3.9, y, s * 6.2 + 3.9, y, 9, "N", h)
	two("sconce2", 12.2, 6.0, "W", 2.6)
	two("sconce2", 12.2, -6.0, "W", 3.4)
	lamp(0, 14.5, 4.4, 1.6, 15.0, Color(0.66, 0.76, 1.0))
	lamp(0, -10.0, 5.6, 1.0, 13.0, Color(1.0, 0.72, 0.5))
	toy("boubou", 7.0, 15.0, "N", ["Is there popcorn? There should be popcorn.", "I've seen this one. The bears win.", "Sophie cried at the end. I had something in my eye."])


func _music() -> void:
	p("piano", 0, 8.0, 2.6, 0.0, 1.35)
	p("harp", 7.0, 10.0, 2.4, 0.0, 1.3)
	p("gramophone", -10.9, 12.0, "E", 0.0, 1.2)
	windows("E", [-14, -7, 0, 7, 14], "drape_rust")
	for row in 3:
		for x in [-5.0, 0.0, 5.0]:
			p("bench2", x, 0.5 - row * 2.6, "N")
	p("sofa_blue", -3.0, -13.0, "N")
	p("sofa_blue", 3.0, -13.0, "N")
	p("palm", 10.6, 17.6)
	p("palm", -10.8, 17.6)
	p("palm", -10.8, -17.6)
	p("bust", -11.2, 4.0, "E")
	p("bust", -11.2, -5.0, "E")
	p("crystal_chandelier", 0, 8.0, "S", 6.5, 0.8)
	p("crystal_chandelier", 0, -7.0, "S", 6.5, 0.8)
	lamp(0, 8.0, 4.2, 1.9, 15.0)
	lamp(0, -8.0, 4.2, 1.6, 15.0)
	spot("m_piano", -2.2, 5.0, "PLAY", "Play the piano", 0.2, func() -> void: tune("lullaby", 0.0, 8.0))
	toy("pretzy", 4.0, 13.0, "S", ["Come in, come in! Sit anywhere.", "I only know one song. It's a very good one.", "Clap even if you don't like it. Especially then."])


func _infirmary() -> void:
	for y in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		p("hospbed", 10.9, y, "W")
	for y in [4.0, 8.0]:
		p("hospbed", -10.9, y, "E")
	windows("N", [-7, 0, 7], "drape_cream", false)
	p("medcab", -11.9, -2.0, "E")
	p("medcab", -11.9, -4.0, "E")
	p("desk2", -5.0, -4.0, "E")
	p("dchair_moss", -6.6, -4.0, "E")
	p("bench2", 0, 2.0, "S")
	p("palm", -10.6, -10.6)
	two("pendant", 4.5, 0, "S", 6.5)
	lamp(0, 0, 4.4, 2.1, 15.0, Color(1.0, 0.95, 0.86))
	spot("m_heal", -3.4, -4.0, "PATCH UP", "Have everybody's seams looked at", 0.5, func() -> void: ch.feed("infirmary"))
	toy("littlebright", -3.0, -6.4, "E", ["Hold still. This won't hurt. It tickles a bit.", "Stitches, tea, and no fighting until teatime.", "Sophie did that bandage. Isn't it neat?"])
	toy("sophie", 7.6, -2.0, "W", ["I've done nine bandages today. Ten! Ten if you let me.", "Little Bright says I'm nearly ready.", "Where does it hurt? Everywhere? Oh good. I mean, oh dear."])


func _king() -> void:
	p("hearth", -11.9, 0, "E")
	fire(-11.0, 0)
	p("sofa_blue", -8.0, 2.9, "S")
	p("sofa_blue", -8.0, -2.9, "N")
	p("coffee", -8.0, 0)
	p("desk2", 4.0, 2.0, "S", 0.0, 1.15)
	p("dchair_blue", 4.0, 3.8, "S")
	p("hourglass", 2.85, 2.2, "S", 1.06)
	p("wingback", 3.1, -0.4, -0.3)
	p("wingback", 5.0, -0.4, 0.3)
	p("libbay", 11.8, -4.0, "W", 0.0, 0.94)
	p("libbay", 11.8, 0.0, "W", 0.0, 0.94)
	p("libbay", 11.8, 4.0, "W", 0.0, 0.94)
	windows("N", [-7, 0, 7], "drape_blue", false)
	p("scope", 8.0, 8.6, 0.5)
	p("globe", -5.0, 8.4, "S")
	p("armplinth", 0, -4.0)
	p("crystal_chandelier", 0, 0, "S", 6.5, 0.85)
	lamp(0, 0, 4.4, 1.9, 14.0)


func _queen() -> void:
	p("hearth", 11.9, 0, "W")
	fire(11.0, 0)
	p("sofa_rust", 8.0, 2.9, "S")
	p("sofa_rust", 8.0, -2.9, "N")
	p("coffee", 8.0, 0)
	for q in [[-4.0, 4.0], [-7.0, 1.4], [-7.6, 6.0]]:  # Hannah draws the maps and the stories, so: a studio
		p("easel", q[0], q[1], -0.6)
	p("readtable", -4.0, -4.0)
	p("dchair_blue", -4.0, -5.3, "N")
	windows("N", [-7, 0, 7], "drape_cream", false)
	p("chaise", 3.2, 9.4, "S")
	p("secretary_desk", -11.6, 0.0, "E")
	p("dchair_blue", -10.2, 0.0, "W")
	p("palm", -10.6, 10.4)
	p("harp", 9.4, 8.8, 0.6, 0.0, 1.2)
	p("crystal_chandelier", 0, 0, "S", 6.5, 0.85)
	lamp(0, 0, 4.4, 1.9, 14.0)


func _yours() -> void:
	rug(0, 1.2, 9.0, 7.0)
	p("sofa_moss", 0, 3.4, "S")
	p("coffee", 0, 1.0)
	two("libbay", 11.9, 2.0, "W", 0.0, 1.0)
	p("secretary_desk", -11.5, -3.0, "E")
	p("dchair_moss", -10.1, -3.0, "W")
	p("hourglass", -11.6, -3.4, "E", 1.54)
	p("chaise", -7.0, 9.6, "S")
	p("gramophone", 7.0, -9.0, "N")
	two("fern", 11.0, -11.0)
	two("painting_a", 5.4, -12.24, "N", 3.9, 1.9)
	two("wingback", 2.8, 0.8, "W")
	windows("N", [-7, 7], "drape_rust", false)
	two("palm", 10.6, 10.4)
	two("bust", 10.9, -4.0, "W")
	p("casing3", 0, 12.4)
	p("tiered_chandelier", 0, 0, "S", 6.5, 0.9)
	lamp(0, 0, 4.4, 1.9, 14.0)
	spot("m_room", 0, 9.6, "YOUR ROOM", "Go in and decorate", 0.3, func() -> void: ch.enter_room())


# ---------- under the domes ----------

func _beds() -> void:
	p("lift", 0, -16.9, "N")
	p("moonlamp", 0, 0, "S", 12.5, 1.5)
	for k in 8:  # low seats round the wall, and lamps between them
		var a := TAU * (k + 0.5) / 8.0
		p("sofa_blue" if k % 2 else "sofa_moss", sin(a) * 17.4, cos(a) * 17.4, a + PI - PI)
		p("sconce2", sin(a + 0.39) * 18.9, cos(a + 0.39) * 18.9, -(a + 0.39), 2.6) if k != 3 else null
	lamp(0, 0, 9.0, 2.3, 24.0, Color(0.86, 0.88, 1.0))
	lamp(0, 0, 2.6, 0.9, 16.0, Color(1.0, 0.78, 0.5))
	spot("m_down", 0, -14.6, "LIFT: DOWN", "Ride down to the Grand Stair", 0.3, func() -> void: ch.travel_to(at(-7.6, 76.9, 0.2), PI))


func _landing() -> void:
	p("lift", 0, -3.7, "N")
	two("tub_rose", 3.4, 1.6, "W")
	two("fern", 4.0, 4.3)
	two("sconce2", 4.72, 0.0, "W", 2.4)
	lamp(0, 0.5, 3.6, 1.5, 9.0)
	spot("m_clubdown", 0, -1.4, "LIFT: DOWN", "Ride down to the Grand Stair", 0.3, func() -> void: ch.travel_to(at(7.6, 76.9, 0.2), PI))


func _club() -> void:
	p("firepit", 0, 0)
	fire(0, 0, 1.2)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0 + PI
		if k in [0, 11]:
			continue
		p("nook", sin(a) * 8.75, cos(a) * 8.75, -a, 0.0, 0.98)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		p(["tub_rose", "tub_cream", "tub_rust"][k % 3], sin(a) * 3.1, cos(a) * 3.1, -a)
	lamp(0, 0, 5.4, 1.8, 13.0, Color(1.0, 0.80, 0.66))
	toy("hedwig", 2.0, 6.0, "S", ["Who let YOU up here? ...Fine. Sit.", "Best window in the castle. It's mine. The label says so.", "Meeting's at nine. Topic: you lot making noise."])


# ---------- music ----------

static var _note: AudioStreamWAV
var _playing: Node
## Semitones above middle C, and beats. Two little tunes made for the castle.
const TUNES := {"waltz": [150.0, [[7, 1], [12, 1], [16, 1], [14, 2], [12, 1], [11, 1], [14, 1], [19, 1], [17, 3], [16, 1], [14, 1], [12, 1], [9, 2], [12, 1], [11, 1], [7, 1], [11, 1], [12, 3]], [[-12, 0], [-5, 0], [-7, 0], [-5, 0], [-12, 0], [-8, 0], [-5, 0], [-12, 0]]],
	"lullaby": [92.0, [[12, 1], [11, 1], [7, 1], [9, 2], [4, 1], [5, 1], [7, 1], [9, 1], [7, 3], [12, 1], [14, 1], [16, 1], [14, 2], [9, 1], [11, 1], [9, 1], [7, 1], [0, 3]], [[-12, 0], [-7, 0], [-12, 0], [-5, 0], [-12, 0], [-7, 0], [-5, 0], [-12, 0]]]}


## One plucked string, worked out rather than recorded.
static func note() -> AudioStreamWAV:
	if _note == null:
		var n := 22050 * 2
		var data := PackedByteArray()
		data.resize(n * 2)
		for i in n:
			var s := i / 22050.0
			var v := 0.0
			for k in range(1, 7):
				v += sin(TAU * 261.63 * k * s * (1.0 + 0.0004 * k * k)) * exp(-s * (1.6 + 1.3 * k)) / pow(k, 1.25)
			data.encode_s16(i * 2, int(clampf(v * 0.34 * minf(s * 400.0, 1.0), -1.0, 1.0) * 32000.0))
		_note = AudioStreamWAV.new()
		_note.format = AudioStreamWAV.FORMAT_16_BITS
		_note.mix_rate = 22050
		_note.data = data
	return _note


func tune(which: String, x: float, y: float) -> void:
	if _playing:
		_playing.queue_free()
	var host := Node3D.new()
	nodes[here if here != "" else "lounge"].add_child(host)
	host.position = mid_of(here) + Vector3(x, 1.2, -y)
	_playing = host
	var T: Array = TUNES[which]
	var beat: float = 60.0 / T[0]
	var when := 0.0
	var tw := host.create_tween()
	tw.set_parallel(true)
	for turn in 2:
		var bar := 0
		var start := when
		for q in T[1]:
			tw.tween_callback(_pluck.bind(host, int(q[0]), -6.0)).set_delay(when)
			when += beat * q[1]
		while start + bar * beat * 3.0 < when - 0.01:
			var root: int = T[2][bar % T[2].size()][0]
			tw.tween_callback(_pluck.bind(host, root, -9.0)).set_delay(start + bar * beat * 3.0)
			for k in [1, 2]:
				tw.tween_callback(_pluck.bind(host, root + 7, -15.0)).set_delay(start + (bar * 3.0 + k) * beat)
				tw.tween_callback(_pluck.bind(host, root + 12, -15.0)).set_delay(start + (bar * 3.0 + k) * beat)
			bar += 1
	tw.chain().tween_interval(2.0)
	tw.chain().tween_callback(host.queue_free)


func _pluck(host: Node3D, semi: int, db: float) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = note()
	a.pitch_scale = pow(2.0, semi / 12.0)
	a.volume_db = db
	a.unit_size = 9.0
	host.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


static func mid_of(id: String) -> Vector3:
	var q: Array = ROOMS[id if id != "" else "lounge"]
	return Vector3((q[1] + q[3]) * 0.5, q[5], -(q[2] + q[4]) * 0.5)


func _spots() -> void:
	_begin("landing")
	club_door = Node3D.new()
	club_door.position = Vector3(0, 25, -145)
	nodes["landing"].add_child(club_door)
	W = ManorWalls.new()
	for s in [-1.0, 1.0]:
		W.block(Vector3(1.48, 4.16, 0.16), Vector3(s * 0.75, 2.08, 0), 6)
		W.block(Vector3(0.05, 0.9, 0.24), Vector3(s * 0.14, 1.5, 0), 3)
	club_door.add_child(W.done(ManorWalls.material(ROOMS["landing"][7])))
	W = null
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(3.0, 4.2, 0.4)
	cs.position.y = 2.1
	sb.add_child(cs)
	club_door.add_child(sb)
	club_door.set_meta("keep", true)
	spot("m_knock", 0, 3.6, "KNOCK", "Knock on the door", 0.3, _knock)


## The club: all the girls who aren't rabbits (the toy list's twelve). The door opens if you're playing as one of them.
const MEMBERS := ["hedwig", "edith", "melon", "pretzy", "sophie", "littlebright", "smanbow", "grey", "isabel", "fortuna", "pip", "eevee"]
const NO := ["HEDWIG: Members only. Go away.", "HEDWIG: You're not on the list. I wrote the list.", "MELON: Sorry, dear. Bring one of us along and let her do the knocking."]
var _nos := 0


func _knock() -> void:
	if ch.main.player.kit_id in MEMBERS:
		open_club(true)
		return
	SFX.play("ui_back", -4.0)
	var said: PackedStringArray = NO[_nos % NO.size()].split(": ")
	_nos += 1
	ch.radio(said[0], said[1], 3.6, true)


func open_club(on: bool) -> void:
	if club_door.visible != on:
		return
	club_door.visible = not on
	(club_door.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).set_deferred("disabled", on)
	if on:
		SFX.play("place", -2.0)


## Toys in your squad aren't also at home; and after dark, they're all in bed.
func refresh() -> void:
	for id in stood:
		var away: bool = ch.main.toys.any(func(t): return t.kit_id == id) or (ch.day.is_night() and id != "hedwig")
		stood[id]["node"].visible = not away
		stood[id]["away"] = away


# ---------- what you can see from here ----------

func is_shown(id: String) -> bool:
	return visible and (nodes[id] as Node3D).visible


func room_at(q: Vector3) -> String:
	var l := q - O
	for id in ROOMS:
		var v: Array = ROOMS[id]
		if l.y > v[5] - 0.6 and l.y < v[6] + 0.4 and l.x >= v[1] and l.x <= v[3] and -l.z >= v[2] and -l.z <= v[4]:
			if not ROUND.has(id) or Vector2(l.x - (v[1] + v[3]) * 0.5, -l.z - (v[2] + v[4]) * 0.5).length() < ROUND[id] + 0.4:
				return id
	return ""


var _seen := {}
var _eye := Vector2.ZERO


## Look through every doorway you can see, and through the doorways beyond those, narrowing the view each time.
func _look(id: String, dir: float, wide: float, deep: int, came: int) -> void:
	_seen[id] = true
	if deep > 7:
		return
	for i in links[id].size():
		var d: Array = links[id][i]
		if d[0] == "club" and club_door != null and club_door.visible:
			continue
		var a: Vector2 = d[1] - _eye
		var b: Vector2 = d[2] - _eye
		var near := Geometry2D.get_closest_point_to_segment(_eye, d[1], d[2]).distance_to(_eye)
		if near < 0.9:
			if deep < 2 and not _seen.has(d[0]):
				_look(d[0], dir, wide, deep + 1, i)
			continue
		var h := absf(a.angle_to(b)) * 0.5
		var m := (a.normalized() + b.normalized()).angle()
		if wide >= PI - 0.01:
			_look(d[0], m, h, deep + 1, i)
			continue
		if deep > 0 and _seen.has(d[0]) and deep > 4:
			continue
		var off := angle_difference(dir, m)
		var lo := maxf(-wide, off - h)
		var hi := minf(wide, off + h)
		if hi - lo > 0.002:
			# only if the doorway is on the far side of the one we came through
			_look(d[0], dir + (lo + hi) * 0.5, (hi - lo) * 0.5, deep + 1, i)


var hold := false  # a picture is being taken from somewhere else


func look() -> void:
	if not hold:
		look_from(ch.main.camera_rig.cam.global_position)


func look_from(cam: Vector3) -> void:
	var me: Vector3 = ch.main.player.global_position
	var r0 := room_at(cam)
	var r1 := room_at(me + Vector3(0, 0.5, 0))
	if r0 == "":
		r0 = r1 if r1 != "" else here
	_seen = {}
	_eye = Vector2(cam.x - O.x, cam.z - O.z)
	if r0 != "":
		_look(r0, 0.0, PI, 0, -1)
	if r1 != "":
		_seen[r1] = true
	for id in nodes:
		(nodes[id] as Node3D).visible = _seen.has(id)
	if r1 != "" and r1 != here:
		here = r1
		ch.main.hud.show_banner(ROOMS[here][0], "", 1.6)
	if here == "club" and r1 == "landing":
		open_club(false)


func tick(delta: float) -> void:
	look()
	var now := Time.get_ticks_msec() * 0.001
	for f in flames:
		if is_shown(f[1]):
			(f[0] as OmniLight3D).light_energy = 2.2 + 0.35 * sin(now * 9.0) * sin(now * 5.3)
	var pp: Vector3 = ch.main.player.global_position
	for id in stood:
		var q: Dictionary = stood[id]
		if not is_shown(q["room"]):
			continue
		var n: Node3D = q["node"]
		var to := pp - n.global_position
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z) if to.length() < 4.0 else float(q["yaw"]), 1.0 - exp(-4.0 * delta))
		var br := sin(now * 1.9 + float(q["phase"]))
		n.scale = Vector3(1.0 - 0.008 * br, 1.0 + 0.016 * br, 1.0 - 0.008 * br)
	if beds:
		beds.tick(delta)
	_slow -= delta
	if _slow <= 0.0:
		_slow = 2.0
		refresh()


var _slow := 0.0


## Weapons on the lit walls and the plinths: the ones the toys really carry.
func _weapons() -> void:
	# the toys' own, hung in pairs and crossed
	var on_wall := ["katana", "greatsword", "axe", "spear", "scythe", "bostaff", "rapier", "cleaver", "twin", "tonfa", "yanagiba", "smallhammer"]
	var i := 0
	for q in [[-9.9, 9.4, "S"], [-6.5, 9.4, "S"], [6.5, 9.4, "S"], [9.9, 9.4, "S"], [-11.4, -7.0, "E"], [-11.4, -3.5, "E"], [-11.4, 0.0, "E"], [-11.4, 3.5, "E"], [-11.4, 7.0, "E"], [11.4, 7.0, "W"], [11.4, -7.0, "W"]]:
		for side in [-1.0, 1.0]:
			blade(on_wall[i % on_wall.size()], q[0], q[1], 1.75, q[2], side * 0.62, 2.1)
		i += 1
	for k in 4:  # and the great ones on their own, each under its own light
		blade(["eventide", "duskhammer", "nightpiercer", "stormhammer"][k], -6.0 + k * 4.0, 0, 2.3, "S", 0.5, 1.9)


## A real weapon out of the game, hung flat at height h, `long` metres from end to end and turned by `roll`.
func blade(look: String, x: float, y: float, h: float, face: String, roll: float, long := 1.9) -> void:
	var n := Node3D.new()
	n.set_meta("keep", true)
	nodes[r].add_child(n)
	var inner := Node3D.new()
	n.add_child(inner)
	if look in Arsenal.LOOKS:
		inner.add_child(Arsenal.build(look))
	else:
		Plush.part(inner, look, null, Vector3.ZERO, Vector3.ONE)
	var box := AABB()
	for m in inner.find_children("*", "MeshInstance3D", true, false):
		var to_inner := Transform3D()
		var q: Node3D = m
		while q != inner:
			to_inner = q.transform * to_inner
			q = q.get_parent()
		var b: AABB = to_inner * (m as MeshInstance3D).get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	# its longest side along the wall, its next longest up it
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return box.size[a] > box.size[b])
	var axes := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	axes[order[0]] = Vector3.RIGHT
	axes[order[1]] = Vector3.UP
	axes[order[2]] = Vector3.BACK
	var flat := Basis(axes[0], axes[1], axes[2])
	if flat.determinant() < 0.0:
		axes[order[2]] = Vector3.FORWARD
		flat = Basis(axes[0], axes[1], axes[2])
	var k: float = long / maxf(box.size[order[0]], 0.01)
	inner.transform = Transform3D(flat.scaled(Vector3.ONE * k), -(flat * box.get_center()) * k)
	n.position = mid + Vector3(x, h, -y)
	n.basis = Basis(Vector3.UP, yaw_of(face)) * Basis(Vector3.BACK, roll)
