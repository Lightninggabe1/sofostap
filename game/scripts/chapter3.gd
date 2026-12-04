extends "res://scripts/chapter_base.gd"
## Chapter 3: the Balaria deal. One big bay, everything in sight of everything else.
## Balaria, the underwater kingdom east of Moonlit, has the best fleet in the world and hasn't
## picked a side. SOFOSTAP sails the envoy ship Glimmora Star into Kelp Bay to win it over.
## Tide-Queen Maressa's terms: Tonkinese smugglers have a toll fort on the bay's east beach,
## they charge every Balarian boat that passes, and they've locked up her Admiral Barnaby Kelp
## and his sailors on the Kelp Rocks.
## Three teams, and each one needs the others:
##   SCOUTS (Bruno, Hedwig, Waddle)             sneak round the Kelp Rocks: Hedwig scouts from the
##                                              lighthouse, take Sgt. Nibs's keys, Bruno frees three
##                                              sailors and the admiral, Waddle drops the harbour
##                                              chain, then everyone slips back to the rowboat
##   MUSCLE (William, Snorlax, Sheepy, Vanilia) land on the fort beach under cannon fire, smash the
##                                              three toll cannons, wait for the crew to blow the
##                                              gate, storm the courtyard, beat Toll-Master Grubb
##                                              and pull down the toll flag
##   CREW (Ellen, Paddington, Rocket)           keep the ship: fight off the smugglers' rowboat
##                                              raids, Rocket fixes the bow cannon, Paddington
##                                              puts a shell through the fort gate
## Then Commodore Crabbe boards the Glimmora Star to stop the deal. Beat him on deck with the
## freed Balarian sailors beside you, and Balaria's fleet comes up out of the sea.

const TEAMS := [
	{"id": "scouts", "name": "SCOUTS", "floor": "rocks", "toys": ["bruno", "hedwig", "waddle"], "col": Color(0.56, 0.83, 1.0)},
	{"id": "muscle", "name": "MUSCLE", "floor": "fort", "toys": ["william", "snorlax", "sheepy", "vanilia"], "col": Color(1.0, 0.56, 0.64)},
	{"id": "crew", "name": "CREW", "floor": "ship", "toys": ["ellen", "paddington", "rocket"], "col": Color(1.0, 0.85, 0.4)},
]
## One bay: the ship anchored in the middle, the Kelp Rocks to the north-west, the fort to the north-east.
const ORIGIN := {"ship": Vector3(0, 0, 0), "rocks": Vector3(-62, 0, -58), "fort": Vector3(58, 0, -84)}
const FLOOR_NAMES := {"ship": "THE GLIMMORA STAR", "rocks": "THE KELP ROCKS", "fort": "THE TOLL FORT"}
const SEA := Color(0.1, 0.45, 0.6)
const BALARIA := Color(0.25, 0.6, 0.78)
const TONK := Color(0.3, 0.75, 0.45)
const RAIDS := [
	{"boats": 2, "per": 3, "line": ["BOSUN BARNACLE", "Rowboats away! Get aboard that fancy ship and sink the deal!"]},
	{"boats": 3, "per": 3, "shields": 3, "line": ["ROCKET", "More boats! Both sides this time!"]},
	{"boats": 3, "per": 3, "bosun": true, "line": ["BOSUN BARNACLE", "Right! I'll do it meself! Out of my way, you soggy plushies!"]},
]

var sun: DirectionalLight3D
var water_mats: Array = []
var fort_wave := 0
var fort_pause := 2.5
var shot_t := 5.0
var assault_wave := 0
var boss = null
var grubb = null
var grubb_down := false
var nibs = null
var keys_dropped := false
var cage_doors := {}  # spot id -> door node
var caged := {}  # spot id -> the prisoner
var freed := 0
var chain: Node3D
var flag: Node3D
var gate: Node3D
var gate_open := false
var courtyard_on := false
var cannons := {}  # id -> Node3D
var bow_cannon: Node3D
var fleet: Array = []  # Balarian ships waiting under the sea
var gunboat: Node3D
var maressa: Node3D
var runners: Array = []  # rocks guards who run off to the fort when the fighting starts there
var raid := 0
var raid_break := 4.0
var boats: Array = []
var sailors: Array = []


func _init() -> void:
	origin = ORIGIN
	floor_names = FLOOR_NAMES
	cur_floor = "ship"


# ---------- setup ----------

func build() -> void:
	_build_env()
	_make_areas()
	_water("ship", Vector2(520, 520), Vector3(0, -0.6, -40))
	_build_bay()
	_build_ship()
	_build_rocks()
	_build_fort()
	for f in floors:
		Perf.merge_static(floors[f])
	_make_fade()
	var order := ["ellen", "paddington", "rocket", "bruno", "hedwig", "waddle", "william", "snorlax", "sheepy", "vanilia"]
	for i in order.size():
		var p := Vector3((i % 4) * 1.4 - 2.1, 0.1, 2.0 + (i / 4) * 1.5)
		var t = main._add_toy(order[i], p)
		t.reparent(floors["ship"])
		everyone.append(t)
	main.toys = everyone.slice(0, 4)
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": d["floor"], "idx": 0})
	_show_floor("ship")


func start() -> void:
	main.hud.mission = self
	main.camera_rig.cam.far = 420.0  # the whole bay
	main.hud.show_banner("CHAPTER 3", "Balaria · the deal", 3.5)
	_objective("Go to the bow and call Tide-Queen Maressa")
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Balaria has the best fleet in the world and still hasn't picked a side. Today it picks ours.", 4.5)
	radio("PADDINGTON", "I've got their frequency. The queen will answer if we call from the bow.", 4.0)
	radio("ELLEN", "Everyone be polite. Waddle, that means you.", 3.0)
	radio("WADDLE", "Waddle always polite. Waddle polite AND hungry.", 3.0)
	radio("HEDWIG", "That fort on the beach has its cannons pointed at us. And those rocks are crawling with guards.", 4.5)


# ---------- every frame ----------

func _process(delta: float) -> void:
	_radio_tick(delta)
	for m in water_mats:
		(m as StandardMaterial3D).uv1_offset += Vector3(delta * 0.01, delta * 0.017, 0)
	var p = main.player
	if p == null:
		return
	match stage:
		"infiltrate":
			brawl = cur_floor == "ship" or cur_floor == "fort"
			_warnings_tick(delta)
			_loud_tick()
			_escape_tick()
			if cur_floor == "fort":
				_fort_tick(delta)
				_cannon_tick(delta)
				_courtyard_tick()
			if cur_floor == "ship":
				_raid_tick(delta)
		"assault":
			brawl = true
			_assault_tick()
	_prompt_tick(delta)


func watch_targets(_f: String) -> Array:
	if main.player == null or in_lobby(main.player):
		return []
	return [main.player]


## The scouts start in a rowboat tucked behind the rocks: nobody looks there.
func in_lobby(t) -> bool:
	var l: Vector3 = t.global_position - ORIGIN["rocks"]
	return absf(l.x) < 3.5 and l.z > 15.0 and l.z < 21.0


func intensity() -> float:
	if stage == "assault" or (stage == "infiltrate" and (cur_floor == "fort" or cur_floor == "ship")):
		return 1.0 if not _area_enemies(cur_floor).is_empty() else 0.4
	if loud.get(cur_floor, false):
		return 1.0
	if stage == "infiltrate":
		var worry := 0.0
		for e in _area_enemies(cur_floor):
			worry = maxf(worry, e.suspicion)
		return 0.15 + worry * 0.5
	return 0.12


## Everything in the bay is always there: you can watch the other teams from wherever you are.
func _show_floor(f: String) -> void:
	cur_floor = f
	for k in floors:
		floors[k].visible = true
		floors[k].process_mode = Node.PROCESS_MODE_INHERIT
	SFX.ambience("amb_shore")


func team_status(i: int) -> String:
	if stage == "assault":
		return "Defend the ship!"
	if stage == "done":
		return "Done ✓"
	match teams[i]["def"]["id"]:
		"scouts":
			if not jobs.get("lighthouse"):
				return "Hedwig: scout from the old lighthouse"
			if not keys_dropped:
				return "Take down Sgt. Nibs and grab his keys"
			if not jobs.get("keys"):
				return "Pick up Sgt. Nibs's keys"
			if freed < 3:
				return "Bruno: free the Balarian sailors (%d/3)" % freed
			if not jobs.get("cage"):
				return "Bruno: free Admiral Kelp"
			if not jobs.get("chain"):
				return "Waddle: swim out and drop the harbour chain"
			if not jobs.get("rocks_out"):
				return "Back to the rowboat!"
			return "Scouting done ✓"
		"muscle":
			var n := _cannons_down()
			if n < 3:
				return "Smash the toll cannons (%d/3)" % n
			if not gate_open:
				return "Hold the beach · the CREW will blast the gate"
			if not grubb_down:
				return "Storm the courtyard · beat Toll-Master Grubb"
			if not jobs.get("flag"):
				return "Pull down the toll flag"
			return "Fort taken ✓"
		"crew":
			if not jobs.get("raids"):
				return "Fight off the rowboat raids (%d/3)" % maxi(raid - (0 if _area_enemies("ship").is_empty() else 1), 0)
			if not jobs.get("repair"):
				return "Rocket: fix the bow cannon"
			if not jobs.get("fire"):
				return "Paddington: fire on the fort gate"
			return "Ship safe ✓"
	return ""


func _locked_reason(id: String) -> String:
	match id:
		"cage":
			if not jobs.get("lighthouse"):
				return "Locked: Hedwig needs to find which cage he's in"
			return "Locked: Sgt. Nibs has the keys"
		"cage_1", "cage_2", "cage_3":
			return "Locked: Sgt. Nibs has the keys"
		"flag":
			if _cannons_down() < 3:
				return "Locked: smash all three cannons first"
			if not gate_open:
				return "Locked: the crew needs to blast the gate from the ship"
			return "Locked: beat Toll-Master Grubb first"
		"repair":
			return "Locked: fight off the rowboats first"
		"fire":
			return "Locked: Rocket has to fix the cannon first"
	return "Not yet"


func _cannons_down() -> int:
	return int(jobs.get("cannon_a", false)) + int(jobs.get("cannon_b", false)) + int(jobs.get("cannon_c", false))


# ---------- story beats ----------

