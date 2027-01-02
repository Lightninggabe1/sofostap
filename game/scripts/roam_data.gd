extends RefCounted
## Free roam's tables (design/roam.md). New content is a row here, not new code.
## The `static var` tables belong to one kingdom and are swapped by use(): Glenwood's are here,
## the others' in roam_<kingdom>_data.gd. The `const` ones (plants, potions, furniture) are shared.

const KINGDOMS := {"glenwood": "Glenwood", "quincer": "Quincer", "balaria": "Balaria", "orlov": "Orlov Forest"}
const LOCAL := ["PLANT_ORDER", "PATCHES", "POTION_ORDER", "PLACES", "MISSIONS", "BUTTONS", "FRIENDS", "SNOWY_AT", "RUNS", "HIDE_HOST",
	"HIDES", "FISH_SPOTS", "FISH", "FAVOURS", "HOME", "BOARD", "TABLE", "DOOR", "LANTERNS", "LANTERN_NAMES", "BUTTON_PRIZE", "PLACE_LABELS", "PACKS", "REGROW"]

static var here := "glenwood"
static var _own := {}  # Glenwood's tables, kept while another kingdom's are in use

static var HOME := Vector3(2.2, 0, -132.5)  # where you arrive
static var BOARD := Vector3(-29.0, 0, -101.2)  # the notice board
static var TABLE := Vector3(-12.4, 0, -157.3)  # Snowy's brewing table
static var DOOR := Vector3(0, 1.5, -195.4)  # the castle's great doors (only Glenwood has an inside)
const GARDEN_DOOR := Vector3(42.5, 0.1, -298.0)  # from the conservatory to the gardens
static var LANTERNS := {"gate": Vector3(6, 0, -141), "garden": Vector3(8, 0, -313), "green": Vector3(-11, 0, -94), "bridge": Vector3(9, 0, -50), "mill": Vector3(-52, 0, 38), "forest": Vector3(-88, 0, 106)}
static var LANTERN_NAMES := [["gate", "Palace gate"], ["garden", "Potion garden"], ["green", "Village green"], ["bridge", "Stone bridge"], ["mill", "Windmill"], ["forest", "Forest edge"]]
static var BUTTON_PRIZE := "hoard"
static var REGROW := 150.0  # seconds until a picked plant is back
static var PACKS := []  # enemies that walk about whether there's a job on or not (Orlov only)
static var PLACE_LABELS := [["GLENWOOD CASTLE", Vector3(0, 0, -240)], ["POTION GARDEN", Vector3(112, 0, -336)], ["VILLAGE", Vector3(-84, 0, -118)], ["FIELDS", Vector3(92, 0, 54)], ["GLENWOOD FOREST", Vector3(-92, 0, 166)], ["OLD CAMP", Vector3(8, 0, 168)]]


## Load one kingdom's tables. roam.gd calls this before it builds anything.
## Glenwood's own table, whichever kingdom you're in.
static func glenwood(what: String) -> Variant:
	return _own[what] if _own.has(what) else (load("res://scripts/roam_data.gd") as GDScript).get(what)


static func use(kingdom: String) -> void:
	var me: GDScript = load("res://scripts/roam_data.gd")
	if _own.is_empty():
		for k in LOCAL:
			_own[k] = me.get(k)
	here = kingdom
	var from = load("res://scripts/roam_%s_data.gd" % kingdom) if kingdom != "glenwood" else null
	for k in LOCAL:
		var v = from.get(k) if from else _own[k]
		me.set(k, v if v != null else _own[k])

# ---------- plants ----------
const PLANTS := {
	"moonpetal": {"name": "Moonpetal", "col": Color(0.72, 0.8, 1.0), "where": "churchyard, palace, green · doubles at night"},
	"emberroot": {"name": "Emberroot", "col": Color(1.0, 0.56, 0.22), "where": "the farm and the wheat fields"},
	"frostmint": {"name": "Frostmint", "col": Color(0.5, 0.95, 0.88), "where": "along the stream and by the pond"},
	"sunthistle": {"name": "Sunthistle", "col": Color(1.0, 0.74, 0.16), "where": "Quincer: the castle walls and fields"},
	"ironfern": {"name": "Ironfern", "col": Color(0.4, 0.56, 0.95), "where": "Quincer: the battlefield and camps"},
	"bellcap": {"name": "Bellcap", "col": Color(1.0, 0.28, 0.3), "where": "Quincer: the town and the woods"},
	"kelpcurl": {"name": "Kelp curl", "col": Color(0.25, 0.85, 0.6), "where": "Balaria: wherever it's wet"},
	"pearlbud": {"name": "Pearl bud", "col": Color(1.0, 0.8, 0.86), "where": "Balaria: cracks in the Kelp Rocks"},
	"saltstar": {"name": "Saltstar", "col": Color(0.86, 0.95, 1.0), "where": "Balaria: dry sand on the fort beach"},
	"wolfmoss": {"name": "Wolfmoss", "col": Color(0.62, 1.0, 0.55), "where": "RARE · Orlov Forest: the woods either side of the path"},
	"ghostcap": {"name": "Ghostcap", "col": Color(0.66, 0.86, 1.0), "where": "RARE · Orlov Forest: the brook, the glade and the post"},
	"dragonthorn": {"name": "Dragonthorn", "col": Color(1.0, 0.24, 0.36), "where": "RARE · Orlov Forest: inside the Beasts' castle"},
}
static var PLANT_ORDER := ["moonpetal", "emberroot", "frostmint"]

