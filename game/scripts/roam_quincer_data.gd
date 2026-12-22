extends RefCounted
## Free roam in Quincer: this kingdom's tables, with the same names as roam_data.gd's, which
## swaps them in. Positions are the world's: the castle at the origin, the town west of it, the
## siege camp round (-34, -112), Rivett's command camp round (40, -150).
## Story: the siege is over, but some of Rivett's soldiers stayed. Their timetable says "hold
## until relieved" and nobody has relieved them. (Proposal: Gabriel and Hannah can change it all.)

const HOME := Vector3(0, 0, -14.0)
const BOARD := Vector3(9.0, 0, -15.6)
const TABLE := Vector3(-14.6, 0, 3.9)
const DOOR := Vector3(0, 0, -14.0)
const SNOWY_AT := Vector3(-14.6, 0, 1.4)
const BUTTON_PRIZE := "clock"

const LANTERNS := {"gate": Vector3(-6.4, 0, -14.6), "town": Vector3(-26.8, 0, 4.0), "field": Vector3(6.4, 0, -46), "siege": Vector3(-22, 0, -86), "brook": Vector3(17, 0, -124)}
const LANTERN_NAMES := [["gate", "Castle courtyard"], ["town", "Quincer town"], ["field", "Battlefield"], ["siege", "Siege camp road"], ["brook", "Brook bridge"]]
const PLACE_LABELS := [["CASTLE", Vector3(0, 0, 2)], ["TOWN", Vector3(-48, 0, 32)], ["KING'S FIELDS", Vector3(46, 0, 14)], ["BATTLEFIELD", Vector3(-28, 0, -52)], ["SIEGE CAMP", Vector3(-34, 0, -122)], ["COMMAND CAMP", Vector3(62, 0, -132)]]

const PLANT_ORDER := ["sunthistle", "ironfern", "bellcap"]
const POTION_ORDER := ["stoneskin", "quicksyrup", "thundercork"]
const PATCHES := {
	"sunthistle": [  # in the sun along the castle walls and the king's fields
		Vector3(-14.0, 0, -23.4), Vector3(14.0, 0, -23.4), Vector3(23.4, 0, -10.0), Vector3(23.4, 0, 8.0), Vector3(-23.4, 0, 14.0),
		Vector3(23.4, 0, 30.0), Vector3(10.0, 0, 23.6), Vector3(-10.0, 0, 23.6), Vector3(68.5, 0, 0.0), Vector3(68.5, 0, 26.0),
	],
	"ironfern": [  # where metal has lain in the ground: old barricades, carts and camp fences
		Vector3(-22.4, 0, -33.6), Vector3(20.4, 0, -33.6), Vector3(-14.8, 0, -54.0), Vector3(16.8, 0, -62.0), Vector3(-32.8, 0, -72.0),
		Vector3(32.8, 0, -47.0), Vector3(-45.0, 0, -86.0), Vector3(-16.0, 0, -88.5), Vector3(30.0, 0, -136.4), Vector3(52.0, 0, -136.4), Vector3(18.4, 0, -150.0),
	],
	"bellcap": [  # shade: behind the houses, under the trees, beside the brook
		Vector3(-26.4, 0, 12.5), Vector3(-39.0, 0, 13.0), Vector3(-57.0, 0, 12.6), Vector3(-48.0, 0, -9.6), Vector3(-61.0, 0, 1.6),
		Vector3(-69.6, 0, -24.0), Vector3(13.8, 0, -120.0), Vector3(6.0, 0, -138.0), Vector3(14.6, 0, -108.0), Vector3(-70.0, 0, 8.0),
	],
}

