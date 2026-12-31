extends "res://scripts/chapter_base.gd"
## Chapter 7: Into Orlov Forest (design/chapter7-plan.md). Gabriel and Hannah's own mission
## (design/campaign-brief.md, "Chapter 7 in full"): SOFOSTAP goes looking for a Tonkinese
## artifact in Orlov Forest, which is always dark under its leaves and darker still at night.
##   1 SETTING OFF   from Galbraith's Plot; Fizz (a frog dressed as a Christmas tree) joins;
##                   two spots searched on the way; the shack at dusk
##   2 THE SHACK     Dragon, Ellen, Little Bright and William stand guard
##   3 FIRST ATTACK  shadow-birds snuff the lamps, ghosts and Beasts come out of the dark; the
##                   lights go out, Ellen and Little Bright are knocked out, Dragon is carried off
##   4 THE CASTLE    SNEAK (Fizz, Smanbow) through the root hollow to the gate winch, then GATE
##                   (William, Rudolph, Snorlax) storms the yard; Grizzlemaw in the hall (castle7)
##   5 NIGHT WATCH   three shifts of calm, creepy rounds; Smanbow notices Fizz's ornaments
##   6 2–4AM         Fizz's ornaments go black: six waves at the shack, Beasts with Wilden
##                   soldiers; windows, torches, sleepers; Grizzlemaw again
##   7 ESCAPE        Smanbow's portals; Sheepy bleats the enemies away, past the Wilden post
##                   (the artifact clue), then jetpacks into the portal: THUMP
## Light is the mechanic: ghosts are only solid in light (night7.lit_at, hit_passes).
## Checkpoint lanterns: souls6 (Gabriel kept only those). Nothing can fail for good.

const Land := preload("res://scripts/land7.gd")
const NightScript := preload("res://scripts/night7.gd")
const FoesScript := preload("res://scripts/foes7.gd")
const CastleScript := preload("res://scripts/castle7.gd")
const SoulsScript := preload("res://scripts/souls6.gd")
const Scans := preload("res://scripts/scans.gd")

const F := "orlov"
const ORIGIN := {"orlov": Vector3.ZERO}
const FLOOR_NAMES := {"orlov": "ORLOV FOREST"}
const BENCH := Vector3(0, -40, 400)  # toys not in this beat wait here, hidden
const WILDEN := Color(0.42, 0.62, 0.3)
const ALL := ["sheepy", "smanbow", "fizz", "ellen", "william", "dragon", "littlebright", "rudolph", "snorlax",
	"pretzy", "melon", "boubou", "vanilia", "flopsy", "doudou", "bruno", "timmy"]
const LANTERN_NAMES := {"plot": "Galbraith's Plot", "hearth": "the shack's hearth", "glade": "the moonlit glade", "hollow": "the root hollow"}
const SHIFTS := [
	{"name": "10PM–12", "toys": ["sheepy", "pretzy", "melon", "boubou"], "hour": 22},
	{"name": "12–2AM", "toys": ["melon", "vanilia", "flopsy", "doudou"], "hour": 0},
	{"name": "2–4AM", "toys": ["bruno", "fizz", "timmy", "rudolph", "william", "snorlax"], "hour": 2},
]
## The 2am waves: [side, beasts, ghosts, birds, wilden, raid window or -1, flock]
const WAVES := [
	["east", 2, 2, 0, 0, -1, false],
	["west", 2, 3, 0, 0, 0, false],
	["north", 2, 1, 2, 3, -1, true],
	["east", 2, 2, 0, 4, 1, false],
	["west", 1, 2, 4, 3, -1, true],
	["north", 1, 2, 0, 3, 2, false],
]
const SIDES := {"east": Vector3(24, 0, 31), "west": Vector3(-24, 0, 29), "north": Vector3(2, 0, 6)}

var land  # land7.gd
var night  # night7.gd
var foes  # foes7.gd
var bloom  # castle7.gd (souls6 asks bloom.wake_here())
var storm  # night7.gd too (souls6's thorn walls light fires through storm.fire)
var souls  # souls6.gd
var beat := 0
var beat_t := 0.0
var t0 := 0.0
var times := {}
var searched := 0
var wave := 0
var wave_foes: Array = []
var wave_age := 0.0
var wave_lull := 0.0
var flock_t := 0.0
var shift := -1
var checks := 0
var looked := {}
var sleepers: Array = []  # {node, home, name}
var lost_sleepers := 0
var orn_force := -1.0  # >= 0: Fizz's ornaments are held at this darkness (scripted)
var orn_dark := 0.0
var orn_mat: StandardMaterial3D
var cine_skip := false
var cine_cam: Camera3D
var gate_open := false
var yard_foes: Array = []
var yard_done := false
var hall_block: StaticBody3D
var run_i := 0
var post_seen := false
var portals: Array = []
var fight_test := false
var scare_t := 0.0


func _init() -> void:
	origin = ORIGIN
	floor_names = FLOOR_NAMES
	one_map = true
	ambience = "amb_shore"
	cur_floor = F
	reflex = true


# ---------- setup ----------

func build() -> void:
	_make_areas()
	land = Land.new(self)
	night = NightScript.new(self)
	storm = night
	add_child(night)
	night.build()
	land.build()
	preload("res://scripts/dress7.gd").new(self).build()  # the four areas dressed by hand (approved plans)
	foes = FoesScript.new(self)
	add_child(foes)
	bloom = CastleScript.new(self)
	add_child(bloom)
	souls = SoulsScript.new(self)
	add_child(souls)
	souls.build()
	_lamps()
	night.fire("hearth", Land.HEARTH + Vector3(-0.9, 1.2, 0), 0.6)  # the shack's hearth, always burning
	_build_spots()
	hall_block = land.block(Vector3(4.0, 4.0, 1.0), Land.HALL + Vector3(0, 2, Land.HALL_D * 0.5))
	if OS.get_environment("SOFO_ZFIGHT") != "":
		Scans.zfights(floors)
	nature_start(night.moon)
	if OS.get_environment("SOFO_SOLIDAUDIT") == "":
		Perf.merge_static(floors[F], 64.0)
		nature_grow(Rect2(-75, -190, 150, 340), [floors[F]])
	_make_fade()
	var k := 0
	for id in ALL:
		var t = main._add_toy(id, BENCH + Vector3(k * 2.0, 0, 0))
		t.reparent(floors[F])
		everyone.append(t)
		k += 1
	for id in ["smanbow", "fizz", "dragon"]:
		_toy(id).set_meta("glows", true)  # Smanbow's horn, Fizz's star, Dragon's breath
	for c in _toy("fizz").find_children("Ornament*", "MeshInstance3D", true, false):
		orn_mat = (c as MeshInstance3D).material_override
		break
	_set_team([{"id": "trek", "name": "SOFOSTAP", "toys": ["sheepy", "smanbow", "fizz", "ellen", "william"], "col": Color(0.6, 0.8, 1.0), "yaw": 0.0}], Land.PLOT + Vector3(0, 0, -3))
	_show_floor(F)


## The lamps round the shack (the watch lamps, snuffed by birds) and the hall's bonfires.
func _lamps() -> void:
	for id in Land.LOOKOUTS:
		# the lamp stands a few steps off the lookout spot, so the two prompts never overlap
		var out: Vector3 = (Land.LOOKOUTS[id] - Land.SHACK).normalized()
		night.lamp("watch_" + id, Land.LOOKOUTS[id] + Vector3(out.z, 0, -out.x) * 3.2, 7.0)
	night.lamp("porch", Land.DOOR + Vector3(2.5, 0, 0.6), 6.0)
	for i in Land.BONFIRES.size():
		night.lamp("bon_%d" % i, Land.BONFIRES[i], 5.5, true, false)


## An alarm calls Beasts out of the dark round the toy you're playing.
func _reinforcement(_f: String, i: int) -> void:
	var p = main.player
	var a := i * 2.1
	foes.beast(p.global_position + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0))


