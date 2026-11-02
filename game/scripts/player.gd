extends CharacterBody3D
## Ellen: melee-first controller. Light combo, heavy attack, dodge roll,
## block and parry, finishers on staggered enemies.

signal health_changed(hp: float, max_hp: float)
signal combo_changed(count: int)
signal knocked_out

enum S { FREE, ATTACK, DODGE, HIT, FINISHER, KO }

const SPEED := 5.0
const GRAVITY := 20.0
const PARRY_WINDOW := 0.22
const DODGE_TIME := 0.42

# start / active / recover are seconds; arm: 0 left, 1 right, 2 both
const LIGHT := [
	{"dmg": 9.0, "stagger": 12.0, "start": 0.07, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 1.5, "arm": 1},
	{"dmg": 9.0, "stagger": 12.0, "start": 0.07, "active": 0.1, "recover": 0.2, "lunge": 2.4, "range": 1.5, "arm": 0},
	{"dmg": 16.0, "stagger": 24.0, "start": 0.13, "active": 0.12, "recover": 0.36, "lunge": 4.2, "range": 1.7, "arm": 2, "knock": 4.0},
]
const HEAVY := {"dmg": 22.0, "stagger": 40.0, "start": 0.3, "active": 0.14, "recover": 0.42, "lunge": 4.8, "range": 1.9, "arm": 2, "knock": 7.0, "heavy": true}

var max_hp := 100.0
var hp := 100.0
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
var camera_rig  # untyped: reads the camera script's yaw

var model: Node3D
var pivot: Node3D
var body: Node3D
var arms: Array
var ears: Array
var anim_t := 0.0


func _ready() -> void:
	add_to_group("player")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.0
	col.shape = cap
	col.position.y = 0.5
	add_child(col)
	model = Plush.make_rabbit(Color(0.74, 0.62, 0.48))
	model.scale = Vector3.ONE * 1.35
	add_child(model)
	pivot = model.get_meta("pivot")
	body = model.get_meta("body")
	arms = model.get_meta("arms")
	ears = model.get_meta("ears")


# ---------- input ----------

func press(action: String) -> void:
	queued = action
	queued_t = 0.35


func set_touch_block(on: bool) -> void:
	if on and not touch_block:
		block_time = 0.0
	touch_block = on


func _unhandled_input(event: InputEvent) -> void:
	for a in ["light", "heavy", "dodge", "finisher"]:
		if event.is_action_pressed(a):
			press(a)
	if event.is_action_pressed("block"):
		block_time = 0.0


func is_blocking() -> bool:
	return state == S.FREE and (Input.is_action_pressed("block") or touch_block)


func is_down() -> bool:
	return state == S.KO


func _input_dir() -> Vector3:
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
	var spd := SPEED * (0.4 if is_blocking() else 1.0)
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
			_start_attack(LIGHT[0])
		"heavy":
			_start_attack(HEAVY)
		"dodge":
			_start_dodge(dir)
		"finisher":
			if finisher_target:
				_start_finisher()


# ---------- attacks ----------

func _start_attack(a: Dictionary) -> void:
	attack = a
	state = S.ATTACK
	state_t = 0.0
	attack_hit = false
	queued = ""
	var t := _nearest_enemy(3.5)  # soft lock-on: turn toward the closest enemy
	if t:
		face_yaw = _yaw_to(t.global_position)
		model.rotation.y = face_yaw
	var fwd := _forward()
	velocity.x = fwd.x * a["lunge"]
	velocity.z = fwd.z * a["lunge"]


func _state_attack(delta: float, dir: Vector3) -> void:
	_damp(delta, 9.0)
	var a := attack
	if not attack_hit and state_t >= a["start"]:
		attack_hit = true
		_do_hit(a)
	if state_t >= a["start"] + a["active"]:
		var is_heavy := a.has("heavy")
		if queued == "light" and not is_heavy and combo_step < LIGHT.size() - 1:
			combo_step += 1
			_start_attack(LIGHT[combo_step])
			return
		if queued == "heavy" and not is_heavy:
			combo_step = 0
			_start_attack(HEAVY)
			return
		if queued == "dodge":
			_start_dodge(dir)
			return
	if state_t >= a["start"] + a["active"] + a["recover"]:
		state = S.FREE
		combo_step = 0


