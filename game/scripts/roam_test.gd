extends RefCounted
## The free-roam bot (SOFO_LEVEL=glenwood SOFO_CHTEST=<folder>): picks, brews, drinks, travels,
## swaps the squad, plays one job of each kind, loses one, decorates, and checks the save file.
## Prints ROAM ok / ROAM FAIL lines; a window also gets pictures.

const R := preload("res://scripts/roam_data.gd")
const Missions := preload("res://scripts/missions.gd")

var ch
var fails := 0
var checks := 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("ROAM ", "ok   " if cond else "FAIL ", what)


func run(chapter, folder: String) -> void:
	ch = chapter
	if OS.get_environment("SOFO_AREASHOTS") != "":
		await _shots(folder)
		ch.get_tree().quit()
		return
	AudioServer.set_bus_mute(0, true)
	var tree: SceneTree = ch.get_tree()
	Stash.reset_for_test()
	ch.extra.fixed = true  # nothing happens by itself while we're checking
	ch.sky.fixed = true
	await ch._t_wait(1.0)
	_ok(ch.stage == "roam" and ch.main.toys.size() == 3, "starts in Glenwood with three toys")
	await _shot(folder, "roam_start")
	var part := OS.get_environment("SOFO_PART")  # "a" the world, "b" the jobs, "c" the room; empty: all
	if part in ["", "a"]:
		await _world(folder)
		if not R.PACKS.is_empty():
			await _packs(folder)
	if part in ["", "b"]:
		if "pack_t" in ch:  # Orlov's packs would be counted as a job's leftovers
			ch.pack_t = 1e9
		await _jobs(folder)
	if part == "g":  # a picture in letters of where there's room to drive (each letter 4 m)
		var sp: PhysicsDirectSpaceState3D = ch.get_world_3d().direct_space_state
		var box := PhysicsShapeQueryParameters3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(4, 1.6, 4)
		box.shape = sh
		box.collision_mask = 1
		for z in range(-140, 176, 4):
			var line := ""
			for x in range(-92, 93, 4):
				var at: Vector3 = ch.origin[ch.F] + Vector3(x, 1.3, z)
				box.transform = Transform3D(Basis.IDENTITY, at)
				var under := sp.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 4, 0), 1))
				line += "#" if not sp.intersect_shape(box, 1).is_empty() else (" " if under.is_empty() else ("." if absf(under["position"].y) < 0.12 else "o"))
			print("GRID %5d %s" % [z, line])
	if part in ["", "f"] and ch.has_method("enter_castle") and ch.F == "glenwood":
		await preload("res://scripts/castle_test.gd").new(ch, _ok).run()
	if part == "k":
		await _pack_fights()
	if part in ["", "d"]:
		await _games(folder)
	if part in ["", "d", "r"] and ch.games.race.here(ch.kingdom()):
		await _race_test(folder)
	if part in ["", "e"]:
		await _extras(folder)
	if part == "e":
		await _hugs(folder)
	if part in ["", "c"] and ch.has_room():
		await _room(folder)
	print("ROAM DONE %d checks, %d failed" % [checks, fails])
	tree.quit(1 if fails else 0)


## A whole race, steered by looking a little way ahead, as a careful player would.
func _race_test(folder: String) -> void:
	var g = ch.games
	var x = g.race
	var tight := ""
	var ball := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.3
	ball.shape = sh
	ball.collision_mask = 1
	for i in int(x.length):
		ball.transform = Transform3D(Basis.IDENTITY, x.point(i) + Vector3(0, 1.5, 0))
		if not ch.get_world_3d().direct_space_state.intersect_shape(ball, 1).is_empty():
			tight += "%d(%s) " % [i, x.point(i).snapped(Vector3.ONE)]
	_ok(tight == "", "the track is clear all round (%.0f m) %s" % [x.length, tight])
	var gold := Stash.gold()
	g.start_race()
	await ch._t_wait(1.0)
	await _shot(folder, "race_start")
	var t := 0.0
	var shots := [30.0, 100.0, 180.0, 330.0]
	var places: Array = []
	var top := 0.0
	while g.kind == "race" and t < 200.0:
		await ch.get_tree().process_frame
		t += 1.0 / 60.0
		if x.cars.is_empty():
			continue
		var c: Dictionary = x.cars[0]
		var to: Vector3 = x.point(c["s"] + 7.0) - c["body"].global_position
		x.auto = Vector2(clampf(-2.6 * angle_difference(x.yaw, atan2(-to.x, -to.z)), -1.0, 1.0), 0.0)
		if x.charge >= 1.0 and absf(x.auto.x) < 0.15 and OS.get_environment("SOFO_SLOW") == "":
			x.press("boost")
		top = maxf(top, x.speed)
		if not shots.is_empty() and x.raced(c) > shots[0]:
			shots.pop_front()
			await _shot(folder, "race_%d" % (4 - shots.size()))
		if places.is_empty() or places[-1] != c["place"]:
			places.append(c["place"])
	x.auto = Vector2.INF
	_ok(g.kind == "" and Stash.d["best"].has("race_fields") and Stash.gold() > gold, "race finished in %.1fs, top speed %.0f, places %s" % [float(Stash.d["best"].get("race_fields", 0)), top, places])
	_ok(ch.main.player.visible and ch.main.camera_rig.target == ch.main.player and ch.main.camera_rig.drive == 0.0 and x.cars.is_empty(), "out of the car, everything put back")
	g.start_race()
	await ch._t_wait(4.0)
	x.auto = Vector2(1.0, 0.0)  # drives off the track on purpose
	await ch._t_wait(6.0)
	x.auto = Vector2.INF
	_ok((x.point(x.cars[0]["s"]) - x.cars[0]["body"].global_position).length() < 25.0, "never lost for long")
	g.stop("Another time")
	await ch._t_wait(0.5)


