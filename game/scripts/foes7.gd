extends Node
## Orlov Forest's fairy-tale monsters (design/chapter7-plan.md, section 2):
##   BEASTS        storybook wolf-bears in bark and bone, glowing eyes, long arms. Slow heavy
##                 swings with a pause before they land (the Thornknight timing). They GRAB a
##                 squadmate and carry them off into the dark: hit the Beast to make it drop them.
##   GHOSTS        sheet ghosts, pale and see-through. Only solid in light: in the dark your
##                 hits pass through them (chapter7.hit_passes).
##   SHADOW-BIRDS  black crows with glowing eyes. Fighters peck from the air; FLOCKS dive on a
##                 lamp and snuff it.
##   RAIDERS       Beasts that go for the shack's windows, tear the planks off and try to carry
##                 off a sleeper.
## All are enemy.gd soldiers with their own look, so stealth, tags and fights all still work.

var ch  # chapter7.gd
var carried := {}  # beast -> {"who": toy or sleeper node, "t": seconds, "sleeper": bool}
var grab_cd := {}  # beast -> seconds
var flocks: Array = []  # {node, birds, target, t, phase}
var raiders: Array = []  # {e, win, t, hp, state}
var bird_t := 0.0
var ghost_mats := {}  # ghost -> material


func _init(chapter) -> void:
	ch = chapter


# ---------- the looks ----------

## Bark and bone come from the forest's own materials (free roam keeps them apart from its land).
func _m(key: String) -> Material:
	return (ch.forest if "forest" in ch else ch.land).m(key)


func _hide_model(e) -> void:
	for c in e.model.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).visible = false
	for c in e.get_children():
		if c is MeshInstance3D and c != e.bar:
			(c as MeshInstance3D).visible = false  # the ground shadow


func beast(at: Vector3, rank := 0) -> Node:
	return beast_look(ch._soldier(ch.F, rank, at, "melee", Color(0.25, 0.2, 0.18)))


## Make any soldier (a fighter or a guard on its rounds) one of the Beasts.
func beast_look(e) -> Node:
	var rank: int = e.rank
	e.set_meta("beast", true)
	e.max_hp = 140.0 + rank * 60.0
	e.hp = e.max_hp
	e.stagger_max = 90.0
	e.windup_time = 1.15  # the late swing: wait for it, dodge, punish
	e.damage = 18.0
	e.speed *= 0.85
	e.model.scale *= 1.45
	if e.skin:
		e.skin.albedo_color = Color(0.22, 0.17, 0.14)
	var head: Node3D = e.model.get_meta("head")
	var body: Node3D = e.model.get_meta("body")
	var eye: Material = ch._glow(Color(1.0, 0.85, 0.25), 5.0)
	for side in [-1.0, 1.0]:
		Plush.blob(head, eye, Vector3(side * 0.07, 0.05, -0.19), Vector3(0.028, 0.02, 0.012), 6)
		var ear := Plush.part(head, "ear_pointy", Plush.fabric(Color(0.18, 0.14, 0.12), 0.1), Vector3(side * 0.13, 0.12, 0.0), Vector3(0.13, 0.2, 0.14))
		ear.rotation.z = side * -0.4
	Plush.part(body, "fang_collar", Plush.fabric(Color(0.3, 0.2, 0.14), 0.1), Vector3(0, 0.56, 0.0), Vector3(0.27, 0.2, 0.22), Plush.fabric(Color(0.92, 0.88, 0.76), 0.1))  # a collar of fangs
	Plush.part(body, "bark_plate", Plush.fabric(Color(0.36, 0.26, 0.18), 0.1), Vector3(0, 0.37, -0.19), Vector3(0.2, 0.16, 0.2))  # bark chest plate
	# rank wear for the Beasts: woven bark top hats (Grizzlemaw's)
	for c in head.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh is CylinderMesh:
			(c as MeshInstance3D).material_override = _m("bark")
	return e


