extends RefCounted
## Free roam in Orlov Forest: this kingdom's tables, with the same names as roam_data.gd's, which
## swaps them in. Positions are the world's: the Plot at the south gate (z 132), the shack's
## clearing (0, 30), the brook (z -24), the glade (12, -52), the Wilden post (-40, -66) and the
## Beasts' castle (0, -140).
## Story: Grizzlemaw is beaten and Dragon is home. The Beasts have no chief, so they all want to
## be it. (Proposal: Gabriel and Hannah can change it all.)

const HOME := Vector3(0, 0, 124)
const BOARD := Vector3(-7, 0, 128)
const TABLE := Vector3(8, 0, 118)
const DOOR := Vector3(0, 0, 124)
const SNOWY_AT := Vector3(10, 0, 118)
const BUTTON_PRIZE := "beastlamp"

const LANTERNS := {"gate": Vector3(-6, 0, 118), "shack": Vector3(-3.5, 0, 38.5), "glade": Vector3(24, 0, -40), "post": Vector3(-12, 0, -50), "castle": Vector3(32, 0, -104)}
const LANTERN_NAMES := [["gate", "The Plot"], ["shack", "Woodcutter's shack"], ["glade", "Moonlit glade"], ["post", "Wilden post"], ["castle", "Beasts' castle"]]
const PLACE_LABELS := [["THE PLOT", Vector3(0, 0, 144)], ["THE SHACK", Vector3(0, 0, 18)], ["MOONLIT GLADE", Vector3(34, 0, -54)], ["WILDEN POST", Vector3(-44, 0, -84)], ["BEASTS' CASTLE", Vector3(0, 0, -178)]]

const PLANT_ORDER := ["wolfmoss", "ghostcap", "dragonthorn"]
const POTION_ORDER := ["beastblood", "ghostmilk", "blackfrost"]
const REGROW := 240.0  # rare: the ground takes its time
const PATCHES := {
	"wolfmoss": [Vector3(36, 0, 92), Vector3(48, 0, 88), Vector3(44, 0, 72), Vector3(-52, 0, 100), Vector3(-40, 0, 92), Vector3(-44, 0, 80), Vector3(-28, 0, 60), Vector3(28, 0, 48)],
	"ghostcap": [Vector3(-28, 0, -8), Vector3(-16, 0, -16), Vector3(48, 0, -8), Vector3(56, 0, -20), Vector3(8, 0, -68), Vector3(24, 0, -64), Vector3(-36, 0, -80), Vector3(-56, 0, -54.6)],
	"dragonthorn": [Vector3(-28, 0, -140), Vector3(28, 0, -136), Vector3(-24, 0, -160), Vector3(24, 0, -160), Vector3(-9, 0, -158), Vector3(9, 0, -158)],
}

