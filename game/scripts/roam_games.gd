extends Node3D
## Things to do in free roam between jobs: lantern runs, hide and seek, fishing, and favours for
## friends. All of it is data in roam_data.gd (RUNS, HIDES, FISH, FAVOURS); one game at a time.

const R := preload("res://scripts/roam_data.gd")

var ch  # roam.gd
var lesson  # lesson.gd
var race  # race.gd
var kind := ""  # "", "run", "hide", "fish"
var t := 0.0
# lantern run
var run: Array = []
var ring_i := 0
var rings: Array = []
var count := 0.0  # 3, 2, 1
# hide and seek
var hidden: Array = []  # {id, node, pos}
var host: Node3D
var giggle := 0.0
# fishing
var spot: Array = []
var step := ""  # "wait", "bite", "reel", "got"
var step_t := 0.0
var fish: Array = []
var needle := 0.0
var zone := 0.5
var hits := 0
var misses := 0
var float_mi: Node3D
var line_mi: MeshInstance3D
var stand := Vector3.ZERO


func _init(chapter) -> void:
	ch = chapter


func on() -> bool:
	return kind != ""


func start_race() -> void:
	kind = "race"
	race.start()
	ch._refresh_objective()


func start_beds() -> void:
	kind = "beds"
	ch.castle.beds.start()
	ch._refresh_objective()


func start_lesson(id: String) -> void:
	kind = "lesson"
	lesson.start(id)
	ch._refresh_objective()
	SFX.play("ui_order")


func build() -> void:
	lesson = load("res://scripts/lesson.gd").new(ch)
	add_child(lesson)
	race = load("res://scripts/race.gd").new(ch)
	add_child(race)
	if race.here(ch.kingdom()):
		race.build()
		var at: Vector3 = race.track["post"]
		_post(at, Color(1.0, 0.55, 0.8))
		ch._spot("race", ch.F, at + Vector3(0.6, 0, 1.2), "PAPILLON RACE", "Race: " + race.track["name"], "", 0.3,
			func() -> bool: return not ch.director.busy() and ch._near(at, 18.0), start_race, Color(1.0, 0.6, 0.85))
	var which: String = lesson.here(ch.kingdom())
	if which != "":
		var L: Dictionary = lesson.LESSONS[which]
		ch._spot("lesson", ch.F, L["spot"], "LEARN TO FIGHT" if which == "bruno" else "LEARN THEIR SWINGS", L["name"], "", 0.3,
			func() -> bool: return not ch.director.busy() and ch._near(L["spot"], 14.0), func() -> void: start_lesson(which), Color(0.7, 1.0, 0.75))
	for r in R.RUNS:
		_post(r[2], Color(1.0, 0.76, 0.36))
		var rid: String = r[0]
		ch._spot("run_" + rid, ch.F, r[2] + Vector3(0, 0, 1.2), str(r[1]).to_upper(), "Run: " + r[1], "", 0.3,
			func() -> bool: return not ch.director.busy() and ch._near(r[2], 16.0), func() -> void: start_run(rid), Color(1.0, 0.76, 0.4))
	host = ch.still_toy("flopsy", ch.floors[ch.F], R.HIDE_HOST, 0.4)
	ch._spot("hide", ch.F, R.HIDE_HOST + Vector3(0.6, 0, -1.0), "HIDE AND SEEK", "Play hide and seek", "", 0.3,
		func() -> bool: return not ch.director.busy() and ch._near(R.HIDE_HOST, 14.0), start_hide, Color(1.0, 0.7, 0.85))
	for f in R.FISH_SPOTS:
		var fid: String = f[0]
		ch._spot("fish_" + fid, ch.F, f[1], "FISH", "Cast a line", "", 0.3,
			func() -> bool: return not ch.director.busy() and ch._near(f[1], 14.0), func() -> void: start_fish(fid), Color(0.6, 0.85, 1.0))


## A signpost with a little lantern: where a run starts.
func _post(at: Vector3, col: Color) -> void:
	ch._own_model("signpost", at, 0.0, Color(0.62, 0.43, 0.27))
	ch._box(ch.F, Vector3(0.2, 0.26, 0.2), at + Vector3(0, 2.14, 0), ch._glow(col, 2.2), false)


