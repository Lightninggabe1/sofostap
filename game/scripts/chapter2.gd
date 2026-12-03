extends "res://scripts/chapter_base.gd"
## Chapter 2: the Siege of Quincer. One big set piece in one connected valley.
## SOFOSTAP pays Quincer, the medieval kingdom, a routine visit between kingdoms. King Aldwyn
## the Stout is, of course, in the middle of a feast. While they're greeting him, Tinselnee
## (the Metals Kingdom, on the same island) attacks: General Rivett, who lives by his
## timetable, rolls siege towers and catapults up to the gate.
## The valley, south to north: Quincer town and castle, the battlefield in front of the gate,
## Rivett's siege camp, and his command camp beyond it. Everything is live at once, so from
## the siege camp you can see the battle at the gate still going on.
##   THE GATE  (Ellen, William, Sheepy, Snorlax + three Quincer knights)  five waves, each with a
##             trick: shield walls, powder throwers, siege ladders over the walls, a battering ram
##             that breaks the gate, a sergeant, a captain
##   SABOTAGE  (Rocket, Rudolph, Vanilia)   take out each catapult's crew, jam it, bomb both siege
##             towers, light the fuses and run for the ditch before the camp wakes up
##   TIMETABLE (Hedwig, Edith, Haneda)      scout from the lookout pole, take the chest key off
##             Rivett's adjutant, steal the timetable and escape (cut the bell first, or the
##             whole mess tent comes after you)
## The teams help each other: jammed catapults stop the boulders on the gate, every fallen tower
## is one less ladder on the wall. With everything done, Rivett leads the last charge himself.
## In big fights the squad spreads out and everyone takes their own opponent (brawl).
## Nothing can fail for good: a broken gate gets patched, a wiped squad gets back up.


const TEAMS := [
	{"id": "gate", "name": "THE GATE", "floor": "castle", "toys": ["ellen", "william", "sheepy", "snorlax"], "col": Color(1.0, 0.56, 0.64)},
	{"id": "sabotage", "name": "SABOTAGE", "floor": "camp", "toys": ["rocket", "rudolph", "vanilia"], "col": Color(1.0, 0.72, 0.42)},
	{"id": "timetable", "name": "TIMETABLE", "floor": "tent", "toys": ["hedwig", "edith", "haneda"], "col": Color(0.56, 0.83, 1.0)},
]
# all in one valley: the castle in the south, the siege camp north-west, Rivett's camp north-east
const ORIGIN := {"castle": Vector3(0, 0, 0), "camp": Vector3(-34, 0, -112), "tent": Vector3(40, 0, -150)}
const WAVES := [
	{"title": "Six-oh-two, precisely", "rivett": "Wave one. Six-oh-two, precisely. Forward!", "grunts": 9},
	{"title": "Shields, throwers and ladders on the walls", "rivett": "Six-oh-five. Shields up! Ladders up!", "grunts": 7, "shields": 3, "throwers": 3, "ladders": true,
		"line": ["KING ALDWYN", "They're climbing my walls! Knock those ladders down!"]},
	{"title": "The battering ram", "rivett": "Six-oh-nine. Bring up the ram!", "grunts": 7, "shields": 2, "throwers": 3, "ram": true},
	{"title": "Sergeant Cogg's charge", "rivett": "Six-twelve. Sergeant Cogg, you have the field!", "grunts": 8, "shields": 4, "throwers": 3, "sergeant": true, "ladders": true,
		"line": ["SNORLAX", "He's got a moustache. I don't trust the moustache."]},
	{"title": "Captain Bolt and everything they've got", "rivett": "Six-fourteen. Captain Bolt, TAKE THAT GATE!", "grunts": 10, "shields": 4, "throwers": 4, "captain": true, "ram": true, "ladders": true,
		"line": ["ELLEN", "This is the big one. Ram, ladders, the lot. Everyone pick a fight!"]},
]
const FLOOR_NAMES := {"castle": "QUINCER CASTLE", "camp": "THE SIEGE CAMP", "tent": "RIVETT'S COMMAND CAMP"}
const TIN := Color(0.62, 0.65, 0.72)  # Tinselnee silver
const QUINCER := Color(0.85, 0.62, 0.25)  # Quincer gold-brown

var sun: DirectionalLight3D
var gate_wave := 0
var wave_break := 6.0  # seconds until the next wave
var gate_hp := 100.0
var gate_label: Label3D
var ram: Node3D
var ram_log: Node3D
var ram_on := false
var ram_hit_t := 3.0
var ladders := {}  # "a"/"b" -> {node, drop, up, t, left}
var knights: Array = []
var fuse_t := 0.0
var key_dropped := false
var flags_seen := {}  # test only
var boulder_t := 6.0
var assault_wave := 0
var nudged := false
var rivett = null
var towers := {}  # id -> Node3D
var catapults := {}  # id -> arm Node3D
var siege: Node3D  # Tinselnee's tents in the field outside the castle, shown when they attack

func _init() -> void:
	origin = ORIGIN
	floor_names = FLOOR_NAMES
	cur_floor = "castle"


func build() -> void:
	_build_env()
	_make_areas()
	_build_valley()
	_build_castle()
	_build_camp()
	_build_tent()
	for f in floors:
		Perf.merge_static(floors[f])
	_make_fade()

	# everyone arrives together in the courtyard; you lead the gate team
	var order := ["ellen", "william", "sheepy", "snorlax", "rocket", "rudolph", "vanilia", "hedwig", "edith", "haneda"]
	for i in order.size():
		var p := Vector3((i % 4) * 1.5 - 2.25, 0.1, -12.0 - (i / 4) * 1.6)
		var t = main._add_toy(order[i], p)
		t.reparent(floors["castle"])
		everyone.append(t)
	main.toys = everyone.slice(0, 4)
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": d["floor"], "idx": 0})
	_show_floor("castle")

func start() -> void:
	main.hud.mission = self
	# they've just come in through the gate: face the courtyard and the feast
	main.camera_rig.yaw = PI
	for t in everyone:
		t.face_yaw = PI
	main.camera_rig.cam.far = 420.0  # the whole valley, out to the hills
	main.hud.show_banner("CHAPTER 2", "Quincer · the siege", 3.5)
	_objective("Greet King Aldwyn at the feast tables")
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Quincer Castle. Just a routine visit: be polite, shake hands, eat whatever they give you.", 4.5)
	radio("ELLEN", "The king's the one at the table. He's always at the table.", 3.5)
	radio("KING ALDWYN", "SOFOSTAP! Come in, come in! Have a drumstick!", 3.5)

func _process(delta: float) -> void:
	_radio_tick(delta)
	var p = main.player
	if p == null:
		return
	match stage:
		"infiltrate":
			brawl = cur_floor == "castle"
			_warnings_tick(delta)
			_loud_tick()
			_fuse_tick(delta)
			_escape_tick()
			if cur_floor == "castle":
				_gate_tick(delta)
				_boulder_tick(delta)
		"assault":
			brawl = true
			_assault_tick()
	_prompt_tick(delta)

## Guards anywhere in the valley can spot the toy you're playing (if they're close enough
## and looking), unless it's in a hiding place.
func watch_targets(_f: String) -> Array:
	if main.player == null or in_lobby(main.player):
		return []
	return [main.player]


## The hiding places: the old ditch in front of the siege camp, and just outside the gap in
## the fence round Rivett's camp. Nobody can see into them.
func in_lobby(t) -> bool:
	var c: Vector3 = t.global_position - ORIGIN["camp"]
	if absf(c.x) < 4.5 and c.z > 20.5 and c.z < 27.0:
		return true
	var l: Vector3 = t.global_position - ORIGIN["tent"]
	return absf(l.x) < 3.5 and l.z > 12.0 and l.z < 18.0

func intensity() -> float:
	if stage == "assault" or (cur_floor == "castle" and stage == "infiltrate"):
		return 1.0 if not _area_enemies("castle").is_empty() else 0.4
	if loud.get(cur_floor, false):
		return 1.0
	if stage == "infiltrate":
		var worry := 0.0
		for e in _area_enemies(cur_floor):
			worry = maxf(worry, e.suspicion)
		return 0.15 + worry * 0.5
	return 0.12

## One valley: every part of it stays visible and running; this just says where you are.
func _show_floor(f: String) -> void:
	cur_floor = f
	for k in floors:
		floors[k].visible = true
		floors[k].process_mode = Node.PROCESS_MODE_INHERIT
	SFX.ambience("amb_field")

func team_status(i: int) -> String:
	if stage == "assault":
		return "Stop Rivett's charge!"
	if stage == "done":
		return "Done ✓"
	match teams[i]["def"]["id"]:
		"gate":
			if jobs.get("gate"):
				return "The gate held ✓"
			var g := "Gate %d%%" % int(gate_hp)
			if gate_wave == 0 or wave_break > 0.0:
				return "Wave %d/%d in %d · %s" % [gate_wave + 1, WAVES.size(), ceili(maxf(wave_break, 0.0)), g]
			var extra := ""
			if ram_on:
				extra = " · BREAK THE RAM!"
			elif _ladders_up() > 0:
				extra = " · TOPPLE THE LADDERS!"
			return "Wave %d/%d · %s%s" % [gate_wave, WAVES.size(), g, extra]
		"sabotage":
			if not (jobs.get("jam_a") and jobs.get("jam_b")):
				return "Take out a catapult crew, then Rocket jams it (%d/2)" % (int(jobs.get("jam_a", false)) + int(jobs.get("jam_b", false)))
			if not (jobs.get("bomb_a") and jobs.get("bomb_b")):
				return "Rudolph: plant bombs on the siege towers (%d/2)" % (int(jobs.get("bomb_a", false)) + int(jobs.get("bomb_b", false)))
			if fuse_t > 0.0:
				return "RUN! Away from the towers · %d" % ceili(fuse_t)
			if not jobs.get("camp_out"):
				return "Get back to the old ditch!"
			return "Sabotage done ✓"
		"timetable":
			if not jobs.get("perch"):
				return "Hedwig: scout from the lookout pole"
			if not jobs.get("key"):
				return "Take the chest key from Adjutant Plumb" + ("" if jobs.get("bell") else " · (Haneda can cut the bell first)")
			if not jobs.get("timetable"):
				return "Edith: open the iron chest and take the timetable"
			if not jobs.get("tent_out"):
				return "Escape through the gap in the fence!"
			return "Timetable done ✓"
	return ""