func _call_maressa() -> void:
	# the queen comes up in a bubble of sea water off the bow
	var tw := create_tween()
	tw.tween_property(maressa, "position:y", maressa.position.y + 5.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	FX.puff(maressa.global_position + Vector3(0, 3, 0), Color(0.6, 0.9, 1.0), 20, 0.1)
	radio("MARESSA", "Moonlit. You've come to ask for my fleet. Everybody comes to ask for my fleet.", 4.5, true)
	radio("ELLEN", "We've come to ask you to stand with us, Your Majesty. The fleet would be a lovely bonus.", 4.5)
	radio("MARESSA", "Charming. See that fort on the beach? Tonkinese smugglers. They charge my boats to sail through my own bay.", 5.5)
	radio("MARESSA", "And on those rocks they've locked up my Admiral, Barnaby Kelp, and his crew. He's insufferable, but he's ours.", 5.0)
	radio("MARESSA", "Free my sailors. Shut the toll. Then we'll talk. I might even smile.", 4.0)
	radio("ELLEN", "Scouts to the rocks, muscle to the beach. Paddington, Rocket and I keep the ship.", 4.5)
	await get_tree().create_timer(27.5).timeout
	await _fade(true)
	for tm in teams:
		var f: String = tm["floor"]
		var k := 0
		for t in tm["toys"]:
			t.reparent(floors[f])
			var st := Vector3((k - 1.5) * 1.3, 0.1, 15.0)
			if f == "rocks":
				st = Vector3((k - 1) * 1.2, 0.1, 17.0)
			elif f == "ship":
				st = Vector3((k - 1) * 1.6, 0.1, -4.0)
			t.global_position = ORIGIN[f] + st
			t.velocity = Vector3.ZERO
			t.face_yaw = 0.0
			t.ai_post = t.global_position if f == "ship" else null
			k += 1
	stage = "infiltrate"
	main.camera_rig.yaw = 0.0
	switch_team(0)
	await _fade(false)
	radio("BRUNO", "Quietly now. Stay low, stay out of their sight, and leave the noise to the others.", 4.0, true)
	radio("NIBS", "Moved to a rock. In the sea. After Minnashore. It wasn't even my fault.", 4.0)
	radio("HEDWIG", "Is that... the same guard from the Minnashore bank? He's got a big ring of keys on his belt.", 4.5)
	main.hud.show_hint("Sneak past the vision cones · TAKEDOWN from behind · tabs switch teams")


func _do_lighthouse() -> void:
	jobs["lighthouse"] = true
	marked = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_marked(true)
	radio("HEDWIG", "I can see the whole bay from up here. Every guard's marked. The admiral's in the end cage by the drying nets.", 5.0)
	radio("HEDWIG", "Three of his sailors are in the other cages. And the muscle team's beach is getting very busy.", 4.5)
	_refresh_objective()


func _drop_keys(_e) -> void:
	if keys_dropped or not is_instance_valid(nibs):
		return
	keys_dropped = true
	var at: Vector3 = nibs.global_position
	at.y = ORIGIN["rocks"].y
	_move_spot("keys", at)
	radio("NIBS", "Not again... not the keys...", 2.5)
	radio("BRUNO", "Keys on the ground. Grab them.", 3.0)
	_refresh_objective()


func _do_keys() -> void:
	jobs["keys"] = true
	SFX.play("ui_select")
	radio("BRUNO", "Got the keys. Sailors first, then the admiral. He'll be loudest.", 3.5)
	_refresh_objective()


func _free_sailor(id: String) -> void:
	freed += 1
	_open_cage(id)
	var who: Node3D = caged.get(id)
	if who:
		# out of the cage, a hop into the sea, and a swim back to the ship
		var tw := create_tween()
		var edge: Vector3 = who.global_position + Vector3(0, 0, 4.0)
		tw.tween_interval(0.8)
		tw.tween_property(who, "global_position", edge, 1.0)
		tw.tween_property(who, "global_position", Vector3(-6, -0.9, -6), 7.0)
		tw.tween_callback(who.hide)
	var lines := [["SAILOR", "Thank the tides! We'll swim for your ship and help however we can."], ["SAILOR", "Free! Oh, I could kiss you. I won't. I'm wet."], ["SAILOR", "Last one out! The admiral's still in there, mind. Brace yourselves."]]
	var ln: Array = lines[clampi(freed - 1, 0, 2)]
	radio(ln[0], ln[1], 3.5)
	_refresh_objective()


func _do_cage() -> void:
	jobs["cage"] = true
	_open_cage("cage")
	FX.burst(main.player.global_position + Vector3(0, 1, 0), "magic")
	radio("BRUNO", "Got it open. Up you get, Admiral.", 3.0, true)
	radio("ADMIRAL KELP", "About TIME! I've been in there two whole days. The food was dreadful. Who are you lot?", 4.5)
	radio("BRUNO", "Moonlit. The queen sent us. Keep your voice down.", 3.5)
	radio("ADMIRAL KELP", "I NEVER keep my voice down.", 3.0)
	_refresh_objective()


func _open_cage(id: String) -> void:
	var door: Node3D = cage_doors.get(id)
	if door:
		var tw := create_tween()
		tw.tween_property(door, "rotation:y", -1.6, 0.8)
	SFX.play("ui_order")


func _do_chain() -> void:
	jobs["chain"] = true
	if chain:
		var tw := create_tween()
		tw.tween_property(chain, "position:y", chain.position.y - 2.5, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	FX.puff(main.player.global_position + Vector3(0, 0.4, 0), Color(0.7, 0.9, 1.0), 18, 0.1)
	SFX.at("el_dust", main.player.global_position)
	radio("WADDLE", "Waddle swim! Chain go splash! Boats go through now!", 3.5)
	radio("BRUNO", "Everyone back to the rowboat. Quietly.", 3.0)
	_refresh_objective()


func _escape_tick() -> void:
	if cur_floor != "rocks" or jobs.get("rocks_out"):
		return
	if jobs.get("chain") and jobs.get("cage") and freed >= 3 and in_lobby(main.player):
		jobs["rocks_out"] = true
		radio("BRUNO", "All aboard. Admiral, sailors, everyone. Scouts are done.", 3.5, true)
		_refresh_objective()
		_check_assault()


func _do_cannon(id: String) -> void:
	jobs[id] = true
	var c: Node3D = cannons.get(id)
	if c:
		FX.burst(c.global_position + Vector3(0, 1, 0), "dust", true)
		var tw := create_tween()
		tw.tween_property(c, "rotation:z", 1.2, 0.5)
		tw.parallel().tween_property(c, "position:y", c.position.y - 0.6, 0.5)
	SFX.at("el_dust", main.player.global_position)
	var n := _cannons_down()
	if n == 1:
		radio("SHEEPY", "One cannon down! Two to go.", 3.0)
		# the noise draws two guards off the rocks, which makes things easier for the scouts
		var gone := 0
		for e in runners:
			if is_instance_valid(e) and e.is_alive() and e.unaware:
				e.queue_free()
				gone += 1
		if gone > 0:
			radio("HEDWIG", "Scouts here. Two guards just rowed off the rocks towards your beach. Keep it up, muscle!", 4.5)
	elif n == 2:
		radio("VANILIA", "That's two! The last one's by the gate.", 3.0)
	else:
		radio("WILLIAM", "All three cannons are scrap. Now we need that gate open.", 3.5)
		radio("ELLEN", "Leave the gate to us. The ship's got a bow cannon. Hold the beach, muscle.", 4.0)
	_refresh_objective()


func _do_repair() -> void:
	jobs["repair"] = true
	FX.burst(bow_cannon.global_position + Vector3(0, 1, 0), "magic")
	radio("ROCKET", "Bolts tight, barrel clear, powder dry. She'll fire. Probably. Mostly probably.", 4.0)
	radio("PADDINGTON", "I'll aim. I'm very good at aiming marmalade.", 3.0)
	_refresh_objective()


## The set piece: a shell from the Glimmora Star's bow arcs across the bay into the fort gate.
func _do_fire() -> void:
	jobs["fire"] = true
	var from: Vector3 = bow_cannon.global_position + Vector3(0, 1.4, 0)
	var to: Vector3 = gate.global_position + Vector3(0, 2.5, 0)
	FX.burst(from, "fire", true)
	SFX.at("el_fire", from)
	FX.big_moment(Color(1.0, 0.7, 0.3))
	var shell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	shell.mesh = sm
	shell.material_override = _glow(Color(1.0, 0.6, 0.2), 4.0)
	floors["ship"].add_child(shell)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		shell.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 28.0, 0), 0.0, 1.0, 2.6)
	await tw.finished
	shell.queue_free()
	_blow_gate()
	_refresh_objective()
	await get_tree().create_timer(2.0).timeout
	if stage == "infiltrate" and team_i == 2:
		switch_team(1)  # go and see it from the beach