## Where each plant grows: hand-placed, each in ground that suits it.
static var PATCHES := {
	"moonpetal": [
		Vector3(25.5, 0, -119.6), Vector3(31.5, 0, -119.4), Vector3(37.6, 0, -118.6), Vector3(40.2, 0, -109.0),  # between the gravestones
		Vector3(-13.0, 0, -101.6), Vector3(-29.2, 0, -96.2), Vector3(-18.6, 0, -94.6),  # round the green
		Vector3(12.6, 0, -145.6), Vector3(-12.6, 0, -145.6), Vector3(30.0, 0, -160.0), Vector3(-30.0, 0, -166.0),  # outside the palace walls
	],
	"emberroot": [
		Vector3(-68.6, 0, 34.0), Vector3(-58.0, 0, 34.6), Vector3(-92.0, 0, 34.0), Vector3(-44.0, 0, 6.6),
		Vector3(-24.0, 0, 6.4), Vector3(12.0, 0, 33.0), Vector3(34.0, 0, 33.4), Vector3(-14.0, 0, 39.4),
		Vector3(5.0, 0, 54.0), Vector3(24.0, 0, 54.0), Vector3(-24.0, 0, 54.0),
	],
	"frostmint": [
		Vector3(-14.0, 0, -36.4), Vector3(-26.0, 0, -47.8), Vector3(-40.0, 0, -36.6), Vector3(-58.0, 0, -47.6),
		Vector3(14.6, 0, -47.8), Vector3(27.0, 0, -36.4), Vector3(41.0, 0, -47.6), Vector3(58.0, 0, -36.6),
		Vector3(76.4, 0, -47.4), Vector3(-76.6, 0, -36.2),
	],
}

