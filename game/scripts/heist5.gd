extends Node
## Chapter 5 as a heist (design/chapter5-rework.md), the opening:
##   the CLIMB: a short, skippable cutscene up the sea cliff under the palace (it hides the
##     palace warming up, as the convoy ride did);
##   the TOWER: Rocket, Rudolph, Snorlax and Bruno quietly take the sentry tower on the cliff
##     edge (three watchmen) and switch on its cameras;
##   the GATE: Vanilia takes down the gate inspector and stands his post in his uniform.
## Later steps add the cams screen, the servants, Hedwig's vents and the Killers.

const TOWER := Vector3(-240, 0, -116)  # the sentry tower (the centre of its foot)
const TOP := 14.0  # its camera room's floor
const EDGE_X := -214.0  # where the squad comes over the cliff
const CLIFF_Z := -140.6  # just off the cliff face, on the sea side
const CAMS := ["bruno", "rocket", "rudolph", "snorlax"]
const GATE_POST := Vector3(6.5, 0, 405.0)

var ch  # chapter5.gd
var watchmen: Array = []
var downed := 0
var screens: Array = []
var screen_mat: StandardMaterial3D
var beam: Node3D
var boat: Node3D
var climb_lights: Array = []
var inspector = null
var uniform := false
var started := 0.0  # when the current stage began (for the test's timings)


func _init(chapter) -> void:
	ch = chapter


func owns(stage: String) -> bool:
	return stage in ["climb", "tower", "gate"]


# ---------- building ----------

