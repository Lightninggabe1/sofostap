extends Node3D
## The toys' own weapons by themselves, side on and close up. Needs a window:
## Godot --path game --resolution 1400x700 res://tools/sheepy_arms_look.tscn -- <folder> [weapon ...]


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.13, 0.15, 0.21)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	for r in [[Vector3(-0.8, PI + 0.6, 0), 0.9], [Vector3(-0.6, -0.5, 0), 0.4], [Vector3(-0.5, 1.2, 0), 0.9]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = r[0]
		sun.light_energy = r[1]
		add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 25.0
	add_child(cam)
	cam.make_current()
	for look in Arsenal.LOOKS + ["scanner", "longline_pack"]:
		if OS.get_cmdline_user_args().size() > 1 and not look in OS.get_cmdline_user_args().slice(1):
			continue
		var w := Arsenal.build(look)
		add_child(w)
		var span: float = {"eventide": 1.8, "silverwake": 1.25, "duskhammer": 0.62, "nightpiercer": 1.15, "witness": 0.62, "verdict": 1.45, "slipstream": 1.0, "longline": 1.1, "scanner": 0.5, "longline_pack": 0.6}[look]
		var mid: float = {"eventide": 0.38, "silverwake": 0.35, "duskhammer": 0.15, "nightpiercer": 0.17, "witness": 0.14, "verdict": 0.33, "slipstream": 0.22, "longline": 0.2, "scanner": 0.02, "longline_pack": 0.0}[look]
		for shot in ["side", "close", "charged"]:
			var c := Vector3(0, 0.03, -mid)
			var d := span * 1.25
			var way := Vector3(1, 0, 0)
			if shot == "close":
				c = Vector3(0, 0.03, -{"eventide": 0.22, "silverwake": 0.06, "duskhammer": 0.14, "nightpiercer": 0.16, "witness": 0.10, "verdict": 0.15, "slipstream": 0.1, "longline": 0.0, "scanner": 0.0, "longline_pack": 0.0}[look])
				d = 1.25 if look == "eventide" else 0.9
				way = Vector3(0.85, 0.35, -0.4).normalized()
			if shot == "charged":
				w.want = 1.0
				way = Vector3(0.75, 0.35, -0.6).normalized()
			cam.look_at_from_position(c + way * d, c, Vector3.UP)
			for i in (30 if shot == "charged" else 5):
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/arm_%s_%s.png" % [OS.get_cmdline_user_args()[0], look, shot])
		w.free()
	get_tree().quit()