# ---------- potions ----------
## fx runs through the same effects as every toy's moves (toy.gd _run_effect, gadgets.gd).
const POTIONS := {
	"moonmilk": {"name": "MOONMILK", "col": Color(0.75, 0.85, 1.0), "needs": {"moonpetal": 2, "frostmint": 1},
		"desc": "Everyone near you gets 60 health back, and knocked-out friends wake up.",
		"fx": {"t": "buff", "heal": 60.0, "allies": 9.0, "revive": true, "color": Color(0.7, 0.85, 1.0)}},
	"emberbrew": {"name": "EMBERBREW", "col": Color(1.0, 0.6, 0.25), "needs": {"emberroot": 2, "moonpetal": 1},
		"desc": "The whole squad hits half again as hard and moves faster for 14 seconds.",
		"fx": {"t": "buff", "dmg_mult": 1.5, "speed": 1.2, "dur": 14.0, "allies": 9.0, "color": Color(1.0, 0.6, 0.25)}},
	"frostfizz": {"name": "FROSTFIZZ", "col": Color(0.55, 0.95, 0.95), "needs": {"frostmint": 2, "emberroot": 1},
		"desc": "Throw it: everyone in the fizz freezes solid for 4 seconds.",
		"fx": {"t": "flask", "aim": "enemy", "radius": 4.0, "life": 3.0, "interval": 0.4, "sleep": 4.0, "burst": 18.0, "color": Color(0.55, 0.95, 1.0)}},
	"stoneskin": {"name": "STONESKIN", "col": Color(0.72, 0.8, 1.0), "needs": {"ironfern": 2, "sunthistle": 1},
		"desc": "The whole squad takes half the damage for 16 seconds.",
		"fx": {"t": "buff", "dr": 0.5, "dur": 16.0, "allies": 9.0, "color": Color(0.7, 0.78, 1.0)}},
	"quicksyrup": {"name": "QUICKSYRUP", "col": Color(1.0, 0.85, 0.35), "needs": {"sunthistle": 2, "bellcap": 1},
		"desc": "The squad runs like the wind for 14 seconds, and your ultimate jumps up by 35%.",
		"fx": {"t": "buff", "speed": 1.45, "dur": 14.0, "ult": 35.0, "allies": 9.0, "color": Color(1.0, 0.85, 0.35)}},
	"thundercork": {"name": "THUNDERCORK", "col": Color(1.0, 0.45, 0.5), "needs": {"bellcap": 2, "ironfern": 1},
		"desc": "Throw it and cover your ears: a bang that hurts everyone near it and sends them running.",
		"fx": {"t": "flask", "aim": "enemy", "radius": 4.5, "life": 1.2, "interval": 0.4, "panic": 5.0, "burst": 55.0, "color": Color(1.0, 0.5, 0.5)}},
	"tidetonic": {"name": "TIDE TONIC", "col": Color(0.35, 0.85, 0.75), "needs": {"kelpcurl": 2, "saltstar": 1},
		"desc": "A bit of everything: 25 health, tougher, quicker and stronger, for the whole squad, for 12 seconds.",
		"fx": {"t": "buff", "heal": 25.0, "dr": 0.2, "speed": 1.2, "dmg_mult": 1.2, "dur": 12.0, "allies": 9.0, "color": Color(0.4, 0.9, 0.8)}},
	"whirlpot": {"name": "WHIRLPOT", "col": Color(0.4, 0.6, 1.0), "needs": {"saltstar": 2, "kelpcurl": 1},
		"desc": "Throw it: a whirlpool drags every soldier near it into the middle, all in one handy heap.",
		"fx": {"t": "flask", "aim": "enemy", "orb": true, "radius": 5.0, "life": 4.0, "interval": 0.25, "dmg": 3.0, "stagger": 5.0, "pull": 8.0, "burst": 16.0, "color": Color(0.4, 0.65, 1.0)}},
	"beastblood": {"name": "BEASTBLOOD", "col": Color(1.0, 0.3, 0.3), "needs": {"dragonthorn": 2, "wolfmoss": 1},
		"desc": "The strong stuff. The whole squad hits twice as hard and takes a third less damage for 18 seconds.",
		"fx": {"t": "buff", "dmg_mult": 2.0, "dr": 0.33, "speed": 1.15, "dur": 18.0, "allies": 12.0, "color": Color(1.0, 0.3, 0.3)}},
	"ghostmilk": {"name": "GHOSTMILK", "col": Color(0.8, 0.92, 1.0), "needs": {"ghostcap": 2, "wolfmoss": 1},
		"desc": "Everybody back on their feet, 120 health each, and half the damage for 10 seconds.",
		"fx": {"t": "buff", "heal": 120.0, "revive": true, "dr": 0.5, "dur": 10.0, "allies": 12.0, "color": Color(0.8, 0.92, 1.0)}},
	"blackfrost": {"name": "BLACKFROST", "col": Color(0.5, 0.55, 1.0), "needs": {"ghostcap": 2, "dragonthorn": 1},
		"desc": "Throw it: a huge burst of cold that hits like a cart and freezes everyone near it for 5 seconds.",
		"fx": {"t": "flask", "aim": "enemy", "radius": 5.5, "life": 3.0, "interval": 0.4, "sleep": 5.0, "burst": 130.0, "color": Color(0.5, 0.55, 1.0)}},
	"pearlglow": {"name": "PEARLGLOW", "col": Color(1.0, 0.82, 0.9), "needs": {"pearlbud": 3},
		"desc": "You shine. Your ultimate jumps up by 70%.",
		"fx": {"t": "buff", "ult": 70.0, "dur": 2.0, "allies": 0.0, "color": Color(1.0, 0.85, 0.95)}},
}
static var POTION_ORDER := ["moonmilk", "emberbrew", "frostfizz"]