func ghost(at: Vector3) -> Node:
	var e = ch._soldier(ch.F, 0, at, "melee", Color(0.85, 0.9, 1.0))
	e.set_meta("ghost", true)
	e.max_hp = 50.0
	e.hp = 50.0
	e.damage = 9.0
	e.speed *= 1.1
	_hide_model(e)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.9, 0.95, 1.0, 0.25)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.75, 1.0)
	mat.emission_energy_multiplier = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ghost_mats[e] = mat
	var pivot: Node3D = e.model.get_meta("pivot")
	var sheet := Node3D.new()
	sheet.name = "Sheet"
	pivot.add_child(sheet)
	var hood := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	hood.mesh = sm
	hood.material_override = mat
	hood.set_meta("ghostly", true)
	sheet.add_child(hood)
	hood.position = Vector3(0, 1.05, 0)
	var drape := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.45
	cm.height = 0.8
	cm.radial_segments = 10
	cm.cap_bottom = false
	drape.mesh = cm
	drape.material_override = mat
	drape.set_meta("ghostly", true)
	sheet.add_child(drape)
	drape.position = Vector3(0, 0.62, 0)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.06
		em.height = 0.1
		eye.mesh = em
		eye.material_override = Perf.mat(Color(0.02, 0.02, 0.04), 0.9)
		sheet.add_child(eye)
		eye.position = Vector3(side * 0.1, 1.1, -0.26)
	sheet.scale = Vector3.ONE / e.model.scale.x  # the sheet is sized in metres
	return e


func bird(at: Vector3) -> Node:
	var e = ch._soldier(ch.F, 0, at, "ranged", Color(0.1, 0.1, 0.12))
	e.set_meta("bird", true)
	e.max_hp = 22.0
	e.hp = 22.0
	e.damage = 7.0
	e.speed *= 1.5
	_hide_model(e)
	var pivot: Node3D = e.model.get_meta("pivot")
	var crow := Node3D.new()
	crow.name = "Crow"
	pivot.add_child(crow)
	crow.scale = Vector3.ONE / e.model.scale.x
	crow.position.y = 1.7 / e.model.scale.x
	var black := Perf.mat(Color(0.04, 0.04, 0.06), 0.6)
	Plush.blob(crow, black, Vector3.ZERO, Vector3(0.16, 0.13, 0.26), 10)
	Plush.blob(crow, black, Vector3(0, 0.1, -0.24), Vector3(0.1, 0.1, 0.1), 8)
	Plush.blob(crow, Perf.mat(Color(0.2, 0.18, 0.14), 0.6), Vector3(0, 0.08, -0.36), Vector3(0.03, 0.03, 0.07), 6)
	var eye: Material = ch._glow(Color(1.0, 0.3, 0.2), 5.0)
	for side in [-1.0, 1.0]:
		Plush.blob(crow, eye, Vector3(side * 0.06, 0.13, -0.3), Vector3.ONE * 0.018, 6)
		var wing := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.03, 0.22)
		wing.mesh = bm
		wing.material_override = black
		crow.add_child(wing)
		wing.position = Vector3(side * 0.3, 0.04, 0)
		wing.name = "WingL" if side < 0.0 else "WingR"
	return e


# ---------- ticks ----------

func _process(delta: float) -> void:
	bird_t += delta
	var night = ch.night
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		if e.has_meta("ghost") and ghost_mats.has(e):
			# faint in the dark, a clear glowing sheet in the light (now you can hit it)
			var lit: bool = night.lit_at(e.global_position)
			var mat: StandardMaterial3D = ghost_mats[e]
			var want := 0.75 if lit else 0.18
			mat.albedo_color.a = lerpf(mat.albedo_color.a, want, 1.0 - exp(-delta * 6.0))
			mat.emission_energy_multiplier = 1.4 if lit else 0.4
			var sheet: Node3D = e.model.get_meta("pivot").get_node_or_null("Sheet")
			if sheet:
				sheet.position.y = (0.25 + sin(bird_t * 2.0 + e.get_instance_id()) * 0.08) / e.model.scale.x
		elif e.has_meta("bird"):
			var crow: Node3D = e.model.get_meta("pivot").get_node_or_null("Crow")
			if crow:
				var flap := sin(bird_t * 14.0 + e.get_instance_id()) * 0.7
				crow.get_node("WingL").rotation.z = flap
				crow.get_node("WingR").rotation.z = -flap
				crow.position.y = (1.6 + sin(bird_t * 3.0 + e.get_instance_id()) * 0.2) / e.model.scale.x
		elif e.has_meta("beast"):
			_beast_tick(e, delta)
	_carry_tick(delta)
	_flock_tick(delta)
	_raid_tick(delta)


