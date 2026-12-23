extends "res://scripts/chapter_base.gd"
## Chapter 4: the Fall of Moonlit Palace. One big set piece on the Glenwood peninsula.
## SOFOSTAP is home after the Balaria deal. Tinselnee comes back, following the Glenwood page
## of General Rivett's timetable, and this time they haven't come to capture anything: they've
## brought trebuchets to knock Moonlit Palace down. The palace falls whatever you do (the story
## says so). The chapter is about what you save and making Tinselnee pay for it.
## One peninsula, everything in sight of everything else: the palace in the middle, Glenwood
## Village and the Inlet of Angora to the west, Tinselnee's siege ridge to the east, the forest
## to the south. Every trebuchet hit knocks a piece off the palace, and you can watch it fall
## from anywhere. Wrecking trebuchets slows that down.
##   PALACE (Ellen, Little Bright, Sophie, Bruno)  get the little ones and the Moonlit Archives
##            down to the cellar, heal the wounded home guard (they get up and fight), then
##            everyone out through the cellar tunnel to the forest
##   RIDGE  (Sheepy, Rudolph, Thor, Hedwig)        Hedwig spots the loaded trebuchets from the
##            old oak, the crews go down quietly, Thor, Rudolph and Sheepy wreck one each, then
##            tear down the Tinselnee standard and beat the camp that wakes up
##   INLET  (William, Snorlax, Chockles, Vanilia, Paddington)  hold the beach below the village
##            against the landing barges; Paddington calls Balaria's fleet for the last wave
## Then the Demolisher, a clockwork wrecking engine, climbs the road to the palace gate with the
## whole Tinselnee army behind it. Take it apart (legs, swing arm, boiler) while its wrecking
## ball swings, beat Demolition-Major Brask, and hold the field while the palace comes down.
## Then Moonlit builds it again.
## Nothing can fail for good: knocked-out toys get back up, and the palace was always going to fall.

const TEAMS := [
	{"id": "palace", "name": "PALACE", "floor": "palace", "toys": ["ellen", "littlebright", "sophie", "bruno"], "col": Color(0.6, 0.7, 1.0), "yaw": 0.0},
	{"id": "ridge", "name": "RIDGE", "floor": "ridge", "toys": ["sheepy", "rudolph", "thor", "hedwig"], "col": Color(1.0, 0.85, 0.4), "yaw": -PI * 0.25},
	{"id": "inlet", "name": "INLET", "floor": "inlet", "toys": ["william", "snorlax", "chockles", "vanilia", "paddington"], "col": Color(0.56, 0.9, 0.8), "yaw": PI * 0.5},
]
## The palace in the middle, the inlet and village to the west, the siege ridge to the east.
const ORIGIN := {"palace": Vector3(0, 0, 0), "inlet": Vector3(-80, 0, 10), "ridge": Vector3(85, 0, -15)}
const FLOOR_NAMES := {"palace": "MOONLIT PALACE", "inlet": "THE INLET OF ANGORA", "ridge": "THE SIEGE RIDGE"}
const TIN := Color(0.62, 0.65, 0.72)  # Tinselnee silver
const MOON := Color(0.3, 0.36, 0.78)  # Moonlit blue
const GOLD := Color(1.0, 0.82, 0.35)
const LITTLE := [
	{"id": "miffy", "name": "MIFFY", "col": Color(0.98, 0.98, 0.96), "ears": "long", "at": Vector3(-11, 0, -3)},
	{"id": "cottonmomo", "name": "COTTONMOMO", "col": Color(1.0, 0.8, 0.86), "ears": "round", "at": Vector3(-12.5, 0, 1)},
	{"id": "maguro", "name": "MAGURO", "col": Color(0.45, 0.6, 0.85), "ears": "none", "at": Vector3(-11, 0, 5)},
	{"id": "marble", "name": "MARBLE", "col": Color(0.75, 0.72, 0.7), "ears": "pointy", "at": Vector3(-12.5, 0, 9)},
	{"id": "mannie", "name": "MANNIE", "col": Color(0.95, 0.85, 0.6), "ears": "floppy", "at": Vector3(-9, 0, 11)},
]
## Pieces of the palace in the order the trebuchets knock them down. The last two only fall in
## the finale.
const PIECES := ["ne_tower", "east_wall", "nw_tower", "spire_e", "hall_roof", "spire_w", "gate", "keep"]
const BEFORE_FINALE := 6  # how many pieces the trebuchets can take before the finale
const BRASK_PHASES := 5  # Brask's shield comes back this many times, each time with more sappers

var sun: DirectionalLight3D
var water_mats: Array = []
var pieces := {}  # id -> {node, home (Transform3D), down, block (StaticBody3D or null), at}
var fallen := 0
var clock := 0.0  # fills to 1.0, then the next piece falls
var trebs := {}  # id -> {node, wreck, crew: Array, down}
var littles := {}  # spot id -> plush node
var saved_little := 0
var chests := {}  # spot id -> node
var saved_books := 0
var wounded := {}  # spot id -> lying plush
var healed := 0
var cellar_door: Node3D
var standard: Node3D
var camp_wave := 0
var barges: Array = []
var fleet: Array = []
var inlet_wave := 0
var inlet_break := 6.0
var landing := false  # barges on their way in: the wave isn't over just because nobody's ashore yet
var strafe_t := 8.0
var crowd: MultiMeshInstance3D
var engine: Node3D
var eng_parts := {}  # "legs_l", "legs_r", "arm", "boiler" -> Node3D
var eng_on := false
var ball_t := 5.0
var ball_arm: Node3D
var brask = null
var brask_down := false
var brask_shield: MeshInstance3D
var brask_phase := 0
var sappers: Array = []
var assault_t := 0.0
var finale_wave := 0
var guards: Array = []  # home guard allies
var thistle = null
var fight_test := false  # tests: bots really fight the finale instead of knocking everyone out


func _init() -> void:
	origin = ORIGIN
	floor_names = FLOOR_NAMES
	one_map = true
	ambience = "amb_field"
	assault_jobs = ["palace_out", "ridge_out", "inlet_held"]
	cur_floor = "palace"


# ---------- setup ----------

func build() -> void:
	Perf.pbr = true  # real texture sets (tools/make_pbr.py) on every surface
	Perf.lite = main.lite
	Perf.dry = true  # a sunny day: dry stone
	_build_env()
	_make_areas()
	_build_land()
	_build_palace()
	_build_courtyard()
	_build_village()
	_build_inlet()
	_build_ridge()
	_clutter()
	# only three lamps on the whole map, so big merge cells are fine: far fewer draw calls
	nature_start(sun)
	for f in floors:
		Perf.merge_static(floors[f], 64.0)
	nature_grow(Rect2(-120, -90, 250, 200), floors.values())
	_make_fade()
	# everyone's home: they start together in the courtyard
	var order := ["ellen", "littlebright", "sophie", "bruno", "sheepy", "rudolph", "thor", "hedwig", "william", "snorlax", "chockles", "vanilia", "paddington"]
	for i in order.size():
		var p := Vector3((i % 5) * 1.5 - 3.0, 0.1, 9.0 + (i / 5) * 1.6)
		var t = main._add_toy(order[i], p)
		t.reparent(floors["palace"])
		everyone.append(t)
	main.toys = everyone.slice(0, 4)
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": d["floor"], "idx": 0})
	_show_floor("palace")


func start() -> void:
	main.hud.mission = self
	main.camera_rig.yaw = 0.0  # facing the palace keep
	main.camera_rig.cam.far = 420.0
	main.hud.show_banner("CHAPTER 4", "Glenwood · the fall of Moonlit Palace", 3.5)
	_objective("Meet Dragon on the palace steps")
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Home at last. Balaria's on our side, Quincer's safe. Everyone to the steps, I've got news.", 4.5)
	radio("SOPHIE", "Little Bright, look! I've learned how to do a proper bandage!", 3.5)
	radio("LITTLE BRIGHT", "Lovely, Sophie. Let's hope nobody needs one today.", 3.5)


func _process(delta: float) -> void:
	_radio_tick(delta)
	for m in water_mats:
		(m as StandardMaterial3D).uv1_offset += Vector3(delta * 0.008, delta * 0.014, 0)
	var p = main.player
	if p == null:
		return
	match stage:
		"infiltrate":
			brawl = cur_floor != "ridge" or loud.get("ridge", false)
			_warnings_tick(delta)
			_loud_tick()
			_clock_tick(delta)
			_palace_tick()
			_ridge_tick()
			if cur_floor == "inlet":
				_inlet_tick(delta)
			_dragon_tick(delta, "inlet")
		"assault":
			brawl = true
			_assault_tick(delta)
			_dragon_tick(delta, "palace")
	_prompt_tick(delta)


## The ridge team starts hidden behind the hedge at the foot of the ridge.
func in_lobby(t) -> bool:
	var l: Vector3 = t.global_position - ORIGIN["ridge"]
	return absf(l.x + 24.0) < 3.2 and absf(l.z - 16.0) < 3.2


func intensity() -> float:
	if stage == "assault" or stage == "fall":
		return 1.0
	if stage == "infiltrate":
		if cur_floor == "ridge" and not loud.get("ridge", false):
			return _worry("ridge")
		return 1.0 if not _area_enemies(cur_floor).is_empty() else 0.45
	return 0.12


func team_status(i: int) -> String:
	if stage == "assault":
		if brask_down:
			return "Hold the field!"
		if brask != null:
			return "Beat Demolition-Major Brask!"
		return "Take the Demolisher apart!"
	if stage == "fall" or stage == "done":
		return "Done ✓"
	match teams[i]["def"]["id"]:
		"palace":
			if saved_little < LITTLE.size():
				return "Get the little ones to the cellar (%d/%d)" % [saved_little, LITTLE.size()]
			if healed < 4:
				return "Little Bright or Sophie: heal the home guard (%d/4)" % healed
			if saved_books < 3:
				return "Save the Moonlit Archives (%d/3)" % saved_books
			if not jobs.get("palace_out"):
				return "Everyone out through the cellar!"
			return "Palace team out ✓"
		"ridge":
			if not jobs.get("perch"):
				return "Hedwig: spot the trebuchets from the old oak"
			var n := _trebs_down()
			if n < 3:
				return "Wreck the trebuchets (%d/3)" % n
			if not jobs.get("standard"):
				return "Tear down the Tinselnee standard"
			if not jobs.get("ridge_out"):
				return "Beat the camp!"
			return "Ridge taken ✓"
		"inlet":
			if inlet_wave < 2 or (inlet_wave == 2 and not _area_enemies("inlet").is_empty()):
				return "Hold the beach! Barge %d/3" % maxi(inlet_wave, 1)
			if not jobs.get("balaria"):
				return "Paddington: call Balaria's fleet from the jetty"
			if not jobs.get("inlet_held"):
				return "Hold the beach! Barge 3/3"
			return "Beach held ✓"
	return ""


