extends RefCounted
## Moonlit and Hawthorne, traced from Gabriel's coloured Moonlit map (IMG_2833).
## Outlines are in PHOTO PIXELS; px() turns them into map units: (px - (180, 140)) / 10.
## Map units: x east, y south, on a 126 x 92 sheet. World = Vector3(x - 63, 0, y - 46).
## Same shape as world_data.gd so world_map.gd can draw it. Lore lines are canon only.

const SHEET := Vector2(126, 92)
const KEY_LABEL := "KEY"
const ROUTES := []

## Region types, coloured like the map's own key.
const SIDES := {
	"city": {"name": "CITY", "col": Color("#C8452F")},
	"town": {"name": "TOWN", "col": Color("#E07A2A")},
	"village": {"name": "VILLAGE", "col": Color("#F0A860")},
	"desert": {"name": "DESERT", "col": Color("#EBD46A")},
	"forest": {"name": "FOREST · CAVE", "col": Color("#3F8A6E")},
	"factory": {"name": "FACTORY", "col": Color("#B9B6AE")},
	"hawthorne": {"name": "HAWTHORNE", "col": Color("#6B3FA0")},
	"sea": {"name": "SEA", "col": Color(0.35, 0.6, 0.9)},
}

## The whole island, clockwise. The Sea of Glimmora is a bay reached through a thin south channel.
const COAST := [200, 150, 300, 150, 350, 215, 375, 170, 520, 165, 600, 175, 660, 195, 760, 205, 910, 175,
	1100, 165, 1330, 170, 1360, 230, 1390, 330, 1410, 450, 1430, 640, 1400, 700, 1370, 720, 1390, 780,
	1390, 850, 1400, 900, 1420, 960, 1380, 1010, 1330, 1030, 1260, 1000, 1180, 960, 1110, 945, 1060, 950,
	990, 945, 980, 1000, 900, 1050, 840, 1030, 810, 990, 760, 1000, 690, 995, 674, 995,
	674, 770, 700, 742, 760, 722, 830, 712, 900, 672, 940, 652, 962, 610, 990, 550, 1010, 450, 1010, 400,
	985, 378, 900, 368, 830, 378, 760, 392, 700, 418, 640, 445, 605, 470, 540, 462, 480, 445, 545, 476,
	598, 484, 588, 520, 580, 560, 590, 640, 600, 700, 625, 742, 655, 752, 662, 770,
	662, 995, 650, 1000, 630, 995, 600, 1040, 560, 1050, 480, 1040, 420, 1050, 360, 1040, 355, 1010,
	400, 970, 470, 950, 510, 930, 560, 925, 585, 930, 580, 860, 560, 860, 470, 890, 380, 880, 300, 860,
	260, 900, 215, 960, 195, 950, 205, 860, 190, 810, 195, 710, 220, 600, 205, 450, 195, 350, 190, 330,
	185, 240]

## The Sea of Glimmora (for tapping it).
const SEA := [674, 770, 700, 742, 760, 722, 830, 712, 900, 672, 940, 652, 962, 610, 990, 550, 1010, 450,
	1010, 400, 985, 378, 900, 368, 830, 378, 760, 392, 700, 418, 640, 445, 605, 470, 540, 462, 480, 445,
	545, 476, 598, 484, 588, 520, 580, 560, 590, 640, 600, 700, 625, 742, 655, 752, 662, 770]

## Boats on the water (px): [x, y, kind, heading in degrees].
const BOATS := [[700, 465, "ferry", 20], [810, 450, "black", -10], [905, 515, "sail", 60], [690, 605, "kayak", 30],
	[645, 655, "speed", -40], [800, 650, "ship", 0], [760, 700, "small", 70], [330, 960, "cargo", -15]]

