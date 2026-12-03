extends Node3D
## Chapter 1: the Minnashore bank.
## The squad walks through Minnashore City at night, finds an old boarded-up tunnel,
## rides an elevator down into the Tonkinese powder bank and splits into teams:
##   ADMIN (Edith, Hedwig, Rocket)        hack the cameras, scout the vents, steal the delivery papers
##   MEETING ROOMS (Paddington, Bruno, Haneda)   bug the commanders' meeting for the codes
##   LABORATORY (Snowy, Smanbow, Rudolph)  open the vault, take a powder sample, copy the notes
##   EXIT TEAM (Ellen, William, Sheepy, Waddle)  hold the elevator
## The training level is skipped; when the alarm finally goes off, its trainees pour out.
## Every area is its own part of the world (side by side, far apart); only the one you're
## looking at runs, so teams you aren't controlling hide and wait.
## Tension without frustration: being spotted never fails the mission. A guard who sees you
## gives you a few seconds to stop him before he warns the floor.

const EnemyScript := preload("res://scripts/enemy.gd")

const TEAMS := [
	{"id": "admin", "name": "ADMIN", "floor": "admin", "toys": ["edith", "hedwig", "rocket"], "col": Color(1.0, 0.72, 0.42)},
	{"id": "meeting", "name": "MEETING ROOMS", "floor": "meeting", "toys": ["paddington", "bruno", "haneda"], "col": Color(0.56, 0.83, 1.0)},
	{"id": "lab", "name": "LABORATORY", "floor": "lab", "toys": ["snowy", "smanbow", "rudolph"], "col": Color(0.78, 0.61, 1.0)},
	{"id": "exit", "name": "EXIT TEAM", "floor": "tunnel", "toys": ["ellen", "william", "sheepy", "waddle"], "col": Color(1.0, 0.56, 0.64)},
]
const ORIGIN := {
	"city": Vector3(0, 0, 0), "tunnel": Vector3(300, 0, 0),
	"admin": Vector3(600, 0, 0), "meeting": Vector3(900, 0, 0), "lab": Vector3(1200, 0, 0),
}
const FLOOR_NAMES := {"admin": "LEVEL 1 · ADMIN", "meeting": "LEVEL 2 · MEETING ROOMS", "lab": "BASEMENT · LABORATORY", "tunnel": "THE OLD TUNNEL", "city": "MINNASHORE CITY"}
const GRACE := 3.0  # seconds a guard who spotted you takes to warn everyone
const REACH := 1.8

var main
var floors := {}  # id -> Node3D holding that area's walls, lights, toys and soldiers
var cur_floor := "city"
var stage := "city"  # city | tunnel | infiltrate | escape | done
var teams: Array = []  # {def, toys, floor, idx, out}
var team_i := -1
var everyone: Array = []  # all thirteen toys
var jobs := {}
var spots: Array = []  # interactables: {id, floor, pos, text, verb, who, hold, ready, done, label}
var prompt = null  # the interactable in reach (Dictionary) or null
var prompt_text := ""
var prompt_usable := false
var hold := 0.0
var cams: Array = []  # security cameras: {node, light, floor, base, t, sus}
var cams_off := false
var marked := false
var loud := {}  # floor -> true while the floor is fighting
var warnings: Array = []  # {enemy, t}: guards about to warn their floor
var alarms := {}  # floor -> [global positions of red alarm buttons]
var stairs := {}  # floor -> global position trainees burst out of
var floor_lights := {}  # floor -> [OmniLight3D]
var radio_q: Array = []
var radio_t := 0.0
var fade: ColorRect
var env: Environment
var moon: DirectionalLight3D
var hint_tunnel := false
var tunnel_wave := 0
var flags := {}


# ---------- setup ----------

func build() -> void:
	_build_env()
	for f in ORIGIN:
		var n := Node3D.new()
		n.name = f
		add_child(n)
		floors[f] = n
		loud[f] = false
		floor_lights[f] = []
	_build_city()
	_build_tunnel()
	_build_admin()
	_build_meeting()
	_build_lab()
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

	# the whole squad walks through the city together; you lead the exit team
	var order := ["ellen", "william", "sheepy", "waddle", "edith", "hedwig", "rocket", "paddington", "bruno", "haneda", "snowy", "smanbow", "rudolph"]
	for i in order.size():
		var p := Vector3((i % 4) * 1.4 - 2.1, 0.1, 16.0 + (i / 4) * 1.6)
		var t = main._add_toy(order[i], p)
		t.reparent(floors["city"])
		everyone.append(t)
	main.toys = everyone.slice(0, 4)
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": d["floor"], "idx": 0, "out": d["id"] == "exit"})
	_show_floor("city")


# Show each area once (behind the loading cover) so its look is prepared now,
# not when the squad walks into it.
func warm_up(cam: Camera3D) -> void:
	# a camera of our own: the player's camera rig keeps pulling its camera back
	var wc := Camera3D.new()
	wc.far = 200.0
	add_child(wc)
	wc.make_current()
	for f in ORIGIN:
		_show_floor(f)
		floors[f].process_mode = Node.PROCESS_MODE_DISABLED
		for yaw in [0.0, PI * 0.5, PI, PI * 1.5]:
			wc.global_transform = Transform3D(Basis(Vector3.UP, yaw), ORIGIN[f] + Vector3(0, 2.5, 4))
			await get_tree().process_frame
			await get_tree().process_frame
		main.load_step(FLOOR_NAMES[f].capitalize())
	if cam:
		cam.make_current()
	wc.queue_free()
	_show_floor("city")


func _toy(id: String):
	for t in everyone:
		if t.kit_id == id:
			return t
	return null


func start() -> void:
	main.hud.mission = self
	main.hud.show_banner("CHAPTER 1", "Minnashore · the powder bank", 3.5)
	_objective("Explore Minnashore City")
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Minnashore. Rich houses, shady characters. Stay together and keep your eyes open.", 4.5)
	radio("ELLEN", "You heard Dragon. Nobody wanders off.", 3.0)
	radio("WADDLE", "Waddle no wander. Waddle hungry.", 3.0)


# ---------- every frame ----------

func _process(delta: float) -> void:
	_radio_tick(delta)
	var p = main.player
	if p == null:
		return
	match stage:
		"city":
			if not hint_tunnel and p.global_position.z < -28.0:
				hint_tunnel = true
				radio("HEDWIG", "Down that alley! An old tunnel, all boarded up. Nobody's used it in years.", 4.0)
				radio("EDITH", "Then why are there fresh footprints going in?", 3.5)
				_objective("Check out the old tunnel")
		"infiltrate", "escape":
			_cams_tick(delta)
			_warnings_tick(delta)
			_loud_tick()
	_prompt_tick(delta)


## Who the guards on a floor can see: only the toy you're playing. Squadmates are quiet professionals.
func watch_targets(f: String) -> Array:
	if f != cur_floor or main.player == null or in_lobby(main.player):
		return []
	return [main.player]


## The elevator alcove on each bank floor is a safe spot: nobody can see into it.
func in_lobby(t) -> bool:
	if not ORIGIN.has(cur_floor) or cur_floor == "city" or cur_floor == "tunnel":
		return false
	var l: Vector3 = t.global_position - ORIGIN[cur_floor]
	return absf(l.x) < 3.2 and l.z > 9.4


func intensity() -> float:
	if stage == "escape" or loud.get(cur_floor, false):
		return 1.0
	if stage == "infiltrate":
		var worry := 0.0
		for e in _floor_enemies(cur_floor):
			worry = maxf(worry, e.suspicion)
		return 0.15 + worry * 0.5
	return 0.12


# ---------- areas ----------

func _show_floor(f: String) -> void:
	cur_floor = f
	for k in floors:
		var on: bool = k == f
		floors[k].visible = on
		floors[k].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	var outdoors := f == "city"
	moon.visible = outdoors
	env.fog_enabled = true
	env.fog_density = 0.028 if outdoors else 0.012
	env.fog_light_color = Color(0.1, 0.11, 0.22) if outdoors else Color(0.07, 0.06, 0.05)
	env.ambient_light_color = Color(0.42, 0.46, 0.75) if outdoors else Color(0.66, 0.6, 0.54)
	env.ambient_light_energy = 0.6 if outdoors else 0.62
	SFX.ambience("amb_field")