func _do_hit(a: Dictionary) -> void:
	var fwd := _forward()
	var hit_any := false
	var heavy: bool = a.has("heavy")
	for e in _enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d > a["range"] + 0.4:
			continue
		if d > 0.3 and fwd.dot(to / d) < 0.3:
			continue
		e.take_hit(a["dmg"], a["stagger"], fwd * a.get("knock", 1.5), heavy)
		hit_any = true
		combo += 1
		combo_timer = 2.5
		combo_changed.emit(combo)
	if hit_any:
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
	# Tension without frustration: hits hurt less once Ellen is low.
	if hp < max_hp * 0.35:
		dmg *= 0.5
	hp = maxf(hp - dmg, 0.0)
	health_changed.emit(hp, max_hp)
	FX.puff(global_position + Vector3(0, 0.6, 0), Color(1, 1, 1), 10)
	FX.shake(0.25)
	if hp <= 0.0:
		state = S.KO
		state_t = 0.0
		knocked_out.emit()
		return "ko"
	if not blocking or unblockable:
		state = S.HIT
		state_t = 0.0
		var away: Vector3 = global_position - attacker.global_position
		away.y = 0.0
		velocity = away.normalized() * 4.0
	return "hit"


func revive() -> void:
	hp = max_hp
	health_changed.emit(hp, max_hp)
	state = S.FREE
	state_t = 0.0
	invuln = 1.5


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
	# close the distance, then a spinning ear-kick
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
		FX.hitstop(0.16, 0.05)
		FX.shake(0.6)
	if state_t >= 0.8:
		state = S.FREE


# ---------- helpers ----------

func _enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")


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
	var move := clampf(spd / SPEED, 0.0, 1.0) if state == S.FREE else 0.0
	anim_t += delta * (2.0 + 9.0 * move)
	var turn := 25.0 if state == S.FREE else 40.0
	model.rotation.y = lerp_angle(model.rotation.y, face_yaw, 1.0 - exp(-turn * delta))

	var piv := Vector3.ZERO
	var piv_y := 0.3
	var body_y := sin(anim_t * 1.0) * 0.006 + absf(sin(anim_t)) * 0.05 * move
	var arm_l := Vector3(sin(anim_t) * 0.7 * move, 0, -0.35)
	var arm_r := Vector3(-sin(anim_t) * 0.7 * move, 0, 0.35)
	var ear_x := 0.15 + 0.35 * move + sin(anim_t * 2.0) * 0.1 * move
	piv.x = -0.18 * move

	match state:
		S.ATTACK:
			var a := attack
			var swing := clampf((state_t - a["start"] * 0.5) / (a["start"] * 0.5 + a["active"]), 0.0, 1.0)
			if a.has("heavy") and state_t < a["start"]:
				arm_l = Vector3(-2.6, 0, -0.3)  # wind up overhead
				arm_r = Vector3(-2.6, 0, 0.3)
				piv.x = 0.2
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
				piv.y = (0.35 if int(a["arm"]) == 1 else -0.35) * swing * (0.0 if int(a["arm"]) == 2 else 1.0)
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
			piv_y = 0.3 + sin(clampf(state_t / 0.6, 0.0, 1.0) * PI) * 0.45
			arm_l = Vector3(0.4, 0, -1.2)
			arm_r = Vector3(0.4, 0, 1.2)
			ear_x = 1.0
		S.KO:
			piv.x = 1.45
			piv_y = 0.18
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
	body.position.y = -0.3 + body_y
	(arms[0] as Node3D).rotation = (arms[0] as Node3D).rotation.lerp(arm_l, k)
	(arms[1] as Node3D).rotation = (arms[1] as Node3D).rotation.lerp(arm_r, k)
	for i in ears.size():
		var ear: Node3D = ears[i]
		ear.rotation.x = lerpf(ear.rotation.x, ear_x + sin(anim_t * 1.3 + i) * 0.04, k * 0.6)