## Region order matters: later regions are trimmed where they overlap earlier ones.
## poly and lab are photo pixels. Optional: codex + codex_cat (Archives link), blurb (canon only).
const KINGDOMS := {
	"minnashore": {"name": "Minnashore City", "side": "city", "lab": Vector2(800, 270), "codex": "Minnashore City", "codex_cat": "places",
		"blurb": "A rich city with many shady characters. It was once a hotspot of Hawthorne activity. The Tonkinese hid a dark powder bank here.",
		"poly": [660, 195, 760, 205, 910, 175, 950, 280, 1000, 340, 1010, 380, 900, 368, 830, 378, 760, 392, 740, 380, 700, 350, 670, 300, 640, 280]},
	"hawthorne": {"name": "Hawthorne Kingdom", "side": "hawthorne", "lab": Vector2(1180, 440), "codex": "Hawthorne", "codex_cat": "kingdoms",
		"blurb": "Moonlit's old enemy, led by Darkrai. Driven underground after the first Magical World War.",
		"poly": [910, 175, 1100, 165, 1330, 170, 1360, 230, 1390, 330, 1410, 450, 1430, 640, 1400, 700, 1300, 705, 1200, 705, 1100, 690, 1000, 670, 960, 620, 990, 550, 1010, 450, 1010, 400, 1000, 340, 950, 280]},
	"rhea": {"name": "Rhea Town", "side": "town", "lab": Vector2(275, 205),
		"poly": [200, 150, 300, 150, 350, 215, 330, 260, 270, 300, 190, 330, 185, 240]},
	"baudet": {"name": "Baudet Desert", "side": "desert", "lab": Vector2(470, 220),
		"poly": [190, 330, 270, 300, 330, 260, 350, 215, 375, 170, 520, 165, 600, 175, 660, 195, 640, 280, 590, 300, 485, 325, 470, 380, 335, 385]},
	"noinian": {"name": "Noinian Canyon", "side": "desert", "lab": Vector2(540, 365),
		"poly": [485, 325, 590, 300, 600, 360, 590, 410, 560, 420, 490, 425, 475, 380]},
	"quietcreek": {"name": "Quiet Creek", "side": "village", "lab": Vector2(550, 440),
		"poly": [490, 425, 560, 420, 590, 410, 600, 470, 560, 470, 500, 450]},
	"juth": {"name": "Juth Village", "side": "village", "lab": Vector2(650, 345),
		"poly": [590, 300, 640, 280, 670, 300, 700, 350, 690, 380, 640, 390, 600, 400, 600, 360]},
	"portgrover": {"name": "Port Grover", "side": "town", "lab": Vector2(670, 415),
		"poly": [600, 400, 640, 390, 690, 380, 740, 380, 720, 420, 680, 440, 620, 460, 600, 470, 590, 410]},
	"briarlade": {"name": "Briarlade City", "side": "city", "lab": Vector2(255, 405),
		"poly": [190, 330, 335, 385, 300, 460, 215, 450]},
	"carmicello": {"name": "Carmicello City", "side": "city", "lab": Vector2(360, 560),
		"poly": [215, 450, 300, 460, 335, 385, 470, 390, 490, 425, 470, 445, 490, 520, 510, 610, 480, 650, 380, 665, 330, 690, 230, 705, 220, 600]},
	"norway": {"name": "Norway Hadburn", "side": "city", "lab": Vector2(530, 520),
		"poly": [470, 445, 500, 450, 560, 470, 600, 470, 590, 500, 580, 560, 560, 600, 510, 610, 490, 520]},
	"hampshire": {"name": "Hampshire", "side": "village", "lab": Vector2(520, 680),
		"poly": [510, 610, 560, 600, 560, 640, 545, 700, 520, 740, 490, 720, 480, 650]},
	"amour": {"name": "Amour d'Amour", "side": "village", "lab": Vector2(585, 690), "codex": "Amour d'Amour", "codex_cat": "places",
		"blurb": "A village with a severe crime problem, where many lower-class residents live. Dragon's grand-uncle lives here.",
		"poly": [560, 600, 580, 560, 590, 640, 600, 700, 620, 740, 580, 770, 550, 760, 545, 700, 560, 640]},
	"cardinals": {"name": "Conurbation of Cardinals", "side": "city", "lab": Vector2(410, 780), "codex": "Conurbation of Cardinals", "codex_cat": "places",
		"blurb": "A religious conurbation, home to many different Christian sects.",
		"poly": [330, 690, 380, 665, 480, 650, 490, 720, 520, 740, 550, 760, 560, 860, 470, 890, 380, 880, 300, 860, 280, 800, 300, 740]},
	"komondor": {"name": "Komondor Peninsula", "side": "forest", "lab": Vector2(245, 830),
		"poly": [230, 705, 330, 690, 300, 740, 280, 800, 300, 860, 260, 900, 215, 960, 195, 950, 205, 860, 190, 810, 195, 710]},
	"highscapes": {"name": "Highscapes City", "side": "city", "lab": Vector2(620, 880), "codex": "Highscapes City", "codex_cat": "places",
		"blurb": "A long strip of city along Moonlit's south.",
		"poly": [580, 770, 620, 742, 655, 752, 662, 770, 662, 950, 640, 975, 600, 960, 585, 930, 580, 860]},
	"glenwood": {"name": "Glenwood Village", "region": "glenwood", "side": "village", "lab": Vector2(520, 1010), "codex": "Glenwood Village", "codex_cat": "places",
		"blurb": "Home of Moonlit Palace. Tinselnee demolished the palace, and it has been rebuilt.",
		"poly": [360, 1040, 355, 1010, 400, 970, 470, 950, 510, 930, 560, 925, 585, 930, 600, 960, 640, 975, 630, 995, 600, 1040, 560, 1050, 480, 1040, 420, 1050]},
	"glenwoodforest": {"name": "Glenwood Forest", "side": "forest", "lab": Vector2(645, 1020),
		"poly": [640, 975, 662, 950, 662, 995, 650, 1000, 630, 995]},
	"hallow": {"name": "Hallow Harbour", "side": "city", "lab": Vector2(750, 752),
		"poly": [674, 770, 700, 742, 760, 722, 830, 712, 835, 760, 780, 770, 720, 780]},
	"obon": {"name": "O'bon Town", "side": "town", "lab": Vector2(852, 722),
		"poly": [830, 712, 860, 690, 870, 730, 845, 760, 835, 760]},
	"etheara": {"name": "Etheara", "side": "town", "lab": Vector2(740, 830),
		"poly": [674, 780, 720, 780, 780, 770, 835, 760, 830, 870, 800, 880, 750, 880, 674, 880]},
	"erathea": {"name": "Erathea", "side": "town", "lab": Vector2(740, 940),
		"poly": [674, 880, 750, 880, 800, 880, 810, 990, 760, 1000, 690, 995, 674, 995]},
	"thearue": {"name": "Thearue", "side": "town", "lab": Vector2(845, 860),
		"poly": [835, 760, 850, 780, 870, 850, 880, 880, 850, 900, 810, 920, 800, 880, 830, 870]},
	"galbraith": {"name": "Galbraith's Plot", "side": "factory", "lab": Vector2(925, 715), "codex": "Galbraith's Plot", "codex_cat": "places",
		"blurb": "The factory that makes most of Moonlit's munitions, run by the visionary Mr. Galbraith.",
		"poly": [860, 690, 900, 672, 940, 652, 970, 670, 990, 700, 1000, 760, 960, 790, 920, 800, 880, 790, 860, 760, 870, 730]},
	"beem": {"name": "Beem Production Plot", "side": "factory", "lab": Vector2(890, 835),
		"poly": [850, 780, 880, 790, 920, 800, 930, 840, 920, 870, 880, 880, 870, 850]},
	"astrid": {"name": "Astrid Village", "side": "village", "lab": Vector2(965, 845),
		"poly": [920, 800, 960, 790, 1000, 780, 1010, 860, 990, 880, 930, 880, 920, 870, 930, 840]},
	"orlov": {"name": "Orlov Forest", "side": "forest", "lab": Vector2(1080, 760),
		"poly": [970, 670, 1000, 670, 1100, 690, 1180, 705, 1170, 760, 1130, 820, 1110, 860, 1070, 880, 1010, 880, 1010, 860, 1000, 780, 1000, 760, 990, 700]},
	"streak": {"name": "The Streak", "side": "city", "lab": Vector2(1185, 790), "codex": "The Streak", "codex_cat": "places",
		"blurb": "Moonlit's Hollywood, where everyone famous goes.",
		"poly": [1180, 705, 1230, 710, 1200, 800, 1170, 860, 1140, 880, 1110, 880, 1130, 820, 1170, 760]},
	"achillas": {"name": "Achillas Village", "side": "village", "lab": Vector2(1265, 790),
		"poly": [1230, 710, 1300, 705, 1330, 760, 1340, 850, 1260, 860, 1180, 860, 1200, 800]},
	"sehb": {"name": "Seh'b Shore", "side": "desert", "lab": Vector2(1360, 790), "codex": "Seh'b Shore", "codex_cat": "places",
		"blurb": "The soft toys' holiday home.",
		"poly": [1300, 705, 1400, 700, 1370, 720, 1390, 780, 1390, 850, 1340, 850, 1330, 760]},
	"auckurd": {"name": "Auckurd", "side": "town", "lab": Vector2(1035, 915),
		"poly": [990, 880, 1070, 880, 1110, 880, 1080, 920, 1060, 950, 990, 945, 980, 910]},
	"birch": {"name": "Birch City", "side": "city", "lab": Vector2(1250, 930),
		"poly": [1110, 880, 1140, 880, 1170, 860, 1260, 860, 1340, 850, 1390, 850, 1400, 900, 1420, 960, 1380, 1010, 1330, 1030, 1260, 1000, 1180, 960, 1110, 945, 1060, 950, 1080, 920]},
	"percula": {"name": "Percula's Quarry", "side": "forest", "lab": Vector2(900, 975),
		"poly": [810, 920, 850, 900, 880, 880, 920, 870, 930, 880, 990, 880, 980, 910, 990, 945, 980, 1000, 900, 1050, 840, 1030, 810, 990]},
	# the sea itself: tappable, no land of its own
	"glimmora": {"name": "Sea of Glimmora", "side": "sea", "lab": Vector2(800, 560), "codex": "Sea of Glimmora", "codex_cat": "places",
		"blurb": "The sea at the heart of the land, busy with boats.", "water": true},
}

## Name-only labels that can't be tapped.
const DECOR_LABELS := [["Inlet of Angora", Vector2(450, 905)]]


static func px(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(at(Vector2(flat[i], flat[i + 1])))
	return out


static func at(p: Vector2) -> Vector2:
	return (p - Vector2(180, 140)) / 10.0


static func to_world(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x - SHEET.x * 0.5, y, p.y - SHEET.y * 0.5)


static func to_map(w: Vector3) -> Vector2:
	return Vector2(w.x + SHEET.x * 0.5, w.z + SHEET.y * 0.5)
