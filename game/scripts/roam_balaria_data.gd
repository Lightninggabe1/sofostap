extends RefCounted
## Free roam in Balaria's Kelp Bay: this kingdom's tables, with the same names as roam_data.gd's,
## which swaps them in. Positions are the world's: the Glimmora Star at the origin, the market quay
## north of her bow, the Kelp Rocks round (-62, -58), the old toll fort and its beach round (58, -84).
## Story: the deal was signed, the tolls are gone and the bay is a free port. Toll-Master Grubb's
## men are still in the fort, sending everybody bills. (Proposal: Gabriel and Hannah can change it all.)

const HOME := Vector3(0, 0, -31.6)
const BOARD := Vector3(7.4, 0, -44.6)
const TABLE := Vector3(-10.6, 0, -41.4)
const DOOR := Vector3(0, 0, -31.6)
const SNOWY_AT := Vector3(-10.6, 0, -43.9)
const BUTTON_PRIZE := "bubble"

const LANTERNS := {"gate": Vector3(-4.6, 0, -32.4), "ship": Vector3(-3.2, 0, 2), "rocks": Vector3(-45.8, 0, -53.8), "beach": Vector3(35, 0, -69.4), "fort": Vector3(67.4, 0, -99.6)}
const LANTERN_NAMES := [["gate", "Market quay"], ["ship", "The Glimmora Star"], ["rocks", "Kelp Rocks"], ["beach", "Fort beach"], ["fort", "Fort gate"]]
const PLACE_LABELS := [["MARKET QUAY", Vector3(0, 0, -24)], ["GLIMMORA STAR", Vector3(0, 0, 24)], ["KELP ROCKS", Vector3(-62, 0, -36)], ["FORT BEACH", Vector3(58, 0, -81)], ["TOLL FORT", Vector3(58, 0, -136)]]

const PLANT_ORDER := ["kelpcurl", "pearlbud", "saltstar"]
const POTION_ORDER := ["tidetonic", "whirlpot", "pearlglow"]
const PATCHES := {
	"kelpcurl": [Vector3(-13.6, 0, -31), Vector3(13.9, 0, -46), Vector3(-46, 0, -60), Vector3(-46.4, 0, -67), Vector3(-78, 0, -61.6), Vector3(-62.6, 0, -39.2), Vector3(-46, 0, -49.6), Vector3(29, 0, -68.4), Vector3(46, 0, -67.4), Vector3(72, 0, -67.2), Vector3(86.4, 0, -72)],
	"pearlbud": [Vector3(-77.6, 0, -69), Vector3(-73, 0, -71.6), Vector3(-59, 0, -71.4), Vector3(-46, 0, -72), Vector3(-52.5, 0, -55.8), Vector3(-68.4, 0, -49.2), Vector3(-77.8, 0, -56), Vector3(14, 0, -31), Vector3(-60.6, 0, -54.4), Vector3(-51.6, 0, -48.6)],
	"saltstar": [Vector3(34, 0, -80.4), Vector3(41, 0, -73), Vector3(52, 0, -89.6), Vector3(68.6, 0, -75.4), Vector3(84, 0, -88), Vector3(86, 0, -79.4), Vector3(30.4, 0, -98), Vector3(75.6, 0, -99.6), Vector3(50, 0, -72), Vector3(62.4, 0, -87.6)],
}