# ---------- missions ----------
## Where a mission happens: `at` its middle, `drop` where the squad arrives, `spawn` where
## soldiers turn up, `marks` the things a sabotage mission wrecks, `beats` the guards' rounds
## ([post, yaw, route]) and `prize`/`exit` for an infiltration.
static var PLACES := {
	"camp": {"name": "Old Wilden camp", "at": Vector3(0, 0, 146), "drop": Vector3(0, 0, 108), "yaw": PI,
		"spawn": [Vector3(-14, 0, 150), Vector3(14, 0, 152), Vector3(0, 0, 160), Vector3(-34, 0, 140), Vector3(36, 0, 140)],
		"marks": [Vector3(-44, 0, 122.2), Vector3(12, 0, 126.2), Vector3(52, 0, 120.2)], "mark_name": "WRECK THE CATAPULT",
		"beats": [[Vector3(-14, 0, 134), 0.0, [Vector2(-14, 134), Vector2(8, 134)]], [Vector3(20, 0, 146), PI, [Vector2(20, 146), Vector2(20, 134)]],
			[Vector3(-8, 0, 150), PI * 0.5, [Vector2(-8, 150), Vector2(10, 150)]], [Vector3(27.0, 0, 153.2), 0.0, []], [Vector3(38, 0, 140), 0.0, [Vector2(38, 140), Vector2(38, 152)]]],
		"prize": Vector3(29.8, 0, 160.4), "exit": Vector3(0, 0, 110)},
	"fields": {"name": "Hedgerow fields", "at": Vector3(0, 0, 54), "drop": Vector3(0, 0, 30), "yaw": PI,
		"spawn": [Vector3(-14, 0, 62), Vector3(14, 0, 62), Vector3(0, 0, 68), Vector3(-26, 0, 54), Vector3(26, 0, 54)],
		"marks": [Vector3(-30, 0, 54), Vector3(30, 0, 54), Vector3(0, 0, 62)], "mark_name": "SMASH THE SEED CASK",
		"beats": [[Vector3(-12, 0, 54), 0.0, [Vector2(-12, 54), Vector2(12, 54)]], [Vector3(4, 0, 60), 0.0, [Vector2(3, 60), Vector2(3, 45)]],
			[Vector3(-30, 0, 57), 0.0, []], [Vector3(26, 0, 54), PI * 0.5, [Vector2(26, 54), Vector2(40, 54)]]],
		"prize": Vector3(0, 0, 64.5), "exit": Vector3(0, 0, 26)},
	"mill": {"name": "Windmill farm", "at": Vector3(-60, 0, 36), "drop": Vector3(-32, 0, 38.6), "yaw": PI * 0.5,
		"spawn": [Vector3(-66, 0, 38), Vector3(-76, 0, 39), Vector3(-54, 0, 34), Vector3(-88, 0, 36)],
		"marks": [Vector3(-52, 0, 41.5), Vector3(-72, 0, 37), Vector3(-88, 0, 31)], "mark_name": "TIP OUT THE STOLEN FLOUR",
		"beats": [[Vector3(-48, 0, 39), -PI * 0.5, [Vector2(-48, 39), Vector2(-66, 39)]], [Vector3(-74, 0, 39), PI * 0.5, [Vector2(-74, 39), Vector2(-86, 39)]],
			[Vector3(-58, 0, 34), PI, []], [Vector3(-88, 0, 34), 0.0, [Vector2(-88, 36), Vector2(-88, 28)]]],
		"prize": Vector3(-88, 0, 27.0), "exit": Vector3(-34, 0, 38.6)},
	"bridge": {"name": "Stone bridge", "at": Vector3(0, 0, -24), "drop": Vector3(0, 0, -56), "yaw": PI,
		"spawn": [Vector3(-10, 0, -26), Vector3(10, 0, -28), Vector3(0, 0, -16), Vector3(-20, 0, -14), Vector3(14, 0, -10)],
		"marks": [Vector3(-4.0, 0, -30), Vector3(4.0, 0, -30), Vector3(0, 0, -14)], "mark_name": "PULL UP THE STRANGLEVINE",
		"beats": [[Vector3(-4, 0, -30), PI, [Vector2(-10, -30), Vector2(10, -30)]], [Vector3(2, 0, -20), PI, [Vector2(2, -20), Vector2(2, -8)]],
			[Vector3(12, 0, -14), -PI * 0.5, []]],
		"prize": Vector3(0, 0, -8), "exit": Vector3(0, 0, -54)},
}

