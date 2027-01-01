class_name Nature
extends Node3D
## Everything green, wet or shady, shared by every outdoor level:
##   survey()   reads the finished land once: where grass and wheat grow, what stands in the way
##   the lawn   real blades that follow the camera (one draw call), bending in the wind and under toys
##   the shade  a top-down picture of every sun shadow, redrawn now and then; the ground and the
##              grass read it, so phones get shadows for one texture lookup instead of a shadow map
##   hedge(), hedge_mat(), wheat_mat(), stream()  the pieces levels build with
## A level makes one, calls survey() for each area after it has merged, then grow().

const TEXEL := 0.5        # metres per dot of the survey map
const SHADE_SPAN := 100.0 # metres across the shade picture
const LAWN := 40.0        # metres across the patch of real blades

static var _mats := {}
static var now: Nature  # the level's own, so Perf.merge_static can show it each area first

var sun: DirectionalLight3D
var lite := false
var grass_col := Color(0.36, 0.5, 0.24)
var wheat_col := Color(0.8, 0.62, 0.3)
var blade_h := 1.0
var strength := 1.0       # 0 turns the sun shadows off (indoors, black night)
var toys: Array = []
var others := Callable()  # everybody else who stands about: friends, whoever a level adds
var _blobs: MultiMesh

var _img: Image
var _rect := Rect2()
var _grass: Array = []    # what the survey found, painted in grow()
var _stops: Array = []
var _lawn: MultiMeshInstance3D
var _wheaty := false  # wheat grows here
var _lawn_mat: ShaderMaterial
var _vp: SubViewport
var _cam: Camera3D
var _shade_mat: ShaderMaterial
var _twins: Array = []
var _last_dir := Vector3.ZERO
var _last_at := Vector3(1e6, 0, 0)
var _tick := 0.0


# ---------- materials ----------

const LEAF_CODE := """
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_disabled;
uniform vec4 tint : source_color;
uniform vec4 tip : source_color;
uniform float metres = 1.6;
uniform float height = 1.7;
uniform float sway = 0.0;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y));
	vec3 t = texture(tex, uv / metres).rgb;
	float up = clamp(wpos.y / height, 0.0, 1.0);
	float wave = 0.5 + 0.5 * sin(wpos.x * 0.35 + wpos.z * 0.22 - TIME * 1.3 + sin(wpos.z * 0.5 + TIME * 0.5));
	vec3 c = mix(tint.rgb, tip.rgb, clamp(t.r * 1.5 - 0.45 + wave * sway, 0.0, 1.0));
	c *= mix(0.4, 1.0, t.r) * mix(0.42, 1.12, smoothstep(0.0, 0.9, up));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	vec2 d = t.gb * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnrm + vec3(d.x, d.y * 0.4, d.y) * 0.5), 0.0)).xyz);
}
"""


static func _leafy(key: String, tint: Color, tip: Color, metres: float, height: float, sway: float, tex: String) -> ShaderMaterial:
	var k := [key, tint]
	if _mats.has(k):
		return _mats[k]
	if not _mats.has("leaf_code"):
		var sh := Shader.new()
		sh.code = LEAF_CODE
		_mats["leaf_code"] = sh
	var m := ShaderMaterial.new()
	m.shader = _mats["leaf_code"]
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tip", tip)
	m.set_shader_parameter("metres", metres)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("tex", load("res://assets/mat/%s.jpg" % tex))
	m.set_meta("kind", key)
	_mats[k] = m
	return m


static func hedge_mat(col := Color(0.2, 0.36, 0.14)) -> ShaderMaterial:
	return _leafy("hedge", col, col.lightened(0.32).lerp(Color(0.7, 0.8, 0.3), 0.25), 1.5, 1.7, 0.0, "leaves")


static func wheat_mat(col := Color(0.72, 0.54, 0.24)) -> ShaderMaterial:
	return _leafy("wheat", col, Color(1.0, 0.86, 0.52), 1.3, 0.72, 0.35, "ears")


