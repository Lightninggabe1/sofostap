extends Node
## Chapter 7's darkness and light (design/chapter7-plan.md, section 2, the mood sheet): a
## spooky storybook forest with a little horror. Under Orlov's leaves it's always dusk; at
## night it's darker still. Light is the chapter's mechanic:
##   LAMPS    lanterns and torches round the shack and the castle's green bonfires. Shadow-birds
##            snuff them; USE lights them again.
##   lit_at() is a point in light? Ghosts are only solid in light (chapter7.hit_passes).
##   FIRES    the same API as storm6 (fire / put_out / fires), so souls6's thorn walls work.
## Phones: fog hides everything past ~35 m; at most 8 real lights (mushrooms, ornaments and
## lamp heads are glowing materials, not lights).

var ch  # chapter7.gd
var env: Environment
var moon: DirectionalLight3D
var lamps := {}  # id -> {at, r, on, head, light, col}
var fires := {}  # id -> {root, light, on, size, at}  (storm6's shape)
var glow_spots := {}  # id -> {at, r}: always-lit places with no light of their own (the yard's fire pits)
var lights_used := 0
var max_lights := 8
var phase := "dusk"
var flicker_t := 0.0
var beams: Array = []
var eyes: Array = []  # {node, t, life}
var flash_t := 0.0  # a white-out moment (portals, lightning)
var head_dark: StandardMaterial3D
var fire_mat: StandardMaterial3D
var green_mat: StandardMaterial3D


func _init(chapter) -> void:
	ch = chapter


func build() -> void:
	max_lights = 6 if ch.main.lite else 9
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 4.0
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_normalized = true
	for i in 7:
		env.set_glow_level(i, [0.0, 0.4, 1.0, 0.8, 0.4, 0.0, 0.0][i])
	env.glow_strength = 1.1
	env.glow_hdr_threshold = 0.8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_sky_affect = 1.0
	env.fog_height = 0.6
	env.fog_height_density = 0.08
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	ch.add_child(we)
	ch.env = env
	moon = DirectionalLight3D.new()
	moon.shadow_enabled = not ch.main.lite
	moon.directional_shadow_max_distance = 40.0
	ch.add_child(moon)
	moon.look_at_from_position(Vector3(30, 60, 40), Vector3.ZERO)
	head_dark = StandardMaterial3D.new()
	head_dark.albedo_color = Color(0.2, 0.2, 0.22)
	fire_mat = ch._glow(Color(1.0, 0.62, 0.28), 4.0)
	green_mat = ch._glow(Color(0.45, 1.0, 0.45), 4.0)
	_mushroom_glow()
	_moonbeams()
	_mist()
	set_phase("dusk")


## "dusk" (late afternoon under the leaves), "night" (10pm–4am), "dawn" (back at the Plot).
func set_phase(p: String) -> void:
	phase = p
	match p:
		"dusk":
			env.ambient_light_color = Color(0.5, 0.56, 0.52)
			env.ambient_light_energy = 1.25
			env.fog_light_color = Color(0.26, 0.31, 0.3)
			env.fog_density = 0.022
			env.background_color = Color(0.08, 0.11, 0.1)
			env.adjustment_saturation = 0.8
			moon.light_color = Color(0.9, 0.78, 0.6)
			moon.light_energy = 1.2
		"night":
			# dark, but a storybook dark: toys, paths and walls must still read on a phone
			env.ambient_light_color = Color(0.4, 0.46, 0.7)
			env.ambient_light_energy = 1.1
			env.fog_light_color = Color(0.16, 0.19, 0.28)
			env.fog_density = 0.03
			env.background_color = Color(0.08, 0.1, 0.16)
			env.adjustment_saturation = 0.72
			moon.light_color = Color(0.66, 0.76, 1.0)
			moon.light_energy = 1.1
		"dawn":
			env.ambient_light_color = Color(0.55, 0.6, 0.7)
			env.ambient_light_energy = 0.75
			env.fog_light_color = Color(0.45, 0.5, 0.58)
			env.fog_density = 0.012
			env.background_color = Color(0.45, 0.52, 0.62)
			env.adjustment_saturation = 0.85
			moon.light_color = Color(1.0, 0.85, 0.72)
			moon.light_energy = 0.8
	for b in beams:
		(b as Node3D).visible = p != "dawn"
	if beam_mat:
		beam_mat.set_shader_parameter("strength", 0.15 if p == "night" else 0.1)
		mist_mat.set_shader_parameter("tint", Color(0.42, 0.5, 0.66) if p == "night" else Color(0.5, 0.56, 0.52))