func build() -> void:
	var f := "bailey"
	var stone: Material = ch._arch("stone", Color(0.46, 0.44, 0.42), 0.92)
	var rock := Perf.surface("rock", Color(0.3, 0.3, 0.3), 0.95)
	# the foot of the cliff: a strip of boulders between the cliff and the sea
	ch._bx(f, Vector3(640, 1.0, 22), Vector3(0, -40.2, -151), rock, false)
	for i in 14:
		var x := EDGE_X - 60.0 + i * 9.0 + sin(i * 2.3) * 3.0
		ch._bx(f, Vector3(3.0 + fmod(i * 1.7, 3.0), 2.0 + fmod(i * 1.3, 2.5), 3.0), Vector3(x, -39.0, -145.0 - fmod(i * 3.1, 9.0)), rock, false)
	# the sentry tower: a square stone keep on the cliff edge, the camera room on top
	ch._bx(f, Vector3(16, TOP, 16), TOWER + Vector3(0, TOP * 0.5, 0), stone)
	ch._bx(f, Vector3(17.2, 1.2, 17.2), TOWER + Vector3(0, 0.6, 0), ch._arch("rubble", Color(0.6, 0.57, 0.54)), false)
	ch._bx(f, Vector3(17.0, 0.6, 17.0), TOWER + Vector3(0, TOP - 0.3, 0), stone, false)  # a band where the room starts
	var plaster: Material = ch._arch("plaster", Color(0.74, 0.7, 0.62), 0.88)
	ch._building(f, TOWER.x - 8, TOWER.x + 8, TOWER.z - 8, TOWER.z + 8, 5.0, plaster,
		[{"side": "e", "at": TOWER.z - 3.5, "w": 3.0, "h": 3.4}], TOP, true, true, false)
	# the stair up its east face, and a landing at the door
	ch._ramp(f, Vector3(TOWER.x + 9.2, 0, TOWER.z + 18.0), Vector3(0, 0, -1), TOP, 0.0)
	ch._bx(f, Vector3(2.4, 0.5, 3.2), Vector3(TOWER.x + 9.2, TOP - 0.25, TOWER.z - 3.5), stone)
	# a lantern turret on the roof, and the searchlight sweeping the sea
	ch._cy(f, 1.6, 3.0, TOWER + Vector3(0, TOP + 6.5, 0), stone, 10, false)
	ch._cyl(f, 0.0, 2.4, 2.4, TOWER + Vector3(0, TOP + 9.2, 0) - ch.origin[f], ch._arch("tiles", Color(0.2, 0.42, 0.3), 0.8), 8, false)
	var lamp: Node3D = ch._cy(f, 1.0, 1.0, TOWER + Vector3(0, TOP + 7.0, 0), ch._glow(Color(1.0, 0.9, 0.6), 4.0), 10, false)
	lamp.set_meta("keep", true)
	beam = Node3D.new()
	beam.set_meta("keep", true)
	ch.floors[f].add_child(beam)
	beam.global_position = TOWER + Vector3(0, TOP + 7.0, 0)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 7.0
	cm.height = 60.0
	cm.radial_segments = 12
	cm.rings = 1
	cone.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(0.16, 0.15, 0.11)  # added on top of the night: a faint beam
	cone.material_override = bm
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(cone)
	cone.position = Vector3(0, -2.0, -30.0)
	cone.rotation.x = PI * 0.5 + 0.07
	# inside the camera room: the console and its screens (dark until Rocket plugs in)
	var wood := Perf.surface("planks", Color(0.45, 0.32, 0.22), 0.85)
	ch._bx(f, Vector3(1.4, 1.0, 7.0), TOWER + Vector3(-4.6, TOP + 0.5, 0), wood)
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.05, 0.07, 0.08)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.3, 0.9, 0.7)
	screen_mat.emission_energy_multiplier = 0.0
	for i in 4:
		for row in 2:
			var s := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.08, 0.8, 1.4)
			s.mesh = sm
			s.material_override = screen_mat
			s.set_meta("keep", true)
			ch.floors[f].add_child(s)
			s.global_position = TOWER + Vector3(-5.3, TOP + 1.6 + row * 0.9, -2.4 + i * 1.6)
			s.rotation.z = -0.12
			screens.append(s)
	var room: OmniLight3D = ch._light(f, TOWER + Vector3(0, TOP + 3.6, 0) - ch.origin[f], Color(1.0, 0.75, 0.45), 1.6, 12.0)
	room.shadow_enabled = false
	ch._sign(f, "SENTRY TOWER", TOWER + Vector3(8.15, TOP + 4.0, -3.5) - ch.origin[f], PI * 0.5, Color(1.0, 0.9, 0.7), 72)
	# the rowing boat that brought them, bobbing at the foot of the cliff
	boat = Node3D.new()
	boat.set_meta("keep", true)
	ch.floors[f].add_child(boat)
	boat.global_position = Vector3(EDGE_X + 6.0, -39.7, -163.0)
	var hull := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(2.6, 0.9, 7.0)
	hull.mesh = hm
	hull.material_override = ch._mat(Color(0.35, 0.24, 0.16))
	boat.add_child(hull)
	var bow := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(2.6, 1.8, 0.9)
	bow.mesh = pm
	bow.material_override = hull.material_override
	boat.add_child(bow)
	bow.rotation = Vector3(-PI * 0.5, 0, 0)
	bow.position = Vector3(0, 0, -4.3)
	var oar := MeshInstance3D.new()
	var om := BoxMesh.new()
	om.size = Vector3(5.5, 0.1, 0.25)
	oar.mesh = om
	oar.material_override = ch._mat(Color(0.6, 0.48, 0.32))
	boat.add_child(oar)
	oar.position = Vector3(0, 0.5, 0.5)
	oar.rotation.y = 0.3
	# the climb's own light: the boat's lantern and a little moonlight on the rock face
	for l in [[Vector3(EDGE_X + 6.0, -38.0, -160.0), Color(1.0, 0.7, 0.4), 2.5, 16.0], [Vector3(EDGE_X, -16.0, -152.0), Color(0.55, 0.65, 0.9), 1.6, 34.0],
			[Vector3(EDGE_X, 2.0, -138.0), Color(0.55, 0.65, 0.9), 1.2, 18.0]]:
		var ll: OmniLight3D = ch._light(f, l[0] - ch.origin[f], l[1], l[2], l[3])
		ll.shadow_enabled = false
		ll.set_meta("keep", true)
		climb_lights.append(ll)
	# the stair round the outer gate's guardhouse (where Vanilia changes): nothing to add


