extends Node
## Chapter 5: the BELL team (design/chapter5-rework.md, part 2, teams C and E).
##
## HEDWIG, dressed as the captain of the servants (the servants' cover meter keeps her safe
## among the cooks), walks through the kitchen to the old vent hatch behind the bread ovens. The
## hatch opens with the key the servants swapped, or Rocket can force it from the cams. Up the
## shaft and along the service duct high on the ballroom walls: fans to time (they knock you back
## while they spin), grates to watch the guards through. At the end, a grate right over the
## ceremonial bell by the throne: she lowers Rudolph's bomb into it (a hold), while the cams loop
## the ballroom camera. Rudolph builds it in the tower and talks her through it on the radio.
##
## EDITH is the shadow:
##   unseen from behind: a guard can't feel her standing at his back;
##   shadow step: in the dark (a room the cams blacked out, the cellars with their lamps cut) she
##     blinks to the next dark spot up to 8 m away (the POUNCE button turns into SHADOW STEP);
##   silent chain: every takedown of hers earns a mark, and marks pounce (Splinter Cell);
##   Goldhorn's sword: once the servants know where he hangs it, she can take it from the
##     throne's back, and he'll fight the finale with a candlestick.

const HATCH := Vector3(66, 0, 80)  # behind the bread ovens, in the kitchen's west corner
const DUCT_Y := 13.0  # the duct's floor, high on the ballroom walls
const DUCT_IN := Vector3(57.4, DUCT_Y + 0.3, 88.0)  # where the shaft from the hatch comes out
## The duct runs north along the east wall (x 57.4), west along the north wall (z -17.6), then a
## short spur south over the bell. Each run: from, to (centre line, floor height).
const RUNS := [[Vector3(57.4, DUCT_Y, 90.0), Vector3(57.4, DUCT_Y, -17.6)], [Vector3(57.4, DUCT_Y, -17.6), Vector3(9.0, DUCT_Y, -17.6)],
	[Vector3(9.0, DUCT_Y, -17.6), Vector3(9.0, DUCT_Y, -10.6)]]
const FANS := [Vector3(57.4, DUCT_Y, 52.0), Vector3(57.4, DUCT_Y, 12.0), Vector3(33.0, DUCT_Y, -17.6)]
const GRATES := [Vector3(57.4, DUCT_Y, 70.0), Vector3(57.4, DUCT_Y, 30.0), Vector3(45.0, DUCT_Y, -17.6)]
const BELL := Vector3(9.0, 1.0, -12.0)  # the ceremonial bell stands on the dais, by the throne
const PLANT := Vector3(9.0, DUCT_Y, -11.6)
const SWORD := Vector3(0, 1.0, -17.6)  # behind the throne
const W := 3.2  # the duct's inside: 3.2 wide, 2.7 tall
const H := 2.7

var ch
var fans: Array = []  # {node, at, axis, spin: bool, t}
var bell: Node3D
var sword: Node3D
var in_vents := false
var planted := false
var sword_taken := false
var hatch_open := false  # forced from the cams
var knocks := 0
var active := false
var plant_hint := 0.0


func _init(chapter) -> void:
	ch = chapter


# ---------- building ----------