## A Beast standing over a squadmate (not the toy you play) may snatch them up.
func _beast_tick(e, delta: float) -> void:
	if carried.has(e) or e.unaware or e.has_meta("boss") or e.has_meta("raider"):
		return
	grab_cd[e] = grab_cd.get(e, randf_range(4.0, 8.0)) - delta
	if grab_cd[e] > 0.0 or e.is_winding_up() or e.is_staggered():
		return
	for t in ch.main.toys:
		if t == ch.main.player or t.is_down() or not t.visible or t.has_meta("carried"):
			continue
		if (t.global_position - e.global_position).length() < 1.8:
			grab(e, t)
			return


func grab(e, who, sleeper := false) -> void:
	grab_cd[e] = randf_range(14.0, 20.0)
	carried[e] = {"who": who, "t": 0.0, "sleeper": sleeper}
	who.set_meta("carried", e)
	if not sleeper:
		who.process_mode = Node.PROCESS_MODE_DISABLED
	e.process_mode = Node.PROCESS_MODE_DISABLED  # foes7 walks it off into the dark
	var who_name: String = str(who.get_meta("name", "A sleeper")) if sleeper else String(who.kit.get("name", "A squadmate")).capitalize()
	ch.main.hud.show_banner("GRABBED!", "%s is being carried off: hit the Beast!" % who_name, 2.4)
	SFX.at("hurt", e.global_position, 0.0, 0.1, true)


func drop(e, far := false) -> void:
	if not carried.has(e):
		return
	var c: Dictionary = carried[e]
	carried.erase(e)
	var who = c["who"]
	if is_instance_valid(who):
		who.remove_meta("carried")
		if c["sleeper"]:
			ch.sleeper_dropped(who, far)
		else:
			who.process_mode = Node.PROCESS_MODE_INHERIT
			if is_instance_valid(e):  # (a job that ends clears its Beasts away)
				who.global_position = e.global_position + Vector3(0.8, 0.3, 0.8)
			who.velocity = Vector3.ZERO
			FX.puff(who.global_position + Vector3(0, 0.6, 0), Color(0.85, 0.85, 0.9), 8)
	if is_instance_valid(e) and e.is_alive():
		e.process_mode = Node.PROCESS_MODE_INHERIT
		e.remove_meta("raider")


## A Beast carrying someone walks for the trees; a hit (or a stagger) makes it let go. After
## 12 s it's out of sight: a squadmate wakes up in the bushes nearby, a sleeper is gone
## until morning (chapter7 decides).
func _carry_tick(delta: float) -> void:
	for e in carried.keys():
		var c: Dictionary = carried[e]
		if not is_instance_valid(e) or not e.is_alive() or e.is_staggered() or e.hp < c.get("hp", e.hp):
			drop(e)
			if is_instance_valid(e) and e.is_alive():
				ch.radio("SQUAD", "Dropped them! Get clear!", 2.0)
			continue
		c["hp"] = e.hp
		c["t"] += delta
		var away: Vector3 = e.global_position - (ch.main.player.global_position if "forest" in ch else ch.Land.SHACK)
		away.y = 0.0
		if away.length() < 0.5:
			away = Vector3(1, 0, 0)
		# paused bodies have no physics: walk it by hand (into the fog, where the trees are thin)
		e.global_position += away.normalized() * 2.6 * delta
		e.rotation.y = atan2(away.x, away.z)
		var who: Node3D = c["who"]
		who.global_position = e.global_position + Vector3(0, 1.5, 0) + away.normalized() * 0.4
		if c["t"] > 12.0:
			drop(e, true)
			e.process_mode = Node.PROCESS_MODE_INHERIT


# ---------- flocks: shadow-birds dive on a lamp and snuff it ----------

func flock_at(lamp_id: String) -> void:
	if not ch.night.lamps.has(lamp_id) or not ch.night.is_lit(lamp_id):
		return
	var root := Node3D.new()
	root.set_meta("keep", true)
	ch.floors[ch.F].add_child(root)
	var target: Vector3 = ch.night.lamps[lamp_id]["head"].global_position
	var from := target + Vector3(randf_range(-20, 20), 16, randf_range(-20, 20))
	root.global_position = from
	var birds: Array = []
	var black := Perf.mat(Color(0.03, 0.03, 0.05), 0.6)
	for k in 6:
		var b := Node3D.new()
		root.add_child(b)
		Plush.blob(b, black, Vector3.ZERO, Vector3(0.1, 0.08, 0.16), 6)
		for side in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.02, 0.14)
			w.mesh = bm
			w.material_override = black
			b.add_child(w)
			w.position = Vector3(side * 0.2, 0, 0)
		birds.append(b)
	flocks.append({"node": root, "birds": birds, "target": target, "lamp": lamp_id, "t": 0.0, "from": from})
	SFX.at("dodge", target, -2.0, 0.2, true)


