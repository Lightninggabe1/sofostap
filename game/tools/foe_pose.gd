extends Node3D
## Every pose an enemy strikes in a fight, side by side. Needs a window:
## Godot --path game --rendering-method gl_compatibility res://tools/foe_pose.tscn -- <out.png> <army> <rank> [kind]

const EnemyScript := preload("res://scripts/enemy.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.36, 0.37, 0.39)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var S = EnemyScript.S
	var shots := [["on watch", S.CHASE, "", 0.0, 0.0], ["walking", S.CHASE, "", 0.0, 1.0], ["ready", S.CHASE, "", 0.0, 0.0], ["guard", S.CHASE, "guard", 0.0, 0.0],
		["swing: up", S.WINDUP, "swing", 0.9, 0.0], ["swing: hit", S.ATTACK, "swing", 0.1, 0.0], ["across: up", S.WINDUP, "combo", 0.9, 0.0], ["across: hit", S.ATTACK, "combo", 0.1, 0.0],
		["lunge: back", S.WINDUP, "lunge", 0.9, 0.0], ["lunge: hit", S.ATTACK, "lunge", 0.1, 0.0], ["slam: up", S.WINDUP, "slam", 0.9, 0.0], ["slam: hit", S.ATTACK, "slam", 0.1, 0.0],
		["bash", S.ATTACK, "bash", 0.1, 0.0], ["hit", S.HIT, "", 0.1, 0.0], ["staggered", S.STAGGERED, "", 0.4, 0.0], ["thrown", S.CHASE, "air", 0.0, 0.0]]
	var cam := Camera3D.new()
	add_child(cam)
	for i in shots.size():
		var s: Array = shots[i]
		var e = EnemyScript.new()
		e.rank = int(args[2])
		e.army = args[1]
		e.size = 1.0
		e.speed = 3.0
		e.kind = args[3] if args.size() > 3 else "melee"
		add_child(e)
		e.set_physics_process(false)
		e.set_process(false)
		e.position = Vector3((3.5 - i % 8) * 1.35, 1.55 if i < 8 else 0.0, 0)
		e.wear(args[1], i % (Trooper.ROSTER[args[1]][e.rank] as Array).size(), 0)
		e.unaware = i == 0
		e.state = s[1]
		e.move = s[2]
		e.swings_left = 2 if s[2] == "combo" else 1
		e.guard_t = 1.0 if s[2] == "guard" else 0.0
		e.airborne = s[2] == "air"
		e.windup_time = 1.0
		e.state_t = s[3]
		e.velocity = Vector3(0, 0, -3.0 * s[4])
		e.anim_t = PI * 0.5
		e.face_yaw = 0.55
		for k in 30:
			e._animate(0.0)
			e.anim_t = PI * 0.5
			e._animate(0.04 if s[4] == 0.0 else 0.001)
			if s[4] > 0.0:
				e.anim_t = PI * 0.5
				e._animate(0.02)
		var tag := Label3D.new()
		tag.text = s[0]
		tag.pixel_size = 0.004
		add_child(tag)
		tag.position = e.position + Vector3(0, -0.10, -0.5)
		tag.rotation.y = PI
	cam.fov = 24
	cam.look_at_from_position(Vector3(0, 1.6, -13.5), Vector3(0, 1.32, 0))
	cam.make_current()
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
