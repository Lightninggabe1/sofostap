extends Node
## The mission director (roadmap Phase 2). It takes a row from roam_data.gd MISSIONS, a place and
## a difficulty, and runs it: exterminate (waves), sabotage (wreck three things), defend
## (keep something safe while waves come for it) or infiltrate (take the prize and slip out). Adding a mission means adding a row.
##
## Three stars each: finish it · nobody knocked out · quick (or never spotted, when sneaking).
## A lost mission costs nothing but the walk home.

const R := preload("res://scripts/roam_data.gd")

var ch  # roam.gd
var m := {}  # the row being played ({} = none)
var place := {}
var tier := 0
var phase := ""  # "", "go", "fight", "out", "over"
var foes: Array = []
var wave := 0
var marks_left := 0
var mark_nodes: Array = []
var t := 0.0
var fell := false  # someone was knocked out
var seen := false  # someone raised the alarm
var beacon: Node3D
var result := {}  # the card at the end
var beaten := 0


func _init(chapter) -> void:
	ch = chapter


# ---------- records ----------

static func rec(id: String) -> Dictionary:
	return Stash.d["missions"].get(id, {"wins": 0, "stars": [0, 0, 0]})


static func total_wins() -> int:
	var n := 0
	for id in Stash.d["missions"]:
		n += int(Stash.d["missions"][id]["wins"])
	return n


## How many different missions have been finished: later rows open with it.
static func finished() -> int:
	var n := 0
	for row in R.MISSIONS:  # in this kingdom
		if int(rec(row["id"])["wins"]) > 0:
			n += 1
	return n


static func total_stars() -> int:
	var n := 0
	for id in Stash.d["missions"]:
		for s in Stash.d["missions"][id]["stars"]:
			n += int(s)
	return n


static func open(row: Dictionary) -> bool:
	return finished() >= int(row.get("after", 0))


## Difficulty II opens after winning I, III after II.
static func tier_open(id: String, k: int) -> bool:
	return k == 0 or int(rec(id)["stars"][k - 1]) > 0


static func next_new() -> String:
	for row in R.MISSIONS:
		if open(row) and int(rec(row["id"])["wins"]) == 0:
			return row["id"]
	return ""


## One job a day pays half as much again (the same one for everybody that day).
static func bonus_id() -> String:
	var d := Time.get_date_dict_from_system()
	return R.MISSIONS[(int(d["day"]) * 7 + int(d["month"]) * 3) % R.MISSIONS.size()]["id"]


static func pay(row: Dictionary, k: int) -> int:
	return int(round(row["gold"] * R.TIERS[k]["pay"] * (1.5 if bonus_id() == row["id"] else 1.0) / 5.0)) * 5


# ---------- state ----------

## A job, or one of the games: either way nothing else can start.
func busy() -> bool:
	return not m.is_empty() or ch.games.on()


const WardScript := preload("res://scripts/ward.gd")
const WARD_HP := 260.0
const RUSH := 20.0  # a defend job's next wave comes this soon, finished with the last one or not
var ward  # ward.gd: what a defend job is about
var wave_t := 0.0
var ward_left := 1.0  # how much of it was left at the end


func brawling() -> bool:
	return not m.is_empty() and phase == "fight" and m["type"] != "infiltrate"


func sneaking() -> bool:
	return not m.is_empty() and m["type"] == "infiltrate"


func intensity() -> float:
	if m.is_empty() or phase == "over":
		return 0.0
	if sneaking() and not ch.loud.get(ch.F, false):
		return ch._worry(ch.F)
	return clampf(0.35 + _alive().size() / 6.0, 0.0, 1.0)


func _alive() -> Array:
	return foes.filter(func(e): return is_instance_valid(e) and e.still_up())


## The record for this kingdom's endless job.
static func waves_key() -> String:
	return "waves" if R.here == "glenwood" else "waves_" + R.here


func endless() -> bool:
	return m.get("endless", false)


## Foes in wave n (from 1). The Long Night grows for ever, up to what a phone can draw.
func foes_in(n: int) -> int:
	return mini(3 + n, 12) if endless() else int(m["foes"][n - 1])