const PLACES := {
	"field": {"name": "Old battlefield", "at": Vector3(0, 0, -56), "drop": Vector3(0, 0, -28), "yaw": 0.0,
		"spawn": [Vector3(-9, 0, -66), Vector3(9, 0, -68), Vector3(0, 0, -72), Vector3(-20, 0, -58), Vector3(22, 0, -56)],
		"marks": [Vector3(-16, 0, -48), Vector3(18, 0, -54), Vector3(-3, 0, -70)], "mark_name": "SMASH THE SPRING BOX",
		"beats": [[Vector3(-8, 0, -50), 0.0, [Vector2(-8, -50), Vector2(8, -50)]], [Vector3(10, 0, -62), PI, [Vector2(10, -62), Vector2(10, -48)]],
			[Vector3(-20, 0, -62), PI, []]],
		"prize": Vector3(-6, 0, -70), "exit": Vector3(0, 0, -26)},
	"town": {"name": "Quincer town", "at": Vector3(-46, 0, 1.5), "drop": Vector3(-29.4, 0, 1.5), "yaw": PI * 0.5,
		"spawn": [Vector3(-62, 0, 2), Vector3(-52, 0, 12.5), Vector3(-52, 0, -9.5), Vector3(-66, 0, 12), Vector3(-44, 0, 1.5)],
		"marks": [Vector3(-44, 0, 12.5), Vector3(-44, 0, -9.5), Vector3(-62, 0, 1.5)], "mark_name": "SMASH THE SPRING BOX",
		"beats": [[Vector3(-40, 0, 1.5), PI * 0.5, [Vector2(-40, 1.5), Vector2(-56, 1.5)]], [Vector3(-46, 0, 13.4), PI * 0.5, [Vector2(-46, 13.4), Vector2(-58, 13.4)]],
			[Vector3(-46, 0, -9.5), -PI * 0.5, [Vector2(-56, -9.5), Vector2(-42, -9.5)]]],
		"prize": Vector3(-62, 0, 12.5), "exit": Vector3(-27.4, 0, 2.6)},
	"siege": {"name": "Siege camp", "at": Vector3(-34, 0, -112), "drop": Vector3(-34, 0, -87.4), "yaw": 0.0,
		"spawn": [Vector3(-34, 0, -128), Vector3(-50, 0, -110), Vector3(-20, 0, -114), Vector3(-28, 0, -124), Vector3(-44, 0, -124)],
		"marks": [Vector3(-46, 0, -114.6), Vector3(-23, 0, -120.6), Vector3(-42, 0, -126.6)], "mark_name": "SMASH THE SPRING BOX",
		"beats": [[Vector3(-40, 0, -106), 0.0, [Vector2(-46, -106), Vector2(-32, -106)]], [Vector3(-26, 0, -112), 0.0, [Vector2(-26, -112), Vector2(-18, -106)]],
			[Vector3(-38, 0, -128), PI, [Vector2(-44, -126), Vector2(-24, -128)]], [Vector3(-51, 0, -100), -PI * 0.5, []], [Vector3(-34, 0, -120), PI, [Vector2(-34, -120.8), Vector2(-46, -120.8)]]],
		"prize": Vector3(-34.4, 0, -130.8), "exit": Vector3(-34, 0, -86.4)},
	"tent": {"name": "Command camp", "at": Vector3(40, 0, -148), "drop": Vector3(40, 0, -133.5), "yaw": 0.0,
		"spawn": [Vector3(40, 0, -152), Vector3(50, 0, -156), Vector3(27, 0, -150), Vector3(54, 0, -144), Vector3(34, 0, -146)],
		"marks": [Vector3(33.4, 0, -158.4), Vector3(53, 0, -156.4), Vector3(47, 0, -146)], "mark_name": "STOP THE CLOCKWORK",
		"beats": [[Vector3(40, 0, -149), 0.0, [Vector2(31, -149), Vector2(49, -149)]], [Vector3(36.5, 0, -156), PI, []], [Vector3(43.5, 0, -156), PI, []],
			[Vector3(25, 0, -152), PI * 0.5, [Vector2(25, -153), Vector2(25, -142)]], [Vector3(48, 0, -145.6), PI, [Vector2(54, -145.6), Vector2(43, -145.6)]]],
		"prize": Vector3(40, 0, -159.8), "exit": Vector3(40, 0, -131.5)},
	"gate": {"name": "Castle gate", "at": Vector3(0, 0, -30), "drop": Vector3(0, 0, -24), "yaw": 0.0,
		"spawn": [Vector3(-7, 0, -48), Vector3(7, 0, -48), Vector3(0, 0, -52), Vector3(-14, 0, -44), Vector3(12, 0, -44)],
		"marks": [Vector3(-10, 0, -36), Vector3(10, 0, -36), Vector3(0, 0, -46)], "mark_name": "SMASH THE SPRING BOX",
		"beats": [[Vector3(0, 0, -40), 0.0, [Vector2(-8, -40), Vector2(8, -40)]]], "prize": Vector3(0, 0, -48), "exit": Vector3(0, 0, -23)},
}

