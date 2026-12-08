extends Node
## Chapter 6's two big fights (design/chapter6-plan.md, sections 3 and 4b).
##
## COLONEL THUMP (the line team, at the bridge field). He rides a war beetle and can't be hurt
## while he's up there. He paws the ground (a red line shows his path), then charges. Dodge out
## of the way with a haystack, the cart or the byre behind you and he slams into it, dazed:
## hit him then. Three crashes and he limps off on foot (he lives to fight another day).
##
## THE GRAND BLOOM (everyone, at the front hedge gate). Governor Hask's parade float is a
## walking tree. It plants four root anchors: cut them while it slams the ground (watch the red
## ring, dodge). Then Hask calls the drums, which sputter (Haneda cut the skins), and his
## drummers come down to fight. Then Dragon sets the canopy alight and Hask jumps down into a
## ring of burning thorns: a duel. Break his guard three times and he flies off on a seed glider.

const Land := preload("res://scripts/land6.gd")
const BEETLE := Color(0.12, 0.2, 0.16)
const BLOOM_AT := Vector3(0, 0, 84)  # where the Grand Bloom stops: south of the front hedge gate
const ROOTS := [Vector3(-9, 0, 78), Vector3(9, 0, 78), Vector3(-7, 0, 91), Vector3(7, 0, 91)]
const ARENA := Rect2(-33, -38, 68, 39)  # Thump's field: x -33..35, z -38..1
const CHARGE_SPEED := 15.0
const CHARGE_MAX := 34.0

var ch  # chapter6.gd

# Thump
var thump = null
var beetle: Node3D
var t_state := "off"  # off | fight | windup | charge | fled
var t_t := 0.0
var t_cd := 4.0
var t_dir := Vector3.FORWARD
var t_run := 0.0
var t_hit: Array = []
var crashes := 0
var lane: MeshInstance3D
var thump_t0 := 0.0

# the Grand Bloom
var phase := "off"  # off | walk | roots | drums | hask | done
var tree: Node3D
var canopy: Node3D
var hask_model: Node3D
var roots_cut := 0
var root_nodes: Array = []
var root_foes: Array = []
var drummers: Array = []
var hask = null
var hask_phase := 0
var hask_open := false
var slam_cd := 6.0
var slam_ring: MeshInstance3D
var slam_at := Vector3.ZERO
var slam_t := -1.0
var finale_t0 := 0.0


func _init(chapter) -> void:
	ch = chapter


func build() -> void:
	lane = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.04, 1.0)
	lane.mesh = bm
	lane.material_override = Perf.glow(Color(1.0, 0.2, 0.1), 2.5).duplicate()  # its own: it pulses
	lane.visible = false
	lane.set_meta("keep", true)
	ch.floors[ch.F].add_child(lane)
	slam_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 4.1
	tm.outer_radius = 4.6
	slam_ring.mesh = tm
	slam_ring.material_override = Perf.glow(Color(1.0, 0.25, 0.1), 2.5).duplicate()
	slam_ring.visible = false
	slam_ring.set_meta("keep", true)
	ch.floors[ch.F].add_child(slam_ring)


func _process(delta: float) -> void:
	if t_state != "off" and t_state != "fled":
		_thump_tick(delta)
	if phase != "off" and phase != "done":
		_bloom_tick(delta)


# ======================= COLONEL THUMP =======================