## Glowing mushrooms: one small emissive layer over the scattered mushrooms' spots, as a
## MultiMesh of soft blue-green caps (no lights).
func _mushroom_glow() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.12
	sm.radial_segments = 8
	sm.rings = 3
	mm.mesh = sm
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pts: Array[Vector3] = []
	while pts.size() < 160:
		var p := Vector3(rng.randf_range(-68, 68), 0.16, rng.randf_range(-180, 110))
		if absf(p.x) < 5.0 or (p - ch.Land.SHACK).length() < 16.0:
			continue
		# in little clusters
		for k in 3:
			pts.append(p + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)))
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(1, 0.6, 1) * rng.randf_range(0.7, 1.5)), pts[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = ch._glow(Color(0.35, 0.95, 0.85), 1.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	ch.floors[ch.F].add_child(mi)


## Foggy moonlight: shafts falling through holes in the canopy, lit up by the mist. Each
## shaft is a soft cone of drifting fog (brightest at its core, fading at its edges, near the
## ground and close to the camera), with a pale pool of light where it lands. Low mist banks
## drift between the trees. All glowing materials: no lights, cheap on a phone.
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.62, 0.72, 1.0, 1.0);
uniform float strength = 0.22;
uniform float drift = 0.25;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
varying vec3 wpos;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 3.5);  // soft, feathered sides
	float along = 1.0 - UV.y;  // 1 at the top of the cone, 0 at the ground
	float vert = smoothstep(0.0, 0.45, 1.0 - along) * smoothstep(0.0, 0.3, along);
	vec3 q = wpos * 0.35 + vec3(TIME * drift, -TIME * drift * 0.6, TIME * drift * 0.4);
	float fog = 0.35 + 0.65 * noise(q) * noise(q * 2.1 + 3.0);
	// light falling through mist comes in streaks
	float streak = 0.35 + 0.65 * noise(vec3(UV.x * 26.0, along * 1.5 - TIME * 0.05, 1.7));
	fog *= streak;
	// fade where it meets the ground and anything solid (no hard lines)
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene = -v.z / v.w;
	float soft = clamp((scene + VERTEX.z) / 3.0, 0.0, 1.0);
	float near = smoothstep(1.0, 5.0, -VERTEX.z);  // fade out when you walk into it
	ALBEDO = tint.rgb;
	ALPHA = clamp(edge * vert * fog * soft * near * strength, 0.0, 1.0);
}
"""
const MIST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.55, 0.62, 0.72, 1.0);
uniform float strength = 0.5;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wpos.xz * 0.08 + vec2(TIME * 0.02, TIME * 0.013);
	float n = noise(uv) * 0.6 + noise(uv * 2.7 + 5.0) * 0.4;
	float r = length(UV - 0.5) * 2.0;
	float shape = smoothstep(1.0, 0.3, r);
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;  // phones keep depth from -1 to 1
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float soft = clamp((-v.z / v.w + VERTEX.z) / 2.0, 0.0, 1.0);
	float near = smoothstep(1.5, 6.0, -VERTEX.z);
	ALBEDO = tint.rgb;
	ALPHA = clamp(smoothstep(0.35, 0.85, n) * shape * soft * near * strength, 0.0, 1.0);
}
"""
var beam_mat: ShaderMaterial
var pool_mat: StandardMaterial3D
var mist_mat: ShaderMaterial
var mists: Array = []
const BEAMS := [Vector3(12, 0, -52), Vector3(-12, 0, 44), Vector3(-20, 0, -40), Vector3(26, 0, 60), Vector3(-34, 0, -58),
	Vector3(4, 0, -104), Vector3(-6, 0, 88), Vector3(30, 0, -12), Vector3(0, 0, -163)]