func _blow_gate() -> void:
	gate_open = true
	FX.burst(gate.global_position + Vector3(0, 2, 0), "fire", true)
	FX.burst(gate.global_position + Vector3(0, 1, 0), "dust", true)
	SFX.at("el_fire", gate.global_position)
	for c in gate.find_children("*", "StaticBody3D", true, false):
		c.queue_free()
	var tw := create_tween()
	tw.tween_property(gate, "rotation:x", -PI * 0.5, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	main.hud.show_banner("THE GATE IS DOWN", "Muscle: storm the courtyard", 3.0)
	radio("PADDINGTON", "Direct hit! Goodness. I'd like a sandwich now.", 3.5, true)
	radio("WILLIAM", "The gate's in pieces! Muscle, IN WE GO!", 3.0)
	_refresh_objective()


## When the muscle team gets through the gate, the toll-master and the rest of the garrison come at them.
func _courtyard_tick() -> void:
	if courtyard_on or not gate_open:
		return
	var l: Vector3 = main.player.global_position - ORIGIN["fort"]
	if l.z > -19.0:
		return
	courtyard_on = true
	main.hud.show_banner("THE COURTYARD", "Toll-Master Grubb and his collectors", 2.5)
	radio("GRUBB", "Oi! That gate cost me a FORTUNE! Somebody's paying for that! In TOLLS!", 4.0, true)
	radio("SNORLAX", "Everyone pick one. I've got the loud one.", 3.0)
	for i in 10:
		_defender(1 if i % 5 == 0 else 0, i, Vector3((i % 5) * 4.0 - 8.0, 0.1, -32.0 - (i / 5) * 4.0))
	grubb = _named(_defender(3, 10, Vector3(-12, 0.1, -38)), "TOLL-MASTER GRUBB", TONK)
	grubb.died.connect(func(_e):
		grubb_down = true
		radio("GRUBB", "My tolls... my lovely tolls...", 3.0)
		radio("VANILIA", "Grubb's down! The flag's on the keep. Pull it!", 3.5)
		_refresh_objective())


func _do_flag() -> void:
	jobs["flag"] = true
	if flag:
		var tw := create_tween()
		tw.tween_property(flag, "position:y", flag.position.y - 8.0, 1.5)
	FX.big_moment(BALARIA)
	radio("SNORLAX", "Flag's down. No more toll.", 3.0)
	radio("MARESSA", "I saw that from down here. Acceptable.", 3.0)
	_refresh_objective()
	_check_assault()


func _check_assault() -> void:
	if stage != "infiltrate":
		return
	for j in ["rocks_out", "raids", "fire", "cannon_a", "cannon_b", "cannon_c", "flag"]:
		if not jobs.get(j, false):
			return
	_start_assault()


func _start_assault() -> void:
	stage = "assault"
	await get_tree().create_timer(2.0).timeout
	radio("PADDINGTON", "Ship here! The Tonkinese gunboat is coming alongside. They're trying to stop the deal!", 4.5, true)
	radio("ELLEN", "Everyone back to the Glimmora Star. NOW.", 3.0)
	main.hud.show_banner("BOARDERS!", "Every team back to the ship", 3.0)
	FX.big_moment(Color(1.0, 0.4, 0.3))
	await _fade(true)
	for f in ["rocks", "fort", "ship"]:
		for e in _area_enemies(f):
			e.queue_free()
	var k := 0
	for t in everyone:
		t.reparent(floors["ship"])
		if t.is_down():
			t.revive(0.8)
		t.global_position = Vector3((k % 5) * 1.4 - 2.8, 0.1, 1.0 + (k / 5) * 1.5)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = t.global_position
		k += 1
	# the freed sailors climb aboard to help, two for each cage, and the admiral
	for i in freed * 2:
		_sailor_ally(Vector3((i % 3) * 2.0 - 2.0, 0.1, -6.0 - (i / 3) * 1.6))
	team_i = -1
	_show_floor("ship")
	main.toys = everyone
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(0)
	main.camera_rig.yaw = 0.0
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_objective("Defend the ship!")
	# the gunboat pulls in close
	var tw := create_tween()
	tw.tween_property(gunboat, "position:x", -10.5, 2.0)
	await _fade(false)
	radio("ADMIRAL KELP", "SAILORS OF BALARIA! Repel boarders! And somebody find me a hat!", 4.0)
	assault_wave = 1
	for i in 12:
		_boarder(0, i)


func _assault_tick() -> void:
	if assault_wave == 0 or not _area_enemies("ship").is_empty():
		return
	if assault_wave == 1:
		assault_wave = 2
		main.hud.show_banner("SECOND WAVE", "First Mate Shelly's cutlass crew", 2.5)
		radio("SHELLY", "First Mate Shelly! Nobody signs ANYTHING on this sea without the Commodore's say-so!", 4.5, true)
		for i in 10:
			_boarder(1 if i % 5 == 0 else 0, i)
		_named(_boarder(2, 10), "FIRST MATE SHELLY", TONK)
	elif assault_wave == 2:
		assault_wave = 3
		radio("CRABBE", "Commodore Crabbe, Tonkinese Navy! That deal is NOT getting signed while I'm afloat!", 4.5, true)
		radio("ELLEN", "Top hat and sunglasses. Everyone pick a fight and leave Crabbe to whoever's closest!", 4.0)
		main.hud.show_banner("COMMODORE CRABBE", "Throw him in the sea", 2.5)
		for i in 9:
			_boarder(1 if i % 3 == 0 else 0, i)
		boss = _named(_boarder(3, 9), "COMMODORE CRABBE", Color(0.6, 1.0, 0.7))
	elif assault_wave == 3:
		assault_wave = 4
		_finish()


func _finish() -> void:
	stage = "done"
	brawl = false
	_objective("Chapter 3 complete")
	SFX.play("victory")
	FX.unlock("chapter3")
	main.hud.show_banner("BALARIA JOINS MOONLIT", "The deal is done · Chapter 3", 6.0)
	FX.big_moment(BALARIA)
	# the gunboat runs for it, and the fleet comes up out of the sea all round the ship
	var gt := create_tween()
	gt.tween_property(gunboat, "position", gunboat.position + Vector3(-80, 0, 60), 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var i := 0
	for s in fleet:
		var tw := create_tween()
		tw.tween_interval(i * 0.35)
		tw.tween_property(s, "position:y", -0.4, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		i += 1
	radio("MARESSA", "Well. You freed my admiral, shut the toll and threw a commodore in the sea before lunch.", 5.0, true)
	radio("MARESSA", "Balaria stands with Moonlit. The fleet is yours when you need it. That was me smiling, by the way.", 5.5)
	radio("ADMIRAL KELP", "HURRAH! Admiral Barnaby Kelp reporting for duty! Where's the enemy? Is there lunch?", 4.5)
	radio("DRAGON", "Best day's work in a long time. Everyone home. New entry in the Moonlit Archives.", 4.5)


# ---------- the crew's fight: rowboat raids on the ship ----------

func _raid_tick(delta: float) -> void:
	if jobs.get("raids") or not _area_enemies("ship").is_empty() or not boats.is_empty():
		return
	if raid >= RAIDS.size():
		jobs["raids"] = true
		radio("ELLEN", "That's the last of the rowboats. Rocket, can you get the bow cannon working?", 4.0, true)
		radio("ROCKET", "Can I? CAN I? Give me ten seconds and a spanner.", 3.0)
		_refresh_objective()
		return
	raid_break -= delta
	if raid_break > 0.0:
		return
	raid_break = 5.0
	var r: Dictionary = RAIDS[raid]
	raid += 1
	main.hud.show_banner("RAID %d/3" % raid, "Rowboats coming alongside", 2.5)
	radio(r["line"][0], r["line"][1], 4.0, true)
	SFX.play("alarm", -10.0)
	_refresh_objective()
	for b in r["boats"]:
		_rowboat(b, r)


## A rowboat full of smugglers rows in from the gunboat and they climb over the rail.
func _rowboat(b: int, r: Dictionary) -> void:
	var side := -1.0 if b % 2 == 0 else 1.0
	var z := -6.0 + b * 6.0
	var boat := Node3D.new()
	boat.set_meta("keep", true)
	floors["ship"].add_child(boat)
	boat.position = Vector3(side * 34.0, -0.7, z)
	var hull := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.8, 0.6, 3.6)
	hull.mesh = hm
	hull.material_override = Plush.fabric(Color(0.4, 0.3, 0.2))
	boat.add_child(hull)
	for k in r["per"]:
		var rower := Plush.make_simple({"col": Color(0.3, 0.42, 0.32), "body": Vector3(0.2, 0.22, 0.2), "head_r": 0.14, "ears": "pointy"})
		rower.scale = Vector3.ONE * 1.1
		rower.position = Vector3(0, 0.3, (k - 1) * 1.0)
		rower.rotation.y = -side * PI * 0.5
		boat.add_child(rower)
	boats.append(boat)
	var tw := create_tween()
	tw.tween_property(boat, "position:x", side * 6.2, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not is_instance_valid(boat):
		return
	for k in r["per"]:
		var kind := "shield" if r.get("shields", 0) > b else ("ranged" if k == 2 else "melee")
		var e = _boarder_at(0, Vector3(side * 3.4, 0.1, z + (k - 1) * 1.2), kind)
		if k == 0 and b == 0 and r.get("bosun", false):
			_named(e, "BOSUN BARNACLE", TONK)
	boats.erase(boat)
	var away := create_tween()
	away.tween_property(boat, "position:x", side * 30.0, 6.0)
	away.tween_callback(boat.queue_free)


# ---------- soldiers ----------

## Tonkinese sailors climbing over the rails from the gunboat.
func _boarder(rank: int, k: int):
	var side := -1.0 if k % 2 == 0 else 1.0
	var at := Vector3(side * 3.6, 0.1, -9.0 + ((k / 2) % 6) * 3.4)
	return _boarder_at(rank, at, "shield" if rank == 0 and k % 4 == 3 else ("ranged" if rank == 0 and k % 5 == 4 else "melee"))


func _boarder_at(rank: int, at: Vector3, kind: String):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors["ship"].add_child(e)
	e.floor_id = "ship"
	e.global_position = ORIGIN["ship"] + at
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(signf(at.x) * 0.8, 0.3, 0), Color(0.75, 0.92, 1.0), 14, 0.08)
	return e


## The fort's garrison charges down the beach.
func _defender(rank: int, k: int, at = null):
	var e = EnemyScript.new()
	e.setup(rank, main, "ranged" if rank == 0 and k % 3 == 2 else "melee")
	floors["fort"].add_child(e)
	e.floor_id = "fort"
	if at != null:
		e.global_position = ORIGIN["fort"] + at
	else:
		e.global_position = stairs["fort"] + Vector3((k % 4) * 1.5 - 2.25, 0.1, (k / 4) * 1.5)
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.35, 1.0, 0.6), 10, 0.05)
	return e


func _sailor_ally(pos: Vector3) -> void:
	var t = main.ToyScript.new()
	t.setup("sailor", main)
	t.ally = true
	floors["ship"].add_child(t)
	t.global_position = pos
	t.camera_rig = main.camera_rig
	main.camera_rig.arm.add_excluded_object(t.get_rid())
	t.ai_post = pos
	main.allies.append(t)
	sailors.append(t)


func _named(e, title: String, col := Color(0.85, 0.9, 1.0)):
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 40
	tag.outline_size = 10
	tag.modulate = col
	tag.pixel_size = 0.005
	tag.position.y = 2.4
	e.add_child(tag)
	return e


func _fort_tick(delta: float) -> void:
	if _cannons_down() >= 3 or not _area_enemies("fort").is_empty():
		return
	fort_pause -= delta
	if fort_pause > 0.0:
		return
	fort_wave += 1
	fort_pause = 6.0
	var n: int = clampi(7 - _cannons_down(), 4, 7)
	for k in n:
		_defender(1 if k == 0 and fort_wave >= 2 else 0, k)
	if fort_wave % 3 == 0:
		_defender(2, n)


