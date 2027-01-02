extends SceneTree
## Photographs every toy's face and every piece of furniture for the menus.
##   Godot --path game -s tools/photo_booth.gd      (opens a small window for a few seconds)
## Writes game/ui/faces/<toy>.webp and game/ui/pieces/<id>.webp, 128 px, see-through background.
## ONLY=clock,fizz takes just those (ONLY=hats: every hat). Run it again after adding a toy or a row to roam_data.gd FURNITURE.

const PX := 128


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var toys = load("res://scripts/toy.gd").KITS
	var data = load("res://scripts/roam_data.gd")
	var booth = load("res://scripts/portraits.gd")
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX) * 3
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 0.9)
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[Vector3(-35, -28, 0), 0.8, Color(1.0, 0.95, 0.86)], [Vector3(-20, 140, 0), 0.45, Color(0.7, 0.78, 1.0)]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		s.light_color = l[2]
		vp.add_child(s)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for d in ["faces", "pieces"]:
		DirAccess.make_dir_recursive_absolute("res://ui/" + d)
	var only := OS.get_environment("ONLY").split(",", false)
	for id in toys:
		if not only.is_empty() and not id in only:
			continue
		var n: Node3D = booth.make(toys[id])
		vp.add_child(n)
		n.rotation.y = PI - 0.3  # toys face -z: turn them to the lens, a little to one side
		await process_frame
		var b := _box(n)
		# head and shoulders: the top of the toy, as wide as it is
		var side: float = clampf(maxf(b.size.x, b.size.z) * 0.95, b.size.y * 0.5, b.size.y * 0.72)
		var spec: Dictionary = toys[id].get("spec", {})
		if b.size.y > 0.0 and (spec.get("ears", "") == "long" or not toys[id]["model"] in ["teddy", "sheep", "simple", "scan", "lambkin", "bruin", "pip", "reindeer", "snorlax"]):
			side = b.size.y * 0.86  # long ears: step back, or it's all ears
		var c := b.get_center()
		await _snap(vp, cam, Vector3(c.x, b.end.y - side * 0.47, c.z), side, Vector3(0, 0.12, 1), "res://ui/faces/%s.webp" % id)
		n.free()
	for f in data.FURNITURE:
		if not only.is_empty() and not f["id"] in only:
			continue
		var n: Node3D = load("res://scripts/room_decor.gd").model_of(f)
		vp.add_child(n)
		load("res://scripts/palace_life.gd").paint_props(n)
		await process_frame
		var b := _box(n)
		await _snap(vp, cam, b.get_center(), b.size.length() * 0.92, Vector3(0.62, 0.55, 1), "res://ui/pieces/%s.webp" % f["id"])
		n.free()
	for h in load("res://scripts/hats.gd").LIST:
		if not only.is_empty() and not h[0] in only and not "hats" in only:
			continue
		var n: Node3D = load("res://scripts/hats.gd").make(h[0])
		vp.add_child(n)
		n.rotation.y = PI - 0.45
		await process_frame
		var b := _box(n)
		await _snap(vp, cam, b.get_center(), maxf(b.size.x, b.size.y) * 1.25, Vector3(0.1, 0.3, 1), "res://ui/pieces/hat_%s.webp" % h[0])
		n.free()
	quit()


func _box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).visible:
			continue
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func _snap(vp: SubViewport, cam: Camera3D, at: Vector3, side: float, from: Vector3, path: String) -> void:
	cam.size = side
	cam.global_position = at + from.normalized() * 6.0
	cam.look_at(at)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(PX, PX, Image.INTERPOLATE_LANCZOS)
	if "faces" in path:  # cut to the round frame it's shown in
		for y in PX:
			for x in PX:
				var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(PX, PX) * 0.5)
				if d > PX * 0.5 - 1.5:
					var c := img.get_pixel(x, y)
					c.a *= clampf(PX * 0.5 - 0.5 - d, 0.0, 1.0)
					img.set_pixel(x, y, c)
	img.save_webp(path, true, 0.86)
	print("photo ", path)
