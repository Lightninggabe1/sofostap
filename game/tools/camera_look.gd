extends SceneTree
## Takes the same moment through several shoulder cameras, to compare them. Changes nothing in the game. Needs a window:
## SOFO_LEVEL=shore TOY=dragon Godot --path game --resolution 1400x648 -s tools/camera_look.gd -- <folder>

## name: [lens angle, how far back, how far right, height it turns about, tilt]
const VIEWS := {
	"1_now": [62.0, 2.4, 0.95, 1.15, -0.22],
	"2_longer_lens": [42.0, 3.9, 0.95, 1.1, -0.2],
	"3_toy_height": [48.0, 3.4, 0.7, 0.8, -0.06],
	"4_behind": [50.0, 3.8, 0.3, 1.1, -0.28],
}
var folder := ""


func _init() -> void:
	folder = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await create_timer(3.5).timeout
	main.passive_enemies = true
	var level := OS.get_environment("SOFO_LEVEL")
	if OS.get_environment("TOY") != "":
		main.replace_toy(OS.get_environment("TOY"))
	if level == "shore":
		main.player.global_position = Vector3(0, 0.1, 3)
		main.player.face_yaw = 0.0
	var mates := [Vector3(-1.5, 0, 0.7), Vector3(1.9, 0, 0.4)]
	for t in main.toys:
		if t != main.player:
			t.global_position = main.player.global_position + mates.pop_front()
	await create_timer(0.8).timeout
	await _shots(main, level + "_calm", 0.0)
	if level == "shore":
		for j in 3:
			main._spawn_enemy(main.player.global_position + Vector3(-1.4 + j * 1.4, 0, -2.2), 0)
		await create_timer(0.8).timeout
		await _shots(main, level + "_fight", 1.0)
	quit()


func _shots(main, what: String, combat: float) -> void:
	var rig = main.camera_rig
	rig.set_process(false)
	paused = true
	for k in VIEWS:
		var v: Array = VIEWS[k]
		rig.global_position = main.player.global_position + Vector3(0, v[3], 0)
		rig.rotation = Vector3(0, main.player.face_yaw, 0)
		rig.arm.rotation = Vector3(v[4], 0, 0)
		rig.arm.spring_length = v[1] + 0.8 * combat
		rig.arm.process_mode = Node.PROCESS_MODE_ALWAYS
		for i in 4:
			await physics_frame
		rig.cam.global_transform = rig.tip.global_transform
		rig.cam.h_offset = v[2]
		rig.cam.v_offset = 0.0
		rig.cam.fov = v[0] + 4.0 * combat
		rig.cam.make_current()
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [folder, what, k])
	paused = false
	rig.set_process(true)