## A mission is one row. foes: soldiers per wave at difficulty I; ranks/kinds mix in by themselves.
static var MISSIONS := [
	{"id": "ex_bridge", "type": "exterminate", "place": "bridge", "name": "Toll Trouble", "foes": [5, 6], "gold": 40, "xp": 40,
		"text": "Wilden stragglers are charging villagers a toll to cross their own bridge."},
	{"id": "sa_fields", "type": "sabotage", "place": "fields", "name": "Bad Seeds", "foes": [5, 4], "gold": 50, "xp": 45,
		"text": "They're planting stranglevine in the wheat. Smash the seed casks before it sprouts."},
	{"id": "in_mill", "type": "infiltrate", "place": "mill", "name": "The Miller's Key", "foes": [4, 0], "gold": 55, "xp": 50, "prize": "THE MILLER'S KEY",
		"text": "Stragglers sleep in the barn with the miller's key. Fetch it and don't wake the farm."},
	{"id": "ex_mill", "type": "exterminate", "place": "mill", "name": "Flour Fight", "foes": [6, 7], "gold": 60, "xp": 55, "after": 2,
		"text": "They've come back for the flour. All of them, this time."},
	{"id": "sa_camp", "type": "sabotage", "place": "camp", "name": "Splinters", "foes": [6, 5], "gold": 75, "xp": 65, "after": 3,
		"text": "Three catapults still stand in the old camp. Make sure they never throw again."},
	{"id": "de_fields", "type": "defend", "place": "fields", "name": "Pumpkin Watch", "foes": [4, 5, 6], "gold": 85, "xp": 75, "after": 3, "ward": "pumpkin",
		"text": "The farmers have been growing it since spring. The stragglers want soup. Nobody gets soup."},
	{"id": "in_camp", "type": "infiltrate", "place": "camp", "name": "Hask's Hat Box", "foes": [5, 0], "gold": 80, "xp": 70, "after": 4, "prize": "THE HAT BOX",
		"text": "The governor left his best hat box in his tent. His soldiers guard it as if it were treasure."},
	{"id": "ex_fields", "type": "exterminate", "place": "fields", "name": "Harvest Guard", "foes": [7, 8, 9], "gold": 95, "xp": 85, "after": 5,
		"text": "The wheat is ripe and they want it. Hold the field while the farmers work."},
	{"id": "en_camp", "type": "exterminate", "place": "camp", "name": "The Long Night", "foes": [5], "gold": 60, "xp": 60, "after": 5, "endless": true,
		"text": "They keep coming. See how many waves you can stand against. Give up whenever you like: you're paid for every wave you beat."},
	{"id": "ex_camp", "type": "exterminate", "place": "camp", "name": "The Last Parade", "foes": [8, 9, 6], "gold": 130, "xp": 120, "after": 7, "boss": true,
		"text": "A Thornknight has rallied everyone who's left. End it, and Glenwood can sleep."},
]
const TYPE_COL := {"exterminate": Color(1.0, 0.45, 0.4), "sabotage": Color(1.0, 0.7, 0.3), "infiltrate": Color(0.55, 0.75, 1.0), "defend": Color(0.45, 0.85, 0.55)}
const TYPE_ICON := {"exterminate": "enemy", "sabotage": "fire", "infiltrate": "toy", "defend": "block"}
const TIERS := [
	{"name": "I", "foes": 1.0, "hp": 1.0, "dmg": 1.0, "pay": 1.0},
	{"name": "II", "foes": 1.4, "hp": 1.5, "dmg": 1.6, "pay": 1.6},
	{"name": "III", "foes": 1.7, "hp": 2.0, "dmg": 2.0, "pay": 2.4},
]

# ---------- moon buttons ----------
## Twelve golden buttons, each somewhere worth looking: [id, where, a clue].
static var BUTTONS := [
	["well", Vector3(-20, 1.6, -98.5), "Make a wish on the green."],
	["altar", Vector3(35.4, 0.9, -112), "Where the candles never go out."],
	["loaves", Vector3(16.4, 0.9, -82.2), "Smell of warm bread."],
	["forge", Vector3(-31.4, 0.9, -78.6), "Where the hammer rings."],
	["loom", Vector3(-38.0, 0.9, -102.6), "Behind the half-made cloth."],
	["orchard", Vector3(-59.0, 0.9, -103.0), "The hens are guarding something."],
	["walk", Vector3(0, 6.9, -152.0), "Stand where the cannons stand."],
	["fountain", Vector3(3.4, 0.9, -161.0), "Coins and a splash."],
	["ford", Vector3(72, 0.9, -42), "Five stones, wet feet."],
	["mill", Vector3(-62, 11.2, 50.0), "As high as the sails."],
	["pine", Vector3(-54.0, 0.9, 118.4), "Under Hedwig's favourite tree."],
	["drums", Vector3(-26, 2.0, 147.6), "Where the war drums stood."],
]
const BUTTON_GOLD := 25

