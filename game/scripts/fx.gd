extends Node
## Game-feel helpers shared by everything: hit-stop, camera shake,
## stuffing puffs and floating damage numbers.

var camera_rig = null  # untyped: calls add_trauma() on the camera script
var _hitstop_active := false
var next_level := ""  # set by the menu's Travel buttons before reloading
const SAVE_PATH := "user://progress.cfg"


func _init() -> void:
	Letters.use()


func _ready() -> void:
	# every round mesh that enters the game gets sensible detail (see Perf.trim)
	get_tree().node_added.connect(_on_node_added)


var lite := false  # set by main: phone/web look
var loaded := false  # set by main once the level is on screen


func _on_node_added(n: Node) -> void:
	# on phones, effects don't add flashes of real light: each one is an extra pass over
	# everything nearby. Their glowing meshes still sell the hit.
	if lite and loaded and n is OmniLight3D:
		(n as OmniLight3D).visible = false
	elif n is MeshInstance3D:
		Perf.trim((n as MeshInstance3D).mesh)
	elif n is CPUParticles3D:
		Perf.trim((n as CPUParticles3D).mesh)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
		Perf.trim((n as MultiMeshInstance3D).multimesh.mesh)


## Story progress (unlocks codex entries). Kept on the device.
signal chapter_done(key: String, first: bool)  # main.gd puts up the end card

func unlock(key: String) -> void:
	chapter_done.emit(key, not unlocked(key))
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("unlocks", key, true)
	cfg.save(SAVE_PATH)


func set_setting(key: String, value) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("settings", key, value)
	cfg.save(SAVE_PATH)


func get_setting(key: String, default = null):
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return default
	return cfg.get_value("settings", key, default)


func unlocked(key: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	return cfg.get_value("unlocks", key, false)


func hitstop(duration: float, time_scale: float = 0.05) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = time_scale
	# ignore_time_scale = true, so the pause lasts real time
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


var shake_scale := 1.0  # the player's setting (settings.gd)

func shake(amount: float) -> void:
	if camera_rig:
		camera_rig.add_trauma(amount * shake_scale)


func puff(pos: Vector3, color: Color, amount: int = 14, size: float = 0.07) -> void:
	var p := CPUParticles3D.new()
	# stuffing: little felt-shaded tufts
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = Plush.fabric(color, 0.4)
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


# ---------- elements: every toy's hits look and feel different ----------
# karate (pink stars) · dark (purple shards + smoke) · fire (explosion) · ice (shards + frost)
# stink (lingering green cloud) · carrot (orange chunks + leaves) · dust (dust + rocks)
# gun (sparks) · magic (sparkles)

var hud = null  # untyped: calls flash() on the HUD

const EL_COLOR := {
	"karate": Color(1.0, 0.45, 0.7), "dark": Color(0.65, 0.25, 1.0), "fire": Color(1.0, 0.55, 0.15),
	"ice": Color(0.6, 0.9, 1.0), "stink": Color(0.55, 0.9, 0.2), "carrot": Color(1.0, 0.5, 0.1),
	"dust": Color(0.85, 0.75, 0.58), "gun": Color(1.0, 0.85, 0.4), "magic": Color(1.0, 0.6, 0.9),
	"powder": Color(0.3, 1.0, 0.55),
}
const EL_WORDS := {
	"karate": ["THWACK!", "HI-YAH!", "WHAP!"], "dark": ["DOOM!", "KRAKK!"], "fire": ["BOOM!", "KA-BOOM!"],
	"ice": ["FREEZE!", "CRACK!"], "stink": ["PEE-YEW!", "STINKY!"], "carrot": ["CRUNCH!", "THUNK!"],
	"dust": ["THUD!", "BONK!", "WHUMP!"], "gun": ["BANG!", "POW!"], "magic": ["ZING!", "SHIMMER!"],
	"powder": ["FZZT!"],
}


func el_color(el: String) -> Color:
	return EL_COLOR.get(el, Color.WHITE)


## A short burst of light at a point, so impacts light up the toys and sand around them.
func flash(pos: Vector3, color: Color, energy := 4.0, radius := 6.0, duration := 0.25) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	get_tree().current_scene.add_child(l)
	l.global_position = pos + Vector3(0, 0.6, 0)
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, duration)
	t.tween_callback(l.queue_free)