## A clipped hedge: rounded shoulders, a slightly wobbly face, closed ends. Along x before yaw.
static func hedge(size: Vector3) -> ArrayMesh:
	var key := ["hedge_mesh", size.snapped(Vector3.ONE * 0.05)]
	if _mats.has(key):
		return _mats[key]
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 0.42
	var w := size.z * 0.5
	var h := size.y
	var r := minf(w, h) * 0.45
	var prof: Array = [Vector2(-w * 0.94, 0), Vector2(-w, h * 0.35), Vector2(-w, h - r), Vector2(-w + r * 0.3, h - r * 0.3), Vector2(-w + r, h),
		Vector2(w - r, h), Vector2(w - r * 0.3, h - r * 0.3), Vector2(w, h - r), Vector2(w, h * 0.35), Vector2(w * 0.94, 0)]
	var cuts := maxi(2, int(size.x / 0.7))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := cuts + 3
	for i in rows:
		var k := clampi(i - 1, 0, cuts)
		var cap := i == 0 or i == rows - 1
		var x := -size.x * 0.5 + size.x * k / cuts
		var end := minf(k, cuts - k) * size.x / cuts
		var full := 0.9 + 0.1 * clampf(end / 0.7, 0.0, 1.0)
		for p: Vector2 in prof:
			var q := Vector3(x, p.y, p.y * 0.0 + p.x)
			var bump := n.get_noise_3d(x + size.x * 3.0, p.y * 2.0, p.x * 2.0) * 0.16
			q.z *= full * (1.0 + bump)
			q.y *= full * (1.0 + bump * 0.7)
			if cap:
				q = Vector3(x, 0.0, 0)
			st.add_vertex(q)
	var c := prof.size()
	for i in rows - 1:
		for j in c - 1:
			var a := i * c + j
			for v in [a, a + 1, a + c, a + 1, a + c + 1, a + c]:
				st.add_index(v)
	st.generate_normals()
	var out := st.commit()
	_mats[key] = out
	return out