func _locked_reason(id: String) -> String:
	if id.begins_with("treb_"):
		if not jobs.get("perch"):
			return "Locked: Hedwig needs to spot which ones are loaded"
		return "Locked: deal with the crew first"
	match id:
		"standard":
			return "Locked: wreck all three trebuchets first"
		"cellar":
			return "Locked: save the little ones, the wounded and the Archives first"
		"balaria":
			return "Locked: hold off the first two barges"
	if id.begins_with("heal_"):
		return "Only Little Bright or Sophie can do this"
	return "Not yet"


## Tinselnee's colours: silver skin, a silver badge, a steel helmet on the rank and file.
func _dress(e) -> void:
	if e.skin:
		e.skin.albedo_color = TIN.darkened(0.08 * e.rank)
	var body: Node3D = e.model.get_meta("body")
	var badge := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.05
	bm.height = 0.05
	badge.mesh = bm
	badge.material_override = _glow(Color(0.9, 0.93, 1.0), 2.0)
	badge.position = Vector3(0, 0.5, -0.255)
	body.add_child(badge)
	if e.rank <= 1:
		var helm := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.2
		hm.height = 0.2
		hm.is_hemisphere = true
		helm.mesh = hm
		helm.material_override = _mat(Color(0.7, 0.72, 0.78), 0.35, 0.8)
		helm.position = Vector3(0, 0.86, 0)
		body.add_child(helm)


func _reinforcement(f: String, i: int) -> void:
	var at: Vector3 = stairs[f] + Vector3((i % 3) * 1.4 - 1.4, 0, (i / 3) * 1.4)
	_soldier(f, 0, at, "ranged" if i % 4 == 3 else "melee", TIN)


# ---------- the story ----------

func _attack_begins() -> void:
	radio("DRAGON", "Right. Tinselnee has gone quiet since Quincer, and Edith found a Glenwood page in Rivett's timetable, so...", 4.5, true)
	await get_tree().create_timer(3.0).timeout
	# the first shell
	_collapse("ne_tower")
	radio("BRUNO", "INCOMING! Off the ridge, east side! Trebuchets!", 3.0, true)
	await get_tree().create_timer(2.5).timeout
	radio("PADDINGTON", "Barges in the Inlet of Angora! Silver flags. They're landing below the village!", 4.0)
	radio("DRAGON", "They're not here to take the palace. They're here to knock it down. Teams, NOW.", 4.0)
	radio("ELLEN", "Palace team: the little ones, the wounded and the Archives come first. Everyone else, make them pay.", 4.5)
	await get_tree().create_timer(9.0).timeout
	await _fade(true)
	_to_posts()
	stage = "infiltrate"
	main.camera_rig.yaw = 0.0
	switch_team(0)
	await _fade(false)
	# Tinselnee scouts come over the broken corner of the wall
	for i in 4:
		_soldier("palace", 0, ORIGIN["palace"] + Vector3(12.0 - i * 1.2, 0, -10.0 + i), "melee", TIN)
	radio("ELLEN", "Scouts in the courtyard! Keep them away from the little ones!", 3.5, true)
	main.hud.show_hint("Tabs switch teams · every trebuchet you wreck slows the palace falling")


## Each team to its post. Teams you're not playing wait there until you switch to them.
func _to_posts() -> void:
	for tm in teams:
		var f: String = tm["floor"]
		var k := 0
		for t in tm["toys"]:
			t.reparent(floors[f])
			var st := Vector3((k - 1.5) * 1.3, 0.1, 6.0)
			if f == "ridge":
				st = Vector3(-24.0 + (k % 2) * 1.3 - 0.6, 0.1, 15.0 + (k / 2) * 1.4)
			elif f == "inlet":
				st = Vector3(-6.0, 0.1, (k - 2) * 1.6)
			t.global_position = ORIGIN[f] + st
			t.velocity = Vector3.ZERO
			t.face_yaw = 0.0 if f == "ridge" else (PI * 0.5 if f == "inlet" else 0.0)
			t.ai_post = t.global_position if f == "inlet" else null
			k += 1


# ---------- the trebuchet clock: the palace falls a piece at a time ----------

func _trebs_down() -> int:
	var n := 0
	for id in trebs:
		if trebs[id]["down"]:
			n += 1
	return n


func _clock_tick(delta: float) -> void:
	var up := 3 - _trebs_down()
	if up <= 0 or fallen >= BEFORE_FINALE:
		return
	clock += delta * up / 3.0 / 45.0  # all three standing: a piece every 45 s
	if clock < 1.0:
		return
	clock = 0.0
	# the trebuchets swing (a stone flies over), then a piece of the palace comes down
	for id in trebs:
		if not trebs[id]["down"]:
			_throw_stone(trebs[id]["node"])
			break
	await get_tree().create_timer(1.8).timeout
	for id in PIECES:
		if not pieces[id]["down"]:
			_collapse(id)
			break


func _throw_stone(from: Node3D) -> void:
	var stone := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 1.2
	stone.mesh = sm
	stone.material_override = _mat(Color(0.5, 0.48, 0.45))
	floors["ridge"].add_child(stone)
	var a: Vector3 = from.global_position + Vector3(0, 6, 0)
	var b := ORIGIN["palace"] + Vector3(randf_range(-10, 10), 10, randf_range(-14, 0))
	var tw := create_tween()
	tw.tween_method(func(k: float): stone.global_position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 30.0, 0), 0.0, 1.0, 1.7)
	tw.tween_callback(stone.queue_free)
	SFX.at("el_dust", from.global_position, -4.0)


## Knock a piece of the palace down: it sinks and tips in a cloud of dust, rubble is left,
## and its wall stops blocking the way (soldiers come in through the gap).
func _collapse(id: String) -> void:
	var pc: Dictionary = pieces[id]
	if pc["down"]:
		return
	pc["down"] = true
	fallen += 1
	var n: Node3D = pc["node"]
	var at: Vector3 = pc["at"]
	if pc["block"] != null:
		(pc["block"] as Node).queue_free()
		pc["block"] = null
	FX.shake(0.8 if cur_floor == "palace" else 0.25)
	SFX.at("el_dust", at, 2.0, 0.05, true)
	for k in 5:
		FX.burst(at + Vector3(randf_range(-3, 3), randf_range(1, 6), randf_range(-3, 3)), "dust", k == 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "position:y", n.position.y - pc["drop"], 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "rotation:z", randf_range(-0.25, 0.25), 1.6)
	tw.tween_property(n, "rotation:x", randf_range(-0.15, 0.15), 1.6)
	# a heap of rubble where it stood
	var heap := Node3D.new()
	heap.name = "Rubble_" + id
	floors["palace"].add_child(heap)
	heap.global_position = at
	heap.set_meta("keep", true)
	var stone := Perf.surface("rock", Color(0.78, 0.76, 0.72), 0.95)
	for k in 7:
		var r := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(randf_range(0.6, 1.6), randf_range(0.4, 1.0), randf_range(0.6, 1.6))
		r.mesh = b
		r.material_override = stone
		heap.add_child(r)
		r.position = Vector3(randf_range(-2.5, 2.5), 0.25, randf_range(-2.5, 2.5))
		r.rotation = Vector3(randf() * 0.6, randf() * TAU, randf() * 0.6)
	pc["heap"] = heap
	if stage == "infiltrate":
		main.hud.show_banner("THE PALACE IS HIT", "%d of %d pieces down" % [fallen, PIECES.size()], 2.0)
		var lines := [["BRUNO", "There goes the east tower. I used to sit up there."], ["ELLEN", "The east wall's down! They'll come through the gap!"],
			["SOPHIE", "The west tower! Nobody's hurt. I think. I'll check."], ["LITTLE BRIGHT", "Keep going, everyone. Stones can be put back."],
			["BRUNO", "The great hall roof. That was a good roof."], ["ELLEN", "Wreck those trebuchets, ridge team! Please!"]]
		var l: Array = lines[clampi(fallen - 1, 0, lines.size() - 1)]
		radio(l[0], l[1], 3.5)
		# raiders come in over the rubble
		if fallen >= 2:
			for i in 2 + mini(fallen, 3):
				_soldier("palace", 0 if i < 3 else 1, ORIGIN["palace"] + Vector3(14.0, 0, -6.0 + i * 1.4), "melee", TIN)


# ---------- the palace team ----------

func _palace_tick() -> void:
	pass


func _do_little(id: String) -> void:
	jobs[id] = true
	var n: Node3D = littles[id]
	saved_little += 1
	var name: String = ""
	for d in LITTLE:
		if "little_" + d["id"] == id:
			name = d["name"]
	var tw := create_tween()
	tw.tween_property(n, "global_position", cellar_door.global_position + Vector3(0, 0, 1.0), 1.2)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(n.hide)
	radio("GOLDIE", ["Got %s! Into the cellar, sweetie." % name, "%s's safe with us." % name, "Down you go, %s. Eevee's got snacks." % name][saved_little % 3], 3.0, true)
	if saved_little == LITTLE.size():
		radio("EEVEE", "That's all five! Goldie and I will take them through the tunnel to the forest.", 4.0)
	_refresh_objective()


func _do_heal(id: String) -> void:
	jobs[id] = true
	var n: Node3D = wounded[id]
	healed += 1
	FX.burst(n.global_position + Vector3(0, 0.5, 0), "magic", true)
	n.hide()
	var g = _ally("guard", "palace", n.global_position + Vector3(0, 0.1, 0))
	guards.append(g)
	radio("HOME GUARD", ["Back on my feet! Thank you!", "I'm all right now. Let me at them!", "Good as new. Glenwood, with me!", "Ow. Better. Thanks, doc!"][healed % 4], 3.0, true)
	if healed == 4:
		radio("SOPHIE", "All four patched up! Little Bright, did you see? Proper bandages!", 4.0)
	_refresh_objective()


func _do_books(id: String) -> void:
	jobs[id] = true
	var n: Node3D = chests[id]
	saved_books += 1
	var tw := create_tween()
	tw.tween_property(n, "global_position", cellar_door.global_position + Vector3(0.8, 0, 1.0), 1.0)
	tw.tween_callback(n.hide)
	radio("BRUNO", ["The Archives' first chest. Every story we've got is in here.", "Second chest. Mind the corners.", "Last one! The Archives are safe."][saved_books - 1], 3.5, true)
	_refresh_objective()


