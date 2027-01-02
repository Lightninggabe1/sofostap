extends Node
## One picture of the map panel, or another page of it (SOFO_TAB=bag). godot res://tools/map_look.tscn -- <folder>   SOFO_LEVEL=glenwood
func _ready() -> void:
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	while main.mission == null or main.mission.panel == null:
		await get_tree().process_frame
	for i in 200:
		await get_tree().process_frame
	main.mission.open_panel(OS.get_environment("SOFO_TAB") if OS.has_environment("SOFO_TAB") else "travel")
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/map.png")
	get_tree().quit()
