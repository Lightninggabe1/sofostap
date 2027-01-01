class_name Bank
## Chapter 1's furniture and fittings, built by models_src/bank.py, and the walls, floors and ceilings round them.
## Every piece is one mesh and they all share one material, so Perf.merge_static can bake them together.

static var _meshes := {}
static var _mats := {}
static var _shaders := {}

## The web build adds light in screen colours, everything else in true light: this keeps the two looking alike.
const SCREEN := """
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define LIN(x) pow(x, vec3(2.2))
#define OUT(x) pow(max(x, vec3(0.0)), vec3(0.4545))
#define GLOW(c, e) (pow(max((c) + (e), vec3(0.0)), vec3(0.4545)) - pow(max(c, vec3(0.0)), vec3(0.4545)))
#else
#define LIN(x) (x)
#define OUT(x) (x)
#define GLOW(c, e) (e)
#endif
"""

## COLOR.a says what each corner is made of; UV is roughness and metal (2 + n: glows n).
const CODE := """
shader_type spatial;
//SCREEN
uniform vec3 sky : source_color = vec3(0.5, 0.42, 0.33);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D veins : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float kind = COLOR.a;
	float rough = UV.x;
	float glow = max(UV.y - 2.0, 0.0);
	vec2 p = facing.y > 0.6 ? at.xz : (facing.x > facing.z ? at.zy : at.xy);
	if (kind > 0.78) {  // wood: long streaks, and a slow drift from board to board
		float g = LIN(texture(grain, vec2(p.x * 0.10, p.y * 1.9)).rgb).g;
		float d = LIN(texture(grain, p * vec2(0.05, 0.35) + 0.37).rgb).g;
		c *= 0.35 + 0.95 * g + 0.55 * d;
		rough += (0.5 - g) * 0.25;
	} else if (kind > 0.6) {  // leather
		float g = LIN(texture(grain, p * 2.6).rgb).g;
		c *= 0.72 + 0.55 * g;
		rough += (g - 0.5) * 0.3;
	} else if (kind > 0.42) {  // stone
		c *= 0.55 + 0.9 * LIN(texture(grain, p * 0.45).rgb).g;
	} else if (kind > 0.25) {  // marble
		c *= 0.25 + 1.0 * LIN(texture(veins, p * 0.42).rgb);
	} else if (kind > 0.08) {  // powder: bright, grainy, with flecks of gold
		float g = texture(grain, p * 1.1).g;
		float g2 = texture(grain, p * 4.7 + at.y * 1.3).g;
		float gx = texture(grain, p * 4.7 + at.y * 1.3 + vec2(0.012, 0.0)).g;
		float gy = texture(grain, p * 4.7 + at.y * 1.3 + vec2(0.0, 0.012)).g;
		vec3 cell = floor(at * 130.0);
		float h = fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 4375.5);
		float close = clamp(1.0 - length(fwidth(at)) * 130.0, 0.0, 1.0);
		vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec2 rill = vec2(texture(grain, p * 0.9).g - texture(grain, p * 0.9 + vec2(0.03, 0.0)).g, texture(grain, p * 0.9).g - texture(grain, p * 0.9 + vec2(0.0, 0.03)).g);
		up = normalize(up + 6.0 * vec3(g2 - gx, 0.0, g2 - gy) + 5.0 * vec3(rill.x, 0.0, rill.y));  // clumps, and where it has slid
		NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
		float lit = 0.10 + 0.55 * up.y * up.y * step(0.0, up.y) + 0.45 * clamp(dot(up, vec3(-0.55, 0.25, -0.72)), 0.0, 1.0);
		glow *= lit * (0.5 + 1.3 * (g - 0.3)) * 0.95;
		c *= (0.55 + 0.7 * g2) * (0.8 + 0.4 * mix(0.5, h, close)) * 0.7;
		c = mix(c, vec3(0.9, 0.55, 0.12), step(0.97, h) * close);
		glow += step(0.988, h) * close * 1.2;  // and here and there a grain catches the light
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float metal = UV.y < 1.5 ? UV.y : 0.0;
	ALBEDO = OUT(c);
	ROUGHNESS = rough;
	METALLIC = metal * 0.85;
	SPECULAR = 0.5;
	// what polished things pick up from the room, which phones don't work out for themselves
	vec3 r = reflect(-VIEW, NORMAL);
	float up = (INV_VIEW_MATRIX * vec4(r, 0.0)).y;
	float shine = 1.0 - smoothstep(0.08, 0.5, rough);
	float room = smoothstep(-0.25, 0.9, up) * 0.85 + 0.12;
	vec3 e = glow > 0.0 ? c * glow : LIN(sky) * room * shine * mix(vec3(0.04 + 0.5 * edge), c * 1.5 + 0.25 * edge, metal);
	EMISSION = GLOW(c, e);
}
"""

