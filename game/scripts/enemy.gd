extends CharacterBody3D
## Tonkinese soldier. Approaches, circles while waiting for an attack token,
## telegraphs each swing (yellow = can parry, red = must dodge),
## and becomes open to a finisher when its stagger bar fills.
## Rank (shown by dresswear) changes how it fights:
##   0 nothing: grunt.  1 sunglasses: tougher, blocks, rallies grunts nearby.
##   2 top hat: heavy hitter, calls reinforcements.
##   3 sunglasses + top hat: second-in-command mini-boss with a dark-powder blast.
## When a leader falls, lower ranks nearby panic for a few seconds.

signal died(enemy: Node3D)

enum S { CHASE, WINDUP, ATTACK, RECOVER, HIT, STAGGERED, FINISHED, DEAD, BLAST }

const YELLOW := Color(1.0, 0.78, 0.2)
const RED := Color(1.0, 0.15, 0.12)

const RANKS := [
	{"name": "", "hp": 35.0, "stagger": 40.0, "dmg": 10.0, "windup": 0.75, "red": 0.1, "speed": 2.8, "size": 1.0},
	{"name": "SUNGLASSES", "hp": 60.0, "stagger": 60.0, "dmg": 13.0, "windup": 0.7, "red": 0.15, "speed": 2.7, "size": 1.1},
	{"name": "TOP HAT", "hp": 120.0, "stagger": 100.0, "dmg": 20.0, "windup": 0.9, "red": 0.35, "speed": 2.3, "size": 1.35},
	{"name": "SECOND-IN-COMMAND", "hp": 260.0, "stagger": 160.0, "dmg": 24.0, "windup": 0.85, "red": 0.4, "speed": 2.4, "size": 1.55},
]
const BLAST_RADIUS := 3.4

var rank := 0
var elite := false  # top hat and above: only flinch from heavy hits
var red_chance := 0.1
var panic_t := 0.0
var called_help := false
var enraged := false
var blast_cd := 4.0
var retarget_t := 0.0
var max_hp := 40.0
var hp := 40.0
var stagger := 0.0
var stagger_max := 45.0
var state := S.CHASE
var state_t := 0.0
var player  # untyped so script methods can be called
var main
var has_token := false
var unblockable := false
var hit_done := false
var knock := Vector3.ZERO
var strafe_dir := 1.0
var think_t := 0.5
var windup_time := 0.75
var damage := 12.0
var speed := 2.7
var face_yaw := 0.0
var size := 1.0

var model: Node3D
var pivot: Node3D
var arms: Array
var skin: StandardMaterial3D
var warn: Label3D
var bar: MeshInstance3D
var bar_mat: ShaderMaterial
var anim_t := 0.0

