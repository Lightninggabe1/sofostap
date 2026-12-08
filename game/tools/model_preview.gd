extends SceneTree
## Renders a model from four angles in soft beach lighting and saves one image.
## godot --path game -s tools/model_preview.gd -- res://models/x.glb out.png [raw]
## "raw" shows the model as exported; otherwise the plush fixes are applied.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var path: String = a[0]
	var out: String = a[1]
	var raw := a.size() > 2 and a[2] == "raw"
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.86, 0.72, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.9, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.85, 0.7)
	sun.light_energy = 1.3
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-3, 4, 4), Vector3.ZERO)
	var model: Node3D = load(path).instantiate()
	world.add_child(model)
	if not raw:
		ToyModel.plushify(model, a[3] if a.size() > 3 else "fleece")
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 35
	var shots: Array[Image] = []
	for yaw in [0.0, 90.0, 180.0, 270.0]:
		model.rotation_degrees.y = yaw
		cam.look_at_from_position(Vector3(0, 0.3, 2.6), Vector3(0, 0.0, 0))
		for i in 4:
			await process_frame
		shots.append(root.get_texture().get_image())
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var sheet := Image.create(w * 4, h, false, shots[0].get_format())
	for i in 4:
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	sheet.resize(w * 2, h / 2)
	sheet.save_png(out)
	quit()
