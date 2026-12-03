extends Node3D
## Chapter 2: the Siege of Quincer.
## SOFOSTAP pays Quincer, the medieval kingdom, a routine visit between kingdoms. King Aldwyn
## the Stout is, of course, in the middle of a feast. While they're greeting him, Tinselnee
## (the Metals Kingdom, on the same island) attacks: General Rivett, who lives by his
## timetable, rolls siege towers and catapults up to the gate. SOFOSTAP splits into three teams:
##   THE GATE  (Ellen, William, Sheepy, Snorlax)   hold the castle gate against wave after wave
##   SABOTAGE  (Rocket, Rudolph, Vanilia)          jam the clockwork catapults, blow up the siege towers
##   TIMETABLE (Hedwig, Edith, Haneda)             scout Rivett's command camp, steal his timetable,
##                                                 cut the signal bell
## The teams help each other: every jammed catapult stops the boulders landing on the gate,
## every fallen tower makes the waves smaller, Hedwig's scouting marks guards in both camps.
## With the towers down and the timetable gone, Rivett runs late, loses his temper and leads
## the last charge on the gate himself. Everyone gathers there to send Tinselnee home.
## Like Chapter 1, only the area you're looking at runs, and nothing here can fail for good.

const EnemyScript := preload("res://scripts/enemy.gd")

const TEAMS := [
	{"id": "gate", "name": "THE GATE", "floor": "castle", "toys": ["ellen", "william", "sheepy", "snorlax"], "col": Color(1.0, 0.56, 0.64)},
	{"id": "sabotage", "name": "SABOTAGE", "floor": "camp", "toys": ["rocket", "rudolph", "vanilia"], "col": Color(1.0, 0.72, 0.42)},
	{"id": "timetable", "name": "TIMETABLE", "floor": "tent", "toys": ["hedwig", "edith", "haneda"], "col": Color(0.56, 0.83, 1.0)},
]
const ORIGIN := {"castle": Vector3(0, 0, 0), "camp": Vector3(300, 0, 0), "tent": Vector3(600, 0, 0)}
const FLOOR_NAMES := {"castle": "QUINCER CASTLE", "camp": "THE SIEGE CAMP", "tent": "RIVETT'S COMMAND CAMP"}
const GRACE := 3.0
const REACH := 1.8
const TIN := Color(0.62, 0.65, 0.72)  # Tinselnee silver
const QUINCER := Color(0.85, 0.62, 0.25)  # Quincer gold-brown

var main
var floors := {}
var cur_floor := "castle"
var stage := "arrive"  # arrive | infiltrate | assault | done  (team tabs show during infiltrate)
var teams: Array = []
var team_i := -1
var everyone: Array = []
var jobs := {}
var spots: Array = []
var prompt = null
var prompt_text := ""
var prompt_usable := false
var hold := 0.0
var loud := {}
var warnings: Array = []
var stairs := {}  # area -> where Tinselnee reinforcements come from
var area_lights := {}
var radio_q: Array = []
var radio_t := 0.0
var fade: ColorRect
var env: Environment
var sun: DirectionalLight3D
var marked := false
var gate_wave := 0
var gate_pause := 3.0
var boulder_t := 6.0
var assault_wave := 0
var nudged := false
var rivett = null
var towers := {}  # id -> Node3D
var catapults := {}  # id -> arm Node3D
var siege: Node3D  # Tinselnee's tents in the field outside the castle, shown when they attack


# ---------- setup ----------

func build() -> void:
	_build_env()
	for f in ORIGIN:
		var n := Node3D.new()
		n.name = f
		add_child(n)
		floors[f] = n
		loud[f] = false
		area_lights[f] = []
	_build_castle()
	_build_camp()
	_build_tent()
	for f in floors:
		Perf.merge_static(floors[f])
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)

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


