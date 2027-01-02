extends Node
## Pictures of rooms inside Glenwood castle. godot res://tools/manor_look.tscn -- <folder> room[,x,y,h,yaw,pitch] ...   SOFO_LEVEL=glenwood
var main: Node


func _ready() -> void:
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	for i in 40:
		await get_tree().process_frame
	var ch = main.mission
	ch.day.running = false
	ch.day.clock = float(OS.get_environment("SOFO_CLOCK")) if OS.has_environment("SOFO_CLOCK") else 0.45
	var t0 := Time.get_ticks_msec()
	await ch.travel_to(Manor.O + Manor.ENTRY, 0.0)
	print("BUILT in ", Time.get_ticks_msec() - t0, " ms")
	ch.castle.hold = true
	for l in main.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	var cam := Camera3D.new()
	cam.fov = 68
	cam.far = 400
	add_child(cam)
	for a in args.slice(1):
		var q: PackedStringArray = a.split(",")
		var v: Array = Manor.ROOMS[q[0]]
		var c := Manor.at((v[1] + v[3]) * 0.5, (v[2] + v[4]) * 0.5, v[5])
		var x := float(q[1]) if q.size() > 1 else 0.0
		var y: float = float(q[2]) if q.size() > 2 else -(v[4] - v[2]) * 0.5 + 1.2
		var h := float(q[3]) if q.size() > 3 else 2.3
		cam.global_position = c + Vector3(x, h, -y)
		cam.rotation = Vector3(deg_to_rad(float(q[5]) if q.size() > 5 else -2.0), deg_to_rad(float(q[4]) if q.size() > 4 else 0.0), 0)
		main.player.global_position = cam.global_position - Vector3(0, h - 0.1, 0) + cam.global_basis.z * 0.3
		main.player.visible = false
		cam.make_current()
		for k in 8:
			main.camera_rig.cam.global_position = cam.global_position
			ch.castle.look_from(cam.global_position)
			await get_tree().process_frame
			ch.castle.look_from(cam.global_position)
		await RenderingServer.frame_post_draw
		if OS.has_environment("SOFO_TIME"):  # how long the graphics chip takes over this view
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			get_viewport().scaling_3d_scale = 2.0
			get_viewport().msaa_3d = Viewport.MSAA_4X
			for k in 20:
				await RenderingServer.frame_post_draw
			var f0 := Time.get_ticks_usec()
			for k in 150:
				ch.castle.look_from(cam.global_position)
				await RenderingServer.frame_post_draw
			print("TIME ", a, " frame %.2f ms" % ((Time.get_ticks_usec() - f0) / 150000.0))
		get_viewport().get_texture().get_image().save_png("%s/m_%s.png" % [args[0], a.replace(",", "_")])
		print(a, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " rooms ", ch.castle._seen.size())
	get_tree().quit()
