extends Node
## A gentle day and night for free roam (design/roam.md). One number, `clock` (0 midnight,
## 0.25 dawn, 0.5 noon, 0.75 dusk), drives the sky, sun, fog, stars and the big Moonlit moon.
## A whole day takes DAY_SECS. Cheap: one sky shader, one sun, no volumetrics.

const DAY_SECS := 720.0

## [clock, zenith, horizon, sun colour, sun energy, ambient colour, ambient energy, fog colour]
const KEYS := [
	[0.00, Color(0.045, 0.06, 0.17), Color(0.15, 0.19, 0.38), Color(0.62, 0.72, 1.0), 0.55, Color(0.42, 0.5, 0.82), 0.62, Color(0.13, 0.17, 0.33)],
	[0.20, Color(0.07, 0.09, 0.24), Color(0.3, 0.27, 0.45), Color(0.66, 0.72, 1.0), 0.5, Color(0.46, 0.5, 0.8), 0.6, Color(0.2, 0.2, 0.36)],
	[0.27, Color(0.3, 0.42, 0.72), Color(1.0, 0.66, 0.5), Color(1.0, 0.72, 0.5), 0.9, Color(0.72, 0.62, 0.68), 0.6, Color(0.78, 0.6, 0.56)],
	[0.36, Color(0.27, 0.5, 0.86), Color(0.74, 0.86, 0.94), Color(1.0, 0.93, 0.8), 1.15, Color(0.7, 0.76, 0.84), 0.62, Color(0.68, 0.78, 0.86)],
	[0.55, Color(0.24, 0.48, 0.88), Color(0.72, 0.86, 0.96), Color(1.0, 0.96, 0.87), 1.25, Color(0.72, 0.78, 0.84), 0.64, Color(0.68, 0.79, 0.88)],
	[0.68, Color(0.28, 0.42, 0.74), Color(1.0, 0.8, 0.54), Color(1.0, 0.8, 0.54), 1.2, Color(0.78, 0.7, 0.66), 0.6, Color(0.86, 0.72, 0.54)],
	[0.76, Color(0.2, 0.2, 0.46), Color(0.98, 0.5, 0.4), Color(1.0, 0.56, 0.4), 0.85, Color(0.66, 0.54, 0.68), 0.6, Color(0.6, 0.4, 0.44)],
	[0.84, Color(0.07, 0.085, 0.23), Color(0.26, 0.24, 0.45), Color(0.64, 0.72, 1.0), 0.5, Color(0.45, 0.5, 0.82), 0.62, Color(0.18, 0.19, 0.36)],
	[1.00, Color(0.045, 0.06, 0.17), Color(0.15, 0.19, 0.38), Color(0.62, 0.72, 1.0), 0.55, Color(0.42, 0.5, 0.82), 0.62, Color(0.13, 0.17, 0.33)],
]

var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var sky_mat: ShaderMaterial
var clock := 0.62
var running := true
var cloud := 0.0      # weather.gd: 0 fine, 1 grey all over
var main_floor_hidden := false  # inside the castle, where the lamps do the lighting
var indoors := false  # in the palace room: warm lamplight, whatever the hour
var fireflies: CPUParticles3D
var lite := false
var gloom := 0.0  # 1 under Orlov's trees: dim, green and misty at any hour
var _tick := 0.0