func par() -> float:
	var n := 0
	for k in m["foes"]:
		n += int(k)
	return 24.0 + n * 2.4 * sqrt(float(R.TIERS[tier]["foes"]) * float(R.TIERS[tier]["hp"]))  # the bot makes it with about a third to spare


func objective() -> String:
	if phase == "over":
		return ""
	var left := _alive().size()
	match m["type"]:
		"exterminate":
			if endless():
				return "%s · wave %d · %d left" % [m["name"], maxi(wave, 1), left]
			return "%s · wave %d of %d · %d left" % [m["name"], maxi(wave, 1), m["foes"].size(), left]
		"defend":
			return "%s · wave %d of %d · %d left" % [m["name"], maxi(wave, 1), m["foes"].size(), left]
		"sabotage":
			return "%s · %d of 3 still standing" % [m["name"], marks_left]
		_:
			if phase == "out":
				return "Got it! Slip out the way you came"
			return "Find %s without being seen" % str(m["prize"]).capitalize()


func goal() -> Variant:
	if phase == "over":
		return null
	if m["type"] == "sabotage":
		var best = null
		var bd := INF
		for k in mark_nodes:
			if k["done"]:
				continue
			var d: float = (k["pos"] - ch.main.player.global_position).length()
			if d < bd:
				bd = d
				best = k["pos"]
		return best
	if m["type"] == "infiltrate":
		return place["exit"] if phase == "out" else place["prize"]
	var near = ch.main.player._nearest_enemy(200.0)
	return near.global_position if near else place["at"]


# ---------- running one ----------

var strays := 0  # how many had to be helped back (tests print it)
var run_id := 0  # goes up when a job starts or is given up


func begin(id: String, k: int) -> void:
	if busy():
		return
	run_id += 1
	var mine := run_id
	m = R.mission(id)
	place = R.PLACES[m["place"]]
	tier = k
	phase = "go"
	foes.clear()
	mark_nodes.clear()
	wave = 0
	t = 0.0
	fell = false
	seen = false
	result = {}
	ch.loud[ch.F] = false
	ch.warnings.clear()
	SFX.play("horn_charge", -6.0)
	ch.stairs[ch.F] = place["spawn"][place["spawn"].size() - 1]
	for tm in ch.main.toys:
		tm.revive(1.0)
	if m["type"] == "infiltrate":
		_post_guards()
	await ch.travel_to(place["drop"], place["yaw"])
	if mine != run_id:
		return  # given up on the way there
	var head_start: float = ch.room.rested()
	if head_start > 0.0:
		for tm in ch.main.toys:
			tm.ult = maxf(tm.ult, head_start)
		ch.pop("Well rested: ultimate +%d%%" % int(head_start), Color(1.0, 0.85, 0.5))
	phase = "fight"
	ch.main.hud.show_banner(str(m["name"]).to_upper(), "%s · %s %s" % [place["name"], str(m["type"]).capitalize(), R.TIERS[tier]["name"]], 2.8)
	match m["type"]:
		"exterminate":
			_wave()
		"defend":
			_place_ward()
			_wave()
			ch.radio("BRUNO", "They'll walk straight past you to get at it. Stand in their way and they'll have to fight you.", 4.5, true)
		"sabotage":
			_marks()
			_send(int(m["foes"][0]))
			ch.radio("SHEEPY", "Three of them. Hold USE next to each one. We'll keep the soldiers busy.", 4.0, true)
		"infiltrate":
			ch._spot("prize", ch.F, place["prize"], str(m["prize"]), "Take it", "", 1.2, func() -> bool: return true, _taken, Color(1.0, 0.85, 0.35))
			ch.radio("EDITH", "Stay behind them. A quiet hit from the back drops a guard without a sound.", 4.5, true)
	ch._refresh_objective()


func _scale(e) -> void:
	var k: Dictionary = R.TIERS[tier]
	e.max_hp *= k["hp"]
	e.hp = e.max_hp
	e.damage *= k["dmg"]
	if e.fierce:  # Orlov is cruel, but nothing takes a healthy toy out in one blow
		e.damage = minf(e.damage, 60.0)