func _locked_reason(id: String) -> String:
	match id:
		"timetable":
			return "Locked: Hedwig must find it, and you need the adjutant's key" if not jobs.get("perch") else "Locked: take the key from Adjutant Plumb first"
		"bomb_a", "bomb_b":
			return "Locked: jam both catapults first, or the crews will see"
		"jam_a", "jam_b":
			return "Locked: take out the catapult crew first"
	return "Not yet"


func _meet_king() -> void:
	radio("KING ALDWYN", "Welcome to Quincer! Sit, sit. Try the pie. We were just about to start the third course—", 4.5, true)
	await get_tree().create_timer(4.5).timeout
	# the attack: horns, a boulder over the wall, silver tents out in the field
	siege.visible = true
	SFX.play("alarm", -4.0)
	FX.big_moment(Color(0.75, 0.8, 0.95))
	FX.burst(Vector3(6, 0.4, -6), "dust", true)
	FX.shake(0.5)
	main.hud.show_banner("ATTACK!", "Tinselnee is at the gate", 3.0)
	radio("HEDWIG", "Catapults! Siege towers! Silver soldiers coming out of the trees!", 3.5, true)
	radio("KING ALDWYN", "TINSELNEE?! During the PIE?!", 3.0)
	radio("PADDINGTON", "That's General Rivett's army. He runs everything by a timetable. Every charge, every catapult shot, on the minute.", 5.0)
	radio("ELLEN", "Then we break his timetable. Gate team holds here with the king's knights. Sabotage team, the siege camp. Edith's team goes after Rivett's own camp.", 6.0)
	radio("KING ALDWYN", "Knights! To the gate! I shall supervise from under the table.", 3.5)
	await get_tree().create_timer(10.0).timeout
	await _fade(true)
	# the sneaking teams slip out of the postern gate to their hiding places
	for tm in teams:
		var f: String = tm["floor"]
		var k := 0
		for t in tm["toys"]:
			t.reparent(floors[f])
			var start := Vector3((k - 1.5) * 1.3, 0.1, -12.0) if f == "castle" else Vector3((k - 1) * 1.2, 0.1, 22.5 if f == "camp" else 13.5)
			t.global_position = ORIGIN[f] + start
			t.velocity = Vector3.ZERO
			t.face_yaw = 0.0
			k += 1
	# each defender has a spot to hold between fights
	var posts := [Vector3(0, 0, -15), Vector3(-5, 0, -14), Vector3(5, 0, -14), Vector3(0, 0, -11)]
	for k in teams[0]["toys"].size():
		teams[0]["toys"][k].ai_post = posts[k]
	for k in 6:
		_knight_ally(Vector3(-10 + k * 4, 0.1, -16.5 - (k % 2) * 1.5))
	stage = "infiltrate"
	main.camera_rig.yaw = 0.0
	switch_team(0)
	wave_break = 6.0
	await _fade(false)
	main.hud.show_hint("Five waves are coming · everyone takes their own opponent · tabs switch teams")


# ---------- the gate: five waves, each with its own trick ----------

func _gate_tick(delta: float) -> void:
	if jobs.get("gate"):
		return
	_ram_tick(delta)
	_ladder_tick(delta)
	if gate_wave > 0 and wave_break <= 0.0:
		# the wave is over when the field is clear and nothing's still coming over the walls
		if not _area_enemies("castle").is_empty() or ram_on or _ladders_up() > 0:
			_refresh_objective()
			return
		_wave_cleared()
		return
	wave_break -= delta
	_refresh_objective()
	if wave_break <= 0.0:
		_start_wave()


func _start_wave() -> void:
	gate_wave += 1
	var w: Dictionary = WAVES[gate_wave - 1]
	radio("RIVETT", w["rivett"], 4.0, true)
	if w.has("line"):
		radio(w["line"][0], w["line"][1], 4.0)
	main.hud.show_banner("WAVE %d" % gate_wave, w["title"], 2.5)
	SFX.play("alarm", -10.0)
	var k := 0
	var extra := 2 if gate_hp <= 0.0 else 0  # the gate's down: more of them get in
	for i in w.get("grunts", 0) + extra:
		_field_soldier(0, k, "melee")
		k += 1
	for i in w.get("shields", 0):
		_field_soldier(0, k, "shield")
		k += 1
	for i in w.get("throwers", 0):
		_field_soldier(0, k, "ranged")
		k += 1
	if w.has("sergeant"):
		_named(_field_soldier(1, k, "melee"), "SERGEANT COGG")
		k += 1
	if w.has("captain"):
		_named(_field_soldier(2, k, "melee"), "CAPTAIN BOLT")
		k += 1
	if w.get("ladders", false):
		# each siege tower still standing puts a ladder against the wall
		for side in ["a", "b"]:
			if not jobs.get("bomb_" + side):
				_raise_ladder(side)
		if _ladders_up() == 0:
			radio("SHEEPY", "No ladders! The sabotage team's towers are down. Ha!", 3.0)
	if w.get("ram", false):
		_start_ram()
	_refresh_objective()


func _wave_cleared() -> void:
	main.hud.show_banner("WAVE %d HELD" % gate_wave, "", 2.0)
	for t in teams[0]["toys"] + knights:
		if t.is_down():
			t.revive(0.6)
	if gate_hp <= 0.0:
		gate_hp = 40.0
		radio("KING ALDWYN", "Knights! Patch that gate with the banquet tables! Not the pudding table!", 4.0, true)
	if gate_wave >= WAVES.size():
		jobs["gate"] = true
		radio("ELLEN", "That was their last wave. The gate held!", 3.5, true)
		radio("KING ALDWYN", "HUZZAH! Somebody bring me a drumstick, I'm faint with excitement.", 4.0)
		_refresh_objective()
		_check_assault()
		return
	wave_break = 9.0
	var chat := [
		["KING ALDWYN", "Wonderful! Again! Do it again!"],
		["WILLIAM", "They're testing us. The next lot will be cleverer."],
		["SNORLAX", "Can we eat between waves? I'm eating between waves."],
		["ELLEN", "Catch your breath. The gate's still standing."],
	]
	var c: Array = chat[(gate_wave - 1) % chat.size()]
	radio(c[0], c[1], 3.5)
	if gate_wave == 2 and not nudged:
		nudged = true
		radio("PADDINGTON", "Every tower the sabotage team blows up is one less ladder on your wall. Check on them between waves!", 5.0)
		main.hud.show_hint("Tap the team tabs at the top to switch teams")
	_refresh_objective()


## While the catapults work, boulders land in front of the gate. A red ring warns you first.
func _boulder_tick(delta: float) -> void:
	if jobs.get("jam_a") and jobs.get("jam_b") or jobs.get("gate"):
		return
	boulder_t -= delta
	if boulder_t > 0.0:
		return
	boulder_t = 9.0 if (jobs.get("jam_a") or jobs.get("jam_b")) else 5.5
	var p = main.player
	var at: Vector3 = p.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	at.z = clampf(at.z, -30.0, -6.0)
	at.y = 0.05
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.7
	tm.outer_radius = 2.0
	ring.mesh = tm
	ring.material_override = _glow(Color(1.0, 0.2, 0.15), 2.5)
	floors["castle"].add_child(ring)
	ring.global_position = at
	await get_tree().create_timer(1.3).timeout
	if not is_instance_valid(ring):
		return
	ring.queue_free()
	FX.burst(at + Vector3(0, 0.4, 0), "dust", true)
	SFX.at("el_dust", at)
	var src := Node3D.new()  # where the hit comes from, so the toys are knocked away from it
	floors["castle"].add_child(src)
	src.global_position = at
	for t in everyone + knights:
		if t.visible and (t.global_position - at).length() < 2.0 and not t.is_down():
			t.receive_hit(10.0, src, true)
	src.queue_free()
	for e in _area_enemies("castle"):
		if (e.global_position - at).length() < 2.0:
			e.take_hit(20.0, 20.0, (e.global_position - at).normalized() * 5.0, true)


# ---------- the battering ram ----------

func _start_ram() -> void:
	ram_on = true
	ram_hit_t = 3.0
	ram.position = Vector3(0, 0, -46)
	ram.visible = true
	_rearm("ram")
	radio("ELLEN", "BATTERING RAM! Get out there and smash it before it breaks the gate!", 4.0, true)
	for i in 3:
		_field_soldier(0, 20 + i, "shield", Vector3(-2.0 + i * 2.0, 0.1, -43.0))


