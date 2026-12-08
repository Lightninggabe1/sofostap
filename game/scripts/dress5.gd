extends RefCounted
## Chapter 5's dressing pass (design/ch5-fill-and-materials.md): every room and corner of the
## palace gets the things its people would really have about them, 5–10 props each, set as
## furniture groups ("kits") against the walls, never in a doorway, a route or a gameplay spot.
##
## A kit is placed at a point on a wall face with the direction it faces into the room. In
## the kit's own frame +z points out of the wall into the room and +x runs along the wall.
## Quaternius and Kenney models face +z; Kenney desk chairs face -z (the sitter faces the desk).

var R  # rooms5.gd: its helpers (model, k, box, slab, lamp, folk, _rug, colours)
var L  # PalaceLife
var rng := RandomNumberGenerator.new()

const WOOD := Color(0.55, 0.38, 0.24)
const WOOD_DK := Color(0.32, 0.2, 0.12)
const OAK := Color(0.3, 0.19, 0.11)
const LEATHER := Color(0.45, 0.14, 0.12)
const GOLD := Color(1.0, 0.8, 0.32)
const BRASS := Color(0.85, 0.65, 0.3)
const WHITE := Color(0.96, 0.95, 0.92)
const STEEL := Color(0.72, 0.75, 0.78)
const WARM := Color(1.0, 0.78, 0.45)
const VASES := [Color(0.25, 0.4, 0.75), Color(0.85, 0.82, 0.75), Color(0.6, 0.15, 0.2), Color(0.2, 0.45, 0.35), Color(0.9, 0.75, 0.3)]


func _init(rooms) -> void:
	R = rooms
	L = rooms.L
	rng.seed = 808


# ---------- placing in a kit's frame ----------

## The world point (x, z) of the kit-frame offset (lx, lz) from origin o, turned by yaw.
func at(o: Vector2, yaw: float, lx: float, lz: float) -> Vector2:
	return o + Vector2(lx * cos(yaw) + lz * sin(yaw), -lx * sin(yaw) + lz * cos(yaw))


func m(name: String, o: Vector2, yaw: float, lx: float, lz: float, ryaw := 0.0, scl = 1.0, col := Color.WHITE, y := 0.0) -> void:
	var p := at(o, yaw, lx, lz)
	R.model(name, p.x, p.y, yaw + ryaw, scl, col, y)


func kn(name: String, o: Vector2, yaw: float, lx: float, lz: float, ryaw := 0.0, s := 2.0, y := 0.0) -> void:
	var p := at(o, yaw, lx, lz)
	R.k(name, p.x, p.y, yaw + ryaw, s, y)


func bx(o: Vector2, yaw: float, lx: float, lz: float, size: Vector3, col: Color, y0 := 0.0, glow := 0.0) -> void:
	var p := at(o, yaw, lx, lz)
	R.box(p.x, p.y, size, col, yaw, y0, glow)


func glow(o: Vector2, yaw: float, lx: float, lz: float, y: float, col := WARM, r := 0.22) -> void:
	var p := at(o, yaw, lx, lz)
	L.bit(R.F, "ball", Vector3(p.x, y, p.y), col, Vector3.ONE * r, 0.0, 2.6, col)


func vase_col() -> Color:
	return VASES[rng.randi() % VASES.size()]


# ---------- kits ----------

## An armchair by a lamp: rug, chair, side table with a lamp and books, footstool, a plant.
func reading_nook(o: Vector2, yaw: float, chair := LEATHER) -> void:
	kn("rugRound", o, yaw, 0.0, 1.7, 0.0, 1.6)
	kn("loungeChairRelax", o, yaw, 0.0, 1.2, 0.0, 1.9)
	kn("sideTable", o, yaw, 1.5, 0.55, 0.0, 1.6)
	kn("lampRoundTable", o, yaw, 1.6, 0.5, 0.0, 2.0, 0.61)
	glow(o, yaw, 1.6, 0.5, 1.05, WARM, 0.18)
	m("Book_Stack_1", o, yaw, 1.25, 0.6, 0.4, 0.8, Color.WHITE, 0.62)
	m("Stool", o, yaw, 0.0, 2.7, 0.0, Vector3(0.9, 0.55, 0.9), chair)
	kn("pottedPlant", o, yaw, -1.5, 0.5, 0.0, 2.2)