func _flock_tick(delta: float) -> void:
	for i in range(flocks.size() - 1, -1, -1):
		var f: Dictionary = flocks[i]
		f["t"] += delta
		var t: float = f["t"]
		var root: Node3D = f["node"]
		var target: Vector3 = f["target"]
		if t < 3.0:  # dive in
			root.global_position = (f["from"] as Vector3).lerp(target + Vector3(0, 1.0, 0), t / 3.0)
		elif t < 5.0:  # mob the flame
			root.global_position = target + Vector3(0, 0.6, 0)
			if t - delta < 4.2 and t >= 4.2:
				ch.night.snuff(f["lamp"])
		elif t < 8.0:  # away into the canopy
			root.global_position = target.lerp(target + Vector3(14, 18, -10), (t - 5.0) / 3.0)
		else:
			root.queue_free()
			flocks.remove_at(i)
			continue
		var k := 0
		for b in f["birds"]:
			var a := t * 4.0 + k * TAU / 6.0
			(b as Node3D).position = Vector3(cos(a) * 1.2, sin(a * 1.7) * 0.4, sin(a) * 1.2)
			(b as Node3D).rotation.y = -a
			k += 1


## Hitting near a diving flock scatters it before it reaches the flame.
func scare_flocks(near: Vector3) -> void:
	for f in flocks:
		if f["t"] < 4.2 and ((f["node"] as Node3D).global_position - near).length() < 4.0:
			f["t"] = 5.0


# ---------- raiders: the shack's windows ----------

func raid(win: int) -> void:
	var wp: Vector3 = ch.Land.WINDOWS[win]
	var out := Vector3(signf(wp.x) * 2.2, 0, 0) if win < 2 else Vector3(0, 0, -2.2)
	var stand := Vector3(wp.x, 0, wp.z) + out
	var e = beast(stand + out * 6.0, 0)
	e.set_meta("raider", true)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	raiders.append({"e": e, "win": win, "t": 0.0, "hp": e.max_hp, "stand": stand, "state": "walk"})
	ch.radio("FIZZ", ["Something at the west window!", "East window! It's pulling at the planks!", "Back window! The back!"][win], 2.4, true)


func _raid_tick(delta: float) -> void:
	for i in range(raiders.size() - 1, -1, -1):
		var r: Dictionary = raiders[i]
		var e = r["e"]
		if not is_instance_valid(e) or not e.is_alive():
			raiders.remove_at(i)
			continue
		if carried.has(e):
			continue
		if e.hp < r["hp"] or e.is_staggered():
			# hit: it forgets the window and fights
			e.remove_meta("raider")
			e.process_mode = Node.PROCESS_MODE_INHERIT
			raiders.remove_at(i)
			continue
		r["t"] += delta
		var stand: Vector3 = r["stand"]
		match r["state"]:
			"walk":
				var to: Vector3 = stand - e.global_position
				to.y = 0.0
				if to.length() < 0.4:
					r["state"] = "tear"
					r["t"] = 0.0
				else:
					e.global_position += to.normalized() * minf(2.4 * delta, to.length())
					e.rotation.y = atan2(to.x, to.z)
			"tear":
				if r["t"] > 2.2:
					r["t"] = 0.0
					ch.land.tear_planks(r["win"])
					SFX.at("hit_heavy", stand, -2.0, 0.1, true)
					FX.puff(stand + Vector3(0, 1.2, 0), Color(0.45, 0.35, 0.25), 6)
					if ch.land.windows[r["win"]]["left"] == 0:
						var s = ch.take_sleeper()
						if s != null:
							grab(e, s, true)
						else:
							e.remove_meta("raider")
							e.process_mode = Node.PROCESS_MODE_INHERIT
						raiders.remove_at(i)
