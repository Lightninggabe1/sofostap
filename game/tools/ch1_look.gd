extends Node3D
## Chapter 1 room by room: SOFO_LEVEL=mission SOFO_LITE=1 Godot --path game res://tools/ch1_look.tscn -- <folder> [only these names]
## Nobody moves: the chapter is paused and one camera goes round.

const VIEWS := [
	["square", "city", Vector3(-9, 2.2, -84), Vector3(1, 2.4, -98)], ["fountain", "city", Vector3(-4.5, 2.0, -89.5), Vector3(0, 1.9, -96)],
	["house", "city", Vector3(-5, 1.8, -108), Vector3(1, 4.2, -127)], ["stall", "city", Vector3(-14, 1.8, -101), Vector3(-22, 1.2, -109)],
	["tunnel", "tunnel", Vector3(0.9, 1.7, -32.5), Vector3(-0.3, 1.2, -20)], ["chamber", "tunnel", Vector3(5.6, 2.0, -8), Vector3(-1.5, 0.9, -19)],
	["platform", "tunnel", Vector3(-3.2, 1.9, -25), Vector3(1.6, 2.1, -8)], ["store", "tunnel", Vector3(3.0, 1.7, -19.5), Vector3(7.5, 1.4, -16.5)], ["passage", "tunnel", Vector3(-0.8, 1.8, -5), Vector3(0.5, 1.7, 9)],
	["hall", "tunnel", Vector3(-9, 2.2, 15), Vector3(2, 2.6, 30)], ["glass", "tunnel", Vector3(-9.6, 3.0, 16.4), Vector3(-7, 2.9, 24)],
	["admin", "admin", Vector3(-8.5, 1.9, 9), Vector3(0, 0.9, -4)], ["desk", "admin", Vector3(-3.4, 1.7, -0.2), Vector3(-5.6, 0.8, -2.2)], ["comms", "admin", Vector3(-13, 1.8, -6), Vector3(-18, 1.1, -12)], ["safe", "admin", Vector3(13.4, 1.7, -5), Vector3(17.6, 0.9, -11)],
	["balcony", "admin", Vector3(-15, 2.0, 15.5), Vector3(-19, 1.5, 27)], ["meeting", "meeting", Vector3(5, 2.2, -4.2), Vector3(13, 0.9, -9.5)], ["briefing", "meeting", Vector3(-9, 2.0, 4.4), Vector3(-15, 0.8, 10)],
	["lab", "lab", Vector3(-1.2, 1.9, 9), Vector3(-9, 0.8, -3)], ["bench", "lab", Vector3(-2.0, 1.8, 3.2), Vector3(-5.2, 1.0, 1.0)], ["vault", "lab", Vector3(3.2, 1.8, -5), Vector3(8, 1.6, -8)], ["powder", "lab", Vector3(9.3, 1.9, -5), Vector3(14, 0.7, -10.5)],
	["vault_in", "lab", Vector3(8.6, 1.9, -8.2), Vector3(15, 1.3, -7.6)], ["vault_back", "lab", Vector3(17.2, 2.0, -10.4), Vector3(11, 0.9, -5)],
	["garden", "lab", Vector3(-10.5, 2.2, 16), Vector3(0, 1.2, 25)], ["training", "training", Vector3(-13, 2.2, 9), Vector3(2, 0.8, -6)], ["weights", "training", Vector3(11.5, 1.8, 8), Vector3(16, 0.6, 1)],
]

var out := ""
var only: Array = []
var i := -1
var wait := 90
var main: Node
var cam := Camera3D.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	only = a.slice(1)
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)
	cam.fov = 62
	add_child(cam)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_d: float) -> void:
	wait -= 1
	if i >= 0:
		cam.make_current()
	if wait > 0:
		return
	if i >= 0:
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, VIEWS[i][0]])
		print("COST %-10s draws=%d tris=%dk" % [VIEWS[i][0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	i += 1
	while i < VIEWS.size() and not only.is_empty() and not VIEWS[i][0] in only:
		i += 1
	if i >= VIEWS.size():
		get_tree().quit()
		return
	var m = main.mission
	if not get_tree().paused:
		get_tree().paused = true
		for l in main.find_children("*", "CanvasLayer", true, false):
			l.visible = false
	var v: Array = VIEWS[i]
	m._show_floor(v[1])
	for f in m.UNDER:  # indoors the game hides the levels you can't see (mission._see_tick)
		if v[1] in m.UNDER and (v[2] as Vector3).z < (4.0 if v[1] == "tunnel" else 10.5) and f != v[1] and f != "tunnel":
			m.floors[f].visible = false
	cam.look_at_from_position(m.ORIGIN[v[1]] + v[2], m.ORIGIN[v[1]] + v[3])
	wait = 10
