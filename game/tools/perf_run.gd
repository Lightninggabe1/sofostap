extends Node
## What a level costs to run (SOFO_PERF=<folder, or 1>): looks four ways from the start and prints the time, draw calls and
## triangles per frame. In a window that is the whole frame; with --headless --fixed-fps 60 it is the thinking alone.


func run(main: Node, folder: String) -> void:
	for i in 150:
		await get_tree().process_frame
	if OS.get_environment("SOFO_AT") == "tunnel":  # Chapter 1, just inside the bank's tunnel
		await main.mission._enter_tunnel()
	var ms := 0.0
	var draws := 0.0
	var worst := 0.0
	var tris := 0.0
	var yaw0: float = main.camera_rig.yaw if main.camera_rig else 0.0
	for k in 4:
		if main.camera_rig:
			main.camera_rig.yaw = yaw0 + TAU * k / 4.0
		for i in 12:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		for i in 45:
			await get_tree().process_frame
		ms += (Time.get_ticks_usec() - t0) / 180000.0
		var d := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		draws += d / 4.0
		worst = maxf(worst, d)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 4000.0
		if k == 0 and folder.begins_with("/"):
			main._save_shot("%s/perf_%s.png" % [folder, main.level])
	print("PERF %s %.2fms draws=%d (most %d) tris=%dk foes=%d toys=%d" % [main.level, ms, draws, worst, tris, get_tree().get_nodes_in_group("enemies").size(), main.toys.size()])
	if OS.get_environment("SOFO_OWNERS") != "":
		owners(main)
	get_tree().quit()


## Which things in view are drawn in the most pieces.
func owners(main: Node) -> void:
	var cam := get_viewport().get_camera_3d()
	var planes := cam.get_frustum()
	var by := {}
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var box := g.global_transform * g.get_aabb()
		var out := false
		for p in planes:
			if p.is_point_over(box.get_support(-p.normal)):
				out = true
		if out or (g.visibility_range_end > 0.0 and cam.global_position.distance_to(box.get_center()) > g.visibility_range_end):
			continue
		var k := 1
		if g is MeshInstance3D and g.mesh:
			k = g.mesh.get_surface_count()
		var who := g.get_class() + " " + str(g.name).rstrip("0123456789@_")
		var a: Node = g
		while a != null and a != main:
			if a.get_script() != null:
				who = a.get_script().resource_path.get_file() + " > " + who
				break
			if a.scene_file_path != "":
				who = a.scene_file_path.get_file()
				break
			a = a.get_parent()
		by[who] = by.get(who, 0) + k
	var names := by.keys()
	names.sort_custom(func(x, y): return by[x] > by[y])
	for w in names.slice(0, 16):
		print("OWNER %4d  %s" % [by[w], w])