## A lesson from start to end, doing what it asks: rolling, blocking, hitting back.
func _lesson_test(folder: String, g) -> void:
	var which: String = g.lesson.here(ch.kingdom())
	var gold := Stash.gold()
	_ok(str(ch.suggestion()[0]).contains("how to fight") or ch.director.finished() > 0, "a newcomer is sent to the lesson first")
	g.start_lesson(which)
	var p = ch.main.player
	var t := 0.0
	var seen := {}
	var health: float = p.hp
	while g.kind == "lesson" and t < 150.0:
		await ch.get_tree().process_frame
		t += 1.0 / 60.0
		var s: Dictionary = g.lesson.step()
		var e = g.lesson.foe
		p.touch_block = false
		p.move_input = Vector2.ZERO
		if s.is_empty() or e == null or not is_instance_valid(e):
			continue
		if OS.get_environment("SOFO_TRACE") != "" and Engine.get_physics_frames() % 30 == 0:
			print("LESSON ", s["say"], " foe ", e.state, " at ", e.global_position.snapped(Vector3.ONE * 0.1), " me ", p.state, " ", p.global_position.snapped(Vector3.ONE * 0.1), " tokens ", ch.main.tokens_used, " ", p.tally, " aims at me: ", e.player == p)
		if not seen.has(s["say"]):
			seen[s["say"]] = true
			await _shot(folder, "lesson_%d" % seen.size())
		var to: Vector3 = e.global_position - p.global_position
		to.y = 0.0
		ch.main.camera_rig.yaw = atan2(-to.x, -to.z)
		if to.length() > 1.8:
			p.move_input = Vector2(0, -1)
		match s["what"]:
			"hits":
				p.press("light")
			"block":
				p.touch_block = to.length() < 3.5
			"beaten":
				p.press("finisher" if p.finisher_target else "heavy")
			_:
				if e.state == e.S.ATTACK or (e.is_winding_up() and e.state_t > e.windup_time - 0.03):
					p.press("dodge")
	p.touch_block = false
	p.move_input = Vector2.ZERO
	_ok(g.kind == "" and g.lesson.learnt(which) and Stash.gold() > gold, "%s's lesson finished in %.0fs, every step (%d)" % [which, t, seen.size()])
	_ok(p.hp >= health and ch.main.toys.all(func(q): return q.process_mode == Node.PROCESS_MODE_INHERIT), "nobody was hurt and everyone's back")
	await ch._t_wait(1.0)
	_ok(g.lesson.foe == null and ch._area_enemies(ch.F).all(func(e): return e.drill.is_empty()), "the practice soldier's gone")


## The bot really fights packs (SOFO_PART=k, SOFO_PACK=<id> for one): how much each one hurts.
func _pack_fights() -> void:
	var p = ch.main.player
	ch.pack_t = 1e9
	for pk in ch.packs:
		ch._call_off(pk)
	for pk in ch.packs:
		var row: Dictionary = pk["row"]
		if OS.get_environment("SOFO_PACK") != "" and not row["id"] in OS.get_environment("SOFO_PACK").split(","):
			continue
		var from: Vector3 = row["at"] + (Vector3(0, 0.3, 6.0) if row["id"] == "hall" else Vector3(0, 0.3, 9.0))
		for i in ch.main.toys.size():
			var tm = ch.main.toys[i]
			tm.revive(1.0)
			tm.hp = tm.max_hp
			tm.global_position = from + Vector3(i * 1.2 - 1.2, 0, 0)
		ch.put_out(pk)
		ch.on_spotted(pk["foes"][0])
		var t := 0.0
		var ticks := Engine.get_physics_frames()
		var hurt := 0.0
		var low := 1.0
		var hps := {}
		var last := Time.get_ticks_msec()
		while not ch._left(pk).is_empty() and pk["out"] and t < 70.0 and not ch.main.toys.all(func(q): return q.is_down()):
			await ch.get_tree().process_frame
			var now := Time.get_ticks_msec()
			var dt := minf((now - last) * 0.001 * Engine.time_scale, 0.1)
			last = now
			t += dt
			for tm in ch.main.toys:
				hurt += maxf(float(hps.get(tm, tm.hp)) - tm.hp, 0.0)
				hps[tm] = tm.hp
			p = ch.main.player
			low = minf(low, p.hp / p.max_hp)
			if OS.get_environment("SOFO_TRACE") != "" and Engine.get_physics_frames() % 20 == 0:
				print("TRACE ", ch._left(pk).map(func(e): return [e.kind, int(e.hp), int(e.max_hp), e.state, int(e.stagger)]))
			ch._bot_fight(dt)
		for e in ch._left(pk):
			print("STUCK %s at %s hp %.0f, toys %s" % [e.kind, e.global_position, e.hp, ch.main.toys.map(func(q): return [q.global_position.snapped(Vector3.ONE * 0.1), int(q.hp)])])
		var won: bool = pk["out"] and ch._left(pk).is_empty()  # (a wipe sends the pack home)
		print("PACK %s %s: %.0fs (%.0fs by the physics clock), %.0f damage taken, lowest health %.0f%%, left %d" % [row["id"], "BEATEN" if won else "LOST", t, (Engine.get_physics_frames() - ticks) / 60.0, hurt, low * 100.0, ch._left(pk).size()])
		ch._call_off(pk)


