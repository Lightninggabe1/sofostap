extends Node
## Chapter 5: the sentry tower's camera screen, and the tower's defence (design/chapter5-rework.md,
## part 2, team A). Rocket, Rudolph, Snorlax and Bruno hold the tower: the CAMS team.
##
## The screen fills the phone. The big live feed is the game's own camera moved onto one of the
## palace's eight CCTV cameras (so the palace isn't drawn twice), with a strip of 8 thumbnails
## underneath. Each thumbnail is a tiny SubViewport that is redrawn only now and then, one at a
## time, which keeps it cheap on a phone. Tap a thumbnail to make it the live feed.
##
## Rocket's hacks, on the live feed:
##   TAG     every guard in view is marked: everyone sees him through walls (tap one to tag one);
##   LOOP    for 40 s the feed shows Goldhorn's office an empty room: a guard who spots you there
##           can't call for help;
##   LIGHTS  that area goes dark for 20 s: its guards see half as far (night vision on the feed);
##   CELLAR POWER (the kitchen feed, once): the fuse box cuts the cellar lamps;
##   OPEN HATCH (the kitchen feed): forces the vent hatch for Hedwig, if the servants haven't;
##   LOCKDOWN (the barracks feed): no reinforcements for 60 s.
## Every few minutes guards come up to check on the tower. Switch to Rudolph, Snorlax or Bruno and
## take them down quietly. If one reaches the control room the tower is lost and the screens go
## dark until you take it back (nothing fails for good).

const FEEDS := [
	{"id": "gate", "name": "MAIN GATE", "at": Vector3(-14, 8, 410), "look": Vector3(4, 0.5, 410), "c": Vector3(0, 0, 405), "r": 32.0},
	{"id": "bailey", "name": "OUTER BAILEY", "at": Vector3(-50, 9, 300), "look": Vector3(-22, 0.5, 334), "c": Vector3(-20, 0, 330), "r": 48.0},
	# on a pole in the market, looking back west at the barracks door and the road the squads march
	{"id": "barracks", "name": "BARRACKS", "at": Vector3(-95, 9, 345), "look": Vector3(-158, 0.5, 327), "c": Vector3(-135, 0, 327), "r": 44.0},
	{"id": "courtyard", "name": "COURTYARD", "at": Vector3(0, 11, 165), "look": Vector3(0, 1, 112), "c": Vector3(0, 0, 130), "r": 45.0},
	{"id": "ballroom", "name": "BALLROOM", "at": Vector3(45, 16, 88), "look": Vector3(0, 1, 40), "c": Vector3(0, 0, 40), "r": 62.0},
	{"id": "kitchen", "name": "KITCHEN WING", "at": Vector3(125.2, 6.2, 47.0), "look": Vector3(103, 0.8, 22), "c": Vector3(140, 0, 45), "r": 56.0},
	{"id": "gallery", "name": "NORTH GALLERY", "at": Vector3(62, 9, -28), "look": Vector3(0, 1, -60), "c": Vector3(-20, 0, -55), "r": 62.0},
	{"id": "tower", "name": "SENTRY TOWER", "at": Vector3(-208, 9, -80), "look": Vector3(-229, 2, -103), "c": Vector3(-226, 0, -100), "r": 32.0},
]
const THUMB := Vector2i(256, 144)
const LOOP_SECS := 40.0
const DARK_SECS := 20.0
const LOCK_SECS := 60.0
const TAG_SECS := 30.0  # a camera tag lasts this long, on every toy's screen
## The way up to the control room, for the guards who come to check on the tower.
const CHECK_ROUTE := [Vector3(-218.5, 0, -78), Vector3(-218.5, 0, -97), Vector3(-223.6, 0, -97.5), Vector3(-223.6, 0, -102.6),
	Vector3(-223.6, 7, -113.2), Vector3(-221.2, 7, -113.6), Vector3(-221.2, 14, -103.2), Vector3(-222.8, 14, -102.6),
	Vector3(-228.5, 14, -102.6), Vector3(-230.8, 14, -108.0), Vector3(-230.8, 14, -120.4), Vector3(-244.0, 14, -120.4)]