# ---------- people to talk to ----------
## Toys at home in Glenwood: [toy, where, yaw, lines]. Anyone in your squad isn't here as well.
static var FRIENDS := [
	["bruno", Vector3(3.6, 0, -146.0), 0.0, ["Forty years on this gate. Nothing gets past me. Except cats.", "Two stragglers at the bridge at dawn. I counted them so you didn't have to.", "Keep your back to a wall and your ears up. That's all there is to it."]],
	["vanilia", Vector3(-31.0, 0, -61.0), 0.4, ["Mind the carrots! That row is for eating. THIS row is for throwing.", "The storm was good for the soil, you know. Terrible for everything else.", "Emberroot grows wherever the ground got scorched. Look along the wheat."]],
	["rocket", Vector3(-27.6, 0, -84.8), 2.6, ["The smith lets me borrow the forge if I don't touch anything. I touched everything.", "I'm building something. It hums. It isn't meant to hum.", "If it's broken I can fix it. If it isn't broken, give me a minute."]],
	["littlebright", Vector3(21.6, 0, -108.6), -1.2, ["Moonpetals open at night. Pick them then and you'll get twice as many.", "Snowy brews Moonmilk from my recipe. He says it's his recipe. It's mine.", "If someone falls, don't leave them. That's the only rule I have."]],
	["snorlax", Vector3(-15.4, 0, -101.2), 0.8, ["Zzz... five more minutes...", "Is it lunch? Wake me when it's lunch.", "Mmf. This grass is the best grass in Moonlit."]],
	["timmy", Vector3(-72.0, 0, 39.8), 1.2, ["What are YOU looking at?", "I spun all the way down that hill once. Nobody clapped.", "The pond's mine. The mint by the stream you can have."]],
	["edith", Vector3(-12.4, 0, -105.2), 0.3, ["Shh. I'm reading.", "A guard sees what's in front of him. So don't be in front of him.", "There are twelve gold buttons hidden about the place. I've found eleven."]],
	["chockles", Vector3(6.4, 0, -53.6), 3.0, ["HELLO! Lovely bridge, isn't it? I helped mend it!", "If you're going fighting, eat something first. That's my whole plan.", "I'm not lost. I'm enjoying the view."]],
]
static var SNOWY_AT := Vector3(-12.6, 0, -159.8)

# ---------- furniture ----------
## [id, name, model, price, scale, layer]. layer: "floor" stands on the floor, "rug" lies under things.
const FURNITURE := [
	{"id": "chair", "name": "Cushion chair", "path": "office/chairCushion.glb", "price": 15, "s": 2.0},
	{"id": "rug", "name": "Round rug", "path": "office/rugRound.glb", "price": 20, "s": 2.0, "rug": true, "cosy": 3},
	{"id": "rug2", "name": "Long rug", "path": "office/rugRectangle.glb", "price": 25, "s": 2.0, "rug": true, "cosy": 3},
	{"id": "plant", "name": "Potted plant", "path": "office/pottedPlant.glb", "price": 20, "s": 2.0, "cosy": 3},
	{"id": "coffee", "name": "Tea table", "path": "office/tableCoffee.glb", "price": 25, "s": 2.0},
	{"id": "round", "name": "Round table", "path": "office/tableRound.glb", "price": 35, "s": 2.0},
	{"id": "lamp", "name": "Floor lamp", "path": "office/lampRoundFloor.glb", "price": 35, "s": 2.0, "light": true, "cosy": 5},
	{"id": "armchair", "name": "Lounge chair", "path": "office/loungeChair.glb", "price": 45, "s": 2.0, "cosy": 4},
	{"id": "bench", "name": "Window bench", "path": "office/benchCushion.glb", "price": 40, "s": 2.0},
	{"id": "books", "name": "Bookcase", "path": "office/bookcaseOpen.glb", "price": 50, "s": 2.0, "cosy": 4},
	{"id": "books2", "name": "Low bookcase", "path": "office/bookcaseOpenLow.glb", "price": 40, "s": 2.0},
	{"id": "single", "name": "Single bed", "path": "office/bedSingle.glb", "price": 60, "s": 2.0, "cosy": 5},
	{"id": "bunk", "name": "Bunk bed", "path": "office/bedBunk.glb", "price": 90, "s": 2.0, "cosy": 6},
	{"id": "sofa", "name": "Big sofa", "path": "office/loungeSofa.glb", "price": 80, "s": 2.0, "cosy": 7},
	{"id": "double", "name": "Royal bed", "path": "office/bedDouble.glb", "price": 140, "s": 2.0, "cosy": 8},
	{"id": "radio", "name": "Side table", "path": "office/sideTableDrawers.glb", "price": 25, "s": 2.0},
	{"id": "tv", "name": "Old television", "path": "office/televisionVintage.glb", "price": 70, "s": 2.0, "cosy": 4},
	{"id": "coat", "name": "Coat rack", "path": "office/coatRackStanding.glb", "price": 20, "s": 2.0},
	{"id": "candles", "name": "Tall candles", "path": "props/CandleStick_Stand.gltf", "price": 30, "s": 1.0, "light": true, "cosy": 5},
	{"id": "stand", "name": "Weapon stand", "path": "props/WeaponStand.gltf", "price": 60, "s": 1.0, "cosy": 3},
	{"id": "dummy", "name": "Training dummy", "path": "props/Dummy.gltf", "price": 45, "s": 0.8},
	{"id": "cauldron", "name": "Little cauldron", "path": "props/Cauldron.gltf", "price": 45, "s": 0.9, "cosy": 3},
	{"id": "clock", "name": "Rivett's clock", "path": "quincer_clock", "price": 0, "s": 1.0, "prize": true, "cosy": 15},
	{"id": "bubble", "name": "Bubble lamp", "path": "balaria_bubble", "price": 0, "s": 1.0, "prize": true, "cosy": 15},
	{"id": "beastlamp", "name": "Beast's lantern", "path": "props/Lantern_Wall.gltf", "price": 0, "s": 1.6, "prize": true, "light": true, "cosy": 15},
	{"id": "hoard", "name": "Moon-button hoard", "path": "props/Coin_Pile_2.gltf", "price": 0, "s": 1.2, "prize": true, "cosy": 15},
]


