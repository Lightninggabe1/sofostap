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

const ProjectileScript := preload("res://scripts/projectile.gd")

enum S { CHASE, WINDUP, ATTACK, RECOVER, HIT, STAGGERED, FINISHED, DEAD, BLAST }

const YELLOW := Color(1.0, 0.78, 0.2)
const RED := Color(1.0, 0.15, 0.12)

const RANKS := [
	{"name": "", "hp": 35.0, "stagger": 40.0, "dmg": 8.0, "windup": 0.55, "red": 0.1, "speed": 3.5, "size": 1.0, "poise": 2},
	{"name": "SUNGLASSES", "hp": 60.0, "stagger": 60.0, "dmg": 10.0, "windup": 0.5, "red": 0.15, "speed": 3.4, "size": 1.05, "poise": 3},
	{"name": "TOP HAT", "hp": 120.0, "stagger": 100.0, "dmg": 16.0, "windup": 0.7, "red": 0.3, "speed": 3.0, "size": 1.2, "poise": 99},
	{"name": "SECOND-IN-COMMAND", "hp": 260.0, "stagger": 160.0, "dmg": 20.0, "windup": 0.65, "red": 0.35, "speed": 3.1, "size": 1.35, "poise": 99},
]
const MODEL_SCALE := 1.05  # was 1.25: soldiers were crowding the close camera

# Each attack: windup multiplier, damage multiplier, how far they rush in, when the hit lands,
# extra reach, red (1 = always unblockable), swings (combos), aoe radius.
const MOVES := {
	"swing": {"windup": 1.0, "dmg": 1.0, "dash": 5.0},
	"combo": {"windup": 0.9, "dmg": 0.75, "dash": 4.0, "swings": 2},
	"lunge": {"windup": 0.85, "dmg": 1.0, "dash": 11.0, "hit_at": 0.16, "reach": 0.7},
	"overhead": {"windup": 1.35, "dmg": 1.5, "dash": 4.0, "red": 1},
	"slam": {"windup": 1.45, "dmg": 1.2, "dash": 0.0, "red": 1, "aoe": 2.6},
	"charge": {"windup": 1.1, "dmg": 1.3, "dash": 14.0, "hit_at": 0.2, "reach": 1.0, "red": 1},
	"bash": {"windup": 0.8, "dmg": 0.8, "dash": 9.0, "hit_at": 0.15, "reach": 0.5},
	"counter": {"windup": 0.45, "dmg": 1.1, "dash": 6.0},
}
const BLAST_RADIUS := 3.4

var rank := 0
var kind := "melee"  # melee | ranged (throws powder shots) | shield (blocks from the front)
var frozen_t := 0.0
var airborne := false
var air_t := 0.0
var elite := false  # top hat and above: only flinch from heavy hits
var red_chance := 0.1
var panic_t := 0.0
var called_help := false
var enraged := false
var blast_cd := 4.0
var retarget_t := 0.0
var hit_flash := 0.0
var ice_block: MeshInstance3D
var goo := false  # stuck in Paddington's marmalade instead
var max_hp := 40.0
var hp := 40.0
var fierce := false  # Orlov: light hits don't stop it, swings come early or late, and often in twos and threes
var drill: Array = []  # a lesson: only these attacks (["none"]: he just stands there)
var tough := 0.0  # > 0: a finisher or a takedown only takes this share of its health
var finish_bite := 0.12  # how much of a boss a finisher takes while a phase floor holds him
var weak  # research.gd: the weak point Paddington has found on this one, while it shows
var hp_floor := 0.0  # bosses: can't drop below this until the chapter lowers it (phases)
var stagger := 0.0
var stagger_max := 45.0
var state := S.CHASE
var state_t := 0.0
var ward  # free roam's defend jobs (ward.gd): what this one is really after
var player  # untyped so script methods can be called
var main
var has_token := false
var unblockable := false
var hit_done := false
var knock := Vector3.ZERO
var strafe_dir := 1.0
var think_t := 0.5
var windup_time := 0.75
var magic_out := false  # a Sary's arm has already burst this blow
var damage := 12.0
var speed := 2.7
var face_yaw := 0.0
var size := 1.0

# ---- stealth (Chapter 1): unaware guards patrol and look; nothing happens until they spot you ----
var unaware := false
var suspicion := 0.0  # 0..1; at 1 they've seen you
var mission  # untyped: the mission manager (perception targets, alarms)
var floor_id := ""
var patrol: Array = []  # world points to walk between; empty = stand guard
var patrol_i := 0
var wait_t := 0.0
var post_yaw := 0.0
var view_range := 8.5
var view_cos := 0.68  # about 47 degrees either side
var cone: MeshInstance3D
var cone_mat: StandardMaterial3D
var cone_t := 0.0
static var _places := PackedVector3Array()
static var _cone_ix := PackedInt32Array()
static var _places_at := -1
var _shove_calm := false
var nap := 0.0  # time saved up by a far-away guard between looks
var shove := Vector3.ZERO  # the last answer of _separation()
var marked := false
var mark_t := 0.0  # seconds before a timed tag fades (0: for good)
var mark_tag: Label3D
var alarm_point = null  # scientists: where they run to raise the alarm
var flee_done := false
var life_t := 0.0

var move := "swing"
var swings_left := 1
var shots_fired := 0
var poise_hits := 0
var last_hit_t := 99.0
var guard_t := 0.0
var guard_cd := 0.0
var guard_hits := 0
var recent_hits := 0
var duel_by = null  # the squadmate keeping this one busy (fair fights, see main.gd)
var last_src = null

var model: Node3D
var pivot: Node3D
var arms: Array
var legs: Array
var head: Node3D
var army := "tonkinese"  # whose soldier: tonkinese | tinselnee | wilden | beast (trooper.gd)
var turn := int(get_instance_id() % 12)  # spreads out the work that needn't be done every step
var look := float(get_instance_id() % 1000) * 0.037  # so no two breathe or look round in step
var skin: Trooper.Dye
var warn: Label3D
var bar: MeshInstance3D
var bar_mat: ShaderMaterial
static var _bar_shader: Shader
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


func setup(r: int, m, k := "melee") -> void:
	rank = r
	main = m
	kind = k
	var st: Dictionary = RANKS[rank]
	elite = rank >= 2
	max_hp = st["hp"]
	stagger_max = st["stagger"]
	damage = st["dmg"]
	windup_time = st["windup"]
	red_chance = st["red"]
	speed = st["speed"]
	size = st["size"]
	if kind == "scientist":
		max_hp = 12.0
		speed = 3.4
		elite = false
	if kind == "ranged":
		max_hp *= 0.8
		speed *= 1.1
	elif kind == "shield":
		max_hp *= 1.3
		speed *= 0.9
	hp = max_hp
	player = main.nearest_toy(Vector3.ZERO)


