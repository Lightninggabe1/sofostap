extends Node
## SOFO_KITTEST=<folder> SOFO_WHO=paddington|waddle|pal: plays one kit through with ordinary presses and checks what it did.
## With a window and a real folder it also takes pictures from beside him, and as he's played.
const G := preload("res://scripts/gadgets.gd")
var main
var folder := ""
var bad := 0
var p  # the toy being tested


func run(m, where: String) -> void:
	main = m
	folder = where
	main.passive_enemies = true
	await wait(0.8)
	await call("_" + OS.get_environment("SOFO_WHO"))
	print("KIT done, %d wrong" % bad)
	main.get_tree().quit(1 if bad > 0 else 0)


func check(what: String, ok: bool) -> void:
	print("KIT %s %s" % ["ok  " if ok else "FAIL", what])
	bad += 0 if ok else 1


func wait(s: float) -> void:
	await main.get_tree().create_timer(s).timeout


func foes(z: float, n: int, gap := 0.8) -> Array:
	main.clear_enemies()
	p = main.player
	p.global_position = Vector3(0, 0.1, 3)
	p.velocity = Vector3.ZERO
	p.face_yaw = 0.0
	p.cooldowns = [0.0, 0.0]
	p.combo_step = 0
	main.camera_rig.yaw = 0.0
	for t in main.toys:
		if t != p:
			t.global_position = Vector3(9, 0.1, 9)
	var before: Array = main.get_tree().get_nodes_in_group("enemies")
	for j in n:
		main._spawn_enemy(Vector3((j - (n - 1) / 2.0) * gap, 0, z), 0)
	var fresh: Array = main.get_tree().get_nodes_in_group("enemies").filter(func(e): return not before.has(e))
	for e in fresh:
		e.hp = 900.0
	await wait(0.3)
	return fresh


func hurt(list: Array) -> Array:
	return list.map(func(e): return snappedf(900.0 - e.hp, 0.1) if is_instance_valid(e) else 900.0)


func sum(a: Array) -> float:
	return a.reduce(func(x, y): return x + y, 0.0)


func shot(name: String, from := Vector3(3.4, 1.4, 0.4), at := Vector3(0, 0.6, -1.2), fov := 45.0) -> void:
	if not folder.begins_with("/") or DisplayServer.get_name() == "headless":
		return
	main._save_shot("%s/%s_play.png" % [folder, name])
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = fov
	cam.global_position = p.global_position + from
	cam.look_at(p.global_position + at)
	cam.make_current()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	main._save_shot("%s/%s.png" % [folder, name])
	cam.queue_free()
	main.camera_rig.find_children("*", "Camera3D", true, false)[0].make_current()


## Every move on the wheel, once: does it start, end, and leave him able to fight?
func every_move() -> void:
	for t in main.toys:  # out of the pictures
		if t != p:
			t.set_physics_process(false)
	for slot in ["u", "i", "o"]:
		for e in G.LOADOUTS[p.kit_id][slot]:
			var id: String = e if e is String else e.get("id", "")
			var ab: Dictionary = move(id)
			var list := await foes(1.2, 2)
			p.ult = 100.0
			p._start_ability(ab)
			await wait(ab.get("beat", ab["dur"] / 3.0) + 0.12)
			await shot("move_" + ab["name"].replace(" ", "_"))
			await wait(ab["dur"] + 0.5)
			check("%s plays and ends %s" % [ab["name"], hurt(list)], p.state == p.S.FREE)


func move(id: String) -> Dictionary:
	match id:
		"weapon": return G.weapons(p.kit_id)[p.weapon_i]["ability"]
		"own0": return p.KITS[p.kit_id]["abilities"][0]
		"own1": return p.KITS[p.kit_id]["abilities"][1]
		"ult": return p.KITS[p.kit_id]["ult"]
	return G.MOVES[id]


func hold_light(secs: float) -> void:
	p.set_touch_light(true)
	p.press("light")
	await wait(secs)
	p.set_touch_light(false)


