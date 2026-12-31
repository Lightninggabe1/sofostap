extends Node3D
## Sheepy holding each of his four weapons, standing and aiming or swinging. Needs a window:
## Godot --path game --resolution 1000x1000 res://tools/sheepy_arms_look.tscn -- <folder>


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.17, 0.2, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	for r in [[Vector3(-0.8, PI + 0.6, 0), 0.8], [Vector3(-0.6, -0.5, 0), 0.4]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = r[0]
		sun.light_energy = r[1]
		add_child(sun)
	var G := preload("res://scripts/gadgets.gd")
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.make_current()
	var toy: Node3D = load("res://scripts/lambkin.gd").build()
	add_child(toy)
	var arms: Array = toy.get_meta("arms")
	for look in ["moonthreads", "seamripper", "thimble", "triplestitch"]:
		G.dress_weapon(arms, look, 1.0)
		var gun: bool = G.LOOKS[look].size() > 3
		for pose in ["rest", "use"]:
			arms[0].rotation = Vector3(0, 0, -0.35)
			arms[1].rotation = Vector3(0, 0, 0.35)
			if gun:
				arms[1].rotation = Vector3(1.57 if pose == "use" else 0.95, 0, 0.0)
				if look == "triplestitch":
					arms[0].rotation = Vector3(1.5 if pose == "use" else 1.1, 0, 0.5)
			elif pose == "use":
				arms[1].rotation = Vector3(1.0, 0, 0.3)
				arms[0].rotation = Vector3(1.0, 0, -0.3)
			cam.look_at_from_position(Vector3(1.9, 1.15, -2.3) if pose == "rest" else Vector3(2.7, 0.9, -1.0), Vector3(0, 0.55, -0.25))
			for i in 6:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/arm_%s_%s.png" % [OS.get_cmdline_user_args()[0], look, pose])
	get_tree().quit()
