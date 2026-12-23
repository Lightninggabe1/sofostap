extends Node
## Chapter 6's weather and fire (design/chapter6-plan.md, section 1, the mood sheet):
## a storm day like a medieval battle film. Low charcoal clouds racing in the wind, a pale
## sun breaking through now and then, smoke columns leaning with the wind, burning fields and
## thatch, drifting embers, lightning. The rain only comes at the very end and puts the
## fires out.
##
## Phones (main.lite): fewer smoke columns, no ember particles, only 3 real fire lights.

var ch  # chapter6.gd
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var smoke_mat: ShaderMaterial
var fire_mat: ShaderMaterial
var fires := {}  # id -> {root, light (or null), on, size}
var lights_used := 0
var max_lights := 6
var flash_t := 0.0
var next_bolt := 12.0
var rain: CPUParticles3D
var raining := 0.0  # 0..1
var wind := Vector3(0.55, 0, -0.35)  # blowing north-east at first; Thor turns it south
var wind_want := Vector3(0.55, 0, -0.35)
var darkness := 0.0  # 0 at the start, 1 when the storm is overhead (the finale)
var vignette: ColorRect


func _init(chapter) -> void:
	ch = chapter


func build() -> void:
	max_lights = 3 if ch.main.lite else 6
	env = Environment.new()
	_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.58, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_normalized = true
	for i in 7:
		env.set_glow_level(i, [0.0, 0.3, 1.0, 0.8, 0.5, 0.0, 0.0][i])
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.42, 0.42)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.6
	env.fog_height = 1.5
	env.fog_height_density = 0.04
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	ch.add_child(we)
	ch.env = env
	# a pale sun, low in the south-west, behind the clouds
	sun = DirectionalLight3D.new()
	sun.light_color = Color(0.9, 0.88, 0.82)
	sun.light_energy = 0.9
	sun.shadow_enabled = not ch.main.lite
	sun.directional_shadow_max_distance = 55.0
	ch.add_child(sun)
	sun.look_at_from_position(Vector3(-40, 50, 60), Vector3.ZERO)
	_make_mats()
	_vignette()
	_rain()


## Storm clouds: two layers of moving noise over a grey-green sky, darker overhead, with a
## brighter band where the sun tries to break through. `dark` deepens the storm; `flash` is
## lightning.
func _sky() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type sky;
uniform vec3 high_col : source_color = vec3(0.16, 0.17, 0.18);
uniform vec3 low_col : source_color = vec3(0.46, 0.46, 0.44);
uniform vec3 glow_col : source_color = vec3(0.85, 0.72, 0.52);
uniform vec3 ground_col : source_color = vec3(0.16, 0.16, 0.14);
uniform vec2 wind = vec2(0.02, -0.012);
uniform float dark = 0.0;
uniform float flash = 0.0;
uniform vec3 sun_dir = vec3(0.45, 0.35, -0.6);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = mix(low_col, high_col, smoothstep(0.0, 0.55, h));
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.18) * 1.6;
		float t = TIME;
		float n1 = fbm(uv + wind * t);
		float n2 = fbm(uv * 2.2 - wind * t * 1.7 + 4.0);
		float cloud = smoothstep(0.35, 0.8, n1 * 0.65 + n2 * 0.45);
		vec3 dark_cloud = mix(vec3(0.2, 0.21, 0.21), vec3(0.08, 0.09, 0.1), dark);
		vec3 lit_cloud = mix(vec3(0.62, 0.6, 0.56), vec3(0.32, 0.32, 0.31), dark);
		c = mix(c, mix(lit_cloud, dark_cloud, cloud), 0.85);
		// a ragged break where the sun pushes through
		float s = max(dot(d, normalize(sun_dir)), 0.0);
		float gap = smoothstep(0.55, 0.3, n2) * (1.0 - dark);
		c += glow_col * (pow(s, 6.0) * 0.35 + pow(s, 40.0) * 0.6) * gap;
	} else {
		c = mix(low_col * 0.8, ground_col, smoothstep(0.0, 0.08, -h));
	}
	c = mix(c, vec3(0.85, 0.88, 1.0), flash * 0.7);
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