func build(parent: Node3D, is_lite: bool) -> void:
	lite = is_lite
	env = Environment.new()
	var sh := Shader.new()
	sh.code = """
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform vec3 sun_col : source_color;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_dir = vec3(0.35, 0.42, -0.83);
uniform float night = 0.0;
uniform float grey = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; } return v; }

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 c = mix(low, top, smoothstep(0.0, 0.5, h));
	// the sun and the glow round it
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 8.0) * 0.22 + pow(s, 90.0) * 0.5 + smoothstep(0.9992, 0.9996, s) * 2.0) * (1.0 - night);
	if (d.y > 0.0) {
		// stars: one in each little cell of the sky, twinkling
		vec2 g = d.xz / (d.y + 0.35) * 46.0;
		vec2 cell = floor(g);
		float r = hash(cell);
		vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.6 + 0.2;
		float star = smoothstep(0.13, 0.0, length(fract(g) - off)) * step(0.8, r);
		c += vec3(0.85, 0.9, 1.0) * star * night * (0.55 + 0.45 * sin(TIME * (1.0 + r * 3.0) + r * 40.0)) * smoothstep(0.03, 0.25, d.y);
	}
	// Moonlit's moon: big, creamy, with soft seas and a halo
	vec3 md = normalize(moon_dir);
	float m = dot(d, md);
	float disc = smoothstep(0.9952, 0.9957, m);
	vec3 mx = normalize(cross(vec3(0.0, 1.0, 0.0), md));
	vec2 mp = vec2(dot(d, mx), dot(d, cross(md, mx))) * 26.0;
	float seas = smoothstep(0.42, 0.7, fbm(mp + 5.0));
	vec3 moon = mix(vec3(1.0, 0.97, 0.86), vec3(0.82, 0.82, 0.86), seas);
	c = mix(c, moon * 1.25, disc * smoothstep(0.1, 0.6, night));
	c += vec3(0.5, 0.58, 0.9) * (pow(max(m, 0.0), 60.0) * 0.4 + pow(max(m, 0.0), 7.0) * 0.1) * night;
	if (d.y > 0.0) {  // soft drifting clouds
		vec2 uv = d.xz / (d.y + 0.2) * 1.1 + vec2(TIME * 0.006, TIME * 0.003);
		float cl = smoothstep(0.5 - grey * 0.42, 0.82 - grey * 0.2, fbm(uv)) * smoothstep(0.02, 0.2, d.y);
		vec3 lit = mix(mix(vec3(1.0), low, 0.45), top * 1.7 + 0.03, night) * (1.0 - grey * 0.22);
		c = mix(c, lit, cl * mix(mix(0.75, 0.4, night), 0.92, grey));
	} else {
		c = mix(low, low * 0.55, smoothstep(0.0, 0.2, -d.y));
	}
	COLOR = c;
}
"""
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = sh
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_normalized = true
	for i in 7:
		env.set_glow_level(i, [0.0, 0.3, 1.0, 0.8, 0.5, 0.0, 0.0][i])
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = not lite
	sun.directional_shadow_max_distance = 60.0
	parent.add_child(sun)
	fill = DirectionalLight3D.new()  # sky light from the other side: rounds off whatever faces away from the sun
	fill.shadow_enabled = false
	fill.light_specular = 0.0
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	parent.add_child(fill)
	fireflies = CPUParticles3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.022
	fm.height = 0.044
	fm.radial_segments = 6
	fm.rings = 3
	fireflies.mesh = fm
	fireflies.material_override = Perf.glow(Color(1.0, 0.92, 0.45), 4.0)
	fireflies.amount = 14 if lite else 30
	fireflies.lifetime = 5.0
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(13, 1.1, 13)
	fireflies.gravity = Vector3.ZERO
	fireflies.initial_velocity_min = 0.2
	fireflies.initial_velocity_max = 0.6
	fireflies.spread = 180.0
	var cv := Curve.new()
	for q in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.45, 0.15), Vector2(0.7, 1), Vector2(1, 0)]:
		cv.add_point(q)
	fireflies.scale_amount_curve = cv
	fireflies.emitting = false
	parent.add_child(fireflies)
	apply()


## 0 by day, 1 at night.
func night() -> float:
	return clampf(maxf(smoothstep(0.74, 0.84, clock), 1.0 - smoothstep(0.19, 0.28, clock)), 0.0, 1.0)


func is_night() -> bool:
	return night() > 0.5


## Where the sunlight comes from, flat along the ground.
func sun_from() -> Vector3:
	var ang := (clock - 0.25) * TAU
	return Vector3(cos(ang) * 0.9, 0, 0.45).normalized()


func hour_name() -> String:
	if clock < 0.2 or clock >= 0.84:
		return "NIGHT"
	if clock < 0.32:
		return "DAWN"
	if clock < 0.46:
		return "MORNING"
	if clock < 0.64:
		return "AFTERNOON"
	return "GOLDEN HOUR" if clock < 0.75 else "DUSK"