## Orlov: the packs that walk about by themselves, and the fog.
func _packs(folder: String) -> void:
	var foggy := true
	var was: float = ch.day.clock
	for k in 24:
		for c in [0.0, 1.0]:
			ch.day.clock = k / 24.0
			ch.day.cloud = c
			ch.day.apply()
			foggy = foggy and ch.env.fog_enabled and ch.env.fog_density > 0.02 and ch.env.fog_sky_affect > 0.9 and ch.env.fog_light_color.get_luminance() > 0.12
	ch.day.clock = was
	ch.day.cloud = 0.0
	ch.day.apply()
	_ok(foggy, "foggy at every hour, in every weather")
	var p = ch.main.player
	ch.pack_t = 1e9  # we move them along by hand
	for pk in ch.packs:
		ch._call_off(pk)
		pk["t"] = 9999.0
	for pk in ch.packs:  # every pack comes out where it should and stands on clear ground
		pk["t"] = 0.0
		p.global_position = (pk["row"]["at"] as Vector3) + Vector3(0, 0.3, 30)
		ch._pack_tick(pk, 0.4)
		_ok(pk["out"] and pk["foes"].size() == pk["row"]["foes"].size() and pk["foes"].all(func(e): return e.unaware), "pack %s is out on its rounds" % pk["row"]["id"])
		p.global_position = ch.HOME
		ch._pack_tick(pk, 0.4)
		_ok(not pk["out"] or (pk["row"]["at"] - p.global_position).length() < 73.0, "pack %s is put away from far off" % pk["row"]["id"])
		ch._call_off(pk)
		pk["t"] = 9999.0
	# one sees you: its own pack comes, no other; run for it and they give up
	var a: Dictionary = ch.packs[1]
	var b: Dictionary = ch.packs[2]
	p.global_position = a["row"]["at"] + Vector3(0, 0.3, 24)
	ch.put_out(a)
	ch.put_out(b)
	a["foes"][0].spotted()
	_ok(a["hunting"] and a["foes"].all(func(e): return not e.unaware), "being seen calls the whole pack")
	_ok(not b["hunting"] and b["foes"].all(func(e): return e.unaware), "and only that pack")
	await _shot(folder, "pack_hunt")
	p.global_position = ch.HOME
	ch._pack_tick(a, 0.4)
	_ok(not a["out"], "run far enough and they give up")
	# creeping up on a Beast hurts it badly but doesn't end it
	var beast = b["foes"][0]
	var full: float = beast.hp
	beast.finish(Vector3.FORWARD)
	_ok(beast.is_alive() and beast.hp < full * 0.5 and b["hunting"], "a Beast survives a takedown, and wakes its pack")
	ch.put_out(a)
	var last_one = b["foes"][0]
	last_one.hp = last_one.max_hp
	last_one.begin_finisher()
	_ok(last_one in ch._left(b), "one that will survive its finisher still counts")
	await ch._t_wait(3.6)
	_ok(last_one.is_alive(), "and gets up again if the finisher never lands")
	ch._call_off(a)
	# beating a pack pays in its plant, then it's gone for a while
	var kind: String = b["row"]["drop"]
	var n := Stash.get_n("plants", kind)
	for e in b["foes"]:
		e.hp = 0.0
		e._die(Vector3.FORWARD)
	ch._pack_tick(b, 0.4)
	_ok(Stash.get_n("plants", kind) == n + int(b["row"]["n"]) and not b["out"] and b["t"] > 200.0, "a beaten pack drops its plant")
	for pk in ch.packs:
		ch._call_off(pk)
		pk["t"] = 9999.0


func _world(folder: String) -> void:
	var tree: SceneTree = ch.get_tree()
	# plants
	var before := Stash.get_n("plants", R.PLANT_ORDER[2])
	for kind in R.PLANT_ORDER:
		for i in 3:
			ch.main.player.global_position = R.PATCHES[kind][i] + Vector3(0.3, 0.1, 0)
			await ch._t_wait(0.15)
	_ok(Stash.get_n("plants", R.PLANT_ORDER[2]) >= before + 3 and Stash.get_n("plants", R.PLANT_ORDER[1]) >= 3, "walking over plants picks them")
	# brewing and drinking
	for id in R.PLANT_ORDER:
		Stash.add("plants", id, 9)
	for id in R.POTION_ORDER:
		_ok(ch.brew(id), "brews " + id)
	_ok(ch.potion_bag().size() == 3, "the wheel has three potions")
	for id in R.POTION_ORDER:
		_ok(ch.use_potion(id), "uses " + id)
		await ch._t_wait(0.4)
	_ok(ch.potion_bag().is_empty(), "potions are used up")
	# buttons, friends
	var g := Stash.gold()
	ch.main.player.global_position = R.BUTTONS[0][1] + Vector3(0, -0.5, 0)
	await ch._t_wait(0.3)
	_ok((Stash.d["buttons"] as Array).size() >= 1 and Stash.gold() > g, "finding a moon button pays")
	var f: Array = R.FRIENDS[0]
	ch.main.player.global_position = f[1] + Vector3(1.2, 0.1, 0)
	await ch._test_use("talk_" + f[0])
	_ok((Stash.d["seen"] as Array).has("met_" + f[0]) if Stash.d["seen"] is Array else Stash.d["seen"].has("met_" + f[0]), "talking to " + f[0])
	# panels: every tab draws, and the travel button works
	for tab in ["jobs", "squad", "travel", "bag", "album", "badges", "hats", "brew"]:
		ch.panel.open(tab)
		await tree.process_frame
		await tree.process_frame
		_ok(ch.panel.items.size() > 0 and tree.paused, "panel " + tab)
		await _shot(folder, "roam_" + tab)
		ch.panel.close()
	_ok(not tree.paused, "closing the panel unpauses")
	ch.panel.open("travel")
	ch.panel._act("go:" + R.LANTERN_NAMES[3][0])
	await ch._t_wait(1.6)
	_ok((ch.main.player.global_position - ch.lantern_point(R.LANTERN_NAMES[3][0])).length() < 4.0, "lantern travel")
	# the squad
	ch.set_squad(["hedwig", "haneda", "milly"] if ch.main.ToyScript.KITS.has("milly") else ["hedwig", "haneda", "thor"])
	await ch._t_wait(0.5)
	_ok(ch.main.toys[0].kit_id == "hedwig" and ch.main.player != null and is_instance_valid(ch.main.player), "squad swapped")
	ch.set_squad(["ellen", "william", "sheepy"])
	await ch._t_wait(0.5)
	# hats: buy one, wear it, take it off
	Stash.add_gold(500)
	for id in ["ellen", "sheepy", "william"]:
		ch.wear(id, {"ellen": "bow", "sheepy": "wizard", "william": "crown"}[id])
	_ok(Hats.worn("ellen") == "bow" and Stash.get_n("hats", "crown") == 1 and ch.main.toys.all(func(t): return t.model.has_meta("hat")), "everyone wears their hat")
	var purse := Stash.gold()
	ch.wear("william", "bow")
	_ok(Stash.gold() == purse and Hats.worn("william") == "bow", "a hat is paid for once")
	ch.wear("william", "bow")
	_ok(Hats.worn("william") == "" and not ch.main.toys[1].model.has_meta("hat"), "and comes off again")
	ch.wear("william", "crown")
	await _shot(folder, "roam_hats_on")
	# night
	ch.day.clock = 0.95
	ch.day.apply()
	await ch._t_wait(1.0)
	_ok(ch.day.is_night(), "night falls")
	await _shot(folder, "roam_night")


