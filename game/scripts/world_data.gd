extends RefCounted
## The Magical World: geography traced from Gabriel's hand-drawn world map.
## Map units: x east, y south, on a 180 x 135 sheet. World = Vector3(x - 90, 0, y - 67.5).
## Pure data, no nodes. The 3D map (world_map.gd) and the future campaign both read this.

const SHEET := Vector2(180, 135)

## Kingdom outlines. Arrays of polygons (flat number lists x0,y0,x1,y1...).
## Shared borders use identical points so neighbours fit together.
const LANDS := {
	"tonkinese": [[89, 39, 93, 33, 98, 27, 104, 22, 105, 18, 111, 15, 114, 15, 116, 19, 122, 20, 124, 23, 132, 22,
		137, 25, 142, 26, 142, 31, 146, 33, 150, 29, 155, 27, 158, 29, 157, 34, 159, 40, 160, 46, 157, 48, 154, 44,
		150, 45, 145, 46, 140, 48, 133, 51, 126, 54.5, 125, 48.5, 118, 47.5, 115, 49, 114.5, 52, 116, 54, 112, 54,
		108, 57, 103, 55, 98, 54, 95, 55, 94, 62, 92, 63, 89, 58, 91, 54, 94, 51, 88, 49, 80, 49, 74, 49, 71, 46,
		73, 43, 79, 41, 84, 40]],
	"wilden": [[115, 49, 118, 47.5, 125, 48.5, 126, 54.5, 125, 58, 121, 60, 117, 58, 116, 54, 114.5, 52]],
	"parasol": [[37, 38, 40, 32, 44, 31, 47, 34, 49, 37, 53, 39, 53, 45, 55, 47, 57, 52, 52, 54, 47, 54, 46, 58,
		44, 60, 43, 57, 42, 50, 41, 44, 38, 42]],
	"opal": [[53, 39, 55, 35, 60, 33, 65, 32, 67, 37, 67, 42, 69, 45, 66, 49, 62, 54, 58, 54, 57, 52, 55, 47, 53, 45]],
	"warzen": [[65, 32, 70, 30, 78, 29, 88, 32, 89, 36, 89, 39, 84, 40, 79, 41, 73, 43, 71, 46, 69, 45, 67, 42, 67, 37]],
	"mackard": [[11, 71, 15, 71, 19, 66, 21, 63, 22, 67, 21, 73, 20, 78, 19, 84, 17, 80, 15, 75, 12, 74]],
	"cliggard": [[59, 110, 61, 104, 64, 99, 65.5, 99, 64.5, 105, 62, 110, 60, 112]],
	"quincer": [[92, 101, 96, 99, 97, 98.8, 97, 111, 93, 111, 92, 106]],
	"tinselnee": [[97, 98.8, 100, 98.5, 102, 100, 101, 104, 103, 108, 104, 111, 101, 112, 97, 111]],
	"balaria": [[149, 80, 152, 74, 158, 72, 163, 75, 164, 82, 163, 87, 158, 89, 154, 88, 153, 90, 150, 86]],
	"moonlit": [[128, 94, 133, 93.5, 133.5, 93.6, 133.5, 101.5, 132, 101.5, 128, 100]],
	"hawthorne": [[133.5, 93.6, 138, 95, 139, 98, 137, 101, 133.5, 101.5]],
}

## Small round islands: [centre x, centre y, radius].
const ISLETS := {
	"cliggard": [[67, 103, 1.0], [68, 106, 1.0], [66, 108, 0.8], [68, 110, 0.8]],
	"strattle": [[110.5, 84, 2.7]],
}

## Decorative land that can't be tapped.
const DECOR := [[28.5, 32.5, 31.5, 31.8, 31.8, 33, 29, 33.4]]