func _paddington() -> void:
	main.replace_toy("paddington")
	p = main.player
	check("he has a body of his own, two revolvers and twelve rounds", p.model.has_node("Bruin") and p.arms.size() == 2 and p.rounds == 12)
	check("no Welly Stomp: he hasn't any wellies", not G.LOADOUTS["paddington"]["u"].has("WELLY STOMP"))

	var list := await foes(-5.0, 1)
	p.press("light")
	await wait(0.10)
	await shot("witness_shot")
	await wait(0.6)
	check("one press is one round, 8 m off %s" % [hurt(list)], hurt(list)[0] >= 12.9 and p.rounds == 11)
	list = await foes(-5.0, 1)
	p.rounds = 12
	await hold_light(1.25)
	await shot("witness_auto")
	await wait(0.4)
	var spent: int = 12 - p.rounds
	check("held down they alternate and keep going (%d rounds, %s)" % [spent, hurt(list)], spent >= 5 and hurt(list)[0] >= 60.0)
	p.rounds = 1
	list = await foes(-5.0, 1)
	await hold_light(0.75)
	await shot("witness_reload")
	await wait(1.0)
	check("empty, he loads them himself (%d)" % p.rounds, p.rounds >= 10)
	p.rounds = 3
	await wait(4.4)
	check("and tops them up when it's quiet", p.rounds == 12)

	list = await foes(-4.0, 1)
	p.press("heavy")
	await wait(0.42)
	await shot("witness_fan")
	await wait(1.0)
	var plain: float = sum(hurt(list))
	check("K empties six (%.0f, %d left)" % [plain, p.rounds], p.rounds == 6 and plain >= 70.0)

	# the research
	list = await foes(-4.0, 3)
	p._start_ability(G.MOVES["STUDY"])
	await wait(0.2)
	await shot("study")
	await wait(0.7)
	await shot("study_marks", Vector3(0.7, 1.3, 1.6), Vector3(0, 0.7, -4.0), 40.0)
	check("the scanner marks all three", list.all(func(e): return e.weak != null))
	var hp0: float = list[1].hp
	p.press("light")
	await wait(0.6)
	var best: float = hurt(list).max()
	check("a round into the mark does double and a bit (%.0f)" % best, best >= 13.0 * p.might * 1.95)
	list = await foes(-4.0, 1)
	list[0].take_hit(10.0, 0.0, Vector3.ZERO, false, {})
	var cold: float = hurt(list)[0]
	Research.study(p, list[0], 10.0, 3)
	list[0].take_hit(10.0, 0.0, Vector3.ZERO, false, {})
	check("any other blow hits a studied soldier harder too (%.1f, then %.1f)" % [cold, hurt(list)[0] - cold], hurt(list)[0] - cold > cold * 1.2)

	list = await foes(-4.0, 3)
	var x0: float = p.global_position.x
	p.rounds = 12
	p.press("ability_1")
	await wait(0.30)
	await shot("crossfire")
	await wait(0.9)
	check("Crossfire throws him sideways %.1f m, still shooting %s" % [absf(p.global_position.x - x0), hurt(list)], absf(p.global_position.x - x0) > 2.5 and sum(hurt(list)) >= 80.0)

	p.equip_weapon(1)
	list = await foes(-2.0, 3)
	for j in 3:
		list[j].global_position = Vector3(0, 0, -2.0 - j * 1.6)
	p.press("light")
	await wait(0.2)
	await shot("verdict_shot")
	await wait(0.9)
	check("Long Verdict goes through a line of them %s" % [hurt(list)], hurt(list).all(func(h): return h >= 30.0) and p.rounds == 5)
	list = await foes(-7.0, 1)
	p.press("heavy")
	await wait(0.5)
	await shot("verdict_heavy")
	await wait(1.0)
	check("its aimed round %s" % [hurt(list)], hurt(list)[0] >= 70.0)
	list = await foes(-7.0, 1)
	p.press("ability_1")
	await wait(0.6)
	await shot("last_word")
	await wait(1.0)
	check("Last Word %s" % [hurt(list)], hurt(list)[0] >= 110.0)
	p.equip_weapon(0)

	list = await foes(-3.0, 6, 1.3)
	p.ult = 100.0
	p._start_ability(G.MOVES["CASE CLOSED"])
	await wait(0.6)
	await shot("case_ring", Vector3(4.5, 2.6, 3.5), Vector3(0, 0.4, -1.5), 50.0)
	await wait(0.9)
	await shot("case_closed", Vector3(4.5, 2.6, 3.5), Vector3(0, 0.4, -1.5), 50.0)
	await wait(2.2)
	check("Case Closed goes through all six %s" % [hurt(list)], hurt(list).all(func(h): return h >= 50.0) and p.state == p.S.FREE)
	await every_move()