func switch_team(i: int) -> void:
	if stage != "infiltrate" and stage != "escape":
		return
	if i < 0 or i >= teams.size():
		return
	if stage == "escape" and teams[i]["floor"] == "tunnel":
		i = 3  # teams that got out are already up the tunnel
	if team_i >= 0:
		teams[team_i]["idx"] = maxi(main.toys.find(main.player), 0)
	team_i = i
	var tm: Dictionary = teams[i]
	_show_floor(tm["floor"])
	main.toys = tm["toys"]
	var idx: int = tm["idx"]
	for t in main.toys:
		if t.is_down():
			t.revive(0.5)
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(idx)
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	for t in everyone:
		t.disguise_ok = t.kit_id == "snowy" and tm["floor"] == "lab" and stage == "infiltrate" and not loud["lab"]
	main.hud.show_banner(tm["def"]["name"], FLOOR_NAMES.get(tm["floor"], ""), 1.8)
	SFX.play("ui_select")
	_objective(team_status(i))


func next_team() -> void:
	switch_team((team_i + 1) % teams.size())


func team_status(i: int) -> String:
	var id: String = teams[i]["def"]["id"]
	if stage == "escape":
		if id == "exit":
			return "Hold the tunnel!" if _all_out() else "Hold the elevator for the others"
		return "Out ✓" if teams[i]["floor"] == "tunnel" else "Get to the elevator!"
	if stage == "done":
		return "Done ✓"
	match id:
		"admin":
			if not jobs.get("hack"):
				return "Rocket: hack the comms room"
			if not jobs.get("scout"):
				return "Hedwig: scout through the vents"
			if not jobs.get("codes"):
				return "Edith: wait for the safe combination"
			if not jobs.get("docs"):
				return "Edith: crack the safe"
			return "Papers stolen ✓"
		"meeting":
			if not jobs.get("bug"):
				return "Paddington: bug the commanders' meeting"
			if not jobs.get("codes"):
				return "Listen in on the meeting..."
			return "Codes heard ✓"
		"lab":
			if not jobs.get("codes"):
				return "Snowy: wait for the vault code"
			if not jobs.get("vault"):
				return "Snowy: open the powder vault"
			if not jobs.get("sample"):
				return "Snowy: take a powder sample"
			if not jobs.get("notes"):
				return "Smanbow: copy the head scientist's notes"
			return "Sample and notes ✓"
		"exit":
			return "Guard the elevator"
	return ""


func _objective(text: String) -> void:
	if main.hud:
		main.hud.objective = text


# ---------- radio ----------

## urgent lines cut in front of any chatter still waiting.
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
		"safe":
			return "Locked: the meeting-room team needs the combination"
		"vault":
			return "Locked: the meeting-room team needs the vault code"
		"sample":
			return "Open the vault first"
	return "Not yet"


# ---------- story beats ----------

func _enter_tunnel() -> void:
	stage = "tunnel"
	await _fade(true)
	var t0 := Time.get_ticks_usec()
	var i := 0
	for t in everyone:
		t.reparent(floors["tunnel"])
		t.global_position = ORIGIN["tunnel"] + Vector3((i % 4) * 1.3 - 2.0, 0.1, 22.0 + (i / 4) * 1.4)
		t.velocity = Vector3.ZERO
		i += 1
	var t1 := Time.get_ticks_usec()
	_show_floor("tunnel")
	if main.env("SOFO_HITCH") != "":
		print("TIMING tunnel reparent=%dms show=%dms" % [(t1 - t0) / 1000, (Time.get_ticks_usec() - t1) / 1000])
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_objective("Follow the tunnel")
	await _fade(false)
	radio("WADDLE", "Is very dark. Waddle no like.", 3.0)
	radio("ROCKET", "Power cables. New ones. Somebody's running a whole building down here.", 4.0)


func _reach_elevator() -> void:
	radio("ELLEN", "An elevator, under an abandoned tunnel. That's the bank.", 3.5)
	radio("ELLEN", "Admin team, meeting team, lab team: you know your jobs. The rest of us hold this elevator.", 5.0)
	await get_tree().create_timer(3.0).timeout
	await _fade(true)
	# drop each team on its floor, in the elevator lobby
	for tm in teams:
		var f: String = tm["floor"]
		var k := 0
		for t in tm["toys"]:
			t.reparent(floors[f])
			var lobby := Vector3((k - 1) * 1.2, 0.1, 10.5) if f != "tunnel" else Vector3((k - 1.5) * 1.2, 0.1, -3.5)
			t.global_position = ORIGIN[f] + lobby
			t.velocity = Vector3.ZERO
			t.face_yaw = 0.0
			k += 1
	stage = "infiltrate"
	main.camera_rig.yaw = 0.0
	switch_team(0)
	await _fade(false)
	radio("ROCKET", "The comms room's on the left. Give me a minute with their computer and the cameras go blind.", 4.5, true)
	radio("EDITH", "Desks, cameras, guards. Stay out of the light cones, and take them down from behind.", 4.5)
	main.hud.show_hint("Avoid the vision cones · sneak behind guards to TAKEDOWN · tabs switch teams")


func _do_hack() -> void:
	jobs["hack"] = true
	cams_off = true
	for c in cams:
		(c["light"] as SpotLight3D).visible = false
		(c["lamp"] as MeshInstance3D).material_override = _glow(Color(0.2, 0.2, 0.25), 0.2)
	FX.burst(main.player.global_position + Vector3(0, 1, 0), "magic")
	radio("ROCKET", "Cameras are looping old footage on every floor. Nobody's watching now.", 4.0)
	_refresh_objective()


func _do_scout() -> void:
	jobs["scout"] = true
	marked = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_marked(true)
	radio("HEDWIG", "I can see the whole building from the vents. Every guard is marked for you now.", 4.5)
	_refresh_objective()


func _do_bug() -> void:
	jobs["bug"] = true
	_refresh_objective()
	radio("PADDINGTON", "Bug's in. Let's hear what the big hats are planning.", 3.5)
	radio("THSG", "Right. Thursday's delivery: forty hourglasses, out through the north road.", 4.5)
	radio("TOP HAT", "And the lab? The scientists keep asking for more powder.", 3.5)
	radio("THSG", "They'll get it. And somebody change the vault code. Four-one-seven is far too easy.", 5.0)
	radio("TOP HAT", "The delivery papers are still in the coordinator's safe?", 3.5)
	radio("THSG", "Same combination as always. The old king's birthday.", 4.0)
	radio("PADDINGTON", "Got it! The vault code is 4-1-7. Rocket, can you find the old king's birthday?", 4.5)
	radio("ROCKET", "Already on it. Edith, the safe is 0-3-1-2.", 3.5)
	await get_tree().create_timer(32.0).timeout
	jobs["codes"] = true
	_refresh_objective()
	main.hud.show_banner("CODES HEARD", "The safe and the vault can now be opened", 2.5)


func _do_safe() -> void:
	jobs["docs"] = true
	radio("EDITH", "Delivery papers. Routes, dates, everything. Got them.", 3.5)
	_refresh_objective()
	_check_escape()


func _do_vault() -> void:
	jobs["vault"] = true
	var door = get_node_or_null("lab/VaultDoor")
	if door:
		var tw := create_tween()
		tw.tween_property(door, "position:y", -3.8, 1.2)
	SFX.at("el_dust", ORIGIN["lab"] + Vector3(8, 1, -8))
	radio("SNOWY", "Vault's open. So many hourglasses...", 3.0)
	_refresh_objective()


func _do_sample() -> void:
	jobs["sample"] = true
	FX.burst(main.player.global_position + Vector3(0, 1, 0), "powder", true)
	radio("SNOWY", "One sample of Tonkinese powder, in my pocket.", 3.0)
	_refresh_objective()
	_check_escape()


func _do_notes() -> void:
	jobs["notes"] = true
	radio("SMANBOW", "These notes... they're trying to make the powder stronger. Copied.", 4.0)
	_refresh_objective()
	_check_escape()