func _do_cellar() -> void:
	await _fade(true)
	var k := 0
	for t in teams[0]["toys"]:
		t.global_position = ORIGIN["palace"] + Vector3((k - 1.5) * 1.3, 0.1, 50.0)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		if t.is_down():
			t.revive(0.6)
		k += 1
	for g in guards:
		g.global_position = ORIGIN["palace"] + Vector3(randf_range(-4, 4), 0.1, 52.0)
	jobs["palace_out"] = true
	main.camera_rig.yaw = 0.0
	await _fade(false)
	radio("EEVEE", "Out in the forest! Every little one is here, and the Archives too.", 4.0, true)
	radio("ELLEN", "Palace team out. Look at it from here... Come on. We're not done.", 4.0)
	_refresh_objective()
	_check_assault()


# ---------- the ridge team ----------

func _ridge_tick() -> void:
	if jobs.get("standard") and not jobs.get("ridge_out"):
		if camp_wave == 1 and _area_enemies("ridge").is_empty():
			camp_wave = 2
			radio("PEWTER", "Sergeant Pewter, Tinselnee Engineers! You broke my trebuchets! Do you know how long they take to wind?", 4.5, true)
			main.hud.show_banner("SERGEANT PEWTER", "The engineers' sergeant", 2.5)
			for i in 6:
				_soldier("ridge", 0 if i < 4 else 1, stairs["ridge"] + Vector3((i % 3) * 1.5, 0, (i / 3) * 1.5), "shield" if i == 2 else "melee", TIN)
			_named(_soldier("ridge", 2, stairs["ridge"] + Vector3(0, 0, -2), "melee", TIN), "SERGEANT PEWTER")
		elif camp_wave == 2 and _area_enemies("ridge").is_empty():
			camp_wave = 3
			jobs["ridge_out"] = true
			radio("SHEEPY", "Ridge is ours. No more stones on the palace from up here!", 3.5, true)
			_refresh_objective()
			_check_assault()


func _crew_alive(id: String) -> bool:
	for e in trebs[id]["crew"]:
		if is_instance_valid(e) and e.is_alive():
			return true
	return false


func _do_perch() -> void:
	jobs["perch"] = true
	marked = true
	for e in _area_enemies("ridge"):
		e.set_marked(true)
	radio("HEDWIG", "Three trebuchets, all loaded. Three crew on each. Marked them for you. Don't get seen.", 4.5, true)
	radio("THOR", "The big one's mine. I'll bring the weather.", 3.0)
	_refresh_objective()


func _do_treb(id: String) -> void:
	jobs[id] = true
	var t: Dictionary = trebs[id]
	t["down"] = true
	var at: Vector3 = (t["node"] as Node3D).global_position
	match id:
		"treb_a":
			MFX.bolt(at + Vector3(0, 14, 0), at + Vector3(0, 3, 0), Color(0.7, 0.9, 1.0))
			MFX.bolt(at + Vector3(2, 14, 1), at + Vector3(0.5, 2, 0), Color(1, 1, 1))
			radio("THOR", "FOR MOONLIT! ...That's the first one fried.", 3.0, true)
		"treb_b":
			radio("RUDOLPH", "Charges set... and... BOOM! Hoo hoo!", 3.0, true)
		"treb_c":
			radio("SHEEPY", "Ropes cut. That arm's not throwing anything ever again.", 3.0, true)
	FX.burst(at + Vector3(0, 2, 0), "fire", true)
	FX.burst(at + Vector3(1, 3, -1), "dust", true)
	SFX.at("el_fire", at)
	(t["node"] as Node3D).hide()
	(t["wreck"] as Node3D).show()
	var n := _trebs_down()
	if n == 3:
		radio("ELLEN", "That's all three! The palace can breathe! Tear their flag down, ridge team!", 4.0)
	else:
		radio("PADDINGTON", "That's one less stone coming at the palace. %d to go." % (3 - n), 3.0)
	_refresh_objective()


func _do_standard() -> void:
	jobs["standard"] = true
	FX.burst(standard.global_position + Vector3(0, 3, 0), "dust", true)
	var tw := create_tween()
	tw.tween_property(standard, "rotation:z", 1.5, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_area_alarm("ridge")
	camp_wave = 1
	for i in 6:
		_soldier("ridge", 0, stairs["ridge"] + Vector3((i % 3) * 1.5, 0, (i / 3) * 1.5), "ranged" if i == 5 else "melee", TIN)
	radio("RUDOLPH", "Flag's down! And... the whole camp's awake. Ho ho. Good.", 3.5, true)
	_refresh_objective()


# ---------- the inlet team ----------

func _inlet_tick(delta: float) -> void:
	if jobs.get("inlet_held") or landing:
		return
	if not _area_enemies("inlet").is_empty():
		return
	if inlet_wave == 2 and not jobs.get("balaria"):
		return  # waiting for Paddington's call
	if inlet_wave >= 3:
		jobs["inlet_held"] = true
		radio("WILLIAM", "Beach held. Not one of them got up to the village.", 3.5, true)
		radio("CHOCKLES", "That was fun! Is it lunch?", 2.5)
		_refresh_objective()
		_check_assault()
		return
	inlet_break -= delta
	if inlet_break > 0.0:
		return
	inlet_break = 5.0
	inlet_wave += 1
	_land_barges(inlet_wave)


## Two barges slide in, drop their ramps and the soldiers charge up the beach.
func _land_barges(w: int) -> void:
	landing = true
	main.hud.show_banner("BARGE %d" % w, "Hold the beach", 2.0)
	if w == 1:
		radio("WILLIAM", "Here they come. Chockles, Snorlax, front. Vanilia, carrots on the ramps.", 4.0, true)
	elif w == 2:
		radio("CAPTAIN BRONZEWICK", "Captain Bronzewick! Up the beach, lads, and mind the large moose!", 4.0, true)
	for b in 2:
		var barge: Node3D = barges[b]
		var z := -8.0 + b * 16.0
		barge.position = Vector3(-70, -0.2, z)
		barge.show()
		var tw := create_tween()
		tw.tween_property(barge, "position:x", -31.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(3.0).timeout
	if w == 3:
		# Balaria's fleet shells the barges as they land
		for b in barges:
			FX.burst((b as Node3D).global_position + Vector3(0, 1.5, 0), "fire", true)
		FX.shake(0.5)
	var n := 8 if w == 1 else 10
	for i in n:
		var side := i % 2
		var at := ORIGIN["inlet"] + Vector3(-27.0 + (i / 4) * 1.4, 0, -8.0 + side * 16.0 + ((i / 2) % 2) * 1.4 - 0.7)
		var kind := "melee"
		if w >= 2 and i % 5 == 2:
			kind = "shield"
		elif i % 4 == 3:
			kind = "ranged"
		var e = _soldier("inlet", 1 if (w >= 2 and i % 6 == 0) else 0, at, kind, Color(0.75, 0.9, 1.0))
		if w == 3:
			e.take_hit(20.0, 30.0, Vector3(1, 3, 0), true, {"quiet": true})  # rattled by the shelling
	if w == 2:
		_named(_soldier("inlet", 2, ORIGIN["inlet"] + Vector3(-26, 0, 0), "melee", TIN), "CAPTAIN BRONZEWICK")
	landing = false
	for b in barges:
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(b, "position:x", -75.0, 4.0)


func _do_balaria() -> void:
	jobs["balaria"] = true
	radio("PADDINGTON", "Paddington to Tide-Queen Maressa. Glenwood's under attack. We could use that fleet.", 4.5, true)
	radio("MARESSA", "Already on our way. We heard the noise from the bottom of the sea.", 4.0)
	for s in fleet:
		var tw := create_tween()
		tw.tween_interval(fleet.find(s) * 0.4)
		tw.tween_property(s, "position:y", -0.3, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	FX.big_moment(Color(0.4, 0.75, 1.0))
	inlet_break = 4.0
	_refresh_objective()


## Dragon dives and breathes fire on a cluster of soldiers in an area. A ring shows where.
func _dragon_tick(delta: float, f: String) -> void:
	if cur_floor != f:
		return
	strafe_t -= delta
	if strafe_t > 0.0:
		return
	strafe_t = 10.0
	var foes := _area_enemies(f)
	if foes.size() < 4:
		return
	var at: Vector3 = foes[randi() % foes.size()].global_position
	at.y = 0.05
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 2.95
	ring.mesh = tm
	ring.material_override = _glow(Color(1.0, 0.5, 0.15), 2.5)
	floors[f].add_child(ring)
	ring.global_position = at
	if randf() < 0.4:
		radio("DRAGON", ["Mind your tails!", "Coming through!", "That's MY palace you're throwing rocks at!"][randi() % 3], 2.5)
	await get_tree().create_timer(1.3).timeout
	if not is_instance_valid(ring):
		return
	ring.queue_free()
	for k in 3:
		FX.burst(at + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-1.5, 1.5)), "fire", k == 0)
	SFX.at("el_fire", at)
	FX.shake(0.4)
	for e in _area_enemies(f):
		if e == brask:
			continue
		var d: Vector3 = e.global_position - at
		d.y = 0.0
		if d.length() < 3.0:
			e.take_hit(55.0, 40.0, d.normalized() * 7.0 + Vector3(0, 4, 0), true)


# ---------- the finale: the Demolisher ----------

func _start_assault() -> void:
	stage = "assault"
	await get_tree().create_timer(1.5).timeout
	radio("HEDWIG", "Something big on the south road. Very big. With a ball on a chain.", 4.0, true)
	radio("DRAGON", "Everyone to the palace gate. All of you. Now.", 3.5)
	main.hud.show_banner("THE DEMOLISHER", "Everyone to the palace gate", 3.0)
	FX.big_moment(Color(1.0, 0.5, 0.3))
	await _fade(true)
	for f in ["ridge", "inlet", "palace"]:
		for e in _area_enemies(f):
			e.queue_free()
	var k := 0
	for t in everyone:
		t.reparent(floors["palace"])
		if t.is_down():
			t.revive(0.8)
		t.global_position = ORIGIN["palace"] + Vector3((k % 7) * 1.6 - 4.8, 0.1, 22.0 + (k / 7) * 1.5)
		t.velocity = Vector3.ZERO
		t.face_yaw = PI
		t.ai_post = null
		k += 1
	for i in guards.size():
		guards[i].reparent(floors["palace"])
		guards[i].global_position = ORIGIN["palace"] + Vector3(-8.0 + i * 1.6, 0.1, 26.0)
	thistle = _named(_ally("guard", "palace", ORIGIN["palace"] + Vector3(0, 0.1, 25.0)), "GENERAL THISTLE", Color(0.75, 0.8, 1.0))
	guards.append(thistle)
	# the whole Tinselnee army waits down the road behind its engine
	crowd.reparent(floors["palace"])
	crowd.global_transform = Transform3D(Basis(), ORIGIN["palace"] + Vector3(0, 0, 92))
	team_i = -1
	_show_floor("palace")
	main.toys = everyone
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(0)
	main.camera_rig.yaw = PI
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_objective("Take the Demolisher apart!")
	engine.position = Vector3(0, 0, 70)
	engine.show()
	eng_on = true
	for id in ["eng_legs_l", "eng_legs_r", "eng_arm", "eng_boiler"]:
		_rearm(id)
	await _fade(false)
	radio("THISTLE", "General Mabel Thistle, Glenwood home guard. Nobody knocks on my palace like that. Shall we, dears?", 5.0)
	radio("BRASK", "Demolition-Major Brask! This is a scheduled demolition! Please stand clear of the palace!", 4.5)
	radio("ELLEN", "Legs first, then the arm, then that glowing boiler. Red ring means MOVE.", 4.0)
	finale_wave = 1
	for i in 10:
		_finale_soldier(i)


func _finale_soldier(i: int):
	var at := ORIGIN["palace"] + Vector3((i % 5) * 2.0 - 4.0, 0, 46.0 + (i / 5) * 1.6)
	var kind := "melee"
	if i % 5 == 4:
		kind = "ranged"
	elif i % 7 == 3:
		kind = "shield"
	return _soldier("palace", 1 if i % 6 == 5 else 0, at, kind, TIN)


func _assault_tick(delta: float) -> void:
	assault_t += delta
	if eng_on:
		_engine_tick(delta)
	_brask_tick()
	# the army keeps feeding soldiers up the road until Brask is beaten
	if not brask_down and _area_enemies("palace").size() < 6 and fmod(assault_t, 12.0) < delta:
		for i in 6:
			_finale_soldier(i + finale_wave)
		finale_wave += 1
	if brask_down and stage == "assault" and _area_enemies("palace").is_empty():
		_fall()


func _rearm(id: String) -> void:
	for s in spots:
		if s["id"] == id:
			s["finished"] = false
			(s["label"] as Label3D).visible = true


func _engine_tick(delta: float) -> void:
	var walking: bool = eng_parts["legs_l"].visible and eng_parts["legs_r"].visible
	if walking and engine.position.z > 34.0:
		engine.position.z = maxf(engine.position.z - delta * 1.0, 34.0)
		engine.rotation.z = sin(assault_t * 3.0) * 0.03
	if walking and engine.position.z <= 34.0 and not pieces["gate"]["down"]:
		_collapse("gate")
		radio("BRASK", "Gatehouse: demolished! Right on schedule!", 3.0, true)
	# the wrecking ball: a red ring under someone, then it comes down there
	if ball_arm.visible:
		ball_arm.rotation.y = sin(assault_t * 0.9) * 0.9
		ball_t -= delta
		if ball_t <= 0.0:
			ball_t = 5.5
			_ball_smash()
	var at: Vector3 = engine.global_position
	at.y = 0.0  # the body sinks when its legs go; the spots stay on the ground
	_move_spot("eng_legs_l", at + Vector3(-3.2, 0, 0))
	_move_spot("eng_legs_r", at + Vector3(3.2, 0, 0))
	_move_spot("eng_arm", at + Vector3(0, 0, -3.6))
	_move_spot("eng_boiler", at + Vector3(0, 0, 3.6))


func _ball_smash() -> void:
	var near: Array = []
	for t in everyone:
		if not t.is_down() and (t.global_position - engine.global_position).length() < 13.0:
			near.append(t)
	if near.is_empty():
		return
	var at: Vector3 = near[randi() % near.size()].global_position
	at.y = 0.05
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 2.95
	ring.mesh = tm
	ring.material_override = _glow(Color(1.0, 0.2, 0.15), 2.5)
	floors["palace"].add_child(ring)
	ring.global_position = at
	await get_tree().create_timer(1.3).timeout
	if not is_instance_valid(ring):
		return
	ring.queue_free()
	if not eng_on:
		return
	FX.shake(0.6)
	FX.burst(at + Vector3(0, 0.3, 0), "dust", true)
	SFX.at("el_dust", at)
	var src := Node3D.new()
	floors["palace"].add_child(src)
	src.global_position = at
	for t in everyone + guards:
		if is_instance_valid(t) and t.visible and (t.global_position - at).length() < 3.0 and not t.is_down():
			t.receive_hit(18.0, src, true)
	src.queue_free()


func _do_engine(part: String) -> void:
	jobs["eng_" + part] = true
	var n: Node3D = eng_parts[part]
	FX.burst(n.global_position + Vector3(0, 0.5, 0), "fire" if part == "boiler" else "dust", true)
	SFX.at("el_fire" if part == "boiler" else "el_dust", n.global_position)
	n.hide()
	match part:
		"legs_l", "legs_r":
			if not (eng_parts["legs_l"].visible or eng_parts["legs_r"].visible):
				radio("CHOCKLES", "No legs! It's just sitting there now. Like Snorlax.", 3.5, true)
				radio("SNORLAX", "Hey.", 1.5)
				engine.position.y = -1.2
			else:
				radio("THOR", "One leg gone! The other side!", 3.0, true)
		"arm":
			ball_arm.hide()
			radio("WILLIAM", "Arm's off! No more ball. Now the boiler. It's glowing, so hit it hard.", 4.0, true)
		"boiler":
			eng_on = false
			FX.big_moment(Color(1.0, 0.6, 0.2))
			FX.shake(0.9)
			radio("RUDOLPH", "KA-BOOM! That's a demolished Demolisher!", 3.0, true)
			var tw := create_tween()
			tw.tween_property(engine, "rotation:z", 0.45, 0.7)
			tw.tween_property(engine, "position:y", -6.0, 1.2)
			tw.tween_callback(engine.hide)
			await get_tree().create_timer(1.5).timeout
			_brask_jumps()
	_refresh_objective()


func _brask_jumps() -> void:
	var at := ORIGIN["palace"] + Vector3(0, 0, engine.position.z - 4.0)
	brask = _named(_soldier("palace", 3, at, "melee", TIN), "DEMOLITION-MAJOR BRASK", Color(1.0, 0.75, 0.5))
	brask.max_hp *= 6.0
	brask.hp = brask.max_hp
	brask.died.connect(func(_e): _brask_beaten())
	# a brass blast shield: up while his sappers are on their feet
	brask_shield = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.5
	sm.height = 3.0
	brask_shield.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.75, 0.35, 0.25)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	brask_shield.material_override = mat
	brask.add_child(brask_shield)
	brask_shield.position.y = 1.2
	brask_phase = 0
	_brask_shield_up()
	radio("BRASK", "My engine! Do you know how much paperwork that is? Sappers! Blast shield!", 4.5, true)
	radio("ELLEN", "He's behind a shield. Take down his sappers and it drops!", 3.5)
	main.hud.show_banner("DEMOLITION-MAJOR BRASK", "Beat his sappers to drop his shield", 2.5)
	_refresh_objective()


