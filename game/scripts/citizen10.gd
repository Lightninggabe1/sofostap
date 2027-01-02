class_name Citizen10
extends Node3D
## One creature of Hallow Harbour: feet at 0, facing -z. Every design is our own, modelled by models_src/citizens.py, and put
## together here the way trooper.gd does soldiers: six joined meshes and one material each. Nobody is human, and they are
## soft-toy sized (Gabriel, 2027-01-02): from Boubou, 0.75 of Sheepy's height, to William, 1.75. Big heads, short legs.
## It walks by itself when it is moved, bends its knees, blinks, and turns its head to what it looks at.
##   Citizen10.new("tilda", 1.3)   Citizen10.new("newt", 1.0, Color(0.3, 0.2, 0.2), 2)

const FOURS := ["seedlion", "fernfox", "ram"]  # these go on all fours, with their bags on their backs
const DROP := 0.100  # how much lower everybody sits on their short legs
const OAT := Color(0.60, 0.53, 0.40)

## file, head, body, arm, leg, tail, on the head, on the body, how big the head is, build, [[coat, underside], ...], clothes
const CAST := {
	"marrow": ["harbour_named", "marrow", "peacoat", "arm_hoodie", "leg_boot", "", ["sailor"], [], 1.26, Vector3(1.16, 1, 1.16), [[Color(0.47, 0.38, 0.34), Color(0.66, 0.56, 0.49)]], Color(0.085, 0.11, 0.20)],
	"tilda": ["harbour_named", "wren", "jumper_bird", "arm_wing", "leg_bird", "tail_fan", [], ["apron"], 1.30, Vector3(1.06, 1, 1.06), [[Color(0.50, 0.335, 0.20), Color(0.84, 0.74, 0.58)]], Color(0.17, 0.29, 0.34)],
	"boy": ["harbour_named", "wren", "jumper_bird", "arm_wing", "leg_bird", "tail_fan", [], [], 1.42, Vector3.ONE, [[Color(0.54, 0.37, 0.23), Color(0.86, 0.77, 0.62)]], Color(0.46, 0.16, 0.13)],
	"wren": ["harbour_named", "wren", "jumper_bird", "arm_wing", "leg_bird", "tail_fan", [], [], 1.50, Vector3.ONE, [[Color(0.60, 0.40, 0.235), Color(0.90, 0.81, 0.65)]], Color(0.50, 0.40, 0.19)],
	"osk": ["harbour_named", "stoneox", "workvest", "arm_sleeve", "leg_boot", "tail_tuft", ["hardhat"], [], 1.14, Vector3(1.24, 1, 1.20), [[Color(0.235, 0.165, 0.125), Color(0.55, 0.45, 0.37)]], Color(0.19, 0.23, 0.30)],
	"sister_a": ["harbour_named", "moth", "mothdress", "arm_moth", "leg_moth", "", [], ["mane", "wings"], 1.24, Vector3.ONE, [[Color(0.80, 0.76, 0.71), Color(0.46, 0.35, 0.45)]], Color(0.36, 0.25, 0.37)],
	"sister_b": ["harbour_named", "moth", "mothdress", "arm_moth", "leg_moth", "", [], ["mane", "wings"], 1.24, Vector3.ONE, [[Color(0.72, 0.66, 0.54), Color(0.38, 0.42, 0.28)]], Color(0.23, 0.31, 0.25)],
	"newt": ["harbour_crowd", "newt", "raincoat", "arm_hoodie", "leg_newt", "tail_newt", ["toadcap"], [], 1.26, Vector3.ONE, [[Color(0.20, 0.27, 0.27), Color(0.66, 0.17, 0.07)], [Color(0.34, 0.28, 0.20), Color(0.62, 0.45, 0.22)], [Color(0.23, 0.25, 0.20), Color(0.70, 0.36, 0.08)]], Color(0.30, 0.34, 0.24)],
	"seedlion": ["harbour_crowd", "seedlion", "four", "leg_paw", "leg_paw", "tail_tuft", [], ["panniers", "scarf_four"], 1.16, Vector3.ONE, [[Color(0.62, 0.45, 0.23), Color(0.86, 0.76, 0.58)], [Color(0.52, 0.40, 0.27), Color(0.80, 0.71, 0.57)]], Color(0.20, 0.30, 0.22)],
	"fernfox": ["harbour_crowd", "fernfox", "four", "leg_paw", "leg_paw", "tail_fern", [], ["panniers", "scarf_four"], 1.18, Vector3(0.94, 1, 0.96), [[Color(0.55, 0.235, 0.10), Color(0.86, 0.80, 0.70)], [Color(0.36, 0.25, 0.185), Color(0.78, 0.70, 0.58)]], Color(0.21, 0.27, 0.42)],
	"ram": ["harbour_crowd", "ram", "four", "leg_paw", "leg_paw", "tail_bob", [], ["panniers", "scarf_four"], 1.16, Vector3(1.06, 1, 1.0), [[Color(0.80, 0.76, 0.68), Color(0.50, 0.45, 0.40)], [Color(0.44, 0.41, 0.38), Color(0.28, 0.255, 0.24)]], Color(0.40, 0.16, 0.14)],
	"mole": ["harbour_crowd", "mole", "jumper", "arm_hoodie", "leg_paw", "tail_bob", [], ["spiral"], 1.30, Vector3(1.10, 1, 1.06), [[Color(0.25, 0.235, 0.25), Color(0.44, 0.40, 0.40)]], Color(0.42, 0.34, 0.16)],
	"hare": ["harbour_crowd", "hare", "hoodie", "arm_hoodie", "leg_jeans", "tail_bob", [], [], 1.30, Vector3(0.94, 1, 0.94), [[Color(0.52, 0.42, 0.30), Color(0.86, 0.80, 0.70)], [Color(0.60, 0.58, 0.55), Color(0.90, 0.88, 0.84)]], Color(0.40, 0.19, 0.17)],
	"inkcrow": ["harbour_crowd", "inkcrow", "raincoat", "arm_wing", "leg_bird", "tail_fan", [], [], 1.32, Vector3.ONE, [[Color(0.085, 0.085, 0.11), Color(0.13, 0.13, 0.17)]], Color(0.60, 0.45, 0.12)],
	"owl": ["harbour_crowd", "owl", "jumper_bird", "arm_wing", "leg_bird", "tail_fan", [], ["scarf"], 1.28, Vector3(1.08, 1, 1.08), [[Color(0.60, 0.52, 0.42), Color(0.86, 0.80, 0.70)], [Color(0.78, 0.76, 0.72), Color(0.92, 0.91, 0.88)]], Color(0.24, 0.30, 0.38)],
}