## While a toll cannon still works, shots land round the muscle team. A red ring warns first.
func _cannon_tick(delta: float) -> void:
	if _cannons_down() >= 3:
		return
	shot_t -= delta
	if shot_t > 0.0:
		return
	shot_t = 4.0 + _cannons_down() * 2.5
	var p = main.player
	var at: Vector3 = p.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	at.y = 0.05
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.5
	tm.outer_radius = 1.8
	ring.mesh = tm
	ring.material_override = _glow(Color(1.0, 0.2, 0.15), 2.5)
	floors["fort"].add_child(ring)
	ring.global_position = at
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(ring):
		return
	ring.queue_free()
	if cur_floor != "fort":
		return
	FX.burst(at + Vector3(0, 0.4, 0), "fire", true)
	SFX.at("el_fire", at)
	var src := Node3D.new()
	floors["fort"].add_child(src)
	src.global_position = at
	for t in teams[1]["toys"]:
		if (t.global_position - at).length() < 1.9 and not t.is_down():
			t.receive_hit(9.0, src, true)
	src.queue_free()
	for e in _area_enemies("fort"):
		if (e.global_position - at).length() < 1.9:
			e.take_hit(18.0, 18.0, (e.global_position - at).normalized() * 5.0, true)


func reinforce(pos: Vector3, count: int) -> void:
	var f := cur_floor
	var best := INF
	for k in floors:
		var d: float = (pos - ORIGIN[k]).length()
		if d < best:
			best = d
			f = k
	for i in count:
		if f == "ship":
			_boarder(0, i)
		elif f == "fort":
			_defender(0, i)
		else:
			_trainee(f, 0)


## Interactables that move (the keys): put the spot somewhere else.
func _move_spot(id: String, pos: Vector3) -> void:
	for s in spots:
		if s["id"] == id:
			s["pos"] = pos
			(s["label"] as Label3D).global_position = pos + Vector3(0, 1.6, 0)


# ---------- building blocks ----------

## An invisible wall: keeps toys out of the sea.
func _barrier(f: String, size: Vector3, local: Vector3) -> void:
	var sb := StaticBody3D.new()
	floors[f].add_child(sb)
	sb.global_position = ORIGIN[f] + local
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)


func _water(f: String, size: Vector2, local: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = SEA
	m.roughness = 0.08
	m.metallic = 0.2
	m.metallic_specular = 1.0
	var wn := NoiseTexture2D.new()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	wn.noise = noise
	wn.seamless = true
	wn.as_normal_map = true
	m.normal_enabled = true
	m.normal_texture = wn
	m.normal_scale = 0.5
	m.uv1_scale = Vector3(size.x / 8.0, size.y / 8.0, 1)
	mi.material_override = m
	mi.set_meta("keep", true)
	floors[f].add_child(mi)
	mi.global_position = ORIGIN[f] + local
	water_mats.append(m)


## A boulder for cover (a real rock model, with a collider).
func _rock(f: String, local: Vector3, scl := 0.8) -> void:
	var which := "nature/Rock_Medium_1.gltf" if int(absf(local.x + local.z)) % 2 == 0 else "nature/Rock_Medium_2.gltf"
	_prop(f, which, local, local.x * 0.7, scl, true)


func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.22, 0.48, 0.85)
	ps.sky_horizon_color = Color(0.7, 0.86, 0.95)
	ps.ground_horizon_color = Color(0.55, 0.75, 0.85)
	ps.ground_bottom_color = Color(0.08, 0.25, 0.35)
	sky.sky_material = ps
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.78, 0.86)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.82  # sand, sails and white deck were glaring
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.78, 0.88)
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.0
	sun.shadow_enabled = not main.lite
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	sun.look_at_from_position(Vector3(12, 20, 10), Vector3.ZERO)


# ---------- the bay round everything ----------

func _build_bay() -> void:
	var f := "ship"
	# headlands and islands ring the bay, so it feels like a real place
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var cliff := Perf.surface("rock", Color(0.5, 0.48, 0.45), 0.95)
	var green := Plush.fabric(Color(0.3, 0.5, 0.28))
	for i in 22:
		var a := float(i) / 22.0 * TAU
		var r := rng.randf_range(175.0, 210.0)
		var at := Vector3(sin(a) * r, 0, -40 + cos(a) * r)
		if at.z > 60.0 and absf(at.x) < 70.0:
			continue  # the open sea to the south, where the fleet will come from
		var h := rng.randf_range(14.0, 34.0)
		var rad := rng.randf_range(22.0, 34.0)
		_cyl(f, rad * 0.45, rad, h, at - ORIGIN[f] + Vector3(0, h * 0.5 - 1.0, 0), cliff, 9, false)
		_cyl(f, rad * 0.3, rad * 0.47, 2.0, at - ORIGIN[f] + Vector3(0, h, 0), green, 9, false)
	# little islands scattered about the bay, with trees
	for p in [Vector3(-30, 0, 40), Vector3(40, 0, 30), Vector3(-100, 0, -10), Vector3(100, 0, -20), Vector3(0, 0, -120), Vector3(-40, 0, -130)]:
		var s := rng.randf_range(5.0, 9.0)
		_cyl(f, s * 0.8, s, 1.4, p + Vector3(0, -0.2, 0), _mat(Color(0.86, 0.79, 0.6), 0.95), 10, false)
		for k in 2:
			_prop(f, "nature/CommonTree_%d.gltf" % (1 + absi(k + int(p.x)) % 3), p + Vector3((k - 0.5) * s * 0.6, 0.5, rng.randf_range(-2, 2)), rng.randf() * TAU, 0.6)
	# buoys marking the toll channel between the rocks and the fort
	for k in 6:
		var b := Vector3(-30 + k * 12.0, -0.3, -62.0 + sin(k * 1.3) * 4.0)
		_cyl(f, 0.3, 0.5, 1.2, b, Plush.fabric(Color(0.2, 0.7, 0.4) if k % 2 else Color(0.95, 0.95, 0.9)), 8, false)


# ---------- the Glimmora Star ----------

func _build_ship() -> void:
	var f := "ship"
	var deck := Perf.surface("planks", Color(0.55, 0.4, 0.27), 0.7)
	var hull := Perf.surface("planks", Color(0.22, 0.3, 0.52), 0.8)
	var trim := _mat(Color(0.95, 0.85, 0.5), 0.4, 0.6)
	# deck and hull, pointed at the bow (north, -z)
	_box(f, Vector3(9, 1, 26), Vector3(0, -0.5, 1), deck)
	_box(f, Vector3(9.4, 2.2, 26.4), Vector3(0, -1.6, 1), hull, false)
	var bow := _box(f, Vector3(6.6, 2.2, 6.6), Vector3(0, -1.6, -12.0), hull, false)
	bow.rotation.y = PI * 0.25  # a pointed prow, under the deck
	_box(f, Vector3(5, 1, 4), Vector3(0, -0.5, -13.5), deck)
	# rails (solid, so nobody falls in)
	for side in [-1.0, 1.0]:
		_box(f, Vector3(0.25, 1.0, 26), Vector3(side * 4.4, 0.5, 1), trim)
		_box(f, Vector3(0.25, 1.0, 4.6), Vector3(side * 2.6, 0.5, -13.5), trim)
	_box(f, Vector3(9, 1.0, 0.25), Vector3(0, 0.5, 14.0), trim)
	_box(f, Vector3(5.2, 1.0, 0.25), Vector3(0, 0.5, -15.8), trim)
	for side in [-1.0, 1.0]:
		_box(f, Vector3(2.0, 1.0, 0.25), Vector3(side * 3.5, 0.5, -11.9), trim)
	# masts and sails
	for z in [-6.0, 6.0]:
		_cyl(f, 0.18, 0.24, 12.0, Vector3(0, 6.0, z), _mat(Color(0.45, 0.32, 0.2)), 8)
		_box(f, Vector3(6.5, 4.0, 0.12), Vector3(0, 6.5, z + 0.3), Plush.fabric(Color(0.97, 0.95, 0.88)), false)
		_box(f, Vector3(4.5, 2.6, 0.12), Vector3(0, 10.3, z + 0.3), Plush.fabric(Color(0.97, 0.95, 0.88)), false)
	_box(f, Vector3(1.4, 0.9, 0.05), Vector3(0, 12.4, -6.0), Plush.fabric(Color(0.35, 0.55, 0.95)), false)
	# the cabin at the stern
	_box(f, Vector3(6, 2.6, 3.5), Vector3(0, 1.3, 11.5), Plush.fabric(Color(0.55, 0.4, 0.28)))
	_box(f, Vector3(6.6, 0.3, 4.0), Vector3(0, 2.75, 11.5), Plush.fabric(Color(0.25, 0.32, 0.55)), false)
	_sign(f, "GLIMMORA STAR", Vector3(0, 2.0, 9.7), 0.0, Color(1.0, 0.9, 0.55), 48)
	for x in [-2.4, 2.4]:
		_prop(f, "dungeon/torch_mounted.gltf", Vector3(x, 1.6, 9.72), 0.0, 0.6)
	# cargo on deck: cover in the fights
	_prop(f, "dungeon/barrel_small_stack.gltf", Vector3(-3.0, 0, -3.0), PI * 0.5, 0.5, true)
	_prop(f, "dungeon/crates_stacked.gltf", Vector3(3.0, 0, 3.5), 0.2, 0.5, true)
	_prop(f, "dungeon/keg.gltf", Vector3(-3.2, 0, 8.0), 0.0, 0.4, true)
	_prop(f, "dungeon/box_large.gltf", Vector3(3.3, 0, -8.0), 0.4, 0.55, true)
	_prop(f, "dungeon/chest_gold.gltf", Vector3(3.2, 0, 9.0), -PI * 0.5, 0.45, true)  # gifts for the queen
	_light(f, Vector3(0, 3.0, 0), Color(1.0, 0.92, 0.8), 1.0, 12.0)
	stairs[f] = ORIGIN[f] + Vector3(0, 0, -8)
	# the bow cannon, pointed across the bay at the fort gate
	bow_cannon = _cannon_model(f, Vector3(0, 0, -12.6))
	var aim: Vector3 = ORIGIN["fort"] + Vector3(0, 0, -20) - bow_cannon.global_position
	bow_cannon.rotation.y = atan2(aim.x, aim.z)
	# the Tonkinese gunboat waiting off the port side
	gunboat = Node3D.new()
	gunboat.set_meta("keep", true)
	floors[f].add_child(gunboat)
	gunboat.position = Vector3(-26, 0, -2)
	var dark := Plush.fabric(Color(0.18, 0.24, 0.2))
	for part in [[Vector3(6, 2.4, 18), Vector3(0, -0.6, 0), dark], [Vector3(0.4, 7.0, 0.4), Vector3(0, 3.5, 0), _mat(Color(0.3, 0.3, 0.3))], [Vector3(1.4, 0.9, 0.05), Vector3(0.7, 6.4, 0), _glow(TONK, 1.2)], [Vector3(4, 1.6, 4), Vector3(0, 1.4, 5), Plush.fabric(Color(0.24, 0.3, 0.26))]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = part[2]
		mi.position = part[1]
		gunboat.add_child(mi)
	_rig_ship(f, hull, trim)
	# Queen Maressa's bubble, under the water off the bow until you call
	maressa = Node3D.new()
	maressa.set_meta("keep", true)
	floors[f].add_child(maressa)
	maressa.position = Vector3(0, -3.6, -22)
	var bubble := MeshInstance3D.new()
	var bms := SphereMesh.new()
	bms.radius = 1.7
	bms.height = 3.4
	bubble.mesh = bms
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.5, 0.85, 1.0, 0.3)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.emission_enabled = true
	bmat.emission = Color(0.3, 0.7, 1.0)
	bmat.emission_energy_multiplier = 0.6
	bmat.roughness = 0.05
	bubble.material_override = bmat
	maressa.add_child(bubble)
	var queen := Plush.make_simple({"col": Color(0.35, 0.65, 0.8), "belly": Color(0.85, 0.95, 1.0), "body": Vector3(0.24, 0.27, 0.22), "head_r": 0.17, "ears": "pointy"})
	queen.scale = Vector3.ONE * 2.0
	queen.position = Vector3(0, -1.2, 0)
	maressa.add_child(queen)
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.12
	cm.height = 0.16
	cm.radial_segments = 6
	crown.mesh = cm
	crown.material_override = _glow(Color(0.6, 0.95, 1.0), 1.5)
	queen.add_child(crown)
	crown.position = Vector3(0, 1.3, 0)
	var tag := Label3D.new()
	tag.text = "TIDE-QUEEN MARESSA"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 44
	tag.outline_size = 10
	tag.modulate = Color(0.75, 0.95, 1.0)
	tag.pixel_size = 0.006
	tag.position.y = 2.3
	maressa.add_child(tag)
	# Balaria's fleet, waiting under the sea: long whale-backed ships
	var fleet_mat := Plush.fabric(Color(0.2, 0.42, 0.55))
	var fin_mat := Plush.fabric(Color(0.85, 0.92, 0.95))
	for spot in [Vector3(-18, 0, -18), Vector3(16, 0, -14), Vector3(20, 0, 6), Vector3(-20, 0, 12), Vector3(0, 0, 26), Vector3(14, 0, 22), Vector3(-12, 0, 34), Vector3(28, 0, -30)]:
		var s := Node3D.new()
		s.set_meta("keep", true)
		floors[f].add_child(s)
		s.position = Vector3(spot.x, -7.0, spot.z)
		s.rotation.y = atan2(spot.x, spot.z)
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 1.6
		cap.height = 11.0
		body.mesh = cap
		body.rotation.x = PI * 0.5
		body.material_override = fleet_mat
		s.add_child(body)
		var sail := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.25, 2.6, 3.4)
		sail.mesh = sm
		sail.material_override = fin_mat
		sail.position = Vector3(0, 2.4, 0)
		s.add_child(sail)
		fleet.append(s)
	_spot("maressa", f, Vector3(0, 0, -11.0), "CALL THE QUEEN", "Hold to call Tide-Queen Maressa", "", 1.0,
		func(): return stage == "arrive",
		func(): _call_maressa(), Color(0.6, 0.95, 1.0))
	_spot("repair", f, Vector3(1.2, 0, -11.4), "FIX CANNON", "Hold to fix the bow cannon", "rocket", 3.0,
		func(): return jobs.get("raids", false),
		func(): _do_repair(), Color(1.0, 0.85, 0.35))
	_spot("fire", f, Vector3(-1.2, 0, -11.4), "FIRE ON THE GATE", "Hold to aim and fire at the fort gate", "paddington", 1.5,
		func(): return jobs.get("repair", false),
		func(): _do_fire(), Color(1.0, 0.55, 0.3))