# ---------- lantern runs ----------

static func run_length(r: Array) -> float:
	var n := 0.0
	var a := Vector2(r[2].x, r[2].z)
	for p in r[3]:
		n += a.distance_to(p)
		a = p
	return n


## Seconds for gold and silver: a clean line at a good pace.
static func run_times(r: Array) -> Array:
	var n := run_length(r)
	return [snappedf(n / 7.9 + 1.0, 0.5), snappedf(n / 6.6 + 2.0, 0.5)]


func start_run(id: String) -> void:
	for r in R.RUNS:
		if r[0] == id:
			run = r
	kind = "run"
	t = 0.0
	count = 3.0
	ring_i = 0
	for p in run[3]:
		var n := Node3D.new()
		ch.floors[ch.F].add_child(n)
		n.set_meta("keep", true)
		n.global_position = Vector3(p.x, 1.5, p.y)
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.35
		tm.outer_radius = 1.55
		tm.rings = 28
		tm.ring_segments = 8
		mi.mesh = tm
		mi.rotation.x = PI * 0.5
		n.add_child(mi)
		rings.append(n)
	# each ring faces the way you'll come
	for i in rings.size():
		var a: Vector3 = run[2] if i == 0 else rings[i - 1].global_position
		var d: Vector3 = rings[i].global_position - a
		rings[i].rotation.y = atan2(d.x, d.z)
	_light_rings()
	ch.main.player.global_position = run[2] + Vector3(-1.4, 0.1, 0.6)
	ch._refresh_objective()
	SFX.play("ui_order")


func _light_rings() -> void:
	for i in rings.size():
		var n: Node3D = rings[i]
		n.visible = i >= ring_i and i < ring_i + 3
		(n.get_child(0) as MeshInstance3D).material_override = Perf.glow(Color(1.0, 0.75, 0.3), 2.6) if i == ring_i else Perf.glow(Color(0.5, 0.42, 0.7), 0.7)


func _run_tick(delta: float) -> void:
	var p = ch.main.player
	if count > 0.0:
		var was := ceili(count)
		count -= delta
		p.velocity.x = 0.0
		p.velocity.z = 0.0
		if ceili(count) != was:
			SFX.play("ui_tap" if count > 0.0 else "horn_charge", -4.0)
		return
	t += delta
	var n: Node3D = rings[ring_i]
	n.rotation.z = sin(t * 3.0) * 0.1
	var d: Vector3 = p.global_position - n.global_position
	d.y = 0.0
	if d.length() < 2.3:
		SFX.play("perfect", -6.0, 0.02)
		FX.burst(n.global_position, "magic")
		ring_i += 1
		if ring_i >= rings.size():
			_run_done()
			return
		_light_rings()
		ch._refresh_objective()
	if t > 180.0:
		stop("The lanterns burned out")


func _run_done() -> void:
	var times := run_times(run)
	var medal := 0 if t <= times[0] else (1 if t <= times[1] else 2)
	var id := "run_" + str(run[0])
	var best := float(Stash.d["best"].get(id, 999.0))
	var pay := int(R.RUN_PAY[medal])
	if t < best:
		Stash.d["best"][id] = snappedf(t, 0.01)
		pay += 10
	Stash.add_gold(pay)
	SFX.play("victory", -4.0)
	ch.main.hud.show_banner(["GOLD LANTERN", "SILVER LANTERN", "BRONZE LANTERN"][medal], "%s · %.1f s%s · +%d gold" % [run[1], t, " · your best" if t < best else "", pay], 4.0)
	stop()


# ---------- hide and seek ----------

