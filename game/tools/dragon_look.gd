extends Node3D
## Dragon seen from exactly where the phone was for each photo in photos/dragon, to lay beside the real toy. Needs a window:
## Godot --path game --resolution 900x1200 res://tools/dragon_look.tscn -- <folder>

## photo: [where the phone was, its right, its up, its back] (worked out from matching points on toy and photo)
const VIEWS := {
	"1_front": [Vector3(-0.0957, 0.8317, -1.1882), Vector3(-0.9950, 0.0013, 0.0998), Vector3(0.0219, 0.9783, 0.2060), Vector3(-0.0974, 0.2071, -0.9734)],
	"2_corner": [Vector3(1.0414, 1.0835, -0.3719), Vector3(-0.3069, -0.0731, -0.9489), Vector3(-0.3330, 0.9423, 0.0351), Vector3(0.8916, 0.3268, -0.3135)],
	"3_side": [Vector3(-1.1960, 0.7902, -0.0362), Vector3(-0.0344, -0.0389, 0.9986), Vector3(0.1027, 0.9938, 0.0423), Vector3(-0.9941, 0.1040, -0.0302)],
	"4_back": [Vector3(0.1167, 1.2133, 1.1803), Vector3(0.9723, 0.1072, -0.2078), Vector3(-0.1969, 0.8545, -0.4806), Vector3(0.1261, 0.5082, 0.8519)],
	"close_face": [Vector3(-0.42, 1.0, -0.72), Vector3(0, 0.82, -0.16)],
	"close_back": [Vector3(0.45, 1.0, 0.55), Vector3(0, 0.66, 0)],
	"close_body": [Vector3(0.35, 0.5, -0.85), Vector3(0, 0.33, 0)],
}


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.17, 0.25, 0.34)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.environment.ambient_light_energy = 0.45
	add_child(env)
	var sun := DirectionalLight3D.new()  # the bedroom's ceiling lamp
	sun.rotation = Vector3(-1.2, 0.5, 0)
	sun.light_color = Color(1.0, 0.95, 0.87)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	add_child(sun)
	var bed := MeshInstance3D.new()
	bed.mesh = PlaneMesh.new()
	bed.mesh.size = Vector2(6, 6)
	bed.material_override = Plush.fabric(Color(0.74, 0.7, 0.64))
	add_child(bed)
	add_child(Plush.make_simple(load("res://scripts/toy.gd").KITS["dragon"]["spec"]))
	var cam := Camera3D.new()
	cam.fov = 67.3
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	await get_tree().create_timer(0.6).timeout
	for v in VIEWS:
		var c: Array = VIEWS[v]
		if c.size() == 4:
			cam.global_transform = Transform3D(Basis(c[1], c[2], c[3]), c[0])
		else:
			cam.look_at_from_position(c[0], c[1])
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], v])
	get_tree().quit()
