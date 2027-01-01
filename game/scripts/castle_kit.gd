class_name CastleKit
extends RefCounted
## Stands up big buildings from the pieces in models_src/castle.py. Pieces are noted with put(), row() and ring(), then flush() plants every
## kind in batches, a batch for each stretch of ground, so what's behind you isn't drawn. They share one material, which also lights the windows.

const CELL := 60.0
const CODE := """
shader_type spatial;
//SCREEN
uniform sampler2D ashlar : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;
uniform vec3 sky : source_color = vec3(0.55, 0.68, 0.85);
uniform bool tiled = false;  // roofs of clay tiles; otherwise copper sheets gone green
varying vec3 at;
varying vec3 n_w;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 4375.5); }

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_w = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float kind = COLOR.a;
	float rough = UV.x;
	float metal = UV.y;
	vec3 a = abs(n_w);
	vec2 side = a.x > a.z ? vec2(at.z, at.y) : vec2(at.x, at.y);
	vec2 p = a.y > 0.75 ? at.xz : side;
	float fade = clamp(1.0 - length(fwidth(at)) * 2.2, 0.0, 1.0);  // far off, joints melt together instead of sparkling
	float glow = 0.0;
	float shine = 0.0;
	float g = LIN(texture(grain, p * 0.31).rgb).g;
	if (kind > 0.8) {  // wood
		float s = LIN(texture(grain, vec2(p.x * 1.9, p.y * 0.10)).rgb).g;
		c *= 0.35 + 1.3 * s;
	} else if (kind > 0.7) {
		if (tiled) {
			vec2 q = vec2((at.x + at.z) * 0.32, at.y * 0.55);
			vec3 t = LIN(texture(tiles, q).rgb);
			c *= 0.35 + 2.1 * t.g + 0.25 * (g - 0.4);
		} else {  // verdigris: pale streaks run down it, brown where the rain doesn't reach
			float s = LIN(texture(grain, vec2((at.x + at.z) * 0.55, at.y * 0.05)).rgb).g;
			c *= 0.70 + 0.75 * s + 0.35 * g;
			c = mix(c, vec3(0.10, 0.065, 0.04), smoothstep(0.50, 0.22, s + 0.4 * g) * 0.45);
			shine = 0.07;
		}
	} else if (kind > 0.6) {  // great blocks, a hand's breadth of joint between them
		vec2 b = vec2(p.x / 1.7, at.y / 0.86);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 e = min(fract(b), 1.0 - fract(b)) * vec2(1.7, 0.86);
		float d = min(e.x, e.y);
		c *= (0.72 + 0.7 * g) * (0.90 + 0.2 * hash(vec3(floor(b), 3.0)));
		c *= mix(1.0, mix(0.30, 1.0, smoothstep(0.015, 0.075, d)) * (1.0 + 0.16 * smoothstep(0.17, 0.08, e.y) * step(0.5, fract(b.y))), fade);
	} else if (kind > 0.42) {  // cut stone
		vec2 b = vec2(p.x / 1.15, p.y / 0.52);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 e = min(fract(b), 1.0 - fract(b)) * vec2(1.15, 0.52);
		vec3 t = LIN(texture(ashlar, p * 0.31).rgb);
		c *= (0.72 + 0.45 * g + 0.30 * (t.g - 0.35)) * (0.88 + 0.24 * hash(vec3(floor(b), 5.0)));
		c *= mix(0.96, mix(0.55, 1.0, smoothstep(0.006, 0.028, min(e.x, e.y))), fade);
	} else if (kind > 0.28) {
		c *= 0.80 + 0.5 * g;
	} else if (kind > 0.1) {  // a window: the sky by day, and after dark somebody's lamp behind most of them
		vec3 cell = floor((at + n_w * 0.5) / vec3(2.4, 3.2, 2.4));
		float who = hash(cell);
		glow = night * step(0.34, who) * (0.55 + 0.9 * fract(who * 7.3)) * (0.75 + 0.5 * g);
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		shine = (1.0 - glow) * (0.20 + 0.65 * edge) * smoothstep(-0.2, 0.6, r.y + 0.12 * (g - 0.4));
		rough = 0.1;
	}
	if (kind > 0.28 && kind < 0.7) {  // rain streaks under ledges, damp at the foot, soot in the corners
		float s = LIN(texture(grain, vec2(p.x * 0.42, at.y * 0.035)).rgb).g;
		c *= mix(1.0, 0.84 + 0.34 * s, step(a.y, 0.75));
		c *= mix(0.62, 1.0, smoothstep(0.0, 2.2, at.y + g));
	}
	ALBEDO = OUT(c);
	ROUGHNESS = rough;
	METALLIC = metal * 0.8;
	SPECULAR = 0.4;
	EMISSION = GLOW(c, vec3(1.0, 0.56, 0.20) * glow + LIN(sky) * shine * (1.0 - 0.85 * night));
}
"""

static var _meshes := {}
static var _mats := {}

