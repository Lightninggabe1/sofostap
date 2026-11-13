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
		"lab": Vector2(124, 30), "codex": "Tonkinese",
		"blurb": "The huge northern continent. After its king fell it split into states. Source of the most common dark powder."},
	"wilden": {"name": "Wilden State", "tag": "Tonkinese state on the attack", "side": "enemy", "col": Color(0.60, 0.35, 0.25),
		"lab": Vector2(120.5, 51), "codex": "The Wilden State",
		"blurb": "One of the states Tonkinese split into. Attacking Moonlit now."},
	"warzen": {"name": "Warzen", "tag": "Tri-Pow B-side", "side": "enemy", "col": Color(0.50, 0.42, 0.35),
		"lab": Vector2(78, 33), "codex": "Warzen",
		"blurb": "Huge supplier of non-renewable resources. Allied with Tonkinese."},
	"tinselnee": {"name": "Tinselnee", "tag": "The Metals Kingdom", "side": "enemy", "col": Color(0.70, 0.72, 0.78),
		"lab": Vector2(109, 106), "codex": "Tinselnee",
		"blurb": "Shares an island with Quincer. Its silver dark powder is the rarest."},
	"quincer": {"name": "Quincer", "tag": "The Ancient Kingdom", "side": "ally", "col": Color(0.75, 0.62, 0.40),
		"lab": Vector2(85, 106), "codex": "Quincer",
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
	"balaria": {"name": "Balaria", "tag": "The Underwater Kingdom", "side": "ally", "col": Color(0.25, 0.55, 0.75),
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

## Sea lanes, for the campaign later. Land neighbours come from shared borders.
const ROUTES := [
	["moonlit", "balaria"], ["moonlit", "quincer"], ["moonlit", "strattle"], ["moonlit", "wilden"],
	["quincer", "cliggard"], ["cliggard", "mackard"], ["mackard", "parasol"], ["strattle", "tonkinese"],
	["balaria", "tonkinese"],
]

## Parasol + Opal (A-side) and Warzen (B-side) make up the Tri-Pow Kingdom.
const TRI_POW := ["parasol", "opal", "warzen"]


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
