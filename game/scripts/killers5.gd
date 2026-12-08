extends Node
## Chapter 5: the KILLERS (design/chapter5-rework.md, part 2, team D). Ellen, William, Chockles
## and Flopsy, the squad's hardest hitters, work outside the palace: no reinforcements get through.
##
## Every so often a squad of guards marches out of the barracks, through the market and the inner
## gate, up the courtyard to the hall. The Killers ambush it on the way: short, sharp fights rather
## than one long brawl. A squad that reaches the hall raises the ALARM level, and more guards turn
## up inside (harder for the servants and Hedwig). Stop three squads and the road is cut.
##
## Help from the others: the PATROL ROUTE intel (servants) marks the best ambush spots; watching the
## BARRACKS camera when a squad sets out spots it for everyone (cams); LOCKDOWN keeps the barracks
## shut; the GUARDS' TEA (Haneda) makes squads come out slower.

const START := Vector3(-110, 0, 322)  # the market, by the parked cars
# out of the middle barracks block's door (x -170, z 330), not out of its wall
const ROUTE := [Vector3(-166, 0, 329), Vector3(-150, 0, 326), Vector3(-90, 0, 330), Vector3(-40, 0, 306), Vector3(0, 0, 272),
	Vector3(0, 0, 230), Vector3(0, 0, 180), Vector3(0, 0, 124)]
const AMBUSH := [Vector3(-90, 0, 330), Vector3(0, 0, 230)]
const NEED := 3  # squads stopped to cut the road
const SQUAD := 4

var ch
var squad: Array = []
var known := false  # this squad has been seen (by the cams, or by a Killer up close)
var next_t := 45.0
var stopped := 0
var reached := 0
var alarm := 0  # 0..3
var active := false
var cut := false
var marks: Array = []  # the ambush labels


func _init(chapter) -> void:
	ch = chapter


func build() -> void:
	for p in AMBUSH:
		var l := Label3D.new()
		l.text = "◆ AMBUSH"
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 56
		l.outline_size = 12
		l.outline_modulate = Color(0.05, 0.02, 0.02)
		l.modulate = Color(1.0, 0.45, 0.35)
		l.pixel_size = 0.006
		ch.floors["bailey"].add_child(l)
		l.global_position = p + Vector3(0, 3.2, 0)
		l.visible = false
		marks.append(l)


func start() -> void:
	active = true
	next_t = 45.0
	var k := 0
	for id in ["ellen", "william", "chockles", "flopsy"]:
		var t = ch._toy(id)
		t.reparent(ch.floors["bailey"])
		t.global_position = START + Vector3((k - 1.5) * 1.4, 0.2, 0)
		t.velocity = Vector3.ZERO
		t.face_yaw = PI * 0.5
		t.ai_post = null
		t.process_mode = Node.PROCESS_MODE_INHERIT
		k += 1


func _process(delta: float) -> void:
	if not active or ch.stage != "infiltrate":
		return
	for l in marks:
		(l as Label3D).visible = ch.jobs.get("route", false) and not cut
	var alive := _alive()
	if not squad.is_empty() and alive.is_empty():
		_stopped()
	if alive.is_empty():
		if cut:
			return
		if ch.cams.locked > 0.0:
			return  # the barracks are locked down
		next_t -= delta
		if next_t <= 0.0:
			_send()
		return
	# seen: by the barracks camera, or by any Killer within 35 m
	if not known:
		# on Rocket's big screen, whichever camera it is (the barracks one watches their whole road)
		var seen: bool = ch.cams.is_open and not ch.cams.lost and ch.cams.guards_in_view().has(alive[0])
		for id in ["ellen", "william", "chockles", "flopsy"]:
			if ch._toy(id).global_position.distance_to(alive[0].global_position) < 35.0:
				seen = true
		if seen:
			known = true
			for e in alive:
				e.set_marked(true, ch.cams.TAG_SECS)
			ch.radio("ROCKET" if ch.cams.is_open else "WILLIAM", "Squad out of the barracks, heading for the market. Tagged for thirty seconds. Killers, they're yours.", 3.5, true)
	for e in alive:
		_unstick(e, delta)
		# at the hall doors: through, and the alarm goes up
		if e.unaware and e.global_position.distance_to(ROUTE[-1]) < 3.0:
			_reached()
			return


func _alive() -> Array:
	return squad.filter(func(e): return is_instance_valid(e) and e.is_alive())


func _send() -> void:
	squad.clear()
	known = false
	for i in SQUAD:
		var at: Vector3 = ROUTE[0] + Vector3((i % 2) * 1.4, 0, (i / 2) * 1.6)
		var e = ch._g("bailey", at, 1 if i == 0 else 0, PI * 0.5, [])
		var pts: Array = []
		for p in ROUTE:
			pts.append(p + Vector3((i % 2) * 1.4 - 0.7, 0, (i / 2) * 1.6 - 0.8))
		e.patrol = pts
		e.patrol_i = 1
		e.speed *= 1.8  # marching, not strolling
		e.set_meta("squad", true)
		e.died.connect(func(_e): _on_down())
		squad.append(e)
	ch._named(squad[0], "SQUAD SERGEANT", Color(1.0, 0.6, 0.45))
	ch.main.hud.show_banner("REINFORCEMENTS", "A squad has left the barracks", 2.5)
	if ch.jobs.get("route", false):
		ch.radio("DRAGON", "Squad on the move. Same road as the sergeant said: market, inner gate, courtyard. Killers, to the ambush marks.", 4.0, true)


