extends Node3D
## Chapter 1: the Minnashore bank. One big set piece: one connected bank around a glass atrium.
## The squad walks through Minnashore City among its citizens on an ordinary evening, finds an old
## boarded-up tunnel nobody guards any more, and follows it to the top of the bank: a
## huge glass atrium dropping down through every floor, with a glass lift in the middle.
## From any balcony you can see the other teams working on the floors above and below.
##   ADMIN (Edith, Hedwig, Rocket)        hack the cameras, scout the vents, steal the delivery papers
##   MEETING ROOMS (Paddington, Bruno, Haneda)   bug the commanders' meeting for the codes
##   TRAINING                              skipped on the way in (watch the trainees drill below you)
##   LABORATORY (Snowy, Smanbow, Rudolph)  open the vault, take a powder sample, copy the notes
##   EXIT TEAM (Ellen, William, Sheepy, Waddle)  hold the lift hall at the top of the atrium
## When the papers go, the alarm sounds: each team rides the glass lift up. The commander cuts
## the power at Training, so the lab team has to fight through every trainee in the bank first.
## Then everyone holds the lift hall, climbs back out to the street, and wins the big battle for
## Minnashore's square, with Dragon swooping in overhead.
## Tension without frustration: being spotted never fails the mission. A guard who sees you
## gives you a few seconds to stop him before he warns the floor.

const EnemyScript := preload("res://scripts/enemy.gd")

const TEAMS := [
	{"id": "admin", "name": "ADMIN", "floor": "admin", "toys": ["edith", "hedwig", "rocket"], "col": Color(1.0, 0.72, 0.42)},
	{"id": "meeting", "name": "MEETING ROOMS", "floor": "meeting", "toys": ["paddington", "bruno", "haneda"], "col": Color(0.56, 0.83, 1.0)},
	{"id": "lab", "name": "LABORATORY", "floor": "lab", "toys": ["snowy", "smanbow", "rudolph"], "col": Color(0.78, 0.61, 1.0)},
	{"id": "exit", "name": "EXIT TEAM", "floor": "tunnel", "toys": ["ellen", "william", "sheepy", "waddle"], "col": Color(1.0, 0.56, 0.64)},
]
const LEVEL_H := 9.0  # the bank's floors are stacked this far apart round the atrium
# the city on the surface; the bank far off under it, its floors stacked round one atrium
const ORIGIN := {
	"city": Vector3(0, 0, 0),
	"tunnel": Vector3(300, 0, 0),
	"admin": Vector3(300, -9, 0),
	"meeting": Vector3(300, -18, 0),
	"training": Vector3(300, -27, 0),
	"lab": Vector3(300, -36, 0),
}
const UNDER := ["tunnel", "admin", "meeting", "training", "lab"]
const BANK_FLOORS := ["admin", "meeting", "training", "lab"]
const SHAFT := Vector3(0, 0, 24)  # the glass lift, in the middle of the atrium (local to each level)
const FLOOR_NAMES := {"admin": "LEVEL 1 · ADMIN", "meeting": "LEVEL 2 · MEETING ROOMS", "training": "LEVEL 3 · TRAINING", "lab": "BASEMENT · LABORATORY", "tunnel": "THE LIFT HALL", "city": "MINNASHORE CITY"}
const GRACE := 3.0  # seconds a guard who spotted you takes to warn everyone
const REACH := 1.8
const MOONLIGHT := 0.7
const SQUARE_WAVES := [
	{"title": "The trading house", "grunts": 9, "shields": 3, "throwers": 3, "sg": 2,
		"line": ["ELLEN", "They're pouring out of the trading house. Spread out, everyone pick a fight!"]},
	{"title": "The vans", "grunts": 8, "shields": 3, "throwers": 3, "sg": 2, "thg": 2, "vans": true,
		"line": ["ROCKET", "Vans! They've called in everyone with a hat!"]},
	{"title": "The Commander", "grunts": 7, "shields": 2, "throwers": 3, "sg": 2, "thg": 1, "boss": true,
		"line": ["PADDINGTON", "Top hat AND sunglasses. That's the commander from the meeting."]},
]

var main
var floors := {}  # id -> Node3D holding that area's walls, lights, toys and soldiers
var cur_floor := "city"
var stage := "city"  # city | tunnel | descend | infiltrate | escape | hold | square | done
var teams: Array = []  # {def, toys, floor, idx}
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
var fade_note: Label
var see_t := 0.0
var env: Environment
var moon: DirectionalLight3D
var hint_tunnel := false
var hint_square := false
var tunnel_wave := 0
var square_wave := 0
var strafe_t := 7.0
var flags := {}
var brawl := false  # big fights: squadmates spread out and each take their own opponent
var car: Node3D  # the glass lift
var under_warm: Prewarm = null  # hidden loading of the bank, started at the tunnel boards
var under_warmed := false
var riding := false
var citizens  # city_folk.gd: who's out in Minnashore tonight
var vans: Array = []  # Node3D, drive into the square in wave two
var _glass_mat: StandardMaterial3D


# ---------- setup ----------

func build() -> void:
	Perf.pbr = true  # real texture sets (tools/make_pbr.py) on every surface
	Perf.lite = main.lite
	Perf.dry = false  # Minnashore at night: the streets shine wet
	_build_env()
	for f in ORIGIN:
		var n := Node3D.new()
		n.name = f
		add_child(n)
		floors[f] = n
		loud[f] = false
		floor_lights[f] = []
		alarms[f] = []
	_build_city()
	_build_square()
	citizens = preload("res://scripts/city_folk.gd").new(self)
	citizens.build()
	_build_tunnel()
	_build_admin()
	_build_meeting()
	_build_training()
	_build_lab()
	_build_shaft()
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
	fade_note = Label.new()  # says what's going on when the dark lasts
	fade_note.visible = false
	fade_note.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fade_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fade_note.add_theme_font_size_override("font_size", 24)
	fade_note.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	layer.add_child(fade_note)

	# the whole squad walks through the city together
	var order := ["ellen", "william", "sheepy", "waddle", "edith", "hedwig", "rocket", "paddington", "bruno", "haneda", "snowy", "smanbow", "rudolph"]
	for i in order.size():
		var p := Vector3((i % 4) * 1.4 - 2.1, 0.1, 16.0 + (i / 4) * 1.6)
		var t = main._add_toy(order[i], p)
		t.reparent(floors["city"])
		everyone.append(t)
	main.toys = everyone.duplicate()
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": d["floor"], "idx": 0})
	_show_floor("city")


# Show each place once (behind the loading cover) so its look is prepared now, not when the
# squad walks into it. The whole bank is one atrium, so a handful of views covers all of it:
# one frame each is enough to get every material and light ready.
func warm_up(cam: Camera3D) -> void:
	# a camera of our own: the player's camera rig keeps pulling its camera back
	var wc := Camera3D.new()
	wc.far = 200.0
	add_child(wc)
	wc.make_current()
	var views := [
		["city", ORIGIN["city"] + Vector3(0, 2.5, 4), ORIGIN["city"] + Vector3(0, 1.5, -20)],
		["city", ORIGIN["city"] + Vector3(0, 2.5, -70), ORIGIN["city"] + Vector3(0, 1.5, -100)],
		["tunnel", ORIGIN["tunnel"] + Vector3(0, 2.5, -30), ORIGIN["tunnel"] + Vector3(0, 1.5, -6)],
		["tunnel", ORIGIN["tunnel"] + Vector3(-10, 4, 18), ORIGIN["lab"] + Vector3(0, 0, 26)],
	]
	for f in BANK_FLOORS:
		views.append([f, ORIGIN[f] + Vector3(0, 2.5, 10), ORIGIN[f] + Vector3(0, 1.0, -10)])
	var shown := ""
	for v in views:
		var f: String = v[0]
		var under: bool = f in UNDER
		if under:
			main.load_step(FLOOR_NAMES[f].capitalize())  # the bank loads in hiding, at the tunnel
			continue
		var group := "under" if under else "city"
		if group != shown:
			shown = group
			_show_floor(f)
			for k in floors:
				floors[k].process_mode = Node.PROCESS_MODE_DISABLED
		wc.look_at_from_position(v[1], v[2])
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
	# up the street, towards the alley and the square
	main.camera_rig.yaw = 0.0
	for t in everyone:
		t.face_yaw = 0.0
	main.hud.show_banner("CHAPTER 1", "Minnashore · the powder bank", 3.5)
	_objective("Find the old tunnel in Minnashore")
	if main.env("SOFO_CH1TEST") != "":
		run_test(main.env("SOFO_CH1TEST"))
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Minnashore. Rich houses, shady characters. Stay together and keep your eyes open.", 4.5)
	radio("ELLEN", "You heard Dragon. Nobody wanders off.", 3.0)
	radio("WADDLE", "Waddle no wander. Waddle hungry.", 3.0)
	radio("HEDWIG", "Busy tonight. Nobody's looking twice at us. The old tunnel should be down an alley on the right.", 4.5)
	main.hud.show_hint("Left thumb walks, right thumb looks · the map shows the way" if main.hud.show_touch else "WASD walks, drag with the right button to look · the map shows the way")


# ---------- every frame ----------

func _process(delta: float) -> void:
	_radio_tick(delta)
	var p = main.player
	if p == null:
		return
	brawl = stage == "hold" or stage == "square" or (stage == "escape" and cur_floor == "training" and not jobs.get("power", false))
	match stage:
		"city":
			_warnings_tick(delta)
			_loud_tick()
			if not hint_tunnel and p.global_position.z < -40.0:
				hint_tunnel = true
				radio("HEDWIG", "Down that alley! An old tunnel, all boarded up. Nobody's used it in years.", 4.0)
				radio("EDITH", "Then why are there fresh footprints going in?", 3.5)
				_objective("Check out the old tunnel in the alley")
			if not hint_square and p.global_position.z < -78.0:
				hint_square = true
				radio("PADDINGTON", "The square. That big building with the hourglass sign is a Tonkinese trading house.", 4.5)
		"tunnel", "infiltrate", "escape":
			if stage == "tunnel" and p.global_position.z - ORIGIN["tunnel"].z > 13.5:
				_reach_hall()
			_cams_tick(delta)
			_warnings_tick(delta)
			_loud_tick()
		"hold":
			_hold_tick()
		"square":
			_square_tick(delta)
	_prompt_tick(delta)
	_see_tick(delta)


## The bank is one huge atrium, and a phone was drawing all five levels of it even from inside an office or the tunnel,
## where walls hide the rest. Levels you can't see aren't drawn; out on the balconies and in the lift they all come back.
func _see_tick(delta: float) -> void:
	see_t -= delta
	if see_t > 0.0 or not cur_floor in UNDER or main.player == null or under_warm != null:
		return
	see_t = 0.15
	var z: float = main.player.global_position.z - ORIGIN[cur_floor].z
	var shut_in: bool = not riding and stage != "descend" and z < (4.0 if cur_floor == "tunnel" else 10.5)
	for f in UNDER:
		# a level with a fight going on stays: soldiers only go for toys that are there to be seen
		floors[f].visible = not shut_in or f == cur_floor or f == "tunnel" or (loud[f] and teams_on(f))