## One job of each kind (SOFO_ALLJOBS=1: every one; SOFO_JOB=id: just that one).
func _jobs(folder: String) -> void:
	var only := OS.get_environment("SOFO_JOB")
	ch.badge_t = 1e9  # badges pay gold too: not while we're counting
	Stash.d["missions"] = {}
	var tried := {}
	for row in R.MISSIONS:
		if row.get("endless", false) or (only != "" and row["id"] != only):
			continue
		if tried.has(row["type"]) and OS.get_environment("SOFO_ALLJOBS") == "":
			continue
		tried[row["type"]] = true
		await _job(row, int(OS.get_environment("SOFO_TIER")), folder)
	if only != "":
		return
	_ok(Missions.total_wins() == tried.size() or OS.get_environment("SOFO_ALLJOBS") != "", "wins are recorded")
	_ok(Missions.tier_open(R.MISSIONS[0]["id"], 1), "winning opens the next difficulty")
	_ok(int(Stash.d["xp"].get("ellen", 0)) > 0, "the squad earns experience")
	# losing costs nothing
	var g := Stash.gold()
	ch.director.begin(R.MISSIONS[0]["id"], 0)
	await ch._t_wait(2.5)
	for t in ch.main.toys:
		t.hp = 1.0
		t.receive_hit(9999.0, null, true)
	await ch._t_wait(6.0)
	_ok(not ch.director.busy() and Stash.gold() == g and not ch.main.player.is_down(), "a lost job costs nothing and ends at home")
	_ok(ch._area_enemies(ch.F).is_empty(), "no soldiers left behind")
	# losing the thing you were defending
	for row in R.MISSIONS:
		if row["type"] == "defend":
			ch.director.begin(row["id"], 0)
			await ch._t_wait(3.0)
			_ok(ch.director.ward != null and ch.director._alive().any(func(e): return e.player == ch.director.ward), "soldiers go for the prize")
			if ch.director.ward:
				ch.director.ward.receive_hit(9999.0, null, true)
			await ch._t_wait(6.0)
			_ok(not ch.director.busy() and ch.director.ward == null and Stash.gold() == g, "losing the prize ends the job and costs nothing")
	# giving up on the way there
	ch.director.begin(R.MISSIONS[0]["id"], 0)
	await ch._t_wait(0.3)
	ch.director.on_wipe()
	await ch._t_wait(5.0)
	_ok(not ch.director.busy() and ch._area_enemies(ch.F).is_empty() and ch.main.player.global_position.distance_to(ch.HOME) < 6.0, "giving up during the fade starts nothing")


## Lantern runs, hide and seek, fishing, favours, the Long Night.
## A soldier the wrong side of a wall, a few steps away, has to find their way back (Balaria's fort).
func _wall_test() -> void:
	ch.director.begin("b_toll", 0)
	await ch._t_wait(3.0)
	var left: Array = ch.director._alive()
	for i in left.size():
		if i > 0:
			left[i].take_hit(9999.0, 0.0, Vector3.ZERO, true, {})
	var e = left[0]
	ch.main.player.global_position = Vector3(46, 0.1, -101.4)
	for t in ch.main.toys:
		t.global_position = ch.main.player.global_position + Vector3(randf(), 0, 0.4)
	e.global_position = Vector3(46, 0.1, -106.6)
	e.hp = 100000.0  # (the squad mustn't win before the ten seconds are up)
	var before: int = ch.director.strays
	await ch._t_wait(13.0)
	_ok(ch.director.strays > before, "a soldier behind a wall comes round (strays %d)" % ch.director.strays)
	ch.director.on_wipe()