func _ready() -> void:
	add_to_group("enemies")
	floor_snap_length = 0.45  # down the stairs without hopping
	floor_constant_speed = true
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36 * size
	cap.height = 1.1 * size
	col.shape = cap
	col.position.y = 0.55 * size
	add_child(col)
	collision_layer = 2
	collision_mask = 7  # the world, each other, and the toys (layer 3)
	wear(army)
	Plush.add_ground_shadow(self, 0.5 * size)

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
	if _bar_shader == null:
		_bar_shader = Shader.new()
		_bar_shader.code = BAR_SHADER
	bar_mat.shader = _bar_shader  # one shader for every guard: compiled once
	bar.material_override = bar_mat
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position.y = 1.45 * size
	bar.visible = false
	add_child(bar)
	strafe_dir = -1.0 if randf() < 0.5 else 1.0


## Still in the fight: like is_alive(), but a tough one in the middle of a finisher it will survive
## counts too, so nobody calls the fight won early.
func still_up() -> bool:
	return is_alive() or (state == S.FINISHED and tough > 0.0 and hp > max_hp * tough)


func is_alive() -> bool:
	return state != S.DEAD and state != S.FINISHED


func is_staggered() -> bool:
	return state == S.STAGGERED


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		if mark_tag and mark_tag.visible:
			mark_tag.visible = false
		return
	if marked:
		_mark_tick(delta)
	state_t += delta
	if unaware:
		# a guard far away or on another floor looks and steps 15 times a second instead of 60: nobody can tell
		var p = main.player
		if p != null and mark_tag == null and (absf(p.global_position.y - global_position.y) > 4.0 or p.global_position.distance_squared_to(global_position) > 900.0):
			nap += delta
			if (Engine.get_physics_frames() + turn) % 4 != 0:
				return
			var long := nap
			nap = 0.0
			_stealth(long, long / delta)
			return
		nap = 0.0
		_stealth(delta)
		return
	if kind == "scientist":
		_scientist(delta)
		return
	life_t += delta
	main.stat("enemy_secs", delta)
	if state == S.CHASE and not has_token:
		main.stat("idle_secs", delta)
	if state != S.STAGGERED:
		stagger = maxf(stagger - 7.0 * delta, 0.0)
	panic_t = maxf(panic_t - delta, 0.0)
	last_hit_t += delta
	if last_hit_t > 1.5:
		poise_hits = 0
		recent_hits = 0
	guard_cd = maxf(guard_cd - delta, 0.0)
	if guard_t > 0.0:
		guard_t -= delta
	if hit_flash > 0.0:
		hit_flash -= delta
		if hit_flash <= 0.0 and frozen_t <= 0.0 and state != S.WINDUP and state != S.BLAST:
			skin.emission_energy_multiplier = 0.0
	retarget_t -= delta
	if retarget_t <= 0.0 or player == null or player.is_down():
		retarget_t = 1.0
		player = main.nearest_toy(global_position)
		# a squadmate shadow-boxing this one keeps it busy
		if duel_by != null and is_instance_valid(duel_by) and not duel_by.is_down() and duel_by.get("duel_target") == self:
			player = duel_by
		elif ward != null and is_instance_valid(ward) and not ward.is_down() and (player == null or player.global_position.distance_to(global_position) > 2.6):
			player = ward  # nobody in the way: go for the prize
	if player == null:
		return
	if frozen_t > 0.0:
		frozen_t -= delta
		if frozen_t <= 0.0:
			skin.emission_energy_multiplier = 0.0
			if not goo:
				FX.burst(global_position + Vector3(0, 0.7, 0), "ice")
			if ice_block:
				ice_block.queue_free()
				ice_block = null
		velocity.x = knock.x
		velocity.z = knock.z
		knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
		_vertical(delta)
		move_and_slide()
		bar_mat.set_shader_parameter("hp", hp / max_hp)
		bar_mat.set_shader_parameter("stagger", stagger / stagger_max)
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
			elif kind == "ranged":
				# keep a throwing distance and pepper the toys with powder shots
				if dist < 5.0:
					desired = -dir * spd
				elif dist > 9.0:
					desired = dir * spd
				else:
					desired = dir.cross(Vector3.UP) * strafe_dir * spd * 0.5
					think_t -= delta
					if think_t <= 0.0:
						think_t = randf_range(0.6, 1.2)
						if panic_t <= 0.0 and main.request_token():
							has_token = true
							_start_windup("volley")
			elif rank == 3 and enraged and blast_cd <= 0.0 and dist < BLAST_RADIUS + 1.0:
				_start_blast()
			elif guard_t > 0.0:
				desired = Vector3.ZERO  # holding a guard up
			elif dist > 4.6:
				desired = dir * spd
			else:
				# close in and circle, ready to pounce; anyone in range may lunge in from a few metres out
				desired = dir.cross(Vector3.UP) * strafe_dir * spd * 0.5
				if dist > reach + 0.9:
					desired += dir * spd * 0.75
				elif dist < reach - 0.3:
					desired -= dir * spd * 0.6
				think_t -= delta
				if think_t <= 0.0:
					think_t = randf_range(0.2, 0.6)
					if panic_t <= 0.0 and drill != ["none"] and main.request_token():
						has_token = true
						_start_windup(_pick_move(dist))
					elif randf() < 0.3:
						strafe_dir *= -1.0
			face_yaw = _turn_to(dir, face_yaw, delta, 8.0)
		S.WINDUP:
			face_yaw = _turn_to(dir, face_yaw, delta, 5.0)
			if dist > reach and kind != "ranged" and MOVES.get(move, {}).get("dash", 5.0) < 9.0:
				desired = dir * speed * 0.6
			skin.emission_energy_multiplier = pow(state_t / windup_time, 2.0) * 3.0
			if state_t >= windup_time:
				state = S.ATTACK
				state_t = 0.0
				hit_done = false
				shots_fired = 0
				knock = _forward() * float(MOVES.get(move, {}).get("dash", 5.0))
				SFX.at("swing_heavy" if MOVES.get(move, {}).get("red", 0) == 1 else "swing", global_position + Vector3(0, 0.8, 0), -6.0)
		S.ATTACK:
			if move == "volley":
				# three quick powder shots
				if shots_fired < 3 and state_t >= 0.08 + shots_fired * 0.16:
					shots_fired += 1
					_throw_shot()
				if state_t >= 0.55:
					state = S.RECOVER
					state_t = 0.0
					_clear_warning()
			else:
				if not hit_done and state_t >= float(MOVES.get(move, {}).get("hit_at", 0.1)):
					hit_done = true
					_try_hit_player()
				if state_t >= 0.3:
					if swings_left > 1:
						# a follow-up swing, quick and yellow
						swings_left -= 1
						state = S.WINDUP
						state_t = 0.0
						windup_time = 0.28
						unblockable = false
						skin.emission = YELLOW
					else:
						state = S.RECOVER
						state_t = 0.0
						_clear_warning()
		S.RECOVER:
			if state_t >= (0.3 if fierce else 0.45):
				_release_token()
				state = S.CHASE
		S.HIT:
			if state_t >= 0.35 and not airborne:
				state = S.CHASE
		S.STAGGERED:
			if state_t >= 3.2:
				stagger = 0.0
				warn.visible = false
				state = S.CHASE
		S.FINISHED:
			if state_t > 3.0 and still_up():  # whoever was finishing it got knocked out halfway
				stagger = 0.0
				state = S.CHASE
		S.BLAST:
			_state_blast()
	if enraged:
		blast_cd -= delta

	if airborne:
		desired = Vector3.ZERO
	desired += _separation() * 2.0
	velocity.x = desired.x + knock.x
	velocity.z = desired.z + knock.z
	knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	_vertical(delta)
	move_and_slide()
	_animate(delta)
	bar_mat.set_shader_parameter("hp", hp / max_hp)
	bar_mat.set_shader_parameter("stagger", stagger / stagger_max)


