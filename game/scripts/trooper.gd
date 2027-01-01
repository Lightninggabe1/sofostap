class_name Trooper
extends RefCounted
## Puts an enemy soldier together from the pieces sculpted by models_src/build_foes.py: a head, a body, two arms, two legs, a
## tail, headgear, a weapon and kit. All of one soldier is a single material on six joined meshes, so a crowd of
## them costs a phone no more than the old ones did. ROSTER holds every soldier there is, composed by hand.

const NECK := Vector3(0, 0.74, 0.004)
const SHOULDER := Vector3(0.200, 0.655, 0.004)
const HIP := Vector3(0.083, 0.365, 0.0)
const SEAT := Vector3(0, 0.40, 0.115)

const CODE := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D bump : filter_linear_mipmap;
uniform sampler2D dyes : filter_linear_mipmap;
uniform vec3 coat : source_color = vec3(0.6);
uniform vec3 under : source_color = vec3(0.8);
uniform vec3 cloth : source_color = vec3(0.2, 0.25, 0.18);
uniform vec3 lamp : source_color = vec3(0.3, 1.0, 0.5);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 flash : source_color = vec3(1.0);
uniform float flash_power = 0.0;
uniform float lamp_power = 1.0;
uniform vec4 bend = vec4(0.0);  // left elbow, right elbow, left knee, right knee
uniform float tall = 1.0;
varying vec4 fx;

void vertex() {
	fx = COLOR;  // glow, metal, wet, shade
	if (UV2.x > 0.5) {  // which limb, and how far past its joint: nothing above an elbow, everything below it
		float a = (UV2.x < 1.5 ? bend.x : UV2.x < 2.5 ? bend.y : UV2.x < 3.5 ? -bend.z : -bend.w) * UV2.y;
		vec2 o = UV2.x < 2.5 ? vec2(-0.170, 0.016) : vec2(-0.175 * tall, -0.012);
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.yz = o + r * (VERTEX.yz - o);
		NORMAL.yz = r * NORMAL.yz;
	}
}

vec3 hall(vec3 d) {
	vec3 c = mix(vec3(0.10, 0.095, 0.09), vec3(0.42, 0.46, 0.53), smoothstep(-0.6, 0.9, d.y));
	return c + vec3(0.9, 0.93, 1.0) * smoothstep(0.32, 0.0, abs(d.y - 0.5 - 0.15 * d.x)) * 0.42;
}

