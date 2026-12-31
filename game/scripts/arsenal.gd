class_name Arsenal extends Node3D
## The toys' own weapons (models_src/sheepy_arms.py and retro_arms.py), held at the origin and pointing along -Z,
## up +Y: their metal, the light running through them, and the parts that move.
## lambkin.gd swings them and calls charge / kick; the trail behind a cut is blade_trail.gd.

const MOON := Color(0.50, 0.70, 1.0)
const AMBER := Color(1.0, 0.56, 0.13)
const SEA := Color(0.42, 0.95, 0.80)
const LOOKS := ["silverwake", "eventide", "duskhammer", "nightpiercer", "witness", "verdict", "slipstream", "longline", "waddle"]
const GLOW := {"witness": AMBER, "verdict": AMBER, "scanner": AMBER, "longline_pack": SEA, "slipstream": SEA, "longline": SEA}  # the rest are MOON
## Where the cutting part of each blade starts and ends, and where the shot leaves each gun.
const REACH := {"silverwake": [0.12, 0.93], "eventide": [0.24, 1.24], "duskhammer": [0.0, 0.41], "nightpiercer": [0.0, 0.72],
	"witness": [0.0, 0.375], "verdict": [0.0, 1.0], "slipstream": [-0.10, 0.63], "longline": [0.0, 0.66], "scanner": [0.0, 0.17], "longline_pack": [0.0, 0.17], "waddle": [0.0, 0.39]}
const PAL := 0.60  # how big Waddle is in Sheepy's paws
const TIP := {"silverwake": 0.115, "eventide": 0.24, "slipstream": 0.09}  # how high the point sits: both blades curve up

static var _mesh := {}
static var _metal: Shader
static var _light: Shader
static var _worn: Shader

var look := ""
var steel: ShaderMaterial
var aura: ShaderMaterial
var slide: Node3D
var fins: Array[Node3D] = []
var power := 0.0  # how brightly it burns: 0 at rest .. 1 charged or cutting
var want := 0.0
var back := 0.0  # how far the slide has been kicked back
var spread := 0.0
# a revolver's cylinder: turning on, swinging out, and the bars left on its little screen
var drums: Array[Node3D] = []
var hammer: Node3D
var cock := 0.0  # 1: the hammer is right back
var pips: Array[Node3D] = []
var rounds := 6
var turned := 0.0
var out := 0.0  # 1: the cylinder is swung out to load
var whirl := 0.0  # spinning free as it shuts
var spear: Node3D  # the harpoon lying in its rails
var pal: Node  # Waddle himself (pip.gd), when Sheepy is the one holding him
var wet := 0.0  # seconds until the stream stops, unless toy.gd keeps it up
var gone := 0.0  # seconds until the next one slides up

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

## The older weapons: parkerised steel that has been carried for years. Grain and scratches come off one tile
## (models_src/wear_map.py); edges are rubbed to bare steel, paint has chipped, oil and dust sit in the corners.
const WORN := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D tile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 glow : source_color = vec3(1.0, 0.56, 0.13);
uniform float power = 0.0;
uniform float reach = 1.0;
varying vec3 at;
varying vec3 face;

vec3 hall(vec3 d) {
	vec3 c = mix(vec3(0.09, 0.085, 0.08), vec3(0.46, 0.51, 0.60), smoothstep(-0.6, 0.9, d.y));
	c += vec3(0.95, 0.97, 1.0) * smoothstep(0.30, 0.0, abs(d.y - 0.55 - 0.12 * d.x)) * 0.75;
	return c;
}

void vertex() {
	at = VERTEX;
	face = NORMAL;
}