func _ram_tick(delta: float) -> void:
	if not ram_on:
		return
	# it only rolls forward while nobody's standing in its way
	var blocked := false
	for t in teams[0]["toys"] + knights:
		if not t.is_down() and (t.global_position - ram.global_position).length() < 3.5:
			blocked = true
	if ram.position.z < -23.0:
		if not blocked:
			ram.position.z = minf(ram.position.z + delta * 1.1, -23.0)
	else:
		ram_hit_t -= delta
		ram_log.position.z = lerpf(ram_log.position.z, 0.6 if ram_hit_t > 0.4 else -0.6, 1.0 - exp(-8.0 * delta))
		if ram_hit_t <= 0.0:
			ram_hit_t = 3.0
			_hit_gate(8.0)
	_move_spot("ram", ram.global_position + Vector3(1.8, 0, 0))


func _do_ram() -> void:
	ram_on = false
	FX.burst(ram.global_position + Vector3(0, 1, 0), "dust", true)
	FX.burst(ram.global_position + Vector3(0, 1.5, 0), "fire", true)
	SFX.at("el_fire", ram.global_position)
	var tw := create_tween()
	tw.tween_property(ram, "rotation:z", 0.9, 0.5)
	tw.tween_property(ram, "position:y", -2.5, 0.8)
	tw.tween_callback(func(): ram.visible = false; ram.rotation.z = 0.0; ram.position.y = 0.0)
	radio("SHEEPY", "Ram's in splinters!", 2.5, true)
	_refresh_objective()


func _hit_gate(dmg: float) -> void:
	if gate_hp <= 0.0:
		return
	gate_hp = maxf(gate_hp - dmg, 0.0)
	FX.shake(0.35)
	FX.burst(ORIGIN["castle"] + Vector3(0, 1.5, -21.0), "dust", true)
	SFX.at("el_dust", ORIGIN["castle"] + Vector3(0, 1, -21))
	gate_label.text = "GATE %d%%" % int(gate_hp)
	if gate_hp <= 0.0:
		main.hud.show_banner("THE GATE'S BROKEN!", "Hold the courtyard!", 2.5)
		radio("KING ALDWYN", "My GATE! That gate was a wedding present!", 3.5, true)
	_refresh_objective()


# ---------- siege ladders ----------

func _raise_ladder(side: String) -> void:
	var l: Dictionary = ladders[side]
	l["up"] = true
	l["t"] = 1.5
	l["left"] = 5
	(l["node"] as Node3D).visible = true
	_rearm("ladder_" + side)
	radio("HEDWIG" if side == "a" else "SHEEPY", "Ladder on the %s wall! They're climbing over!" % ("left" if side == "a" else "right"), 3.0)


func _ladder_tick(delta: float) -> void:
	for side in ladders:
		var l: Dictionary = ladders[side]
		if not l["up"]:
			continue
		l["t"] -= delta
		if l["t"] <= 0.0 and l["left"] > 0:
			l["t"] = 3.2
			l["left"] -= 1
			# a soldier drops off the wall into the courtyard
			var top: Vector3 = l["drop"]
			var e = _field_soldier(0, 0, "melee", top)
			FX.puff(top + Vector3(0, 1.0, 0), Color(0.85, 0.88, 0.95), 12, 0.06)


func _ladders_up() -> int:
	var n := 0
	for side in ladders:
		if ladders[side]["up"]:
			n += 1
	return n


func _do_ladder(side: String) -> void:
	var l: Dictionary = ladders[side]
	l["up"] = false
	var node: Node3D = l["node"]
	var tw := create_tween()
	tw.tween_property(node, "rotation:x", -1.3, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): node.visible = false; node.rotation.x = 0.0)
	FX.burst(l["drop"] + Vector3(0, 1, 0), "dust", true)
	radio("WILLIAM", "Ladder's gone. Anyone on it is having a very bad day.", 3.0)
	_refresh_objective()


# ---------- allies ----------

## One of King Aldwyn's knights: fights beside the gate team, but you can't play as them.
func _knight_ally(pos: Vector3) -> void:
	var t = main.ToyScript.new()
	t.setup("knight", main)
	t.ally = true
	floors["castle"].add_child(t)
	t.global_position = pos
	t.camera_rig = main.camera_rig
	main.camera_rig.arm.add_excluded_object(t.get_rid())
	t.ai_post = pos
	main.allies.append(t)
	knights.append(t)


func _named(e, title: String):
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 40
	tag.outline_size = 10
	tag.modulate = Color(0.85, 0.9, 1.0)
	tag.pixel_size = 0.005
	tag.position.y = 2.3
	e.add_child(tag)
	return e


## Interactables that come and go (ladders, the ram, the key): make one usable again.
func _rearm(id: String) -> void:
	for s in spots:
		if s["id"] == id:
			s["finished"] = false


func _move_spot(id: String, pos: Vector3) -> void:
	for s in spots:
		if s["id"] == id:
			s["pos"] = pos
			(s["label"] as Label3D).global_position = pos + Vector3(0, 1.6, 0)


# ---------- sabotage ----------

func _crew_alive(at: Vector3) -> bool:
	for e in _area_enemies("camp"):
		if (e.global_position - (ORIGIN["camp"] + at)).length() < 6.0:
			return true
	return false


func _do_jam(id: String) -> void:
	jobs[id] = true
	var arm: Node3D = catapults.get(id)
	if arm:
		var tw := create_tween()
		tw.tween_property(arm, "rotation:x", -1.2, 0.5)
	FX.burst(main.player.global_position + Vector3(0, 1, 0), "magic")
	var both: bool = jobs.get("jam_a", false) and jobs.get("jam_b", false)
	if both:
		radio("ROCKET", "Both catapults jammed. A spanner in the gears, literally. No more boulders on the gate!", 4.5)
		radio("RUDOLPH", "My turn! Towers, here I come! The fuses are long, I promise. Mostly.", 4.0)
	else:
		radio("ROCKET", "One catapult down. Gears full of carrot. Don't ask, Vanilia's idea.", 4.0)
	_refresh_objective()


func _do_bomb(id: String) -> void:
	jobs[id] = true
	var both: bool = jobs.get("bomb_a", false) and jobs.get("bomb_b", false)
	if not both:
		radio("RUDOLPH", "First bomb planted. I'll light both fuses together, so they go up at once.", 4.0, true)
		_refresh_objective()
		return
	fuse_t = 12.0
	radio("RUDOLPH", "Both fuses lit! Twelve seconds! RUN!", 3.0, true)
	main.hud.show_banner("FUSES LIT!", "Get away from the towers", 2.0)
	_refresh_objective()


