class_name Harbour10
## Hallow Harbour's models (models_src/harbour.py), and what they're made of. Every piece shares one material out of doors, which is wet, and one
## indoors, which is dry. COLOR.a says what a corner is made of; window light has a lamp number, so a house's windows can go on and off one by one.

const CODE := """
shader_type spatial;
//SCREEN
uniform sampler2D brick_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D brick_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform float wet = 1.0;
uniform vec3 sky : source_color = vec3(0.26, 0.30, 0.42);
uniform float lit_from = 999.0;  // the windows up the steps are alight beyond here, and shine on the wet stone
instance uniform vec4 lamps = vec4(0.0);
varying vec3 at;
varying vec3 n_l;
varying vec3 wpos;
varying vec3 side_t;
varying vec3 side_b;

#define GRAIN 0.224
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 4375.5); }

void vertex() {
	at = VERTEX;
	n_l = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 a = abs(NORMAL);
	vec3 t = a.x > a.y && a.x > a.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 b = a.y >= a.x && a.y >= a.z ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
	side_t = (MODEL_MATRIX * vec4(t, 0.0)).xyz;
	side_b = (MODEL_MATRIX * vec4(b, 0.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float kind = COLOR.a;
	float rough = UV.x;
	float metal = UV.y;
	vec3 a = abs(n_l);
	bool flat_ = a.y >= a.x && a.y >= a.z;
	vec2 p = flat_ ? at.xz : (a.x > a.z ? vec2(at.z, -at.y) : vec2(at.x, -at.y));
	float fade = clamp(1.0 - length(fwidth(at)) * 9.0, 0.0, 1.0);
	float g = LIN(texture(grain, p * 0.37).rgb).g;
	float up = smoothstep(0.6, 0.95, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
	vec2 bump = vec2(0.0);
	float shine = 0.0;
	float glow = 0.0;
	float soak = wet;
	if (kind > 0.87) {  // wallpaper
		float s = smoothstep(0.42, 0.5, abs(fract(p.x * 7.0) - 0.5));
		vec2 q = fract(vec2(p.x * 7.0, p.y * 7.0 + 0.5 * floor(p.x * 7.0))) - 0.5;
		float sprig = smoothstep(0.17, 0.11, length(q * vec2(1.5, 1.0)) + 0.06 * sin(atan(q.y, q.x) * 5.0));
		c *= (0.86 + 0.34 * g) * (1.0 + (0.16 * s - 0.24 * sprig) * fade);
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.9, at.y));
	} else if (kind > 0.81) {  // cloth
		float w = sin(p.x * 620.0) * sin(p.y * 620.0);
		c *= (0.74 + 0.65 * g) * (1.0 + 0.10 * w * fade);
		soak *= 0.5;
	} else if (kind > 0.75) {  // cut granite, no joints
		float f = LIN(texture(grain, p * 2.7).rgb).g;
		c *= 0.42 + 0.75 * g + 0.55 * f;
	} else if (kind > 0.69) {  // setts
		vec2 q = p * 0.40;
		vec3 t = LIN(texture(cobble_a, q).rgb);
		c *= (0.30 + 2.3 * t.g) * (0.72 + 0.6 * g);
		bump = (texture(cobble_n, q).rg * 2.0 - 1.0) * 1.15;
	} else if (kind > 0.63) {  // slates
		vec2 q = vec2(a.x > a.z ? at.z : at.x, at.y) / vec2(0.27, 0.155);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = fract(q);
		float h = hash(floor(q));
		c *= (0.70 + 0.55 * g) * (0.72 + 0.56 * h);
		c *= mix(1.0, smoothstep(0.0, 0.10, f.x) * smoothstep(1.0, 0.90, f.x) * mix(0.45, 1.0, smoothstep(0.0, 0.16, f.y)), 0.75 * fade);
		bump = vec2(0.0, (h - 0.5) * 0.35);
		rough = 0.70;
		soak *= 0.5;
	} else if (kind > 0.57) {  // painted render, stained by the weather
		float s = LIN(texture(grain, vec2(p.x * 0.6, p.y * 0.05)).rgb).g;
		float big = LIN(texture(grain, p * 0.09).rgb).g;
		c *= (0.66 + 0.50 * g) * (0.66 + 0.75 * s) * (0.80 + 0.45 * big);
		bump = (texture(stone_n, p * 0.9).rg * 2.0 - 1.0) * 0.25;
	} else if (kind > 0.51) {  // brick
		vec2 q = p * 0.62;
		vec3 t = LIN(texture(brick_a, q).rgb);
		c *= (0.25 + 2.6 * t.r) * (0.70 + 0.65 * g);
		bump = (texture(brick_n, q).rg * 2.0 - 1.0) * 0.9;
	} else if (kind > 0.45) {  // big granite blocks
		vec2 b = p / vec2(0.95, 0.42);
		b.x += 0.5 * mod(floor(b.y), 2.0) + 0.2 * hash(vec2(floor(b.y), 2.0));
		vec2 e = min(fract(b), 1.0 - fract(b)) * vec2(0.95, 0.42);
		float d = min(e.x, e.y);
		float f = LIN(texture(grain, p * 2.1).rgb).g;
		c *= (0.45 + 0.65 * g + 0.55 * f) * (0.74 + 0.5 * hash(floor(b)));
		c *= mix(1.0, mix(0.28, 1.0, smoothstep(0.004, 0.030, d)), fade);
		bump = (texture(stone_n, p * 0.8).rg * 2.0 - 1.0) * 0.7;
	} else if (kind > 0.27) {  // wood: .3 stands, .36 lies along x, .42 lies along z
		vec2 q = kind > 0.39 ? vec2(flat_ ? at.x : at.y, at.z) : (kind > 0.33 ? vec2(flat_ ? at.z : at.y, at.x) : vec2(a.x > a.z ? at.z : at.x, at.y));
		float s = LIN(texture(grain, vec2(q.x * 2.3, q.y * 0.11)).rgb).g;
		float f = LIN(texture(grain, vec2(q.x * 9.0, q.y * 0.35)).rgb).g;
		c *= clamp(1.0 + (s - GRAIN) * 3.2 + (f - GRAIN) * 2.4, 0.25, 1.9);
		soak *= 0.8;
	} else if (kind > 0.15) {  // a window, and the room behind it
		int slot = int(UV.y + 0.5) - 10;
		glow = lamps[clamp(slot, 0, 3)];
		metal = 0.0;
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		shine = (1.0 - min(glow, 1.0)) * (0.05 + 0.5 * edge) + 0.10 * edge;
		rough = 0.1;
		soak = 0.0;
	} else if (kind > 0.05) {  // painted steel, with rust coming through where water sits
		float s = LIN(texture(grain, vec2(p.x * 1.3, p.y * (flat_ ? 1.3 : 0.10))).rgb).g;
		float r = smoothstep(0.50, 0.80, s * 0.65 + g * 0.55) * 0.75;
		c *= 0.72 + 0.55 * g;
		c = mix(c, vec3(0.115, 0.045, 0.018), r * (1.0 - 0.5 * metal));
		rough = mix(rough, 0.85, r);
		metal *= 1.0 - r;
	} else {
		c *= 0.84 + 0.32 * g;
		soak *= 0.5;
	}
	if (wet > 0.0) {
		float low = LIN(texture(grain, wpos.xz * 0.075).rgb).g;
		float pool = smoothstep(0.40, 0.56, low) * up * step(0.45, kind) * step(kind, 0.80);  // puddles, where the stones have sunk
		c *= mix(1.0, 0.66, soak * (0.55 + 0.45 * up));
		rough = mix(rough, rough * 0.48, soak);
		c *= mix(1.0, 0.45, pool * wet);
		rough = mix(rough, 0.05, pool * wet);
		bump *= 1.0 - 0.88 * pool * wet;
		float weed = smoothstep(-0.5, -1.15, wpos.y + 0.5 * g) * step(0.45, kind);
		c = mix(c, c * vec3(0.30, 0.42, 0.22), weed);
	}
	vec3 warm = vec3(0.0);
	if (wpos.z > lit_from && wpos.z > 6.0 && abs(wpos.x) < 3.9) {
		float pane = mod(wpos.z - 6.1, 5.8) - 2.9;
		float near = exp(-pow((abs(wpos.x) - 3.8) * 0.72, 2.0)) * (0.62 + 0.38 * cos(pane * 1.25));
		warm = vec3(1.0, 0.56, 0.24) * near * up * (0.9 + 2.0 * max(0.0, bump.x + bump.y));
	}
	bump *= 0.25 + 0.75 * clamp(1.0 - length(fwidth(at)) * 14.0, 0.0, 1.0);  // far off, no sparkle
	rough = mix(0.5, rough, clamp(1.0 - length(fwidth(at)) * 10.0, 0.25, 1.0));
	if (kind < 0.15 || kind > 0.27) {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(side_t * bump.x + side_b * bump.y, 0.0)).xyz * 0.6);
	}
	ALBEDO = OUT(kind > 0.15 && kind < 0.27 ? vec3(0.010, 0.013, 0.018) : c);
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	SPECULAR = 0.5;
	EMISSION = GLOW(c, c * glow * vec3(1.25, 0.92, 0.60) + LIN(sky) * shine + c * warm);
}
"""