const WATER_CODE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec4 deep : source_color;
uniform vec4 shallow : source_color;
uniform vec2 flow = vec2(0.05, 0.02);
uniform float bank = 0.0;      // half the width of a stream; 0 for open water
uniform float across = 0.0;    // the stream's turn, so its banks can be found
uniform vec2 mid = vec2(0.0);
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wpos.xz;
	vec2 a = texture(waves, p * 0.16 + flow * TIME).rg;
	vec2 b = texture(waves, p.yx * 0.27 - flow.yx * TIME * 0.7 + 0.37).rg;
	vec2 d = (a + b - 1.0);
	float ripple = d.x + d.y;
	float side = 0.0;
	if (bank > 0.0) {
		vec2 q = p - mid;
		float s = abs(q.x * sin(across) + q.y * cos(across));
		side = smoothstep(bank - 1.1, bank, s + ripple * 0.5);
	}
	vec3 c = mix(deep.rgb, shallow.rgb, clamp(0.35 + ripple * 0.9 + side * 0.7, 0.0, 1.0));
	float foam = smoothstep(0.8, 0.98, side + ripple * 0.35) * step(0.001, bank);
	c = mix(c, vec3(0.86, 0.94, 0.95), foam * 0.4);
	ALBEDO = c;
	ROUGHNESS = mix(0.06, 0.6, foam);
	METALLIC = 0.15;
	SPECULAR = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(d.x * 0.55, 1.0, d.y * 0.55)), 0.0)).xyz);
}
"""


## A straight stretch of stream with foam along its banks, as a flat box's stand-in.
static func stream(mi: MeshInstance3D, deep := Color(0.1, 0.34, 0.44), shallow := Color(0.36, 0.66, 0.68)) -> void:
	var s: Vector3 = (mi.mesh as BoxMesh).size
	var along := mi.global_transform.basis * (Vector3(1, 0, 0) if s.x > s.z else Vector3(0, 0, 1))
	var side := Vector2(-along.z, along.x)
	mi.material_override = water_mat(deep, shallow, Vector2(along.x, along.z) * 0.08, minf(s.x, s.z), Vector2(mi.global_position.x, mi.global_position.z), atan2(side.x, side.y))


static func water_mat(deep := Color(0.1, 0.34, 0.44), shallow := Color(0.36, 0.66, 0.68), flow := Vector2(0.05, 0.015), width := 0.0, mid := Vector2.ZERO, yaw := 0.0) -> ShaderMaterial:
	if not _mats.has("water_code"):
		var sh := Shader.new()
		sh.code = WATER_CODE
		_mats["water_code"] = sh
		var nt := NoiseTexture2D.new()
		var n := FastNoiseLite.new()
		n.frequency = 0.03
		n.fractal_octaves = 3
		nt.noise = n
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = 10.0
		nt.generate_mipmaps = true
		_mats["waves"] = nt
	var m := ShaderMaterial.new()
	m.shader = _mats["water_code"]
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("shallow", shallow)
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("bank", width * 0.5)
	m.set_shader_parameter("mid", mid)
	m.set_shader_parameter("across", yaw)
	m.set_shader_parameter("waves", _mats["waves"])
	m.set_meta("kind", "water")
	return m


# ---------- the survey ----------

func _init(the_sun: DirectionalLight3D, is_lite: bool) -> void:
	sun = the_sun
	lite = is_lite
	now = self


static func kind_of(m: Material) -> String:
	return m.get_meta("kind", "") if m else ""


## Reads one finished area: call it before Perf.merge_static, while every piece is still itself.
func survey(root: Node3D) -> void:
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if not (n as Node3D).is_visible_in_tree():
			continue
		if n is MeshInstance3D and n.mesh:
			_note(n.global_transform, n.mesh.get_aabb(), n.material_override, n.has_meta("keep"))
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh and not n.has_meta("walks"):
			var mm: MultiMesh = n.multimesh
			var bb: AABB = mm.mesh.get_aabb()
			for i in mm.instance_count:
				_note(n.global_transform * mm.get_instance_transform(i), bb, n.material_override, true)


func _note(xf: Transform3D, bb: AABB, mat: Material, loose: bool) -> void:
	var w := xf * bb
	var kind := kind_of(mat)
	if kind == "grass" and w.end.y < 0.5:
		_grass.append([xf, bb])
		if mat.has_meta("tint"):
			grass_col = mat.get_meta("tint")
	elif w.position.y < 0.3 and w.end.y > 0.012:
		var shrink := 1.0
		if loose and w.size.y > 2.0 and w.size.x < 14.0:
			shrink = 0.3  # a tree: only its trunk stands on the ground
		elif loose and w.size.y < 0.5 and w.size.x < 1.2:
			return  # a flower or a pebble
		_stops.append([xf, bb, shrink, kind == "wheat", w.size.y > 0.9])


## Paint one turned box onto the map.
func _paint(xf: Transform3D, bb: AABB, shrink: float, put: Callable) -> void:
	var c := xf * bb.get_center()
	var ax := Vector2(xf.basis.x.x, xf.basis.x.z) * bb.size.x * 0.5 * shrink
	var az := Vector2(xf.basis.z.x, xf.basis.z.z) * bb.size.z * 0.5 * shrink
	var ay := Vector2(xf.basis.y.x, xf.basis.y.z) * bb.size.y * 0.5 * shrink
	if ay.length() > maxf(ax.length(), az.length()) * 0.7:  # lying on its side
		if ax.length() < az.length():
			ax = ay
		else:
			az = ay
	var reach := Vector2(absf(ax.x) + absf(az.x), absf(ax.y) + absf(az.y))
	var lo := Vector2i(((Vector2(c.x, c.z) - reach - _rect.position) / TEXEL).round())
	var hi := Vector2i(((Vector2(c.x, c.z) + reach - _rect.position) / TEXEL).round())
	lo = lo.max(Vector2i.ZERO)
	hi = hi.min(_img.get_size())
	if hi.x <= lo.x or hi.y <= lo.y:
		return
	var square := (absf(ax.x) < 0.02 or absf(ax.y) < 0.02) and (absf(az.x) < 0.02 or absf(az.y) < 0.02)
	if square:
		put.call(Rect2i(lo, hi - lo))
		return
	var la := maxf(ax.length_squared(), 0.0001)
	var lz := maxf(az.length_squared(), 0.0001)
	for y in range(lo.y, hi.y):
		var from := -1
		for x in range(lo.x, hi.x + 1):
			var q := _rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * TEXEL - Vector2(c.x, c.z)
			var inside := x < hi.x and absf(q.dot(ax)) <= la and absf(q.dot(az)) <= lz
			if inside and from < 0:
				from = x
			elif not inside and from >= 0:
				put.call(Rect2i(from, y, x - from, 1))
				from = -1


## Turn the survey into the map (red grass, green wheat, blue whatever stands tall), then plant.
func grow(area: Rect2) -> void:
	_rect = area
	var size := Vector2i((area.size / TEXEL).ceil())
	_img = Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for g in _grass:
		_paint(g[0], g[1], 1.0, func(r: Rect2i) -> void: _img.fill_rect(r, Color(1, 0, 0)))
	var tall := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for s in _stops:
		var col := Color(0, 1, 0) if s[3] else Color(0, 0, 0)
		_paint(s[0], s[1], s[2], func(r: Rect2i) -> void: _img.fill_rect(r, col))
	for s in _stops:
		if s[4] and not s[3]:
			_paint(s[0], s[1], s[2], func(r: Rect2i) -> void: tall.fill_rect(r, Color(1, 1, 1)))
	var a := _img.get_data()
	var b := tall.get_data()
	for i in b.size():
		if b[i] > 0:
			a[i * 3 + 2] = 255
	_img = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, a)
	_img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(_img)
	var green := not _grass.is_empty()
	_wheaty = _stops.any(func(s): return s[3])
	_grass.clear()
	_stops.clear()
	RenderingServer.global_shader_parameter_set("land_map", tex)
	RenderingServer.global_shader_parameter_set("land_rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	set_meta("tex", tex)
	if green:
		_plant()


# ---------- the lawn ----------

const LAWN_CODE := """
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, specular_disabled;
global uniform sampler2D land_map : filter_linear_mipmap, repeat_disable;
global uniform vec4 land_rect;
global uniform sampler2D sun_map : filter_linear, repeat_disable;
global uniform vec4 sun_rect;
global uniform vec4 sun_shade;
uniform vec4 grass : source_color;
uniform vec4 wheat : source_color;
uniform float span = 40.0;
uniform float tall = 1.0;
uniform float gust = 1.0;
uniform vec4 feet[4];
varying vec3 col;

