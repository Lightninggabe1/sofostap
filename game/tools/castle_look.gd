extends Node
## Pictures of the two castles. godot res://tools/castle_look.tscn -- <folder>, with SOFO_LEVEL=glenwood or quincer.
const VIEWS := {
	"glenwood": [["approach", Vector3(0, 3, -104), Vector3(0, 7, -160)], ["air", Vector3(52, 42, -96), Vector3(0, 2, -160)], ["court", Vector3(0, 2.2, -143), Vector3(0, 4, -166)], ["far", Vector3(10, 16, -10), Vector3(0, 8, -160)]],
	"quincer": [["approach", Vector3(0, 3, -66), Vector3(0, 6, -20)], ["air", Vector3(46, 40, -56), Vector3(0, 2, 2)], ["court", Vector3(0, 2.4, -15), Vector3(0, 3, 14)], ["far", Vector3(-20, 18, -130), Vector3(0, 8, 0)]],
}
var i := -1
var wait := 200
var main: Node
var cam := Camera3D.new()
var out := ""


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	cam.fov = 62
	cam.far = 600
	add_child(cam)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_d: float) -> void:
	wait -= 1
	if i >= 0:
		cam.make_current()
	if wait > 0:
		return
	var views: Array = VIEWS[OS.get_environment("SOFO_LEVEL")]
	if i >= 0:
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, OS.get_environment("SOFO_LEVEL"), views[i][0]])
	i += 1
	if i >= views.size():
		get_tree().quit()
		return
	get_tree().paused = true
	for l in main.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	cam.look_at_from_position(views[i][1], views[i][2])
	wait = 12
