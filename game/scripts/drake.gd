extends Node
## Dragon's body, traced from photos of the real toy (photos/dragon) in models_src/dragon.sculta and
## stuffed, stitched and skinned by models_src/dragon_finish.py, with a
## joint in his jaw, wings (two halves each), tail (three links), paws, claws and feet. toy.gd calls pose()
## every frame with the plain toy pose and gets a dragon's back; a Dragon nobody plays (free roam's friend,
## the palace steps) breathes and flicks his tail on his own.

static var _mesh := {}
static var _skin: StandardMaterial3D
const EMBER := Color(1.0, 0.42, 0.1)
## Where each joint sits: the same numbers as the last move() of each part in dragon.sculta.
const HEAD := Vector3(0, 0.74, 0)
const JAW := Vector3(0, -0.011, -0.1)
const WING := Vector3(0.048, 0.565, 0.075)
const ELBOW := Vector3(0.152, 0, 0)
const TAIL := [Vector3(0, 0.125, 0.1), Vector3(0, 0.027, 0.15), Vector3(0, 0.088, 0.135)]
const ARM := Vector3(0.137, 0.482, 0.0)
const FOOT := Vector3(0.165, 0.065, -0.06)
const TIPS := [Vector3(-0.036, -0.245, -0.085), Vector3(0.012, -0.262, -0.1), Vector3(0.062, -0.24, -0.08)]

var body: Node3D
var belly: Node3D
var head: Node3D
var jaw: Node3D
var mouth: Node3D
var smoke: CPUParticles3D  # curls from his nostrils while his fire cools down
var wings: Array[Node3D] = []
var elbows: Array[Node3D] = []
var tail: Array[Node3D] = []
var feet: Array[Node3D] = []
var claws: Array[Node3D] = []
var claw_mat: StandardMaterial3D
var flame: Node3D  # the fire itself, made the first time he breathes
var flame_light: OmniLight3D
var roar: AudioStreamPlayer3D

var clock := randf() * TAU
var rage := 0.0  # 0..1: claws out
var breath := 0.0  # 0..1: breathing fire
var gulp := 0.0  # 0..1: the big breath in before the fire
var driven := false