static func furniture(id: String) -> Dictionary:
	for f in FURNITURE:
		if f["id"] == id:
			return f
	return {}


static func mission(id: String) -> Dictionary:
	for m in MISSIONS:
		if m["id"] == id:
			return m
	return {}


# ---------- things to do between jobs (roam_games.gd) ----------

## Lantern runs: pass every ring in order. [id, name, start, rings (x, z), gold time, silver time].
static var RUNS := [
	["village", "Village dash", Vector3(4.6, 0, -122.0), [Vector2(0, -108), Vector2(-12, -90), Vector2(-34, -90), Vector2(-47, -90), Vector2(-34, -90), Vector2(-14, -90), Vector2(0, -88), Vector2(0, -70), Vector2(0, -56), Vector2(0, -74), Vector2(0, -90), Vector2(20, -90), Vector2(34, -90), Vector2(47, -90), Vector2(24, -90), Vector2(0, -104), Vector2(0, -126)]],
	["mill", "Miller's mile", Vector3(5.0, 0, -28.0), [Vector2(0, -16), Vector2(0, 4), Vector2(0, 24), Vector2(0, 38.6), Vector2(-24, 38.6), Vector2(-44, 38.6), Vector2(-46, 20), Vector2(-46, 2), Vector2(-34, -14), Vector2(-18, -18), Vector2(0, -16), Vector2(0, -32), Vector2(0, -50)]],
	["forest", "Forest gallop", Vector3(5.6, 0, 88.0), [Vector2(0, 98), Vector2(0, 112), Vector2(0, 124), Vector2(-14, 136), Vector2(-18, 158), Vector2(0, 152), Vector2(18, 146), Vector2(0, 126), Vector2(0, 110), Vector2(0, 92), Vector2(0, 72), Vector2(0, 54)]],
]
const RUN_PAY := [40, 25, 10]  # gold for a gold, silver, bronze lantern

## Hide and seek on the green: five toys pick from these places. FLOPSY counts.
static var HIDE_HOST := Vector3(-25.4, 0, -94.6)
const HIDE_TIME := 100.0
static var HIDES := [
	[Vector3(-44.0, 0, -100.0), 1.0], [Vector3(-52.0, 0, -107.0), 0.5], [Vector3(-20.0, 0, -72.0), 3.0], [Vector3(-40.0, 0, -71.0), 0.0], [Vector3(-26.5, 0, -110.0), 2.0],
	[Vector3(9.0, 0, -113.0), 1.5], [Vector3(20.0, 0, -98.0), 0.0], [Vector3(40.0, 0, -121.0), 0.0], [Vector3(12.0, 0, -70.0), 2.6], [Vector3(-8.0, 0, -116.0), 4.0], [Vector3(30.0, 0, -78.0), 3.0], [Vector3(-5.6, 0, -66.0), 1.6],
]
const HIDERS := ["pretzy", "boubou", "doudou", "melon", "lasagna", "fizz", "sophie", "rudolph", "paddington", "smanbow", "haneda", "waddle", "rocket", "vanilia", "littlebright"]
const HIDE_PAY := 45