func _fuse_tick(delta: float) -> void:
	if fuse_t <= 0.0:
		return
	fuse_t -= delta
	_refresh_objective()
	if fuse_t > 0.0:
		return
	fuse_t = 0.0
	for id in towers:
		var tower: Node3D = towers[id]
		var at: Vector3 = tower.global_position
		FX.burst(at + Vector3(0, 2, 0), "fire", true)
		FX.burst(at + Vector3(0, 5, 0), "dust", true)
		SFX.at("el_fire", at)
		var tw := create_tween()
		tw.tween_property(tower, "rotation:z", 1.4, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(tower, "position:y", -6.0, 0.6)
		var src := Node3D.new()
		floors["camp"].add_child(src)
		src.global_position = at
		for t in teams[1]["toys"]:
			if (t.global_position - at).length() < 6.0 and not t.is_down():
				t.receive_hit(30.0, src, true)
		src.queue_free()
	FX.big_moment(Color(1.0, 0.6, 0.2))
	FX.shake(0.8)
	radio("RUDOLPH", "BOOM AND BOOM! Both towers down!", 3.0, true)
	radio("SHEEPY", "Gate team here. That's no more ladders on our wall. Nice work!", 3.5)
	radio("VANILIA", "And now the whole camp's awake. Back to the ditch!", 3.0)
	_area_alarm("camp")
	for k in 3:
		_trainee("camp", 0)
	_refresh_objective()


# ---------- the timetable ----------

func _do_perch() -> void:
	jobs["perch"] = true
	marked = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_marked(true)
	radio("HEDWIG", "From up here I can see both camps. Every guard is marked.", 4.0)
	radio("HEDWIG", "The timetable's in the iron chest, and the key hangs on Rivett's adjutant. Sunglasses, walking the tents.", 5.0)
	radio("EDITH", "Then we borrow it. Quietly.", 3.0)
	_refresh_objective()


func _drop_key(e) -> void:
	key_dropped = true
	_move_spot("key", e.global_position)
	radio("HANEDA", "Plumb's down. The key's on the ground, grab it!", 3.0)
	_refresh_objective()


func _do_key() -> void:
	jobs["key"] = true
	radio("EDITH", "Key. Now the chest.", 2.5)
	_refresh_objective()


func _do_timetable() -> void:
	jobs["timetable"] = true
	FX.burst(main.player.global_position + Vector3(0, 1, 0), "magic")
	radio("EDITH", "Got it. A whole book of timetables: every charge, every shot, to the minute.", 4.0, true)
	radio("TOP HAT", "THE CHEST IS OPEN! The General's timetable! Seal the camp!", 3.5)
	_area_alarm("tent")
	if jobs.get("bell"):
		radio("HANEDA", "They're trying to ring the bell. Good luck with that.", 3.5)
	else:
		radio("HANEDA", "The bell's ringing! More of them coming from the mess tent!", 3.5)
		for k in 4:
			_trainee("tent", 0)
	main.hud.show_banner("RUN!", "Out through the gap in the fence", 2.5)
	_refresh_objective()


func _do_bell() -> void:
	jobs["bell"] = true
	var b = get_node_or_null("tent/SignalBell")
	if b:
		var tw := create_tween()
		tw.tween_property(b, "position:y", 0.35, 0.4).set_trans(Tween.TRANS_BOUNCE)
	SFX.at("el_dust", ORIGIN["tent"] + Vector3(13, 1, -8))
	radio("HANEDA", "Rope cut. Their bell is in the mud. Nobody's ringing for help today.", 4.0)
	_refresh_objective()


## The sneaking teams finish by getting back out alive.
func _escape_tick() -> void:
	var p = main.player
	if cur_floor == "camp" and jobs.get("bomb_a") and jobs.get("bomb_b") and fuse_t <= 0.0 and not jobs.get("camp_out") and in_lobby(p):
		jobs["camp_out"] = true
		radio("ROCKET", "Everyone's in the ditch. Sabotage team, done and dusted. Literally dusted.", 4.0, true)
		_refresh_objective()
		_check_assault()
	if cur_floor == "tent" and jobs.get("timetable") and not jobs.get("tent_out") and in_lobby(p):
		jobs["tent_out"] = true
		radio("EDITH", "We're out, with the timetable. Rivett is going to be very, very late.", 4.0, true)
		_refresh_objective()
		_check_assault()


func _check_assault() -> void:
	if stage != "infiltrate":
		return
	for j in ["gate", "camp_out", "tent_out"]:
		if not jobs.get(j, false):
			return
	_start_assault()


func _start_assault() -> void:
	stage = "assault"
	await get_tree().create_timer(2.0).timeout
	radio("RIVETT", "WHERE IS MY TIMETABLE?! The charge was at six-fifteen! It is SIX-SIXTEEN!", 4.5, true)
	radio("RIVETT", "Fine! I shall lead it myself! EVERYONE, AT THE GATE, NOW!", 3.5)
	radio("ELLEN", "That's Rivett himself. Everyone, back to the gate!", 3.5)
	main.hud.show_banner("RIVETT CHARGES!", "All teams to the gate", 3.0)
	FX.big_moment(Color(0.75, 0.8, 0.95))
	await _fade(true)
	for f in ["camp", "tent"]:
		for e in _area_enemies(f):
			e.queue_free()
	for e in _area_enemies("castle"):
		e.queue_free()
	var k := 0
	for t in everyone:
		t.reparent(floors["castle"])
		if t.is_down():
			t.revive(0.8)
		t.global_position = Vector3((k % 5) * 1.4 - 2.8, 0.1, -10.0 + (k / 5) * 1.5)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = t.global_position
		k += 1
	for kn in knights:
		if kn.is_down():
			kn.revive(1.0)
	team_i = -1
	_show_floor("castle")
	main.toys = everyone
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(0)
	main.camera_rig.yaw = 0.0
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_objective("Stop Rivett's charge!")
	await _fade(false)
	# the king sends out the whole garrison: six more knights join the line
	for n in 6:
		_knight_ally(Vector3(-12 + n * 4.8, 0.1, -22.0))
	radio("KING ALDWYN", "KNIGHTS OF QUINCER! Out you go! All of you! Mind the pudding!", 4.0)
	assault_wave = 1
	for i in 16:
		_field_soldier(1 if i % 8 == 0 else 0, i, ["melee", "shield", "melee", "ranged"][i % 4], _field_spot(i, -42.0))


func _assault_tick() -> void:
	if assault_wave == 0 or not _area_enemies("castle").is_empty():
		return
	if assault_wave == 1:
		assault_wave = 2
		radio("ELLEN", "First line's down! Here comes the next lot!", 3.0)
		main.hud.show_banner("THE SECOND LINE", "Shields and catapult crews", 2.5)
		for i in 14:
			_field_soldier(1 if i % 7 == 0 else 0, i, ["shield", "melee", "ranged", "melee"][i % 4], _field_spot(i, -44.0))
		_named(_field_soldier(2, 14, "melee", Vector3(-8, 0.1, -50)), "CAPTAIN BOLT")
	elif assault_wave == 2:
		assault_wave = 3
		radio("RIVETT", "Step aside! A general is ALWAYS punctual for his own charge!", 4.0, true)
		radio("WILLIAM", "Top hat and sunglasses. That's him. Everyone pick a fight and leave Rivett to whoever's closest!", 4.5)
		main.hud.show_banner("GENERAL RIVETT", "His honour guard is with him", 2.5)
		for i in 12:
			_field_soldier(1 if i % 4 == 0 else 0, i, "melee" if i % 3 else "ranged", _field_spot(i, -46.0))
		_named(_field_soldier(2, 12, "melee", Vector3(6, 0.1, -52)), "SERGEANT COGG")
		rivett = _named(_field_soldier(3, 13, "melee", Vector3(0, 0.1, -54)), "GENERAL RIVETT")
	elif assault_wave == 3:
		assault_wave = 4
		_finish()


func _finish() -> void:
	stage = "done"
	brawl = false
	_objective("Chapter 2 complete")
	main.hud.show_banner("QUINCER HOLDS", "The siege is broken · Chapter 2", 6.0)
	SFX.play("victory")
	FX.unlock("chapter2")
	radio("RIVETT", "This is... this is NOT on the schedule! Retreat! RETREAT! At... at some time!", 4.5, true)
	radio("DRAGON", "They're running back over the line. Quincer is safe. Well done, everyone.", 4.0)
	radio("KING ALDWYN", "Marvellous! A feast for SOFOSTAP! Another one, I mean. The pudding is still warm.", 4.5)
	radio("EDITH", "One thing bothers me. Rivett's timetable has a page for Moonlit, too. Glenwood Village.", 5.0)
	radio("ELLEN", "Then we read every page of it. New entry in the Moonlit Archives.", 4.0)


## Spread a line of soldiers right across the field in front of the gate, a little ragged.
func _field_spot(i: int, z: float) -> Vector3:
	return Vector3((i % 8) * 4.0 - 14.0 + (i / 8) * 2.0, 0.1, z - (i / 8) * 3.5 - (i % 3) * 0.8)


func _field_soldier(rank: int, k: int, kind := "melee", at = null):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors["castle"].add_child(e)
	_dress(e)
	e.floor_id = "castle"
	var pos: Vector3 = at if at != null else Vector3((k % 8) * 1.7 - 5.95, 0.1, -40.0 - (k / 8) * 1.9)
	e.global_position = ORIGIN["castle"] + pos
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.88, 0.95), 10, 0.05)
	return e


## Tinselnee's soldiers wear silver felt and a little steel helmet.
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
	if e.rank == 0 or e.rank == 1:
		var helm := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.2
		hm.height = 0.2
		hm.is_hemisphere = true
		helm.mesh = hm
		helm.material_override = _mat(Color(0.7, 0.72, 0.78), 0.35, 0.8)
		helm.position = Vector3(0, 0.86, 0)
		body.add_child(helm)

## Top hats calling for help. Once Haneda has cut the signal bell, nobody hears them.
func reinforce(pos: Vector3, count: int) -> void:
	if jobs.get("bell"):
		main.hud.show_banner("NO ANSWER", "The signal bell is cut", 1.5)
		return
	var f := cur_floor
	for k in floors:
		if (pos - ORIGIN[k]).length() < 100.0:
			f = k
	if f == "castle":
		for i in count:
			_field_soldier(0, i)
		return
	for i in count:
		_trainee(f, 0)

func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.28, 0.36, 0.62)
	ps.sky_horizon_color = Color(1.0, 0.66, 0.42)
	ps.ground_horizon_color = Color(0.7, 0.5, 0.36)
	ps.ground_bottom_color = Color(0.2, 0.17, 0.14)
	ps.sun_angle_max = 20.0
	sky.sky_material = ps
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.62, 0.6)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.5, 0.48)
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# a low sunset sun behind the castle, so the attackers come out of the glare
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 1.1
	sun.shadow_enabled = not main.lite
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-14, 9, -30), Vector3.ZERO)

func _crenellated_wall(f: String, a: Vector2, b: Vector2, stone: Material, h := 6.0) -> void:
	var c := (a + b) * 0.5
	var len := (b - a).length()
	var horizontal := absf(b.x - a.x) > absf(b.y - a.y)
	_box(f, Vector3(len + 1.2, h, 1.2) if horizontal else Vector3(1.2, h, len + 1.2), Vector3(c.x, h * 0.5, c.y), stone)
	var n := int(len / 1.6)
	for i in n + 1:
		var t := float(i) / maxf(n, 1)
		var p := a.lerp(b, t)
		_box(f, Vector3(0.8, 0.7, 1.3), Vector3(p.x, h + 0.35, p.y), stone, false)

func _tower(f: String, at: Vector2, r: float, h: float, stone: Material, roof: Material) -> void:
	_cyl(f, r, r * 1.08, h, Vector3(at.x, h * 0.5, at.y), stone, 14)
	_cyl(f, 0.0, r * 1.3, r * 2.0, Vector3(at.x, h + r, at.y), roof, 14, false)

