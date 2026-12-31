extends Node3D
## Sheepy posed as he lies in the photos (photos/sheepy), from the same sides, to lay beside them. Needs a window:
## Godot --path game --resolution 900x1200 res://tools/sheepy_look.tscn -- <folder>

const VIEWS := {  # where from, looking at, field of view, arms out sideways
	"front": [Vector3(0, 0.62, -2.6), Vector3(0, 0.5, 0), 25.0, 1.55],
	"back": [Vector3(0, 0.62, 2.6), Vector3(0, 0.5, 0), 25.0, 1.55],
	"side_a": [Vector3(2.5, 0.75, -0.25), Vector3(0, 0.5, 0), 27.0, 0.25],
	"side_b": [Vector3(-2.5, 0.75, -0.25), Vector3(0, 0.5, 0), 27.0, 0.25],
	"stand": [Vector3(1.0, 0.95, -2.3), Vector3(0, 0.48, 0), 27.0, 0.35],
	"face": [Vector3(0.35, 0.9, -1.35), Vector3(0, 0.76, 0), 27.0, 0.35],
}


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.17, 0.25, 0.34)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun := DirectionalLight3D.new()  # the ceiling lamp
	sun.rotation = Vector3(-0.95, PI + 0.5, 0)
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.8, -0.4, 0)
	fill.light_energy = 0.45
	add_child(fill)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(6, 6)
	floor_.material_override = Plush.fabric(Color(0.36, 0.24, 0.15))
	add_child(floor_)
	var toy: Node3D = load("res://scripts/lambkin.gd").build()
	add_child(toy)
	var arms: Array = toy.get_meta("arms")
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	await get_tree().create_timer(0.5).timeout
	for v in VIEWS:
		var c: Array = VIEWS[v]
		arms[0].rotation.z = -c[3]
		arms[1].rotation.z = c[3]
		cam.fov = c[2]
		cam.look_at_from_position(c[0], c[1])
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], v])
	get_tree().quit()
