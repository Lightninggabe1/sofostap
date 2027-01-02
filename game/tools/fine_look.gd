extends Node
## Close pictures of the fine furniture. godot res://tools/fine_look.tscn -- <folder>
func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.27, 0.25)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.85, 0.8)
	env.environment.ambient_light_energy = 0.45
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	for id in ["chaise", "wingback", "secretary_desk", "hourglass", "crystal_chandelier", "tiered_chandelier"]:
		var n := Node3D.new()
		add_child(n)
		for part in ["", "_g"]:
			if id + part in Fine.PIECES:
				var mi := MeshInstance3D.new()
				mi.mesh = Fine.mesh(id + part)
				mi.material_override = Fine.glass() if part != "" else Fine.material()
				n.add_child(mi)
		var bb := Fine.mesh(id).get_aabb()
		var c := bb.get_center()
		cam.position = c + Vector3(-0.55, 0.28 if id.find("chand") < 0 else -0.3, -1.0).normalized() * bb.size.length() * 1.75
		cam.look_at(c)
		cam.make_current()
		for k in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f_%s.png" % [OS.get_cmdline_user_args()[0], id])
		n.free()
	get_tree().quit()