func _refresh_objective() -> void:
	if team_i >= 0:
		_objective(team_status(team_i))


func _check_escape() -> void:
	if jobs.get("docs") and jobs.get("sample") and jobs.get("notes") and stage == "infiltrate":
		_start_escape()


func _start_escape() -> void:
	stage = "escape"
	await get_tree().create_timer(1.5).timeout
	radio("THSG", "THE DELIVERY PAPERS ARE GONE! Sound the alarm! Everybody out of training!", 4.5, true)
	radio("ELLEN", "That's our cue. Everyone, back to the elevator. NOW.", 3.5)
	main.hud.show_banner("ALARM!", "Get every team back to the elevator", 3.0)
	FX.big_moment(Color(1.0, 0.25, 0.2))
	for t in everyone:
		t.disguise_ok = false
	for f in ["admin", "meeting", "lab"]:
		_floor_alarm(f, true)
		for k in 3:
			_trainee(f, 0)
	_refresh_objective()


func _ride_up(f: String) -> void:
	var tm: Dictionary = {}
	for t in teams:
		if t["floor"] == f:
			tm = t
	if tm.is_empty():
		return
	await _fade(true)
	var k := 0
	for t in tm["toys"]:
		if t.is_down():
			t.revive(0.6)
		# they head straight up the tunnel to the city; the exit team covers them
		t.reparent(floors["tunnel"])
		t.global_position = ORIGIN["tunnel"] + Vector3((k - 1) * 1.3, 0.1, 40.0 + team_i)
		t.velocity = Vector3.ZERO
		t.visible = false
		t.process_mode = Node.PROCESS_MODE_DISABLED
		k += 1
	tm["floor"] = "tunnel"
	radio(tm["def"]["toys"][0].to_upper(), "%s team is out! Heading up the tunnel." % tm["def"]["name"].capitalize(), 3.0, true)
	# go and help whoever is still inside, or make the last stand at the tunnel
	var next := -1
	for i in teams.size():
		if teams[i]["floor"] != "tunnel":
			next = i
			break
	if next < 0:
		next = 3
	switch_team(next)
	await _fade(false)
	if _all_out() and tunnel_wave == 0:
		_tunnel_fight()


func _all_out() -> bool:
	for t in teams:
		if t["floor"] != "tunnel":
			return false
	return true


func _tunnel_fight() -> void:
	tunnel_wave = 1
	radio("DRAGON", "Everyone else is out. Trainees are coming up the stairs. Hold that tunnel!", 4.0, true)
	_objective("Hold the tunnel!")
	for k in 6:
		_trainee("tunnel", 0)
	_trainee("tunnel", 1)
	_trainee("tunnel", 1)


func _check_tunnel() -> void:
	if stage != "escape" or tunnel_wave == 0:
		return
	if not _floor_enemies("tunnel").is_empty():
		return
	if tunnel_wave == 1:
		tunnel_wave = 2
		radio("ELLEN", "More of them! And that's the commander from the meeting!", 3.5)
		for k in 5:
			_trainee("tunnel", 0)
		_trainee("tunnel", 1)
		_trainee("tunnel", 1)
		_trainee("tunnel", 2)
		_trainee("tunnel", 3)
	elif tunnel_wave == 2:
		tunnel_wave = 3
		_finish()


func _finish() -> void:
	stage = "done"
	_objective("Chapter 1 complete")
	main.hud.show_banner("MISSION COMPLETE", "The Minnashore bank · Chapter 1", 6.0)
	SFX.play("victory")
	FX.unlock("chapter1")
	# everyone gathers at the elevator for the end
	var k := 0
	for t in everyone:
		if not t.visible:
			t.visible = true
			t.process_mode = Node.PROCESS_MODE_INHERIT
			t.global_position = ORIGIN["tunnel"] + Vector3((k % 5) * 1.3 - 2.6, 0.1, 0.5 + (k / 5) * 1.3)
			k += 1
	radio("DRAGON", "Everyone's out. Good work, all of you.", 3.5, true)
	radio("EDITH", "Delivery routes, dates, how much powder goes where. This is going to keep the Tonkinese very busy.", 5.0)
	radio("DRAGON", "Then let's get home and read them. New entry in the Moonlit Archives.", 4.5)


# ---------- being seen ----------

func on_spotted(e) -> void:
	if e.kind == "scientist":
		var best = null
		var best_d := INF
		for a in alarms.get(e.floor_id, []):
			var d: float = (a - e.global_position).length()
			if d < best_d:
				best_d = d
				best = a
		e.alarm_point = best
		radio("SMANBOW" if e.floor_id == "lab" else "ELLEN", "A scientist's running for the alarm button! Stop them!", 3.0, true)
		return
	if loud[e.floor_id]:
		return
	warnings.append({"enemy": e, "t": GRACE})
	main.hud.show_banner("SPOTTED!", "Take him down before he warns everyone", 2.0)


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
			_floor_alarm(e.floor_id)


func scientist_alarm(e) -> void:
	_floor_alarm(e.floor_id)


func _floor_alarm(f: String, silent := false) -> void:
	if loud[f]:
		return
	loud[f] = true
	for e in _floor_enemies(f):
		e.alert()
	for l in floor_lights[f]:
		(l as OmniLight3D).light_color = Color(1.0, 0.62, 0.55)
	if f == "lab":
		for t in everyone:
			t.disguise_ok = false
	if not silent:
		SFX.play("alarm", -4.0)
		main.hud.show_banner("THEY KNOW YOU'RE HERE", "Fight your way through. Trainees are coming up the stairs.", 3.0)
		_trainee(f, 0)
		_trainee(f, 0)


func _loud_tick() -> void:
	# once every fighter on a loud floor is down, it goes quiet again
	for f in loud:
		if not loud[f] or stage == "escape":
			continue
		var fighters := 0
		for e in _floor_enemies(f):
			if e.kind != "scientist":
				fighters += 1
		if fighters == 0:
			loud[f] = false
			for l in floor_lights[f]:
				(l as OmniLight3D).light_color = Color(0.85, 1.0, 0.92)
			if f == cur_floor:
				main.hud.show_banner("QUIET AGAIN", "Back to sneaking", 1.8)
			if f == "lab" and stage == "infiltrate":
				var s = _toy("snowy")
				s.disguise_ok = cur_floor == "lab"
	if stage == "escape":
		_check_tunnel()


func _floor_enemies(f: String, include_dead := false) -> Array:
	var out: Array = []
	if not floors.has(f):
		return out
	for c in floors[f].get_children():
		if c.is_in_group("enemies") and (include_dead or c.is_alive()):
			out.append(c)
	return out


# ---------- security cameras ----------

func _camera(f: String, local: Vector3, yaw: float, sweep := 0.7) -> void:
	var root := Node3D.new()
	floors[f].add_child(root)
	root.global_position = ORIGIN[f] + local
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.2, 0.42)
	box.mesh = bm
	box.material_override = _mat(Color(0.18, 0.18, 0.22), 0.4, 0.5)
	root.add_child(box)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	lamp.mesh = sm
	lamp.material_override = _glow(Color(1.0, 0.2, 0.2), 4.0)
	lamp.position = Vector3(0, 0.06, -0.22)
	root.add_child(lamp)
	var light := SpotLight3D.new()
	light.spot_angle = 26.0
	light.spot_range = 13.0
	light.light_energy = 2.2
	light.light_color = Color(0.9, 0.95, 1.0)
	light.shadow_enabled = false
	root.add_child(light)
	cams.append({"node": root, "light": light, "lamp": lamp, "floor": f, "base": yaw, "sweep": sweep, "t": randf() * 6.0, "sus": 0.0})