void fragment() {
	float metal = step(0.5, UV.x);
	float paint = step(0.03, UV.x) * step(UV.x, 0.08);  // painted on steel
	float bake = step(0.10, UV.x) * step(UV.x, 0.15);  // chequered grip panels
	float lit = UV.y;
	vec3 side = abs(normalize(face));
	bool from_side = side.x > max(side.y, side.z);
	bool from_top = side.y > side.z;
	vec2 q = from_side ? at.zy : (from_top ? at.zx : at.xy);
	vec4 t = texture(tile, q * 7.0);
	vec4 far = texture(tile, q * 1.7 + 0.37);
	const float STEP = 0.0006;
	vec2 slope = vec2(texture(tile, (q + vec2(STEP, 0.0)) * 7.0).r - t.r, texture(tile, (q + vec2(0.0, STEP)) * 7.0).r - t.r) * mix(0.55, 0.30, bake);
	// how far down to bare steel: outside edges first, more where hands and holsters rub
	float worn = smoothstep(0.60, 0.86, COLOR.a + (far.b - 0.5) * 0.34 + (t.r - 0.5) * 0.20);
	float nick = t.g * smoothstep(0.42, 0.66, far.b);
	float chip = smoothstep(0.50, 0.60, far.r * 0.4 + t.b * 0.35 + t.g * 0.5 + COLOR.a * 0.25 - 0.02);
	float grime = smoothstep(0.50, 0.14, COLOR.a + (t.b - 0.5) * 0.15);
	vec3 col = COLOR.rgb * (0.62 + 0.76 * t.r) * (0.70 + 0.60 * far.b);
	vec3 bare = vec3(0.46, 0.45, 0.43) * (0.6 + 0.8 * t.r);
	col = mix(col, vec3(0.034, 0.035, 0.037) * (0.6 + 0.8 * t.r), paint * chip);
	float rough = mix(0.80, 0.56 + 0.22 * (t.r - 0.5), metal);
	float shown = metal * step(COLOR.r, 0.2) * max(worn * 0.85, nick * 0.60);
	col = mix(col, bare, shown);
	rough = mix(rough, 0.36, shown);
	col = mix(col, col * 1.7 + 0.01, (1.0 - metal) * (worn * 0.35 + nick * 0.30));
	if (bake > 0.5 && from_side) {
		vec2 g = abs(fract(vec2(q.x * 1.25 + q.y, q.x * 1.25 - q.y) / 0.0062) - 0.5);
		float cut = smoothstep(0.34, 0.47, max(g.x, g.y)) * (1.0 - 0.6 * worn);
		col *= 1.0 - 0.62 * cut;
		rough = 0.46 + 0.3 * cut;
	}
	col = mix(col, vec3(0.020, 0.015, 0.010), grime * 0.66);
	rough = mix(rough, 0.90, grime * 0.8);
	vec3 tilt = from_side ? vec3(0.0, slope.y, slope.x) : (from_top ? vec3(slope.y, 0.0, slope.x) : vec3(slope, 0.0));
	vec3 n = normalize(NORMAL - (VIEW_MATRIX * MODEL_MATRIX * vec4(tilt, 0.0)).xyz * (1.0 - lit));
	NORMAL = n;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	float real = max(metal, paint * chip);
	vec3 f = mix(mix(vec3(0.03), col, real), vec3(1.0), rim * 0.25);
	vec3 shine = hall(r) * f * (1.15 - rough) * (1.0 - grime) * mix(0.7, 3.6, real);
	METALLIC = real * 0.45;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	// the screens and the light in the grooves: behind scratched glass, never brighter than a lamp
	float run = 0.5 + 0.5 * sin((-at.z / reach) * 14.0 - TIME * (2.0 + 8.0 * power));
	vec3 lamp = COLOR.rgb * (0.62 + 0.25 * run * power + 0.75 * power) * (0.80 + 0.4 * t.r) * (1.0 - 0.45 * nick) + shine * 0.4;
	ALBEDO = col * (1.0 - lit) * mix(1.0, 0.80, real);
	EMISSION = mix(shine + col * 0.22, lamp, lit) + glow * power * rim * 0.22 * metal;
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
		for f in ["sheepy_arms", "retro_arms"]:
			var sc: Node = (load("res://models/parts/%s.glb" % f) as PackedScene).instantiate()
			for mi in sc.find_children("*", "MeshInstance3D", true, false):
				_mesh[str(mi.name)] = mi.mesh
			sc.free()
		_metal = Shader.new()
		_metal.code = METAL
		_worn = Shader.new()
		_worn.code = WORN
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
	if id == "waddle":  # on his front, head to the shoulder, the business end away from it
		var toy: Node3D = load("res://scripts/pip.gd").build()
		pal = toy.get_meta("rig_anim")
		pal.carried = true
		toy.transform = _lie(0.0)
		add_child(toy)
		return
	steel = ShaderMaterial.new()
	steel.shader = _worn if GLOW.has(id) else _metal
	if GLOW.has(id):
		steel.set_shader_parameter("tile", load("res://models/parts/arm_wear.png"))
	steel.set_shader_parameter("glow", GLOW.get(id, MOON))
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
		"witness":
			_revolver(0.0)
			for i in 6:
				pips.append(_part("witness_pip", Vector3(-0.0095 + 0.0038 * i, 0.1335, 0.0372)))
		"verdict":
			_revolver(0.0)
			_revolver(0.345)
		"longline":
			spear = _part("longline_spear")
	_open(0.0)


func _revolver(ahead: float) -> void:
	drums.append(_part("witness_drum", Vector3(0, 0.0735, -0.0625 - ahead)))
	if hammer == null:
		hammer = _part("witness_hammer", Vector3(0, 0.084, 0.022))


## 0 folded against the barrel .. 1 swung wide
func _open(k: float) -> void:
	for i in fins.size():
		var s := -1.0 if i == 0 else 1.0
		fins[i].rotation = Vector3(0, -s * (0.03 + (0.42 if look == "duskhammer" else 0.26) * k), 0)


## A shot: the slide slams back and the light flares.
func kick(hard := 1.0) -> void:
	back = hard
	if pal:
		pal.gulp = maxf(pal.gulp, minf(hard, 1.0))
		return
	power = maxf(power, 0.7 * hard)
	if not drums.is_empty():
		turned -= PI / 3.0
		cock = 0.0
		rounds = maxi(rounds - 1, 0)
	if spear:
		gone = 0.42
	spread = maxf(spread, 0.55 * hard)


## How Waddle lies in the arm: on his tummy, tail end forward. `over` 1..0 is what's left of a flip.
func _lie(over: float) -> Transform3D:
	var b := Basis(Vector3.RIGHT, -over * TAU) * Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	var mid := Vector3(0, 0.45 * PAL, 0)  # he turns about his middle
	var at := Vector3(0, 0, -0.36) + Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP) * mid + Vector3(0, sin(over * PI) * 0.55, 0)
	return Transform3D(b * PAL, at - b * mid)