func start_thump() -> void:
	thump_t0 = Time.get_ticks_msec() / 1000.0
	var line: Array = ch.teams[0]["toys"]
	ch.main.hud.show_banner("COLONEL THUMP", "Dodge his charge into something hard. Then hit him.", 3.2)
	# the line falls back over the last hedge into the bridge field; the thorns close behind them
	await ch._fade(true)
	var k := 0
	for t in line:
		if t.is_down():
			t.revive(0.6)
		t.global_position = Vector3(-4.0 + k * 2.0, 0.2, -6.0)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = null
		k += 1
	if ch.team_id() == "line":
		ch.main.camera_rig.yaw = 0.0
		ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	ch.souls.thorn_wall("t_w", Vector3(-33, 0, -38), Vector3(-33, 0, 1))
	ch.souls.thorn_wall("t_e", Vector3(35, 0, -38), Vector3(35, 0, 1))
	ch.souls.thorn_wall("t_n", Vector3(-6, 0, -38.5), Vector3(6, 0, -38.5))
	ch.souls.thorn_wall("t_s", Vector3(-5, 0, 2.5), Vector3(5, 0, 2.5))
	thump = ch._named(ch._wilden(Vector3(0, 0, -30), 3, "melee"), "COLONEL THUMP", Color(0.95, 0.75, 0.4))
	thump.max_hp = 600.0
	thump.hp = 600.0
	thump.hp_floor = 600.0  # nothing gets through while he's on the beetle
	thump.finish_bite = 0.34
	thump.stagger_max = 9999.0  # only a crash knocks him silly
	thump.damage = 20.0
	thump.set_meta("never_freeze", true)
	thump.set_meta("boss_ring", 7.0)
	thump.add_to_group("boss_ring")
	thump.model.position.y = 0.95
	beetle = _make_beetle()
	thump.add_child(beetle)
	for i in 4:
		ch._wilden(Vector3(-12 + i * 8, 0, -34), 0, "melee")
	await ch._fade(false)
	t_state = "fight"
	t_cd = 3.0
	ch.radio("COLONEL THUMP", "Colonel Thump, First Beetle Horse! Nobody stands in front of Bramble. NOBODY.", 4.0, true)
	ch.radio("ELLEN", "He's too well armoured up there. Stand in front of something solid, and dodge when he comes.", 4.5)
	ch._refresh_objective()


func _make_beetle() -> Node3D:
	var b := Node3D.new()
	b.name = "Beetle"
	var shell := Plush.gloss(BEETLE)
	var dark := Perf.mat(Color(0.06, 0.08, 0.06), 0.7)
	Plush.blob(b, shell, Vector3(0, 0.75, 0.1), Vector3(0.95, 0.5, 1.3), 14)  # the shell
	Plush.blob(b, dark, Vector3(0, 0.7, -1.05), Vector3(0.5, 0.38, 0.45), 10)  # the head
	var horn := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.16
	cm.height = 1.1
	horn.mesh = cm
	horn.material_override = Perf.mat(Color(0.3, 0.25, 0.18), 0.6)
	horn.position = Vector3(0, 1.1, -1.4)
	horn.rotation.x = -0.9
	b.add_child(horn)
	for side in [-1.0, 1.0]:
		for k in 3:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.06
			lm.bottom_radius = 0.04
			lm.height = 0.9
			leg.mesh = lm
			leg.material_override = dark
			leg.position = Vector3(side * 0.95, 0.35, -0.6 + k * 0.6)
			leg.rotation.z = side * 0.8
			b.add_child(leg)
	# a leaf saddle-cloth: Wilden makes nothing it can't grow
	Plush.blob(b, ch.land.m("leaf"), Vector3(0, 1.18, 0.2), Vector3(0.6, 0.1, 0.6), 8)
	return b


