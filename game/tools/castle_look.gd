extends Node
## Pictures of the two castles. godot res://tools/castle_look.tscn -- <folder>, with SOFO_LEVEL=glenwood or quincer.
const VIEWS := {
	"glenwood": [["road", Vector3(3, 2.2, -100), Vector3(0, 16, -190)], ["air", Vector3(120, 75, -70), Vector3(0, 10, -215)], ["court", Vector3(2, 2.2, -172), Vector3(0, 14, -200)], ["ward", Vector3(58, 4, -160), Vector3(-10, 22, -215)], ["north", Vector3(-60, 14, -375), Vector3(0, 24, -290)], ["gate", Vector3(-12, 7.8, -152.5), Vector3(4, 6.5, -151)]],
	"grounds": [["terrace", Vector3(44, 3, -299), Vector3(24, 1, -345)], ["air", Vector3(-70, 45, -392), Vector3(0, 2, -320)], ["pool", Vector3(4, 2.4, -322), Vector3(0, 3, -345)], ["beds", Vector3(-30.5, 3.2, -318), Vector3(-34, 0.5, -336)], ["glass", Vector3(42.5, 2.2, -323), Vector3(38, 1.4, -345)], ["lake", Vector3(-3, 2.2, -368), Vector3(4, 12, -300)], ["jetty", Vector3(2, 3.2, -352), Vector3(0, 0.5, -380)], ["house", Vector3(8, 3, -318), Vector3(40, 4, -342)]],
	"quincer": [["road", Vector3(2, 2.2, -62), Vector3(0, 20, 10)], ["far", Vector3(-30, 22, -130), Vector3(0, 24, 30)], ["court", Vector3(1.5, 2.4, -15), Vector3(0, 7, 20)], ["air", Vector3(75, 60, -75), Vector3(0, 12, 30)], ["back", Vector3(9, 2.4, 8), Vector3(-6, 6, -20)], ["town", Vector3(-46, 2.4, -24), Vector3(-30, 18, 60)]],
}
var i := -1
var wait := 90
var main: Node
var cam := Camera3D.new()
var out := ""


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	cam.fov = 62
	cam.far = 900
	add_child(cam)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_d: float) -> void:
	wait -= 1
	if i >= 0:
		cam.make_current()
	if wait > 0:
		return
	var views: Array = VIEWS[OS.get_environment("SOFO_VIEWS") if OS.has_environment("SOFO_VIEWS") else OS.get_environment("SOFO_LEVEL")]
	if i >= 0:
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, OS.get_environment("SOFO_LEVEL"), views[i][0]])
	i += 1
	if i >= views.size():
		get_tree().quit()
		return
	if OS.has_environment("SOFO_CLOCK") and "day" in main.mission:
		main.mission.day.clock = float(OS.get_environment("SOFO_CLOCK"))
		main.mission.day.apply()
	get_tree().paused = true
	for l in main.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	cam.look_at_from_position(views[i][1], views[i][2])
	wait = 4
	wait = 12