func start_hide() -> void:
	kind = "hide"
	t = R.HIDE_TIME
	giggle = 3.0
	var pool: Array = R.HIDERS.filter(func(id: String) -> bool:
		if not ch.main.ToyScript.KITS.has(id):
			return false
		for q in ch.main.toys:
			if q.kit_id == id:
				return false
		for f in R.FRIENDS:  # they're standing about in plain sight here
			if f[0] == id:
				return false
		return true)
	pool.shuffle()
	var places: Array = R.HIDES.duplicate()
	places.shuffle()
	for i in mini(5, pool.size()):
		var n: Node3D = ch.still_toy(pool[i], ch.floors[ch.F], places[i][0], places[i][1])
		hidden.append({"id": pool[i], "node": n, "pos": places[i][0]})
	ch.radio("FLOPSY", "Eight, nine, TEN! They're hiding all over the village. Go go go!", 4.0, true)
	SFX.play("horn_charge", -8.0)
	ch._refresh_objective()


func _hide_tick(delta: float) -> void:
	t -= delta
	var p = ch.main.player
	giggle -= delta
	var near = null
	var nd := INF
	for h in hidden.duplicate():
		var d: float = (h["pos"] - p.global_position).length()
		if d < nd:
			nd = d
			near = h
		if d < 2.6:
			var who: String = ch.main.ToyScript.KITS[h["id"]]["name"]
			hidden.erase(h)
			FX.burst(h["pos"] + Vector3(0, 0.9, 0), "magic", true)
			SFX.play("levelup", -8.0, 0.05)
			MFX.label(h["pos"] + Vector3(0, 1.8, 0), "FOUND %s!" % who.to_upper(), Color(1.0, 0.8, 0.9), 54)
			var n: Node3D = h["node"]
			var tw := n.create_tween()
			tw.tween_property(n, "position:y", 0.9, 0.22).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN)
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.5)
			tw.tween_callback(n.queue_free)
			ch._refresh_objective()
	if hidden.is_empty():
		var best := float(Stash.d["best"].get("hide", 0.0))
		Stash.d["best"]["hide"] = maxf(best, snappedf(t, 0.1))
		var pay := R.HIDE_PAY + int(t / 4.0)
		Stash.add_gold(pay)
		SFX.play("victory", -4.0)
		ch.main.hud.show_banner("FOUND EVERYONE", "%d seconds to spare · +%d gold" % [int(t), pay], 3.5)
		stop()
		return
	if near != null and giggle <= 0.0:  # a giggle from the nearest one, louder as you close in
		giggle = clampf(nd * 0.12, 0.9, 5.0)
		SFX.at("poof", near["pos"], 2.0, 0.3, true)
		if nd < 22.0:
			FX.puff(near["pos"] + Vector3(0, 1.3, 0), Color(1.0, 0.75, 0.9), 6, 0.05)
	if t <= 0.0:
		ch.radio("FLOPSY", "Time! They're all giggling at you. Another go?", 3.5, true)
		stop()


## How warm you are: 0 cold, 1 on top of someone.
func warmth() -> float:
	var nd := INF
	for h in hidden:
		nd = minf(nd, (h["pos"] - ch.main.player.global_position).length())
	return clampf(1.0 - nd / 45.0, 0.0, 1.0)


# ---------- fishing ----------

func start_fish(id: String) -> void:
	for f in R.FISH_SPOTS:
		if f[0] == id:
			spot = f
	kind = "fish"
	var p = ch.main.player
	stand = spot[1] + Vector3(0, 0.1, 0)
	p.global_position = stand
	var d: Vector3 = spot[2] - spot[1]
	p.face_yaw = atan2(-d.x, -d.z)
	ch.main.camera_rig.yaw = p.face_yaw
	float_mi = Node3D.new()
	ch.floors[ch.F].add_child(float_mi)
	float_mi.set_meta("keep", true)
	Plush.blob(float_mi, Perf.mat(Color(0.95, 0.25, 0.25)), Vector3(0, 0.06, 0), Vector3(0.16, 0.13, 0.16), 10)
	Plush.blob(float_mi, Perf.mat(Color(1, 1, 1)), Vector3(0, 0.0, 0), Vector3(0.15, 0.12, 0.15), 10)
	float_mi.global_position = spot[2]
	line_mi = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.006
	cy.bottom_radius = 0.006
	cy.height = 1.0
	cy.radial_segments = 4
	line_mi.mesh = cy
	line_mi.material_override = Perf.mat(Color(0.9, 0.9, 0.95))
	ch.floors[ch.F].add_child(line_mi)
	SFX.play("throw", -6.0)
	_fish_step("wait")
	ch._refresh_objective()