func _process(delta: float) -> void:
	if beam and is_instance_valid(beam):
		beam.rotation.y = sin(Time.get_ticks_msec() * 0.00018) * 1.1  # sweeps the sea, back and forth
	if boat and boat.visible:
		var t := Time.get_ticks_msec() * 0.001
		boat.rotation = Vector3(sin(t * 0.9) * 0.05, 0.25, sin(t * 1.3) * 0.06)
	if ch.stage == "tower" or ch.stage == "gate":
		ch._warnings_tick(delta)
		ch._loud_tick()
		ch._specks_tick(delta)


func status() -> String:
	match ch.stage:
		"climb":
			return "Up the sea cliff"
		"tower":
			return "Take the sentry tower quietly: the watchmen (%d/3)" % downed
		"gate":
			if inspector and is_instance_valid(inspector) and inspector.is_alive():
				return "Vanilia: take down the gate inspector without being seen"
			return "Vanilia: put on his uniform at the gate post"
	return ""


func goal() -> Variant:
	match ch.stage:
		"tower":
			for w in watchmen:
				if is_instance_valid(w) and w.is_alive():
					return w.global_position
		"gate":
			if inspector and is_instance_valid(inspector) and inspector.is_alive():
				return inspector.global_position
			if not uniform:
				return GATE_POST
	return null


# ---------- the climb ----------

## Every toy at the foot of the cliff, then up it in a short cutscene. Tap to skip.
func opening() -> void:
	ch.stage = "climb"
	started = _now()
	ch._objective(status())
	for t in ch.everyone:
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.visible = true
	await _climb_scene()
	for l in climb_lights:
		(l as Light3D).visible = false
	boat.visible = false
	# wait for the palace to finish warming up, if a phone is slow
	if ch.warm and not ch.warm.done:
		ch.main.hud.show_banner("", "The palace is waking up…", 2.0)
		await ch.warm.finished
	await _start_tower()


func _climb_scene() -> void:
	ch.cine_skip = false
	ch.cine_cam = Camera3D.new()
	ch.cine_cam.far = 900.0
	ch.add_child(ch.cine_cam)
	ch.cine_cam.make_current()
	ch.main.hud.cinema = true
	var climbers: Array = ch.everyone.duplicate()
	var tws: Array = []
	# everyone on the boulders at the foot, facing the rock
	var n := climbers.size()
	for i in n:
		var t = climbers[i]
		var x := EDGE_X - 9.0 + 18.0 * i / float(n - 1)
		t.global_position = Vector3(x, -38.4, CLIFF_Z - 1.6 - fmod(i * 1.7, 2.0))
		t.face_yaw = PI
		t.model.rotation.y = PI
	# 1: wide from the sea: the boat, the rock, the palace lit up far above
	ch._shot(Vector3(EDGE_X + 40, -31, -215), Vector3(EDGE_X, -8, -140), 46.0, null, null, Vector3(-0.8, 0.5, 0.9))
	ch.radio("DRAGON", "The cliff's sheer, so nobody guards it. Up you go. Quietly.", 4.0, true)
	for i in n:
		tws.append(_climb(climbers[i], i))
	await ch._cine_wait(4.5)
	# 2: close, beside the climbers: Edith first, of course
	ch._shot(Vector3(EDGE_X + 7, -22, CLIFF_Z - 7), Vector3(EDGE_X - 2, -17, CLIFF_Z), 42.0, null, null, Vector3(0, 0.9, 0))
	await ch._say("EDITH", "Handholds every half metre. Somebody built this wall to be climbed.", 4.0)
	# 3: Flopsy hops up past everyone; Hedwig doesn't bother climbing
	var flop = ch._toy("flopsy")
	ch._shot(Vector3(EDGE_X - 10, -10, CLIFF_Z - 9), Vector3(0, 0.6, 0), 44.0, null, flop)
	await ch._say("FLOPSY", "Wheee! Hup! Hup!", 2.2)
	await ch._say("HEDWIG", "Some of us have WINGS, Flopsy. Show-off.", 2.8)
	# 4: from the top, looking down: Bruno and Rudolph hauling Snorlax up on a rope
	var snor = ch._toy("snorlax")
	ch._shot(Vector3(5.0, 8.0, -8.0), Vector3(0, 0.6, 0), 48.0, snor, snor)  # out over the sea, following him up
	await ch._say("SNORLAX", "...Are we there yet.", 2.4)
	await ch._say("BRUNO", "Stop. Eating. The rope.", 2.6)
	# 5: over the edge, the sentry tower ahead
	ch._shot(Vector3(EDGE_X + 18, 2.2, -121.0), Vector3(-228, 6, -126), 50.0, null, null, Vector3(-0.3, 0.05, 0))
	await ch._cine_wait(1.0)
	await ch._say("DRAGON", "That's the sentry tower. Rocket, Rudolph, Snorlax, Bruno: take it, and its cameras. Not a sound.", 5.0)
	await ch._say("DRAGON", "Vanilia: the main gate. Everyone else, keep your heads down until it's ours.", 4.0)
	# skipped, or done
	for tw in tws:
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	ch.main.hud.cinema = false
	ch.main.camera_rig.cam.make_current()
	ch.cine_cam.queue_free()
	ch.cine_cam = null


