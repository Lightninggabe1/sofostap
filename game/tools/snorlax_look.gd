extends Node3D
## Snorlax on his own, four ways in one picture: front, side, arms raised and arms forward. Built through
## Portraits.make(KITS["snorlax"]), the same path the booth and the title screen use.
## Godot --path game --rendering-method gl_compatibility --resolution 1600x900 res://tools/snorlax_look.tscn -- <out.png>

var frames := 0
var out := "user://snorlax_look.png"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0, 1.1, 9.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0.9, 0), Vector3.UP)
	cam.current = true

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.45, 0.5, 0.45)
	floor_mesh.material_override = floor_mat
	add_child(floor_mesh)

	var kit: Dictionary = load("res://scripts/toy.gd").KITS["snorlax"]
	var poses := [
		["front", PI, Vector3.ZERO, Vector3.ZERO],
		["side", PI * 0.5, Vector3.ZERO, Vector3.ZERO],
		["arms up", PI, Vector3(-2.6, 0, -0.3), Vector3(-2.6, 0, 0.3)],
		["arms forward", PI, Vector3(1.6, 0, -0.15), Vector3(1.6, 0, 0.15)],
	]
	for i in poses.size():
		var pose: Array = poses[i]
		var fig: Node3D = load("res://scripts/portraits.gd").make(kit)
		fig.position = Vector3(-3.9 + i * 2.6, 0, 0)
		add_child(fig)
		var mdl: Node3D = fig.get_child(0)
		mdl.rotation.y = pose[1]
		var arms: Array = mdl.get_meta("arms")
		(arms[0] as Node3D).rotation = pose[2]
		(arms[1] as Node3D).rotation = pose[3]
		var label := Label3D.new()
		label.text = pose[0]
		label.font_size = 64
		label.pixel_size = 0.006
		label.position = Vector3(fig.position.x, 2.0, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.1, 0.1, 0.1)
		add_child(label)


func _process(_delta: float) -> void:
	frames += 1
	if frames == 30:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		get_tree().quit()