## The sky goes round (grey, rain, fine, rainbow), and badges sew themselves on once.
func _sky_test(folder: String) -> void:
	var sky = ch.sky
	ch.day.clock = 0.5
	_ok(sky.rain == 0.0 and not sky.sound.playing, "dry to begin with (%d things drawn)" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	sky.fixed = false
	sky.set_kind("rain")
	await ch._t_wait(9.0)
	_ok(sky.raining() and sky.drops.visible, "it rains (%.2f, %d things drawn)" % [sky.rain, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var up: Array = ch.friends.keys().filter(func(id): return ch.friends[id]["umbrella"].amount > 0.9)
	_ok(up.size() >= 2, "umbrellas up: %s" % ", ".join(up))
	for id in ch.friends:
		var under := _roofed(ch.friends[id]["node"])
		_ok(under == (id in ch.UNDER_ROOF), "%s %s" % [id, "is under a roof" if under else "is out in the open"])
	for id in up.filter(func(i): return i in ["snorlax", "vanilia", "snowy", "hedwig", "lasagna"]):
		var n: Node3D = ch.friends[id]["node"]
		ch.main.player.global_position = n.global_position + Vector3(0, 0.1, 3.6).rotated(Vector3.UP, float(ch.friends[id]["yaw"]) + PI)
		ch.main.camera_rig.yaw = float(ch.friends[id]["yaw"]) + PI
		await ch._t_wait(0.8)
		await _shot(folder, "game_umbrella_" + id)
	sky.set_kind("fine")
	await ch._t_wait(20.0)
	_ok(sky.rain == 0.0 and not sky.drops.visible and not sky.sound.playing, "and stops")
	_ok(ch.friends.values().all(func(f): return f["umbrella"].amount == 0.0), "umbrellas down again")
	_ok(sky.bow > 0.9 and Badges.has("rainbow"), "a rainbow after it, and its badge (%.2f)" % sky.bow)
	var gold := Stash.gold()
	Badges.did("photo")
	await ch._t_wait(8.0)
	_ok(Badges.has("photo") and Stash.gold() == gold + 15, "a photo badge pays once (%d gold)" % (Stash.gold() - gold))
	_ok(Badges.all_fish().size() == 23 and Badges.goal(Badges.LIST[1]) == R.MISSIONS.size(), "badges count every kingdom")
	sky.fixed = true
	sky.bow_left = 0.0
	await _hugs(folder)
	for row in Badges.LIST:
		if Badges.count(row[0], ch) > Badges.goal(row) and not Badges.has(row[0]) and row[0] != "job":
			_ok(false, "badge %s was earned but not given" % row[0])


## The small things that happen by themselves: trouble, a falling star, the end of the rainbow.
func _extras(folder: String) -> void:
	var x = ch.extra
	ch.travel_to(ch.HOME, PI)
	await ch._t_wait(1.0)
	_ok(not x.begin("trouble"), "no trouble before the first job")
	Stash.d["missions"][R.MISSIONS[0]["id"]] = {"wins": 1, "stars": [1, 0, 0]}
	for what in ["star", "pot", "trouble"]:
		if what == "star":
			ch.day.clock = 0.0
		else:
			ch.day.clock = 0.5
		var ok: bool = x.begin(what)
		for f in R.FRIENDS:  # nobody near enough from here: ask from further along
			if not ok:
				ch.main.player.global_position = f[1] + Vector3(0, 0.1, 22)
				ok = x.begin(what)
		_ok(ok and x.on() and ch.minimap_goal() == x.at, "%s starts, and the map points at it" % what)
		await ch._t_wait(2.0)
		var gold := Stash.gold()
		for k in 8:  # a few steps away, on dry ground
			var by: Vector3 = x.at + Vector3(0, 0.1, 5.5).rotated(Vector3.UP, k * TAU / 8.0)
			if not ch.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(by + Vector3(0, 0.6, 0), by - Vector3(0, 0.7, 0), 1)).is_empty() and preload("res://scripts/scans.gd").clear_at(ch, by):
				ch.main.player.global_position = by
				ch.main.camera_rig.yaw = k * TAU / 8.0
				break
		await ch._t_wait(0.7)
		await _shot(folder, "x_" + what)
		if what == "trouble":
			_ok(x.awake and x.foes.size() == 3, "three soldiers wake up when you come")
			await ch._t_wait(1.0)
			for e in x.foes:  # in Orlov one may be a ghost, which a hit passes through until it swings
				if is_instance_valid(e) and e.has_meta("ghost"):
					e.remove_meta("ghost")
			ch._t_kill_all(ch.F)
		else:
			ch.main.player.global_position = x.at + Vector3(0.5, 0.1, 0)
		await ch._t_wait(1.0)
		_ok(not x.on() and x.done.get(what, 0) == 1 and Stash.gold() > gold, "%s pays (+%d gold)" % [what, Stash.gold() - gold])
	x.begin("star")
	x.left = 0.1
	await ch._t_wait(0.5)
	_ok(not x.on() and x.node == null, "a star goes out if nobody comes")
	x.begin("trouble")
	ch.director.begin(R.MISSIONS[0]["id"], 0)
	await ch._t_wait(0.3)
	_ok(not x.on() and x.foes.is_empty(), "taking a job calls it off")
	ch.director.on_wipe()
	await ch._t_wait(5.0)


func _hugs(folder: String) -> void:
	ch.travel_to(ch.HOME, PI)
	await ch._t_wait(6.0)
	_ok(ch.hug_with != null, "someone to hug when you stand still")
	var them = ch.hug_with
	ch.main.player.ult = 0.0
	await ch._test_use("hug")
	await ch._t_wait(0.4)
	await _shot(folder, "game_hug")
	await ch._t_wait(1.5)
	for t in ch.main.toys:  # stepping up to one friend can bring another nearer: check whoever got the hug
		if t != ch.main.player and Stash.get_n("hugs", t.kit_id) == 1:
			them = t
	_ok(them != null and Stash.get_n("hugs", them.kit_id) == 1 and ch.main.player.ult >= 8.0 and ch.main.player.is_physics_processing() and them.is_physics_processing(), "a hug helps, and they carry on after it")


func _games(folder: String) -> void:
	await _sky_test(folder)
	if ch.kingdom() == "balaria":
		await _wall_test()
		await ch._t_wait(2.0)
	var endless_id := ""
	for row in R.MISSIONS:
		if row.get("endless", false):
			endless_id = row["id"]
	var g = ch.games
	var tree: SceneTree = ch.get_tree()
	for r in R.RUNS:
		g.start_run(r[0])
		await ch._t_wait(3.3)
		if r[0] == R.RUNS[1][0]:
			await _shot(folder, "game_run")
		while g.kind == "run":
			ch.main.player.global_position = g.rings[g.ring_i].global_position - Vector3(0, 1.4, 0)
			await tree.process_frame
			await tree.process_frame
		_ok(Stash.d["best"].has("run_" + r[0]), "lantern run %s (%.0f m, gold %.1f s, silver %.1f s)" % [r[0], g.run_length(r), g.run_times(r)[0], g.run_times(r)[1]])
	if g.lesson.here(ch.kingdom()) != "":
		await _lesson_test(folder, g)
	await ch._t_wait(1.0)
	g.start_hide()
	for off in [Vector3(4, 0.1, 0), Vector3(-4, 0.1, 0), Vector3(0, 0.1, 4), Vector3(0, 0.1, -4)]:  # a side with ground (Balaria has a lot of sea)
		var by: Vector3 = g.hidden[0]["pos"] + off
		if not ch.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(by + Vector3(0, 1.5, 0), by - Vector3(0, 0.6, 0), 1)).is_empty():
			ch.main.player.global_position = by
			break
	await ch._t_wait(1.0)
	await _shot(folder, "game_hide")
	_ok(g.warmth() > 0.5, "warm near someone hiding")
	while g.kind == "hide" and not g.hidden.is_empty():
		ch.main.player.global_position = g.hidden[0]["pos"] + Vector3(1.0, 0.1, 0)
		await tree.process_frame
	_ok(g.kind == "" or g.hidden.is_empty(), "found everyone hiding")
	await ch._t_wait(1.0)
	var gold := Stash.gold()
	g.start_fish(R.FISH_SPOTS[0][0])
	var t := 0.0
	while t < 14.0 and Stash.d["caught"].is_empty():
		await tree.process_frame
		t += 1.0 / 60.0
		if g.step == "bite" or (g.step == "reel" and absf(g.needle - g.zone) < 0.05):
			if g.step == "reel" and g.hits == 1:
				await _shot(folder, "game_fish")
			# by finger, through the HUD, as on a phone
			var at: Vector2 = ch.get_viewport().get_visible_rect().size * Vector2(0.7, 0.6)
			ch.main._touch(at, true)
			ch.main._touch(at, false)
	_ok(not Stash.d["caught"].is_empty() and Stash.gold() > gold, "caught a fish: %s" % str(Stash.d["caught"]))
	g.stop()
	for id in R.FAVOURS:
		for n in 2:
			var f: Array = g.favour(id)
			for bag in f[1]:
				for k in f[1][bag]:
					Stash.add(bag, k, int(f[1][bag][k]))
			if g.do_favour(id) == "":
				_ok(false, "favour for " + id)
		if Stash.get_n("hearts", id) != 2 or Stash.get_n("owned", R.FAVOURS[id][2]) < 1:
			_ok(false, "gift from " + id)
	_ok(g.favour(R.FAVOURS.keys()[0]).is_empty(), "every favour can be done")
	await ch._t_wait(1.0)
	ch.director.begin(endless_id, 0)
	await ch._t_wait(2.5)
	while ch.director.wave < 6:
		ch._t_kill_all(ch.F)
		await ch._t_wait(0.3)
	_ok(ch._area_enemies(ch.F).size() >= 7, "the Long Night grows: %d in wave 6" % ch._area_enemies(ch.F).size())
	gold = Stash.gold()
	ch.director.on_wipe()
	await ch._t_wait(3.5)
	_ok(Stash.gold() > gold and int(Stash.d["best"][Missions.waves_key()]) == 5 and not ch.director.busy(), "and pays for the waves you beat")


func _room(folder: String) -> void:
	var tree: SceneTree = ch.get_tree()
	Stash.add_gold(1000)
	await ch.enter_room()
	await ch._t_wait(0.5)
	_ok(ch.in_room and absf(ch.main.player.global_position.y - ch.room.ENTRY.y) < 1.0, "in the room, standing on the floor")
	await _shot(folder, "roam_room_empty")
	ch.room.begin_edit()
	for item in R.FURNITURE:
		if item.get("prize", false):
			continue
		var why: String = ch.room.take(item["id"])
		if why != "":
			print("ROAM note ", item["id"], ": ", why)
	await tree.process_frame
	await tree.process_frame
	await _shot(folder, "roam_decor")
	var n: int = ch.room.pieces.size()
	_ok(n >= 12, "furniture bought and placed: %d" % n)
	var bad := 0
	for p in ch.room.pieces:
		if not ch.room.fits(p):
			bad += 1
	_ok(bad == 0, "nothing overlaps")
	var p0: Dictionary = ch.room.pieces[0]
	ch.room._hold(p0)
	p0["x"] = 99.0
	ch.room.drop()
	_ok(ch.room.fits(p0), "a piece dropped through the wall goes back")
	ch.panel.close()
	await ch._t_wait(0.6)
	await _shot(folder, "roam_room_full")
	var cosy: int = ch.room.cosy()
	_ok((Stash.d["room"] as Array).size() == n and cosy > 10, "the room is saved (cosy %d)" % cosy)
	await ch.leave_room()
	_ok(not ch.in_room and ch.in_castle and absf(ch.main.player.global_position.y - Manor.O.y - Manor.UP) < 1.0, "back in the castle, upstairs")
	# away by lantern, and a change of mind on the stairs
	await ch.enter_room()
	await ch.travel_to(ch.lantern_point("gate"), 0.0)
	_ok(not ch.in_room and not ch.day.indoors, "a lantern takes you out of the room")
	ch.enter_room()
	await ch._t_wait(0.2)
	ch.menu("home")
	await ch._t_wait(4.0)
	_ok(not ch.in_room and not ch.day.indoors and ch.main.player.global_position.y > -1.0, "back to the gate from the stairs")
	# nobody is in two places
	await ch.enter_room()
	ch.set_squad(["ellen", "sophie", "flopsy"])
	await tree.process_frame
	var twice := 0
	for id in ch.friends:
		if (ch.friends[id]["node"] as Node3D).visible and id in ["ellen", "sophie", "flopsy"]:
			twice += 1
	for s in ch.room.guests:
		if is_instance_valid(s) and not s.is_queued_for_deletion() and s.get_meta("toy", "") in ["sophie", "flopsy"]:
			twice += 1
	_ok(twice == 0, "nobody is in two places at once")


func _job(row: Dictionary, tier: int, folder: String) -> void:
	var tree: SceneTree = ch.get_tree()
	for t in ch.main.toys:
		t.revive(1.0)
	ch.director.begin(row["id"], tier)
	await ch._t_wait(3.0)
	await _shot(folder, "job_" + row["id"])
	if row["type"] == "defend" and DisplayServer.get_name() != "headless" and ch.director.ward:
		await ch._t_wait(3.0)
		ch.main.player.global_position = ch.director.ward.global_position + Vector3(0.8, 0.1, 3.6)
		ch.main.camera_rig.yaw = 0.0
		ch.director.ward.receive_hit(90.0, null, true)
		await ch._t_wait(0.4)
		await _shot(folder, "ward_" + row["id"])
	var wins := int(Missions.rec(row["id"])["wins"])
	var t := 0.0
	var last := Time.get_ticks_msec()
	var quick := OS.get_environment("SOFO_FIGHT") != "1"
	var said := 50.0
	var hurt := 0.0  # damage the squad took, and how low the toy you play got
	var low := 1.0
	var hps := {}
	while ch.director.busy() and int(Missions.rec(row["id"])["wins"]) == wins and t < 240.0:
		await tree.process_frame
		var now := Time.get_ticks_msec()
		var dt := minf((now - last) * 0.001 * Engine.time_scale, 0.1)
		last = now
		t += dt
		for tm in ch.main.toys:
			hurt += maxf(float(hps.get(tm, tm.hp)) - tm.hp, 0.0)
			hps[tm] = tm.hp
		low = minf(low, ch.main.player.hp / ch.main.player.max_hp)
		if not quick and ch.director.t > said + 10.0:  # a long fight: who's left, and where?
			said = ch.director.t
			for e in ch.director._alive():
				print("LONG t=%.0f wave %d %s at %s hp %.0f state %s · toys %s" % [said, ch.director.wave, e.kind, str(e.global_position.snapped(Vector3.ONE * 0.1)), e.hp, str(e.get("state")), str(ch.main.toys.map(func(z): return "%s%s hp%d" % ["*" if z == ch.main.player else "", str(z.global_position.snapped(Vector3.ONE * 0.1)), int(z.hp)]))])
		if OS.get_environment("SOFO_TRACE") != "" and ch.director.t > 60.0 and Engine.get_physics_frames() % 90 == 0:
			for e in ch.director._alive():
				print("LEFT %s ghost %s tough %.2f state %d t %.1f hp %.0f/%.0f at %s vis %s carried %s unaware %s · toys %s" % [e.kind, e.has_meta("ghost"), e.tough, e.state, e.state_t, e.hp, e.max_hp, e.global_position.snapped(Vector3.ONE * 0.1), e.is_in_group("enemies"), ch.foes.carried.has(e), e.unaware, ch.main.toys.map(func(q): return [q.global_position.snapped(Vector3.ONE * 0.1), int(q.hp)])])
		match row["type"]:
			"exterminate", "defend":
				if quick and t > 2.0:
					ch._t_kill_all(ch.F)
				else:
					ch._bot_fight(dt)
			"sabotage":
				for i in 3:
					if ch.director.busy() and i < ch.director.mark_nodes.size() and not ch.director.mark_nodes[i]["done"]:
						if quick:
							if not R.PACKS.is_empty():
								ch._t_kill_all(ch.F)  # in Orlov they'd win while we stand about
							await ch._test_use("mark_%d" % i)
						else:
							if not ch._foes_near(5.0):
								ch.main.player.move_input = Vector2.ZERO
								await ch._test_use("mark_%d" % i)
							else:
								ch._bot_fight(dt)
						break
			"infiltrate":
				if ch.director.phase == "fight":
					await ch._test_use("prize")
				elif ch.director.phase == "out":
					ch.main.player.global_position = ch.director.place["exit"] + Vector3(0.5, 0.1, 0)
	for tm in ch.main.toys:
		tm.move_input = Vector2.ZERO  # let go of the bot's stick
	if not quick:
		print("HURT %s: %.0f damage taken, lowest health %.0f%%, foes left %d" % [row["id"], hurt, low * 100.0, ch.director._alive().size()])
	_ok(int(Missions.rec(row["id"])["wins"]) == wins + 1, "job %s (%s) won in %.0fs of game time, par %.0f, strays: %d, someone fell: %s, seen: %s, prize %.2f, hp %s" % [row["id"], row["type"], ch.director.t, ch.director.par() if ch.director.busy() else 0.0, ch.director.strays, ch.director.fell, ch.director.seen, ch.director.ward_left, ch.main.toys.map(func(z): return int(z.hp))])
	await _shot(folder, "won_" + row["id"])
	await ch._t_wait(2.5)
	await _shot(folder, "card_" + row["id"])


func _shot(folder: String, name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for k in 6:
		await ch.get_tree().process_frame
	ch._t_shot(folder, "ROAM", name)


func _shots(folder: String) -> void:
	var list: Array = [
		["r_home", Vector3(4, 3, -132), Vector3(0, 3, -165)],
		["r_street", Vector3(2, 2.4, -56), Vector3(-3, 1.4, -90)],
		["r_green", Vector3(-9, 2.6, -88), Vector3(-24, 1, -101)],
		["r_board", ch.BOARD + Vector3(1.5, 1.8, 4.0), ch.BOARD + Vector3(0, 1.2, -1)],
		["r_brew", ch.TABLE + Vector3(3.6, 1.9, 0.2), R.SNOWY_AT + Vector3(0, 0.8, 0.4)],
		["r_bridge", Vector3(16, 6, -26), Vector3(0, 2, -44)],
		["r_fields", Vector3(-6, 5, 20), Vector3(30, 1, 60)],
		["r_mill", Vector3(-60, 5, 44), Vector3(-72, 6, 20)],
		["r_camp", Vector3(0, 5, 112), Vector3(10, 1, 145)],
	]
	if ch.kingdom() == "quincer":
		list = [
			["r_top_town", Vector3(-46, 62, 3), Vector3(-46.01, 0, 2)], ["r_top_castle", Vector3(0, 62, 3), Vector3(0.01, 0, 2)],
			["r_top_field", Vector3(0, 75, -52), Vector3(0.01, 0, -53)], ["r_top_siege", Vector3(-34, 72, -111), Vector3(-34.01, 0, -112)],
			["r_top_tent", Vector3(40, 60, -147), Vector3(40.01, 0, -148)],
			["r_home", Vector3(3, 2.4, -17.0), Vector3(-1, 1.6, 6)],
			["r_board", ch.BOARD + Vector3(-1.5, 1.8, 4.4), ch.BOARD + Vector3(0, 1.2, -1)],
			["r_brew", ch.TABLE + Vector3(3.6, 1.9, 0.6), R.SNOWY_AT + Vector3(0, 0.8, 0.4)],
			["r_market", Vector3(-27, 2.4, 1.6), Vector3(-50, 1.2, 1.5)], ["r_stalls", Vector3(-26.4, 2.2, -11), Vector3(-22.4, 1.0, 4)], ["r_yard", Vector3(8.6, 2.4, -15), Vector3(14, 0.8, -4)], ["r_fountain", Vector3(-3, 2.6, -14), Vector3(1, 1.0, 4)],
			["r_gate", Vector3(6, 3, -48), Vector3(0, 4, -20)],
			["r_siege", Vector3(-30, 3, -86), Vector3(-36, 2, -112)],
			["r_tent", Vector3(43, 3, -134), Vector3(38, 2, -156)],
			["r_brook", Vector3(20, 3, -114), Vector3(9, 0.5, -127)],
			["r_far", Vector3(10, 24, 36), Vector3(-8, 0, -60)],
		]
	if ch.kingdom() == "orlov":
		list = [
			["r_top_a", Vector3(0, 78, 105), Vector3(0.01, 0, 104)], ["r_top_b", Vector3(0, 78, 35), Vector3(0.01, 0, 34)],
			["r_top_c", Vector3(0, 78, -35), Vector3(0.01, 0, -36)], ["r_top_d", Vector3(0, 78, -80), Vector3(0.01, 0, -81)],
			["r_top_e", Vector3(0, 78, -140), Vector3(0.01, 0, -141)],
			["r_home", Vector3(1, 2.4, 137), Vector3(-1, 1.8, 118)], ["r_path", Vector3(-6, 2.6, 108), Vector3(3, 1.4, 84)],
			["r_shack", Vector3(9, 3, 50), Vector3(0, 1.6, 31)], ["r_stream", Vector3(6, 3, -10), Vector3(-6, 0.6, -30)],
			["r_glade", Vector3(4, 2.8, -38), Vector3(13, 1, -54)], ["r_post", Vector3(-24, 3, -58), Vector3(-42, 1.4, -68)],
			["r_gate", Vector3(3, 3, -92), Vector3(0, 4, -118)], ["r_yard", Vector3(-12, 4, -119), Vector3(4, 2, -142)],
			["r_hall", Vector3(0, 3, -147), Vector3(0, 1.6, -163)],
		]
	if ch.kingdom() == "balaria":
		list = [
			["r_top_quay", Vector3(0, 48, -37), Vector3(0.01, 0, -38)], ["r_top_rocks", Vector3(-62, 46, -57), Vector3(-61.99, 0, -58)],
			["r_top_fort", Vector3(58, 80, -97), Vector3(58.01, 0, -98)], ["r_top_ship", Vector3(0, 40, 1), Vector3(0.01, 0, 0)],
			["r_home", Vector3(1.6, 2.4, -28.6), Vector3(-1, 1.6, -44)], ["r_far", Vector3(14, 20, 22), Vector3(-2, 0, -50)],
			["r_board", ch.BOARD + Vector3(-1.5, 1.8, 4.4), ch.BOARD + Vector3(0, 1.2, -1)],
			["r_brew", ch.TABLE + Vector3(4.4, 1.9, 1.6), R.SNOWY_AT + Vector3(0, 0.8, 0.4)],
			["r_stalls", Vector3(4, 2.2, -36), Vector3(13, 1.0, -33)], ["r_queen", Vector3(-6.4, 2.2, -33), Vector3(-7.8, 1.0, -24)],
			["r_ship", Vector3(0, 2.4, -26), Vector3(0, 1.6, 4)], ["r_west", Vector3(-18, 2.6, -37), Vector3(-50, 1, -54)],
			["r_rocks", Vector3(-46, 3, -52), Vector3(-70, 1, -60)], ["r_east", Vector3(22, 2.6, -48), Vector3(50, 2, -80)],
			["r_beach", Vector3(38, 3, -68), Vector3(66, 1, -90)], ["r_gate", Vector3(60, 3, -90), Vector3(58, 3, -120)],
			["r_fort", Vector3(70, 4, -107), Vector3(44, 1, -122)],
		]
	for f in R.FRIENDS:
		list.append(["f_" + f[0], f[1] + Vector3(-sin(f[2]) * 3.4 + 0.6, 1.5, -cos(f[2]) * 3.4), f[1] + Vector3(0, 0.6, 0)])
	for i in mini(3, R.PLANT_ORDER.size()):
		var p: Vector3 = R.PATCHES[R.PLANT_ORDER[i]][0]
		list.append(["pl_" + R.PLANT_ORDER[i], p + Vector3(1.4, 1.3, 1.8), p + Vector3(0, 0.3, 0)])
	var t := OS.get_environment("SOFO_CLOCK")
	if t != "":
		ch.day.running = false
		ch.day.clock = float(t)
		ch.day.apply()
	if OS.get_environment("SOFO_CLEAR") != "":  # see the ground from high up
		ch.day.gloom = 0.0
		ch.day.running = false
		ch.day.apply()
		ch.env.fog_enabled = false
	await ch._area_shots(folder, "ROAM", list)


## Is anything drawn above this friend's head? Asks the pictures, since roofs aren't solid.
func _roofed(n: Node3D) -> bool:
	var from := n.global_position + Vector3(0, 1.9, 0)
	for mi in ch.find_children("*", "MeshInstance3D", true, false):
		if n.is_ancestor_of(mi) or not (mi as MeshInstance3D).is_visible_in_tree() or not mi.mesh is ArrayMesh and not mi.mesh is PrimitiveMesh:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if not box.grow(0.1).intersects_segment(from, from + Vector3(0, 9, 0)):
			continue
		var tm: TriangleMesh = mi.mesh.generate_triangle_mesh()
		var inv: Transform3D = mi.global_transform.affine_inverse()
		if tm and not tm.intersect_segment(inv * from, inv * (from + Vector3(0, 9, 0))).is_empty():
			return true
	return false