## side: home / ally / enemy / neutral. col: the kingdom's own land colour.
## lab: where its name sits (map units). Blurbs are canon only.
const KINGDOMS := {
	"moonlit": {"name": "Moonlit", "tag": "Home of SOFOSTAP", "side": "home", "col": Color(0.45, 0.80, 0.50),
		"lab": Vector2(121, 91), "codex": "Moonlit", "region": "moonlitmap",
		"blurb": "Ruled by King Gabriel and Queen Hannah. Home of SOFOSTAP. Shares its island with Hawthorne."},
	"hawthorne": {"name": "Hawthorne", "tag": "The kingdom underground", "side": "enemy", "col": Color(0.45, 0.25, 0.60),
		"lab": Vector2(145, 99), "codex": "Hawthorne",
		"blurb": "Moonlit's old enemy from the first Magical World War, led by Darkrai. Now driven underground."},
	"tonkinese": {"name": "Tonkinese", "tag": "A broken empire", "side": "enemy", "col": Color(0.35, 0.55, 0.30),
		"lab": Vector2(127, 27), "codex": "Tonkinese",
		"blurb": "The huge northern continent. After its king fell it split into states. Source of the most common dark powder."},
	"wilden": {"name": "Wilden State", "tag": "Tonkinese state on the attack", "side": "enemy", "col": Color(0.60, 0.35, 0.25),
		"lab": Vector2(120.5, 51), "codex": "The Wilden State",
		"blurb": "One of the states Tonkinese split into. Attacking Moonlit now."},
	"royalist": {"name": "Royalist State", "tag": "Tonkinese state · loyal to the fallen king", "side": "enemy", "col": Color(0.78, 0.64, 0.30),
		"lab": Vector2(85, 45.5),
		"blurb": "One of the states Tonkinese split into. Its people stay loyal to the king who fell. The ruined palace stands here."},
	"factories": {"name": "Factories State", "tag": "Tonkinese state of smoke and industry", "side": "enemy", "col": Color(0.38, 0.38, 0.37),
		"lab": Vector2(112, 41),
		"blurb": "One of the states Tonkinese split into. Its factories belch smoke day and night."},
	"warzen": {"name": "Warzen", "tag": "Tri-Pow B-side", "side": "enemy", "col": Color(0.50, 0.42, 0.35),
		"lab": Vector2(78, 33), "codex": "Warzen",
		"blurb": "Huge supplier of non-renewable resources. Allied with Tonkinese."},
	"tinselnee": {"name": "Tinselnee", "tag": "The Metals Kingdom", "side": "enemy", "col": Color(0.70, 0.72, 0.78),
		"lab": Vector2(109, 106), "codex": "Tinselnee",
		"blurb": "Shares an island with Quincer. Its silver dark powder is the rarest."},
	"quincer": {"name": "Quincer", "tag": "The Ancient Kingdom", "side": "ally", "col": Color(0.75, 0.62, 0.40),
		"lab": Vector2(85, 106), "codex": "Quincer", "region": "quincer",
		"blurb": "A medieval kingdom and Moonlit ally. Tinselnee attacked it and was repelled."},
	"parasol": {"name": "Parasol", "tag": "The Fabrics Kingdom · Tri-Pow A-side", "side": "ally", "col": Color(0.95, 0.60, 0.70),
		"lab": Vector2(46, 40), "codex": "Parasol",
		"blurb": "Tri-Pow A-side. Ally of Moonlit."},
	"opal": {"name": "Opal", "tag": "The Gem Kingdom · Tri-Pow A-side", "side": "ally", "col": Color(0.55, 0.85, 0.90),
		"lab": Vector2(61, 47), "codex": "Opal",
		"blurb": "Tri-Pow A-side. Ally of Moonlit."},
	"cliggard": {"name": "Cliggard", "tag": "The Potion and Greenery Kingdom", "side": "ally", "col": Color(0.30, 0.65, 0.40),
		"lab": Vector2(56, 101), "codex": "Cliggard",
		"blurb": "Islanders and natives. Ally of Moonlit."},
	"balaria": {"name": "Balaria", "region": "balaria", "tag": "The Underwater Kingdom", "side": "ally", "col": Color(0.25, 0.55, 0.75),
		"lab": Vector2(156.5, 93), "codex": "Balaria",
		"blurb": "A kingdom under the sea. Ally of Moonlit."},
	"strattle": {"name": "Strattle", "tag": "The Kingdom in the Sky", "side": "ally", "col": Color(0.85, 0.88, 0.98),
		"lab": Vector2(110.5, 79), "codex": "Strattle",
		"blurb": "Floats in the sky. Ally of Moonlit."},
	"mackard": {"name": "Mackard", "tag": "The Modern Kingdom", "side": "neutral", "col": Color(0.40, 0.45, 0.55),
		"lab": Vector2(27, 76), "codex": "Mackard",
		"blurb": "A futuristic island. Neutral in the war."},
}