func _build_castle() -> void:
	var f := "castle"
	var stone := Perf.surface("rock", Color(0.66, 0.6, 0.52), 0.9)
	var roof := Plush.fabric(Color(0.55, 0.22, 0.18))
	_box(f, Vector3(40, 0.04, 40), Vector3(0, 0.02, 0), Perf.surface("concrete", Color(0.6, 0.56, 0.5), 0.9), false)
	# curtain walls, a gap for the gate in the north wall
	_crenellated_wall(f, Vector2(-20, -20), Vector2(-3.4, -20), stone)
	_crenellated_wall(f, Vector2(3.4, -20), Vector2(20, -20), stone)
	_crenellated_wall(f, Vector2(-20, 20), Vector2(20, 20), stone)
	_crenellated_wall(f, Vector2(-20, -20), Vector2(-20, 20), stone)
	_crenellated_wall(f, Vector2(20, -20), Vector2(20, 20), stone)
	for c in [Vector2(-20, -20), Vector2(20, -20), Vector2(-20, 20), Vector2(20, 20)]:
		_tower(f, c, 2.4, 8.5, stone, roof)
	# the gatehouse, portcullis raised
	for side in [-1.0, 1.0]:
		_box(f, Vector3(3.0, 9.0, 4.0), Vector3(side * 4.9, 4.5, -20), stone)
	_box(f, Vector3(12.8, 2.2, 4.0), Vector3(0, 8.0, -20), stone)
	var iron := _mat(Color(0.2, 0.2, 0.22), 0.5, 0.7)
	for x in range(-3, 4):
		_box(f, Vector3(0.12, 2.0, 0.12), Vector3(x * 0.95, 6.0, -21.6), iron, false)
	_box(f, Vector3(6.6, 0.14, 0.14), Vector3(0, 5.2, -21.6), iron, false)
	_sign(f, "QUINCER", Vector3(0, 7.9, -22.05), PI, Color(1.0, 0.85, 0.5), 80)
	for x in [-10.0, 10.0]:
		_banner(f, Vector3(x, 4.2, -20.65), QUINCER)
		_banner(f, Vector3(x, 4.2, 20.65), QUINCER)
	# the great hall at the back, and the king's feast out in the courtyard
	_box(f, Vector3(18, 7, 6), Vector3(0, 3.5, 16.5), stone)
	var hall_roof := _cyl(f, 0.0, 9.5, 4.0, Vector3(0, 9.0, 16.5), roof, 4, false)
	hall_roof.rotation.y = PI * 0.25
	_box(f, Vector3(3.0, 3.6, 0.2), Vector3(0, 1.8, 13.4), _mat(Color(0.35, 0.22, 0.12)), false)
	var wood := Perf.surface("planks", Color(0.55, 0.38, 0.24), 0.7)
	for side in [-1.0, 1.0]:
		_box(f, Vector3(1.2, 0.8, 7.0), Vector3(side * 4.0, 0.4, 7.0), wood)
		for z in [4.5, 6.0, 7.5, 9.0]:
			var food := Plush.fabric([Color(0.85, 0.55, 0.25), Color(0.9, 0.3, 0.25), Color(0.95, 0.85, 0.5), Color(0.5, 0.75, 0.3)][int(z) % 4])
			_cyl(f, 0.22, 0.18, 0.2, Vector3(side * 4.0, 0.9, z), food, 10, false)
	_box(f, Vector3(4.0, 0.8, 1.2), Vector3(0, 0.4, 11.2), wood)
	_build_king(Vector3(0, 0, 12.2))
	# Quincer knights on the walls (they cheer; the toys do the fighting)
	for x in [-14.0, -8.0, 8.0, 14.0]:
		_knight(Vector3(x, 6.0, -19.6))
	_torch(f, Vector3(-3.6, 0, -17.6))
	_torch(f, Vector3(3.6, 0, -17.6))
	_light(f, Vector3(0, 3.0, -16.5), Color(1.0, 0.72, 0.4), 1.8, 10.0)
	_light(f, Vector3(0, 3.0, 8.0), Color(1.0, 0.75, 0.45), 1.5, 12.0)
	# Tinselnee out in the field: silver tents and banners, hidden until the attack
	siege = Node3D.new()
	siege.name = "Siege"
	floors[f].add_child(siege)
	var before: int = floors[f].get_child_count()
	for i in 7:
		var x := -30.0 + i * 10.0
		_tent(f, Vector3(x, 0, -58.0 - (i % 2) * 5.0), 2.6, TIN)
		_banner(f, Vector3(x + 2.5, 1.6, -55.0), TIN)
	while floors[f].get_child_count() > before:
		floors[f].get_child(before).reparent(siege)
	siege.visible = false
	stairs[f] = ORIGIN[f] + Vector3(0, 0, -40)
	gate_label = Label3D.new()
	gate_label.text = "GATE 100%"
	gate_label.font_size = 56
	gate_label.outline_size = 10
	gate_label.modulate = Color(1.0, 0.85, 0.5)
	gate_label.pixel_size = 0.006
	floors[f].add_child(gate_label)
	gate_label.global_position = ORIGIN[f] + Vector3(0, 7.0, -17.9)
	_build_ram()
	_build_ladder("a", -12.0)
	_build_ladder("b", 12.0)
	_spot("king", f, Vector3(0, 0, 10.2), "KING ALDWYN", "Hold to greet King Aldwyn", "", 0.8,
		func(): return stage == "arrive",
		func(): _meet_king(), Color(1.0, 0.85, 0.35))

func _build_ram() -> void:
	var f := "castle"
	ram = Node3D.new()
	ram.set_meta("keep", true)
	floors[f].add_child(ram)
	ram.position = Vector3(0, 0, -46)
	var wood := Perf.surface("planks", Color(0.5, 0.36, 0.22), 0.8)
	var hide := Plush.fabric(TIN.darkened(0.25))
	var add := func(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, parent: Node3D = ram) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		parent.add_child(mi)
		return mi
	var roof := BoxMesh.new()
	roof.size = Vector3(3.0, 0.25, 5.0)
	add.call(roof, hide, Vector3(0, 2.6, 0), Vector3(0, 0, 0))
	var post := BoxMesh.new()
	post.size = Vector3(0.2, 2.4, 0.2)
	for x in [-1.3, 1.3]:
		for z in [-2.2, 2.2]:
			add.call(post, wood, Vector3(x, 1.3, z))
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.5
	wheel.bottom_radius = 0.5
	wheel.height = 0.2
	for x in [-1.45, 1.45]:
		for z in [-1.8, 1.8]:
			add.call(wheel, wood, Vector3(x, 0.5, z), Vector3(0, 0, PI * 0.5))
	ram_log = Node3D.new()
	ram.add_child(ram_log)
	ram_log.position = Vector3(0, 1.4, 0.6)
	var log := CylinderMesh.new()
	log.top_radius = 0.32
	log.bottom_radius = 0.32
	log.height = 5.0
	add.call(log, wood, Vector3.ZERO, Vector3(PI * 0.5, 0, 0), ram_log)
	var head := SphereMesh.new()
	head.radius = 0.45
	head.height = 0.7
	add.call(head, _mat(Color(0.7, 0.72, 0.78), 0.35, 0.8), Vector3(0, 0, 2.6), Vector3.ZERO, ram_log)
	ram.visible = false
	_spot("ram", f, Vector3(1.8, 0, -46), "BREAK THE RAM", "Hold to smash the battering ram", "", 2.0,
		func(): return ram_on,
		func(): _do_ram(), Color(1.0, 0.55, 0.3))


## A siege ladder hooked over the north wall: soldiers climb it and drop into the courtyard
## until someone inside knocks it off.
func _build_ladder(side: String, x: float) -> void:
	var f := "castle"
	var node := Node3D.new()
	node.set_meta("keep", true)
	floors[f].add_child(node)
	node.position = Vector3(x, 6.6, -19.6)
	var wood := _mat(Color(0.5, 0.36, 0.22))
	for rx in [-0.4, 0.4]:
		var rail := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 8.0, 0.12)
		rail.mesh = bm
		rail.material_override = wood
		rail.position = Vector3(rx, -3.6, -1.6)
		rail.rotation.x = 0.42
		node.add_child(rail)
	for k in 9:
		var rung := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.8, 0.08, 0.08)
		rung.mesh = rm
		rung.material_override = wood
		var t := float(k) / 8.0
		rung.position = Vector3(0, -t * 7.4 + 0.1, -t * 3.2)
		node.add_child(rung)
	node.visible = false
	ladders[side] = {"node": node, "drop": Vector3(x, 0.1, -17.2), "up": false, "t": 0.0, "left": 0}
	var sd := side
	_spot("ladder_" + side, f, Vector3(x, 0, -17.6), "TOPPLE LADDER", "Hold to shove the ladder off the wall", "", 1.2,
		func(): return ladders[sd]["up"],
		func(): _do_ladder(sd), Color(1.0, 0.55, 0.3))


# ---------- the valley round everything ----------

## An invisible wall at the edge of the valley.
func _wall_off(size: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	floors["castle"].add_child(sb)
	sb.global_position = pos
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)


