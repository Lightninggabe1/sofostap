extends Node
## What a level costs to run (SOFO_PERF=<folder, or 1>): looks four ways from the start and prints the time, draw calls and
## triangles per frame. In a window that is the whole frame; with --headless --fixed-fps 60 it is the thinking alone.


func run(main: Node, folder: String) -> void:
	for i in int(OS.get_environment("SOFO_WAIT")) if OS.get_environment("SOFO_WAIT") != "" else 150:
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
	if OS.get_environment("SOFO_AB") != "":
		await ab(main)
	if OS.get_environment("SOFO_OWNERS") != "":
		owners(main)
	if OS.get_environment("SOFO_PARTS") != "":
		await parts(main)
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
				var mt: Material = g.material_override
				if mt == null and g is MeshInstance3D and g.mesh:
					mt = g.mesh.surface_get_material(0)
				if mt:
					who += " [%s%s]" % [mt.get_class().left(8), " " + str(mt.get_meta("kind", mt.get_meta("paint", "")))]
					if mt is BaseMaterial3D and mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
						who += " see-through"
				if g.has_meta("keep") or g.get_parent().has_meta("keep"):
					who += " keep"
				break
			if a.scene_file_path != "":
				who = a.scene_file_path.get_file()
				break
			a = a.get_parent()
		by[who] = by.get(who, 0) + k
	var names := by.keys()
	names.sort_custom(func(x, y): return by[x] > by[y])
	for w in names.slice(0, 24):
		print("OWNER %4d  %s" % [by[w], w])


## What each effect costs: turns one off at a time and times the frames without it.
func parts(main: Node) -> void:
	var env: Environment = null
	for w in main.find_children("*", "WorldEnvironment", true, false):
		env = w.environment
	var suns := main.find_children("*", "DirectionalLight3D", true, false)
	var lamps := main.find_children("*", "OmniLight3D", true, false) + main.find_children("*", "SpotLight3D", true, false)
	var crowds := main.find_children("*", "MultiMeshInstance3D", true, false)
	var puffs := main.find_children("*", "GPUParticles3D", true, false) + main.find_children("*", "CPUParticles3D", true, false)
	var canvas := main.find_children("*", "CanvasLayer", true, false)
	var vp := get_viewport()
	print("PARTS lamps=%d crowds=%d puffs=%d scale=%.2f msaa=%d" % [lamps.size(), crowds.size(), puffs.size(), vp.scaling_3d_scale, vp.msaa_3d])
	print("PART everything %.2f" % await _ms())
	var lawn := crowds.filter(func(c): return c.multimesh and c.multimesh.instance_count > 3000)
	var few := crowds.filter(func(c): return not c in lawn)
	var joined := main.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.is_visible_in_tree() and m.get_viewport() == vp and not main.toys.any(func(t): return t.is_ancestor_of(m)))
	if OS.get_environment("SOFO_PARTS") == "crowds":
		_crowds(few)
		return
	for kind in [["lamps", lamps], ["grass", lawn], ["crowds and plants", few], ["buildings", joined], ["toys", main.toys], ["buttons", canvas]]:
		await _swap(kind[0], kind[1])
	var was_sun := suns.map(func(l): return l.shadow_enabled)
	for l in suns: l.shadow_enabled = false
	print("PART no sun shadow %.2f" % await _ms())
	for i in suns.size(): suns[i].shadow_enabled = was_sun[i]
	await _without(lamps, "no lamps")
	await _without(crowds, "no grass and crowds")
	await _without(puffs, "no particles")
	await _without(canvas, "no buttons or text")
	if env:
		for what in ["glow_enabled", "fog_enabled", "adjustment_enabled"]:
			var was = env.get(what)
			env.set(what, false)
			print("PART no %s (was %s) %.2f" % [what, was, await _ms()])
			env.set(what, was)
	var aa := vp.msaa_3d
	vp.msaa_3d = Viewport.MSAA_DISABLED
	print("PART no msaa %.2f" % await _ms())
	vp.msaa_3d = aa
	vp.disable_3d = true
	print("PART no 3D at all %.2f" % await _ms())
	vp.disable_3d = false


## The same thing off and on again three times, so a busy moment on the computer can't decide it.
func _swap(what: String, things: Array) -> void:
	var on := 0.0
	var off := 0.0
	for k in 3:
		on += await _ms() / 3.0
		var was := things.map(func(t): return t.visible)
		for t in things: t.visible = false
		off += await _ms() / 3.0
		for i in things.size():
			if is_instance_valid(things[i]): things[i].visible = was[i]
	print("SWAP %-18s on %.2f off %.2f costs %.2f" % [what, on, off, on - off])


func _without(things: Array, what: String) -> void:
	var was := things.map(func(t): return t.visible)
	for t in things: t.visible = false
	print("PART %s %.2f" % [what, await _ms()])
	for i in things.size():
		if is_instance_valid(things[i]): things[i].visible = was[i]


func _ms() -> float:
	for i in 8:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 60000.0


## The plants and people drawn many at a time, heaviest first.
func _crowds(list: Array) -> void:
	var cam := get_viewport().get_camera_3d()
	var rows := []
	for c in list:
		if not c.is_visible_in_tree() or c.multimesh == null or c.multimesh.mesh == null or c.get_viewport() != get_viewport():
			continue
		var tris := 0
		for i in c.multimesh.mesh.get_surface_count():
			var a: Array = c.multimesh.mesh.surface_get_arrays(i)
			tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
		var n: int = c.multimesh.visible_instance_count if c.multimesh.visible_instance_count >= 0 else c.multimesh.instance_count
		var box: AABB = c.global_transform * c.get_aabb()
		var mt: Material = c.material_override if c.material_override else c.multimesh.mesh.surface_get_material(0)
		var see := "" if not (mt is BaseMaterial3D) else " alpha=%d cull=%d rim=%s" % [mt.transparency, mt.cull_mode, mt.rim_enabled]
		rows.append([tris * n, "%d x %d tris, %d surfaces, spread %s, range %.0f, away %.0f, %s%s, %s" % [n, tris, c.multimesh.mesh.get_surface_count(), box.size.snapped(Vector3.ONE), c.visibility_range_end, cam.global_position.distance_to(box.get_center()), mt.get_class() if mt else "-", see, c.multimesh.mesh.resource_path.get_file()]])
	rows.sort_custom(func(x, y): return x[0] > y[0])
	var all := 0
	for r in rows: all += r[0]
	print("CROWD total %dk in %d" % [all / 1000, rows.size()])
	for r in rows.slice(0, 12): print("CROWD %dk = %s" % [r[0] / 1000, r[1]])


## Turns things off and on by turns, many times over, and prints the middle time of each: steadier than one reading. (SOFO_AB=1)
func ab(main: Node) -> void:
	var castle := []
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		if g.visible and g.material_override is ShaderMaterial and "ashlar" in (g.material_override as ShaderMaterial).shader.code:
			castle.append(g)
	var sets := {"everything": [], "no castle": castle, "no buttons": main.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.visible)}
	var got := {}
	for turn in 9:
		for what in sets:
			for n in sets[what]: n.visible = false
			for i in 6: await get_tree().process_frame
			var t := Time.get_ticks_usec()
			for i in 24: await get_tree().process_frame
			got.get_or_add(what, []).append((Time.get_ticks_usec() - t) / 24000.0)
			for n in sets[what]: n.visible = true
	for what in got:
		got[what].sort()
		print("AB %s %.2f (best %.2f) things=%d" % [what, got[what][4], got[what][0], sets[what].size()])
