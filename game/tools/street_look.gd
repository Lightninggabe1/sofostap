extends Node3D
## The street set close up: Godot --path game --resolution 1800x1000 res://tools/street_look.tscn -- out.png
var frames := 0
func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.46, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, PI - 0.6, 0)
	add_child(sun)
	var row := [["saloon", Vector3(-3.4, 0, -5), 0.7, Color(0.33, 0.05, 0.06)], ["saloon", Vector3(0.6, 0, -5), 2.5, Color(0.07, 0.11, 0.24)], ["van", Vector3(5.0, 0, -4.2), 2.2, Color.WHITE], ["lamp", Vector3(-6.4, 0, -4), 0.9, Color.WHITE],
		["shop_window", Vector3(-5.9, 0, 2), 0.0, Color.WHITE], ["shop_shut", Vector3(0, 0, 2), 0.0, Color.WHITE], ["townhouse", Vector3(5.9, 0, 2), 0.0, Color.WHITE]]
	for r in row:
		var m := Street.stand(self, r[0], r[3])
		m.position = r[1]
		m.rotation.y = r[2]
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	if OS.get_cmdline_user_args().size() > 1:
		cam.look_at_from_position(Vector3(-1.5, 1.7, -11.5), Vector3(0.6, 0.8, -4))
	else:
		cam.look_at_from_position(Vector3(0.3, 3.4, -17.5), Vector3(0.2, 1.9, 0))
func _process(_d: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		get_tree().quit()