## Who the guards on a floor can see: only the toy you're playing. Squadmates are quiet professionals.
func watch_targets(f: String) -> Array:
	if f != cur_floor or main.player == null or in_lobby(main.player):
		return []
	return [main.player]


## Just outside each bank floor's doors, on the balcony by the lift bridge, is a safe spot:
## nobody inside can see out to it.
func in_lobby(t) -> bool:
	if not cur_floor in BANK_FLOORS:
		return false
	var l: Vector3 = t.global_position - ORIGIN[cur_floor]
	return absf(l.x) < 3.4 and l.z > 11.6 and l.z < 17.2 and absf(l.y) < 3.0


func intensity() -> float:
	if stage in ["escape", "hold", "square"] or loud.get(cur_floor, false):
		return 1.0
	if stage == "infiltrate" or stage == "tunnel" or stage == "city":
		var worry := 0.0
		for e in _floor_enemies(cur_floor):
			worry = maxf(worry, e.suspicion)
		return 0.15 + worry * 0.5
	return 0.12


# ---------- areas ----------

## Underground, every level of the bank is visible and running at once (it's one atrium);
## the city is a separate place up top.
func _show_floor(f: String) -> void:
	cur_floor = f
	var under: bool = f in UNDER
	for k in floors:
		var on: bool = (k in UNDER) == under
		floors[k].visible = on
		floors[k].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	var outdoors := not under
	# A phone prepares every surface for the kinds of light that are on. Switching the moon off down here meant preparing
	# all of it a second time, as one long freeze, so on phones it stays up and just stops shining.
	moon.visible = outdoors or main.lite
	moon.light_energy = MOONLIGHT if outdoors else 0.0
	env.fog_enabled = true
	env.fog_density = 0.022 if outdoors else 0.009
	env.fog_light_color = Color(0.1, 0.11, 0.22) if outdoors else Color(0.07, 0.06, 0.05)
	env.ambient_light_color = Color(0.42, 0.46, 0.75) if outdoors else Color(0.66, 0.6, 0.54)
	env.ambient_light_energy = 0.6 if outdoors else 0.62
	SFX.ambience("amb_field")


## Hidden loading: while the player holds the button to pull the tunnel boards off (and
## through the fade), an off-screen camera looks round the tunnel, the lift hall, down the
## atrium and at every floor, so none of it stutters the first time it's seen.
func _warm_under() -> void:
	if under_warm != null or under_warmed:
		return
	for k in UNDER:
		floors[k].visible = true  # 300 m away and past the fog: nothing shows from the street
	var views: Array = [
		[ORIGIN["tunnel"] + Vector3(0, 2.5, -30), ORIGIN["tunnel"] + Vector3(0, 1.5, -6)],
		[ORIGIN["tunnel"] + Vector3(0, 2.5, -8), ORIGIN["tunnel"] + Vector3(0, 1.5, 15)],
		[ORIGIN["tunnel"] + Vector3(-10, 4, 18), ORIGIN["lab"] + Vector3(0, 0, 26)],
		[ORIGIN["training"] + Vector3(-9, 1.6, 30), ORIGIN["tunnel"] + Vector3(4, 6, 18)],
	]
	for f in BANK_FLOORS:
		views.append([ORIGIN[f] + Vector3(0, 2.5, 10), ORIGIN[f] + Vector3(0, 1.0, -10)])
		views.append([ORIGIN[f] + SHAFT + Vector3(0, 1.6, 0), ORIGIN[f] + Vector3(0, 1.0, 14)])
	under_warm = Prewarm.start(self, views)
	under_warm.finished.connect(func():
		under_warmed = true
		under_warm = null
		_show_floor(cur_floor))


func switch_team(i: int) -> void:
	if stage != "infiltrate" and stage != "escape":
		return
	if i < 0 or i >= teams.size() or riding:
		return
	if stage == "escape" and teams[i]["floor"] == "tunnel":
		i = 3  # teams that got out are already in the lift hall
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
	if stage == "hold":
		return "Hold the lift hall!"
	if stage == "square":
		return "Win the battle for the square!"
	if stage == "escape":
		if id == "exit":
			return "Hold the lift hall!" if _all_out() else "Hold the lift hall for the others"
		match teams[i]["floor"]:
			"tunnel":
				return "Out ✓"
			"training":
				if not jobs.get("power"):
					return "Fight through the training floor! (%d left)" % _fighters("training") if _fighters("training") > 0 else "Rudolph: get the lift's power back on"
				return "Ride the lift up!"
		return "Get to the glass lift!"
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
			return "Guard the lift hall"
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
		var l: Label3D = s["label"]
		if s["finished"]:
			continue
		if s["floor"] != cur_floor:
			l.visible = false  # the other levels of the atrium are in view: keep their markers quiet
			continue
		var ready: bool = s["ready"].call()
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
		if prompt["id"] == "boards":
			_warm_under()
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
		"power":
			return "Locked: clear the training floor first"
		"street":
			return "Not yet: hold the lift hall"
	if id.begins_with("elev_"):
		return "The lift's busy" if riding else "Only on the way out"
	return "Not yet"


# ---------- story beats ----------

func _enter_tunnel() -> void:
	stage = "tunnel"
	_warm_under()
	await _fade(true)
	fade_note.visible = true
	while not under_warmed:
		fade_note.text = "Into the powder bank...  %d%%" % int(100.0 * (under_warm.progress() if under_warm else 1.0))
		await get_tree().process_frame  # still loading the bank: stay dark a moment longer
	fade_note.visible = false
	for e in _floor_enemies("city"):
		e.queue_free()  # the street goes quiet behind them (the square fills up again later)
	loud["city"] = false
	warnings.clear()
	var i := 0
	for t in everyone:
		t.reparent(floors["tunnel"])
		if t.is_down():
			t.revive(0.6)
		t.global_position = ORIGIN["tunnel"] + Vector3((i % 4) * 1.2 - 1.8, 0.1, -32.5 + (i / 4) * 1.3)
		t.velocity = Vector3.ZERO
		t.face_yaw = PI
		i += 1
	_show_floor("tunnel")
	main.camera_rig.yaw = PI
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_objective("Follow the tunnel to the bank")
	await _fade(false)
	radio("WADDLE", "Is very dark. Waddle no like.", 3.0)
	radio("ROCKET", "Power cables. New ones. Somebody's running a whole building down here.", 4.0)
	radio("HEDWIG", "And nobody guarding it. They think the whole city's forgotten this tunnel.", 4.5)


func _reach_hall() -> void:
	if flags.get("hall"):
		return
	flags["hall"] = true
	main.hud.show_banner("THE TONKINESE POWDER BANK", "One glass lift, every floor", 3.5)
	radio("SHEEPY", "Woah. Look DOWN. It just keeps going.", 3.0)
	radio("ELLEN", "Admin, meeting rooms, training, and the lab at the very bottom. All round one big hole.", 4.5)
	_objective("Call the glass lift")


func _reach_elevator() -> void:
	stage = "descend"
	riding = true
	radio("ELLEN", "Admin team, meeting team, lab team: you know your jobs. The rest of us hold this hall.", 5.0, true)
	radio("ROCKET", "And on the way out, everyone comes back up this lift. Don't miss it.", 3.5)
	await _move_car(ORIGIN["tunnel"].y)
	# the three teams going down step into the glass lift; the exit team waves them off
	var riders: Array = []
	for tm in teams:
		if tm["floor"] != "tunnel":
			riders.append_array(tm["toys"])
	var k := 0
	for t in riders:
		if t.is_down():
			t.revive(0.6)
		t.velocity = Vector3.ZERO
		t.reparent(car)
		var inner := k >= 6
		var a: float = TAU * (k - 6 if inner else k) / (3.0 if inner else 6.0) + (0.5 if inner else 0.0)
		t.position = Vector3(cos(a), 0, sin(a)) * (0.4 if inner else 1.05) + Vector3(0, 0.15, 0)
		t.face_yaw = 0.0
		t.process_mode = Node.PROCESS_MODE_DISABLED
		k += 1
	# ride along with the last team out, the lab team, and watch the atrium go by
	var stay = main.player
	stay.move_input = Vector2.ZERO
	stay.process_mode = Node.PROCESS_MODE_DISABLED
	var lab_team: Dictionary = teams[2]
	main.camera_rig.target = lab_team["toys"][0]
	main.camera_rig.yaw = 0.0
	main.hud.show_banner("GOING DOWN", "Admin · Meeting rooms · Laboratory", 2.5)
	_objective("Ride down: each team gets off at its floor")
	await get_tree().create_timer(0.8).timeout
	for tm in teams:
		var f: String = tm["floor"]
		if f == "tunnel":
			continue
		await _move_car(ORIGIN[f].y)
		while not under_warmed:
			await get_tree().process_frame  # a slow phone: hold the lift until the bank is ready
		_show_floor(f)
		# this team steps out onto the bridge to their floor
		var j := 0
		for t in tm["toys"]:
			t.reparent(floors[f])
			t.global_position = ORIGIN[f] + Vector3((j - 1) * 0.8, 0.1, 20.4 - (j % 2) * 0.5)
			t.velocity = Vector3.ZERO
			t.face_yaw = 0.0
			t.process_mode = Node.PROCESS_MODE_INHERIT
			FX.puff(t.global_position + Vector3(0, 0.3, 0), Color(0.85, 1.0, 0.9), 5)
			j += 1
		SFX.at("el_dust", car.global_position, -12.0)
		if f != "lab":
			radio(tm["toys"][0].display_name(), "%s team, off at %s." % [tm["def"]["name"].capitalize(), FLOOR_NAMES[f].capitalize()], 2.0)
			await get_tree().create_timer(0.7).timeout
	stay.process_mode = Node.PROCESS_MODE_INHERIT
	riding = false
	stage = "infiltrate"
	await get_tree().create_timer(0.8).timeout
	await _fade(true)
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
		tw.tween_property(door, "position:y", door.position.y - 3.8, 1.2)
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
	radio("ELLEN", "That's our cue. Everyone, back up the glass lift. NOW.", 3.5)
	main.hud.show_banner("ALARM!", "Get every team up the glass lift", 3.0)
	FX.big_moment(Color(1.0, 0.25, 0.2))
	for t in everyone:
		t.disguise_ok = false
	for f in ["admin", "meeting", "lab", "tunnel"]:
		_floor_alarm(f, true)
		for k in 3:
			_trainee(f, 0)
	_refresh_objective()


