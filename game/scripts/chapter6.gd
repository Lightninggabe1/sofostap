extends "res://scripts/chapter_base.gd"
## Chapter 6: The Green Storm (design/chapter6-plan.md). The Tonkinese kingdom has split after
## the king's death, and the Wilden State, an army grown from living plants, comes out of
## Glenwood Forest on a stormy day to march a victory parade through Glenwood. The rebuilt
## palace holds.
##
## One connected map (land6.gd), north to south: palace, village, stream and bridge, fields
## and hedgerows, forest and the Wilden camp. Four teams at once, each helping the others:
##   LINE    (Ellen, William, Sheepy, Snorlax, Chockles)  hold the three hedgerows beside Rai's
##           army, then the bridge against Colonel Thump's beetle charge (bloom6.gd)
##   FIRE    (Rudolph, Thor, Vanilia, Rocket)  Rocket rigs the firebreak, Thor turns the wind
##           from the windmill, then the catapults the forest team marked are wrecked
##   VILLAGE (Little Bright, Sophie, Melon, Bruno)  lead 8 villagers up to the palace, heal the
##           home guard, put out the chapel roof, beat the raiders
##   FOREST  (Edith, Hedwig, Lasagna, Haneda)  sneak into the Wilden camp: Hedwig marks the
##           catapults, Edith takes Hask's Victory Parade plan, Haneda cuts the drumskins,
##           Lasagna slides the plan out to Rai
## Then the Grand Bloom, Governor Hask's walking parade-tree (bloom6.gd).
## Lanterns and boss fights (souls6.gd): checkpoint lanterns, thorn arenas, boss bars.
## Weather and fire: storm6.gd. Nothing can fail for good.

const Land := preload("res://scripts/land6.gd")
const StormScript := preload("res://scripts/storm6.gd")
const SoulsScript := preload("res://scripts/souls6.gd")
const BloomScript := preload("res://scripts/bloom6.gd")

const F := "glenwood"
const ORIGIN := {"glenwood": Vector3.ZERO}
const FLOOR_NAMES := {"glenwood": "GLENWOOD"}
const MOON := Color(0.3, 0.36, 0.78)
const WILDEN := Color(0.42, 0.62, 0.3)  # moss-green creature skin
const PUFF := Color(0.55, 0.7, 0.4)  # leaves, not dust, when a Wilden soldier turns up
const Scans := preload("res://scripts/scans.gd")
const TEAMS := [
	{"id": "line", "name": "LINE", "toys": ["ellen", "william", "sheepy", "snorlax", "chockles"], "col": Color(0.6, 0.7, 1.0), "yaw": PI},
	{"id": "fire", "name": "FIRE", "toys": ["rocket", "thor", "rudolph", "vanilia"], "col": Color(1.0, 0.6, 0.3), "yaw": PI},
	{"id": "village", "name": "VILLAGE", "toys": ["littlebright", "sophie", "melon", "bruno"], "col": Color(0.6, 1.0, 0.7), "yaw": 0.0},
	{"id": "forest", "name": "FOREST", "toys": ["edith", "hedwig", "haneda", "lasagna"], "col": Color(0.75, 0.9, 0.55), "yaw": -PI * 0.5},
]
const TEAM_NAMES := {"line": "THE HEDGEROWS", "fire": "THE FIELDS", "village": "GLENWOOD VILLAGE", "forest": "GLENWOOD FOREST"}
const LANTERN_NAMES := {"gate": "the palace gate", "green": "the village green", "bridge": "the bridge", "mill": "the windmill", "forest": "the forest edge"}
## The villagers to lead out: [id, where they wait, colour, the way out to the lane or road].
## They walk the road to the gate square and stay there (design/ch6-village-plan.md).
const VILLAGERS := [
	["family", Vector3(-15.5, 0, -107.5), Color(0.86, 0.7, 0.55), [Vector2(-14, -103.5), Vector2(-14, -90)]],
	["baker", Vector3(17.5, 0, -83.0), Color(0.95, 0.92, 0.85), [Vector2(16, -86), Vector2(16, -90)]],
	["weaver", Vector3(-39.0, 0, -103.0), Color(0.7, 0.6, 0.8), [Vector2(-38, -99.5), Vector2(-38, -90)]],
	["chapel", Vector3(32.5, 0, -112.0), Color(0.9, 0.8, 0.6), [Vector2(20.5, -112), Vector2(16, -112), Vector2(-1.5, -112)]],
	["smith", Vector3(-29.0, 0, -80.5), Color(0.5, 0.45, 0.4), [Vector2(-30, -82.5), Vector2(-30, -90)]],
	["green", Vector3(-28.0, 0, -96.5), Color(0.95, 0.75, 0.8), [Vector2(-28, -90)]],
	["lane", Vector3(36.0, 0, -84.5), Color(0.7, 0.85, 0.95), [Vector2(36, -90)]],
	["orchard", Vector3(-52.0, 0, -100.0), Color(0.9, 0.85, 0.5), [Vector2(-52, -90)]],
]
## Where the people you lead out wait, safe, in the gate square.
const GATHER := [
	Vector3(-10, 0, -140), Vector3(-8.5, 0, -138.5), Vector3(-11.5, 0, -137), Vector3(-7, 0, -141.5),
	Vector3(8.6, 0, -138.6), Vector3(10.2, 0, -137.4), Vector3(11, 0, -140.5), Vector3(9.6, 0, -142.4),
]
const WOUNDED := [Vector3(-26, 0, -100), Vector3(-17, 0, -101), Vector3(-24, 0, -95)]

var land  # land6.gd
var storm  # storm6.gd
var souls  # souls6.gd
var bloom  # bloom6.gd
var catapults: Array = []  # {node, wreck, crew, down, at}, filled by land6
var mill_sails: Node3D
var villagers := {}  # id -> plush
var saved := 0
var healed := 0
var guards: Array = []
var firebreaks := 0
var cat_t := [6.0, 11.0, 16.0]
var line_wave := 0
var line_foes: Array = []
var line_lull := 0.0  # how long the last few of a wave have hung about
var village_raid := 0
var village_foes: Array = []
var field_fires := 0
var freeze_t := 0.0
var follow_cd := 0.0
var cine_skip := false
var cine_cam: Camera3D
var rai = null
var thistle = null
var fight_test := false
var peace := false  # free roam (roam.gd): the same land on a quiet day, nobody wounded, nothing burning
var t0 := 0.0  # when the teams started (for the timings)
var lasagna_plan: Node3D


func _init() -> void:
	origin = ORIGIN
	floor_names = FLOOR_NAMES
	one_map = true
	ambience = "amb_storm"
	assault_jobs = ["line_held", "fire_done", "village_done", "forest_done"]
	cur_floor = F
	reflex = true


# ---------- setup ----------