## Shield up: Brask can't be hurt, and his sappers come running.
func _brask_shield_up() -> void:
	brask.hp_floor = brask.hp
	brask_shield.show()
	sappers.clear()
	# they come from all round the field, so the squad has to split up to catch them
	var n := 3 + brask_phase
	for i in n:
		var a := TAU * i / n + randf_range(-0.2, 0.2)
		var kind := "shield" if i == 1 else ("ranged" if i == 2 else "melee")
		var at: Vector3 = brask.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 13.0)
		sappers.append(_named(_soldier("palace", 1, at, kind, TIN), "SAPPER"))


## Every frame of the Brask fight: shield down when the sappers are, back up after each third.
func _brask_tick() -> void:
	if brask == null or brask_down or not is_instance_valid(brask):
		return
	if brask_shield.visible:
		for e in sappers:
			if is_instance_valid(e) and e.is_alive():
				return
		brask_shield.hide()
		brask.hp_floor = brask.max_hp * (BRASK_PHASES - 1 - brask_phase) / BRASK_PHASES
		FX.burst(brask.global_position + Vector3(0, 1.2, 0), "dust", true)
		main.hud.show_banner("SHIELD DOWN!", "Hit Brask now!", 1.8)
		if fight_test:
			print("FIGHT shield down phase=%d at %.0fs" % [brask_phase, assault_t])
		radio("BRASK", ["My shield! Where are my sappers?", "Not AGAIN!", "Who trained these sappers?!", "Stop hitting me, it's against regulations!", "That was my last sapper!"][brask_phase % 5], 2.5, true)
	elif brask_phase < BRASK_PHASES - 1 and brask.hp <= brask.hp_floor + 0.5:
		brask_phase += 1
		_brask_shield_up()
		main.hud.show_banner("SHIELD UP", "More sappers!", 1.8)
		if fight_test:
			print("FIGHT shield up phase=%d at %.0fs hp=%.0f" % [brask_phase, assault_t, brask.hp])
		radio("BRASK", "Sappers! SAPPERS! Shield up!", 2.5, true)


func _brask_beaten() -> void:
	brask_down = true
	if brask_shield:
		brask_shield.hide()
	radio("THISTLE", "Down he goes. Well done, dears. Now the rest of them.", 3.5, true)
	_refresh_objective()


## The palace comes down anyway, and Tinselnee simply leaves. Then Moonlit builds it again.
func _fall() -> void:
	stage = "fall"
	main.camera_rig.yaw = 0.0  # turn round to watch it go
	_objective("Chapter 4 complete")
	radio("BRASK", "Demolition complete! Pack up, everyone. We're done here.", 3.5, true)
	for id in PIECES:
		if not pieces[id]["down"]:
			_collapse(id)
			await get_tree().create_timer(1.2).timeout
	radio("DRAGON", "...They're leaving. They could have walked into the village, and they're just... leaving.", 4.5)
	var tw := create_tween()
	tw.tween_property(crowd, "position:z", crowd.position.z + 80.0, 10.0)
	await get_tree().create_timer(5.0).timeout
	radio("ELLEN", "Everyone's safe. The little ones, the guard, the Archives. That's what matters.", 4.5)
	radio("BRUNO", "Stones can be put back.", 3.0)
	await get_tree().create_timer(4.0).timeout
	await _rebuild()