func build() -> void:
	var f := "hall"
	var metal: Material = ch._arch("tiles", Color(0.62, 0.64, 0.66), 0.6)
	var dark: Material = ch._mat(Color(0.12, 0.12, 0.13), 0.7, 0.5)
	for r in RUNS:
		_duct(f, r[0], r[1], metal, dark)
	# the end of the spur: a grate over the bell, with a lamp
	ch._bx(f, Vector3(W + 0.6, H + 0.4, 0.3), PLANT + Vector3(0, H * 0.5, 1.2), metal)
	for i in 6:
		ch._bx(f, Vector3(0.08, 0.08, 2.4), PLANT + Vector3(-1.2 + i * 0.48, -0.05, 0.0), dark, false)
	# fans: a hub and four blades across the duct
	for p in FANS:
		var n := Node3D.new()
		n.set_meta("keep", true)
		ch.floors[f].add_child(n)
		n.global_position = p + Vector3(0, H * 0.5, 0)
		var along_x: bool = absf(p.z - (-17.6)) < 0.1
		if along_x:
			n.rotation.y = PI * 0.5
		for k in 4:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.5, H * 0.92, 0.08)
			b.mesh = bm
			b.material_override = ch._mat(Color(0.7, 0.72, 0.75), 0.4, 0.8)
			var arm := Node3D.new()
			arm.rotation.z = k * PI * 0.5
			n.add_child(arm)
			arm.add_child(b)
			b.position = Vector3(0, H * 0.23, 0)
		var hub := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.3
		hm.bottom_radius = 0.3
		hm.height = 0.3
		hub.mesh = hm
		hub.rotation.x = PI * 0.5
		hub.material_override = dark
		n.add_child(hub)
		var warn: OmniLight3D = ch._light(f, p + Vector3(0, H - 0.3, 0) - ch.origin[f], Color(1.0, 0.35, 0.2), 1.2, 6.0)
		warn.shadow_enabled = false
		fans.append({"node": n, "at": p, "along_x": along_x, "spin": true, "t": randf_range(0.0, 3.0), "light": warn})
	# the ceremonial bell: a bronze bell in a gilded frame, with the king's hammer
	bell = Node3D.new()
	bell.set_meta("keep", true)
	ch.floors[f].add_child(bell)
	bell.global_position = BELL
	var gold: Material = ch._mat(ch.GOLD, 0.3, 0.8)
	for x in [-2.0, 2.0]:
		ch._bx(f, Vector3(0.4, 6.0, 0.4), BELL + Vector3(x, 3.0, 0), gold)
	ch._bx(f, Vector3(4.8, 0.4, 0.5), BELL + Vector3(0, 6.1, 0), gold, false)
	var bronze: Material = ch._mat(Color(0.72, 0.5, 0.25), 0.35, 0.9)
	var bmi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 1.5
	cm.height = 2.2
	bmi.mesh = cm
	bmi.material_override = bronze
	bell.add_child(bmi)
	bmi.position = Vector3(0, 4.6, 0)
	var lip := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.35
	tm.outer_radius = 1.62
	lip.mesh = tm
	lip.material_override = bronze
	bell.add_child(lip)
	lip.position = Vector3(0, 3.5, 0)
	ch._block(f, Vector3(3.2, 3.5, 3.2), BELL + Vector3(0, 1.75, 0))
	ch._sign(f, "THE GREAT BELL", BELL + Vector3(0, 0.8, 1.8) - ch.origin[f], 0.0, ch.GOLD, 48)
	# Goldhorn's sword, hung on the throne's back
	sword = Node3D.new()
	sword.set_meta("keep", true)
	ch.floors[f].add_child(sword)
	sword.global_position = Vector3(0, 3.4, -16.65)
	var blade := MeshInstance3D.new()
	var blm := BoxMesh.new()
	blm.size = Vector3(0.22, 3.0, 0.08)
	blade.mesh = blm
	blade.material_override = ch._mat(Color(0.85, 0.88, 0.92), 0.2, 1.0)
	sword.add_child(blade)
	blade.rotation.z = 0.5
	var guard := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.9, 0.14, 0.14)
	guard.mesh = gm
	guard.material_override = gold
	sword.add_child(guard)
	guard.rotation.z = 0.5
	guard.position = Vector3(0.45, -0.75, 0)
	# the spots
	ch._spot("hatch", f, ch._w(f, HATCH), "VENT HATCH", "Hedwig: open the hatch and climb into the vents", "hedwig", 1.2,
		func(): return ch.jobs.get("vent_key", false) or hatch_open, _enter_vents)
	ch._spot("plant", f, ch._w(f, PLANT), "PLANT THE BOMB", "Hedwig: lower Rudolph's bomb into the bell (hold)", "hedwig", 4.0,
		func(): return in_vents and ch.cams.covered(BELL), _plant)
	ch._spot("sword", f, ch._w(f, SWORD), "TAKE SWORD", "Edith: lift Goldhorn's sword off the throne", "edith", 1.6,
		func(): return ch.jobs.get("goldhorn", false), _take_sword)