func _send(n: int) -> void:
	n = int(round(n * float(R.TIERS[tier]["foes"])))
	var sp: Array = place["spawn"]
	for i in n:
		var at: Vector3 = sp[i % sp.size()] + Vector3(randf_range(-1.4, 1.4), 0, randf_range(-1.4, 1.4))
		var kind := "melee"
		if i % 5 == 3:
			kind = "ranged"
		elif i % 6 == 4:
			kind = "shield"
		var rank := 0
		if i % 4 == 2:
			rank = 1
		elif tier > 0 and i % 6 == 5:
			rank = 2
		var e = ch._wilden(at, rank, kind)
		_scale(e)
		e.ward = ward
		foes.append(e)


## Defend: the thing itself, in the middle of the place.
func _place_ward() -> void:
	ward = WardScript.new()
	ch.floors[ch.F].add_child(ward)
	ward.build(m["ward"], WARD_HP * [1.0, 1.25, 1.5][tier])
	ward.global_position = place["at"]
	var called: String = WardScript.NAMES[m["ward"]]
	ward.on_low = func(q: float) -> void:
		ch.main.hud.show_banner("HALF GONE" if q > 0.3 else "NEARLY GONE", "Get them off %s" % called.to_lower(), 1.8)
		SFX.play("alarm", -10.0)
	ward.on_lost = func() -> void:
		if phase == "fight":
			on_wipe("They got %s. Nothing lost, except that." % called.to_lower())


func _wave() -> void:
	wave += 1
	wave_t = 0.0
	_send(foes_in(wave))
	if endless() and wave > 1:
		for tm in ch.main.toys:  # a breather: a quarter of everyone's health, and nobody stays down
			if tm.is_down():
				tm.revive(0.4)
			tm.hp = minf(tm.hp + tm.max_hp * 0.25, tm.max_hp)
	if (m.get("boss", false) and wave == m["foes"].size()) or (endless() and wave % 5 == 0):
		var e = ch.boss(place["at"] + Vector3(0, 0, 6))
		e.max_hp *= 1.6
		_scale(e)
		foes.append(e)
		ch.main.hud.show_banner(ch.boss_text()[0], ch.boss_text()[1], 2.6)
		SFX.play("war_drum", -2.0)
	elif wave > 1:
		ch.main.hud.show_banner("WAVE %d" % wave, "Hold on" if endless() else "of %d" % m["foes"].size(), 1.8)
		SFX.play("horn_charge", -8.0)
	ch._refresh_objective()


func _post_guards() -> void:
	var n := mini(int(round(int(m["foes"][0]) * float(R.TIERS[tier]["foes"]))), place["beats"].size())
	for i in n:
		var b: Array = place["beats"][i]
		var e = ch._guard(ch.F, b[0], 1 if i % 3 == 2 else 0, b[1], b[2])
		_scale(e)
		foes.append(e)


## Sabotage: what's to be wrecked. In the camp it's the real catapults; elsewhere a glowing cask.
func _marks() -> void:
	marks_left = 3
	for i in 3:
		var at: Vector3 = place["marks"][i]
		var node: Node3D
		if m["place"] == "camp":
			ch.catapults[i]["node"].show()
			ch.catapults[i]["wreck"].hide()
		else:
			node = Node3D.new()
			node.set_meta("keep", true)
			ch.floors[ch.F].add_child(node)
			node.global_position = at
			ch._kit(node, "props/Barrel.gltf", Vector3(-0.35, 0, 0), 0.0, 1.0)
			ch._kit(node, "props/Bag.gltf", Vector3(0.45, 0, 0.2), 0.6, 1.1)
			PalaceLife.paint_props(node)
			var top := Plush.blob(node, Perf.glow(Color(0.6, 1.0, 0.4), 2.0), Vector3(-0.35, 1.0, 0), Vector3(0.24, 0.14, 0.24), 10)
			top.name = "Glow"
		mark_nodes.append({"pos": at, "node": node, "done": false})
		ch._spot("mark_%d" % i, ch.F, at, place["mark_name"], place["mark_name"].capitalize(), "", 2.2, func() -> bool: return true, _wrecked.bind(i), Color(1.0, 0.6, 0.3))