var tall := 1.5
var kind := ""
var head: Node3D
var arms: Array = []
var legs: Array = []
var tail: Node3D
var skin: Trooper.Dye
var gaze = null
var nod := 0.0
var was := Vector3.INF
var stride := randf() * TAU
var walk := 0.0
var blink := randf_range(1.0, 4.0)
var reach := [0.0, 0.0]  # how far each arm is raised forward; swinging is added when walking
var elbow := [0.22, 0.22]  # how far each elbow is bent at rest
var fours := false
var rig: Node3D
static var _shader: Shader


## stands: somebody who only stands there, as one mesh, so a deck full of them costs little.
func _init(who: String, h: float, cloth = null, variant := 0, stands := false) -> void:
	kind = who
	tall = h
	var c: Array = CAST[who]
	var file: String = c[0]
	var b: Vector3 = c[9]
	fours = who in FOURS
	var furs: Array = c[10][variant % c[10].size()]
	skin = Trooper.dye(furs[0], furs[1], c[11] if cloth == null else cloth, Color.BLACK, file)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = _blinking(skin.mat.shader.code)
	skin.mat.shader = _shader
	rig = _joint(self, Vector3.ZERO)
	rig.scale = Vector3.ONE * h
	var low := Vector3(0, DROP, 0)
	var wide := Transform3D(Basis.from_scale(b), -low)
	var on := [[c[2], wide]]
	for x in c[7]:
		on.append([x, wide])
	if stands:
		_all_in_one(c, on, file, low, b)
		return
	_mesh(rig, Trooper.join(on, file))
	if c[5] != "":
		tail = _joint(rig, (Vector3(0, 0.50, 0.285) if fours else Vector3(0, 0.37, 0.155) * b) - low)
		if who == "osk":
			tail.scale = Vector3.ONE * 0.68
		_mesh(tail, Trooper.join([[c[5], Transform3D.IDENTITY]], file))
	head = _joint(rig, (Vector3(0, 0.600, -0.262) if fours else Vector3(0, 0.735, 0.004)) - low)
	var up := [[c[1], Transform3D.IDENTITY]]
	for x in c[6]:
		up.append([x, Transform3D.IDENTITY])
	if c[6].is_empty() and Trooper.has(c[1] + "_crown", file):
		up.append([c[1] + "_crown", Transform3D.IDENTITY])
	var hm := _joint(head, Vector3.ZERO)
	hm.scale = Vector3.ONE * c[8]
	_mesh(hm, Trooper.join(up, file))
	var short := (Trooper.HIP.y - DROP) / Trooper.HIP.y
	for i in 2:
		var s := i * 2.0 - 1.0
		var flip := Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO)
		var girth := 0.84 if fours else 1.08
		var leg := Transform3D(Basis.from_scale(Vector3(s * girth, short, girth)), Vector3.ZERO)
		if fours:
			arms.append(_joint(rig, Vector3(s * 0.076 * b.x, Trooper.HIP.y - DROP, -0.170)))
			_mesh(arms[i], Trooper.join([[c[3], leg]], file, i + 1, short))
			legs.append(_joint(rig, Vector3(s * 0.076 * b.x, Trooper.HIP.y - DROP, 0.195)))
		else:
			arms.append(_joint(rig, Vector3(s * 0.182, 0.645, 0.004) * Vector3(b.x if b.x > 1.0 else 1.0, 1, 1) * (Vector3(0.80, 1, 1) if c[2] == "mothdress" else Vector3.ONE) - low))
			arms[i].rotation.z = s * 0.15
			_mesh(arms[i], Trooper.join([[c[3], flip]], file, i + 1))
			legs.append(_joint(rig, Vector3(s * 0.083 * b.x, Trooper.HIP.y - DROP, 0)))
		_mesh(legs[i], Trooper.join([[c[4], leg]], file, i + 3, short))
	skin.mat.set_shader_parameter("tall", short)


