extends SceneTree
## Line-up render of the four trooper ranks. Needs a window:
## Godot --path game --rendering-method gl_compatibility -s res://tools/creature_preview.gd -- <out.png> [yaw]

var frames := 0
var out := "user://creatures.png"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var yaw := float(args[1]) if args.size() > 1 else 0.5
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.17, 0.25)
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.85)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.2
	world.add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor.mesh = pm
	floor.material_override = Perf.mat(Color(0.35, 0.32, 0.4))
	world.add_child(floor)
	for r in 4:
		var g := Plush.make_guard(r)
		g.position = Vector3((r - 1.5) * 0.85, 0, 0)
		g.rotation.y = yaw
		world.add_child(g)
	var cam := Camera3D.new()
	cam.fov = 40
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, -3.4), Vector3(0, 0.55, 0))


func _process(_d: float) -> bool:
	frames += 1
	if frames == 20:
		root.get_viewport().get_texture().get_image().save_png(out)
		return true
	return false