const KEY_LABEL := "ALLIANCES"

const SIDES := {
	"home": {"name": "HOME", "col": Color(1.0, 0.82, 0.32)},
	"ally": {"name": "ALLY", "col": Color(0.4, 0.6, 1.0)},
	"enemy": {"name": "ENEMY", "col": Color(1.0, 0.42, 0.38)},
	"neutral": {"name": "NEUTRAL", "col": Color(0.7, 0.7, 0.75)},
}

## States carved out of a bigger kingdom (Gabriel's drawing IMG_2930). Each child's rough
## outline is smoothed, cut to the parent's coast, and taken out of the parent, in this order.
const CARVE := [["royalist", "tonkinese"], ["factories", "tonkinese"]]
const CARVE_SHAPES := {
	"royalist": [69, 38, 84, 38.5, 92, 41, 98.5, 45, 99, 58, 97, 66, 86, 66, 84, 52, 69, 52],
	"factories": [99, 34, 106, 32, 114, 32.5, 121, 33, 127, 35, 129.5, 40, 129, 46, 127, 50, 113, 60, 99, 58, 98, 46],
}

## Sea lanes, for the campaign later. Land neighbours come from shared borders.
const ROUTES := [
	["moonlit", "balaria"], ["moonlit", "quincer"], ["moonlit", "strattle"], ["moonlit", "wilden"],
	["quincer", "cliggard"], ["cliggard", "mackard"], ["mackard", "parasol"], ["strattle", "tonkinese"],
	["balaria", "tonkinese"],
]

## Parasol + Opal (A-side) and Warzen (B-side) make up the Tri-Pow Kingdom.
const TRI_POW := ["parasol", "opal", "warzen"]



# ---------- detail (world-map-detail-brief.md) ----------

## Felt colours for terrain patches.
const TERRAIN_COLS := {
	"forest": Color("#2F6E4A"), "jungle": Color("#1F7A52"), "farm": Color("#C9B45A"), "farm2": Color("#9DB55C"),
	"steppe": Color("#A9A86A"), "snow": Color("#EEF1F5"), "desert": Color("#E3C97A"), "scorched": Color("#5A4A3E"),
	"metal": Color("#9AA0AC"), "crystal": Color("#8FCFD8"), "plaza": Color("#7C8494"), "asphalt": Color("#55575C"),
	"mountain": Color("#6B6F66"), "lake": Color("#6FB6E0"),
}

## Terrain patches: id -> [[x, y, radius, type], ...]. Each patch is clipped to its kingdom,
## so rough coordinates are fine. "hill" and "mountain" stack felt contour layers.
const TERRAIN := {
	"tonkinese": [[104, 26, 3.4, "mountain"], [109, 22, 3.0, "mountain"], [113.5, 19.5, 2.6, "mountain"], [118.5, 24, 2.6, "mountain"],
		[136, 29.5, 2.8, "mountain"], [140, 36, 3.3, "mountain"], [146, 38.5, 3.0, "mountain"], [152.5, 35, 2.8, "mountain"], [156, 41, 2.3, "mountain"],
		[110, 17.5, 2.8, "snow"], [120.5, 21.5, 2.4, "snow"], [130.5, 28, 3.4, "forest"], [151.5, 42.5, 3.2, "forest"], [135.5, 44, 3.6, "forest"],
		[137.5, 40, 2.6, "forest"], [156, 31, 2.2, "forest"], [94, 36, 2.6, "forest"], [123, 27.5, 3.2, "steppe"], [147.5, 30, 2.2, "steppe"],
		[129.5, 46, 2.6, "farm"], [133, 37, 1.4, "lake"]],
	"royalist": [[78, 46, 2.6, "farm"], [86.5, 46.5, 2.4, "farm2"], [94.5, 48.5, 3.2, "farm"], [96, 54.5, 2.6, "forest"],
		[91.5, 59.5, 1.7, "hill"], [90.5, 43.5, 1.8, "forest"]],
	"factories": [[105, 46, 3.8, "asphalt"], [121, 41, 3.6, "asphalt"], [110.5, 52.5, 3.0, "scorched"], [115, 36, 3.0, "scorched"],
		[103, 38, 2.4, "steppe"], [126.5, 37, 1.8, "hill"]],
	"wilden": [[117.5, 57, 1.7, "farm"], [124, 56.5, 1.5, "steppe"]],
	"warzen": [[76, 35, 3.4, "scorched"], [84.5, 35.5, 3.0, "scorched"], [71.5, 39.5, 1.4, "hill"], [70, 34, 1.3, "hill"], [85, 31.5, 1.3, "hill"]],
	"parasol": [],
	"opal": [[60, 43.5, 3.0, "crystal"], [57, 37, 1.9, "hill"], [64, 36, 1.7, "hill"], [62, 50.5, 2.0, "forest"]],
	"mackard": [[17, 72, 9.0, "plaza"]],
	"cliggard": [[62, 105, 6.0, "jungle"]],
	"quincer": [[94, 109.5, 1.6, "farm"], [93, 101.5, 1.0, "hill"], [93.2, 106.2, 1.0, "farm2"]],
	"tinselnee": [[99.5, 106, 2.2, "metal"], [101, 100.5, 1.4, "scorched"]],
	"balaria": [],
	"strattle": [[110.5, 84, 1.7, "farm2"]],
	"moonlit": [],
	"hawthorne": [],
}

