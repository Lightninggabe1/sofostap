class_name BladeTrail extends MeshInstance3D
## The light a blade leaves behind it, as wide as the blade itself: hot along the tip, torn into
## streaks as it goes out. arsenal.gd feeds it the two ends of the cutting edge while a cut is fast.

const LIFE := 0.20
# laid over what is behind it rather than added: it has to stay blue on a bright beach
const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 glow : source_color = vec3(0.16, 0.42, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float line(float x, float s) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(vec2(i, s)), hash(vec2(i + 1.0, s)), f); }
void fragment() {
	float age = UV.x;  // 0 on the blade .. 1 gone
	float r = UV.y;    // 0 at the hilt .. 1 at the tip
	float streaks = 0.55 * line(r * 26.0, 1.0) + 0.45 * line(r * 71.0, 2.0);
	float body = smoothstep(age * 1.25 - 0.25, age * 1.25 + 0.35, streaks * 0.75 + r * 0.35);
	float rim = smoothstep(0.90, 0.985, r) * (1.0 - age);
	float a = (body * pow(1.0 - age, 1.6) * mix(0.0, 0.50, smoothstep(0.15, 0.95, r)) + rim * 0.9) * COLOR.a * smoothstep(0.0, 0.12, r);
	ALBEDO = mix(glow, vec3(0.86, 0.95, 1.0), clamp(rim * 0.9 + pow(1.0 - age, 5.0) * r * 0.6 + streaks * r * 0.25, 0.0, 1.0));
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
static var _mat: ShaderMaterial

var pts: Array = []  # [hilt end, tip end, age, strength]
var im := ImmediateMesh.new()


func _init() -> void:
	top_level = true
	mesh = im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	if _mat == null:
		var sh := Shader.new()
		sh.code = CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	material_override = _mat


## Its colour. Sheepy's blue is shared; anyone else's trails get a material of their own.
func tint(c: Color) -> void:
	if not _tints.has(c):
		_tints[c] = _mat.duplicate()
		_tints[c].set_shader_parameter("glow", c)
	material_override = _tints[c]


static var _tints := {}


func feed(a: Vector3, b: Vector3, strength: float, delta: float) -> void:
	for p in pts:
		p[2] += delta / LIFE
	while not pts.is_empty() and pts[0][2] >= 1.0:
		pts.pop_front()
	if strength > 0.0 or not pts.is_empty():
		pts.append([a, b, 0.0, strength])
	_draw_it()


func _draw_it() -> void:
	im.clear_surfaces()
	if pts.size() < 3:
		return
	global_transform = Transform3D.IDENTITY
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(1, pts.size()):
		var p0: Array = pts[maxi(i - 2, 0)]
		var p1: Array = pts[i - 1]
		var p2: Array = pts[i]
		var p3: Array = pts[mini(i + 1, pts.size() - 1)]
		var steps := clampi(int(p1[1].distance_to(p2[1]) / 0.06), 1, 8)
		for s in (steps + 1 if i == pts.size() - 1 else steps):
			var f := float(s) / steps
			var hilt: Vector3 = p1[0].cubic_interpolate(p2[0], p0[0], p3[0], f)
			var tip: Vector3 = p1[1].cubic_interpolate(p2[1], p0[1], p3[1], f)
			var age := clampf(lerpf(p1[2], p2[2], f), 0.0, 1.0)
			var c := Color(1, 1, 1, lerpf(p1[3], p2[3], f))
			im.surface_set_color(c)
			im.surface_set_uv(Vector2(age, 0))
			im.surface_add_vertex(hilt)
			im.surface_set_color(c)
			im.surface_set_uv(Vector2(age, 1))
			im.surface_add_vertex(tip)
	im.surface_end()
