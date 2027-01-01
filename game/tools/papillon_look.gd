extends Node3D
## The Papillon prototypes: Godot --path game --resolution 1600x900 res://tools/papillon_look.tscn -- out.png style|all [yaw] [height]
const Booth := preload("res://scripts/portraits.gd")
const Toys := preload("res://scripts/toy.gd")
var frames := 0
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.20, 0.21, 0.23)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	for l in [[Vector3(-0.9, 0.7, 0), 1.5, Color(1.0, 0.94, 0.85)], [Vector3(-0.35, -2.4, 0), 0.6, Color(0.65, 0.78, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = l[0] + Vector3(0, PI, 0)
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = l[1] > 1.0
		add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(200, 200)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.15, 0.155, 0.16)
	gm.roughness = 0.9
	gm.metallic_specular = 0.15
	ground.material_override = gm
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	var yaw := float(a[2]) if a.size() > 2 else 0.75
	var up := float(a[3]) if a.size() > 3 else 2.2
	var far := {"blade": 11.0, "trio": 14.5, "monolith": 17.5, "all": 33.0}[a[1]] as float
	if a[1] == "all":
		for v in [["blade", 6.4], ["trio", 1.3], ["monolith", -5.2]]:
			var n := Papillon.make(v[0])
			add_child(n)
			n.position.x = v[1]
	else:
		add_child(Papillon.make(a[1]))
	cam.look_at_from_position(Vector3(-sin(yaw) * far, up, -cos(yaw) * far), Vector3(0, 1.1 if a[1] == "blade" else 1.5, 0))
	var near := 1.0 if absf(yaw) < 1.57 else -1.0
	var wide := 2.9 if a[1] == "monolith" else 1.75
	_toy("sheepy", Vector3(-wide if yaw > 0.0 else wide, 0, -2.2 * near))
	_toy("william", Vector3(-wide - 0.6 if yaw > 0.0 else wide + 0.6, 0, -1.1 * near))
func _toy(id: String, at: Vector3) -> void:
	var who: Node3D = Booth.make(Toys.KITS[id])
	add_child(who)
	who.position = at
func _process(_d: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		get_tree().quit()