var ch  # chapter5.gd
var heist  # heist5.gd
var is_open := false
var live := 4  # the feed on the big screen
var big: Camera3D
var vps: Array = []  # a SubViewport per feed (its thumbnail)
var thumb_cams: Array = []
var thumb_t := 0.0
var thumb_next := -1  # the thumbnail being redrawn (its eye goes to the room culling first)
var thumb_step := 0
var boot := 0  # thumbnails still to fill quickly after opening
var looped := {}  # feed id -> seconds left
var dark := {}  # feed id -> seconds left
var dark_guards := {}  # feed id -> [[enemy, its old view_range]]
var dark_lights := {}  # feed id -> [lights switched off]
var locked := 0.0
var cds := {}  # action -> seconds before it can be used again
var hacks := 0  # how many hacks Rocket has pulled (the test counts them)
var tags := 0
var active := false  # the cams team is in the tower (from the split onwards)
var lost := false  # a checker reached the control room: the screens are dark
var check_t := 120.0  # until the next visit
var checkers: Array = []
var checks := 0
var opened_once := false
var ui_rects := []  # [Rect2, action] drawn this frame (the HUD asks us what a tap hit)
var marks_pos := []  # [Vector2 on screen, enemy] for tapping a guard
var noise_t := 0.0


func _init(chapter, h) -> void:
	ch = chapter
	heist = h


## The CCTV units themselves, on their poles and walls (before the palace's bits are baked).
func build() -> void:
	for d in FEEDS:
		var at: Vector3 = d["at"]
		var n: Vector3 = (d["look"] - at)
		n.y = 0.0
		n = n.normalized()
		var f := "bailey"
		heist._cctv(f, at, n)
		ch.life.bit(f, "cyl", at + Vector3(0, -0.5, 0) - n * 0.3, Color(0.3, 0.31, 0.33), Vector3(0.08, 1.0, 0.08))


func _ready() -> void:
	big = Camera3D.new()
	big.fov = 68.0
	big.far = 700.0
	add_child(big)
	for i in FEEDS.size():
		var vp := SubViewport.new()
		vp.size = THUMB
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.positional_shadow_atlas_size = 0
		vp.audio_listener_enable_3d = false
		add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 68.0
		cam.far = 400.0
		vp.add_child(cam)
		cam.position = FEEDS[i]["at"]
		cam.look_at_from_position(FEEDS[i]["at"], FEEDS[i]["look"])
		vps.append(vp)
		thumb_cams.append(cam)


# ---------- the team, the screen ----------

func rocket():
	return ch._toy("rocket")


## From the split: the cams team stays in the tower, awake, ready to defend it.
func start() -> void:
	active = true
	check_t = 120.0
	var spots := [[Vector3(-4.4, 0, 0.0), PI * 0.5], [Vector3(6.0, 0, 2.6), 0.0], [Vector3(-1.0, 0, -7.6), PI], [Vector3(9.6, 0, -4.0), -PI * 0.5]]
	var ids := ["rocket", "rudolph", "snorlax", "bruno"]
	for i in 4:
		var t = ch._toy(ids[i])
		t.global_position = heist.TOWER + Vector3(0, heist.TOP + 0.2, 0) + spots[i][0]
		t.velocity = Vector3.ZERO
		t.face_yaw = spots[i][1]
		t.model.rotation.y = t.face_yaw
		t.ai_post = null
		t.process_mode = Node.PROCESS_MODE_INHERIT


## The SCREENS button shows whenever you're on the cams team and the feed is shut, so there's
## always a way back to it: anyone in the team can press it.
func can_open() -> bool:
	var r = rocket()
	return active and not is_open and ch.stage == "infiltrate" and r != null and not r.is_down() and ch.main.player != null and ch.main.player.kit_id in heist.CAMS


## Rocket at the control room (on its floor, inside the walls).
func rocket_at_screens() -> bool:
	var r = rocket()
	var d: Vector3 = r.global_position - (heist.TOWER + Vector3(0, heist.TOP, 0))
	return absf(d.x) < heist.HALF and absf(d.z) < heist.HALF and d.y > -1.5 and d.y < 5.0


