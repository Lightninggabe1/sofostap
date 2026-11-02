extends CharacterBody3D
## A SOFOSTAP toy. One script for every toy: the kit sets their moves.
## When controlled, input drives them; otherwise a simple squad AI does.
## Light combo, heavy move, dodge roll, block and parry, finishers, knock-outs and revives.

signal health_changed(hp: float, max_hp: float)
signal combo_changed(count: int)
signal knocked_out

enum S { FREE, ATTACK, DODGE, HIT, FINISHER, KO }

const GRAVITY := 20.0
const PARRY_WINDOW := 0.22
const DODGE_TIME := 0.42
const REVIVE_TIME := 2.0

# start / active / recover are seconds; arm: 0 left, 1 right, 2 both.
# heavy "type": melee (default), slam (hits all around), shot (ranged, nearest in front)
const KITS := {
	"ellen": {
		"name": "ELLEN", "hp": 100.0, "speed": 5.0, "scale": 1.35, "model": "rabbit",
		"light": [
			{"dmg": 9.0, "stagger": 12.0, "start": 0.07, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 1.5, "arm": 1},
			{"dmg": 9.0, "stagger": 12.0, "start": 0.07, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 1.5, "arm": 0},
			{"dmg": 16.0, "stagger": 24.0, "start": 0.13, "active": 0.12, "recover": 0.36, "lunge": 4.2, "range": 1.7, "arm": 2, "knock": 4.0},
		],
		"heavy": {"dmg": 22.0, "stagger": 40.0, "start": 0.3, "active": 0.14, "recover": 0.42, "lunge": 4.8, "range": 1.9, "arm": 2, "knock": 7.0},
	},
	"william": {
		"name": "WILLIAM", "hp": 150.0, "speed": 4.1, "scale": 1.45, "model": "teddy",
		"light": [
			{"dmg": 15.0, "stagger": 20.0, "start": 0.14, "active": 0.12, "recover": 0.3, "lunge": 2.0, "range": 1.75, "arm": 1},
			{"dmg": 15.0, "stagger": 20.0, "start": 0.14, "active": 0.12, "recover": 0.3, "lunge": 2.0, "range": 1.75, "arm": 0},
			{"dmg": 26.0, "stagger": 40.0, "start": 0.22, "active": 0.14, "recover": 0.45, "lunge": 3.0, "range": 1.95, "arm": 2, "knock": 6.0},
		],
		# dark-magic ground slam: purple burst that hits everyone around him
		"heavy": {"type": "slam", "dmg": 28.0, "stagger": 55.0, "start": 0.45, "active": 0.15, "recover": 0.55, "lunge": 1.0, "range": 2.9, "arm": 2, "knock": 8.0},
	},
	"sheepy": {
		"name": "SHEEPY", "hp": 110.0, "speed": 5.4, "scale": 1.35, "model": "sheep",
		"light": [
			{"dmg": 7.0, "stagger": 9.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.6, "range": 1.75, "arm": 1},
			{"dmg": 7.0, "stagger": 9.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.6, "range": 1.75, "arm": 0},
			{"dmg": 8.0, "stagger": 10.0, "start": 0.06, "active": 0.09, "recover": 0.17, "lunge": 2.6, "range": 1.75, "arm": 1},
			{"dmg": 14.0, "stagger": 20.0, "start": 0.1, "active": 0.12, "recover": 0.32, "lunge": 3.8, "range": 1.9, "arm": 2, "knock": 4.0},
		],
		# the boys are the better shots: a quick pistol shot at range
		"heavy": {"type": "shot", "dmg": 18.0, "stagger": 22.0, "start": 0.16, "active": 0.05, "recover": 0.28, "lunge": 0.0, "range": 13.0, "arm": 1, "knock": 3.0},
	},
}

var kit_id := "ellen"
var kit: Dictionary
var controlled := false
var main  # untyped: reads the squad list and the controlled toy
var camera_rig  # untyped: reads the camera script's yaw