static func build(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/drake.gd").new()
	a.name = "Drake"
	a._make(root, spec)
	root.add_child(a)
	root.set_meta("rig_anim", a)
	return root


## His parts and his skin, both made by models_src/dragon_finish.py from photos of the real toy.
static func _load() -> void:
	if _skin != null:
		return
	var sc: Node = (load("res://models/parts/dragon.glb") as PackedScene).instantiate()
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		_mesh[str(mi.name)] = mi.mesh
	sc.free()
	_skin = StandardMaterial3D.new()
	_skin.albedo_texture = load("res://models/parts/dragon_skin.webp")
	_skin.normal_enabled = true
	_skin.normal_texture = load("res://models/parts/dragon_bump.webp")
	_skin.roughness = 1.0
	_skin.metallic_specular = 0.12
	_skin.rim_enabled = true
	_skin.rim = 0.4
	_skin.rim_tint = 0.6
	_skin.albedo_color = Color(1.08, 1.08, 1.08)
	# cloth lets some light through: without it he goes black with the sun behind him
	_skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_skin.backlight_enabled = true
	_skin.backlight = Color(0.05, 0.06, 0.05)
	Plush.rounder(_skin)
	if OS.has_feature("web") or OS.has_feature("mobile") or OS.get_environment("SOFO_LITE") == "1":
		return
	# computers also get the pile itself: thin layers grown out of the skin, each keeping only the longer tufts
	var sh := Shader.new()
	sh.code = PILE
	var last: Material = _skin
	for i in 5:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("skin", _skin.albedo_texture)
		m.set_shader_parameter("layer", (i + 1) / 5.0)
		last.next_pass = m
		last = m


const PILE := """
shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float layer = 0.2;

void vertex() {
	VERTEX += NORMAL * layer * 0.0048 + vec3(0.0, -0.0016, 0.0) * layer * layer;
}

void fragment() {
	vec4 s = texture(skin, UV);
	if (s.a < 0.12 + layer * 0.62) {
		discard;
	}
	ALBEDO = s.rgb * mix(1.0, 1.28, layer);
	ROUGHNESS = 1.0;
	RIM = 0.4;
	RIM_TINT = 0.6;
	BACKLIGHT = vec3(0.05, 0.06, 0.05);
}
"""


static func _put(parent: Node3D, id: String, mat: Material = null) -> MeshInstance3D:
	_load()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[id]
	mi.material_override = mat if mat else _skin
	parent.add_child(mi)
	return mi


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _make(root: Node3D, spec: Dictionary) -> void:
	body = Plush._frame(root, spec.get("hip", 0.3))
	_put(body, "drake_body")
	belly = _put(body, "drake_belly")
	head = _joint(body, HEAD)
	_put(head, "drake_head")
	_put(head, "drake_eyes", Plush.gloss(Color(0.02, 0.02, 0.025)))
	jaw = _joint(head, JAW)
	_put(jaw, "drake_jaw")
	mouth = _joint(head, Vector3(0, 0.0, -0.33))

	# the left side is the right side in a mirror, so both take the same turns
	for side in [-1.0, 1.0]:
		var m := _joint(body, WING * Vector3(side, 1, 1))
		m.scale = Vector3(side, 1, 1) * 0.95
		var w := _joint(m, Vector3.ZERO)
		_put(w, "drake_wing_a")
		var e := _joint(w, ELBOW)
		_put(e, "drake_wing_b")
		wings.append(w)
		elbows.append(e)

	var at: Node3D = body
	for i in 3:
		at = _joint(at, TAIL[i])
		_put(at, ["drake_tail_a", "drake_tail_b", "drake_tail_c"][i])
		tail.append(at)

	claw_mat = StandardMaterial3D.new()
	claw_mat.albedo_color = Color(1.0, 0.72, 0.4)
	claw_mat.roughness = 0.3
	claw_mat.emission_enabled = true
	claw_mat.emission = EMBER
	claw_mat.emission_energy_multiplier = 0.0
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := _joint(body, ARM * Vector3(side, 1, 1))
		var m := _joint(arm, Vector3.ZERO)
		m.scale.x = side
		_put(m, "drake_arm")
		for k in 3:
			var c := _joint(m, TIPS[k])
			c.rotation = Vector3(0.3, 0, (k - 1) * 0.2)
			_put(c, "drake_claw", claw_mat).scale = Vector3(0.18, 0.27, 0.18)
			c.visible = false
			claws.append(c)
		arm.rotation = Vector3(0.1, 0, side * 0.42)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		var f := _joint(body, FOOT * Vector3(side, 1, 1))
		f.scale.x = side
		_put(f, "drake_foot")
		feet.append(f)
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("ears", [] as Array[Node3D])


func _process(delta: float) -> void:
	if driven or not is_instance_valid(belly) or belly.get_parent() != body:
		return  # a toy is moving him, or a chapter has baked him into one still mesh
	clock += delta
	_limbs(delta, 0.0, 0.0, 0.0, 0.0)


## The plain toy pose in (lean, height, arms), a dragon's out. t is the toy.
func pose(t, p: Dictionary, delta: float) -> Dictionary:
	driven = true
	var clawed: bool = t.channels.has("claws")
	var fire: bool = t.channels.has("flame") and t.flame_lit
	var inhale: bool = t.state == t.S.ABILITY and t.ability.get("channel", "") == "flame" and not fire
	rage = move_toward(rage, 1.0 if clawed else 0.0, delta * (5.0 if clawed else 3.0))
	breath = move_toward(breath, 1.0 if fire else 0.0, delta * 9.0)
	gulp = move_toward(gulp, 1.0 if inhale else 0.0, delta * (6.0 if inhale else 12.0))
	var flat := Vector2(t.velocity.x, t.velocity.z).length()
	var run := clampf(flat / maxf(t.speed, 0.1), 0.0, 1.3) if t.state == t.S.FREE else 0.0
	clock += delta * (1.0 + 0.8 * rage)
	var stride: float = t.anim_t
	var piv: Vector3 = p["piv"]
	var y: float = p["y"]
	var l: Vector3 = p["l"]
	var r: Vector3 = p["r"]
	var flap := 0.0

	match t.state:
		t.S.FREE:
			l = Vector3(l.x + 0.1, 0, -0.42)  # his paws rest just in front, as on the toy
			r = Vector3(r.x + 0.1, 0, 0.42)
			# a waddle: his weight rolls from foot to foot
			piv.z += sin(stride) * 0.09 * run * (1.0 - rage)
			if rage > 0.0:
				# claws out: a low crouch, paws wide and twitching; running turns into bounds
				piv.x -= rage * (0.26 + 0.12 * run)
				y += rage * run * absf(sin(stride)) * 0.09 - rage * 0.025
				var tw := sin(clock * 23.0) * 0.05
				l = l.lerp(Vector3(0.95 + tw + sin(stride) * 0.75 * run, 0.0, -0.7), rage)
				r = r.lerp(Vector3(0.95 - tw - sin(stride) * 0.75 * run, 0.0, 0.7), rage)
		t.S.ATTACK:
			if clawed:
				var a: Dictionary = t.attack
				var s := smoothstep(0.0, 1.0, clampf(t.state_t / maxf(a["start"] + a["active"], 0.01), 0.0, 1.0))
				var high := Vector3(2.7, 0, 1.0)  # up and out...
				var low := Vector3(0.75, 0, -0.85)  # ...and raked down across him
				var guard := Vector3(0.6, 0, 0.9)
				piv = Vector3(lerpf(-0.1, -0.55, s), 0, 0)
				match int(a["arm"]):
					0:
						l = _mirror(high.lerp(low, s))
						r = guard
						piv.y = lerpf(0.55, -0.6, s)
						piv.z = lerpf(0.15, -0.15, s)
					1:
						r = high.lerp(low, s)
						l = _mirror(guard)
						piv.y = lerpf(-0.55, 0.6, s)
						piv.z = lerpf(-0.15, 0.15, s)
					_:
						r = high.lerp(low, s)
						l = _mirror(r)
						y += sin(s * PI) * 0.28
				flap = sin(s * PI)
		t.S.ABILITY:
			match t.ability.get("channel", ""):
				"claws":  # hunches over his paws, then flings them open
					var u := clampf(t.state_t / maxf(t.ability["dur"], 0.01), 0.0, 1.0)
					if u < 0.5:
						piv = Vector3(-0.5, 0, 0)
						l = Vector3(1.5, 0, 0.7)
						r = Vector3(1.5, 0, -0.7)
					else:
						piv = Vector3(0.28, 0, 0)
						l = Vector3(1.1, 0, -1.5)
						r = Vector3(1.1, 0, 1.5)
						flap = 1.0
				"flame":
					piv = Vector3(0.24, 0, 0)
					l = Vector3(-0.3, 0, -0.9)
					r = Vector3(-0.3, 0, 0.9)
		t.S.DODGE, t.S.FINISHER:
			flap = 0.6
	if breath > 0.0 and t.state in [t.S.FREE, t.S.ATTACK, t.S.HIT]:
		# leaning into the fire, shaken by it
		piv.x = lerpf(piv.x, -0.2 + sin(clock * 47.0) * 0.012, breath)
		if t.state == t.S.FREE and rage < 0.5:
			l = l.lerp(Vector3(-0.75, 0, -0.75), breath)
			r = r.lerp(Vector3(-0.75, 0, 0.75), breath)
	_limbs(delta, run, stride, flap, 1.0 if t.state == t.S.KO else 0.0)
	return {"piv": piv, "y": y, "l": l, "r": r}


func _mirror(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, -v.z)


## Everything the plain toys don't have: jaw, fins, wings, tail, claws, feet.
func _limbs(delta: float, run: float, stride: float, flap: float, ko: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var idle := sin(clock * 1.9)
	# breathing, and the big gulp of air before the fire
	belly.scale = Vector3(1.0 + 0.004 * idle + 0.03 * gulp, 1.0, 1.0 + 0.02 * idle + 0.14 * gulp)
	# the head looks about, stays level when he crouches, and snaps back then forward for the fire
	var look := sin(clock * 0.47) * 0.16 * (1.0 - run) * (1.0 - rage) * (1.0 - breath)
	var hx := 0.03 * idle + 0.3 * rage + 0.42 * gulp + (0.12 + sin(clock * 41.0) * 0.02) * breath - 0.4 * ko
	head.rotation = head.rotation.lerp(Vector3(hx, look, sin(clock * 0.6) * 0.04), k)
	var open := 0.24 * rage + 0.1 * gulp + (0.6 + sin(clock * 53.0) * 0.04) * breath  # shut, it's just the toy's seam
	jaw.rotation.x = lerpf(jaw.rotation.x, -minf(open, 0.82), 1.0 - exp(-24.0 * delta))
	for i in 2:
		# wings: at rest as they're sewn, folded back a little at a run, flung wide for claws and fire
		var wide := clampf(0.5 * rage + 0.9 * breath + 0.7 * gulp + flap, 0.0, 1.0) * (1.0 - ko)
		var beat := sin(stride) * 0.16 * run + sin(clock * 38.0) * 0.05 * breath + sin(clock * 6.0) * 0.07 * rage + 0.03 * idle
		wings[i].rotation = wings[i].rotation.lerp(Vector3(-0.2, lerpf(-0.27 - 0.5 * run - 0.5 * ko, -0.12, wide), lerpf(-0.13, 0.2, wide) + beat + 0.3 * flap), k)
		elbows[i].rotation = elbows[i].rotation.lerp(Vector3(0, lerpf(-0.7 * run, 0.0, wide) + beat * 0.6, 0), k)
		# feet step in turn
		var ph := stride + (0.0 if i == 0 else PI)
		var step := maxf(sin(ph), 0.0) * minf(run, 1.0)
		feet[i].position = FOOT * Vector3(-1.0 if i == 0 else 1.0, 1, 1) + Vector3(0, step * 0.06, cos(ph) * 0.07 * minf(run, 1.0))
		feet[i].rotation.x = step * 0.4
	# the tail: a wave runs down it, lazily at rest and lashing when he's angry
	for i in 3:
		var lag := clock * (1.6 + 5.5 * rage) - i * 0.9
		var sway := sin(lag) * (0.1 + 0.05 * i) * (1.0 + 0.9 * rage) - sin(stride - i * 0.7) * 0.2 * run
		var lift: float = -0.12 * rage - 0.08 * breath + 0.12 * ko  # its curl is sewn in
		tail[i].rotation = tail[i].rotation.lerp(Vector3(lift + 0.03 * idle, sway * (1.0 - ko), 0), k)
	# claws slide out past their full length, then settle
	var out := rage * (1.0 + 0.35 * sin(rage * PI))
	for c in claws:
		c.visible = rage > 0.02
		c.scale = Vector3.ONE * maxf(out, 0.01)
	claw_mat.emission_energy_multiplier = rage * (1.5 + 0.5 * sin(clock * 9.0))


# ---------- the fire ----------

## Two threads of smoke from his nostrils: his fire is spent, and has to come back.
func set_smoke(on: bool) -> void:
	if smoke == null:
		if not on:
			return
		smoke = CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.09
		q.material = _fire_mat(false)
		smoke.mesh = q
		smoke.amount = 14
		smoke.lifetime = 1.3
		smoke.local_coords = false
		smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		smoke.emission_points = PackedVector3Array([Vector3(-0.14, 0.07, -0.27), Vector3(0.14, 0.07, -0.27)])
		smoke.direction = Vector3.UP
		smoke.spread = 14.0
		smoke.gravity = Vector3(0, 0.5, 0)
		smoke.initial_velocity_min = 0.2
		smoke.initial_velocity_max = 0.4
		smoke.angle_max = 360.0
		var c := Curve.new()
		c.max_value = 3.0
		c.add_point(Vector2(0, 0.5))
		c.add_point(Vector2(1, 2.8))
		smoke.scale_amount_curve = c
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(0.5, 0.47, 0.47, 0.0), Color(0.5, 0.47, 0.47, 0.55), Color(0.65, 0.63, 0.63, 0.0)])
		smoke.color_ramp = g
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(smoke)
	smoke.emitting = on


