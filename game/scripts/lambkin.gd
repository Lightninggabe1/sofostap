extends Node
## Sheepy's body, measured off photos of the real toy (photos/sheepy) and skinned from them by
## models_src/sheepy_finish.py: head, ears, arms, legs and tail each on a joint, with tufts of his own
## wool standing on top. toy.gd swings his arms and ears as it does for every toy; this gives him the
## rest: walking legs, a head that keeps level, a tail that wags.

## Where each joint sits. sheepy_finish.py reads these too, so there is one set of numbers.
const HEAD := Vector3(0, 0.64, 0.01)
const EAR := Vector3(0.16, 0.235, 0.0)
const ARM := Vector3(0.172, 0.555, 0.0)
const LEG := Vector3(0.112, 0.188, 0.0)
const TAIL := Vector3(0, 0.30, 0.13)

static var _mesh := {}
static var _skin: StandardMaterial3D
static var _tuft: ShaderMaterial

var body: Node3D
var head: Node3D
var tail: Node3D
var legs: Array[Node3D] = []
var ears: Array[Node3D] = []
var clock := randf() * TAU
var stride := 0.0
var walk := 0.0  # 0 standing .. 1 running
var _was := Vector3.ZERO


static func build() -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/lambkin.gd").new()
	a.name = "Lambkin"
	a._make(root)
	root.add_child(a)
	return root


static func _load() -> void:
	if _skin != null:
		return
	var sc: Node = (load("res://models/parts/sheepy_toy.glb") as PackedScene).instantiate()
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		_mesh[str(mi.name)] = mi.mesh
	sc.free()
	_skin = StandardMaterial3D.new()
	_skin.albedo_texture = load("res://models/parts/sheepy_skin.webp")
	_skin.normal_enabled = true
	_skin.normal_texture = load("res://models/parts/sheepy_bump.webp")
	_skin.roughness = 1.0
	_skin.metallic_specular = 0.1
	_skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP  # light soaks into wool
	var sh := Shader.new()
	sh.code = TUFTS
	_tuft = ShaderMaterial.new()
	_tuft.shader = sh
	_tuft.set_shader_parameter("skin", _skin.albedo_texture)
	_tuft.set_shader_parameter("bump", _skin.normal_texture)


## The bunches of wool standing on him: flat cut-outs seen from both sides, lit the same from either.
const TUFTS := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D bump : hint_normal, filter_linear_mipmap;

void fragment() {
	vec4 s = texture(skin, UV);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL_MAP = texture(bump, UV).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	ALBEDO = s.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
	ALPHA = s.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(skin, 0));
}
"""


static func _put(parent: Node3D, id: String) -> void:
	_load()
	for k in [id, id + "_tufts"]:
		if _mesh.has(k):
			var mi := MeshInstance3D.new()
			mi.name = k.capitalize().replace(" ", "")
			mi.mesh = _mesh[k]
			mi.material_override = _skin if k == id else _tuft
			if k != id:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Left ear, arm and leg are the right ones in a mirror; the holder does the mirroring so the
## joint inside takes the same turns as any other toy's.
func _pair(parent: Node3D, id: String, at: Vector3, side: float) -> Node3D:
	var j := _joint(parent, at * Vector3(side, 1, 1))
	var m := _joint(j, Vector3.ZERO)
	m.scale.x = side
	_put(m, id)
	return j


func _make(root: Node3D) -> void:
	body = Plush._frame(root, 0.32)
	_put(body, "body")
	_put(body, "scarf")
	head = _joint(body, HEAD)
	var crown := _joint(head, Vector3(0, 0.166, 0.01))  # hats.gd reads where to sit, and how big, off a head's first child
	crown.scale = Vector3(0.2, 0.215, 0.18)
	_put(head, "head")
	for side in [-1.0, 1.0]:
		var eye := Plush.blob(head, Plush.gloss(Color(0.012, 0.012, 0.016)), Vector3(side * 0.060, 0.272, -0.163), Vector3(0.0255, 0.0255, 0.021), 20)
		eye.rotation = Vector3(-0.35, side * -0.32, 0)
	tail = _joint(body, TAIL)
	_put(tail, "tail")
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		arms.append(_pair(body, "arm", ARM, side))
		ears.append(_pair(head, "ear", EAR, side))
		legs.append(_pair(body, "leg", LEG, side))
	root.set_meta("arms", arms)
	root.set_meta("ears", ears)
	root.set_meta("head", head)


## On his own two feet: how fast he's really going comes from how far he moved (in step with the
## physics: between two of its steps he hasn't moved at all).
func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not body.is_inside_tree():
		return
	clock += delta
	var at := body.global_position
	var v := (at - _was) / delta
	_was = at
	v.y = 0.0
	var pace := v.length()
	if pace > 30.0:  # moved by the story, not by his legs
		pace = 0.0
	walk = lerpf(walk, clampf(pace / 4.0, 0.0, 1.0), 1.0 - exp(-12.0 * delta))
	stride += delta * (3.0 + 9.5 * walk)
	for i in 2:
		legs[i].rotation.x = sin(stride + PI * i) * 0.75 * walk
	head.rotation = Vector3(sin(clock * 1.3) * 0.025 + 0.10 * walk, sin(clock * 0.6) * 0.05 * (1.0 - walk), sin(stride) * 0.05 * walk)
	tail.rotation = Vector3(0.15 * sin(clock * 2.1), sin(clock * (3.0 + 9.0 * walk)) * (0.12 + 0.3 * walk), 0)