var max_hp := 100.0
var hp := 100.0
var speed := 5.0
var state := S.FREE
var state_t := 0.0
var attack: Dictionary = {}
var combo_step := 0
var attack_hit := false
var queued := ""
var queued_t := 0.0
var move_input := Vector2.ZERO  # set by the touch joystick
var touch_block := false
var block_time := 99.0
var invuln := 0.0
var combo := 0
var combo_timer := 0.0
var dodge_dir := Vector3.ZERO
var face_yaw := 0.0
var finisher_target: Node3D = null
var finisher_victim = null
var finisher_done := false
var revive_progress := 0.0
var ai_cd := 0.0
var ai_dir := Vector3.ZERO

var model: Node3D
var pivot: Node3D
var body: Node3D
var hip := 0.3
var arms: Array
var ears: Array
var anim_t := 0.0
var tag: Label3D


func setup(id: String, m) -> void:
	kit_id = id
	main = m


func _ready() -> void:
	kit = KITS[kit_id]
	max_hp = kit["hp"]
	hp = max_hp
	speed = kit["speed"]
	add_to_group("toys")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.0
	col.shape = cap
	col.position.y = 0.5
	add_child(col)
	match kit["model"]:
		"teddy":
			model = Plush.make_teddy()
		"sheep":
			model = Plush.make_sheep()
		_:
			model = Plush.make_rabbit(Color(0.74, 0.62, 0.48))
	model.scale = Vector3.ONE * kit["scale"]
	add_child(model)
	pivot = model.get_meta("pivot")
	body = model.get_meta("body")
	hip = model.get_meta("hip")
	arms = model.get_meta("arms")
	ears = model.get_meta("ears", [])

	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 44
	tag.outline_size = 10
	tag.outline_modulate = Color(0.05, 0.03, 0.1)
	tag.pixel_size = 0.004
	tag.position.y = 1.6
	tag.visible = false
	add_child(tag)


func display_name() -> String:
	return kit["name"]


# ---------- input ----------

func press(action: String) -> void:
	queued = action
	queued_t = 0.35


func set_touch_block(on: bool) -> void:
	if on and not touch_block:
		block_time = 0.0
	touch_block = on


func _unhandled_input(event: InputEvent) -> void:
	if not controlled:
		return
	for a in ["light", "heavy", "dodge", "finisher"]:
		if event.is_action_pressed(a):
			press(a)
	if event.is_action_pressed("block"):
		block_time = 0.0


func is_blocking() -> bool:
	if state != S.FREE:
		return false
	if controlled:
		return Input.is_action_pressed("block") or touch_block
	return false


func is_down() -> bool:
	return state == S.KO


func _input_dir() -> Vector3:
	if not controlled:
		return ai_dir
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + move_input
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < 0.05:
		return Vector3.ZERO
	var yaw: float = camera_rig.yaw if camera_rig else 0.0
	return Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw)


# ---------- main loop ----------

func _physics_process(delta: float) -> void:
	state_t += delta
	block_time += delta
	invuln = maxf(invuln - delta, 0.0)
	if queued_t > 0.0:
		queued_t -= delta
		if queued_t <= 0.0:
			queued = ""
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0 and combo > 0:
			combo = 0
			combo_changed.emit(0)
	if not controlled and state != S.KO:
		_ai(delta)

	var dir := _input_dir()
	match state:
		S.FREE:
			_state_free(delta, dir)
		S.ATTACK:
			_state_attack(delta, dir)
		S.DODGE:
			_state_dodge()
		S.HIT:
			_damp(delta, 8.0)
			if state_t >= 0.3:
				state = S.FREE
		S.FINISHER:
			_state_finisher(delta)
		S.KO:
			_damp(delta, 10.0)
			_state_down(delta)

	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	finisher_target = _find_finisher_target()
	_animate(delta)


