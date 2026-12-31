class_name Plush
extends RefCounted
## Builds stand-in plush characters out of soft shapes until the real
## TRELLIS models are ready. Models face -Z (Godot's forward).
## Every model has a "pivot" (at hip height, for rolls and falls) holding a "body".


static var _cache := {}


## Shared between every toy that uses the same colour: never change what this returns.
static func fabric(color: Color, rim := 0.55) -> StandardMaterial3D:
	var key := ["fabric", color, rim]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	_cache[key] = m
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true  # the modelled parts carry their seams and stitches as shades
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic = 0.0
	m.rim_enabled = true  # soft fabric sheen around the edges
	m.rim = rim
	m.rim_tint = 0.35
	# felt: a fine fibre texture, and light that wraps softly round the curves
	m.albedo_texture = felt_texture()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(3, 3, 3)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	cloth(m, "fleece")
	return m


## Phones add light in screen colours, where a strong edge sheen spreads over the whole toy and
## leaves it one flat colour: less sheen there, and light that falls off round the curves.
static func rounder(m: StandardMaterial3D) -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		m.rim = minf(m.rim, 0.16)
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT


## Real fabric on a toy (tools/make_pbr.py): a weave or pile multiplied over the toy's own
## colour and, off phones, the fabric's bumps, both mapped round the toy in its own space so
## the pattern moves with it. A stronger edge sheen is what makes plush read as plush.
## kinds: "fleece" (soft pile, the default), "fur" (long, fluffy), "felt", "knit".
static func cloth(m: StandardMaterial3D, kind := "fleece", repeats := 7.0) -> void:
	var folder := "512" if (OS.has_feature("web") or OS.has_feature("mobile")) else "1k"
	m.detail_enabled = true
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_albedo = load("res://assets/mat/%s/%s_t.jpg" % [folder, kind])
	if folder == "1k":
		m.detail_normal = load("res://assets/mat/1k/%s_n.jpg" % kind)
	m.uv2_triplanar = true
	m.uv2_world_triplanar = false
	m.uv2_scale = Vector3.ONE * repeats
	m.rim_enabled = true
	m.rim = maxf(m.rim, 0.7)
	m.rim_tint = 0.5
	rounder(m)


## A few shells of fuzz grown out over a toy's mesh (desktop only): each shell keeps fewer
## and thinner strands, so the outline goes soft and woolly. For the long-pile toys (Sheepy).
static func fur_shells(m: StandardMaterial3D, layers := 4, length := 0.028, strands := 140.0) -> void:
	if OS.has_feature("web") or OS.has_feature("mobile") or OS.get_environment("SOFO_LITE") == "1":
		return
	if not _cache.has("fur_shader"):
		var sh := Shader.new()
		sh.code = FUR_CODE
		_cache["fur_shader"] = sh
	var last: Material = m
	for i in layers:
		var f := ShaderMaterial.new()
		f.shader = _cache["fur_shader"]
		var k := float(i + 1) / float(layers + 1)
		f.set_shader_parameter("h", length * k)
		f.set_shader_parameter("layer", k)
		f.set_shader_parameter("strands", strands)
		f.set_shader_parameter("tint", m.albedo_color)
		if m.albedo_texture:
			f.set_shader_parameter("albedo_tex", m.albedo_texture)
		last.next_pass = f
		last = f


const FUR_CODE := """
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
uniform float h = 0.01;
uniform float layer = 0.5;
uniform float strands = 140.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
varying vec3 p;

float hash(vec3 q) {
	q = fract(q * 0.3183099 + 0.1);
	q *= 17.0;
	return fract(q.x * q.y * q.z * (q.x + q.y + q.z));
}

void vertex() {
	p = VERTEX;
	VERTEX += NORMAL * h;
}

void fragment() {
	vec3 g = p * strands;
	float s = hash(floor(g));
	float r = length(fract(g) - 0.5);
	if (s < layer * 0.85 || r > 0.5 * (1.0 - layer * 0.8)) {
		discard;
	}
	ALBEDO = texture(albedo_tex, UV).rgb * tint.rgb * mix(0.8, 1.05, layer);
	RIM = 0.7;
	RIM_TINT = 0.5;
}
"""


## A soft dark patch under a character so it sits on the ground (real shadows are off on phones).
static func add_ground_shadow(parent: Node3D, radius: float) -> MeshInstance3D:
	var mat: StandardMaterial3D = _cache.get("shadow_mat")
	if mat == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(0, 0, 0, a * a * 0.55))
		img.generate_mipmaps()
		mat = StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
		_cache["shadow_mat"] = mat
	var mesh: PlaneMesh = _cache.get("shadow_mesh")
	if mesh == null:
		mesh = PlaneMesh.new()
		mesh.size = Vector2(2, 2)
		_cache["shadow_mesh"] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(radius, 1, radius)
	mi.position.y = 0.03
	parent.add_child(mi)
	return mi