func build() -> void:
	storm = StormScript.new(self)
	add_child(storm)
	storm.build()
	_make_areas()
	land = Land.new(self)
	land.build()
	preload("res://scripts/village6.gd").new(self).build()  # the village, dressed by hand
	preload("res://scripts/camp6.gd").new(self).build()  # the Wilden camp, dressed by hand
	preload("res://scripts/fields6.gd").new(self).build()  # the bridge and the fields, dressed by hand
	preload("res://scripts/mill6.gd").new(self).build()  # the windmill and the farm, dressed by hand
	preload("res://scripts/palace6.gd").new(self).build()  # the palace, dressed by hand
	stairs[F] = Vector3(0, 0, 106)
	souls = SoulsScript.new(self)
	add_child(souls)
	souls.build()
	bloom = BloomScript.new(self)
	add_child(bloom)
	bloom.build()
	_build_village_jobs()
	_build_fire_jobs()
	_build_forest_jobs()
	_starting_fires()
	if OS.get_environment("SOFO_ZFIGHT") != "":
		Scans.zfights(floors)
	nature_start(storm.sun)
	if OS.get_environment("SOFO_SOLIDAUDIT") == "":
		Perf.merge_static(floors[F], 128.0, true)  # big cells, plain colours baked together: fewer draw calls on a phone
		nature_grow(Rect2(-150, -200, 300, 400), [floors[F]])
	_make_fade()
	# everyone starts on the palace wall-walk and in the gate for the opening
	var k := 0
	for d in TEAMS:
		for id in d["toys"]:
			var t = main._add_toy(id, Land.PALACE + Vector3((k % 9) * 1.5 - 6.0, 0.1, 20.0 + (k / 9) * 1.5))
			t.reparent(floors[F])
			everyone.append(t)
			k += 1
	_toy("edith").set_meta("shadow", true)  # guards can't see her from behind
	main.toys = everyone.slice(0, 5)
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": F, "idx": 0})
	_show_floor(F)


func start() -> void:
	main.hud.mission = self
	main.camera_rig.yaw = PI
	main.camera_rig.cam.far = 460.0
	main.hud.show_banner("CHAPTER 6", "Glenwood · The Green Storm", 3.0)
	_objective("")
	await get_tree().create_timer(0.5).timeout
	if OS.get_environment("SOFO_AREASHOTS") != "":
		return  # pictures only: the cutscene camera would take over
	if OS.get_environment("SOFO_SOLIDAUDIT") != "":
		await get_tree().physics_frame
		await get_tree().physics_frame
		await Scans.solid_audit(floors[F])
		_spawn_check()
		get_tree().quit()
		return
	await _opening()
	_to_posts()
	stage = "infiltrate"
	t0 = Time.get_ticks_msec() / 1000.0
	team_i = -1
	switch_team(0)
	main.camera_rig.yaw = PI
	await _fade(false)
	_line_wave(1)
	_village_raid(1)
	radio("RAI", "Line team, with me! Hold this hedge as long as you can!", 3.5, true)
	main.hud.show_hint("Tabs switch teams · light lanterns (you wake there)")


## Look round the whole map once while the loading cover is up, so nothing stutters later.
func warm_up(cam: Camera3D) -> void:
	var wc := Camera3D.new()
	wc.far = 460.0
	add_child(wc)
	wc.make_current()
	for p in [Land.PALACE + Vector3(0, 4, 26), Land.VILLAGE + Vector3(0, 3, 0), Vector3(0, 3, -30), Vector3(0, 3, 50), Land.CAMP + Vector3(0, 3, -20), Land.MILL + Vector3(6, 3, 6)]:
		for yaw in [0.0, PI * 0.5, PI, PI * 1.5]:
			wc.global_transform = Transform3D(Basis(Vector3.UP, yaw), p)
			await get_tree().process_frame
	main.load_step("Glenwood")
	if cam:
		cam.make_current()
	wc.queue_free()


func team_id() -> String:
	if team_i < 0 or stage != "infiltrate":
		return ""
	return teams[team_i]["def"]["id"]


func team_start(team: String) -> Vector3:
	match team:
		"line":
			return Land.RAI + Vector3(0, 0, 2)
		"fire":
			return Vector3(-40, 0, 28)
		"village":
			return Land.GREEN + Vector3(6, 0, 4)
		"forest":
			return Land.FOREST_HIDE
	return Land.PALACE + Vector3(0, 0, 22)


func _to_posts() -> void:
	for tm in teams:
		var id: String = tm["def"]["id"]
		var at := team_start(id)
		var k := 0
		for t in tm["toys"]:
			t.global_position = at + Vector3((k % 3) * 1.4 - 1.4, 0.2, (k / 3) * 1.4)
			t.velocity = Vector3.ZERO
			t.face_yaw = tm["def"]["yaw"]
			t.ai_post = t.global_position if id == "line" else null
			k += 1


## The forest team hides in the ferns until they move.
func in_lobby(t) -> bool:
	return (t.global_position - Land.FOREST_HIDE).length() < 4.0


func _process(delta: float) -> void:
	_radio_tick(delta)
	if mill_sails:
		mill_sails.rotation.z += delta * (0.25 if not jobs.get("wind") else 0.9)
	var p = main.player
	if p == null:
		return
	match stage:
		"infiltrate":
			var tid := team_id()
			brawl = tid == "line" or (tid == "village" and not village_foes.is_empty()) or (tid == "fire" and _near_line())
			_warnings_tick(delta)
			_loud_tick()
			_line_tick()
			_village_tick()
			_catapult_tick(delta)
			_freeze_far(delta)
			_follow_tick(delta)
			storm.set_darkness(0.25 + 0.12 * _done_count())
		"assault":
			brawl = true
			_freeze_far(delta)
	_prompt_tick(delta)


func _done_count() -> int:
	var n := 0
	for j in assault_jobs:
		if jobs.get(j, false):
			n += 1
	return n


func _near_line() -> bool:
	return main.player != null and main.player.global_position.z > 0.0 and main.player.global_position.z < 100.0


func intensity() -> float:
	if stage == "assault":
		return 1.0
	if stage != "infiltrate":
		return 0.2
	if team_id() == "forest" and not loud.get(F, false):
		return _worry(F)
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and (e.global_position - main.player.global_position).length() < 18.0:
			n += 1
	return clampf(0.3 + n / 4.0, 0.0, 1.0)


func can_rest() -> bool:
	var p = main.player
	if p == null:
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and not e.unaware and (e.global_position - p.global_position).length() < 18.0:
			return false
	return true


## Soldiers far from the team you're playing wait where they are (they'd otherwise march
## across the whole map to the team you're playing). They pick up again when you come back.
func _freeze_far(delta: float) -> void:
	freeze_t -= delta
	if freeze_t > 0.0:
		return
	freeze_t = 0.5
	var p = main.player
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var far: bool = (e.global_position - p.global_position).length() > 62.0 and not e.has_meta("never_freeze")
		e.process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT


## Anyone more than 14 m from the toy you're playing (stuck behind a hedge, left on the far
## bank) is brought back beside you. Not during the line's big fights, where they spread out.
func _follow_tick(delta: float) -> void:
	follow_cd -= delta
	if follow_cd > 0.0:
		return
	follow_cd = 0.5
	var p = main.player
	if p == null or brawl:
		return
	var k := 0
	for t in main.toys:
		if t == p or t.is_down():
			continue
		k += 1
		var d: Vector3 = t.global_position - p.global_position
		if d.length() > 14.0 or absf(d.y) > 3.0:
			var back := Vector3(sin(p.face_yaw), 0, cos(p.face_yaw))
			var side := Vector3(back.z, 0, -back.x)
			t.global_position = p.global_position + back * 1.6 + side * (k - 2) * 1.0 + Vector3(0, 0.3, 0)
			t.velocity = Vector3.ZERO
			FX.puff(t.global_position + Vector3(0, 0.6, 0), Color(0.85, 0.85, 0.95), 6)


func hud_extra(hud, sz: Vector2) -> void:
	souls.draw(hud, sz)


func on_wipe() -> void:
	souls.on_wipe()


## Every point a toy or a villager is put at, checked against solid things (SOFO_SOLIDAUDIT=1).
func _spawn_check() -> void:
	var pts := {}
	for d in TEAMS:
		pts["start_" + d["id"]] = team_start(d["id"])
	for id in Land.LANTERNS:
		pts["lantern_" + id] = Land.LANTERNS[id] + Vector3(0.9, 0, 0.9)  # souls6.wake_point
	for i in GATHER.size():
		pts["gather_%d" % i] = GATHER[i]
	for i in WOUNDED.size():
		pts["wounded_%d" % i] = WOUNDED[i]
	for s in spots:
		pts["spot_" + s["id"]] = s["pos"]
	Scans.spawn_check(floors[F], pts)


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