func _on_down() -> void:
	ch._refresh_objective()


## A squad member stuck against a parked car or a stall: walk him round it.
func _unstick(e, delta: float) -> void:
	if not e.unaware or e.patrol.is_empty() or e.wait_t > 0.0:
		return
	var moved: float = e.global_position.distance_to(e.get_meta("last_at", Vector3.ZERO))
	var st: float = e.get_meta("stuck", 0.0) + delta if moved < 0.05 * delta * 60.0 else 0.0
	e.set_meta("last_at", e.global_position)
	e.set_meta("stuck", st)
	if st > 2.5:
		e.set_meta("stuck", 0.0)
		e.global_position = e.global_position.move_toward(e.patrol[e.patrol_i] + Vector3(0, 0.3, 0), 2.0)


func _stopped() -> void:
	stopped += 1
	squad.clear()
	next_t = 75.0 * (1.6 if ch.jobs.get("tea", false) else 1.0)
	if stopped >= NEED:
		cut = true
		ch.jobs["killers_done"] = true
		ch.main.hud.show_banner("THE ROAD IS CUT", "No more help is coming from the barracks", 3.0)
		ch.radio("ELLEN", "That's the last of them. Nobody's getting past us tonight.", 3.0, true)
		ch._check_finale()
	else:
		ch.main.hud.show_banner("SQUAD STOPPED", "%d of %d" % [stopped, NEED], 2.0)
		ch.radio(["CHOCKLES", "FLOPSY", "WILLIAM"][stopped % 3], ["Into the bushes with you. Nighty night.", "Over the wall they go! Gently! Mostly!", "The shadows will keep them. Quietly."][stopped % 3], 3.0)
	ch._refresh_objective()


func _reached() -> void:
	reached += 1
	for e in _alive():
		e.queue_free()  # they've gone in to join the hall guard
	squad.clear()
	alarm = mini(alarm + 1, 3)
	next_t = 75.0 * (1.6 if ch.jobs.get("tea", false) else 1.0)
	ch.main.hud.show_banner("ALARM LEVEL %d" % alarm, "A squad got through: more guards inside the palace", 3.0)
	ch.radio("DRAGON", "A squad reached the hall. They're nervous now: more guards inside. Killers, the next one doesn't get through.", 4.0, true)
	# more guards inside: by the dais, the kitchen door and the study door
	var spots := [Vector3(-12, 0, -2), Vector3(52, 0, 44), Vector3(-52, 0, 36), Vector3(14, 0, 70), Vector3(157, 0, 64), Vector3(-140, 0, 44)]
	for i in 2:
		var at: Vector3 = spots[(alarm * 2 + i) % spots.size()]
		ch._g("hall", at, 0, randf() * TAU, [Vector2(at.x - 6, at.z), Vector2(at.x + 6, at.z)])
	ch._refresh_objective()


func status() -> String:
	if cut:
		return "The road is cut ✓"
	var alive := _alive()
	if not alive.is_empty():
		return "Ambush the squad before it reaches the hall! (%d left · %d/%d stopped)" % [alive.size(), stopped, NEED]
	var tip := " · ask the cams to watch the BARRACKS" if not ch.jobs.get("route", false) else " · wait at the ambush marks"
	return "Stop the barracks squads (%d/%d)%s" % [stopped, NEED, tip]


func goal() -> Variant:
	var alive := _alive()
	if not alive.is_empty() and (known or ch.jobs.get("route", false)):
		var p: Vector3 = ch.main.player.global_position
		alive.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p))
		return alive[0].global_position
	if ch.jobs.get("route", false) and not cut:
		return AMBUSH[0]
	return null


## The alarm level, small, top right under the menu (shown to every team).
func draw_hud(h, sz: Vector2) -> void:
	var u: float = h.u
	var r := Rect2(Vector2(sz.x - 28 * u - 210 * u, maxf(sz.y * 0.36 - 34 * u, h.right_top() + 6 * u)), Vector2(210 * u, 26 * u))
	h._panel(r, Color(0.04, 0.04, 0.08, 0.72), Color(1.0, 0.45, 0.35, 0.5 + 0.15 * alarm), 10 * u, 1.2)
	h._text(r.position + Vector2(10 * u, 18 * u), "ALARM", int(12 * u), Color(1.0, 0.7, 0.6))
	for i in 3:
		var c := r.position + Vector2(80 * u + i * 26 * u, 6 * u)
		h.draw_rect(Rect2(c, Vector2(18 * u, 14 * u)), Color(1.0, 0.3, 0.25) if i < alarm else Color(0.3, 0.3, 0.35))
