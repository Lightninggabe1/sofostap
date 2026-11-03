extends Node
## Game-feel helpers shared by everything: hit-stop, camera shake,
## stuffing puffs and floating damage numbers.

var camera_rig = null  # untyped: calls add_trauma() on the camera script
var _hitstop_active := false
var next_level := ""  # set by the menu's Travel buttons before reloading


func hitstop(duration: float, time_scale: float = 0.05) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = time_scale
	# ignore_time_scale = true, so the pause lasts real time
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func shake(amount: float) -> void:
	if camera_rig:
		camera_rig.add_trauma(amount)


func puff(pos: Vector3, color: Color, amount: int = 14, size: float = 0.07) -> void:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.rim_enabled = true
	mat.rim = 0.4
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.55
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.8
	p.gravity = Vector3(0, -7, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func number(pos: Vector3, text: String, color: Color, big := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = color
	l.outline_modulate = Color(0.05, 0.03, 0.1)
	l.outline_size = 12
	l.font_size = 72 if big else 48
	l.pixel_size = 0.004
	get_tree().current_scene.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.2, 0.2), 0, 0)
	var t := l.create_tween()
	t.set_parallel(true)
	t.tween_property(l, "global_position", l.global_position + Vector3(0, 0.8, 0), 0.7)
	t.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.3)
	t.chain().tween_callback(l.queue_free)


## A quick bright line for gunshots.
func tracer(from: Vector3, to: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	var length := from.distance_to(to)
	box.size = Vector3(0.025, 0.025, length)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(3.0, 2.6, 1.4)
	box.material = mat
	mi.mesh = box
	get_tree().current_scene.add_child(mi)
	mi.global_position = (from + to) * 0.5
	if length > 0.01:
		mi.look_at(to, Vector3.UP)
	puff(from, Color(1.0, 0.85, 0.4), 6, 0.04)
	get_tree().create_timer(0.07).timeout.connect(mi.queue_free)


## An expanding ground ring for area attacks (and their warnings).
func ring(pos: Vector3, radius: float, color: Color, duration := 0.35) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 32
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color * 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	torus.material = mat
	mi.mesh = torus
	get_tree().current_scene.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3(0.2, 0.05, 0.2)
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3(radius, 0.05, radius), duration).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, duration)
	t.chain().tween_callback(mi.queue_free)