func _start_windup(m := "swing") -> void:
	main.stat("attacks")
	move = m
	var mv: Dictionary = MOVES.get(m, {})
	state = S.WINDUP
	state_t = 0.0
	warn.scale = Vector3.ONE
	windup_time = RANKS[rank]["windup"] * float(mv.get("windup", 1.0)) * Research.slow(self)
	swings_left = int(mv.get("swings", 1))
	unblockable = mv.get("red", 0) == 1 or (m == "swing" and randf() < red_chance)
	if fierce and m != "volley":
		windup_time *= [0.8, 1.0, 1.45].pick_random()  # don't roll on the beat: watch the swing
		if not mv.has("aoe") and randf() < 0.55:
			swings_left += 1
	if mv.has("aoe"):
		FX.ring(global_position + Vector3(0, 0.05, 0), mv["aoe"], RED, windup_time)
	var c := RED if unblockable else YELLOW
	skin.emission = c
	warn.text = "!!" if unblockable else "!"
	warn.modulate = c * 1.6
	warn.visible = true


## Choose an attack for this turn, by rank and distance.
func _pick_move(dist: float) -> String:
	if not drill.is_empty():
		return drill.pick_random()
	if kind == "shield":
		return "bash" if dist > 1.8 else "swing"
	match rank:
		3:
			if dist > 3.0:
				return "charge"
			return "overhead" if randf() < 0.5 else "combo"
		2:
			if dist > 2.6:
				return "lunge"
			return "slam" if randf() < 0.4 else ("overhead" if randf() < 0.6 else "swing")
		_:
			if dist > 2.4:
				return "lunge"
			return "combo" if randf() < 0.45 else "swing"


func _clear_warning() -> void:
	skin.emission_energy_multiplier = 0.0
	if state != S.STAGGERED:
		warn.visible = false


func _try_hit_player() -> void:
	var mv: Dictionary = MOVES.get(move, {})
	if mv.has("aoe"):
		FX.ring(global_position + Vector3(0, 0.05, 0), mv["aoe"] + 0.3, Color(1.0, 0.85, 0.4), 0.3)
		FX.burst(global_position + Vector3(0, 0.2, 0), "dust", true)
		FX.shake(0.3)
		for t in main.toys:
			if not t.is_down() and (t.global_position - global_position).length() < mv["aoe"]:
				t.receive_hit(damage * float(mv["dmg"]), self, true)
				main.stat("toy_hits")
		return
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d > 1.75 * size + float(mv.get("reach", 0.0)) and kind != "ranged":
		return
	if kind != "ranged" and d > 0.3 and _forward().dot(to / d) < 0.2:
		return
	if kind == "ranged":
		_throw_shot()
		if player == ward and ward != null:
			ward.shot(damage * 0.6)
		return
	var dmg := damage * float(mv.get("dmg", 1.0))
	if rank == 0 and main.leader_near(global_position):
		dmg *= 1.25  # grunts fight harder with a leader close by
	if player != main.controlled_toy() and main.has_method("duel_held") and main.duel_held():
		dmg *= 0.4  # shadow-boxing a squadmate: they trade light blows
	var result: String = player.receive_hit(dmg, self, unblockable)
	if result == "hit" or result == "ko":
		main.stat("toy_hits")
		FX.hitstop(0.06)


func _release_token() -> void:
	if has_token:
		has_token = false
		main.release_token()


# ---------- reacting to Ellen ----------