func apply() -> void:
	var i := 0
	while i < KEYS.size() - 2 and clock >= KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var k: float = clampf((clock - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var n := night()
	var top := (a[1] as Color).lerp(b[1], k)
	var low := (a[2] as Color).lerp(b[2], k)
	var slate := Color(0.5, 0.56, 0.64).lerp(Color(0.1, 0.12, 0.2), n)
	sky_mat.set_shader_parameter("top", top.lerp(slate.darkened(0.12), cloud * 0.8))
	sky_mat.set_shader_parameter("low", low.lerp(slate.lightened(0.18), cloud * 0.8))
	sky_mat.set_shader_parameter("grey", cloud)
	sky_mat.set_shader_parameter("sun_col", (a[3] as Color).lerp(b[3], k))
	sky_mat.set_shader_parameter("night", n)
	# the sun crosses from the east (dawn) over the south to the west; at night the light is the moon's
	var ang := (clock - 0.25) * TAU
	var dir := Vector3(cos(ang) * 0.9, maxf(sin(ang), -0.3), 0.45)
	sky_mat.set_shader_parameter("sun_dir", dir.normalized())
	var from := Vector3(cos(ang) * 0.9, maxf(sin(ang), 0.24), 0.45).normalized()
	from = from.slerp(Vector3(0.35, 0.62, -0.7).normalized(), n) if from.dot(Vector3(0.35, 0.62, -0.7)) > -0.98 else from
	sun.look_at_from_position(from * 50.0, Vector3.ZERO)
	sun.light_color = (a[3] as Color).lerp(b[3], k)
	sun.light_energy = lerpf(a[4], b[4], k)
	env.ambient_light_color = (a[5] as Color).lerp(b[5], k)
	env.ambient_light_energy = lerpf(a[6], b[6], k)
	env.fog_light_color = (a[7] as Color).lerp(b[7], k)
	if cloud > 0.0:  # flat, cool light, and the far hills go soft
		sun.light_energy *= 1.0 - 0.6 * cloud
		sun.light_color = sun.light_color.lerp(Color(0.85, 0.9, 1.0), cloud * 0.7)
		env.ambient_light_color = env.ambient_light_color.lerp(slate.lightened(0.3), cloud * 0.6)
		env.ambient_light_energy *= 1.0 + 0.15 * cloud
		env.fog_light_color = env.fog_light_color.lerp(slate.lightened(0.12), cloud * 0.85)
	env.fog_density = 0.0028 + 0.0035 * cloud
	fill.look_at_from_position(Vector3(-from.x, 0.55, -from.z) * 50.0, Vector3.ZERO)
	fill.light_color = env.ambient_light_color
	fill.light_energy = 0.3 * (1.0 - 0.5 * cloud)
	fill.visible = not indoors
	env.ambient_light_energy *= 0.86
	if gloom > 0.0:
		var teal := Color(0.36, 0.5, 0.48).lerp(Color(0.19, 0.3, 0.35), n)
		sun.light_energy *= 1.0 - 0.5 * gloom
		sun.light_color = sun.light_color.lerp(Color(0.72, 0.9, 0.78), 0.45 * gloom)
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.5, 0.7, 0.68), 0.6 * gloom)
		env.ambient_light_energy *= 1.0 + lerpf(0.8, 1.7, n) * gloom
		env.fog_light_color = env.fog_light_color.lerp(teal, 0.85 * gloom)
		env.fog_enabled = true  # the forest is foggy at every hour and in every weather
		env.fog_density = maxf(env.fog_density, 0.0028) + lerpf(0.019, 0.032, n) * gloom
		env.fog_sky_affect = 0.92 * gloom  # no stars, no blue: the mist closes over the trees
		sky_mat.set_shader_parameter("top", top.lerp(teal.darkened(0.15), 0.95 * gloom))
		sky_mat.set_shader_parameter("low", low.lerp(teal, 0.95 * gloom))
		sky_mat.set_shader_parameter("sun_col", (a[3] as Color).lerp(b[3], k).lerp(Color.BLACK, 0.85 * gloom))
		sky_mat.set_shader_parameter("grey", maxf(cloud, 0.5 * gloom))
		sky_mat.set_shader_parameter("night", n * (1.0 - gloom))  # no stars and no moon through it
	sun.visible = not indoors
	CastleKit.hour(smoothstep(0.35, 0.9, maxf(n, cloud * 0.55)), low.lerp(top, 0.4))
	ManorWalls.hour(smoothstep(0.35, 0.9, n), clock, top.lerp(slate, cloud * 0.6), low.lerp(slate.lightened(0.2), cloud * 0.6))
	if indoors:
		env.ambient_light_color = Color(1.0, 0.86, 0.7)
		env.ambient_light_energy = 0.75
		if main_floor_hidden:
			env.ambient_light_color = Color(1.0, 0.93, 0.84)
			env.ambient_light_energy = 0.62
			env.fog_density = 0.0006


func _process(delta: float) -> void:
	if running:
		clock = fposmod(clock + delta / DAY_SECS, 1.0)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		apply()
		fireflies.emitting = is_night() and not indoors and cloud < 0.6
