extends Node
## Chapter 5's lighting and post-processing: a moonlit night outside, warm windows, and a
## different light inside each kind of room. The camera's position picks the zone, and the
## moon, ambient light, fog, glow and grade ease towards that zone's settings, so walking
## from the courtyard into the ballroom feels like stepping in from the cold.
##
## Zones (world x/z boxes, checked in order):
##   tech   the sentry tower: cold blue screens, crisp contrast
##   cellar under the palace: low amber, thick dusty air
##   grand  the hall, the study wing and the gallery: warm candlelight, soft bloom
##   cosy   the staff wing and the barracks: warm, homely, a little brighter
##   night  everything outside: blue moonlight, ground mist, stars

var ch
var env: Environment
var moon: DirectionalLight3D
var cur := {}
var zone := "night"
var vignette: ColorRect

const MOON_DIR := Vector3(-200, 260, -740)

const ZONES := {
	"night": {"amb": Color(0.34, 0.42, 0.62), "amb_e": 0.42, "moon": Color(0.62, 0.74, 1.0), "moon_e": 0.75,
		"fog": Color(0.09, 0.13, 0.21), "fog_d": 0.0022, "mist": 0.045, "sky": 0.35, "glow": 0.75, "bloom": 0.02,
		"exp": 1.0, "sat": 0.92, "con": 1.08, "bri": 1.0},
	"grand": {"amb": Color(0.7, 0.65, 0.6), "amb_e": 0.2, "moon": Color(0.62, 0.74, 1.0), "moon_e": 0.04,
		"fog": Color(0.22, 0.16, 0.1), "fog_d": 0.0035, "mist": 0.0, "sky": 0.0, "glow": 0.9, "bloom": 0.05,
		"exp": 1.22, "sat": 1.06, "con": 1.06, "bri": 1.0},
	"cosy": {"amb": Color(0.72, 0.67, 0.6), "amb_e": 0.24, "moon": Color(0.62, 0.74, 1.0), "moon_e": 0.04,
		"fog": Color(0.2, 0.15, 0.1), "fog_d": 0.003, "mist": 0.0, "sky": 0.0, "glow": 0.8, "bloom": 0.04,
		"exp": 1.2, "sat": 1.04, "con": 1.04, "bri": 1.0},
	"tech": {"amb": Color(0.38, 0.55, 0.78), "amb_e": 0.34, "moon": Color(0.55, 0.7, 1.0), "moon_e": 0.04,
		"fog": Color(0.04, 0.08, 0.13), "fog_d": 0.004, "mist": 0.0, "sky": 0.0, "glow": 1.0, "bloom": 0.03,
		"exp": 1.08, "sat": 0.88, "con": 1.14, "bri": 1.0},
	"cellar": {"amb": Color(0.68, 0.56, 0.42), "amb_e": 0.2, "moon": Color(0.62, 0.74, 1.0), "moon_e": 0.0,
		"fog": Color(0.16, 0.11, 0.07), "fog_d": 0.012, "mist": 0.0, "sky": 0.0, "glow": 0.85, "bloom": 0.04,
		"exp": 1.15, "sat": 0.95, "con": 1.1, "bri": 1.0},
}

# [zone, x0, x1, z0, z1, y0, y1]
const BOXES := [
	["tech", -247.5, -224.5, -123.5, -100.5, -2.0, 40.0],
	["cellar", -400.0, 400.0, -400.0, 400.0, -60.0, -4.0],
	["grand", -60.0, 60.0, -20.0, 100.0, -4.0, 30.0],
	["grand", -200.0, -60.0, -10.0, 90.0, -4.0, 20.0],
	["grand", -200.0, 80.0, -88.0, -22.0, -4.0, 20.0],
	["cosy", 60.0, 200.0, -10.0, 90.0, -4.0, 20.0],
	["cosy", 170.0, 250.0, -60.0, 260.0, -4.0, 12.0],
	["cosy", -250.0, -170.0, -60.0, 260.0, -4.0, 12.0],
]


func setup(chapter, e: Environment, m: DirectionalLight3D) -> void:
	ch = chapter
	env = e
	moon = m
	_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_normalized = true
	for i in 7:
		env.set_glow_level(i, [0.0, 0.3, 1.0, 0.8, 0.5, 0.0, 0.0][i])
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 0.95
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_height = 0.6
	env.adjustment_enabled = true
	env.adjustment_color_correction = _grade_lut()
	_vignette()
	zone = _zone_at(Vector3(0, 0, 400))
	cur = ZONES[zone].duplicate()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	_apply()