func _cams_tick(delta: float) -> void:
	if cams_off:
		return
	for c in cams:
		if c["floor"] != cur_floor:
			continue
		c["t"] += delta
		var root: Node3D = c["node"]
		var yaw: float = c["base"] + sin(c["t"] * 0.45) * c["sweep"]
		root.rotation = Vector3(-0.55, yaw, 0)
		var light: SpotLight3D = c["light"]
		var seen := false
		var p = main.player
		if p and not p.is_down() and not p.disguised and not in_lobby(p):
			var chest: Vector3 = p.global_position + Vector3(0, 0.5, 0)
			var to: Vector3 = chest - root.global_position
			var fwd: Vector3 = -root.global_transform.basis.z
			if to.length() < 13.0 and fwd.dot(to.normalized()) > cos(deg_to_rad(24.0)):
				var q := PhysicsRayQueryParameters3D.create(root.global_position + fwd * 0.3, chest, 1)
				seen = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		c["sus"] = clampf(c["sus"] + (1.1 if seen else -0.5) * delta, 0.0, 1.0)
		light.light_color = Color(0.9, 0.95, 1.0).lerp(Color(1.0, 0.2, 0.15), c["sus"])
		if c["sus"] >= 1.0:
			c["sus"] = 0.0
			# the camera calls the nearest guard over, and he gets his few seconds like anyone else
			var best = null
			var best_d := INF
			for e in _floor_enemies(cur_floor):
				if e.unaware and e.kind != "scientist":
					var d: float = (e.global_position - p.global_position).length()
					if d < best_d:
						best_d = d
						best = e
			main.hud.show_banner("CAMERA!", "A camera saw you. Rocket can switch them off.", 2.0)
			if best:
				best.spotted()


# ---------- soldiers ----------

func _guard(f: String, local: Vector3, rank: int, yaw: float, route := [], kind := "melee"):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors[f].add_child(e)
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
	e.floor_id = f
	e.mission = self
	e.global_position = stairs[f] + Vector3(randf_range(-1.2, 1.2), 0.1, randf_range(-1.2, 1.2))
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.35, 1.0, 0.6), 14, 0.06)
	if marked:
		e.set_marked(true)


func _on_enemy_died(_e) -> void:
	main.kills += 1


## Top hats calling for help: trainees come up the stairs of that floor.
func reinforce(pos: Vector3, count: int) -> void:
	var f := cur_floor
	for k in floors:
		if (pos - ORIGIN[k]).length() < 100.0:
			f = k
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


## A ready-made model from game/assets (CC0 packs: KayKit, Kenney, Quaternius).
## Its meshes are added straight to the floor so Perf.merge_static can bake many props into
## a few draw calls. solid adds a box collider round it.
static var _prop_scenes := {}


func _prop(f: String, path: String, local: Vector3, yaw := 0.0, scl := 1.0, solid := false) -> void:
	var ps: PackedScene = _prop_scenes.get(path)
	if ps == null:
		ps = load("res://assets/" + path)
		_prop_scenes[path] = ps
	var inst: Node3D = ps.instantiate()
	var holder := Node3D.new()
	floors[f].add_child(holder)
	holder.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl), ORIGIN[f] + local)
	holder.add_child(inst)
	var box := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var xf := m.global_transform
		var out := MeshInstance3D.new()
		out.mesh = m.mesh
		if m.mesh.get_surface_count() == 1:
			out.material_override = m.get_active_material(0)
		if path.begins_with("nature/"):
			out.set_meta("keep", true)  # trees keep their distance LODs instead of merging
		floors[f].add_child(out)
		out.global_transform = xf
		var b: AABB = xf * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	holder.queue_free()
	if solid and not first:
		var sb := StaticBody3D.new()
		floors[f].add_child(sb)
		sb.global_position = box.get_center()
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = box.size
		col.shape = sh
		sb.add_child(col)


## An axis-aligned wall from a to b (x, z), floor to ceiling.
func _wall(f: String, a: Vector2, b: Vector2, mat: Material, h := 3.6) -> void:
	var c := (a + b) * 0.5
	var len := (b - a).length()
	var horizontal := absf(b.x - a.x) > absf(b.y - a.y)
	var size := Vector3(len + 0.3, h, 0.3) if horizontal else Vector3(0.3, h, len + 0.3)
	_box(f, size, Vector3(c.x, h * 0.5, c.y), mat)
	if f in ["admin", "meeting", "lab"]:
		# skirting board and a ceiling trim, so walls meet floor and ceiling cleanly
		var sk := Vector3(len + 0.34, 0.22, 0.4) if horizontal else Vector3(0.4, 0.22, len + 0.34)
		_box(f, sk, Vector3(c.x, 0.11, c.y), _mat(Color(0.16, 0.13, 0.11), 0.6), false)
		var tr := Vector3(len + 0.34, 0.12, 0.38) if horizontal else Vector3(0.38, 0.12, len + 0.34)
		_box(f, tr, Vector3(c.x, h - 0.06, c.y), _mat(Color(0.85, 0.82, 0.74), 0.7), false)


func _light(f: String, local: Vector3, col: Color, energy := 2.0, rng := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	floors[f].add_child(l)
	l.global_position = ORIGIN[f] + local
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
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = night_sky()
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.7)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.1, 0.2)
	env.fog_density = 0.028
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.66, 0.74, 1.0)
	moon.light_energy = 0.7
	moon.shadow_enabled = not main.lite
	moon.directional_shadow_max_distance = 40.0
	add_child(moon)
	moon.look_at_from_position(Vector3(-10, 20, 8), Vector3.ZERO)


## A night sky: deep blue fading to violet at the horizon, scattered stars and a big moon.
static func night_sky() -> Texture2D:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var top := Color(0.02, 0.03, 0.09)
	var mid := Color(0.07, 0.07, 0.2)
	var hor := Color(0.22, 0.14, 0.3)
	for y in H:
		var t := float(y) / (H * 0.5)  # 0 top .. 1 horizon
		var c: Color = top.lerp(mid, clampf(t * 1.4, 0, 1)) if t < 0.7 else mid.lerp(hor, clampf((t - 0.7) / 0.3, 0, 1))
		if y > H / 2:
			c = hor.darkened(clampf((y - H / 2) / 40.0, 0, 0.7))
		img.fill_rect(Rect2i(0, y, W, 1), c)  # a whole row at once: quick even on phones
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 700:
		var x := rng.randi() % W
		var y := rng.randi() % int(H * 0.46)
		var b := rng.randf_range(0.35, 1.0) * (1.0 - float(y) / H)
		img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(1, 0.97, 0.9), b))
	# the moon, with a soft halo
	var mc := Vector2(W * 0.38, H * 0.2)
	for y in range(int(mc.y) - 60, int(mc.y) + 60):
		for x in range(int(mc.x) - 60, int(mc.x) + 60):
			var d := Vector2(x, y).distance_to(mc)
			var c := img.get_pixel(x, y)
			if d < 16.0:
				c = Color(0.97, 0.95, 0.86)
			elif d < 60.0:
				c = c.lerp(Color(0.6, 0.62, 0.85), pow(1.0 - (d - 16.0) / 44.0, 2.0) * 0.45)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _ground(f: String, size: Vector2, col: Color, center := Vector2.ZERO) -> void:
	_box(f, Vector3(size.x, 1, size.y), Vector3(center.x, -0.5, center.y), _mat(col, 0.85))