## The storm coming in over the sea: a pale strip left along the horizon, and cloud piled on it. It never moves, so its reflections are made once.
const SKY := """
shader_type sky;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 pale : source_color = vec3(0.36, 0.40, 0.50);
uniform vec3 high : source_color = vec3(0.115, 0.130, 0.185);
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec2 p = d.xz / (y + 0.16);
	float a = texture(noise, p * 0.055).r;
	float b = texture(noise, p * 0.17 + 0.3).r;
	float cloud = smoothstep(0.30, 0.72, a * 0.68 + b * 0.36);
	vec3 c = mix(pale, high * 1.5, smoothstep(0.0, 0.13, y + 0.05 * (a - 0.5)));
	c = mix(c, high, smoothstep(0.1, 0.5, y));
	c *= mix(1.0, 0.50 + 0.35 * b, cloud * smoothstep(0.02, 0.14, y));
	c += pale * 0.16 * smoothstep(0.45, 0.60, a) * smoothstep(0.75, 0.60, a) * smoothstep(0.02, 0.2, y);
	COLOR = d.y < 0.0 ? mix(pale * 0.55, high * 0.35, smoothstep(0.0, -0.1, d.y)) : c;
}
"""

const RAIN := """
shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;
uniform vec4 tone : source_color = vec4(0.66, 0.73, 0.88, 0.25);
varying float show;
varying float along;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 v = VERTEX - o;
	vec3 mid = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * 5.0;
	vec3 size = vec3(11.0, 8.0, 11.0);
	o += vec3(-0.9, -9.5 - fract(o.x * 3.1) * 2.0, 0.5) * TIME;
	o = mid + mod(o - mid + size * 0.5, size) - size * 0.5;
	float far = length(o.xz - CAMERA_POSITION_WORLD.xz);
	show = smoothstep(1.3, 2.4, far);
	along = v.y / 0.42 + 0.5;
	v.xz *= max(1.0, far * 0.30);  // never thinner than a dot on the screen
	VERTEX = o + v + vec3(0.095, 0.0, -0.053) * (along - 0.5) * 0.42;
}
void fragment() {
	ALBEDO = tone.rgb;
	ALPHA = tone.a * show * sin(clamp(along, 0.0, 1.0) * 3.14159);
}
"""