# ---------- the Wilden look: all plants, nothing made ----------

func _dress(e) -> void:
	if e.skin:
		e.skin.albedo_color = WILDEN.darkened(0.06 * e.rank)
	var leaf: Material = land.m("leaf")
	var bark: Material = land.m("bark")
	var head: Node3D = e.model.get_meta("head")
	var body: Node3D = e.model.get_meta("body")
	for side in [-1.0, 1.0]:
		var ear := Plush.blob(head, leaf, Vector3(side * 0.17, 0.12, 0.02), Vector3(0.05, 0.13, 0.03), 8)
		ear.rotation.z = side * -0.6
	Plush.blob(body, bark, Vector3(0, 0.55, 0.02), Vector3(0.27, 0.1, 0.22), 10)  # a bark shoulder plate
	Plush.blob(body, land.m("moss"), Vector3(0, 0.3, 0.26), Vector3(0.09, 0.12, 0.09), 8)  # the seed-pod tail
	# rank wear grown, not made: bark top hats, dark leaf sunglasses
	for c in head.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh is CylinderMesh:
			mi.material_override = bark
	if e.rank == 1 or e.rank == 3:
		for c in head.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).position.z < -0.17 and (c as MeshInstance3D).position.y > 0.02:
				(c as MeshInstance3D).material_override = Plush.gloss(Color(0.05, 0.14, 0.06))
	if e.kind == "ranged":
		# spore-pot throwers carry a gourd on their back
		Plush.blob(body, Perf.mat(Color(0.75, 0.62, 0.3), 0.8), Vector3(0, 0.55, 0.3), Vector3(0.13, 0.16, 0.13), 10)
	elif e.kind == "shield":
		var sh := Plush.blob(body, land.m("reed"), Vector3(0.0, 0.45, -0.3), Vector3(0.26, 0.3, 0.04), 10)
		sh.name = "ReedShield"


func _reinforcement(_f: String, i: int) -> void:
	_wilden(stairs[F] + Vector3((i % 3) * 1.4 - 1.4, 0, (i / 3) * 1.4), 0, "ranged" if i % 4 == 3 else "melee")


func _wilden(at: Vector3, rank: int, kind := "melee"):
	return _soldier(F, rank, at, kind, PUFF)


## Hask's herald for the opening: a Wilden in a leaf cape with his long scroll and Hask's banner.
## Scenery only, gone after his proclamation.
func _herald(at: Vector3) -> Node3D:
	var mdl: Node3D = Plush.make_guard(0)
	var skin := (mdl.get_meta("skin") as StandardMaterial3D).duplicate() as StandardMaterial3D
	skin.albedo_color = Color(0.42, 0.62, 0.3)
	var old = mdl.get_meta("skin")
	for mi in mdl.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override == old:
			(mi as MeshInstance3D).material_override = skin
	var head: Node3D = mdl.get_meta("head") if mdl.has_meta("head") else null
	if head:
		for side in [-1.0, 1.0]:
			var ear := Plush.blob(head, land.m("leaf"), Vector3(side * 0.17, 0.12, 0.02), Vector3(0.05, 0.13, 0.03), 8)
			ear.rotation.z = side * -0.6
	Plush.blob(mdl, land.m("leaf_dark"), Vector3(0, 0.62, 0.16), Vector3(0.36, 0.42, 0.08), 10)  # the cape
	var scroll := Plush.blob(mdl, _mat(Color(0.95, 0.92, 0.8)), Vector3(0, 0.85, -0.32), Vector3(0.3, 0.38, 0.02), 8)  # unrolled, read aloud
	scroll.rotation.x = -0.4
	var flag := Plush.blob(mdl, _mat(Color(0.86, 0.7, 0.2)), Vector3(0.75, 2.25, 0), Vector3(0.3, 0.26, 0.02), 6)  # Hask's gold
	flag.rotation.y = PI * 0.5
	floors[F].add_child(mdl)
	mdl.global_position = at
	mdl.rotation.y = 0.0  # facing the fields and the palace
	var pole := _cyl(F, 0.03, 0.03, 2.6, at + Vector3(0.45, 1.3, 0), _mat(Color(0.3, 0.2, 0.12)), 6, false)
	pole.reparent(mdl)
	return mdl


## A Thornknight: a big Wilden elite in bark plate whose heavy swings pause before they land.
## Learn the pause, dodge or parry, and punish the long recovery.
func thornknight(at: Vector3):
	var e = _wilden(at, 2, "melee")
	e.max_hp = 260.0
	e.hp = 260.0
	e.stagger_max = 150.0
	e.windup_time = 1.3
	e.damage = 24.0
	e.speed *= 0.8
	e.model.scale *= 1.3
	_named(e, "THORNKNIGHT", Color(0.75, 0.95, 0.6))
	return e


# ---------- the opening: "the forest is moving" ----------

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


func _opening() -> void:
	cine_skip = false
	cine_cam = Camera3D.new()
	cine_cam.far = 600.0
	add_child(cine_cam)
	cine_cam.make_current()
	main.hud.cinema = true
	# the treeline creeps forward: a row of walking trees in the forest edge
	var walkers: Array = []
	for k in 6:
		var w := Node3D.new()
		floors[F].add_child(w)
		w.global_position = Vector3(-60 + k * 24, 0, 124)
		_kit(w, "nature/CommonTree_1.gltf", Vector3.ZERO, randf() * TAU, 2.2)
		walkers.append(w)
	# 1: high over the palace gate, looking south over the village to the forest
	_shot(Land.PALACE + Vector3(-10, 14, 22), Vector3(0, 2, 40), 46.0, Vector3(8, -2, 6), 7.0)
	await _say("BRUNO", "Grey morning. Storm coming in off the sea, by the look of it.", 3.4)
	await _say("HEDWIG", "Bruno. The forest. Look at the forest.", 3.0)
	# 2: the treeline, from the fields: it moves
	_shot(Vector3(10, 3, 70), Vector3(0, 6, 124), 40.0, Vector3(0, 0, 12), 7.0)
	for w in walkers:
		var tw := create_tween()
		tw.tween_property(w, "global_position:z", (w as Node3D).global_position.z - 7.0, 7.0)
	SFX.play("war_drum", -2.0)
	await _cine_wait(1.6)
	SFX.play("war_drum", -2.0)
	await _say("HEDWIG", "The trees are WALKING. And there are soldiers between them. Green ones.", 3.6)
	# 3: the herald on the road, his proclamation
	var herald := _herald(Vector3(0, 0, 106))
	_shot(Vector3(4, 1.6, 98), Vector3(0, 1.4, 106), 38.0)
	await _say("WILDEN HERALD", "Hear ye! His Magnificence Governor Bolko Hask, first and finest of the Wilden State, will hold his VICTORY PARADE through Glenwood at noon!", 5.0)
	await _say("WILDEN HERALD", "Please clear the road. Bunting is encouraged.", 3.0)
	herald.queue_free()  # he goes back to the treeline
	# 4: the first resin balls arc over and set the wheat alight
	_shot(Vector3(-20, 8, 20), Vector3(0, 0, 60), 48.0, Vector3(0, 2, -6), 6.0)
	for k in 3:
		_resin_ball(Land.CATAPULTS[k], Vector3(-50 + k * 50, 0, 88 - k * 6))
		await _cine_wait(0.5)
	await _cine_wait(2.0)
	await _say("RAI", "Commander-General Rai, Moonlit Army! Regiments to the hedgerows! SOFOSTAP: we need you everywhere at once.", 4.5)
	await _say("DRAGON", "You heard him. Four teams. Line, fire, village, forest. I'll be up top. GO.", 4.0)
	for w in walkers:
		(w as Node3D).queue_free()
	await _fade(true)
	main.hud.cinema = false
	cine_cam.queue_free()
	main.camera_rig.cam.make_current()