void vertex() {
	vec2 look = -vec2(INV_VIEW_MATRIX[2].x, INV_VIEW_MATRIX[2].z);
	vec2 mid = CAMERA_POSITION_WORLD.xz + normalize(look + vec2(0.0001)) * span * 0.27;
	vec2 at = MODEL_MATRIX[3].xz;
	at = mid + mod(at - mid + span * 0.5, vec2(span)) - span * 0.5;
	// nothing to draw outside the picture or where nothing grows: stop before the costly part
	vec4 seen = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at.x, 0.3, at.y, 1.0));
	vec3 map = textureLod(land_map, (at - land_rect.xy) / land_rect.zw, 0.0).rgb;
	if (seen.w < -1.5 || abs(seen.x) > seen.w + 2.5 || max(map.r, map.g) < 0.34) {
		VERTEX = vec3(0.0, 0.0, 10.0);
		col = vec3(0.0);
	} else {
	float w = step(0.5, map.g);
	float rnd = fract(sin(dot(floor(MODEL_MATRIX[3].xz * 50.0), vec2(12.99, 78.23))) * 43758.5);
	float patchy = 0.62 + 0.38 * sin(at.x * 0.31 + sin(at.y * 0.23) * 2.0) * sin(at.y * 0.27 + 1.3);
	float g = smoothstep(0.35, 0.9, map.r) * step(rnd, 0.45 + patchy * 0.7);
	float far = smoothstep(span * 0.5, span * 0.5 - 7.0, length(at - mid));
	float grow = max(g, w) * far;
	float k = UV.y;
	// grass is wide at the foot and ends in a point; wheat is a thin stalk with a fat ear
	float width = mix(1.0 - k * 0.92, 0.22 + 0.55 * step(0.5, k), w);
	float h = mix(tall * (0.55 + 0.75 * patchy) * (0.75 + rnd * 0.5), 0.0, w);
	vec3 off = mat3(MODEL_MATRIX) * vec3(VERTEX.x * width, 0.0, VERTEX.z * width);
	vec3 lean = mat3(MODEL_MATRIX) * vec3(NORMAL.x, 0.0, NORMAL.z);
	float y = mix(VERTEX.y * h, (0.62 + 0.42 * rnd) * VERTEX.y / 0.34, w);
	float blow = sin(at.x * 0.55 + at.y * 0.35 - TIME * 1.9 + sin(at.y * 0.4 + TIME * 0.7)) * 0.5 + 0.35;
	vec2 push = vec2(0.86, 0.5) * blow * gust * k * k * mix(0.09, 0.13, w);
	vec2 flat_ = vec2(0.0);
	float press = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 d = at - feet[i].xz;
		float r = 1.0 - smoothstep(0.15, 0.75, length(d));
		flat_ += normalize(d + vec2(0.001)) * r * 0.24 * k;
		press = max(press, r);
	}
	y *= grow * (1.0 - press * 0.6);
	vec3 wp = vec3(at.x, 0.01, at.y) + (off + lean * k * 0.1) * grow + vec3(push.x + flat_.x, y, push.y + flat_.y);
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	if (grow < 0.05) { VERTEX = vec3(0.0, 0.0, 10.0); }
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 gc = grass.rgb * mix(0.62, 1.55 + 0.35 * blow, k) * mix(vec3(1.0), vec3(1.25, 1.08, 0.75), rnd * 0.5);
	vec3 wc = wheat.rgb * mix(0.5, 1.15 + 0.25 * blow, k) * (0.85 + 0.3 * rnd);
	col = mix(gc, wc, w);
	float s = textureLod(sun_map, (at - sun_rect.xy) / sun_rect.zw, 0.0).r * sun_shade.a;
	col *= mix(vec3(1.0), sun_shade.rgb, s);
	}
}