func button_label() -> String:
	return "SCREENS" if rocket_at_screens() else "ROCKET: BACK TO SCREENS"


func open() -> void:
	if is_open:
		return
	var r0 = rocket()
	if ch.main.player != r0:
		ch.main.switch_to(ch.main.toys.find(r0))  # the button takes you to Rocket first
	if not rocket_at_screens():
		ch.main.hud.show_banner("BACK TO THE SCREENS", "Walk Rocket up to the camera wall", 2.5)
		ch._refresh_objective()
		return  # the minimap route leads him back; the button opens them once he's there
	is_open = true
	opened_once = true
	var r = rocket()
	r.move_input = Vector2.ZERO
	r.velocity = Vector3.ZERO
	r.process_mode = Node.PROCESS_MODE_DISABLED
	_aim_big()
	big.make_current()
	ch.main.hud.mode = "cams"
	ch.main.hud.hint_t = 0.0  # the hint line would sit over the camera title
	ch.main.hud.release_all_touches()
	thumb_step = 0
	thumb_t = 0.0
	SFX.play("ui_select")
	boot = FEEDS.size()  # every thumbnail once, quickly, then slowly round


func close() -> void:
	if not is_open:
		return
	is_open = false
	var r = rocket()
	r.process_mode = Node.PROCESS_MODE_INHERIT
	ch.main.camera_rig.cam.make_current()
	ch.main.hud.mode = "action"
	ch.cull_eyes = []
	SFX.play("ui_select")