# ---------- fires and resin balls ----------

func _starting_fires() -> void:
	storm.fire("chapel", Land.CHAPEL + Vector3(0, 5.2, 2), 3.0)
	storm.fire("wheat_a", Vector3(-70, 0, 96), 4.0)
	storm.fire("wheat_b", Vector3(60, 0, 88), 4.0)
	storm.fire("farm_roof", Land.FARM + Vector3(-6, 6.5, -6), 2.5)
	storm.fire("cottage", Vector3(46, 4.5, -122), 2.5)


## A burning resin ball from a catapult: a lobbed glowing gourd; where it lands the wheat burns
## (a few fires at most) and anyone close is knocked about.
func _resin_ball(from: Vector3, to: Vector3) -> void:
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	ball.mesh = sm
	ball.material_override = _glow(Color(1.0, 0.5, 0.15), 4.0)
	floors[F].add_child(ball)
	var a := from + Vector3(0, 5, 0)
	ball.global_position = a
	SFX.at("throw", a, 2.0, 0.1, true)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 3.0
	ring.mesh = tm
	ring.material_override = _glow(Color(1.0, 0.2, 0.1), 2.0)
	floors[F].add_child(ring)
	ring.global_position = to + Vector3(0, 0.1, 0)
	var dur := 2.4
	var tw := create_tween()
	tw.tween_method(func(k: float): ball.global_position = a.lerp(to, k) + Vector3(0, sin(k * PI) * 30.0, 0), 0.0, 1.0, dur)
	await tw.finished
	ball.queue_free()
	ring.queue_free()
	MFX.explosion(to + Vector3(0, 0.5, 0), 1.2)
	SFX.at("el_fire", to, 0.0, 0.1, true)
	for t in everyone:
		if not t.is_down() and (t.global_position - to).length() < 3.0:
			t.receive_hit(18.0, null, true)
			t.velocity = (t.global_position - to).normalized() * 8.0
	if field_fires < 6 and to.z > 0.0:
		field_fires += 1
		storm.fire("field_%d" % field_fires, to, 3.0)


func _catapult_tick(delta: float) -> void:
	for i in catapults.size():
		var c: Dictionary = catapults[i]
		if c["down"]:
			continue
		cat_t[i] -= delta
		if cat_t[i] > 0.0:
			continue
		cat_t[i] = randf_range(14.0, 20.0)
		# lob at the team you're playing if it's in the fields, else into the wheat
		var p = main.player
		var to := Vector3(randf_range(-90, 90), 0, randf_range(10, 95))
		if p != null and p.global_position.z > 0.0 and p.global_position.z < 100.0 and randf() < 0.6:
			to = p.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			to.y = 0.0
		_resin_ball(c["at"], to)


# ---------- LINE: the hedgerows, then the bridge ----------

func _line_wave(w: int) -> void:
	line_wave = w
	var z := 104.0
	var count: int = [0, 12, 14, 14][w]
	if w == 3 and jobs.get("wind"):
		count = 6  # the fire got most of them
	for i in count:
		var at := Vector3(-26.0 + (i % 7) * 8.5 + randf_range(-1, 1), 0, z + (i / 7) * 3.0)
		var kind := "melee"
		if i % 5 == 4:
			kind = "ranged"
		elif i % 6 == 2:
			kind = "shield"
		line_foes.append(_wilden(at, 1 if i % 7 == 6 else 0, kind))
	if w >= 1:
		line_foes.append(thornknight(Vector3(randf_range(-10, 10), 0, z + 6.0)))
	var hz: float = Land.HEDGES[mini(w - 1, 2)]
	var k := 0
	for t in teams[0]["toys"]:
		t.ai_post = Vector3(-6.0 + k * 3.0, 0, hz - 4.0)
		k += 1
	match w:
		1:
			radio("RAI", "Here they come! Hold the front hedge!", 3.0, true)
		2:
			radio("RAI", "Fall back by the gates! Second hedge! In good order!", 3.5, true)
			main.hud.show_banner("FALL BACK", "To the second hedge", 2.2)
		3:
			if jobs.get("wind"):
				radio("RAI", "The fire turned them! Only a handful got through. Finish them!", 3.5, true)
			else:
				radio("RAI", "Last hedge! Nothing gets past here to the bridge!", 3.5, true)
				main.hud.show_banner("LAST HEDGE", "The fire team could turn the wind and thin them out", 2.6)
	_refresh_objective()


func _line_tick() -> void:
	if line_wave == 0 or line_wave > 3:
		return
	line_foes = line_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
	# the last two or three of a wave, lost in the smoke, lose heart and run for the forest
	if line_foes.size() <= 2 and team_id() == "line":
		line_lull += get_process_delta_time()
		if line_lull > 20.0:
			for e in line_foes:
				e.panic(8.0)
				e.remove_from_group("enemies")
				var tw := create_tween()
				tw.tween_property(e, "global_position", Vector3(e.global_position.x, 0, 118), 5.0)
				tw.tween_callback(e.queue_free)
			line_foes.clear()
			radio("RAI", "The rest of them are running! Re-form!", 2.5)
	else:
		line_lull = 0.0
	if not line_foes.is_empty():
		return
	line_lull = 0.0
	if line_wave < 3:
		_line_wave(line_wave + 1)
	else:
		line_wave = 4
		bloom.start_thump()
	_refresh_objective()


func thump_beaten() -> void:
	jobs["line_held"] = true
	radio("RAI", "The bridge holds! Line team, well fought.", 3.5, true)
	_refresh_objective()
	_check_assault()


# ---------- FIRE: the firebreak, the wind, the catapults ----------

func _build_fire_jobs() -> void:
	for i in Land.FIREBREAK.size():
		var id := "fb_%d" % i
		var at: Vector3 = Land.FIREBREAK[i]
		_cyl(F, 0.35, 0.4, 0.9, at + Vector3(0, 0.45, 0), _mat(Color(0.35, 0.25, 0.15)), 8)  # an oil keg
		_spot(id, F, at + Vector3(1.0, 0, 0), "RIG THE FIREBREAK", "Hold to pour oil and lay a fuse across the wheat", "rocket", 1.6,
			func(): return stage == "infiltrate",
			func(): _do_firebreak(id))
	# the windmill: climb up, turn the sails' brake, climb down
	var foot := Land.MILL + Vector3(0, 0, 5.0)
	_spot("mill_up", F, foot, "CLIMB THE MILL", "Hold to climb the ladder to the gallery", "", 1.0,
		func(): return stage == "infiltrate",
		func(): _climb(true))
	var top := Land.MILL + Vector3(0, Land.MILL_TOP + 0.3, 3.6)
	_spot("wind", F, top + Vector3(0.6, 0, 0), "TURN THE WIND", "Hold to call the storm round (Thor)", "thor", 2.0,
		func(): return stage == "infiltrate" and firebreaks >= 4,
		func(): _do_wind())
	_spot("mill_down", F, top - Vector3(1.4, 0, 0), "CLIMB DOWN", "Hold to climb back down", "", 0.6,
		func(): return true,
		func(): _climb(false))
	for i in catapults.size():
		var id := "cat_%d" % i
		var at: Vector3 = catapults[i]["at"]
		_spot(id, F, at + Vector3(0, 0, -3.4), "WRECK THE CATAPULT", "Hold to wreck it", "", 1.8,
			func(): return stage == "infiltrate" and jobs.get("pine", false) and not _crew_alive(i),
			func(): _do_catapult(i))
		# its crew works facing the fields
		for k in 2:
			var e = _guard(F, at + Vector3(-1.6 + k * 3.2, 0, -2.0), 0, 0.0, [])
			e.view_range = 7.0
			catapults[i]["crew"].append(e)