## A tiling felt surface: soft blotches plus stray fibres, near-white so it tints any colour.
static func felt_texture() -> Texture2D:
	if _cache.has("felt_tex"):
		return _cache["felt_tex"]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.09
	n.fractal_octaves = 3
	n.seed = 7
	var img := n.get_seamless_image(128, 128, false, false, 0.1)
	img.convert(Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in 128:
		for x in 128:
			var v := img.get_pixel(x, y).r
			var g := 0.9 + v * 0.1
			img.set_pixel(x, y, Color(g, g, g))
	# stray fibres: short dark and light strokes
	for i in 180:
		var p := Vector2(rng.randf() * 128.0, rng.randf() * 128.0)
		var d := Vector2.from_angle(rng.randf() * TAU)
		var shade := 0.78 if rng.randf() < 0.6 else 1.0
		for k in rng.randi_range(3, 7):
			var q := p + d * k
			var px := posmod(int(q.x), 128)
			var py := posmod(int(q.y), 128)
			var c := img.get_pixel(px, py)
			img.set_pixel(px, py, c.lerp(Color(shade, shade, shade), 0.35))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["felt_tex"] = tex
	return tex


static func gloss(color: Color) -> StandardMaterial3D:
	var key := ["gloss", color]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	_cache[key] = m
	m.albedo_color = color
	m.roughness = 0.2
	return m


static func blob(parent: Node3D, mat: Material, pos: Vector3, scl: Vector3, segments := 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s: SphereMesh = _cache.get(["blob", segments])
	if s == null:
		s = SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = segments
		s.rings = int(segments / 2.0)
		_cache[["blob", segments]] = s
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func capsule(parent: Node3D, mat: Material, pos: Vector3, radius: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c: CapsuleMesh = _cache.get(["capsule", radius, height])
	if c == null:
		c = CapsuleMesh.new()
		c.radius = radius
		c.height = height
		c.radial_segments = 16
		c.rings = 6
		_cache[["capsule", radius, height]] = c
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## A modelled piece (models_src/*.sculta, built with models_src/build.py), merged into one surface per
## kind of material, so most pieces are a single draw call. Colours are vertex colours. Kinds: "fur" takes
## the material you give (with the piece's seams and stitches as darker shades), "own" keeps the model's
## colours (times `second`, if given), "metal" shines, "bolt" and "lamp" are lit from inside.
const PART_FILES := ["plush_parts", "plush_extras", "weapons", "world_props", "armies", "folk", "sheepy_arms"]
const OWN := ["pale", "band", "grip", "dark", "wood", "red", "orange", "leaf"]
const METAL := ["steel", "steel_edge", "gold"]
const ENAMEL := ["ivory", "slate"]
const GLOW := {"bolt": Color(0.5, 0.75, 1.0), "lamp": Color(1.0, 0.76, 0.4), "moon": Color(0.72, 0.83, 1.0), "halo": Color(0.35, 0.5, 1.0)}
static var _parts := {}
static var _part_mats := {}


static func part_mesh(id: String) -> ArrayMesh:
	if _parts.is_empty():
		for f in PART_FILES:
			var sc: Node = (load("res://models/parts/%s.glb" % f) as PackedScene).instantiate()
			for mi in sc.find_children("*", "MeshInstance3D", true, false):
				var at := Transform3D.IDENTITY
				var n: Node = mi
				while n is Node3D:
					at = (n as Node3D).transform * at
					n = n.get_parent()
				_parts[str(mi.name)] = [mi.mesh, at]
			sc.free()
	var got = _parts.get(id)
	if got is ArrayMesh or got == null:
		return got
	var src: Mesh = got[0]
	var xf: Transform3D = got[1]
	var tools := {}
	for i in src.get_surface_count():
		var m := src.surface_get_material(i) as BaseMaterial3D
		var col := m.albedo_color if m else Color.WHITE
		var named := m.resource_name.trim_suffix("_Mat") if m else ""
		var kind := "own" if named in OWN else ("metal" if named in METAL else ("enamel" if named in ENAMEL else (named if GLOW.has(named) else "fur")))
		if not tools.has(kind):
			tools[kind] = SurfaceTool.new()
			tools[kind].begin(Mesh.PRIMITIVE_TRIANGLES)
		var st: SurfaceTool = tools[kind]
		var a := src.surface_get_arrays(i)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(vs.size()))
		for v in idx:
			st.set_color(col)
			st.set_normal((xf.basis * ns[v]).normalized())
			st.add_vertex(xf * vs[v])
	var out := ArrayMesh.new()
	var kinds := []
	for kind in ["fur", "own", "metal", "enamel", "bolt", "lamp", "moon", "halo"]:
		if tools.has(kind):
			tools[kind].index()
			tools[kind].commit(out)
			kinds.append(kind)
	out.set_meta("kinds", kinds)
	_parts[id] = out
	return out


static func _part_mat(kind: String) -> Material:
	if not _part_mats.has(kind):
		var m := fabric(Color.WHITE)
		if kind != "own":
			m = StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.metallic = 0.65 if kind == "metal" else 0.0
			m.roughness = 0.28
		if GLOW.has(kind):
			m.emission_enabled = true
			m.emission = GLOW[kind]
			m.emission_energy_multiplier = {"lamp": 1.6, "moon": 1.5}.get(kind, 0.7)
		if kind == "halo":  # the glow round a blade of light
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.albedo_color.a = 0.32
		_part_mats[kind] = m
	return _part_mats[kind]


static func part(parent: Node3D, id: String, mat: Material, pos: Vector3, scl := Vector3.ONE, second: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = part_mesh(id)
	var kinds: Array = mi.mesh.get_meta("kinds")
	if kinds == ["fur"]:
		mi.material_override = mat
	else:
		for i in kinds.size():
			mi.set_surface_override_material(i, mat if kinds[i] == "fur" else (second if second and kinds[i] == "own" else _part_mat(kinds[i])))
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func eyes(head: Node3D, x: float, y: float, z: float, r := 0.024, look := "eye") -> void:
	var m: StandardMaterial3D = gloss(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	for side in [-1.0, 1.0]:
		var e := part(head, look, m, Vector3(side * x, y, z), Vector3(r, r * 1.12, r * 0.6))
		e.rotation.y = side * -0.3


static func _frame(root: Node3D, hip: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position.y = hip
	root.add_child(pivot)
	var body := Node3D.new()
	body.name = "Body"
	body.position.y = -hip
	pivot.add_child(body)
	root.set_meta("pivot", pivot)
	root.set_meta("hip", hip)
	root.set_meta("body", body)
	return body


## Ellen and the other Jellycat rabbits.
static func make_rabbit(fur_col: Color) -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.3)
	var fur := fabric(fur_col)
	var pale := fabric(fur_col.lightened(0.4))
	part(body, "torso", fur, Vector3(0, 0.27, 0), Vector3(0.21, 0.25, 0.19))
	part(body, "belly", pale, Vector3(0, 0.27, 0), Vector3(0.21, 0.25, 0.19))
	var head := Node3D.new()
	head.position = Vector3(0, 0.58, 0)
	body.add_child(head)
	part(head, "head", fur, Vector3.ZERO, Vector3(0.175, 0.16, 0.16))
	part(head, "snout", pale, Vector3(0, -0.05, -0.125), Vector3(0.062, 0.052, 0.05))
	eyes(head, 0.068, 0.028, -0.138)
	var ears: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(side * 0.07, 0.1, 0.01)
		head.add_child(ear)
		part(ear, "ear_long", fur, Vector3.ZERO, Vector3(0.24, 0.42, 0.26))
		ear.rotation = Vector3(0.15, side * -0.15, side * -0.22)
		ears.append(ear)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.17, 0.39, 0)
		body.add_child(arm)
		part(arm, "arm", fur, Vector3.ZERO, Vector3(0.22, 0.21, 0.22))
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	var feet: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var foot := Node3D.new()
		foot.position = Vector3(side * 0.1, 0.06, 0)
		body.add_child(foot)
		part(foot, "foot", fur, Vector3(0, 0, -0.05), Vector3(0.078, 0.06, 0.13))
		feet.append(foot)
	part(body, "puff", fabric(Color(1, 1, 1)), Vector3(0, 0.16, 0.2), Vector3.ONE * 0.068)
	root.set_meta("head", head)
	root.set_meta("ears", ears)
	root.set_meta("arms", arms)
	root.set_meta("feet", feet)
	return root


## William: tall teddy bear with massive fists.
static func make_teddy() -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.4)
	var fur := fabric(Color(0.48, 0.32, 0.2))
	var light := fabric(Color(0.78, 0.6, 0.42))
	part(body, "torso", fur, Vector3(0, 0.38, 0), Vector3(0.27, 0.33, 0.24))
	part(body, "belly", light, Vector3(0, 0.38, 0), Vector3(0.27, 0.33, 0.24))
	var head := Node3D.new()
	head.position = Vector3(0, 0.83, 0)
	body.add_child(head)
	part(head, "head", fur, Vector3.ZERO, Vector3(0.215, 0.195, 0.195))
	part(head, "snout", light, Vector3(0, -0.055, -0.16), Vector3(0.092, 0.078, 0.07))
	eyes(head, 0.08, 0.04, -0.17, 0.026)
	for side in [-1.0, 1.0]:
		var ear := part(head, "ear_round", fur, Vector3(side * 0.155, 0.15, 0.01), Vector3(0.075, 0.075, 0.075))
		ear.rotation = Vector3(0, side * -0.2, side * -0.3)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.25, 0.55, 0)
		body.add_child(arm)
		part(arm, "arm", fur, Vector3.ZERO, Vector3(0.36, 0.34, 0.36))
		part(arm, "fist", fur, Vector3(0, -0.3, 0), Vector3(0.115, 0.115, 0.115))  # the massive fists
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		part(body, "foot", fur, Vector3(side * 0.13, 0.08, -0.06), Vector3(0.115, 0.085, 0.17))
	part(body, "puff", fur, Vector3(0, 0.18, 0.24), Vector3.ONE * 0.06)
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	return root


## Sheepy: woolly sheep with dual blades.
static func make_sheep() -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.32)
	var wool := fabric(Color(0.93, 0.91, 0.86), 0.7)
	cloth(wool, "fur", 9.0)
	var face := fabric(Color(0.74, 0.6, 0.45))  # tan face, ears and feet like the real Sheepy
	var eye := gloss(Color(0.03, 0.03, 0.05))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.8, 0.85, 0.95)
	steel.metallic = 0.9
	steel.roughness = 0.25
	# lumpy wool: a cluster of puffs
	for p in [Vector3(0, 0.3, 0), Vector3(0.1, 0.36, 0.06), Vector3(-0.1, 0.36, 0.06), Vector3(0.08, 0.22, -0.08), Vector3(-0.08, 0.22, -0.08), Vector3(0, 0.42, 0.05)]:
		blob(body, wool, p, Vector3(0.16, 0.16, 0.16), 16)
	var head := Node3D.new()
	head.position = Vector3(0, 0.62, -0.03)
	body.add_child(head)
	blob(head, face, Vector3(0, -0.02, -0.03), Vector3(0.12, 0.14, 0.13))
	for p in [Vector3(0, 0.1, 0.02), Vector3(0.07, 0.08, 0.04), Vector3(-0.07, 0.08, 0.04)]:
		blob(head, wool, p, Vector3(0.08, 0.07, 0.08), 12)
	blob(head, eye, Vector3(-0.05, 0.01, -0.14), Vector3(0.02, 0.024, 0.01), 10)
	blob(head, eye, Vector3(0.05, 0.01, -0.14), Vector3(0.02, 0.024, 0.01), 10)
	for side in [-1.0, 1.0]:
		var ear := blob(head, face, Vector3(side * 0.14, 0.0, 0.0), Vector3(0.06, 0.025, 0.035), 10)
		ear.rotation.z = side * -0.4
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.2, 0.4, 0)
		body.add_child(arm)
		capsule(arm, wool, Vector3(0, -0.09, 0), 0.045, 0.2)
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.015, 0.035, 0.36)
		blade.mesh = bm
		blade.material_override = steel
		blade.position = Vector3(0, -0.19, -0.16)
		arm.add_child(blade)
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		blob(body, face, Vector3(side * 0.09, 0.05, -0.02), Vector3(0.05, 0.05, 0.07), 10)
	var collar := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.09
	tm.outer_radius = 0.12
	collar.mesh = tm
	collar.material_override = fabric(Color(0.05, 0.05, 0.07), 0.2)
	collar.position = Vector3(0, 0.52, -0.02)
	body.add_child(collar)
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	return root