const BAR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;
uniform float hp = 1.0;
uniform float stagger = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	bool top = UV.y < 0.62;
	float r = top ? hp : stagger;
	vec3 c = top ? vec3(1.0, 0.33, 0.3) : vec3(1.0, 0.8, 0.25);
	if (UV.x > r) { ALBEDO = vec3(0.04, 0.03, 0.08); ALPHA = 0.55; }
	else { ALBEDO = c; ALPHA = 1.0; }
}
"""


func setup(r: int, m) -> void:
	rank = r
	main = m
	var st: Dictionary = RANKS[rank]
	elite = rank >= 2
	max_hp = st["hp"]
	stagger_max = st["stagger"]
	damage = st["dmg"]
	windup_time = st["windup"]
	red_chance = st["red"]
	speed = st["speed"]
	size = st["size"]
	hp = max_hp
	player = main.nearest_toy(Vector3.ZERO)


func _ready() -> void:
	add_to_group("enemies")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36 * size
	cap.height = 1.1 * size
	col.shape = cap
	col.position.y = 0.55 * size
	add_child(col)
	model = Plush.make_guard(rank)
	model.scale = Vector3.ONE * 1.25 * size
	add_child(model)
	pivot = model.get_meta("pivot")
	arms = model.get_meta("arms")
	skin = model.get_meta("skin")
	skin.emission_enabled = true
	skin.emission = YELLOW
	skin.emission_energy_multiplier = 0.0

	warn = Label3D.new()
	warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warn.no_depth_test = true
	warn.font_size = 96
	warn.outline_size = 14
	warn.outline_modulate = Color(0.05, 0.03, 0.1)
	warn.pixel_size = 0.004
	warn.position.y = 1.65 * size
	warn.visible = false
	add_child(warn)

	bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.11) * (1.0 + 0.2 * rank)
	bar.mesh = q
	bar_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BAR_SHADER
	bar_mat.shader = sh
	bar.material_override = bar_mat
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position.y = 1.45 * size
	bar.visible = false
	add_child(bar)
	strafe_dir = -1.0 if randf() < 0.5 else 1.0


func is_alive() -> bool:
	return state != S.DEAD and state != S.FINISHED


func is_staggered() -> bool:
	return state == S.STAGGERED


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	state_t += delta
	if state != S.STAGGERED:
		stagger = maxf(stagger - 7.0 * delta, 0.0)
	panic_t = maxf(panic_t - delta, 0.0)
	retarget_t -= delta
	if retarget_t <= 0.0 or player == null or player.is_down():
		retarget_t = 1.0
		player = main.nearest_toy(global_position)
	if player == null:
		return
	var spd := speed * (0.5 if panic_t > 0.0 else 1.0)

	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var desired := Vector3.ZERO
	var reach := 1.45 * (0.85 + 0.15 * size)

	match state:
		S.CHASE:
			if player.is_down():
				desired = Vector3.ZERO
			elif rank == 3 and enraged and blast_cd <= 0.0 and dist < BLAST_RADIUS + 1.0:
				_start_blast()
			elif dist > reach + 0.5:
				desired = dir * spd
			else:
				# circle while waiting for a turn to attack
				desired = dir.cross(Vector3.UP) * strafe_dir * spd * 0.45
				if dist < reach - 0.4:
					desired -= dir * spd * 0.6
				think_t -= delta
				if think_t <= 0.0:
					think_t = randf_range(0.5, 1.4)
					if panic_t <= 0.0 and main.request_token():
						has_token = true
						_start_windup()
					elif randf() < 0.3:
						strafe_dir *= -1.0
			face_yaw = _turn_to(dir, face_yaw, delta, 8.0)
		S.WINDUP:
			face_yaw = _turn_to(dir, face_yaw, delta, 5.0)
			if dist > reach:
				desired = dir * speed * 0.6
			skin.emission_energy_multiplier = pow(state_t / windup_time, 2.0) * 3.0
			if state_t >= windup_time:
				state = S.ATTACK
				state_t = 0.0
				hit_done = false
				knock = _forward() * (6.0 if elite else 5.0)
		S.ATTACK:
			if not hit_done and state_t >= 0.1:
				hit_done = true
				_try_hit_player()
			if state_t >= 0.3:
				state = S.RECOVER
				state_t = 0.0
				_clear_warning()
		S.RECOVER:
			if state_t >= 0.6:
				_release_token()
				state = S.CHASE
		S.HIT:
			if state_t >= 0.35:
				state = S.CHASE
		S.STAGGERED:
			if state_t >= 3.2:
				stagger = 0.0
				warn.visible = false
				state = S.CHASE
		S.FINISHED:
			pass
		S.BLAST:
			_state_blast()
	if enraged:
		blast_cd -= delta

	desired += _separation() * 2.0
	velocity.x = desired.x + knock.x
	velocity.z = desired.z + knock.z
	knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 20.0 * delta
	move_and_slide()
	_animate(delta)
	bar_mat.set_shader_parameter("hp", hp / max_hp)
	bar_mat.set_shader_parameter("stagger", stagger / stagger_max)


func _start_windup() -> void:
	state = S.WINDUP
	state_t = 0.0
	unblockable = randf() < red_chance
	var c := RED if unblockable else YELLOW
	skin.emission = c
	warn.text = "!!" if unblockable else "!"
	warn.modulate = c * 1.6
	warn.visible = true


func _clear_warning() -> void:
	skin.emission_energy_multiplier = 0.0
	if state != S.STAGGERED:
		warn.visible = false


func _try_hit_player() -> void:
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d > 1.75 * size:
		return
	if d > 0.3 and _forward().dot(to / d) < 0.2:
		return
	var dmg := damage
	if rank == 0 and main.leader_near(global_position):
		dmg *= 1.25  # grunts fight harder with a leader close by
	var result: String = player.receive_hit(dmg, self, unblockable)
	if result == "hit" or result == "ko":
		FX.hitstop(0.06)


func _release_token() -> void:
	if has_token:
		has_token = false
		main.release_token()


# ---------- reacting to Ellen ----------

func take_hit(dmg: float, stg: float, knock_v: Vector3, heavy: bool) -> void:
	if not is_alive():
		return
	if rank == 1 and not heavy and state == S.CHASE and panic_t <= 0.0 and randf() < 0.3:
		stagger += stg * 0.5
		FX.number(global_position + Vector3(0, 1.5 * size, 0), "BLOCKED", Color(0.75, 0.8, 1.0))
		FX.puff(global_position + Vector3(0, 0.8 * size, 0), Color(0.8, 0.85, 1.0), 6, 0.04)
		return
	if state == S.STAGGERED:
		dmg *= 1.5
	if panic_t > 0.0:
		stg *= 1.6
	hp -= dmg
	bar.visible = true
	FX.puff(global_position + Vector3(0, 0.7 * size, 0), Color(0.98, 0.96, 0.9), 12)
	FX.number(global_position + Vector3(0, 1.5 * size, 0), str(int(round(dmg))), Color(1, 0.95, 0.8), heavy)
	knock = knock_v * (0.45 if elite else 1.0)
	if hp <= 0.0:
		_die(knock_v)
		return
	if rank == 2 and not called_help and hp < max_hp * 0.5:
		called_help = true
		FX.number(global_position + Vector3(0, 1.9 * size, 0), "REINFORCEMENTS!", Color(1.0, 0.5, 0.4), true)
		main.call_reinforcements(global_position, 2)
	if rank == 3 and not enraged and hp < max_hp * 0.5:
		enraged = true
		blast_cd = 1.0
		FX.number(global_position + Vector3(0, 2.0 * size, 0), "ENRAGED", Color(0.4, 1.0, 0.6), true)
		FX.puff(global_position + Vector3(0, 1.0, 0), Color(0.3, 1.0, 0.55), 30, 0.07)
	if state == S.BLAST:
		return  # the mini-boss can't be interrupted mid-blast
	if state != S.STAGGERED:
		stagger += stg
		if stagger >= stagger_max:
			_become_staggered()
			return
		# guards flinch; elites only flinch from heavy hits
		if not elite or heavy:
			_release_token()
			_clear_warning()
			state = S.HIT
			state_t = 0.0


func parried() -> void:
	if is_alive():
		stagger = stagger_max
		_become_staggered()


func _become_staggered() -> void:
	_release_token()
	skin.emission_energy_multiplier = 0.0
	stagger = stagger_max
	state = S.STAGGERED
	state_t = 0.0
	bar.visible = true
	warn.text = "FINISH!"
	warn.modulate = Color(1.0, 0.85, 0.3) * 1.5
	warn.visible = true
	FX.puff(global_position + Vector3(0, 1.2 * size, 0), Color(1.0, 0.85, 0.35), 16, 0.05)


func begin_finisher() -> void:
	state = S.FINISHED
	state_t = 0.0
	warn.visible = false


func finish(from_dir: Vector3) -> void:
	FX.puff(global_position + Vector3(0, 0.7 * size, 0), Color(0.98, 0.96, 0.9), 30, 0.1)
	_die(from_dir * 9.0)


func _die(push: Vector3) -> void:
	_release_token()
	state = S.DEAD
	remove_from_group("enemies")
	warn.visible = false
	bar.visible = false
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	died.emit(self)
	if rank >= 1:
		main.leader_down(self)
	var flat := push
	flat.y = 0.0
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "global_position", global_position + flat.normalized() * 1.6, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(pivot, "rotation:x", 1.5, 0.35)
	t.tween_property(model, "scale", Vector3(1.3, 0.2, 1.3) * 1.25 * size, 0.35).set_delay(0.35)
	t.tween_property(model, "scale", Vector3.ZERO, 0.25).set_delay(0.75)
	t.chain().tween_callback(queue_free)


func panic(secs: float) -> void:
	if not is_alive() or state == S.STAGGERED:
		return
	panic_t = secs
	_release_token()
	if state == S.WINDUP:
		_clear_warning()
		state = S.CHASE
	FX.number(global_position + Vector3(0, 1.5 * size, 0), "PANIC", Color(0.8, 0.8, 0.85))


func is_winding_up() -> bool:
	return state == S.WINDUP or state == S.BLAST


# Second-in-command's dark-powder blast: a red ring warns, then everything close is hit.
func _start_blast() -> void:
	state = S.BLAST
	state_t = 0.0
	hit_done = false
	skin.emission = RED
	warn.text = "!!"
	warn.modulate = RED * 1.6
	warn.visible = true
	FX.ring(global_position + Vector3(0, 0.05, 0), BLAST_RADIUS, RED, 1.1)


func _state_blast() -> void:
	skin.emission_energy_multiplier = pow(minf(state_t / 1.1, 1.0), 2.0) * 4.0
	if not hit_done and state_t >= 1.1:
		hit_done = true
		FX.ring(global_position + Vector3(0, 0.05, 0), BLAST_RADIUS + 0.4, Color(0.3, 1.0, 0.55), 0.3)
		FX.puff(global_position + Vector3(0, 0.6, 0), Color(0.3, 1.0, 0.55), 40, 0.09)
		FX.shake(0.6)
		for t in main.toys:
			if not t.is_down() and (t.global_position - global_position).length() < BLAST_RADIUS:
				t.receive_hit(18.0, self, true)
	if state_t >= 1.6:
		blast_cd = randf_range(5.0, 7.0)
		_clear_warning()
		state = S.CHASE


# ---------- helpers ----------

func _forward() -> Vector3:
	return Vector3(-sin(face_yaw), 0.0, -cos(face_yaw))


func _turn_to(dir: Vector3, yaw: float, delta: float, rate: float) -> float:
	if dir == Vector3.ZERO:
		return yaw
	return lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


func _separation() -> Vector3:
	var push := Vector3.ZERO
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if e == self:
			continue
		var away: Vector3 = global_position - e.global_position
		away.y = 0.0
		var d := away.length()
		if d < 1.1 and d > 0.001:
			push += away / d * (1.1 - d)
	return push


func _animate(delta: float) -> void:
	var k := 1.0 - exp(-16.0 * delta)
	var moving := clampf(Vector2(velocity.x, velocity.z).length() / speed, 0.0, 1.0)
	anim_t += delta * (2.0 + 8.0 * moving)
	model.rotation.y = face_yaw
	var piv := Vector3(-0.12 * moving, 0, 0)
	var arm_l := Vector3(sin(anim_t) * 0.6 * moving, 0, -0.4)
	var arm_r := Vector3(-sin(anim_t) * 0.6 * moving, 0, 0.4)
	match state:
		S.WINDUP:
			var p := state_t / windup_time
			piv = Vector3(0.25 * p, 0, 0)
			arm_l = Vector3(-2.4 * p, 0, -0.3)
			arm_r = Vector3(-2.4 * p, 0, 0.3)
		S.ATTACK:
			piv = Vector3(-0.4, 0, 0)
			arm_l = Vector3(1.6, 0, 0.3)
			arm_r = Vector3(1.6, 0, -0.3)
		S.HIT:
			piv = Vector3(0.4, 0, 0)
		S.STAGGERED:
			piv = Vector3(0.25 + sin(state_t * 9.0) * 0.12, 0, sin(state_t * 5.0) * 0.2)
			arm_l = Vector3(0.2, 0, -1.0)
			arm_r = Vector3(0.2, 0, 1.0)
		S.FINISHED:
			piv = Vector3(0.3, 0, 0)
		S.BLAST:
			var p2 := minf(state_t / 1.1, 1.0)
			piv = Vector3(0.3 * p2, 0, 0) if state_t < 1.1 else Vector3(-0.5, 0, 0)
			arm_l = Vector3(-2.8 * p2, 0, -0.8)
			arm_r = Vector3(-2.8 * p2, 0, 0.8)
	if panic_t > 0.0 and state == S.CHASE:
		piv.z = sin(anim_t * 3.0) * 0.15
	pivot.rotation = pivot.rotation.lerp(piv, k)
	pivot.position.y = 0.35 + absf(sin(anim_t)) * 0.04 * moving
	(arms[0] as Node3D).rotation = (arms[0] as Node3D).rotation.lerp(arm_l, k)
	(arms[1] as Node3D).rotation = (arms[1] as Node3D).rotation.lerp(arm_r, k)