const GLASS := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.72, 0.95, 0.86);

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float pane = smoothstep(0.55, 0.62, r.y) * smoothstep(0.92, 0.80, r.y) * step(0.1, abs(r.x));  // a window's worth of light
	ALBEDO = tint * 0.35;
	ROUGHNESS = 0.06;
	EMISSION = tint * (0.30 * edge + 0.28 * pane);
	ALPHA = clamp(0.05 + 0.50 * edge + 0.30 * pane, 0.0, 0.85);
}
"""

const WATER := """
shader_type spatial;
//SCREEN
render_mode cull_disabled, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying float flat_;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flat_ = abs(NORMAL.y);
}

void fragment() {
	if (flat_ > 0.5) {
		float a = texture(grain, at.xz * 0.16 + vec2(TIME * 0.021, TIME * 0.013)).g;
		float b = texture(grain, at.xz * 0.23 - vec2(TIME * 0.017, TIME * 0.026)).g;
		vec2 tilt = vec2(a - b, a + b - 1.0);
		NORMAL = normalize(NORMAL + 0.9 * (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz);
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		ALBEDO = OUT(vec3(0.006, 0.020, 0.026));
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
		EMISSION = vec3(0.16, 0.22, 0.38) * edge * 0.9 + vec3(0.10, 0.55, 0.30) * smoothstep(0.10, 0.24, abs(tilt.x)) * 0.35;
	} else {
		float s = texture(grain, vec2((at.x + at.z) * 0.9, at.y * 0.10 + TIME * 0.34)).g;
		ALBEDO = vec3(0.2, 0.3, 0.32);
		EMISSION = vec3(0.30, 0.52, 0.48) * s * s;
		ALPHA = smoothstep(0.30, 0.78, s) * 0.55;
		ROUGHNESS = 0.1;
	}
}
"""

## Walls, floors and ceilings, drawn by position so the joints line up from wall to wall. Floors of the bank are 9 m apart.
## look: 0 walnut dado under plaster, 1 walnut to the ceiling, 2 white laboratory panels, 3 painted concrete.
const ROOM := """
shader_type spatial;
//SCREEN
uniform int look = 0;
uniform vec3 wall : source_color = vec3(0.6);
uniform vec3 wood : source_color = vec3(0.16, 0.085, 0.045);
uniform vec3 ground : source_color = vec3(0.3);
uniform vec3 sky : source_color = vec3(0.5, 0.42, 0.33);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D veins : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 n_w;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_w = MODEL_NORMAL_MATRIX * NORMAL;
}

// How far into a w x h panel we are: x, y say which way its edge leans, z is 1 in the joint.
vec3 panel(vec2 p, vec2 size, float gap, float bevel) {
	vec2 q = (fract(p / size) - 0.5) * size;
	vec2 e = size * 0.5 - abs(q);
	float d = min(e.x, e.y);
	float lean = smoothstep(gap + bevel, gap + bevel * 0.7, d) * step(gap, d);
	return vec3(e.x < e.y ? sign(q.x) * lean : 0.0, e.x < e.y ? 0.0 : sign(q.y) * lean, 1.0 - smoothstep(gap * 0.6, gap, d));
}