## Who walks where, job or no job. `beat`: the rounds of the pack; the others keep beside the first.
## Beat a whole pack and it drops `n` of its plant.
const PACKS := [
	{"id": "path", "at": Vector3(0, 0, 92), "foes": ["beast"], "beat": [Vector2(-8, 102), Vector2(5, 86)], "drop": "wolfmoss", "n": 2},
	{"id": "east", "at": Vector3(44, 0, 82), "foes": ["wilden", "shield", "wilden"], "beat": [Vector2(40, 88), Vector2(52, 76)], "drop": "wolfmoss", "n": 3},
	{"id": "west", "at": Vector3(-44, 0, 90), "foes": ["beast", "crow"], "beat": [Vector2(-48, 96), Vector2(-40, 84)], "drop": "wolfmoss", "n": 3},
	{"id": "brook", "at": Vector3(-20, 0, -12), "foes": ["ghost", "ghost", "ghost"], "beat": [Vector2(-28, -12), Vector2(-12, -12)], "drop": "ghostcap", "n": 3},
	{"id": "log", "at": Vector3(48, 0, -14), "foes": ["elder"], "beat": [Vector2(42, -16), Vector2(52, -4)], "drop": "ghostcap", "n": 3},
	{"id": "glade", "at": Vector3(14, 0, -66), "foes": ["beast", "ghost", "beast"], "beat": [Vector2(6, -66), Vector2(20, -64)], "drop": "ghostcap", "n": 4},
	{"id": "post", "at": Vector3(-28, 0, -70), "foes": ["captain", "shield", "wilden"], "beat": [Vector2(-28, -64), Vector2(-28, -76)], "drop": "ghostcap", "n": 4},
	{"id": "gate", "at": Vector3(0, 0, -96), "foes": ["beast", "crow", "beast"], "beat": [Vector2(-10, -96), Vector2(8, -96)], "drop": "dragonthorn", "n": 1},
	{"id": "yard", "at": Vector3(0, 0, -132), "foes": ["elder", "beast", "crow"], "beat": [Vector2(-16, -132), Vector2(12, -132)], "drop": "dragonthorn", "n": 3},
	{"id": "hall", "at": Vector3(0, 0, -157), "foes": ["gnaw"], "beat": [], "drop": "dragonthorn", "n": 5, "gold": 60},
]

const PLACES := {
	"shack": {"name": "Woodcutter's shack", "at": Vector3(0, 0, 42), "drop": Vector3(0, 0, 46), "yaw": 0.0,
		"spawn": [Vector3(-16, 0, 28), Vector3(16, 0, 32), Vector3(-20, 0, 38), Vector3(20, 0, 40), Vector3(0, 0, 60)],
		"marks": [Vector3(-12, 0, 32), Vector3(12, 0, 24), Vector3(0, 0, 20)], "mark_name": "SMASH THE BONE DRUM",
		"beats": [[Vector3(-12, 0, 40), 0.0, [Vector2(-12, 40), Vector2(-12, 28)]], [Vector3(12, 0, 40), PI, [Vector2(12, 40), Vector2(12, 24)]], [Vector3(0, 0, 20), PI, []]],
		"prize": Vector3(0, 0, 18), "exit": Vector3(0, 0, 52)},
	"glade": {"name": "Moonlit glade", "at": Vector3(12, 0, -48), "drop": Vector3(4, 0, -36), "yaw": 0.0,
		"spawn": [Vector3(0, 0, -52), Vector3(24, 0, -48), Vector3(4, 0, -64), Vector3(20, 0, -64), Vector3(12, 0, -40)],
		"marks": [Vector3(4, 0, -48), Vector3(20, 0, -48), Vector3(12, 0, -60)], "mark_name": "SMASH THE GHOST BELL",
		"beats": [[Vector3(4, 0, -44), PI, [Vector2(4, -44), Vector2(16, -44)]], [Vector3(20, 0, -56), 0.0, [Vector2(20, -56), Vector2(20, -44)]], [Vector3(4, 0, -60), 0.0, []]],
		"prize": Vector3(12, 0, -62), "exit": Vector3(4, 0, -34)},
	"post": {"name": "Wilden post", "at": Vector3(-29, 0, -66), "drop": Vector3(-20, 0, -52), "yaw": 0.6,
		"spawn": [Vector3(-28, 0, -76), Vector3(-24, 0, -60), Vector3(-48, 0, -52), Vector3(-20, 0, -72), Vector3(-37, 0, -83)],
		"marks": [Vector3(-28, 0, -58), Vector3(-26, 0, -72), Vector3(-34.6, 0, -66)], "mark_name": "SMASH THE WAR DRUM",
		"beats": [[Vector3(-28, 0, -60), PI, [Vector2(-28, -60), Vector2(-28, -72)]], [Vector3(-20, 0, -72), 0.0, [Vector2(-20, -72), Vector2(-20, -62)]], [Vector3(-36, 0, -80), 0.0, []]],
		"prize": Vector3(-34.6, 0, -66), "exit": Vector3(-20, 0, -48)},
	"castle": {"name": "Beasts' castle", "at": Vector3(0, 0, -130), "drop": Vector3(0, 0, -121), "yaw": 0.0,
		"spawn": [Vector3(-24, 0, -132), Vector3(24, 0, -132), Vector3(-16, 0, -140), Vector3(16, 0, -140), Vector3(0, 0, -144)],
		"marks": [Vector3(-16, 0, -132), Vector3(16, 0, -132), Vector3(-24, 0, -148)], "mark_name": "SMASH THE BONE THRONE",
		"beats": [[Vector3(-12, 0, -128), PI, [Vector2(-12, -128), Vector2(12, -128)]], [Vector3(20, 0, -140), 0.0, [Vector2(20, -140), Vector2(20, -129.5)]], [Vector3(-24, 0, -140), 0.0, [Vector2(-24, -140), Vector2(-24, -128)]]],
		"prize": Vector3(-24, 0, -150), "exit": Vector3(0, 0, -108)},
}

