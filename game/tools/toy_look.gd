extends Node3D
## A toy posed as it lies in its photos, from the same sides, to lay beside them. Needs a window:
## Godot --path game --resolution 900x1200 res://tools/toy_look.tscn -- <folder> <rig script name> [view ...]

const VIEWS := {  # where from, looking at, field of view, arms out sideways
	"front": [Vector3(0, 0.55, -2.6), Vector3(0, 0.5, 0), 26.0, 1.15],
	"back": [Vector3(0, 0.75, 2.6), Vector3(0, 0.5, 0), 26.0, 1.0],
	"side_a": [Vector3(-2.6, 0.62, -0.35), Vector3(0, 0.5, 0), 26.0, 0.25],
	"side_b": [Vector3(2.6, 0.62, -0.35), Vector3(0, 0.5, 0), 26.0, 0.25],
	"stand": [Vector3(1.0, 0.95, -2.3), Vector3(0, 0.48, 0), 27.0, 0.35],
	"face": [Vector3(0.35, 0.85, -1.35), Vector3(0, 0.74, 0), 27.0, 0.35],
	"sole": [Vector3(0.0, -2.4, -0.45), Vector3(0, 0.2, 0), 22.0, 0.35],
	"under": [Vector3(0.5, -1.2, -1.6), Vector3(0, 0.3, 0), 30.0, 0.35],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.59, 0.54)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	for r in [[Vector3(-0.95, PI + 0.5, 0), 0.85, true], [Vector3(-0.8, -0.4, 0), 0.45, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = r[0]
		sun.light_energy = r[1]
		sun.light_color = Color(1.0, 0.97, 0.92)
		sun.shadow_enabled = r[2]
		sun.shadow_blur = 2.0
		add_child(sun)
	var toy: Node3D = load("res://scripts/%s.gd" % args[1]).build()
	add_child(toy)
	var arms: Array = toy.get_meta("arms")
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	await get_tree().create_timer(0.4).timeout
	for v in VIEWS:
		if args.size() > 2 and not v in args.slice(2):
			continue
		var c: Array = VIEWS[v]
		arms[0].rotation.z = -c[3]
		arms[1].rotation.z = c[3]
		cam.fov = c[2]
		cam.look_at_from_position(c[0], c[1], Vector3.FORWARD if v == "sole" else Vector3.UP)
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], v])
	get_tree().quit()