# ---------- the Kelp Rocks ----------

func _build_rocks() -> void:
	var f := "rocks"
	var stone := Perf.surface("rock", Color(0.5, 0.48, 0.46), 0.95)
	var boards := Perf.surface("planks", Color(0.55, 0.42, 0.3), 0.75)
	# the main rock, with a plank walkway out to the rowboat
	_box(f, Vector3(34, 1.4, 26), Vector3(0, -0.7, -2), stone)
	# tufts of grass, ferns and pebbles in the cracks of the rock
	var walk := func(p: Vector2) -> bool: return absf(p.x) < 2.5 and p.y > 6.0
	_scatter(f, "nature/Grass_Common_Short.gltf", Vector2(0, -2), Vector2(32, 24), 120, 0.4, 0.7, walk, 41)
	_scatter(f, "nature/Fern_1.gltf", Vector2(0, -4), Vector2(32, 20), 24, 0.4, 0.7, walk, 42)
	_scatter(f, "nature/Pebble_Round_1.gltf", Vector2(0, -2), Vector2(32, 24), 60, 0.25, 0.5, walk, 43)
	_box(f, Vector3(4, 0.3, 8), Vector3(0, -0.15, 15), boards)
	_barrier(f, Vector3(36, 4, 0.5), Vector3(0, 2, -15.2))
	_barrier(f, Vector3(0.5, 4, 28), Vector3(-17.2, 2, -2))
	_barrier(f, Vector3(0.5, 4, 15.5), Vector3(17.2, 2, -7.25))  # gap onto the chain jetty
	_barrier(f, Vector3(0.5, 4, 7.5), Vector3(17.2, 2, 7.25))
	_barrier(f, Vector3(15, 4, 0.5), Vector3(-9.5, 2, 11.2))
	_barrier(f, Vector3(15, 4, 0.5), Vector3(9.5, 2, 11.2))
	_barrier(f, Vector3(0.5, 4, 8), Vector3(-2.2, 2, 15))
	_barrier(f, Vector3(0.5, 4, 8), Vector3(2.2, 2, 15))
	_barrier(f, Vector3(5, 4, 0.5), Vector3(0, 2, 19.2))
	# the rowboat they hide in
	_box(f, Vector3(3.0, 0.5, 4.5), Vector3(0, -0.2, 17.2), Plush.fabric(Color(0.55, 0.35, 0.22)), false)
	# boulders for cover, big rocks out in the sea, and scrubby pines
	for r in [Vector3(-9, 0, 6), Vector3(7, 0, 7), Vector3(-3, 0, -1), Vector3(10, 0, -4), Vector3(-12, 0, -6), Vector3(3, 0, -9)]:
		_rock(f, r, 0.75)
	for r in [Vector3(-26, -0.6, 10), Vector3(24, -0.6, -14), Vector3(-30, -0.6, -20), Vector3(28, -0.6, 14), Vector3(-22, -0.6, -2)]:
		_prop(f, "nature/Rock_Medium_1.gltf", r, r.x, 2.4)
	for p in [Vector3(-15, 0, -13), Vector3(-15.5, 0, 9.5), Vector3(15.5, 0, 9.0), Vector3(5, 0, -13.5), Vector3(-6, 0, 10)]:
		_prop(f, "nature/Pine_%d.gltf" % (1 + int(absf(p.x)) % 2), p, p.z, 0.55)
	for p in [Vector3(-6, 0, 4), Vector3(5, 0, 2), Vector3(-14, 0, -2), Vector3(12, 0, 8), Vector3(0, 0, 8)]:
		_prop(f, "nature/Fern_1.gltf", p, p.x, 0.6)
		_prop(f, "nature/Grass_Common_Short.gltf", p + Vector3(1.0, 0, 0.6), 0.0, 1.0)
	# the smugglers' stash: barrels and crates of other people's goods
	_prop(f, "dungeon/crates_stacked.gltf", Vector3(-4, 0, -12), 0.3, 0.6, true)
	_prop(f, "dungeon/barrel_large.gltf", Vector3(0.5, 0, -13), 0.0, 0.45, true)
	_prop(f, "dungeon/keg.gltf", Vector3(-15.5, 0, 4), PI * 0.5, 0.45, true)
	# the old lighthouse
	_cyl(f, 1.2, 1.6, 9.0, Vector3(-13, 4.5, 8), Plush.fabric(Color(0.95, 0.93, 0.88)), 10)
	_cyl(f, 1.25, 1.25, 1.2, Vector3(-13, 3.0, 8), Plush.fabric(Color(0.85, 0.25, 0.25)), 10, false)
	_cyl(f, 1.25, 1.25, 1.2, Vector3(-13, 6.4, 8), Plush.fabric(Color(0.85, 0.25, 0.25)), 10, false)
	_box(f, Vector3(1.2, 1.2, 1.2), Vector3(-13, 9.6, 8), _glow(Color(1.0, 0.9, 0.5), 2.0), false)
	# cages of captured Balarian sailors, and the admiral's at the far end
	var iron := _mat(Color(0.25, 0.25, 0.28), 0.5, 0.7)
	_cage("cage_1", Vector3(-8, 0, -10), iron, false)
	_cage("cage_2", Vector3(-2, 0, -12), iron, false)
	_cage("cage_3", Vector3(8, 0, -11), iron, false)
	_cage("cage", Vector3(13, 0, -11), iron, true)
	# drying nets by the admiral's cage
	_box(f, Vector3(3.0, 2.0, 0.05), Vector3(13, 1.2, -13.0), Plush.fabric(Color(0.55, 0.6, 0.45)), false)
	_box(f, Vector3(0.12, 2.4, 0.12), Vector3(11.5, 1.2, -13.0), _mat(Color(0.42, 0.3, 0.2)), false)
	_box(f, Vector3(0.12, 2.4, 0.12), Vector3(14.5, 1.2, -13.0), _mat(Color(0.42, 0.3, 0.2)), false)
	# the harbour chain, strung from a winch on the east jetty across the toll channel
	_box(f, Vector3(6, 0.3, 3), Vector3(19.5, -0.15, 2), boards)
	_barrier(f, Vector3(6, 4, 0.5), Vector3(19.5, 2, 0.3))
	_barrier(f, Vector3(6, 4, 0.5), Vector3(19.5, 2, 3.7))
	_barrier(f, Vector3(0.5, 4, 3.5), Vector3(22.6, 2, 2))
	_box(f, Vector3(1.2, 1.4, 1.2), Vector3(21.5, 0.7, 2), _mat(Color(0.35, 0.3, 0.25), 0.6, 0.4))
	chain = Node3D.new()
	chain.set_meta("keep", true)
	floors[f].add_child(chain)
	chain.global_position = ORIGIN[f] + Vector3(22, 1.1, 2)
	for i in 26:
		var link := MeshInstance3D.new()
		var lm := TorusMesh.new()
		lm.inner_radius = 0.12
		lm.outer_radius = 0.22
		link.mesh = lm
		link.material_override = iron
		link.position = Vector3(i * 0.38, -absf(sin(i * 0.12)) * 0.6, 0)
		link.rotation = Vector3(0, 0, PI * 0.5) if i % 2 == 0 else Vector3(PI * 0.5, 0, 0)
		chain.add_child(link)
	# huts where reinforcements sleep
	var hut := Plush.fabric(Color(0.3, 0.38, 0.3))
	_box(f, Vector3(4, 2.6, 3.5), Vector3(-10, 1.3, -1), hut)
	var hroof := _box(f, Vector3(4.6, 1.6, 4.1), Vector3(-10, 3.4, -1), Perf.surface("planks", Color(0.35, 0.28, 0.22), 0.9), false) as MeshInstance3D
	var hpm := PrismMesh.new()
	hpm.size = Vector3(4.6, 1.6, 4.1)
	hroof.mesh = hpm
	_dress_rocks(f, boards)
	_prop(f, "dungeon/torch_mounted.gltf", Vector3(-8.6, 1.6, 0.78), 0.0, 0.6)
	stairs[f] = ORIGIN[f] + Vector3(-10, 0, 1.6)
	_light(f, Vector3(0, 3.0, -6), Color(1.0, 0.95, 0.85), 1.0, 12.0)
	# guards (two of them row off to the fort when the cannons start going down)
	runners.append(_guard(f, Vector3(-4, 0, 5), 0, 0.0, [Vector2(-8, 4), Vector2(5, 4)]))
	runners.append(_guard(f, Vector3(6, 0, -2), 0, 0.0, [Vector2(4, -2), Vector2(12, 2)]))
	_guard(f, Vector3(-7, 0, -6), 0, PI)
	_guard(f, Vector3(3, 0, -6), 0, PI * 0.9)
	_guard(f, Vector3(14, 0, 4), 0, -PI * 0.5, [Vector2(14, 4), Vector2(14, -4)])
	_guard(f, Vector3(-13, 0, 3), 0, PI * 0.5)
	_guard(f, Vector3(-1, 0, -8.5), 0, 0.0, [Vector2(-6, -8.5), Vector2(6, -8.5)])
	_guard(f, Vector3(19.5, 0, 2), 0, -PI * 0.5)
	nibs = _named(_guard(f, Vector3(11, 0, -7), 1, PI, [Vector2(11, -7), Vector2(4, -6)]), "SGT. NIBS", Color(0.75, 1.0, 0.8))
	nibs.died.connect(_drop_keys)
	# jobs
	_spot("lighthouse", f, Vector3(-11.4, 0, 9.4), "LIGHTHOUSE", "Hold to fly up the lighthouse and scout", "hedwig", 2.0,
		func(): return true,
		func(): _do_lighthouse(), Color(0.95, 0.95, 1.0))
	_spot("keys", f, Vector3(0, -50, 0), "KEYS", "Hold to grab Sgt. Nibs's keys", "", 0.5,
		func(): return keys_dropped,
		func(): _do_keys(), Color(1.0, 0.85, 0.35))
	for id in ["cage_1", "cage_2", "cage_3"]:
		_spot(id, f, (caged[id] as Node3D).global_position - ORIGIN[f] + Vector3(0, 0, 1.6), "FREE SAILOR", "Hold to unlock the cage", "bruno", 2.0,
			func(): return jobs.get("keys", false),
			func(): _free_sailor(id), Color(0.6, 0.95, 1.0))
	_spot("cage", f, Vector3(13, 0, -9.4), "FREE THE ADMIRAL", "Hold to unlock the admiral's cage", "bruno", 3.0,
		func(): return jobs.get("lighthouse", false) and jobs.get("keys", false),
		func(): _do_cage(), Color(1.0, 0.85, 0.35))
	_spot("chain", f, Vector3(20.5, 0, 2), "DROP CHAIN", "Hold to swim under and unhook the harbour chain", "waddle", 2.5,
		func(): return true,
		func(): _do_chain(), Color(0.6, 0.95, 1.0))