## The glass lift: travel to a level. Whoever is riding goes with it.
func _move_car(y: float) -> void:
	var to := car.global_position
	to.y = y + 0.05
	var d := absf(to.y - car.global_position.y)
	if d < 0.1:
		return
	SFX.at("el_dust", car.global_position, -10.0)
	var tw := create_tween()
	tw.tween_property(car, "global_position", to, 0.8 + d / 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	FX.shake(0.12)


## A team rides the lift from one level to another: the car comes to them, they step in, and
## everyone can watch the car climb the atrium.
func _ride(tm: Dictionary, from_f: String, to_f: String) -> void:
	main.hud.show_banner("THE LIFT IS COMING", "", 1.4)
	await _move_car(ORIGIN[from_f].y)
	var k := 0
	for t in tm["toys"]:
		if t.is_down():
			t.revive(0.6)
		t.velocity = Vector3.ZERO
		t.reparent(car)
		t.position = Vector3(cos(k * 2.1) * 0.75, 0.15, sin(k * 2.1) * 0.75)
		t.process_mode = Node.PROCESS_MODE_DISABLED
		k += 1
	await get_tree().create_timer(0.4).timeout
	await _move_car(ORIGIN[to_f].y)
	k = 0
	for t in tm["toys"]:
		t.reparent(floors[to_f])
		t.global_position = ORIGIN[to_f] + Vector3(0, 0.1, 20.6 - k * 1.2)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.process_mode = Node.PROCESS_MODE_INHERIT
		k += 1
	_show_floor(to_f)


func _team_on(f: String) -> Dictionary:
	for t in teams:
		if t["floor"] == f:
			return t
	return {}


func _ride_up(f: String) -> void:
	var tm := _team_on(f)
	if tm.is_empty() or riding:
		return
	riding = true
	if f == "lab":
		radio("SNOWY", "Everyone in! Going up!", 2.0, true)
		await _ride(tm, "lab", "training")
		tm["floor"] = "training"
		for e in _floor_enemies("lab"):
			e.queue_free()  # left behind at the bottom
		riding = false
		_training_stop()
		return
	await _ride(tm, f, "tunnel")
	if f != "training":
		for e in _floor_enemies(f):
			e.queue_free()
	riding = false
	_arrive_top(tm)


## The commander cuts the lift at Training: the lab team has to beat every trainee in the bank.
func _training_stop() -> void:
	jobs["training_stop"] = true
	FX.shake(0.6)
	main.hud.show_banner("THE LIFT STOPPED!", "Level 3 · the training floor", 3.0)
	radio("THSG", "Cut the lift at Training! Drill Sergeant, they're all YOURS!", 4.0, true)
	radio("SMANBOW", "We're stuck on the training floor. And they've ALL seen us.", 3.5)
	radio("RUDOLPH", "Clear them out and I'll hot-wire the lift. Everyone pick a fight!", 4.0)
	_floor_alarm("training", true)
	for k in 6:
		_trainee("training", 0)
	_trainee("training", 1)
	_refresh_objective()


func _do_power() -> void:
	jobs["power"] = true
	FX.burst(main.player.global_position + Vector3(0, 1.2, 0), "magic", true)
	radio("RUDOLPH", "Lift's got power! Back on the bridge, quick!", 3.0, true)
	_refresh_objective()


func _arrive_top(tm: Dictionary) -> void:
	tm["floor"] = "tunnel"
	radio(tm["def"]["toys"][0].to_upper(), "%s team is out! We're in the lift hall." % tm["def"]["name"].capitalize(), 3.0, true)
	var next := -1
	for i in teams.size():
		if teams[i]["floor"] != "tunnel":
			next = i
			break
	if next < 0:
		_start_hold()
		return
	switch_team(next)


func _all_out() -> bool:
	for t in teams:
		if t["floor"] != "tunnel":
			return false
	return true


func _fighters(f: String) -> int:
	var n := 0
	for e in _floor_enemies(f):
		if e.kind != "scientist":
			n += 1
	return n


## Everyone's out of the bank. The last of its guards come up the stairs into the lift hall.
func _start_hold() -> void:
	stage = "hold"
	team_i = -1
	for f in BANK_FLOORS:
		for e in _floor_enemies(f):
			e.queue_free()
	var cur = main.player
	main.toys = everyone.duplicate()
	for t in everyone:
		if t.is_down():
			t.revive(0.6)
	main.switch_to(maxi(everyone.find(cur), 0))
	_show_floor("tunnel")
	tunnel_wave = 1
	radio("DRAGON", "Everyone's out of the bank. Now the whole guard's coming up the stairs. Hold that hall!", 4.5, true)
	main.hud.show_banner("HOLD THE LIFT HALL", "All thirteen of you · everyone picks a fight", 3.0)
	_objective("Hold the lift hall!")
	for k in 8:
		_trainee("tunnel", 0)
	_trainee("tunnel", 1)
	_trainee("tunnel", 1)


func _hold_tick() -> void:
	if tunnel_wave == 0 or tunnel_wave >= 3 or not _floor_enemies("tunnel").is_empty():
		return
	if tunnel_wave == 1:
		tunnel_wave = 2
		radio("ELLEN", "More of them! Sunglasses and top hats!", 3.5)
		for k in 7:
			_trainee("tunnel", 0)
		for k in 3:
			_trainee("tunnel", 1)
		_named_trainee("tunnel", 2, "SECURITY CHIEF")
	elif tunnel_wave == 2:
		tunnel_wave = 3
		radio("DRAGON", "That's the bank cleared. But the trading house in the square is full of their soldiers. Get back up to the street!", 5.0, true)
		radio("ELLEN", "Up the tunnel, everyone. One last fight.", 3.0)
		_objective("Back up the tunnel to the street")
		main.hud.show_banner("THE BANK IS CLEAR", "Back up the tunnel to the street", 3.0)


# ---------- the battle for the square ----------

func _start_square() -> void:
	stage = "square"
	await _fade(true)
	for f in UNDER:
		for e in _floor_enemies(f):
			e.queue_free()
	var k := 0
	for t in everyone:
		t.reparent(floors["city"])
		if t.is_down():
			t.revive(0.8)
		t.global_position = Vector3((k % 5) * 1.6 - 3.2, 0.1, -72.0 - (k / 5) * 1.5)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = t.global_position + Vector3(0, 0, -14)
		k += 1
	_show_floor("city")
	citizens.run_indoors()
	main.toys = everyone.duplicate()
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(0)
	main.camera_rig.yaw = 0.0
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_objective("Win the battle for the square!")
	await _fade(false)
	radio("WILLIAM", "Townsfolk are all indoors. Good. The square's full of soldiers.", 3.5, true)
	radio("DRAGON", "I'm coming in low. Watch for my fire, and stay out of it!", 4.0)
	strafe_t = 8.0
	_square_wave()


func _square_wave() -> void:
	square_wave += 1
	var w: Dictionary = SQUARE_WAVES[square_wave - 1]
	main.hud.show_banner("WAVE %d" % square_wave, w["title"], 2.5)
	SFX.play("alarm", -10.0)
	if w.has("line"):
		radio(w["line"][0], w["line"][1], 4.0)
	if w.get("vans", false):
		for v in vans:
			var n: Node3D = v
			n.visible = true
			var to: Vector3 = n.get_meta("to")
			var tw := create_tween()
			tw.tween_property(n, "global_position", to, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var i := 0
	var kinds := []
	for n in w.get("grunts", 0):
		kinds.append([0, "melee"])
	for n in w.get("shields", 0):
		kinds.append([0, "shield"])
	for n in w.get("throwers", 0):
		kinds.append([0, "ranged"])
	for n in w.get("sg", 0):
		kinds.append([1, "melee"])
	for n in w.get("thg", 0):
		kinds.append([2, "melee"])
	for kd in kinds:
		var at := Vector3((i % 7) * 5.0 - 15.0 + randf_range(-1, 1), 0.1, -104.0 - (i / 7) * 3.0 + randf_range(-1, 1))
		var e = _street_soldier(kd[0], kd[1], at)
		if kd[0] == 2:
			_named(e, "TOP HAT")
		i += 1
	if w.get("boss", false):
		_named(_street_soldier(3, "melee", Vector3(0, 0.1, -112)), "THE COMMANDER")
		radio("THSG", "You. Stole. My. PAPERS. Nobody leaves this square!", 4.0, true)


func _square_tick(delta: float) -> void:
	_dragon_tick(delta)
	if square_wave == 0 or square_wave > SQUARE_WAVES.size():
		return
	if not _floor_enemies("city").is_empty():
		return
	if square_wave < SQUARE_WAVES.size():
		var chat := [["SHEEPY", "That's the first lot! What's next?"], ["WADDLE", "Waddle won. Waddle STILL hungry."]]
		var c: Array = chat[(square_wave - 1) % chat.size()]
		radio(c[0], c[1], 3.0)
		for t in everyone:
			if t.is_down():
				t.revive(0.6)
		_square_wave()
		return
	square_wave += 1
	_finish()


## Dragon dives over the square and breathes fire on a cluster of soldiers. A ring shows where.
func _dragon_tick(delta: float) -> void:
	strafe_t -= delta
	if strafe_t > 0.0:
		return
	strafe_t = 9.0
	var foes := _floor_enemies("city")
	if foes.size() < 3:
		return
	var at: Vector3 = foes[randi() % foes.size()].global_position
	at.y = 0.05
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 2.95
	ring.mesh = tm
	ring.material_override = _glow(Color(1.0, 0.5, 0.15), 2.5)
	floors["city"].add_child(ring)
	ring.global_position = at
	if randf() < 0.5:
		radio("DRAGON", ["Incoming! Mind your tails!", "Coming through!", "Here's a little warmth for you."][randi() % 3], 2.5)
	await get_tree().create_timer(1.3).timeout
	if not is_instance_valid(ring) or stage != "square":
		return
	ring.queue_free()
	for k in 3:
		FX.burst(at + Vector3(randf_range(-1.5, 1.5), 0.6, randf_range(-1.5, 1.5)), "fire", k == 0)
	SFX.at("el_fire", at)
	FX.shake(0.4)
	for e in _floor_enemies("city"):
		var d: Vector3 = e.global_position - at
		d.y = 0.0
		if d.length() < 3.0:
			e.take_hit(55.0, 40.0, d.normalized() * 7.0 + Vector3(0, 4, 0), true)


func _finish() -> void:
	stage = "done"
	brawl = false
	_objective("Chapter 1 complete")
	main.hud.show_banner("MISSION COMPLETE", "The Minnashore bank · Chapter 1", 6.0)
	SFX.play("victory")
	FX.unlock("chapter1")
	radio("THSG", "This isn't over! The powder ALWAYS gets delivered!", 3.5, true)
	radio("DRAGON", "Everyone's out, and the square is ours. Good work, all of you.", 3.5)
	radio("EDITH", "Delivery routes, dates, how much powder goes where. This is going to keep the Tonkinese very busy.", 5.0)
	radio("SMANBOW", "And their notes. They want stronger powder. We need to know why.", 4.0)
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
		var sub := "Fight your way through. Trainees are coming up the stairs."
		if f == "city":
			sub = "Fight them off. More are coming."
		elif f == "tunnel":
			sub = "Fight them off. More guards are coming."
		main.hud.show_banner("THEY KNOW YOU'RE HERE", sub, 3.0)
		_trainee(f, 0)
		_trainee(f, 0)


func _loud_tick() -> void:
	# once every fighter on a loud floor is down, it goes quiet again
	for f in loud:
		if not loud[f] or stage == "escape":
			continue
		if _fighters(f) == 0:
			loud[f] = false
			for l in floor_lights[f]:
				(l as OmniLight3D).light_color = Color(0.85, 1.0, 0.92)
			if f == cur_floor:
				main.hud.show_banner("QUIET AGAIN", "Back to sneaking", 1.8)
			if f == "lab" and stage == "infiltrate":
				var s = _toy("snowy")
				s.disguise_ok = cur_floor == "lab"
	if stage == "escape" and cur_floor == "training" and not jobs.get("power") and team_i >= 0:
		_refresh_objective()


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



## Top hats calling for help: trainees come up the stairs of whichever level they're on.
func reinforce(pos: Vector3, count: int) -> void:
	var f := cur_floor
	var best := INF
	for k in floors:
		var d: float = (pos - ORIGIN[k]).length()
		if d < best:
			best = d
			f = k
	for i in count:
		_trainee(f, 0)


func _named(e, title: String):
	Trooper.dress_named(e, title)
	var tag := Label3D.new()
	tag.text = title
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 40
	tag.outline_size = 10
	tag.modulate = Color(0.75, 1.0, 0.8)
	tag.pixel_size = 0.005
	tag.position.y = 2.3
	e.add_child(tag)
	return e


func _named_trainee(f: String, rank: int, title: String) -> void:
	_trainee(f, rank)
	var last = null
	for c in floors[f].get_children():
		if c.is_in_group("enemies"):
			last = c
	if last:
		_named(last, title)


## A Tonkinese soldier out on the street, already looking for a fight.
func _street_soldier(rank: int, kind: String, local: Vector3):
	var e = EnemyScript.new()
	e.setup(rank, main, kind)
	floors["city"].add_child(e)
	e.floor_id = "city"
	e.mission = self
	e.global_position = ORIGIN["city"] + local
	e.died.connect(_on_enemy_died)
	FX.puff(e.global_position + Vector3(0, 0.5, 0), Color(0.35, 1.0, 0.6), 10, 0.05)
	if marked:
		e.set_marked(true)
	return e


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
	if f in ["admin", "meeting", "training", "lab"]:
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
	moon.light_energy = MOONLIGHT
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

## See-through glass for the atrium: walls, railings, the lift shaft.
func _glass() -> StandardMaterial3D:
	if _glass_mat == null:
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.albedo_color = Color(0.62, 0.86, 0.95, 0.09)
		_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_mat.roughness = 0.05
		_glass_mat.metallic = 0.3
		_glass_mat.rim_enabled = true
		_glass_mat.rim = 0.25
		_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass_mat


## The shared shell of a bank floor: 40 x 26 m, stairs in the south-west corner, ceiling
## lights. Its south side is a glass wall onto the atrium, with the doors in the middle.
func _bank_shell(f: String, wall_col: Color, floor_col: Color, light_col: Color) -> Material:
	var looks := {"admin": ["carpet", "panels"], "meeting": ["planks", "panels"], "training": ["planks", "concrete"], "lab": ["tiles", "tiles"]}
	var fm := Perf.surface(looks[f][0], floor_col, 0.85)
	_box(f, Vector3(41, 1, 27), Vector3(0, -0.5, 0), fm)
	var wm := Perf.surface(looks[f][1], wall_col, 0.8)
	_wall(f, Vector2(-20, -13), Vector2(20, -13), wm)
	_wall(f, Vector2(-20, -13), Vector2(-20, 13), wm)
	_wall(f, Vector2(20, -13), Vector2(20, 13), wm)
	_box(f, Vector3(41, 0.3, 27), Vector3(0, 3.75, 0), _mat(wall_col.darkened(0.4)))
	# the glass wall onto the atrium, with steel frames, and the doors in the middle
	var steel := _mat(Color(0.2, 0.2, 0.23), 0.35, 0.7)
	for side in [-1.0, 1.0]:
		_box(f, Vector3(17, 3.6, 0.12), Vector3(side * 11.5, 1.8, 13), _glass())
		for k in 5:
			_box(f, Vector3(0.14, 3.6, 0.2), Vector3(side * (3.0 + k * 4.25), 1.8, 13), steel, false)
		_box(f, Vector3(17, 0.14, 0.22), Vector3(side * 11.5, 0.07, 13), steel, false)
	_box(f, Vector3(40.6, 0.3, 0.3), Vector3(0, 3.6, 13), steel, false)
	# stairs door, where trainees come from
	_box(f, Vector3(2.0, 2.6, 0.1), Vector3(-17, 1.3, 12.82), _mat(Color(0.2, 0.32, 0.22)), false)
	_sign(f, "STAIRS", Vector3(-17, 2.85, 12.8), PI, Color(0.4, 1.0, 0.6), 36)
	stairs[f] = ORIGIN[f] + Vector3(-17, 0, 11.2)
	# ceiling panels and lights
	for x in [-12.0, 0.0, 12.0]:
		for z in [-7.0, 5.0]:
			_box(f, Vector3(2.4, 0.06, 0.8), Vector3(x, 3.58, z), _glow(light_col, 2.0), false)
			floor_lights[f].append(_light(f, Vector3(x, 3.2, z), light_col, 1.6, 11.0))
	_atrium_ring(f, fm, wm, light_col, f == "lab")
	_sign(f, FLOOR_NAMES[f], Vector3(0, 5.0, 13.2), 0.0, light_col.lightened(0.2), 90)
	# the lift: only matters on the way out (and, for the training floor, once its power is back)
	var fl := f
	_spot("elev_" + f, f, SHAFT + Vector3(0, 0, -2.8), "LIFT", "Hold to ride the glass lift up", "", 1.0,
		func(): return stage == "escape" and teams_on(fl) and not riding and (fl != "training" or jobs.get("power", false)),
		func(): _ride_up(fl), Color(1.0, 0.75, 0.3))
	if f == "training":
		_box(f, Vector3(0.9, 1.4, 0.4), Vector3(4.6, 1.2, 13.35), _mat(Color(0.3, 0.32, 0.3), 0.4, 0.6))
		_box(f, Vector3(0.6, 0.25, 0.05), Vector3(4.6, 1.5, 13.58), _glow(Color(1.0, 0.8, 0.2), 2.0), false)
		_sign(f, "LIFT POWER", Vector3(4.6, 2.2, 13.6), 0.0, Color(1.0, 0.8, 0.3), 30)
		_spot("power", f, Vector3(4.6, 0, 14.6), "POWER", "Hold to hot-wire the lift's power", "rudolph", 2.5,
			func(): return jobs.get("training_stop", false) and _fighters("training") == 0,
			func(): _do_power(), Color(1.0, 0.8, 0.3))
	return wm


## One level of the atrium: a balcony all round a big hole, glass railings, a bridge out to
## the glass lift, and tall walls up to the next level's balcony. bottom closes the hole (the
## lab is the floor of the atrium). The atrium is 24 x 14 m and drops through every level.
func _atrium_ring(f: String, floor_mat: Material, wall_mat: Material, light_col: Color, bottom := false) -> void:
	var h := LEVEL_H - 0.5
	_box(f, Vector3(40.6, 1, 4), Vector3(0, -0.5, 15), floor_mat)
	_box(f, Vector3(40.6, 1, 4), Vector3(0, -0.5, 33), floor_mat)
	_box(f, Vector3(8.3, 1, 14), Vector3(-16.15, -0.5, 24), floor_mat)
	_box(f, Vector3(8.3, 1, 14), Vector3(16.15, -0.5, 24), floor_mat)
	_box(f, Vector3(0.4, h, 22.4), Vector3(-20.2, h * 0.5, 24), wall_mat)
	_box(f, Vector3(0.4, h, 22.4), Vector3(20.2, h * 0.5, 24), wall_mat)
	_box(f, Vector3(40.8, h, 0.4), Vector3(0, h * 0.5, 35.2), wall_mat)
	if f != "tunnel":
		_box(f, Vector3(40.6, h - 3.75, 0.3), Vector3(0, 3.75 + (h - 3.75) * 0.5, 13), wall_mat)
	var steel := _mat(Color(0.2, 0.2, 0.23), 0.35, 0.7)
	var brass := _mat(Color(0.75, 0.58, 0.25), 0.3, 0.85)
	if bottom:
		# the floor of the atrium: green-lit tiles round the foot of the lift
		_box(f, Vector3(24, 1, 14), Vector3(0, -0.5, 24), Perf.surface("tiles", Color(0.3, 0.42, 0.38), 0.6))
		for r in [3.0, 5.0]:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = r
			tm.outer_radius = r + 0.12
			ring.mesh = tm
			ring.material_override = _glow(Color(0.3, 1.0, 0.55), 2.0)
			floors[f].add_child(ring)
			ring.global_position = ORIGIN[f] + SHAFT + Vector3(0, 0.03, 0)
	else:
		# glass railings round the hole, a gap on the north side for the bridge
		for seg in [[Vector2(-12, 17), Vector2(-1.3, 17)], [Vector2(1.3, 17), Vector2(12, 17)], [Vector2(-12, 31), Vector2(12, 31)],
				[Vector2(-12, 17), Vector2(-12, 31)], [Vector2(12, 17), Vector2(12, 31)]]:
			var a: Vector2 = seg[0]
			var b: Vector2 = seg[1]
			var c := (a + b) * 0.5
			var horizontal := absf(b.x - a.x) > absf(b.y - a.y)
			var len := (b - a).length()
			_box(f, Vector3(len, 1.1, 0.08) if horizontal else Vector3(0.08, 1.1, len), Vector3(c.x, 0.55, c.y), _glass())
			_box(f, Vector3(len + 0.1, 0.08, 0.14) if horizontal else Vector3(0.14, 0.08, len + 0.1), Vector3(c.x, 1.12, c.y), brass, false)
		# the bridge out to the lift, with its own railings and a stop at the end
		_box(f, Vector3(2.6, 0.3, 5.3), Vector3(0, -0.15, 19.65), steel)
		for x in [-1.3, 1.3]:
			_box(f, Vector3(0.08, 1.1, 5.3), Vector3(x, 0.55, 19.65), _glass())
			_box(f, Vector3(0.14, 0.08, 5.4), Vector3(x, 1.12, 19.65), brass, false)
		_box(f, Vector3(2.6, 1.4, 0.12), Vector3(0, 0.7, 22.35), _glass())
	# lights and glowing trim round the balcony
	floor_lights[f].append(_light(f, Vector3(-16, 5.0, 24), light_col, 1.6, 9.5))
	floor_lights[f].append(_light(f, Vector3(16, 5.0, 24), light_col, 1.6, 9.5))
	floor_lights[f].append(_light(f, Vector3(0, 4.5, 33), light_col, 1.4, 9.0))
	for x in [-20.0, 20.0]:
		_box(f, Vector3(0.06, 0.12, 22.0), Vector3(x * 0.99, 3.9, 24), _glow(light_col, 2.2), false)
	_box(f, Vector3(40.0, 0.12, 0.06), Vector3(0, 3.9, 35.0), _glow(light_col, 2.2), false)
	if f != "tunnel":
		_dress_atrium(f, h, light_col, bottom)


## Makes the atrium feel like a grand old bank: stone columns at the corners of the hole,
## planters, benches and paintings along the balconies, wall lamps and tall banners.
func _dress_atrium(f: String, h: float, light_col: Color, bottom: bool) -> void:
	var marble := Perf.surface("concrete", Color(0.86, 0.84, 0.8), 0.6)
	var brass := _mat(Color(0.75, 0.58, 0.25), 0.3, 0.85)
	for cx in [-12.4, 12.4]:
		for cz in [16.6, 31.4]:
			_cyl(f, 0.4, 0.44, h, Vector3(cx, h * 0.5, cz), marble, 16)
			# fluting: shallow ribs up the shaft
			for k in 12:
				var a := TAU * k / 12.0
				_cyl(f, 0.045, 0.045, h - 1.3, Vector3(cx + cos(a) * 0.42, h * 0.5 + 0.05, cz + sin(a) * 0.42), marble, 5, false)
			# a stepped base and capital with brass bands
			_box(f, Vector3(1.2, 0.25, 1.2), Vector3(cx, 0.12, cz), marble, false)
			_cyl(f, 0.55, 0.58, 0.3, Vector3(cx, 0.4, cz), marble, 16, false)
			_cyl(f, 0.47, 0.47, 0.08, Vector3(cx, 0.6, cz), brass, 16, false)
			_cyl(f, 0.47, 0.47, 0.08, Vector3(cx, h - 0.75, cz), brass, 16, false)
			_cyl(f, 0.6, 0.44, 0.4, Vector3(cx, h - 0.5, cz), marble, 16, false)
			_box(f, Vector3(1.2, 0.3, 1.2), Vector3(cx, h - 0.15, cz), marble, false)
	# planters with real plants against the back wall and the side walls
	var planter := _mat(Color(0.3, 0.24, 0.2), 0.7)
	for x in [-17.5, -7.0, 7.0, 17.5]:
		_box(f, Vector3(1.6, 0.6, 0.9), Vector3(x, 0.3, 34.3), planter)
		_prop(f, "office/pottedPlant.glb", Vector3(x - 0.35, 0.55, 34.3), randf() * TAU, 2.2)
		_prop(f, "office/plantSmall1.glb", Vector3(x + 0.45, 0.55, 34.3), randf() * TAU, 2.6)
	# benches facing the hole and paintings above them on the side walls
	for side in [-1.0, 1.0]:
		for z in [20.5, 27.5]:
			_prop(f, "furniture/couch.gltf", Vector3(side * 18.9, 0, z), -side * PI / 2, 0.62, true)
			_prop(f, "furniture/pictureframe_large_A.gltf", Vector3(side * 19.95, 1.5, z), -side * PI / 2, 0.9)
		_prop(f, "furniture/lamp_standing.gltf", Vector3(side * 19.3, 0, 24.0), 0.0, 0.8)
		_prop(f, "office/pottedPlant.glb", Vector3(side * 19.0, 0, 17.6), 0.0, 2.4)
		_prop(f, "office/pottedPlant.glb", Vector3(side * 19.0, 0, 30.6), 0.0, 2.4)
	# wall lamps up the tall atrium walls
	var lamp := _glow(Color(1.0, 0.85, 0.6), 2.4)
	for z in [19.0, 24.0, 29.0]:
		for side in [-1.0, 1.0]:
			_box(f, Vector3(0.12, 0.5, 0.3), Vector3(side * 19.95, 5.2, z), brass, false)
			_box(f, Vector3(0.16, 0.34, 0.22), Vector3(side * 19.85, 5.5, z), lamp, false)
	# tall banners on the back wall in the floor's colour, with a gold stripe
	var cloth := Plush.fabric(light_col.darkened(0.45))
	for x in [-10.0, 10.0]:
		_box(f, Vector3(2.2, h - 4.6, 0.06), Vector3(x, 4.3 + (h - 4.6) * 0.5, 34.95), cloth, false)
		_box(f, Vector3(2.2, 0.18, 0.08), Vector3(x, 4.6, 34.93), brass, false)
		_box(f, Vector3(2.4, 0.12, 0.12), Vector3(x, h - 0.25, 34.93), brass, false)
		_box(f, Vector3(0.9, 0.9, 0.08), Vector3(x, 4.3 + (h - 4.6) * 0.6, 34.92), _glow(light_col, 1.3), false)
	if bottom:
		# planted beds round the foot of the lift, like a winter garden
		for cx in [-8.5, 8.5]:
			for cz in [19.5, 28.5]:
				_box(f, Vector3(3.6, 0.5, 2.4), Vector3(cx, 0.25, cz), marble)
				_box(f, Vector3(3.3, 0.05, 2.1), Vector3(cx, 0.52, cz), Perf.surface("grass", Color(0.35, 0.5, 0.28)), false)
				_prop(f, "nature/Bush_Common_Flowers.gltf", Vector3(cx - 0.8, 0.5, cz), randf() * TAU, 0.35)
				_prop(f, "office/pottedPlant.glb", Vector3(cx + 0.9, 0.5, cz), randf() * TAU, 2.0)


func teams_on(f: String) -> bool:
	for t in teams:
		if t["floor"] == f:
			return true
	return false


## The glass lift shaft right down the middle of the atrium, and the lift car itself.
func _build_shaft() -> void:
	var f := "tunnel"
	var top := LEVEL_H - 0.5
	var bot: float = ORIGIN["lab"].y
	var hgt: float = top - bot
	var mid: float = (top + bot) * 0.5
	_cyl(f, 1.75, 1.75, hgt, Vector3(SHAFT.x, mid, SHAFT.z), _glass(), 24, false)
	var steel := _mat(Color(0.22, 0.22, 0.26), 0.3, 0.8)
	for c in [Vector2(-1.75, -1.75), Vector2(1.75, -1.75), Vector2(-1.75, 1.75), Vector2(1.75, 1.75)]:
		_box(f, Vector3(0.18, hgt, 0.18), Vector3(SHAFT.x + c.x, mid, SHAFT.z + c.y), steel, false)
	for c in [Vector2(-1.75, 1.75), Vector2(1.75, 1.75)]:
		_box(f, Vector3(0.06, hgt, 0.06), Vector3(SHAFT.x + c.x, mid, SHAFT.z + c.y - 0.12), _glow(Color(0.3, 1.0, 0.55), 1.8), false)
	# long Tonkinese banners hanging down the atrium walls, green with a gold hourglass
	var cloth := Plush.fabric(Color(0.16, 0.42, 0.28))
	var gold := _mat(Color(0.85, 0.65, 0.25), 0.3, 0.85)
	for x in [-19.75, 19.75]:
		for z in [19.5, 28.5]:
			_box(f, Vector3(0.06, 26.0, 2.4), Vector3(x, top - 13.5, z), cloth, false)
			for y in [top - 4.0, top - 14.0, top - 24.0]:
				_box(f, Vector3(0.08, 1.4, 0.8), Vector3(x * 0.995, y, z), gold, false)
	# a giant hourglass hanging over the atrium: the bank's emblem
	main._hourglass(ORIGIN[f] + Vector3(-7, 2.5, 24), 2.2)
	main._hourglass(ORIGIN[f] + Vector3(7, 2.5, 24), 2.2)
	# the car: a glass drum with a brass rim and its own lamp
	car = Node3D.new()
	car.name = "LiftCar"
	car.set_meta("keep", true)
	floors[f].add_child(car)
	car.global_position = ORIGIN["admin"] + SHAFT + Vector3(0, 0.05, 0)  # parked one floor down, so a call is quick
	var add := func(mesh: Mesh, mat: Material, y: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position.y = y
		car.add_child(mi)
	var floor_disc := CylinderMesh.new()
	floor_disc.top_radius = 1.55
	floor_disc.bottom_radius = 1.55
	floor_disc.height = 0.16
	floor_disc.radial_segments = 20
	add.call(floor_disc, _mat(Color(0.75, 0.58, 0.25), 0.3, 0.85), 0.0)
	var wall := CylinderMesh.new()
	wall.top_radius = 1.5
	wall.bottom_radius = 1.5
	wall.height = 2.4
	wall.radial_segments = 20
	wall.cap_top = false
	wall.cap_bottom = false
	add.call(wall, _glass(), 1.28)
	var rim := CylinderMesh.new()
	rim.top_radius = 1.6
	rim.bottom_radius = 1.6
	rim.height = 0.18
	rim.radial_segments = 20
	add.call(rim, _mat(Color(0.75, 0.58, 0.25), 0.3, 0.85), 2.55)
	var lamp := CylinderMesh.new()
	lamp.top_radius = 0.5
	lamp.bottom_radius = 0.5
	lamp.height = 0.06
	add.call(lamp, _glow(Color(1.0, 0.85, 0.55), 3.0), 2.48)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 1.4
	l.omni_range = 5.0
	l.position.y = 2.2
	car.add_child(l)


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

## A city facade: concrete grain under the lit-window texture.
func _facade(m: StandardMaterial3D) -> void:
	var folder := "512" if main.lite else "1k"
	m.albedo_color = Color(0.42, 0.38, 0.5)
	m.albedo_texture = load("res://assets/mat/%s/concrete_a.jpg" % folder)
	m.roughness = 0.75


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
				_facade(m)
				tower_mats[uv] = m
			var gap: bool = side == 1 and z > -61.0 and z - depth < -44.0  # leave the alley open
			if not gap:
				_box(f, Vector3(10, h, depth), Vector3(side * 13.0, h / 2.0, z - depth / 2.0), m)
			z -= depth + 0.4
	# the alley on the right, and the boarded-up tunnel at its end
	var alley := Perf.surface("bricks", Color(0.36, 0.3, 0.34), 0.85)
	_box(f, Vector3(16, 6, 1), Vector3(16, 3, -45), alley)
	_box(f, Vector3(16, 6, 1), Vector3(16, 3, -60), alley)
	_box(f, Vector3(1, 6, 16), Vector3(24, 3, -52.5), alley)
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
			[Vector3(0, 2, 30), Vector3(16, 4, 0.5)], [Vector3(17, 2, -77), Vector3(18, 4, 0.5)], [Vector3(-17, 2, -77), Vector3(18, 4, 0.5)],
			[Vector3(26, 2, -102), Vector3(0.5, 4, 50)], [Vector3(-26, 2, -102), Vector3(0.5, 4, 50)], [Vector3(0, 2, -126), Vector3(52, 4, 0.5)]]:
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
	var lamps: Array[Transform3D] = []
	for z in [22.0, 6.0, -10.0, -26.0, -42.0, -64.0]:
		for side in [-1, 1]:
			var p := Vector3(side * 6.5, 0, z + (4.0 if side == 1 else 0.0))
			lamps.append(_turned(p, side * PI / 2.0))
			# phones: every other lamp casts light (zig-zag), a little brighter and wider
			lamp_i += 1
			if not main.lite:
				_light(f, p + Vector3(-side * 0.3, 4.9, 0), Color(1.0, 0.66, 0.38), 2.4, 11.0)
			elif (lamp_i + (lamp_i - 1) / 2) % 2 == 0:
				_light(f, p + Vector3(-side * 0.3, 4.9, 0), Color(1.0, 0.66, 0.38), 2.9, 14.0)
	Perf.plant(floors[f], Street.mesh("lamp"), lamps, Street.material(), ORIGIN[f])
	_shopfronts(f)
	# Minnashore's rich, shady side: a casino and a jeweller's
	var trees := ["nature/CommonTree_1.gltf", "nature/CommonTree_2.gltf", "nature/CommonTree_3.gltf"]
	var ti := 0
	for z in [14.0, -2.0, -18.0, -34.0, -54.0]:
		for side in [-1, 1]:
			var tp := Vector3(side * 6.95, 0, z + (2.0 if side == 1 else -2.0))
			_box(f, Vector3(1.3, 0.3, 1.3), tp + Vector3(0, 0.15, 0), _mat(Color(0.32, 0.3, 0.34), 0.9), false)
			_prop(f, trees[ti % 3], tp + Vector3(0, 0.3, 0), randf() * TAU, 0.42)
			_prop(f, "nature/Bush_Common_Flowers.gltf", tp + Vector3(0, 0, 3.2), randf() * TAU, 0.5)
			ti += 1
	_sign(f, "CASINO", Vector3(-7.9, 6, -14), PI / 2, Color(2.8, 0.7, 1.6), 140)
	_light(f, Vector3(-6, 5, -14), Color(1.0, 0.35, 0.65), 2.0, 10.0)
	_sign(f, "OPAL JEWELLERS", Vector3(7.9, 4.5, 0), -PI / 2, Color(0.5, 2.2, 2.6), 80)
	_light(f, Vector3(6, 4, 0), Color(0.3, 0.95, 1.0), 1.5, 8.0)
	# parked cars
	for c in [[Vector3(-5, 0, 10), Color(0.30, 0.045, 0.055), 0.0], [Vector3(5, 0, -18), Color(0.06, 0.095, 0.21), PI], [Vector3(-5, 0, -36), Color(0.075, 0.078, 0.085), 0.02]]:
		_solid(f, Vector3(1.8, 1.4, 4.3), c[0] + Vector3(0, 0.7, 0), c[2])
		var art := Street.stand(floors[f], "saloon", c[1])
		art.global_position = ORIGIN[f] + c[0]
		art.rotation.y = c[2]


## Something to bump into that isn't drawn.
func _solid(f: String, size: Vector3, local: Vector3, yaw := 0.0) -> void:
	var sb := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	sb.add_child(c)
	floors[f].add_child(sb)
	sb.global_position = ORIGIN[f] + local
	sb.rotation.y = yaw


func _turned(at: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), at)


## The ground floor of the street, chosen door by door: w a lit shop window, s a shop shut for the night, t a townhouse.
const FRONTS_LEFT := "twstwwtstwstwtwstw"  # from the bottom of the street up
const FRONTS_RIGHT := "stwtwwstwsts"  # as far as the alley
const FRONTS_PAST := "wts"  # beyond it
const FRONT_W := 5.95

func _shopfronts(f: String) -> void:
	var rows := {"w": [], "s": [], "t": []}
	for i in FRONTS_LEFT.length():
		rows[FRONTS_LEFT[i]].append(_turned(Vector3(-7.99, 0, 26.5 - i * FRONT_W), -PI / 2.0))
	for i in FRONTS_RIGHT.length():
		rows[FRONTS_RIGHT[i]].append(_turned(Vector3(7.99, 0, 24.6 - i * FRONT_W), PI / 2.0))
	for i in FRONTS_PAST.length():
		rows[FRONTS_PAST[i]].append(_turned(Vector3(7.99, 0, -63.6 - i * FRONT_W), PI / 2.0))
	# round the square
	for i in 7:
		rows["twstwtw"[i]].append(_turned(Vector3(-27.99, 0, -83.2 - i * FRONT_W), -PI / 2.0))
		rows["wtswtst"[i]].append(_turned(Vector3(27.99, 0, -83.2 - i * FRONT_W), PI / 2.0))
	for k in rows:
		var xfs: Array[Transform3D] = []
		xfs.assign(rows[k])
		Perf.plant(floors[f], Street.mesh({"w": "shop_window", "s": "shop_shut", "t": "townhouse"}[k]), xfs, Street.material(), ORIGIN[f])
	# lamplight from the shop windows lies on the pavement in front of them
	var pools: Array[Transform3D] = []
	for xf: Transform3D in rows["w"]:
		pools.append(Transform3D(xf.basis, xf.origin + Vector3(0, 0.03, 0) + xf.basis * Vector3(-0.6, 0, -1.5)))
	var quad := PlaneMesh.new()
	quad.size = Vector2(5.0, 3.4)
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(1.0, 0.66, 0.34) * 0.42, Color.BLACK])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	var pool := StandardMaterial3D.new()
	pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool.albedo_texture = soft
	Perf.plant(floors[f], quad, pools, pool, ORIGIN[f])