func warm_up(cam: Camera3D) -> void:
	var wc := Camera3D.new()
	wc.far = 200.0
	add_child(wc)
	wc.make_current()
	for f in ORIGIN:
		_show_floor(f)
		floors[f].process_mode = Node.PROCESS_MODE_DISABLED
		for yaw in [0.0, PI * 0.5, PI, PI * 1.5]:
			wc.global_transform = Transform3D(Basis(Vector3.UP, yaw), ORIGIN[f] + Vector3(0, 2.5, 6))
			await get_tree().process_frame
			await get_tree().process_frame
		main.load_step(FLOOR_NAMES[f].capitalize())
	if cam:
		cam.make_current()
	wc.queue_free()
	_show_floor("castle")


func _toy(id: String):
	for t in everyone:
		if t.kit_id == id:
			return t
	return null


func start() -> void:
	main.hud.mission = self
	# they've just come in through the gate: face the courtyard and the feast
	main.camera_rig.yaw = PI
	for t in everyone:
		t.face_yaw = PI
	main.hud.show_banner("CHAPTER 2", "Quincer · the siege", 3.5)
	_objective("Greet King Aldwyn at the feast tables")
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Quincer Castle. Just a routine visit: be polite, shake hands, eat whatever they give you.", 4.5)
	radio("ELLEN", "The king's the one at the table. He's always at the table.", 3.5)
	radio("KING ALDWYN", "SOFOSTAP! Come in, come in! Have a drumstick!", 3.5)


# ---------- every frame ----------

func _process(delta: float) -> void:
	_radio_tick(delta)
	var p = main.player
	if p == null:
		return
	match stage:
		"infiltrate":
			_warnings_tick(delta)
			_loud_tick()
			if cur_floor == "castle":
				_gate_tick(delta)
				_boulder_tick(delta)
		"assault":
			_assault_tick()
	_prompt_tick(delta)


## Who the guards in an area can see: only the toy you're playing, unless it's hiding.
func watch_targets(f: String) -> Array:
	if f != cur_floor or main.player == null or in_lobby(main.player):
		return []
	return [main.player]


## Each sneaking team starts in a hiding place nobody can see into.
func in_lobby(t) -> bool:
	if cur_floor == "castle":
		return false
	var l: Vector3 = t.global_position - ORIGIN[cur_floor]
	if cur_floor == "camp":
		return absf(l.x) < 4.0 and l.z > 20.5
	return absf(l.x) < 3.5 and l.z > 12.0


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


# ---------- areas and teams ----------

func _show_floor(f: String) -> void:
	cur_floor = f
	for k in floors:
		var on: bool = k == f
		floors[k].visible = on
		floors[k].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	env.fog_density = 0.0045 if f == "castle" else 0.006
	SFX.ambience("amb_field")


func switch_team(i: int) -> void:
	if stage != "infiltrate" or i < 0 or i >= teams.size():
		return
	if team_i >= 0:
		teams[team_i]["idx"] = maxi(main.toys.find(main.player), 0)
	team_i = i
	var tm: Dictionary = teams[i]
	_show_floor(tm["floor"])
	main.toys = tm["toys"]
	for t in main.toys:
		if t.is_down():
			t.revive(0.5)
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(tm["idx"])
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	main.hud.show_banner(tm["def"]["name"], FLOOR_NAMES[tm["floor"]], 1.8)
	SFX.play("ui_select")
	_objective(team_status(i))


func next_team() -> void:
	switch_team((team_i + 1) % teams.size())


func team_status(i: int) -> String:
	if stage == "assault":
		return "Stop Rivett's charge!"
	if stage == "done":
		return "Done ✓"
	match teams[i]["def"]["id"]:
		"gate":
			return "Hold the gate · wave %d" % maxi(gate_wave, 1)
		"sabotage":
			if not (jobs.get("jam_a") and jobs.get("jam_b")):
				return "Rocket: jam the catapults (%d/2)" % (int(jobs.get("jam_a", false)) + int(jobs.get("jam_b", false)))
			if not (jobs.get("bomb_a") and jobs.get("bomb_b")):
				return "Rudolph: bomb the siege towers (%d/2)" % (int(jobs.get("bomb_a", false)) + int(jobs.get("bomb_b", false)))
			return "Sabotage done ✓"
		"timetable":
			if not jobs.get("perch"):
				return "Hedwig: scout from the lookout pole"
			if not jobs.get("timetable"):
				return "Edith: steal Rivett's timetable"
			if not jobs.get("bell"):
				return "Haneda: cut the signal bell"
			return "Timetable done ✓"
	return ""