func _mat(color: Color, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	m.roughness = 1.0
	return m


func _shape(kind: String, size: float) -> Mesh:
	match kind:
		"shard":
			var b := BoxMesh.new()
			b.size = Vector3(size * 0.35, size * 2.2, size * 0.35)
			return b
		"chunk":
			var c := BoxMesh.new()
			c.size = Vector3.ONE * size
			return c
		"star":
			var p := PrismMesh.new()
			p.size = Vector3(size, size, size * 0.3)
			return p
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = 8
	s.rings = 4
	return s


var _soft_tex: Texture2D
var _soft_mats := {}
var _soft_quads := {}


## A round, soft-edged dot: what smoke, dust, glows and energy balls are drawn with.
func soft_texture() -> Texture2D:
	if _soft_tex:
		return _soft_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)  # smooth falloff
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	_soft_tex = ImageTexture.create_from_image(img)
	return _soft_tex


## The camera-facing soft version of a particle material (keeps its colour and glow).
func soft_mat(src: Material) -> StandardMaterial3D:
	if _soft_mats.has(src):
		return _soft_mats[src]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = soft_texture()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	var c := Color.WHITE
	if src is BaseMaterial3D:
		var b := src as BaseMaterial3D
		c = b.albedo_color
		m.blend_mode = b.blend_mode
		if b.emission_enabled and b.emission_energy_multiplier > 0.0:
			# glowing balls become additive light blobs
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			c = Color(b.emission * minf(b.emission_energy_multiplier * 0.35, 1.2), b.albedo_color.a)
		elif b.blend_mode == BaseMaterial3D.BLEND_MODE_MIX:
			c.a = minf(c.a, 0.85)
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true  # particles can tint/fade through their colour
	_soft_mats[src] = m
	return m


## One configurable particle burst. Shapes: ball (soft camera-facing puff), shard, chunk, star.
func particles(pos: Vector3, shape: String, mat: Material, amount: int, size: float,
		speed: Vector2, gravity: float, lifetime: float, spread := 180.0, dir := Vector3.UP,
		grow := false, align := false, emit_radius := 0.0) -> void:
	var p := CPUParticles3D.new()
	var mesh: Mesh
	if shape == "ball":
		mesh = _soft_quads.get(size)
		if mesh == null:
			var q := QuadMesh.new()
			q.size = Vector2.ONE * size * 2.6
			_soft_quads[size] = q
			mesh = q
		mat = soft_mat(mat)
		align = false
	else:
		mesh = _shape(shape, size)
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = lifetime
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector3(0, -gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.particle_flag_align_y = align
	if emit_radius > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = emit_radius
	var curve := Curve.new()
	if grow:
		curve.add_point(Vector2(0, 0.4))
		curve.add_point(Vector2(0.4, 1.0))
		curve.add_point(Vector2(1, 0.0))
	else:
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	if shape == "ball":
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = g
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)