func _crew_alive(i: int) -> bool:
	for e in catapults[i]["crew"]:
		if is_instance_valid(e) and e.is_alive():
			return true
	return false


func _do_firebreak(id: String) -> void:
	jobs[id] = true
	firebreaks += 1
	radio("ROCKET", ["Fuse one. Lamp oil, very flammable, very fun.", "Two down. Don't tell Smanbow I borrowed her matches.", "Three! Nearly a whole line.", "Four! The firebreak's ready. Thor, we need the wind the other way!"][firebreaks - 1], 3.5, true)
	_refresh_objective()


func _climb(up: bool) -> void:
	var p = main.player
	await _fade(true)
	if up:
		p.global_position = Land.MILL + Vector3(0, Land.MILL_TOP + 0.5, 3.4)
	else:
		p.global_position = Land.MILL + Vector3(0, 0.2, 6.0)
	p.velocity = Vector3.ZERO
	main.camera_rig.global_position = p.global_position + Vector3(0, 1, 0)
	await _fade(false)
	_rearm("mill_down" if up else "mill_up")


func _do_wind() -> void:
	jobs["wind"] = true
	var p = main.player
	MFX.bolt(p.global_position + Vector3(0, 30, 0), p.global_position + Vector3(0, 2, 0), Color(0.8, 0.9, 1.0))
	storm.flash_t = 1.0
	storm.turn_wind_south()
	radio("THOR", "WIND! Turn! ...There. It's blowing south now. Light it, Rocket!", 4.0, true)
	await get_tree().create_timer(2.0).timeout
	storm.fire_line("firebreak", Vector3(-110, 0, 54), Vector3(110, 0, 54), 9.0)
	main.hud.show_banner("THE FIELDS BURN SOUTH", "The fire runs at the Wilden lines", 2.6)
	# whoever's in the wheat south of the line takes a scorching and runs
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.global_position.z > 54.0 and e.global_position.z < 110.0 and not e.unaware:
			e.take_hit(30.0, 20.0, Vector3(0, 0, 4), false)
			e.panic(5.0)
	_refresh_objective()
	_check_fire()


func _do_catapult(i: int) -> void:
	jobs["cat_%d" % i] = true
	var c: Dictionary = catapults[i]
	c["down"] = true
	var at: Vector3 = c["at"]
	var who: String = main.player.kit_id
	match who:
		"rudolph":
			radio("RUDOLPH", "Bomb on the throwing arm... and... HO HO, BOOM!", 3.0, true)
		"vanilia":
			radio("VANILIA", "A carrot in the works. It's stuck now. Forever.", 3.0, true)
		"thor":
			MFX.bolt(at + Vector3(0, 18, 0), at + Vector3(0, 2, 0), Color(0.8, 0.9, 1.0))
			radio("THOR", "Lightning likes wood. It REALLY likes wood.", 3.0, true)
		_:
			radio("ROCKET", "Cut the rope, jammed the winch. That arm's a plank now.", 3.0, true)
	MFX.explosion(at + Vector3(0, 2, 0), 1.4)
	storm.fire("cat_%d" % i, at, 2.5)
	(c["node"] as Node3D).hide()
	(c["wreck"] as Node3D).show()
	_refresh_objective()
	_check_fire()


func _check_fire() -> void:
	for i in catapults.size():
		if not catapults[i]["down"]:
			return
	if not jobs.get("wind"):
		return
	jobs["fire_done"] = true
	radio("DRAGON", "No more fire falling on our heads, and the wheat's burning their way. Nice work, fire team.", 4.0)
	_refresh_objective()
	_check_assault()


# ---------- VILLAGE: get everyone out, heal the home guard, save the chapel ----------

func _build_village_jobs() -> void:
	for v in VILLAGERS:
		var id: String = "folk_" + v[0]
		var p := Plush.make_simple({"col": v[2], "body": Vector3(0.18, 0.2, 0.17), "head_r": 0.15, "ears": ["round", "pointy", "floppy", "long"][VILLAGERS.find(v) % 4]})
		p.set_meta("keep", true)
		floors[F].add_child(p)
		p.global_position = v[1]
		p.rotation.y = randf() * TAU
		villagers[id] = p
		_spot(id, F, v[1] + Vector3(0.8, 0, 0), "LEAD TO SAFETY", "Hold to send them up to the palace gate", "", 1.0,
			func(): return stage == "infiltrate",
			func(): _do_folk(id))
	for i in WOUNDED.size():
		var at: Vector3 = WOUNDED[i]
		var g := Plush.make_simple(main.ToyScript.KITS["guard"]["spec"])
		g.set_meta("keep", true)
		floors[F].add_child(g)
		g.global_position = at + Vector3(0, 0.25, 0)
		g.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
		g.scale = Vector3.ONE * 1.2
		var id := "heal_%d" % i
		_spot(id, F, at + Vector3(0.9, 0, 0), "HEAL", "Hold to heal the home guard", "littlebright" if i != 1 else "sophie", 1.6,
			func(): return stage == "infiltrate",
			func(): _do_heal(id, g))
	_spot("buckets", F, Land.GREEN + Vector3(0, 0, 1.6), "BUCKET CHAIN", "Hold to pass buckets from the well to the chapel roof", "", 2.6,
		func(): return stage == "infiltrate",
		func(): _do_buckets())


func _do_folk(id: String) -> void:
	jobs[id] = true
	saved += 1
	var n: Node3D = villagers[id]
	# out of the door, along the lane, up the road, and into the gate square to wait
	var way: Array = []
	for v in VILLAGERS:
		if "folk_" + v[0] == id:
			for q in v[3]:
				way.append(Vector3(q.x, 0, q.y))
	if absf((way[-1] as Vector3).x) > 3.0:
		way.append(Vector3(-1.5, 0, Land.LANE_Z))
	way.append(Vector3(-1.5, 0, -134.0))
	way.append(GATHER[(saved - 1) % GATHER.size()])
	var tw := create_tween()
	var from: Vector3 = n.global_position
	for q in way:
		var d: Vector3 = q - from
		if d.length() < 0.05:
			continue
		tw.tween_callback(func(): n.rotation = Vector3(0, atan2(d.x, d.z), 0))
		tw.tween_property(n, "global_position", q, d.length() / 3.2)  # a quick walk, about a toy's pace
		from = q
	tw.tween_callback(func(): n.rotation = Vector3(0, PI * 0.5 if n.global_position.x < 0.0 else -PI * 0.5, 0))
	radio("VILLAGER", ["Thank you! Up to the palace, quick as I can!", "My bread! ...No, you're right. Bread can wait.", "Is that a hedgehog? Bless you, love.", "Off I go! Mind the burning bits!"][saved % 4], 2.8, true)
	if saved == 5 and village_raid == 1:
		_village_raid(2)
	_refresh_objective()
	_check_village()


func _do_heal(id: String, g: Node3D) -> void:
	jobs[id] = true
	healed += 1
	FX.burst(g.global_position + Vector3(0, 0.5, 0), "magic", true)
	g.hide()
	guards.append(_ally("guard", F, g.global_position + Vector3(0, 0.1, 0)))
	radio("HOME GUARD", ["On my feet! Thank you!", "Good as new. Glenwood, with me!", "Ow. Better. Thanks, doc!"][healed - 1], 2.8, true)
	_refresh_objective()
	_check_village()