func _cage(id: String, local: Vector3, iron: Material, admiral: bool) -> void:
	var f := "rocks"
	_box(f, Vector3(2.4, 0.15, 2.4), local + Vector3(0, 0.08, 0), iron)
	_box(f, Vector3(2.4, 0.15, 2.4), local + Vector3(0, 2.2, 0), iron, false)
	for i in 5:
		var t := -1.1 + i * 0.55
		_box(f, Vector3(0.08, 2.1, 0.08), local + Vector3(t, 1.1, -1.15), iron)
		_box(f, Vector3(0.08, 2.1, 0.08), local + Vector3(-1.15, 1.1, t), iron)
		_box(f, Vector3(0.08, 2.1, 0.08), local + Vector3(1.15, 1.1, t), iron)
	var who: Node3D
	if admiral:
		who = Plush.make_simple({"col": Color(0.55, 0.5, 0.45), "belly": Color(0.85, 0.8, 0.7), "body": Vector3(0.3, 0.27, 0.28), "head_r": 0.18, "ears": "round"})
		who.scale = Vector3.ONE * 1.6
		var hat := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.2
		hm.bottom_radius = 0.22
		hm.height = 0.1
		hat.mesh = hm
		hat.material_override = Plush.fabric(Color(0.12, 0.15, 0.3))
		who.add_child(hat)
		hat.position = Vector3(0, 1.05, 0)
		_sign(f, "ADMIRAL KELP", local + Vector3(0, 2.8, 1.2), 0.0, Color(0.75, 0.95, 1.0), 36)
	else:
		who = Plush.make_simple({"col": Color(0.3, 0.55, 0.7), "body": Vector3(0.22, 0.24, 0.2), "head_r": 0.15, "ears": "pointy"})
		who.scale = Vector3.ONE * 1.2
	floors[f].add_child(who)
	who.global_position = ORIGIN[f] + local
	caged[id] = who
	# the door is the front (south) side: it swings open on a hinge
	var door := Node3D.new()
	door.set_meta("keep", true)
	floors[f].add_child(door)
	door.global_position = ORIGIN[f] + local + Vector3(-1.15, 0, 1.15)
	for i in 5:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 2.1, 0.08)
		bar.mesh = bm
		bar.material_override = iron
		bar.position = Vector3(i * 0.55, 1.1, 0)
		door.add_child(bar)
	cage_doors[id] = door


# ---------- the toll fort ----------