## A night sky: deep blue overhead fading to a hazy horizon, a halo round the moon, and stars.
func _sky() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type sky;
uniform vec3 top_col : source_color = vec3(0.012, 0.022, 0.06);
uniform vec3 mid_col : source_color = vec3(0.035, 0.06, 0.13);
uniform vec3 horizon_col : source_color = vec3(0.14, 0.18, 0.26);
uniform vec3 ground_col : source_color = vec3(0.02, 0.03, 0.045);
uniform vec3 halo_col : source_color = vec3(0.55, 0.64, 0.85);
uniform vec3 moon_dir = vec3(-0.25, 0.32, -0.91);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c;
	if (h > 0.0) {
		c = mix(horizon_col, mid_col, smoothstep(0.0, 0.22, h));
		c = mix(c, top_col, smoothstep(0.22, 0.9, h));
	} else {
		c = mix(horizon_col, ground_col, smoothstep(0.0, 0.06, -h));
	}
	float m = max(dot(d, normalize(moon_dir)), 0.0);
	c += halo_col * (pow(m, 900.0) * 0.5 + pow(m, 60.0) * 0.16 + pow(m, 8.0) * 0.05);
	if (!AT_CUBEMAP_PASS && h > 0.03) {
		vec3 g = d * 260.0;
		vec3 cell = floor(g);
		float s = hash(cell);
		float star = step(0.9975, s) * smoothstep(0.45, 0.05, length(fract(g) - 0.5));
		star *= smoothstep(0.03, 0.25, h) * (1.0 - smoothstep(0.985, 1.0, m));
		c += vec3(0.85, 0.9, 1.0) * star * (0.5 + 0.9 * hash(cell + 7.3));
	}
	COLOR = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	var sky := Sky.new()
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY if not ch.main.lite else Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky


## The film grade, per channel: blacks lifted a touch towards blue, highlights warmed a touch.
## Moonlight stays blue and lamplight stays gold, and neither goes muddy.
func _grade_lut() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.012, 0.018, 0.04), Color(0.24, 0.245, 0.27), Color(0.61, 0.6, 0.585), Color(1.0, 0.975, 0.92)])
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t


## A soft dark edge round the picture, under the HUD.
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
uniform float strength = 0.38;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.25, 1.0);
	float v = smoothstep(0.32, 0.85, length(p));
	COLOR = vec4(0.0, 0.0, 0.02, v * strength);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vignette.material = mat
	layer.add_child(vignette)


func _zone_at(p: Vector3) -> String:
	for b in BOXES:
		if p.x >= b[1] and p.x <= b[2] and p.z >= b[3] and p.z <= b[4] and p.y >= b[5] and p.y <= b[6]:
			return b[0]
	return "night"


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var z := _zone_at(cam.global_position)
	if z != zone:
		# indoors the polished floors would mirror the night sky and look blue: no sky reflections
		env.reflected_light_source = Environment.REFLECTION_SOURCE_BG if z == "night" else Environment.REFLECTION_SOURCE_DISABLED
	zone = z
	var want: Dictionary = ZONES[zone]
	var k := 1.0 - exp(-delta * 3.0)
	for key in want:
		var v = want[key]
		if v is Color:
			cur[key] = (cur[key] as Color).lerp(v, k)
		else:
			cur[key] = lerpf(cur[key], v, k)
	_apply()


func _apply() -> void:
	env.ambient_light_color = cur["amb"]
	env.ambient_light_energy = cur["amb_e"]
	env.fog_light_color = cur["fog"]
	env.fog_density = cur["fog_d"]
	env.fog_height_density = cur["mist"]
	env.fog_sky_affect = cur["sky"]  # indoors the skylights show the night sky, not the room's warm haze
	env.glow_intensity = cur["glow"]
	env.glow_bloom = cur["bloom"]
	env.tonemap_exposure = cur["exp"]
	env.adjustment_saturation = cur["sat"]
	env.adjustment_contrast = cur["con"]
	env.adjustment_brightness = cur["bri"]
	moon.light_color = cur["moon"]
	moon.light_energy = cur["moon_e"]