func _make_mats() -> void:
	# smoke: a soft column of drifting noise, dark at the base and greyer as it rises
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.18, 0.17, 0.16, 0.85);
uniform float lean = 0.0;
varying float vy;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vy = UV.y;
	// lean the top of the column with the wind
	VERTEX.x += (1.0 - UV.y) * (1.0 - UV.y) * lean;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, MODEL_MATRIX[1].xyz)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.12;
	float n = noise(vec2(uv.x * 3.0, uv.y * 2.0 + t * 4.0)) * 0.6 + noise(vec2(uv.x * 7.0 + 3.0, uv.y * 5.0 + t * 7.0)) * 0.4;
	float width = mix(0.18, 0.5, 1.0 - uv.y);  // narrow at the fire, wide at the top
	float edge = 1.0 - smoothstep(width * 0.5, width, abs(uv.x - 0.5) + (n - 0.5) * 0.22);
	float a = edge * smoothstep(0.0, 0.15, 1.0 - uv.y) * smoothstep(1.0, 0.85, 1.0 - uv.y + 0.0) * tint.a;
	a *= smoothstep(0.02, 0.25, n + 0.2);
	ALBEDO = mix(tint.rgb * 0.6, tint.rgb * 1.5, 1.0 - uv.y) + vec3(0.25, 0.1, 0.02) * smoothstep(0.75, 1.0, uv.y);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
	smoke_mat = ShaderMaterial.new()
	smoke_mat.shader = sh
	# fire: flickering tongues of flame on a camera-facing card
	var fs := Shader.new()
	fs.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;  // fog on an adding card shows its whole square
uniform float energy = 3.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.21;  // each fire flickers out of step
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, MODEL_MATRIX[1].xyz)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 uv = UV;
	float t = TIME * 2.2 + seed;
	float n = noise(vec2(uv.x * 5.0, uv.y * 3.0 + t)) * 0.7 + noise(vec2(uv.x * 11.0, uv.y * 7.0 + t * 1.8)) * 0.3;
	float h = 1.0 - uv.y;  // 0 at the base, 1 at the top
	float shape = 1.0 - smoothstep(0.15, 0.5, abs(uv.x - 0.5) + h * 0.3);
	float f = shape * smoothstep(h - 0.1, h + 0.35, n);
	vec3 col = mix(vec3(1.0, 0.3, 0.05), vec3(1.0, 0.78, 0.3), smoothstep(0.3, 0.8, f));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = col * f * 1.15;  // phones add in screen colours: any more and the flame goes white
#else
	ALBEDO = col * f * energy;