## Rivers: [colour type, points]. They run to the coast.
const RIVERS := [
	["lake", [Vector2(133, 37), Vector2(135.5, 40.5), Vector2(138, 44), Vector2(140.5, 47.5)]],
	["lake", [Vector2(113.5, 21), Vector2(117, 26), Vector2(121, 28.5), Vector2(126, 30.5), Vector2(127.5, 33)]],
	["murky", [Vector2(108, 35), Vector2(107, 42), Vector2(105.5, 49), Vector2(104, 55.3)]],
	["lake", [Vector2(91.5, 52), Vector2(94, 55), Vector2(94.6, 61)]],
	["lake", [Vector2(61, 39), Vector2(58.5, 46), Vector2(57.6, 52.5)]],
]

## Roads (cream running stitch).
const ROADS := [
	[Vector2(77, 45.5), Vector2(82, 46.5), Vector2(88, 46), Vector2(94, 50), Vector2(97, 55)],
	[Vector2(105, 46), Vector2(112, 44), Vector2(118.5, 39.5), Vector2(121, 41), Vector2(126.5, 44)],
	[Vector2(105, 46), Vector2(110.5, 52.5), Vector2(116, 49.5)],
	[Vector2(127, 27), Vector2(131, 33), Vector2(137, 38), Vector2(146, 41.5), Vector2(152, 37)],
	[Vector2(94, 36), Vector2(100, 33.5), Vector2(110, 28), Vector2(118, 29)],
	[Vector2(45, 42), Vector2(50, 46), Vector2(55.5, 46.5), Vector2(60, 43.5)],
]

## Points of interest: small pins with a name when zoomed in; tapping one opens its card.
## "at" is null for the palace, which sits wherever Glenwood Village lands on the island.
const POIS := {
	"poi_palace": {"kingdom": "moonlit", "name": "Moonlit Palace", "at": null, "codex": "Glenwood Village", "codex_cat": "places",
		"blurb": "Home of King Gabriel, Queen Hannah and SOFOSTAP. Demolished by Tinselnee, then rebuilt."},
	"poi_fallen": {"kingdom": "royalist", "name": "The fallen palace", "at": Vector2(77, 45.5),
		"blurb": "Where SOFOSTAP blew up the Tonkinese king. The empire split into states afterwards."},
	"poi_tbank": {"kingdom": "factories", "name": "Tonkinese powder bank", "at": Vector2(118.5, 39.5), "codex": "Tonkinese powder", "codex_cat": "magic",
		"blurb": "Green powder with gold specks, kept in hourglasses. The most common dark powder, and the most heavily guarded."},
	"poi_tstore": {"kingdom": "tinselnee", "name": "Tinselnee powder store", "at": Vector2(100.5, 108), "codex": "Tinselnee powder", "codex_cat": "magic",
		"blurb": "Silver powder with white specks, kept in orbs. The rarest dark powder."},
	"poi_below": {"kingdom": "hawthorne", "name": "Hawthorne, below", "at": Vector2(136.2, 98.4), "codex": "Hawthorne", "codex_cat": "kingdoms",
		"blurb": "Hawthorne lives underground now. Its black and purple powder is the strongest, kept in Haw Flakes."},
	"poi_camp": {"kingdom": "wilden", "name": "Wilden camp", "at": Vector2(118.0, 51.0), "codex": "The Wilden State", "codex_cat": "kingdoms",
		"blurb": "The Wilden State is attacking Moonlit now."},
}