## One toy up the cliff, hand over hand (Flopsy in big leaps, Hedwig flies, Snorlax is hauled).
func _climb(t, i: int) -> Tween:
	var x: float = t.global_position.x
	var tw: Tween = ch.create_tween()
	var wait := 0.6 + fmod(i * 0.37, 1.6)
	tw.tween_interval(wait)
	tw.tween_property(t, "global_position", Vector3(x, -37.0, CLIFF_Z), 0.4)
	var y := -37.0
	match t.kit_id:
		"hedwig":
			tw.tween_property(t, "global_position", Vector3(x, 0.4, CLIFF_Z + 1.0), 5.0).set_trans(Tween.TRANS_SINE)
		"flopsy":
			while y < -2.0:
				y = minf(y + 5.0, -2.0)
				tw.tween_property(t, "global_position", Vector3(x, y, CLIFF_Z), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.5)
		"snorlax":
			tw.tween_interval(4.0)
			tw.tween_property(t, "global_position", Vector3(x, -2.0, CLIFF_Z - 0.6), 15.0).set_trans(Tween.TRANS_SINE)
		_:
			var step := 1.1 + fmod(i * 0.23, 0.5)
			var secs := 0.32 + fmod(i * 0.11, 0.2)
			var k := 0
			while y < -2.0:
				y = minf(y + step, -2.0)
				k += 1
				var lean := 0.12 if k % 2 == 0 else -0.12
				tw.tween_property(t, "global_position", Vector3(x, y, CLIFF_Z), secs).set_trans(Tween.TRANS_QUAD)
				tw.parallel().tween_property(t.model, "rotation:z", lean, secs)
	# over the edge
	tw.tween_property(t, "global_position", Vector3(x, 1.0, -135.6), 0.35)
	tw.tween_property(t, "global_position", Vector3(x, 0.2, -132.4 + fmod(i * 1.3, 2.0)), 0.3)
	tw.parallel().tween_property(t.model, "rotation:z", 0.0, 0.3)
	return tw


# ---------- the sentry tower ----------

func _start_tower() -> void:
	await ch._fade(true)
	# the cams team by the cliff edge; everyone else waits low behind the rocks, out of sight
	var k := 0
	for t in ch.everyone:
		t.model.rotation.z = 0.0
		t.velocity = Vector3.ZERO
		if t.kit_id in CAMS:
			t.global_position = Vector3(EDGE_X - 4.0 + CAMS.find(t.kit_id) * 1.4, 0.2, -132.0)
			t.face_yaw = PI * 0.75
			t.process_mode = Node.PROCESS_MODE_INHERIT
		else:
			t.global_position = Vector3(EDGE_X + 8.0 + (k % 6) * 1.5, 0.2, -133.0 + (k / 6) * 1.3)
			t.face_yaw = PI
			t.process_mode = Node.PROCESS_MODE_DISABLED
			k += 1
	var cams: Array = []
	for id in CAMS:
		cams.append(ch._toy(id))
	ch.main.toys = cams
	if ch.main.player:
		ch.main.player.controlled = false
	ch.main.player = null
	ch.main.switch_to(0)
	ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	ch.main.camera_rig.yaw = PI * 0.62  # toward the tower
	# the watchmen: one at the foot of the stair, one walking the cliff, one at the cameras
	watchmen = [
		ch._g("bailey", Vector3(TOWER.x + 9.6, 0, TOWER.z + 21.5), 0, PI, []),
		ch._g("bailey", Vector3(TOWER.x - 14, 0, -129.5), 0, PI * 0.5, [Vector2(TOWER.x - 24, -129.5), Vector2(TOWER.x + 12, -129.5)]),
		ch._g("bailey", TOWER + Vector3(-1.5, TOP, 0.5), 1, PI * 0.5, []),
	]
	for w in watchmen:
		ch._named(w, "WATCHMAN")
		w.died.connect(_on_watchman_down)
	downed = 0
	ch.stage = "tower"
	started = _now()
	ch._objective(status())
	await ch._fade(false)
	ch.main.hud.show_banner("THE SENTRY TOWER", "Bruno · Rocket · Rudolph · Snorlax", 3.0)
	ch.main.hud.show_hint("Sneak up behind a watchman and ATTACK for a silent takedown · their cones show where they look · switch toys any time", 10.0)
	ch.radio("BRUNO", "Stay out of their lamps. Behind, and low. Like this.", 3.5)