func _fish_step(s: String) -> void:
	step = s
	step_t = 0.0
	match s:
		"wait":
			t = randf_range(1.6, 4.5) * (0.5 if ch.sky.raining() else 1.0)  # they bite sooner in the rain
			fish = _pick_fish()
			hits = 0
			misses = 0
		"bite":
			SFX.play("pick", 0.0)
			FX.puff(spot[2], Color(0.8, 0.9, 1.0), 12, 0.05)
		"reel":
			needle = 0.0
			zone = randf_range(0.25, 0.75)


func _pick_fish() -> Array:
	var bag: Array = []
	var total := 0
	for f in R.FISH:
		if (f[5] == "" or f[5] == spot[0]) and (not f[6] or ch.day.is_night()):
			bag.append(f)
			total += int(f[4])
	var r := randi() % total
	for f in bag:
		r -= int(f[4])
		if r < 0:
			return f
	return bag[0]


func _fish_tick(delta: float) -> void:
	var p = ch.main.player
	step_t += delta
	if p.move_input.length() > 0.5 and step_t > 0.4 and step != "reel":
		stop()
		return
	p.velocity.x = 0.0
	p.velocity.z = 0.0
	var bob := sin(step_t * 2.4) * 0.02
	if step == "bite":
		bob = -0.12 + sin(step_t * 30.0) * 0.04
	elif step == "reel":
		bob = sin(step_t * 14.0) * 0.05
	float_mi.global_position = spot[2] + Vector3(0, bob, 0)
	var a: Vector3 = p.global_position + Vector3(0, 1.3, 0) + p._forward() * 0.7
	var b := float_mi.global_position
	line_mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled_local(Vector3(1, a.distance_to(b), 1)), (a + b) * 0.5)
	match step:
		"wait":
			if step_t > t:
				_fish_step("bite")
		"bite":
			if step_t > 1.1:
				ch.pop("It got away", Color(0.8, 0.85, 1.0))
				_fish_step("wait")
		"reel":
			needle = 0.5 + 0.5 * sin(step_t * 2.6 * float(fish[7]) - PI * 0.5)
		"got":
			if step_t > 1.4:
				_fish_step("wait")


## The needle's green zone gets smaller with each hit.
func zone_w() -> float:
	return 0.3 - hits * 0.06


func tap() -> void:
	match step:
		"wait":
			if step_t > 0.5:
				SFX.play("ui_back", -8.0)
				ch.pop("Too soon", Color(0.8, 0.85, 1.0))
				_fish_step("wait")
		"bite":
			_fish_step("reel")
			SFX.play("ui_order", -4.0)
		"reel":
			if absf(needle - zone) <= zone_w() * 0.5:
				hits += 1
				SFX.play("perfect", -8.0, 0.05)
				if hits >= 3:
					_landed()
				else:
					zone = randf_range(0.2, 0.8)
			else:
				misses += 1
				SFX.play("ui_back", -4.0)
				if misses >= 3:
					ch.pop("It got away", Color(0.8, 0.85, 1.0))
					_fish_step("wait")


func _landed() -> void:
	var first := Stash.get_n("caught", fish[0]) == 0
	Stash.add("caught", fish[0], 1)
	Stash.add("fish", fish[0], 1)
	var pay := int(fish[3]) + (10 if first else 0)
	Stash.add_gold(pay)
	SFX.play("coin")
	FX.burst(spot[2] + Vector3(0, 0.4, 0), "ice")
	ch.main.hud.show_banner(str(fish[1]).to_upper(), ("New in your album · " if first else "") + "+%d gold" % pay, 1.8)
	_fish_step("got")


# ---------- favours ----------

## The favour this friend wants now, or [].
static func favour(id: String) -> Array:
	var list: Array = R.FAVOURS.get(id, [])
	var n := Stash.get_n("hearts", id)
	return list[n] if n < 2 and not list.is_empty() else []