## A writing desk: desk, chair, lamp, papers, a book, a low bookcase, a waste basket.
func writing_desk(o: Vector2, yaw: float) -> void:
	kn("desk", o, yaw, 0.0, 0.65, 0.0, 2.0)
	kn("chairDesk", o, yaw, 0.0, 1.75, PI, 1.8)  # the sitter faces the desk (Kenney seats face +Z)
	kn("lampSquareTable", o, yaw, 0.55, 0.45, 0.0, 1.8, 0.76)
	glow(o, yaw, 0.55, 0.45, 1.2, WARM, 0.14)
	m("Scroll_1", o, yaw, -0.25, 0.7, 0.3, 1.2, Color.WHITE, 0.77)
	m("Book_Stack_2", o, yaw, -0.5, 0.45, -0.2, 0.8, Color.WHITE, 0.77)
	kn("bookcaseOpenLow", o, yaw, 1.7, 0.3, 0.0, 2.0)
	m("Bucket_Wooden_1", o, yaw, -1.1, 0.5, 0.0, 0.8, WOOD_DK)


## A sideboard against the wall: cabinet, vases, a candelabra, a chalice, a picture above, a plant.
func sideboard(o: Vector2, yaw: float, wood := WOOD_DK, picture := true) -> void:
	m("Cabinet", o, yaw, 0.0, 0.2, 0.0, 1.15, wood)
	m("Vase_4", o, yaw, -0.45, 0.2, 0.0, 0.8, vase_col(), 1.15)
	m("CandleStick_Triple", o, yaw, 0.4, 0.2, 0.0, 1.2, BRASS, 1.15)
	glow(o, yaw, 0.4, 0.2, 1.75, WARM, 0.1)
	m("Chalice", o, yaw, 0.05, 0.25, 0.0, 1.0, GOLD, 1.15)
	if picture:
		var p := at(o, yaw, 0.0, 0.04)
		L.painting(R.F, Vector3(p.x, 2.7, p.y), Vector3(sin(yaw), 0, cos(yaw)), 1.8, 1.3)
	kn("pottedPlant", o, yaw, 1.35, 0.35, 0.0, 2.2)


## A wash corner: basin, mirror, towel rail with a towel, bucket, wall cabinet, soap.
func wash_corner(o: Vector2, yaw: float) -> void:
	kn("bathroomSink", o, yaw, 0.0, 0.3, 0.0, 1.8)
	kn("bathroomMirror", o, yaw, 0.0, 0.08, 0.0, 1.8, 1.25)
	kn("bathroomCabinet", o, yaw, -0.95, 0.2, 0.0, 1.6, 1.3)
	bx(o, yaw, 0.95, 0.06, Vector3(0.7, 0.04, 0.04), STEEL, 1.1)
	bx(o, yaw, 0.95, 0.1, Vector3(0.5, 0.6, 0.03), Color(0.85, 0.9, 0.95), 0.55)
	m("Bucket_Metal", o, yaw, 1.0, 0.45, 0.0, 0.8, STEEL)
	bx(o, yaw, 0.2, 0.25, Vector3(0.12, 0.05, 0.08), Color(0.95, 0.85, 0.6), 1.13)


## Storage along a wall: two shelf units, crates, a barrel, a sack, a metal crate on top.
func storage_wall(o: Vector2, yaw: float) -> void:
	m("Shelf_Arch", o, yaw, -0.7, 0.17, 0.0, 1.1, WOOD)
	m("Shelf_Arch", o, yaw, 0.7, 0.17, 0.0, 1.1, WOOD)
	m("Crate_Wooden", o, yaw, 2.0, 0.55, 0.15, 1.0, WOOD)
	m("Crate_Metal", o, yaw, 2.0, 0.55, -0.1, 0.8, STEEL, 0.93)
	m("Barrel", o, yaw, -2.0, 0.5, 0.0, 1.0, WOOD)
	m("Bag", o, yaw, -1.9, 1.3, 0.6, 0.9)
	m("SmallBottles_1", o, yaw, 0.7, 0.2, 0.0, 1.2, Color.WHITE, 1.1)