func _on_watchman_down(_e = null) -> void:
	downed += 1
	ch._objective(status())
	if downed < 3:
		ch.radio(["ROCKET", "RUDOLPH", "SNORLAX"][downed - 1], ["One down. Nobody heard a thing.", "Two. He's having a nice little nap now.", "...zzz. Oh. Three? Already?"][downed - 1], 3.0)
		return
	_tower_taken()


func _tower_taken() -> void:
	ch.stage = "tower_done"
	await ch.get_tree().create_timer(1.2).timeout
	await ch._fade(true)
	# the cams team settles into the camera room
	var spots := [Vector3(-3.6, 0, 0), Vector3(-2.0, 0, 2.6), Vector3(1.5, 0, -2.5), Vector3(3.0, 0, 2.0)]
	var ids := ["rocket", "rudolph", "snorlax", "bruno"]
	for i in 4:
		var t = ch._toy(ids[i])
		t.global_position = TOWER + Vector3(0, TOP + 0.2, 0) + spots[i]
		t.velocity = Vector3.ZERO
		t.face_yaw = -PI * 0.5 if i == 0 else PI * 0.5
		t.model.rotation.y = t.face_yaw
		t.process_mode = Node.PROCESS_MODE_DISABLED
	var tw: Tween = ch.create_tween()
	tw.tween_property(screen_mat, "emission_energy_multiplier", 1.6, 1.2)
	ch.cine_skip = false
	ch.cine_cam = Camera3D.new()
	ch.cine_cam.far = 900.0
	ch.add_child(ch.cine_cam)
	ch.cine_cam.make_current()
	ch.main.hud.cinema = true
	await ch._fade(false)
	ch._shot(TOWER + Vector3(1.0, TOP + 2.6, 4.5), TOWER + Vector3(-5.2, TOP + 1.8, -0.5), 46.0)
	await ch._say("ROCKET", "Ooh. Sixteen cameras, and all of them are mine now. Every hall, every door.", 4.0)
	await ch._say("RUDOLPH", "And a nice warm room for building a bomb in. Ho ho.", 3.2)
	await ch._say("DRAGON", "Good. The tower holds, the cameras see. Now the gate.", 3.2)
	ch.main.hud.cinema = false
	ch.main.camera_rig.cam.make_current()
	ch.cine_cam.queue_free()
	ch.cine_cam = null
	await _start_gate()


# ---------- the gate ----------