## Swap who's on the map: these teams only, at `at` (everyone else waits off the map).
func _set_team(defs: Array, at: Vector3, starts := {}) -> void:
	var keep: Array = []
	for d in defs:
		keep.append_array(d["toys"])
	for t in everyone:
		var on: bool = t.kit_id in keep
		t.visible = on
		t.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if not on:
			t.global_position = BENCH + Vector3(ALL.find(t.kit_id) * 2.0, 0, 0)
	teams.clear()
	team_i = -1
	for d in defs:
		var ts: Array = []
		var base: Vector3 = starts.get(d["id"], at)
		var k := 0
		for id in d["toys"]:
			var t = _toy(id)
			if t.is_down():
				t.revive(1.0)
			t.hp = t.max_hp
			t.global_position = base + Vector3((k % 3) * 1.4 - 1.4, 0.2, (k / 3) * 1.4)
			t.velocity = Vector3.ZERO
			t.face_yaw = d.get("yaw", 0.0)
			t.ai_post = null
			ts.append(t)
			k += 1
		teams.append({"def": d, "toys": ts, "floor": F, "idx": 0})
	main.toys = teams[0]["toys"]
	if main.player and main.player.process_mode == Node.PROCESS_MODE_DISABLED:
		main.player.controlled = false
		main.player = null


func _go_team(i := 0) -> void:
	var was := stage
	stage = "infiltrate"
	switch_team(i)
	stage = was if was != "arrive" else "infiltrate"


func start() -> void:
	main.hud.mission = self
	main.camera_rig.yaw = 0.0  # 0 looks north, into the forest
	main.camera_rig.cam.far = 140.0
	main.hud.show_banner("CHAPTER 7", "Orlov Forest · Into the dark", 3.0)
	_objective("")
	await get_tree().create_timer(0.5).timeout
	if OS.get_environment("SOFO_AREASHOTS") != "":
		return
	if OS.get_environment("SOFO_SOLIDAUDIT") != "":
		await get_tree().physics_frame
		await get_tree().physics_frame
		Scans.solid_audit(floors[F])
		_spawn_check()
		get_tree().quit()
		return
	t0 = Time.get_ticks_msec() / 1000.0
	await _beat_trek()


func _mark(name: String) -> void:
	times[name] = Time.get_ticks_msec() / 1000.0 - t0
	print("C7 beat %s at %.1fs" % [name, times[name]])


## Every place a toy is put: none may be inside anything solid.
func _spawn_check() -> void:
	var pts := {"plot": Land.PLOT + Vector3(0, 0, -3), "door": Land.DOOR + Vector3(0, 0, 2), 		"hollow_out": Land.HOLLOW_OUT + Vector3(-4, 0, 4), "gate_wait": Land.GATE_WAIT, "hall_in": Land.HALL + Vector3(0, 0, Land.HALL_D * 0.5 - 2.0),
		"yard": Land.GATE + Vector3(0, 0, -6), "winch": Land.WINCH + Vector3(1.5, 0, 0), "cage": Land.CAGE + Vector3(0, 0, 2.6),
		"glade": Land.GLADE, "post": Land.POST + Vector3(0, 0, 9), "portal": Land.PORTALS[2] + Vector3(0, 0, -2)}
	for id in Land.LOOKOUTS:
		pts["look_" + id] = Land.LOOKOUTS[id]
	for i in Land.RUN.size():
		pts["run_%d" % i] = Land.RUN[i]
	for id in SIDES:
		pts["side_" + id] = SIDES[id]
	for id in Land.LANTERNS:
		pts["lantern_" + id] = Land.LANTERNS[id] + Vector3(0.9, 0, 0)
	Scans.spawn_check(floors[F], pts)


# ---------- the frame ----------

func _process(delta: float) -> void:
	_radio_tick(delta)
	beat_t += delta
	_ornaments(delta)
	var p = main.player
	if p == null:
		return
	if stage == "infiltrate":
		_warnings_tick(delta)
		_loud_tick()
		match beat:
			1:
				_trek_tick(delta)
			3:
				_attack_tick(delta)
			4:
				_castle_tick(delta)
			5:
				_watch_tick(delta)
			6:
				_defence_tick(delta)
			7:
				_escape_tick(delta)
		brawl = beat in [3, 6] or (beat == 4 and gate_open)
	_prompt_tick(delta)


func intensity() -> float:
	if stage != "infiltrate" or main.player == null:
		return 0.15
	if beat == 5:
		return 0.1  # the watch: quiet
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and not e.unaware and (e.global_position - main.player.global_position).length() < 16.0:
			n += 1
	return clampf(0.25 + n / 4.0, 0.0, 1.0)


func can_rest() -> bool:
	var p = main.player
	if p == null:
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and not e.unaware and (e.global_position - p.global_position).length() < 18.0:
			return false
	return true


func team_start(_team: String) -> Vector3:
	match beat:
		4:
			return Land.HOLLOW_OUT + Vector3(-4, 0, 4)
		7:
			return Land.PORTALS[2] + Vector3(0, 0, -2)
	return Land.DOOR + Vector3(0, 0, 2)


func team_id() -> String:
	if team_i < 0 or stage != "infiltrate":
		return ""
	return teams[team_i]["def"]["id"]


func on_wipe() -> void:
	souls.on_wipe()


## A ghost in the dark has nothing to hit.
func hit_passes(e) -> bool:
	if not e.has_meta("ghost") or night.lit_at(e.global_position):
		return false
	if randf() < 0.3:
		FX.number(e.global_position + Vector3(0, 1.4, 0), "PASSES THROUGH", Color(0.7, 0.8, 1.0))
	return true


func hud_extra(hud, sz: Vector2) -> void:
	souls.draw(hud, sz)