func _moonbeams() -> void:
	var sh := Shader.new()
	sh.code = BEAM_SHADER
	beam_mat = ShaderMaterial.new()
	beam_mat.shader = sh
	pool_mat = StandardMaterial3D.new()
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_mat.disable_fog = true
	pool_mat.albedo_texture = _radial()
	pool_mat.albedo_color = Color(0.5, 0.6, 0.9, 0.35)
	for at in BEAMS:
		var root := Node3D.new()
		root.set_meta("keep", true)
		ch.floors[ch.F].add_child(root)
		root.global_position = at
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 3.0
		cm.height = 26.0
		cm.radial_segments = 16
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		mi.mesh = cm
		mi.material_override = beam_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ghostly", true)
		root.add_child(mi)
		mi.position = Vector3(1.6, 13.0, 0)
		mi.rotation.z = 0.12  # falling at a slight slant, as the moon is low
		var pool := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(7.5, 7.5)
		pool.mesh = pm
		pool.material_override = pool_mat
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.set_meta("ghostly", true)
		root.add_child(pool)
		pool.position = Vector3(0, 0.06, 0)
		beams.append(root)


## Low banks of mist between the trees: big soft sheets of drifting fog at knee to head height.
func _mist() -> void:
	var sh := Shader.new()
	sh.code = MIST_SHADER
	mist_mat = ShaderMaterial.new()
	mist_mat.shader = sh
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var n := 10 if ch.main.lite else 18
	for i in n:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		var size := rng.randf_range(18.0, 30.0)
		pm.size = Vector2(size, size)
		mi.mesh = pm
		mi.material_override = mist_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("keep", true)
		mi.set_meta("ghostly", true)
		ch.floors[ch.F].add_child(mi)
		mi.global_position = Vector3(rng.randf_range(-60, 60), rng.randf_range(0.5, 1.6), rng.randf_range(-175, 105))
		mists.append(mi)


## A soft white-to-clear disc texture, for pools of light.
func _radial() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ---------- lamps ----------

## A lamp on a post (or a fire ring with green=true): lit, it makes the ground round it
## safe from ghosts.
func lamp(id: String, at: Vector3, r := 6.0, green := false, post := true) -> void:
	if post:
		ch._cyl(ch.F, 0.08, 0.11, 2.0, at + Vector3(0, 1.0, 0), ch.land.m("logs"), 6)
	var head := MeshInstance3D.new()
	if green:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.7
		cm.height = 1.4
		cm.radial_segments = 6
		head.mesh = cm
	else:
		var hm := CylinderMesh.new()
		hm.top_radius = 0.14
		hm.bottom_radius = 0.2
		hm.height = 0.42
		hm.radial_segments = 6
		head.mesh = hm
	head.set_meta("keep", true)
	if post:
		head.set_meta("ghostly", true)  # overhead, on its post: nothing to walk into
	else:
		ch.land.block(Vector3(1.8, 1.2, 1.8), at + Vector3(0, 0.6, 0))  # a fire ring blocks the way
	ch.floors[ch.F].add_child(head)
	head.global_position = at + (Vector3(0, 2.2, 0) if post else Vector3(0, 0.9, 0))
	lamps[id] = {"at": at, "r": r, "on": false, "head": head, "light": null, "col": Color(0.5, 1.0, 0.5) if green else Color(1.0, 0.66, 0.35), "green": green}
	head.material_override = head_dark


func relight(id: String) -> void:
	var l: Dictionary = lamps[id]
	if l["on"]:
		return
	l["on"] = true
	(l["head"] as MeshInstance3D).material_override = green_mat if l["green"] else fire_mat
	if lights_used < max_lights:
		lights_used += 1
		var ol := OmniLight3D.new()
		ol.light_color = l["col"]
		ol.light_energy = 1.8
		ol.omni_range = l["r"] + 2.0
		ol.shadow_enabled = false
		ch.floors[ch.F].add_child(ol)
		ol.global_position = (l["head"] as Node3D).global_position + Vector3(0, 0.3, 0)
		l["light"] = ol
	FX.burst((l["head"] as Node3D).global_position, "fire")


func snuff(id: String) -> void:
	var l: Dictionary = lamps[id]
	if not l["on"]:
		return
	l["on"] = false
	(l["head"] as MeshInstance3D).material_override = head_dark
	FX.puff((l["head"] as Node3D).global_position + Vector3(0, 0.3, 0), Color(0.3, 0.3, 0.32), 10, 0.05)
	if l["light"] != null:
		(l["light"] as Node).queue_free()
		l["light"] = null
		lights_used -= 1


func is_lit(id: String) -> bool:
	return lamps.has(id) and lamps[id]["on"]