func _wrecked(i: int) -> void:
	var k: Dictionary = mark_nodes[i]
	k["done"] = true
	marks_left -= 1
	var at: Vector3 = k["pos"]
	MFX.explosion(at + Vector3(0, 0.6, 0), 1.3)
	SFX.at("el_fire", at, 2.0, 0.1, true)
	FX.shake(0.5)
	if k["node"]:
		(k["node"] as Node3D).queue_free()
		k["node"] = null
	else:
		ch.catapults[i]["node"].hide()
		ch.catapults[i]["wreck"].show()
	for e in _alive():
		var d: Vector3 = e.global_position - at
		if d.length() < 4.0:
			e.take_hit(30.0, 60.0, d.normalized() * 6.0, true, {"launch": 5.0})
	if marks_left == 2:
		_send(int(m["foes"][1]))
		ch.main.hud.show_banner("THEY HEARD THAT", "More on the way", 2.0)
	ch._refresh_objective()
	if marks_left == 0:
		for e in _alive():
			e.panic(6.0)
		_win()


func _taken() -> void:
	phase = "out"
	SFX.play("coin")
	FX.burst(place["prize"] + Vector3(0, 0.8, 0), "magic")
	ch.main.hud.show_banner(str(m["prize"]), "Now get out, quietly", 2.4)
	beacon = Node3D.new()
	beacon.set_meta("keep", true)
	ch.floors[ch.F].add_child(beacon)
	beacon.global_position = place["exit"]
	var pillar := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.6
	cy.bottom_radius = 1.6
	cy.height = 7.0
	cy.cap_top = false
	cy.cap_bottom = false
	pillar.mesh = cy
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.85, 0.4, 0.16)
	pillar.material_override = mat
	pillar.position.y = 3.5
	beacon.add_child(pillar)
	ch._refresh_objective()


## Nothing solid between two people's chests?
func _sees(a: Vector3, b: Vector3) -> bool:
	return ch.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.8, 0), b + Vector3(0, 0.8, 0), 1)).is_empty()


## A soldier who can't get to anyone (behind a cart, over a fence, the wrong side of a wall) for ten seconds steps back in
## at the nearest way into the fight: no job should end in a hunt for the last one.
func _strays(delta: float) -> void:
	if m["type"] == "infiltrate":
		return
	for e in _alive():
		var d := INF
		var who = null
		for tm in ch.main.toys:
			if tm.global_position.distance_to(e.global_position) < d:
				d = tm.global_position.distance_to(e.global_position)
				who = tm
		var lost: float = e.get_meta("lost", 0.0) + delta
		if ward != null and e.global_position.distance_to(ward.global_position) < (12.0 if e.kind == "ranged" else 3.0):
			e.set_meta("lost", 0.0)  # busy with the prize
			continue
		var close: bool = d < (12.0 if e.kind == "ranged" else 6.0) and _sees(e.global_position, who.global_position)
		if close or d < e.get_meta("near", INF) - 1.0:
			lost = 0.0  # fighting, or on the way
			if close:
				e.set_meta("fetched", 0)
			e.set_meta("near", d)
		if lost > 10.0:
			lost = 0.0
			e.set_meta("near", INF)
			e.set_meta("fetched", int(e.get_meta("fetched", 0)) + 1)
			if int(e.get_meta("fetched")) > 4 and not e.has_meta("boss"):  # it can't get to you or you to it: a job must never go on for ever
				print("GAVE UP %s ghost %s state %d hp %.0f at %s" % [e.kind, e.has_meta("ghost"), e.state, e.hp, e.global_position.snapped(Vector3.ONE * 0.1)])
				FX.puff(e.global_position + Vector3(0, 0.5, 0), ch.PUFF, 14, 0.06)
				e._release_token()
				e.remove_from_group("enemies")
				e.queue_free()
				foes.erase(e)
				continue
			var p: Vector3 = ch.main.player.global_position
			var best: Vector3 = place["at"]
			for q in place["spawn"] + [place["at"]]:
				if q.distance_to(p) > 6.0 and _sees(q, p) and (best.distance_to(p) <= 6.0 or q.distance_to(p) < best.distance_to(p)):
					best = q
			FX.puff(e.global_position + Vector3(0, 0.5, 0), ch.PUFF, 10, 0.06)
			e.global_position = best + Vector3(randf_range(-0.6, 0.6), 0.2, randf_range(-0.6, 0.6))
			e.velocity = Vector3.ZERO
			FX.puff(best + Vector3(0, 0.5, 0), ch.PUFF, 14, 0.06)
			strays += 1
		e.set_meta("lost", lost)