## A row of its own under the objective (hud.gd makes the room, so nothing overlaps): Fizz's
## ornaments whenever Fizz is in your team, and the clock during the night watch. Returns its height.
func hud_row(hud, sz: Vector2, y: float) -> float:
	var u: float = hud.u
	var fz = _toy("fizz")
	var baubles: bool = fz != null and fz in main.toys and stage == "infiltrate"
	var clock := beat == 5 and shift >= 0
	if not baubles and not clock:
		return 0.0
	var near := baubles and orn_dark > 0.6
	var w1 := (190.0 if near else 96.0) if baubles else 0.0
	var w2 := 100.0 if clock else 0.0
	var r := Rect2(Vector2(sz.x * 0.5 - (w1 + w2) * 0.5 * u, y), Vector2((w1 + w2) * u, 28 * u))
	hud._panel(r, Color(0.05, 0.05, 0.12, 0.8), Color(0.95, 0.4, 0.3) if near else Color(1, 1, 1, 0.25), -1.0, 1.5)
	if baubles:
		var col: Color = Color(0.95, 0.2, 0.2).lerp(Color(0.04, 0.04, 0.05), orn_dark)
		for k in 5:
			var c := r.position + Vector2(18 + k * 15, 14 + sin(k * 1.3) * 2.0) * u
			hud.draw_circle(c, 7 * u, Color(1, 1, 1, 0.55))  # a pale rim: black baubles still show
			hud.draw_circle(c, 5.6 * u, col.lightened(0.1 * (k % 2)))
		if near:
			hud._text(r.position + Vector2(92, 19) * u, "ENEMIES NEAR", int(12 * u), Color(1.0, 0.8, 0.7))
	if clock:
		var hour: int = (SHIFTS[shift]["hour"] + checks / 2) % 24
		var h12 := hour % 12
		if h12 == 0:
			h12 = 12
		hud._text(r.position + Vector2(w1, 20) * u, "%d:%02d %s" % [h12, 30 if checks % 2 == 1 else 0, "PM" if hour >= 12 else "AM"], int(16 * u), Color(0.8, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 100 * u)
	return 34 * u


## Fizz's ornaments: red baubles that darken as enemies come near, black when they're close.
func _ornaments(delta: float) -> void:
	var fz = _toy("fizz")
	if fz == null or orn_mat == null:
		return
	var want := 0.0
	if orn_force >= 0.0:
		want = orn_force
	else:
		var best := INF
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_alive():
				best = minf(best, (e.global_position - fz.global_position).length())
		want = clampf((16.0 - best) / 11.0, 0.0, 1.0)
	orn_dark = lerpf(orn_dark, want, 1.0 - exp(-delta * 3.0))
	orn_mat.albedo_color = Color(0.95, 0.2, 0.2).lerp(Color(0.03, 0.03, 0.04), orn_dark)
	orn_mat.emission_energy_multiplier = lerpf(0.7, 0.0, orn_dark)


# ---------- cutscene bits ----------

func _cine_wait(secs: float) -> void:
	var t := 0.0
	while t < secs and not cine_skip:
		await get_tree().process_frame
		t += get_process_delta_time()


func _say(who: String, text: String, secs: float) -> void:
	if cine_skip:
		return
	main.hud.radio(who, text, secs)
	await _cine_wait(secs)


func _shot(from: Vector3, to: Vector3, fov := 45.0, drift := Vector3.ZERO, secs := 6.0) -> void:
	cine_cam.fov = fov
	cine_cam.global_position = from
	cine_cam.look_at(to)
	if drift != Vector3.ZERO:
		var tw := create_tween()
		tw.tween_property(cine_cam, "global_position", from + drift, secs).set_trans(Tween.TRANS_SINE)


func _cine_in() -> void:
	cine_skip = false
	stage = "cine"
	cine_cam = Camera3D.new()
	cine_cam.far = 160.0
	add_child(cine_cam)
	cine_cam.make_current()
	main.hud.cinema = true
	for s in spots:  # no job labels in the shot (the next prompt tick brings them back)
		(s["label"] as Label3D).visible = false


func _cine_out() -> void:
	main.hud.cinema = false
	if cine_cam:
		cine_cam.queue_free()
		cine_cam = null
	main.camera_rig.cam.make_current()


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	for e in foes.carried.keys():
		foes.carried.erase(e)
	foes.raiders.clear()


# ---------- spots ----------

func _build_spots() -> void:
	for i in Land.SEARCH.size():
		var id := "search_%d" % i
		_cyl(F, 0.6, 0.8, 0.9, Land.SEARCH[i] + Vector3(0, 0.45, 0), land.m("bark"), 8)  # a hollow stump / a cairn
		_spot(id, F, Land.SEARCH[i] + Vector3(1.0, 0, 0), "SEARCH", "Hold to search for the artifact", "", 1.6,
			func(): return beat == 1,
			func(): _do_search(id))
	# the shack's watch lamps: relight them (birds snuff them)
	for lid in ["watch_south", "watch_east", "watch_west", "watch_north", "porch"]:
		var at: Vector3 = night.lamps[lid]["at"]
		_spot("relight_" + lid, F, at + Vector3(0.9, 0, 0.4), "RELIGHT", "Hold to light the lamp again", "", 0.8,
			func(): return beat in [3, 6] and not night.is_lit(lid),
			func(): _do_relight(lid), Color(1.0, 0.8, 0.45))
	# the castle
	_spot("winch", F, Land.WINCH + Vector3(0.9, 0, 0), "TURN THE WINCH", "Hold to raise the bone gate for the gate group", "", 2.0,
		func(): return beat == 4 and not gate_open,
		func(): _do_winch())
	for i in Land.BARRICADES.size():
		var bid := "barricade_%d" % i
		_spot(bid, F, Land.BARRICADES[i] + Vector3(0, 0, 1.6), "BOMB THE BARRICADE", "Hold to set a bomb on the bone barricade", "rudolph", 1.4,
			func(): return beat == 4 and gate_open,
			func(): _do_barricade(i))
	for i in Land.BONFIRES.size():
		var bid2 := "bon_%d" % i
		_spot("relight_" + bid2, F, Land.BONFIRES[i] + Vector3(1.4, 0, 0), "RELIGHT THE BONFIRE", "Hold to light it again: Grizzlemaw can't stand the light", "", 0.9,
			func(): return beat == 4 and bloom.boss != null and not night.is_lit(bid2),
			func(): _do_relight(bid2), Color(0.5, 1.0, 0.5))
	_spot("free_dragon", F, Land.CAGE + Vector3(0, 0, 2.6), "CARRY DRAGON", "Hold to lift Dragon out (Snorlax)", "snorlax", 1.6,
		func(): return beat == 4 and bloom.fled,
		func(): _do_free_dragon())
	# the watch
	for id in Land.LOOKOUTS:
		var lk: String = id
		_spot("look_" + lk, F, Land.LOOKOUTS[lk], "CHECK THE " + lk.to_upper(), "Hold to stand and watch the trees for a moment", "", 1.4,
			func(): return beat == 5 and not looked.get(lk, false),
			func(): _do_look(lk), Color(0.7, 0.8, 1.0))
	# the defence: nail the planks back
	for i in Land.WINDOWS.size():
		var wi: int = i
		var wp: Vector3 = Land.WINDOWS[i]
		var inside := Vector3(wp.x - signf(wp.x) * 1.0, 0, wp.z) if i < 2 else Vector3(wp.x, 0, wp.z + 1.0)
		_spot("nail_%d" % i, F, inside, "NAIL THE PLANKS", "Hold to board the window up again", "", 1.4,
			func(): return beat == 6 and land.windows[wi]["left"] < 3,
			func(): _do_nail(wi), Color(0.9, 0.75, 0.5))
	# the escape: Sheepy's bleats and the jetpack
	for i in [0, 2, 4]:
		var ri: int = i
		_spot("bleat_%d" % i, F, Land.RUN[i], "BLEAT", "Hold to BLEAT: everything nearby comes after the 'evil black sheep'", "sheepy", 0.8,
			func(): return beat == 7 and run_i == ri,
			func(): _do_bleat(ri), Color(0.95, 0.95, 0.95))
	_spot("jetpack", F, Land.RUN[-1], "JETPACK INTO THE PORTAL", "Hold to light the jetpack and dive into the last portal", "sheepy", 1.0,
		func(): return beat == 7 and run_i >= 5,
		func(): _do_jetpack(), Color(0.85, 0.6, 1.0))


## Which beat each spot belongs to: other beats' spots hide their labels (no "LOCKED" signs
## for things that come much later).
const SPOT_BEAT := {"search_": [1], "relight_watch": [3, 6], "relight_porch": [3, 6], "winch": [4], "barricade_": [4],
	"relight_bon": [4], "free_dragon": [4], "look_": [5], "nail_": [6], "bleat_": [7], "jetpack": [7]}


func _prompt_tick(delta: float) -> void:
	super._prompt_tick(delta)
	for s in spots:
		var id: String = s["id"]
		for pre in SPOT_BEAT:
			if id.begins_with(pre) and not beat in SPOT_BEAT[pre]:
				(s["label"] as Label3D).visible = false
				if prompt == s:
					prompt = null
					prompt_text = ""
					prompt_usable = false


func _do_relight(lid: String) -> void:
	night.relight(lid)
	_rearm("relight_" + lid)


# ---------- 1: setting off ----------

func _beat_trek() -> void:
	beat = 1
	night.set_phase("dusk")
	_cine_in()
	var fz = _toy("fizz")
	_shot(Land.PLOT + Vector3(-8, 3.0, 6), Land.PLOT + Vector3(0, 1.4, -6), 44.0, Vector3(4, 0, -2), 8.0)
	await _say("MR GALBRAITH", "Orlov Forest. My night-shift won't go past the fence. Something in there takes the lanterns.", 4.2)
	await _say("DRAGON", "We're looking for a Tonkinese artifact. In, find it, out. Easy.", 3.4)
	_shot(fz.global_position + Vector3(2.0, 1.4, -2.5), fz.global_position + Vector3(0, 0.8, 0), 38.0)
	await _say("SMANBOW", "...Why is that Christmas tree walking?", 2.6)
	await _say("FIZZ", "I'm FIZZ. I'm a frog. The tree is a disguise. Obviously.", 3.4)
	await _say("FIZZ", "Also my baubles go black when bad things are near. They're red now. Red is good.", 4.0)
	await _say("SHEEPY", "Welcome to SOFOSTAP, Fizz. Stay near the front.", 2.8)
	_cine_out()
	await _fade(true)
	stage = "infiltrate"
	_go_team(0)
	main.camera_rig.yaw = 0.0
	await _fade(false)
	_mark("trek")
	_objective(team_status(0))
	main.hud.show_hint("Search the two marked spots on the way to the shack · light lanterns (you wake there)")


func _trek_tick(_delta: float) -> void:
	scare_t -= get_process_delta_time()
	var p = main.player
	if scare_t <= 0.0 and p.global_position.z < 95.0:
		scare_t = randf_range(14.0, 22.0)
		var side := -1.0 if randf() < 0.5 else 1.0
		night.eyes_at(p.global_position + Vector3(side * 22.0, 0, -10.0))
	if searched >= 2 and (p.global_position - Land.SHACK).length() < 14.0:
		beat = 2
		_beat_shack()


func _do_search(id: String) -> void:
	searched += 1
	jobs[id] = true
	if searched == 1:
		radio("SHEEPY", "Nothing. Just... claw marks. Big ones. Fresh.", 3.0, true)
	else:
		radio("ELLEN", "Nothing here either, except these scratches all over the bark. Let's get to the shack before dark.", 4.0, true)
	_refresh_objective()


# ---------- 2: the shack ----------

func _beat_shack() -> void:
	_mark("shack")
	await _fade(true)
	_set_team([{"id": "shack", "name": "SHACK GUARD", "toys": ["william", "dragon", "ellen", "littlebright"], "col": Color(1.0, 0.75, 0.45), "yaw": 0.0}], Land.DOOR + Vector3(0, 0, 2))
	_sleepers(["sheepy", "smanbow", "fizz", "rudolph"])
	night.set_phase("night")
	for lid in ["watch_south", "watch_east", "watch_west", "watch_north", "porch"]:
		night.relight(lid)
	_cine_in()
	await _fade(false)
	_shot(Land.SHACK + Vector3(10, 4.0, 18), Land.SHACK + Vector3(0, 1.5, 0), 42.0, Vector3(-4, -0.5, -2), 9.0)
	await _say("DRAGON", "Leaves so thick I can't even stretch my wings. Who designed this forest?", 3.6)
	await _say("WILLIAM", "Get some sleep, everyone. We four will keep watch.", 3.0)
	await _say("ELLEN", "Lanterns lit at every corner. Nothing gets near without us seeing it.", 3.4)
	await _say("LITTLE BRIGHT", "...Did anyone else hear wings?", 2.8)
	_cine_out()
	_beat_attack()


# ---------- 3: the first attack ----------

func _beat_attack() -> void:
	beat = 3
	beat_t = 0.0
	flock_t = 14.0
	stage = "infiltrate"
	_go_team(0)
	main.camera_rig.yaw = 0.0
	_mark("attack")
	main.hud.show_banner("THEY'RE HERE", "Keep the lamps lit · ghosts are only solid in the light", 3.0)
	radio("WILLIAM", "Ghosts! In the dark our fists go straight through them. Fight them in the lamplight!", 4.0, true)
	_attack_wave(0)


func _attack_wave(n: int) -> void:
	wave = n
	var sides := ["east", "west", "north"]
	var at: Vector3 = SIDES[sides[n % 3]]
	for k in 2 + n:
		wave_foes.append(foes.ghost(at + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))))
	for k in 1 + (n / 2):
		wave_foes.append(foes.beast(at + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))))