## A sitting group: sofa against the wall, two chairs, a coffee table on a rug, cushions, a plant.
func sitting_group(o: Vector2, yaw: float, sofa := "loungeSofa") -> void:
	kn("rugRectangle", o, yaw, 0.0, 2.1, 0.0, 1.7)
	kn(sofa, o, yaw, 0.0, 0.5, 0.0, 2.0)
	kn("loungeChair", o, yaw, 2.0, 2.4, -PI * 0.5, 1.9)
	kn("loungeChair", o, yaw, -2.0, 2.4, PI * 0.5, 1.9)
	kn("tableCoffee", o, yaw, 0.0, 2.2, 0.0, 1.7)
	kn("pillow", o, yaw, -0.6, 0.45, 0.0, 1.6, 0.35)
	m("Vase_4", o, yaw, 0.2, 2.2, 0.0, 0.5, vase_col(), 0.4)
	kn("pottedPlant", o, yaw, 2.6, 0.4, 0.0, 2.4)


## A glass case on a plinth with something precious in it.
func display_case(p: Vector2, yaw: float, item: String, scl := 1.0, col := Color.WHITE, y := 1.0) -> void:
	R.box(p.x, p.y, Vector3(1.4, 0.95, 1.0), OAK, yaw)
	R.model(item, p.x, p.y, yaw, scl, col, y)
	var glass: Material = R.ch._arch("glass", Color(0.75, 0.88, 0.95), 0.1)
	R.ch._bx(R.F, Vector3(1.3, 0.9, 0.9), Vector3(p.x, 1.4, p.y), glass, false)
	L.bit(R.F, "box", Vector3(p.x, 1.87, p.y), BRASS, Vector3(1.36, 0.05, 0.96), yaw)


## A small round table with chairs round it (tea, cards, a quick drink).
func tea_table(p: Vector2, n := 3, cloth := WHITE) -> void:
	R.k("tableRound", p.x, p.y, 0.0, 1.6)
	L.bit(R.F, "cyl", Vector3(p.x, 0.6, p.y), cloth, Vector3(1.3, 0.02, 1.3))
	for i in n:
		var a := i * TAU / n + 0.4
		var c := p + Vector2(cos(a), sin(a)) * 1.25
		R.model("Chair_1", c.x, c.y, R.mface(p.x - c.x, p.y - c.y), 0.95, WOOD)
	R.model("Mug", p.x + 0.2, p.y, 0.0, 0.9, WHITE, 0.6)
	R.model("Chalice", p.x - 0.25, p.y + 0.1, 0.0, 0.9, GOLD, 0.6)


## A workbench corner (potting, mending, the smithy): bench, tools on a rack, bucket, barrel, crate.
func work_corner(o: Vector2, yaw: float) -> void:
	m("Workbench", o, yaw, 0.0, 0.6, 0.0, 1.0, WOOD)
	m("Peg_Rack", o, yaw, 0.0, 0.06, 0.0, 1.2, WOOD_DK, 1.7)
	m("Axe_Bronze", o, yaw, -0.3, 0.12, 0.0, 0.8, Color.WHITE, 1.3)
	m("Bucket_Wooden_1", o, yaw, 1.6, 0.6, 0.0, 1.0, WOOD)
	m("Barrel", o, yaw, -1.7, 0.5, 0.0, 1.0, WOOD)
	m("Crate_Wooden", o, yaw, 2.3, 1.6, 0.3, 0.9, WOOD)
	m("Rope_1", o, yaw, -0.5, 1.5, 0.0, 1.2)


# ---------- the rooms ----------

func build() -> void:
	_study_wing()
	_staff_wing()
	_hall_corners()
	_courtyard_corners()


