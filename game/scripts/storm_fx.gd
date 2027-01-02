class_name StormFx
## The storm itself, for Call the Storm: the turning cloud, the wall of rain, the banks the bolt has to miss, the lightning, and ships on fire.
## Nothing here glows through a screen effect: light is drawn as light, so it costs the same on a phone.

## The storm cell. turn: how far it has wheeled. wind: 0 loose cloud, 1 wound up tight. flick: lightning inside it, at flick_at.
const CLOUD := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float turn = 0.0;
uniform float wind = 0.0;
uniform float flick = 0.0;
uniform vec2 flick_at = vec2(0.0, 0.0);
uniform float solid = 1.0;  // less while you look down through it
varying vec3 lp;
mat2 rot(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }
void vertex() {
	float r = length(VERTEX.xz);
	VERTEX.y -= (26.0 * exp(-r * r / 1300.0) + 9.0 * exp(-r * r / 9000.0)) * wind;  // the wall cloud comes down out of the middle
	lp = VERTEX;
}
float thick(vec2 p, float r) {
	float a = texture(noise, p * 0.0031).r;
	float b = texture(noise, p * 0.0107 + 0.31).r;
	return a * 0.62 + b * 0.38;
}
void fragment() {
	float r = length(lp.xz);
	vec2 p = rot(turn + wind * 2.9 * exp(-r / 95.0)) * lp.xz;
	float d = thick(p, r);
	float lit = d - thick(p + normalize(p + 0.01) * 9.0, r);  // its outer side faces the pale strip along the horizon
	float fine = texture(noise, p * 0.034 + 0.6).r;
	float arms = sin(atan(p.y, p.x) * 3.0 + log(r + 9.0) * 5.0);
	float dark = smoothstep(0.34, 0.66, d + 0.07 * arms * wind + 0.10 * (fine - 0.5));
	vec3 c = mix(vec3(0.078, 0.090, 0.135), vec3(0.014, 0.017, 0.029), dark);
	c += vec3(0.20, 0.23, 0.33) * clamp(lit * 2.6, -0.05, 0.4) * (0.55 + 0.45 * smoothstep(30.0, 160.0, r)) * smoothstep(330.0, 130.0, r);
	c = mix(c, vec3(0.072, 0.086, 0.130), smoothstep(120.0, 360.0, r) * 0.85);
	c *= mix(1.0, 0.62 + 0.38 * smoothstep(10.0, 130.0, r), wind);
	float in_it = flick * exp(-dot(lp.xz - flick_at, lp.xz - flick_at) / 9000.0);
	c += vec3(0.60, 0.55, 0.86) * in_it * (1.25 - dark) * (0.5 + fine);
	c += vec3(0.20, 0.16, 0.34) * wind * wind * exp(-r / 20.0) * (1.2 - dark);
	ALBEDO = c;
	ALPHA = smoothstep(430.0, 260.0, r) * solid;
}
"""

## The rain that comes in with the thunder, seen from the middle of its ring.
const CURTAIN := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float layer = 0.0;
varying float h;
void vertex() { h = VERTEX.y + 0.5; }
void fragment() {
	float u = UV.x + layer * 0.37;
	float a = texture(noise, vec2(u * 22.0 + h * 0.35, h * 0.12 + TIME * 1.1)).r;
	float b = texture(noise, vec2(u * 71.0 + h * 0.9, h * 0.20 + TIME * 1.9)).r;
	float veil = texture(noise, vec2(u * 5.0, h * 0.35 + TIME * 0.12)).r;
	float streak = smoothstep(0.35, 0.72, a * 0.55 + b * 0.5);
	float foot = exp(-h * 26.0) * (0.55 + 0.9 * b);  // where it beats the sea white
	float top = smoothstep(1.0, 0.62, h + 0.25 * (veil - 0.5));
	ALBEDO = mix(vec3(0.27, 0.30, 0.40), vec3(0.70, 0.76, 0.90), clamp(streak * 0.55 + foot, 0.0, 1.0));
	ALPHA = clamp((0.30 + 0.38 * streak + 0.22 * veil) * top + foot, 0.0, 0.92) * mix(1.0, 0.55, layer);
}
"""