func _attack_tick(delta: float) -> void:
	flock_t -= delta
	if flock_t <= 0.0:
		flock_t = 22.0
		for lid in ["watch_east", "watch_west", "watch_north", "watch_south", "porch"]:
			if night.is_lit(lid):
				foes.flock_at(lid)
				radio("ELLEN", "Birds! They're going for the lamps!", 2.2, true)
				break
	wave_foes = wave_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
	if wave_foes.size() <= 1 and wave < 4:
		_attack_wave(wave + 1)
	var lit: int = night.lit_count("watch_") + night.lit_count("porch")
	if beat_t > 120.0 or (beat_t > 40.0 and lit <= 1):
		beat = 2  # the scripted end
		_lights_out()


func _lights_out() -> void:
	_mark("lights_out")
	stage = "cine"
	for lid in ["watch_south", "watch_east", "watch_west", "watch_north", "porch"]:
		night.snuff(lid)
	main.hud.show_banner("THE LIGHTS GO OUT", "", 2.6)
	await _cine_wait(1.0)
	await _fade(true)
	_cine_in()
	main.hud.radio("ELLEN", "I can't see a thing! Little Bright, behind me—", 2.4)
	await _cine_wait(2.4)
	SFX.play("hit_heavy", 0.0)
	main.hud.radio("LITTLE BRIGHT", "Ellen! ...Ow—", 2.0)
	await _cine_wait(2.0)
	SFX.play("ko", -2.0)
	main.hud.radio("DRAGON", "GET OFF ME! Put me DOWN, you overgrown rug!", 2.8)
	await _cine_wait(2.8)
	main.hud.radio("WILLIAM", "DRAGON! They've got Dragon! They're taking him north!", 3.2)
	await _cine_wait(3.2)
	_clear_enemies()
	_cine_out()
	_beat_castle()


# ---------- 4: the castle ----------

func _beat_castle() -> void:
	beat = 4
	_mark("castle")
	gate_open = false
	_set_team([
		{"id": "sneak", "name": "SNEAK", "toys": ["fizz", "smanbow"], "col": Color(0.75, 0.6, 1.0), "yaw": -PI * 0.5},
		{"id": "gate", "name": "GATE", "toys": ["william", "rudolph", "snorlax"], "col": Color(1.0, 0.6, 0.4), "yaw": 0.0},
	], Land.HOLLOW_OUT + Vector3(-4, 0, 4), {"gate": Land.GATE_WAIT})
	for t in teams[1]["toys"]:
		t.ai_post = Land.GATE_WAIT
	_castle_guards()
	_cine_in()
	main.hud.show_banner("THE BEASTS' CASTLE", "An hour later", 2.6)
	_shot(Land.GATE + Vector3(-14, 5, 22), Land.CASTLE + Vector3(0, 6, 0), 48.0, Vector3(6, 0, -4), 8.0)
	await _fade(false)
	await _say("WILLIAM", "Ellen and Little Bright are out cold at the shack. It's us five.", 3.4)
	await _say("SMANBOW", "Fizz and I go under the wall through the roots. We lift the gate from inside.", 3.8)
	await _say("RUDOLPH", "And then we go in the LOUD way. Ho ho.", 2.6)
	_cine_out()
	stage = "infiltrate"
	_go_team(0)
	main.camera_rig.yaw = -PI * 0.5  # east, at the root hollow
	main.hud.show_hint("Fizz's baubles darken when a Beast is near · tabs switch groups")


## Beasts on their rounds inside the walls (they're asleep on their feet: from behind, a
## takedown), plus ghosts drifting in the yard.
func _castle_guards() -> void:
	var beats := [
		[Vector3(-24, 0, -122), [Vector2(-24, -122), Vector2(-24, -146)]],
		[Vector3(-10, 0, -130), [Vector2(-10, -130), Vector2(10, -130)]],
		[Vector3(18, 0, -140), [Vector2(18, -140), Vector2(18, -120)]],
		[Vector3(4, 0, -121), [Vector2(4, -121), Vector2(-6, -121)]],
	]
	for b in beats:
		var e = _guard(F, b[0], 0, PI, b[1])
		e.view_range = 8.0
		foes.beast_look(e)
		yard_foes.append(e)
	for k in 3:
		var g = foes.ghost(Vector3(-14 + k * 14, 0, -136))
		g.unaware = true
		g.setup_stealth(self, F, [], 0.0)
		g.view_range = 5.0
		yard_foes.append(g)


func _castle_tick(_delta: float) -> void:
	if gate_open and not yard_done:
		yard_foes = yard_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
		if yard_foes.is_empty() and jobs.get("barricade_0") and jobs.get("barricade_1"):
			yard_done = true
			hall_block.queue_free()
			radio("WILLIAM", "Yard's clear. The hall. He's in there; I can smell burning lizard temper.", 3.5, true)
			_merge_rescue()
			_refresh_objective()
	if yard_done and bloom.boss == null and not bloom.fled:
		var p = main.player
		if absf(p.global_position.x - Land.HALL.x) < Land.HALL_W * 0.5 and p.global_position.z < Land.HALL.z + Land.HALL_D * 0.5 - 1.0:
			_mark("grizzlemaw")
			for t in main.toys:
				if (t.global_position - p.global_position).length() > 6.0:
					t.global_position = p.global_position + Vector3(randf_range(-1.5, 1.5), 0.2, 1.5)
			bloom.start_hall()
			_refresh_objective()


func _merge_rescue() -> void:
	var ts: Array = []
	for id in ["william", "rudolph", "snorlax", "fizz", "smanbow"]:
		ts.append(_toy(id))
	var cur = main.player
	teams = [{"def": {"id": "rescue", "name": "RESCUE", "toys": ["william", "rudolph", "snorlax", "fizz", "smanbow"], "col": Color(1.0, 0.75, 0.5), "yaw": 0.0}, "toys": ts, "floor": F, "idx": maxi(ts.find(cur), 0)}]
	team_i = -1
	for t in ts:
		t.ai_post = null
	switch_team(0)


func _do_winch() -> void:
	gate_open = true
	land.open_gate()
	_mark("gate_open")
	radio("SMANBOW", "Gate's up! William, now!", 2.4, true)
	radio("WILLIAM", "SOFOSTAP! IN!", 2.0)
	for e in yard_foes:
		if is_instance_valid(e) and e.is_alive() and e.unaware:
			e.alert()
	for k in 3:
		yard_foes.append(foes.beast(Land.CASTLE + Vector3(-8 + k * 8, 0, -8)))
	for t in teams[1]["toys"]:
		t.ai_post = null
		t.global_position = Land.GATE + Vector3(randf_range(-2, 2), 0.2, 4.0)
	_refresh_objective()