func _objective(text: String) -> void:
	if main.hud:
		main.hud.objective = text


func _refresh_objective() -> void:
	if team_i >= 0:
		_objective(team_status(team_i))


# ---------- radio ----------

func radio(who: String, text: String, secs := 3.5, urgent := false) -> void:
	if urgent:
		radio_q.clear()
		radio_t = 0.0
	radio_q.append([who, text, secs])


func _radio_tick(delta: float) -> void:
	radio_t -= delta
	if radio_t <= 0.0 and not radio_q.is_empty():
		var r: Array = radio_q.pop_front()
		radio_t = r[2]
		main.hud.radio(r[0], r[1], r[2])


# ---------- interactables ----------

func _spot(id: String, f: String, local: Vector3, verb: String, text: String, who: String, secs: float, ready: Callable, done: Callable, col := Color(1.0, 0.85, 0.35)) -> void:
	var pos: Vector3 = ORIGIN[f] + local
	var l := Label3D.new()
	l.text = "◆ " + verb
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 52
	l.outline_size = 12
	l.outline_modulate = Color(0.03, 0.03, 0.08)
	l.modulate = col
	l.pixel_size = 0.005
	floors[f].add_child(l)
	l.global_position = pos + Vector3(0, 1.6, 0)
	spots.append({"id": id, "floor": f, "pos": pos, "text": text, "verb": verb, "who": who, "hold": secs, "ready": ready, "done": done, "label": l, "finished": false, "col": col})


func _prompt_tick(delta: float) -> void:
	var p = main.player
	prompt = null
	prompt_text = ""
	prompt_usable = false
	for s in spots:
		if s["finished"] or s["floor"] != cur_floor:
			continue
		var ready: bool = s["ready"].call()
		var l: Label3D = s["label"]
		l.visible = ready or s["who"] != ""
		l.modulate = s["col"] if ready else Color(0.6, 0.6, 0.7, 0.6)
		l.text = ("◆ " + s["verb"]) if ready else ("◇ " + s["verb"] + " (LOCKED)")
		var d: float = (p.global_position - s["pos"]).length()
		if d > REACH or prompt != null:
			continue
		prompt = s
		if s["who"] != "" and p.kit_id != s["who"]:
			prompt_text = "Only %s can do this" % s["who"].to_upper()
		elif not ready:
			prompt_text = _locked_reason(s["id"])
		else:
			prompt_text = s["text"]
			prompt_usable = p.finisher_target == null
	var held: bool = main.hud.use_held or Input.is_action_pressed("finisher")
	if prompt_usable and held and not p.is_down():
		hold += delta
		p.velocity.x = 0.0
		p.velocity.z = 0.0
		if hold >= prompt["hold"]:
			hold = 0.0
			prompt["finished"] = true
			(prompt["label"] as Label3D).visible = false
			SFX.play("ui_order")
			prompt["done"].call()
	else:
		hold = 0.0


func hold_ratio() -> float:
	if prompt == null or not prompt_usable:
		return 0.0
	return clampf(hold / float(prompt["hold"]), 0.0, 1.0)


func _locked_reason(id: String) -> String:
	match id:
		"timetable":
			return "Locked: Hedwig needs to find which chest it's in"
		"bomb_a", "bomb_b":
			return "Locked: Rocket must jam the catapults first, or the crews will see"
		"king":
			return "Not yet"
	return "Not yet"