const MISSIONS := [
	{"id": "q_late", "type": "exterminate", "place": "field", "name": "Late Departures", "foes": [5, 6], "gold": 45, "xp": 45,
		"text": "The siege ended weeks ago. Nobody told these soldiers. Tell them."},
	{"id": "q_spoon", "type": "infiltrate", "place": "tent", "name": "The King's Spoon", "foes": [4, 0], "gold": 60, "xp": 50, "prize": "THE GOLDEN SPOON",
		"text": "King Aldwyn can't eat his soup. They took his golden spoon. It's in the command tent, on the map table."},
	{"id": "q_wind", "type": "sabotage", "place": "siege", "name": "Wind It Down", "foes": [5, 5], "gold": 65, "xp": 55, "after": 1,
		"text": "They're winding the catapults up again. No springs, no catapults."},
	{"id": "q_market", "type": "exterminate", "place": "town", "name": "Market Day Muddle", "foes": [6, 7], "gold": 75, "xp": 65, "after": 2,
		"text": "Stragglers are 'inspecting' the market, one cheese at a time. Send them home hungry."},
	{"id": "q_parts", "type": "infiltrate", "place": "siege", "name": "Spare Parts", "foes": [5, 0], "gold": 85, "xp": 75, "after": 3, "prize": "THE BIG SPRING",
		"text": "Rocket wants the Iron Ox's mainspring. It's by their barracks. He says please, which means it's dangerous."},
	{"id": "q_pud", "type": "defend", "place": "gate", "name": "The Royal Pudding", "foes": [5, 5, 7], "gold": 90, "xp": 80, "after": 3, "ward": "pudding",
		"text": "King Aldwyn's pudding took nine cooks. It's cooling by the gate, and both camps can smell it."},
	{"id": "q_stop", "type": "sabotage", "place": "tent", "name": "Out of Time", "foes": [6, 6], "gold": 95, "xp": 85, "after": 4,
		"text": "They do everything by Rivett's clocks. Stop all three and they won't know when to attack."},
	{"id": "q_gate", "type": "exterminate", "place": "gate", "name": "The Night Watch", "foes": [5], "gold": 70, "xp": 70, "after": 5, "endless": true,
		"text": "Bruno's old post for one night: hold the castle gate for as long as you can. You're paid for every wave you beat."},
	{"id": "q_strike", "type": "exterminate", "place": "siege", "name": "Strike Camp", "foes": [7, 8, 9], "gold": 110, "xp": 100, "after": 6,
		"text": "Take the siege camp apart. All of it, and everyone in it."},
	{"id": "q_last", "type": "exterminate", "place": "tent", "name": "The Last Appointment", "foes": [8, 9, 6], "gold": 150, "xp": 135, "after": 7, "boss": true,
		"text": "Sergeant Overtime has never once gone home on time. Today he does."},
]

const BUTTONS := [
	["q_king", Vector3(4.0, 1.5, 11.2), "Under the king's nose, on the king's table."],
	["q_hall", Vector3(15.4, 0.9, 16.4), "Where the great hall meets the corner tower."],
	["q_stores", Vector3(-14.6, 0.9, -17.0), "Count the barrels by the gate."],
	["q_mill", Vector3(-64.0, 0.9, -13.6), "The other mill, the one with a view of the castle."],
	["q_lane", Vector3(-56.6, 0.9, 1.6), "At the far end of the street where the market is."],
	["q_hay", Vector3(-20.0, 1.0, -42.6), "It's never in a haystack. It's behind one."],
	["q_ditch", Vector3(-34.0, 0.9, -89.6), "Where Rocket once hid from a whole army."],
	["q_pole", Vector3(26.0, 0.9, -144.4), "Hedwig's old perch. Look at its foot."],
	["q_bridge", Vector3(10.0, 1.1, -128.0), "Halfway over the brook."],
	["q_fields", Vector3(46.0, 0.9, 54.0), "Past the last row of the king's cabbages."],
]

