extends Node3D
## Pieces of the bank close up: Godot --path game res://tools/bank_look.tscn -- out.png id id id ... (each is scaled to fill its square)
var frames := 0
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a.slice(1)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.20, 0.21, 0.23)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.66, 0.6, 0.54)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, PI - 0.7, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var cols := ceili(sqrt(ids.size() * 1.5))
	var rows := ceili(float(ids.size()) / cols)
	for i in ids.size():
		var hold := Node3D.new()
		add_child(hold)
		var m := Bank.stand(hold, ids[i])
		var b := m.mesh.get_aabb()
		var s := 0.86 / maxf(maxf(b.size.x, b.size.z) * 0.95, b.size.y)
		m.position = -b.get_center()
		hold.scale = Vector3.ONE * s
		hold.rotation = Vector3(0, 0.55, 0)
		hold.position = Vector3(-(i % cols - (cols - 1) * 0.5) * 1.12, -(i / cols - (rows - 1) * 0.5) * 1.0, 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 1.02
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.2, -9), Vector3.ZERO)
func _process(_d: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		get_tree().quit()