func tick(delta: float) -> void:
	if not result.is_empty():
		result["t"] += delta
		if result["t"] > 9.0:
			result = {}
	if m.is_empty() or phase in ["go", "over"]:
		return
	t += delta
	for tm in ch.main.toys:
		if tm.is_down():
			fell = true
	_strays(delta)
	if ch.loud.get(ch.F, false) and not seen:
		seen = true
	var left := _alive()
	if left.size() != beaten:
		beaten = left.size()
		ch._refresh_objective()
	match m["type"]:
		"exterminate":
			if left.is_empty():
				if endless() or wave < m["foes"].size():
					_wave()
				else:
					_win()
		"defend":
			wave_t += delta
			if wave < m["foes"].size():
				if left.is_empty() or wave_t > RUSH:
					_wave()
			elif left.is_empty():
				_win()
		"infiltrate":
			if phase == "out" and (ch.main.player.global_position - place["exit"]).length() < 2.4:
				_win()


# ---------- the end ----------

func _drop_spots() -> void:
	for s in ch.spots.duplicate():
		if s["id"] == "prize" or (s["id"] as String).begins_with("mark_"):
			(s["label"] as Node).queue_free()
			ch.spots.erase(s)
	for k in mark_nodes:
		if k["node"]:
			(k["node"] as Node3D).queue_free()
	mark_nodes.clear()
	if ward:
		ward.queue_free()
		ward = null
	if beacon:
		beacon.queue_free()
		beacon = null


func _win() -> void:
	phase = "over"
	var beat := wave - 1
	ward_left = ward.hp / ward.max_hp if ward != null else 1.0
	var third: bool = {"infiltrate": not seen, "defend": ward_left >= 0.6}.get(m["type"], t <= par())
	var stars := (1 + int(beat >= 5) + int(beat >= 9)) if endless() else 1 + int(not fell) + int(third)
	if ch.sky.raining():
		Badges.did("storm")
	var r: Dictionary = rec(m["id"]).duplicate(true)
	var first: bool = int(r["stars"][tier]) == 0
	r["wins"] = int(r["wins"]) + 1
	r["stars"][tier] = maxi(int(r["stars"][tier]), stars)
	Stash.d["missions"][m["id"]] = r
	var gold := pay(m, tier) + (stars - 1) * 5
	if endless():
		gold = int(gold * beat / 4.0)
		Stash.d["best"][waves_key()] = maxi(int(Stash.d["best"].get(waves_key(), 0)), beat)
	Stash.add_gold(gold)
	# a couple of plants from what the soldiers had gathered
	var loot := {}
	for k in 2 + tier:
		var id: String = R.PLANT_ORDER[randi() % 3]
		loot[id] = loot.get(id, 0) + 1
		Stash.add("plants", id, 1)
	var xp := int(m["xp"] * R.TIERS[tier]["pay"] * (beat / 4.0 if endless() else 1.0))
	var rows: Array = []
	var up := false
	for tm in ch.main.toys:
		var a := Stash.level(tm.kit_id)
		var from := Stash.level_ratio(tm.kit_id)
		Stash.add("xp", tm.kit_id, xp)
		var b := Stash.level(tm.kit_id)
		rows.append({"name": tm.kit["name"], "a": a, "b": b, "from": from, "to": Stash.level_ratio(tm.kit_id)})
		if b > a:
			up = true
		ch.fit(tm)
		tm.revive(1.0)
	Stash.save()
	var how: String = {"exterminate": "Quick work", "sabotage": "Quick work", "infiltrate": "Never spotted", "defend": "Barely a scratch"}[m["type"]]
	result = {"t": 0.0, "win": true, "title": m["name"], "sub": "%s · %d:%02d" % [R.TIERS[tier]["name"], int(t) / 60, int(t) % 60], "stars": stars,
		"checks": [["Job done", true], ["Nobody knocked out", not fell], [how, third]],
		"gold": gold, "xp": xp, "rows": rows, "loot": loot, "first": first}
	if endless():
		result["checks"] = [["Beat a wave", true], ["Beat 5", beat >= 5], ["Beat 9", beat >= 9]]
		result["sub"] = "%s · %d wave%s beaten" % [R.TIERS[tier]["name"], beat, "" if beat == 1 else "s"]
	SFX.play("victory", -3.0)
	if up:
		SFX.play("levelup", 0.0, 0.0, 0.0)
	for tm in ch.main.toys:
		FX.burst(tm.global_position + Vector3(0, 0.8, 0), "magic")
	_drop_spots()
	await get_tree().create_timer(1.2).timeout
	_clear_foes()
	m = {}
	ch._refresh_objective()