func _do_barricade(i: int) -> void:
	jobs["barricade_%d" % i] = true
	MFX.explosion(Land.BARRICADES[i] + Vector3(0, 1.0, 0), 1.3)
	SFX.at("cannon", Land.BARRICADES[i], 0.0, 0.1, true)
	land.break_barricade(i)
	radio("RUDOLPH", ["Bone barricade? BOOM barricade.", "And the other one. HO HO HO!"][i], 2.6, true)
	_refresh_objective()


func hall_won() -> void:
	_mark("hall_won")
	jobs["grizzlemaw"] = true
	var left: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive():
			left.append("%s %.0fm" % [e.kind if "kind" in e else "?", e.global_position.distance_to(Land.CAGE)])
	if not left.is_empty():
		print("C7 hall_won with ", left)
	_clear_enemies()  # the chief runs, so the rest scatter: nobody shoves Snorlax off the cage
	radio("DRAGON", "About TIME. ...I'm fine. I'm totally fine. My wing's a bit... bent.", 3.6)
	radio("SNORLAX", "I'll carry you. You're light. For a dragon.", 3.0)
	_refresh_objective()


func _do_free_dragon() -> void:
	_mark("dragon_free")
	await _fade(true)
	_clear_enemies()
	await _cine_wait(0.5)
	_beat_watch()


# ---------- 5: the night watch ----------

func _beat_watch() -> void:
	beat = 5
	shift = -1
	_mark("watch")
	_sleepers(["dragon", "ellen", "littlebright", "william", "rudolph", "snorlax", "bruno", "timmy"])
	_cine_in()
	_shot(Land.SHACK + Vector3(-6, 2.2, 10), Land.SHACK + Vector3(0, 1.2, 0), 40.0)
	await _fade(false)
	await _say("DRAGON", "Too dark to go on. We wait for morning. In SHIFTS. Two hours each.", 3.6)
	await _say("LITTLE BRIGHT", "And you rest that wing, Dragon. That's an order from the healer.", 3.4)
	_cine_out()
	_next_shift()


func _next_shift() -> void:
	shift += 1
	checks = 0
	looked.clear()
	for id in Land.LOOKOUTS:
		_rearm("look_" + id)
	var s: Dictionary = SHIFTS[shift]
	await _fade(true)
	_set_team([{"id": "watch", "name": "WATCH " + s["name"], "toys": s["toys"], "col": Color(0.7, 0.8, 1.0), "yaw": PI}], Land.DOOR + Vector3(0, 0, 2))
	var asleep: Array = []
	for id in ALL:
		if not id in s["toys"]:
			asleep.append(id)
	_sleepers(asleep.slice(0, 4))
	for lid in ["watch_south", "watch_east", "watch_west", "watch_north", "porch"]:
		night.relight(lid)
	stage = "infiltrate"
	_go_team(0)
	main.camera_rig.yaw = PI
	main.hud.show_banner("THE WATCH · " + s["name"], ", ".join(s["toys"].map(func(x): return main.ToyScript.KITS[x]["name"].capitalize())), 3.0)
	await _fade(false)
	_mark("shift_%d" % shift)
	_refresh_objective()


func _watch_tick(delta: float) -> void:
	scare_t -= delta
	if scare_t <= 0.0:
		scare_t = randf_range(9.0, 16.0)
		var p = main.player
		var a := randf() * TAU
		night.eyes_at(p.global_position + Vector3(cos(a) * 18.0, 0, sin(a) * 18.0), Color(1.0, 0.85, 0.3) if randf() < 0.7 else Color(0.6, 0.8, 1.0))


## A lookout checked: a short creepy moment, and the clock moves on half an hour.
func _do_look(id: String) -> void:
	looked[id] = true
	checks += 1
	var at: Vector3 = Land.LOOKOUTS[id]
	var out: Vector3 = (at - Land.SHACK).normalized()
	out.y = 0.0
	var lines := [
		[["SHEEPY", "Nothing. Just trees. Very... watchful trees."], ["PRETZY", "I brought cocoa for whoever's next! Nothing out here but owls."], ["MELON", "Was that a face? ...No. A knot in the bark. A face-shaped knot."], ["BOUBOU", "All quiet. I'm counting mushrooms. Forty-one."]],
		[["VANILIA", "If anything comes out of those trees, it gets a carrot. Hard."], ["FLOPSY", "Something white floated past. Then it wasn't there."], ["DOUDOU", "Quiet. Too quiet? No. Just quiet."], ["MELON", "Second shift, same trees, same nothing. Good nothing."]],
		[["BRUNO", "I've stood a thousand watches. This forest is the first that watched back."], ["TIMMY", "Hmph. Cold, dark, damp. My favourite."], ["RUDOLPH", "No snacks out here. Disappointing."], ["WILLIAM", "...Fizz? Your baubles. Look at them."]],
	]
	var l: Array = lines[shift][mini(checks - 1, 3)]
	radio(l[0], l[1], 3.4, true)
	match checks:
		1:
			night.eyes_at(at + out * 16.0)
		2:
			_ghost_pass(at + out * 12.0, at + out * 12.0 + Vector3(out.z, 0, -out.x) * 14.0)
		3:
			if night.is_lit("watch_" + id):
				night.snuff("watch_" + id)
				radio("SQUAD", "The lamp just... went out. By itself.", 2.4)
	_refresh_objective()
	if shift == 2 and checks >= 2:
		_fizz_alarm()
	elif checks >= 4:
		if shift == 1:
			await _smanbow_notices()
		_next_shift()


## A ghost glides across the edge of the light and is gone (not a fighter: just a scare).
func _ghost_pass(a: Vector3, b: Vector3) -> void:
	var g := Node3D.new()
	floors[F].add_child(g)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.9, 0.95, 1.0, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.75, 1.0)
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.35
	cm.height = 1.3
	mi.mesh = cm
	mi.material_override = mat
	g.add_child(mi)
	g.global_position = a + Vector3(0, 1.0, 0)
	var tw := create_tween()
	tw.tween_property(g, "global_position", b + Vector3(0, 1.2, 0), 3.0)
	tw.tween_callback(g.queue_free)


func _smanbow_notices() -> void:
	stage = "cine"
	_cine_in()
	var fz = _toy("fizz")
	fz.visible = true
	fz.process_mode = Node.PROCESS_MODE_INHERIT
	fz.global_position = Land.DOOR + Vector3(1.5, 0.2, 0.6)
	var sm = _toy("smanbow")
	sm.visible = true
	sm.process_mode = Node.PROCESS_MODE_INHERIT
	sm.global_position = Land.DOOR + Vector3(-0.5, 0.2, 0.8)
	_shot(fz.global_position + Vector3(2.2, 1.3, 2.0), fz.global_position + Vector3(0, 0.8, 0), 34.0)
	orn_force = 0.0
	await _cine_wait(1.0)
	var birdy := Node3D.new()  # one shadow-bird, high over the porch
	floors[F].add_child(birdy)
	Plush.blob(birdy, Perf.mat(Color(0.03, 0.03, 0.05), 0.6), Vector3.ZERO, Vector3(0.14, 0.1, 0.22), 6)
	birdy.global_position = fz.global_position + Vector3(-8, 4, 0)
	var tw := create_tween()
	tw.tween_property(birdy, "global_position", fz.global_position + Vector3(8, 4, -1), 3.0)
	tw.tween_callback(birdy.queue_free)
	orn_force = 1.0
	await _say("SMANBOW", "Fizz. Your baubles just went black. Then red again when that bird flew off.", 4.0)
	await _say("FIZZ", "They do that. I said. On the first page. Of me.", 3.0)
	await _say("SMANBOW", "Then you're the best alarm we've got. We sleep outside tonight, you and me, by the door.", 4.2)
	orn_force = -1.0
	_cine_out()


func _fizz_alarm() -> void:
	_mark("alarm")
	orn_force = 1.0
	main.hud.show_banner("FIZZ'S BAUBLES ARE BLACK", "Every single one", 2.6)
	radio("FIZZ", "BLACK! ALL OF THEM! THEY'RE COMING!", 2.6, true)
	radio("BRUNO", "Everyone up! Lamps! Windows! Here they come, and those are WILDEN banners with them!", 4.0)
	await get_tree().create_timer(2.0).timeout
	orn_force = -1.0
	_beat_defence()