## The signature look of an element at a point. big = ability / explosion sized.
func burst(pos: Vector3, el: String, big := false) -> void:
	var c := el_color(el)
	var k := 1.6 if big else 1.0
	match el:
		"karate":
			particles(pos, "star", _mat(c, 2.5), int(10 * k), 0.08, Vector2(3, 6) * k, 2.0, 0.4)
			particles(pos, "star", _mat(Color.WHITE, 2.0), int(5 * k), 0.06, Vector2(4, 7) * k, 2.0, 0.3)
		"dark":
			particles(pos, "shard", _mat(c, 3.0), int(12 * k), 0.06, Vector2(2, 5) * k, -3.0, 0.6, 60.0, Vector3.UP, false, true)
			particles(pos, "ball", _mat(Color(0.15, 0.05, 0.25), 0.0, 0.6), int(8 * k), 0.25 * k, Vector2(0.5, 1.5), -0.5, 0.9, 180.0, Vector3.UP, true)
		"fire":
			particles(pos, "ball", _mat(Color(1.0, 0.75, 0.3), 4.0), int(14 * k), 0.22 * k, Vector2(1, 3) * k, -1.0, 0.45, 180.0, Vector3.UP, true)
			particles(pos, "ball", _mat(c, 3.0), int(18 * k), 0.04, Vector2(6, 11) * k, 12.0, 0.6, 70.0, Vector3.UP, false, true)
			particles(pos, "ball", _mat(Color(0.25, 0.22, 0.22), 0.0, 0.55), int(10 * k), 0.3 * k, Vector2(0.5, 1.5), -1.2, 1.2, 180.0, Vector3.UP, true)
		"ice":
			particles(pos, "shard", _mat(c, 1.5), int(14 * k), 0.07, Vector2(3, 7) * k, 9.0, 0.6, 90.0, Vector3.UP, false, true)
			particles(pos, "ball", _mat(Color(0.9, 0.97, 1.0), 0.3, 0.45), int(8 * k), 0.2 * k, Vector2(0.3, 1.0), 0.0, 0.8, 180.0, Vector3.UP, true)
		"stink":
			particles(pos, "ball", _mat(c, 0.6, 0.55), int(14 * k), 0.3 * k, Vector2(0.3, 1.2) * k, -0.4, 1.8, 180.0, Vector3.UP, true, false, 0.8 * k)
			particles(pos, "ball", _mat(Color(0.2, 0.25, 0.1)), int(8 * k), 0.025, Vector2(1, 2), -0.5, 1.6, 180.0)  # flies
		"carrot":
			particles(pos, "chunk", _mat(c, 0.5), int(12 * k), 0.07, Vector2(3, 6) * k, 12.0, 0.7, 80.0)
			particles(pos, "shard", _mat(Color(0.3, 0.8, 0.3), 0.5), int(6 * k), 0.05, Vector2(2, 4) * k, 6.0, 0.7, 80.0)
		"dust":
			particles(pos, "ball", _mat(c, 0.0, 0.6), int(12 * k), 0.25 * k, Vector2(2, 4) * k, 0.0, 0.8, 85.0, Vector3.UP, true)
			particles(pos, "chunk", _mat(Color(0.45, 0.42, 0.42)), int(8 * k), 0.08, Vector2(4, 7) * k, 16.0, 0.8, 60.0)
		"gun":
			particles(pos, "ball", _mat(c, 4.0), int(10 * k), 0.025, Vector2(4, 8), 10.0, 0.3, 60.0, Vector3.UP, false, true)
		"magic":
			particles(pos, "star", _mat(c, 3.0), int(14 * k), 0.06, Vector2(1, 4) * k, -1.0, 0.8, 180.0)
			particles(pos, "star", _mat(Color(0.6, 0.85, 1.0), 3.0), int(8 * k), 0.05, Vector2(1, 3) * k, -1.0, 0.8, 180.0)
		_:
			puff(pos, c, 10)
	flash(pos, c, 5.0 if big else 2.5, 7.0 if big else 4.0)
	SFX.at("el_" + el, pos, 2.0 if big else -3.0)


## A comic-book impact word that pops and floats up.
func word(pos: Vector3, el: String, big := false) -> void:
	var options: Array = EL_WORDS.get(el, ["POW!"])
	var l := Label3D.new()
	l.text = options.pick_random()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 110 if big else 80
	l.outline_size = 22
	l.outline_modulate = Color(0.08, 0.03, 0.12)
	l.modulate = el_color(el).lightened(0.25)
	l.pixel_size = 0.004
	l.rotation.z = randf_range(-0.25, 0.25)
	get_tree().current_scene.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.4, 0.4), 0.4, 0)
	l.scale = Vector3.ONE * 0.3
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector3.ONE * 1.25, 0.08)
	t.tween_property(l, "scale", Vector3.ONE, 0.08)
	t.tween_interval(0.25)
	t.set_parallel(true)
	t.tween_property(l, "global_position", l.global_position + Vector3(0, 0.6, 0), 0.35)
	t.tween_property(l, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(l.queue_free)


## Full-screen colour flash and a camera zoom punch, for ultimates.
func big_moment(color: Color) -> void:
	SFX.play("ult", 0.0, 0.0, 0.3)
	if hud:
		hud.flash(color)
	if camera_rig:
		camera_rig.punch(10.0)
	shake(0.6)