## Tonkinese soldier. All soldiers are Pokémon in looks; this is a round stand-in
## until their models exist. Rank is shown by dresswear:
## 0 nothing, 1 sunglasses, 2 top hat, 3 sunglasses + top hat.
static func make_guard(rank: int) -> Node3D:
	if ResourceLoader.exists("res://models/creatures/trooper_head.res"):
		return make_trooper(rank)
	return _make_guard_old(rank)


## Tonkinese trooper: an original creature sculpted by tools/sculpt_creatures.gd (seamless,
## vertex-painted meshes). Same rig as every model: pivot > body > head / arms.
static func make_trooper(rank: int) -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.35)
	var skin: StandardMaterial3D = creature_skin().duplicate()  # each trooper flashes on its own
	var dir := "res://models/creatures/"
	var torso := MeshInstance3D.new()
	torso.mesh = load(dir + "trooper_body.res")
	torso.material_override = skin
	body.add_child(torso)
	var head := Node3D.new()
	head.position = Vector3(0, 0.78, 0)
	body.add_child(head)
	var hm := MeshInstance3D.new()
	hm.mesh = load(dir + "trooper_head.res")
	hm.material_override = skin
	head.add_child(hm)
	var eye := gloss(Color(0.04, 0.03, 0.06))
	var shine := gloss(Color(1, 1, 1))
	if rank == 1 or rank == 3:
		var black := gloss(Color(0.02, 0.02, 0.03))
		for side in [-1.0, 1.0]:
			blob(head, black, Vector3(side * 0.082, 0.035, -0.18), Vector3(0.07, 0.045, 0.02), 14)
		var bridge := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.05, 0.014, 0.014)
		bridge.mesh = bb
		bridge.material_override = black
		bridge.position = Vector3(0, 0.045, -0.192)
		head.add_child(bridge)
	else:
		for side in [-1.0, 1.0]:
			blob(head, eye, Vector3(side * 0.085, 0.03, -0.165), Vector3(0.054, 0.07, 0.026), 16)
			blob(head, shine, Vector3(side * 0.085 - 0.018, 0.055, -0.19), Vector3(0.017, 0.02, 0.007), 8)
	if rank >= 2:
		var hat := Node3D.new()
		hat.position = Vector3(0, 0.17, 0.01)
		hat.rotation.z = 0.08
		head.add_child(hat)
		var felt := fabric(Color(0.06, 0.05, 0.08), 0.25)
		var band := Perf.glow(Color(0.3, 1.0, 0.55), 1.5)
		for spec in [[0.16, 0.02, 0.0, felt], [0.1, 0.2, 0.11, felt], [0.103, 0.04, 0.035, band]]:
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = spec[0]
			cyl.bottom_radius = spec[0]
			cyl.height = spec[1]
			mi.mesh = cyl
			mi.material_override = spec[3]
			mi.position.y = spec[2]
			hat.add_child(mi)
	var arm_mesh: Mesh = load(dir + "trooper_arm_%d.res" % rank)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.25, 0.52, 0)
		body.add_child(arm)
		var am := MeshInstance3D.new()
		am.mesh = arm_mesh
		am.material_override = skin
		arm.add_child(am)
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("skin", skin)
	return root