void fragment() {
	NORMAL = normalize(NORMAL);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
"""


## A grass blade ends in a point, so one triangle draws it. Wheat has a fat ear at the top and needs the full strip.
func _tuft(blades: int, pointed := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in blades:
		var a := i * TAU / blades + rng.randf() * 0.8
		var root := Vector3(cos(a * 2.3), 0, sin(a * 1.7)) * rng.randf_range(0.04, 0.34)
		var side := Vector3(cos(a), 0, sin(a)) * 0.019
		var lean := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(0.2, 1.0)
		var h := rng.randf_range(0.15, 0.3)
		var corners := [[-1.0, 0.0], [1.0, 0.0], [0.0, 1.0]] if pointed else [[-1.0, 0.0], [1.0, 0.0], [1.0, 1.0], [-1.0, 0.0], [1.0, 1.0], [-1.0, 1.0]]
		for v in corners:
			st.set_uv(Vector2(v[0], v[1]))
			st.set_normal(lean)
			st.add_vertex(root + side * v[0] + Vector3(0, h * v[1], 0))
	st.index()  # corners shared by two triangles are worked out once
	return st.commit()


func _plant() -> void:
	var sh := Shader.new()
	sh.code = LAWN_CODE
	_lawn_mat = ShaderMaterial.new()
	_lawn_mat.shader = sh
	_lawn_mat.set_shader_parameter("grass", grass_col)
	_lawn_mat.set_shader_parameter("wheat", wheat_col)
	_lawn_mat.set_shader_parameter("span", LAWN)
	_lawn_mat.set_shader_parameter("tall", blade_h)
	_lawn_mat.set_shader_parameter("feet", _four)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft(7 if lite else 9, not _wheaty)
	mm.instance_count = 6400 if lite else 12000
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var side := int(sqrt(mm.instance_count))
	mm.instance_count = side * side
	for i in mm.instance_count:  # an even spread with a wobble: no bald spots, no rows
		var p := Vector2(i % side + rng.randf(), i / side + rng.randf()) * LAWN / side
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), Vector3(p.x, 0, p.y)))
	_lawn = MultiMeshInstance3D.new()
	_lawn.multimesh = mm
	_lawn.material_override = _lawn_mat
	_lawn.custom_aabb = AABB(Vector3(-2000, -5, -2000), Vector3(4000, 10, 4000))
	_lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lawn.set_meta("keep", true)
	add_child(_lawn)


# ---------- the shade ----------

const SHADE_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled, depth_test_disabled, depth_draw_never;
uniform vec2 slope;
varying float high;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = w.y;
	w.xz += slope * max(w.y, 0.0);
	w.y = 0.0;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	if (high < 0.2) { discard; }
	ALBEDO = vec3(1.0);
}
"""


## Copies of everything solid under root, kept in a little world of their own that only the
## shade camera sees. They share the real meshes, so they cost next to nothing. Call after merging.
func cast(root: Node3D) -> void:
	if not lite:
		return  # real shadow maps there
	if _vp == null:
		_make_shade()
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n
		if not g.is_visible_in_tree() or g.has_meta("walks") or g.has_meta("no_shade"):
			continue
		var mat := g.material_override
		if kind_of(mat) in ["wheat", "water", "grass"] or (mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR):
			continue
		var twin: GeometryInstance3D
		if g is MeshInstance3D and g.mesh:
			var box: AABB = g.global_transform * g.get_aabb()
			if box.end.y < 0.3 or box.position.y > 40.0 or box.size.x > 900.0:
				continue
			twin = MeshInstance3D.new()
			twin.mesh = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			twin = MultiMeshInstance3D.new()
			twin.multimesh = g.multimesh
		else:
			continue
		twin.material_override = _shade_mat
		twin.extra_cull_margin = 24.0
		_vp.add_child(twin)
		twin.global_transform = g.global_transform
		_twins.append(twin)


func _make_shade() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(1024, 1024)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.positional_shadow_atlas_size = 0
	add_child(_vp)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	_cam = Camera3D.new()
	_cam.environment = e
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = SHADE_SPAN
	_cam.far = 120.0
	_vp.add_child(_cam)
	_cam.rotation = Vector3(-PI * 0.5, 0, 0)
	_cam.current = true
	var sh := Shader.new()
	sh.code = SHADE_CODE
	_shade_mat = ShaderMaterial.new()
	_shade_mat.shader = sh


## A soft round shadow under everyone, leaning away from the sun: one draw call for all of them.
const BLOB_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled;
varying float dark;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz * 0.992;  // a touch nearer the eye, so it never sinks into a path
	dark = COLOR.a;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.02, 0.03, 0.06);
	ALPHA = dark * (1.0 - smoothstep(0.25, 1.0, r));
}
"""


func _make_blobs() -> void:
	_blobs = MultiMesh.new()
	_blobs.transform_format = MultiMesh.TRANSFORM_3D
	_blobs.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	_blobs.mesh = pm
	_blobs.instance_count = 48
	_blobs.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _blobs
	var sh := Shader.new()
	sh.code = BLOB_CODE
	var m := ShaderMaterial.new()
	m.shader = sh
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 100, 4000))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _blob_tick() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	var dir := -sun.global_transform.basis.z if sun else Vector3.DOWN
	var away := Vector2(dir.x, dir.z) / maxf(-dir.y, 0.3)
	var k := _dark
	var long := away.limit_length(1.3) * k
	var n := 0
	var list: Array = toys + get_tree().get_nodes_in_group("enemies")
	if others.is_valid():
		list += others.call()
	for t in list:
		if n >= _blobs.instance_count:
			break
		if not is_instance_valid(t) or not (t as Node3D).is_visible_in_tree():
			continue
		var p: Vector3 = t.global_position
		if p.distance_squared_to(from) > 1600.0:
			continue
		var floor_y: float = p.y
		if t is CharacterBody3D:
			if t.is_on_floor():
				t.set_meta("floor_y", p.y)
			floor_y = minf(t.get_meta("floor_y", p.y), p.y)
		var up := clampf((p.y - floor_y) / 3.0, 0.0, 1.0)
		var big: float = 0.95 * float(t.get("size") if t.get("size") is float else 1.0)
		var yaw := atan2(long.x, long.y)
		var len := big * (1.0 + long.length() * 0.6)
		var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(big, 1, len) * (1.0 - up * 0.4))
		_blobs.set_instance_transform(n, Transform3D(b, Vector3(p.x, floor_y + 0.04, p.z) + Vector3(long.x, 0, long.y) * big * 0.28))
		_blobs.set_instance_color(n, Color(1, 1, 1, (0.34 + 0.26 * k) * (1.0 - up * 0.6)))
		n += 1
	_blobs.visible_instance_count = n


func _process(delta: float) -> void:
	if _blobs == null and lite:
		_make_blobs()
	if _blobs:
		_blob_tick()
	if _lawn_mat:
		for i in mini(4, toys.size()):
			if is_instance_valid(toys[i]):
				var p: Vector3 = toys[i].global_position
				_lawn_mat.set_shader_parameter("feet", _feet(p, i))
	_tick -= delta
	if _tick > 0.0 or sun == null:
		return
	_tick = 0.2
	_shade_tick()


var _dark := 0.5
var _four := PackedVector4Array([Vector4(0, -99, 9999, 0), Vector4(0, -99, 9999, 0), Vector4(0, -99, 9999, 0), Vector4(0, -99, 9999, 0)])


func _feet(p: Vector3, i: int) -> PackedVector4Array:
	_four[i] = Vector4(p.x, p.y, p.z, 0) if p.y < 0.6 else Vector4(0, -99, 9999, 0)
	return _four


func _shade_tick() -> void:
	# how dark a shadow is: what's left when the sun's share of the light is taken away
	var e := sun.light_energy if sun.is_visible_in_tree() else 0.0
	var dark := clampf(e / (e + 0.75), 0.0, 0.62) * strength
	_dark = dark
	RenderingServer.global_shader_parameter_set("sun_shade", Vector4(1.0 - dark, 1.0 - dark * 0.93, 1.0 - dark * 0.78, 1.0 if _vp else 0.0))
	var dir := -sun.global_transform.basis.z
	var slope := (Vector2(dir.x, dir.z) / maxf(-dir.y, 0.05)).limit_length(2.2)
	RenderingServer.global_shader_parameter_set("sun_dir", Vector4(slope.x, slope.y, 0, 0))
	if _vp == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var look := -cam.global_transform.basis.z
	var at := cam.global_position + Vector3(look.x, 0, look.z).normalized() * SHADE_SPAN * 0.25
	if at.distance_to(_last_at) < 9.0 and dir.angle_to(_last_dir) < 0.012:
		return
	_last_at = at
	_last_dir = dir
	var px := SHADE_SPAN / 1024.0
	var mid := Vector2(at.x, at.z).snapped(Vector2(px, px))
	_shade_mat.set_shader_parameter("slope", slope)
	_cam.global_position = Vector3(mid.x, 60, mid.y)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	RenderingServer.global_shader_parameter_set("sun_map", _vp.get_texture())
	RenderingServer.global_shader_parameter_set("sun_rect", Vector4(mid.x - SHADE_SPAN * 0.5, mid.y - SHADE_SPAN * 0.5, SHADE_SPAN, SHADE_SPAN))


func _exit_tree() -> void:
	if now == self:
		now = null
	RenderingServer.global_shader_parameter_set("sun_shade", Vector4(1, 1, 1, 0))
	RenderingServer.global_shader_parameter_set("land_rect", Vector4(1e6, 1e6, 1, 1))