const FRIENDS := [
	["paddington", Vector3(4.6, 0, 1.6), 2.4, ["The king's kitchen has marmalade. A whole barrel. I counted it twice.", "I've put an ear on every road out of here. If they move, I'll hear it.", "Do try the soup. Leave room for the other soup."]],
	["hedwig", Vector3(-3.0, 0, -30.4), 0.6, ["What. I'm working.", "Five patrols. Two asleep. One lost. Don't thank me, just go.", "That pole in Rivett's camp? MY pole. I want it back."]],
	["haneda", Vector3(-9.4, 0, 9.4), 1.2, ["The cook here boils fish. BOILS it. I'm staying until he stops.", "A sharp knife is a kind knife. Remember that.", "Bring me something from the brook and I'll show you what fish can be."]],
	["rudolph", Vector3(12.0, 0, 4.0), -1.6, ["HO HO! They left all their powder behind! It's like my birthday!", "Bellcaps go bang if you squeeze them. Ask me how I know.", "I came for the feast. I stayed for the second feast."]],
	["thor", Vector3(-25.4, 0, -14.0), 0.3, ["The sky here is restless. I like it.", "I offered to light the town with lightning. They said candles were fine.", "Ironfern hums when a storm's coming. Listen."]],
	["melon", Vector3(-35.4, 0, 3.9), 2.6, ["The little ones play here again now. I keep an eye on the road.", "If they come back, they'll have to roll past me first.", "Sunthistle likes warm stone. Try along the castle walls."]],
	["smanbow", Vector3(18.6, 0, -31.0), 0.4, ["I'm tidying up the barricades. By magic. It only goes wrong sometimes.", "Bellcaps ring if you listen with your horn. You might not have one. Sorry.", "The king asked if I could turn his soup into more soup. I could. I did."]],
	["waddle", Vector3(14.0, 0, -125.0), 1.9, ["Fishy? Fishy for Waddle?", "Waddle guard bridge. Waddle very big guard.", "Bad tin men go home. Waddle say so."]],
]

const RUNS := [
	["q_walls", "Round the walls", Vector3(5.6, 0, -25.0), [Vector2(12, -26), Vector2(24.4, -24), Vector2(24.4, 0), Vector2(24.4, 23), Vector2(0, 23.4), Vector2(-24, 23.4), Vector2(-24.4, 0), Vector2(-24.4, -24), Vector2(-10, -26), Vector2(0, -26), Vector2(0, -14)]],
	["q_charge", "The long charge", Vector3(4.6, 0, -36.0), [Vector2(0, -44), Vector2(-3, -56), Vector2(3, -66), Vector2(0, -78), Vector2(-12, -81), Vector2(-26, -82), Vector2(-34, -87), Vector2(-34, -98), Vector2(-34, -86), Vector2(-24, -82), Vector2(-12, -81), Vector2(0, -74), Vector2(0, -58), Vector2(0, -40), Vector2(0, -26)]],
	["q_town", "Cheese run", Vector3(-28.0, 0, -12.4), [Vector2(-40, -9.5), Vector2(-54, -9.5), Vector2(-68, -9.5), Vector2(-68, 1.5), Vector2(-54, 1.5), Vector2(-40, 1.5), Vector2(-25, 1.5), Vector2(-25, 12.5), Vector2(-40, 12.5), Vector2(-54, 12.5), Vector2(-68, 12.5), Vector2(-68, 1.5), Vector2(-46, 1.5), Vector2(-25, 1.5)]],
]

const HIDE_HOST := Vector3(-33.0, 0, 2.2)
const HIDES := [
	[Vector3(-46.0, 0, 24.0), 3.1], [Vector3(-60.0, 0, 24.0), 3.0], [Vector3(-34.0, 0, 24.0), 2.8], [Vector3(-70.0, 0, 18.0), 1.5], [Vector3(-68.0, 0, -4.0), 1.2],
	[Vector3(-68.0, 0, -22.0), 0.6], [Vector3(-48.0, 0, -22.0), 0.0], [Vector3(-34.6, 0, -21.4), 0.2], [Vector3(-26.0, 0, 20.0), 4.4], [Vector3(-26.0, 0, -4.0), 4.0], [Vector3(-60.0, 0, -20.0), 0.4], [Vector3(-54.0, 0, 13.0), 2.0],
]