## Smooth creature skin (not felt: only the soft toys are plush) coloured by the mesh's paint.
static func creature_skin() -> StandardMaterial3D:
	var key := "creature_skin"
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	_cache[key] = m
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.62
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.5
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return m


static func _make_guard_old(rank: int) -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.35)
	var tones := [Color(0.34, 0.46, 0.32), Color(0.3, 0.42, 0.34), Color(0.24, 0.33, 0.28), Color(0.18, 0.26, 0.22)]
	var skin: StandardMaterial3D = fabric(tones[rank]).duplicate()  # each guard flashes on its own
	var belly := fabric(Color(0.86, 0.8, 0.6))
	var black := gloss(Color(0.03, 0.03, 0.04))
	var eye := gloss(Color(0.03, 0.03, 0.05))
	var powder := StandardMaterial3D.new()
	powder.albedo_color = Color(0.2, 1.0, 0.5)
	powder.emission_enabled = true
	powder.emission = Color(0.25, 1.0, 0.55)
	powder.emission_energy_multiplier = 2.5
	blob(body, skin, Vector3(0, 0.36, 0), Vector3(0.27, 0.31, 0.25))
	blob(body, belly, Vector3(0, 0.32, -0.15), Vector3(0.17, 0.2, 0.1))
	blob(body, powder, Vector3(0, 0.5, -0.24), Vector3(0.03, 0.03, 0.012), 10)  # Tonkinese badge
	var head := Node3D.new()
	head.position = Vector3(0, 0.78, 0)
	body.add_child(head)
	blob(head, skin, Vector3.ZERO, Vector3(0.19, 0.17, 0.17))
	if rank == 1 or rank == 3:
		for side in [-1.0, 1.0]:
			blob(head, black, Vector3(side * 0.07, 0.015, -0.155), Vector3(0.055, 0.035, 0.015), 12)
		var bridge := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.05, 0.012, 0.012)
		bridge.mesh = bb
		bridge.material_override = black
		bridge.position = Vector3(0, 0.025, -0.165)
		head.add_child(bridge)
	else:
		blob(head, eye, Vector3(-0.07, 0.01, -0.15), Vector3(0.025, 0.03, 0.012), 12)
		blob(head, eye, Vector3(0.07, 0.01, -0.15), Vector3(0.025, 0.03, 0.012), 12)
	if rank >= 2:
		var hat := Node3D.new()
		hat.position = Vector3(0, 0.13, 0.01)
		hat.rotation.z = 0.08
		head.add_child(hat)
		var felt := fabric(Color(0.06, 0.05, 0.08), 0.25)
		for spec in [[0.21, 0.02, 0.0, felt], [0.13, 0.24, 0.13, felt], [0.133, 0.045, 0.04, powder]]:
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = spec[0]
			cyl.bottom_radius = spec[0]
			cyl.height = spec[1]
			mi.mesh = cyl
			mi.material_override = spec[3]
			mi.position.y = spec[2]
			hat.add_child(mi)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.26, 0.5, 0)
		body.add_child(arm)
		capsule(arm, skin, Vector3(0, -0.12, 0), 0.065, 0.28)
		blob(arm, skin, Vector3(0, -0.27, 0), Vector3(0.08, 0.08, 0.08), 12)
		arm.rotation = Vector3(0, 0, side * 0.4)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		blob(body, skin, Vector3(side * 0.13, 0.07, -0.03), Vector3(0.1, 0.07, 0.13))
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("skin", skin)
	return root