void fragment() {
	vec4 s = texture(skin, UV);
	if (s.a < 0.45) {
		discard;
	}
	vec3 w = texture(dyes, UV).rgb;
	vec3 plain = vec3(max(0.0, 1.0 - w.r - w.g - w.b));
	vec3 col = 1.30 * s.rgb * (coat * w.r + under * w.g + cloth * w.b + plain) * fx.a * tint;
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	// the bumps, worked out without needing tangents stored in the mesh
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX);
	vec2 u1 = dFdx(UV), u2 = dFdy(UV);
	vec3 q1 = cross(p2, n), q2 = cross(n, p1);
	vec3 t = q1 * u1.x + q2 * u2.x;
	vec3 b = q1 * u1.y + q2 * u2.y;
	float m = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	vec2 k = texture(bump, UV).rg * 2.0 - 1.0;
	n = normalize(n + (t * k.x - b * k.y) * m * 0.9);
	NORMAL = n;
	float soft = w.r + w.g;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	float metal = fx.g * plain.r;
	vec3 shine = hall(r) * mix(vec3(0.04), col * 2.2, metal) * mix(0.0, 1.0, metal);
	col += col * edge * soft * 0.9;  // light catches the tips of the hair
	// a thin edge of sky light and a breath of fill, so nobody sinks into the dark at night
	shine += (col + 0.05) * (0.15 + 0.55 * edge * smoothstep(-0.5, 0.6, r.y)) * (1.0 - metal);
	// wet eyes: the sky in them, and one hard glint
	float wet = fx.b;
	shine += wet * (vec3(0.05, 0.06, 0.075) * smoothstep(0.0, 0.8, r.y) + vec3(0.9, 0.95, 1.0) * smoothstep(0.10, 0.05, length(n.xy - vec2(-0.26, 0.42))));
	ALBEDO = col * (1.0 - 0.55 * metal) * (1.0 - fx.r);
	METALLIC = 0.0;
	ROUGHNESS = mix(mix(0.92, 0.45, metal), 0.2, wet);
	SPECULAR = 0.25;
	EMISSION = shine + lamp * lamp_power * fx.r * (0.35 + 1.5 * s.r) + flash * flash_power * (0.35 + 0.65 * edge);
}
"""


## The look of one soldier's skin and clothes. It answers to the names a StandardMaterial3D would, for flashes and tints.
class Dye extends RefCounted:
	var mat: ShaderMaterial
	var emission_enabled := true
	var emission: Color:
		set(c):
			emission = c
			mat.set_shader_parameter("flash", c)
	var emission_energy_multiplier := 0.0:
		set(v):
			emission_energy_multiplier = v
			mat.set_shader_parameter("flash_power", v)
	var albedo_color := Color.WHITE:
		set(c):
			albedo_color = c
			mat.set_shader_parameter("tint", c)
	var bend := Vector4.ZERO:
		set(b):
			if not b.is_equal_approx(bend):
				bend = b
				mat.set_shader_parameter("bend", b)
	var lamp_power := 1.0:
		set(v):
			lamp_power = v
			mat.set_shader_parameter("lamp_power", v)


static var _pieces := {}
static var _joined := {}
static var _lods := {}  # file + piece -> its simpler versions
## A soldier's simpler versions: how far each may stray from the real shape, in metres. Phones start from the first.
const SLACK := [0.008, 0.02, 0.05, 0.12]
static var _shader: Shader


## The armies that have a model file and a picture of their own. The rest still share the first one.
const FILES := {"tonkinese": "foes_tonkinese", "tinselnee": "foes_tinselnee", "sary": "foes_sary", "sary_hidden": "foes_sary"}


static func _file(army: String) -> String:
	return FILES.get(army, "foes")


static func _shelf(file: String) -> Dictionary:
	if not _pieces.has(file):
		var all := {}
		var sc: Node = (load("res://models/parts/%s.glb" % file) as PackedScene).instantiate()
		for c in sc.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (c as MeshInstance3D).mesh
			all[String(c.name)] = m.surface_get_arrays(0)
			_lods[file + String(c.name)] = Perf.lods_of(m, 0)
		sc.free()
		_pieces[file] = all
	return _pieces[file]


static func piece(id: String, file := "foes") -> Array:
	return _shelf(file)[id]


static func has(id: String, file := "foes") -> bool:
	return _shelf(file).has(id)


## Joins pieces into one mesh. parts: [[name, Transform3D], ...]; a mirrored one is turned the right way out.
## limb: 1, 2 for the arms, 3, 4 for the legs. The first part is the limb itself; what it holds goes with the hand.
static func join(parts: Array, file := "foes", limb := 0, tall := 1.0) -> ArrayMesh:
	var key := file + str(parts) + str(limb)
	if _joined.has(key):
		return _joined[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var joint := PackedVector2Array()
	var ix := PackedInt32Array()
	var far: Array[PackedInt32Array] = []
	for k in SLACK:
		far.append(PackedInt32Array())
	for p in parts:
		var a := piece(p[0], file)
		var xf: Transform3D = p[1]
		var base := v.size()
		v.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		if limb > 0:
			joint.resize(v.size())
			for i in range(base, v.size()):
				joint[i] = Vector2(limb, 1.0 if base > 0 else smoothstep(0.115, 0.230, -v[i].y / tall))
		var turn := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
		n.append_array(turn * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		c.append_array(a[Mesh.ARRAY_COLOR])
		var flip := xf.basis.determinant() < 0.0
		var simple: Array = _lods.get(file + p[0], [])
		_weld(ix, Perf.lod_within(a[Mesh.ARRAY_INDEX], simple, 0.004 if Perf.lite else 0.0), base, flip)
		for k in SLACK.size():
			_weld(far[k], Perf.lod_within(a[Mesh.ARRAY_INDEX], simple, SLACK[k]), base, flip)
	for i in n.size():
		n[i] = n[i].normalized()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_COLOR] = c
	if limb > 0:
		out[Mesh.ARRAY_TEX_UV2] = joint
	out[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	var lods := {}
	var last := ix.size()
	for k in SLACK.size():
		if far[k].size() < last * 0.8:
			lods[SLACK[k]] = far[k]
			last = far[k].size()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], lods)
	_joined[key] = mesh
	return mesh


## Adds triangles to a list, moved along to where their points now are. A mirrored piece is turned the right way out.
static func _weld(to: PackedInt32Array, from: PackedInt32Array, base: int, flip: bool) -> void:
	var at := to.size()
	to.resize(at + from.size())
	if flip:
		for i in range(0, from.size(), 3):
			to[at + i] = from[i] + base
			to[at + i + 1] = from[i + 2] + base
			to[at + i + 2] = from[i + 1] + base
	else:
		for i in from.size():
			to[at + i] = from[i] + base


static func dye(coat: Color, under: Color, cloth: Color, lamp: Color, file := "foes") -> Dye:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var d := Dye.new()
	d.mat = ShaderMaterial.new()
	d.mat.shader = _shader
	for k in [["skin", "skin"], ["bump", "bump"], ["dyes", "dye"]]:
		d.mat.set_shader_parameter(k[0], load("res://models/parts/%s_%s.webp" % [file, k[1]]))
	d.mat.set_shader_parameter("coat", _muted(coat, 0.36))
	d.mat.set_shader_parameter("under", _muted(under, 0.30))
	d.mat.set_shader_parameter("cloth", _muted(cloth, 0.28))
	d.mat.set_shader_parameter("lamp", lamp)
	return d


## Dye goes on in thin coats and comes out stronger than it was mixed: this takes the brightness back out.
static func _muted(c: Color, k: float) -> Color:
	var g := c.get_luminance()
	return c.lerp(Color(g, g, g), k)


## spec: head, body, arm, leg, tail, build [wide, tall, deep], on_head [], on_body [], right/left (what's in the paws)
static func assemble(spec: Dictionary, skin: Dye) -> Node3D:
	var root := Node3D.new()
	var file: String = spec.get("file", "foes")
	var body := Plush._frame(root, 0.35)
	var b: Vector3 = spec.get("build", Vector3.ONE)
	var wide := Transform3D(Basis.from_scale(b), Vector3.ZERO)
	var on := [[spec["body"], wide]]
	if spec.get("tail", "") != "":
		on.append([spec["tail"], Transform3D(Basis.IDENTITY, SEAT * b)])
	for x in spec.get("on_body", []):
		on.append([x, wide])
	_mesh(body, join(on, file), skin, "Torso")
	var head := _joint(body, NECK * Vector3(1, b.y, 1), "Head")
	var up := [[spec["head"], Transform3D.IDENTITY]]
	for x in spec.get("on_head", []):
		up.append(x if x is Array else [x, Transform3D.IDENTITY])
	_mesh(head, join(up, file), skin, "Skull")
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var flip := Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3.ZERO)
		var arm := _joint(body, SHOULDER * b * Vector3(side, 1, 1), "Arm")
		var held := [[spec["arm"] if side > 0.0 else spec.get("arm_left", spec["arm"]), flip]]
		for x in spec.get("right" if side > 0.0 else "left", []):
			held.append([x, flip])
		_mesh(arm, join(held, file, 1 if side < 0.0 else 2), skin, "Sleeve")
		arm.rotation = Vector3(0, 0, side * 0.16)
		arms.append(arm)
		var leg := _joint(body, HIP * Vector3(side * b.x, b.y, 1), "Leg")
		_mesh(leg, join([[spec["leg"], flip.scaled(Vector3(1, b.y, 1))]], file, 3 if side < 0.0 else 4, b.y), skin, "Boot")
		legs.append(leg)
	skin.mat.set_shader_parameter("tall", b.y)
	root.set_meta("tall", b.y)
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("legs", legs)
	root.set_meta("skin", skin)
	return root


static func _joint(parent: Node3D, at: Vector3, id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = at
	parent.add_child(n)
	return n


static func _mesh(parent: Node3D, mesh: Mesh, skin: Dye, id: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = id
	mi.mesh = mesh
	mi.material_override = skin.mat
	mi.extra_cull_margin = 0.35  # limbs bend out of their box
	parent.add_child(mi)


# ---------- who there is ----------

const OLIVE := Color(0.27, 0.29, 0.19)
const LODEN := Color(0.21, 0.27, 0.22)
const DRAB := Color(0.38, 0.33, 0.23)
const NIGHT := Color(0.17, 0.22, 0.20)
const SLATE := Color(0.27, 0.31, 0.38)
const ASH := Color(0.42, 0.44, 0.47)
const PRUSSIAN := Color(0.15, 0.19, 0.30)
const MOSS := Color(0.27, 0.36, 0.15)
const FERN := Color(0.36, 0.43, 0.18)
const RUST := Color(0.42, 0.29, 0.14)
const ROYAL := Color(0.47, 0.024, 0.034)  # Tonkinese red; the gold is in the cloth itself

const TEAL := Color(0.05, 0.30, 0.29)
const ORCHID := Color(0.37, 0.13, 0.36)
const SILVER := Color(0.50, 0.53, 0.57)
const SMOKE := Color(0.25, 0.27, 0.30)
const HIDE := Color(0.33, 0.27, 0.21)
const FROST := Color(0.43, 0.47, 0.51)
const PITCH := Color(0.13, 0.14, 0.16)

const LAMPS := {"sary": Color(0.60, 1.0, 0.16), "sary_hidden": Color(0.60, 1.0, 0.16), "tonkinese": Color(0.25, 1.0, 0.45), "tinselnee": Color(0.72, 0.84, 1.0), "wilden": Color(0.72, 0.95, 0.25), "beast": Color(1.0, 0.72, 0.2)}

## Fur or hide for each creature: [coat, underside]. Any soldier of that kind may have any of them.
const COATS := {
	"tonkinese": {
		"tiger": [[Color(0.62, 0.27, 0.05), Color(0.78, 0.72, 0.62)], [Color(0.50, 0.20, 0.04), Color(0.72, 0.65, 0.54)], [Color(0.64, 0.36, 0.12), Color(0.80, 0.76, 0.68)]],
		"buffalo": [[Color(0.20, 0.17, 0.16), Color(0.46, 0.39, 0.33)], [Color(0.13, 0.115, 0.11), Color(0.38, 0.32, 0.28)], [Color(0.30, 0.22, 0.17), Color(0.52, 0.42, 0.34)]],
		"crane": [[Color(0.93, 0.92, 0.89), Color(0.11, 0.11, 0.12)], [Color(0.78, 0.79, 0.81), Color(0.15, 0.15, 0.17)]],
		"jackal": [[Color(0.64, 0.52, 0.36), Color(0.88, 0.82, 0.70)], [Color(0.36, 0.33, 0.31), Color(0.66, 0.62, 0.57)], [Color(0.60, 0.38, 0.22), Color(0.84, 0.74, 0.62)]],
		"boar": [[Color(0.38, 0.30, 0.24), Color(0.52, 0.43, 0.36)], [Color(0.26, 0.25, 0.26), Color(0.42, 0.40, 0.39)], [Color(0.50, 0.36, 0.25), Color(0.62, 0.50, 0.40)]],
		"turtle": [[Color(0.25, 0.28, 0.07), Color(0.56, 0.48, 0.20)], [Color(0.24, 0.18, 0.08), Color(0.48, 0.37, 0.19)]],
		"crab": [[Color(0.20, 0.23, 0.15), Color(0.52, 0.43, 0.29)], [Color(0.34, 0.15, 0.07), Color(0.56, 0.38, 0.23)]],
	},
	"tinselnee": {
		"leopard": [[Color(0.52, 0.45, 0.30), Color(0.82, 0.77, 0.66)], [Color(0.42, 0.40, 0.36), Color(0.74, 0.71, 0.65)], [Color(0.58, 0.42, 0.22), Color(0.84, 0.76, 0.60)]],
		"sunbear": [[Color(0.12, 0.10, 0.095), Color(0.62, 0.42, 0.20)], [Color(0.20, 0.145, 0.11), Color(0.66, 0.50, 0.30)]],
		"pangolin": [[Color(0.40, 0.31, 0.23), Color(0.60, 0.50, 0.42)], [Color(0.34, 0.30, 0.26), Color(0.56, 0.49, 0.43)]],
		"hornbill": [[Color(0.10, 0.10, 0.11), Color(0.84, 0.80, 0.70)], [Color(0.15, 0.12, 0.11), Color(0.78, 0.66, 0.42)]],
		"lizard": [[Color(0.22, 0.25, 0.20), Color(0.58, 0.56, 0.36)], [Color(0.30, 0.27, 0.19), Color(0.62, 0.54, 0.34)]],
		"tapir": [[Color(0.10, 0.10, 0.105), Color(0.24, 0.23, 0.23)], [Color(0.17, 0.155, 0.15), Color(0.32, 0.29, 0.28)]],
	},
	"sary": {
		"wolf": [[Color(0.62, 0.64, 0.67), Color(0.92, 0.92, 0.91)], [Color(0.86, 0.85, 0.82), Color(0.95, 0.95, 0.94)], [Color(0.33, 0.33, 0.36), Color(0.66, 0.66, 0.67)]],
		"walrus": [[Color(0.46, 0.33, 0.27), Color(0.64, 0.50, 0.42)], [Color(0.38, 0.33, 0.31), Color(0.58, 0.51, 0.47)]],
		"muskox": [[Color(0.19, 0.135, 0.105), Color(0.52, 0.44, 0.36)], [Color(0.11, 0.095, 0.09), Color(0.42, 0.37, 0.32)]],
		"owl": [[Color(0.90, 0.90, 0.88), Color(0.95, 0.95, 0.94)], [Color(0.74, 0.74, 0.74), Color(0.90, 0.89, 0.87)]],
		"lynx": [[Color(0.66, 0.66, 0.68), Color(0.93, 0.93, 0.93)], [Color(0.52, 0.48, 0.44), Color(0.84, 0.81, 0.77)]],
		"ram": [[Color(0.82, 0.80, 0.76), Color(0.50, 0.46, 0.43)], [Color(0.55, 0.52, 0.49), Color(0.34, 0.31, 0.30)]],
	},
	"wilden": {
		"stag": [[Color(0.50, 0.36, 0.22), Color(0.80, 0.70, 0.54)], [Color(0.38, 0.37, 0.24), Color(0.68, 0.66, 0.46)], [Color(0.34, 0.25, 0.18), Color(0.62, 0.50, 0.38)]],
		"lizard": [[Color(0.32, 0.44, 0.18), Color(0.70, 0.72, 0.40)], [Color(0.24, 0.34, 0.24), Color(0.56, 0.62, 0.42)], [Color(0.46, 0.40, 0.18), Color(0.74, 0.66, 0.38)]],
		"boar": [[Color(0.34, 0.31, 0.20), Color(0.50, 0.44, 0.30)], [Color(0.44, 0.32, 0.20), Color(0.58, 0.46, 0.32)]],
		"bear": [[Color(0.32, 0.29, 0.17), Color(0.56, 0.49, 0.31)], [Color(0.42, 0.29, 0.17), Color(0.64, 0.50, 0.34)]],
		"lynx": [[Color(0.48, 0.46, 0.28), Color(0.76, 0.72, 0.52)], [Color(0.42, 0.33, 0.21), Color(0.70, 0.60, 0.44)]],
	},
	"beast": {
		"bear": [[Color(0.24, 0.19, 0.16), Color(0.38, 0.31, 0.25)], [Color(0.33, 0.24, 0.17), Color(0.46, 0.36, 0.27)]],
		"boar": [[Color(0.23, 0.20, 0.19), Color(0.38, 0.31, 0.28)], [Color(0.32, 0.25, 0.19), Color(0.44, 0.36, 0.28)]],
		"lynx": [[Color(0.26, 0.23, 0.22), Color(0.40, 0.36, 0.33)]],
	},
}

const LEAN := Vector3(0.90, 1.03, 0.92)
const PLAIN := Vector3(1.0, 1.0, 1.0)
const STOUT := Vector3(1.09, 0.97, 1.14)
const HUGE := Vector3(1.16, 1.02, 1.18)

## Every soldier, by army and rank: head, body, arm, leg, on the head, on the body, weapon, build, cloth.
## Rank shows as it always has: 1 dark glasses, 2 a top hat, 3 both.
const ROSTER := {
	"tonkinese": [  # one uniform, worn the same by everybody: only the animal, the build and the rank change
		[
			["tiger", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "sword", PLAIN, ROYAL],
			["boar", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "baton", STOUT, ROYAL],
			["jackal", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "sword", LEAN, ROYAL],
			["turtle", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "baton", STOUT, ROYAL],
			["crane", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "sword", LEAN, ROYAL],
			["buffalo", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "baton", HUGE, ROYAL],
			["crab", "royal", "arm_royal", "leg_royal", [], [], "sword", PLAIN, ROYAL],
			["tiger", "royal", "arm_royal", "leg_royal", ["cap_royal"], ["crystals"], "baton", STOUT, ROYAL],
			["jackal", "royal", "arm_royal", "leg_royal", ["cap_royal"], ["pack"], "baton", PLAIN, ROYAL],
			["boar", "royal", "arm_royal", "leg_royal", ["bandage"], [], "sword", PLAIN, ROYAL],
			["crane", "royal", "arm_royal", "leg_royal", [], ["radio"], "baton", PLAIN, ROYAL],
			["buffalo", "royal", "arm_royal", "leg_royal", ["cap_royal"], ["crystals"], "sword", STOUT, ROYAL],
		],
		[
			["jackal", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], ["radio"], "sword", PLAIN, ROYAL],
			["tiger", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], ["crystals"], "sword", PLAIN, ROYAL],
			["buffalo", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], [], "baton", HUGE, ROYAL],
			["turtle", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], [], "sword", STOUT, ROYAL],
			["boar", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], [], "baton", STOUT, ROYAL],
			["crane", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], [], "sword", LEAN, ROYAL],
		],
		[
			["crane", "royal", "arm_royal", "leg_royal", ["tophat_royal"], ["medals", "cape"], "sword", LEAN, ROYAL],
			["tiger", "royal", "arm_royal", "leg_royal", ["tophat_royal"], ["medals", "cape"], "sword", PLAIN, ROYAL],
			["buffalo", "royal", "arm_royal", "leg_royal", ["tophat_royal"], ["medals", "cape"], "baton", HUGE, ROYAL],
			["crab", "royal", "arm_royal", "leg_royal", ["tophat_royal"], ["medals"], "sword", STOUT, ROYAL],
			["boar", "royal", "arm_royal", "leg_royal", ["tophat_royal"], ["medals", "cape"], "baton", STOUT, ROYAL],
		],
		[
			["tiger", "royal", "arm_royal", "leg_royal", ["tophat_royal", "glasses"], ["cape", "medals"], "sword", HUGE, ROYAL],
			["crane", "royal", "arm_royal", "leg_royal", ["tophat_royal", "glasses"], ["cape", "medals"], "sword", LEAN, ROYAL],
			["turtle", "royal", "arm_royal", "leg_royal", ["tophat_royal", "glasses"], ["medals"], "baton", STOUT, ROYAL],
			["boar", "royal", "arm_royal", "leg_royal", ["tophat_royal", "glasses"], ["cape", "medals"], "sword", LEAN, ROYAL],
		],
	],
	"tinselnee": [  # tin and waxed cloth, arms bare in the heat
		[
			["leopard", "tin", "arm_bare", "leg_tin", ["headcloth"], [], "kris", LEAN, TEAL],
			["tapir", "tin", "arm_bare", "leg_tin", ["terendak"], [], "mace", STOUT, ORCHID],
			["pangolin", "tin", "arm_bare", "leg_tin", [], [], "kris", PLAIN, TEAL],
			["hornbill", "tin", "arm_bare", "leg_tin", [], [], "kris", LEAN, ORCHID],
			["sunbear", "tin", "arm_bare", "leg_tin", ["headcloth"], [], "mace", HUGE, ORCHID],
			["lizard", "tin", "arm_bare", "leg_tin", ["terendak"], [], "kris", PLAIN, SILVER],
			["leopard", "tin", "arm_bare", "leg_tin", ["terendak"], ["pack"], "mace", PLAIN, ORCHID],
			["tapir", "tin", "arm_bare", "leg_tin", ["headcloth"], ["crystals"], "kris", HUGE, SILVER],
			["sunbear", "tin", "arm_bare", "leg_tin", ["terendak"], ["pack"], "kris", STOUT, TEAL],
			["lizard", "tin", "arm_bare", "leg_tin", ["headcloth"], ["crystals"], "mace", LEAN, TEAL],
		],
		[
			["leopard", "tin", "arm_bare", "leg_tin", ["glasses", "headcloth"], ["crystals"], "kris", PLAIN, ORCHID],
			["sunbear", "tin", "arm_bare", "leg_tin", ["glasses"], [], "mace", HUGE, TEAL],
			["hornbill", "tin", "arm_bare", "leg_tin", ["glasses"], [], "kris", PLAIN, TEAL],
			["pangolin", "tin", "arm_bare", "leg_tin", ["glasses"], [], "mace", STOUT, SILVER],
			["tapir", "tin", "arm_bare", "leg_tin", ["glasses", "terendak"], [], "mace", STOUT, TEAL],
		],
		[
			["sunbear", "tin", "arm_bare", "leg_tin", ["tophat"], ["cape", "medals"], "mace", HUGE, ORCHID],
			["leopard", "tin", "arm_bare", "leg_tin", ["tophat"], ["cape", "medals"], "kris", PLAIN, TEAL],
			["tapir", "tin", "arm_bare", "leg_tin", ["tophat"], ["cape"], "kris", STOUT, SILVER],
			["lizard", "tin", "arm_bare", "leg_tin", ["tophat"], ["cape", "crystals"], "kris", LEAN, ORCHID],
		],
		[
			["hornbill", "tin", "arm_bare", "leg_tin", ["tophat", "glasses"], ["cape", "medals"], "kris", PLAIN, ORCHID],
			["sunbear", "tin", "arm_bare", "leg_tin", ["tophat", "glasses"], ["cape", "medals"], "mace", HUGE, TEAL],
			["leopard", "tin", "arm_bare", "leg_tin", ["tophat", "glasses"], ["cape", "crystals"], "kris", LEAN, ORCHID],
		],
	],
	"sary": [  # coats taken from each other, and one arm that is no longer theirs
		[
			["wolf", "parka", "arm_curse", "leg_bound", [], ["ruff"], "sword", LEAN, SMOKE],
			["walrus", "parka", "arm_curse", "leg_bound", [], ["ruff"], "iceaxe", HUGE, HIDE],
			["owl", "parka", "arm_curse", "leg_bound", ["hood_fur"], [], "sword", LEAN, FROST],
			["muskox", "parka", "arm_curse", "leg_bound", [], [], "iceaxe", HUGE, PITCH],
			["lynx", "parka", "arm_curse", "leg_bound", ["hood_fur"], [], "iceaxe", PLAIN, HIDE],
			["ram", "parka", "arm_curse", "leg_bound", [], ["ruff"], "iceaxe", STOUT, FROST],
			["wolf", "parka", "arm_curse", "leg_bound", ["hood_fur"], ["crystals"], "iceaxe", PLAIN, PITCH],
			["owl", "parka", "arm_curse", "leg_bound", [], ["ruff"], "iceaxe", PLAIN, SMOKE],
			["lynx", "parka", "arm_curse", "leg_bound", ["bandage"], ["ruff"], "sword", LEAN, PITCH],
			["walrus", "parka", "arm_curse", "leg_bound", ["hood_fur"], [], "sword", STOUT, SMOKE],
		],
		[
			["wolf", "parka", "arm_curse", "leg_bound", ["glasses"], ["ruff", "crystals"], "sword", PLAIN, PITCH],
			["muskox", "parka", "arm_curse", "leg_bound", ["glasses"], [], "iceaxe", HUGE, HIDE],
			["owl", "parka", "arm_curse", "leg_bound", ["glasses", "hood_fur"], [], "sword", LEAN, SMOKE],
			["ram", "parka", "arm_curse", "leg_bound", ["glasses"], ["ruff"], "iceaxe", STOUT, SMOKE],
			["lynx", "parka", "arm_curse", "leg_bound", ["glasses", "hood_fur"], [], "sword", PLAIN, FROST],
		],
		[
			["walrus", "parka", "arm_curse", "leg_bound", ["tophat"], ["ruff", "medals"], "iceaxe", HUGE, PITCH],
			["wolf", "parka", "arm_curse", "leg_bound", ["tophat"], ["ruff", "cape"], "sword", PLAIN, HIDE],
			["owl", "parka", "arm_curse", "leg_bound", ["tophat"], ["ruff", "cape"], "sword", PLAIN, PITCH],
			["lynx", "parka", "arm_curse", "leg_bound", ["tophat"], ["ruff", "crystals"], "iceaxe", STOUT, SMOKE],
		],
		[
			["wolf", "parka", "arm_curse", "leg_bound", ["tophat", "glasses"], ["ruff", "cape", "medals"], "sword", STOUT, PITCH],
			["walrus", "parka", "arm_curse", "leg_bound", ["tophat", "glasses"], ["ruff", "cape"], "iceaxe", HUGE, SMOKE],
			["owl", "parka", "arm_curse", "leg_bound", ["tophat", "glasses"], ["ruff", "cape", "medals"], "sword", LEAN, HIDE],
		],
	],
	"sary_hidden": [  # the Sary dressed as Peaceful State townsfolk; their officers never bother
		[
			["wolf", "hoodie", "arm_hidden", "leg_jeans", [], [], "", PLAIN, Color(0.62, 0.42, 0.10)],
			["lynx", "hoodie", "arm_hidden", "leg_jeans", [], [], "", LEAN, Color(0.34, 0.45, 0.36)],
			["walrus", "hoodie", "arm_hidden", "leg_jeans", [], [], "", HUGE, Color(0.16, 0.22, 0.36)],
			["ram", "hoodie", "arm_hidden", "leg_jeans", [], ["ruff"], "", PLAIN, Color(0.58, 0.58, 0.56)],
			["owl", "hoodie", "arm_hidden", "leg_jeans", [], [], "", LEAN, Color(0.55, 0.30, 0.31)],
			["muskox", "hoodie", "arm_hidden", "leg_jeans", [], [], "", STOUT, Color(0.30, 0.19, 0.30)],
		],
		[
			["wolf", "hoodie", "arm_hidden", "leg_jeans", ["glasses"], [], "", PLAIN, Color(0.12, 0.13, 0.15)],
			["walrus", "hoodie", "arm_hidden", "leg_jeans", ["glasses"], [], "", STOUT, Color(0.48, 0.20, 0.14)],
			["lynx", "hoodie", "arm_hidden", "leg_jeans", ["glasses"], ["ruff"], "", PLAIN, Color(0.20, 0.34, 0.46)],
		],
	],
	"wilden": [
		[
			["stag", "bark", "arm_bark", "leg_fur", [], [], "club", LEAN, MOSS],
			["lizard", "bark", "arm_bark", "leg_fur", [], [], "sickle", PLAIN, FERN],
			["boar", "bark", "arm_bark", "leg_fur", ["thorns"], [], "club", STOUT, RUST],
			["lynx", "bark", "arm_bark", "leg_fur", ["hood"], [], "sickle", LEAN, MOSS],
			["bear", "bark", "arm_bark", "leg_fur", [], [], "club", HUGE, FERN],
			["stag", "bark", "arm_bark", "leg_fur", [], ["crystals"], "sickle", PLAIN, RUST],
			["lizard", "bark", "arm_bark", "leg_fur", ["hood"], ["crystals"], "club", STOUT, MOSS],
			["bear", "bark", "arm_bark", "leg_fur", ["thorns"], [], "sickle", STOUT, MOSS],
		],
		[
			["stag", "bark", "arm_bark", "leg_fur", ["glasses"], ["crystals"], "sickle", PLAIN, MOSS],
			["lizard", "bark", "arm_bark", "leg_fur", ["glasses", "thorns"], [], "club", PLAIN, RUST],
			["bear", "bark", "arm_bark", "leg_fur", ["glasses"], ["crystals"], "club", HUGE, FERN],
			["lynx", "bark", "arm_bark", "leg_fur", ["glasses", "hood"], [], "sickle", LEAN, FERN],
		],
		[
			["bear", "bark", "arm_bark", "leg_fur", ["tophat"], ["cape"], "club", HUGE, MOSS],
			["boar", "bark", "arm_bark", "leg_fur", ["tophat"], ["crystals"], "club", HUGE, RUST],
			["lizard", "bark", "arm_bark", "leg_fur", ["tophat"], ["cape", "crystals"], "sickle", STOUT, FERN],
		],
		[
			["stag", "bark", "arm_bark", "leg_fur", ["tophat", "glasses"], ["cape", "crystals"], "sickle", PLAIN, RUST],
			["bear", "bark", "arm_bark", "leg_fur", ["tophat", "glasses"], ["cape", "crystals"], "club", HUGE, MOSS],
		],
	],
	"beast": [
		[
			["bear", "bark", "arm_bark", "leg_fur", [], ["fangs"], "", HUGE, RUST],
			["boar", "bark", "arm_bark", "leg_fur", ["thorns"], ["fangs"], "club", HUGE, RUST],
			["lynx", "bark", "arm_bark", "leg_fur", [], ["fangs"], "", STOUT, RUST],
		],
		[
			["boar", "bark", "arm_bark", "leg_fur", ["glasses"], ["fangs"], "club", HUGE, RUST],
			["bear", "bark", "arm_bark", "leg_fur", ["glasses"], ["fangs", "crystals"], "", HUGE, RUST],
		],
		[
			["bear", "bark", "arm_bark", "leg_fur", ["tophat"], ["fangs"], "", HUGE, RUST],
			["boar", "bark", "arm_bark", "leg_fur", ["tophat"], ["fangs", "crystals"], "club", HUGE, RUST],
		],
		[["bear", "bark", "arm_bark", "leg_fur", ["tophat", "glasses"], ["fangs", "crystals", "cape"], "club", HUGE, RUST]],
	],
}

const TAILS := {"tiger": "tail_cat", "buffalo": "tail_tuft", "turtle": "tail_snap", "lynx": "tail_brush", "jackal": "tail_brush", "lizard": "tail_thin", "leopard": "tail_cat", "pangolin": "tail_scaled", "wolf": "tail_brush"}
const SHIELDS := {"tonkinese": "shield_riot", "tinselnee": "shield_tin", "sary": "shield_steel", "sary_hidden": "shield_steel", "wilden": "shield_bark", "beast": "shield_bark"}
## Hats are made on the lynx. What it takes to sit them on the others: skull's middle, its size, where the eyes are.
const SKULLS := {
	"lynx": [Vector3(0, 0.150, 0.005), Vector3(0.132, 0.122, 0.138), Vector3(0.058, 0.152, -0.104)],
	"jackal": [Vector3(0, 0.158, 0.010), Vector3(0.116, 0.108, 0.130), Vector3(0.051, 0.159, -0.101)],
	"boar": [Vector3(0, 0.150, 0.015), Vector3(0.136, 0.122, 0.136), Vector3(0.062, 0.159, -0.106)],
	"lizard": [Vector3(0, 0.152, 0.020), Vector3(0.118, 0.094, 0.138), Vector3(0.064, 0.164, -0.085)],
	"ram": [Vector3(0, 0.160, 0.012), Vector3(0.114, 0.112, 0.128), Vector3(0.060, 0.165, -0.093)],
	"bear": [Vector3(0, 0.155, 0.010), Vector3(0.142, 0.128, 0.140), Vector3(0.056, 0.157, -0.110)],
	"tiger": [Vector3(0, 0.152, 0.010), Vector3(0.136, 0.120, 0.136), Vector3(0.058, 0.155, -0.108)],
	"buffalo": [Vector3(0, 0.162, 0.014), Vector3(0.124, 0.112, 0.130), Vector3(0.068, 0.166, -0.100)],
	"crane": [Vector3(0, 0.300, -0.004), Vector3(0.082, 0.072, 0.098), Vector3(0.054, 0.306, -0.062)],
	"turtle": [Vector3(0, 0.140, 0.004), Vector3(0.120, 0.090, 0.136), Vector3(0.056, 0.162, -0.108)],
	"crab": [Vector3(0, 0.160, 0.010), Vector3(0.150, 0.090, 0.130), Vector3(0.054, 0.208, -0.148)],
	"leopard": [Vector3(0, 0.150, 0.010), Vector3(0.124, 0.112, 0.134), Vector3(0.057, 0.152, -0.106)],
	"sunbear": [Vector3(0, 0.150, 0.010), Vector3(0.136, 0.118, 0.134), Vector3(0.055, 0.158, -0.108)],
	"pangolin": [Vector3(0, 0.150, 0.018), Vector3(0.112, 0.106, 0.130), Vector3(0.052, 0.150, -0.090)],
	"hornbill": [Vector3(0, 0.160, 0.010), Vector3(0.100, 0.100, 0.114), Vector3(0.070, 0.168, -0.070)],
	"tapir": [Vector3(0, 0.160, 0.012), Vector3(0.114, 0.114, 0.130), Vector3(0.064, 0.160, -0.096)],
	"wolf": [Vector3(0, 0.156, 0.012), Vector3(0.126, 0.114, 0.132), Vector3(0.057, 0.160, -0.104)],
	"walrus": [Vector3(0, 0.150, 0.012), Vector3(0.130, 0.114, 0.130), Vector3(0.074, 0.160, -0.096)],
	"muskox": [Vector3(0, 0.160, 0.014), Vector3(0.126, 0.114, 0.130), Vector3(0.070, 0.160, -0.100)],
	"owl": [Vector3(0, 0.166, 0.002), Vector3(0.138, 0.130, 0.124), Vector3(0.050, 0.166, -0.112)],
	"stag": [Vector3(0, 0.160, 0.012), Vector3(0.104, 0.106, 0.124), Vector3(0.057, 0.164, -0.087)],
}

## Where a creature's own skin shows, or its build gets in the way: what it wears instead of the usual piece.
const SUIT := {
	"lizard": {"bark": "bark_scaly", "arm_bark": "arm_scaly", "leg_fur": "leg_scaly", "arm_bare": "arm_bare_scale"},
	"pangolin": {"arm_bare": "arm_bare_scale"},
	"hornbill": {"arm_bare": "arm_bare_plume"},
}

const ROOM := {"tiger": 1.08, "buffalo": 1.14, "turtle": 1.08, "crab": 0.86, "boar": 1.10, "lizard": 1.13, "bear": 1.05, "ram": 1.08}  # heavier brows need a bigger hat

const LIFT := {"turtle": 0.030, "jackal": 0.022, "tiger": 0.016, "buffalo": 0.018}  # and one that sits above the brow

## People with a name always look the same: [army, which of the roster or a line of their own, coat].
const NAMED := {
	"KING GRUMBOLD IV": ["tonkinese", ["boar", "royal", "arm_royal", "leg_royal", ["crown"], ["cape", "medals"], "", HUGE, ROYAL], 0],
	"CHAMPION GOLDHORN": ["tonkinese", ["buffalo", "royal", "arm_royal", "leg_royal", ["tophat_royal", "glasses", "horn_gold"], ["cape", "medals"], "sword", HUGE, ROYAL], 1],
	"GOLDHORN (WITH A CANDLESTICK)": ["tonkinese", ["buffalo", "royal", "arm_royal", "leg_royal", ["tophat_royal", "glasses", "horn_gold"], ["cape", "medals"], "mace", HUGE, ROYAL], 1],
	"GUARD CAPTAIN": ["tonkinese", ["tiger", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], ["medals"], "sword", STOUT, ROYAL], 1],
	"THE COMMANDER": ["tonkinese", ["jackal", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], ["medals", "cape"], "sword", PLAIN, ROYAL], 1],
	"DRILL SERGEANT": ["tonkinese", ["crane", "royal", "arm_royal", "leg_royal", ["cap_royal"], [], "baton", LEAN, ROYAL], 0],
	"COMMODORE CRABBE": ["tonkinese", ["crab", "royal", "arm_royal", "leg_royal", ["tophat_royal"], ["medals"], "sword", HUGE, ROYAL], 1],
	"FIRST MATE SHELLY": ["tonkinese", ["turtle", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], [], "baton", STOUT, ROYAL], 0],
	"TOLL-MASTER GRUBB": ["tonkinese", ["boar", "royal", "arm_royal", "leg_royal", ["glasses", "cap_royal"], [], "baton", STOUT, ROYAL], 2],
	"GENERAL RIVETT": ["tinselnee", ["hornbill", "tin", "arm_bare", "leg_tin", ["tophat", "glasses"], ["cape", "medals"], "kris", STOUT, ORCHID], 0],
	"DEMOLITION-MAJOR BRASK": ["tinselnee", ["sunbear", "tin", "arm_bare", "leg_tin", ["tophat", "glasses"], ["cape", "medals", "crystals"], "mace", HUGE, TEAL], 0],
	"CAPTAIN BOLT": ["tinselnee", ["leopard", "tin", "arm_bare", "leg_tin", ["tophat", "glasses"], ["cape", "medals"], "kris", LEAN, TEAL], 2],
	"SERGEANT COGG": ["tinselnee", ["pangolin", "tin", "arm_bare", "leg_tin", ["glasses"], ["medals"], "mace", STOUT, SILVER], 0],
	"SERGEANT OVERTIME": ["tinselnee", ["lizard", "tin", "arm_bare", "leg_tin", ["glasses", "headcloth"], ["medals"], "kris", PLAIN, ORCHID], 0],
	"GOVERNOR HASK": ["wilden", 0, 0],
	"GRIZZLEMAW": ["beast", ["bear", "bark", "arm_bark", "leg_fur", ["tophat"], ["fangs", "cape"], "club", HUGE, RUST], 0],
	"OLD GNAW": ["beast", ["boar", "bark", "arm_bark", "leg_fur", ["tophat"], ["fangs"], "club", HUGE, RUST], 1],
}

static var _decks := {}
static var _last := {}
static var _rng := RandomNumberGenerator.new()


## The next soldier of an army and rank. They come like cards off a shuffled deck, so nobody turns up twice until
## everyone has been, and never two of the same creature in a row.
static func deal(army: String, rank: int) -> int:
	var key := "%s%d" % [army, rank]
	var deck: Array = _decks.get(key, [])
	if deck.is_empty():
		deck = range((ROSTER[army][rank] as Array).size())
		for i in range(deck.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var t = deck[i]
			deck[i] = deck[j]
			deck[j] = t
	var at := 0
	for i in deck.size():
		if ROSTER[army][rank][deck[i]][0] != _last.get(army, ""):
			at = i
			break
	var n: int = deck[at]
	deck.remove_at(at)
	_decks[key] = deck
	_last[army] = ROSTER[army][rank][n][0]
	return n


## A whole soldier. kind: melee, ranged (powder flasks), shield or scientist. n: which of the roster (-1: the next one).
static func make(army: String, rank: int, kind := "melee", n := -1, coat := -1, row := []) -> Node3D:
	if army == "sary_hidden" and rank > 1:
		army = "sary"
	if row.is_empty():
		if n < 0:
			n = deal(army, rank)
		row = ROSTER[army][rank][n]
	var h: String = row[0]
	var fur: Array = COATS[army.trim_suffix("_hidden")][h]
	var c: Array = fur[(coat if coat >= 0 else _rng.randi()) % fur.size()]
	var spec := {"head": h, "body": row[1], "arm": row[2], "leg": row[3], "tail": TAILS.get(h, ""), "build": row[7], "on_body": (row[5] as Array).duplicate(), "file": _file(army)}
	var cloth: Color = row[8]
	var hats: Array = row[4]
	var weapon: String = row[6]
	match kind:
		"ranged":
			weapon = "flask"
			spec["on_body"].erase("pack")
			spec["on_body"].append("flasks")
		"shield":
			spec["on_body"].append(SHIELDS[army])
		"scientist":
			spec["body"] = "greatcoat"
			spec["arm"] = "arm_sleeve"
			spec["on_body"] = []
			hats = ["goggles"]
			weapon = ""
			cloth = Color(0.86, 0.87, 0.85)
	match h:
		"turtle":  # its shell comes through the back of whatever it wears
			for x in ["cape", "pack"]:
				spec["on_body"].erase(x)
			spec["on_body"].append("carapace")
		"pangolin":
			for x in ["cape", "pack"]:
				spec["on_body"].erase(x)
			spec["on_body"].append("scale_mantle")
		"crab":
			if kind != "scientist":
				spec["arm_left"] = "arm_pincer"
	if spec["arm"] in ["arm_curse", "arm_hidden"]:  # the magic is in one arm only
		spec["arm_left"] = {"arm_curse": "arm_parka", "arm_hidden": "arm_hoodie"}[spec["arm"]]
	spec["right"] = [weapon] if weapon != "" else []
	var worn := []
	for x in hats:
		worn.append([x, Transform3D.IDENTITY if x == "horn_gold" else _fit(h, x)])
	spec["on_head"] = worn
	if has(h + "_crown", spec["file"]) and not hats.any(func(x): return not x in ["glasses", "thorns", "bandage", "goggles"]):
		worn.append([h + "_crown", Transform3D.IDENTITY])  # its hair stands up only where no hat holds it down
	for k in ["body", "arm", "leg"]:
		spec[k] = SUIT.get(h, {}).get(spec[k], spec[k])
	var skin := dye(c[0], c[1], cloth, LAMPS[army], spec["file"])
	var root := assemble(spec, skin)
	root.set_meta("eyes", SKULLS[h][2])
	root.set_meta("who", "%s%d/%d %s" % [army, rank, n, h])
	return root


## Somebody with a name, to stand in a scene.
static func named(title: String, rank: int) -> Node3D:
	var who: Array = NAMED[title]
	return _still(make(who[0], rank, "melee", who[1] if who[1] is int else 0, who[2], who[1] if who[1] is Array else []))


## Gives an enemy who has a name their own look. Anyone else keeps the look they were dealt.
static func dress_named(e, title: String) -> void:
	if NAMED.has(title) and e != null and e.has_method("wear"):
		var who: Array = NAMED[title]
		e.wear(who[0], who[1] if who[1] is int else 0, who[2], who[1] if who[1] is Array else [])


## A soldier who is only part of the scenery.
static func scenery(army: String, row: Array, coat := -1) -> Node3D:
	return _still(make(army, 0, "melee", 0, coat, row))


## Level builders melt still things together: not these, their skin is their own.
static func _still(root: Node3D) -> Node3D:
	root.set_meta("keep", true)
	for c in root.find_children("*", "MeshInstance3D", true, false):
		c.set_meta("keep", true)
	return root


## One piece on its own (the king's crown on the roof).
static func lone(id: String, col := Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = join([[id, Transform3D.IDENTITY]], "foes_tonkinese")
	mi.material_override = dye(col, col, col, col, "foes_tonkinese").mat
	mi.set_meta("keep", true)
	return mi


static func _fit(head: String, what: String) -> Transform3D:
	var a: Array = SKULLS["lynx"]
	var b: Array = SKULLS[head]
	if what == "glasses":
		var wide: float = b[2].x / a[2].x
		return Transform3D(Basis.from_scale(Vector3(maxf(wide, b[1].x / a[1].x), 1, 1)), Vector3(0, b[2].y - a[2].y, b[2].z - a[2].z))
	var k: Vector3 = b[1] / a[1] * float(ROOM.get(head, 1.02))
	return Transform3D(Basis.from_scale(k), b[0] - a[0] * k + Vector3(0, float(LIFT.get(head, 0.0)), 0))