func _do_buckets() -> void:
	jobs["buckets"] = true
	storm.put_out("chapel")
	radio("BRUNO", "Chapel roof's out. Wet, but standing. That bell's older than I am.", 3.5, true)
	_refresh_objective()
	_check_village()


## Raiders come up from the east ford: spore-pot throwers and grunts, then a Thornknight.
func _village_raid(r: int) -> void:
	village_raid = r
	var from := Vector3(64, 0, -58)
	for i in (6 if r == 1 else 7):
		var kind := "ranged" if i % 2 == 0 else "melee"
		village_foes.append(_wilden(from + Vector3((i % 3) * 1.6, 0, (i / 3) * 1.6), 0, kind))
	if r == 2:
		village_foes.append(thornknight(from + Vector3(0, 0, -3)))
		radio("BRUNO", "More of them, up from the ford. A big one with them. Bark armour. Watch its swing: it waits, then hits.", 4.5, true)


func _village_tick() -> void:
	village_foes = village_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
	if village_raid == 1 and village_foes.is_empty() and saved >= 5:
		_village_raid(2)
	if village_raid >= 1 and village_foes.is_empty():
		_check_village()


func _check_village() -> void:
	if jobs.get("village_done"):
		return
	if saved < VILLAGERS.size() or healed < WOUNDED.size() or not jobs.get("buckets") or village_raid < 2 or not village_foes.is_empty():
		return
	jobs["village_done"] = true
	radio("LITTLE BRIGHT", "Everyone's safe inside the palace walls. Bruno, Melon, the bridge needs you!", 4.0, true)
	_refresh_objective()
	_check_assault()


# ---------- FOREST: in the Wilden camp ----------

func _build_forest_jobs() -> void:
	# camp guards walk set beats between the tents
	var beats := [
		[Vector3(-40, 0, 140), [Vector2(-40, 140), Vector2(-10, 140)]],
		[Vector3(-14, 0, 158), [Vector2(-14, 158), Vector2(-14, 174)]],
		[Vector3(14, 0, 150), [Vector2(14, 150), Vector2(14, 168), Vector2(40, 168)]],
		[Vector3(40, 0, 156), [Vector2(40, 156), Vector2(40, 136)]],
		[Vector3(20, 0, 151.5), [Vector2(20, 151.5), Vector2(36, 151.5)]],  # clear of the tent's door guard
	]
	for b in beats:
		var e = _guard(F, b[0], 0 if beats.find(b) % 2 == 0 else 1, PI, b[1])
		e.view_range = 9.0
	_guard(F, Land.TENT + Vector3(-2.0, 0, -5.8), 2, 0.0, [])  # the tent's front-door guard looks north
	_spot("pine", F, Land.PINE + Vector3(2.4, 0, 1.6), "SCOUT FROM THE PINE", "Hold to fly up the pine and mark the catapults (30 s)", "hedwig", 1.6,
		func(): return stage == "infiltrate",
		func(): _do_pine())
	_spot("plan", F, Land.TENT + Vector3(0, 0, 0.4), "TAKE THE PARADE PLAN", "Hold to slip Hask's Victory Parade plan off the table", "edith", 1.6,
		func(): return stage == "infiltrate",
		func(): _do_plan())
	_spot("drumskins", F, Land.DRUMS + Vector3(0, 0, -4.2), "CUT THE DRUMSKINS", "Hold to slit the drumskins (they'll sound weak later)", "haneda", 1.6,
		func(): return stage == "infiltrate",
		func(): _do_drumskins())
	_spot("mudslide", F, Land.MUD_BANK + Vector3(0, 0, -1.0), "MUDSLIDE TO RAI", "Hold to slide down the bank and get the plan to Rai", "lasagna", 1.0,
		func(): return stage == "infiltrate" and jobs.get("plan", false),
		func(): _do_mudslide())


func _do_pine() -> void:
	jobs["pine"] = true
	for c in catapults:
		for e in c["crew"]:
			if is_instance_valid(e) and e.is_alive():
				e.set_marked(true, 30.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.unaware and (e.global_position - Land.CAMP).length() < 70.0:
			e.set_marked(true, 30.0)
	FX.puff(Land.PINE + Vector3(0, 12, 0), Color(0.95, 0.95, 0.9), 16)
	radio("HEDWIG", "Three catapults, two crew each, all marked. Fire team, they're yours. Don't miss.", 4.0, true)
	_refresh_objective()
	_check_forest()


func _do_plan() -> void:
	jobs["plan"] = true
	radio("EDITH", "'The Governor's Victory Parade. The float will stop and plant its roots at the hedge gates.' He's written down where he'll be weakest.", 5.0, true)
	radio("EDITH", "Lasagna. Get this to Rai.", 2.5)
	_refresh_objective()


func _do_drumskins() -> void:
	jobs["drumskins"] = true
	radio("HANEDA", "Four drums, four tiny cuts. They'll still bang. Just... not very well.", 3.5, true)
	_refresh_objective()
	_check_forest()


func _do_mudslide() -> void:
	jobs["mudslide"] = true
	var p = _toy("lasagna")
	var from: Vector3 = p.global_position
	var to := Land.RAI + Vector3(3, 0.2, -2)
	main.hud.show_banner("MUDSLIDE!", "Lasagna takes the plan to Rai", 2.0)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		p.global_position = from.lerp(to, k) + Vector3(sin(k * 9.0) * 3.0, 0.1, 0)
		if k > 0.02 and int(k * 40.0) % 3 == 0:
			FX.puff(p.global_position, Color(0.4, 0.3, 0.2), 3), 0.0, 1.0, 3.0)
	await tw.finished
	radio("RAI", "A penguin. Covered in mud. With the enemy's parade plan. ...Good work, soldier.", 4.0, true)
	radio("LASAGNA", "Sliding is the best way to travel.", 2.5)
	# Lasagna stays with Rai; the camera follows him there if you're playing him
	if main.player == p:
		main.camera_rig.global_position = p.global_position + Vector3(0, 1, 0)
	_refresh_objective()
	_check_forest()


func _check_forest() -> void:
	if jobs.get("forest_done"):
		return
	for j in ["pine", "plan", "drumskins", "mudslide"]:
		if not jobs.get(j):
			return
	jobs["forest_done"] = true
	radio("DRAGON", "Forest team, out of there. You've done plenty.", 3.0)
	_refresh_objective()
	_check_assault()


# ---------- objectives ----------

func team_status(i: int) -> String:
	if stage == "assault":
		return bloom.status()
	if stage == "done":
		return "Done ✓"
	match teams[i]["def"]["id"]:
		"line":
			if jobs.get("line_held"):
				return "The bridge held ✓"
			if line_wave >= 4:
				return bloom.thump_status()
			return ["", "Hold the front hedge!", "Hold the second hedge!", "Hold the last hedge!"][clampi(line_wave, 0, 3)]
		"fire":
			if jobs.get("fire_done"):
				return "Fields burning their way ✓"
			if firebreaks < 4:
				return "Rocket: rig the firebreak (%d/4)" % firebreaks
			if not jobs.get("wind"):
				return "Thor: climb the windmill and turn the wind"
			var n := 0
			for c in catapults:
				if c["down"]:
					n += 1
			if not jobs.get("pine"):
				return "Wait for the forest team to mark the catapults"
			return "Wreck the catapults (%d/3)" % n
		"village":
			if jobs.get("village_done"):
				return "Village safe ✓"
			if saved < VILLAGERS.size():
				return "Lead villagers to the palace (%d/%d)" % [saved, VILLAGERS.size()]
			if healed < WOUNDED.size():
				return "Heal the home guard (%d/%d)" % [healed, WOUNDED.size()]
			if not jobs.get("buckets"):
				return "Bucket chain: save the chapel roof"
			return "Beat the raiders!"
		"forest":
			if jobs.get("forest_done"):
				return "Out of the forest ✓"
			var left: Array = []
			if not jobs.get("pine"):
				left.append("Hedwig: the pine")
			if not jobs.get("plan"):
				left.append("Edith: the plan")
			if not jobs.get("drumskins"):
				left.append("Haneda: the drums")
			if jobs.get("plan") and not jobs.get("mudslide"):
				left.append("Lasagna: slide it out")
			return ", ".join(left)
	return ""