const PLACES := {
	"fort": {"name": "Toll fort", "at": Vector3(58, 0, -113), "drop": Vector3(58, 0, -107.6), "yaw": 0.0,
		"spawn": [Vector3(48, 0, -114), Vector3(66, 0, -117), Vector3(41, 0, -113), Vector3(76, 0, -117), Vector3(53, 0, -121)],
		"marks": [Vector3(44, 0, -120.4), Vector3(77, 0, -110.4), Vector3(67, 0, -122.6)], "mark_name": "SMASH THE TOLL BOX",
		"beats": [[Vector3(52, 0, -111), 0.0, [Vector2(48.00, -111.00), Vector2(64.00, -111.00)]], [Vector3(67, 0, -117), PI, [Vector2(67.00, -117.00), Vector2(78.00, -117.00)]], [Vector3(41, 0, -115), PI * 0.5, [Vector2(41.00, -115.00), Vector2(41.00, -121.00)]], [Vector3(54, 0, -120.5), PI, []], [Vector3(76, 0, -111), -PI * 0.5, [Vector2(76.00, -115.00), Vector2(68.00, -113.60)]]],
		"prize": Vector3(40.6, 0, -123), "exit": Vector3(58, 0, -96.4)},
	"beach": {"name": "Fort beach", "at": Vector3(58, 0, -84), "drop": Vector3(38, 0, -69), "yaw": -0.6,
		"spawn": [Vector3(42, 0, -81), Vector3(73, 0, -77), Vector3(58, 0, -92), Vector3(80, 0, -82), Vector3(39, 0, -96)],
		"marks": [Vector3(49, 0, -86), Vector3(67, 0, -91), Vector3(54, 0, -97.4)], "mark_name": "SINK THE POWDER KEG",
		"beats": [[Vector3(54, 0, -82), PI, [Vector2(52.00, -82.00), Vector2(64.00, -82.00)]], [Vector3(74, 0, -76), PI * 0.5, [Vector2(74.00, -76.00), Vector2(80.00, -76.00)]], [Vector3(40, 0, -88), PI, []]],
		"prize": Vector3(76, 0, -97), "exit": Vector3(38, 0, -67.6)},
	"rocks": {"name": "Kelp Rocks", "at": Vector3(-62, 0, -62), "drop": Vector3(-47, 0, -52.4), "yaw": 0.9,
		"spawn": [Vector3(-66, 0, -53), Vector3(-56, 0, -60), Vector3(-69, 0, -64), Vector3(-48, 0, -54), Vector3(-63, 0, -66.5)],
		"marks": [Vector3(-67.6, 0, -55.4), Vector3(-55.6, 0, -64.2), Vector3(-48.4, 0, -57.6)], "mark_name": "BREAK THE CRAB POTS",
		"beats": [[Vector3(-66, 0, -53), 0.0, [Vector2(-68.00, -54.00), Vector2(-57.00, -54.00)]], [Vector3(-56, 0, -60), 0.0, [Vector2(-58.00, -60.00), Vector2(-50.00, -56.40)]], [Vector3(-69, 0, -64), PI, []], [Vector3(-51, 0, -65), PI, [Vector2(-51.00, -65.00), Vector2(-58.00, -64.00)]], [Vector3(-63, 0, -66.5), 0.0, [Vector2(-68.00, -66.50), Vector2(-61.20, -65.40)]]],
		"prize": Vector3(-57.4, 0, -69.4), "exit": Vector3(-46.6, 0, -51.4)},
	"quay": {"name": "Market quay", "at": Vector3(0, 0, -38), "drop": Vector3(0, 0, -33), "yaw": 0.0,
		"spawn": [Vector3(-6, 0, -44), Vector3(6, 0, -41), Vector3(-11, 0, -34), Vector3(11, 0, -37), Vector3(0, 0, -45)],
		"marks": [Vector3(-6, 0, -40), Vector3(6, 0, -40), Vector3(0, 0, -44)], "mark_name": "SMASH THE TOLL BOX",
		"beats": [[Vector3(0, 0, -42), 0.0, [Vector2(-6.00, -42.00), Vector2(6.00, -42.00)]]],
		"prize": Vector3(0, 0, -44.6), "exit": Vector3(0, 0, -31)},
}