func _build_fort() -> void:
	var f := "fort"
	var sand := Perf.surface("sand", Color(0.6, 0.52, 0.38), 0.95)
	_box(f, Vector3(64, 1.4, 68), Vector3(0, -0.7, -14), sand)
	# dune grass, shells-and-pebbles and scrub along the beach (the middle lane stays clear)
	var lane := func(p: Vector2) -> bool: return absf(p.x) < 7.0 or p.y < -18.0
	_scatter(f, "nature/Grass_Wispy_Short.gltf", Vector2(0, 0), Vector2(56, 30), 160, 0.5, 0.9, lane, 31)
	_scatter(f, "nature/Pebble_Round_3.gltf", Vector2(0, 2), Vector2(58, 30), 70, 0.2, 0.45, lane, 32)
	_scatter(f, "nature/Plant_7.gltf", Vector2(0, -6), Vector2(54, 18), 26, 0.5, 0.8, lane, 33)
	_scatter(f, "nature/Bush_Common.gltf", Vector2(0, -12), Vector2(56, 10), 14, 0.4, 0.6, lane, 34)
	_box(f, Vector3(64, 0.03, 2.5), Vector3(0, 0.015, 17.0), _mat(Color(0.75, 0.66, 0.5), 0.4), false)
	_box(f, Vector3(60, 0.03, 26), Vector3(0, 0.02, -33), Perf.surface("rock", Color(0.5, 0.48, 0.44), 0.9), false)  # courtyard flagstones
	_barrier(f, Vector3(60, 4, 0.5), Vector3(0, 2, 18.5))
	_barrier(f, Vector3(0.5, 6, 68), Vector3(-30, 3, -14))
	_barrier(f, Vector3(0.5, 6, 68), Vector3(30, 3, -14))
	_barrier(f, Vector3(60, 6, 1), Vector3(0, 3, -47))
	# the landing boats on the shore
	for x in [-3.0, 3.0]:
		_box(f, Vector3(2.2, 0.6, 4.0), Vector3(x, 0.3, 19.5), Plush.fabric(Color(0.55, 0.35, 0.22)), false)
	# the fort itself, from the castle kit: a curtain wall across the beach with a gate,
	# towers at the corners and either side of the gate, and a tall keep at the back
	const S := 4.0
	_barrier(f, Vector3(26, 6, 3.6), Vector3(-15, 3, -20))
	_barrier(f, Vector3(26, 6, 3.6), Vector3(15, 3, -20))
	for i in 6:
		var x := 8.0 + i * 4.0
		_prop(f, "castle/wall.glb", Vector3(x, 0, -20), 0.0, S)
		_prop(f, "castle/wall.glb", Vector3(-x, 0, -20), 0.0, S)
	for i in 6:
		var z := -24.0 - i * 4.0
		_prop(f, "castle/wall.glb", Vector3(-30, 0, z), PI * 0.5, S)
		_prop(f, "castle/wall.glb", Vector3(30, 0, z), PI * 0.5, S)
	for i in 15:
		_prop(f, "castle/wall.glb", Vector3(-28.0 + i * 4.0, 0, -46), 0.0, S)
	for p in [Vector3(-4, 0, -20), Vector3(4, 0, -20), Vector3(-30, 0, -20), Vector3(30, 0, -20), Vector3(-30, 0, -46), Vector3(30, 0, -46)]:
		_tower(f, p, S)
	# the gate (comes down when the crew's shell hits it)
	gate = _prop(f, "castle/gate.glb", Vector3(0, 0, -20), PI * 0.5, 6.0, true, true)
	_sign(f, "TOLL — PAY HERE", Vector3(0, 6.8, -17.9), 0.0, Color(0.4, 1.0, 0.55), 56)
	for x in [-14.0, -22.0, 14.0, 22.0]:
		_prop(f, "dungeon/banner_green.gltf", Vector3(x, 0.4, -17.85), 0.0, 1.2)
	for x in [-6.4, 6.4]:
		_prop(f, "dungeon/torch_mounted.gltf", Vector3(x, 2.2, -17.75), 0.0, 0.7)
	_light(f, Vector3(0, 3.5, -16), Color(1.0, 0.75, 0.45), 1.4, 12.0)
	stairs[f] = ORIGIN[f] + Vector3(0, 0, -16.5)
	# the keep, with the toll flag on top
	var y := 0.0
	for part in [["castle/tower-hexagon-base.glb", 1.31], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-roof.glb", 0.83]]:
		_prop(f, part[0], Vector3(0, y, -40), 0.0, 6.0, part[0].ends_with("base.glb"))
		y += part[1] * 6.0
	_cyl(f, 0.15, 0.18, 10.0, Vector3(5, 5.0, -35), _mat(Color(0.45, 0.32, 0.2)), 8)
	flag = Node3D.new()
	flag.set_meta("keep", true)
	floors[f].add_child(flag)
	flag.position = ORIGIN[f] + Vector3(6.1, 9.0, -35)
	var cloth := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(2.2, 1.3, 0.05)
	cloth.mesh = cbm
	cloth.material_override = Plush.fabric(TONK)
	flag.add_child(cloth)
	# the toll money, piled up in the courtyard
	_prop(f, "dungeon/chest_gold.gltf", Vector3(-20, 0, -40), PI * 0.5, 0.6, true)
	_prop(f, "dungeon/coin_stack_large.gltf", Vector3(-17, 0, -42), 0.3, 0.6)
	_prop(f, "dungeon/coin_stack_large.gltf", Vector3(-22, 0, -36), 1.2, 0.5)
	_prop(f, "dungeon/box_stacked.gltf", Vector3(20, 0, -40), 0.0, 0.6, true)
	_prop(f, "dungeon/barrel_small_stack.gltf", Vector3(24, 0, -30), -PI * 0.5, 0.6, true)
	_prop(f, "dungeon/shelves.gltf", Vector3(12, 0, -44.5), 0.0, 1.0)
	_light(f, Vector3(0, 4.0, -32), Color(1.0, 0.8, 0.55), 1.4, 16.0)
	# the beach: trees, bushes and rocks for cover
	for p in [Vector3(-22, 0, 8), Vector3(20, 0, 10), Vector3(-25, 0, -6), Vector3(24, 0, -8)]:
		_prop(f, "nature/CommonTree_%d.gltf" % (1 + int(absf(p.x)) % 3), p, p.z, 0.6)
		_prop(f, "nature/Bush_Common.gltf", p + Vector3(2.0, 0, 1.0), p.x, 0.7)
	for r in [Vector3(-8, 0, 6), Vector3(9, 0, 3), Vector3(-14, 0, -8), Vector3(6, 0, -10), Vector3(16, 0, -2)]:
		_rock(f, r, 0.7)
	# three toll cannons: two on the sand, one by the gate
	_dress_fort(f)
	_cannon("cannon_a", Vector3(-12, 0, -2))
	_cannon("cannon_b", Vector3(12, 0, -4))
	_cannon("cannon_c", Vector3(-8, 0, -15))
	_spot("cannon_a", f, Vector3(-12, 0, 0.2), "SMASH", "Hold to smash the toll cannon", "", 1.5,
		func(): return true, func(): _do_cannon("cannon_a"), Color(1.0, 0.55, 0.3))
	_spot("cannon_b", f, Vector3(12, 0, -1.8), "SMASH", "Hold to smash the toll cannon", "", 1.5,
		func(): return true, func(): _do_cannon("cannon_b"), Color(1.0, 0.55, 0.3))
	_spot("cannon_c", f, Vector3(-8, 0, -13.0), "SMASH", "Hold to smash the toll cannon", "", 1.5,
		func(): return true, func(): _do_cannon("cannon_c"), Color(1.0, 0.55, 0.3))
	_spot("flag", f, Vector3(5, 0, -33.4), "PULL DOWN FLAG", "Hold to pull down the toll flag", "", 2.0,
		func(): return _cannons_down() >= 3 and gate_open and grubb_down,
		func(): _do_flag(), Color(0.6, 0.95, 1.0))


## The Glimmora Star's hull shape, spars, rigging, deck guns and lamps (all looks, no collision).
func _rig_ship(f: String, hull: Material, trim: Material) -> void:
	var dark := _mat(Color(0.14, 0.12, 0.1), 0.9)
	var wood := _mat(Color(0.45, 0.32, 0.2), 0.8)
	var iron := _mat(Color(0.18, 0.18, 0.2), 0.4, 0.8)
	# sides that slope in towards a keel, a gold stripe and a row of portholes
	for side in [-1.0, 1.0]:
		var flank := _box(f, Vector3(0.4, 2.8, 26.0), Vector3(side * 3.9, -2.6, 1), hull, false)
		flank.rotation.z = side * 0.35
		_box(f, Vector3(0.1, 0.25, 26.2), Vector3(side * 4.72, -0.9, 1), trim, false)
		for k in 8:
			_box(f, Vector3(0.08, 0.45, 0.45), Vector3(side * 4.72, -1.6, -8.0 + k * 2.6), dark, false)
	_box(f, Vector3(2.4, 1.0, 27.0), Vector3(0, -3.6, 1), hull, false)
	# stern windows, lit from inside
	for x in [-1.8, 0.0, 1.8]:
		_box(f, Vector3(0.9, 0.9, 0.08), Vector3(x, 1.4, 13.28), _glow(Color(1.0, 0.8, 0.45), 1.4), false)
	_box(f, Vector3(6.2, 0.2, 0.15), Vector3(0, 0.85, 13.3), trim, false)
	# yards across the masts, a crow's nest, a bowsprit and the rigging lines
	for z in [-6.0, 6.0]:
		_rod(f, Vector3(-3.6, 8.6, z + 0.15), Vector3(3.6, 8.6, z + 0.15), 0.1, wood)
		_rod(f, Vector3(-2.6, 11.7, z + 0.15), Vector3(2.6, 11.7, z + 0.15), 0.08, wood)
		for side in [-1.0, 1.0]:
			for dz in [-2.5, 0.0, 2.5]:
				_rod(f, Vector3(0, 11.8, z), Vector3(side * 4.3, 1.0, z + dz), 0.025, dark)
		_box(f, Vector3(0.3, 0.4, 0.3), Vector3(0, 3.0, z - 0.3), _glow(Color(1.0, 0.82, 0.5), 1.6), false)
	_cyl(f, 0.75, 0.6, 0.6, Vector3(0, 12.6, 6.0), wood, 10, false)
	_rod(f, Vector3(0, 0.8, -15.6), Vector3(0, 2.8, -21.5), 0.16, wood)
	_rod(f, Vector3(0, 2.8, -21.5), Vector3(0, 11.8, -6.0), 0.025, dark)
	_rod(f, Vector3(0, 11.8, -6.0), Vector3(0, 11.8, 6.0), 0.025, dark)
	_rod(f, Vector3(0, 11.8, 6.0), Vector3(0, 2.9, 13.2), 0.025, dark)
	# deck guns poking through the rails, and coils of rope
	for g in [Vector3(-3.5, 0, 1.0), Vector3(-3.5, 0, -7.0), Vector3(3.5, 0, 0.0), Vector3(3.5, 0, -4.0)]:
		var out: float = signf(g.x)
		_box(f, Vector3(1.0, 0.45, 1.0), g + Vector3(-out * 0.2, 0.25, 0), wood, false)
		_rod(f, g + Vector3(-out * 0.6, 0.6, 0), g + Vector3(out * 1.3, 0.65, 0), 0.17, iron)
	for c in [Vector3(-1.6, 0.08, -9.5), Vector3(2.0, 0.08, 6.8), Vector3(-2.2, 0.08, 4.0)]:
		var coil := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22
		tm.outer_radius = 0.42
		coil.mesh = tm
		coil.material_override = _mat(Color(0.7, 0.6, 0.42), 0.95)
		floors[f].add_child(coil)
		coil.global_position = ORIGIN[f] + c
	# the gunboat: a pointed iron bow, a funnel, a gun turret and a green stripe
	var gdark := Plush.fabric(Color(0.18, 0.24, 0.2))
	var giron := _mat(Color(0.22, 0.24, 0.24), 0.5, 0.7)
	var add := func(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		gunboat.add_child(mi)
	var bw := BoxMesh.new()
	bw.size = Vector3(4.24, 2.4, 4.24)
	add.call(bw, Vector3(0, -0.6, -9.0), gdark, Vector3(0, PI * 0.25, 0))
	var fun := CylinderMesh.new()
	fun.top_radius = 0.6
	fun.bottom_radius = 0.7
	fun.height = 3.2
	add.call(fun, Vector3(0, 2.6, 1.5), giron)
	var tur := CylinderMesh.new()
	tur.top_radius = 1.0
	tur.bottom_radius = 1.2
	tur.height = 0.9
	add.call(tur, Vector3(0, 1.05, -5.0), giron)
	var gun := CylinderMesh.new()
	gun.top_radius = 0.16
	gun.bottom_radius = 0.22
	gun.height = 2.6
	add.call(gun, Vector3(0, 1.2, -6.4), giron, Vector3(PI * 0.5, 0, 0))
	var stripe := BoxMesh.new()
	stripe.size = Vector3(6.1, 0.25, 18.1)
	add.call(stripe, Vector3(0, 0.3, 0), _glow(TONK, 0.6))


## The Kelp Rocks: jetty posts, a proper rowboat, drying nets and crab pots.
func _dress_rocks(f: String, boards: Material) -> void:
	var post := _mat(Color(0.32, 0.24, 0.17), 0.9)
	for p in [Vector3(-2, 0, 11.2), Vector3(2, 0, 11.2), Vector3(-2, 0, 19), Vector3(2, 0, 19), Vector3(16.6, 0, 0.6), Vector3(16.6, 0, 3.4), Vector3(22.4, 0, 0.6), Vector3(22.4, 0, 3.4)]:
		_cyl(f, 0.16, 0.18, 2.6, p + Vector3(0, -0.2, 0), post, 6, false)
	# the rowboat at the end of the jetty: sides, seats and oars
	var paint := Plush.fabric(Color(0.85, 0.82, 0.72))
	for side in [-1.0, 1.0]:
		_box(f, Vector3(0.15, 0.55, 4.5), Vector3(side * 1.45, 0.25, 17.2), paint, false)
		_rod(f, Vector3(side * 1.2, 0.4, 16.6), Vector3(side * 2.6, -0.1, 15.4), 0.05, post)
	_box(f, Vector3(2.9, 0.55, 0.15), Vector3(0, 0.25, 19.4), paint, false)
	for z in [16.3, 18.0]:
		_box(f, Vector3(2.8, 0.1, 0.4), Vector3(0, 0.35, z), boards, false)
	# nets drying on poles, and a stack of crab pots
	var net := _mat(Color(0.25, 0.35, 0.3), 1.0)
	for x in [-15.0, -11.0]:
		_rod(f, Vector3(x, 0, 5.5), Vector3(x, 2.2, 5.5), 0.07, post)
	_box(f, Vector3(4.0, 1.6, 0.04), Vector3(-13, 1.3, 5.5), net, false)
	for k in 4:
		_box(f, Vector3(0.7, 0.5, 0.7), Vector3(-7.0 + (k % 2) * 0.8, 0.25 + (k / 2) * 0.5, -3.2), net, false)


## The toll fort's courtyard: soldiers' tents, a well, weapon racks and banners on the walls.
func _dress_fort(f: String) -> void:
	var canvas := Plush.fabric(Color(0.42, 0.5, 0.38))
	var pole := _mat(Color(0.35, 0.26, 0.18), 0.85)
	for t in [Vector3(-24, 0, -26), Vector3(-24, 0, -33), Vector3(24, 0, -38), Vector3(-12, 0, -43)]:
		var tent := _box(f, Vector3(3.6, 2.4, 4.0), t + Vector3(0, 1.2, 0), canvas, false) as MeshInstance3D
		var pm := PrismMesh.new()
		pm.size = Vector3(3.6, 2.4, 4.0)
		tent.mesh = pm
		_rod(f, t + Vector3(0, 0, -2.1), t + Vector3(0, 2.6, -2.1), 0.06, pole)
		_box(f, Vector3(1.2, 1.6, 0.05), t + Vector3(0, 0.8, 2.02), Plush.fabric(Color(0.2, 0.22, 0.18)), false)
	# a stone well
	var stone := Perf.surface("rock", Color(0.6, 0.57, 0.52), 0.9)
	_cyl(f, 1.2, 1.3, 1.0, Vector3(14, 0.5, -28), stone, 10)
	_cyl(f, 0.95, 0.95, 0.05, Vector3(14, 1.0, -28), _mat(Color(0.1, 0.2, 0.25), 0.1), 10, false)
	for x in [12.9, 15.1]:
		_rod(f, Vector3(x, 1.0, -28), Vector3(x, 2.6, -28), 0.08, pole)
	_rod(f, Vector3(12.8, 2.5, -28), Vector3(15.2, 2.5, -28), 0.1, pole)
	_box(f, Vector3(2.6, 0.25, 1.6), Vector3(14, 2.8, -28), Perf.surface("planks", Color(0.4, 0.3, 0.22)), false)
	# weapon racks with spears against the back wall
	var iron := _mat(Color(0.5, 0.5, 0.55), 0.4, 0.8)
	for rx in [-18.0, 18.0]:
		_box(f, Vector3(3.0, 0.15, 0.4), Vector3(rx, 1.6, -44.6), pole, false)
		for k in 5:
			var sx: float = rx - 1.2 + k * 0.6
			_rod(f, Vector3(sx, 0, -44.8), Vector3(sx, 2.4, -44.5), 0.04, pole)
			_box(f, Vector3(0.1, 0.3, 0.05), Vector3(sx, 2.5, -44.48), iron, false)
	# Tonkinese banners on the inside of the back wall, and torches on the side walls
	for x in [-24.0, -8.0, 8.0, 24.0]:
		_box(f, Vector3(2.0, 3.2, 0.06), Vector3(x, 3.6, -45.4), Plush.fabric(TONK), false)
		_box(f, Vector3(2.2, 0.15, 0.1), Vector3(x, 5.25, -45.38), pole, false)
	for z in [-26.0, -38.0]:
		for x in [-29.2, 29.2]:
			_prop(f, "dungeon/torch_mounted.gltf", Vector3(x, 2.2, z), PI * 0.5 if x < 0 else -PI * 0.5, 0.7)


## A square castle-kit tower: base, a floor with windows, and a pointed roof.
func _tower(f: String, local: Vector3, s: float) -> void:
	_prop(f, "castle/tower-square-base.glb", local, 0.0, s, true)
	_prop(f, "castle/tower-square-mid-windows.glb", local + Vector3(0, 1.01 * s, 0), 0.0, s)
	_prop(f, "castle/tower-square-top-roof.glb", local + Vector3(0, 2.02 * s, 0), 0.0, s)


func _cannon(id: String, local: Vector3) -> void:
	cannons[id] = _cannon_model("fort", local)


func _cannon_model(f: String, local: Vector3) -> Node3D:
	var root := Node3D.new()
	root.set_meta("keep", true)
	floors[f].add_child(root)
	root.global_position = ORIGIN[f] + local
	var iron := _mat(Color(0.18, 0.18, 0.2), 0.4, 0.8)
	var wood := Perf.surface("planks", Color(0.5, 0.36, 0.22), 0.8)
	var carriage := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.4, 0.6, 2.0)
	carriage.mesh = cm
	carriage.material_override = wood
	carriage.position.y = 0.45
	root.add_child(carriage)
	var barrel := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.26
	bm.bottom_radius = 0.36
	bm.height = 2.4
	barrel.mesh = bm
	barrel.material_override = iron
	barrel.position = Vector3(0, 1.0, 0.3)
	barrel.rotation.x = PI * 0.5 - 0.25
	root.add_child(barrel)
	for side in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.45
		wm.bottom_radius = 0.45
		wm.height = 0.15
		w.mesh = wm
		w.material_override = wood
		w.position = Vector3(side * 0.78, 0.45, 0)
		w.rotation.z = PI * 0.5
		root.add_child(w)
	var sb := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 1.4, 2.2)
	col.shape = sh
	col.position.y = 0.7
	sb.add_child(col)
	root.add_child(sb)
	return root