func _rebuild() -> void:
	await _fade(true)
	for id in pieces:
		var pc: Dictionary = pieces[id]
		(pc["node"] as Node3D).transform = pc["home"]
		pc["down"] = false
		if pc.has("heap") and is_instance_valid(pc["heap"]):
			(pc["heap"] as Node).queue_free()
	crowd.hide()
	# scaffolding round the keep, as if the builders were just finishing
	var scaffold := Node3D.new()
	scaffold.set_meta("keep", true)
	floors["palace"].add_child(scaffold)
	var wood := _mat(Color(0.6, 0.45, 0.28))
	for x in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		for z in [-4.5, -16.0]:
			var pole := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.18, 12.0, 0.18)
			pole.mesh = bm
			pole.material_override = wood
			scaffold.add_child(pole)
			pole.position = Vector3(x, 6.0, z)
	for y in [3.0, 6.5, 10.0]:
		for z in [-4.5, -16.0]:
			var plank := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(21.0, 0.15, 0.9)
			plank.mesh = bm2
			plank.material_override = wood
			scaffold.add_child(plank)
			plank.position = Vector3(0, y, z)
	main.camera_rig.yaw = 0.0
	main.player.global_position = ORIGIN["palace"] + Vector3(0, 0.1, 14.0)
	stage = "done"
	FX.unlock("chapter4")
	SFX.play("victory")
	await _fade(false)
	main.hud.show_banner("MOONLIT PALACE, REBUILT", "Chapter 4 complete", 6.0)
	FX.big_moment(MOON)
	radio("DRAGON", "Some weeks later. Every stone back where it was, and a few new ones.", 4.5, true)
	radio("THISTLE", "Better than before, if you ask me. And the kettle works.", 3.5)
	radio("SOPHIE", "Little Bright says I'm a proper medic now. Well. Nearly proper.", 4.0)
	radio("DRAGON", "New entry in the Moonlit Archives. Which, thanks to Bruno, still exist.", 4.0)
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(scaffold, "position:y", -14.0, 3.0)
	tw.tween_callback(scaffold.queue_free)


# ---------- building the peninsula ----------

func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.3, 0.5, 0.82)
	ps.sky_horizon_color = Color(0.9, 0.82, 0.72)
	ps.ground_horizon_color = Color(0.62, 0.66, 0.6)
	ps.ground_bottom_color = Color(0.18, 0.22, 0.16)
	sky.sky_material = ps
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.8)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.76, 0.8)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# a mid-morning sun from the south-east, behind the ridge
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.05
	sun.shadow_enabled = not main.lite
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	sun.look_at_from_position(Vector3(18, 22, 14), Vector3.ZERO)


## An invisible wall (the sea, the edge of the map, the palace walls).
func _block(f: String, size: Vector3, local: Vector3, parent: Node3D = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	(parent if parent != null else floors[f]).add_child(sb)
	sb.global_position = origin[f] + local
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	return sb


## The whole peninsula: grass from the inlet to the ridge, the road, the forest to the south,
## and the sea to the west.
func _build_land() -> void:
	var f := "palace"
	_box(f, Vector3(250, 1, 190), Vector3(5, -0.5, 10), Perf.surface("grass", Color(0.42, 0.6, 0.32), 0.95))
	# roads: palace gate to the village, and the south road the army comes up
	var road := Perf.surface("dirt", Color(0.62, 0.52, 0.38), 0.95)
	_box(f, Vector3(60, 0.04, 5), Vector3(-40, 0.02, 24), road, false)
	_box(f, Vector3(5, 0.04, 80), Vector3(0, 0.02, 58), road, false)
	_box(f, Vector3(62, 0.04, 5), Vector3(46, 0.02, 4), road, false)
	# the sea
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.12, 0.42, 0.58)
	water.roughness = 0.15
	water.metallic = 0.2
	water.albedo_texture = Perf._surface_texture("rock")
	water.uv1_scale = Vector3(30, 30, 1)
	water_mats.append(water)
	_box(f, Vector3(200, 0.4, 260), Vector3(-208, -0.3, 10), water, false)
	# the edges of the map
	_block(f, Vector3(2, 8, 200), Vector3(-111, 4, 10))
	_block(f, Vector3(2, 8, 200), Vector3(128, 4, 10))
	_block(f, Vector3(250, 8, 2), Vector3(5, 4, -82))
	_block(f, Vector3(250, 8, 2), Vector3(5, 4, 102))
	# Glenwood Forest to the south, either side of the road
	var not_road := func(p: Vector2) -> bool: return absf(p.x) < 5.0
	_scatter(f, "nature/CommonTree_1.gltf", Vector2(-30, 75), Vector2(50, 40), 14, 0.9, 1.4, not_road, 3)
	_scatter(f, "nature/CommonTree_2.gltf", Vector2(30, 75), Vector2(50, 40), 14, 0.9, 1.4, not_road, 4)
	_scatter(f, "nature/Pine_1.gltf", Vector2(0, 88), Vector2(110, 20), 16, 1.0, 1.5, not_road, 5)
	_scatter(f, "nature/Bush_Common_Flowers.gltf", Vector2(0, 40), Vector2(60, 20), 18, 0.8, 1.2, not_road, 6)
	_scatter(f, "nature/Grass_Common_Short.gltf", Vector2(0, 10), Vector2(200, 150), 90, 0.8, 1.3, Callable(), 7)
	_scatter(f, "nature/Flower_3_Group.gltf", Vector2(0, 30), Vector2(120, 60), 30, 0.8, 1.2, Callable(), 8)
	_scatter(f, "nature/Rock_Medium_1.gltf", Vector2(40, -50), Vector2(120, 30), 10, 0.8, 1.6, Callable(), 9)
	# the forest edge where the cellar tunnel comes out: a hatch in the ground
	_box(f, Vector3(2.4, 0.3, 2.0), Vector3(0, 0.15, 47.0), Perf.surface("planks", Color(0.45, 0.32, 0.2), 0.8), false)
	_sign(f, "GLENWOOD FOREST", Vector3(4.5, 2.4, 44.0), PI, Color(0.8, 1.0, 0.75), 56)
	stairs[f] = ORIGIN[f] + Vector3(14, 0, -6)


## Chapter 5's clutter round Glenwood: farms north of the palace, gardens either side of the
## south road, stores on the way to the ridge, a busy village and the siege camp. The
## courtyard, the beach and the Demolisher's road stay clear for the fighting.
func _clutter() -> void:
	var areas := [
		["palace", Rect2(-62, -78, 42, 56), 0.0, "orchard", false],
		["palace", Rect2(-18, -78, 36, 54), 0.0, "veg", false],
		["palace", Rect2(20, -78, 44, 56), 0.0, "stable", false],
		["palace", Rect2(-50, 28, 38, 22), 0.0, "garden", false, 0.0, 0.6],
		["palace", Rect2(12, 28, 38, 22), 0.0, "garden", false, 0.0, 0.6],
		["palace", Rect2(22, -18, 36, 18), 0.0, "yard", false, 0.0, 0.5],
		["inlet", Rect2(-76, -12, 46, 54), 0.0, "market", false, 0.0, 0.85],
		["ridge", Rect2(107, -41, 20, 46), 0.0, "training", false],
		["ridge", Rect2(64, -40, 40, 50), 0.0, "training", false, 0.0, 0.45],
	]
	var lanes := [
		["palace", Vector2(0, 16), Vector2(0, 100), 6.0],  # the south road: the Demolisher walks up it
		["palace", Vector2(-72, 24), Vector2(-8, 24), 3.5],
		["palace", Vector2(15, 4), Vector2(80, 4), 3.5],
		["inlet", Vector2(-92, 14), Vector2(-30, 14), 3.0],
		["ridge", Vector2(61, 0), Vector2(85, -15), 3.0],  # from the hedge up to the trebuchets
	]
	var clear := [["palace", 0.0, 0.0, 22.0], ["palace", 0.0, 47.0, 4.0], ["ridge", 109.0, -15.0, 4.0]]
	preload("res://scripts/palace_life.gd").new(self).build_fill(areas, lanes, clear)


## A tower from the castle kit: base, window storey and roof (s is the kit scale).
func _kit_tower(parent: Node3D, local: Vector3, s: float, roof := "castle/tower-square-top-roof.glb") -> void:
	_kit(parent, "castle/tower-square-base.glb", local, 0.0, s, true)
	_kit(parent, "castle/tower-square-mid-windows.glb", local + Vector3(0, 1.01 * s, 0), 0.0, s, true)
	_kit(parent, roof, local + Vector3(0, 2.02 * s, 0), 0.0, s, true)