## The shared shell of a bank floor: 40 x 26 m, elevator lobby on the south wall,
## stairs in the south-west corner, ceiling lights.
func _bank_shell(f: String, wall_col: Color, floor_col: Color, light_col: Color) -> Material:
	var looks := {"admin": ["carpet", "panels"], "meeting": ["planks", "panels"], "lab": ["tiles", "tiles"]}
	_box(f, Vector3(41, 1, 27), Vector3(0, -0.5, 0), Perf.surface(looks[f][0], floor_col, 0.85))
	var wm := Perf.surface(looks[f][1], wall_col, 0.8)
	_wall(f, Vector2(-20, -13), Vector2(20, -13), wm)
	_wall(f, Vector2(-20, 13), Vector2(-3, 13), wm)
	_wall(f, Vector2(3, 13), Vector2(20, 13), wm)
	_wall(f, Vector2(-20, -13), Vector2(-20, 13), wm)
	_wall(f, Vector2(20, -13), Vector2(20, 13), wm)
	_box(f, Vector3(41, 0.3, 27), Vector3(0, 3.75, 0), _mat(wall_col.darkened(0.4)))
	# elevator doors behind the lobby
	_box(f, Vector3(6, 3.6, 0.3), Vector3(0, 1.8, 13.6), _mat(Color(0.12, 0.11, 0.14), 0.4, 0.6))
	_box(f, Vector3(2.6, 2.8, 0.1), Vector3(0, 1.4, 13.42), _mat(Color(0.65, 0.55, 0.3), 0.35, 0.8), false)
	_box(f, Vector3(0.05, 2.8, 0.12), Vector3(0, 1.4, 13.38), _mat(Color(0.1, 0.1, 0.1)), false)
	_box(f, Vector3(1.4, 0.18, 0.06), Vector3(0, 3.0, 13.4), _glow(Color(1.0, 0.75, 0.3), 3.0), false)
	_sign(f, FLOOR_NAMES[f], Vector3(0, 3.25, 13.3), PI, Color(0.95, 0.9, 0.7), 40)
	# stairs door, where trainees come from
	_box(f, Vector3(2.0, 2.6, 0.1), Vector3(-17, 1.3, 12.82), _mat(Color(0.2, 0.32, 0.22)), false)
	_sign(f, "STAIRS", Vector3(-17, 2.85, 12.8), PI, Color(0.4, 1.0, 0.6), 36)
	stairs[f] = ORIGIN[f] + Vector3(-17, 0, 11.2)
	# ceiling panels and lights
	for x in [-12.0, 0.0, 12.0]:
		for z in [-7.0, 5.0]:
			_box(f, Vector3(2.4, 0.06, 0.8), Vector3(x, 3.58, z), _glow(light_col, 2.0), false)
			floor_lights[f].append(_light(f, Vector3(x, 3.2, z), light_col, 1.6, 12.0))
	# elevator call button: only matters on the way out
	var fl := f
	_spot("elev_" + f, f, Vector3(1.8, 0, 12.2), "ELEVATOR", "Hold to ride the elevator up", "", 1.0,
		func(): return stage == "escape" and teams_on(fl),
		func(): _ride_up(fl), Color(1.0, 0.75, 0.3))
	alarms[f] = []
	return wm


func teams_on(f: String) -> bool:
	for t in teams:
		if t["floor"] == f:
			return true
	return false


func _alarm_button(f: String, local: Vector3) -> void:
	_box(f, Vector3(0.4, 0.4, 0.12), local, _glow(Color(1.0, 0.15, 0.1), 3.0), false)
	_sign(f, "ALARM", local + Vector3(0, 0.4, 0), 0.0, Color(1.0, 0.4, 0.35), 30)
	alarms[f].append(ORIGIN[f] + Vector3(local.x, 0, local.z))


func _desk(f: String, local: Vector3, with_screen := true) -> void:
	_box(f, Vector3(2.1, 0.78, 0.9), local + Vector3(0, 0.39, 0), _mat(Color(0.3, 0.2, 0.14), 0.8))
	_box(f, Vector3(2.3, 0.08, 1.05), local + Vector3(0, 0.82, 0), Perf.surface("planks", Color(0.62, 0.44, 0.3), 0.6), false)
	if with_screen:
		_prop(f, "office/computerScreen.glb", local + Vector3(0.3, 0.86, -0.25), PI, 2.0)
		_box(f, Vector3(0.66, 0.4, 0.02), local + Vector3(0.3, 1.2, -0.33), _glow(Color(0.35, 0.85, 0.75), 0.9), false)
		_prop(f, "office/computerKeyboard.glb", local + Vector3(0.3, 0.86, -0.02), PI, 2.0)
	_prop(f, "office/chairDesk.glb", local + Vector3(0.3, 0, -0.9), PI, 2.0)


# ---------- the city ----------

func _build_city() -> void:
	var f := "city"
	_box(f, Vector3(70, 1, 120), Vector3(0, -0.5, -20), Perf.surface("tiles", Color(0.3, 0.29, 0.33), 0.9))
	_box(f, Vector3(12, 0.02, 110), Vector3(0, 0.01, -20), Perf.surface("asphalt", Color(0.2, 0.2, 0.24), 0.75), false)
	for side in [-1, 1]:
		_box(f, Vector3(0.25, 0.1, 110), Vector3(side * 6.1, 0.05, -20), _mat(Color(0.5, 0.48, 0.5), 0.8), false)
	for z in range(-70, 30, 6):
		_box(f, Vector3(0.18, 0.025, 2.4), Vector3(0, 0.02, z), _mat(Color(0.75, 0.72, 0.6)), false)
	# towers either side, with lit windows
	var tower_mats := {}
	for side in [-1, 1]:
		var z := 30.0
		while z > -78.0:
			var depth := randf_range(7.0, 11.0)
			var h := randf_range(12.0, 30.0)
			# window materials are shared by towers of about the same size
			var uv := Vector3(maxf(1, roundf(depth / 6.0)), maxf(1, roundf(h / 12.0)), 1)
			var m: StandardMaterial3D = tower_mats.get(uv)
			if m == null:
				m = _mat(Color(0.15, 0.13, 0.22)).duplicate()
				m.emission_enabled = true
				m.emission = Color.BLACK
				m.emission_texture = main._window_texture()
				m.uv1_scale = uv
				tower_mats[uv] = m
			var gap: bool = side == 1 and z > -61.0 and z - depth < -44.0  # leave the alley open
			if not gap:
				_box(f, Vector3(10, h, depth), Vector3(side * 13.0, h / 2.0, z - depth / 2.0), m)
			z -= depth + 0.4
	# the alley on the right, and the boarded-up tunnel at its end
	_box(f, Vector3(16, 6, 1), Vector3(16, 3, -45), _mat(Color(0.18, 0.15, 0.2)))
	_box(f, Vector3(16, 6, 1), Vector3(16, 3, -60), _mat(Color(0.18, 0.15, 0.2)))
	_box(f, Vector3(1, 6, 16), Vector3(24, 3, -52.5), _mat(Color(0.2, 0.17, 0.22)))
	_box(f, Vector3(3.4, 3.2, 0.3), Vector3(23.3, 1.6, -52.5), _mat(Color(0.06, 0.05, 0.06)), false)
	for i in 4:
		var plank := _box(f, Vector3(0.12, 0.25, 3.4), Vector3(23.1, 0.6 + i * 0.7, -52.5), _mat(Color(0.42, 0.3, 0.18)), false)
		plank.rotation.x = randf_range(-0.15, 0.15)
	_sign(f, "NO ENTRY", Vector3(23.05, 3.5, -52.5), -PI / 2, Color(1.0, 0.85, 0.4), 48)
	_light(f, Vector3(21, 3, -52.5), Color(0.4, 1.0, 0.6), 1.2, 6.0)
	_spot("boards", f, Vector3(22.2, 0, -52.5), "TUNNEL", "Hold to pull the boards off", "", 1.2,
		func(): return true, func(): _enter_tunnel(), Color(0.4, 1.0, 0.6))
	# invisible walls keep the walk on the street
	for w in [[Vector3(-8, 2, -20), Vector3(0.5, 4, 110)], [Vector3(8, 2, -5), Vector3(0.5, 4, 80)], [Vector3(8, 2, -68), Vector3(0.5, 4, 16)],
			[Vector3(0, 2, 30), Vector3(16, 4, 0.5)], [Vector3(0, 2, -75), Vector3(16, 4, 0.5)]]:
		var sb := StaticBody3D.new()
		floors[f].add_child(sb)
		sb.global_position = w[0]
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = w[1]
		c.shape = b
		sb.add_child(c)
	# warm street lamps
	var lamp_i := 0
	for z in [22.0, 6.0, -10.0, -26.0, -42.0, -64.0]:
		for side in [-1, 1]:
			var p := Vector3(side * 6.5, 0, z + (4.0 if side == 1 else 0.0))
			_box(f, Vector3(0.14, 5.2, 0.14), p + Vector3(0, 2.6, 0), _mat(Color(0.1, 0.09, 0.14), 0.4, 0.6), false)
			_box(f, Vector3(0.7, 0.14, 0.3), p + Vector3(-side * 0.3, 5.2, 0), _glow(Color(1.0, 0.7, 0.4), 5.0), false)
			# phones: every other lamp casts light (zig-zag), a little brighter and wider
			lamp_i += 1
			if not main.lite:
				_light(f, p + Vector3(-side * 0.3, 4.9, 0), Color(1.0, 0.66, 0.38), 2.4, 11.0)
			elif (lamp_i + (lamp_i - 1) / 2) % 2 == 0:
				_light(f, p + Vector3(-side * 0.3, 4.9, 0), Color(1.0, 0.66, 0.38), 2.9, 14.0)
	# Minnashore's rich, shady side: a casino and a jeweller's
	var trees := ["nature/CommonTree_1.gltf", "nature/CommonTree_2.gltf", "nature/CommonTree_3.gltf"]
	var ti := 0
	for z in [14.0, -2.0, -18.0, -34.0, -54.0]:
		for side in [-1, 1]:
			var tp := Vector3(side * 7.2, 0, z + (2.0 if side == 1 else -2.0))
			_box(f, Vector3(1.3, 0.3, 1.3), tp + Vector3(0, 0.15, 0), _mat(Color(0.32, 0.3, 0.34), 0.9), false)
			_prop(f, trees[ti % 3], tp + Vector3(0, 0.3, 0), randf() * TAU, 0.42)
			_prop(f, "nature/Bush_Common_Flowers.gltf", tp + Vector3(0, 0, 3.2), randf() * TAU, 0.5)
			ti += 1
	_sign(f, "CASINO", Vector3(-7.9, 6, -14), PI / 2, Color(2.8, 0.7, 1.6), 140)
	_light(f, Vector3(-6, 5, -14), Color(1.0, 0.35, 0.65), 2.0, 10.0)
	_sign(f, "OPAL JEWELLERS", Vector3(7.9, 4.5, 0), -PI / 2, Color(0.5, 2.2, 2.6), 80)
	_light(f, Vector3(6, 4, 0), Color(0.3, 0.95, 1.0), 1.5, 8.0)
	# parked cars
	for c in [[Vector3(-5, 0.6, 10), Color(0.5, 0.1, 0.12)], [Vector3(5, 0.6, -18), Color(0.12, 0.2, 0.45)], [Vector3(-5, 0.6, -36), Color(0.15, 0.15, 0.17)]]:
		_box(f, Vector3(1.8, 1.0, 4.2), c[0], _mat(c[1], 0.3, 0.4))
		_box(f, Vector3(1.6, 0.6, 2.2), c[0] + Vector3(0, 0.75, 0.2), _mat(Color(0.1, 0.12, 0.16), 0.15, 0.3), false)