func _build_valley() -> void:
	var f := "castle"
	var grass := _mat(Color(0.38, 0.52, 0.27), 0.95)
	_box(f, Vector3(240, 1, 280), Vector3(0, -0.5, -80), grass)
	# keep everyone in the valley
	_wall_off(Vector3(240, 6, 1), Vector3(0, 3, 58))
	_wall_off(Vector3(240, 6, 1), Vector3(0, 3, -218))
	_wall_off(Vector3(1, 6, 280), Vector3(-118, 3, -80))
	_wall_off(Vector3(1, 6, 280), Vector3(118, 3, -80))
	# the road north from the gate, forking to the two camps
	var dirt := _mat(Color(0.52, 0.42, 0.3), 0.95)
	_box(f, Vector3(7, 0.03, 60), Vector3(0, 0.02, -50), dirt, false)
	var fork_a := _box(f, Vector3(6, 0.03, 26), Vector3(-10, 0.02, -86), dirt, false)
	fork_a.rotation.y = 0.75
	var fork_b := _box(f, Vector3(6, 0.03, 70), Vector3(20, 0.02, -108), dirt, false)
	fork_b.rotation.y = -0.38
	# hills and mountains all round, so the valley feels big
	var hill_cols := [Color(0.34, 0.47, 0.26), Color(0.3, 0.42, 0.25), Color(0.42, 0.45, 0.38)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 26:
		var a := float(i) / 26.0 * TAU
		var r := rng.randf_range(150.0, 175.0)
		var at := Vector3(sin(a) * r * 0.85, 0, -80 + cos(a) * r)
		var h := rng.randf_range(25.0, 55.0) * (1.4 if at.z < -150 else 1.0)
		var rad := rng.randf_range(28.0, 42.0)
		_cyl(f, 0.0, rad, h, at + Vector3(0, h * 0.5 - 1.0, 0), Plush.fabric(hill_cols[i % 3]), 9, false)
		if at.z < -150:
			_cyl(f, 0.0, rad * 0.3, h * 0.25, at + Vector3(0, h - h * 0.125 - 1.0, 0), Plush.fabric(Color(0.95, 0.95, 0.97)), 9, false)
	# woods along both sides
	var trunk := _mat(Color(0.4, 0.28, 0.18))
	var leaves := [Plush.fabric(Color(0.2, 0.4, 0.2)), Plush.fabric(Color(0.26, 0.46, 0.22))]
	for i in 70:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(72, 110), 0, rng.randf_range(-200, 40))
		var h := rng.randf_range(5, 9)
		_cyl(f, 0.2, 0.3, 2.0, at + Vector3(0, 1.0, 0), trunk, 6, false)
		_cyl(f, 0.0, h * 0.35, h, at + Vector3(0, 2.0 + h * 0.5, 0), leaves[i % 2], 7, false)
	# Quincer town outside the west wall: little houses and a windmill
	var walls := [Plush.fabric(Color(0.92, 0.86, 0.72)), Plush.fabric(Color(0.85, 0.78, 0.62))]
	var roofs := [Plush.fabric(Color(0.55, 0.22, 0.18)), Plush.fabric(Color(0.45, 0.3, 0.2))]
	for i in 14:
		var at := Vector3(-30 - (i % 4) * 9.0 - rng.randf_range(0, 3), 0, 18 - (i / 4) * 11.0)
		var w := rng.randf_range(4.0, 6.0)
		_box(f, Vector3(w, 3.2, w * 0.8), at + Vector3(0, 1.6, 0), walls[i % 2])
		var rf := _cyl(f, 0.0, w * 0.75, 2.2, at + Vector3(0, 4.3, 0), roofs[i % 2], 4, false)
		rf.rotation.y = PI * 0.25
	_cyl(f, 1.6, 2.4, 9.0, Vector3(-64, 4.5, -18), walls[0], 10)
	for k in 4:
		var blade := _box(f, Vector3(0.6, 6.0, 0.1), Vector3(-64, 8.0, -15.4), Plush.fabric(Color(0.95, 0.93, 0.88)), false)
		blade.rotation.z = k * PI * 0.5 + 0.3
	# the battlefield between the gate and the camps: barricades, carts, burning hay
	var stake := _mat(Color(0.42, 0.3, 0.2))
	for x in [-26.0, -18.0, 16.0, 24.0]:
		for k in 3:
			var sp := _box(f, Vector3(0.18, 0.18, 3.2), Vector3(x + k * 0.9, 0.8, -32.0), stake, false)
			sp.rotation = Vector3(0.6 if k % 2 else -0.6, 0, 0)
		_box(f, Vector3(3.2, 0.2, 0.2), Vector3(x + 0.9, 0.8, -32.0), stake)
	var cart := Perf.surface("planks", Color(0.5, 0.36, 0.22), 0.8)
	for c in [Vector3(-12, 0, -52), Vector3(14, 0, -60), Vector3(-30, 0, -70), Vector3(30, 0, -45)]:
		var cb := _box(f, Vector3(2.4, 1.0, 3.6), c + Vector3(0, 0.8, 0), cart)
		cb.rotation.y = c.x * 0.1
		var wheel := _cyl(f, 0.5, 0.5, 0.2, c + Vector3(1.3, 0.5, 0.8), cart, 10, false)
		wheel.rotation.z = PI * 0.5
	for h in [Vector3(8, 0, -66), Vector3(-20, 0, -40), Vector3(36, 0, -80), Vector3(-40, 0, -62)]:
		_cyl(f, 1.1, 1.3, 1.6, h + Vector3(0, 0.8, 0), Plush.fabric(Color(0.85, 0.7, 0.35)), 10)
		_box(f, Vector3(1.4, 1.0, 1.4), h + Vector3(0, 2.0, 0), _glow(Color(1.0, 0.45, 0.12), 3.0), false)
	_light(f, Vector3(8, 3, -66), Color(1.0, 0.55, 0.25), 2.0, 12.0)
	_light(f, Vector3(-40, 3, -62), Color(1.0, 0.55, 0.25), 2.0, 12.0)
	# a stream between the siege camp and Rivett's camp, with a little bridge
	var water := _mat(Color(0.25, 0.5, 0.65), 0.1, 0.2)
	var st := _box(f, Vector3(4, 0.04, 90), Vector3(8, 0.025, -140), water, false)
	st.rotation.y = 0.12
	_box(f, Vector3(5, 0.25, 5.5), Vector3(10, 0.12, -128), cart)
	# rocks scattered about
	var rock := Perf.surface("rock", Color(0.5, 0.48, 0.45), 0.95)
	for i in 20:
		var at := Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-190, -30))
		if absf(at.x) < 5.0 or (at - Vector3(-34, 0, -112)).length() < 34.0 or (at - Vector3(40, 0, -150)).length() < 26.0:
			continue
		var r := rng.randf_range(0.8, 2.2)
		var rb := _cyl(f, r * 0.6, r, r * 1.2, at + Vector3(0, r * 0.5, 0), rock, 7)
		rb.rotation.y = r


func _build_king(local: Vector3) -> void:
	var king := Plush.make_simple({"col": Color(0.72, 0.45, 0.3), "belly": Color(0.95, 0.85, 0.7), "body": Vector3(0.42, 0.36, 0.38), "head_r": 0.22, "ears": "round"})
	king.scale = Vector3.ONE * 1.9
	floors["castle"].add_child(king)
	king.global_position = ORIGIN["castle"] + local
	king.rotation.y = PI
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.17
	cm.bottom_radius = 0.14
	cm.height = 0.14
	cm.radial_segments = 8
	crown.mesh = cm
	crown.material_override = _mat(Color(1.0, 0.8, 0.25), 0.3, 0.9)
	king.add_child(crown)
	crown.position = Vector3(0, 1.32, 0)
	var cape := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.7, 0.75, 0.05)
	cape.mesh = cb
	cape.material_override = Plush.fabric(Color(0.6, 0.12, 0.2))
	king.add_child(cape)
	cape.position = Vector3(0, 0.55, 0.36)
	_sign("castle", "KING ALDWYN THE STOUT", local + Vector3(0, 3.4, 0), PI, Color(1.0, 0.88, 0.55), 40)

func _knight(local: Vector3) -> void:
	var k := Plush.make_simple({"col": Color(0.55, 0.42, 0.3), "body": Vector3(0.24, 0.26, 0.22), "head_r": 0.16, "ears": "round"})
	k.scale = Vector3.ONE * 1.3
	floors["castle"].add_child(k)
	k.global_position = ORIGIN["castle"] + local
	k.rotation.y = PI
	var helm := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.19
	hm.height = 0.24
	helm.mesh = hm
	helm.material_override = _mat(Color(0.75, 0.6, 0.3), 0.4, 0.7)
	k.add_child(helm)
	helm.position = Vector3(0, 0.86, 0)