func _thump_tick(delta: float) -> void:
	if thump == null or not is_instance_valid(thump):
		return
	if beetle:
		beetle.rotation.y = thump.face_yaw
	ch.souls.set_boss("COLONEL THUMP", "%d / 3 crashes" % crashes, 1.0 - crashes / 3.0 * 0.95)
	var p = ch.main.player
	t_t += delta
	match t_state:
		"fight":
			if crashes >= 3:
				if not thump.is_staggered() and thump.state != thump.S.FINISHED:
					_thump_flee()
				return
			if thump.is_staggered() or thump.state == thump.S.FINISHED:
				return
			thump.hp_floor = thump.hp  # back in the saddle: nothing gets through
			t_cd -= delta
			var tgt = thump.player
			if t_cd <= 0.0 and tgt != null and is_instance_valid(tgt):
				var d: float = (tgt.global_position - thump.global_position).length()
				if d > 4.0 and d < 32.0:
					_windup()
		"windup":
			var tgt = thump.player
			if t_t < 0.85 and tgt != null and is_instance_valid(tgt):
				var to: Vector3 = tgt.global_position - thump.global_position
				to.y = 0.0
				if to.length() > 0.5:
					t_dir = to.normalized()
			thump.face_yaw = atan2(-t_dir.x, -t_dir.z)
			thump.model.rotation.y = thump.face_yaw
			lane.global_position = thump.global_position + t_dir * CHARGE_MAX * 0.5 + Vector3(0, 0.05, 0)
			lane.rotation.y = atan2(t_dir.x, t_dir.z)
			lane.scale = Vector3(1, 1, CHARGE_MAX)
			(lane.material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 + sin(t_t * 20.0) * 1.0
			beetle.position.y = absf(sin(t_t * 22.0)) * 0.08
			if t_t >= 1.2:
				lane.visible = false
				t_state = "charge"
				t_t = 0.0
				t_run = 0.0
				t_hit.clear()
				SFX.at("war_drum", thump.global_position, 2.0, 0.1, true)
		"charge":
			var step := CHARGE_SPEED * delta
			var at: Vector3 = thump.global_position + t_dir * step
			t_run += step
			if randf() < 0.5:
				FX.puff(at + Vector3(0, 0.3, 0), Color(0.45, 0.38, 0.28), 3, 0.05)
			# the crash objects
			for c in Land.CRASH:
				var flat: Vector3 = at - (c[0] as Vector3)
				flat.y = 0.0
				if flat.length() < (c[1] as float) + 1.0:
					_crash(c[0])
					return
			# toys in the way
			for t in ch.everyone:
				if t.is_down() or t_hit.has(t):
					continue
				var d: Vector3 = t.global_position - at
				d.y = 0.0
				if d.length() < 1.6:
					t_hit.append(t)
					var r: String = t.receive_hit(28.0, null, true)
					if r != "dodged":
						t.velocity = (d.normalized() + t_dir).normalized() * 9.0 + Vector3(0, 4, 0)
			# his own thorns, or out of puff: he pulls up, shaking his head
			var in_field := ARENA.has_point(Vector2(at.x, at.z))
			if not in_field or t_run >= CHARGE_MAX:
				_end_charge()
				return
			thump.global_position = at
	if p != null and crashes >= 3 and t_state == "fled":
		ch.souls.hide_boss()


func _windup() -> void:
	t_state = "windup"
	t_t = 0.0
	thump.set_physics_process(false)
	thump.velocity = Vector3.ZERO
	lane.visible = true
	thump.warn.text = "CHARGE!"
	thump.warn.modulate = Color(1.0, 0.3, 0.2) * 1.5
	thump.warn.visible = true
	if randf() < 0.5:
		ch.radio("COLONEL THUMP", ["Bramble! CHARGE!", "Out of the way, fluffballs!", "Hup hup HUP!"].pick_random(), 2.0)


func _end_charge() -> void:
	t_state = "fight"
	t_cd = randf_range(4.0, 6.5)
	thump.warn.visible = false
	thump.set_physics_process(true)


func _crash(at: Vector3) -> void:
	crashes += 1
	_end_charge()
	FX.shake(0.9)
	FX.burst(at + Vector3(0, 1.2, 0), "dust", true)
	SFX.at("el_dust", at, 3.0)
	thump.hp_floor = maxf(thump.max_hp * (3 - crashes) / 3.0, thump.max_hp * 0.08)
	thump._become_staggered()
	ch.main.hud.show_banner("CRASH!", "He's dazed: hit him!", 1.6)
	ch.radio("COLONEL THUMP", ["Ooof. Who put a haystack THERE?", "Bramble, you great lump, STEER!", "My hat... my beautiful bark hat..."][mini(crashes - 1, 2)], 2.8, true)
	ch._refresh_objective()


func _thump_flee() -> void:
	t_state = "fled"
	ch.souls.hide_boss()
	thump.set_physics_process(false)
	thump.remove_from_group("boss_ring")
	thump.remove_from_group("enemies")
	ch.radio("COLONEL THUMP", "Bramble, RETREAT! We'll meet again, line team! Thump never forgets!", 4.0, true)
	var tw := create_tween()
	tw.tween_property(thump, "global_position", Vector3(-33, 0, -20), 2.5)
	tw.tween_callback(func(): FX.puff(thump.global_position + Vector3(0, 1, 0), Color(0.55, 0.7, 0.4), 20, 0.1))
	tw.tween_callback(thump.queue_free)
	ch.souls.clear_thorns("t_w")
	ch.souls.clear_thorns("t_e")
	ch.souls.clear_thorns("t_n")
	ch.souls.clear_thorns("t_s")
	if ch.fight_test:
		print("FIGHT thump fled after %.0fs" % (Time.get_ticks_msec() / 1000.0 - thump_t0))
	ch.thump_beaten()


## Knocked out in a boss fight: wake at its edge, not back at a far lantern (the boss keeps
## his wounds, so you never lose progress).
func wake_here() -> Variant:
	if t_state in ["fight", "windup", "charge"] and ch.team_id() == "line":
		if t_state != "fight":
			_end_charge()
		lane.visible = false
		return Vector3(0, 0, -4)
	if phase in ["walk", "roots", "drums"]:
		slam_t = -1.0
		slam_ring.visible = false
		return Vector3(0, 0, 62)
	if phase == "hask":
		return BLOOM_AT + Vector3(0, 0, 8)
	return null


func thump_status() -> String:
	if t_state == "fled":
		return "The bridge held ✓"
	return "Colonel Thump: make him crash (%d/3)" % crashes


func thump_goal() -> Variant:
	if thump != null and is_instance_valid(thump) and t_state != "fled":
		return thump.global_position
	return null


# ======================= THE GRAND BLOOM =======================

func start_finale() -> void:
	finale_t0 = Time.get_ticks_msec() / 1000.0
	ch.radio("DRAGON", "Everyone to the front hedge gate. Something very big is coming out of the forest.", 4.0, true)
	await ch._fade(true)
	ch.brawl = true
	# the line team leads; everyone else spreads round the field to meet the root guards
	ch.main.toys = ch.teams[0]["toys"].duplicate()
	var k := 0
	for t in ch.everyone:
		if t.is_down():
			t.revive(0.7)
		t.process_mode = Node.PROCESS_MODE_INHERIT
		if ch.main.toys.has(t):
			t.global_position = Vector3(-4.0 + k * 2.0, 0.2, 64.0)
			t.ai_post = null
			k += 1
		else:
			var r: Vector3 = ROOTS[ch.everyone.find(t) % 4]
			t.global_position = r + Vector3(randf_range(-2, 2), 0.2, -4.0)
			t.ai_post = t.global_position
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
	ch.main.switch_to(0)
	ch.main.camera_rig.yaw = PI
	ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	ch.storm.set_darkness(0.85)
	_make_tree()
	tree.global_position = Vector3(0, 0, 126)
	await ch._fade(false)
	phase = "walk"
	ch.main.hud.show_banner("THE GRAND BLOOM", "Governor Hask's victory parade", 3.5)
	ch.radio("GOVERNOR HASK", "Make way! MAKE WAY! Governor Bolko Hask, Victor of Glenwood, comes in triumph!", 4.5, true)
	var tw := create_tween()
	tw.tween_property(tree, "global_position", BLOOM_AT, 9.0).set_trans(Tween.TRANS_SINE)
	var t := 0.0
	while t < 9.0:
		await get_tree().create_timer(0.75).timeout
		t += 0.75
		FX.shake(0.25)
		SFX.at("war_drum", tree.global_position, 0.0, 0.1, true)
	_plant_roots()


func _make_tree() -> void:
	tree = Node3D.new()
	tree.name = "GrandBloom"
	ch.floors[ch.F].add_child(tree)
	var bark: Material = ch.land.m("bark")
	var leaf: Material = ch.land.m("leaf")
	var moss: Material = ch.land.m("moss")
	# two great root-legs and a trunk
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 1.0
		lm.bottom_radius = 1.6
		lm.height = 5.0
		leg.mesh = lm
		leg.material_override = bark
		leg.position = Vector3(side * 2.2, 2.5, 0)
		leg.rotation.z = side * -0.25
		tree.add_child(leg)
	var trunk := MeshInstance3D.new()
	var tmesh := CylinderMesh.new()
	tmesh.top_radius = 1.3
	tmesh.bottom_radius = 2.0
	tmesh.height = 9.0
	trunk.mesh = tmesh
	trunk.material_override = bark
	trunk.position = Vector3(0, 9.0, 0)
	tree.add_child(trunk)
	# a sleepy, enormous face in the bark
	for side in [-1.0, 1.0]:
		Plush.blob(tree, Perf.glow(Color(1.0, 0.75, 0.3), 2.0), Vector3(side * 0.6, 9.5, -1.6), Vector3(0.28, 0.16, 0.1), 8)
	Plush.blob(tree, moss, Vector3(0, 8.4, -1.7), Vector3(0.7, 0.18, 0.2), 8)
	canopy = Node3D.new()
	tree.add_child(canopy)
	for c in [Vector3(0, 15, 0), Vector3(-3.5, 14, 1), Vector3(3.5, 14, -1), Vector3(0, 13.5, 3), Vector3(0, 13.8, -3)]:
		Plush.blob(canopy, leaf, c, Vector3(4.2, 3.0, 4.2), 12)
	# the float's deck in the branches, with Governor Hask on it, and his drums
	var deck := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 3.2
	dm.bottom_radius = 3.0
	dm.height = 0.4
	deck.mesh = dm
	deck.material_override = ch.land.m("planks")
	deck.position = Vector3(0, 12.2, -1.5)
	tree.add_child(deck)
	hask_model = Plush.make_guard(3)
	hask_model.scale = Vector3.ONE * 1.6
	hask_model.position = Vector3(0, 12.4, -2.5)
	tree.add_child(hask_model)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		var drum := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.6
		cm.bottom_radius = 0.6
		cm.height = 0.9
		drum.mesh = cm
		drum.material_override = Perf.mat(Color(0.7, 0.55, 0.35), 0.8)
		drum.position = Vector3(cos(a) * 2.4, 12.85, -1.5 + sin(a) * 2.4)
		tree.add_child(drum)


func _plant_roots() -> void:
	phase = "roots"
	FX.shake(1.2)
	ch.main.hud.show_banner("THE ROOTS GO DOWN", "Cut the four root anchors. Watch for the slam.", 3.0)
	ch.radio("EDITH", "Just like the plan said: it stops and plants its roots. Cut them and it can't stand.", 4.0, true)
	ch.radio("GOVERNOR HASK", "Roots, my beauty! Let them see how a Wilden victory TAKES HOLD!", 3.5)
	for i in ROOTS.size():
		var at: Vector3 = ROOTS[i]
		var root := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 1.0
		cm.height = 7.0
		root.mesh = cm
		root.material_override = ch.land.m("bark")
		ch.floors[ch.F].add_child(root)
		var mid: Vector3 = (at + BLOOM_AT + Vector3(0, 6, 0)) * 0.5
		root.global_position = mid
		root.look_at_from_position(mid, BLOOM_AT + Vector3(0, 6, 0), Vector3.UP)
		root.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		root_nodes.append(root)
		var knot := Plush.blob(ch.floors[ch.F], Perf.glow(Color(0.7, 1.0, 0.4), 1.5), at + Vector3(0, 0.5, 0), Vector3(0.9, 0.6, 0.9), 10)
		root_nodes.append(knot)
		var id := "root_%d" % i
		ch._spot(id, ch.F, at + Vector3(0, 0, -1.4), "CUT THE ROOT", "Hold to hack through the root anchor", "", 1.6,
			func(): return phase == "roots",
			func(): _cut_root(i, root, knot))
		for k in 3:
			root_foes.append(ch._wilden(at + Vector3(-1.5 + k * 1.5, 0, 2.0), 1 if k == 1 else 0, "ranged" if k == 2 else "melee"))
	ch._refresh_objective()


func _cut_root(i: int, root: Node3D, knot: Node3D) -> void:
	roots_cut += 1
	ch.jobs["root_%d" % i] = true
	FX.burst(knot.global_position + Vector3(0, 0.8, 0), "dust", true)
	SFX.at("el_dust", knot.global_position, 3.0)
	FX.shake(0.6)
	root.queue_free()
	knot.queue_free()
	tree.rotation.z += 0.04 * (1.0 if i % 2 == 0 else -1.0)
	ch.radio(["ELLEN", "BRUNO", "ROCKET", "HEDWIG"][i % 4], ["One root down!", "That one's done!", "Snip snip!", "It's wobbling!"][roots_cut - 1], 2.0)
	if roots_cut >= 4:
		_start_drums()
	ch._refresh_objective()


func _start_drums() -> void:
	phase = "drums"
	FX.shake(1.4)
	tree.rotation.z = 0.12
	ch.main.hud.show_banner("IT STAGGERS", "Hask calls for the war drums", 2.6)
	ch.radio("GOVERNOR HASK", "Steady! STEADY! Drummers: the Wilden Anthem! Put the strength back in its legs!", 4.0, true)
	await get_tree().create_timer(2.0).timeout
	for k in 3:
		SFX.at("war_drum", tree.global_position + Vector3(0, 12, 0), -10.0, 0.4, true)
		await get_tree().create_timer(0.5).timeout
	ch.radio("HANEDA", "Hear that? Plap. Plap. Those drumskins aren't going to hold a tune.", 3.5, true)
	ch.radio("GOVERNOR HASK", "WHAT is that noise?! Drummers, get DOWN there and fight!", 3.5)
	for k in 4:
		var e = ch._wilden(BLOOM_AT + Vector3(-6 + k * 4, 0, -7), 1, "melee")
		e.panic(2.5)
		drummers.append(e)
	drummers.append(ch.thornknight(BLOOM_AT + Vector3(0, 0, -9)))
	ch._refresh_objective()


func _start_hask() -> void:
	phase = "hask"
	ch.radio("DRAGON", "My turn. Everyone, step back from the tree.", 3.0, true)
	await get_tree().create_timer(1.5).timeout
	for k in 5:
		var at: Vector3 = tree.global_position + Vector3(randf_range(-4, 4), 14.0, randf_range(-4, 4))
		ch.storm.fire("canopy_%d" % k, at, 3.5)
		MFX.explosion(at, 1.0)
		await get_tree().create_timer(0.3).timeout
	FX.shake(1.0)
	ch.radio("GOVERNOR HASK", "My FLOAT! My beautiful parade! ...Fine. FINE. I'll do it MYSELF!", 4.0, true)
	hask_model.hide()
	# the duel: a ring of burning thorns, the squad keeps back
	ch.souls.thorn_wall("h_w", Vector3(-14, 0, 73), Vector3(-14, 0, 97))
	ch.souls.thorn_wall("h_e", Vector3(14, 0, 73), Vector3(14, 0, 97))
	ch.souls.thorn_wall("h_s", Vector3(-14, 0, 97), Vector3(14, 0, 97))
	ch.souls.thorn_wall("h_n", Vector3(-5, 0, 73.5), Vector3(5, 0, 73.5))
	hask = ch._named(ch._wilden(BLOOM_AT + Vector3(0, 0, -6), 3, "melee"), "GOVERNOR HASK", Color(1.0, 0.8, 0.5))
	hask.model.scale *= 1.25
	for side in [-1.0, 1.0]:  # a crown of bramble roses
		Plush.blob(hask.model.get_meta("head"), Perf.mat(Color(0.85, 0.3, 0.4), 0.8), Vector3(side * 0.09, 0.2, 0), Vector3(0.06, 0.05, 0.06), 6)
	hask.max_hp = 900.0
	hask.hp = 900.0
	hask.hp_floor = 900.0
	hask.stagger_max = 160.0
	hask.finish_bite = 0.34
	hask.windup_time = 1.05
	hask.damage = 22.0
	hask.set_meta("never_freeze", true)
	hask.set_meta("boss_ring", 6.5)
	hask.add_to_group("boss_ring")
	# the squad you're playing is inside the ring with him; everyone else waits outside it
	var j := 0
	for t in ch.main.toys:
		if t.is_down():
			t.revive(0.6)
		t.global_position = BLOOM_AT + Vector3(-4.0 + j * 2.0, 0.2, 6.0)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		j += 1
	ch.main.camera_rig.yaw = 0.0
	ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	var k := 0
	for t in ch.everyone:
		if not ch.main.toys.has(t) and absf(t.global_position.x) < 15.0 and t.global_position.z > 72.0 and t.global_position.z < 98.0:
			t.global_position = Vector3(-12.0 + (k % 8) * 3.4, 0.2, 68.0 - (k / 8) * 2.0)
			t.ai_post = t.global_position
			k += 1
	ch.main.hud.show_banner("GOVERNOR BOLKO HASK", "Break his guard three times", 3.0)
	ch._refresh_objective()


func _bloom_tick(delta: float) -> void:
	match phase:
		"walk":
			ch.souls.set_boss("THE GRAND BLOOM", "Governor Hask's float", 1.0)
		"roots":
			ch.souls.set_boss("THE GRAND BLOOM", "%d / 4 roots cut" % roots_cut, 1.0 - roots_cut * 0.2)
			_slam_tick(delta)
		"drums":
			drummers = drummers.filter(func(e): return is_instance_valid(e) and e.is_alive())
			ch.souls.set_boss("THE GRAND BLOOM", "the drummers", 0.2)
			_slam_tick(delta)
			if drummers.is_empty():
				slam_ring.visible = false
				slam_t = -1.0
				_start_hask()
		"hask":
			_hask_tick()


## The tree lifts a root-foot and slams it down where the toy you're playing stands: a red
## ring shows where, 1.5 s before it lands. Dodge out (or roll through it).
func _slam_tick(delta: float) -> void:
	var p = ch.main.player
	if p == null:
		return
	if slam_t >= 0.0:
		slam_t += delta
		(slam_ring.material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 + slam_t * 3.0
		if slam_t >= 1.5:
			slam_t = -1.0
			slam_ring.visible = false
			FX.shake(0.8)
			FX.burst(slam_at + Vector3(0, 0.4, 0), "dust", true)
			SFX.at("el_dust", slam_at, 4.0)
			for t in ch.everyone:
				if t.is_down():
					continue
				var d: Vector3 = t.global_position - slam_at
				d.y = 0.0
				if d.length() < 4.5:
					var r: String = t.receive_hit(26.0, null, true)
					if r != "dodged":
						t.velocity = d.normalized() * 7.0 + Vector3(0, 5, 0)
		return
	slam_cd -= delta
	if slam_cd > 0.0:
		return
	if (p.global_position - BLOOM_AT).length() > 26.0:
		return
	slam_cd = randf_range(6.0, 9.0)
	slam_t = 0.0
	slam_at = Vector3(p.global_position.x, 0.05, p.global_position.z)
	slam_ring.global_position = slam_at
	slam_ring.visible = true
	FX.shake(0.2)


func _hask_tick() -> void:
	if hask == null or not is_instance_valid(hask):
		return
	ch.souls.set_boss("GOVERNOR BOLKO HASK", "Victor of nothing", clampf(hask.hp / hask.max_hp, 0.05, 1.0))
	if hask.is_staggered() or hask.state == hask.S.FINISHED:
		if not hask_open:
			hask_open = true
			hask.hp_floor = maxf(hask.max_hp * (2 - mini(hask_phase, 2)) / 3.0, hask.max_hp * 0.05)
			ch.main.hud.show_banner("GUARD BROKEN!", "Finish him NOW", 1.6)
			if ch.fight_test:
				print("FIGHT hask guard broken phase=%d at %.0fs" % [hask_phase, Time.get_ticks_msec() / 1000.0 - finale_t0])
	elif hask_open:
		hask_open = false
		if hask.hp <= hask.hp_floor + 0.5:
			hask_phase += 1
			if hask_phase >= 3:
				_hask_escape()
				return
			ch.radio("GOVERNOR HASK", ["You've bruised my petals!", "I am the GOVERNOR! I am the VICTOR!"][hask_phase - 1], 3.0, true)
		hask.hp_floor = hask.hp


## Three breaks: he pops a seed glider and drifts off over the forest, still shouting.
func _hask_escape() -> void:
	phase = "done"
	ch.souls.hide_boss()
	hask.set_physics_process(false)
	hask.remove_from_group("boss_ring")
	hask.remove_from_group("enemies")
	var glider := Node3D.new()
	hask.add_child(glider)
	glider.position = Vector3(0, 2.6, 0)
	for side in [-1.0, 1.0]:
		var wing := Plush.blob(glider, ch.land.m("leaf"), Vector3(side * 1.2, 0, 0), Vector3(1.4, 0.08, 0.5), 8)
		wing.rotation.z = side * 0.25
	ch.radio("GOVERNOR HASK", "This isn't over! Wilden NEVER loses! It just... regrows elsewhere!", 4.0, true)
	var tw := create_tween()
	tw.tween_property(hask, "global_position", hask.global_position + Vector3(30, 26, 110), 7.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(hask.queue_free)
	for id in ["h_w", "h_e", "h_s", "h_n"]:
		ch.souls.clear_thorns(id)
	# the Grand Bloom, roots cut and canopy burnt, sinks down and is just a tree again
	var tw2 := create_tween()
	tw2.tween_property(tree, "rotation:z", 0.45, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_callback(func(): FX.shake(1.4))
	if ch.fight_test:
		print("FIGHT finale done after %.0fs" % (Time.get_ticks_msec() / 1000.0 - finale_t0))
	ch.finale_won()


func status() -> String:
	match phase:
		"walk":
			return "Something is coming out of the forest..."
		"roots":
			return "Cut the root anchors (%d/4) · dodge the slam" % roots_cut
		"drums":
			return "Beat Hask's drummers"
		"hask":
			return "Governor Hask: break his guard (%d/3)" % hask_phase
		"done":
			return "Done ✓"
	return ""


func goal() -> Variant:
	match phase:
		"walk":
			return BLOOM_AT
		"roots":
			var best = null
			var bd := INF
			for i in ROOTS.size():
				if ch.jobs.get("root_%d" % i):
					continue
				var d: float = (ROOTS[i] - ch.main.player.global_position).length()
				if d < bd:
					bd = d
					best = ROOTS[i]
			return best
		"drums":
			for e in drummers:
				if is_instance_valid(e) and e.is_alive():
					return e.global_position
		"hask":
			if hask != null and is_instance_valid(hask):
				return hask.global_position
	return null


# ======================= tests =======================

func test_thump(folder: String) -> void:
	var w := 0.0
	while (thump == null or t_state == "off") and w < 10.0:
		await get_tree().create_timer(0.2).timeout
		w += 0.2
	print("C6TEST thump up=%s" % (thump != null))
	if thump == null:
		return
	ch._t_shot(folder, "C6", "c6_thump")
	var t := 0.0
	var charges := 0
	var last := ""
	while t_state != "fled" and t < (170.0 if ch.fight_test else 40.0):
		if t_state == "charge" and last != "charge":
			charges += 1
		last = t_state
		if ch.fight_test:
			var p = ch.main.player
			if t_state == "windup" and p != null:
				# a decent player: step aside in front of the nearest haystack, and dodge late
				var best: Vector3 = Land.CRASH[0][0]
				for c in Land.CRASH:
					if ((c[0] as Vector3) - p.global_position).length() < (best - p.global_position).length():
						best = c[0]
				var from_thump: Vector3 = (best - thump.global_position)
				from_thump.y = 0.0
				p.global_position = best - from_thump.normalized() * 3.2 + Vector3(0, 0.1, 0)
			elif t_state == "charge" and p != null and (thump.global_position - p.global_position).length() < 3.0:
				p.press("dodge")
			else:
				ch._bot_fight(0.1, thump if thump.is_staggered() else null)
		else:
			if t_state == "fight" and not thump.is_staggered() and thump.state != thump.S.FINISHED:
				if crashes < 3:
					_crash(thump.global_position)
				else:
					_thump_flee()
			elif thump.is_staggered():
				thump.begin_finisher()
				thump.finish(Vector3.FORWARD)
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	print("C6TEST thump done=%s crashes=%d charges=%d after %.1fs hp=%.0f" % [t_state == "fled", crashes, charges, t, thump.hp if is_instance_valid(thump) else 0.0])


func test_finale(folder: String) -> void:
	var w := 0.0
	while phase != "roots" and w < 30.0:
		await get_tree().create_timer(0.3).timeout
		w += 0.3
	print("C6TEST bloom roots after %.1fs" % w)
	ch._t_shot(folder, "C6", "c6_bloom")
	var t := 0.0
	var limit := 300.0 if ch.fight_test else 60.0
	var seen := "roots"
	var clock0 := Time.get_ticks_msec() / 1000.0
	while phase != "done" and Time.get_ticks_msec() / 1000.0 - clock0 < limit:
		if phase != seen:
			print("C6TEST finale %s reached after %.1fs" % [phase, Time.get_ticks_msec() / 1000.0 - clock0])
			seen = phase
		var p = ch.main.player
		if p != null and p.is_down():
			p.revive(1.0)
		match phase:
			"roots":
				var open := -1
				for i in ROOTS.size():
					if not ch.jobs.get("root_%d" % i):
						open = i
						break
				if open >= 0:
					if not ch.fight_test:
						for e in root_foes:
							if is_instance_valid(e) and e.is_alive():
								e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
					await ch._test_use("root_%d" % open)
			"drums":
				if ch.fight_test:
					ch._bot_fight(0.1)
				else:
					for e in drummers:
						if is_instance_valid(e) and e.is_alive():
							e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
			"hask":
				if hask != null and is_instance_valid(hask):
					if int(t * 10.0) % 100 == 0:
						print("C6DBG hask state=%d hp=%.0f floor=%.0f stagger=%.0f/%.0f dist=%.1f target=%s player=%s pos=%s php=%.0f" % [hask.state, hask.hp, hask.hp_floor, hask.stagger, hask.stagger_max, (hask.global_position - p.global_position).length(), hask.player.kit_id if hask.player else "none", p.kit_id, p.global_position, p.hp])
					if ch.fight_test:
						# a decent player: block just before his swing lands (a parry), otherwise fight
						var near: bool = p != null and (hask.global_position - p.global_position).length() < 2.8
						var late: bool = hask.state == hask.S.WINDUP and hask.state_t > hask.windup_time - 0.22
						if near and late and randf() < 0.6:
							if not p.touch_block:
								p.block_time = 0.0
							p.touch_block = true
						else:
							p.touch_block = false
							ch._bot_fight(0.1, hask)
					elif hask.is_staggered():
						hask.begin_finisher()
						hask.finish(Vector3.FORWARD)
					elif hask.state != hask.S.FINISHED:
						hask.parried()
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	print("C6TEST finale phase=%s after %.1fs roots=%d hask_phase=%d" % [phase, Time.get_ticks_msec() / 1000.0 - clock0, roots_cut, hask_phase])