func set_live(i: int) -> void:
	if i == live or i < 0 or i >= FEEDS.size():
		return
	(vps[live] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE  # it leaves the big screen: freshen its thumbnail
	live = i
	_aim_big()
	noise_t = 0.25  # a burst of static while it switches
	SFX.play("ui_select")


func _aim_big() -> void:
	var d: Dictionary = FEEDS[live]
	big.look_at_from_position(d["at"], d["look"])


## Where the live camera is looking (guards spawn round it, like round the toy you're playing).
func eye_focus() -> Variant:
	if not is_open:
		return null
	return FEEDS[live]["c"]


# ---------- every frame ----------

func _process(delta: float) -> void:
	for k in cds.keys():
		cds[k] = maxf(cds[k] - delta, 0.0)
	for id in looped.keys():
		looped[id] -= delta
		if looped[id] <= 0.0:
			looped.erase(id)
			if active:
				ch.radio("ROCKET", "The loop on the %s has run out. They can see it again." % _feed(id)["name"].to_lower(), 2.5)
	for id in dark.keys():
		dark[id] -= delta
		if dark[id] <= 0.0:
			_lights_on(id)
	if locked > 0.0:
		locked -= delta
		if locked <= 0.0 and active:
			ch.radio("ROCKET", "The barracks doors have unlocked themselves. Annoying.", 2.5)
	noise_t = maxf(noise_t - delta, 0.0)
	if not active:
		return
	if is_open:
		# the switch away: another toy, another team, or the stage moved on
		if ch.main.player != rocket() or ch.stage != "infiltrate":
			close()
		else:
			_thumbs_tick(delta)
			var d: Dictionary = FEEDS[live]
			var sweep := sin(Time.get_ticks_msec() * 0.00035) * 0.18  # the camera pans slowly to and fro
			var to: Vector3 = d["look"] - d["at"]
			big.look_at_from_position(d["at"], d["at"] + to.rotated(Vector3.UP, sweep))
	if ch.stage == "infiltrate":
		_checks_tick(delta)


## One thumbnail at a time: first its camera's eye is added to the room culling (so the rooms it
## looks into are drawn), the next frame it is drawn once, the frame after the eye goes again.
func _thumbs_tick(delta: float) -> void:
	match thumb_step:
		0:
			thumb_t -= delta
			if thumb_t > 0.0:
				return
			thumb_t = 0.45 if boot <= 0 else 0.0
			boot -= 1
			thumb_next = (thumb_next + 1) % FEEDS.size()
			if thumb_next == live:
				thumb_next = (thumb_next + 1) % FEEDS.size()
			ch.cull_eyes = [FEEDS[thumb_next]["at"]]
			thumb_step = 1
		1:
			(vps[thumb_next] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
			thumb_step = 2
		2:
			ch.cull_eyes = []
			thumb_step = 0


func thumb(i: int) -> Texture2D:
	return (vps[i] as SubViewport).get_texture()


func _feed(id: String) -> Dictionary:
	for d in FEEDS:
		if d["id"] == id:
			return d
	return FEEDS[0]


func feed_at(p: Vector3) -> String:
	for d in FEEDS:
		var c: Vector3 = d["c"]
		if Vector2(p.x - c.x, p.z - c.z).length() < d["r"] and absf(p.y - c.y) < 30.0:
			return d["id"]
	return ""


## A guard here who spots you can't call for help: Goldhorn's office sees a loop.
func covered(p: Vector3) -> bool:
	var id := feed_at(p)
	return id != "" and looped.has(id) and not lost


# ---------- the hacks ----------

func actions() -> Array:
	var id: String = FEEDS[live]["id"]
	var out := [["tag", "TAG GUARDS"], ["loop", "LOOP FEED"], ["lights", "LIGHTS OUT"]]
	if id == "kitchen" and not ch.jobs.get("lamps", false):
		out.append(["power", "CELLAR POWER"])
	if id == "kitchen" and not ch.bell.hatch_open and not ch.jobs.get("vent_key", false):
		out.append(["hatch", "OPEN HATCH"])
	if id == "barracks":
		out.append(["lock", "LOCKDOWN"])
	return out


## Seconds left before an action can be used again on this feed (0 = ready), or -1 if it can't.
func wait_of(action: String) -> float:
	if lost:
		return -1.0
	var id: String = FEEDS[live]["id"]
	match action:
		"loop":
			if looped.has(id):
				return looped[id]
		"lights":
			if dark.has(id):
				return dark[id]
		"lock":
			if locked > 0.0:
				return locked
	return cds.get(action, 0.0)


func act(action: String) -> void:
	if wait_of(action) != 0.0:
		SFX.play("ui_back")
		return
	var d: Dictionary = FEEDS[live]
	var id: String = d["id"]
	hacks += 1
	SFX.play("ui_order")
	match action:
		"tag":
			var n := 0
			for e in guards_in_view():
				if not e.marked or e.mark_t > 0.0:
					if not e.marked:
						n += 1
					e.set_marked(true, TAG_SECS)  # a fresh tag on an old one tops it back up
			tags += n
			cds["tag"] = 3.0
			ch.radio("ROCKET", ["Nobody in shot to tag.", "Tagged him. Everyone can see him through the walls for thirty seconds.", "Tagged %d. Glowing like lanterns for thirty seconds, the lot of them." % n][mini(n, 2)], 3.0, true)
		"loop":
			looped[id] = LOOP_SECS
			cds["loop"] = 8.0
			ch.radio("ROCKET", "Looped the %s. Goldhorn's office sees an empty room for forty seconds. Nobody's sending help in there." % d["name"].to_lower(), 4.0, true)
		"lights":
			_lights_off(id)
			cds["lights"] = 10.0
			ch.radio("ROCKET", "Lights out in the %s. Twenty seconds. They can't see past their own noses." % d["name"].to_lower(), 3.5, true)
		"power":
			ch._do_lamps()
		"hatch":
			ch.bell.force_hatch()
		"lock":
			locked = LOCK_SECS
			cds["lock"] = 90.0
			ch.radio("ROCKET", "Barracks locked down. If anyone rings for help, nobody can get out to answer. One minute.", 4.0, true)
	ch._refresh_objective()


func guards_in_view() -> Array:
	var out: Array = []
	var d: Dictionary = FEEDS[live]
	for e in ch.get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive() or not (e is Node3D):
			continue
		var p: Vector3 = e.global_position + Vector3(0, 1.0, 0)
		if p.distance_to(d["at"]) > 90.0 or big.is_position_behind(p):
			continue
		var s: Vector2 = big.unproject_position(p)
		var vs: Vector2 = ch.get_viewport().get_visible_rect().size
		if s.x < 0 or s.y < 0 or s.x > vs.x or s.y > vs.y:
			continue
		out.append(e)
	return out


func tag_one(e) -> void:
	if lost or (e.marked and e.mark_t <= 0.0):
		return
	e.set_marked(true, TAG_SECS)
	tags += 1
	SFX.play("ui_order")
	ch.radio("ROCKET", "Tagged.", 1.2)


func _lights_off(id: String) -> void:
	var d := _feed(id)
	dark[id] = DARK_SECS
	var gs: Array = []
	for e in ch.get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and feed_at(e.global_position) == id:
			gs.append([e, e.view_range])
			e.view_range *= 0.5
	dark_guards[id] = gs
	var ls: Array = []
	for f in ch.floors:
		for l in ch.floors[f].find_children("*", "OmniLight3D", true, false):
			var lp: Vector3 = (l as Node3D).global_position
			if (l as Light3D).visible and Vector2(lp.x - d["c"].x, lp.z - d["c"].z).length() < d["r"]:
				(l as Light3D).visible = false
				ls.append(l)
	dark_lights[id] = ls


func _lights_on(id: String) -> void:
	dark.erase(id)
	for g in dark_guards.get(id, []):
		if is_instance_valid(g[0]):
			g[0].view_range = g[1]
	dark_guards.erase(id)
	for l in dark_lights.get(id, []):
		if is_instance_valid(l):
			(l as Light3D).visible = true
	dark_lights.erase(id)
	if active:
		ch.radio("ROCKET", "Lights are back on in the %s." % _feed(id)["name"].to_lower(), 2.0)


# ---------- the tower's defence ----------

func checking() -> bool:
	for e in checkers:
		if is_instance_valid(e) and e.is_alive():
			return true
	return false


func _checks_tick(delta: float) -> void:
	if checking():
		for e in checkers:
			if not is_instance_valid(e) or not e.is_alive() or e.patrol.is_empty():
				continue
			# stuck on a step or a bollard (and not stopped to look round): hop him on to the next point
			if e.unaware and e.wait_t <= 0.0:
				var moved: float = e.global_position.distance_to(e.get_meta("last_at", Vector3.ZERO))
				var st: float = e.get_meta("stuck", 0.0) + delta if moved < 0.05 * delta * 60.0 else 0.0
				e.set_meta("last_at", e.global_position)
				e.set_meta("stuck", st)
				if st > 2.5:
					e.set_meta("stuck", 0.0)
					var nxt: Vector3 = e.patrol[e.patrol_i]
					e.global_position = e.global_position.move_toward(nxt + Vector3(0, 0.3, 0), 1.2)
			# the last point is the camera wall: he's in, and the tower is lost
			if e.patrol_i == e.patrol.size() - 1 and e.global_position.distance_to(e.patrol[-1]) < 1.6:
				e.patrol = []
				e.post_yaw = PI * 0.5
				_lose_tower()
		return
	if lost:
		_retake()
		return
	check_t -= delta
	if check_t <= 0.0:
		send_check()


## Two guards walk up from the palace to check on the tower.
func send_check() -> void:
	checks += 1
	check_t = randf_range(170.0, 220.0)
	checkers.clear()
	for k in 2:
		var at: Vector3 = CHECK_ROUTE[0] + Vector3(k * 1.4, 0, k * 2.2)
		var e = ch._g("bailey", at, 1 if k == 0 else 0, PI, [])
		ch._named(e, "TOWER CHECK", Color(1.0, 0.75, 0.4))
		var pts: Array = []
		for p in CHECK_ROUTE:
			pts.append(p + Vector3(k * 0.6, 0, k * 0.8) if p.y < 1.0 else p)
		e.patrol = pts
		e.patrol_i = 0
		checkers.append(e)
	ch.main.hud.show_banner("VISITORS", "Guards are coming up to check on the tower", 3.0)
	ch.radio("DRAGON", "Two guards on the path to the sentry tower. Tower team: put them to bed before they reach the screens.", 4.5, true)
	if is_open:
		ch.radio("ROCKET", "Uh-oh. Company. Somebody else take them, I'm busy being a genius.", 3.0)
	ch._refresh_objective()


func _lose_tower() -> void:
	if lost:
		return
	lost = true
	heist.screens_on(false)
	ch.main.hud.show_banner("THE TOWER IS LOST", "Take the control room back", 3.0)
	ch.radio("ROCKET", "He's at the screens! He's switched them all off. Rude!", 3.0, true)
	ch._refresh_objective()


func _retake() -> void:
	lost = false
	heist.screens_on(true)
	ch.main.hud.show_banner("TOWER RETAKEN", "The cameras are back", 2.2)
	ch.radio("ROCKET", "And we're back. Every screen. Nobody touch my chair again.", 3.0, true)
	ch._refresh_objective()


## Where the minimap route leads: the nearest guard coming up, or back to the camera wall.
func goal() -> Variant:
	var p: Vector3 = ch.main.player.global_position
	var best = null
	for e in checkers:
		if is_instance_valid(e) and e.is_alive() and (best == null or p.distance_to(e.global_position) < p.distance_to(best)):
			best = e.global_position
	if best != null:
		return best
	if ch.main.player != rocket() or is_open:
		return null
	return heist.TOWER + Vector3(-4.8, heist.TOP, 0.0)


func status() -> String:
	if lost:
		return "The tower is lost: take the control room back"
	if checking():
		return "Guards are coming to check on the tower: take them down quietly"
	if not is_open and not rocket_at_screens():
		return "Rocket: back up to the camera wall in the control room (SCREENS)"
	if ch.bell.in_vents and not ch.bell.planted and not looped.has("ballroom"):
		return "Rocket: LOOP the BALLROOM camera so Hedwig can plant the bomb!"
	if not ch.killers._alive().is_empty() and not ch.killers.known:
		return "Rocket: a squad is out: watch the BARRACKS camera to spot it"
	if not ch.jobs.get("vent_key", false) and not ch.bell.hatch_open:
		return "Rocket: watch the screens · the KITCHEN camera can force Hedwig's vent hatch"
	return "Rocket: watch the screens · tag guards · loop feeds · lights out"


# ---------- drawing (the HUD calls this in cams mode) ----------

func draw(h, sz: Vector2) -> void:
	var u: float = h.u
	ui_rects.clear()
	marks_pos.clear()
	var d: Dictionary = FEEDS[live]
	if lost:
		h.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.03, 0.04))
		_static(h, Rect2(Vector2.ZERO, sz), 0.35)
		h._text(Vector2(0, sz.y * 0.44), "NO SIGNAL", int(48 * u), Color(0.9, 0.3, 0.3), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		h._text(Vector2(0, sz.y * 0.44 + 40 * u), "Someone's at the controls. Take the tower back.", int(18 * u), Color(0.8, 0.8, 0.85), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	else:
		if dark.has(d["id"]):
			h.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.15, 1.0, 0.35, 0.22))  # night vision
		# scanlines
		var step := 5.0 * u
		var y := 0.0
		while y < sz.y:
			h.draw_rect(Rect2(0, y, sz.x, 1.5 * u), Color(0, 0, 0, 0.12))
			y += step
		if noise_t > 0.0:
			_static(h, Rect2(Vector2.ZERO, sz), noise_t * 3.0)
		# the guards in shot: brackets round each, tap to tag
		for e in guards_in_view():
			var top: Vector2 = big.unproject_position(e.global_position + Vector3(0, 1.9, 0))
			var bot: Vector2 = big.unproject_position(e.global_position)
			var hh: float = maxf(bot.y - top.y, 14.0 * u)
			var w: float = hh * 0.7
			var r := Rect2(Vector2(bot.x - w * 0.5, top.y), Vector2(w, hh))
			var col := Color(1.0, 0.3, 0.25) if not e.unaware else (Color(1.0, 0.85, 0.3) if e.suspicion > 0.05 else Color(0.85, 0.95, 1.0))
			if e.marked:
				col = Color(0.45, 1.0, 0.6)
			_brackets(h, r, col, 2.0 * u)
			if e.marked:
				h._text(Vector2(r.position.x - 30 * u, r.position.y - 6 * u), "TAGGED", int(11 * u), col, HORIZONTAL_ALIGNMENT_CENTER, w + 60 * u)
			marks_pos.append([r.get_center(), e, maxf(w, 40.0 * u)])
	# top left: which camera, recording, the time
	var m: float = 22.0 * u
	var blink := int(Time.get_ticks_msec() / 600) % 2 == 0
	var title := "CAM %02d · %s" % [live + 1, d["name"]]
	var tr := Rect2(Vector2(sz.x * 0.5 - 200 * u, 122.0 * u), Vector2(400 * u, 34 * u))
	h._panel(tr, Color(0.02, 0.03, 0.05, 0.75), Color(0.4, 0.9, 1.0, 0.7), -1.0, 1.5)
	if blink:
		h.draw_circle(tr.position + Vector2(18 * u, 17 * u), 6 * u, Color(1.0, 0.2, 0.15))
	h._label(tr, title, int(17 * u), Color(0.85, 1.0, 1.0))
	var secs := int(Time.get_ticks_msec() / 1000) + 21 * 3600 + 14 * 60
	var tags_txt := ""
	if looped.has(d["id"]):
		tags_txt += "   LOOPED %ds" % int(ceil(looped[d["id"]]))
	if dark.has(d["id"]):
		tags_txt += "   NIGHT VISION %ds" % int(ceil(dark[d["id"]]))
	if locked > 0.0 and d["id"] == "barracks":
		tags_txt += "   LOCKED %ds" % int(ceil(locked))
	h._text(Vector2(tr.position.x, tr.end.y + 18 * u), "%02d:%02d:%02d%s" % [(secs / 3600) % 24, (secs / 60) % 60, secs % 60, tags_txt], int(14 * u), Color(0.75, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x)
	# a warning when someone is coming up the tower
	if checking() and blink:
		var wr := Rect2(Vector2(sz.x * 0.5 - 250 * u, tr.end.y + 30 * u), Vector2(500 * u, 34 * u))
		h._panel(wr, Color(0.5, 0.05, 0.05, 0.85), Color(1.0, 0.4, 0.35), -1.0, 2.0)
		h._label(wr, "VISITORS AT THE TOWER · switch to Rudolph, Snorlax or Bruno", int(13 * u), Color(1, 1, 1))
	# the thumbnails along the bottom
	var n := FEEDS.size()
	var gap := 6.0 * u
	var tw := minf((sz.x - 2.0 * m - gap * (n - 1)) / n, 150.0 * u)
	var th := tw * 9.0 / 16.0
	var x0 := sz.x * 0.5 - (tw * n + gap * (n - 1)) * 0.5
	var ty := sz.y - m - th - 14 * u
	for i in n:
		var r := Rect2(Vector2(x0 + i * (tw + gap), ty), Vector2(tw, th))
		if lost:
			h.draw_rect(r, Color(0.05, 0.05, 0.06))
			_static(h, r, 0.5)
		else:
			h.draw_texture_rect(thumb(i), r, false)
			if dark.has(FEEDS[i]["id"]):
				h.draw_rect(r, Color(0.0, 0.0, 0.05, 0.6))
		var on := i == live
		var warn: bool = FEEDS[i]["id"] == "tower" and checking() and blink
		h.draw_rect(r, Color(1.0, 0.3, 0.25) if warn else (Color(0.4, 0.95, 1.0) if on else Color(0.5, 0.6, 0.7, 0.7)), false, (3.0 if on or warn else 1.5) * u)
		var lab := "%d %s" % [i + 1, FEEDS[i]["name"]]
		if looped.has(FEEDS[i]["id"]):
			lab += " · LOOP"
		h.draw_rect(Rect2(r.position + Vector2(0, r.size.y), Vector2(r.size.x, 14 * u)), Color(0, 0, 0, 0.7))
		h._text(r.position + Vector2(0, r.size.y + 11 * u), lab, int(10 * u), Color(0.85, 1.0, 1.0) if on else Color(0.75, 0.8, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		ui_rects.append([r, "feed:%d" % i])
	# the hacks, down the right
	var bw := 190.0 * u
	var bh := 50.0 * u
	var by := sz.y * 0.33
	for a in actions():
		var wait := wait_of(a[0])
		var r2 := Rect2(Vector2(sz.x - m - bw, by), Vector2(bw, bh))
		var ready := wait == 0.0
		h._panel(r2, Color(0.05, 0.15, 0.2, 0.88) if ready else Color(0.05, 0.05, 0.08, 0.75), Color(0.4, 0.95, 1.0) if ready else Color(0.4, 0.45, 0.5), -1.0, 2.0)
		var txt: String = a[1] if ready else ("%s  %ds" % [a[1], int(ceil(wait))] if wait > 0.0 else a[1])
		h._label(r2, txt, int(16 * u), Color(0.9, 1.0, 1.0) if ready else Color(0.6, 0.65, 0.7))
		if not h.show_touch:
			var key: String = {"tag": "T", "loop": "L", "lights": "N", "power": "P", "lock": "P", "hatch": "P"}[a[0]]
			h._text(r2.position + Vector2(8 * u, 16 * u), key, int(11 * u), Color(0.6, 0.8, 0.9))
		ui_rects.append([r2, a[0]])
		by += bh + 10 * u
	# leave the screens (to play the toys in the tower)
	var xr := Rect2(Vector2(sz.x - m - bw, by + 10 * u), Vector2(bw, 44 * u))
	h._panel(xr, Color(0.15, 0.05, 0.05, 0.85), Color(1.0, 0.55, 0.5), -1.0, 2.0)
	h._label(xr, "LEAVE SCREENS" + ("" if h.show_touch else "  (C)"), int(15 * u), Color(1, 0.9, 0.9))
	ui_rects.append([xr, "close"])
	if not h.show_touch:
		h._text(Vector2(0, ty - 10 * u), "1-8 or ← → cameras · click a guard to tag him", int(13 * u), Color(0.7, 0.85, 0.95), HORIZONTAL_ALIGNMENT_CENTER, sz.x)


func _brackets(h, r: Rect2, col: Color, w: float) -> void:
	var k := minf(r.size.x, r.size.y) * 0.3
	for c in [[r.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 0), Vector2(0, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, -1)], [r.end, Vector2(-1, 0), Vector2(0, -1)]]:
		h.draw_line(c[0], c[0] + c[1] * k, col, w)
		h.draw_line(c[0], c[0] + c[2] * k, col, w)


func _static(h, r: Rect2, a: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_msec() / 50
	for i in 60:
		var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		h.draw_rect(Rect2(p, Vector2(rng.randf_range(10, 60), 2) * h.u), Color(1, 1, 1, a * rng.randf()))


## A tap on the screen (the HUD has already handled its own buttons). True if it was ours.
func tap(p: Vector2) -> bool:
	for ur in ui_rects:
		if (ur[0] as Rect2).grow(4 * ch.main.hud.u).has_point(p):
			var a: String = ur[1]
			if a.begins_with("feed:"):
				set_live(int(a.get_slice(":", 1)))
			elif a == "close":
				close()
			else:
				act(a)
			return true
	var best = null
	var bd := INF
	for mp in marks_pos:
		var dd: float = (mp[0] as Vector2).distance_to(p)
		if dd < mp[2] and dd < bd:
			bd = dd
			best = mp[1]
	if best != null:
		tag_one(best)
		return true
	return false


func key(k: int) -> bool:
	if k >= KEY_1 and k <= KEY_8:
		set_live(k - KEY_1)
	elif k == KEY_RIGHT or k == KEY_D:
		set_live((live + 1) % FEEDS.size())
	elif k == KEY_LEFT or k == KEY_A:
		set_live((live + FEEDS.size() - 1) % FEEDS.size())
	elif k == KEY_T:
		act("tag")
	elif k == KEY_L:
		act("loop")
	elif k == KEY_N:
		act("lights")
	elif k == KEY_P:
		for a in actions():
			if a[0] in ["power", "lock", "hatch"]:
				act(a[0])
				break
	elif k == KEY_C or k == KEY_ESCAPE:
		close()
	else:
		return false
	return true