func _build_camp() -> void:
	var f := "camp"
	_box(f, Vector3(40, 0.03, 30), Vector3(0, 0.02, -8), _mat(Color(0.48, 0.4, 0.3)), false)
	# the hiding ditch the team starts in, with a hedge in front of it
	_box(f, Vector3(9, 0.03, 4), Vector3(0, 0.03, 22.5), _mat(Color(0.32, 0.26, 0.2)), false)
	var hedge := Plush.fabric(Color(0.22, 0.38, 0.2))
	_box(f, Vector3(4.0, 1.3, 1.0), Vector3(-3.5, 0.65, 20.0), hedge)
	_box(f, Vector3(4.0, 1.3, 1.0), Vector3(3.5, 0.65, 20.0), hedge)
	_sign(f, "the old ditch", Vector3(0, 1.6, 20.6), 0.0, Color(0.9, 0.95, 0.8), 36)
	# palisade round the back and sides
	var stake := _mat(Color(0.42, 0.3, 0.2))
	for i in 22:
		var x := -30.0 + i * 2.85
		_cyl(f, 0.0, 0.25, 2.6, Vector3(x, 1.3, -30.0), stake, 6)
	for i in 18:
		var z := -28.0 + i * 2.85
		_cyl(f, 0.0, 0.25, 2.6, Vector3(-30.0, 1.3, z), stake, 6)
		_cyl(f, 0.0, 0.25, 2.6, Vector3(30.0, 1.3, z), stake, 6)
	# tents for cover, and the big barracks tent reinforcements pour out of
	for t in [Vector3(-18, 0, 6), Vector3(-6, 0, 10), Vector3(7, 0, 4), Vector3(18, 0, 9), Vector3(-20, 0, -8), Vector3(2, 0, -4), Vector3(20, 0, -6)]:
		_tent(f, t, 2.2, TIN.lerp(Color(0.85, 0.85, 0.9), randf() * 0.4))
	_tent(f, Vector3(0, 0, -24), 4.5, TIN.darkened(0.15))
	_sign(f, "BARRACKS", Vector3(0, 4.0, -19.5), 0.0, Color(0.85, 0.9, 1.0), 44)
	stairs[f] = ORIGIN[f] + Vector3(0, 0, -18.5)
	# crates and barrels to hide behind
	var crate := Perf.surface("planks", Color(0.6, 0.45, 0.28), 0.8)
	for c in [Vector3(-10, 0, 14), Vector3(-9, 0, 15.2), Vector3(11, 0, 13), Vector3(-2, 0, 2), Vector3(13, 0, -2), Vector3(-13, 0, -2)]:
		_box(f, Vector3(1.2, 1.2, 1.2), c + Vector3(0, 0.6, 0), crate)
	# two clockwork catapults and two siege towers
	_catapult("jam_a", Vector3(-12, 0, -6), 0.4)
	_catapult("jam_b", Vector3(11, 0, -12), -0.3)
	_siege_tower("bomb_a", Vector3(-8, 0, -18))
	_siege_tower("bomb_b", Vector3(15, 0, -20))
	_torch(f, Vector3(-4, 0, 6))
	_torch(f, Vector3(5, 0, -10))
	_light(f, Vector3(-4, 2.5, 6), Color(1.0, 0.75, 0.45), 1.6, 10.0)
	_light(f, Vector3(5, 2.5, -10), Color(1.0, 0.75, 0.45), 1.6, 10.0)
	# guards
	_guard(f, Vector3(-6, 0, 6), 0, 0.0, [Vector2(-12, 6), Vector2(2, 6)])
	_guard(f, Vector3(8, 0, 0), 0, 0.0, [Vector2(8, -2), Vector2(16, 6)])
	_guard(f, Vector3(-12, 0, -2.5), 0, PI)
	_guard(f, Vector3(11, 0, -8.5), 0, PI * 0.8)
	_guard(f, Vector3(-4, 0, -16), 1, 0.0, [Vector2(-10, -14), Vector2(10, -16)])
	_guard(f, Vector3(14, 0, -16), 0, PI)
	_guard(f, Vector3(-17, 0, 12), 0, -PI * 0.5)
	# each catapult has a second crewman working the winch
	_guard(f, Vector3(-14.5, 0, -8), 0, PI * 0.6)
	_guard(f, Vector3(13.5, 0, -14), 0, -PI * 0.7)

func _catapult(id: String, local: Vector3, yaw: float) -> void:
	var f := "camp"
	var wood := Perf.surface("planks", Color(0.5, 0.35, 0.22), 0.8)
	var steel := _mat(Color(0.7, 0.72, 0.78), 0.35, 0.8)
	var base := _box(f, Vector3(2.4, 0.6, 3.4), local + Vector3(0, 0.5, 0), wood)
	base.rotation.y = yaw
	for side in [-1.0, 1.0]:
		var w := _cyl(f, 0.55, 0.55, 0.2, local + Vector3(side * 1.3, 0.55, 0), steel, 10, false)
		w.rotation.z = PI * 0.5
	var axle := _cyl(f, 0.12, 0.12, 2.6, local + Vector3(0, 1.3, 0.6), steel, 10, false)
	axle.rotation.z = PI * 0.5
	# the throwing arm, which slumps when Rocket jams the gears
	var pivot := Node3D.new()
	floors[f].add_child(pivot)
	pivot.global_position = ORIGIN[f] + local + Vector3(0, 1.3, 0.6)
	pivot.rotation = Vector3(0.5, yaw, 0)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.25, 0.25, 3.6)
	arm.mesh = am
	arm.material_override = wood
	arm.position = Vector3(0, 0, -1.5)
	pivot.add_child(arm)
	var cup := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.45
	cm.height = 0.5
	cup.mesh = cm
	cup.material_override = _mat(Color(0.55, 0.52, 0.48))
	cup.position = Vector3(0, 0.3, -3.2)
	pivot.add_child(cup)
	catapults[id] = pivot
	_spot(id, f, local + Vector3(0, 0, 2.2), "JAM GEARS", "Hold to jam the catapult's clockwork", "rocket", 2.5,
		func(): return not _crew_alive(local),
		func(): _do_jam(id), Color(0.5, 0.9, 1.0))

func _siege_tower(id: String, local: Vector3) -> void:
	var f := "camp"
	var root := Node3D.new()
	floors[f].add_child(root)
	root.global_position = ORIGIN[f] + local
	var wood := Perf.surface("planks", Color(0.5, 0.36, 0.22), 0.8)
	var plate := _mat(Color(0.72, 0.74, 0.8), 0.35, 0.8)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.6, 9.0, 3.6)
	body.mesh = bm
	body.material_override = wood
	body.position.y = 4.5
	root.add_child(body)
	for y in [2.0, 5.0, 8.0]:
		var band := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(3.75, 0.4, 3.75)
		band.mesh = pm
		band.material_override = plate
		band.position.y = y
		root.add_child(band)
	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.2, 0.8, 0.05)
	flag.mesh = fm
	flag.material_override = Plush.fabric(TIN.lightened(0.2))
	flag.position = Vector3(0.6, 10.0, 0)
	root.add_child(flag)
	var sb := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.6, 9.0, 3.6)
	col.shape = sh
	col.position.y = 4.5
	sb.add_child(col)
	root.add_child(sb)
	towers[id] = root
	_spot(id, f, local + Vector3(0, 0, 2.6), "PLANT BOMB", "Hold to plant a bomb on the siege tower", "rudolph", 2.5,
		func(): return jobs.get("jam_a", false) and jobs.get("jam_b", false),
		func(): _do_bomb(id), Color(1.0, 0.55, 0.3))

