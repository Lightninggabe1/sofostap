extends Node
## MFX: the signature look of every toy's abilities and ultimates.
## Designed on the "SOFOSTAP Combat Effects" page; toy.gd and projectile.gd call the hooks below.
## Each move is keyed "kit_id:ABILITY NAME". Hooks that return true replace the generic look.

const PINK := Color(1.0, 0.45, 0.7)
const PURPLE := Color(0.7, 0.3, 1.0)
const ICE := Color(0.6, 0.88, 1.0)
const FIRE := Color(1.0, 0.55, 0.2)
const STINK := Color(0.40, 0.42, 0.18)
const GOLD := Color(1.0, 0.82, 0.3)
const STEEL := Color(0.88, 0.92, 1.0)
const CYAN := Color(0.36, 0.9, 1.0)
const CREAM := Color(0.95, 0.9, 0.76)

var _arc_mesh: ArrayMesh
var _mats := {}


func key(t, ab: Dictionary) -> String:
	return "%s:%s" % [t.kit_id, ab.get("name", "")]


# ---------- building blocks ----------

func _scene() -> Node:
	return get_tree().current_scene


## Unshaded glow (add) or soft (mix) material. Fading ones get their own copy.
func umat(c: Color, add := true, own := false) -> StandardMaterial3D:
	var k := "%s|%s" % [c.to_html(), add]
	if not own and _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		c = Color(minf(c.r, 1.0) * 0.65, minf(c.g, 1.0) * 0.65, minf(c.b, 1.0) * 0.65, c.a)  # glow, not white-out, on bright maps
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	if not own:
		_mats[k] = m
	return m


func _arc() -> ArrayMesh:
	if _arc_mesh:
		return _arc_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	for i in n:
		var f0 := float(i) / n
		var f1 := float(i + 1) / n
		var a0 := lerpf(-1.7, 1.7, f0)
		var a1 := lerpf(-1.7, 1.7, f1)
		var w0 := sin(PI * f0) * 0.24 * (0.4 + f0)
		var w1 := sin(PI * f1) * 0.24 * (0.4 + f1)
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		st.add_vertex(o0)
		st.add_vertex(o1)
		st.add_vertex(o1 * (1.0 - w1))
		st.add_vertex(o0)
		st.add_vertex(o1 * (1.0 - w1))
		st.add_vertex(o0 * (1.0 - w0))
	_arc_mesh = st.commit()
	return _arc_mesh


func _cam_basis() -> Basis:
	var cam := get_viewport().get_camera_3d()
	return cam.global_basis if cam else Basis.IDENTITY


func _spawn(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene().add_child(mi)
	mi.global_position = pos
	return mi


func _fade_out(mi: Node3D, mat: StandardMaterial3D, dur: float, delay := 0.0) -> void:
	var t := mi.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, dur).set_delay(delay)
	t.tween_callback(mi.queue_free)


## A crescent swipe. flat = lies on the ground (sweeps); otherwise faces the camera like a strike.
func slash(pos: Vector3, col: Color, radius := 1.0, angle := 0.0, flat := false, life := 0.28) -> void:
	var mat := umat(col, true, true)
	var mi := _spawn(_arc(), mat, pos)
	var b: Basis
	if flat:
		b = Basis(Vector3.UP, angle)
	else:
		var cb := _cam_basis()
		b = Basis(cb.x, cb.z, -cb.y) * Basis(Vector3.UP, angle)  # lie in the screen plane
	mi.basis = b.scaled(Vector3.ONE * radius)
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "basis", b.rotated(b.y.normalized(), 0.9).scaled(Vector3.ONE * radius * 1.15), life)
	t.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


func ring(pos: Vector3, radius: float, col: Color, life := 0.45, delay := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(FX.ring.bind(Vector3(pos.x, 0.06, pos.z), radius, col, life))
	else:
		FX.ring(Vector3(pos.x, 0.06, pos.z), radius, col, life)


## A ring that pulls in instead of pushing out.
func implode(pos: Vector3, radius: float, col: Color) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	var mat := umat(col, true, true)
	var mi := _spawn(tm, mat, pos)
	mi.basis = _face_cam()
	mi.scale = Vector3.ONE * radius
	var t := mi.create_tween()
	t.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.14)
	t.tween_callback(mi.queue_free)


func _face_cam() -> Basis:
	var cb := _cam_basis()
	return Basis(cb.x, cb.z, -cb.y)


func disc(pos: Vector3, radius: float, col: Color, life := 0.8, add := true) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.01
	cm.radial_segments = 24
	var mat := umat(col, add, true)
	var mi := _spawn(cm, mat, Vector3(pos.x, 0.04, pos.z))
	mi.scale = Vector3(radius * 0.3, 1, radius * 0.3)
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3(radius, 1, radius), life * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, life * 0.6).set_delay(life * 0.4)
	t.chain().tween_callback(mi.queue_free)


func pillar(pos: Vector3, col: Color, height := 3.2, delay := 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.3
	cm.height = 1.0
	cm.radial_segments = 10
	var mat := umat(col, true, true)
	var mi := _spawn(cm, mat, Vector3(pos.x, 0.0, pos.z))
	mi.scale = Vector3(1, 0.05, 1)
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3(0.6, height, 0.6), 0.12)
	t.tween_property(mi, "position:y", height * 0.5, 0.12)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45).set_delay(0.12)
	t.chain().tween_callback(mi.queue_free)
	FX.particles(Vector3(pos.x, 0.2, pos.z), "shard", FX._mat(col, 3.0), 6, 0.07, Vector2(4, 8), 8.0, 0.6, 25.0, Vector3.UP, false, true)


func spike(pos: Vector3, col: Color, height := 0.7, life := 0.9, delay := 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.16
	cm.height = 1.0
	cm.radial_segments = 6
	var mat := umat(Color(col, 0.85), false, true)
	var mi := _spawn(cm, mat, Vector3(pos.x, 0.0, pos.z))
	mi.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
	mi.scale = Vector3(1, 0.01, 1)
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3(1, height, 1), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(mi, "position:y", height * 0.5, 0.1)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.3).set_delay(life - 0.3)
	t.chain().tween_callback(mi.queue_free)