func _clear_foes() -> void:
	for e in foes:
		if is_instance_valid(e) and e.still_up():
			FX.puff(e.global_position + Vector3(0, 0.5, 0), ch.PUFF, 12, 0.06)
			e.queue_free()
	for e in ch._area_enemies(ch.F):  # reinforcements an alarm called in
		FX.puff(e.global_position + Vector3(0, 0.5, 0), ch.PUFF, 12, 0.06)
		e.queue_free()
	foes.clear()
	ch.loud[ch.F] = false
	ch.warnings.clear()
	ch.main.tokens_used = 0


## Everyone's down, or you gave up: no cost, home to the palace gate.
func on_wipe(why := "Little Bright carried everyone home. Nothing lost.") -> void:
	if phase == "over":
		return
	var was_on := not m.is_empty()
	if was_on and endless() and wave > 1:
		_win()
		await get_tree().create_timer(1.3).timeout
		await ch.travel_to(ch.HOME, ch.home_yaw())
		return
	phase = "over"
	run_id += 1
	if was_on:
		result = {"t": 0.0, "win": false, "title": m["name"], "sub": why, "stars": 0, "checks": [], "gold": 0, "xp": 0, "rows": [], "loot": {}, "first": false}
		SFX.play("defeat", -6.0)
	_drop_spots()
	await get_tree().create_timer(0.8).timeout
	_clear_foes()
	await ch.travel_to(ch.HOME, ch.home_yaw())
	for tm in ch.main.toys:
		tm.revive(1.0)
	m = {}
	phase = ""
	ch._refresh_objective()


# ---------- the card at the end ----------

## The prize's health sits under the squad's, like a fourth friend to look after.
func _draw_ward(hud, _sz: Vector2) -> void:
	var u: float = hud.u
	var r: Rect2 = hud.squad_end()
	var k: float = ward.hp / ward.max_hp
	var hurt: float = ward._shake
	hud._panel(r, Color(hud.PANEL.lerp(Color(0.5, 0.1, 0.12), hurt * 0.7), 0.9), Color(hud.GOLD, 0.8))
	hud._text(r.position + Vector2(12 * u, 17 * u), WardScript.NAMES[m["ward"]], int(13 * u), hud.GOLD)
	hud._bar(Rect2(r.position + Vector2(12 * u, 24 * u), Vector2(r.size.x - 24 * u, 7 * u)), k, Color(1.0, 0.35, 0.3).lerp(Color(1.0, 0.8, 0.36), clampf(k * 1.4 - 0.2, 0.0, 1.0)))