## A palace piece that can fall: a holder node (kept out of merging) placed at local.
func _piece(id: String, local: Vector3, drop: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Piece_" + id
	n.set_meta("keep", true)
	floors["palace"].add_child(n)
	n.position = local
	pieces[id] = {"node": n, "home": n.transform, "down": false, "block": null, "at": ORIGIN["palace"] + local, "drop": drop}
	return n


## Moonlit Palace: a square curtain wall with corner towers, a gatehouse to the south and a
## tall keep at the back with two spires. Each part that can fall is its own piece.
func _build_palace() -> void:
	var f := "palace"
	const S := 4.0
	var stone := Perf.surface("ashlar", Color(0.86, 0.84, 0.8), 0.9)
	var roof := Plush.fabric(MOON)
	_box(f, Vector3(32, 0.06, 32), Vector3(0, 0.03, 0), Perf.surface("cobble", Color(0.74, 0.72, 0.68), 0.9), false)
	# north and west walls (they stand to the end)
	for i in 7:
		var x := -12.0 + i * 4.0
		_prop(f, "castle/wall.glb", Vector3(x, 0, -16), 0.0, S)
	for i in 7:
		var z := -12.0 + i * 4.0
		_prop(f, "castle/wall.glb", Vector3(-16, 0, z), PI * 0.5, S)
	_block(f, Vector3(34, 6, 1.6), Vector3(0, 3, -16))
	_block(f, Vector3(1.6, 6, 34), Vector3(-16, 3, 0))
	# the south wall either side of the gate
	for x in [-14.0, -10.0, -6.0, 6.0, 10.0, 14.0]:
		_prop(f, "castle/wall.glb", Vector3(x, 0, 16), 0.0, S)
	_block(f, Vector3(12, 6, 1.6), Vector3(-10, 3, 16))
	_block(f, Vector3(12, 6, 1.6), Vector3(10, 3, 16))
	_tower_static(f, Vector3(-16, 0, 16), S)
	_tower_static(f, Vector3(16, 0, 16), S)
	# pieces that fall
	var ne := _piece("ne_tower", Vector3(16, 0, -16), 12.0)
	_kit_tower(ne, Vector3.ZERO, S, "castle/tower-square-top-roof-high.glb")
	pieces["ne_tower"]["block"] = _block(f, Vector3(4, 8, 4), Vector3(16, 4, -16))
	var ew := _piece("east_wall", Vector3(16, 0, 0), 6.0)
	for i in 7:
		_kit(ew, "castle/wall.glb", Vector3(0, 0, -12.0 + i * 4.0), PI * 0.5, S, true)
	pieces["east_wall"]["block"] = _block(f, Vector3(1.6, 6, 30), Vector3(16, 3, 0))
	var nw := _piece("nw_tower", Vector3(-16, 0, -16), 12.0)
	_kit_tower(nw, Vector3.ZERO, S, "castle/tower-square-top-roof-high.glb")
	_block(f, Vector3(4, 8, 4), Vector3(-16, 4, -16))
	# the keep: a long stone hall at the back with tall windows and a blue roof. It's the last
	# thing to fall.
	var keep := _piece("keep", Vector3(0, 0, -10.5), 10.0)
	var add := func(size: Vector3, pos: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		keep.add_child(mi)
		mi.position = pos
	add.call(Vector3(20, 9, 9), Vector3(0, 4.5, 0), stone)
	var glass := _glow(Color(1.0, 0.85, 0.55), 1.2)
	for x in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
		add.call(Vector3(1.0, 2.4, 0.1), Vector3(x, 5.5, 4.54), glass)
		if absf(x) > 2.0:
			add.call(Vector3(1.0, 1.6, 0.1), Vector3(x, 2.0, 4.54), glass)
	add.call(Vector3(3.2, 4.0, 0.2), Vector3(0, 2.0, 4.6), _mat(Color(0.3, 0.2, 0.14)))
	var roof_mesh := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(21.0, 4.0, 10.0)
	roof_mesh.mesh = pm
	roof_mesh.material_override = roof
	keep.add_child(roof_mesh)
	roof_mesh.position = Vector3(0, 11.0, 0)
	var name_tag := Label3D.new()
	name_tag.text = "MOONLIT PALACE"
	name_tag.font_size = 72
	name_tag.outline_size = 12
	name_tag.modulate = Color(0.85, 0.9, 1.0)
	name_tag.pixel_size = 0.006
	keep.add_child(name_tag)
	name_tag.position = Vector3(0, 7.6, 4.62)
	# battlements along the top, pilasters, a balcony over the door, and long blue banners
	for i in 11:
		add.call(Vector3(1.0, 0.9, 0.8), Vector3(-9.5 + i * 1.9, 9.45, 4.2), stone)
	var trim := Perf.surface("ashlar", Color(0.72, 0.7, 0.66), 0.9)
	for x in [-10.0, -6.0, -3.0, 3.0, 6.0, 10.0]:
		add.call(Vector3(0.9, 9.0, 0.5), Vector3(x, 4.5, 4.6), trim)
	add.call(Vector3(5.0, 0.35, 1.6), Vector3(0, 4.4, 5.3), trim)
	for x in [-2.3, 2.3]:
		add.call(Vector3(0.18, 0.9, 0.18), Vector3(x, 4.9, 6.0), trim)
	add.call(Vector3(4.8, 0.15, 0.15), Vector3(0, 5.35, 6.0), trim)
	var blue := Plush.fabric(MOON)
	for x in [-4.5, 4.5]:
		add.call(Vector3(1.4, 4.2, 0.06), Vector3(x, 5.6, 4.9), blue)
		add.call(Vector3(0.5, 0.5, 0.07), Vector3(x, 6.2, 4.95), _glow(Color(0.95, 0.92, 0.7), 1.2))
	_block(f, Vector3(20, 9, 9), Vector3(0, 4.5, -10.5))
	_box(f, Vector3(5.0, 0.4, 3.0), Vector3(0, 0.2, -4.6), stone, false)
	var hall := _piece("hall_roof", Vector3(0, 13.0, -10.5), 9.0)
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 1.0
	mm.height = 2.0
	moon.mesh = mm
	moon.material_override = _glow(Color(0.95, 0.92, 0.7), 1.5)
	hall.add_child(moon)
	moon.position = Vector3(0, 1.4, 0)
	for side in [-1.0, 1.0]:
		var id := "spire_e" if side > 0 else "spire_w"
		var sp := _piece(id, Vector3(side * 8.5, 0, -12.5), 14.0)
		var y := 0.0
		for part in [["castle/tower-hexagon-base.glb", 1.31], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-roof.glb", 0.83]]:
			_kit(sp, part[0], Vector3(0, y, 0), 0.0, 5.0, true)
			y += part[1] * 5.0
		_kit(sp, "castle/flag-wide.glb", Vector3(0, y, 0), 0.0, 3.0, true)
	# the gatehouse: two towers and an arch with the moon on it
	var gate := _piece("gate", Vector3(0, 0, 16), 10.0)
	for x in [-4.0, 4.0]:
		_kit_tower(gate, Vector3(x, 0, 0), S)
	var arch := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(6.0, 1.6, 2.4)
	arch.mesh = am
	arch.material_override = stone
	gate.add_child(arch)
	arch.position = Vector3(0, 6.2, 0)
	for x in [-4.0, 4.0]:
		_block(f, Vector3(3.6, 8, 3.6), Vector3(x, 4, 16))
	for x in [-10.0, 10.0]:
		_prop(f, "dungeon/banner_green.gltf", Vector3(x, 0.4, 17.0), PI, 1.2)
	_light(f, Vector3(0, 4.0, -3.0), Color(1.0, 0.8, 0.55), 1.4, 14.0)
	# each falling piece becomes a few merged meshes that still move as one
	for id in pieces:
		Perf.merge_static(pieces[id]["node"])


func _tower_static(f: String, local: Vector3, s: float) -> void:
	_prop(f, "castle/tower-square-base.glb", local, 0.0, s, true)
	_prop(f, "castle/tower-square-mid-windows.glb", local + Vector3(0, 1.01 * s, 0), 0.0, s)
	_prop(f, "castle/tower-square-top-roof.glb", local + Vector3(0, 2.02 * s, 0), 0.0, s)


## Inside the walls: the nursery (west), the Archives (east), the infirmary by the gate and
## the cellar door under the keep.
func _build_courtyard() -> void:
	var f := "palace"
	var wood := Perf.surface("planks", Color(0.58, 0.42, 0.28), 0.8)
	# the nursery: rugs, beds and the five little ones
	_box(f, Vector3(6, 0.05, 16), Vector3(-11.5, 0.05, 4), Plush.fabric(Color(0.75, 0.55, 0.7)), false)
	for z in [-2.0, 2.0, 6.0, 10.0]:
		_box(f, Vector3(1.4, 0.5, 2.2), Vector3(-14.2, 0.25, z), wood)
		_box(f, Vector3(1.3, 0.2, 2.0), Vector3(-14.2, 0.6, z), Plush.fabric(Color(0.95, 0.92, 0.85)), false)
	_sign(f, "NURSERY", Vector3(-15.1, 3.0, 4.0), PI * 0.5, Color(1.0, 0.8, 0.9), 56)
	for d in LITTLE:
		var p := Plush.make_simple({"col": d["col"], "body": Vector3(0.15, 0.16, 0.14), "head_r": 0.13, "ears": d["ears"]})
		p.set_meta("keep", true)
		floors[f].add_child(p)
		p.scale = Vector3.ONE * 0.9
		p.global_position = ORIGIN[f] + d["at"]
		p.rotation.y = PI * 0.5
		_bake(p)
		var id: String = "little_" + d["id"]
		littles[id] = p
		_spot(id, f, d["at"], "CARRY " + d["name"], "Hold to carry %s to the cellar" % d["name"], "", 1.2,
			func(): return stage == "infiltrate",
			func(): _do_little(id), Color(1.0, 0.75, 0.85))
	# the Archives: shelves of books and three chests to carry down
	for z in [-3.0, 2.0, 7.0]:
		_prop(f, "furniture/shelf_B_large_decorated.gltf", Vector3(14.6, 0, z), -PI * 0.5, 1.6)
	_sign(f, "MOONLIT ARCHIVES", Vector3(15.1, 3.6, 2.0), -PI * 0.5, Color(0.9, 0.85, 1.0), 56)
	for i in 3:
		var at := Vector3(12.0, 0, -2.0 + i * 4.5)
		var c := Node3D.new()
		c.set_meta("keep", true)
		floors[f].add_child(c)
		c.global_position = ORIGIN[f] + at
		_kit(c, "dungeon/chest_gold.gltf", Vector3.ZERO, -PI * 0.5, 1.3)
		var id := "books_%d" % i
		chests[id] = c
		_spot(id, f, at, "SAVE THE ARCHIVES", "Hold to drag the chest to the cellar", "", 1.8,
			func(): return stage == "infiltrate",
			func(): _do_books(id), Color(0.8, 0.8, 1.0))
	# the infirmary by the gate: four home guards hurt by the first stones
	_tent(f, Vector3(12.5, 0, 12.0), 2.6, Color(0.95, 0.95, 0.95))
	for i in 4:
		var at := Vector3(1.5 + i * 2.4, 0, 11.0 + (i % 2) * 1.2)
		var g := Plush.make_simple(main.ToyScript.KITS["guard"]["spec"])
		g.set_meta("keep", true)
		floors[f].add_child(g)
		g.global_position = ORIGIN[f] + at + Vector3(0, 0.25, 0)
		g.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
		g.scale = Vector3.ONE * 1.2
		_bake(g)
		var id := "heal_%d" % i
		wounded[id] = g
		var who := "littlebright" if i % 2 == 0 else "sophie"
		_spot(id, f, at, "HEAL", "Hold to heal the home guard", who, 1.6,
			func(): return stage == "infiltrate",
			func(): _do_heal(id), Color(0.5, 1.0, 0.6))
	# the cellar door, under the keep's front steps
	cellar_door = Node3D.new()
	floors[f].add_child(cellar_door)
	cellar_door.global_position = ORIGIN[f] + Vector3(-6.0, 0, -5.4)
	_box(f, Vector3(2.0, 2.4, 0.2), Vector3(-6.0, 1.2, -5.9), _mat(Color(0.35, 0.24, 0.15)), false)
	_sign(f, "CELLAR", Vector3(-6.0, 2.8, -5.85), 0.0, Color(1.0, 0.9, 0.7), 44)
	_spot("cellar", f, Vector3(-6.0, 0, -4.4), "OUT THROUGH THE CELLAR", "Hold to take the palace team out through the cellar tunnel", "", 1.2,
		func(): return stage == "infiltrate" and saved_little >= LITTLE.size() and saved_books >= 3 and healed >= 4,
		func(): _do_cellar(), Color(1.0, 0.85, 0.35))
	# Dragon waits on the steps to start the day
	_spot("dragon", f, Vector3(0, 0, -3.2), "DRAGON", "Hold to talk to Dragon", "", 0.8,
		func(): return stage == "arrive",
		func(): _attack_begins(), Color(1.0, 0.6, 0.3))
	var dragon := Plush.make_simple({"col": Color(0.3, 0.6, 0.35), "belly": Color(0.9, 0.82, 0.5), "body": Vector3(0.3, 0.32, 0.28), "head_r": 0.2, "ears": "pointy"})
	dragon.set_meta("keep", true)
	floors[f].add_child(dragon)
	dragon.global_position = ORIGIN[f] + Vector3(0, 0.4, -4.4)
	dragon.scale = Vector3.ONE * 1.8
	_bake(dragon)
	# the engine waits off the map until the finale
	_build_engine()
	_light(f, Vector3(0, 3.0, 6.0), Color(1.0, 0.82, 0.6), 1.2, 16.0)


## Glenwood Village between the palace and the inlet: cottages along the lane and a green.
func _build_village() -> void:
	var f := "inlet"
	var wall := Plush.fabric(Color(0.94, 0.9, 0.82))
	var roofs := [Plush.fabric(Color(0.55, 0.25, 0.2)), Plush.fabric(Color(0.3, 0.38, 0.6)), Plush.fabric(Color(0.42, 0.32, 0.25))]
	var spots_v := [Vector3(8, 0, -14), Vector3(16, 0, -16), Vector3(26, 0, -13), Vector3(36, 0, -15),
		Vector3(10, 0, 26), Vector3(20, 0, 27), Vector3(31, 0, 25), Vector3(42, 0, 26), Vector3(48, 0, -14)]
	for i in spots_v.size():
		var at: Vector3 = spots_v[i]
		_house(f, at, 6.0, 5.0, wall, roofs[i % 3], 0.0 if at.z < 0 else PI, 2 if i % 3 == 1 else 1)
	# the green, a well and the lane down to the beach
	_box(f, Vector3(14, 0.05, 10), Vector3(22, 0.03, 4), Perf.surface("grass", Color(0.5, 0.68, 0.35), 0.95), false)
	_cyl(f, 1.1, 1.2, 0.9, Vector3(22, 0.45, 4), Perf.surface("rock", Color(0.7, 0.68, 0.62), 0.9), 12)
	_box(f, Vector3(46, 0.04, 4), Vector3(14, 0.02, 4), Perf.surface("cobble", Color(0.66, 0.62, 0.56), 0.9), false)
	_sign(f, "GLENWOOD VILLAGE", Vector3(4, 2.8, 8.5), PI * 0.5, Color(1.0, 0.9, 0.7), 56)
	_scatter(f, "nature/Bush_Common_Flowers.gltf", Vector2(24, 4), Vector2(50, 50), 12, 0.8, 1.1, func(p: Vector2) -> bool: return absf(p.y - 4.0) < 6.0, 11)


## The Inlet of Angora: a sandy beach under the village, a jetty, the sea, the landing
## barges (hidden until they come) and Balaria's fleet waiting under the water.
func _build_inlet() -> void:
	var f := "inlet"
	_box(f, Vector3(24, 0.08, 70), Vector3(-19, 0.04, 4), Perf.surface("sand", Color(0.86, 0.8, 0.62), 0.95), false)
	_block(f, Vector3(2, 8, 80), Vector3(-32, 4, 4))
	var planks := Perf.surface("planks", Color(0.55, 0.4, 0.26), 0.85)
	_box(f, Vector3(10, 0.3, 2.4), Vector3(-34, 0.25, 22), planks, false)
	for x in [-38.0, -34.0, -30.0]:
		for z in [20.9, 23.1]:
			_cyl(f, 0.15, 0.15, 2.0, Vector3(x, -0.4, z), planks, 6, false)
	_spot("balaria", f, Vector3(-29, 0, 22), "CALL BALARIA", "Hold to radio Tide-Queen Maressa for the fleet", "paddington", 1.6,
		func(): return inlet_wave >= 2 and _area_enemies("inlet").is_empty(),
		func(): _do_balaria(), Color(0.5, 0.85, 1.0))
	_scatter(f, "nature/Rock_Medium_2.gltf", Vector2(-28, 4), Vector2(6, 70), 8, 0.6, 1.2, Callable(), 12)
	var hull := Plush.fabric(TIN.darkened(0.3))
	var deck := Perf.surface("planks", Color(0.5, 0.48, 0.46), 0.8)
	for b in 2:
		var barge := Node3D.new()
		barge.set_meta("keep", true)
		floors[f].add_child(barge)
		barge.position = Vector3(-70, -0.2, -8.0 + b * 16.0)
		for part in [[Vector3(7.0, 1.2, 5.0), Vector3(0, 0.4, 0), hull], [Vector3(6.6, 0.1, 4.6), Vector3(0, 1.0, 0), deck], [Vector3(0.3, 1.6, 4.6), Vector3(3.6, 0.6, 0), hull]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = part[0]
			mi.mesh = bm
			mi.material_override = part[2]
			barge.add_child(mi)
			mi.position = part[1]
		_kit(barge, "castle/flag.glb", Vector3(-3.0, 1.0, 0), 0.0, 2.0)
		barge.hide()
		barges.append(barge)
	# Balaria's ships, under the water until Paddington calls
	var bhull := Plush.fabric(Color(0.2, 0.5, 0.7))
	for i in 4:
		var s := Node3D.new()
		s.set_meta("keep", true)
		floors[f].add_child(s)
		s.position = Vector3(-58.0 - (i % 2) * 10.0, -8.0, -24.0 + i * 14.0)
		for part in [[Vector3(4.0, 2.0, 12.0), Vector3(0, 0.6, 0), bhull], [Vector3(0.3, 9.0, 0.3), Vector3(0, 6.0, 0), deck], [Vector3(5.0, 4.0, 0.1), Vector3(0, 7.0, 0), Plush.fabric(Color(0.95, 0.97, 1.0))]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = part[0]
			mi.mesh = bm
			mi.material_override = part[2]
			s.add_child(mi)
			mi.position = part[1]
		fleet.append(s)
	stairs[f] = ORIGIN[f] + Vector3(-26, 0, 4)


## The siege ridge east of the palace: three trebuchets with their crews, the camp behind them,
## the Tinselnee standard, the old oak Hedwig scouts from, and the hedge the team hides behind.
func _build_ridge() -> void:
	var f := "ridge"
	_box(f, Vector3(70, 0.05, 56), Vector3(10, 0.03, 0), Perf.surface("grass", Color(0.48, 0.55, 0.3), 0.95), false)
	# the hedge at the foot of the ridge
	for i in 5:
		_prop(f, "nature/Bush_Common_Flowers.gltf", Vector3(-27.0 + i * 1.5, 0, 12.5), 0.0, 0.9)
	_scatter(f, "nature/Rock_Medium_3.gltf", Vector2(10, 0), Vector2(60, 50), 10, 0.8, 1.5, func(p: Vector2) -> bool: return p.length() < 22.0, 13)
	# the old oak: Hedwig's perch
	_prop(f, "nature/TwistedTree_1.gltf", Vector3(-15, 0, 9), 0.0, 1.8, false)
	_spot("perch", f, Vector3(-13.5, 0, 9), "PERCH", "Hold to fly up the old oak and spot the trebuchets", "hedwig", 1.5,
		func(): return stage == "infiltrate",
		func(): _do_perch(), Color(0.85, 0.95, 1.0))
	# three trebuchets, each with a crew of three, aimed west at the palace
	var defs := [["treb_a", Vector3(-4, 0, -8), "thor", "CALL LIGHTNING", "Hold to call down lightning on it"],
		["treb_b", Vector3(6, 0, 7), "rudolph", "PLANT CHARGES", "Hold to plant charges on the frame"],
		["treb_c", Vector3(15, 0, -16), "sheepy", "CUT THE ROPES", "Hold to cut the throwing ropes"]]
	for d in defs:
		var id: String = d[0]
		var at: Vector3 = d[1]
		var whole := Node3D.new()
		whole.set_meta("keep", true)
		floors[f].add_child(whole)
		whole.global_position = ORIGIN[f] + at
		_kit(whole, "castle/siege-trebuchet.glb", Vector3.ZERO, -PI * 0.5, 2.6, true)
		Perf.merge_static(whole)
		var wreck := Node3D.new()
		wreck.set_meta("keep", true)
		floors[f].add_child(wreck)
		wreck.global_position = ORIGIN[f] + at
		_kit(wreck, "castle/siege-trebuchet-demolished.glb", Vector3.ZERO, -PI * 0.5, 2.6, true)
		Perf.merge_static(wreck)
		wreck.hide()
		_block(f, Vector3(3, 4, 3), at + Vector3(0, 2, 0))
		var crew: Array = []
		for k in 3:
			var a := TAU * k / 3.0
			var p := at + Vector3(cos(a) * 3.0, 0, sin(a) * 3.0)
			crew.append(_guard(f, p, 1 if k == 0 else 0, a + PI * 0.5, [], "melee"))
		trebs[id] = {"node": whole, "wreck": wreck, "crew": crew, "down": false}
		var tid := id
		_spot(id, f, at + Vector3(0, 0, 3.4), d[3], d[4], d[2], 2.0,
			func(): return jobs.get("perch", false) and not _crew_alive(tid),
			func(): _do_treb(tid), Color(1.0, 0.55, 0.3))
	# two sentries walking the ridge between the trebuchets
	_guard(f, Vector3(-8, 0, 2), 0, 0.0, [Vector2(-8, 2), Vector2(8, -4), Vector2(-8, 2)])
	_guard(f, Vector3(20, 0, 4), 0, PI, [Vector2(20, 4), Vector2(4, 16), Vector2(20, 4)])
	# the camp behind: tents, the standard, and the army waiting
	for i in 6:
		_tent(f, Vector3(28.0 + (i % 3) * 6.0, 0, -14.0 + (i / 3) * 14.0), 2.4, TIN)
	standard = Node3D.new()
	standard.set_meta("keep", true)
	floors[f].add_child(standard)
	standard.global_position = ORIGIN[f] + Vector3(24, 0, -2)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.12
	pm.bottom_radius = 0.15
	pm.height = 9.0
	pole.mesh = pm
	pole.material_override = _mat(Color(0.5, 0.5, 0.55), 0.4, 0.8)
	standard.add_child(pole)
	pole.position.y = 4.5
	var cloth := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(3.0, 2.0, 0.06)
	cloth.mesh = cm
	cloth.material_override = Plush.fabric(TIN)
	standard.add_child(cloth)
	cloth.position = Vector3(1.6, 7.8, 0)
	_spot("standard", f, Vector3(24, 0, 0), "TEAR DOWN THE STANDARD", "Hold to pull down the Tinselnee standard", "", 2.0,
		func(): return _trebs_down() >= 3,
		func(): _do_standard(), Color(1.0, 0.85, 0.35))
	crowd = _crowd(f, Vector3(52, 0, -2), Vector2(18, 40), 90, TIN, 0.0, 21)
	stairs[f] = ORIGIN[f] + Vector3(30, 0, -4)
	_light(f, Vector3(30, 3.0, -2), Color(1.0, 0.75, 0.45), 1.0, 14.0)


## The Demolisher: a clockwork walker on four legs, a swing arm with a wrecking ball on the
## front, a glowing boiler at the back. Hidden until the finale.
func _build_engine() -> void:
	var f := "palace"
	engine = Node3D.new()
	engine.name = "Demolisher"
	engine.set_meta("keep", true)
	floors[f].add_child(engine)
	engine.position = Vector3(0, 0, 70)
	engine.rotation.y = PI  # it walks north, toward the gate
	var iron := _mat(Color(0.5, 0.52, 0.58), 0.35, 0.85)
	var dark := _mat(Color(0.22, 0.22, 0.26), 0.4, 0.7)
	var brass := _mat(Color(0.8, 0.62, 0.28), 0.3, 0.9)
	var add := func(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		parent.add_child(mi)
		return mi
	var box := func(size: Vector3) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = size
		return b
	add.call(engine, box.call(Vector3(5.0, 2.6, 7.0)), dark, Vector3(0, 4.2, 0))
	add.call(engine, box.call(Vector3(4.2, 1.2, 6.0)), iron, Vector3(0, 6.0, 0))
	# a little cabin on top where Brask rides
	add.call(engine, box.call(Vector3(2.0, 1.6, 2.0)), iron, Vector3(0, 7.4, 1.4))
	add.call(engine, box.call(Vector3(1.4, 0.9, 0.05)), Plush.fabric(TIN), Vector3(0.8, 9.0, 1.4))
	for side in ["l", "r"]:
		var n := Node3D.new()
		engine.add_child(n)
		var sx := -1.0 if side == "l" else 1.0
		for z in [-2.4, 2.4]:
			add.call(n, box.call(Vector3(0.8, 3.2, 0.8)), iron, Vector3(sx * 2.6, 1.6, z))
			add.call(n, box.call(Vector3(1.3, 0.4, 1.4)), brass, Vector3(sx * 2.6, 0.2, z))
		eng_parts["legs_" + side] = n
	# the swing arm out the front (the engine faces +z in its own space)
	ball_arm = Node3D.new()
	engine.add_child(ball_arm)
	ball_arm.position = Vector3(0, 6.6, 3.0)
	add.call(ball_arm, box.call(Vector3(0.6, 0.6, 5.0)), brass, Vector3(0, 0, 2.5))
	var chain := CylinderMesh.new()
	chain.top_radius = 0.06
	chain.bottom_radius = 0.06
	chain.height = 3.0
	add.call(ball_arm, chain, dark, Vector3(0, -1.5, 5.0))
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	add.call(ball_arm, ball, dark, Vector3(0, -3.6, 5.0))
	eng_parts["arm"] = ball_arm
	var boiler := Node3D.new()
	engine.add_child(boiler)
	var heart := SphereMesh.new()
	heart.radius = 1.1
	heart.height = 2.2
	add.call(boiler, heart, _glow(Color(1.0, 0.55, 0.15), 3.5), Vector3(0, 4.2, -3.7))
	var stack := CylinderMesh.new()
	stack.top_radius = 0.35
	stack.bottom_radius = 0.4
	stack.height = 2.4
	add.call(boiler, stack, dark, Vector3(0, 7.2, -2.6))
	eng_parts["boiler"] = boiler
	engine.hide()
	# where you hold to break each part (moved with the engine every frame)
	for side in ["l", "r"]:
		var sd: String = side
		_spot("eng_legs_" + side, f, Vector3(-3.2 if side == "l" else 3.2, 0, 70), "LEGS", "Hold to smash the legs out from under it", "", 1.6,
			func(): return eng_on and eng_parts["legs_" + sd].visible,
			func(): _do_engine("legs_" + sd), Color(1.0, 0.55, 0.3))
	_spot("eng_arm", f, Vector3(0, 0, 66.4), "SWING ARM", "Hold to break the wrecking-ball arm off", "", 2.0,
		func(): return eng_on and not eng_parts["legs_l"].visible and not eng_parts["legs_r"].visible and ball_arm.visible,
		func(): _do_engine("arm"), Color(1.0, 0.55, 0.3))
	_spot("eng_boiler", f, Vector3(0, 0, 73.6), "BOILER", "Hold to smash the Demolisher's boiler", "", 2.5,
		func(): return eng_on and not ball_arm.visible,
		func(): _do_engine("boiler"), Color(1.0, 0.4, 0.2))
	for id in ["eng_legs_l", "eng_legs_r", "eng_arm", "eng_boiler"]:
		for s in spots:
			if s["id"] == id:
				s["finished"] = true  # not before the finale
				(s["label"] as Label3D).visible = false


# ---------- test (SOFO_LEVEL=chapter4 SOFO_CHTEST=<folder>; add SOFO_FIGHT=1 for real fights) ----------

func run_test(folder: String) -> void:
	fight_test = OS.get_environment("SOFO_FIGHT") == "1"
	var tag := "C4"
	if OS.get_environment("SOFO_AREASHOTS") != "":
		await _area_shots(folder, tag, [["clutter_north_farms", Vector3(0, 45, 5), Vector3(0, 0, -50)],
			["clutter_south_gardens", Vector3(0, 22, 0), Vector3(0, 0, 40)],
			["clutter_village", Vector3(-40, 25, 60), Vector3(-52, 0, 15)],
			["clutter_ridge_camp", Vector3(85, 30, 25), Vector3(112, 0, -18)]])
		return
	await _t_wait(3.0)
	_t_shot(folder, tag, "01_courtyard")
	await _test_use("dragon")
	await _t_wait(18.0)
	print("C4 stage=", stage, " team=", team_i, " fallen=", fallen)
	_t_shot(folder, tag, "02_attack")
	# palace team
	_t_kill_all("palace")
	for d in LITTLE:
		await _test_use("little_" + d["id"])
	await _test_job("ellen", "heal_0")
	print("C4 heal locked to healers ok=", not jobs.get("heal_0", false), " healed=", healed)
	for i in 4:
		await _test_job("littlebright" if i % 2 == 0 else "sophie", "heal_%d" % i)
	_t_kill_all("palace")
	for i in 3:
		await _test_use("books_%d" % i)
	print("C4 palace little=", saved_little, " healed=", healed, " books=", saved_books, " guards=", guards.size())
	_t_shot(folder, tag, "03_palace_saved")
	await _test_use("cellar")
	await _t_wait(2.0)
	print("C4 palace=", team_status(0))
	# ridge team
	switch_team(1)
	await _t_wait(2.0)
	_t_shot(folder, tag, "04_ridge")
	print("C4 ridge unaware=", _area_enemies("ridge").filter(func(e): return e.unaware).size(), "/", _area_enemies("ridge").size(), " hidden=", in_lobby(main.player))
	await _test_job("thor", "treb_a")
	print("C4 treb locked before perch ok=", not trebs["treb_a"]["down"])
	await _test_job("hedwig", "perch")
	for d in [["thor", "treb_a"], ["rudolph", "treb_b"], ["sheepy", "treb_c"]]:
		for e in trebs[d[1]]["crew"]:
			if is_instance_valid(e) and e.is_alive():
				e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _test_job(d[0], d[1])
		if not trebs[d[1]]["down"]:
			await _test_use(d[1], true)  # pushed off the spot (a slow frame): step back on and retry
	print("C4 trebs down=", _trebs_down(), " fallen=", fallen)
	_t_shot(folder, tag, "05_trebs_down")
	_t_kill_all("ridge")
	await _test_use("standard")
	for k in 6:
		await _t_wait(1.0)
		_t_kill_all("ridge")
		if jobs.get("ridge_out"):
			break
	print("C4 ridge=", team_status(1), " loud=", loud["ridge"])
	# inlet team
	switch_team(2)
	for k in 30:
		await _t_wait(2.0)
		if k == 3:
			_t_shot(folder, tag, "06_barges")
		_t_kill_all("inlet")
		if inlet_wave == 2 and _area_enemies("inlet").is_empty() and not jobs.get("balaria"):
			await _t_wait(0.5)
			await _test_job("paddington", "balaria")
			_t_shot(folder, tag, "07_fleet")
		if jobs.get("inlet_held") or stage == "assault":
			break
	print("C4 inlet wave=", inlet_wave, " held=", jobs.get("inlet_held", false))
	# the finale
	await _t_wait(5.0)
	print("C4 stage=", stage, " toys=", main.toys.size(), " guards=", guards.size(), " eng_on=", eng_on)
	_t_shot(folder, tag, "08_demolisher")
	if fight_test:
		await _fight_finale(folder)
	else:
		for id in ["eng_legs_l", "eng_legs_r", "eng_arm", "eng_boiler"]:
			_t_kill_all("palace")
			await _test_use(id, true)
		await _t_wait(3.0)
		print("C4 engine down=", not eng_on, " brask=", brask != null)
		_t_shot(folder, tag, "09_brask")
		# each knock-out round takes down the sappers (shield drops) or a fifth of Brask
		for k in 16:
			_t_kill_all("palace")
			await _t_wait(0.6)
			if brask_down:
				break
	print("C4 brask down=", brask_down, " stage=", stage)
	await _t_wait(16.0)
	_t_shot(folder, tag, "10_fallen")
	await _t_wait(8.0)
	_t_shot(folder, tag, "11_rebuilt")
	print("C4 done stage=", stage, " unlocked=", FX.unlocked("chapter4"), " kills=", main.kills, " fallen=", fallen)
	get_tree().quit()


## Fight test: the bot plays the finale for real. Parts are broken when the bot reaches them;
## the numbers say how long each part of the fight took.
func _fight_finale(folder: String) -> void:
	var t0 := assault_t
	var parts := ["eng_legs_l", "eng_legs_r", "eng_arm", "eng_boiler"]
	var t := 0.0
	while not brask_down and t < 300.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		var next := ""
		for id in parts:
			if not jobs.get(id, false):
				next = id
				break
		if next != "" and eng_on and fmod(t, 6.0) < d:
			# every few seconds the bot breaks free and goes for the next part
			await _test_use(next, true)
			print("FIGHT part %s at %.0fs downs=%d" % [next, assault_t - t0, everyone.filter(func(x): return x.is_down()).size()])
		else:
			var focus = brask
			if brask != null and brask_shield.visible:
				focus = null
				for e in sappers:
					if is_instance_valid(e) and e.is_alive():
						focus = e
						break
			_bot_fight(d, focus)
		if brask != null and fmod(t, 10.0) < d:
			print("FIGHT t=%.0f brask_hp=%.0f/%.0f foes=%d downs=%d" % [assault_t - t0, brask.hp if is_instance_valid(brask) else 0.0, brask.max_hp if is_instance_valid(brask) else 0.0, _area_enemies("palace").size(), everyone.filter(func(x): return x.is_down()).size()])
	print("FIGHT finale took %.0fs brask_down=%s" % [assault_t - t0, brask_down])
	main.player.move_input = Vector2.ZERO
	for k in 8:
		_t_kill_all("palace")
		await _t_wait(1.0)


func _exit_tree() -> void:
	Perf.pbr = false  # the next level picks its own surfaces
	Perf.dry = false