func _fire_mat(add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = FX.soft_texture()
	return m


func _jet(amount: int, life: float, speed: float, spread: float, size: float, grow: float, cols: Array, add: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _fire_mat(add)
	p.mesh = q
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3(0, 0, -1)
	p.spread = spread
	p.initial_velocity_min = speed * 0.8
	p.initial_velocity_max = speed * 1.1
	p.gravity = Vector3(0, 2.2, 0)
	p.damping_min = speed * 0.5
	p.damping_max = speed * 0.9
	p.angle_max = 360.0
	var c := Curve.new()
	c.max_value = grow
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(0.6, grow))
	c.add_point(Vector2(1, grow * 0.7))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray(cols)
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(p)
	return p


## Fire on or off, pouring from his mouth along `dir`.
func set_flame(t: Node3D, on: bool, dir := Vector3.FORWARD) -> void:
	if flame == null:
		if not on:
			return
		flame = Node3D.new()
		t.add_child(flame)
		_jet(110, 0.62, 15.0, 13.0, 0.5, 4.2, [Color(1, 0.86, 0.45, 0.9), Color(1, 0.52, 0.12, 0.85), Color(0.85, 0.2, 0.06, 0.6), Color(0.2, 0.1, 0.12, 0.0)], false)
		_jet(44, 0.34, 16.0, 5.0, 0.34, 2.4, [Color(1, 0.97, 0.85, 0.8), Color(1, 0.85, 0.4, 0.6), Color(1, 0.6, 0.2, 0.3), Color(1, 0.4, 0.1, 0.0)], true)
		_jet(30, 0.9, 12.0, 22.0, 0.08, 1.0, [Color(1, 0.9, 0.5), Color(1, 0.7, 0.25), Color(1, 0.4, 0.1), Color(1, 0.3, 0.1, 0)], true)
		flame_light = OmniLight3D.new()
		flame_light.light_color = Color(1.0, 0.58, 0.25)
		flame_light.omni_range = 7.0
		flame_light.position = Vector3(0, 0.2, -1.8)
		flame.add_child(flame_light)
		roar = AudioStreamPlayer3D.new()
		roar.stream = load("res://audio/flame.wav")
		roar.unit_size = 6.0
		flame.add_child(roar)
	if on:
		flame.global_position = mouth.global_position
		flame.global_basis = Basis.looking_at((dir + Vector3(0, -0.06, 0)).normalized())
		flame_light.light_energy = 2.6 + sin(clock * 31.0) * 0.5 + sin(clock * 17.0) * 0.4
		roar.volume_db = linear_to_db(maxf(0.0 if SFX.muted else SFX.sfx_vol, 0.001)) - 3.0
		if not roar.playing:
			roar.play()
	elif roar.playing:
		roar.stop()
	flame_light.visible = on
	for c in flame.get_children():
		if c is CPUParticles3D:
			c.emitting = on