const MISSIONS := [
	{"id": "b_toll", "type": "exterminate", "place": "fort", "name": "No More Tolls", "foes": [5, 6], "gold": 50, "xp": 50,
		"text": "The bay is free now. The toll men in the fort say they never got a letter about it."},
	{"id": "b_hat", "type": "infiltrate", "place": "rocks", "name": "The Admiral's Hat", "foes": [4, 0], "gold": 65, "xp": 55, "prize": "THE ADMIRAL'S HAT",
		"text": "Admiral Kelp left his best hat behind when you rescued him. A smuggler is wearing it. Badly."},
	{"id": "b_kegs", "type": "sabotage", "place": "beach", "name": "Damp Powder", "foes": [5, 5], "gold": 70, "xp": 60, "after": 1,
		"text": "They've brought fresh powder for the toll cannons. Wet powder doesn't go bang."},
	{"id": "b_pool", "type": "exterminate", "place": "rocks", "name": "Rock Pool Party", "foes": [6, 7], "gold": 80, "xp": 70, "after": 2,
		"text": "Smugglers are back on the Kelp Rocks and Lasagna says they're frightening the starfish."},
	{"id": "b_book", "type": "infiltrate", "place": "fort", "name": "The Toll Book", "foes": [5, 0], "gold": 90, "xp": 80, "after": 3, "prize": "THE TOLL BOOK",
		"text": "Grubb wrote down every coin he ever took. Bring back the book and the Queen will give it all back."},
	{"id": "b_pearl", "type": "defend", "place": "quay", "name": "Pearl of the Bay", "foes": [5, 6, 7], "gold": 95, "xp": 85, "after": 3, "ward": "pearl",
		"text": "Queen Maressa has put her best pearl on show at the market. The toll men have sent a lot of people to collect it."},
	{"id": "b_box", "type": "sabotage", "place": "fort", "name": "Flat Broke", "foes": [6, 6], "gold": 100, "xp": 90, "after": 4,
		"text": "No toll boxes, no tolls. There are three. They're nailed down. You're not."},
	{"id": "b_watch", "type": "exterminate", "place": "quay", "name": "Harbour Watch", "foes": [5], "gold": 75, "xp": 75, "after": 5, "endless": true,
		"text": "They want the market. Hold the quay for as long as you can. You're paid for every wave you beat."},
	{"id": "b_beach", "type": "exterminate", "place": "beach", "name": "Beach Day", "foes": [7, 8, 9], "gold": 115, "xp": 105, "after": 6,
		"text": "It's a lovely beach. It would be lovelier without two dozen toll men on it."},
	{"id": "b_last", "type": "exterminate", "place": "fort", "name": "The Final Bill", "foes": [8, 9, 6], "gold": 160, "xp": 145, "after": 7, "boss": true,
		"text": "Toll-Master Grubb has added everything up, and he says you owe him one fort. Settle it."},
]

const BUTTONS := [
	["b_wheel", Vector3(-1.4, 0.9, 9), "Outside the captain's door."],
	["b_bow", Vector3(0, 0.9, -14.8), "As far forward as a ship can go."],
	["b_fish", Vector3(13.8, 0.9, -34), "Behind the fishmonger's. Hold your nose."],
	["b_light", Vector3(-77.4, 0.9, -50.8), "At the foot of the light that never goes out."],
	["b_cage", Vector3(-49, 0.9, -68.8), "An admiral slept here. Badly."],
	["b_chain", Vector3(-42.8, 0.9, -55), "Where the chain used to hang."],
	["b_keep", Vector3(58, 0.9, -128), "Behind the tallest tower."],
	["b_well", Vector3(72, 1.6, -112), "Down the well. Well, nearly."],
	["b_shade", Vector3(31.6, 0.9, -91.4), "The shadiest tree on a sunny beach."],
	["b_corner", Vector3(86, 0.9, -69), "The far corner of the sand."],
]