#endif
	ALPHA = 1.0;
}
"""
	fire_mat = ShaderMaterial.new()
	fire_mat.shader = fs


func _vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	vignette = ColorRect.new()
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float strength = 0.42;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.25, 1.0);
	float v = smoothstep(0.3, 0.85, length(p));
	COLOR = vec4(0.03, 0.025, 0.02, v * strength);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vignette.material = mat
	layer.add_child(vignette)


## Rain that falls round the camera only (it follows you), so it costs the same anywhere.
func _rain() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 260 if ch.main.lite else 700
	rain.lifetime = 0.7
	rain.emitting = false
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(14, 0.5, 14)
	rain.direction = Vector3(0.15, -1, 0.05)
	rain.spread = 3.0
	rain.gravity = Vector3(0, -30, 0)
	rain.initial_velocity_min = 16.0
	rain.initial_velocity_max = 20.0
	rain.particle_flag_align_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.55)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.75, 0.8, 0.85, 0.35)
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = rm
	rain.mesh = q
	ch.add_child(rain)


# ---------- fires ----------

## A fire at a world position: flame cards, a smoke column leaning with the wind, embers,
## and (while there are lights to spare) a flickering light. size ~ metres across.
func fire(id: String, at: Vector3, size := 2.0, smoke := true) -> void:
	if fires.has(id):
		if not fires[id]["on"]:
			fires[id]["root"].show()
			fires[id]["on"] = true
		return
	var root := Node3D.new()
	root.name = "Fire_" + id
	root.set_meta("keep", true)
	ch.floors[ch.F].add_child(root)
	root.global_position = at
	var cards := maxi(2, int(size * 1.2))
	for k in cards:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var hgt := size * randf_range(0.9, 1.4)
		q.size = Vector2(size * 0.7, hgt)
		q.center_offset = Vector3(0, hgt * 0.5, 0)
		mi.mesh = q
		mi.material_override = fire_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.position = Vector3(randf_range(-0.4, 0.4) * size, 0, randf_range(-0.4, 0.4) * size)
	if smoke and (not ch.main.lite or size >= 3.0):
		var sm := MeshInstance3D.new()
		var q2 := QuadMesh.new()
		var tall := 14.0 + size * 6.0
		q2.size = Vector2(tall * 0.45, tall)
		q2.center_offset = Vector3(0, tall * 0.5 + size * 0.6, 0)
		sm.mesh = q2
		var m2: ShaderMaterial = smoke_mat.duplicate()
		m2.set_shader_parameter("lean", 6.0 + size)
		sm.material_override = m2
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sm)
		sm.set_meta("smoke", true)
	if not ch.main.lite:
		var em := CPUParticles3D.new()
		em.amount = 10 + int(size * 4)
		em.lifetime = 2.6
		em.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		em.emission_sphere_radius = size * 0.4
		em.direction = Vector3.UP
		em.spread = 25.0
		em.initial_velocity_min = 1.5
		em.initial_velocity_max = 3.5
		em.gravity = Vector3(wind.x * 2.0, 0.6, wind.z * 2.0)
		var eq := QuadMesh.new()
		eq.size = Vector2(0.07, 0.07)
		var emat := StandardMaterial3D.new()
		emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		emat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		emat.albedo_color = Color(1.0, 0.6, 0.2)
		emat.emission_enabled = true
		emat.emission = Color(1.0, 0.5, 0.15)
		emat.emission_energy_multiplier = 3.0
		eq.material = emat
		em.mesh = eq
		root.add_child(em)
	var light: OmniLight3D = null
	if lights_used < max_lights:
		lights_used += 1
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.22)
		light.light_energy = 1.6 + size * 0.3
		light.omni_range = 6.0 + size * 3.0
		light.shadow_enabled = false
		root.add_child(light)
		light.position = Vector3(0, size * 0.8, 0)
	fires[id] = {"root": root, "light": light, "on": true, "size": size, "at": at}


func put_out(id: String) -> void:
	if not fires.has(id) or not fires[id]["on"]:
		return
	fires[id]["on"] = false
	var root: Node3D = fires[id]["root"]
	FX.puff(root.global_position + Vector3(0, 1.0, 0), Color(0.75, 0.75, 0.75), 18, 0.1)
	root.hide()
	if fires[id]["light"] != null:
		lights_used -= 1
		(fires[id]["light"] as OmniLight3D).queue_free()
		fires[id]["light"] = null


func put_out_all() -> void:
	for id in fires.keys():
		put_out(id)


## A line of fire (the firebreak once the wind turns): fires every few metres from a to b.
func fire_line(prefix: String, a: Vector3, b: Vector3, step := 7.0) -> void:
	var n := maxi(1, int((b - a).length() / step))
	for k in n + 1:
		fire("%s_%d" % [prefix, k], a.lerp(b, float(k) / n), 3.0, k % 2 == 0)


# ---------- the storm's moods ----------

func set_darkness(v: float) -> void:
	darkness = clampf(v, 0.0, 1.0)


func start_rain() -> void:
	rain.emitting = true
	raining = 0.01


func turn_wind_south() -> void:
	wind_want = Vector3(0.1, 0, 1.0)


func _process(delta: float) -> void:
	wind = wind.lerp(wind_want, 1.0 - exp(-delta * 0.6))
	sky_mat.set_shader_parameter("wind", Vector2(wind.x, wind.z) * 0.035)
	sky_mat.set_shader_parameter("dark", darkness)
	# the light dims as the storm comes over
	sun.light_energy = lerpf(0.95, 0.35, darkness) * (1.0 - raining * 0.3)
	env.ambient_light_energy = lerpf(0.6, 0.38, darkness)
	env.fog_density = lerpf(0.0055, 0.009, darkness) + raining * 0.004
	# flicker every fire light; lean every smoke column with the wind
	var t := Time.get_ticks_msec() / 1000.0
	for id in fires:
		var fd: Dictionary = fires[id]
		if not fd["on"]:
			continue
		if fd["light"] != null:
			(fd["light"] as OmniLight3D).light_energy = (1.6 + fd["size"] * 0.3) * (0.75 + 0.25 * sin(t * 11.0 + fd["size"]) * sin(t * 7.3))
	# lightning: a white flash across the sky, the sun flares, thunder a moment later
	next_bolt -= delta
	if next_bolt <= 0.0:
		next_bolt = randf_range(9.0, 22.0) * lerpf(1.0, 0.5, darkness)
		flash_t = 1.0
		get_tree().create_timer(randf_range(0.6, 1.8)).timeout.connect(func(): SFX.play("thunder", -4.0, 0.15))
	if flash_t > 0.0:
		flash_t = maxf(flash_t - delta * 4.0, 0.0)
		var f := flash_t * (0.6 + 0.4 * sin(flash_t * 40.0))
		sky_mat.set_shader_parameter("flash", f)
		sun.light_energy += f * 1.6
	# the rain follows the camera, and builds up once it starts
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		rain.global_position = cam.global_position + Vector3(0, 9, 0)
	if raining > 0.0:
		raining = minf(raining + delta * 0.25, 1.0)