func _waddle() -> void:
	main.replace_toy("waddle")
	p = main.player
	check("he has a body of his own and a blade on each flipper", p.model.has_node("Pip") and p.arms.all(func(a): return a.get_children().any(func(c): return c.name.begins_with("Weapon"))))
	var list := await foes(1.5, 3)
	for i in 4:
		p.press("light")
		await wait([0.12, 0.2, 0.42, 0.5][i])
		if i == 2:
			await shot("slip_roll")
	await shot("slip_low")
	await wait(0.7)
	check("J, four cuts with the flippers %s" % [hurt(list)], sum(hurt(list)) >= 110.0)
	list = await foes(1.2, 3)
	p.press("heavy")
	await wait(0.36)
	await shot("slip_heavy")
	await wait(0.9)
	check("K, both blades shut like shears %s" % [hurt(list)], hurt(list).max() >= 44.0)
	list = await foes(-1.0, 3)
	for j in 3:
		list[j].global_position = Vector3(0, 0, -0.5 - j * 1.3)
	var z0: float = p.global_position.z
	p.press("ability_1")
	await wait(0.32)
	await shot("torpedo", Vector3(4.4, 1.6, -1.0), Vector3(0, 0.5, -1.0))
	await wait(0.9)
	check("Torpedo goes %.1f m, through them %s" % [z0 - p.global_position.z, hurt(list)], z0 - p.global_position.z > 6.0 and hurt(list).all(func(h): return h > 20.0))

	p.equip_weapon(1)
	list = await foes(-6.0, 1)
	p.press("light")
	await wait(0.16)
	await shot("harpoon")
	await wait(0.7)
	check("J fires a harpoon 9 m %s" % [hurt(list)], hurt(list)[0] >= 25.0)
	list = await foes(-5.0, 1)
	var far: float = list[0].global_position.distance_to(p.global_position)
	p.press("heavy")
	await wait(0.42)
	await shot("hook")
	await wait(0.9)
	var near: float = list[0].global_position.distance_to(p.global_position)
	check("K hooks him and drags him in, %.1f m to %.1f m" % [far, near], near < far - 3.0)
	list = await foes(-4.0, 5, 1.6)
	p.press("ability_1")
	await wait(0.4)
	await shot("deep_haul", Vector3(4.2, 2.4, 2.5), Vector3(0, 0.4, -2.0), 52.0)
	await wait(1.0)
	var got: int = list.filter(func(e): return e.global_position.distance_to(p.global_position) < 5.0).size()
	check("Deep Haul brings in %d of 5" % got, got >= 4)

	# fish
	p.equip_weapon(0)
	Larder.tummy = 3.0
	Larder.bucket = 0
	p.ult = 10.0
	var charge: float = p.ult
	p._start_ability(move("own1"))
	await wait(0.42)
	await shot("fish_onion")
	await wait(0.8)
	check("two fish go down him (%.0f), and his ultimate charges" % Larder.tummy, is_equal_approx(Larder.tummy, 5.0) and p.ult > charge)
	Larder.drop(main, p.global_position + Vector3(0.5, 0, -0.5))
	await shot("fish_on_the_ground", Vector3(1.6, 1.0, 0.8), Vector3(0.4, 0.1, -0.5))
	await wait(1.2)
	check("a fish on the ground gets picked up (%.0f in him, %d in the bucket)" % [Larder.tummy, Larder.bucket], Larder.tummy + Larder.bucket >= 5.99)
	Larder.tummy = 0.0
	list = await foes(1.6, 3)
	p._start_ability(move("ult"))
	await wait(3.0)
	var empty: float = sum(hurt(list))
	Larder.tummy = 6.0
	list = await foes(1.6, 3)
	p._start_ability(move("ult"))
	await wait(0.62)
	await shot("secret_weapon")
	await wait(2.6)
	check("Secret Weapon: %.0f hungry, %.0f with six fish in him" % [empty, sum(hurt(list))], sum(hurt(list)) > empty * 1.8 and Larder.tummy < 1.1)
	await every_move()