func _locked_reason(id: String) -> String:
	if id.begins_with("cat_"):
		if not jobs.get("pine"):
			return "Locked: the forest team has to spot them first"
		return "Locked: deal with the crew first"
	match id:
		"wind":
			return "Locked: Rocket has to rig all four firebreak points first"
		"mudslide":
			return "Locked: Edith has to get the parade plan first"
	if id.begins_with("rest_"):
		return "You can't rest with enemies nearby"
	return "Not yet"


func minimap_goal() -> Variant:
	if stage == "assault":
		return bloom.goal()
	match team_id():
		"line":
			if line_wave >= 4:
				return bloom.thump_goal()
			for e in line_foes:
				if is_instance_valid(e) and e.is_alive():
					return e.global_position
			return null
		"fire":
			if firebreaks < 4:
				return _open_spot("fb_")
			if not jobs.get("wind"):
				return _spot_pos("mill_up") if main.player.global_position.y < 5.0 else _spot_pos("wind")
			if main.player.global_position.y > 5.0:
				return _spot_pos("mill_down")
			return _open_spot("cat_")
		"village":
			var g = _open_spot("folk_")
			if g != null:
				return g
			g = _open_spot("heal_")
			if g != null:
				return g
			if not jobs.get("buckets"):
				return _spot_pos("buckets")
			for e in village_foes:
				if is_instance_valid(e) and e.is_alive():
					return e.global_position
		"forest":
			var who: String = main.player.kit_id
			var mine := {"hedwig": "pine", "edith": "plan", "haneda": "drumskins", "lasagna": "mudslide"}
			if mine.has(who) and not jobs.get(mine[who]):
				return _spot_pos(mine[who])
			for j in ["pine", "plan", "drumskins", "mudslide"]:
				if not jobs.get(j):
					return _spot_pos(j)
	return null


# ---------- the finale ----------

func _start_assault() -> void:
	stage = "assault"
	await bloom.start_finale()


func finale_won() -> void:
	stage = "done"
	souls.hide_boss()
	storm.start_rain()
	await get_tree().create_timer(3.0).timeout
	storm.put_out_all()
	radio("THISTLE", "Rain. About time. Look at that: the palace is still standing, dears.", 4.0)
	radio("RAI", "Wilden is falling back into the forest. Glenwood is ours.", 3.5)
	radio("WILDEN OFFICER", "Laugh while you can. The beasts in Orlov will finish what we started. The Governor promised them the night...", 5.0)
	radio("DRAGON", "Orlov Forest. Beasts. Wonderful. ...Everyone home. Hot chocolate. Then we talk about it.", 4.5)
	FX.unlock("chapter6")
	main.hud.show_banner("CHAPTER 6 COMPLETE", "The Green Storm · Glenwood holds", 6.0)


# ---------- the test (SOFO_LEVEL=chapter6 SOFO_CHTEST=<folder>, headless) ----------