## Fishing: [spot id, stand here, the water]. Tap when it bites, then stop the needle in the green.
static var FISH_SPOTS := [["pond", Vector3(-63.2, 0, 21.6), Vector3(-67.0, 0.1, 22.0)], ["stream", Vector3(21.5, 0, -48.9), Vector3(20.6, 0.1, -42.6)]]
## [id, name, colour, gold, how often, where ("" both), night only, speed of the needle]
static var FISH := [
	["minnow", "Button minnow", Color(0.75, 0.82, 0.9), 6, 30, "", false, 1.0],
	["perch", "Sequin perch", Color(0.5, 0.85, 0.6), 10, 22, "stream", false, 1.15],
	["carp", "Velvet carp", Color(0.85, 0.45, 0.35), 12, 22, "pond", false, 1.15],
	["sock", "Somebody's sock", Color(0.9, 0.5, 0.7), 1, 10, "", false, 0.8],
	["eel", "Zipper eel", Color(0.5, 0.52, 0.66), 18, 12, "stream", false, 1.5],
	["frog", "Beanbag frog", Color(0.55, 0.78, 0.3), 18, 12, "pond", false, 1.4],
	["moontrout", "Moon trout", Color(0.72, 0.8, 1.0), 35, 16, "", true, 1.7],
	["guppy", "Golden guppy", Color(1.0, 0.8, 0.3), 60, 4, "", false, 2.0],
]

## Favours: what each friend would like, in order. {bag: {id: n}} · gold · what they say after.
## Doing both earns a gift for your room.
static var FAVOURS := {
	"bruno": [["My lantern's low. Three emberroot would keep it lit till spring.", {"plants": {"emberroot": 3}}, 25, "That'll do. That'll do nicely. Here."],
		["Never told anyone this. I like fish. A velvet carp, if you see one.", {"fish": {"carp": 1}}, 35, "Not a word to the other guards."], "stand"],
	"vanilia": [["The carrots want frostmint round them. Four sprigs keeps the slugs off.", {"plants": {"frostmint": 4}}, 25, "Look at that. Not a slug in sight."],
		["A Moonmilk for my poor radishes? One bottle. They've had a dreadful year.", {"potions": {"moonmilk": 1}}, 45, "They're standing up straighter already!"], "plant"],
	"rocket": [["I need something that burns slowly. Four emberroot. Don't ask.", {"plants": {"emberroot": 4}}, 25, "It hums LOUDER now. Perfect."],
		["A zipper eel! For the... never mind what for.", {"fish": {"eel": 1}}, 45, "I'll give it back. Probably."], "tv"],
	"littlebright": [["Five moonpetals for the chapel, please. They're for the ones who can't sleep.", {"plants": {"moonpetal": 5}}, 30, "They'll glow all night. Thank you."],
		["A moon trout only comes up after dark. Would you show me one?", {"fish": {"moontrout": 1}}, 60, "It's like a piece of the sky. We'll let it go again."], "candles"],
	"snorlax": [["Something... crunchy... two frostmint...", {"plants": {"frostmint": 2}}, 20, "Mmm. Minty. Zzz."],
		["Dreamed about a frog. A beanbag one. Good pillow, a frog.", {"fish": {"frog": 1}}, 45, "Zzz... best friend... zzz..."], "single"],
	"timmy": [["I dropped a sock in the water. It's NOT mine. Get it anyway.", {"fish": {"sock": 1}}, 40, "I said it's not mine. Give it here."],
		["Bet you can't bring me a Frostfizz. Bet you spill it.", {"potions": {"frostfizz": 1}}, 45, "...You didn't spill it. Fine. FINE. Thanks."], "dummy"],
	"edith": [["Three moonpetals. To read by. Quietly.", {"plants": {"moonpetal": 3}}, 25, "Better than candles. No smoke, no noise."],
		["Two minnows. The cat and I have an arrangement.", {"fish": {"minnow": 2}}, 35, "She'll tell me what she hears tonight."], "books2"],
	"chockles": [["Soup day! Two emberroot and two frostmint, and you're invited!", {"plants": {"emberroot": 2, "frostmint": 2}}, 30, "SOUP! You get the first bowl!"],
		["An Emberbrew would warm up the whole street!", {"potions": {"emberbrew": 1}}, 45, "HOO! That's got a kick! Lovely!"], "coffee"],
}