## One straight run of duct: a floor (with gaps over the grates), a ceiling and two walls.
func _duct(f: String, a: Vector3, b: Vector3, metal: Material, dark: Material) -> void:
	var along_x: bool = absf(a.z - b.z) < 0.1
	var lo: float = minf(a.x, b.x) if along_x else minf(a.z, b.z)
	var hi: float = maxf(a.x, b.x) if along_x else maxf(a.z, b.z)
	var fixed: float = a.z if along_x else a.x
	var c := func(s: float, y: float, off: float) -> Vector3:
		return Vector3(s, y, fixed + off) if along_x else Vector3(fixed + off, y, s)
	var sz := func(len: float, hh: float, th: float) -> Vector3:
		return Vector3(len, hh, th) if along_x else Vector3(th, hh, len)
	var lo2 := lo - W * 0.5
	var hi2 := hi + W * 0.5
	var mid := (lo2 + hi2) * 0.5
	var length := hi2 - lo2
	# the floor, in pieces round the grates
	var cuts: Array = []
	for g in GRATES:
		var gs: float = g.x if along_x else g.z
		var gf: float = g.z if along_x else g.x
		if absf(gf - fixed) < 0.1 and gs > lo2 and gs < hi2:
			cuts.append(gs)
	cuts.sort()
	var from := lo2
	for gs in cuts:
		_floor(f, c, sz, from, gs - 1.5, metal)
		# the grate: bars you see the room through, and an invisible floor under them
		for k in 7:
			ch._bx(f, sz.call(0.08, 0.1, W), c.call(gs - 1.5 + k * 0.5, DUCT_Y - 0.05, 0.0), dark, false)
		ch._block(f, sz.call(3.0, 0.4, W), c.call(gs, DUCT_Y - 0.2, 0.0))
		from = gs + 1.5
	_floor(f, c, sz, from, hi2, metal)
	_nc(ch._bx(f, sz.call(length, 0.3, W + 0.6), c.call(mid, DUCT_Y + H + 0.15, 0.0), metal))
	# the side walls, open where another run joins (the corners and the spur)
	for s in [-1.0, 1.0]:
		var line: float = fixed + s * (W * 0.5 + 0.15)
		var gaps: Array = []
		for r in RUNS:
			var o_x: bool = absf(r[0].z - r[1].z) < 0.1
			if o_x == along_x:
				continue
			var o_fixed: float = r[0].z if o_x else r[0].x
			var o_lo: float = (minf(r[0].x, r[1].x) if o_x else minf(r[0].z, r[1].z)) - W * 0.5
			var o_hi: float = (maxf(r[0].x, r[1].x) if o_x else maxf(r[0].z, r[1].z)) + W * 0.5
			if line > o_lo and line < o_hi:  # the other run crosses this wall's line
				gaps.append([o_fixed - W * 0.5, o_fixed + W * 0.5])
		gaps.sort_custom(func(g1, g2): return g1[0] < g2[0])
		var w0 := lo2 - 0.3
		for g in gaps:
			_wall(f, c, sz, w0, g[0], line - fixed, metal)
			w0 = g[1]
		_wall(f, c, sz, w0, hi2 + 0.3, line - fixed, metal)
	# a cap on each dead end (an end that opens into another run stays open)
	for e in [lo2, hi2]:
		var inward: float = 0.6 if e == lo2 else -0.6
		var probe: Vector3 = c.call(e + inward, DUCT_Y, 0.0)
		if not _in_other(probe, a, b):
			_nc(ch._bx(f, sz.call(0.3, H + 0.4, W + 0.6), c.call(e - signf(inward) * 0.15, DUCT_Y + H * 0.5, 0.0), metal))
	# a faint light inside every 12 m, so you can see where you're crawling
	var k2 := 0.0
	while k2 < length:
		var l: OmniLight3D = ch._light(f, c.call(lo2 + k2 + 4.0, DUCT_Y + H - 0.4, 0.0) - ch.origin[f], Color(0.6, 0.75, 1.0), 0.7, 8.0)
		l.shadow_enabled = false
		k2 += 12.0


func _floor(f: String, c: Callable, sz: Callable, a: float, b: float, metal: Material) -> void:
	if b - a < 0.2:
		return
	_nc(ch._bx(f, sz.call(b - a, 0.3, W + 0.6), c.call((a + b) * 0.5, DUCT_Y - 0.15, 0.0), metal))


func _wall(f: String, c: Callable, sz: Callable, a: float, b: float, off: float, metal: Material) -> void:
	if b - a < 0.1:
		return
	_nc(ch._bx(f, sz.call(b - a, H + 0.4, 0.3), c.call((a + b) * 0.5, DUCT_Y + H * 0.5, off), metal))


## Duct pieces are "noclimb": a toy mantling inside the low duct would pop up through its roof.
func _nc(n: Node) -> void:
	if n is StaticBody3D:
		n.add_to_group("noclimb")