## The sea by night: a slow swell, short chop on top of it near by, and the sky's pale strip lying on it far out.
const SEA := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float far = length(VERTEX);
	float chop = 1.0 - smoothstep(6.0, 45.0, far);
	vec2 a = texture(waves, p * 0.021 + vec2(0.006, 0.011) * TIME).rg - 0.5;
	vec2 b = texture(waves, p.yx * 0.067 + vec2(-0.014, 0.010) * TIME).rg - 0.5;
	vec2 c = texture(waves, p * 0.23 + vec2(0.03, 0.05) * TIME).rg - 0.5;
	vec2 d = a * 0.9 + b * 0.7 + c * 0.45 * chop;
	float crest = smoothstep(0.34, 0.60, d.x + d.y) * chop;
	ALBEDO = mix(vec3(0.006, 0.011, 0.016), vec3(0.060, 0.080, 0.095), crest * 0.7);
	ROUGHNESS = mix(0.13, 0.30, smoothstep(10.0, 160.0, far));
	SPECULAR = 0.55;
	float k = mix(0.75, 0.16, smoothstep(4.0, 130.0, far));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(d.x * k, 1.0, d.y * k)), 0.0)).xyz);
}
"""

const SPLASH := """
shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;
uniform float ferry_z = -8.2;
varying float age;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 4375.5); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 v = VERTEX - o;
	float t = TIME * 2.6 + hash(o.xz) * 10.0;
	age = fract(t);
	vec2 q = o.xz + vec2(hash(vec2(floor(t), o.x)), hash(vec2(o.z, floor(t)))) * 9.0;
	vec2 mid = CAMERA_POSITION_WORLD.xz - INV_VIEW_MATRIX[2].xz * 4.5;
	q = mid + mod(q - mid + 4.5, 9.0) - 4.5;
	float y = 0.012;
	if (q.y < -4.2) {
		y = abs(q.x) < 7.0 && abs(q.y - ferry_z) < 3.0 ? 0.035 : -1.38;
	} else if (q.y > 6.0) {
		y = (floor((min(q.y, 60.0) - 6.0) / 1.5) + 1.0) * 0.22 + 0.010;
	}
	VERTEX = vec3(q.x, y, q.y) + v * (0.25 + age);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.62, 0.69, 0.82);
	ALPHA = smoothstep(0.55, 0.80, r) * smoothstep(1.0, 0.88, r) * (1.0 - age) * 0.34;
}
"""

const PICTURES := {"brick_a": "bricks_a", "brick_n": "bricks_n", "stone_n": "concrete_n", "cobble_a": "cobble_a", "cobble_n": "cobble_n", "grain": "concrete_a"}

static var _meshes := {}
static var _mats := {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sc: Node = (load("res://models/parts/harbour.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		sc.free()
	return _meshes[id]


static func mat(wet := true) -> ShaderMaterial:
	if not _mats.has(wet):
		if not _mats.has("code"):
			_mats["code"] = Shader.new()
			_mats["code"].code = CODE.replace("//SCREEN", Bank.SCREEN)
		var m := ShaderMaterial.new()
		m.shader = _mats["code"]
		for k in PICTURES:
			m.set_shader_parameter(k, load("res://assets/mat/512/%s.jpg" % PICTURES[k]))
		m.set_shader_parameter("wet", 1.0 if wet else 0.0)
		_mats[wet] = m
	return _mats[wet]


static func stand(parent: Node3D, id: String, at := Vector3.ZERO, yaw := 0.0, wet := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = id
	mi.mesh = mesh(id)
	mi.material_override = mat(wet)
	mi.position = at
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi


static func row(parent: Node3D, id: String, xfs: Array, material: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh(id)
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material if material else mat()
	parent.add_child(mi)
	return mi


const STEP_L := 1.5
const STEP_H := 0.22
const TOP_Z := 60.0


static func ground(z: float) -> float:
	return 0.0 if z < 6.0 else (floorf((minf(z, TOP_Z) - 6.0) / STEP_L) + 1.0) * STEP_H


## The steps, their houses and the town on its terraces. Gives back the windows, far to near, as [house, z], three to a house.
static func town(parent: Node3D, solid: Array) -> Dictionary:
	var windows: Array = []
	var uphill: Array = []
	stand(parent, "steps")
	stand(parent, "hill")
	for k in range(8, -1, -1):  # far to near, so the windows come out in the order they light
		var z := 9.0 + k * 5.8
		for s in [-1.0, 1.0]:
			var kind: String = ["a", "b", "d", "c", "a", "d", "b", "c", "d"][(k + (4 if s > 0.0 else 0)) % 9]
			# its door is uphill, so a house on the right is a mirrored one
			var h := stand(parent, "house_" + kind + ("r" if s > 0.0 else "l"), Vector3(s * 3.72, ground(z - 2.6), z), s * PI * 0.5)
			for i in 3:
				windows.append([h, z])
			solid.append(AABB(Vector3(3.72 if s > 0.0 else -7.52, -1, z - 2.85), Vector3(3.8, 15, 5.7)))
	var at := [[], [], [], []]  # the town on its terraces, looking at the sea
	for t in 4:
		for j in 6:
			for s in [-1, 1]:
				if (t * 5 + j * 3 + (1 if s > 0 else 0)) % 7 < 2:
					continue
				var turn := Basis(Vector3.UP, 0.06 * sin(t * 3.1 + j * 1.7 + s))
				at[(t + j * 2 + (1 if s > 0 else 0)) % 4].append(Transform3D(turn, Vector3(s * (11.8 + 6.1 * j + 0.5 * sin(j * 2.3 + t)), 1.15 + 1.9 * t, 17.6 + 11.5 * t + 0.6 * sin(j * 4.0))))
	for k in 4:
		uphill.append(row(parent, ["house_al", "house_br", "house_cl", "house_dr"][k], at[k]))
	# Wren's house, at the head of the steps: its window looks down the whole street and out to sea
	var y := ground(TOP_Z)
	stand(parent, "wren_house", Vector3(0, y, TOP_Z + 2.5))
	var wren_pane := stand(parent, "wren_window", Vector3(0, y + 4.7, TOP_Z + 2.5))
	solid.append(AABB(Vector3(-3.9, y, TOP_Z + 2.5), Vector3(7.8, 8, 5)))
	return {"windows": windows, "uphill": uphill, "wren_pane": wren_pane}


## The quay with its warehouses, crane, sea wall and market.
static func quayside(parent: Node3D, solid: Array) -> void:
	stand(parent, "quay")
	for x in [-12.65, -22.7, 12.65, 22.7]:
		stand(parent, "warehouse", Vector3(x, 0, 5.5))
		solid.append(AABB(Vector3(x - 5, -1, 5.5), Vector3(10, 10, 8)))
	stand(parent, "crane", Vector3(-15.5, 0, -0.15))
	stand(parent, "seawall", Vector3(0, -0.6, 0))
	stand(parent, "stall", Vector3(-7.4, 0, 2.9), 0.10)
	stand(parent, "stall", Vector3(8.2, 0, 2.7), -0.14)
	stand(parent, "fishboxes", Vector3(-5.1, 0, 2.5), 0.4)
	stand(parent, "fishboxes", Vector3(5.6, 0, 1.6), 2.2)
	stand(parent, "fishboxes", Vector3(-9.6, 0, 1.9), 1.3)
	stand(parent, "creels", Vector3(-6.6, 0, -2.2), 0.15)
	stand(parent, "creels", Vector3(5.4, 0, -2.3), -0.2)
	stand(parent, "drums", Vector3(-8.6, 0, 4.6), 0.3)
	stand(parent, "drums", Vector3(6.3, 0, 4.9), 1.9)
	var car := Street.stand(parent, "saloon", Color(0.10, 0.13, 0.16))
	car.position = Vector3(-10.8, 0, 3.6)
	car.rotation.y = 0.35


static func noise() -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.frequency = 0.012
	n.fractal_octaves = 5
	t.noise = n
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	return t


static func sky() -> Sky:
	var sh := Shader.new()
	sh.code = SKY
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise", noise())
	var s := Sky.new()
	s.sky_material = m
	s.radiance_size = Sky.RADIANCE_SIZE_64
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	return s


static func sea() -> ShaderMaterial:
	Nature.water_mat()  # makes the picture of the waves
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SEA
	m.set_shader_parameter("waves", Nature._mats["waves"])
	return m


static func drops(parent: Node3D, code: String, m: Mesh, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = count
	for k in count:
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(fposmod(k * 7.31, 11.0), fposmod(k * 1.93, 8.0), fposmod(k * 3.77, 11.0))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var sh := Shader.new()
	sh.code = code
	var sm := ShaderMaterial.new()
	sm.shader = sh
	mi.material_override = sm
	mi.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	parent.add_child(mi)
	return mi