# ---------- the tunnel and the elevator top ----------

func _build_tunnel() -> void:
	var f := "tunnel"
	_box(f, Vector3(16, 1, 44), Vector3(0, -0.5, 10), Perf.surface("concrete", Color(0.26, 0.24, 0.22), 1.0))
	var rock := Perf.surface("rock", Color(0.36, 0.31, 0.27), 1.0)
	_wall(f, Vector2(-2.5, 30), Vector2(-2.5, 2), rock, 3.4)
	_wall(f, Vector2(2.5, 30), Vector2(2.5, 2), rock, 3.4)
	_box(f, Vector3(5.4, 0.4, 30), Vector3(0, 3.4, 16), rock)
	_wall(f, Vector2(-2.5, 30), Vector2(2.5, 30), rock, 3.4)
	# old rails
	for x in [-0.6, 0.6]:
		_box(f, Vector3(0.08, 0.08, 28), Vector3(x, 0.04, 16), _mat(Color(0.35, 0.3, 0.28), 0.4, 0.8), false)
	for z in range(4, 30, 6):
		_light(f, Vector3(0, 3.0, z), Color(1.0, 0.75, 0.45), 1.2, 7.0)
		_box(f, Vector3(0.3, 0.15, 0.3), Vector3(0, 3.15, z), _glow(Color(1.0, 0.75, 0.45), 3.0), false)
	# the elevator hall: new concrete, out of place down here
	for z in [7.0, 19.0]:
		_prop(f, "dungeon/torch_mounted.gltf", Vector3(-2.35, 1.6, z), PI / 2, 0.6)
		_prop(f, "dungeon/torch_mounted.gltf", Vector3(2.35, 1.6, z + 6.0), -PI / 2, 0.6)
	_prop(f, "dungeon/barrel_large.gltf", Vector3(-1.8, 0, 26.5), 0.0, 0.45, true)
	_prop(f, "dungeon/barrel_small_stack.gltf", Vector3(1.7, 0, 13.0), -PI / 2, 0.5, true)
	_prop(f, "dungeon/crates_stacked.gltf", Vector3(-6.5, 0, 0.6), 0.3, 0.6, true)
	_prop(f, "dungeon/keg.gltf", Vector3(6.6, 0, 0.8), -0.4, 0.45, true)
	_prop(f, "dungeon/box_large.gltf", Vector3(6.8, 0, -7.4), 0.2, 0.6, true)
	_prop(f, "dungeon/shelves.gltf", Vector3(-7.7, 0, -2.0), PI / 2, 0.8, true)
	var conc := Perf.surface("concrete", Color(0.48, 0.48, 0.5), 0.85)
	_wall(f, Vector2(-8, 2), Vector2(-2.5, 2), conc)
	_wall(f, Vector2(2.5, 2), Vector2(8, 2), conc)
	_wall(f, Vector2(-8, 2), Vector2(-8, -9), conc)
	_wall(f, Vector2(8, 2), Vector2(8, -9), conc)
	_wall(f, Vector2(-8, -9), Vector2(8, -9), conc)
	_box(f, Vector3(16.3, 0.3, 11.3), Vector3(0, 3.75, -3.5), conc)
	_box(f, Vector3(3.0, 3.0, 0.1), Vector3(0, 1.5, -8.8), _mat(Color(0.65, 0.55, 0.3), 0.35, 0.8), false)
	_box(f, Vector3(0.05, 3.0, 0.12), Vector3(0, 1.5, -8.75), _mat(Color(0.1, 0.1, 0.1)), false)
	_box(f, Vector3(1.6, 0.2, 0.06), Vector3(0, 3.2, -8.8), _glow(Color(1.0, 0.75, 0.3), 3.0), false)
	_box(f, Vector3(2.0, 2.6, 0.1), Vector3(-7.85, 1.3, -6), _mat(Color(0.2, 0.32, 0.22)), false)
	_sign(f, "STAIRS", Vector3(-7.8, 2.85, -6), PI / 2, Color(0.4, 1.0, 0.6), 36)
	stairs[f] = ORIGIN[f] + Vector3(-6.5, 0, -6)
	for x in [-4.0, 4.0]:
		floor_lights[f].append(_light(f, Vector3(x, 3.2, -4), Color(0.85, 1.0, 0.92), 1.8, 11.0))
	_spot("call", f, Vector3(1.9, 0, -8.0), "ELEVATOR", "Hold to call the elevator", "", 1.0,
		func(): return stage == "tunnel", func(): _reach_elevator(), Color(1.0, 0.75, 0.3))
	alarms[f] = []


# ---------- level 1: admin ----------