## The ground splitting open along a line: a jagged crack that races away, with light standing up out of it.
func rift(pos: Vector3, dir: Vector3, length: float, col: Color) -> void:
	var side := dir.cross(Vector3.UP)
	var n := 14
	var at: Array[Vector3] = []
	for i in n + 1:
		at.append(Vector3(pos.x, 0.05, pos.z) + dir * length * i / n + side * (randf_range(-0.22, 0.22) if i > 0 else 0.0))
	for k in 3:  # the crack, a hot line inside it, and the curtain of light
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in n + 1:
			var f := float(i) / n
			var wide := (0.20 if k == 0 else 0.07) * (1.0 - 0.75 * f) * (1.0 if i % 2 == 0 else 0.55)
			var tall := randf_range(0.5, 1.3) * (1.0 - 0.6 * f) if i > 0 else 0.4
			for e in [0, 1]:
				im.surface_set_color(Color(1, 1, 1, 1) if k < 2 or e == 0 else Color(1, 1, 1, 0))
				im.surface_add_vertex(at[i] - pos + (side * wide * (e * 2 - 1) + Vector3(0, 0.01 * k, 0) if k < 2 else Vector3(0, tall * e, 0)))
		im.surface_end()
		var mat := umat(Color(0.05, 0.06, 0.12, 0.85) if k == 0 else (Color(0.72, 0.88, 1.0) if k == 1 else Color(0.30, 0.55, 1.0, 0.62)), false, true)
		mat.vertex_color_use_as_albedo = true
		var mi := _spawn(im, mat, pos)
		var t := mi.create_tween()
		t.tween_property(mat, "albedo_color:a", 0.0, 0.28 if k == 2 else 0.8).set_delay(0.12 if k == 2 else 0.45)
		t.tween_callback(mi.queue_free)
	for i in range(1, n + 1, 3):
		var p := at[i]
		get_tree().create_timer(0.016 * i).timeout.connect(func():
			FX.puff(p, Color(0.62, 0.64, 0.70), 7, 0.09)
			sparks(p + Vector3(0, 0.1, 0), Color(0.75, 0.88, 1.0), 6, Vector2(3, 7)))


## Jagged lightning between two points (thin glowing boxes), flickers a few times.
func bolt(a: Vector3, b: Vector3, col: Color, life := 0.35) -> void:
	var root := Node3D.new()
	_scene().add_child(root)
	var mat := umat(col * 2.0, true)
	for flick in 3:
		for c in root.get_children():
			c.queue_free()
		var prev := a
		var n := 6
		for i in range(1, n + 1):
			var p := a.lerp(b, float(i) / n)
			if i < n:
				p += Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
			var bm := BoxMesh.new()
			bm.size = Vector3(0.04, 0.04, prev.distance_to(p))
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.material_override = mat
			root.add_child(mi)
			mi.global_position = (prev + p) * 0.5
			if prev.distance_to(p) > 0.01:
				mi.look_at(p, Vector3.UP if absf((p - prev).normalized().y) < 0.95 else Vector3.RIGHT)
			prev = p
		await get_tree().create_timer(life / 3.0).timeout
		if not is_instance_valid(root):
			return
	root.queue_free()


## Three claw lines raked across a point, in the screen plane.
func claws(pos: Vector3, col: Color, angle := -0.8, length := 0.9) -> void:
	var cb := _cam_basis()
	var dir := (cb.x * cos(angle) + cb.y * sin(angle)).normalized()
	var side := (cb.x * -sin(angle) + cb.y * cos(angle)).normalized()
	for i in 3:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.045, 0.045, length)
		var mat := umat(col * 1.6, true, true)
		var mi := _spawn(bm, mat, pos + side * (i - 1) * 0.16)
		mi.look_at(mi.global_position + dir, cb.z)
		mi.scale = Vector3(1, 1, 0.05)
		var t := mi.create_tween()
		t.tween_interval(i * 0.03)
		t.tween_property(mi, "scale", Vector3.ONE, 0.06)
		t.tween_property(mat, "albedo_color:a", 0.0, 0.3)
		t.tween_callback(mi.queue_free)


## Glowing particles rising off a toy for a while (rage, fury, power-ups). Follows the toy.
func aura(t: Node3D, col: Color, dur: float, amount := 24) -> void:
	var p := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.06
	s.height = 0.12
	s.radial_segments = 6
	s.rings = 3
	s.material = umat(col * 1.6, true)
	p.mesh = s
	p.amount = amount
	p.lifetime = 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3.UP
	p.spread = 15.0
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	t.add_child(p)
	p.position = Vector3(0, 0.6, 0)
	p.emitting = true
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.2
	light.omni_range = 3.0
	t.add_child(light)
	light.position = Vector3(0, 0.8, 0)
	get_tree().create_timer(dur).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false
			get_tree().create_timer(0.7).timeout.connect(p.queue_free)
		if is_instance_valid(light):
			light.queue_free())


