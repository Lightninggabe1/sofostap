extends Node3D
## One of Hallow Harbour's models, from four sides. Needs a window:
## Godot --path game --always-on-top --rendering-method mobile --resolution 1600x1000 res://tools/harbour_look.tscn -- <out.png> <model> <distance> [<height> [<tilt>]]

var frames := 0


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var a := OS.get_cmdline_user_args()
	var far := float(a[2])
	var y := float(a[3]) if a.size() > 3 else 0.0
	var tilt := float(a[4]) if a.size() > 4 else 0.35
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.42, 0.44, 0.48)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.78, 0.82, 0.92)
	e.environment.ambient_light_energy = 0.5
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.3
	add_child(sun)
	Harbour10.stand(self, a[1], Vector3.ZERO, 0.0, false).set_instance_shader_parameter("lamps", Vector4.ONE)
	var grid := GridContainer.new()
	grid.columns = 2
	add_child(grid)
	for k in 4:
		var c := SubViewportContainer.new()
		var v := SubViewport.new()
		v.size = Vector2i(798, 498)
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		c.add_child(v)
		grid.add_child(c)
		var cam := Camera3D.new()
		cam.fov = 40
		cam.far = 900
		v.add_child(cam)
		var yaw: float = [PI + 0.5, 0.55, PI * 0.5, PI][k]
		cam.look_at_from_position(Vector3(0, y, 0) + Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt)) * far, Vector3(0, y, 0), Vector3.UP)


func _process(_d: float) -> void:
	frames += 1
	if frames == 15:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		get_tree().quit()