var parent: Node3D
var origin: Vector3
var clay := false
var _todo := {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sc: Node = (load("res://models/parts/castle.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		sc.free()
	return _meshes.get(id)


static func material(is_clay := false) -> ShaderMaterial:
	if not _mats.has(is_clay):
		var sh := Shader.new()
		sh.code = CODE.replace("//SCREEN", Bank.SCREEN)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tiled", is_clay)
		for q in [["ashlar", "512/ashlar_a"], ["grain", "512/concrete_a"], ["tiles", "512/rooftiles_a"]]:
			m.set_shader_parameter(q[0], load("res://assets/mat/%s.jpg" % q[1]))
		_mats[is_clay] = m
	return _mats[is_clay]


## daylight.gd calls this as the hours pass: lamps come on, and the glass takes the sky's colour.
static func hour(night: float, sky: Color) -> void:
	for m in _mats.values():
		m.set_shader_parameter("night", night)
		m.set_shader_parameter("sky", sky)


func _init(under: Node3D, at: Vector3, is_clay := false) -> void:
	parent = under
	origin = at
	clay = is_clay


## Which way a piece turns so that its face (-Z) looks along `out`.
static func facing(out: Vector3) -> Basis:
	var z := -out.normalized()
	return Basis(Vector3.UP.cross(z), Vector3.UP, z)


func put(id: String, p: Vector3, out := Vector3(0, 0, 1), scl := Vector3.ONE) -> void:
	var key := [id, Vector2i(floori((origin.x + p.x) / CELL), floori((origin.z + p.z) / CELL))]
	if not _todo.has(key):
		_todo[key] = []
	_todo[key].append(Transform3D(facing(out) * Basis.from_scale(scl), p))


## n pieces side by side from a to b, each `wide` metres in the model, looking along `out`. Names take turns. skip: places left empty.
func row(ids: Array, a: Vector3, b: Vector3, n: int, wide: float, out: Vector3, skip := [], tall := 1.0) -> void:
	var s := a.distance_to(b) / n / wide
	for i in n:
		if not i in skip:
			put(ids[i % ids.size()], a.lerp(b, (i + 0.5) / n), out, Vector3(s, tall, 1.0))


## A plain colour for the parts built here rather than modelled: kind as in the shader.
static func block(st: SurfaceTool, size: Vector3, at: Vector3, col: Color, kind: float, rough := 0.7) -> void:
	var b := BoxMesh.new()
	b.size = size
	add_mesh(st, b, Transform3D(Basis(), at), col, kind, rough)


static func add_mesh(st: SurfaceTool, m: Mesh, xf: Transform3D, col: Color, kind: float, rough := 0.7) -> void:
	var src := m.surface_get_arrays(0)
	var vs: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var c := col.srgb_to_linear()
	c.a = kind
	for i in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
		st.set_color(c)
		st.set_uv(Vector2(rough, 0.0))
		st.set_normal((xf.basis.inverse().transposed() * ns[i]).normalized())
		st.add_vertex(xf * vs[i])


## A roof sloping on all four sides, with its foot at `at`.
static func hip(st: SurfaceTool, at: Vector3, sx: float, sz: float, h: float, col: Color, rough := 0.5, flat := 0.72) -> void:
	var x := sx * 0.5
	var z := sz * 0.5
	var r := minf(x, z) * flat
	var a := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]
	var t := [Vector3(-x + r, h, -z + r), Vector3(x - r, h, -z + r), Vector3(x - r, h, z - r), Vector3(-x + r, h, z - r)]
	var c := col.srgb_to_linear()
	c.a = 0.75
	var tri := func(p: Vector3, q: Vector3, s: Vector3) -> void:
		var n := (s - p).cross(q - p).normalized()
		for v in [p, q, s]:
			st.set_color(c)
			st.set_uv(Vector2(rough, 0.1))
			st.set_normal(n)
			st.add_vertex(at + v)
	for i in 4:
		var j := (i + 1) % 4
		tri.call(a[i], t[j], a[j])
		tri.call(a[i], t[i], t[j])
	tri.call(t[0], t[3], t[2])
	tri.call(t[0], t[2], t[1])


func add_built(st: SurfaceTool) -> MeshInstance3D:
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	_stand(mi)
	return mi


func _stand(g: GeometryInstance3D) -> void:
	g.material_override = material(clay)
	g.set_meta("keep", true)
	g.set_meta("ghostly", true)  # its walls are made solid by whoever builds with it
	parent.add_child(g)
	g.global_position = origin


func flush() -> void:
	for key in _todo:
		var xfs: Array = _todo[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(key[0])
		if mm.mesh == null:
			push_error("castle piece missing: " + str(key[0]))
			continue
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var g := MultiMeshInstance3D.new()
		g.multimesh = mm
		g.set_meta("spots", xfs)
		g.set_meta("walks", true)  # nature.gd: not a row of trees
		_stand(g)
	_todo.clear()