## Minnashore's big square at the top of the street, where the
## chapter ends.
func _build_square() -> void:
	var f := "city"
	# the square: paving, a fountain with the hourglass statue, lamps, shops all round
	_box(f, Vector3(56, 1, 46), Vector3(0, -0.5, -103), Perf.surface("tiles", Color(0.42, 0.38, 0.36), 0.85))
	_box(f, Vector3(12, 0.03, 4), Vector3(0, 0.015, -77), Perf.surface("asphalt", Color(0.2, 0.2, 0.24), 0.75), false)
	var stone := Perf.surface("rock", Color(0.6, 0.58, 0.55), 0.9)
	_cyl(f, 4.2, 4.4, 0.8, Vector3(0, 0.4, -96), stone, 20)
	var water := _glow(Color(0.25, 0.6, 0.9), 0.9)
	_cyl(f, 3.8, 3.8, 0.05, Vector3(0, 0.82, -96), water, 20, false)
	_cyl(f, 0.6, 0.8, 2.0, Vector3(0, 1.0, -96), stone, 10)
	main._hourglass(Vector3(0, 2.0, -96), 2.6)
	_light(f, Vector3(0, 4.0, -96), Color(0.3, 0.95, 0.6), 1.6, 12.0)
	var shop_cols := [Color(0.2, 0.17, 0.28), Color(0.25, 0.18, 0.2), Color(0.17, 0.2, 0.26)]
	var win: StandardMaterial3D = _mat(Color(0.15, 0.13, 0.22)).duplicate()
	win.emission_enabled = true
	win.emission = Color.BLACK
	win.emission_texture = main._window_texture()
	win.uv1_scale = Vector3(2, 2, 1)
	_facade(win)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for side in [-1.0, 1.0]:
		var z := -80.0
		while z > -122.0:
			var depth := rng.randf_range(8.0, 12.0)
			var h := rng.randf_range(12.0, 24.0)
			_box(f, Vector3(10, h, depth), Vector3(side * 33.0, h / 2.0, z - depth / 2.0), win)
			z -= depth + 0.5
	# the Tonkinese trading house on the north side, with its hourglass sign
	_box(f, Vector3(30, 18, 10), Vector3(0, 9, -132), _mat(shop_cols[0], 0.8))
	_box(f, Vector3(8, 4, 0.3), Vector3(0, 2.0, -126.9), _mat(Color(0.06, 0.05, 0.07)), false)
	_sign(f, "TONKINESE TRADING HOUSE", Vector3(0, 7.5, -126.8), 0.0, Color(0.4, 2.0, 0.9), 110)
	_box(f, Vector3(14, 0.2, 0.2), Vector3(0, 6.2, -126.8), _glow(Color(0.3, 1.0, 0.55), 3.0), false)
	for x in [-20.0, 20.0]:
		_box(f, Vector3(12, 14, 10), Vector3(x, 7, -130), _mat(shop_cols[1 if x < 0 else 2], 0.8))
	_sign(f, "CAFÉ", Vector3(-27.72, 3.56, -86), PI / 2, Color(2.4, 1.4, 0.5), 80)
	_sign(f, "PAWN", Vector3(27.72, 3.56, -110), -PI / 2, Color(0.5, 1.6, 2.6), 80)
	# lamps and benches
	for p in [Vector3(-14, 0, -84), Vector3(14, 0, -84), Vector3(-14, 0, -112), Vector3(14, 0, -112)]:
		var post := Street.stand(floors[f], "lamp")
		post.global_position = ORIGIN[f] + p
		post.rotation.y = signf(p.x) * PI / 2.0
		_light(f, p + Vector3(0, 4.8, 0), Color(1.0, 0.66, 0.38), 2.4, 14.0)
	var wood := Perf.surface("planks", Color(0.45, 0.32, 0.22), 0.8)
	for p in [Vector3(-8, 0, -88), Vector3(8, 0, -88), Vector3(-8, 0, -106), Vector3(8, 0, -106)]:
		_box(f, Vector3(2.4, 0.5, 0.7), p + Vector3(0, 0.25, 0), wood)
	var trees := ["nature/CommonTree_1.gltf", "nature/CommonTree_2.gltf", "nature/CommonTree_3.gltf"]
	for i in 6:
		var p := Vector3(-22.0 + (i % 3) * 22.0, 0, -82.0 - (i / 3) * 34.0)
		_box(f, Vector3(1.4, 0.3, 1.4), p + Vector3(0, 0.15, 0), _mat(Color(0.32, 0.3, 0.34), 0.9), false)
		_prop(f, trees[i % 3], p + Vector3(0, 0.3, 0), rng.randf() * TAU, 0.45)
	# barricades and a market stall or two for cover in the big fight
	for p in [Vector3(-18, 0, -96), Vector3(18, 0, -100), Vector3(-6, 0, -116), Vector3(9, 0, -82)]:
		_box(f, Vector3(3.0, 1.0, 0.5), p + Vector3(0, 0.5, 0), _mat(Color(0.75, 0.25, 0.2), 0.7))
		_box(f, Vector3(3.0, 0.2, 0.52), p + Vector3(0, 0.75, 0), _mat(Color(0.95, 0.92, 0.85), 0.7), false)
	for p in [Vector3(-21, 0, -108), Vector3(21, 0, -90)]:
		_box(f, Vector3(3.2, 0.9, 1.6), p + Vector3(0, 0.45, 0), wood)
		var roof := _box(f, Vector3(3.8, 0.12, 2.4), p + Vector3(0, 2.4, 0), Plush.fabric(Color(0.3, 0.55, 0.45)), false)
		roof.rotation.x = 0.2
	stairs[f] = Vector3(0, 0, -118)
	# two Tonkinese vans, parked out of sight up the side streets until they're called in
	for side in [-1.0, 1.0]:
		var v := Node3D.new()
		v.set_meta("keep", true)
		floors[f].add_child(v)
		Street.stand(v, "van").rotation.y = side * PI / 2.0  # nose first
		v.global_position = Vector3(side * 48.0, 0, -112)
		v.set_meta("to", Vector3(side * 20.0, 0, -114))
		v.visible = false
		vans.append(v)


