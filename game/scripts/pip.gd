extends "res://scripts/lambkin.gd"
## Waddle's body, measured off photos of the real toy by models_src/waddle_finish.py: one stuffed towelling body with a
## head that nods and turns inside it, felt beak and feet, flippers. His tummy swells with fish and squashes when he's
## squeezed: that happens in his cloth's shader, so every bunch of loops moves along.

# waddle_finish.py reads these too, so there is one set of numbers
const ARM_AT := Vector3(0.205, 0.565, 0.005)
const LEG_AT := Vector3(0.112, 0.0235, -0.165)
const NECK := Vector3(0, 0.70, -0.03)

const SHAPING := """
uniform vec3 nod = vec3(0.0);  // his head: up and down, round, over
uniform float full = 0.5;  // 0 empty .. 1 stuffed with fish
uniform float squeeze = 0.0;
uniform float puff = 0.0;  // cheeks

mat3 euler(vec3 e) {
	vec3 c = cos(e);
	vec3 s = sin(e);
	return mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y))
		* mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x))
		* mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
}

void shape(inout vec3 v, inout vec3 n) {
	const vec3 neck = vec3(0.0, 0.70, -0.03);
	float belly = exp(-pow((v.y - 0.29) / 0.20, 2.0));
	float g = (full - 0.5) * 0.17;
	v.xz *= 1.0 + g * belly;
	v.z -= max(full - 0.5, 0.0) * 0.05 * belly * smoothstep(0.1, -0.2, v.z);
	// an arm round his middle: in at the waist, out above and below
	float grip = exp(-pow((v.y - 0.33) / 0.085, 2.0));
	float bulge = exp(-pow((v.y - 0.56) / 0.09, 2.0)) + 1.2 * exp(-pow((v.y - 0.10) / 0.10, 2.0));
	v.xz *= 1.0 - squeeze * (0.30 * grip - 0.15 * bulge);
	v.xz += normalize(v.xz + vec2(0.0001, 0.0)) * puff * 0.045 * exp(-pow((v.y - 0.80) / 0.06, 2.0));
	float h = smoothstep(0.60, 0.79, v.y);
	mat3 m = euler(nod * h);
	v = neck + m * (v - neck);
	n = m * n;
}
"""
const SKIN := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic;
""" + SHAPING + """
void vertex() {
	shape(VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = texture(skin, UV).rgb;
	NORMAL_MAP = texture(bump, UV).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"""

## Glass: nearly black, with a brown depth to it, a window and a lamp caught in its dome and a thin bright edge. What it
## reflects is worked out from the way he's facing, so the gleam slides as he turns, on phones too.
const GLASS := """
shader_type spatial;
render_mode unshaded;

float pane(vec2 p, vec2 at, vec2 size, float soft) {
	vec2 d = abs(p - at) - size;
	return smoothstep(soft, -soft, max(d.x, d.y));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = reflect(-VIEW, n);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float sky = dot(r, up);
	vec3 c = mix(vec3(0.005, 0.004, 0.004), vec3(0.030, 0.015, 0.007), smoothstep(0.1, -0.8, sky));  // the room below
	c += vec3(0.016, 0.021, 0.028) * smoothstep(0.15, 0.95, sky);  // the sky above
	vec2 p = n.xy;
	float w = pane(p, vec2(-0.30, 0.40), vec2(0.19, 0.20), 0.04);
	w *= 1.0 - 0.75 * smoothstep(0.035, 0.012, abs(p.x + 0.29));  // the bar down the window
	c += vec3(0.92, 0.97, 1.0) * w;
	c += vec3(1.0, 0.93, 0.80) * smoothstep(0.11, 0.04, length(p - vec2(0.34, -0.36))) * 0.75;
	c += vec3(0.05, 0.06, 0.08) * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = c;
}
"""

var cloth: Array[ShaderMaterial] = []
var full := 0.5
var squeeze := 0.0
var puff := 0.0
var carried := false  # in Sheepy's paws: he goes where he's held, and kicks
var grip := 0.0  # a paw closing on his tummy and staying shut
var gulp := 0.0  # one quick squeeze
var pack: Arsenal
var nod := Vector3.ZERO  # what the story or a move wants of his head, on top of his own looking about


static func build() -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/pip.gd").new()
	a.name = "Pip"
	a.kind = "waddle"
	a.arm_at = ARM_AT
	a.hand = 0.17
	a._make(root)
	root.add_child(a)
	return root


## His own copies of the cloth, so that one Waddle can be squeezed without another feeling it.
func _cloth() -> Dictionary:
	var got: Dictionary = _load(kind)
	if cloth.is_empty():
		var skin := ShaderMaterial.new()
		skin.shader = _shader("skin", SKIN)
		var tuft := ShaderMaterial.new()
		tuft.shader = _shader("tuft", TUFTS.replace("void fragment()", SHAPING + "\nvoid vertex() {\n\tshape(VERTEX, NORMAL);\n}\n\nvoid fragment()"))
		for m in [skin, tuft]:
			m.set_shader_parameter("skin", got["skin"].albedo_texture)
			m.set_shader_parameter("bump", got["skin"].normal_texture)
			cloth.append(m)
	return {"mesh": got["mesh"], "skin": cloth[0], "tuft": cloth[1]}


static var _shaders := {}


static func _shader(id: String, code: String) -> Shader:
	if not _shaders.has(id):
		_shaders[id] = Shader.new()
		_shaders[id].code = code
	return _shaders[id]


func _make(root: Node3D) -> void:
	body = Plush._frame(root, hip)
	_put(body, "body")
	head = _joint(body, NECK)
	var crown := _joint(head, Vector3(0, 0.17, -0.02))  # hats.gd reads where to sit, and how big, off a head's first child
	crown.scale = Vector3(0.14, 0.13, 0.13)
	var bill := MeshInstance3D.new()
	var got := _load(kind)
	bill.mesh = got["mesh"]["beak"]
	bill.material_override = got["skin"]
	bill.position = -NECK
	head.add_child(bill)
	for side in [-1.0, 1.0]:
		# a glass button nested in his loops
		var glass := ShaderMaterial.new()
		glass.shader = _shader("glass", GLASS)
		var eye := Plush.blob(head, glass, Vector3(side * 0.1285, 0.158, -0.032), Vector3(0.0165, 0.0275, 0.0275), 24)
		eye.rotation = Vector3(0, side * 0.10, side * -0.14)
	pivot = body.get_parent()
	for side in [-1.0, 1.0]:
		arms.append(_pair(body, "arm", ARM_AT, side))
		legs.append(_pair(body, "leg", LEG_AT, side))
	for l in legs + arms:  # felt feet and flippers don't bend with his body
		for mi in l.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = got["tuft"] if str(mi.name).ends_with("Tufts") else got["skin"]
	root.set_meta("arms", arms)
	root.set_meta("head", head)
	root.set_meta("rig_anim", self)


func _physics_process(delta: float) -> void:
	super(delta)
	if delta <= 0.0 or not body.is_inside_tree():
		return
	if carried:
		_struggle(delta)
	else:
		for l in legs:
			l.rotation.x *= 0.7
		head.rotation += nod
	var scene := get_tree().current_scene
	Larder.open(scene if scene != null and scene.has_method("switch_to") else null)  # no game round him in the photo booth
	full = lerpf(full, Larder.tummy / Larder.MOST, 1.0 - exp(-5.0 * delta))
	for m in cloth:
		m.set_shader_parameter("nod", head.rotation)
		m.set_shader_parameter("full", full)
		m.set_shader_parameter("squeeze", squeeze)
		m.set_shader_parameter("puff", puff)


## Held by the beak: his feet tread the air and his flippers beat, harder while he's being squeezed.
func _struggle(delta: float) -> void:
	gulp = move_toward(gulp, 0.0, delta * 9.0)
	squeeze = lerpf(squeeze, maxf(grip, gulp), 1.0 - exp(-32.0 * delta))
	puff = lerpf(puff, maxf(grip, gulp) * 0.9, 1.0 - exp(-14.0 * delta))
	var hard := 0.35 + 0.65 * maxf(squeeze, grip)
	for i in 2:
		legs[i].rotation = Vector3(0.35 + sin(clock * (9.0 + 9.0 * grip) + PI * i) * 0.45 * hard, 0, 0)
		var side := -1.0 if i == 0 else 1.0
		arms[i].rotation = Vector3(0.25 * sin(clock * 11.0 + i), 0, side * (0.55 + 0.30 * sin(clock * 13.0 + 2.0 * i) * hard))
	head.rotation = Vector3(0.10 + 0.03 * sin(clock * 17.0) * hard, 0.05 * sin(clock * 9.0) * hard, 0)


## The line reel's pack goes on his back with the harpoon.
func show_pose(delta: float, w: Arsenal, moving := true) -> void:
	super(delta, w, moving)
	var want := w.look == "longline"
	if want and pack == null:
		pack = Arsenal.build("longline_pack")
		pack.position = Vector3(0.02, 0.50, 0.185)
		body.add_child(pack)
	if pack:
		pack.visible = want