func _build_admin() -> void:
	var f := "admin"
	var wm := _bank_shell(f, Color(0.62, 0.55, 0.45), Color(0.3, 0.33, 0.42), Color(1.0, 0.94, 0.82))
	# comms room (west), coordinator's office (north-east), records (south-east)
	_wall(f, Vector2(-11, -13), Vector2(-11, -7.2), wm)
	_wall(f, Vector2(-11, -5.3), Vector2(-11, -3), wm)
	_wall(f, Vector2(-20, -3), Vector2(-11, -3), wm)
	_wall(f, Vector2(9, -13), Vector2(9, -9.2), wm)
	_wall(f, Vector2(9, -7.3), Vector2(9, -3), wm)
	_wall(f, Vector2(9, -3), Vector2(20, -3), wm)
	_wall(f, Vector2(9, 3), Vector2(9, 4.8), wm)
	_wall(f, Vector2(9, 6.7), Vector2(9, 13), wm)
	_wall(f, Vector2(9, 3), Vector2(20, 3), wm)
	_sign(f, "COMMS", Vector3(-10.8, 2.9, -6.2), -PI / 2, Color(0.5, 1.0, 0.7), 40)
	_sign(f, "COORDINATOR", Vector3(8.8, 2.9, -8.2), PI / 2, Color(1.0, 0.85, 0.4), 40)
	_sign(f, "RECORDS", Vector3(8.8, 2.9, 5.8), PI / 2, Color(0.8, 0.85, 1.0), 40)
	# delivery desks: low cover
	for row in [-7.0, -2.0, 3.0]:
		for x in [-6.0, -1.0, 4.0]:
			_desk(f, Vector3(x, 0, row))
	# a big map of powder routes on the north wall
	_box(f, Vector3(8, 2.4, 0.08), Vector3(-1, 2.0, -12.8), _mat(Color(0.75, 0.7, 0.55)), false)
	_box(f, Vector3(6, 0.06, 0.1), Vector3(-1, 2.2, -12.74), _glow(Color(0.3, 1.0, 0.55), 2.0), false)
	_box(f, Vector3(0.06, 1.6, 0.1), Vector3(-2.5, 2.0, -12.74), _glow(Color(0.3, 1.0, 0.55), 2.0), false)
	# comms computer
	_box(f, Vector3(3.2, 1.1, 0.8), Vector3(-17.5, 0.55, -11.8), _mat(Color(0.15, 0.15, 0.18), 0.4, 0.5))
	_box(f, Vector3(2.8, 1.2, 0.08), Vector3(-17.5, 1.8, -12.6), _glow(Color(0.3, 0.8, 1.0), 1.6), false)
	_spot("hack", f, Vector3(-17.5, 0, -10.6), "HACK", "Hold to hack the comms computer", "rocket", 3.0,
		func(): return true, func(): _do_hack(), TEAMS[0]["col"])
	# vent hatch in records
	_box(f, Vector3(1.2, 0.05, 1.2), Vector3(17.5, 3.58, 11), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.7), false)
	_box(f, Vector3(0.6, 2.4, 0.2), Vector3(17.5, 1.2, 12.6), _mat(Color(0.4, 0.4, 0.42), 0.5, 0.6))
	_spot("scout", f, Vector3(17.5, 0, 11.2), "VENTS", "Hold to fly up into the vents and scout", "hedwig", 2.5,
		func(): return true, func(): _do_scout(), TEAMS[0]["col"])
	# the coordinator's safe
	_box(f, Vector3(1.1, 1.3, 0.9), Vector3(18.6, 0.65, -11.6), _mat(Color(0.22, 0.24, 0.24), 0.3, 0.8))
	_box(f, Vector3(0.18, 0.18, 0.05), Vector3(18.6, 0.8, -11.14), _mat(Color(0.75, 0.65, 0.3), 0.3, 0.9), false)
	_desk(f, Vector3(14, 0, -9))
	_spot("safe", f, Vector3(18.4, 0, -10.4), "SAFE", "Hold to crack the safe", "edith", 3.5,
		func(): return jobs.get("codes", false), func(): _do_safe(), TEAMS[0]["col"])
	# guards: four desk workers, two patrols, the coordinator, and someone in comms
	for p in [Vector3(-6, 0, -5.6), Vector3(4, 0, -5.6), Vector3(-1, 0, -0.6), Vector3(-6, 0, 4.4)]:
		_guard(f, p, 0, 0.0)
	_guard(f, Vector3(-8.5, 0, 8), 1, PI / 2, [Vector2(-8.5, 8), Vector2(7, 8), Vector2(7, -10.5), Vector2(-8.5, -10.5)])
	_guard(f, Vector3(7.5, 0, -1), 1, PI / 2, [Vector2(7.5, -1), Vector2(-9, -1)])
	_guard(f, Vector3(12, 0, -5), 2, PI / 2, [Vector2(11.5, -5.0), Vector2(17.5, -5.0)])
	_guard(f, Vector3(-14, 0, -5), 0, 0.0, [Vector2(-14, -5), Vector2(-14, -10), Vector2(-18.5, -7)])
	_camera(f, Vector3(-19.5, 3.3, 12.4), deg_to_rad(-45.0))
	_camera(f, Vector3(19.5, 3.3, 0), deg_to_rad(90.0))
	# dressing: plants, bookcases, bins, a waiting area
	for p in [Vector3(-10.4, 0, -12.3), Vector3(8.4, 0, -12.3), Vector3(-19.3, 0, 12.3), Vector3(8.3, 0, 12.3), Vector3(-10.4, 0, -3.6)]:
		_prop(f, "office/pottedPlant.glb", p, randf() * TAU, 2.6)
	for x in [11.0, 13.0, 15.0, 17.0]:
		_prop(f, "office/bookcaseClosedWide.glb", Vector3(x, 0, 12.7), PI, 2.4, true)
	for x in [-6.0, -1.0, 4.0]:
		_prop(f, "office/trashcan.glb", Vector3(x + 1.3, 0, -6.4), 0.0, 1.0)
	_prop(f, "furniture/couch.gltf", Vector3(-15.5, 0, 11.6), PI, 0.75, true)
	_prop(f, "furniture/armchair.gltf", Vector3(-18.6, 0, 9.0), PI / 2, 0.75, true)
	_prop(f, "furniture/rug_rectangle_A.gltf", Vector3(-15.5, 0.01, 9.0), 0.0, 0.9)
	_prop(f, "furniture/lamp_standing.gltf", Vector3(-12.6, 0, 12.2), 0.0, 0.8)
	_prop(f, "office/coatRackStanding.glb", Vector3(-19.4, 0, -2.4), 0.0, 2.4)


# ---------- level 2: meeting rooms ----------

func _build_meeting() -> void:
	var f := "meeting"
	var wm := _bank_shell(f, Color(0.5, 0.34, 0.36), Color(0.55, 0.36, 0.24), Color(1.0, 0.9, 0.76))
	# commanders' hall (north-east), small meeting room (north-west), briefing room (south-west)
	_wall(f, Vector2(2, -13), Vector2(2, -3), wm)
	_wall(f, Vector2(2, -3), Vector2(4.8, -3), wm)
	_wall(f, Vector2(6.8, -3), Vector2(20, -3), wm)
	_wall(f, Vector2(-9, -13), Vector2(-9, -6.2), wm)
	_wall(f, Vector2(-9, -4.3), Vector2(-9, -3), wm)
	_wall(f, Vector2(-20, -3), Vector2(-9, -3), wm)
	_wall(f, Vector2(-20, 3), Vector2(-12.2, 3), wm)
	_wall(f, Vector2(-10.3, 3), Vector2(-8, 3), wm)
	_wall(f, Vector2(-8, 3), Vector2(-8, 13), wm)
	_sign(f, "COMMANDERS' HALL", Vector3(5.8, 2.9, -2.8), 0.0, Color(1.0, 0.85, 0.4), 40)
	_sign(f, "BRIEFING", Vector3(-11.2, 2.9, 3.2), 0.0, Color(0.8, 0.85, 1.0), 40)
	# the meeting table and the commanders around it
	_box(f, Vector3(7, 0.8, 2.6), Vector3(12, 0.4, -8.5), _mat(Color(0.28, 0.16, 0.1), 0.5))
	_box(f, Vector3(0.5, 0.6, 0.5), Vector3(12, 1.1, -8.5), _glow(Color(0.3, 1.0, 0.55), 2.0), false)
	_light(f, Vector3(12, 2.5, -8.5), Color(0.4, 1.0, 0.6), 1.2, 6.0)
	_guard(f, Vector3(12, 0, -11), 3, PI)
	_guard(f, Vector3(8, 0, -8.5), 2, -PI / 2)
	_guard(f, Vector3(16, 0, -8.5), 2, PI / 2)
	# a vent on the hall's west wall, reachable from the corridor
	_box(f, Vector3(0.1, 0.6, 0.9), Vector3(1.8, 0.6, -9), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.7), false)
	_spot("bug", f, Vector3(1.0, 0, -9), "BUG", "Hold to slip a listening bug through the vent", "paddington", 2.5,
		func(): return true, func(): _do_bug(), TEAMS[1]["col"])
	# a few chairs and plants in the corridor for cover
	for p in [Vector3(-3, 0, -8), Vector3(-3, 0, 1), Vector3(6, 0, 4), Vector3(13, 0, 6)]:
		_prop(f, "furniture/couch.gltf", p, 0.0, 0.62, true)
	for p in [Vector3(-14, 0, 6.6), Vector3(-12, 0, 6.6), Vector3(-16, 0, 6.6), Vector3(-14, 0, 12.0), Vector3(-12, 0, 12.0), Vector3(-16, 0, 12.0)]:
		_prop(f, "furniture/chair_A.gltf", p, 0.0 if p.z < 8 else PI, 0.75)
	for x in [-16.0, -12.0, -4.0, 0.0]:
		_prop(f, "furniture/pictureframe_large_A.gltf", Vector3(x, 1.4, -12.85), 0.0, 0.9)
	for p in [Vector3(19.2, 0, -3.8), Vector3(2.8, 0, -12.2), Vector3(-19.2, 0, 2.2)]:
		_prop(f, "furniture/cactus_medium_A.gltf", p, 0.0, 0.9)
	_prop(f, "furniture/shelf_B_large_decorated.gltf", Vector3(-19.6, 0, -8), PI / 2, 0.8, true)
	_prop(f, "furniture/lamp_standing.gltf", Vector3(19.2, 0, -12.2), 0.0, 0.8)
	for p in [Vector3(-14, 0, 8), Vector3(-14, 0, 10.5)]:
		_box(f, Vector3(4, 0.8, 1.2), p + Vector3(0, 0.4, 0), _mat(Color(0.3, 0.22, 0.16)))
	# guards: one at the hall door, two walking the corridors
	_guard(f, Vector3(5.8, 0, -1.6), 1, PI)
	_guard(f, Vector3(-5, 0, -11), 0, 0.0, [Vector2(-5, -11), Vector2(-5, 7), Vector2(-1, 7)])
	_guard(f, Vector3(17, 0, 0), 1, PI / 2, [Vector2(17, 0), Vector2(17, 9), Vector2(4, 9), Vector2(4, 0)])
	_guard(f, Vector3(-15, 0, -8), 0, 0.0, [Vector2(-15, -8), Vector2(-12, -8)])
	_camera(f, Vector3(-8.6, 3.3, -12.4), deg_to_rad(-160.0), 0.5)