func _all_in_one(c: Array, on: Array, file: String, low: Vector3, b: Vector3) -> void:
	var short := (Trooper.HIP.y - DROP) / Trooper.HIP.y
	var up := Transform3D(Basis.from_scale(Vector3.ONE * c[8]), (Vector3(0, 0.600, -0.262) if fours else Vector3(0, 0.735, 0.004)) - low)
	on.append([c[1], up])
	for x in c[6]:
		on.append([x, up])
	if c[6].is_empty() and Trooper.has(c[1] + "_crown", file):
		on.append([c[1] + "_crown", up])
	if c[5] != "":
		on.append([c[5], Transform3D(Basis.IDENTITY, (Vector3(0, 0.50, 0.285) if fours else Vector3(0, 0.37, 0.155) * b) - low)])
	for s in [-1.0, 1.0]:
		var g := 0.84 if fours else 1.08
		var leg := Basis.from_scale(Vector3(s * g, short, g))
		on.append([c[4], Transform3D(leg, Vector3(s * (0.076 if fours else 0.083) * b.x, Trooper.HIP.y - DROP, 0.195 if fours else 0.0))])
		if fours:
			on.append([c[3], Transform3D(leg, Vector3(s * 0.076 * b.x, Trooper.HIP.y - DROP, -0.170))])
		else:
			on.append([c[3], Transform3D(Basis(Vector3.BACK, s * 0.15) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(s, 1, 1)), Vector3(s * 0.182 * maxf(b.x, 1.0), 0.645, 0.004) - low)])
	_mesh(rig, Trooper.join(on, file))