## A see-through shield bubble that follows a toy.
const BUBBLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float strength = 1.0;
void fragment() {
	// clear in the middle, glowing at the edge, with faint bands that drift upward
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float bands = 0.5 + 0.5 * sin((UV.y * 40.0) - TIME * 3.0);
	ALBEDO = tint.rgb * (rim * 1.3 + bands * 0.06) * strength;
}
"""
var _bubble_shader: Shader


## A shield: a clear sphere that glows only round its edge.
func bubble(t: Node3D, col: Color, dur: float, r := 0.85) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 24
	sm.rings = 12
	if _bubble_shader == null:
		_bubble_shader = Shader.new()
		_bubble_shader.code = BUBBLE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _bubble_shader
	mat.set_shader_parameter("tint", col)
	mat.set_shader_parameter("strength", 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mi)
	mi.position = Vector3(0, 0.7, 0)
	mi.scale = Vector3.ONE * r * 0.3
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * r, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "shader_parameter/strength", 1.0, 0.12)
	tw.chain().tween_property(mat, "shader_parameter/strength", 0.55, 0.3)
	tw.chain().tween_interval(maxf(dur - 0.8, 0.1))
	tw.chain().tween_property(mat, "shader_parameter/strength", 0.0, 0.3)
	tw.chain().tween_callback(mi.queue_free)


func label(pos: Vector3, text: String, col: Color, size := 64, rise := 0.9, life := 0.9) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_modulate = Color(0.05, 0.03, 0.1)
	l.outline_size = 10
	l.font_size = size
	l.pixel_size = 0.004
	_scene().add_child(l)
	l.global_position = pos
	var t := l.create_tween()
	t.set_parallel(true)
	t.tween_property(l, "global_position", pos + Vector3(randf_range(-0.2, 0.2), rise, 0), life)
	t.tween_property(l, "modulate:a", 0.0, life * 0.5).set_delay(life * 0.5)
	t.chain().tween_callback(l.queue_free)


func heal(pos: Vector3, col := Color(0.5, 1.0, 0.6)) -> void:
	for i in 5:
		label(pos + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 1.0), randf_range(-0.4, 0.4)), "+", col, 70, 0.8, 1.0)


## Small soft clouds (smoke, dust, snow, stink). add=false keeps them solid-looking.
func clouds(pos: Vector3, col: Color, amount: int, size := 0.3, speed := Vector2(0.5, 2.0), life := 1.0, up := 0.6) -> void:
	FX.particles(pos, "ball", umat(Color(col, 0.6), false), amount, size, speed, -up, life, 90.0, Vector3.UP, true, false, 0.2)


var _haze: QuadMesh


## Real haze: soft sheets that swell, roll over and thin out. Used for Waddle's gas. With `secs` it keeps coming that long.
func haze(pos: Vector3, col: Color, amount: int, size: float, spread_r: float, speed := Vector2(0.3, 1.2), life := 1.6, secs := 0.0) -> CPUParticles3D:
	if _haze == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = tex
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_haze = QuadMesh.new()
		_haze.material = m
	var c := CPUParticles3D.new()
	c.mesh = _haze
	c.amount = amount
	c.lifetime = life
	c.one_shot = secs <= 0.0
	c.explosiveness = 0.85 if secs <= 0.0 else 0.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = spread_r
	c.direction = Vector3.UP
	c.spread = 85.0
	c.gravity = Vector3(0, 0.12, 0)
	c.damping_min = 0.8
	c.damping_max = 1.6
	c.initial_velocity_min = speed.x
	c.initial_velocity_max = speed.y
	c.angle_max = 360.0
	c.angular_velocity_min = -25.0
	c.angular_velocity_max = 25.0
	c.scale_amount_min = size * 0.7
	c.scale_amount_max = size * 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1))
	c.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(col, 0.0), col, Color(col, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	c.color_ramp = fade
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene().add_child(c)
	c.global_position = pos
	c.emitting = true
	if secs > 0.0:
		get_tree().create_timer(secs).timeout.connect(func(): if is_instance_valid(c): c.emitting = false)
	get_tree().create_timer(secs + life + 0.2).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
	return c


func sparks(pos: Vector3, col: Color, amount := 12, speed := Vector2(3, 7)) -> void:
	FX.particles(pos, "shard", umat(col * 2.0, true), amount, 0.05, speed, 6.0, 0.35, 180.0, Vector3.UP, false, true)


func stars(pos: Vector3, col: Color, amount := 10, speed := Vector2(3, 6)) -> void:
	FX.particles(pos, "star", umat(col * 1.8, true), amount, 0.14, speed, 2.0, 0.5)


func flat_bits(pos: Vector3, col: Color, amount: int, size := 0.12, speed := Vector2(1.5, 4), gravity := 1.5, life := 1.0) -> void:
	# petals, feathers, leaves, snowflakes: thin tumbling flakes
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size * 0.08, size * 0.55)
	bm.material = umat(col, false)
	var p := CPUParticles3D.new()
	p.mesh = bm
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = life
	p.spread = 180.0
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector3(0, -gravity, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	_scene().add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


func light(pos: Vector3, col: Color, energy := 4.0, rng := 6.0) -> void:
	FX.flash(pos, col, energy, rng, 0.3)


func explosion(pos: Vector3, s := 1.0) -> void:
	var g := Vector3(pos.x, 0.0, pos.z)
	light(g + Vector3(0, 0.5, 0), Color(1.0, 0.6, 0.25), 6.0 * s, 8.0 * s)
	FX.particles(g + Vector3(0, 0.5, 0), "ball", umat(Color(1.0, 0.75, 0.3), true), int(10 * s), 0.35 * s, Vector2(1, 3) * s, -1.0, 0.45, 180.0, Vector3.UP, true)
	FX.particles(g + Vector3(0, 0.4, 0), "ball", umat(Color(1.0, 0.4, 0.12), true), int(8 * s), 0.25 * s, Vector2(2, 5) * s, 0.0, 0.4, 180.0, Vector3.UP, true)
	clouds(g + Vector3(0, 0.6, 0), Color(0.18, 0.16, 0.16), int(7 * s), 0.45 * s, Vector2(0.5, 1.5), 1.4, 1.2)
	sparks(g + Vector3(0, 0.4, 0), Color(1.0, 0.8, 0.4), int(12 * s), Vector2(5, 10) * s)
	FX.particles(g + Vector3(0, 0.3, 0), "chunk", FX._mat(Color(0.35, 0.27, 0.2)), int(7 * s), 0.09, Vector2(4, 8) * s, 16.0, 0.9, 50.0)
	ring(g, 2.4 * s, FIRE, 0.5)
	disc(g, 1.1 * s, Color(0.02, 0.02, 0.02, 0.6), 1.8, false)
	FX.shake(0.45 * s)


func cracks(pos: Vector3, col: Color, n := 8, length := 3.0, add := true) -> void:
	var mat := umat(col * 1.5 if add else col, add, true)
	var root := Node3D.new()
	_scene().add_child(root)
	root.global_position = Vector3(pos.x, 0.04, pos.z)
	for i in n:
		var a := TAU * i / n + randf_range(-0.2, 0.2)
		var p := Vector3.ZERO
		for j in 4:
			a += randf_range(-0.5, 0.5)
			var step := Vector3(cos(a), 0, sin(a)) * length / 4.0
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06 * (1.0 - j * 0.2), 0.01, step.length())
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.material_override = mat
			root.add_child(mi)
			mi.position = p + step * 0.5
			mi.look_at(root.global_position + p + step, Vector3.UP)
			p += step
	var t := root.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 1.1).set_delay(0.3)
	t.tween_callback(root.queue_free)


## Sound waves fanning out in front of a toy (growls, screeches).
func sound_waves(t: Node3D, col: Color, count := 5, dist := 6.0) -> void:
	var fwd: Vector3 = t._forward()
	var yaw := atan2(fwd.x, fwd.z) - PI / 2
	for i in count:
		await get_tree().create_timer(0.07).timeout
		if not is_instance_valid(t):
			return
		var mat := umat(col, true, true)
		var mi := _spawn(_arc(), mat, t.global_position + Vector3(0, 0.8, 0))
		var b := Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, 0.0)
		mi.basis = b.scaled(Vector3(0.6, 1, 0.6) * 0.5)
		var tw := mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "basis", b.scaled(Vector3(1, 1, 1) * dist * 0.5), 0.55)
		tw.tween_property(mi, "global_position", t.global_position + Vector3(0, 0.8, 0) + fwd * dist * 0.4, 0.55)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.55)
		tw.chain().tween_callback(mi.queue_free)


func _mesh_item(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"fish":
			var body := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = 0.09
			cm.height = 0.42
			body.mesh = cm
			body.rotation.z = PI / 2
			body.material_override = FX._mat(Color(0.5, 0.7, 0.9), 0.4)
			root.add_child(body)
			var tail := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.18, 0.16, 0.04)
			tail.mesh = pm
			tail.position.x = -0.26
			tail.rotation.z = PI / 2
			tail.material_override = body.material_override
			root.add_child(tail)
		"onion":
			var o := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.13
			sm.height = 0.3
			o.mesh = sm
			o.material_override = FX._mat(Color(0.92, 0.84, 0.95), 0.3)
			root.add_child(o)
		"sandwich":
			var s := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.4, 0.34, 0.12)
			s.mesh = pm
			s.material_override = FX._mat(Color(0.95, 0.85, 0.6), 0.3)
			root.add_child(s)
			var jam := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.34, 0.04, 0.13)
			jam.mesh = bm
			jam.position.y = -0.08
			jam.material_override = FX._mat(Color(1.0, 0.6, 0.12), 1.0)
			root.add_child(jam)
		"sushi":
			var rice := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.26, 0.1, 0.13)
			rice.mesh = bm
			rice.material_override = FX._mat(Color(1, 0.98, 0.94))
			root.add_child(rice)
			var fish := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.3, 0.05, 0.15)
			fish.mesh = fm
			fish.position.y = 0.07
			fish.material_override = FX._mat(Color(1.0, 0.55, 0.38), 0.3)
			root.add_child(fish)
	return root


## An item pops up above a toy, then flies into its mouth.
func gobble(t: Node3D, kind: String, delay: float, side := 0.0) -> void:
	await get_tree().create_timer(delay).timeout
	if not is_instance_valid(t):
		return
	var it := _mesh_item(kind)
	_scene().add_child(it)
	var top: Vector3 = t.global_position + Vector3(side, 1.9, 0)
	it.global_position = top
	it.scale = Vector3.ONE * 0.1
	var tw := it.create_tween()
	tw.tween_property(it, "scale", Vector3.ONE * 1.3, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.set_parallel(true)
	tw.tween_property(it, "global_position", t.global_position + Vector3(0, 0.9, 0) + t._forward() * 0.3, 0.2)
	tw.tween_property(it, "scale", Vector3.ONE * 0.2, 0.2)
	tw.chain().tween_callback(func():
		FX.particles(it.global_position, "chunk", FX._mat(Color(1.0, 0.95, 0.8)), 6, 0.04, Vector2(1, 2.5), 8.0, 0.5)
		it.queue_free())


## A real fish, up over his beak and straight down it.
func swallow(t: Node3D, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if not is_instance_valid(t) or not t.is_inside_tree():
		return
	var it := MeshInstance3D.new()
	it.mesh = Larder.fish_mesh()
	it.material_override = Larder.scales()
	_scene().add_child(it)
	var beak: Vector3 = t.global_position + Vector3(0, 0.98, 0) + t._forward() * 0.10
	it.global_position = beak + t._forward() * 0.45 + Vector3(0, 0.05, 0)
	it.rotation = Vector3(0, t.face_yaw, PI / 2)  # tail up
	var tw := it.create_tween()
	tw.tween_property(it, "global_position", beak + Vector3(0, 0.32, 0), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(it, "global_position", beak - Vector3(0, 0.10, 0), 0.16).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(it, "scale", Vector3(0.5, 0.5, 0.5), 0.16)
	tw.tween_callback(it.queue_free)
	SFX.at("fish", beak, -6.0)


func _enemies_near(pos: Vector3, r: float) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and Vector2(e.global_position.x - pos.x, e.global_position.z - pos.z).length() < r:
			out.append(e)
	return out


func _chest(n: Node3D) -> Vector3:
	return n.global_position + Vector3(0, 0.8, 0)


# ---------- hooks ----------

## The moment an ability or ultimate starts.
func start(t, ab: Dictionary) -> void:
	var p: Vector3 = t.global_position
	match key(t, ab):
		"william:RAGE":
			ring(p, 3.0, PURPLE)
			aura(t, PURPLE, 2.0, 32)
			clouds(p + Vector3(0, 0.2, 0), Color(0.15, 0.06, 0.25), 6, 0.3)
		"smanbow:DARK NOVA":
			var c := CPUParticles3D.new()
			var s := SphereMesh.new()
			s.radius = 0.05
			s.height = 0.1
			s.material = umat(PURPLE * 1.8, true)
			c.mesh = s
			c.amount = 40
			c.lifetime = 0.4
			c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			c.emission_sphere_radius = 3.5
			c.radial_accel_min = -30.0
			c.radial_accel_max = -22.0
			c.gravity = Vector3.ZERO
			t.add_child(c)
			c.position = Vector3(0, 0.9, 0)
			c.emitting = true
			get_tree().create_timer(0.6).timeout.connect(func(): if is_instance_valid(c): c.emitting = false)
			get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
		"waddle:FISH+ONION":
			swallow(t, 0.0)
			swallow(t, 0.22)
		"snowy:BLIZZARD":
			var c := CPUParticles3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.025, 0.5, 0.025)
			bm.material = umat(Color(0.9, 0.97, 1.0, 0.8), true)
			c.mesh = bm
			c.amount = 90
			c.lifetime = 0.6
			c.local_coords = false
			c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			c.emission_box_extents = Vector3(6, 2, 6)
			c.direction = Vector3(1, -0.3, 0.4)
			c.spread = 8.0
			c.gravity = Vector3.ZERO
			c.initial_velocity_min = 12.0
			c.initial_velocity_max = 16.0
			c.particle_flag_align_y = true
			t.add_child(c)
			c.position = Vector3(0, 2, 0)
			c.emitting = true
			get_tree().create_timer(1.5).timeout.connect(func(): if is_instance_valid(c): c.emitting = false)
			get_tree().create_timer(2.2).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
			light(p + Vector3(0, 2, 0), ICE, 2.5, 10.0)
		"snorlax:SLEEP QUAKE":
			for i in 5:
				get_tree().create_timer(i * 0.25).timeout.connect(func(): if is_instance_valid(t): label(t.global_position + Vector3(0.3, 1.9, 0), "Z", Color(0.75, 0.9, 1.0), 60 + i * 10, 1.2, 1.3))
		"rocket:HACKED TURRETS":
			for s in [-1.0, 1.0]:
				_turret(t, s)
		"haneda:OMAKASE":
			get_tree().create_timer(1.4).timeout.connect(func():
				if not is_instance_valid(t):
					return
				for e in _enemies_near(t.global_position, 9.0):
					for j in 2:
						var it := _mesh_item("sushi")
						_scene().add_child(it)
						it.global_position = _chest(e)
						var dest: Vector3 = it.global_position + Vector3(randf_range(-0.8, 0.8), 1.4, randf_range(-0.8, 0.8))
						var tw := it.create_tween()
						tw.set_parallel(true)
						tw.tween_property(it, "global_position", dest, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
						tw.tween_property(it, "rotation", Vector3(randf() * 6, randf() * 6, 0), 0.9)
						tw.chain().tween_property(it, "global_position:y", 0.05, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
						tw.chain().tween_interval(0.5)
						tw.chain().tween_callback(it.queue_free)
					stars(_chest(e), GOLD, 6))
		"hedwig:TALON STORM":
			_whirlwind(t, 1.4)


func _turret(t: Node3D, side: float) -> void:
	var root := Node3D.new()
	_scene().add_child(root)
	var right: Vector3 = t._forward().cross(Vector3.UP)
	root.global_position = t.global_position + right * side * 0.9 + t._forward() * 0.3
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.16
	bm.bottom_radius = 0.22
	bm.height = 0.35
	base.mesh = bm
	base.material_override = FX._mat(Color(0.32, 0.35, 0.42))
	base.position.y = 0.17
	root.add_child(base)
	var gun := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.1, 0.1, 0.45)
	gun.mesh = gm
	gun.material_override = FX._mat(Color(0.45, 0.48, 0.55))
	gun.position = Vector3(0, 0.4, 0)
	root.add_child(gun)
	root.look_at(root.global_position + t._forward(), Vector3.UP)
	var holo := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.38
	tm.outer_radius = 0.42
	holo.mesh = tm
	holo.material_override = umat(CYAN, true)
	holo.position.y = 0.05
	root.add_child(holo)
	root.scale = Vector3(1, 0.05, 1)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(root, "scale", Vector3(1, 0.05, 1), 0.15)
	tw.tween_callback(root.queue_free)
	clouds(root.global_position, Color(0.6, 0.62, 0.7), 3, 0.15)


func _whirlwind(t: Node3D, dur: float) -> void:
	var c := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.01, 0.07)
	bm.material = umat(Color(0.97, 0.97, 1.0), false)
	c.mesh = bm
	c.amount = 40
	c.lifetime = 0.8
	c.local_coords = true
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	c.emission_ring_axis = Vector3.UP
	c.emission_ring_radius = 2.2
	c.emission_ring_inner_radius = 1.6
	c.emission_ring_height = 1.6
	c.gravity = Vector3(0, 0.6, 0)
	c.tangential_accel_min = 14.0
	c.tangential_accel_max = 18.0
	c.radial_accel_min = -2.0
	c.radial_accel_max = -1.0
	c.angular_velocity_min = -400
	c.angular_velocity_max = 400
	t.add_child(c)
	c.position = Vector3(0, 0.9, 0)
	c.emitting = true
	for i in 6:
		get_tree().create_timer(i * 0.2).timeout.connect(func(): if is_instance_valid(t): slash(t.global_position + Vector3(0, 0.5 + i * 0.25, 0), Color(0.95, 0.97, 1.0, 0.7), 2.0, randf() * TAU, true, 0.35))
	get_tree().create_timer(dur).timeout.connect(func(): if is_instance_valid(c): c.emitting = false)
	get_tree().create_timer(dur + 1.0).timeout.connect(func(): if is_instance_valid(c): c.queue_free())


## Each fx entry as it fires (dash starts, leaps, buffs).
func effect(t, ab: Dictionary, fx: Dictionary) -> void:
	var k := key(t, ab)
	var p: Vector3 = t.global_position
	var fwd: Vector3 = t._forward()
	if fx["t"] == "dash":
		var col: Variant = {"ellen:KICK": PINK, "sheepy:FLURRY": STEEL, "rudolph:CHARGE": FIRE, "waddle:SLIDE": Color(0.6, 0.85, 1.0),
				"hedwig:DIVE": Color(1, 1, 1), "haneda:SLICE": Color(1, 1, 1)}.get(k, Color(1, 1, 1))
		# speed streaks behind the dash
		var c := CPUParticles3D.new()
		var bm := BoxMesh.new()
		var plain: bool = t.kit.has("plain")  # Paddington and Waddle: hardly there, only air being moved
		bm.size = Vector3(0.006, 0.42, 0.006) if plain else Vector3(0.02, 0.6, 0.02)
		bm.material = umat(Color(0.92, 0.90, 0.86, 0.30), false) if plain else umat(col * 1.5, true)
		c.mesh = bm
		c.amount = 9 if plain else 18
		c.lifetime = 0.25
		c.local_coords = false
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = 0.5
		c.direction = -fwd
		c.spread = 4.0
		c.gravity = Vector3.ZERO
		c.initial_velocity_min = 3.0
		c.initial_velocity_max = 6.0
		c.particle_flag_align_y = true
		t.add_child(c)
		c.position = Vector3(0, 0.7, 0)
		c.emitting = true
		get_tree().create_timer(0.3).timeout.connect(func(): if is_instance_valid(c): c.emitting = false)
		get_tree().create_timer(0.7).timeout.connect(func(): if is_instance_valid(c): c.queue_free())
		match k:
			"rudolph:CHARGE":
				clouds(p + Vector3(0, 0.1, 0), Color(0.55, 0.47, 0.4), 6, 0.25, Vector2(0.5, 1.5), 0.8, 0.2)
				aura(t, FIRE, 0.35, 14)
			"waddle:SLIDE":
				haze(p + Vector3(0, 0.12, 0) - fwd * 0.2, Color(0.60, 0.55, 0.48, 0.6), 10, 0.7, 0.2, Vector2(0.6, 2.0), 0.9)
			"hedwig:DIVE":
				flat_bits(p + Vector3(0, 0.8, 0), Color(1, 1, 1), 8, 0.14, Vector2(1, 2.5), 1.0, 1.0)
			"haneda:SLICE":
				var start := p + Vector3(0, 0.75, 0)
				get_tree().create_timer(0.3).timeout.connect(func():
					var bmm := BoxMesh.new()
					bmm.size = Vector3(0.02, 0.02, fx["dist"] + 1.0)
					var mat := umat(Color(1.5, 1.5, 1.6), true, true)
					var mi := _spawn(bmm, mat, start + fwd * (fx["dist"] * 0.5))
					mi.look_at(mi.global_position + fwd, Vector3.UP)
					var tw := mi.create_tween()
					tw.set_parallel(true)
					tw.tween_property(mi, "scale", Vector3(4, 4, 1), 0.3).set_delay(0.12)
					tw.tween_property(mat, "albedo_color:a", 0.0, 0.3).set_delay(0.12)
					tw.chain().tween_callback(mi.queue_free))
	elif fx["t"] == "leap":
		var col := CREAM if t.kit_id == "snorlax" else Color(0.85, 0.75, 0.58)
		if t.kit_id == "edith":
			col = Color(0.85, 0.7, 1.0)
		clouds(p + Vector3(0, 0.1, 0), col, 4, 0.2, Vector2(0.5, 1.5), 0.6, 0.1)
	elif fx["t"] == "buff":
		match k:
			"smanbow:SHIELD":
				for a in _allies(t, fx.get("allies", 0.0)):
					bubble(a, Color(0.5, 0.8, 1.0), fx.get("dur", 6.0))
					stars(_chest(a), Color(0.75, 0.9, 1.0), 6, Vector2(1, 3))
			"waddle:FISH+ONION":
				heal(_chest(t))
			"bruno:OLD DOG'S FURY":
				ring(p, 3.2, Color(1.0, 0.6, 0.25), 0.6)
				ring(p, 2.0, Color(1.0, 0.95, 0.75), 0.4)
				aura(t, Color(1.0, 0.55, 0.2), fx.get("dur", 8.0), 30)
				light(p, Color(1.0, 0.6, 0.25), 5.0, 6.0)
				heal(_chest(t))
				FX.shake(0.25)
			"snorlax:BELLY":
				var tm := TorusMesh.new()
				tm.inner_radius = 0.8
				tm.outer_radius = 1.0
				var mat := umat(Color(CREAM, 0.5), true, true)
				var mi := MeshInstance3D.new()
				mi.mesh = tm
				mi.material_override = mat
				t.add_child(mi)
				mi.position = Vector3(0, 0.6, 0)
				mi.scale = Vector3.ONE * 0.4
				var tw := mi.create_tween()
				tw.tween_property(mi, "scale", Vector3(1.3, 2.5, 1.3), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(fx.get("dur", 5.0) - 0.5)
				tw.tween_property(mat, "albedo_color:a", 0.0, 0.3)
				tw.tween_callback(mi.queue_free)
			"snorlax:SLEEP QUAKE":
				heal(_chest(t))
			"edith:NINE LIVES":
				for i in 9:
					_ghost_cat(t, i)
				get_tree().create_timer(1.1).timeout.connect(func():
					if is_instance_valid(t):
						ring(t.global_position, 2.6, PINK, 0.5)
						aura(t, PINK, fx.get("dur", 7.0), 20)
						heal(_chest(t), Color(1.0, 0.75, 0.85)))
			"paddington:SANDWICH BREAK":
				for a in _allies(t, fx.get("allies", 0.0)):
					ring(a.global_position, 1.2, GOLD, 0.6)
					heal(_chest(a), Color(1.0, 0.88, 0.5))
					bubble(a, GOLD, fx.get("dur", 6.0), 0.8)


func _allies(t, radius: float) -> Array:
	var out := [t]
	if radius > 0.0:
		for a in t._toys():
			if a != t and not a.is_down() and (a.global_position - t.global_position).length() < radius:
				out.append(a)
	return out


func _ghost_cat(t: Node3D, i: int) -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	sm.radial_segments = 8
	sm.rings = 4
	var col := PINK if i % 2 == 0 else Color(0.85, 0.7, 1.0)
	var mat := umat(Color(col, 0.7), true, true)
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mat
	t.add_child(mi)
	for s in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.1, 0.12, 0.04)
		ear.mesh = pm
		ear.material_override = mat
		ear.position = Vector3(s * 0.08, 0.13, 0)
		mi.add_child(ear)
	var a0 := TAU * i / 9.0
	var tw := mi.create_tween()
	tw.tween_method(func(k: float):
		var a := a0 + k * 5.0
		var r := 1.4 * (1.0 - maxf(0.0, (k - 0.55 - i * 0.04) * 3.0))
		mi.position = Vector3(cos(a) * r, 1.0 + sin(k * 9.0 + i) * 0.1, sin(a) * r), 0.0, 1.0, 1.1)
	tw.tween_callback(mi.queue_free)


## A dash connecting with a soldier.
func dash_hit(t, ab: Dictionary, e) -> void:
	var c := _chest(e)
	match key(t, ab):
		"ellen:KICK":
			slash(c, PINK, 0.9, -0.6)
			stars(c, PINK, 12)
			stars(c, GOLD, 5)
			ring(e.global_position, 2.0, PINK)
			light(c, PINK)
		"sheepy:FLURRY":
			slash(c, STEEL, 0.75, 0.7, false, 0.25)
			get_tree().create_timer(0.06).timeout.connect(slash.bind(c, STEEL, 0.75, -0.7 + PI, false, 0.25))
			sparks(c, GOLD, 16)
		"rudolph:CHARGE":
			stars(c, GOLD, 10)
			ring(e.global_position, 2.0, FIRE)
			clouds(e.global_position + Vector3(0, 0.2, 0), Color(0.55, 0.47, 0.4), 6, 0.25)
			light(c, Color(1.0, 0.35, 0.2))
		"hedwig:DIVE":
			flat_bits(c, Color(1, 1, 1), 14, 0.16, Vector2(2, 5), 1.0, 1.2)
		"haneda:SLICE":
			sparks(c, Color(0.9, 0.95, 1.0), 14, Vector2(4, 9))
			light(c, Color(1, 1, 1), 3.0)


## One tick of an area attack. Return true to replace the generic ring + burst.
func aoe_tick(t, ab: Dictionary, fx: Dictionary) -> bool:
	var p: Vector3 = t.global_position
	var r: float = fx["radius"]
	var near := _enemies_near(p, r + 0.5)
	match key(t, ab):
		"ellen:WHIRL":
			slash(p + Vector3(0, 0.6, 0), PINK, r * 0.75, randf() * TAU, true, 0.3)
			flat_bits(p + Vector3(0, 0.8, 0), Color(1.0, 0.78, 0.88), 10, 0.13, Vector2(3, 5), 0.5, 1.0)
			return true
		"ellen:100 KICKS":
			if r > 3.0:
				ring(p, r, GOLD, 0.6)
				ring(p, r * 0.7, Color(1, 1, 1), 0.4)
				stars(p + Vector3(0, 1, 0), GOLD, 24, Vector2(5, 10))
				light(p, GOLD, 6.0, 8.0)
				FX.shake(0.5)
			else:
				for e in near.slice(0, 2):
					var c := _chest(e) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0)
					slash(c, [PINK, Color(1, 1, 1), Color(1.0, 0.7, 0.85)].pick_random(), 0.5, randf() * TAU, false, 0.2)
					stars(c, PINK, 3)
			return true
		"william:ERUPTION":
			cracks(p, PURPLE, 10, r * 0.8)
			ring(p, r * 1.1, PURPLE, 0.7)
			light(p, PURPLE, 7.0, 10.0)
			clouds(p + Vector3(0, 0.2, 0), Color(0.15, 0.06, 0.25), 10, 0.4, Vector2(2, 4))
			var fwd: Vector3 = t._forward()
			var i := 0
			for d in [1.2, 2.3, 3.4, 4.4]:
				pillar(p + fwd.rotated(Vector3.UP, randf_range(-0.6, 0.6)) * d, PURPLE, 3.2, i * 0.07)
				i += 1
			for e in near:
				pillar(e.global_position, PURPLE, 3.6, 0.1)
			FX.shake(0.7)
			return true
		"sheepy:FLURRY":
			ring(p, r, STEEL, 0.35)
			sparks(p + Vector3(0, 0.6, 0), GOLD, 10)
			return true
		"snowy:FROST":
			disc(p, r, Color(0.6, 0.85, 1.0, 0.35), 1.0)
			ring(p, r, ICE, 0.7)
			for i in 12:
				var a := TAU * i / 12.0 + randf_range(-0.2, 0.2)
				spike(p + Vector3(cos(a), 0, sin(a)) * randf_range(r * 0.5, r), Color(0.8, 0.95, 1.0), randf_range(0.4, 0.8), 0.9, i * 0.02)
			flat_bits(p + Vector3(0, 1, 0), Color(0.92, 0.97, 1.0), 14, 0.08, Vector2(1, 3), 0.4, 1.4)
			return true
		"snowy:BLIZZARD":
			for e in near:
				spike(e.global_position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), Color(0.8, 0.95, 1.0), randf_range(0.7, 1.1), 0.7)
			return true
		"smanbow:DARK NOVA":
			var c := p + Vector3(0, 1.0, 0)
			ring(p, r, PURPLE, 0.8)
			ring(p, r * 0.8, Color(1.0, 0.55, 0.85), 0.7, 0.05)
			ring(p, r * 0.6, Color(0.5, 0.8, 1.0), 0.6, 0.1)
			sparks(c, PURPLE, 26, Vector2(6, 12))
			stars(c, Color(1.0, 0.8, 1.0), 12, Vector2(4, 8))
			light(c, PURPLE, 8.0, 12.0)
			FX.shake(0.6)
			return true
		"waddle:SECRET WEAPON":
			haze(p + Vector3(0, 0.45, 0), Color(0.33, 0.34, 0.15, 0.75), 14, 1.7, 0.5, Vector2(2.0, 6.0), 1.8)
			for k in 7:
				var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
				Rounds.pellet(t, p + Vector3(0, 0.35, 0), p + way * randf_range(1.5, r) + Vector3(0, randf_range(0.05, 0.7), 0), 1.6)
			SFX.at("blast_wet", p, -4.0 if t.controlled else -12.0, 0.1, false, 0.1)
			FX.shake(0.15)
			return true
		"bruno:POUNCE", "snorlax:BODY SLAM":
			var big: bool = t.kit_id == "snorlax"
			var col := CREAM if big else Color(0.85, 0.75, 0.58)
			clouds(p + Vector3(0, 0.15, 0), col, 12 if big else 9, 0.35 if big else 0.28, Vector2(2.5, 5.0), 1.0, 0.1)
			cracks(p, Color(0.45, 0.36, 0.26), 7, r)
			FX.particles(p + Vector3(0, 0.2, 0), "chunk", FX._mat(Color(0.45, 0.38, 0.3)), 8, 0.1, Vector2(3, 7), 16.0, 0.9, 50.0)
			ring(p, r * 1.3, col, 0.5)
			if big:
				ring(p, r * 1.8, col, 0.7, 0.12)
				ring(p, r * 2.3, col, 0.8, 0.24)
			FX.shake(0.8 if big else 0.55)
			return true
		"bruno:GROWL":
			sound_waves(t, Color(1.0, 0.65, 0.3), 6, r)
			for e in near:
				label(_chest(e) + Vector3(0, 0.9, 0), "!", GOLD, 90, 0.4, 0.8)
			FX.shake(0.25)
			return true
		"hedwig:SCREECH":
			sound_waves(t, Color(0.95, 0.97, 1.0), 8, r)
			for e in near:
				label(_chest(e) + Vector3(0, 0.9, 0), "!", GOLD, 90, 0.4, 0.8)
			FX.shake(0.3)
			return true
		"hedwig:TALON STORM", "edith:SCRATCH":
			var col := Color(1, 1, 1) if t.kit_id == "hedwig" else Color(0.88, 0.72, 1.0)
			for e in near.slice(0, 2):
				claws(_chest(e) + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0), col, randf_range(-1.5, 1.5), 0.7)
				if t.kit_id == "edith":
					clouds(_chest(e), Color(0.7, 0.68, 0.78), 2, 0.08, Vector2(0.5, 1.5), 0.6, 0.0)
			return true
		"edith:POUNCE":
			for e in near:
				claws(_chest(e), Color(0.88, 0.72, 1.0), -0.9, 1.0)
				clouds(_chest(e), Color(0.7, 0.68, 0.78), 3, 0.08, Vector2(0.5, 1.5), 0.6, 0.0)
			return true
		"vanilia:NUNCHUCKS":
			slash(p + Vector3(0, 0.7, 0), CREAM, r * 0.8, randf() * TAU, true, 0.25)
			for e in near:
				sparks(_chest(e), Color(1.0, 0.95, 0.8), 8)
			return true
		"rocket:ROBO ARMS":
			slash(p + Vector3(0, 0.7, 0), Color(0.75, 0.8, 0.88), r * 0.85, randf() * TAU, true, 0.25)
			for e in near:
				sparks(_chest(e), GOLD, 14, Vector2(4, 9))
			return true
		"snorlax:SLEEP QUAKE":
			for i in 3:
				ring(p, r * (0.6 + i * 0.3), CREAM, 0.7, i * 0.25)
			clouds(p + Vector3(0, 0.1, 0), CREAM, 10, 0.35, Vector2(2.5, 5.0), 1.0, 0.1)
			FX.shake(0.9)
			return true
		"thor:THUNDERCLAP":
			ring(p, r, CYAN, 0.5)
			ring(p, r * 0.6, Color(1, 1, 1), 0.35)
			for e in near.slice(0, 4):
				bolt(_chest(e) + Vector3(0, 6.0, 0), _chest(e), CYAN)
			light(p, CYAN, 6.0, 8.0)
			FX.shake(0.5)
			return true
		"thor:STORM CALL":
			# lightning out of the sky onto a few soldiers each crack
			var hit := near.duplicate()
			hit.shuffle()
			for e in hit.slice(0, 3):
				var c := _chest(e)
				bolt(c + Vector3(randf_range(-1, 1), 9.0, randf_range(-1, 1)), c, [CYAN, Color(1, 1, 1)].pick_random())
				sparks(c, CYAN, 10)
			if hit.is_empty():
				var a := randf() * TAU
				var spot := p + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, r)
				bolt(spot + Vector3(0, 9.0, 0), spot, CYAN)
			light(p + Vector3(0, 4, 0), CYAN, 5.0, 12.0)
			FX.shake(0.35)
			return true
		"paddington:HARD STARE":
			return true
	return false


## Called as a toy fires a shot (muzzle flashes, casings, turret shots).
func fired(t, look: String, from: Vector3, dir: Vector3) -> void:
	match look:
		"sheepy:DOUBLE TAP", "sheepy:STAMPEDE", "rocket:HACKED TURRETS":
			var muzzle := from + dir * 0.3
			if look == "rocket:HACKED TURRETS":
				var right: Vector3 = t._forward().cross(Vector3.UP)
				muzzle = t.global_position + right * [-0.9, 0.9].pick_random() + Vector3(0, 0.4, 0) + t._forward() * 0.6
			stars(muzzle, Color(1.0, 0.9, 0.55), 3, Vector2(1, 2))
			light(muzzle, Color(1.0, 0.8, 0.4), 3.0, 3.0)
			FX.particles(t.global_position + Vector3(0, 0.9, 0), "chunk", FX._mat(Color(0.9, 0.7, 0.3), 0.5), 1, 0.05, Vector2(2, 3), 12.0, 0.7, 40.0, t._forward().cross(Vector3.UP) + Vector3.UP)


## Custom body + trail for a projectile. Return true when handled.
func projectile(p, look: String) -> bool:
	match look:
		"william:DARK FIST":
			_core(p, Color(0.08, 0.03, 0.14), 0.18, 0.0)
			_core(p, PURPLE, 0.28, 0.0, true)
			_smoke_trail(p, Color(0.16, 0.06, 0.26))
			return true
		"smanbow:BLAST":
			var mi := _core(p, Color(1, 0.5, 0.8), 0.15, 3.0)
			var mat: StandardMaterial3D = mi.material_override.duplicate()
			mi.material_override = mat
			var tw := mi.create_tween().set_loops()
			for c in [Color(1, 0.35, 0.45), Color(1, 0.85, 0.3), Color(0.4, 1, 0.5), Color(0.35, 0.7, 1), Color(0.75, 0.35, 1)]:
				tw.tween_property(mat, "emission", c, 0.08)
			_spark_trail(p, Color(1.0, 0.8, 1.0))
			return true
		"rocket:ZAP TRAP":
			var box := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.14, 0.22)
			box.mesh = bm
			box.material_override = FX._mat(Color(0.3, 0.33, 0.4))
			p.body.add_child(box)
			_core(p, CYAN, 0.05, 6.0).position.y = 0.1
			return true
		"paddington:MARMALADE":
			var jar := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.1
			cm.bottom_radius = 0.1
			cm.height = 0.24
			jar.mesh = cm
			jar.material_override = FX._mat(Color(1.0, 0.6, 0.12), 0.8)
			p.body.add_child(jar)
			var lid := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.11
			lm.bottom_radius = 0.11
			lm.height = 0.06
			lid.mesh = lm
			lid.position.y = 0.14
			lid.material_override = FX._mat(Color(0.8, 0.18, 0.18))
			p.body.add_child(lid)
			p.spin = 10.0
			return true
		"haneda:KNIFE FAN", "haneda:OMAKASE":
			var blade := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 0.012, 0.3)
			blade.mesh = bm
			blade.material_override = FX._mat(Color(0.9, 0.93, 1.0), 1.5)
			p.body.add_child(blade)
			var handle := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(0.045, 0.03, 0.14)
			handle.mesh = hm
			handle.position.z = 0.2
			handle.material_override = FX._mat(Color(0.25, 0.17, 0.12))
			p.body.add_child(handle)
			p.spin = 25.0
			return true
	return false


func _core(p, col: Color, r: float, glow: float, add := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.material_override = umat(Color(col, 0.35), true) if add else FX._mat(col, glow)
	p.body.add_child(mi)
	return mi


func _smoke_trail(p, col: Color) -> void:
	var c := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.1
	s.height = 0.2
	s.radial_segments = 6
	s.rings = 3
	s.material = umat(Color(col, 0.7), false)
	c.mesh = s
	c.amount = 20
	c.lifetime = 0.45
	c.local_coords = false
	c.gravity = Vector3(0, 0.5, 0)
	c.initial_velocity_max = 0.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.1))
	c.scale_amount_curve = curve
	p.add_child(c)


func _spark_trail(p, col: Color) -> void:
	var c := CPUParticles3D.new()
	c.mesh = FX._shape("star", 0.08)
	c.mesh.material = umat(col * 1.6, true)
	c.amount = 16
	c.lifetime = 0.4
	c.local_coords = false
	c.spread = 180.0
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 0.3
	c.initial_velocity_max = 1.0
	c.angular_velocity_min = -300
	c.angular_velocity_max = 300
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	c.scale_amount_curve = curve
	p.add_child(c)


## Where a projectile lands or hits. Return true to replace the generic burst.
func impact(look: String, pos: Vector3, radius: float) -> bool:
	match look:
		"william:DARK FIST":
			implode(pos, 1.0, PURPLE)
			get_tree().create_timer(0.12).timeout.connect(func():
				sparks(pos, PURPLE, 16, Vector2(4, 9))
				clouds(pos, Color(0.15, 0.06, 0.25), 5, 0.25)
				light(pos, PURPLE, 5.0))
			return true
		"snowy:SNOWBALL":
			clouds(pos, Color(0.96, 0.98, 1.0), 7, 0.22, Vector2(1, 2.5), 0.7, 0.0)
			FX.particles(pos, "shard", FX._mat(ICE, 1.0), 10, 0.06, Vector2(3, 6), 8.0, 0.5, 180.0, Vector3.UP, false, true)
			for i in 4:
				spike(pos + Vector3(randf_range(-0.35, 0.35), -pos.y, randf_range(-0.35, 0.35)), Color(0.8, 0.95, 1.0), randf_range(0.5, 0.9), 1.6)
			return true
		"rudolph:BOMB":
			explosion(pos, 1.0)
			return true
		"rudolph:CARPET BOMB":
			explosion(pos, 0.75)
			return true
		"smanbow:BLAST":
			var i := 0
			for c in [Color(1, 0.35, 0.45), Color(1, 0.85, 0.3), Color(0.4, 1, 0.5), Color(0.35, 0.7, 1), Color(0.75, 0.35, 1)]:
				ring(pos, radius * (0.6 + i * 0.15), c, 0.45, i * 0.04)
				i += 1
			stars(pos, Color(1, 0.9, 1), 12)
			light(pos, Color(1, 0.6, 0.9), 4.0)
			return true
		"rocket:ZAP TRAP":
			var g := Vector3(pos.x, 0.1, pos.z)
			ring(g, radius, CYAN, 0.5)
			light(g, CYAN, 5.0, 7.0)
			for e in _enemies_near(g, radius + 0.5):
				bolt(g + Vector3(0, 0.3, 0), _chest(e), CYAN, 0.4)
				sparks(_chest(e), CYAN, 8)
			return true
		"paddington:MARMALADE":
			FX.particles(pos, "ball", FX._mat(Color(1.0, 0.58, 0.1), 0.6), 16, 0.07, Vector2(2, 5), 12.0, 0.8, 120.0)
			disc(Vector3(pos.x, 0, pos.z), radius * 0.7, Color(1.0, 0.55, 0.1, 0.55), 2.2, false)
			return true
		"haneda:KNIFE FAN", "haneda:OMAKASE":
			sparks(pos, Color(0.9, 0.95, 1.0), 10)
			slash(pos, Color(0.9, 0.95, 1.0), 0.35, randf() * TAU, false, 0.15)
			return true
		"vanilia:CARROT RAIN":
			clouds(Vector3(pos.x, 0.1, pos.z), Color(0.5, 0.42, 0.32), 4, 0.15, Vector2(0.5, 1.5), 0.6, 0.0)
	return false


## Drawn once behind the loading cover so phones prepare every look up front.
func warm_up(pos: Vector3) -> void:
	var dummy := Node3D.new()
	_scene().add_child(dummy)
	dummy.global_position = pos
	bubble(dummy, CYAN, 0.9)
	get_tree().create_timer(1.0).timeout.connect(dummy.queue_free)
	slash(pos, PINK, 1.0, 0.0)
	slash(pos, PINK, 1.0, 0.0, true)
	disc(pos, 1.0, ICE)
	disc(pos, 1.0, Color(0, 0, 0, 0.5), 0.5, false)
	spike(pos, ICE)
	pillar(pos, PURPLE)
	clouds(pos, STINK, 2)
	sparks(pos, GOLD, 2)
	stars(pos, PINK, 2)
	flat_bits(pos, PINK, 2)
	label(pos, "Z", Color.WHITE)
	cracks(pos, PURPLE, 2, 1.0)
	bolt(pos, pos + Vector3(1, 0, 0), CYAN, 0.2)
	claws(pos, PINK)
	explosion(pos, 0.3)
	for k in ["fish", "onion", "sandwich", "sushi"]:
		var it := _mesh_item(k)
		_scene().add_child(it)
		it.global_position = pos
		get_tree().create_timer(0.3).timeout.connect(it.queue_free)