func take_hit(dmg: float, stg: float, knock_v: Vector3, heavy: bool, extra := {}) -> void:
	if not is_alive():
		return
	# Chapter 7: a ghost in the dark has nothing to hit (chapter7.gd hit_passes)
	if mission != null and mission.has_method("hit_passes") and mission.hit_passes(self):
		return
	if unaware:
		var src = extra.get("source")
		if src != null and is_instance_valid(src) and src.get("controlled") == false:
			return  # a squadmate's stray hit: only the player's own attacks wake a guard
		spotted()  # hitting someone who hadn't seen you still gives you away
	var by = extra.get("source")
	if by != null and is_instance_valid(by) and by.get("controlled") == false and main.has_method("held_for") and main.held_for(self):
		# a squadmate only keeping this one busy: the blow lands, but does no harm yet
		if not extra.get("quiet", false):
			FX.puff(global_position + Vector3(0, 0.7 * size, 0), Color(0.98, 0.96, 0.9), 4)
			if frozen_t <= 0.0:
				skin.emission = Color(1, 1, 1)
				skin.emission_energy_multiplier = 0.8
				hit_flash = 0.06
		knock = knock_v * 0.25
		main.stat("held_hits")
		return
	# shield-bearers stop light hits from the front: go round them, or hit heavy
	if kind == "shield" and not heavy and not airborne and frozen_t <= 0.0 and state != S.STAGGERED \
			and knock_v.length() > 0.01 and knock_v.normalized().dot(_forward()) < -0.3:
		stagger += stg * 0.35
		FX.number(global_position + Vector3(0, 1.5 * size, 0), "SHIELD", Color(0.75, 0.8, 1.0))
		FX.puff(global_position + _forward() * 0.5 + Vector3(0, 0.7, 0), Color(0.8, 0.85, 1.0), 6, 0.04)
		return
	last_hit_t = 0.0
	recent_hits += 1
	# sunglasses: get hit twice and the guard comes up; mash into it and they counter; a heavy breaks it
	if rank == 1 and kind != "shield" and panic_t <= 0.0 and state != S.STAGGERED and not airborne and frozen_t <= 0.0:
		if guard_t > 0.0:
			if heavy:
				guard_t = 0.0
				guard_cd = 3.0
				FX.number(global_position + Vector3(0, 1.5 * size, 0), "GUARD BREAK", Color(1.0, 0.85, 0.3), true)
				stagger += stg * 1.5
			else:
				stagger += stg * 0.4
				guard_hits += 1
				FX.puff(global_position + _forward() * 0.4 + Vector3(0, 0.8 * size, 0), Color(0.8, 0.85, 1.0), 5, 0.04)
				SFX.at("block", global_position + Vector3(0, 0.8, 0), -6.0)
				if guard_hits >= 2:
					guard_t = 0.0
					guard_cd = 2.5
					_release_token()
					_start_windup("counter")
					warn.text = "!"
					warn.modulate = YELLOW * 1.6
					warn.visible = true
				return
		elif not heavy and recent_hits >= 2 and guard_cd <= 0.0 and state == S.CHASE:
			guard_t = 1.4
			guard_hits = 0
			_release_token()
			FX.number(global_position + Vector3(0, 1.5 * size, 0), "GUARD", Color(0.75, 0.8, 1.0))
			return
	if dmg > 0.0:
		var found := Research.mult(self, extra)
		dmg *= found
		if found > Research.ALWAYS:
			stg *= 1.25
	if state == S.STAGGERED:
		dmg *= 1.5
	if panic_t > 0.0:
		stg *= 1.6
	if frozen_t > 0.0:
		dmg *= 1.25
	hp = maxf(hp - dmg, hp_floor)
	bar.visible = true
	var src = extra.get("source")
	last_src = src
	if src != null and is_instance_valid(src) and dmg > 0.0:
		src.add_ult(dmg * 0.5)
	if not extra.get("quiet", false):
		FX.puff(global_position + Vector3(0, 0.7 * size, 0), Color(0.98, 0.96, 0.9), 7)
		if frozen_t <= 0.0:
			skin.emission = Color(1, 1, 1)  # brief white flash so every hit reads
			skin.emission_energy_multiplier = 1.4
			hit_flash = 0.08
		if heavy or (src != null and is_instance_valid(src) and src.controlled):
			FX.number(global_position + Vector3(0, 1.5 * size, 0), str(int(round(dmg))), Color(1, 0.95, 0.8), heavy)
	knock = knock_v * (0.45 if elite else 1.0)
	var fz: float = extra.get("freeze", 0.0)
	if fz > 0.0 and hp > 0.0:
		frozen_t = maxf(frozen_t, fz * (0.5 if rank >= 2 else 1.0))
		if ice_block == null:
			ice_block = MeshInstance3D.new()
			goo = by != null and is_instance_valid(by) and by.get("kit_id") == "paddington"
		if ice_block.mesh == null and goo:  # marmalade: a thick amber pool up to the knees, and he can't lift his feet
			var pool := SphereMesh.new()
			pool.radius = 0.62 * size
			pool.height = 0.62 * size
			pool.is_hemisphere = true
			ice_block.mesh = pool
			var amber := StandardMaterial3D.new()
			amber.albedo_color = Color(0.78, 0.30, 0.03, 0.82)
			amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			amber.roughness = 0.12
			amber.metallic_specular = 0.8
			ice_block.material_override = amber
			add_child(ice_block)
			SFX.at("squeeze", global_position + Vector3(0, 0.3, 0), -5.0)
		elif ice_block.mesh == null:
			SFX.at("freeze", global_position + Vector3(0, 0.8, 0), -2.0)
			# encase them in a block of ice so the freeze is obvious
			var bm := BoxMesh.new()
			bm.size = Vector3(0.95, 1.35, 0.95) * size
			ice_block.mesh = bm
			ice_block.material_override = FX._mat(Color(0.7, 0.92, 1.0), 0.6, 0.45)
			ice_block.position.y = 0.65 * size
			ice_block.rotation.y = randf() * TAU
			add_child(ice_block)
			FX.word(global_position + Vector3(0, 1.6 * size, 0), "ice")
		_release_token()
		skin.emission = Color(0.75, 0.32, 0.05) if goo else Color(0.55, 0.85, 1.0)
		skin.emission_energy_multiplier = 0.25 if goo else 1.2
		warn.visible = state == S.STAGGERED
		if state == S.WINDUP or state == S.ATTACK:
			state = S.CHASE
	var up: float = extra.get("launch", 0.0)
	if hp > 0.0 and rank < 3 and state != S.BLAST:
		if airborne:
			velocity.y = maxf(velocity.y, 4.0)  # juggle: hits keep them up
			knock *= 0.3
		elif up > 0.0 and (not elite or heavy):
			airborne = true
			air_t = 0.0
			velocity.y = up / (1.3 if elite else 1.0)
			_release_token()
			_clear_warning()
			state = S.HIT
			state_t = 0.0
	if hp <= 0.0:
		if src != null and is_instance_valid(src) and src.get("controlled") == true and main.has_method("fight_kill"):
			main.fight_kill(self)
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
		# toughness: light hits only make grunts flinch every 2nd hit, sunglasses every 3rd,
		# so a soldier mid-swing can still land it; heavy hits always flinch (elites only from heavy)
		poise_hits += 1
		var need: int = 1 if heavy else int(RANKS[rank]["poise"])
		if fierce:
			need = 2 if heavy else 5
		if (not elite or heavy) and poise_hits >= need:
			poise_hits = 0
			if state == S.WINDUP:
				main.stat("flinches")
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
	warn.scale = Vector3.ONE
	warn.text = "FINISH!"
	warn.modulate = Color(1.0, 0.85, 0.3) * 1.5
	warn.visible = true
	FX.puff(global_position + Vector3(0, 1.2 * size, 0), Color(1.0, 0.85, 0.35), 16, 0.05)


func begin_finisher() -> void:
	state = S.FINISHED
	state_t = 0.0
	warn.visible = false


func finish(from_dir: Vector3) -> void:
	if tough > 0.0 and hp > max_hp * tough:  # Orlov's big ones survive a finisher, or being crept up on
		hp -= max_hp * tough
		stagger = 0.0
		state = S.RECOVER
		state_t = 0.0
		FX.number(global_position + Vector3(0, 2.0 * size, 0), "STILL UP!", Color(1.0, 0.6, 0.4), true)
		FX.puff(global_position + Vector3(0, 0.9 * size, 0), Color(0.98, 0.96, 0.9), 16, 0.08)
		if unaware:
			unaware = false
			suspicion = 1.0
			if cone:
				cone.visible = false
			if mission:
				mission.on_spotted(self)
		return
	if hp_floor > 0.0:
		# a boss in a phase: the finisher takes a big bite instead of ending the fight
		hp = maxf(hp - max_hp * finish_bite, hp_floor)
		stagger = 0.0
		state = S.RECOVER
		state_t = 0.0
		FX.number(global_position + Vector3(0, 2.0 * size, 0), "NOT YET!", Color(1.0, 0.6, 0.4), true)
		return
	if main.has_method("fight_kill"):
		main.fight_kill(self)  # squadmates don't take finishers while the player's still on their share
	FX.puff(global_position + Vector3(0, 0.7 * size, 0), Color(0.98, 0.96, 0.9), 30, 0.1)
	_die(from_dir * 9.0)


func _die(push: Vector3) -> void:
	SFX.at("poof", global_position + Vector3(0, 0.6, 0), -4.0, 0.15)
	_release_token()
	state = S.DEAD
	remove_from_group("enemies")
	Larder.maybe_drop(self)
	warn.visible = false
	if cone:
		cone.visible = false
	if ice_block:
		if not goo:
			FX.burst(global_position + Vector3(0, 0.7, 0), "ice", true)
		ice_block.queue_free()
		ice_block = null
	bar.visible = false
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	died.emit(self)
	main.stat("deaths")
	main.stat("life_secs", life_t)
	if rank >= 1:
		main.leader_down(self)
	var flat := push
	flat.y = 0.0
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "global_position", global_position + flat.normalized() * 1.6, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(pivot, "rotation:x", 1.5, 0.35)
	t.tween_property(model, "scale", Vector3(1.3, 0.2, 1.3) * MODEL_SCALE * size, 0.35).set_delay(0.35)
	t.tween_property(model, "scale", Vector3.ZERO, 0.25).set_delay(0.75)
	t.chain().tween_callback(queue_free)