func _pal() -> void:
	main.replace_toy("sheepy")
	p = main.player
	for t in main.toys:
		if t != p:
			t.set_physics_process(false)
	Larder.tummy = 6.0
	var k: int = G.weapons("sheepy").map(func(w): return w["look"]).find("waddle")
	# the cutscene, frame by frame
	var list := await foes(-3.0, 2)
	main.set_meta("show_flip", true)
	p.equip_weapon(k)
	main.remove_meta("show_flip")
	check("Sheepy has Waddle in his arm", p.has_pal() and p.rig_anim.held(1) != null and p.rig_anim.held(1).pal != null)
	var s: FlipScene = main.get_children().filter(func(c): return c is FlipScene)[0]
	check("the cutscene holds the world still", main.get_tree().paused and main.hud.cinema)
	for when in [0.1, 0.6, 0.98, 1.2, 1.6, 2.1, 2.5, 2.65, 2.78, 2.9, 3.3, 4.0]:
		while is_instance_valid(s) and s.t < when:
			await main.get_tree().process_frame
		if folder.begins_with("/") and DisplayServer.get_name() != "headless" and is_instance_valid(s):
			await RenderingServer.frame_post_draw
			main._save_shot("%s/flip_%03d.png" % [folder, int(when * 100)])
	while is_instance_valid(s):
		await main.get_tree().process_frame
	check("and gives it back", not main.get_tree().paused and not main.hud.cinema and p.model.visible and p.visible and main.camera_rig.cam.current)
	# rapid fire
	list = await foes(-3.0, 1)
	Larder.tummy = 6.0
	await hold_light(1.5)
	await shot("rapid")
	await wait(0.3)
	var spent: float = 6.0 - Larder.tummy
	check("J, held: rapid fire %s for %.2f of a fish" % [hurt(list), spent], hurt(list)[0] >= 50.0 and spent > 0.08 and spent < 0.4)
	# the stream
	list = await foes(-1.0, 1)
	Larder.tummy = 6.0
	p.set_touch_heavy(true)
	p.press("heavy")
	await wait(1.5)
	await shot("stream")
	await wait(0.5)
	p.set_touch_heavy(false)
	var after: float = sum(hurt(list))
	spent = 6.0 - Larder.tummy
	check("K, held: a constant stream %.0f, %.2f of a fish in 2 s" % [after, spent], after >= 60.0 and spent > 0.12 and spent < 0.35)
	await wait(0.6)
	var stopped: float = sum(hurt(list))
	await wait(0.5)
	check("and stops when he lets go", is_equal_approx(sum(hurt(list)), stopped) and p.state == p.S.FREE)
	# long after a meal
	check("a full tummy is %d shots or %d s of stream" % [roundi(6.0 / Larder.SHOT), roundi(6.0 / Larder.STREAM)], 6.0 / Larder.SHOT >= 300.0 and 6.0 / Larder.STREAM >= 50.0)
	# empty: he's fed from the bucket
	list = await foes(-3.0, 1)
	Larder.tummy = 0.0
	Larder.bucket = 3
	p.press("light")
	await wait(0.4)
	await shot("feeding")
	await wait(0.8)
	check("empty, he's fed from the bucket (%.1f in him, %d left)" % [Larder.tummy, Larder.bucket], Larder.tummy >= 0.9 and Larder.bucket < 3)
	Larder.tummy = 6.0
	list = await foes(-0.5, 4)
	p.press("ability_1")
	await wait(0.52)
	await shot("full_release")
	await wait(1.0)
	check("Full Release costs two fish and floors them %s" % [hurt(list)], hurt(list).filter(func(h): return h >= 40.0).size() >= 2 and is_equal_approx(Larder.tummy, 4.0))
	# the real Waddle, when he's in the squad
	for t in main.toys:
		t.set_physics_process(true)
	var other: int = 1 if main.toys[0] == p else 0
	p.equip_weapon(0)
	var was: String = main.toys[other].kit_id
	main.switch_to(other)
	main.replace_toy("waddle")
	main.switch_to(main.toys.find(p))
	await wait(0.2)
	p = main.player
	var w = main.toys[other]
	p.equip_weapon(k)
	await wait(0.3)
	check("he picks up the Waddle from the squad (%s was there)" % was, w.kit_id == "waddle" and w.carried_by == p and not w.model.visible)
	var hp: float = w.hp
	w.receive_hit(30.0, null, true)
	check("nobody can hurt him there", w.hp == hp and w.global_position.distance_to(p.global_position) < 0.5)
	p.equip_weapon(0)
	await wait(0.2)
	check("and puts him down again", w.carried_by == null and w.model.visible and w.collision_layer == 4)
	p.equip_weapon(k)
	await wait(0.2)
	main.switch_to(other)
	await wait(0.4)
	check("choosing Waddle sets him free, and Sheepy has his sword back", w.carried_by == null and w.model.visible and main.player == w and p.weapon_i == 0)