# ---------- basement: laboratory ----------

func _build_lab() -> void:
	var f := "lab"
	var wm := _bank_shell(f, Color(0.78, 0.84, 0.84), Color(0.62, 0.68, 0.7), Color(0.85, 0.97, 0.95))
	# powder vault (north-east, behind a heavy door), head scientist's office (south-east)
	_wall(f, Vector2(8, -13), Vector2(8, -9.4), wm)
	_wall(f, Vector2(8, -6.6), Vector2(8, -3), wm)
	_wall(f, Vector2(8, -3), Vector2(20, -3), wm)
	_wall(f, Vector2(8, 3), Vector2(8, 4.8), wm)
	_wall(f, Vector2(8, 6.7), Vector2(8, 13), wm)
	_wall(f, Vector2(8, 3), Vector2(20, 3), wm)
	var door := _box(f, Vector3(0.4, 3.6, 2.9), Vector3(8, 1.8, -8), _mat(Color(0.5, 0.5, 0.55), 0.3, 0.9))
	door.name = "VaultDoor"
	door.set_meta("keep", true)  # it slides open
	_sign(f, "POWDER VAULT", Vector3(7.75, 3.2, -8), PI / 2, Color(0.4, 1.0, 0.6), 40)
	_sign(f, "HEAD SCIENTIST", Vector3(7.8, 2.9, 5.8), PI / 2, Color(0.8, 0.85, 1.0), 40)
	# lab benches with bubbling green flasks
	for row in [-9.0, -4.0, 1.0, 6.0]:
		for x in [-14.0, -5.0]:
			_box(f, Vector3(6, 0.95, 1.1), Vector3(x, 0.475, row), _mat(Color(0.5, 0.55, 0.58), 0.5, 0.3))
			_box(f, Vector3(6.2, 0.06, 1.25), Vector3(x, 0.98, row), _mat(Color(0.12, 0.13, 0.15), 0.3), false)
			for k in 3:
				_box(f, Vector3(0.18, 0.35, 0.18), Vector3(x - 2 + k * 2, 1.12, row), _glow(Color(0.25, 1.0, 0.5), 2.0), false)
	_light(f, Vector3(-9.5, 1.8, -2), Color(0.3, 1.0, 0.55), 1.0, 9.0)
	# the hourglasses in the vault
	for k in 6:
		main._hourglass(ORIGIN[f] + Vector3(11 + (k % 3) * 2.8, 0, -11.5 + (k / 3) * 2.2), 1.5)
	_light(f, Vector3(14, 2.8, -8), Color(0.3, 1.0, 0.55), 0.8, 8.0)
	_prop(f, "dungeon/chest_gold.gltf", Vector3(18.8, 0, -4.2), -PI / 2, 0.5, true)
	_prop(f, "dungeon/coin_stack_large.gltf", Vector3(16.5, 0, -4.0), 0.4, 0.5)
	_prop(f, "dungeon/box_stacked.gltf", Vector3(9.6, 0, -4.2), 0.0, 0.45, true)
	for p in [Vector3(-19.3, 0, -12.3), Vector3(7.3, 0, 12.3)]:
		_prop(f, "office/pottedPlant.glb", p, 0.0, 2.6)
	_prop(f, "office/bookcaseClosedWide.glb", Vector3(14.5, 0, 12.7), PI, 2.4, true)
	_spot("vault", f, Vector3(6.9, 0, -8), "VAULT", "Hold to punch in the vault code (4-1-7)", "snowy", 2.0,
		func(): return jobs.get("codes", false), func(): _do_vault(), TEAMS[2]["col"])
	_spot("sample", f, Vector3(13.5, 0, -8.5), "SAMPLE", "Hold to scoop up a powder sample", "snowy", 2.0,
		func(): return jobs.get("vault", false), func(): _do_sample(), TEAMS[2]["col"])
	_desk(f, Vector3(17.5, 0, 10.5))
	_spot("notes", f, Vector3(17.5, 0, 9.0), "NOTES", "Hold to copy the head scientist's notes", "smanbow", 3.0,
		func(): return true, func(): _do_notes(), TEAMS[2]["col"])
	_alarm_button(f, Vector3(-19.7, 1.3, 1.0))
	_alarm_button(f, Vector3(1.0, 1.3, -12.75))
	# scientists wander between the benches; two guards; the head scientist in his office
	var routes := [
		[Vector2(-17.5, -6.5), Vector2(-10.5, -6.5)],
		[Vector2(-8.5, -1.5), Vector2(-1.5, -1.5)],
		[Vector2(-17.5, 3.5), Vector2(-10.5, 3.5), Vector2(-10.5, -1.5)],
		[Vector2(-1.5, 8.5), Vector2(-8.5, 8.5)],
		[Vector2(-1.5, -11), Vector2(-8.5, -11), Vector2(-8.5, -6.5)],
	]
	for r in routes:
		_guard(f, Vector3(r[0].x, 0, r[0].y), 0, 0.0, r, "scientist")
	_guard(f, Vector3(6.6, 0, -10.8), 1, PI / 2)
	_guard(f, Vector3(3, 0, 10), 1, 0.0, [Vector2(3, 10), Vector2(3, -11.5), Vector2(-18.5, -11.5), Vector2(-18.5, 10)])
	_guard(f, Vector3(12, 0, 6), 2, -PI / 2, [Vector2(11.5, 6), Vector2(16.5, 6)])
	_camera(f, Vector3(-19.5, 3.3, -12.4), deg_to_rad(-135.0))
	_camera(f, Vector3(3.8, 3.3, 12.4), 0.0)


# ---------- fades ----------

func _fade(out: bool) -> void:
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # never leave the screen stuck black
	t.tween_property(fade, "color:a", 1.0 if out else 0.0, 0.45)
	await t.finished
