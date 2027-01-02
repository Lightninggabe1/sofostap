extends Node
## A picture of any level's screen after a few seconds. SOFO_LEVEL=... godot res://tools/words_look.tscn -- <file.png> [seconds] [panel tab]
var t := 0.0
var main: Node
var opened := false
func _ready() -> void:
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	process_mode = Node.PROCESS_MODE_ALWAYS
func _process(d: float) -> void:
	t += minf(d, 0.05)
	var a := OS.get_cmdline_user_args()
	var end := float(a[1]) if a.size() > 1 else 6.0
	if a.size() > 2 and not opened and t > end - 1.5:
		opened = true
		var lv = main.get("mission")
		if lv and lv.has_method("open_panel"): lv.open_panel(a[2])
	if t > end:
		get_viewport().get_texture().get_image().save_png(a[0])
		get_tree().quit()