func _study_wing() -> void:
	R.F = "hall"
	# King's study: a sideboard by the north bookcases, a reading chair by the fire
	sideboard(Vector2(-169.0, 30.55), 0.0)
	reading_nook(Vector2(-165.5, 54.0), R.mface(-1, -1))
	# secretary's office: his desk on the south wall, papers in boxes, a coat stand by the door
	writing_desk(Vector2(-156.5, 55.6), PI)
	R.k("coatRackStanding", -161.6, 46.5, 0.0, 2.0)
	storage_wall(Vector2(-150.6, 50.0), -PI * 0.5)  # files and boxes of correspondence
	m("Chest_Wood", Vector2(-162.4, 50.0), PI * 0.5, 0.0, 0.0, 0.0, 0.8, OAK)
	R.model("Scroll_2", -162.4, 50.0, 0.4, 1.2, Color.WHITE, 0.58)
	# the map room: plan chests and rolled maps, a globe on a stand, a map on the wall
	for x in [-163.5, -160.2]:
		m("Cabinet", Vector2(x, 13.6), PI, 0.0, 0.0, 0.0, 1.1, OAK)
		R.model("Scroll_1", x - 0.3, 13.5, 0.2, 1.3, Color.WHITE, 1.1)
		R.model("Scroll_2", x + 0.3, 13.4, -0.3, 1.3, Color(0.9, 0.85, 0.7), 1.1)
	R.model("BookStand", -152.6, -5.4, PI * 0.75, 1.0, BRASS)
	L.bit("hall", "ball", Vector3(-152.6, 1.75, -5.4), Color(0.3, 0.5, 0.75), Vector3.ONE * 0.8)
	L.painting("hall", Vector3(-150.35, 3.0, 0.0), Vector3(-1, 0, 0), 4.0, 2.6)
	R.model("Scroll_1", -159.0, -0.6, 0.6, 1.4, Color(0.92, 0.86, 0.7), 0.9)
	R.model("CandleStick_Stand", -164.8, -6.4, 0.0, 1.0, BRASS)
	# the stacks: a librarian's book trolley, a reading stand, a stool for the high shelves
	R.model("BookStand", -170.0, 11.5, PI, 1.0, OAK)
	R.model("Book_5", -170.0, 11.4, PI, 1.4, Color(0.55, 0.12, 0.12), 1.42)
	R.model("Stool", -172.4, -4.6, 0.0, 0.9, OAK)
	R.box(-176.0, 11.0, Vector3(1.6, 0.8, 0.8), OAK, 0.2)
	for i in 3:
		R.model("BookGroup_Small_1", -176.5 + i * 0.5, 11.0, 0.2, 1.0, Color.WHITE, 0.8)
	R.model("CandleStick_Stand", -167.2, 12.6, 0.0, 1.0, BRASS)
	# the reading room: two reading chairs on the new wall, a third by the study door
	reading_nook(Vector2(-186.0, 14.5), 0.0, Color(0.2, 0.32, 0.25))
	reading_nook(Vector2(-178.5, 29.5), PI, Color(0.2, 0.32, 0.25))
	R.model("BookStand", -152.5, 15.6, PI * 0.25, 1.0, OAK)
	# ministers' anteroom: benches to wait on, a console, a coat stand
	for x in [-190.0, -180.0, -158.0]:
		R.k("benchCushion", x, 62.4, PI, 2.4)
	sideboard(Vector2(-197.4, 59.5), PI * 0.5, OAK, false)
	R.k("coatRackStanding", -152.2, 61.0, 0.0, 2.0)
	R.k("pottedPlant", -165.0, 57.0, 0.0, 2.4)
	# council chamber: a sideboard of papers, flags behind the King's chair, a map chest
	sideboard(Vector2(-180.0, 87.6), PI)
	for s in [-1.0, 1.0]:
		L.bit("hall", "box", Vector3(-197.7, 3.4, 73.0 + s * 2.4), [Color(0.15, 0.3, 0.6), Color(0.6, 0.12, 0.16)][int(s > 0)], Vector3(0.06, 2.2, 1.4))
	m("Chest_Wood", Vector2(-196.8, 83.0), PI * 0.5, 0.0, 0.0, 0.0, 1.0, OAK)
	R.model("CandleStick_Stand", -196.6, 64.6, 0.0, 1.0, BRASS)
	# card room: a sitting group by the north wall, a drinks sideboard on the west wall
	sitting_group(Vector2(-143.0, -7.5), 0.0, "loungeDesignSofa")
	sideboard(Vector2(-149.6, 8.0), PI * 0.5)
	for i in 3:
		R.model("Bottle_1", -149.25, 7.4 + i * 0.35, 0.0, 0.9, [Color(0.5, 0.2, 0.1), Color(0.2, 0.4, 0.2), Color(0.8, 0.7, 0.3)][i], 1.15)
	# salon: a reading chair by the card-room door, a sideboard in the far corner
	reading_nook(Vector2(-135.4, 10.0), PI * 0.5, Color(0.55, 0.2, 0.3))
	sideboard(Vector2(-112.5, 31.4), PI)
	sitting_group(Vector2(-135.6, 28.0), PI * 0.5)
	tea_table(Vector2(-124.0, 21.0), 3)
	# music room: rows of chairs for the listeners, music stands, candelabra, a harp-ish stand
	for r in 2:
		for i in 4:
			R.model("Chair_1", -117.5 + i * 1.6, 7.5 + r * 2.0, PI, 0.95, GOLD.lightened(0.3))
	for p in [Vector2(-114.0, -6.0), Vector2(-111.5, -6.4)]:
		R.model("BookStand", p.x, p.y, 0.0, 0.9, BRASS)
	R.model("CandleStick_Stand", -119.2, -7.0, 0.0, 1.0, BRASS)
	R.model("CandleStick_Stand", -106.0, -7.0, 0.0, 1.0, BRASS)
	R.k("pottedPlant", -106.2, 12.6, 0.0, 2.4)
	sideboard(Vector2(-105.4, -2.0), -PI * 0.5)
	# smoking room: a low bookcase, a humidor, a floor lamp, a stag's shield on the wall
	sideboard(Vector2(-104.4, -5.0), PI * 0.5, OAK, false)
	R.k("lampRoundFloor", -89.0, -7.0, 0.0, 2.0)
	L.bit("hall", "ball", Vector3(-89.0, 1.75, -7.0), WARM, Vector3.ONE * 0.22, 0.0, 2.6, WARM)
	m("Chest_Wood", Vector2(-91.0, 7.3), PI, 0.0, 0.0, 0.0, 0.6, OAK)
	R.model("Shield_Wooden", -96.5, -7.85, 0.0, 1.1, Color.WHITE, 2.4)
	R.k("bookcaseOpen", -92.5, -7.6, 0.0, 2.0)
	tea_table(Vector2(-94.0, 4.0), 2, Color(0.2, 0.32, 0.25))
	# gun room: two weapon stands, glass cases of presentation swords, shields on the walls
	for x in [-84.0, -74.0]:
		R.model("WeaponStand", x, -7.0, 0.0, 1.0, WOOD_DK)
	display_case(Vector2(-82.0, 1.0), 0.0, "Sword_Bronze", 1.0, GOLD, 1.0)
	display_case(Vector2(-76.0, 1.0), 0.0, "Axe_Bronze", 1.0, Color.WHITE, 1.0)
	for z in [-4.0, 2.0]:
		R.model("Shield_Wooden", -70.4, z, -PI * 0.5, 1.0, Color.WHITE, 2.2)
	R.model("Peg_Rack", -87.6, 4.5, PI * 0.5, 1.2, WOOD_DK, 1.6)
	work_corner(Vector2(-73.5, 7.4), PI)  # the gunsmith's cleaning bench
	# billiards: stools at the bar, a scoreboard, a bench for onlookers
	for z in [-3.0, 0.0, 3.0, 6.0]:
		R.k("stoolBar", -67.8, z, PI * 0.5, 2.0)
	L.painting("hall", Vector3(-104.6, 3.0, 20.0), Vector3(1, 0, 0), 2.4, 1.4)
	R.k("benchCushion", -96.0, 31.4, PI, 2.6)
	R.k("benchCushion", -70.0, 31.4, PI, 2.6)
	# portrait corridor: console tables between the doors, with vases and candelabra
	for x in [-142.0, -112.0, -95.0, -70.0]:
		R.box(x, 32.6, Vector3(2.4, 0.9, 0.6), OAK)
		R.model("Vase_4", x - 0.6, 32.6, 0.0, 0.8, vase_col(), 0.9)
		R.model("CandleStick_Triple", x + 0.5, 32.6, 0.0, 1.0, BRASS, 0.9)
	# garden room: a potting bench by the garden door, buckets of cut flowers, watering cans
	work_corner(Vector2(-141.0, 87.4), PI)
	for p in [Vector2(-148.5, 50.0), Vector2(-116.6, 50.0), Vector2(-148.5, 69.0)]:
		R.model("Bucket_Wooden_1", p.x, p.y, 0.0, 1.0, WOOD)
		L.flowers("hall", Vector3(p.x, 0.35, p.y), 6, 0.25)
	R.model("Bucket_Metal", -117.0, 86.6, 0.0, 0.9, Color(0.4, 0.55, 0.45))
	# archive: a library cart and a lectern in the aisle ends, chests of deeds
	R.model("BookStand", -112.6, 50.0, PI * 0.5, 1.0, OAK)
	m("Chest_Wood", Vector2(-87.0, 50.2), 0.0, 0.0, 0.0, 0.0, 0.9, OAK)
	R.model("CandleStick_Stand", -87.0, 72.4, 0.0, 1.0, BRASS)
	R.model("CandleStick_Stand", -113.0, 72.4, 0.0, 1.0, BRASS)
	# muniment room: the clerk's lamp, a chest, a candle stand
	R.model("Chest_Wood", -113.2, 86.2, PI * 0.5, 0.9, OAK)
	R.model("Scroll_1", -99.4, 82.6, 0.5, 1.3, Color.WHITE, 0.82)
	R.model("CandleStick_Triple", -98.6, 81.0, 0.0, 1.0, BRASS, 0.82)
	# treasury: chests and coin, money bags, a strongbox, the counting house's cabinet
	for p in [Vector2(-83.4, 51.0), Vector2(-79.8, 51.0)]:
		R.model("Chest_Wood", p.x, p.y, 0.0, 1.0, Color(0.42, 0.26, 0.14))
		R.model("Coin_Pile_2", p.x, p.y + 0.1, 0.3, 1.4, GOLD, 0.72)
	for i in 3:
		R.model("Pouch_Large", -83.6 + i * 0.6, 61.2, rng.randf() * TAU, 1.4, Color(0.6, 0.5, 0.35), 0.9)
	R.model("Coin_Pile", -81.4, 62.6, 0.0, 1.6, GOLD, 0.9)
	m("Cabinet", Vector2(-84.6, 75.0), PI * 0.5, 0.0, 0.0, 0.0, 1.1, OAK)
	R.model("Crate_Metal", -83.4, 85.6, 0.0, 0.9, STEEL)
	R.model("Key_Gold", -82.0, 63.4, 0.0, 3.0, GOLD, 0.9)


