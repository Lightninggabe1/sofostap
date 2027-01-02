extends Node3D
## Snorlax from every side in one picture, and his face close up. Needs a window:
## Godot --path game --rendering-method mobile --resolution 1800x1100 res://tools/snorlax_look.tscn -- <out.png>

var frames := 0
var out := "user://snorlax_look.png"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.31, 0.33)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.78, 0.82, 0.92)
	env.environment.ambient_light_energy = 0.45
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	for l in [[Vector3(-0.75, 0.65, 0), 1.5, Color(1.0, 0.95, 0.88)], [Vector3(-0.35, -2.3, 0), 0.7, Color(0.75, 0.84, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = l[1] > 1.0
		add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.3
	cam.position = Vector3(0, 1.75, 8)
	add_child(cam)
	cam.current = true
	var kit: Dictionary = load("res://scripts/toy.gd").KITS["snorlax"]
	# [across, up, turn, size, arms]
	for p in [[-2.55, 2.0, PI - 0.45, 1.0, 0.0], [-0.95, 2.0, PI * 0.5, 1.0, 0.0], [0.65, 2.0, 0.35, 1.0, 0.0], [2.45, 2.0, PI - 0.2, 1.0, 1.0],
			[-1.75, -0.95, PI - 0.1, 1.55, 0.0], [1.6, -1.55, PI - 0.5, 2.0, 0.0]]:
		var fig: Node3D = load("res://scripts/portraits.gd").make(kit)
		fig.position = Vector3(p[0], p[1], 0)
		fig.scale = Vector3.ONE * p[3]
		add_child(fig)
		var mdl: Node3D = fig.get_child(0)
		mdl.rotation.y = p[2]
		if p[4] > 0.0:
			var arms: Array = mdl.get_meta("arms")
			(arms[0] as Node3D).rotation = Vector3(1.6, 0, -0.15)
			(arms[1] as Node3D).rotation = Vector3(-2.6, 0, 0.3)


func _process(_delta: float) -> void:
	frames += 1
	if frames == 30:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		get_tree().quit()