# ---------- story beats ----------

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
	radio("ELLEN", "Then we break his timetable. Gate team holds here. Sabotage team, the siege camp. Edith's team goes after Rivett's own camp.", 5.5)
	radio("KING ALDWYN", "Splendid! I shall supervise from under the table.", 3.5)
	await get_tree().create_timer(9.0).timeout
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
	stage = "infiltrate"
	main.camera_rig.yaw = 0.0
	switch_team(0)
	gate_pause = 2.5
	await _fade(false)
	radio("SHEEPY", "Here they come. Silver, shiny and right on time.", 3.5, true)
	main.hud.show_hint("Hold the gate · tabs switch teams · the other teams sneak past vision cones")


func _gate_tick(delta: float) -> void:
	if not _area_enemies("castle").is_empty():
		return
	gate_pause -= delta
	if gate_pause > 0.0:
		return
	gate_wave += 1
	gate_pause = 5.0
	var towers_down := int(jobs.get("bomb_a", false)) + int(jobs.get("bomb_b", false))
	var n: int = clampi(5 - towers_down * 2 + mini(gate_wave / 3, 2), 2, 7)
	for k in n:
		_field_soldier(0 if k > 0 or gate_wave < 2 else 1, k)
	if gate_wave % 3 == 0:
		_field_soldier(2, n)
	_refresh_objective()
	if gate_wave == 3 and not nudged:
		nudged = true
		radio("ELLEN", "The gate's holding. But they'll keep coming until the other teams do their jobs. Check on them!", 5.0)
		main.hud.show_hint("Tap the team tabs at the top to switch teams")


## While the catapults work, boulders land in front of the gate. A red ring warns you first.
func _boulder_tick(delta: float) -> void:
	if jobs.get("jam_a") and jobs.get("jam_b"):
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
	for t in everyone:
		if t.visible and (t.global_position - at).length() < 2.0 and not t.is_down():
			t.receive_hit(10.0, src, true)
	src.queue_free()
	for e in _area_enemies("castle"):
		if (e.global_position - at).length() < 2.0:
			e.take_hit(20.0, 20.0, (e.global_position - at).normalized() * 5.0, true)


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
		radio("RUDOLPH", "My turn! Towers, here I come!", 3.0)
	else:
		radio("ROCKET", "One catapult down. Gears full of carrot. Don't ask, Vanilia's idea.", 4.0)
	_refresh_objective()


