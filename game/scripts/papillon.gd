class_name Papillon
extends Node3D
## The Papillons: hovering craft that carry every toy at once (models_src/papillons.py). They aren't butterflies: that's only
## the name. Blade is small and races; Trio is three blocks that never touch and bends round corners; Monolith is a huge slab
## inside two giant turning rings. They face -z like the toys do, and stand on the ground at y = 0 when parked.

const PAINT := {"blade": Color(0.30, 0.345, 0.38), "trio": Color(0.30, 0.075, 0.06), "monolith": Color(0.105, 0.105, 0.115)}
const GLOW := {"blade": Color(0.35, 0.62, 0.85), "trio": Color(0.35, 0.62, 0.85), "monolith": Color(0.95, 0.38, 0.14)}
const SIZE := {"blade": Vector2(3.4, 6.6), "trio": Vector2(3.2, 8.4), "monolith": Vector2(4.6, 9.0)}  # the light it throws on the ground
const STEP := 2.44  # from the middle of one Trio block to the middle of the next

var style := "blade"
var rings: Array[Node3D] = []
var blocks: Array[Node3D] = []  # Trio's, nose first
var links: Array[Node3D] = []
var ramp: Node3D
var hoops: Array[Node3D] = []
var spin := 0.5  # how fast the Monolith's rings turn; driving turns them faster
var clock := randf() * TAU
var _yaw := 0.0
var _bend := 0.0

static var _meshes := {}
static var _mats := {}
static var _shader: Shader

const CODE := """
shader_type spatial;
//SCREEN
uniform vec3 paint : source_color = vec3(0.3);
uniform vec3 sky : source_color = vec3(0.44, 0.47, 0.54);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = VERTEX;
	facing = abs(NORMAL);
}

void fragment() {
	vec3 n = NORMAL;
	vec3 c = COLOR.rgb;
	float kind = COLOR.a;
	float rough = UV.x;
	float metal = UV.y < 1.5 ? UV.y : 0.0;
	float glow = max(UV.y - 2.0, 0.0);
	float look = clamp(dot(n, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - look, 4.0);
	vec2 p = facing.y > 0.6 ? at.xz : (facing.x > facing.z ? at.zy : at.xy);
	float wear = LIN(texture(grain, p * 1.3).rgb).g;
	if (kind > 0.92) {
		c *= LIN(paint) * (0.94 + 0.12 * wear);
		rough += 0.10 * (wear - 0.5);
	} else if (kind > 0.78) {  // timber: the grain runs along it
		float g = LIN(texture(grain, vec2(at.z * 0.35, (p.y + p.x) * 5.0)).rgb).g;
		c *= 0.45 + 1.1 * g;
		rough += 0.25 * (g - 0.5);
	} else if (kind > 0.62) {  // cloth and leather
		float w = sin(p.x * 900.0) * sin(p.y * 900.0);
		c *= (0.62 + 0.76 * wear) * (1.0 + 0.10 * w * clamp(1.0 - fwidth(p.x) * 400.0, 0.0, 1.0));
	} else if (kind > 0.48) {  // carbon: two by two twill
		vec2 q = floor(p * 90.0);
		float t = step(1.5, mod(q.x + q.y, 4.0));
		c *= mix(0.9, mix(0.55, 1.5, t), clamp(1.0 - fwidth(p.x) * 70.0, 0.0, 1.0));
	}
	rough = clamp(rough, 0.04, 1.0);
	ALBEDO = OUT(c);
	ROUGHNESS = rough;
	METALLIC = metal;
	float shine = (1.0 - smoothstep(0.1, 0.55, rough)) * (glow > 0.0 ? 0.0 : 1.0);
	vec3 off = mix(vec3(1.0), c * 1.6, metal);
	float up = 0.5 + 0.5 * (INV_VIEW_MATRIX * vec4(n, 0.0)).y;
	EMISSION = GLOW(c, c * glow + LIN(sky) * off * shine * (0.10 * up * up * (1.0 + 2.0 * metal) + 0.45 * edge * up));
}
"""


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sc: Node = (load("res://models/parts/papillons.glb") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(mi.name)] = mi.mesh
		sc.free()
	return _meshes[id]