static func can_do(f: Array) -> bool:
	for bag in f[1]:
		for k in f[1][bag]:
			if Stash.get_n(bag, k) < int(f[1][bag][k]):
				return false
	return true


## Hand it over: what they say, or "" if you haven't got it.
func do_favour(id: String) -> String:
	var f := favour(id)
	if f.is_empty() or not can_do(f):
		return ""
	for bag in f[1]:
		for k in f[1][bag]:
			Stash.add(bag, k, -int(f[1][bag][k]))
	Stash.add("hearts", id, 1)
	Stash.add_gold(int(f[2]))
	SFX.play("levelup", -6.0)
	var at: Vector3 = ch.friends[id]["node"].global_position
	MFX.stars(at + Vector3(0, 1.4, 0), Color(1.0, 0.5, 0.65), 14)
	var who: String = ch.main.ToyScript.KITS[id]["name"]
	var sub := "+%d gold" % int(f[2])
	if Stash.get_n("hearts", id) == 2:
		var gift: String = R.FAVOURS[id][2]
		Stash.add("owned", gift, 1)
		sub += " · a gift for your room: %s" % str(R.furniture(gift)["name"]).to_lower()
	ch.main.hud.show_banner("%s %s" % [who.to_upper(), "IS A TRUE FRIEND" if Stash.get_n("hearts", id) == 2 else "LIKES YOU"], sub, 3.4)
	Stash.save()
	return f[3]


# ---------- shared ----------

func tick(delta: float) -> void:
	if host:
		host.visible = kind != "hide" and not ch.in_room and not ch.in_castle
	match kind:
		"run":
			_run_tick(delta)
		"hide":
			_hide_tick(delta)
		"fish":
			_fish_tick(delta)
		"lesson":
			lesson.tick(delta)
		"race":
			race.tick(delta)
		"beds":
			pass  # manor.gd keeps the beds flying, ridden or not


func stop(why := "") -> void:
	var was := kind
	kind = ""
	if was == "lesson":
		lesson.stop()
	elif was == "race":
		race.stop()
	elif was == "beds":
		ch.castle.beds.stop()
	for n in rings:
		(n as Node).queue_free()
	rings.clear()
	for h in hidden:
		(h["node"] as Node).queue_free()
	hidden.clear()
	for n in [float_mi, line_mi]:
		if n:
			n.queue_free()
	float_mi = null
	line_mi = null
	if why != "":
		ch.main.hud.show_banner("ANOTHER TIME", why, 2.0)
	ch._rearm_soon({"run": "run_" + (str(run[0]) if not run.is_empty() else ""), "hide": "hide", "lesson": "lesson", "race": "race", "beds": "m_ride", "fish": "fish_" + (str(spot[0]) if not spot.is_empty() else "")}.get(was, ""), 0.6)
	Stash.save()
	ch._refresh_objective()


func objective() -> String:
	match kind:
		"run":
			return "%s · ring %d of %d" % [run[1], mini(ring_i + 1, rings.size()), rings.size()]
		"hide":
			return "Hide and seek · %d still hiding" % hidden.size()
		"fish":
			return "Fishing · walk away to stop"
		"lesson":
			return lesson.objective()
		"race":
			return race.objective()
		"beds":
			return ch.castle.beds.objective()
	return ""


func goal() -> Variant:
	if kind == "race":
		return race.goal()
	return rings[ring_i].global_position if kind == "run" and ring_i < rings.size() else null


## hud.gd asks here first about every finger that goes down (it owns the touches).
func touched(p: Vector2) -> bool:
	var sz := get_viewport().get_visible_rect().size
	if kind == "race":
		return race.touched(p, sz)
	if kind == "beds":
		return ch.castle.beds.touched(p, sz)
	if kind != "fish" or p.x < sz.x * 0.4 or p.y < sz.y * 0.2:
		return false
	tap()
	return true