func _do_bomb(id: String) -> void:
	jobs[id] = true
	radio("RUDOLPH", "Bomb planted! Everybody back... three... two...", 3.0, true)
	await get_tree().create_timer(2.5).timeout
	var tower: Node3D = towers.get(id)
	if tower and is_instance_valid(tower):
		var at: Vector3 = tower.global_position
		FX.burst(at + Vector3(0, 2, 0), "fire", true)
		FX.burst(at + Vector3(0, 5, 0), "dust", true)
		SFX.at("el_fire", at)
		var tw := create_tween()
		tw.tween_property(tower, "rotation:z", 1.4, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(tower, "position:y", -6.0, 0.6)
	if cur_floor == "camp":
		FX.big_moment(Color(1.0, 0.6, 0.2))
	var both: bool = jobs.get("bomb_a", false) and jobs.get("bomb_b", false)
	if both:
		radio("RUDOLPH", "BOTH TOWERS! Boom and boom!", 3.0)
		radio("SHEEPY", "Gate team here. The waves are getting thinner. Nice work!", 3.5)
	else:
		radio("RUDOLPH", "One tower down! The gate gets a few less visitors now.", 3.5)
	_refresh_objective()
	_check_assault()


func _do_perch() -> void:
	jobs["perch"] = true
	marked = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_marked(true)
	radio("HEDWIG", "From up here I can see both camps. Every guard is marked. And the timetable's in the iron chest at the back of the big tent.", 5.5)
	_refresh_objective()


func _do_timetable() -> void:
	jobs["timetable"] = true
	FX.burst(main.player.global_position + Vector3(0, 1, 0), "magic")
	radio("EDITH", "Got it. A whole book of timetables: every charge, every shot, to the minute. Rivett has no idea what to do next without it.", 5.5)
	_refresh_objective()
	_check_assault()


func _do_bell() -> void:
	jobs["bell"] = true
	var b = get_node_or_null("tent/SignalBell")
	if b:
		var tw := create_tween()
		tw.tween_property(b, "position:y", 0.35, 0.4).set_trans(Tween.TRANS_BOUNCE)
	SFX.at("el_dust", ORIGIN["tent"] + Vector3(13, 1, -8))
	radio("HANEDA", "Rope cut. Their bell is in the mud. Nobody's ringing orders today.", 4.0)
	_refresh_objective()
	_check_assault()


func _check_assault() -> void:
	if stage != "infiltrate":
		return
	for j in ["jam_a", "jam_b", "bomb_a", "bomb_b", "perch", "timetable", "bell"]:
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
		k += 1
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
	assault_wave = 1
	for i in 6:
		_field_soldier(0, i)
	_field_soldier(1, 6)
	_field_soldier(1, 7)


func _assault_tick() -> void:
	if assault_wave == 0 or not _area_enemies("castle").is_empty():
		return
	if assault_wave == 1:
		assault_wave = 2
		radio("RIVETT", "Step aside! A general is ALWAYS punctual for his own charge!", 4.0, true)
		radio("WILLIAM", "Top hat and sunglasses. That's him. Hit him together!", 3.5)
		for i in 4:
			_field_soldier(0, i)
		_field_soldier(2, 4)
		rivett = _field_soldier(3, 5)
		var tag := Label3D.new()
		tag.text = "GENERAL RIVETT"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.font_size = 44
		tag.outline_size = 10
		tag.modulate = Color(0.85, 0.9, 1.0)
		tag.pixel_size = 0.005
		tag.position.y = 2.6
		rivett.add_child(tag)
	elif assault_wave == 2:
		assault_wave = 3
		_finish()


func _finish() -> void:
	stage = "done"
	_objective("Chapter 2 complete")
	main.hud.show_banner("QUINCER HOLDS", "The siege is broken · Chapter 2", 6.0)
	SFX.play("victory")
	FX.unlock("chapter2")
	radio("RIVETT", "This is... this is NOT on the schedule! Retreat! RETREAT! At... at some time!", 4.5, true)
	radio("DRAGON", "They're running back over the line. Quincer is safe. Well done, everyone.", 4.0)
	radio("KING ALDWYN", "Marvellous! A feast for SOFOSTAP! Another one, I mean. The pudding is still warm.", 4.5)
	radio("EDITH", "One thing bothers me. Rivett's timetable has a page for Moonlit, too. Glenwood Village.", 5.0)
	radio("ELLEN", "Then we read every page of it. New entry in the Moonlit Archives.", 4.0)


# ---------- the gate: Tinselnee soldiers marching out of the field ----------

func _field_soldier(rank: int, k: int):
	var e = EnemyScript.new()
	e.setup(rank, main, "shield" if rank == 0 and k % 4 == 3 else "melee")
	floors["castle"].add_child(e)
	_tinselnee(e)
	e.floor_id = "castle"
	e.global_position = ORIGIN["castle"] + Vector3((k % 5) * 1.6 - 3.2, 0.1, -40.0 - (k / 5) * 1.8)
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.88, 0.95), 10, 0.05)
	return e


## Tinselnee's soldiers wear silver felt and a little steel helmet.
func _tinselnee(e) -> void:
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


# ---------- being seen (the two sneaking camps) ----------

func on_spotted(e) -> void:
	if loud[e.floor_id]:
		return
	warnings.append({"enemy": e, "t": GRACE})
	main.hud.show_banner("SPOTTED!", "Take him down before he rings for help", 2.0)


func scientist_alarm(e) -> void:
	_area_alarm(e.floor_id)