void fragment() {
	vec3 a = abs(n_w);
	float h = at.y - floor(at.y / 9.0 + 0.0001) * 9.0;
	float soft = clamp(1.0 - length(fwidth(at)) * 9.0, 0.0, 1.0);  // far away the joints melt together instead of sparkling
	vec3 c;
	float rough;
	vec3 lean = vec3(0.0);
	float shine = 0.0;
	if (a.y > 0.6) {
		if (n_w.y > 0.0) {  // polished stone underfoot
			vec2 t = look == 2 ? vec2(1.2) : vec2(1.6);
			vec3 k = panel(at.xz, t, 0.006, 0.004);
			vec2 id = floor(at.xz / t);
			float odd = fract(sin(dot(id, vec2(12.99, 78.2))) * 437.5);
			vec3 v = LIN(texture(veins, at.xz * 0.21 + odd * 3.7).rgb);
			c = LIN(ground) * (0.30 + 0.95 * v) * (0.90 + 0.2 * odd) * (1.0 - 0.6 * k.z * soft);
			rough = look == 3 ? 0.55 : 0.20 + 0.2 * v.g;
			shine = look == 3 ? 0.3 : 1.0;
		} else {  // a ceiling of square coffers
			vec3 k = panel(at.xz, vec2(1.2), 0.035, 0.09);
			c = LIN(wall) * mix(0.62, 0.42, k.z * soft) * (0.9 + 0.2 * LIN(texture(grain, at.xz * 0.5).rgb).g);
			lean = vec3(k.x, 0.0, k.y) * soft;
			rough = 0.9;
		}
	} else {
		bool along_x = a.z > a.x;
		vec2 p = vec2(along_x ? at.x : at.z, h);
		float g = LIN(texture(grain, vec2(p.x, at.y) * 0.5).rgb).g;
		vec3 k = vec3(0.0);
		c = LIN(wall) * (0.82 + 0.34 * g);
		rough = 0.85;
		bool timber = look == 1 ? h < 3.7 : (look == 0 && h < 1.12);
		if (h > 3.72) {  // above the rooms: big blocks of cut stone
			vec2 q = vec2(p.x + 0.9 * mod(floor((h - 3.72) / 0.8), 2.0), h - 3.72);
			k = panel(q, vec2(1.8, 0.8), 0.010, 0.022);
			vec3 v = LIN(texture(veins, vec2(p.x, at.y) * 0.17 + floor(q.x / 1.8) * 0.31).rgb);
			c = mix(LIN(wall), vec3(0.50, 0.47, 0.42), 0.6) * (0.40 + 0.75 * v) * (1.0 - 0.55 * k.z * soft);
			rough = 0.6;
		} else if (timber) {
			float y0 = h < 1.12 ? 0.14 : (h < 2.62 ? 1.12 : 2.62);
			float tall = h < 1.12 ? 0.98 : (h < 2.62 ? 1.50 : 1.0);
			k = panel(vec2(p.x, h - y0), vec2(0.96, tall), 0.10, 0.030);
			float id = floor(p.x / 0.96);
			float inside = 1.0 - k.z;
			vec2 w = inside > 0.5 ? vec2(p.y * 0.10, p.x * 1.9) : vec2(p.x * 0.10, p.y * 1.9);
			float s = LIN(texture(grain, w + id * 0.37).rgb).g;
			float s2 = LIN(texture(grain, w * vec2(0.5, 0.22) + id * 0.71).rgb).g;
			c = LIN(wood) * (0.30 + 1.0 * s + 0.6 * s2) * mix(0.78, 1.0, inside);
			rough = 0.36 + 0.2 * s;
			shine = 0.45;
			if (abs(h - 1.12) < 0.016) { c = vec3(0.46, 0.27, 0.08); rough = 0.3; shine = 1.0; k = vec3(0.0); }
		} else if (look == 2) {  // enamelled panels with a steel kick and a green line
			k = panel(vec2(p.x, h - 0.14), vec2(1.2, 1.15), 0.005, 0.008);
			c = LIN(wall) * (0.94 + 0.08 * g) * (1.0 - 0.55 * k.z * soft);
			rough = 0.28;
			shine = 0.5;
			if (abs(h - 1.28) < 0.035) { c = vec3(0.03, 0.22, 0.11); }
			if (h < 0.42) { c = vec3(0.26, 0.28, 0.29); rough = 0.35; shine = 1.0; }
		} else if (look == 3) {  // painted halfway up, board-marked concrete above
			float b = panel(vec2(p.x, h), vec2(2.4, 1.2), 0.008, 0.01).z;
			c *= 1.0 - 0.35 * b * soft;
			if (h < 1.5) { c = vec3(0.045, 0.085, 0.07) * (0.8 + 0.4 * g); rough = 0.5; shine = 0.3; }
			if (abs(h - 1.5) < 0.03) { c = vec3(0.55, 0.36, 0.08); }
		}
		lean = (along_x ? vec3(k.x, k.y, 0.0) : vec3(0.0, k.y, k.x)) * soft;
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.7, h)) * mix(0.86, 1.0, smoothstep(0.0, 0.5, abs(h - 3.6)));  // corners gather shadow
	}
	NORMAL = normalize(NORMAL + 0.55 * (VIEW_MATRIX * vec4(lean, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = OUT(c);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = GLOW(c, LIN(sky) * shine * (0.015 + 0.30 * edge));
}
"""


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sc: Node = (load("res://models/parts/bank.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		sc.free()
	return _meshes.get(id)


static func _make(key: String, code: String, set_: Dictionary) -> ShaderMaterial:
	if not _mats.has(key):
		if not _shaders.has(code):
			_shaders[code] = Shader.new()
			_shaders[code].code = code.replace("//SCREEN", SCREEN)
		var m := ShaderMaterial.new()
		m.shader = _shaders[code]
		for k in set_:
			m.set_shader_parameter(k, set_[k])
		_mats[key] = m
	return _mats[key]


## outside: polished things pick up the night sky instead of a lamplit room.
static func material(outside := false) -> ShaderMaterial:
	return _make("night" if outside else "room", CODE, {"sky": Color(0.30, 0.34, 0.52) if outside else Color(0.5, 0.42, 0.33),
		"grain": load("res://assets/mat/512/concrete_a.jpg"), "veins": load("res://assets/mat/512/marble_a.jpg")})


static func glass() -> ShaderMaterial:
	return _make("glass", GLASS, {})


static func water() -> ShaderMaterial:
	return _make("water", WATER, {"grain": load("res://assets/mat/512/concrete_a.jpg")})


static func room(look: int, wall: Color, ground: Color, wood := Color(0.50, 0.335, 0.225)) -> ShaderMaterial:
	return _make("%d %s %s %s" % [look, wall, ground, wood], ROOM, {"look": look, "wall": wall, "ground": ground, "wood": wood,
		"grain": load("res://assets/mat/512/concrete_a.jpg"), "veins": load("res://assets/mat/512/marble_a.jpg")})


## Puts a piece down with its glass, if it has any. Returns the solid part.
static func stand(parent: Node3D, id: String, outside := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = id.capitalize()
	mi.mesh = mesh(id)
	mi.material_override = material(outside)
	parent.add_child(mi)
	if mesh(id + "_g"):
		var g := MeshInstance3D.new()
		g.mesh = mesh(id + "_g")
		g.material_override = glass()
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(g)
	return mi
