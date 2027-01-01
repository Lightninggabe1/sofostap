extends Node3D
## Brumbo on his own, with a text box to type his name. Typing changes the name shown above him here only;
## the name the game uses is NAME in models_src/brumbo.py (change it there, then rerun that script).
## Needs a window for a screenshot: Godot --path game --rendering-method gl_compatibility --resolution 900x1000 res://tools/brumbo_look.tscn -- <out.png>

var frames := 0
var out := "user://brumbo.png"
var name_label: Label3D
var name_edit: LineEdit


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
	cam.position = Vector3(0, 1.8, -6.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.6, 0), Vector3.UP)
	cam.current = true

	var brumbo: Node3D = load("res://models/brumbo.glb").instantiate()
	add_child(brumbo)
	# the model carries its colours per vertex: paint them, not a flat white
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	for m in brumbo.find_children("*", "MeshInstance3D", true, false):
		for s in range((m as MeshInstance3D).mesh.get_surface_count()):
			(m as MeshInstance3D).set_surface_override_material(s, paint)

	name_label = Label3D.new()
	name_label.text = "Brumbo"
	name_label.font_size = 96
	name_label.pixel_size = 0.005
	name_label.position = Vector3(0, 3.3, 0)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	add_child(name_label)

	var ui := CanvasLayer.new()
	add_child(ui)
	name_edit = LineEdit.new()
	name_edit.text = "Brumbo"
	name_edit.placeholder_text = "Type his name"
	name_edit.position = Vector2(20, 20)
	name_edit.custom_minimum_size = Vector2(320, 44)
	name_edit.text_changed.connect(_on_name_changed)
	ui.add_child(name_edit)


func _on_name_changed(new_text: String) -> void:
	name_label.text = new_text


func _process(_delta: float) -> void:
	frames += 1
	if frames == 30:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		get_tree().quit()