const MISSIONS := [
	{"id": "o_first", "type": "exterminate", "place": "shack", "name": "Something in the Trees", "foes": [2, 3], "gold": 80, "xp": 80,
		"text": "Two or three of them round the shack. That's plenty. Wait for the swing, roll, then hit."},
	{"id": "o_axe", "type": "infiltrate", "place": "shack", "name": "The Good Axe", "foes": [2, 0], "gold": 90, "xp": 80, "prize": "THE GOOD AXE",
		"text": "The woodcutter left in a hurry and left his axe. The Beasts use it to scratch their backs."},
	{"id": "o_bells", "type": "sabotage", "place": "glade", "name": "Quiet, Please", "foes": [3, 3], "gold": 110, "xp": 100, "after": 1,
		"text": "Three bells in the glade, and every ghost in the wood comes when they ring. Stop them ringing."},
	{"id": "o_glade", "type": "exterminate", "place": "glade", "name": "White Sheets", "foes": [3, 4], "gold": 125, "xp": 115, "after": 2,
		"text": "Ghosts. You can only hit them up close, and so can they."},
	{"id": "o_orders", "type": "infiltrate", "place": "post", "name": "Sealed Orders", "foes": [3, 0], "gold": 140, "xp": 125, "after": 3, "prize": "THE SEALED ORDERS",
		"text": "Nobody has told the Wilden post it's over. Find out what they think they're waiting for."},
	{"id": "o_fire", "type": "defend", "place": "shack", "name": "Keep the Fire In", "foes": [2, 3, 3], "gold": 150, "xp": 135, "after": 3, "ward": "lamp",
		"text": "The shack's light is the only one for miles. They can't stand it. Keep it lit."},
	{"id": "o_drums", "type": "sabotage", "place": "post", "name": "No More Drums", "foes": [4, 3], "gold": 160, "xp": 145, "after": 4,
		"text": "Drums carry a long way in fog. Smash all three before somebody answers."},
	{"id": "o_night", "type": "exterminate", "place": "shack", "name": "The Longest Night", "foes": [3], "gold": 130, "xp": 130, "after": 5, "endless": true,
		"text": "They don't stop coming. See how long you can stand there. You're paid for every wave."},
	{"id": "o_throne", "type": "sabotage", "place": "castle", "name": "Three Thrones", "foes": [4, 4], "gold": 190, "xp": 170, "after": 6,
		"text": "With no chief, three of them have built a throne each. Break the lot and nobody's in charge."},
	{"id": "o_gnaw", "type": "exterminate", "place": "castle", "name": "Old Gnaw", "foes": [3, 4, 2], "gold": 260, "xp": 240, "after": 7, "boss": true,
		"text": "Every Beast in the forest is scared of one thing, and it lives in the castle now. Bring potions."},
]