## A bank of cloud right across the way down, with one gap in it. The gap's two edges are lit, so you can see where to go.
const BANK := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float half_gap = 11.0;
instance uniform float seed = 0.0;
instance uniform float near = 0.0;  // how close the bolt is: it lights the cloud
instance uniform float bolt_x = 0.0;
varying vec2 at;
void vertex() { at = VERTEX.xy; }
void fragment() {
	vec2 q = at * vec2(0.011, 0.020) + vec2(seed, seed * 0.7);
	float n = texture(noise, q + vec2(TIME * 0.004, 0.0)).r * 0.65 + texture(noise, q * 3.1).r * 0.35;
	float side = abs(at.x) - half_gap;
	float body = smoothstep(0.0, 4.5, side + (n - 0.5) * 5.0 + 0.6);
	float tall = smoothstep(1.0, 0.25, abs(at.y) / (5.5 + 5.5 * n + 2.0 * smoothstep(2.0, 30.0, side)));
	float edge = exp(-max(side - 0.6, 0.0) * 0.30) * body;
	float glow = near * exp(-abs(at.x - bolt_x) * 0.045);
	vec3 c = mix(vec3(0.060, 0.068, 0.100), vec3(0.20, 0.22, 0.31), smoothstep(-5.0, 7.0, at.y + (n - 0.5) * 9.0));
	c += vec3(0.66, 0.64, 0.84) * edge * (0.55 + 0.65 * n);
	c += vec3(0.55, 0.50, 0.78) * glow * (0.35 + n);
	ALBEDO = c;
	ALPHA = body * tall * 0.94 * smoothstep(130.0, 80.0, abs(at.x));
}
"""

## Lightning is a ribbon: a thin white core in a violet halo. COLOR.a is how bright this stretch of it is.
const BOLT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform float dim = 1.0;
void fragment() {
	float u = abs(UV.x);
	float core = smoothstep(0.20, 0.07, u);
	float halo = pow(max(1.0 - u, 0.0), 3.0);
	ALBEDO = (vec3(1.0, 0.97, 1.0) * core * 1.3 + vec3(0.46, 0.36, 0.82) * halo * 0.62) * COLOR.a * dim;
}
"""

## Fire and its smoke, one drawing for a whole ship. INSTANCE_CUSTOM: seed, 0 flame or 1 smoke, size. grow: 0 to 1 as it takes hold.
const FIRE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform float grow = 0.0;
varying vec4 me;
varying float age;
void vertex() {
	me = INSTANCE_CUSTOM;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = me.y > 0.5 ? normalize(INV_VIEW_MATRIX[1].xyz) : normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.35));
	float size = me.z;
	age = 0.0;
	if (me.y > 0.5) {
		age = fract(TIME * 0.075 + me.x);
		o += vec3(-15.0 * age * age, 2.0 + 30.0 * age, 3.0 * age);
		size *= 0.45 + 2.3 * age;
	} else {
		size *= grow * (0.90 + 0.14 * sin(TIME * 7.0 + me.x * 40.0));
		o.y += size * 0.5;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + (right * VERTEX.x + up * VERTEX.y) * size, 1.0)).xyz;
}
void fragment() {
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);
	if (me.y > 0.5) {
		float n = texture(noise, UV * 0.55 + vec2(me.x * 3.0, me.x * 7.0 + TIME * 0.03)).r;
		float r = length(UV - 0.5) * 2.0;
		float a = smoothstep(1.0, 0.25, r + (n - 0.5) * 1.1);
		ALBEDO = mix(vec3(0.050, 0.050, 0.064), vec3(0.62, 0.22, 0.06), exp(-age * 9.0) * n * 1.4);
		ALPHA = a * 0.66 * smoothstep(0.0, 0.10, age) * (1.0 - age) * grow;
	} else {
		float t = TIME * 0.95 + me.x * 5.0;
		float n = texture(noise, vec2(q.x * 0.42 + me.x, q.y * 0.26 - t * 0.55)).r * 0.6 + texture(noise, vec2(q.x * 1.1 - me.x, q.y * 0.62 - t)).r * 0.4;
		float x = q.x + (n - 0.5) * 0.30 * q.y;
		float wide = 0.40 * pow(1.0 - q.y, 0.55) * smoothstep(-0.05, 0.16, q.y);
		float heat = (1.0 - abs(x) / max(wide, 0.01)) * 0.85 + (n - 0.5) * 2.1 - q.y * 0.55 + 0.20;
		vec3 c = mix(vec3(0.55, 0.055, 0.010), vec3(1.0, 0.34, 0.045), smoothstep(0.02, 0.38, heat));
		c = mix(c, vec3(1.0, 0.80, 0.36), smoothstep(0.38, 0.92, heat));
		ALBEDO = c * 1.25;
		ALPHA = smoothstep(0.0, 0.20, heat) * smoothstep(0.0, 0.05, q.y);
	}
}
"""

## What flies off a mast, or up out of the sea. INSTANCE_CUSTOM: which way and how fast. COLOR.a: 1 burns by itself.
const BURST := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
instance uniform float age = 9.0;
varying vec4 tone;
void vertex() {
	vec3 v = INSTANCE_CUSTOM.xyz;
	tone = COLOR;
	float s = v.x * 5.0 + v.z * 9.0 + age * (4.0 + fract(v.x * 7.3) * 9.0);
	VERTEX.xy = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * VERTEX.xy;
	vec3 o = v * age * (1.0 - 0.16 * min(age, 2.0)) + vec3(0.0, -6.5, 0.0) * age * age;
	VERTEX = VERTEX * smoothstep(INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.w * 0.5, age) + inverse(mat3(MODEL_MATRIX)) * o;
}
void fragment() { ALBEDO = tone.rgb * mix(1.0, 1.0 + 1.5 * exp(-age * 1.5), tone.a); }
"""