func _warnings_tick(delta: float) -> void:
	for w in warnings.duplicate():
		var e = w["enemy"]
		if not is_instance_valid(e) or not e.is_alive():
			warnings.erase(w)
			main.hud.show_banner("PHEW", "Nobody else noticed", 1.4)
			continue
		w["t"] -= delta
		if w["t"] <= 0.0:
			warnings.erase(w)
			_area_alarm(e.floor_id)


func _area_alarm(f: String) -> void:
	if loud[f]:
		return
	loud[f] = true
	for e in _area_enemies(f):
		e.alert()
	for l in area_lights[f]:
		(l as OmniLight3D).light_color = Color(1.0, 0.55, 0.45)
	SFX.play("alarm", -4.0)
	main.hud.show_banner("THEY KNOW YOU'RE HERE", "Fight them off. More are coming out of the tents.", 3.0)
	_trainee(f, 0)
	_trainee(f, 0)


func _loud_tick() -> void:
	for f in ["camp", "tent"]:
		if not loud[f]:
			continue
		if _area_enemies(f).is_empty():
			loud[f] = false
			for l in area_lights[f]:
				(l as OmniLight3D).light_color = Color(1.0, 0.75, 0.45)
			if f == cur_floor:
				main.hud.show_banner("QUIET AGAIN", "Back to sneaking", 1.8)


func _area_enemies(f: String) -> Array:
	var out: Array = []
	if not floors.has(f):
		return out
	for c in floors[f].get_children():
		if c.is_in_group("enemies") and c.is_alive():
			out.append(c)
	return out


func _guard(f: String, local: Vector3, rank: int, yaw: float, route := [], kind := "melee"):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors[f].add_child(e)
	_tinselnee(e)
	e.global_position = ORIGIN[f] + local + Vector3(0, 0.1, 0)
	var pts: Array = []
	for r in route:
		pts.append(ORIGIN[f] + Vector3(r.x, 0, r.y))
	e.setup_stealth(self, f, pts, yaw)
	e.died.connect(_on_enemy_died)
	return e


func _trainee(f: String, rank: int) -> void:
	var e = EnemyScript.new()
	e.setup(rank, main, "melee")
	floors[f].add_child(e)
	_tinselnee(e)
	e.floor_id = f
	e.mission = self
	e.global_position = stairs[f] + Vector3(randf_range(-1.2, 1.2), 0.1, randf_range(-1.2, 1.2))
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.85, 0.88, 0.95), 14, 0.06)
	if marked:
		e.set_marked(true)


func _on_enemy_died(_e) -> void:
	main.kills += 1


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


# ---------- building blocks ----------