## Tossed up, over once, and caught again.
func flip() -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float): (pal.get_parent() as Node3D).transform = _lie(k), 1.0, 0.0, 0.5)
	tw.tween_callback(func(): kick(0.8))


func charge(k: float) -> void:
	want = k


func _process(delta: float) -> void:
	if pal:
		wet = maxf(wet - delta, 0.0)
		pal.grip = move_toward(pal.grip, 1.0 if wet > 0.0 else 0.0, delta * 9.0)
		var stream := get_node_or_null("Stream") as CPUParticles3D
		if stream and wet <= 0.0:
			stream.emitting = false
		return
	power = lerpf(power, want, 1.0 - exp(-(16.0 if want > power else 6.0) * delta))
	spread = lerpf(spread, want, 1.0 - exp(-14.0 * delta))
	back = move_toward(back, 0.0, delta * 7.0)
	steel.set_shader_parameter("power", power)
	if aura:
		aura.set_shader_parameter("power", power)
	if slide:
		slide.position.z = 0.055 * minf(back, 1.0)
	_open(spread)
	if not drums.is_empty():
		whirl = move_toward(whirl, 0.0, delta * 26.0)
		turned -= whirl * delta
		for d in drums:
			var side := clampf(out, 0.0, 1.0)
			d.rotation.z = lerp_angle(d.rotation.z, turned, 1.0 - exp(-32.0 * delta)) if whirl <= 0.0 else turned
			d.position.x = -0.052 * side
			d.position.y = 0.0735 - 0.024 * side * side
		cock = move_toward(cock, maxf(want, 0.35 if back > 0.0 else 0.0), delta * 9.0)
		hammer.rotation.x = 0.75 * cock
		for i in pips.size():
			pips[i].visible = i < rounds
	if spear:
		gone = maxf(gone - delta, 0.0)
		spear.visible = gone < 0.16
		spear.position.z = 0.42 * smoothstep(0.0, 0.16, gone) - 0.05 * power


## The two ends of the cutting edge (or the muzzle, twice) in the world.
func edge() -> Array:
	return [to_global(Vector3(0, 0, -REACH[look][0])), to_global(Vector3(0, TIP.get(look, 0.0), -REACH[look][1]))]


func muzzle() -> Vector3:
	return to_global(Vector3(0, {"witness": 0.092, "verdict": 0.092, "longline": 0.028, "waddle": 0.035}.get(look, 0.07), -REACH[look][1]))