static func material(paint: Color) -> ShaderMaterial:
	if not _mats.has(paint):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = CODE.replace("//SCREEN", Bank.SCREEN)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("paint", paint)
		m.set_shader_parameter("grain", load("res://assets/mat/512/concrete_a.jpg"))
		_mats[paint] = m
	return _mats[paint]


## One ready to go.
static func make(which: String, paint := Color(0, 0, 0, 0)) -> Papillon:
	var n := Papillon.new()
	n.name = which.capitalize()
	n.style = which
	n._build(material(PAINT[which] if paint.a == 0.0 else paint))
	return n


func _build(m: Material) -> void:
	match style:
		"trio":
			for i in 3:
				var b := _part(["trio_nose", "trio_mid", "trio_tail"][i], m, Vector3(0, 0, (i - 1) * STEP))
				blocks.append(b)
			for i in 2:
				var l := _part("trio_link", m, Vector3(0, 1.66, (i - 0.5) * STEP))
				links.append(l)
				for h in 9:
					var hoop := _part("trio_hoop", m, Vector3.ZERO)
					hoop.reparent(l, false)
					hoop.position = Vector3((h % 3 - 1) * 0.58, (h / 3 - 1) * 0.5, 0)
					hoops.append(hoop)
		"monolith":
			_part("monolith", m, Vector3.ZERO)
			for z in [-1.75, 1.35]:
				rings.append(_part("monolith_ring", m, Vector3(0, 2.45, z)))
			ramp = _part("monolith_ramp", m, Vector3(1.36, 1.17, 2.49))
			ramp.rotation.z = -0.70
		_:
			_part("blade", m, Vector3.ZERO)
	# the light underneath, lying on the ground
	var pool := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = SIZE[style]
	pool.mesh = quad
	pool.material_override = _light(GLOW[style])
	pool.position.y = 0.03
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)


func _part(id: String, m: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(id)
	mi.material_override = m
	mi.position = at
	add_child(mi)
	return mi


static func _light(col: Color) -> StandardMaterial3D:
	if _mats.has([col]):
		return _mats[[col]]
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([col * 0.6, Color.BLACK])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	var l := StandardMaterial3D.new()
	l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	l.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	l.albedo_texture = soft
	_mats[[col]] = l
	return l


func _process(delta: float) -> void:
	clock += delta
	for i in rings.size():
		rings[i].rotation.z += delta * spin * (1.0 if i == 0 else -0.8)
	if blocks.is_empty() or delta <= 0.0:
		return
	# the blocks follow one another round a corner, each a little after the one ahead, and never quite sit still
	var turn := angle_difference(_yaw, global_rotation.y) / delta
	_yaw = global_rotation.y
	_bend = lerpf(_bend, clampf(turn * 0.22, -0.34, 0.34), 1.0 - exp(-5.0 * delta))
	blocks[0].rotation.y = _bend * 0.6
	blocks[2].rotation.y = -_bend
	blocks[0].position = Vector3(-sin(_bend * 0.3) * STEP, sin(clock * 1.1) * 0.022, -STEP)
	blocks[1].position.y = sin(clock * 1.1 - 0.9) * 0.022
	blocks[2].position = Vector3(-sin(_bend * 0.5) * STEP, sin(clock * 1.1 - 1.8) * 0.022, STEP)
	for i in 2:
		links[i].position = (blocks[i].position + blocks[i + 1].position) * 0.5 + Vector3(0, 1.66, 0)
		links[i].rotation.y = (blocks[i].rotation.y + blocks[i + 1].rotation.y) * 0.5
	for h in hoops.size():
		hoops[h].position.y = (h % 9 / 3 - 1) * 0.5 + sin(clock * 1.4 + h * 1.9) * 0.09
		hoops[h].rotation = Vector3(sin(clock * 0.9 + h) * 0.16, hoops[h].rotation.y + delta * (1.2 if h % 2 == 0 else -1.2), 0)


## Something you walk round, not through: for one that's parked.
func solid() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = {"blade": Vector3(2.1, 1.9, 5.1), "trio": Vector3(2.2, 2.7, 8.2), "monolith": Vector3(4.5, 4.7, 7.4)}[style]
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	add_child(body)