# ---------- 6: the 2–4am defence ----------

func _beat_defence() -> void:
	beat = 6
	wave = 0
	beat_t = 0.0
	_mark("defence")
	_sleepers(["sheepy", "pretzy", "melon", "vanilia"])
	_refresh_objective()
	_defence_wave()


func _defence_wave() -> void:
	wave += 1
	wave_age = 0.0
	wave_lull = 0.0
	if wave > WAVES.size():
		return
	var w: Array = WAVES[wave - 1]
	var at: Vector3 = SIDES[w[0]]
	radio("FIZZ", "Baubles going dark on the %s side!" % String(w[0]).to_upper(), 2.6, true)
	for k in w[1]:
		wave_foes.append(foes.beast(at + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))))
	for k in w[2]:
		wave_foes.append(foes.ghost(at + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))))
	for k in w[3]:
		wave_foes.append(foes.bird(at + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))))
	for k in w[4]:
		wave_foes.append(_wilden(at + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 1 if (wave == 6 and k == 0) else 0, "ranged" if k % 3 == 2 else "melee"))
	if w[5] >= 0:
		foes.raid(w[5])
	if w[6]:
		for lid in ["watch_" + String(w[0]), "porch"]:
			foes.flock_at(lid)
	if wave == 6:
		bloom.start_shack()
	main.hud.show_banner("WAVE %d OF 6" % wave, "", 1.8)
	_refresh_objective()


func _defence_tick(delta: float) -> void:
	wave_foes = wave_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
	if wave >= 6:
		return  # the last wave ends when Grizzlemaw runs (shack_won)
	wave_age += delta
	# the bare tail of a wave: one foe left, or only ghosts hanging back in the dark after a
	# long wave, drift off so the night keeps moving
	var only_ghosts := wave_foes.all(func(e): return e.has_meta("ghost"))
	if wave_foes.size() <= 1 or (only_ghosts and wave_age > 45.0) or wave_age > 110.0:
		wave_lull += delta
		if wave_foes.is_empty() or wave_lull > 16.0 or (wave_age > 45.0 and only_ghosts):
			for e in wave_foes:
				e.panic(6.0)
			wave_foes.clear()
			_defence_wave()
	else:
		wave_lull = 0.0


## A Wilden soldier (the Chapter 6 plant look): moss skin, leaf ears, bark plate.
func _wilden(at: Vector3, rank: int, kind := "melee"):
	var e = _soldier(F, rank, at, kind, Color(0.55, 0.7, 0.4))
	if e.skin:
		e.skin.albedo_color = WILDEN.darkened(0.06 * rank)
	var head: Node3D = e.model.get_meta("head")
	var body: Node3D = e.model.get_meta("body")
	for side in [-1.0, 1.0]:
		var ear := Plush.blob(head, land.m("leaf"), Vector3(side * 0.17, 0.12, 0.02), Vector3(0.05, 0.13, 0.03), 8)
		ear.rotation.z = side * -0.6
	Plush.blob(body, land.m("bark"), Vector3(0, 0.55, 0.02), Vector3(0.27, 0.1, 0.22), 10)
	if rank == 1:  # leaf sunglasses
		for c in head.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).position.z < -0.17 and (c as MeshInstance3D).position.y > 0.02:
				(c as MeshInstance3D).material_override = Plush.gloss(Color(0.05, 0.14, 0.06))
	return e


func _do_nail(i: int) -> void:
	land.nail_planks(i)
	radio("TIMMY", "Hmph. Nailed. Stay nailed.", 2.0, true)
	_rearm("nail_%d" % i)


## The sleepers inside: plush stand-ins on the bunks (and Smanbow under the eaves).
func _sleepers(ids: Array) -> void:
	for s in sleepers:
		if is_instance_valid(s["node"]):
			(s["node"] as Node).queue_free()
	sleepers.clear()
	for i in mini(ids.size(), Land.BUNKS.size()):
		var kit: Dictionary = main.ToyScript.KITS[ids[i]]
		var spec: Dictionary = kit.get("spec", {"col": kit.get("fur", Color(0.9, 0.9, 0.9)), "body": Vector3(0.21, 0.24, 0.2), "head_r": 0.16, "ears": "long"})
		var n: Node3D = load("res://scripts/%s.gd" % kit["model"]).build() if kit["model"] in ["lambkin", "bruin", "pip"] else Plush.make_simple(spec)
		n.set_meta("name", String(kit["name"]).capitalize())
		floors[F].add_child(n)
		var home: Vector3 = Land.BUNKS[i] + Vector3(0, 0.55, 0)
		n.global_position = home
		n.rotation = Vector3(-PI * 0.5, 0, 0)
		n.scale = Vector3.ONE * 1.1
		sleepers.append({"node": n, "home": home, "name": kit["name"]})


func take_sleeper():
	for s in sleepers:
		if is_instance_valid(s["node"]) and not (s["node"] as Node).has_meta("carried") and (s["node"] as Node3D).visible:
			return s["node"]
	return null


func sleeper_dropped(n: Node3D, far: bool) -> void:
	for s in sleepers:
		if s["node"] == n:
			if far:
				lost_sleepers += 1
				n.hide()
				radio("BRUNO", "They got %s out into the trees! We'll find them at first light. Hold the shack!" % String(s["name"]).capitalize(), 4.0, true)
			else:
				n.global_position = s["home"]
				n.rotation = Vector3(-PI * 0.5, 0, 0)
				radio("WILLIAM", "Got %s back. Still asleep. Unbelievable." % String(s["name"]).capitalize(), 3.0, true)


func shack_won() -> void:
	_mark("shack_won")
	for e in wave_foes:
		if is_instance_valid(e) and e.is_alive():
			e.panic(8.0)
	radio("BRUNO", "He's running! ...And there's horns. More Wilden, lots more, coming up the path.", 4.0, true)
	radio("SMANBOW", "Then we don't stay. Everyone to the door. I'm opening a way home.", 3.6)
	await get_tree().create_timer(4.0).timeout
	_beat_escape()


# ---------- 7: the escape ----------