const BUTTONS := [
	["o_gate", Vector3(12, 0.9, 124), "Behind the gate that hums."],
	["o_fence", Vector3(-32, 0.9, 134), "Where the fence thinks nobody looks."],
	["o_path", Vector3(20, 0.9, 80), "Just off the path. Always just off the path."],
	["o_shack", Vector3(0, 0.9, 20), "Round the back of the only light."],
	["o_west", Vector3(-56, 0.9, 68), "West, until the trees stop being friendly."],
	["o_brook", Vector3(24, 0.9, -28), "The far bank, a long way from the crossing."],
	["o_log", Vector3(52, 0.9, -28), "Something very big fell over here."],
	["o_post", Vector3(-52, 0.9, -76), "Behind the drummers."],
	["o_root", Vector3(-48, 0.9, -112), "Outside the wall, where the roots go in."],
	["o_yard", Vector3(28, 0.9, -148), "The Beasts keep this one for themselves."],
]

const FRIENDS := [
	["dragon", Vector3(-12, 0, 118), -0.5, ["I was in that castle for days. I don't recommend it. The food was me, nearly.", "Watch their shoulders. When the shoulders go up, count one, and roll.",
		"Dragonthorn grows where I sneezed. Sorry. You're welcome.", "They don't hear well from behind. Go slowly and they'll never know.", "If it goes badly, run for a lantern. They give up in the end."]],
]

const RUNS := [
	["o_track", "Out and back", Vector3(4, 0, 120), [Vector2(-1, 112), Vector2(-9, 104), Vector2(0, 94), Vector2(6, 85), Vector2(2, 74), Vector2(-3, 64), Vector2(-1, 54), Vector2(-3, 64), Vector2(2, 74), Vector2(6, 85), Vector2(0, 94), Vector2(-9, 104), Vector2(-1, 112)]],
	["o_round", "Round the shack", Vector3(4, 0, 50), [Vector2(12, 40), Vector2(14, 28), Vector2(8, 18), Vector2(-6, 18), Vector2(-13, 26), Vector2(-12, 40), Vector2(0, 46)]],
]

const HIDE_HOST := Vector3(6, 0, 124)
const HIDES := [[Vector3(-28, 0, 128), 1.5], [Vector3(28, 0, 124), -1.5], [Vector3(-20, 0, 112), 0.4], [Vector3(20, 0, 108), 0.2], [Vector3(-32, 0, 116), 1.0], [Vector3(36, 0, 116), -1.0], [Vector3(16, 0, 132), 3.0], [Vector3(-16, 0, 134), 3.0]]

const FISH_SPOTS := [["brook", Vector3(6, 0, -20.6), Vector3(6, -0.3, -24)], ["deep", Vector3(-24, 0, -20.6), Vector3(-24, -0.3, -24)]]
const FISH := [
	["twigfish", "Twigfish", Color(0.55, 0.42, 0.28), 14, 26, "", false, 1.0],
	["mudskip", "Grumpy mudskipper", Color(0.42, 0.44, 0.3), 18, 22, "", false, 1.0],
	["boot", "A Beast's slipper", Color(0.5, 0.3, 0.3), 2, 8, "", false, 1.4],
	["lampeye", "Lamp-eye", Color(1.0, 0.85, 0.35), 30, 16, "deep", false, 1.2],
	["ghostfish", "Ghostfish", Color(0.86, 0.94, 1.0), 48, 14, "", true, 1.4],
	["guppy", "Golden guppy", Color(1.0, 0.8, 0.3), 60, 4, "", false, 2.0],
]

const FAVOURS := {
	"dragon": [["Three wolfmoss. My scales still itch from that cage.", {"plants": {"wolfmoss": 3}}, 60, "Ohhh. Ohhh, that's the spot."],
		["Something of Old Gnaw's garden. Two dragonthorns. I want to breathe on them.", {"plants": {"dragonthorn": 2}}, 120, "Mine now. Mine, and he knows it."], "candles"],
}