func _start_gate() -> void:
	await ch._fade(true)
	var v = ch._toy("vanilia")
	v.global_position = Vector3(-24.0, 0.2, 416.0)
	v.velocity = Vector3.ZERO
	v.face_yaw = -PI * 0.5
	v.process_mode = Node.PROCESS_MODE_INHERIT
	ch.main.toys = [v]
	if ch.main.player:
		ch.main.player.controlled = false
	ch.main.player = null
	ch.main.switch_to(0)
	ch.main.camera_rig.global_position = v.global_position + Vector3(0, 1, 0)
	ch.main.camera_rig.yaw = -PI * 0.5
	ch.portcullis.position.y = 0.0
	# the inspector paces outside the gate, looking down the road
	inspector = ch._g("bailey", GATE_POST, 0, PI, [Vector2(2.0, 407.0), Vector2(11.0, 407.0)])
	ch._named(inspector, "GATE INSPECTOR")
	inspector.died.connect(_on_inspector_down)
	ch.stage = "gate"
	started = _now()
	ch._objective(status())
	await ch._fade(false)
	ch.main.hud.show_banner("THE MAIN GATE", "Vanilia", 2.5)
	ch.radio("VANILIA", "One inspector. One lovely uniform. Mine.", 3.0)


func _on_inspector_down(_e = null) -> void:
	ch._objective(status())
	ch._spot("uniform", "bailey", GATE_POST - ch.origin["bailey"], "UNIFORM", "Hold to put on the inspector's uniform", "vanilia", 1.5,
		func(): return ch.stage == "gate" and not uniform, _put_on_uniform)
	ch.radio("VANILIA", "Shh. Have a carrot. Sleep.", 2.5)


func _put_on_uniform() -> void:
	uniform = true
	ch.jobs["uniform"] = true
	var v = ch._toy("vanilia")
	FX.puff(v.global_position + Vector3(0, 0.8, 0), Color(0.45, 0.6, 0.5), 26)
	_cap(v)
	ch.stage = "gate_done"
	ch.radio("VANILIA", "Evening, sir. Papers? No? In you go. Next!", 3.5, true)
	await ch.get_tree().create_timer(2.0).timeout
	await ch._fade(true)
	# Vanilia stands the post from now on; the gate is ours
	v.global_position = GATE_POST + Vector3(0, 0.2, 0)
	v.velocity = Vector3.ZERO
	v.face_yaw = PI
	v.model.rotation.y = PI
	v.process_mode = Node.PROCESS_MODE_DISABLED
	ch.portcullis.position.y = 11.0
	for t in ch.everyone:
		if not t.kit_id in ["vanilia", "bruno", "snorlax"]:
			t.process_mode = Node.PROCESS_MODE_INHERIT
	ch.radio("DRAGON", "Gate's ours, tower's ours. Everyone in. Teams, to your places.", 4.0, true)
	await ch._begin_teams()


## The inspector's green cap and coat, on whoever wears his uniform.
func _cap(t) -> void:
	var ab := AABB()
	var first := true
	for mi in t.model.find_children("*", "MeshInstance3D", true, false):
		var gx: Transform3D = t.model.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		var b: AABB = gx * (mi as MeshInstance3D).get_aabb()
		ab = b if first else ab.merge(b)
		first = false
	# a rabbit's ears stand well above her head: the cap sits on the head, between them
	var top: float = ab.end.y * (0.66 if t.kit_id in ["vanilia", "ellen", "flopsy", "haneda"] else 0.97)
	var cap := Node3D.new()
	t.model.add_child(cap)
	var s: float = ab.size.x * 0.45  # cap sizes below are for a head about 0.6 wide
	cap.scale = Vector3.ONE * s / 0.45
	cap.position = Vector3(0, top, 0)
	var green := Plush.fabric(Color(0.15, 0.4, 0.25))
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.22
	cm.height = 0.2
	crown.mesh = cm
	crown.material_override = green
	cap.add_child(crown)
	crown.position = Vector3(0, -0.02, 0)
	var peak := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.3, 0.04, 0.18)
	peak.mesh = pm
	peak.material_override = ch._mat(Color(0.1, 0.1, 0.1), 0.4)
	cap.add_child(peak)
	peak.position = Vector3(0, -0.1, -0.24)
	var badge := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.1, 0.03)
	badge.mesh = bm
	badge.material_override = ch._glow(Color(1.0, 0.8, 0.32), 1.5)
	cap.add_child(badge)
	badge.position = Vector3(0, 0, -0.23)


func _now() -> float:
	return Time.get_ticks_msec() * 0.001


# ---------- test ----------