## Something put on over the rest, in a colour of its own.
func wear(what: String, colour: Color) -> Node3D:
	var n := _joint(rig, Vector3(0, -DROP, 0))
	n.scale = Vector3(1.05, 1.0, 1.06)
	var m := MeshInstance3D.new()
	var c: Array = CAST[kind]
	m.mesh = Trooper.join([[what, Transform3D.IDENTITY]], c[0])
	m.material_override = Trooper.dye(c[10][0][0], c[10][0][1], colour, Color.BLACK, c[0]).mat
	n.add_child(m)
	return n


## The soldiers' skin, with one thing more: eyes that can shut.
static func _blinking(code: String) -> String:
	code = code.replace("uniform float tall = 1.0;", "uniform float tall = 1.0;\nuniform float shut = 0.0;")
	code = code.replace("vec3 n = normalize(FRONT_FACING", "float lid = shut * step(0.92, fx.b);\n\tcol = mix(col, coat * 0.30, lid);\n\tvec3 n = normalize(FRONT_FACING")
	return code.replace("float wet = fx.b;", "float wet = fx.b * (1.0 - lid);")


func _joint(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n


func _mesh(p: Node3D, m: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = skin.mat
	mi.extra_cull_margin = 0.3
	p.add_child(mi)


# ---------- alive ----------

func hand(i: int) -> Vector3:
	return arms[i].global_transform * Vector3(0, -0.335, -0.075 - 0.16 * elbow[i])


func _process(d: float) -> void:
	if d <= 0.0 or not is_visible_in_tree():
		was = Vector3.INF
		return
	if arms.is_empty():  # one of those who only stand
		blink -= d
		skin.mat.set_shader_parameter("shut", 1.0 if blink < 0.0 else 0.0)
		if blink < -0.12:
			blink = randf_range(1.8, 4.5)
		return
	var v := 0.0
	if was != Vector3.INF:
		v = Vector2(global_position.x - was.x, global_position.z - was.z).length() / d
	was = global_position
	if v > 12.0:
		v = 0.0
	walk = lerpf(walk, clampf(v / 1.1, 0.0, 1.0), 1.0 - exp(-10.0 * d))
	stride += d * 7.0 * walk / (tall / 1.5)
	blink -= d
	for i in 2:
		legs[i].rotation.x = sin(stride + PI * i) * 0.5 * walk
		arms[i].rotation.x = lerpf(arms[i].rotation.x, reach[i] + (sin(stride + PI * (1 - i)) * (0.5 if fours else 0.35) * walk if reach[i] == 0.0 else 0.0), 1.0 - exp(-9.0 * d))
	var knee := [0.0, 0.0]
	for i in 2:  # the knee bends while its foot is in the air
		knee[i] = 0.10 + maxf(0.0, cos(stride + PI * i)) * 0.75 * walk
	skin.bend = Vector4(knee[1] * -1.0, knee[0] * -1.0, knee[0], knee[1]) if fours else Vector4(elbow[0] + 0.15 * walk, elbow[1] + 0.15 * walk, knee[0], knee[1])
	if tail:
		tail.rotation.y = sin(stride * 0.5 + blink * 0.3) * (0.06 + 0.14 * walk)
	var want := Vector2(nod, sin(stride * 0.1) * 0.06)
	if gaze != null:
		var g: Vector3 = gaze.global_position if gaze is Node3D else gaze
		var to := (global_transform.affine_inverse() * g) - head.position * tall - Vector3(0, 0.15 * tall, 0)
		want = Vector2(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 0.6), clampf(atan2(-to.x, -to.z), -1.25, 1.25))
	head.rotation.x = lerpf(head.rotation.x, want.x, 1.0 - exp(-5.0 * d))
	head.rotation.y = lerpf(head.rotation.y, want.y, 1.0 - exp(-6.0 * d))
	skin.mat.set_shader_parameter("shut", 1.0 if blink < 0.0 else 0.0)
	if blink < -0.12:
		blink = randf_range(1.8, 4.5)