func _beat_escape() -> void:
	beat = 7
	run_i = 0
	_mark("escape")
	_clear_enemies()
	_cine_in()
	await _fade(true)
	for i in Land.PORTALS.size():
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9
		tm.outer_radius = 1.15
		ring.mesh = tm
		ring.material_override = _glow(Color(0.75, 0.5, 1.0), 4.0)
		floors[F].add_child(ring)
		ring.global_position = Land.PORTALS[i] + Vector3(0, 1.3, 0)
		ring.rotation.x = PI * 0.5
		portals.append(ring)
	var ol := OmniLight3D.new()
	ol.light_color = Color(0.75, 0.55, 1.0)
	ol.light_energy = 2.0
	ol.omni_range = 12.0
	floors[F].add_child(ol)
	ol.global_position = Land.PORTALS[2] + Vector3(0, 2.0, 0)
	_shot(Land.PORTALS[2] + Vector3(6, 2.4, -10), Land.PORTALS[2] + Vector3(0, 1.3, 0), 44.0)
	await _fade(false)
	await _say("SMANBOW", "A ring of portals, straight to Galbraith's Plot. Go, go, GO!", 3.4)
	await _say("SHEEPY", "They'll follow us through. Unless... someone leads them away first.", 3.6)
	await _say("SHEEPY", "In Wilden, evil black sheep are a big deal. And in this dark, nobody can tell what colour I am.", 4.4)
	await _say("DRAGON", "Sheepy, no— ...Sheepy, yes. Go. Be evil.", 2.8)
	_cine_out()
	_sleepers([])
	_set_team([{"id": "run", "name": "SHEEPY", "toys": ["sheepy"], "col": Color(0.95, 0.95, 0.95), "yaw": 0.0}], Land.PORTALS[2] + Vector3(0, 0, -2))
	for k in 6:
		_wilden(Land.RUN[1] + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 0)
	for k in 2:
		foes.beast(Land.RUN[3] + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
	# the Wilden post: four guards round the sealed stone (the artifact clue)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		var g = _guard(F, Land.POST + Vector3(cos(a) * 3.6, 0, sin(a) * 3.6), 0, -a, [])
		g.view_range = 4.0
	stage = "infiltrate"
	_go_team(0)
	main.camera_rig.yaw = 0.0
	main.hud.show_hint("Hold USE at each marker to BLEAT · lead them on a loop, then jetpack into the portal")
	_refresh_objective()


func _escape_tick(_delta: float) -> void:
	var p = main.player
	if not post_seen and (p.global_position - Land.POST).length() < 15.0:
		post_seen = true
		jobs["post"] = true
		radio("SHEEPY", "Wilden soldiers round a big green-and-gold stone... Tonkinese marks. That's what they're guarding!", 4.2, true)
		radio("SHEEPY", "No time. Remember this spot, Sheepy. Remember it.", 3.0)
	if run_i in [1, 3] and (p.global_position - Land.RUN[run_i]).length() < 5.0:
		run_i += 1
		_refresh_objective()
	elif run_i == 5 and (p.global_position - Land.RUN[5]).length() < 9.0:
		pass  # the jetpack spot takes it from here


func _do_bleat(i: int) -> void:
	run_i = i + 1
	SFX.at("horn_charge", main.player.global_position, -2.0, 0.1, true)
	FX.number(main.player.global_position + Vector3(0, 2.2, 0), "BAAAAA!", Color(0.95, 0.95, 0.95))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and (e.global_position - main.player.global_position).length() < 25.0:
			if e.unaware:
				e.alert()
	radio("WILDEN SOLDIER", ["An EVIL BLACK SHEEP! Get its autograph!", "It went that way! The legend is real!", "After the evil black sheep! For the Governor!"][i / 2], 3.0, true)
	_refresh_objective()


func _do_jetpack() -> void:
	_mark("jetpack")
	stage = "done"
	var p = main.player
	MFX.explosion(p.global_position, 0.6)
	var tw := create_tween()
	tw.tween_property(p, "global_position", Land.PORTALS[2] + Vector3(0, 1.3, 0), 0.8)
	await tw.finished
	await _fade(true)
	_clear_enemies()
	night.set_phase("dawn")
	_cine_in()
	# dawn at the Plot: everyone waiting; out of the portal comes Sheepy, flat into the gate
	var k := 0
	for id in ["dragon", "ellen", "littlebright", "smanbow", "fizz", "william", "snorlax", "rudolph", "bruno", "timmy"]:
		var t = _toy(id)
		t.visible = true
		t.process_mode = Node.PROCESS_MODE_INHERIT
		t.controlled = false
		t.global_position = Land.PLOT + Vector3(-7 + (k % 5) * 1.6, 0.2, -1.5 - (k / 5) * 1.6)
		t.face_yaw = 0.0
		k += 1
	var exit_ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.15
	exit_ring.mesh = tm
	exit_ring.material_override = _glow(Color(0.75, 0.5, 1.0), 4.0)
	floors[F].add_child(exit_ring)
	exit_ring.global_position = Land.MAGIC_GATE + Vector3(0, 1.4, -10)
	exit_ring.rotation.x = PI * 0.5
	p.global_position = exit_ring.global_position
	_shot(Land.MAGIC_GATE + Vector3(-9, 2.4, -4), Land.MAGIC_GATE + Vector3(0, 2.0, -5), 46.0)
	await _fade(false)
	await _say("MR GALBRAITH", "Morning, all. You look dreadful. Where's the sheep?", 3.0)
	var fly := create_tween()
	fly.tween_property(p, "global_position", Land.MAGIC_GATE + Vector3(0, 2.6, -0.4), 0.9 if not cine_skip else 0.05)
	await fly.finished
	SFX.play("hit_heavy", 2.0)
	FX.number(Land.MAGIC_GATE + Vector3(0, 4.0, 0), "THUMP", Color(1.0, 0.95, 0.8))
	FX.puff(Land.MAGIC_GATE + Vector3(0, 2.6, -0.4), Color(0.95, 0.95, 0.95), 18)
	var slide := create_tween()
	slide.tween_property(p, "global_position", Land.MAGIC_GATE + Vector3(0, 0.2, -1.0), 0.8)
	await _cine_wait(1.0)
	await _say("SHEEPY", "...Ow. I led them all the way round the post and back. You're welcome.", 3.6)
	await _say("SHEEPY", "And I found what they're guarding. A green-and-gold stone. We're coming back for it.", 4.0)
	await _say("DRAGON", "Wilden, working with the forest beasts. That's not a raid. That's an alliance.", 3.8)
	await _say("FIZZ", "So... am I in SOFOSTAP now? My baubles say yes. They're very red.", 3.6)
	_cine_out()
	stage = "done"
	_objective("Done ✓")
	_mark("end")
	FX.unlock("chapter7")
	main.hud.show_banner("CHAPTER 7 COMPLETE", "Into Orlov Forest · Fizz joins SOFOSTAP", 6.0)
	print("C7 TIMES ", times)


# ---------- objectives ----------

func team_status(i: int) -> String:
	if stage == "done":
		return "Done ✓"
	match beat:
		1:
			if searched < 2:
				return "Search for the artifact on the way (%d/2)" % searched
			return "Get to the shack before dark"
		3:
			return "Keep the lamps lit and hold the shack"
		4:
			if bloom.boss != null and not bloom.fled:
				return bloom.status()
			if bloom.fled:
				return "Snorlax: carry Dragon out of the cage"
			if yard_done:
				return "Into the great hall"
			var id: String = teams[i]["def"]["id"] if i < teams.size() else ""
			if id == "sneak":
				return "Gate's up ✓" if gate_open else "Through the root hollow to the gate winch"
			if not gate_open:
				return "Waiting for the gate"
			var n := int(jobs.get("barricade_0", false)) + int(jobs.get("barricade_1", false))
			return "Clear the yard · Rudolph: bomb the barricades (%d/2)" % n
		5:
			if shift < 0:
				return ""
			return "Watch %s: check the lookouts (%d/4)" % [SHIFTS[shift]["name"], checks]
		6:
			if wave >= 6:
				return bloom.status() if bloom.boss != null else "Hold on!"
			return "Hold the shack: wave %d of 6" % wave
		7:
			if run_i < 5:
				return "Bleat and lead them away (%d/3)" % [(run_i + 1) / 2]
			return "Jetpack into the last portal!"
	return ""


func _locked_reason(id: String) -> String:
	if id.begins_with("barricade_"):
		return "Locked: the sneak group has to open the gate first"
	if id == "free_dragon":
		return "Locked: deal with Grizzlemaw first"
	if id.begins_with("rest_"):
		return "You can't rest with enemies nearby"
	if id.begins_with("bleat_"):
		return "Bleat at the next marker along"
	return "Not yet"


func minimap_goal() -> Variant:
	var p = main.player
	match beat:
		1:
			var g = _open_spot("search_")
			return g if g != null else Land.DOOR
		3, 6:
			for lid in ["watch_south", "watch_east", "watch_west", "watch_north", "porch"]:
				if night.lamps.has(lid) and not night.is_lit(lid):
					return _spot_pos("relight_" + lid)
			for e in wave_foes:
				if is_instance_valid(e) and e.is_alive():
					return e.global_position
		4:
			if bloom.boss != null and not bloom.fled:
				return bloom.boss.global_position
			if bloom.fled:
				return _spot_pos("free_dragon")
			if yard_done:
				return Land.HALL
			if team_id() == "sneak" and not gate_open:
				return Land.HOLLOW_IN if p.global_position.x < Land.HOLLOW_OUT.x + 2.0 else Land.WINCH
			if gate_open:
				return _open_spot("barricade_") if _open_spot("barricade_") != null else Land.CASTLE
			return Land.GATE
		5:
			return _open_spot("look_")
		7:
			if run_i < 5:
				return Land.RUN[run_i]
			return Land.RUN[5]
	return null


func _spot_pos(id: String) -> Variant:
	for s in spots:
		if s["id"] == id:
			return s["pos"]
	return null


func _open_spot(prefix: String) -> Variant:
	for s in spots:
		if (s["id"] as String).begins_with(prefix) and not s["finished"] and s["ready"].call():
			return s["pos"]
	return null


# ---------- the test (SOFO_LEVEL=chapter7 SOFO_CHTEST=<folder>, headless) ----------

func run_test(folder: String) -> void:
	fight_test = OS.get_environment("SOFO_FIGHT") == "1"
	if OS.get_environment("SOFO_AREASHOTS") != "":
		night.set_phase("night")
		for lid in night.lamps:
			night.relight(lid)
		await _area_shots(folder, "C7", [
			["c7_plot", Land.PLOT + Vector3(-10, 3, -8), Land.MAGIC_GATE + Vector3(0, 2, 0)],
			["c7_path", Vector3(4, 2.2, 96), Vector3(-6, 1, 80)],
			["c7_shack", Land.SHACK + Vector3(9, 3.0, 16), Land.SHACK + Vector3(0, 1.2, 0)],
			["c7_shack_in", Land.SHACK + Vector3(2.5, 1.8, 3.0), Land.HEARTH + Vector3(0, 0.6, 0)],
			["c7_stream", Vector3(6, 2.4, -14), Vector3(0, 0.5, -30)],
			["c7_post", Land.POST + Vector3(10, 3, 12), Land.POST],
			["c7_castle", Land.GATE + Vector3(-6, 3.0, 18), Land.CASTLE + Vector3(0, 5, 0)],
			["c7_yard", Land.GATE + Vector3(3, 2.4, -3), Land.HALL],
			["c7_hall", Land.HALL + Vector3(6, 2.6, 7), Land.CAGE + Vector3(0, 1.5, 0)],
			["c7_hollow", Land.HOLLOW_OUT + Vector3(-6, 2, 4), Land.HOLLOW_IN],
		])
		return
	while beat < 1 or stage != "infiltrate":
		await _t_wait(0.3)
		cine_skip = true
	print("C7TEST trek up")
	_t_shot(folder, "C7", "c7_trek")
	await _test_use("lantern_plot")
	await _test_use("search_0")
	await _test_use("search_1")
	main.player.global_position = Land.DOOR + Vector3(0, 0.2, 4)
	while beat != 3 or stage != "infiltrate":
		await _t_wait(0.3)
		cine_skip = true
	print("C7TEST attack up")
	_t_shot(folder, "C7", "c7_attack")
	await _test_use("lantern_hearth")
	var guard_t := 0.0
	while beat == 3 and guard_t < 180.0:
		if fight_test:
			_bot_fight(0.1)
		else:
			if int(guard_t * 10) % 40 == 0:
				for e in wave_foes:
					if is_instance_valid(e) and e.is_alive():
						_t_light(); e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _t_wait(0.1)
		guard_t += 0.1
	print("C7TEST attack ended after %.1fs" % guard_t)
	while beat != 4 or stage != "infiltrate":
		await _t_wait(0.3)
		cine_skip = true
	print("C7TEST castle up")
	_t_shot(folder, "C7", "c7_castle_start")
	await _test_use("lantern_hollow")
	main.player.global_position = Land.HOLLOW_IN + Vector3(2, 0.2, 0)
	await _t_wait(0.5)
	await _test_job("fizz", "winch")
	print("C7TEST gate_open=%s" % gate_open)
	switch_team(1)
	await _test_job("rudolph", "barricade_0")
	await _test_job("rudolph", "barricade_1")
	for k in 10:
		for e in yard_foes:
			if is_instance_valid(e) and e.is_alive():
				_t_light(); e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _t_wait(0.3)
	print("C7TEST yard_done=%s" % yard_done)
	main.player.global_position = Land.HALL + Vector3(0, 0.2, 3)
	await _t_wait(0.6)
	print("C7TEST boss=%s" % (bloom.boss != null))
	_t_shot(folder, "C7", "c7_hall_fight")
	await _test_boss(1)
	for k in 6:  # like a player: walk back and try again if you get knocked off it
		await _test_job("snorlax", "free_dragon")
		if times.has("dragon_free"):
			break
	while beat != 5 or stage != "infiltrate":
		await _t_wait(0.3)
		cine_skip = true
	print("C7TEST watch up")
	_t_shot(folder, "C7", "c7_watch")
	for s in 3:
		while shift != s or stage != "infiltrate":
			await _t_wait(0.3)
			cine_skip = true
		for id in Land.LOOKOUTS:
			if beat != 5:
				break
			await _test_use("look_" + id)
			await _t_wait(0.4)
		print("C7TEST shift %d done (beat %d)" % [s, beat])
	while beat != 6:
		await _t_wait(0.3)
	print("C7TEST defence up")
	_t_shot(folder, "C7", "c7_defence")
	guard_t = 0.0
	while wave < 6 and guard_t < 400.0:
		if fight_test:
			_bot_fight(0.1, _t_hittable())
			for i in Land.WINDOWS.size():
				if land.windows[i]["left"] < 2 and randf() < 0.01:
					await _test_use("nail_%d" % i)
		else:
			for e in wave_foes:
				if is_instance_valid(e) and e.is_alive():
					_t_light(); e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
					break
		await _t_wait(0.1)
		guard_t += 0.1
	print("C7TEST waves 1-5 after %.1fs, lost sleepers %d" % [guard_t, lost_sleepers])
	await _test_boss(2)
	while beat != 7 or stage != "infiltrate":
		await _t_wait(0.3)
		cine_skip = true
	print("C7TEST escape up")
	_t_shot(folder, "C7", "c7_escape")
	await _test_job("sheepy", "bleat_0")
	main.player.global_position = Land.RUN[1] + Vector3(0, 0.2, 0)
	await _t_wait(0.5)
	await _test_use("bleat_2")
	main.player.global_position = Land.RUN[3] + Vector3(0, 0.2, 0)
	await _t_wait(0.5)
	await _test_use("bleat_4")
	main.player.global_position = Land.RUN[5] + Vector3(0, 0.2, 2)
	await _t_wait(0.5)
	print("C7TEST run_i=%d post_seen=%s" % [run_i, post_seen])
	await _test_use("jetpack")
	var wait := 0.0
	while stage != "done" or main.hud.cinema:
		await _t_wait(0.3)
		cine_skip = true
		wait += 0.3
		if wait > 30.0:
			break
	await _t_wait(1.0)
	_t_shot(folder, "C7", "c7_end")
	print("C7TEST end stage=%s times=%s" % [stage, times])
	get_tree().quit()


## Flow tests: a moment of light so instant kills land on ghosts too.
func _t_light() -> void:
	night.flash_t = 0.2


## Grizzlemaw: the fight test fights him like a player (bot, relighting bonfires); the
## flow test just takes his health down in the light.
## The nearest wave foe the bot can actually hurt (a player goes for those, not for a ghost
## in the dark).
func _t_hittable():
	var p = main.player
	var best = null
	var bd := INF
	for e in wave_foes:
		if is_instance_valid(e) and e.is_alive() and not hit_passes(e):
			var d: float = e.global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = e
	return best


## The fight bot only walks straight, so send it round the shack when the shack's in the way.
func _bot_round_shack(goal: Vector3) -> bool:
	var p = main.player
	if p == null or p.is_down():
		return false
	var hw := Land.SHACK_W * 0.5 + 1.6
	var hd := Land.SHACK_D * 0.5 + 1.2
	var a: Vector3 = p.global_position - Land.SHACK
	var g: Vector3 = goal - Land.SHACK
	var blocked := false
	for k in 21:
		var q := a.lerp(g, k / 20.0)
		if absf(q.x) < hw - 1.2 and absf(q.z) < hd - 0.8:
			blocked = true
	if not blocked:
		return false
	var side := 1.0 if a.x >= 0.0 else -1.0
	var way := Vector3(side * (hw + 0.6), 0, a.z) if absf(a.x) < hw else Vector3(side * (hw + 0.6), 0, signf(g.z) * (hd + 0.6))
	var to := way - Vector3(a.x, 0, a.z)
	main.camera_rig.yaw = atan2(-to.x, -to.z)
	p.move_input = Vector2(0, -1)
	return true


func _test_boss(n: int) -> void:
	var t := 0.0
	while bloom.boss == null and t < 20.0:
		await _t_wait(0.2)
		t += 0.2
	t = 0.0
	while bloom.boss != null and not bloom.fled and t < 300.0:
		var b = bloom.boss
		if fight_test:
			if n == 1 or not _bot_round_shack(b.global_position):
				_bot_fight(0.1, b)
			if n == 1 and not night.lit_at(b.global_position) and randf() < 0.05:
				for i in Land.BONFIRES.size():
					if not night.is_lit("bon_%d" % i):
						night.relight("bon_%d" % i)  # a player runs over and relights
						break
		else:
			if n == 1:
				for i in Land.BONFIRES.size():
					night.relight("bon_%d" % i)
				b.global_position = Land.BONFIRES[0] + Vector3(2.0, 0.1, 0)
				b.take_hit(80.0, 0.0, Vector3.ZERO, true, {"quiet": true})
			elif bloom.pulling > 0.0:
				b.take_hit(80.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _t_wait(0.1)
		t += 0.1
	print("C7TEST Grizzlemaw round %d over after %.1fs (fled=%s)" % [n, t, bloom.fled])