func _build_tent() -> void:
	var f := "tent"
	_box(f, Vector3(36, 0.03, 26), Vector3(0, 0.02, -2), _mat(Color(0.5, 0.42, 0.32)), false)
	# palisade with a gap in the south side, where the team sneaks in
	var stake := _mat(Color(0.42, 0.3, 0.2))
	for i in 14:
		var x := -19.0 + i * 2.9
		_cyl(f, 0.0, 0.25, 2.8, Vector3(x, 1.4, -16.0), stake, 6)
		if absf(x) > 3.0:
			_cyl(f, 0.0, 0.25, 2.8, Vector3(x, 1.4, 11.0), stake, 6)
	for i in 10:
		var z := -16.0 + i * 2.9
		_cyl(f, 0.0, 0.25, 2.8, Vector3(-19.0, 1.4, z), stake, 6)
		_cyl(f, 0.0, 0.25, 2.8, Vector3(19.0, 1.4, z), stake, 6)
	var hedge := Plush.fabric(Color(0.22, 0.38, 0.2))
	_box(f, Vector3(1.0, 1.2, 2.5), Vector3(-4.2, 0.6, 12.8), hedge)
	_box(f, Vector3(1.0, 1.2, 2.5), Vector3(4.2, 0.6, 12.8), hedge)
	# the command tent: open at the front, a map table and the iron chest inside
	var canvas := Plush.fabric(Color(0.58, 0.6, 0.66))
	_box(f, Vector3(10, 4.0, 0.2), Vector3(0, 2.0, -12.0), canvas)
	_box(f, Vector3(0.2, 4.0, 7.0), Vector3(-5.0, 2.0, -8.5), canvas)
	_box(f, Vector3(0.2, 4.0, 7.0), Vector3(5.0, 2.0, -8.5), canvas)
	var r1 := _box(f, Vector3(10.4, 0.15, 4.2), Vector3(0, 4.7, -10.3), canvas, false)
	r1.rotation.x = 0.55
	var r2 := _box(f, Vector3(10.4, 0.15, 4.2), Vector3(0, 4.7, -6.7), canvas, false)
	r2.rotation.x = -0.55
	_banner(f, Vector3(-3.5, 2.6, -11.8), TIN)
	_banner(f, Vector3(3.5, 2.6, -11.8), TIN)
	var wood := Perf.surface("planks", Color(0.55, 0.38, 0.24), 0.7)
	_box(f, Vector3(3.6, 0.85, 1.8), Vector3(0, 0.42, -7.5), wood)
	_box(f, Vector3(3.2, 0.02, 1.5), Vector3(0, 0.86, -7.5), _mat(Color(0.88, 0.82, 0.62)), false)
	_box(f, Vector3(1.6, 0.9, 0.9), Vector3(0, 0.45, -11.0), _mat(Color(0.3, 0.3, 0.34), 0.4, 0.8))
	_box(f, Vector3(1.7, 0.12, 1.0), Vector3(0, 0.95, -11.0), _mat(Color(0.75, 0.6, 0.25), 0.3, 0.8), false)
	# Rivett's great clock, which is always right
	_cyl(f, 0.12, 0.12, 4.0, Vector3(-8, 2.0, -9), _mat(Color(0.35, 0.25, 0.15)), 6)
	var face := _cyl(f, 0.9, 0.9, 0.15, Vector3(-8, 4.2, -9), _mat(Color(0.95, 0.93, 0.85)), 16, false)
	face.rotation.x = PI * 0.5
	_sign(f, "6:15", Vector3(-8, 4.2, -8.85), 0.0, Color(0.1, 0.1, 0.12), 60)
	# lookout pole for Hedwig, signal bell for Haneda
	_cyl(f, 0.15, 0.2, 7.0, Vector3(-14, 3.5, 4), _mat(Color(0.42, 0.3, 0.2)), 8)
	_box(f, Vector3(1.6, 0.15, 1.6), Vector3(-14, 7.0, 4), wood, false)
	_box(f, Vector3(0.15, 3.2, 0.15), Vector3(12.2, 1.6, -8), _mat(Color(0.35, 0.25, 0.15)))
	_box(f, Vector3(0.15, 3.2, 0.15), Vector3(13.8, 1.6, -8), _mat(Color(0.35, 0.25, 0.15)))
	_box(f, Vector3(1.9, 0.15, 0.2), Vector3(13, 3.2, -8), _mat(Color(0.35, 0.25, 0.15)), false)
	var bell := MeshInstance3D.new()
	bell.name = "SignalBell"
	var bmesh := CylinderMesh.new()
	bmesh.top_radius = 0.25
	bmesh.bottom_radius = 0.5
	bmesh.height = 0.7
	bell.mesh = bmesh
	bell.material_override = _mat(Color(0.8, 0.82, 0.86), 0.3, 0.9)
	bell.set_meta("keep", true)  # it falls when Haneda cuts it: don't bake it into the scenery
	floors[f].add_child(bell)
	bell.global_position = ORIGIN[f] + Vector3(13, 2.6, -8)
	# other tents, for cover; the mess tent is where help comes from
	for t in [Vector3(-12, 0, -6), Vector3(12, 0, 2), Vector3(-8, 0, 7), Vector3(9, 0, 7)]:
		_tent(f, t, 2.0, TIN.lerp(Color(0.85, 0.85, 0.9), randf() * 0.4))
	_tent(f, Vector3(14, 0, -13), 2.6, TIN.darkened(0.2))
	stairs[f] = ORIGIN[f] + Vector3(14, 0, -10.5)
	var crate := Perf.surface("planks", Color(0.6, 0.45, 0.28), 0.8)
	for c in [Vector3(-4, 0, 4), Vector3(5, 0, -1), Vector3(-6, 0, -2), Vector3(3.5, 0, 6)]:
		_box(f, Vector3(1.2, 1.2, 1.2), c + Vector3(0, 0.6, 0), crate)
	_torch(f, Vector3(-5.5, 0, -4.5))
	_torch(f, Vector3(5.5, 0, -4.5))
	_light(f, Vector3(0, 3.2, -8.0), Color(1.0, 0.78, 0.5), 1.8, 10.0)
	_light(f, Vector3(-10, 2.5, 3), Color(1.0, 0.75, 0.45), 1.4, 10.0)
	# guards
	_guard(f, Vector3(0, 0, 1), 0, 0.0, [Vector2(-9, 1), Vector2(9, 1)])
	_guard(f, Vector3(-3.5, 0, -6), 1, PI)
	_guard(f, Vector3(3.5, 0, -6), 0, PI)
	_guard(f, Vector3(-13, 0, -2), 0, PI * 0.5, [Vector2(-15, -3), Vector2(-15, 8)])
	_guard(f, Vector3(13, 0, -4), 0, -PI * 0.5)
	_guard(f, Vector3(8, 0, 5), 0, PI, [Vector2(14, 5), Vector2(3, 5)])
	# jobs
	_spot("perch", f, Vector3(-13, 0, 5.2), "LOOKOUT", "Hold to fly up the pole and scout both camps", "hedwig", 2.0,
		func(): return true,
		func(): _do_perch(), Color(0.95, 0.95, 1.0))
	# Rivett's adjutant walks the tents with the chest key on his belt
	var adj = _named(_guard(f, Vector3(-6, 0, 4), 1, 0.0, [Vector2(-9, 4), Vector2(-9, -3), Vector2(8, -3), Vector2(8, 4)]), "ADJUTANT PLUMB")
	adj.died.connect(_drop_key)
	_spot("key", f, Vector3(0, -50, 0), "KEY", "Hold to pick up the chest key", "", 0.6,
		func(): return key_dropped,
		func(): _do_key(), Color(1.0, 0.85, 0.35))
	_spot("timetable", f, Vector3(0, 0, -9.8), "TIMETABLE", "Hold to open the chest and take the timetable", "edith", 3.0,
		func(): return jobs.get("perch", false) and jobs.get("key", false),
		func(): _do_timetable(), Color(1.0, 0.85, 0.35))
	_spot("bell", f, Vector3(13, 0, -6.6), "CUT ROPE", "Hold to cut the signal bell down", "haneda", 1.5,
		func(): return true,
		func(): _do_bell(), Color(1.0, 0.6, 0.6))

func run_test(folder: String) -> void:
	var shot := func(name: String) -> void:
		main._save_shot("%s/%s.png" % [folder, name])
		print("C2 shot ", name, " area=", cur_floor, " stage=", stage, " obj=", main.hud.objective)
	var wait := func(secs: float) -> void:
		await get_tree().create_timer(secs).timeout
	var kill := func(f: String) -> void:
		for e in _area_enemies(f):
			if not e.unaware:
				e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(3.0)
	shot.call("01_courtyard")
	await _test_use("king")
	await wait.call(6.0)
	shot.call("01b_attack")
	await wait.call(12.0)
	print("C2 stage=", stage, " team=", team_i, " knights=", knights.size(), " brawl=", brawl)
	shot.call("02_gate")
	# wave 1 arrives; let the squad fight a little to see them spread out
	await wait.call(9.0)
	var targets := {}
	for t in teams[0]["toys"] + knights:
		if t.ai_target:
			targets[t.ai_target] = true
	print("C2 wave=", gate_wave, " enemies=", _area_enemies("castle").size(), " distinct squad targets=", targets.size())
	shot.call("03_brawl")
	# play the five waves: clear soldiers, topple ladders, break rams
	var guard := 0
	while not jobs.get("gate") and guard < 80:
		guard += 1
		kill.call("castle")
		for side in ["a", "b"]:
			if ladders[side]["up"]:
				await _test_use("ladder_" + side)
		if ram_on:
			if gate_wave == 3 and guard < 60:
				await wait.call(6.0)  # let it reach the gate and do some damage first
				shot.call("04_ram")
				print("C2 ram gate_hp=", gate_hp)
			await _test_use("ram")
		await wait.call(1.5)
		if gate_wave == 2 and _ladders_up() > 0 and not flags_seen.has("ladder"):
			flags_seen["ladder"] = true
			shot.call("04b_ladder")
	print("C2 gate done=", jobs.get("gate", false), " waves=", gate_wave, " gate_hp=", gate_hp)
	# sabotage
	switch_team(1)
	await wait.call(1.0)
	shot.call("05_camp")
	await wait.call(3.0)
	shot.call("05b_camp_later")
	print("C2 cam=", main.camera_rig.cam.global_position, " player=", main.player.global_position)
	await _test_job("rocket", "jam_a")
	print("C2 jam locked by crew ok=", not jobs.get("jam_a", false))
	for e in _area_enemies("camp"):
		if (e.global_position - (ORIGIN["camp"] + Vector3(-12, 0, -6))).length() < 9.0 or (e.global_position - (ORIGIN["camp"] + Vector3(11, 0, -12))).length() < 9.0:
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(0.5)
	await _test_job("rocket", "jam_a")
	await _test_job("rocket", "jam_b")
	await _test_job("rudolph", "bomb_a")
	await _test_job("rudolph", "bomb_b")
	print("C2 fuse=", fuse_t)
	main.player.global_position = ORIGIN["camp"] + Vector3(0, 0.1, 10)
	await wait.call(13.0)
	shot.call("06_towers_blow")
	print("C2 camp loud=", loud["camp"], " status=", team_status(1))
	main.player.global_position = ORIGIN["camp"] + Vector3(0, 0.1, 22.5)
	await wait.call(1.0)
	print("C2 sabotage=", team_status(1))
	# timetable
	switch_team(2)
	await wait.call(1.0)
	shot.call("07_command_camp")
	await _test_job("hedwig", "perch")
	await _test_job("edith", "timetable")
	print("C2 timetable locked ok=", not jobs.get("timetable", false))
	await _test_job("haneda", "bell")
	var adj = null
	for e in _area_enemies("tent"):
		if e.rank == 1 and not e.patrol.is_empty():
			adj = e
	if adj:
		adj.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(0.5)
	print("C2 key dropped=", key_dropped)
	await _test_use("key")
	await _test_job("edith", "timetable")
	await wait.call(1.0)
	print("C2 tent loud=", loud["tent"])
	kill.call("tent")
	main.player.global_position = ORIGIN["tent"] + Vector3(0, 0.1, 14.0)
	await wait.call(1.0)
	print("C2 timetable=", team_status(2))
	await wait.call(6.0)
	print("C2 stage=", stage, " toys=", main.toys.size())
	shot.call("08_assault")
	print("C2 assault enemies=", _area_enemies("castle").size(), " knights=", knights.size())
	for k in 5:
		await wait.call(2.5)
		kill.call("castle")
	await wait.call(2.0)
	shot.call("09_complete")
	print("C2 done stage=", stage, " unlocked=", FX.unlocked("chapter2"), " kills=", main.kills)
	get_tree().quit()
