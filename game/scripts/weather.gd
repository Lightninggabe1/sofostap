extends Node3D
## Weather for free roam (design/roam.md): mostly fine, sometimes grey, sometimes a shower, and now and then a
## rainbow after it. Rain is worth going out in: fish bite sooner, plants grow back sooner.
## Cheap: the drops and splashes are two MultiMeshes the shader moves; the script only fades them in and out.

const NAMES := {"fine": "", "grey": "CLOUDY", "rain": "RAIN"}
const BOX := 22.0  # the drops live in a box this wide round the camera

var ch  # roam.gd
var kind := "fine"
var left := 90.0      # seconds until it changes
var rain := 0.0       # how hard it's raining, 0..1
var cloud := 0.0      # how grey it is, 0..1
var bow := 0.0        # how clear the rainbow is, 0..1
var bow_left := 0.0
var fixed := false    # tests and photos: stay as you are
var drops: MultiMeshInstance3D
var rings: MultiMeshInstance3D
var sound: AudioStreamPlayer
var _bow_mat: ShaderMaterial
var _bow_mi: MeshInstance3D
var _was := []  # the real weather, while a photo pretends


func _init(chapter) -> void:
	ch = chapter


func build() -> void:
	var lite: bool = ch.main.lite
	drops = _swarm(260 if lite else 620, Vector2(0.018, 0.62), """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float amount = 0.0;
uniform float wide = 22.0;
varying float a;
void vertex() {
	vec3 home = INSTANCE_CUSTOM.xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 fall = vec3(-1.6, -15.0 - INSTANCE_CUSTOM.w * 4.0, 0.0);
	vec3 p = home * wide + fall * TIME;
	p = cam + mod(p - cam, vec3(wide)) - vec3(wide * 0.5);  // wraps round the camera, but stays put in the world
	vec3 up = normalize(-fall);
	vec3 side = normalize(cross(up, cam - p));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + side * VERTEX.x + up * VERTEX.y, 1.0)).xyz;
	float d = length(p.xz - cam.xz);
	a = step(fract(INSTANCE_CUSTOM.w * 7.3), amount) * smoothstep(0.6, 2.2, d) * step(0.05, p.y);
}
void fragment() {
	ALBEDO = vec3(0.8, 0.87, 0.96);
	ALPHA = a * 0.3 * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y);
}
""")
	rings = _swarm(90 if lite else 200, Vector2(1, 1), """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float amount = 0.0;
uniform float wide = 22.0;
varying float a;
varying float age;
float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float beat = TIME * 1.7 + INSTANCE_CUSTOM.w * 10.0;
	age = fract(beat);
	float n = floor(beat) + INSTANCE_CUSTOM.x * 91.0;  // somewhere new every time
	vec3 p = vec3(hash(n) * wide, 0.0, hash(n + 3.7) * wide);
	p.xz = cam.xz + mod(p.xz - cam.xz, vec2(wide)) - wide * 0.5;
	p.y = 0.035;
	float s = 0.04 + age * 0.2;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + vec3(VERTEX.x * s * 2.0, 0.0, VERTEX.y * s * 2.0), 1.0)).xyz;
	a = step(fract(INSTANCE_CUSTOM.y * 5.1), amount);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.88, 0.94, 1.0);
	ALPHA = a * smoothstep(0.7, 0.88, r) * smoothstep(1.0, 0.92, r) * (1.0 - age) * 0.5;
}
""")
	_bow_mi = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(300, 150)
	_bow_mi.mesh = q
	_bow_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float amount = 0.0;
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float r = length(p);
	float k = (r - 0.82) / 0.11;
	float h = mix(0.76, 0.0, clamp(k, 0.0, 1.0));
	vec3 c = clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	ALBEDO = c;
	ALPHA = amount * 0.34 * smoothstep(0.0, 0.2, k) * smoothstep(1.0, 0.8, k) * smoothstep(0.02, 0.3, p.y);
}
"""
	_bow_mat.shader = sh
	_bow_mi.material_override = _bow_mat
	_bow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bow_mi.visible = false
	_bow_mi.set_meta("keep", true)
	add_child(_bow_mi)
	sound = AudioStreamPlayer.new()
	sound.stream = load("res://audio/amb_rain.wav")
	(sound.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	(sound.stream as AudioStreamWAV).loop_end = int(sound.stream.get_length() * (sound.stream as AudioStreamWAV).mix_rate)
	add_child(sound)
	var want := str(ch.main.env("SOFO_WEATHER"))
	if want == "bow":
		want = "fine"
		bow_left = 1e9
	if want != "" or Stash.test:
		fixed = true
		kind = want if NAMES.has(want) else "fine"
		cloud = 0.0 if kind == "fine" else 1.0
		rain = 1.0 if kind == "rain" else 0.0
	left = randf_range(80.0, 160.0)


func _swarm(n: int, size: Vector2, code: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = size
	mm.mesh = q
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = code
	mat.shader = sh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1000, -100, -1000), Vector3(2000, 200, 2000))  # it moves itself: never cull it
	mi.visible = false
	mi.set_meta("keep", true)
	add_child(mi)
	return mi


func set_kind(k: String) -> void:
	var was := kind
	kind = k
	left = {"fine": randf_range(170.0, 300.0), "grey": randf_range(50.0, 90.0), "rain": randf_range(80.0, 130.0)}[k]
	if was == "rain" and k == "fine" and not ch.day.is_night():
		bow_left = 45.0


func tick(delta: float) -> void:
	if not fixed:
		left -= delta
		if left <= 0.0:  # grey always comes before rain, so you can see it coming
			set_kind({"fine": "grey", "grey": "rain" if randf() < 0.65 else "fine", "rain": "fine"}[kind])
			if kind == "rain" and Stash.first("rain"):
				ch.radio("SNOWY", "Rain! Good for the plants, and the fish go silly in it. Best time for both.", 4.5)
	cloud = move_toward(cloud, 0.0 if kind == "fine" else 1.0, delta / 14.0)
	rain = move_toward(rain, 1.0 if kind == "rain" else 0.0, delta / 10.0)
	bow_left -= delta
	bow = move_toward(bow, 1.0 if bow_left > 0.0 and rain < 0.3 and not ch.day.is_night() else 0.0, delta / 6.0)
	_show()


## Photo mode: this weather, right now ("" = back to the real one). Nothing else changes.
func pretend(k: String) -> void:
	if _was.is_empty():
		_was = [cloud, rain, bow]
	cloud = {"": _was[0], "grey": 1.0, "rain": 1.0}.get(k, 0.0)
	rain = {"": _was[1], "rain": 1.0}.get(k, 0.0)
	bow = {"": _was[2], "bow": 1.0}.get(k, 0.0)
	if k == "":
		_was = []
	_show()
	ch.brollies(1.0 if rain > 0.4 else 0.0, true)
	ch.day.apply()


func _show() -> void:
	var out: bool = not ch.in_room
	ch.day.cloud = cloud
	for mi in [drops, rings]:
		mi.visible = out and rain > 0.01
		if mi.visible:
			(mi.material_override as ShaderMaterial).set_shader_parameter("amount", rain)
	_bow_mi.visible = out and bow > 0.01
	if _bow_mi.visible:
		_bow_mat.set_shader_parameter("amount", bow)
		var cam := get_viewport().get_camera_3d()
		var away: Vector3 = -ch.day.sun_from()  # a rainbow is always opposite the sun
		away.y = 0.0
		away = away.normalized()
		_bow_mi.global_position = cam.global_position + away * 190.0 + Vector3(0, 62.0 - cam.global_position.y, 0)
		_bow_mi.rotation.y = atan2(-away.x, -away.z)
	if rain > 0.02:
		if not sound.playing:
			sound.play()
		sound.volume_db = -15.0 + linear_to_db(maxf(rain * SFX.sfx_vol * (1.0 if out else 0.35), 0.0001))
	elif sound.playing:
		sound.stop()


func raining() -> bool:
	return rain > 0.4


func label() -> String:
	return NAMES[kind]