func _staff_wing() -> void:
	R.F = "hall"
	# butler's pantry: shelving and crates along the north wall
	storage_wall(Vector2(68.0, -9.4), 0.0)
	storage_wall(Vector2(84.0, -9.4), 0.0)
	# cold room: crates of produce, a sack barrow
	for p in [Vector2(99.0, -8.4), Vector2(100.0, -6.6), Vector2(123.0, -8.4)]:
		R.model(["FarmCrate_Carrot", "FarmCrate_Apple", "Crate_Metal"][rng.randi() % 3], p.x, p.y, rng.randf_range(-0.2, 0.2), 1.1, Color.WHITE)
	R.model("Barrel_Apples", 124.2, -5.6, 0.0, 1.0, WOOD)
	R.model("Crate_Metal", 98.6, 16.2, 0.2, 1.0, STEEL)
	R.model("Crate_Metal", 98.6, 16.2, 0.4, 0.8, STEEL, 0.87)
	# staff quarters: a wash stand, a coat rack, a radio on a stool
	wash_corner(Vector2(151.4, 9.0), -PI * 0.5)
	R.k("coatRackStanding", 150.6, -8.4, 0.0, 2.0)
	R.k("radio", 128.0, -8.8, 0.0, 2.0, 0.55)
	R.model("Stool", 128.0, -8.8, 0.0, 1.0, WOOD)
	# chef's office and washroom
	writing_desk(Vector2(139.0, 18.6), 0.0)
	wash_corner(Vector2(151.4, 40.0), -PI * 0.5)
	wash_corner(Vector2(151.4, 44.0), -PI * 0.5)
	# canteen: a tea point (counter, kettle, toaster, mugs), a noticeboard, the sitting corner
	R.k("kitchenBar", 62.0, 88.6, PI, 2.0)
	R.k("kitchenBar", 63.8, 88.6, PI, 2.0)
	R.k("kitchenCoffeeMachine", 62.0, 88.8, PI, 1.8, 0.84)
	R.k("toaster", 63.6, 88.8, PI, 2.0, 0.84)
	for i in 4:
		R.model("Mug", 64.5 + i * 0.25, 88.4, 0.0, 0.9, [WHITE, Color(0.3, 0.45, 0.7), Color(0.75, 0.3, 0.25)][i % 3], 0.84)
	sitting_group(Vector2(88.0, 89.4), PI)
	R.k("televisionVintage", 92.6, 84.0, -PI * 0.5, 2.0)
	# anteroom: chairs to wait on, a coat rack, a plant
	for z in [60.0, 62.0, 64.0]:
		R.model("Chair_1", 97.0, z, PI * 0.5, 0.95, LEATHER)
	R.k("coatRackStanding", 114.6, 88.4, 0.0, 2.0)
	# changing room: benches between the lockers, a laundry hamper, a mirror
	for z in [6.0, 14.0]:
		R.k("benchCushion", 181.0, z, PI * 0.5, 2.6)
	R.model("Bag", 197.6, -8.0, 0.3, 1.2, WHITE)
	R.model("Bag", 196.6, -8.6, 1.2, 1.0, Color(0.7, 0.75, 0.85))
	R.k("bathroomMirror", 199.4, 22.0, -PI * 0.5, 2.0, 1.2)
	# housekeeper's room: her desk, a sideboard of linen, a reading chair
	writing_desk(Vector2(199.4, 48.0), -PI * 0.5)
	sideboard(Vector2(170.0, 59.4), PI, WOOD, true)
	reading_nook(Vector2(190.0, 30.6), 0.0, Color(0.28, 0.4, 0.32))
	# laundry: washers and dryers along the east wall, baskets, an ironing board
	for i in 4:
		R.k(["washer", "dryer"][i % 2], 199.2, 66.0 + i * 1.8, -PI * 0.5, 2.0)
	for p in [Vector2(196.0, 74.6), Vector2(196.8, 76.0)]:
		R.model("Bag", p.x, p.y, rng.randf() * TAU, 1.1, WHITE)
	R.box(184.0, 88.8, Vector3(2.4, 0.08, 0.5), Color(0.85, 0.85, 0.9), 0.0, 0.85)
	for s in [-0.8, 0.8]:
		R.box(184.0 + s, 88.8, Vector3(0.05, 0.85, 0.05), STEEL)
	R.model("Bucket_Metal", 164.0, 88.4, 0.0, 1.0, STEEL)