func draw(hud, sz: Vector2) -> void:
	if ward != null and phase == "fight":  # how much of it is left
		_draw_ward(hud, sz)
	if result.is_empty():
		return
	var u: float = hud.u
	var rt: float = result["t"]
	var a := clampf(minf(rt * 3.0, (9.0 - rt) * 2.0), 0.0, 1.0)
	var w := 560.0 * u
	var h := (338.0 if result["win"] else 112.0) * u
	var r := Rect2(Vector2(sz.x * 0.5 - w * 0.5, sz.y * 0.53 - h * 0.5 + (1.0 - a) * 24 * u), Vector2(w, h))
	hud._panel(r, Color(0.1, 0.07, 0.16, 0.95 * a), Color(hud.GOLD, a), 20 * u, 2.5)
	var y := r.position.y + 40 * u
	hud._text(Vector2(r.position.x, y), str(result["title"]).to_upper(), int(28 * u), Color(hud.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, w)
	hud._text(Vector2(r.position.x, y + 24 * u), result["sub"], int(15 * u), Color(hud.SUB, a), HORIZONTAL_ALIGNMENT_CENTER, w)
	if not result["win"]:
		return
	y += 66 * u
	for k in 3:  # the stars land one after another
		var on: bool = result["checks"][k][1]
		var pop := clampf((rt - 0.4 - k * 0.3) * 4.0, 0.0, 1.0)
		var c := Vector2(sz.x * 0.5 + (k - 1) * 150 * u, y)
		star(hud, c, 21 * u, Color(0.3, 0.25, 0.38, a))
		if on and pop > 0.0:
			star(hud, c, 21 * u * (1.0 + 0.5 * sin(pop * PI)), Color(1.0, 0.82, 0.32, a * pop))
		hud._text(Vector2(c.x - 75 * u, y + 40 * u), result["checks"][k][0], int(13 * u), Color(hud.TEXT if on else hud.SUB, a), HORIZONTAL_ALIGNMENT_CENTER, 150 * u)
	y += 72 * u
	var gold_now := int(result["gold"] * clampf((rt - 0.6) / 0.9, 0.0, 1.0))
	ch.coin(hud, Vector2(r.position.x + 48 * u, y), 13 * u)
	hud._text(Vector2(r.position.x + 70 * u, y + 8 * u), "+%d" % gold_now, int(23 * u), Color(1.0, 0.86, 0.5, a))
	var x := r.position.x + 172 * u
	for id in result["loot"]:
		hud.draw_circle(Vector2(x, y), 9 * u, Color(R.PLANTS[id]["col"], a))
		var s := "+%d %s" % [result["loot"][id], R.PLANTS[id]["name"]]
		hud._text(Vector2(x + 15 * u, y + 5 * u), s, int(14 * u), Color(hud.TEXT, a))
		x += hud.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u)).x + 38 * u
	y += 36 * u
	for row in result["rows"]:
		var k := clampf((rt - 1.0) / 1.2, 0.0, 1.0)
		var span: float = (row["b"] - row["a"]) + row["to"] - row["from"]
		var at: float = row["from"] + span * k
		var lv: int = row["a"] + int(at)
		hud._text(Vector2(r.position.x + 36 * u, y + 6 * u), str(row["name"]).to_upper(), int(15 * u), Color(hud.TEXT, a))
		var bar := Rect2(Vector2(r.position.x + 176 * u, y - 5 * u), Vector2(250 * u, 11 * u))
		hud._bar(bar, 1.0 if lv >= Stash.MAX_LEVEL else fposmod(at, 1.0), Color(0.6, 0.75, 1.0, a))
		var grown: bool = lv > row["a"]
		hud._text(Vector2(r.position.x + 440 * u, y + 6 * u), "LEVEL %d%s" % [lv, "  UP!" if grown else ""], int(15 * u), Color(hud.GOLD if grown else hud.SUB, a))
		y += 31 * u


static func star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(c + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * (r if k % 2 == 0 else r * 0.46))
	ci.draw_colored_polygon(pts, col)