## Is this point inside a run of duct other than a..b?
func _in_other(p: Vector3, a: Vector3, b: Vector3) -> bool:
	for r in RUNS:
		if r[0] == a and r[1] == b:
			continue
		var lo := Vector3(minf(r[0].x, r[1].x) - W * 0.5, 0, minf(r[0].z, r[1].z) - W * 0.5)
		var hi := Vector3(maxf(r[0].x, r[1].x) + W * 0.5, 0, maxf(r[0].z, r[1].z) + W * 0.5)
		if p.x > lo.x and p.x < hi.x and p.z > lo.z and p.z < hi.z:
			return true
	return false


func start() -> void:
	active = true
	var h = ch._toy("hedwig")
	var e = ch._toy("edith")
	for t in [h, e]:
		t.reparent(ch.floors["hall"])
		t.velocity = Vector3.ZERO
		t.ai_post = null
		t.process_mode = Node.PROCESS_MODE_INHERIT
	h.global_position = Vector3(150, 0.2, 97)
	e.global_position = Vector3(148, 0.2, 98.5)
	h.face_yaw = 0.0
	e.face_yaw = 0.0
	e.set_meta("shadow", true)  # unseen from behind (enemy.gd)
	ch.servants.cover_toys.append("hedwig")
	ch.servants.dress(h)


# ---------- every frame ----------

func _process(delta: float) -> void:
	if not active or ch.stage != "infiltrate":
		return
	for fan in fans:
		fan["t"] -= delta
		if fan["t"] <= 0.0:
			fan["spin"] = not fan["spin"]
			fan["t"] = 3.4 if fan["spin"] else 2.2
			(fan["light"] as Light3D).visible = fan["spin"]
		var n: Node3D = fan["node"]
		if fan["spin"]:
			n.rotate_object_local(Vector3(0, 0, 1), delta * 14.0)
		# spinning blades knock you back down the duct
		if fan["spin"]:
			for t in ch.everyone:
				if not in_vents and t.kit_id == "hedwig":
					continue
				var to: Vector3 = t.global_position - fan["at"]
				if absf(to.y - 0.5) > 2.0:
					continue
				var along: float = to.x if fan["along_x"] else to.z
				var side: float = to.z if fan["along_x"] else to.x
				if absf(along) < 0.7 and absf(side) < W * 0.5:
					var dir := Vector3(signf(along) if along != 0.0 else 1.0, 0, 0) if fan["along_x"] else Vector3(0, 0, signf(along) if along != 0.0 else 1.0)
					t.global_position += dir * 2.6
					t.velocity = dir * 4.0
					t.receive_hit(6.0, null, true)  # a fan blade cannot be blocked
					knocks += 1
					FX.number(t.global_position + Vector3(0, 1.5, 0), "FAN!", Color(1.0, 0.5, 0.3), true)
					if knocks == 1:
						ch.radio("HEDWIG", "Ow. Wait for the blades to stop, then go.", 2.5, true)
	plant_hint -= delta
	if in_vents and not planted and plant_hint <= 0.0 and ch.main.player and ch.main.player.kit_id == "hedwig" \
			and ch.main.player.global_position.distance_to(PLANT) < 4.0 and not ch.cams.covered(BELL):
		plant_hint = 8.0
		ch.radio("RUDOLPH", "Not yet, Hedwig! Goldhorn's office can see the bell. Rocket, loop the BALLROOM camera!", 4.0, true)


# ---------- jobs ----------

func _enter_vents() -> void:
	var h = ch._toy("hedwig")
	await ch._fade(true)
	h.global_position = DUCT_IN
	h.velocity = Vector3.ZERO
	h.face_yaw = 0.0  # north, along the duct
	in_vents = true
	ch.jobs["vents"] = true
	ch.main.camera_rig.yaw = 0.0
	ch.main.camera_rig.global_position = h.global_position + Vector3(0, 1, 0)
	await ch._fade(false)
	ch.radio("HEDWIG", "In the vents. It smells of old bread and older mice.", 3.0, true)
	ch.radio("RUDOLPH", "Follow the duct along the ballroom wall to the bell. Mind the fans: they stop every few seconds.", 4.0)
	ch._refresh_objective()