# ---------- the tunnel and the lift hall ----------

func _build_tunnel() -> void:
	var f := "tunnel"
	var rock := Perf.surface("rock", Color(0.36, 0.31, 0.27), 1.0)
	var conc := Perf.surface("concrete", Color(0.48, 0.48, 0.5), 0.85)
	_box(f, Vector3(14.4, 1, 47.4), Vector3(0, -0.5, -10.5), Perf.surface("concrete", Color(0.26, 0.24, 0.22), 1.0))
	# the old tunnel (south end), a wide chamber, then the new tunnel to the hall
	_wall(f, Vector2(-2.5, -34), Vector2(2.5, -34), rock, 3.4)
	_wall(f, Vector2(-2.5, -34), Vector2(-2.5, -26), rock, 3.4)
	_wall(f, Vector2(2.5, -34), Vector2(2.5, -26), rock, 3.4)
	_box(f, Vector3(5.4, 0.4, 8.4), Vector3(0, 3.6, -30), rock)
	_wall(f, Vector2(-7, -26), Vector2(-2.5, -26), rock, 4.5)
	_wall(f, Vector2(2.5, -26), Vector2(7, -26), rock, 4.5)
	_wall(f, Vector2(-7, -6), Vector2(-2.5, -6), rock, 4.5)
	_wall(f, Vector2(2.5, -6), Vector2(7, -6), rock, 4.5)
	_wall(f, Vector2(-7, -26), Vector2(-7, -6), rock, 4.5)
	_wall(f, Vector2(7, -26), Vector2(7, -6), rock, 4.5)
	_box(f, Vector3(14.4, 0.4, 20.4), Vector3(0, 4.7, -16), rock)
	_wall(f, Vector2(-2.5, -6), Vector2(-2.5, 13), conc, 3.4)
	_wall(f, Vector2(2.5, -6), Vector2(2.5, 13), conc, 3.4)
	_box(f, Vector3(5.4, 0.4, 19.4), Vector3(0, 3.6, 3.5), conc)
	# old rails all the way along
	for x in [-0.6, 0.6]:
		_box(f, Vector3(0.08, 0.08, 46), Vector3(x, 0.04, -11), _mat(Color(0.35, 0.3, 0.28), 0.4, 0.8), false)
	for z in [-31.0, -4.0, 2.0, 8.0]:
		floor_lights[f].append(_light(f, Vector3(0, 3.0, z), Color(1.0, 0.75, 0.45), 1.2, 7.0))
		_box(f, Vector3(0.3, 0.15, 0.3), Vector3(0, 3.35, z), _glow(Color(1.0, 0.75, 0.45), 3.0), false)
	for p in [Vector3(-4, 4.2, -22), Vector3(4, 4.2, -22), Vector3(-4, 4.2, -11), Vector3(4, 4.2, -11)]:
		floor_lights[f].append(_light(f, p, Color(1.0, 0.72, 0.42), 2.2, 11.0))
		_box(f, Vector3(0.3, 0.15, 0.3), p + Vector3(0, 0.3, 0), _glow(Color(1.0, 0.75, 0.45), 3.0), false)
	_prop(f, "dungeon/torch_mounted.gltf", Vector3(-6.85, 1.8, -18), PI / 2, 0.6)
	_prop(f, "dungeon/torch_mounted.gltf", Vector3(6.85, 1.8, -20), -PI / 2, 0.6)
	_prop(f, "dungeon/torch_mounted.gltf", Vector3(-2.35, 1.6, -30), PI / 2, 0.6)
	# cover in the chamber: crates, barrels, an old mine cart on the rails
	_prop(f, "dungeon/crates_stacked.gltf", Vector3(-4.6, 0, -21.5), 0.3, 0.6, true)
	_prop(f, "dungeon/crates_stacked.gltf", Vector3(4.4, 0, -15.0), -0.2, 0.6, true)
	_prop(f, "dungeon/barrel_large.gltf", Vector3(-5.6, 0, -11.5), 0.0, 0.45, true)
	_prop(f, "dungeon/barrel_small_stack.gltf", Vector3(5.6, 0, -23.5), -PI / 2, 0.5, true)
	_prop(f, "dungeon/keg.gltf", Vector3(-2.8, 0, -14.0), -0.4, 0.45, true)
	_prop(f, "dungeon/shelves.gltf", Vector3(-6.6, 0, -16.5), PI / 2, 0.8, true)
	_prop(f, "dungeon/box_large.gltf", Vector3(2.8, 0, -9.0), 0.2, 0.6, true)
	var cart := Perf.surface("planks", Color(0.4, 0.3, 0.2), 0.8)
	_box(f, Vector3(1.5, 1.0, 2.2), Vector3(0, 0.75, -19.5), cart)
	_box(f, Vector3(1.6, 0.15, 2.3), Vector3(0, 1.3, -19.5), _mat(Color(0.3, 0.3, 0.32), 0.4, 0.7), false)
	# the way back out to the street, for the end
	_spot("street", f, Vector3(0, 0, -32.0), "STREET", "Hold to climb back out to the street", "", 1.0,
		func(): return tunnel_wave >= 3, func(): _start_square(), Color(0.4, 1.0, 0.6))
	# the lift hall: the top of the atrium. A wall with the tunnel's doorway in it, a roof over it
	_box(f, Vector3(17.6, LEVEL_H - 0.5, 0.3), Vector3(-11.25, (LEVEL_H - 0.5) * 0.5, 13), conc)
	_box(f, Vector3(17.6, LEVEL_H - 0.5, 0.3), Vector3(11.25, (LEVEL_H - 0.5) * 0.5, 13), conc)
	_box(f, Vector3(5.0, LEVEL_H - 3.9, 0.3), Vector3(0, 3.4 + (LEVEL_H - 3.9) * 0.5, 13), conc)
	_atrium_ring(f, Perf.surface("concrete", Color(0.42, 0.42, 0.45), 0.85), conc, Color(0.85, 1.0, 0.92))
	_box(f, Vector3(40.8, 0.6, 22.4), Vector3(0, LEVEL_H - 0.2, 24), conc)
	_sign(f, "TONKINESE POWDER BANK", Vector3(0, 6.2, 34.9), PI, Color(0.4, 2.0, 0.9), 120)
	_box(f, Vector3(2.0, 2.6, 0.1), Vector3(17, 1.3, 34.9), _mat(Color(0.2, 0.32, 0.22)), false)
	_sign(f, "STAIRS", Vector3(17, 2.85, 34.85), PI, Color(0.4, 1.0, 0.6), 36)
	stairs[f] = ORIGIN[f] + Vector3(17, 0, 32.5)
	for p in [Vector3(-17, 0, 33), Vector3(-15.5, 0, 33.2), Vector3(16, 0, 15.5)]:
		_prop(f, "dungeon/crates_stacked.gltf", p, randf() * TAU, 0.55, true)
	_spot("call", f, SHAFT + Vector3(0, 0, -2.8), "LIFT", "Hold to call the glass lift", "", 1.0,
		func(): return stage == "tunnel", func(): _reach_elevator(), Color(1.0, 0.75, 0.3))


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