# ---------- smoke test (SOFO_LEVEL=chapter3 SOFO_CHTEST=<folder>) ----------

func run_test(folder: String) -> void:
	var shot := func(name: String) -> void:
		main._save_shot("%s/%s.png" % [folder, name])
		print("C3 shot ", name, " area=", cur_floor, " stage=", stage, " obj=", main.hud.objective)
	var wait := func(secs: float) -> void:
		await get_tree().create_timer(secs).timeout
	var kill_all := func(f: String) -> void:
		for e in _area_enemies(f):
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(3.0)
	shot.call("01_deck")
	await _test_use("maressa")
	await wait.call(4.0)
	shot.call("02_maressa")
	await wait.call(29.0)
	print("C3 stage=", stage, " team=", team_i)
	shot.call("03_rocks")
	print("C3 rocks unaware=", _area_enemies("rocks").filter(func(e): return e.unaware).size(), "/", _area_enemies("rocks").size())
	await _test_job("bruno", "cage")
	print("C3 cage locked ok=", not jobs.get("cage", false))
	await _test_job("hedwig", "lighthouse")
	# spotted by a guard standing still
	var g = null
	for e in _area_enemies("rocks"):
		if e.unaware and e.patrol.is_empty() and e != nibs:
			g = e
			break
	if g:
		main.player.global_position = g.global_position + g._forward() * 3.5
		await wait.call(1.2)
		print("C3 spot sus=%.2f warnings=%d" % [g.suspicion, warnings.size()])
		await wait.call(4.0)
		print("C3 spotted loud=", loud["rocks"])
	kill_all.call("rocks")
	await wait.call(1.0)
	print("C3 keys dropped=", keys_dropped, " quiet again=", not loud["rocks"])
	await _test_use("keys")
	for id in ["cage_1", "cage_2", "cage_3", "cage"]:
		await _test_job("bruno", id)
	await _test_job("waddle", "chain")
	await wait.call(1.5)
	shot.call("04_admiral_free")
	main.player.global_position = ORIGIN["rocks"] + Vector3(0, 0.1, 17.5)
	await wait.call(1.0)
	print("C3 scouts=", team_status(0), " freed=", freed)
	# muscle on the beach
	switch_team(1)
	await wait.call(4.0)
	shot.call("05_beach")
	print("C3 fort wave=", fort_wave, " enemies=", _area_enemies("fort").size())
	await _test_use("flag")
	print("C3 flag locked ok=", not jobs.get("flag", false))
	for c in ["cannon_a", "cannon_b", "cannon_c"]:
		kill_all.call("fort")
		await _test_use(c)
	await wait.call(1.0)
	kill_all.call("fort")
	shot.call("06_cannons_down")
	print("C3 muscle=", team_status(1))
	# the crew's raids
	switch_team(2)
	for k in 16:
		await wait.call(3.0)
		if k == 2:
			shot.call("07_raid")
		kill_all.call("ship")
		if jobs.get("raids"):
			break
	print("C3 raids=", raid, " done=", jobs.get("raids", false))
	await _test_job("rocket", "repair")
	await _test_job("paddington", "fire")
	await wait.call(1.0)
	shot.call("08_shell")
	await wait.call(4.0)
	print("C3 gate_open=", gate_open, " team=", team_i)
	shot.call("09_gate_down")
	# storm the courtyard
	main.player.global_position = ORIGIN["fort"] + Vector3(0, 0.1, -24)
	await wait.call(2.0)
	print("C3 courtyard=", courtyard_on, " enemies=", _area_enemies("fort").size())
	shot.call("10_courtyard")
	for k in 3:
		kill_all.call("fort")
		await wait.call(1.0)
	print("C3 grubb down=", grubb_down)
	for k in 3:
		kill_all.call("fort")
		await _test_use("flag")
		if jobs.get("flag"):
			break
	await wait.call(7.0)
	print("C3 stage=", stage, " toys=", main.toys.size(), " sailors=", sailors.size())
	shot.call("11_boarders")
	for k in 5:
		await wait.call(2.5)
		kill_all.call("ship")
	await wait.call(4.0)
	shot.call("12_fleet")
	print("C3 done stage=", stage, " unlocked=", FX.unlocked("chapter3"), " kills=", main.kills)
	get_tree().quit()