func _damp(delta: float, rate: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	velocity.x = lerpf(velocity.x, 0.0, k)
	velocity.z = lerpf(velocity.z, 0.0, k)


func _state_free(delta: float, dir: Vector3) -> void:
	var spd: float = speed * (0.4 if is_blocking() else 1.0)
	var k := 1.0 - exp(-12.0 * delta)
	velocity.x = lerpf(velocity.x, dir.x * spd, k)
	velocity.z = lerpf(velocity.z, dir.z * spd, k)
	if dir != Vector3.ZERO and not is_blocking():
		face_yaw = _yaw_of(dir)
	elif is_blocking():
		var t := _nearest_enemy(5.0)
		if t:
			face_yaw = _yaw_to(t.global_position)
	match queued:
		"light":
			combo_step = 0
			_start_attack(kit["light"][0])
		"heavy":
			_start_attack(kit["heavy"])
		"dodge":
			_start_dodge(dir)
		"finisher":
			if finisher_target:
				_start_finisher()


# ---------- squad AI ----------

func _ai(delta: float) -> void:
	ai_cd -= delta
	ai_dir = Vector3.ZERO
	var leader = main.controlled_toy()
	# 1. help a downed teammate if nobody is right on top of us
	var downed = _nearest_downed_ally(9.0)
	var threat := _nearest_enemy(2.0)
	if downed and not threat:
		var to: Vector3 = downed.global_position - global_position
		to.y = 0.0
		if to.length() > 0.9:
			ai_dir = to.normalized()
		return
	# 2. fight the closest enemy
	var target = _nearest_enemy(13.0)  # untyped: calls is_winding_up()
	if target:
		var to2: Vector3 = target.global_position - global_position
		to2.y = 0.0
		var d := to2.length()
		var reach: float = kit["light"][0]["range"]
		if kit["heavy"].get("type", "") == "shot" and d > 3.0 and d < 11.0 and ai_cd <= 0.0 and randf() < 0.4:
			face_yaw = _yaw_of(to2)
			press("heavy")
			ai_cd = randf_range(0.8, 1.4)
		elif d > reach * 0.85:
			ai_dir = to2 / d
		elif ai_cd <= 0.0 and state == S.FREE:
			if finisher_target:
				press("finisher")
			elif target.is_winding_up() and randf() < 0.35:
				press("dodge")
			else:
				press("heavy" if randf() < 0.2 else "light")
			ai_cd = randf_range(0.25, 0.6)
		elif state == S.ATTACK and ai_cd <= 0.0 and randf() < 0.6:
			press("light")  # keep the combo going
		return
	# 3. otherwise stay near the toy the player is controlling
	if leader and leader != self:
		var to3: Vector3 = leader.global_position - global_position
		to3.y = 0.0
		if to3.length() > 2.6:
			ai_dir = to3.normalized()


func _nearest_downed_ally(max_dist: float):
	var best = null
	var best_d := max_dist
	for t in _toys():
		if t == self or not t.is_down():
			continue
		var d: float = (t.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = t
	return best


# ---------- attacks ----------

func _start_attack(a: Dictionary) -> void:
	attack = a
	state = S.ATTACK
	state_t = 0.0
	attack_hit = false
	queued = ""
	var max_lock := 14.0 if a.get("type", "") == "shot" else 3.5
	var t := _nearest_enemy(max_lock)  # soft lock-on: turn toward the closest enemy
	if t:
		face_yaw = _yaw_to(t.global_position)
		model.rotation.y = face_yaw
	var fwd := _forward()
	velocity.x = fwd.x * a["lunge"]
	velocity.z = fwd.z * a["lunge"]


func _is_heavy(a: Dictionary) -> bool:
	return a == kit["heavy"]


func _state_attack(delta: float, dir: Vector3) -> void:
	_damp(delta, 9.0)
	var a := attack
	if not attack_hit and state_t >= a["start"]:
		attack_hit = true
		_do_hit(a)
	if state_t >= a["start"] + a["active"]:
		var heavy := _is_heavy(a)
		var lights: Array = kit["light"]
		if queued == "light" and not heavy and combo_step < lights.size() - 1:
			combo_step += 1
			_start_attack(lights[combo_step])
			return
		if queued == "heavy" and not heavy:
			combo_step = 0
			_start_attack(kit["heavy"])
			return
		if queued == "dodge":
			_start_dodge(dir)
			return
	if state_t >= a["start"] + a["active"] + a["recover"]:
		state = S.FREE
		combo_step = 0


func _do_hit(a: Dictionary) -> void:
	var fwd := _forward()
	var heavy := _is_heavy(a)
	var kind: String = a.get("type", "melee")
	var hits := 0
	if kind == "shot":
		var best = null
		var best_d: float = a["range"]
		for e in _enemies():
			if not e.is_alive():
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			var d := to.length()
			if d < best_d and fwd.dot(to / maxf(d, 0.01)) > 0.6:
				best_d = d
				best = e
		var muzzle := global_position + Vector3(0, 0.75, 0) + fwd * 0.45
		var end: Vector3 = muzzle + fwd * a["range"]
		if best:
			end = best.global_position + Vector3(0, 0.7, 0)
			best.take_hit(a["dmg"], a["stagger"], fwd * a.get("knock", 1.5), true)
			hits = 1
		FX.tracer(muzzle, end)
	else:
		for e in _enemies():
			if not e.is_alive():
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			var d := to.length()
			if d > a["range"] + 0.4:
				continue
			if kind != "slam" and d > 0.3 and fwd.dot(to / d) < 0.3:
				continue
			var push: Vector3 = (to / maxf(d, 0.01)) if kind == "slam" else fwd
			e.take_hit(a["dmg"], a["stagger"], push * a.get("knock", 1.5), heavy)
			hits += 1
		if kind == "slam":
			FX.ring(global_position + Vector3(0, 0.05, 0), a["range"], Color(0.7, 0.3, 1.0))
			FX.puff(global_position + Vector3(0, 0.3, 0), Color(0.75, 0.4, 1.0), 24, 0.08)
			FX.shake(0.5 if controlled else 0.2)
	if hits > 0:
		combo += hits
		combo_timer = 2.5
		combo_changed.emit(combo)
		if controlled:
			FX.hitstop(0.09 if heavy else 0.05)
			FX.shake(0.4 if heavy else 0.18)


# ---------- dodge ----------

func _start_dodge(dir: Vector3) -> void:
	queued = ""
	if dir == Vector3.ZERO:
		dir = -_forward()
	dodge_dir = dir.normalized()
	state = S.DODGE
	state_t = 0.0
	invuln = 0.32
	face_yaw = _yaw_of(dodge_dir)


func _state_dodge() -> void:
	var spd := lerpf(11.0, 3.0, clampf(state_t / DODGE_TIME, 0.0, 1.0))
	velocity.x = dodge_dir.x * spd
	velocity.z = dodge_dir.z * spd
	if state_t >= DODGE_TIME:
		state = S.FREE


# ---------- getting hit ----------

## Called by enemies. Returns what happened so the enemy can react.
func receive_hit(dmg: float, attacker, unblockable: bool) -> String:
	if state == S.KO:
		return "none"
	var head := global_position + Vector3(0, 1.3, 0)
	if invuln > 0.0:
		FX.number(head, "DODGED", Color(0.5, 0.95, 1.0))
		return "dodged"
	var blocking := is_blocking()
	if blocking and not unblockable:
		if block_time < PARRY_WINDOW:
			FX.number(head, "PARRY!", Color(1.0, 0.85, 0.3), true)
			FX.puff(global_position + _forward() * 0.6 + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.4), 18)
			FX.hitstop(0.22, 0.08)
			FX.shake(0.3)
			attacker.parried()
			return "parry"
		dmg *= 0.2
		FX.number(head, "BLOCK", Color(0.8, 0.85, 1.0))
	# Tension without frustration: hits hurt less once a toy is low,
	# and squadmates the player isn't controlling take less damage.
	if hp < max_hp * 0.35:
		dmg *= 0.5
	if not controlled:
		dmg *= 0.6
	hp = maxf(hp - dmg, 0.0)
	health_changed.emit(hp, max_hp)
	FX.puff(global_position + Vector3(0, 0.6, 0), Color(1, 1, 1), 10)
	if controlled:
		FX.shake(0.25)
	if hp <= 0.0:
		state = S.KO
		state_t = 0.0
		revive_progress = 0.0
		knocked_out.emit()
		return "ko"
	if not blocking or unblockable:
		state = S.HIT
		state_t = 0.0
		var away: Vector3 = global_position - attacker.global_position
		away.y = 0.0
		velocity = away.normalized() * 4.0
	return "hit"


func _state_down(delta: float) -> void:
	# a teammate standing next to a downed toy revives them
	var helper := false
	for t in _toys():
		if t != self and not t.is_down() and (t.global_position - global_position).length() < 1.4:
			helper = true
			break
	if helper:
		revive_progress += delta
	else:
		revive_progress = maxf(revive_progress - delta * 0.5, 0.0)
	tag.visible = true
	if revive_progress > 0.0:
		tag.text = "REVIVING %d%%" % int(revive_progress / REVIVE_TIME * 100.0)
		tag.modulate = Color(0.55, 1.0, 0.7)
	else:
		tag.text = "DOWN"
		tag.modulate = Color(1.0, 0.45, 0.4)
	if revive_progress >= REVIVE_TIME:
		revive(0.5)


func revive(fraction := 1.0) -> void:
	hp = max_hp * fraction
	health_changed.emit(hp, max_hp)
	state = S.FREE
	state_t = 0.0
	invuln = 1.5
	revive_progress = 0.0
	tag.visible = false
	FX.puff(global_position + Vector3(0, 0.6, 0), Color(0.6, 1.0, 0.75), 20)


# ---------- finisher ----------

func _find_finisher_target() -> Node3D:
	if state == S.KO:
		return null
	for e in _enemies():
		if e.is_alive() and e.is_staggered():
			var d: float = (e.global_position - global_position).length()
			if d < 2.6:
				return e
	return null


func _start_finisher() -> void:
	finisher_victim = finisher_target
	queued = ""
	state = S.FINISHER
	state_t = 0.0
	invuln = 1.0
	finisher_done = false
	face_yaw = _yaw_to(finisher_victim.global_position)
	model.rotation.y = face_yaw
	finisher_victim.begin_finisher()


func _state_finisher(delta: float) -> void:
	if is_instance_valid(finisher_victim):
		var to: Vector3 = finisher_victim.global_position - global_position
		to.y = 0.0
		if to.length() > 0.9:
			var k := 1.0 - exp(-14.0 * delta)
			velocity.x = lerpf(velocity.x, to.normalized().x * 8.0, k)
			velocity.z = lerpf(velocity.z, to.normalized().z * 8.0, k)
		else:
			_damp(delta, 20.0)
	if not finisher_done and state_t >= 0.38:
		finisher_done = true
		if is_instance_valid(finisher_victim):
			finisher_victim.finish(_forward())
		hp = minf(hp + 15.0, max_hp)
		health_changed.emit(hp, max_hp)
		combo += 1
		combo_timer = 2.5
		combo_changed.emit(combo)
		FX.number(global_position + Vector3(0, 1.6, 0), "FINISHER  +15", Color(1.0, 0.85, 0.3), true)
		if controlled:
			FX.hitstop(0.16, 0.05)
			FX.shake(0.6)
	if state_t >= 0.8:
		state = S.FREE


# ---------- helpers ----------

func _enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")


func _toys() -> Array:
	return get_tree().get_nodes_in_group("toys")


func _forward() -> Vector3:
	return Vector3(-sin(face_yaw), 0.0, -cos(face_yaw))


func _yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _yaw_to(p: Vector3) -> float:
	return _yaw_of(p - global_position)


func _nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for e in _enemies():
		if not e.is_alive():
			continue
		var d: float = (e.global_position - global_position).length()
		if d < best_d:
			best_d = d
			best = e
	return best


# ---------- procedural animation ----------

func _animate(delta: float) -> void:
	var k := 1.0 - exp(-18.0 * delta)
	var spd := Vector2(velocity.x, velocity.z).length()
	var move := clampf(spd / speed, 0.0, 1.0) if state == S.FREE else 0.0
	anim_t += delta * (2.0 + 9.0 * move)
	var turn := 25.0 if state == S.FREE else 40.0
	model.rotation.y = lerp_angle(model.rotation.y, face_yaw, 1.0 - exp(-turn * delta))

	var piv := Vector3.ZERO
	var piv_y := hip
	var body_y := sin(anim_t * 1.0) * 0.006 + absf(sin(anim_t)) * 0.05 * move
	var arm_l := Vector3(sin(anim_t) * 0.7 * move, 0, -0.35)
	var arm_r := Vector3(-sin(anim_t) * 0.7 * move, 0, 0.35)
	var ear_x := 0.15 + 0.35 * move + sin(anim_t * 2.0) * 0.1 * move
	piv.x = -0.18 * move

	match state:
		S.ATTACK:
			var a := attack
			var swing := clampf((state_t - a["start"] * 0.5) / (a["start"] * 0.5 + a["active"]), 0.0, 1.0)
			var kind: String = a.get("type", "melee")
			if (_is_heavy(a) and kind != "shot") and state_t < a["start"]:
				arm_l = Vector3(-2.6, 0, -0.3)  # wind up overhead
				arm_r = Vector3(-2.6, 0, 0.3)
				piv.x = 0.2
			elif kind == "shot":
				arm_r = Vector3(1.57, 0, 0.0)  # arm out, aiming
				piv.y = 0.25
			else:
				var reach := Vector3(1.7 * swing, 0, 0)
				match int(a["arm"]):
					0:
						arm_l = reach + Vector3(0, 0, -0.15)
					1:
						arm_r = reach + Vector3(0, 0, 0.15)
					2:
						arm_l = reach + Vector3(0, 0, 0.25)
						arm_r = reach + Vector3(0, 0, -0.25)
				piv.x = -0.35 * swing
				if kind == "slam":
					piv.x = -0.6 * swing
					piv_y = hip + (1.0 - swing) * 0.25
				elif int(a["arm"]) != 2:
					piv.y = (0.35 if int(a["arm"]) == 1 else -0.35) * swing
			ear_x = 0.6
		S.DODGE:
			piv.x = -TAU * clampf(state_t / DODGE_TIME, 0.0, 1.0)
			arm_l = Vector3(1.2, 0, -0.6)
			arm_r = Vector3(1.2, 0, 0.6)
			ear_x = 1.2
		S.HIT:
			piv.x = 0.35
			ear_x = -0.3
		S.FINISHER:
			piv.y = -TAU * clampf(state_t / 0.45, 0.0, 1.0)
			piv_y = hip + sin(clampf(state_t / 0.6, 0.0, 1.0) * PI) * 0.45
			arm_l = Vector3(0.4, 0, -1.2)
			arm_r = Vector3(0.4, 0, 1.2)
			ear_x = 1.0
		S.KO:
			piv.x = 1.45
			piv_y = hip * 0.6
			ear_x = -0.6
	if is_blocking():
		arm_l = Vector3(1.4, 0, 0.9)
		arm_r = Vector3(1.4, 0, -0.9)
		piv.x = -0.1
		ear_x = -0.2

	if state == S.DODGE or state == S.FINISHER:
		pivot.rotation = piv  # spins need to be exact, not smoothed
	else:
		# after a full spin, wrap so it doesn't unwind backwards
		pivot.rotation.x = wrapf(pivot.rotation.x, -PI, PI)
		pivot.rotation.y = wrapf(pivot.rotation.y, -PI, PI)
		pivot.rotation = pivot.rotation.lerp(piv, k)
	pivot.position.y = lerpf(pivot.position.y, piv_y, k)
	body.position.y = -hip + body_y
	(arms[0] as Node3D).rotation = (arms[0] as Node3D).rotation.lerp(arm_l, k)
	(arms[1] as Node3D).rotation = (arms[1] as Node3D).rotation.lerp(arm_r, k)
	for i in ears.size():
		var ear: Node3D = ears[i]
		ear.rotation.x = lerpf(ear.rotation.x, ear_x + sin(anim_t * 1.3 + i) * 0.04, k * 0.6)
