class_name Arsenal extends Node3D
## Sheepy's four weapons (models_src/sheepy_arms.py), held at the origin and pointing along -Z, up +Y:
## their metal, the light running through them, and the parts that move.
## lambkin.gd swings them and calls charge / kick; the trail behind a cut is blade_trail.gd.

const MOON := Color(0.50, 0.70, 1.0)
const LOOKS := ["silverwake", "eventide", "duskhammer", "nightpiercer"]
## Where the cutting part of each blade starts and ends, and where the shot leaves each gun.
const REACH := {"silverwake": [0.12, 0.93], "eventide": [0.24, 1.24], "duskhammer": [0.0, 0.41], "nightpiercer": [0.0, 0.72]}
const TIP := {"silverwake": 0.115, "eventide": 0.24}  # how high the point sits: both blades curve up

static var _mesh := {}
static var _metal: Shader
static var _light: Shader

var look := ""
var steel: ShaderMaterial
var aura: ShaderMaterial
var slide: Node3D
var fins: Array[Node3D] = []
var power := 0.0  # how brightly it burns: 0 at rest .. 1 charged or cutting
var want := 0.0
var back := 0.0  # how far the slide has been kicked back
var spread := 0.0

## One surface for everything: metal with worn edges and grime in its corners, engraved, with a
## painted sky to reflect (the phone build has no reflections of its own) and light in its grooves.
const METAL := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 glow : source_color = vec3(0.50, 0.70, 1.0);
uniform float power = 0.0;
uniform float reach = 1.0;
varying vec3 at;
varying vec3 face;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// a dark hall with a cold strip of light overhead and a warm one low down
vec3 hall(vec3 d) {
	vec3 c = mix(vec3(0.10, 0.11, 0.15), vec3(0.34, 0.41, 0.58), smoothstep(-0.7, 0.8, d.y));
	c += vec3(0.85, 0.95, 1.15) * smoothstep(0.10, 0.0, abs(d.y - 0.52 - 0.12 * d.x)) * 1.15;
	c += vec3(0.75, 0.42, 0.20) * smoothstep(0.13, 0.0, abs(d.y + 0.16 - 0.10 * d.z)) * 0.40;
	return c;
}

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	float metal = UV.x;
	float lit = UV.y;
	float wear = smoothstep(0.60, 0.95, COLOR.a);
	float grime = smoothstep(0.46, 0.12, COLOR.a);
	float brush = noise(vec2(at.z * 16.0, (at.y + at.x) * 300.0));
	float smudge = noise(at.yz * 26.0 + at.x * 9.0);
	vec3 col = COLOR.rgb * (0.90 + 0.18 * brush * metal);
	wear *= 0.55 + 0.75 * smudge;
	col = mix(col, vec3(0.62, 0.67, 0.75), wear * 0.55 * step(0.2, metal) * step(COLOR.r, COLOR.b));  // bare metal on dark steel's corners
	col *= 1.0 - 0.62 * grime;
	float rough = mix(0.62, 0.24 + 0.20 * smudge + 0.06 * brush, metal);
	rough = mix(rough, 0.72, grime * 0.7);
	vec3 n = normalize(NORMAL);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	vec3 f = mix(vec3(0.04), col, metal);
	f = mix(f, vec3(1.0), rim * 0.55);
	vec3 shine = (0.55 + 0.45 * metal) * hall(normalize(r + (brush - 0.5) * 0.10)) * f * (1.0 - rough * 0.75) * (1.0 - grime * 0.7) * (0.35 + 0.95 * metal);
	ALBEDO = col * mix(1.0, 0.62, metal);
	float honed = smoothstep(0.55, 0.65, COLOR.b) * metal;  // the ground edge catches every light there is
	METALLIC = metal * 0.55;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	// the light: pulses run up the groove towards the tip
	float run = 0.5 + 0.5 * sin((-at.z / reach) * 16.0 - TIME * (3.0 + 9.0 * power));
	float veins = noise(vec2(-at.z * 24.0 - TIME * 2.4, at.y * 90.0));
	vec3 hot = mix(glow * 0.95, vec3(0.93, 0.97, 1.0), clamp(0.12 + 0.35 * run * veins + 0.28 * power, 0.0, 1.0));
	// some of it spills onto the metal beside it as the weapon charges
	EMISSION = shine * (1.0 + 0.8 * honed) + honed * vec3(0.20, 0.24, 0.32) + col * mix(0.20, 0.10, metal) * (1.0 - grime) * (1.0 - lit) + hot * lit * (0.85 + 0.30 * run + 0.30 * power) + glow * power * rim * 0.55 * metal;
	ALBEDO *= 1.0 - lit;
}
"""

## Silverwake's glow: threads of light licking up a blade that is only light.
const LIGHT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 glow : source_color = vec3(0.50, 0.70, 1.0);
uniform float power = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float s = abs(UV.y * 2.0 - 1.0);
	float a = noise(vec2(UV.x * 9.0 - TIME * 3.6, UV.y * 5.0));
	float b = noise(vec2(UV.x * 21.0 - TIME * 6.2, UV.y * 9.0 + 4.0));
	float tongues = smoothstep(0.42, 0.95, a * 0.65 + b * 0.55 - s * 0.38);
	float body = pow(1.0 - s, 2.6) * 0.42;
	float ends = smoothstep(0.0, 0.10, UV.x) * (1.0 - smoothstep(0.93, 1.0, UV.x) * 0.6);
	float edge = smoothstep(1.0, 0.72, s);
	float amount = (body + tongues * (0.42 + 0.5 * power)) * ends * edge * (0.75 + 0.5 * power);
	ALBEDO = mix(glow, vec3(0.9, 0.96, 1.0), clamp(tongues * 0.5, 0.0, 1.0));
	ALPHA = clamp(amount, 0.0, 1.0) * 0.85;
}
"""