## Quick stand-in for any toy from a small spec, so new toys cost a few lines.
## Keys: col, head, belly, body (Vector3 half-size), head_r, hip,
## ears: long | round | pointy | floppy | none, extras: Array of feature names.
static func make_simple(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	var hip: float = spec.get("hip", 0.3)
	var body := _frame(root, hip)
	var col: Color = spec["col"]
	var fur := fabric(col)
	var hm := fabric(spec.get("head", col))
	var bs: Vector3 = spec.get("body", Vector3(0.22, 0.26, 0.2))
	var extras: Array = spec.get("extras", [])
	part(body, "torso", fur, Vector3(0, bs.y + 0.02, 0), bs)
	if extras.has("snowman"):  # a bigger snowball underneath
		part(body, "torso", fur, Vector3(0, bs.y * 0.72, 0), bs * Vector3(1.32, 1.0, 1.32))
	if spec.has("belly"):
		part(body, "belly", fabric(spec["belly"]), Vector3(0, bs.y + 0.02, 0), bs)
	var hr: float = spec.get("head_r", 0.16)
	var head := Node3D.new()
	head.position = Vector3(0, bs.y * 2.0 + hr * 0.75, 0)
	body.add_child(head)
	part(head, "head", hm, Vector3.ZERO, Vector3(hr, hr * 0.93, hr * 0.95))
	eyes(head, hr * 0.42, hr * 0.17, -hr * 0.86, 0.026 if extras.has("owl") else 0.024, "eye_amber" if extras.has("owl") else "eye")
	var hc: Color = spec.get("head", col)
	var face: String = spec.get("face", "none" if extras.has("owl") or extras.has("beak") or extras.has("bill") or extras.has("snowman") else ("smile" if extras.has("xmas_tree") or extras.has("shell") else ("small" if spec.get("ears", "none") == "long" else "snout")))
	var muzzle := fabric(spec.get("muzzle", hc.lerp(spec.get("belly", hc), 0.75).lightened(0.12)))
	match face:
		"snout":
			part(head, "snout", muzzle, Vector3(0, -hr * 0.3, -hr * 0.84), Vector3(hr * 0.4, hr * 0.34, hr * 0.34))
		"small":
			part(head, "snout", muzzle, Vector3(0, -hr * 0.3, -hr * 0.84), Vector3(hr * 0.27, hr * 0.23, hr * 0.2))
		"smile":
			part(head, "smile", hm, Vector3(0, -hr * 0.3, -hr * 0.93), Vector3.ONE * hr * 0.8)
	var ears: Array[Node3D] = []
	match spec.get("ears", "none"):
		"long":
			for side in [-1.0, 1.0]:
				var ear := Node3D.new()
				ear.position = Vector3(side * hr * 0.42, hr * 0.6, 0.01)
				head.add_child(ear)
				part(ear, "ear_long", hm, Vector3.ZERO, Vector3(hr * 1.35, hr * 2.45, hr * 1.5))
				ear.rotation = Vector3(0.15, 0, side * -0.22)
				ears.append(ear)
		"round":
			for side in [-1.0, 1.0]:
				part(head, "ear_round", hm, Vector3(side * hr * 0.74, hr * 0.74, 0), Vector3.ONE * hr * 0.4).rotation = Vector3(0, side * -0.2, side * -0.35)
		"pointy":
			for side in [-1.0, 1.0]:
				part(head, "ear_pointy", hm, Vector3(side * hr * 0.55, hr * 0.62, 0), Vector3(hr * 0.72, hr * 0.85, hr * 0.8)).rotation = Vector3(0, side * -0.2, side * -0.3)
		"floppy":
			for side in [-1.0, 1.0]:
				part(head, "ear_floppy", fabric(col.darkened(0.25)), Vector3(side * hr * 0.78, hr * 0.5, 0.0), Vector3(hr * 1.1, hr * 1.25, hr * 1.1)).rotation = Vector3(0, side * 1.1, side * 0.32)
	match spec.get("tail", "puff" if spec.get("ears", "none") == "long" else "none"):
		"puff":
			part(body, "puff", fabric(col.lightened(0.3)), Vector3(0, bs.y * 0.6, bs.z * 1.02), Vector3.ONE * 0.062)
		"bushy":
			part(body, "tail_bushy", fur, Vector3(0, bs.y * 0.45, bs.z * 0.85), Vector3.ONE * bs.y * 1.05)
		"thin":
			part(body, "tail_thin", fur, Vector3(0, bs.y * 0.45, bs.z * 0.85), Vector3.ONE * bs.y * 1.1)
	var gold := fabric(Color(0.95, 0.78, 0.3), 0.3)
	for x in extras:
		match x:
			"antlers":
				var brown := fabric(Color(0.45, 0.3, 0.18))
				for side in [-1.0, 1.0]:
					var a := part(head, "antler", brown, Vector3(side * hr * 0.38, hr * 0.72, 0), Vector3(hr * 1.35, hr * 1.55, hr * 1.35))
					a.rotation.y = 0.0 if side > 0.0 else PI
			"red_nose":
				var glow := fabric(Color(1.0, 0.15, 0.12))
				glow.emission_enabled = true
				glow.emission = Color(1.0, 0.1, 0.1)
				glow.emission_energy_multiplier = 1.5
				blob(head, glow, Vector3(0, -hr * 0.17, -hr * 1.14), Vector3.ONE * hr * 0.2, 12)
			"carrot_nose":
				part(head, "carrot", fabric(Color(1.0, 0.5, 0.1)), Vector3(0, -hr * 0.05, -hr * 0.82), Vector3.ONE * hr * 0.9).rotation.x = -PI / 2
				part(head, "smile", hm, Vector3(0, -hr * 0.42, -hr * 0.88), Vector3.ONE * hr * 0.7)
			"top_hat":
				part(head, "top_hat", fabric(Color(0.1, 0.09, 0.13), 0.25), Vector3(0, hr * 0.7, 0), Vector3.ONE * hr * 0.98, fabric(Color(0.85, 0.15, 0.2)))
			"scarf":
				var wrap: Color = spec.get("scarf", Color(0.85, 0.15, 0.2))
				part(body, "scarf", fabric(wrap), Vector3(0, bs.y * 1.93, 0), Vector3(hr * 0.86, hr * 0.8, hr * 0.86), fabric(wrap.lightened(0.6)))
			"beak":
				part(head, "beak", fabric(spec.get("beak", Color(1.0, 0.6, 0.15))), Vector3(0, -hr * 0.18, -hr * 0.84), Vector3(hr * 0.34, hr * 0.32, hr * 0.5))
			"shell":  # Timmy's turtle shell: a wide dome over the back with a paler rim
				var sh_col := fabric(spec.get("shell", Color(0.36, 0.42, 0.24)))
				part(body, "shell", sh_col, Vector3(0, bs.y * 1.05, bs.z * 0.3), Vector3(bs.x * 1.2, bs.y * 1.05, bs.z * 1.05), fabric(spec.get("shell", Color(0.36, 0.42, 0.24)).lightened(0.35)))
			"bill":  # Pretzy's platypus bill and flat tail
				part(head, "bill", fabric(Color(0.3, 0.27, 0.27)), Vector3(0, -hr * 0.28, -hr * 1.05), Vector3(hr * 0.55, hr * 0.3, hr * 0.5))
				blob(body, fabric(col.darkened(0.15)), Vector3(0, bs.y * 0.3, bs.z * 1.25), Vector3(bs.x * 0.7, bs.y * 0.08, bs.z * 0.6), 12)
			"stripe":  # Boubou's rainbow stripe across her tummy
				var bands := [Color(1, 0.4, 0.45), Color(1, 0.75, 0.3), Color(0.5, 0.85, 0.5), Color(0.45, 0.65, 1)]
				for i in bands.size():
					part(body, ["band_a", "band_b", "band_c", "band_d"][i], fabric(bands[i]), Vector3(0, bs.y + 0.02, 0), bs)
			"horn":
				part(head, "horn", gold, Vector3(0, hr * 0.62, -hr * 0.6), Vector3(hr * 0.9, hr * 1.1, hr * 0.9)).rotation.x = -0.5
			"cape":
				part(body, "cape", fabric(Color(0.75, 0.12, 0.12)), Vector3(0, bs.y * 1.0, bs.z * 0.72), Vector3(bs.x * 1.05, bs.y * 0.88, bs.z * 0.9), gold)
			"helmet":
				var steel := fabric(Color(0.75, 0.77, 0.82), 0.35)
				part(head, "helmet", steel, Vector3(0, hr * 0.32, 0.01), Vector3(hr * 1.02, hr * 0.8, hr * 1.02), gold)
				for side in [-1.0, 1.0]:  # little wings
					var w := part(head, "wing", fabric(Color(0.95, 0.95, 0.97)), Vector3(side * hr * 0.95, hr * 0.5, 0.0), Vector3.ONE * hr * 0.85)
					w.rotation = Vector3(0, 0.5 if side > 0.0 else PI - 0.5, 0.75)
			"hammer":
				var arm_r := Node3D.new()
				arm_r.name = "PropHammer"
				arm_r.position = Vector3(bs.x + 0.06, bs.y * 0.9, -0.05)
				body.add_child(arm_r)
				part(arm_r, "hammer", fabric(Color(0.6, 0.62, 0.68), 0.35), Vector3(0, 0.12, 0), Vector3.ONE * 0.3).rotation.x = PI
			"medic":
				part(body, "belt", fabric(Color(0.97, 0.97, 0.97)), Vector3(0, bs.y + 0.02, 0), bs)
				part(body, "cross", fabric(Color(0.9, 0.15, 0.15)), Vector3(0, bs.y + 0.02, 0), bs)
			"mask":
				part(head, "mask", hm, Vector3.ZERO, Vector3(hr, hr * 0.93, hr * 0.95))
			"owl":  # Hedwig, from her photos
				part(body, "owl_back", fur, Vector3(0, bs.y + 0.02, 0), bs)
				part(body, "owl_tail", fur, Vector3(0, bs.y * 0.42, bs.z * 0.8), Vector3.ONE * bs.y * 0.85).rotation.x = 0.35
				blob(head, gloss(Color(0.05, 0.05, 0.06)), Vector3(0, -hr * 0.1, -hr * 0.95), Vector3(hr * 0.13, hr * 0.2, hr * 0.1), 12)
			"moose_antlers":
				var horn_col := fabric(Color(0.82, 0.72, 0.55))
				for side in [-1.0, 1.0]:
					var horn_m := part(head, "moose_antler", horn_col, Vector3(side * hr * 0.55, hr * 0.68, 0), Vector3.ONE * hr * 1.25)
					horn_m.rotation = Vector3(0, 0.25 if side > 0.0 else PI - 0.25, 0.45)
			"sweater":  # Lasagna's knitted jumper, with a white stripe
				var knit := fabric(spec.get("sweater", Color(0.78, 0.22, 0.2)))
				cloth(knit, "knit", 9.0)
				var jumper := part(body, "jumper", knit, Vector3(0, bs.y + 0.02, 0), bs * Vector3(1.0, 1.0, 1.0), fabric(Color(0.96, 0.94, 0.88)))
				jumper.name = "Sweater"
			"spines":  # Melon's prickles: soft felt spikes over the back and the top of the head
				var spine := fabric(col.darkened(0.3))
				for i in 18:
					var a := (i % 6) / 5.0 * 2.4 - 1.2
					var row := i / 6
					var up := 0.55 + row * 0.45
					var sp := part(body, "spike", spine, Vector3(sin(a) * bs.x * 0.86, bs.y * up, bs.z * 0.5 + cos(a) * bs.z * 0.32), Vector3(0.075, 0.13, 0.12))
					sp.rotation = Vector3(0.9 - row * 0.25, 0, -sin(a) * 0.8)
				for i in 5:
					var sp2 := part(head, "spike", spine, Vector3((i - 2) * hr * 0.32, hr * 0.78, hr * 0.35), Vector3(0.065, 0.1, 0.1))
					sp2.rotation = Vector3(0.7, 0, -(i - 2) * 0.25)
			"xmas_tree":  # Fizz: a frog in a Christmas-tree costume, three tiers of felt branches,
				# a star on top and baubles that turn black when enemies are near (chapter7.gd)
				var pine := fabric(Color(0.14, 0.42, 0.22))
				for tier in 3:
					part(body, "fir_tier", pine, Vector3(0, bs.y * (0.32 + tier * 0.62), 0), Vector3(bs.x * (1.55 - tier * 0.32), bs.y * 0.95, bs.x * (1.55 - tier * 0.32)))
				part(head, "fir_tier", pine, Vector3(0, hr * 0.42, 0.02), Vector3(hr * 1.2, hr * 1.55, hr * 1.2))  # the costume's hood, over the frog's head
				var star := part(head, "star", fabric(Color(1.0, 0.85, 0.25)), Vector3(0, hr * 2.05, 0.02), Vector3.ONE * 0.06)
				star.name = "TreeStar"
				var bauble := StandardMaterial3D.new()  # one shared material: chapter7 recolours it
				bauble.albedo_color = Color(0.95, 0.2, 0.2)
				bauble.roughness = 0.25
				bauble.metallic = 0.3
				bauble.emission_enabled = true
				bauble.emission = Color(0.95, 0.3, 0.2)
				bauble.emission_energy_multiplier = 0.6
				for i in 9:
					var a := i * 2.39996
					var tier2 := i % 3
					var r := bs.x * (1.5 - tier2 * 0.32)
					var orn := blob(body, bauble, Vector3(sin(a) * r, bs.y * (0.5 + tier2 * 0.62), cos(a) * r), Vector3.ONE * 0.035, 8)
					orn.name = "Ornament%d" % i
			"dragon":  # Dragon's wings, back spikes and tail
				var wing_col := fabric(spec.get("belly", col).lerp(Color(1.0, 0.6, 0.25), 0.4))
				for side in [-1.0, 1.0]:
					var dw := part(body, "dragon_wing", fur, Vector3(side * bs.x * 0.45, bs.y * 1.35, bs.z * 0.72), Vector3.ONE * bs.y * 1.35, wing_col)
					dw.rotation = Vector3(0, -0.45 if side > 0.0 else PI + 0.45, 0.1)
				part(body, "dragon_tail", fur, Vector3(0, bs.y * 0.42, bs.z * 0.7), Vector3.ONE * bs.y * 0.95)
				for i in 4:
					part(body if i > 0 else head, "spike", wing_col, Vector3(0, bs.y * (1.75 - i * 0.36), bs.z * (0.6 + 0.12 * i)) if i > 0 else Vector3(0, hr * 0.8, hr * 0.35), Vector3(0.05, 0.1, 0.32)).rotation.x = 0.9
			"mane":
				var colours := [Color(1, 0.4, 0.5), Color(1, 0.75, 0.3), Color(0.5, 0.9, 0.5), Color(0.45, 0.7, 1), Color(0.75, 0.5, 1)]
				for i in colours.size():
					part(head, "puff", fabric(colours[i]), Vector3(0, hr * (0.86 - i * 0.32), hr * (0.62 + 0.3 * sin(i * 0.8))), Vector3.ONE * hr * 0.36)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * (bs.x * 0.8), bs.y * 1.47, 0)
		body.add_child(arm)
		if extras.has("owl"):
			part(arm, "owl_wing", fur, Vector3.ZERO, Vector3(0.3, 0.36, 0.34))
		else:
			var sleeve := fabric(spec["sweater"]) if spec.has("sweater") else fur
			part(arm, "arm", sleeve, Vector3.ZERO, Vector3(0.235, 0.22, 0.235))
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		part(body, "owl_foot" if extras.has("owl") else "foot", fabric(spec.get("feet", col)), Vector3(side * bs.x * 0.46, 0.06, -0.05), Vector3(bs.x * 0.37, 0.062, bs.z * 0.62))
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("ears", ears)
	return root