## Broken water round a hull.
const FOAM := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 hull = vec2(2.3, 8.0);
varying vec3 at;
varying vec3 wpos;
void vertex() { at = VERTEX; wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wpos.xz * 0.06 + vec2(0.0, TIME * 0.02)).r * 0.55 + texture(noise, wpos.xz * 0.21 - vec2(TIME * 0.03, 0.0)).r * 0.45;
	float back = clamp((at.z + hull.y) / (hull.y * 3.2), 0.0, 1.0);  // the wake opens out behind her
	float side = abs(at.x) - hull.x * mix(0.35, 1.9, sqrt(back));
	float line = exp(-side * side * mix(2.6, 0.45, back)) * (1.0 - back);
	float churn = smoothstep(0.0, 1.5, -side) * smoothstep(0.24, 0.32, back) * (1.0 - back) * 0.6;
	ALBEDO = vec3(0.40, 0.46, 0.56);
	ALPHA = clamp((line + churn) * smoothstep(0.30, 0.74, n) * 0.62, 0.0, 0.7);
}
"""

static var _codes := {}
static var _noise: Texture2D


static func mat(code: String) -> ShaderMaterial:
	if not _codes.has(code):
		_codes[code] = Shader.new()
		_codes[code].code = code
	if _noise == null:
		_noise = Harbour10.noise()
	var m := ShaderMaterial.new()
	m.shader = _codes[code]
	if code.contains("sampler2D noise"):
		m.set_shader_parameter("noise", _noise)
	return m


static func thing(parent: Node3D, mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A round sheet of cloud, lower at its rim than in the middle, so it comes down to the horizon.
static func cloud(parent: Node3D) -> MeshInstance3D:
	var v := PackedVector3Array()
	var f := PackedInt32Array()
	var rings := [0.0, 9.0, 18.0, 28.0, 40.0, 55.0, 75.0, 105.0, 150.0, 210.0, 290.0, 430.0]
	for r in rings:
		for k in 48:
			v.append(Vector3(cos(TAU * k / 48.0) * r, -66.0 * pow(r / 430.0, 1.6), sin(TAU * k / 48.0) * r))
	for i in rings.size() - 1:
		for k in 48:
			var a := i * 48 + k
			var b := i * 48 + (k + 1) % 48
			f.append_array([a, a + 48, b, b, a + 48, b + 48])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = f
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := thing(parent, mesh, mat(CLOUD))
	mi.sorting_offset = -400.0  # behind everything else you can see through
	return mi


static func fire(parent: Node3D, seed_ := 0.0) -> MultiMeshInstance3D:
	var at := [Vector3(0, 2.4, 0.6), Vector3(-0.9, 2.4, -2.4), Vector3(0.9, 2.5, 2.6), Vector3(0.1, 2.9, -5.2), Vector3(-0.4, 3.4, 5.2), Vector3(0.2, 5.4, 0.3), Vector3(-0.3, 5.0, -4.4), Vector3(0.5, 5.2, 4.8), Vector3(4.6, 3.2, -0.3)]
	var size := [6.4, 4.6, 4.9, 4.2, 4.4, 3.2, 4.4, 3.6, 2.8]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	mm.mesh = q
	mm.instance_count = at.size() + 8
	for k in 8:  # smoke first, so the flames are drawn over it
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(0.4 * sin(k * 2.0), 4.0, 2.0 * cos(k * 3.0))))
		mm.set_instance_custom_data(k, Color(k / 8.0 + seed_, 1.0, 5.4, 0))
	for k in at.size():
		mm.set_instance_transform(k + 8, Transform3D(Basis.IDENTITY, at[k]))
		mm.set_instance_custom_data(k + 8, Color(fposmod(seed_ + k * 0.37, 1.0), 0.0, size[k], 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat(FIRE)
	mi.custom_aabb = AABB(Vector3(-40, -2, -20), Vector3(80, 60, 40))
	mi.visible = false
	parent.add_child(mi)
	return mi


## Splinters and sparks (wood), or spray (not wood).
static func burst(parent: Node3D, wood: bool) -> MultiMeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	var b := BoxMesh.new()
	b.size = Vector3(0.10, 0.9, 0.10) if wood else Vector3(0.26, 0.5, 0.26)
	mm.mesh = b
	mm.instance_count = 80
	for k in 80:
		var spark := wood and k % 2 == 0
		var a := r.randf() * TAU
		var out := r.randf_range(3.0, 15.0) if wood else r.randf_range(0.5, 5.0)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3(r.randf(), r.randf(), r.randf()).normalized(), r.randf() * TAU).scaled(Vector3.ONE * (0.45 if spark else r.randf_range(0.5, 1.5))), Vector3.ZERO))
		mm.set_instance_custom_data(k, Color(cos(a) * out, r.randf_range(-2.0, 13.0) if wood else r.randf_range(7.0, 19.0), sin(a) * out, r.randf_range(1.1, 2.4)))
		mm.set_instance_color(k, Color(1.0, 0.62, 0.22, 1.0) if spark else (Color(0.06, 0.045, 0.035, 0.0) if wood else Color(0.55, 0.62, 0.74, 0.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat(BURST)
	mi.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	mi.visible = false
	parent.add_child(mi)
	return mi


## One run of lightning through these points, always turned to face you. bright: one number for all of it, or one for each point.
static func ribbon(to: ImmediateMesh, pts: PackedVector3Array, wide: float, bright, eye: Vector3, thin_end := false) -> void:
	if pts.size() < 2:
		return
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in pts.size():
		var run := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		var s := run.cross(eye - pts[i]).normalized() * wide * (1.0 - 0.8 * i / pts.size() if thin_end else 1.0)
		left.append(pts[i] - s)
		right.append(pts[i] + s)
	for i in pts.size() - 1:
		var a: float = bright[i] if bright is Array or bright is PackedFloat32Array else bright
		var b: float = bright[i + 1] if bright is Array or bright is PackedFloat32Array else bright
		for c in [[left[i], -1.0, a], [right[i], 1.0, a], [right[i + 1], 1.0, b], [left[i], -1.0, a], [right[i + 1], 1.0, b], [left[i + 1], -1.0, b]]:
			to.surface_set_color(Color(1, 1, 1, c[2]))
			to.surface_set_uv(Vector2(c[1], 0))
			to.surface_add_vertex(c[0])


## A crooked way from a to b: halved again and again, each time knocked a little to one side.
static func crooked(a: Vector3, b: Vector3, wild: float, r: RandomNumberGenerator, times := 5) -> PackedVector3Array:
	var p := PackedVector3Array([a, b])
	var k := a.distance_to(b) * wild
	for n in times:
		var o := PackedVector3Array()
		for i in p.size() - 1:
			o.append(p[i])
			o.append((p[i] + p[i + 1]) * 0.5 + Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 0.5), r.randf_range(-1, 1)) * k)
		o.append(p[p.size() - 1])
		p = o
		k *= 0.52
	return p


## A soft round glow, added to whatever is behind it.
static func glow(parent: Node3D, col: Color, size: float, flat := false) -> MeshInstance3D:
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	t.gradient.colors = PackedColorArray([Color(1, 1, 1), Color(0.34, 0.34, 0.34), Color(0, 0, 0)])
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = col
	m.albedo_texture = t
	var mesh: PrimitiveMesh
	if flat:
		mesh = PlaneMesh.new()
	else:
		mesh = QuadMesh.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.size = Vector2(size, size)
	return thing(parent, mesh, m)