# ---------- level 3: training ----------

## Nobody goes in on the way down: you can watch the trainees drilling through the glass.
## On the way out, the commander stops the lab team's lift here.
func _build_training() -> void:
	var f := "training"
	var wm := _bank_shell(f, Color(0.45, 0.5, 0.58), Color(0.62, 0.48, 0.32), Color(1.0, 0.96, 0.88))
	# a running track round the hall, blue mats in the middle, the drill stage at the north end
	var track := _mat(Color(0.75, 0.35, 0.22), 0.9)
	_box(f, Vector3(36, 0.03, 1.4), Vector3(0, 0.015, -11.2), track, false)
	_box(f, Vector3(36, 0.03, 1.4), Vector3(0, 0.015, 10.2), track, false)
	_box(f, Vector3(1.4, 0.03, 21.4), Vector3(-18.2, 0.015, -0.5), track, false)
	_box(f, Vector3(1.4, 0.03, 21.4), Vector3(18.2, 0.015, -0.5), track, false)
	var mat_col := Plush.fabric(Color(0.25, 0.42, 0.72))
	for x in [-6.0, 0.0, 6.0]:
		for z in [-4.0, 1.0]:
			_box(f, Vector3(5.6, 0.12, 4.6), Vector3(x, 0.06, z), mat_col, false)
	_box(f, Vector3(8, 0.6, 3.2), Vector3(0, 0.3, -10.0), Perf.surface("planks", Color(0.5, 0.36, 0.24), 0.7))
	_sign(f, "TRAIN HARD · DELIVER ON TIME", Vector3(0, 2.6, -12.8), 0.0, Color(1.0, 0.85, 0.4), 60)
	# punching bags along the west wall, weights along the east
	var rope := _mat(Color(0.3, 0.25, 0.2))
	var bag := Plush.fabric(Color(0.6, 0.18, 0.15))
	for z in [-6.0, -2.0, 2.0, 6.0]:
		_cyl(f, 0.03, 0.03, 1.4, Vector3(-15.0, 2.95, z), rope, 6, false)
		_cyl(f, 0.38, 0.38, 1.3, Vector3(-15.0, 1.6, z), bag, 12)
	var iron := _mat(Color(0.2, 0.2, 0.22), 0.4, 0.7)
	for z in [-7.0, -3.0, 1.0, 5.0]:
		_box(f, Vector3(1.0, 0.8, 2.4), Vector3(15.5, 0.4, z), iron)
		var bar := _cyl(f, 0.04, 0.04, 2.2, Vector3(15.5, 1.0, z), iron, 6, false)
		bar.rotation.x = PI * 0.5
		for s in [-1.0, 1.0]:
			var plate := _cyl(f, 0.32, 0.32, 0.12, Vector3(15.5, 1.0, z + s * 1.0), iron, 12, false)
			plate.rotation.x = PI * 0.5
	# a climbing wall of coloured holds on the north wall, and hurdles on the track
	var holds := [_glow(Color(1.0, 0.4, 0.3), 0.8), _glow(Color(0.3, 0.8, 1.0), 0.8), _glow(Color(1.0, 0.9, 0.3), 0.8)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40:
		_box(f, Vector3(0.2, 0.15, 0.1), Vector3(rng.randf_range(-18, -8), rng.randf_range(0.4, 3.3), -12.8), holds[i % 3], false)
	for x in [-10.0, -4.0, 4.0, 10.0]:
		_box(f, Vector3(0.08, 0.6, 1.2), Vector3(x, 0.3, 10.2), _mat(Color(0.95, 0.95, 0.95), 0.6), false)
		_box(f, Vector3(0.12, 0.08, 1.3), Vector3(x, 0.62, 10.2), _mat(Color(0.9, 0.2, 0.15), 0.6), false)
	# the trainees: two rows doing star jumps for the drill sergeant, three running laps
	for z in [-5.0, -1.5]:
		for x in [-6.0, -3.0, 0.0, 3.0, 6.0]:
			_guard(f, Vector3(x, 0, z), 0, 0.0)
	_named(_guard(f, Vector3(0, 0.6, -10.0), 2, PI), "DRILL SERGEANT")
	var lap := [Vector2(-18.2, -11.2), Vector2(18.2, -11.2), Vector2(18.2, 10.2), Vector2(-18.2, 10.2)]
	for k in 3:
		var r: Array = []
		for j in 4:
			r.append(lap[(j + k) % 4])
		_guard(f, Vector3(r[0].x, 0, r[0].y), 0, 0.0, r)
	_camera(f, Vector3(19.5, 3.3, -12.4), deg_to_rad(135.0))


# ---------- fades ----------

func _fade(out: bool) -> void:
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # never leave the screen stuck black
	t.tween_property(fade, "color:a", 1.0 if out else 0.0, 0.45)
	await t.finished


# ---------- smoke test (SOFO_LEVEL=mission SOFO_CH1TEST=<folder>) ----------

func _t_use(id: String) -> void:
	for s in spots:
		if s["id"] == id:
			main.player.global_position = s["pos"] + Vector3(0.6, 0.1, 0.0)
			break
	await get_tree().create_timer(0.3).timeout
	main.hud.use_held = true
	var t := 0.0
	while t < 5.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var done := false
		for s in spots:
			if s["id"] == id and s["finished"]:
				done = true
		if done:
			break
	main.hud.use_held = false
	print("C1 used ", id, " after %.1fs prompt='%s'" % [t, prompt_text])


func _t_job(toy_id: String, id: String) -> void:
	var t = _toy(toy_id)
	var idx: int = main.toys.find(t)
	if idx >= 0:
		main.switch_to(idx)
	await _t_use(id)


func run_test(folder: String) -> void:
	var shot := func(name: String) -> void:
		main._save_shot("%s/%s.png" % [folder, name])
		print("C1 shot ", name, " floor=", cur_floor, " stage=", stage, " obj=", main.hud.objective)
	var wait := func(secs: float) -> void:
		await get_tree().create_timer(secs).timeout
	var view := func(name: String, from: Vector3, to: Vector3) -> void:
		var c := Camera3D.new()
		c.far = 300.0
		c.fov = 70.0
		add_child(c)
		c.look_at_from_position(from, to)
		c.make_current()
		await get_tree().create_timer(0.4).timeout
		main._save_shot("%s/%s.png" % [folder, name])
		main.camera_rig.cam.make_current()
		c.queue_free()
	var kill := func(f: String, all := true) -> void:
		for e in _floor_enemies(f):
			if all or not e.unaware:
				e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(3.0)
	shot.call("01_city")
	main.hud.squad_open = true
	main.hud.squad_t = 0.0
	await wait.call(0.3)
	shot.call("01b_squad")
	main.hud.squad_open = false
	print("C1 city guards=", _floor_enemies("city").size(), " toys=", main.toys.size())
	if not _floor_enemies("city").is_empty() or not _floor_enemies("tunnel").is_empty():
		print("FAIL there are soldiers in the city or the tunnel before the bank")
	main.player.global_position = Vector3(1, 0.1, -24)
	await wait.call(1.5)
	shot.call("02_street")
	main.player.global_position = Vector3(0, 0.1, -80)
	main.camera_rig.yaw = 0.0
	await wait.call(1.5)
	shot.call("03_square")
	await view.call("v0_casino", Vector3(-2.5, 2.2, -8), Vector3(-7.5, 0.9, -14))
	await view.call("v0_jeweller", Vector3(2.5, 2.0, -3), Vector3(7.9, 1.0, -4.6))
	await view.call("v0_cafe", Vector3(-19, 2.4, -81), Vector3(-26, 0.8, -87))
	await view.call("v0_fountain", Vector3(-12, 3.5, -84), Vector3(0, 0.5, -98))
	await view.call("v0_stall", Vector3(14, 2.4, -86), Vector3(22, 0.8, -91))
	await _t_use("boards")
	await wait.call(2.0)
	shot.call("04_tunnel")
	main.player.global_position = ORIGIN["tunnel"] + Vector3(0, 0.1, -20)
	await wait.call(1.0)
	shot.call("05_chamber")
	await view.call("v0_chamber", ORIGIN["tunnel"] + Vector3(-5.5, 3.2, -25), ORIGIN["tunnel"] + Vector3(1, 0.5, -6))
	main.player.global_position = ORIGIN["tunnel"] + Vector3(0, 0.1, 15.5)
	main.camera_rig.yaw = PI
	await wait.call(1.0)
	_reach_hall()
	shot.call("06_lift_hall")
	await _t_use("call")
	await wait.call(3.0)
	shot.call("07_lift_arrives")
	var ride_t := 0.0
	while stage != "infiltrate" or team_i != 0:
		await wait.call(0.25)
		ride_t += 0.25
		if is_equal_approx(ride_t, 4.0) or is_equal_approx(ride_t, 8.0):
			shot.call("07b_going_down_%d" % int(ride_t))
		if ride_t > 40.0:
			break
	print("C1 ride down took %.1fs warmed=%s" % [ride_t + 3.0, under_warmed])
	await wait.call(1.0)
	print("C1 stage=", stage, " team=", team_i, " floor=", cur_floor)
	main.camera_rig.yaw = PI
	main.player.global_position = ORIGIN["admin"] + Vector3(-6, 0.1, 15.5)
	await wait.call(1.5)
	shot.call("08_atrium_from_admin")
	main.player.global_position = ORIGIN["admin"] + Vector3(0, 0.1, 15.2)
	main.camera_rig.yaw = 0.0
	await wait.call(1.0)
	shot.call("09_admin")
	await view.call("v1_atrium_down", ORIGIN["tunnel"] + Vector3(-10, 4, 18), ORIGIN["lab"] + Vector3(0, 0, 26))
	await view.call("v2_atrium_up", ORIGIN["training"] + Vector3(-9, 1.6, 30), ORIGIN["tunnel"] + Vector3(4, 6, 18))
	await view.call("v3_admin_balcony", ORIGIN["admin"] + Vector3(14, 2.5, 33), ORIGIN["admin"] + Vector3(-4, -1, 14))
	await _t_job("rocket", "hack")
	await _t_job("hedwig", "scout")
	switch_team(1)
	await wait.call(1.0)
	shot.call("10_meeting")
	await _t_job("paddington", "bug")
	Engine.time_scale = 4.0
	await wait.call(36.0)
	Engine.time_scale = 1.0
	print("C1 codes=", jobs.get("codes", false))
	switch_team(2)
	await wait.call(1.0)
	print("C1 snowy disguised=", _toy("snowy").disguised)
	shot.call("11_lab")
	await _t_job("snowy", "vault")
	await wait.call(1.5)
	await _t_job("snowy", "sample")
	await _t_job("smanbow", "notes")
	switch_team(0)
	await _t_job("edith", "safe")
	await wait.call(3.0)
	print("C1 stage=", stage, " loud=", loud)
	shot.call("12_alarm")
	# ride each team up: admin, meeting, then the lab (stopped at training)
	for ti in [0, 1]:
		switch_team(ti)
		await wait.call(0.8)
		kill.call(teams[ti]["floor"])
		await wait.call(0.3)
		await _t_use("elev_" + teams[ti]["floor"])
		if ti == 0:
			await wait.call(3.0)
			await view.call("13_riding", ORIGIN["meeting"] + Vector3(-11, 2.5, 30), car.global_position + Vector3(0, 1, 0))
		var tt := 0.0
		while riding and tt < 20.0:
			await wait.call(0.5)
			tt += 0.5
		print("C1 rode ", ti, " floors=", teams.map(func(t): return t["floor"]))
	switch_team(2)
	await wait.call(0.8)
	kill.call("lab")
	await _t_use("elev_lab")
	var tt2 := 0.0
	while riding and tt2 < 20.0:
		await wait.call(0.5)
		tt2 += 0.5
	await wait.call(4.0)
	print("C1 training stop floor=", cur_floor, " fighters=", _fighters("training"), " brawl=", brawl)
	shot.call("14_training_brawl")
	await _t_job("rudolph", "power")
	print("C1 power locked ok=", not jobs.get("power", false))
	for k in 3:
		kill.call("training")
		await wait.call(0.6)
	await _t_job("rudolph", "power")
	await _t_use("elev_training")
	var tt3 := 0.0
	while stage == "escape" and tt3 < 20.0:
		await wait.call(0.5)
		tt3 += 0.5
	await wait.call(2.0)
	print("C1 hold stage=", stage, " toys=", main.toys.size(), " enemies=", _floor_enemies("tunnel").size())
	shot.call("15_hold")
	await view.call("v4_hold", ORIGIN["tunnel"] + Vector3(-15, 5, 32), ORIGIN["tunnel"] + Vector3(8, 0, 18))
	for k in 4:
		kill.call("tunnel")
		await wait.call(1.0)
	print("C1 tunnel_wave=", tunnel_wave)
	await _t_use("street")
	await wait.call(4.0)
	print("C1 square stage=", stage, " enemies=", _floor_enemies("city").size())
	shot.call("16_square")
	await wait.call(6.0)
	shot.call("17_square_fight")
	for k in 4:
		kill.call("city")
		await wait.call(2.5)
	await wait.call(1.0)
	shot.call("18_complete")
	print("C1 done stage=", stage, " unlocked=", FX.unlocked("chapter1"), " kills=", main.kills)
	get_tree().quit()


func _exit_tree() -> void:
	Perf.pbr = false  # the next level picks its own surfaces
	Perf.dry = false