func _input(e: InputEvent) -> void:
	if kind == "race" and not ch.main.hud.menu_open and not get_tree().paused and e is InputEventKey and e.pressed and not e.echo:
		if race.key(e.physical_keycode):
			get_viewport().set_input_as_handled()
		return
	if kind == "beds" and not ch.main.hud.menu_open and not get_tree().paused and e is InputEventKey and e.pressed and not e.echo:
		if ch.castle.beds.key(e.physical_keycode):
			get_viewport().set_input_as_handled()
		return
	if kind != "fish" or ch.main.hud.menu_open or get_tree().paused:
		return
	var hit := false
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		hit = true
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_SPACE, KEY_J]:
		hit = true
	if hit:
		tap()
		get_viewport().set_input_as_handled()


func draw(hud, sz: Vector2) -> void:
	var u: float = hud.u
	match kind:
		"race":
			race.draw(hud, sz)
		"beds":
			ch.castle.beds.draw(hud, sz)
		"run":
			if count > 0.0:
				hud._text(Vector2(0, sz.y * 0.42), str(ceili(count)), int(90 * u), hud.GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			else:
				var times := run_times(run)
				var col := Color(1.0, 0.85, 0.4) if t <= times[0] else (Color(0.85, 0.9, 1.0) if t <= times[1] else Color(0.85, 0.6, 0.4))
				hud._text(Vector2(0, sz.y * 0.3), "%.1f" % t, int(38 * u), col, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
				hud._text(Vector2(0, sz.y * 0.3 + 22 * u), "gold %.1f · silver %.1f" % times, int(14 * u), hud.SUB, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		"hide":
			var w := 260 * u
			var r := Rect2(Vector2(sz.x * 0.5 - w * 0.5, sz.y * 0.27), Vector2(w, 12 * u))
			var k := warmth()
			hud._bar(r, k, Color(0.4, 0.65, 1.0).lerp(Color(1.0, 0.4, 0.3), k))
			hud._text(Vector2(0, r.position.y + 34 * u), "%s · %d s" % ["COLD" if k < 0.4 else ("WARM" if k < 0.7 else ("HOT!" if k < 0.88 else "BOILING!")), int(t)], int(17 * u), hud.TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		"fish":
			var mid := Vector2(sz.x * 0.5, sz.y * 0.4)
			if step == "wait":
				hud._text(Vector2(0, mid.y), "Wait for it" + ".".repeat(1 + int(step_t * 2.0) % 3), int(19 * u), hud.SUB, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			elif step == "bite":
				hud._text(Vector2(0, mid.y), "A BITE! TAP!", int(38 * u), hud.GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
			elif step == "reel":
				var w := 420 * u
				var bar := Rect2(mid - Vector2(w * 0.5, 0), Vector2(w, 26 * u))
				hud._panel(bar.grow(7 * u), Color(hud.PANEL, 0.9), hud.EDGE)
				hud.draw_rect(bar, Color(0.2, 0.25, 0.4))
				hud.draw_rect(Rect2(bar.position + Vector2((zone - zone_w() * 0.5) * w, 0), Vector2(zone_w() * w, bar.size.y)), Color(0.4, 0.85, 0.5))
				var x := bar.position.x + needle * w
				hud.draw_rect(Rect2(Vector2(x - 3 * u, bar.position.y - 7 * u), Vector2(6 * u, bar.size.y + 14 * u)), Color.WHITE)
				hud._text(Vector2(0, bar.position.y - 20 * u), "Tap in the green", int(17 * u), hud.TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
				for i in 3:
					hud.draw_circle(Vector2(sz.x * 0.5 + (i - 1) * 26 * u, bar.end.y + 26 * u), 8 * u, Color(0.4, 0.85, 0.5) if i < hits else Color(0.3, 0.3, 0.42))


## A little drawn fish for the album.
static func draw_fish(ci: CanvasItem, f: Array, c: Vector2, r: float, known: bool) -> void:
	var col: Color = f[2] if known else Color(0.25, 0.2, 0.33)
	if f[0] == "sock":
		ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.8), c + Vector2(-r * 0.3, r * 0.4), c + Vector2(r * 0.6, r * 0.5)]), col, r * 0.62, true)
		ci.draw_line(c + Vector2(-r * 0.62, -r * 0.72), c + Vector2(r * 0.02, -r * 0.72), col.lightened(0.5), r * 0.22)
		return
	if f[0] == "cogcrab":  # a clockwork crab: a cog with claws
		for k in 8:
			ci.draw_circle(c + Vector2.from_angle(k * TAU / 8.0) * r * 0.62, r * 0.17, col.darkened(0.15))
		ci.draw_circle(c, r * 0.62, col)
		for s in [-1.0, 1.0]:
			ci.draw_arc(c + Vector2(s * r * 0.85, -r * 0.5), r * 0.26, 0.4, 5.4, 10, col, r * 0.14, true)
			if known:
				ci.draw_circle(c + Vector2(s * r * 0.22, -r * 0.12), r * 0.11, Color(0.1, 0.08, 0.12))
		return
	if f[0] == "starfish":
		var star := PackedVector2Array()
		for k in 10:
			star.append(c + Vector2.from_angle(-PI * 0.5 + k * TAU / 10.0) * r * (0.95 if k % 2 == 0 else 0.42))
		ci.draw_colored_polygon(star, col)
		if known:
			for s in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(s * r * 0.16, -r * 0.08), r * 0.08, Color(0.1, 0.08, 0.12))
		return
	if f[0] == "moonjelly":
		for k in 4:
			var x := (k - 1.5) * r * 0.32
			ci.draw_polyline(PackedVector2Array([c + Vector2(x, 0), c + Vector2(x + r * 0.12, r * 0.35), c + Vector2(x - r * 0.06, r * 0.65), c + Vector2(x + r * 0.08, r * 0.95)]), col.darkened(0.2), r * 0.1, true)
		var bell := PackedVector2Array()
		for k in 13:
			bell.append(c + Vector2(cos(PI + k * PI / 12.0) * r * 0.75, sin(PI + k * PI / 12.0) * r * 0.75 + r * 0.08))
		ci.draw_colored_polygon(bell, col)
		if known:
			for s in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(s * r * 0.22, -r * 0.18), r * 0.09, Color(0.1, 0.08, 0.12))
		return
	if f[0] == "frog":
		ci.draw_circle(c + Vector2(0, r * 0.15), r * 0.7, col)
		for s in [-1.0, 1.0]:
			ci.draw_circle(c + Vector2(s * r * 0.4, -r * 0.5), r * 0.28, col)
			ci.draw_circle(c + Vector2(s * r * 0.4, -r * 0.52), r * 0.13, Color(0.1, 0.08, 0.12) if known else col)
		return
	var long: float = 1.5 if f[0] == "eel" else 1.0
	var pts := PackedVector2Array()
	for k in 20:
		var a := k * TAU / 20.0
		pts.append(c + Vector2(cos(a) * r * 0.85 * long, sin(a) * r * (0.26 if f[0] == "eel" else 0.48)))
	ci.draw_colored_polygon(pts, col)
	var tail := c + Vector2(r * 0.75 * long, 0)
	ci.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(r * 0.5, -r * 0.4), tail + Vector2(r * 0.5, r * 0.4)]), col.darkened(0.15))
	if f[0] == "crownfish" and known:
		var h := c + Vector2(-r * 0.35, -r * 0.42)
		ci.draw_colored_polygon(PackedVector2Array([h + Vector2(-r * 0.26, 0), h + Vector2(-r * 0.3, -r * 0.34), h + Vector2(-r * 0.1, -r * 0.16), h + Vector2(0, -r * 0.4), h + Vector2(r * 0.1, -r * 0.16), h + Vector2(r * 0.3, -r * 0.34), h + Vector2(r * 0.26, 0)]), Color(1.0, 0.8, 0.3))
	if known:
		ci.draw_circle(c + Vector2(-r * 0.5 * long, -r * 0.1), r * 0.1, Color(0.1, 0.08, 0.12))
		for k in 3:
			ci.draw_arc(c + Vector2((k - 0.6) * r * 0.3, 0), r * 0.2, -PI * 0.4, PI * 0.4, 6, col.lightened(0.35), r * 0.06)