func _plant() -> void:
	planted = true
	ch.jobs["bomb_planted"] = true
	ch.radio("RUDOLPH", "Gently... red wire to the clapper... and the little green button stays UN-pressed. Ho ho.", 4.0, true)
	ch.radio("HEDWIG", "It's in. One bell, ready to ring the loudest note of its life.", 3.5)
	var glow := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.5, 0.35, 0.5)
	glow.mesh = gm
	glow.material_override = ch._glow(Color(1.0, 0.3, 0.2), 1.0)
	bell.add_child(glow)
	glow.position = Vector3(0, 4.4, 0)
	await ch.get_tree().create_timer(2.5).timeout
	# out through the grate, down onto the dais, and back to being the captain of the servants
	await ch._fade(true)
	var h = ch._toy("hedwig")
	in_vents = false
	h.global_position = Vector3(16.0, 0.3, -4.0)
	h.velocity = Vector3.ZERO
	await ch._fade(false)
	ch.radio("DRAGON", "Bomb's in the bell. Now nobody does anything silly until nine.", 3.5)
	ch._refresh_objective()
	ch._check_finale()


func _take_sword() -> void:
	sword_taken = true
	ch.jobs["sword"] = true
	sword.visible = false
	FX.puff(SWORD + Vector3(0, 2.0, 0), Color(0.3, 0.3, 0.35), 20)
	ch.radio("EDITH", "One champion's sword. He'll be fighting with the cutlery.", 3.0, true)
	ch._refresh_objective()


## Rocket forces the hatch open from the kitchen camera.
func force_hatch() -> void:
	hatch_open = true
	ch.radio("ROCKET", "Hatch behind the bread ovens: open. You're welcome, Hedwig.", 3.0, true)


# ---------- Edith ----------

## Somewhere dark enough to step through: an area the cams blacked out, the duct, or the
## cellars once Rocket cut their lamps.
func is_dark(p: Vector3) -> bool:
	if ch.cams.feed_at(p) != "" and ch.cams.dark.has(ch.cams.feed_at(p)):
		return true
	if p.y < -1.0:
		return ch.jobs.get("lamps", false)
	return false


func shadow_ready() -> bool:
	var p = ch.main.player
	return p != null and p.kit_id == "edith" and is_dark(p.global_position) and _step_to() != null


## Up to 8 m the way the camera looks, onto floor, with nothing in the way and still dark.
func _step_to() -> Variant:
	var p = ch.main.player
	var fwd: Vector3 = ch.main.camera_rig.forward()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var space: PhysicsDirectSpaceState3D = ch.get_world_3d().direct_space_state
	for d in [8.0, 6.0, 4.0]:
		var to: Vector3 = p.global_position + fwd * d
		if not is_dark(to):
			continue
		var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 0.8, 0), to + Vector3(0, 0.8, 0), 1)
		if not space.intersect_ray(q).is_empty():
			continue
		var q2 := PhysicsRayQueryParameters3D.create(to + Vector3(0, 1.0, 0), to + Vector3(0, -1.5, 0), 1)
		var hit := space.intersect_ray(q2)
		if hit.is_empty():
			continue
		return hit["position"] + Vector3(0, 0.1, 0)
	return null


func shadow_step() -> void:
	var to = _step_to()
	if to == null:
		return
	var p = ch.main.player
	FX.puff(p.global_position + Vector3(0, 0.6, 0), Color(0.15, 0.1, 0.25), 18)
	p.global_position = to
	p.velocity = Vector3.ZERO
	FX.puff(p.global_position + Vector3(0, 0.6, 0), Color(0.15, 0.1, 0.25), 18)
	SFX.play("ui_tap")


# ---------- for the team tab and the trail ----------

func status() -> String:
	if planted and (sword_taken or not ch.jobs.get("goldhorn", false)):
		return ("Bomb in the bell ✓" if sword_taken else "Bomb in the bell · Edith: wait for word of Goldhorn's sword") + ("" if not sword_taken else "")
	var hp := ""
	if not ch.jobs.get("vent_key", false) and not hatch_open:
		hp = "Hedwig: the vent hatch is locked (servants: swap the key, or Rocket forces it)"
	elif not in_vents and not planted:
		hp = "Hedwig: through the kitchen to the vent hatch behind the bread ovens"
	elif not planted:
		hp = "Hedwig: along the duct to the bell · the cams must loop the BALLROOM"
	if ch.jobs.get("goldhorn", false) and not sword_taken:
		return (hp + " · " if hp != "" else "") + "Edith: steal Goldhorn's sword from the throne"
	return hp if hp != "" else "Bomb in the bell ✓"


func goal() -> Variant:
	var p = ch.main.player
	if p == null:
		return null
	if p.kit_id == "edith":
		if ch.jobs.get("goldhorn", false) and not sword_taken:
			return SWORD
		return ch._toy("hedwig").global_position
	if planted:
		return null
	if in_vents:
		return PLANT
	return HATCH


func done() -> bool:
	return planted