const FRIENDS := [
	["flopsy", Vector3(45, 0, -78), 0.4, ["Watch how high I go! Did you see? I'll do it again!", "Sand's the best floor. It doesn't hurt when you land on your face.", "Doudou says she can jump further. She can't. Don't tell her I said so."]],
	["doudou", Vector3(56, 0, -75), 2.6, ["I can jump further than Flopsy. Don't tell her I said so.", "If you fall in, just hop out. Everybody falls in.", "Saltstars grow in the dry sand, up where the waves don't reach."]],
	["sophie", Vector3(-65.6, 0, -61.6), 1.0, ["Kelp's good for bruises. I read that. I think I read that.", "Hold still! Oh. You're fine. That's good. That's good practice too.", "The sailors from the cages are all better now. I checked twice."]],
	["boubou", Vector3(4.8, 0, -35.4), -1.0, ["Look, the domes have a rainbow in them. Same as my tummy!", "Sophie's over on the rocks. She's bandaging a crab.", "I bought a shell. If you listen, you can hear a shell."]],
	["lasagna", Vector3(-44.6, 0, -56), 1.6, ["Best sliding in the whole kingdom, wet planks. WHEEEE!", "The water's lovely. Come in! You'll have to, sooner or later.", "I raced a whale-ship. I nearly came second."]],
	["pretzy", Vector3(-4.6, 0, -34.6), 0.7, ["Oh, you came! Welcome, welcome. Sit anywhere. Well, not on the fish.", "The Queen likes visitors. She says air is overrated, but visitors are nice.", "Have you eaten? The toll men took everyone's lunch money. We share now."]],
	["fizz", Vector3(8.4, 0, -30.8), -0.4, ["I'm a tree. On a pier. Nobody's asked a single question.", "My baubles have gone dark twice today. Somebody's still in that fort.", "Ribbit. I mean... rustle."]],
]

const RUNS := [
	["b_deck", "Bow to stern", Vector3(3.2, 0, -31.6), [Vector2(0.00, -27.00), Vector2(1.50, -20.00), Vector2(1.50, -13.00), Vector2(1.60, -6.00), Vector2(-1.60, 0.00), Vector2(-1.60, 4.60), Vector2(1.60, 5.20), Vector2(1.60, 1.00), Vector2(1.60, -6.00), Vector2(-1.50, -13.00), Vector2(-1.50, -22.00), Vector2(0.00, -33.00)]],
	["b_kelp", "Kelp dash", Vector3(-12.6, 0, -32.6), [Vector2(-13.40, -36.00), Vector2(-20.00, -38.60), Vector2(-30.00, -43.75), Vector2(-40.00, -48.90), Vector2(-47.60, -55.60), Vector2(-48.20, -65.60), Vector2(-56.00, -64.80), Vector2(-60.00, -63.20), Vector2(-67.30, -64.40), Vector2(-67.30, -54.60), Vector2(-59.00, -53.40), Vector2(-51.00, -53.60), Vector2(-40.00, -48.90), Vector2(-28.00, -42.70), Vector2(-16.00, -36.50)]],
	["b_sand", "Beach belt", Vector3(40, 0, -67), [Vector2(50.00, -69.00), Vector2(64.00, -70.00), Vector2(78.00, -70.00), Vector2(85.00, -76.00), Vector2(84.00, -85.00), Vector2(76.00, -93.00), Vector2(60.00, -98.00), Vector2(46.00, -95.00), Vector2(38.00, -93.00), Vector2(39.00, -84.00), Vector2(40.00, -75.00), Vector2(48.00, -71.40), Vector2(60.00, -71.00), Vector2(50.00, -68.00)]],
]

const HIDE_HOST := Vector3(-1.6, 0, -37.4)
const HIDES := [[Vector3(-78.2, 0, -67), 1.5], [Vector3(-77.6, 0, -53), 2.0], [Vector3(-47, 0, -71.8), 0.4], [Vector3(-52.4, 0, -49.4), 3.0], [Vector3(-71.2, 0, -71.4), 0.2], [Vector3(30, 0, -74.4), 1.6], [Vector3(84, 0, -96), -1.6], [Vector3(43.4, 0, -94.4), 0.5], [Vector3(30, 0, -127.6), 0.8], [Vector3(85.6, 0, -127.6), -0.8], [Vector3(85, 0, -109), -1.6], [Vector3(3.8, 0, 12.6), 3.1]]