## The bot plays the opening: watches the climb, takes the tower and the gate.
func test(folder: String, tag: String) -> void:
	var cine_shots := OS.get_environment("SOFO_CINESHOTS") != ""
	var ck := 0
	var tc := _now()
	while ch.stage == "climb" or ch.stage == "":
		await ch._t_wait(2.0 if cine_shots else 0.5)
		if cine_shots and ch.cine_cam:
			ck += 1
			ch._t_shot(folder, tag, "climb_%02d" % ck)
	print("C5 HEIST climb took %.0fs" % (_now() - tc))
	await ch._t_wait(1.0)
	ch._t_shot(folder, tag, "02_tower_start")
	var t0 := _now()
	var p = ch.main.player
	# the watchman at the foot of the stair, from behind
	await _sneak_takedown(watchmen[0], [Vector3(TOWER.x + 12.0, 0, -126.0), Vector3(TOWER.x + 13.0, 0, TOWER.z + 12.0)])
	# the one on the cliff path: wait for him to walk away, then follow
	await _sneak_takedown(watchmen[1], [Vector3(TOWER.x + 14.0, 0, TOWER.z + 6.0), Vector3(TOWER.x + 14.0, 0, TOWER.z - 2.0)])
	# up the stair to the cameras
	ch.main.switch_to(1)  # Rocket
	p = ch.main.player
	await ch._bot_route([Vector3(TOWER.x + 14.0, 0, TOWER.z + 14.0), Vector3(TOWER.x + 9.2, 0, TOWER.z + 21.0), Vector3(TOWER.x + 9.2, TOP, TOWER.z - 3.0), Vector3(TOWER.x + 9.2, TOP, TOWER.z - 3.5)])
	ch._t_shot(folder, tag, "03_tower_stair")
	await _sneak_takedown(watchmen[2], [Vector3(TOWER.x + 5.0, TOP, TOWER.z - 3.5)])
	print("C5 HEIST tower took %.0fs downed=%d loud=%s player=%s y=%.1f" % [_now() - t0, downed, ch.loud.get("bailey", false), p.kit_id, p.global_position.y])
	var w := 0.0
	while ch.stage != "gate" and w < 30.0:
		await ch._t_wait(0.5)
		w += 0.5
	ch.cine_skip = true
	await ch._t_wait(1.5)
	ch._t_shot(folder, tag, "04_tower_cams")
	var t1 := _now()
	await _sneak_takedown(inspector, [Vector3(-12.0, 0, 416.0), Vector3(-4.0, 0, 411.0)])
	await ch._test_use("uniform")
	print("C5 HEIST gate took %.0fs uniform=%s stage=%s" % [_now() - t1, uniform, ch.stage])
	ch._t_shot(folder, tag, "05_gate")
	w = 0.0
	while ch.stage != "infiltrate" and w < 30.0:
		await ch._t_wait(0.5)
		w += 0.5


## Walk the bot up behind a guard (via `path`), wait until he's looking away, and take him down.
func _sneak_takedown(e, path: Array) -> void:
	var p = ch.main.player
	if not path.is_empty():
		await ch._bot_route(path)
	var t := 0.0
	while is_instance_valid(e) and e.is_alive() and t < 40.0:
		await ch.get_tree().physics_frame
		var d: float = ch.get_physics_process_delta_time()
		t += d
		var fwd := Vector3(-sin(e.face_yaw), 0, -cos(e.face_yaw))
		var behind: Vector3 = e.global_position - fwd * 1.1
		var to: Vector3 = behind - p.global_position
		to.y = 0.0
		var looking_at_us: bool = fwd.dot((p.global_position - e.global_position).normalized()) > -0.2
		var walking: bool = e.patrol.size() > 0
		if to.length() > 0.5 and not (looking_at_us and (walking or to.length() > 4.0)):
			ch.main.camera_rig.yaw = atan2(-to.x, -to.z)
			p.move_input = Vector2(0, -1)
		else:
			p.move_input = Vector2.ZERO
		if e.can_takedown(p) and p.finisher_target == e:
			p.press("light")
	p.move_input = Vector2.ZERO
	if is_instance_valid(e) and e.is_alive():
		print("C5 HEIST takedown failed on ", e.global_position, " unaware=", e.unaware)
		e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await ch._t_wait(0.8)