func _mat(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	return Perf.mat(col, rough, metal)  # shared: never change what this returns


func _glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	return Perf.glow(col, energy)  # shared: never change what this returns


func _box(f: String, size: Vector3, local: Vector3, mat: Material, solid := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	if solid:
		var sb := StaticBody3D.new()
		floors[f].add_child(sb)
		sb.global_position = ORIGIN[f] + local
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		sb.add_child(col)
		sb.add_child(mi)
		return sb
	floors[f].add_child(mi)
	mi.global_position = ORIGIN[f] + local
	return mi


func _cyl(f: String, r_top: float, r_bot: float, h: float, local: Vector3, mat: Material, sides := 12, solid := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	if solid:
		var sb := StaticBody3D.new()
		floors[f].add_child(sb)
		sb.global_position = ORIGIN[f] + local
		var col := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(r_top, r_bot)
		sh.height = h
		col.shape = sh
		sb.add_child(col)
		sb.add_child(mi)
		return sb
	floors[f].add_child(mi)
	mi.global_position = ORIGIN[f] + local
	return mi


func _light(f: String, local: Vector3, col: Color, energy := 2.0, rng := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	floors[f].add_child(l)
	l.global_position = ORIGIN[f] + local
	area_lights[f].append(l)
	return l


func _sign(f: String, text: String, local: Vector3, yaw: float, col: Color, size := 64) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.7)
	floors[f].add_child(l)
	l.global_position = ORIGIN[f] + local
	l.rotation.y = yaw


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
	env.fog_density = 0.0045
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


func _ground(f: String, size: Vector2, col: Color, center := Vector2.ZERO) -> void:
	_box(f, Vector3(size.x, 1, size.y), Vector3(center.x, -0.5, center.y), _mat(col, 0.95))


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


func _banner(f: String, local: Vector3, col: Color, yaw := 0.0) -> void:
	var mi := _box(f, Vector3(1.0, 2.2, 0.06), local, Plush.fabric(col), false)
	mi.rotation.y = yaw
	var trim := _box(f, Vector3(1.1, 0.14, 0.1), local + Vector3(0, 1.1, 0), _mat(Color(0.3, 0.2, 0.12)), false)
	trim.rotation.y = yaw


func _tent(f: String, local: Vector3, size: float, col: Color) -> void:
	# a four-sided felt tent with a pole on top
	var mi := _cyl(f, 0.0, size, size * 1.3, local + Vector3(0, size * 0.65, 0), Plush.fabric(col), 4)
	mi.rotation.y = PI * 0.25
	_cyl(f, 0.04, 0.04, 0.8, local + Vector3(0, size * 1.3 + 0.3, 0), _mat(Color(0.35, 0.25, 0.15)), 6, false)


func _torch(f: String, local: Vector3) -> void:
	_cyl(f, 0.06, 0.08, 1.8, local + Vector3(0, 0.9, 0), _mat(Color(0.3, 0.2, 0.12)), 6, false)
	_box(f, Vector3(0.22, 0.3, 0.22), local + Vector3(0, 1.95, 0), _glow(Color(1.0, 0.6, 0.2), 3.5), false)


# ---------- Quincer Castle ----------

func _build_castle() -> void:
	var f := "castle"
	var stone := Perf.surface("rock", Color(0.66, 0.6, 0.52), 0.9)
	var roof := Plush.fabric(Color(0.55, 0.22, 0.18))
	_ground(f, Vector2(110, 120), Color(0.36, 0.5, 0.26), Vector2(0, -20))
	_box(f, Vector3(40, 0.04, 40), Vector3(0, 0.02, 0), Perf.surface("concrete", Color(0.6, 0.56, 0.5), 0.9), false)
	# a dirt road from the gate out into the field
	_box(f, Vector3(7, 0.03, 40), Vector3(0, 0.02, -40), _mat(Color(0.5, 0.4, 0.28)), false)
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
	_spot("king", f, Vector3(0, 0, 10.2), "KING ALDWYN", "Hold to greet King Aldwyn", "", 0.8,
		func(): return stage == "arrive",
		func(): _meet_king(), Color(1.0, 0.85, 0.35))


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


# ---------- the siege camp ----------

func _build_camp() -> void:
	var f := "camp"
	_ground(f, Vector2(64, 64), Color(0.42, 0.48, 0.27))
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
		func(): return true,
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


# ---------- Rivett's command camp ----------

func _build_tent() -> void:
	var f := "tent"
	_ground(f, Vector2(54, 44), Color(0.45, 0.46, 0.3))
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
	_spot("timetable", f, Vector3(0, 0, -9.8), "TIMETABLE", "Hold to pick the chest and take the timetable", "edith", 3.0,
		func(): return jobs.get("perch", false),
		func(): _do_timetable(), Color(1.0, 0.85, 0.35))
	_spot("bell", f, Vector3(13, 0, -6.6), "CUT ROPE", "Hold to cut the signal bell down", "haneda", 1.5,
		func(): return true,
		func(): _do_bell(), Color(1.0, 0.6, 0.6))


func _fade(out: bool) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0 if out else 0.0, 0.45)
	await tw.finished


# ---------- smoke test (SOFO_LEVEL=chapter2 SOFO_CH2TEST=<folder>) ----------

func run_test(folder: String) -> void:
	var shot := func(name: String) -> void:
		main._save_shot("%s/%s.png" % [folder, name])
		print("C2 shot ", name, " area=", cur_floor, " stage=", stage, " obj=", main.hud.objective)
	var wait := func(secs: float) -> void:
		await get_tree().create_timer(secs).timeout
	var kill_all := func(f: String) -> void:
		for e in _area_enemies(f):
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(3.0)
	shot.call("01_courtyard")
	await _test_use("king")
	await wait.call(6.0)
	print("C2 attack siege_visible=", siege.visible, " stage=", stage)
	shot.call("01b_attack")
	await wait.call(10.0)
	print("C2 stage=", stage, " team=", team_i)
	shot.call("02_gate")
	await wait.call(4.0)
	print("C2 gate wave=", gate_wave, " enemies=", _area_enemies("castle").size())
	shot.call("03_gate_fight")
	kill_all.call("castle")
	await wait.call(6.0)
	print("C2 gate wave=", gate_wave)
	# sabotage
	switch_team(1)
	await wait.call(1.0)
	shot.call("04_camp")
	await _test_job("rudolph", "bomb_a")
	print("C2 bomb locked ok=", not jobs.get("bomb_a", false))
	await _test_job("rocket", "jam_a")
	await _test_job("rocket", "jam_b")
	await _test_job("rudolph", "bomb_a")
	await wait.call(3.5)
	shot.call("05_tower_down")
	await _test_job("rudolph", "bomb_b")
	await wait.call(3.0)
	print("C2 sabotage=", team_status(1))
	# timetable
	switch_team(2)
	await wait.call(1.0)
	shot.call("06_command_camp")
	print("C2 tent loud=", loud["tent"], " unaware=", _area_enemies("tent").filter(func(e): return e.unaware).size(), "/", _area_enemies("tent").size())
	# being spotted in the command camp, while it's still quiet
	var g = null
	for e in _area_enemies("tent"):
		if e.unaware and e.patrol.is_empty():
			g = e
			break
	if g:
		main.player.global_position = g.global_position + g._forward() * 3.5
		await wait.call(1.2)
		print("C2 spot sus=%.2f warnings=%d" % [g.suspicion, warnings.size()])
		await wait.call(4.0)
		print("C2 spotted loud=", loud["tent"], " enemies=", _area_enemies("tent").size())
		kill_all.call("tent")
		await wait.call(1.0)
		print("C2 quiet again=", not loud["tent"])
	else:
		print("C2 spot test: no quiet guard found")
	await _test_job("edith", "timetable")
	print("C2 timetable locked ok=", not jobs.get("timetable", false))
	await _test_job("hedwig", "perch")
	await _test_job("haneda", "bell")
	await _test_job("edith", "timetable")
	await wait.call(6.0)
	print("C2 stage=", stage, " toys=", main.toys.size())
	shot.call("07_assault")
	for k in 3:
		await wait.call(2.0)
		kill_all.call("castle")
	await wait.call(2.0)
	print("C2 rivett=", rivett != null)
	shot.call("08_complete")
	print("C2 done stage=", stage, " unlocked=", FX.unlocked("chapter2"), " kills=", main.kills)
	get_tree().quit()


func _test_job(toy_id: String, spot_id: String) -> void:
	var t = _toy(toy_id)
	var idx: int = main.toys.find(t)
	if idx >= 0:
		main.switch_to(idx)
	await _test_use(spot_id)


func _test_use(id: String) -> void:
	for s in spots:
		if s["id"] == id:
			main.player.global_position = s["pos"] + Vector3(0.6, 0.1, 0.0)
			break
	await get_tree().create_timer(0.3).timeout
	main.hud.use_held = true
	var t := 0.0
	while t < 4.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var done := false
		for s in spots:
			if s["id"] == id and s["finished"]:
				done = true
		if done:
			break
	main.hud.use_held = false
	print("C2 used ", id, " after %.1fs prompt='%s'" % [t, prompt_text])