const FISH_SPOTS := [["bay", Vector3(13.6, 0, -43.0), Vector3(17.6, -0.5, -45.0)], ["reef", Vector3(-67.4, 0, -72.0), Vector3(-67.4, -0.5, -76.0)]]
const FISH := [
	["sardine", "Silver sardine", Color(0.75, 0.84, 0.95), 7, 28, "", false, 1.0],
	["kelpfish", "Kelpfish", Color(0.36, 0.66, 0.42), 12, 24, "reef", false, 1.1],
	["starfish", "Starfish", Color(1.0, 0.56, 0.36), 14, 20, "reef", false, 0.9],
	["sock", "Somebody's sock", Color(0.9, 0.5, 0.7), 1, 7, "", false, 0.8],
	["coinfish", "Toll coinfish", Color(0.95, 0.78, 0.35), 20, 16, "bay", false, 1.3],
	["whaleling", "Tiny whale", Color(0.36, 0.56, 0.8), 28, 10, "bay", false, 1.7],
	["moonjelly", "Moon jelly", Color(0.72, 0.7, 1.0), 34, 16, "", true, 1.4],
	["guppy", "Golden guppy", Color(1.0, 0.8, 0.3), 60, 4, "", false, 2.0],
]

const FAVOURS := {
	"flopsy": [["Four saltstars! I stand on them to practise. They're very pointy. That's the practice.", {"plants": {"saltstar": 4}}, 30, "Ow! Ow! Perfect! Ow!"],
		["A Pearlglow! I want to do a double somersault with SPARKLES.", {"potions": {"pearlglow": 1}}, 50, "Did you see?! There were sparkles! I saw them upside down!"], "rug"],
	"doudou": [["Three kelp curls. For a skipping rope. It has to be springy.", {"plants": {"kelpcurl": 3}}, 30, "Boing! Oh, that's a good one."],
		["A tiny whale. Only to say hello! Then it goes back.", {"fish": {"whaleling": 1}}, 55, "It said hello back! It got my ears wet!"], "bench"],
	"sophie": [["Three pearl buds, please. For ointment. I'm nearly sure it's ointment.", {"plants": {"pearlbud": 3}}, 30, "It IS ointment! Oh, I'm so relieved."],
		["Could you make a Tide Tonic? I'd like to see how a proper one looks.", {"potions": {"tidetonic": 1}}, 50, "So THAT'S the colour. Mine was brown."], "radio"],
	"boubou": [["Two of everything that grows here! I'm making a rainbow in a jar.", {"plants": {"kelpcurl": 2, "pearlbud": 2, "saltstar": 2}}, 40, "It's more of a brown. But it's a HAPPY brown!"],
		["A moon jelly. They only come up at night, and I'm not allowed up at night.", {"fish": {"moonjelly": 1}}, 65, "It glows! It's like a night light that's looking at you!"], "lamp"],
	"lasagna": [["Two sardines. One for me, one for me later.", {"fish": {"sardine": 2}}, 30, "It's later already! Gulp!"],
		["A starfish! I want to teach it to slide.", {"fish": {"starfish": 1}}, 45, "It's a natural! It's very slow. But it's a natural!"], "rug2"],
	"pretzy": [["Four kelp curls for the soup? There's always one more mouth than you think.", {"plants": {"kelpcurl": 4}}, 30, "Lovely. You'll stay for a bowl. That wasn't a question, dear."],
		["A kelpfish would make tonight special. It's somebody's birthday. It always is.", {"fish": {"kelpfish": 1}}, 45, "Happy birthday to whoever it is!"], "cauldron"],
	"fizz": [["Two saltstars. For the top. Trees have a star on top, don't they?", {"plants": {"saltstar": 2}}, 25, "Now nobody will EVER guess."],
		["A toll coinfish. As a bauble. A real tree would have a gold one.", {"fish": {"coinfish": 1}}, 50, "It wriggles. All the best baubles wriggle."], "coat"],
}
