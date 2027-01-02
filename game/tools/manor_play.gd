extends Node
## Glenwood castle as you play it: the real camera, the buttons, the beds. godot res://tools/manor_play.tscn -- <folder>   SOFO_LEVEL=glenwood
var main: Node
var folder := ""


func _shot(n: String) -> void:
	var p = main.player
	var vis := []
	var q: Node = p
	while q != null and q is Node3D:
		vis.append("%s:%s" % [q.name, q.visible])
		q = q.get_parent()
	print("SHOT ", n, " player ", p.global_position.snappedf(0.1), " cam ", main.camera_rig.cam.global_position.snappedf(0.1), " ", vis, " body ", p.body.visible if p.body else null, " layers ", main.camera_rig.cam.cull_mask, " kind ", main.mission.games.kind, " linked ", main.mission.castle.beds.linked() if main.mission.castle else -1)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/p_%s.png" % [folder, n])


func _ready() -> void:
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	folder = OS.get_cmdline_user_args()[0]
	for i in 30:
		await get_tree().process_frame
	var ch = main.mission
	ch.day.running = false
	ch.day.clock = float(OS.get_environment("SOFO_CLOCK")) if OS.has_environment("SOFO_CLOCK") else 0.45
	var n := OS.get_environment("SOFO_NAME")
	await ch.travel_to(ch.DOOR + Vector3(0, 0.1, 5.0), 0.0) if "DOOR" in ch else ch.travel_to(Vector3(0, 1.6, -190.0), 0.0)
	await get_tree().create_timer(0.6).timeout
	await _shot(n + "door")
	await ch.enter_castle()
	await get_tree().create_timer(3.4).timeout
	await _shot(n + "moon")
	for q in [["lounge", 29.0, 55.0, 0.0, 0.0], ["canteen", 66.0, 80.0, 0.0, 0.0], ["upstairs", 0.0, 72.0, 9.1, PI], ["club", 0.0, 139.5, 25.1, 0.0]]:
		await ch.travel_to(Manor.at(q[1], q[2], q[3] + 0.1), q[4])
		if q[0] == "club":
			ch.castle.open_club(true)
		await get_tree().create_timer(1.0).timeout
		await _shot(n + q[0])
	await ch.travel_to(Manor.O + Manor.BEDS + Vector3(2, 0.1, 13.0), 0.0)
	await get_tree().create_timer(2.5).timeout
	await _shot(n + "beds")
	ch.games.start_beds()
	var b = ch.castle.beds
	b.auto = Vector2(0.45, -1.0)
	await get_tree().create_timer(3.0).timeout
	await _shot(n + "ride1")
	b.press("call")
	await get_tree().create_timer(4.0).timeout
	await _shot(n + "ride2")
	get_tree().quit()