func run_test(folder: String) -> void:
	fight_test = OS.get_environment("SOFO_FIGHT") == "1"
	var finale_only := OS.get_environment("SOFO_C6FINALE") == "1"  # quick: only the finale is fought
	if OS.get_environment("SOFO_AREASHOTS") == "village":  # the village, at shoulder height
		await _area_shots(folder, "C6", [
			["v_gate", Vector3(0, 2.4, -127), Vector3(0, 1, -142)],
			["v_street", Vector3(2, 2.2, -50), Vector3(-4, 1, -80)],
			["v_family_out", Vector3(-6, 2.2, -92), Vector3(-15, 1, -106)],
			["v_green", Vector3(-9, 2.4, -88), Vector3(-22, 0.8, -100)],
			["v_family", Vector3(-11, 1.9, -105.8), Vector3(-16, 0.8, -109.5)],
			["v_bakery", Vector3(16.5, 1.8, -86.4), Vector3(14, 0.9, -81.5)],
			["v_smithy", Vector3(-28, 1.8, -83), Vector3(-32, 1, -78)],
			["v_weaver", Vector3(-35.5, 1.8, -101.6), Vector3(-40, 1, -106)],
			["v_chapel", Vector3(23, 1.9, -112), Vector3(37, 1, -112)],
			["v_churchyard", Vector3(10, 3, -98), Vector3(30, 2, -114)],
			["v_orchard", Vector3(-43, 2.4, -89), Vector3(-60, 1, -106)],
			["v_barricade", Vector3(46, 2.2, -79), Vector3(46, 0.8, -64)],
			["v_plots", Vector3(-19, 2.6, -50), Vector3(-34, 0.5, -64)],
		])
		return
	if OS.get_environment("SOFO_AREASHOTS") == "herald":  # the opening's herald, as the cutscene frames him
		_herald(Vector3(0, 0, 106))
		await _area_shots(folder, "C6", [["o_herald", Vector3(4, 1.6, 98), Vector3(0, 1.4, 106)]])
		return
	if OS.get_environment("SOFO_AREASHOTS") == "palace":  # the palace, at shoulder height
		await _area_shots(folder, "C6", [
			["p_gate", Vector3(0, 2.2, -138), Vector3(0, 2.5, -151)],
			["p_gate_in", Vector3(4, 2.2, -156), Vector3(0, 3, -148)],
			["p_walk", Vector3(-12, 7.8, -152.5), Vector3(4, 6.5, -151)],
			["p_view", Vector3(-9, 8.0, -152.5), Vector3(-9, 1, -105)],
			["p_stairs", Vector3(8, 2.2, -162), Vector3(13.6, 3, -157)],
			["p_courtyard", Vector3(0, 2.2, -155), Vector3(0, 2.4, -169)],
			["p_kitchen", Vector3(-4, 2.0, -160), Vector3(-9, 0.8, -163)],
			["p_muster", Vector3(4, 2.0, -162), Vector3(10, 1, -163)],
			["p_keep", Vector3(0, 2.0, -162), Vector3(0, 2.5, -170)],
			["p_builders", Vector3(-11.5, 2.4, -164.5), Vector3(-12, 2, -174)],
			["p_stable", Vector3(11.5, 2.4, -164.5), Vector3(13, 1, -175)],
			["p_high", Vector3(-22, 18, -135), Vector3(0, 2, -165)],
		])
		return
	if OS.get_environment("SOFO_AREASHOTS") == "mill":  # the windmill and the farm, at shoulder height
		await _area_shots(folder, "C6", [
			["m_mill", Vector3(-54, 2.4, 60), Vector3(-62, 4, 47)],
			["m_mill_door", Vector3(-58, 1.9, 55.5), Vector3(-62, 1.2, 50)],
			["m_gallery", Vector3(-58, 12.0, 53.5), Vector3(-61.4, 10.4, 49)],
			["m_sails", Vector3(-62, 9, 68), Vector3(-62, 12, 49)],
			["m_farmhouse", Vector3(-88, 2.2, -4), Vector3(-90, 2.5, 11)],
			["m_garden", Vector3(-92, 1.9, 1.5), Vector3(-90, 0.5, 7)],
			["m_yard", Vector3(-82, 2.4, 13), Vector3(-80, 0.6, 25)],
			["m_barn", Vector3(-92, 2.2, 18), Vector3(-108, 1.2, 18)],
			["m_ricks", Vector3(-100, 2.2, 33), Vector3(-108, 1.5, 27)],
			["m_pond", Vector3(-72, 2.0, 15), Vector3(-68, 0.2, 22)],
			["m_track", Vector3(-88, 2.2, 26), Vector3(-80, 0.5, 40)],
			["m_wide", Vector3(-40, 16, -8), Vector3(-80, 0, 30)],
		])
		return
	if OS.get_environment("SOFO_AREASHOTS") == "fields":  # the bridge and fields, at shoulder height
		await _area_shots(folder, "C6", [
			["f_bridge", Vector3(0, 2.4, -60), Vector3(0, 1, -42)],
			["f_bridge_south", Vector3(6, 2.4, -26), Vector3(0, 1.2, -44)],
			["f_ford", Vector3(-60, 2.4, -30), Vector3(-72, 0.5, -44)],
			["f_jetty", Vector3(30, 2.2, -54), Vector3(22, 0.4, -46)],
			["f_crash", Vector3(-30, 3.0, -30), Vector3(0, 1, -12)],
			["f_byre", Vector3(22, 2.2, -12), Vector3(30, 1.5, -22)],
			["f_aid", Vector3(52, 2.2, -1), Vector3(52, 0.8, -12)],
			["f_back_hedge", Vector3(-16, 2.0, -6), Vector3(-30, 0.8, 4)],
			["f_middle", Vector3(30, 2.4, 6), Vector3(40, 2, 20)],
			["f_firebreak", Vector3(-20, 2.4, 46), Vector3(-30, 0.5, 56)],
			["f_rai", Vector3(2, 2.2, 50), Vector3(11, 1, 60)],
			["f_front_hedge", Vector3(20, 2.0, 82), Vector3(0, 1.5, 70)],
			["f_approach", Vector3(46, 2.6, 110), Vector3(46, 0.6, 80)],
			["f_wide", Vector3(0, 18, -66), Vector3(0, 0, 10)],
		])
		return
	if OS.get_environment("SOFO_AREASHOTS") == "camp":  # the Wilden camp, at shoulder height
		await _area_shots(folder, "C6", [
			["k_arch", Vector3(0, 2.4, 106), Vector3(0, 3, 120)],
			["k_parade", Vector3(-14, 3.0, 128), Vector3(2, 0.5, 140)],
			["k_catapult", Vector3(4, 2.4, 136), Vector3(14, 1, 130)],
			["k_drums", Vector3(-22, 2.6, 140), Vector3(-27, 1.5, 150)],
			["k_tent_front", Vector3(26, 2.2, 146), Vector3(28, 1.5, 156)],
			["k_tent_in", Vector3(28, 1.9, 156.6), Vector3(29, 0.8, 163)],
			["k_tent_back", Vector3(36, 2.2, 174), Vector3(31, 1.2, 165)],
			["k_cookery", Vector3(42, 2.4, 152), Vector3(49, 1.2, 144)],
			["k_sleepers", Vector3(-6, 2.6, 179), Vector3(0, 0.6, 168)],
			["k_lone_tent", Vector3(-42, 1.8, 174), Vector3(-42, 0.8, 167)],
			["k_fern_hide", Vector3(-108, 2.2, 116), Vector3(-92, 0.8, 117)],
			["k_mud_bank", Vector3(-34, 2.4, 124), Vector3(-34, 0.2, 110)],
			["k_cover", Vector3(-58, 2.0, 132), Vector3(-40, 0.8, 142)],
		])
		return
	if OS.get_environment("SOFO_AREASHOTS") == "1":
		await _area_shots(folder, "C6", [
			["c6_palace", Land.PALACE + Vector3(-18, 10, 40), Land.PALACE],
			["c6_village", Vector3(-30, 9, -60), Land.VILLAGE],
			["c6_bridge", Vector3(20, 6, -20), Vector3(0, 0, -42)],
			["c6_fields", Vector3(-10, 14, -5), Vector3(0, 0, 60)],
			["c6_mill", Land.MILL + Vector3(16, 8, 16), Land.MILL + Vector3(0, 6, 0)],
			["c6_camp", Land.CAMP + Vector3(0, 12, -40), Land.CAMP],
			["c6_wide", Vector3(80, 60, -200), Vector3(0, 0, 20)],
		])
		return
	var tstart := Time.get_ticks_msec() / 1000.0
	while stage != "infiltrate":
		await _t_wait(0.3)
		cine_skip = true
	print("C6TEST teams up after %.1fs" % (Time.get_ticks_msec() / 1000.0 - tstart))
	_t_shot(folder, "C6", "c6_start")
	# souls: light the bridge lantern as the village team, rest there
	switch_team(2)
	await _test_use("lantern_green")
	await _test_use("rest_green")
	# forest
	switch_team(3)
	await _test_job("hedwig", "pine")
	await _test_job("edith", "plan")
	await _test_job("haneda", "drumskins")
	await _test_job("lasagna", "mudslide")
	await _t_wait(3.5)
	print("C6TEST forest_done=%s" % jobs.get("forest_done"))
	# fire
	switch_team(1)
	for i in 4:
		await _test_job("rocket", "fb_%d" % i)
	await _test_job("thor", "mill_up")
	await _t_wait(1.2)
	await _test_job("thor", "wind")
	await _test_job("thor", "mill_down")
	await _t_wait(1.2)
	for i in 3:
		for e in catapults[i]["crew"]:
			if is_instance_valid(e) and e.is_alive():
				e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _test_job("rudolph", "cat_%d" % i)
	print("C6TEST fire_done=%s" % jobs.get("fire_done"))
	# village
	switch_team(2)
	for v in VILLAGERS:
		await _test_use("folk_" + v[0])
	for i in WOUNDED.size():
		await _test_job("littlebright" if i != 1 else "sophie", "heal_%d" % i)
	await _test_use("buckets")
	for k in 6:
		for e in village_foes:
			if is_instance_valid(e) and e.is_alive():
				e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _t_wait(0.6)
	print("C6TEST village_done=%s saved=%d healed=%d" % [jobs.get("village_done"), saved, healed])
	# line: three waves, then Thump
	switch_team(0)
	var guard_t := 0.0
	while line_wave < 4 and guard_t < 240.0:
		if fight_test:
			var near = null
			for e in line_foes:
				if is_instance_valid(e) and e.is_alive() and (near == null or (e.global_position - main.player.global_position).length() < (near.global_position - main.player.global_position).length()):
					near = e
			_bot_fight(0.1, near)
		else:
			for e in line_foes:
				if is_instance_valid(e) and e.is_alive():
					main.player.global_position = e.global_position + Vector3(1.2, 0.1, 0)
					e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
					break
		await _t_wait(0.1)
		guard_t += 0.1
	print("C6TEST line waves done after %.1fs (wave %d)" % [guard_t, line_wave])
	for e in line_foes:
		if is_instance_valid(e) and e.is_alive():
			print("C6TEST left on the line: ", e.global_position, " frozen=", e.process_mode == Node.PROCESS_MODE_DISABLED)
	await bloom.test_thump(folder)
	print("C6TEST line_held=%s stage=%s" % [jobs.get("line_held"), stage])
	await _t_wait(2.0)
	if finale_only:
		fight_test = true
	await bloom.test_finale(folder)
	print("C6TEST done stage=%s total=%.1fs kills=%d" % [stage, Time.get_ticks_msec() / 1000.0 - tstart, main.kills])
	get_tree().quit()