func _vertical(delta: float) -> void:
	air_t += delta
	if airborne:
		velocity.y -= 13.0 * delta  # floaty, so they can be juggled
		if is_on_floor() and air_t > 0.15 and velocity.y <= 0.0:
			airborne = false
			FX.puff(global_position + Vector3(0, 0.1, 0), Color(0.9, 0.85, 0.7), 10, 0.06)
			FX.shake(0.1)
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 20.0 * delta


func _throw_shot() -> void:
	SFX.at("throw", global_position + Vector3(0, 0.9, 0), -4.0)
	var p = ProjectileScript.new()
	p.hostile = true
	p.dmg = damage * 0.8
	p.color = Color(0.3, 1.0, 0.55)
	p.size = 0.11
	var from := global_position + Vector3(0, 0.9 * size, 0)
	var aim: Vector3 = player.global_position + Vector3(0, 0.6, 0) - from
	p.vel = aim.normalized() * 11.0
	p.life = 2.5
	get_tree().current_scene.add_child(p)
	p.global_position = from + _forward() * 0.4


## Puts on another army's uniform (trooper.gd), or one certain soldier's: row is a line like those in its ROSTER.
func wear(which: String, n := -1, coat := -1, row := []) -> void:
	army = which
	var was := model
	model = Trooper.make(army, rank, kind, n, coat, row)
	model.scale = was.scale if was else Vector3.ONE * MODEL_SCALE * size
	add_child(model)
	if was:
		model.rotation = was.rotation
		remove_child(was)
		was.queue_free()
	pivot = model.get_meta("pivot")
	arms = model.get_meta("arms")
	legs = model.get_meta("legs")
	head = model.get_meta("head")
	skin = model.get_meta("skin")
	skin.emission = YELLOW
	skin.emission_energy_multiplier = 0.0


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


## Keeps soldiers from standing inside each other. Everyone checking everyone is the dearest sum in a big fight, so the
## places are noted down once a step for all of them, and each soldier works it out every third step.
func _separation() -> Vector3:
	var now := Engine.get_physics_frames()
	if (now + turn) % 3 != 0 and unaware == _shove_calm:
		return shove
	_shove_calm = unaware
	if _places_at != now:
		_places_at = now
		_places.clear()
		for e in get_tree().get_nodes_in_group("enemies"):
			_places.append(e.global_position)
	shove = Vector3.ZERO
	var me := global_position
	for q in _places:
		var x := me.x - q.x
		if x > 1.1 or x < -1.1:
			continue
		var z := me.z - q.z
		var d := sqrt(x * x + z * z)
		if d < 1.1 and d > 0.001:
			shove += Vector3(x, 0, z) / d * (1.1 - d)
	return shove