func lit_count(prefix: String) -> int:
	var n := 0
	for id in lamps:
		if (id as String).begins_with(prefix) and lamps[id]["on"]:
			n += 1
	return n


## Is this point in light? Lit lamps, fires, a light-bearer toy (Smanbow's horn, Fizz's
## star, Dragon's breath), or a moment of white-out.
func lit_at(p: Vector3) -> bool:
	if flash_t > 0.0 or phase == "dawn":
		return true
	for id in lamps:
		var l: Dictionary = lamps[id]
		if l["on"] and Vector2(p.x - l["at"].x, p.z - l["at"].z).length() < l["r"]:
			return true
	for id in fires:
		if fires[id]["on"] and (p - fires[id]["at"]).length() < fires[id]["size"] * 3.0:
			return true
	for id in glow_spots:
		if Vector2(p.x - glow_spots[id]["at"].x, p.z - glow_spots[id]["at"].z).length() < glow_spots[id]["r"]:
			return true
	for t in ch.main.toys:
		if is_instance_valid(t) and t.visible and t.has_meta("glows") and not t.is_down() and (t.global_position - p).length() < 6.0:
			return true
	return false


## A place that is always lit (a glowing fire pit): ghosts are solid there.
func glow_spot(id: String, at: Vector3, r: float) -> void:
	glow_spots[id] = {"at": at, "r": r}


# ---------- fires (storm6's API, for souls6's thorn walls and the castle) ----------

func fire(id: String, at: Vector3, size := 2.0, _smoke := true) -> void:
	if fires.has(id):
		fires[id]["root"].show()
		fires[id]["on"] = true
		return
	var root := Node3D.new()
	root.set_meta("keep", true)
	ch.floors[ch.F].add_child(root)
	root.global_position = at
	for k in maxi(2, int(size * 1.2)):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(size * 0.6, size)
		q.center_offset = Vector3(0, size * 0.5, 0)
		mi.mesh = q
		var fm := fire_mat.duplicate() as StandardMaterial3D
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mi.material_override = fm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.position = Vector3(randf_range(-0.3, 0.3) * size, 0, randf_range(-0.3, 0.3) * size)
	var light: OmniLight3D = null
	if lights_used < max_lights:
		lights_used += 1
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.22)
		light.light_energy = 1.4
		light.omni_range = 5.0 + size * 2.0
		root.add_child(light)
		light.position = Vector3(0, size * 0.8, 0)
	fires[id] = {"root": root, "light": light, "on": true, "size": size, "at": at}


func put_out(id: String) -> void:
	if not fires.has(id) or not fires[id]["on"]:
		return
	fires[id]["on"] = false
	(fires[id]["root"] as Node3D).hide()
	if fires[id]["light"] != null:
		(fires[id]["light"] as Node).queue_free()
		fires[id]["light"] = null
		lights_used -= 1


# ---------- scares ----------

## A pair of glowing eyes at the edge of the light: they blink, then they're gone.
func eyes_at(at: Vector3, col := Color(1.0, 0.85, 0.3), life := 3.0) -> void:
	var root := Node3D.new()
	ch.floors[ch.F].add_child(root)
	root.global_position = at + Vector3(0, 1.3, 0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		root.look_at(cam.global_position * Vector3(1, 0, 1) + Vector3(0, root.global_position.y, 0), Vector3.UP)
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.07
		e.mesh = sm
		e.material_override = ch._glow(col, 5.0)
		root.add_child(e)
		e.position = Vector3(side * 0.12, 0, 0)
	eyes.append({"node": root, "t": 0.0, "life": life})


func _process(delta: float) -> void:
	flash_t = maxf(flash_t - delta, 0.0)
	flicker_t += delta
	for id in lamps:
		var l: Dictionary = lamps[id]
		if l["on"] and l["light"] != null:
			(l["light"] as OmniLight3D).light_energy = 1.8 * (0.85 + 0.15 * sin(flicker_t * 9.0 + l["at"].x) * sin(flicker_t * 5.3))
	for i in range(eyes.size() - 1, -1, -1):
		var e: Dictionary = eyes[i]
		e["t"] += delta
		var n: Node3D = e["node"]
		# a blink a second in
		n.visible = not (e["t"] > 1.0 and e["t"] < 1.12)
		if e["t"] > e["life"]:
			n.queue_free()
			eyes.remove_at(i)
