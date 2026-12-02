extends Node3D
## One regiment on the battlefield: a block of soldiers that moves, fights and can rout.
## Soldiers are drawn in batches (MultiMesh), not as separate nodes, so big battles
## stay cheap on phones. Combat is resolved per regiment: volleys, shells, melee scrums.

signal routed(reg)

const TYPES := {
	"rifles": {"name": "RIFLES", "count": 30, "speed": 2.6, "range": 24.0, "melee": 0.6, "reload": 2.8, "acc": 0.16, "cols": 10, "spacing": 1.0},
	"melee": {"name": "SWORDS", "count": 30, "speed": 2.9, "range": 0.0, "melee": 1.3, "cols": 10, "spacing": 0.9},
	"cavalry": {"name": "CAVALRY", "count": 16, "speed": 6.2, "range": 0.0, "melee": 1.5, "charge": 2.5, "cols": 8, "spacing": 1.4},
	"cannon": {"name": "CANNONS", "count": 4, "speed": 1.5, "range": 48.0, "melee": 0.2, "reload": 5.5, "cols": 4, "spacing": 3.2},
}
const TEAM_COLOR := {"moonlit": Color(0.2, 0.36, 0.95), "wilden": Color(0.2, 0.6, 0.26)}
const CONTACT := 3.2  # centre-to-front distance at which regiments are locked in melee

var team := "moonlit"
var kind := "rifles"
var stats: Dictionary
var manager  # the battle manager

var pos: Array[Vector3] = []
var alive: Array[bool] = []
var fall_t: Array[float] = []  # < 0 standing; >= 0 seconds since falling
var initial := 0
var centre := Vector3.ZERO
var facing := 0.0  # yaw; the front rank faces this way
var target_pos := Vector3.ZERO
var target_reg = null
var morale := 100.0
var routing := false
var reload_t := 0.0
var melee_t := 0.0
var selected := false
var in_melee := false
var bob_t := 0.0
var charge_ready := true

var mm_body: MultiMeshInstance3D
var mm_head: MultiMeshInstance3D
var mm_extra: MultiMeshInstance3D  # horses or cannon barrels
var ring: MeshInstance3D
var label: Label3D


func setup(t: String, k: String, at: Vector3, yaw: float, m) -> void:
	team = t
	kind = k
	stats = TYPES[k]
	manager = m
	centre = at
	target_pos = at
	facing = yaw
	initial = stats["count"]
	reload_t = randf() * 2.0
	for i in initial:
		pos.append(at + slot(i))
		alive.append(true)
		fall_t.append(-1.0)