## Unions drawn with a gold cord around them, and their labels.
const UNIONS := [
	{"name": "TRI-POW KINGDOM", "members": ["parasol", "opal", "warzen"], "lab": Vector2(62, 27.5)},
	{"name": "", "members": ["moonlit", "hawthorne"], "lab": Vector2.ZERO},
]
const SIDE_LABELS := [["A-SIDE", Vector2(53, 31.5)], ["B-SIDE", Vector2(80, 26.5)]]

## Space kept clear for campaign pieces: [army, fleet, bank] in map units.
const PADS := {
	"tonkinese": [Vector2(129, 39), Vector2(132, 55), Vector2(146, 41)],
	"royalist": [Vector2(91, 51), Vector2(85, 53), Vector2(82.5, 45.5)],
	"factories": [Vector2(113, 47), Vector2(106, 60), Vector2(118.5, 39.5)],
	"wilden": [Vector2(119, 50.5), Vector2(121, 63), Vector2(123.5, 51)],
	"warzen": [Vector2(80, 34.5), Vector2(78, 26), Vector2(86.5, 38)],
	"parasol": [Vector2(46.5, 47), Vector2(41, 61), Vector2(41.5, 41)],
	"opal": [Vector2(63, 45.5), Vector2(64, 57), Vector2(58.5, 40.5)],
	"mackard": [Vector2(16.2, 70.5), Vector2(25, 71), Vector2(19.8, 76.5)],
	"cliggard": [Vector2(62.2, 102.5), Vector2(66, 114), Vector2(61, 109.5)],
	"quincer": [Vector2(94.7, 102), Vector2(89, 104), Vector2(94.5, 108)],
	"tinselnee": [Vector2(100, 101), Vector2(106, 106), Vector2(102, 109.8)],
	"balaria": [Vector2(152.5, 79), Vector2(148, 92), Vector2(161, 84)],
	"strattle": [Vector2(109.6, 85), Vector2(110.5, 89.5), Vector2(111.8, 83)],
	"moonlit": [Vector2(130.6, 95.4), Vector2(126, 97), Vector2(129.4, 100.2)],
	"hawthorne": [Vector2(137, 95.6), Vector2(141, 98), Vector2(136.8, 100)],
}

## Felt boats on the sea lanes: [x, y, kind, heading degrees].
const SHIPS := [[120.5, 89.5, "sail", 160], [141, 88, "ferry", 20], [114, 100, "sail", -20], [80, 106, "sail", 0],
	[40, 88, "ferry", -50], [33, 60, "sail", 70], [133, 70, "ferry", -80], [145, 64, "black", -30],
	[130, 58, "black", 10], [143, 52.5, "black", -15], [72, 87, "kayak", 30], [154, 60, "sail", 100]]

## Pale shallows out at sea: [x, y, radius].
const REEFS := [[40, 95, 2.2], [148, 113, 2.6], [30, 50, 1.8], [82, 80, 2.0], [170, 60, 2.0]]

static func to_world(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x - SHEET.x * 0.5, y, p.y - SHEET.y * 0.5)


static func to_map(w: Vector3) -> Vector2:
	return Vector2(w.x + SHEET.x * 0.5, w.z + SHEET.y * 0.5)


static func circle(c: Vector2, r: float, n := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


## Raw (unsmoothed) polygons of one kingdom, islets included.
static func polygons(id: String) -> Array:
	var out := []
	for flat in LANDS.get(id, []):
		var p := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			p.append(Vector2(flat[i], flat[i + 1]))
		out.append(p)
	for c in ISLETS.get(id, []):
		out.append(circle(Vector2(c[0], c[1]), c[2]))
	return out