const FISH_SPOTS := [["brook", Vector3(13.4, 0, -115.0), Vector3(10.6, 0.1, -118.0)]]
const FISH := [
	["minnow", "Button minnow", Color(0.75, 0.82, 0.9), 6, 28, "", false, 1.0],
	["knightfish", "Knightfish", Color(0.62, 0.66, 0.76), 14, 24, "brook", false, 1.2],
	["cheesefish", "Cheddar chub", Color(1.0, 0.76, 0.3), 12, 22, "brook", false, 1.1],
	["sock", "Somebody's sock", Color(0.9, 0.5, 0.7), 1, 8, "", false, 0.8],
	["cogcrab", "Clockwork crab", Color(0.8, 0.62, 0.34), 22, 12, "brook", false, 1.5],
	["eel", "Zipper eel", Color(0.5, 0.52, 0.66), 18, 10, "", false, 1.5],
	["crownfish", "Crown fish", Color(0.6, 0.3, 0.62), 40, 14, "", true, 1.8],
	["guppy", "Golden guppy", Color(1.0, 0.8, 0.3), 60, 4, "", false, 2.0],
]

const FAVOURS := {
	"paddington": [["My radio wants something springy. Three ironferns should do it.", {"plants": {"ironfern": 3}}, 25, "Crystal clear. I can hear a mouse in Mackard."],
		["A cheddar chub. For a sandwich. A scientific sandwich.", {"fish": {"cheesefish": 1}}, 35, "The results are delicious."], "radio"],
	"hedwig": [["Three bellcaps. For bait. Don't ask what for.", {"plants": {"bellcap": 3}}, 25, "Hmph. These are... adequate."],
		["A Quicksyrup. I am NOT getting slower. It's the wind.", {"potions": {"quicksyrup": 1}}, 45, "HA! Try and catch me now!"], "coat"],
	"haneda": [["Four sunthistles. The seeds. For seasoning.", {"plants": {"sunthistle": 4}}, 25, "Taste this. Now you understand."],
		["A knightfish. The armour comes off if you know where to cut.", {"fish": {"knightfish": 1}}, 40, "One cut. See? Now you eat like a king. A better king."], "coffee"],
	"rudolph": [["Four bellcaps! For fireworks! Probably fireworks!", {"plants": {"bellcap": 4}}, 25, "BANG! Ho ho! Did you see that? My eyebrows did!"],
		["A Thundercork! I want to see how YOU make them!", {"potions": {"thundercork": 1}}, 45, "Beautiful! Loud! I'm so proud!"], "cauldron"],
	"thor": [["Five ironferns. I would hear the storm before it hears me.", {"plants": {"ironfern": 5}}, 30, "There. It says: Thursday."],
		["A fish that wears a crown? Only at night? This I must see.", {"fish": {"crownfish": 1}}, 65, "Noble creature. We nodded to each other."], "lamp"],
	"melon": [["Three sunthistles for the little ones. They make crowns out of them.", {"plants": {"sunthistle": 3}}, 25, "Look at them. Kings and queens, all of them."],
		["One Stoneskin, to keep by the door. Just in case.", {"potions": {"stoneskin": 1}}, 45, "Now I'll sleep. A little."], "rug"],
	"smanbow": [["Two sunthistles and two bellcaps. For a spell. A small one.", {"plants": {"sunthistle": 2, "bellcap": 2}}, 30, "There! Now that barricade is a butterfly. Mostly."],
		["Could you catch me a clockwork crab? I want to see if magic can wind it.", {"fish": {"cogcrab": 1}}, 45, "He dances now! I've called him Gerald."], "bench"],
	"waddle": [["Waddle want two small fishy.", {"fish": {"minnow": 2}}, 30, "FISHY! Waddle love you!"],
		["Waddle foot cold. One sock. Any sock.", {"fish": {"sock": 1}}, 40, "Waddle foot warm. Other foot jealous."], "rug2"],
}