static func build(id: String) -> Arsenal:
	if _mesh.is_empty():
		var sc: Node = (load("res://models/parts/sheepy_arms.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_mesh[str(mi.name)] = mi.mesh
		sc.free()
		_metal = Shader.new()
		_metal.code = METAL
		_light = Shader.new()
		_light.code = LIGHT
	var a := Arsenal.new()
	a._make(id)
	return a


func _part(id: String, at := Vector3.ZERO) -> Node3D:
	var hinge := Node3D.new()
	hinge.position = at
	add_child(hinge)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[id]
	mi.material_override = steel
	hinge.add_child(mi)
	return hinge


func _make(id: String) -> void:
	look = id
	steel = ShaderMaterial.new()
	steel.shader = _metal
	steel.set_shader_parameter("glow", MOON)
	steel.set_shader_parameter("reach", REACH[id][1])
	_part(id)
	match id:
		"silverwake":
			aura = ShaderMaterial.new()
			aura.shader = _light
			aura.set_shader_parameter("glow", MOON)
			var mi := _part("silverwake_aura").get_child(0) as MeshInstance3D
			mi.material_override = aura
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"duskhammer":
			slide = _part("duskhammer_slide")
			for s in [-1.0, 1.0]:
				fins.append(_part("duskhammer_fin", Vector3(s * 0.024, 0.098, -0.165)))
		"nightpiercer":
			for s in [-1.0, 1.0]:
				fins.append(_part("nightpiercer_vane", Vector3(s * 0.027, 0.066, -0.225)))
	_open(0.0)


## 0 folded against the barrel .. 1 swung wide
func _open(k: float) -> void:
	for i in fins.size():
		var s := -1.0 if i == 0 else 1.0
		fins[i].rotation = Vector3(0, -s * (0.03 + (0.42 if look == "duskhammer" else 0.26) * k), 0)


## A shot: the slide slams back and the light flares.
func kick(hard := 1.0) -> void:
	back = hard
	power = maxf(power, 0.7 * hard)
	spread = maxf(spread, 0.55 * hard)


func charge(k: float) -> void:
	want = k


func _process(delta: float) -> void:
	power = lerpf(power, want, 1.0 - exp(-(16.0 if want > power else 6.0) * delta))
	spread = lerpf(spread, want, 1.0 - exp(-14.0 * delta))
	back = move_toward(back, 0.0, delta * 7.0)
	steel.set_shader_parameter("power", power)
	if aura:
		aura.set_shader_parameter("power", power)
	if slide:
		slide.position.z = 0.055 * minf(back, 1.0)
	_open(spread)


## The two ends of the cutting edge (or the muzzle, twice) in the world.
func edge() -> Array:
	return [to_global(Vector3(0, 0, -REACH[look][0])), to_global(Vector3(0, TIP.get(look, 0.0), -REACH[look][1]))]


func muzzle() -> Vector3:
	return to_global(Vector3(0, 0.07, -REACH[look][1]))