func _animate(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		model.visible = cam.global_position.distance_to(global_position + Vector3(0, 0.6 * size, 0)) > 0.85 * size
	var k := 1.0 - exp(-16.0 * delta)
	var moving := clampf(Vector2(velocity.x, velocity.z).length() / speed, 0.0, 1.0)
	anim_t += delta * (2.0 + 8.0 * moving)
	model.rotation.y = face_yaw
	var way := army.trim_suffix("_hidden")
	if way == "tonkinese" and moving > 0.4 and is_physics_processing():  # the whole squad steps off on the same foot
		anim_t += wrapf(Engine.get_physics_frames() * 10.0 / Engine.physics_ticks_per_second - anim_t, -PI, PI) * (1.0 - exp(-5.0 * delta))
	# Weapon in the right paw. An arm turned +x swings forward and up; the weapon points ahead when the arm hangs.
	# An elbow bends the forearm up, a knee bends the shin back. Everything here is only how he looks: the timing of a
	# blow, its warning and its reach are decided elsewhere.
	var stride := sin(anim_t) * moving
	var breath := sin(anim_t * 0.8 + look) * 0.03
	var piv := Vector3(-0.10 * moving, 0, 0)
	var arm_l := Vector3(0.02 + breath + stride * 0.45, 0, -0.18)
	var arm_r := Vector3(0.02 + breath - stride * 0.30, 0, 0.18)
	var elbow := Vector2(0.22 + 0.30 * maxf(stride, 0.0), 0.26 + 0.25 * maxf(-stride, 0.0))
	var leg := Vector2(-stride, stride) * 0.55  # left, right
	var knee := Vector2(maxf(-cos(anim_t), 0.0), maxf(cos(anim_t), 0.0)) * 0.95 * moving + Vector2(0.05, 0.05)
	leg += knee * 0.25 * moving
	var face := Vector3(0, 0, 0)
	var kb := 1.0  # how fast the body follows the arms
	if unaware:
		face.y = sin(anim_t * 0.33 + look) * 0.45 * (1.0 - moving)  # keeping an eye on things
	else:
		piv.x -= 0.05
		piv.y = -0.16  # left shoulder forward, weapon ready
		arm_r += Vector3(0.12, 0, 0.04)
		arm_l += Vector3(0.10, 0, 0.10)
		elbow += Vector2(0.65, 0.45)
		leg += Vector2(0.26, -0.10) * (1.0 - moving)
		knee += Vector2(0.24, 0.16) * (1.0 - moving)
		face.y = 0.16
	if kind == "shield":
		arm_l = Vector3(0.50 + breath, 0, 0.30)
		elbow.x = 0.80
	var held := arm_l
	match state:
		S.WINDUP:
			var p := smoothstep(0.0, 0.7, state_t / windup_time)
			leg += Vector2(0.30, -0.16) * p
			knee += Vector2(0.34, 0.30) * p
			match move:
				"slam":
					piv = Vector3(0.28 * p, 0, 0)
					arm_l = Vector3(2.35 * p, 0, 0.12)
					arm_r = Vector3(2.35 * p, 0, -0.12)
					elbow = Vector2(0.85, 0.85) * p
				"lunge", "charge":  # coiled low, weapon drawn back at the side
					piv = Vector3(-0.20 * p, -0.75 * p, 0)
					arm_r = Vector3(-0.95 * p, 0, 0.45)
					arm_l = Vector3(0.75 * p, 0, 0.10)
					elbow = Vector2(0.45, 1.25) * p
				"bash":
					piv = Vector3(-0.12 * p, 0.55 * p, 0)
				_:  # up over the shoulder; every other blow comes across instead
					if swings_left % 2 == 0:
						piv = Vector3(0.05 * p, -0.70 * p, 0)
						arm_r = Vector3(1.35 * p, 0, 1.15 * p)
						elbow.y = 0.95 * p
					else:
						piv = Vector3(0.20 * p, -0.35 * p, 0)
						arm_r = Vector3(2.20 * p, 0, 0.12)
						elbow.y = 1.05 * p
					arm_l = Vector3(0.45 * p, 0, -0.10)
					elbow.x = 0.75
		S.ATTACK:
			leg = Vector2(0.72, -0.45)
			knee = Vector2(0.72, 0.12)
			elbow = Vector2(0.75, 0.06)
			match move:
				"slam":
					piv = Vector3(-0.50, 0, 0)
					arm_l = Vector3(0.55, 0, 0.15)
					arm_r = Vector3(0.55, 0, -0.15)
					elbow = Vector2(0.10, 0.10)
				"lunge", "charge":
					piv = Vector3(-0.38, 0.55, 0)
					arm_r = Vector3(0.95, 0, -0.10)
					arm_l = Vector3(-0.60, 0, -0.35)
				"bash":
					piv = Vector3(-0.28, -0.60, 0)
				"volley":  # one arm, three throws
					var q := fposmod(state_t - 0.08, 0.16) / 0.16
					piv = Vector3(-0.22, 0.25, 0)
					arm_r = Vector3(lerpf(0.7, 2.1, q), 0, 0.10)
					elbow.y = lerpf(0.05, 1.1, q)
					k = 1.0 - exp(-38.0 * delta)
				_:
					if swings_left % 2 == 0:
						piv = Vector3(-0.22, 0.70, 0)
						arm_r = Vector3(0.80, 0, -0.65)
					else:
						piv = Vector3(-0.42, 0.28, 0)
						arm_r = Vector3(0.40, 0, -0.10)
					arm_l = Vector3(-0.50, 0, -0.40)
		S.HIT:
			piv = Vector3(0.40, 0.25, 0)
			face = Vector3(0.35, 0.2, 0)
			arm_l = Vector3(0.35, 0, -0.6)
			arm_r = Vector3(0.25, 0, 0.6)
			elbow = Vector2(0.80, 0.70)
			leg = Vector2(0.35, -0.10)
			knee = Vector2(0.50, 0.45)
		S.STAGGERED:
			piv = Vector3(-0.22 + sin(state_t * 5.0) * 0.07, 0, sin(state_t * 3.1) * 0.13)
			face = Vector3(-0.45, sin(state_t * 2.3) * 0.2, 0)
			arm_l = Vector3(0.10, 0, -0.25)
			arm_r = Vector3(0.05, 0, 0.25)
			elbow = Vector2(0.20, 0.20)
			leg = Vector2(0.55, 0.10)
			knee = Vector2(0.75 + sin(state_t * 5.0) * 0.08, 0.60)
		S.FINISHED:
			piv = Vector3(0.3, 0, 0)
			face = Vector3(0.3, 0, 0)
			knee = Vector2(0.4, 0.4)
		S.CHASE:
			if guard_t > 0.0:  # weapon up across the body, forearm behind it
				piv = Vector3(-0.08, -0.25, 0)
				arm_r = Vector3(0.80, 0, -0.35)
				arm_l = Vector3(0.70, 0, 0.45)
				elbow = Vector2(1.10, 1.05)
				knee += Vector2(0.15, 0.15)
		S.BLAST:
			var p2 := minf(state_t / 1.1, 1.0)
			piv = Vector3(0.3 * p2, 0, 0) if state_t < 1.1 else Vector3(-0.5, 0, 0)
			arm_l = Vector3(2.4 * p2, 0, -0.45) if state_t < 1.1 else Vector3(0.5, 0, -0.8)
			arm_r = Vector3(2.4 * p2, 0, 0.45) if state_t < 1.1 else Vector3(0.5, 0, 0.8)
			elbow = Vector2(0.6, 0.6) * p2 if state_t < 1.1 else Vector2(0.05, 0.05)
			knee = Vector2(0.35, 0.35)
			leg = Vector2(0.18, 0.18)
	if kind == "shield" and state in [S.WINDUP, S.ATTACK] and move != "slam":
		arm_l = held
		elbow.x = 0.80
	match way:
		"tonkinese":  # drilled: upright, one exact shape after another, straight back to guard
			k = maxf(k, 1.0 - exp(-26.0 * delta))
			var free := kind != "shield"
			match state:
				S.CHASE, S.RECOVER:
					if guard_t <= 0.0:
						piv = Vector3(-0.02, 0.0 if unaware else -0.10, 0)
						leg = Vector2(-stride, stride) * 0.50 + Vector2(maxf(-cos(anim_t), 0.0), maxf(cos(anim_t), 0.0)) * 0.30 * moving  # knees up, like a parade
						knee = Vector2(maxf(-cos(anim_t), 0.0), maxf(cos(anim_t), 0.0)) * 0.95 * moving + Vector2(0.02, 0.02)
						arm_r = Vector3(0.10, 0, 0.10) if unaware else Vector3(0.28 + breath * 0.4, 0, 0.06)
						elbow.y = 1.25 if moving > 0.1 or not unaware else 0.10  # blade upright against the shoulder
						if free:
							arm_l = Vector3(stride * 0.62, 0, -0.10)
							elbow.x = 0.06
							if not unaware and moving < 0.3:  # the free hand behind his back
								arm_l = Vector3(-0.55, 0, 0.16)
								elbow.x = 0.95
								leg = Vector2(0.20, -0.16)
								knee = Vector2(0.20, 0.04)
				S.WINDUP:
					var p3 := smoothstep(0.0, 0.40, state_t / windup_time)  # there early, then perfectly still
					if move not in ["slam", "bash", "volley"]:
						if free:
							arm_l = Vector3(-0.55, 0, 0.16)
							elbow.x = 0.95
						leg = Vector2(0.22, -0.22) * p3
						knee = Vector2(0.30, 0.22) * p3
						if move in ["lunge", "charge"]:  # point level at you, hand back by the ear
							piv = Vector3(0.04, -0.60, 0) * p3
							arm_r = Vector3(-0.70, 0, 0.30) * p3
							elbow.y = 1.55 * p3
						elif swings_left % 2 == 0:
							piv = Vector3(0.0, -0.45, 0) * p3
							arm_r = Vector3(1.10, 0, 0.75) * p3
							elbow.y = 1.30 * p3
						else:
							piv = Vector3(0.06, -0.20, 0) * p3
							arm_r = Vector3(2.45, 0, 0.05) * p3
							elbow.y = 0.50 * p3
				S.ATTACK:
					if move not in ["slam", "bash", "volley"]:
						if free:
							arm_l = Vector3(-0.55, 0, 0.16)
							elbow.x = 0.95
						piv = Vector3(-0.14, 0.40, 0)
						leg = Vector2(0.95, -0.62)
						knee = Vector2(1.00, 0.02)
						elbow.y = 0.02
						arm_r = Vector3(1.28, 0, -0.10) if move in ["lunge", "charge"] else Vector3(1.05, 0, -0.45) if swings_left % 2 == 0 else Vector3(0.75, 0, -0.05)
		"sary":  # the magic has the arm, and the arm has him
			kb = 0.45
			face = Vector3(-piv.x * 0.4, 0, 0)  # his eyes never leave you
			var fit := sin(anim_t * 3.7 + look) * sin(anim_t * 9.1) * 0.10
			var glow := 0.55 + 0.25 * sin(anim_t * 1.3 + look)
			match state:
				S.CHASE:
					if guard_t <= 0.0:  # hauled along by it, the rest of him hanging
						arm_r = Vector3(0.10 if unaware else 0.75, 0, 0.05) + Vector3(fit, 0, fit)
						elbow.y = 0.20 if unaware else 0.42 + fit
						piv += Vector3(-0.14, 0.20, 0.06)
						arm_l = Vector3(-0.15 + stride * 0.25, 0, -0.12) if kind != "shield" else arm_l
						elbow.x = 0.08 if kind != "shield" else 0.80
						knee += Vector2(0.18, 0.18)
				S.WINDUP:
					var p4 := clampf(state_t / windup_time, 0.0, 1.0)
					glow = 0.6 + 0.9 * p4 * p4
					arm_r += Vector3(fit, 0, fit) * (1.0 + p4)
					if kind != "shield" and move != "slam":
						arm_l = Vector3(-0.25, 0, -0.20)
						elbow.x = 0.10
				S.ATTACK:
					glow = 1.6
					kb = 0.28
					k = maxf(k, 1.0 - exp(-34.0 * delta))
					leg = Vector2(0.50, -0.70)
					knee = Vector2(0.55, 0.50)
				S.RECOVER:  # it lets go of him
					glow = 0.25
					piv = Vector3(-0.30, 0.10, 0.08)
					face = Vector3(-0.35, 0, 0)
					arm_r = Vector3(0.20, 0, 0.08)
					arm_l = Vector3(0.20, 0, -0.08) if kind != "shield" else arm_l
					elbow = Vector2(0.06 if kind != "shield" else 0.80, 0.06)
					knee = Vector2(0.45, 0.40)
					leg = Vector2(0.30, 0.05)
			skin.lamp_power = lerpf(skin.lamp_power, glow, 1.0 - exp(-12.0 * delta))
			if state == S.ATTACK and not magic_out and is_physics_processing():
				FX.puff((arms[1] as Node3D).global_transform * Vector3(0, -0.30, -0.10), Color(0.60, 1.0, 0.16), 9, 0.04)
			magic_out = state == S.ATTACK
		"tinselnee":  # low and flowing, hands always circling
			if not unaware and state in [S.CHASE, S.RECOVER, S.WINDUP]:
				var low := 1.0 - moving * 0.6
				leg += Vector2(0.30, 0.06) * low
				knee += Vector2(0.45, 0.40) * low
				if state != S.WINDUP:
					piv.z += sin(anim_t * 0.7 + look) * 0.07
					if guard_t <= 0.0 and kind != "shield":
						arm_l += Vector3(0.25 + sin(anim_t * 0.9 + look) * 0.28, 0, cos(anim_t * 0.9 + look) * 0.22)
						arm_r += Vector3(sin(anim_t * 0.9 + look + 2.4) * 0.20, 0, cos(anim_t * 0.9 + look + 2.4) * 0.16)
	if airborne:
		piv = Vector3(sin(air_t * 9.0) * 0.7 + 0.4, 0, 0.3)
		arm_l = Vector3(1.3, 0, -0.9)
		arm_r = Vector3(1.1, 0, 0.9)
		elbow = Vector2(0.5, 0.6)
		leg = Vector2(0.9, 0.35)
		knee = Vector2(0.9, 0.6)
	elif frozen_t > 0.0:
		return  # frozen solid: hold the pose
	if panic_t > 0.0 and state == S.CHASE:
		piv.z = sin(anim_t * 3.0) * 0.15
	pivot.rotation = pivot.rotation.lerp(piv, k * kb)
	(arms[0] as Node3D).rotation = (arms[0] as Node3D).rotation.lerp(arm_l, k)
	(arms[1] as Node3D).rotation = (arms[1] as Node3D).rotation.lerp(arm_r, k)
	head.rotation = head.rotation.lerp(face - Vector3(piv.x * 0.6, piv.y * 0.6, 0), k * 0.6)
	skin.bend = skin.bend.lerp(Vector4(elbow.x, elbow.y, knee.x, knee.y), k)
	# the feet stay under him while the body leans and turns, and he sinks as his knees bend so they stay on the ground
	var lean := 0.0 if airborne else pivot.rotation.x
	var reach := 0.0
	for i in 2:
		(legs[i] as Node3D).rotation = (legs[i] as Node3D).rotation.lerp(Vector3(leg[i] - lean, 0, 0), k)
		var hip := (legs[i] as Node3D).rotation.x + lean
		reach = maxf(reach, 0.175 * cos(hip) + 0.190 * cos(hip - skin.bend[i + 2]))
	pivot.position.y = 0.35 - (0.0 if airborne else (0.365 - reach) * float(model.get_meta("tall", 1.0)))


# ---------- stealth ----------

func setup_stealth(m, floor_name: String, points: Array, yaw: float) -> void:
	mission = m
	floor_id = floor_name
	patrol = points
	post_yaw = yaw
	face_yaw = yaw
	unaware = true


func _build_cone() -> void:
	cone = MeshInstance3D.new()
	cone_mat = StandardMaterial3D.new()
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.no_depth_test = false
	cone_mat.albedo_color = Color(1, 1, 1, 0.13)
	cone.material_override = cone_mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.top_level = true
	add_child(cone)


## Redraws the vision cone on the floor, cut short by walls.
func _update_cone() -> void:
	if cone == null:
		_build_cone()
	var rays := 14
	var half := acos(view_cos)
	var space := get_world_3d().direct_space_state
	var eye := global_position + Vector3(0, 0.9, 0)
	var base := Vector3(global_position.x, global_position.y + 0.06, global_position.z)
	var fan := PackedVector3Array([base])
	var q := PhysicsRayQueryParameters3D.create(eye, eye, 1)
	for i in rays + 1:
		var a := face_yaw - half + (2.0 * half) * i / rays
		var dir := Vector3(-sin(a), 0, -cos(a))
		q.to = eye + dir * view_range
		var hit := space.intersect_ray(q)
		fan.append(base + dir * (view_range if hit.is_empty() else eye.distance_to(hit["position"])))
	if _cone_ix.is_empty():
		for i in rays:
			_cone_ix.append_array([0, i + 1, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = fan
	arrays[Mesh.ARRAY_INDEX] = _cone_ix
	var flat := cone.mesh as ArrayMesh
	if flat == null:
		flat = ArrayMesh.new()
		cone.mesh = flat
	flat.clear_surfaces()
	flat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cone.global_transform = Transform3D.IDENTITY


## `stretch` is how many physics steps this one stands for (far-away guards take fewer, longer ones).
func _stealth(delta: float, stretch := 1.0) -> void:
	var spd := speed * 0.42
	var desired := Vector3.ZERO
	# patrol: walk between points, pause and glance around at each
	if patrol.size() > 0:
		var target: Vector3 = patrol[patrol_i]
		var to := target - global_position
		to.y = 0.0
		if wait_t > 0.0:
			wait_t -= delta
			face_yaw += sin(state_t * 1.3) * delta * 0.9
		elif to.length() < 0.4:
			wait_t = randf_range(1.2, 2.4)
			patrol_i = (patrol_i + 1) % patrol.size()
		else:
			desired = to.normalized() * spd
			face_yaw = _turn_to(to.normalized(), face_yaw, delta, 5.0)
	else:
		# standing guard: slowly look left and right
		face_yaw = lerp_angle(face_yaw, post_yaw + sin(state_t * 0.5) * 0.55, 1.0 - exp(-2.0 * delta))

	# look for the toy being played
	var seen := false
	if mission:
		for t in mission.watch_targets(floor_id):
			var rate := _sight_rate(t)
			if rate > 0.0:
				seen = true
				suspicion += rate * delta
				# turn toward what caught the eye
				var to2: Vector3 = t.global_position - global_position
				to2.y = 0.0
				face_yaw = _turn_to(to2.normalized(), face_yaw, delta, 1.5 + suspicion * 4.0)
				desired *= 0.3
	if not seen:
		suspicion = maxf(suspicion - 0.3 * delta, 0.0)
	if suspicion >= 1.0:
		spotted()
		return

	# the "?" over their head fills in as they grow suspicious
	if suspicion > 0.04:
		warn.visible = true
		warn.text = "?" if suspicion < 0.6 else "?!"
		warn.modulate = Color(1.0, 0.9, 0.3).lerp(Color(1.0, 0.3, 0.2), suspicion) * 1.5
		warn.scale = Vector3.ONE * (0.7 + suspicion * 0.6)
	elif marked:
		warn.visible = true
		warn.text = "•"
		warn.modulate = Color(1.0, 1.0, 1.0, 0.8)
		warn.scale = Vector3.ONE * 0.8
	else:
		warn.visible = false

	cone_t -= delta
	if cone_t <= 0.0:
		cone_t = 0.1
		if stretch == 1.0:
			_update_cone()
	if cone:
		cone.visible = stretch == 1.0
		var c := Color(1, 1, 1, 0.1).lerp(Color(1.0, 0.25, 0.15, 0.35), suspicion)
		if suspicion > 0.0 and suspicion < 0.5:
			c = Color(1.0, 0.9, 0.3, 0.18 + suspicion * 0.2)
		cone_mat.albedo_color = c

	desired += _separation()
	velocity.x = desired.x * stretch
	velocity.z = desired.z * stretch
	_vertical(delta)
	move_and_slide()
	velocity.x = desired.x
	velocity.z = desired.z
	_animate(delta)


## How fast this toy fills the suspicion meter (per second), or 0 if unseen.
func _sight_rate(t) -> float:
	if t.is_down():
		return 0.0
	if t.has_meta("servant"):
		return 0.0  # Chapter 5: just another servant (their own cover meter does the watching)
	var eye := global_position + Vector3(0, 1.15 * size, 0)
	var chest: Vector3 = t.global_position + Vector3(0, 0.6, 0)
	var to: Vector3 = chest - eye
	var flat := Vector3(to.x, 0, to.z)
	var d := flat.length()
	if d > view_range:
		return 0.0
	var in_cone := _forward().dot(flat / maxf(d, 0.01)) >= view_cos
	if not in_cone and d > 0.9:
		return 0.0
	if not in_cone:
		if t.has_meta("shadow"):
			return 0.0  # Edith: unseen from behind
		return 0.5  # someone right behind them: they'll feel it, slowly
	var q := PhysicsRayQueryParameters3D.create(eye, chest, 1)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return 0.0  # a wall or desk in the way
	var rate := lerpf(1.7, 0.4, d / view_range)
	if t.get("disguised"):
		if kind == "scientist":
			return 0.0  # just another scientist
		if d > 3.2:
			return 0.0
		rate *= 0.3
	return rate


## Seen! They react and the mission decides what happens next.
func spotted() -> void:
	if not unaware:
		return
	unaware = false
	suspicion = 1.0
	if cone:
		cone.visible = false
	warn.visible = true
	warn.text = "!"
	warn.modulate = RED * 1.6
	warn.scale = Vector3.ONE * 1.3
	FX.number(global_position + Vector3(0, 1.9 * size, 0), "HEY!", Color(1.0, 0.4, 0.3), true)
	SFX.at("alarm", global_position + Vector3(0, 1.2, 0), -10.0, 0.0, false, 0.5)
	state = S.CHASE
	state_t = 0.0
	if mission:
		mission.on_spotted(self)
	get_tree().create_timer(1.4).timeout.connect(_hide_spot_mark)


func _hide_spot_mark() -> void:
	if is_alive() and state == S.CHASE:
		warn.visible = false


## The whole floor knows: drop the act and fight.
func alert() -> void:
	if not unaware:
		return
	unaware = false
	suspicion = 1.0
	flee_done = true  # once the floor is loud, scientists just cower
	if cone:
		cone.visible = false
	warn.visible = false
	state = S.CHASE


## A toy can quietly take down anyone who hasn't seen them yet, and any scientist.
func can_takedown(by) -> bool:
	if not is_alive():
		return false
	if not unaware and kind != "scientist":
		return false
	return (by.global_position - global_position).length() < 1.9


## Marked guards wear a glowing tag every toy can see through walls. secs > 0: it fades after
## that long (Rocket's camera tags last 30 s); 0: for good (Hedwig's roof marks, the scouts).
func set_marked(on: bool, secs := 0.0) -> void:
	marked = on
	mark_t = secs if on else 0.0
	warn.no_depth_test = true
	if on and mark_tag == null:
		mark_tag = Label3D.new()
		mark_tag.text = "◆"  # a glyph the game font has (the signs use it)
		mark_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark_tag.no_depth_test = true
		mark_tag.fixed_size = true  # readable across the bailey
		mark_tag.pixel_size = 0.0009
		mark_tag.font_size = 48
		mark_tag.outline_size = 10
		mark_tag.outline_modulate = Color(0.1, 0.02, 0.0)
		mark_tag.modulate = Color(1.0, 0.45, 0.15) * 1.4
		mark_tag.render_priority = 10
		mark_tag.position.y = 2.1 * size
		add_child(mark_tag)
	if mark_tag:
		mark_tag.visible = on


func _mark_tick(delta: float) -> void:
	if mark_t > 0.0:
		mark_t -= delta
		if mark_t <= 0.0:
			set_marked(false)


func _exit_tree() -> void:
	if cone and is_instance_valid(cone):
		cone.queue_free()


# ---------- scientists: never fight; run for the alarm, then cower ----------

func _scientist(delta: float) -> void:
	var desired := Vector3.ZERO
	if not flee_done and alarm_point != null:
		var to: Vector3 = alarm_point - global_position
		to.y = 0.0
		if to.length() < 0.8:
			flee_done = true
			if mission:
				mission.scientist_alarm(self)
		else:
			desired = to.normalized() * speed
			face_yaw = _turn_to(to.normalized(), face_yaw, delta, 8.0)
	else:
		panic_t = 1.0  # cower and shake
	velocity.x = desired.x + knock.x
	velocity.z = desired.z + knock.z
	knock = knock.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	_vertical(delta)
	move_and_slide()
	_animate(delta)
	bar_mat.set_shader_parameter("hp", hp / max_hp)