## The hall's four corners become small salons for guests sitting out a dance.
func _hall_corners() -> void:
	R.F = "hall"
	for c in [[Vector2(-58.5, 97.0), R.mface(1, -1)], [Vector2(58.5, 97.0), R.mface(-1, -1)],
			[Vector2(-58.5, -6.0), R.mface(1, 1)], [Vector2(58.5, -6.0), R.mface(-1, 1)]]:
		sitting_group(c[0], c[1], "loungeDesignSofa")
		var side := at(c[0], c[1], 3.6, 0.6)
		R.model("CandleStick_Stand", side.x, side.y, 0.0, 1.1, BRASS)


## The courtyard's corners: a potting yard, a rose arbour, a tea lawn and the service corner.
func _courtyard_corners() -> void:
	R.F = "hall"
	# south-west: the gardeners' potting yard
	work_corner(Vector2(-96.0, 255.0), PI)
	R.model("Stall_Cart_Empty", -88.0, 252.0, PI * 0.5, 0.9, WOOD)
	for i in 4:
		R.model("Pot_1", -98.0 + i * 0.9, 250.6, 0.0, 0.9, Color(0.7, 0.4, 0.28))
	# south-east: a rose arbour with a bench and a tea table
	for s in [-1.0, 1.0]:
		R.box(95.0 + s * 2.0, 252.0, Vector3(0.2, 3.0, 0.2), Color(0.9, 0.9, 0.88))
	R.box(95.0, 252.0, Vector3(4.4, 0.2, 2.2), Color(0.9, 0.9, 0.88), 0.0, 3.0)
	L.flowers("hall", Vector3(95.0, 3.2, 252.0), 14, 2.0)
	R.k("benchCushion", 95.0, 253.4, PI, 2.8)
	tea_table(Vector2(89.0, 248.0), 2)
	# north-west: a tea lawn with tables under the colonnade lamps
	tea_table(Vector2(-90.0, 110.0), 3)
	tea_table(Vector2(-82.0, 114.0), 3)
	R.k("pottedPlant", -97.0, 106.5, 0.0, 2.8)
	# north-east: the service corner by the powder lift (kept 6 m clear of it)
	for p in [Vector2(96.0, 106.0), Vector2(97.2, 107.2), Vector2(94.8, 107.6)]:
		R.model("Crate_Wooden", p.x, p.y, rng.randf_range(-0.3, 0.3), 1.0, WOOD)
	R.model("Barrel", 97.0, 110.0, 0.0, 1.0, WOOD)
	R.model("Barrel_Holder", 92.0, 105.6, 0.0, 1.0, WOOD)
	R.model("Bucket_Wooden_1", 93.6, 109.0, 0.0, 1.0, WOOD)