func _ready() -> void:
	var col: Color = TEAM_COLOR[team]
	mm_body = _batch(_sphere(0.42), Plush.fabric(col))
	mm_head = _batch(_sphere(0.3), Plush.fabric(col.lightened(0.15)))
	if kind == "cavalry":
		var horse := BoxMesh.new()
		horse.size = Vector3(0.5, 0.6, 1.3)
		mm_extra = _batch(horse, Plush.fabric(Color(0.55, 0.4, 0.28)))
	elif kind == "cannon":
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.18
		barrel.bottom_radius = 0.26
		barrel.height = 1.8
		var m: StandardMaterial3D = Plush.fabric(Color(0.18, 0.17, 0.2), 0.2).duplicate()
		m.metallic = 0.6
		m.roughness = 0.4
		mm_extra = _batch(barrel, m)
	ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	ring.mesh = torus
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1.0, 0.85, 0.3)
	ring.material_override = rm
	ring.visible = false
	add_child(ring)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 52
	label.outline_size = 14
	label.outline_modulate = Color(0.05, 0.04, 0.1)
	label.pixel_size = 0.02
	label.modulate = col.lightened(0.5)
	add_child(label)


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _batch(mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = initial
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	add_child(inst)
	return inst


# ---------- queries ----------

func display_name() -> String:
	return stats["name"]


func count() -> int:
	var n := 0
	for a in alive:
		if a:
			n += 1
	return n


func active() -> bool:
	return not routing and count() > 0


func is_ranged() -> bool:
	return stats["range"] > 0.0


func forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


## Formation slot of soldier i, relative to the centre (front rank first).
func slot(i: int) -> Vector3:
	var cols: int = stats["cols"]
	var sp: float = stats["spacing"]
	var c := i % cols
	var r := i / cols
	var local := Vector3((c - (cols - 1) / 2.0) * sp, 0, r * sp - sp)
	return local.rotated(Vector3.UP, facing)


func depth() -> float:
	var rows := ceili(float(initial) / float(stats["cols"]))
	return rows * stats["spacing"]


# ---------- orders ----------

func order_move(p: Vector3) -> void:
	if routing:
		return
	target_reg = null
	var d := p - centre
	d.y = 0.0
	if d.length() > 1.0:
		facing = atan2(-d.x, -d.z)
	target_pos = p


func order_attack(r) -> void:
	if routing:
		return
	target_reg = r
	charge_ready = true


# ---------- simulation ----------

func sim(delta: float) -> void:
	if count() == 0:
		return
	bob_t += delta
	morale = minf(morale + (0.0 if in_melee else 3.0) * delta, 100.0)
	if target_reg != null and (not is_instance_valid(target_reg) or not target_reg.active()):
		target_reg = null
	if target_reg == null and not routing:
		_auto_target()

	var goal := target_pos
	var spd: float = stats["speed"]
	in_melee = false
	if routing:
		var threat = manager.nearest_regiment(centre, _enemy_team())
		var away := Vector3(0, 0, 1 if team == "moonlit" else -1)
		if threat:
			away = (centre - threat.centre).normalized()
		goal = centre + away * 10.0
		spd *= 1.25
	elif target_reg != null:
		var to: Vector3 = target_reg.centre - centre
		to.y = 0.0
		var dist := to.length()
		facing = lerp_angle(facing, atan2(-to.x, -to.z), 1.0 - exp(-3.0 * delta))
		if is_ranged():
			goal = centre if dist <= stats["range"] * 0.9 else centre + to.normalized() * (dist - stats["range"] * 0.85)
		else:
			goal = target_reg.centre - to.normalized() * (CONTACT * 0.8)
			if dist < CONTACT + 0.5:
				in_melee = true
				goal = centre
	var step := goal - centre
	step.y = 0.0
	if step.length() > 0.2:
		centre += step.normalized() * minf(spd * delta, step.length())
	_fight(delta)
	_place_soldiers(delta)
	if routing and _off_field():
		for i in alive.size():
			alive[i] = false
		visible = false


func _enemy_team() -> String:
	return "wilden" if team == "moonlit" else "moonlit"


func _auto_target() -> void:
	# idle regiments defend themselves against anything that comes close
	var reach: float = stats["range"] if is_ranged() else 9.0
	var r = manager.nearest_regiment(centre, _enemy_team())
	if r and (r.centre - centre).length() < reach:
		target_reg = r


func _fight(delta: float) -> void:
	if routing or target_reg == null:
		return
	var dist: float = (target_reg.centre - centre).length()
	if is_ranged() and dist <= stats["range"]:
		reload_t -= delta
		if reload_t <= 0.0:
			reload_t = stats["reload"] * randf_range(0.85, 1.15)
			if kind == "cannon":
				_fire_cannons()
			else:
				_volley(dist)
	if in_melee:
		melee_t -= delta
		if melee_t <= 0.0:
			melee_t = 0.5
			var power: float = count() * stats["melee"] * 0.035
			if kind == "cavalry" and charge_ready:
				power *= stats["charge"]  # the first crash of a cavalry charge
				charge_ready = false
				FX.shake(0.15)
				SFX.at("hit_heavy", centre, 4.0, 0.1, true, 0.2)
			SFX.at("melee", centre + Vector3(0, 1, 0), -4.0, 0.15, true, 0.35)
			if _flanking(target_reg):
				power *= 1.6
				target_reg.lose_morale(4.0)
			target_reg.take_losses(_rand_round(power), self)


## Attacking from the side or rear hits harder and breaks morale faster.
func _flanking(r) -> bool:
	var from_them: Vector3 = (centre - r.centre).normalized()
	return r.forward().dot(from_them) < -0.2


func _volley(dist: float) -> void:
	var shooters := count()
	var acc: float = stats["acc"] * (1.2 - dist / stats["range"] * 0.6)
	var hits := 0
	for i in shooters:
		if randf() < acc:
			hits += 1
	# smoke along the front rank and a few tracers so volleys read from far away
	var fronts := _front_soldiers(4)
	SFX.at("volley", centre + Vector3(0, 1, 0), -2.0, 0.1, true, 0.15)
	for p in fronts:
		FX.puff(p + Vector3(0, 0.9, 0), Color(0.85, 0.85, 0.85), 4, 0.12)
	for k in mini(3, hits):
		var a: Vector3 = fronts.pick_random() if not fronts.is_empty() else centre
		FX.tracer(a + Vector3(0, 0.8, 0), target_reg.random_soldier() + Vector3(0, 0.6, 0))
	target_reg.take_losses(hits, self)


func _fire_cannons() -> void:
	SFX.at("cannon", centre + Vector3(0, 1, 0), 0.0, 0.1, true, 0.2)
	for i in alive.size():
		if not alive[i] or fall_t[i] >= 0.0:
			continue
		var aim: Vector3 = target_reg.centre + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		manager.fire_shell(pos[i] + Vector3(0, 0.9, 0) + forward() * 1.0, aim, _enemy_team())
		FX.puff(pos[i] + Vector3(0, 0.9, 0) + forward() * 1.2, Color(0.8, 0.8, 0.8), 10, 0.18)
		FX.flash(pos[i] + forward(), Color(1.0, 0.7, 0.4), 3.0, 6.0, 0.15)


func _front_soldiers(n: int) -> Array:
	var out := []
	for i in alive.size():
		if alive[i] and fall_t[i] < 0.0:
			out.append(pos[i])
			if out.size() >= n * 3:
				break
	out.shuffle()
	return out.slice(0, n)


func random_soldier() -> Vector3:
	var idx := []
	for i in alive.size():
		if alive[i] and fall_t[i] < 0.0:
			idx.append(i)
	return pos[idx.pick_random()] if not idx.is_empty() else centre


func _rand_round(x: float) -> int:
	return int(x) + (1 if randf() < x - int(x) else 0)


func take_losses(n: int, _from) -> void:
	for k in n:
		var idx := []
		for i in alive.size():
			if alive[i] and fall_t[i] < 0.0:
				idx.append(i)
		if idx.is_empty():
			return
		var i: int = idx.pick_random()
		fall_t[i] = 0.0
		lose_morale(100.0 / initial * 1.4)
		if randf() < 0.5:
			FX.puff(pos[i] + Vector3(0, 0.5, 0), Color(0.97, 0.95, 0.9), 5, 0.06)
	if count_standing() == 0:
		_check_rout()


func count_standing() -> int:
	var n := 0
	for i in alive.size():
		if alive[i] and fall_t[i] < 0.0:
			n += 1
	return n


func lose_morale(amount: float) -> void:
	morale -= amount
	_check_rout()


func _check_rout() -> void:
	if routing:
		return
	var ratio := float(count_standing()) / float(initial)
	if morale <= 0.0 or ratio < 0.25:
		routing = true
		target_reg = null
		FX.number(centre + Vector3(0, 3, 0), "ROUTING!", Color(1.0, 0.6, 0.4), true)
		routed.emit(self)


func kill_at(p: Vector3, radius: float) -> void:
	for i in alive.size():
		if alive[i] and fall_t[i] < 0.0 and (pos[i] - p).length() < radius:
			fall_t[i] = 0.0
			lose_morale(100.0 / initial * 2.0)


## Hands soldier i over to the hero fight as a full enemy; it leaves the batch.
func promote_near(p: Vector3, radius: float, max_n: int) -> Array:
	var out := []
	for i in alive.size():
		if out.size() >= max_n:
			break
		if alive[i] and fall_t[i] < 0.0 and (pos[i] - p).length() < radius:
			alive[i] = false
			out.append(pos[i])
	return out


func _off_field() -> bool:
	return absf(centre.x) > 70.0 or absf(centre.z) > 70.0


func _place_soldiers(delta: float) -> void:
	var moving := (target_pos - centre).length() > 0.5 or routing
	for i in alive.size():
		var standing := alive[i] and fall_t[i] < 0.0
		if standing:
			var want := centre + slot(i)
			if in_melee and target_reg != null:
				# the front pushes into the enemy and jostles
				var push: Vector3 = (target_reg.centre - centre).normalized()
				want += push * 1.4 + Vector3(sin(bob_t * 7.0 + i), 0, cos(bob_t * 5.0 + i * 1.7)) * 0.25
			var to := want - pos[i]
			to.y = 0.0
			var spd: float = stats["speed"] * (1.6 if routing else 1.2)
			if to.length() > 0.05:
				pos[i] += to.normalized() * minf(spd * delta, to.length())
		elif fall_t[i] >= 0.0:
			fall_t[i] += delta
			if fall_t[i] > 2.5:
				alive[i] = false
	_draw_soldiers(moving)
	ring.visible = selected
	ring.position = centre + Vector3(0, 0.05, 0.0) + forward() * -depth() * 0.35
	var rs := maxf(float(stats["cols"]) * stats["spacing"] * 0.65, 2.0)
	ring.scale = Vector3(rs, 1, rs)
	label.position = centre + Vector3(0, 3.2, 0)
	label.visible = manager.mode == "rts"  # no floating unit names while fighting as a hero
	label.text = ("ROUTING" if routing else stats["name"]) if count() > 0 else ""


func _draw_soldiers(moving: bool) -> void:
	var yaw_basis := Basis(Vector3.UP, facing + (PI if routing else 0.0))
	for i in alive.size():
		var t := Transform3D()
		var standing := alive[i] and fall_t[i] < 0.0
		if not alive[i] and fall_t[i] < 0.0:
			t = Transform3D(Basis().scaled(Vector3.ZERO), pos[i])
		elif standing:
			var bob := absf(sin(bob_t * 9.0 + i)) * (0.08 if moving or in_melee else 0.01)
			t = Transform3D(yaw_basis, pos[i] + Vector3(0, bob, 0))
		else:
			# knocked over: tip back, flatten, sink away
			var k := clampf(fall_t[i] / 0.4, 0.0, 1.0)
			var sink := clampf((fall_t[i] - 1.6) / 0.9, 0.0, 1.0)
			var b := yaw_basis * Basis(Vector3.RIGHT, k * 1.4)
			t = Transform3D(b.scaled(Vector3.ONE * (1.0 - sink)), pos[i] + Vector3(0, -sink * 0.4, 0))
		var body_h := 1.05 if kind == "cavalry" else 0.45
		mm_body.multimesh.set_instance_transform(i, t.translated_local(Vector3(0, body_h, 0)))
		mm_head.multimesh.set_instance_transform(i, t.translated_local(Vector3(0, body_h + 0.58, -0.05)))
		if mm_extra:
			var e := t
			if kind == "cavalry":
				e = t.translated_local(Vector3(0, 0.45, 0))
			else:
				# barrel tilted up a little, just in front of the crew member
				e = Transform3D(t.basis * Basis(Vector3.RIGHT, PI / 2 - 0.25), t.origin + t.basis * Vector3(0, 0.55, -0.9))
			mm_extra.multimesh.set_instance_transform(i, e)
