extends RefCounted
## The way into the bank. First the old powder railway, forgotten under Minnashore: soot-black brick vaults on stone ribs, iron gates
## across the store rooms, moonlight down a street drain. Then the passage the bank dug to meet it: green glazed tile and hoops of light.
## Everything you can bump into is the shape you see.

const F := "tunnel"
const HALL := 6.85   # the chamber's half width
const SPRING := 3.1  # where its vault starts
const CROWN := 6.0
const RIB_Z := [-26.0, -22.0, -18.0, -14.0, -10.0, -6.0]

const TILE := """
shader_type spatial;
render_mode cull_disabled;
//SCREEN
void fragment() {  // glazed bricks, 30 x 10 cm: UV is metres along and metres up
	float row = floor(UV.y / 0.10);
	vec2 q = vec2(UV.x / 0.30 + 0.5 * mod(row, 2.0), UV.y / 0.10);
	vec2 id = floor(q);
	vec2 e = (0.5 - abs(fract(q) - 0.5)) * vec2(0.30, 0.10);
	float px = length(fwidth(UV));
	float near = clamp(1.3 - px * 45.0, 0.0, 1.0);
	float joint = (1.0 - smoothstep(0.003, 0.006, min(e.x, e.y))) * near;
	float r = fract(sin(dot(id, vec2(12.99, 78.23))) * 4375.5);
	vec3 c = UV.y < 1.95 ? mix(vec3(0.012, 0.062, 0.040), vec3(0.030, 0.115, 0.070), r * near + 0.5 * (1.0 - near)) : mix(vec3(0.50, 0.46, 0.36), vec3(0.62, 0.58, 0.47), r);
	if (UV.y > 1.80 && UV.y < 1.90) { c = vec3(0.42, 0.25, 0.07); }
	c = mix(c, vec3(0.05, 0.05, 0.045), joint);
	vec2 b = (1.0 - smoothstep(vec2(0.004), vec2(0.016), e)) * sign(fract(q) - 0.5) * near;
	NORMAL = normalize(NORMAL + 0.35 * (TANGENT * (b.x + (r - 0.5) * 0.10) + BINORMAL * (b.y + (fract(r * 7.0) - 0.5) * 0.10)));
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = OUT(c);
	ROUGHNESS = mix(0.16, 0.8, joint);
	SPECULAR = 0.6;
	EMISSION = GLOW(c, vec3(0.5, 0.42, 0.28) * (0.02 + 0.28 * edge) * (1.0 - joint));
}
"""

const BEAM := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {  // moonlight with dust turning in it
	float side = pow(abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float dust = texture(grain, at.xy * vec2(0.5, 0.22) + vec2(TIME * 0.012, TIME * 0.02)).g;
	float fall = smoothstep(0.0, 0.25, at.y) * (0.35 + 0.65 * smoothstep(0.0, 6.0, at.y));
	ALBEDO = vec3(0.34, 0.46, 0.85) * side * fall * (0.35 + 1.0 * dust) * 0.36;
}
"""

var m  # mission.gd


func _init(mission) -> void:
	m = mission


func build() -> void:
	_floor()
	_chamber()
	_old_line()
	_new_passage()
	_things()
	_for_the_map()


# ---------- shapes ----------

## The outline of a narrow tunnel, from the left foot over the top to the right foot, grown outwards by `out`.
func _narrow(out := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-2.35 - out, 0), Vector2(-2.35 - out, 0.95)])
	for i in 19:
		var a := PI * i / 18.0
		p.append(Vector2(-(2.35 + out) * cos(a), 1.9 + (1.44 + out) * sin(a)))
	p.append(Vector2(2.35 + out, 0.95))
	p.append(Vector2(2.35 + out, 0))
	return p


func _vault(out := 0.0, feet := false) -> PackedVector2Array:
	var p := PackedVector2Array()
	if feet:
		p.append(Vector2(-HALL - out, 0))
	for i in 21:
		var a := PI * i / 20.0
		p.append(Vector2(-(HALL + out) * cos(a), SPRING + (CROWN - SPRING + out) * sin(a)))
	if feet:
		p.append(Vector2(HALL + out, 0))
	return p


func _arch(out := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-1.3 - out, 0)])
	for i in 13:
		var a := PI * i / 12.0
		p.append(Vector2(-(1.3 + out) * cos(a), 1.45 + (1.3 + out) * sin(a)))
	p.append(Vector2(1.3 + out, 0))
	return p


func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _quad(st: SurfaceTool, xf: Transform3D, p: Array, uv: Array) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(xf * (p[i] as Vector3))


## A skin between curve a at depth za and curve b at depth zb.
func _skin(st: SurfaceTool, xf: Transform3D, a: PackedVector2Array, za: float, b: PackedVector2Array, zb: float) -> void:
	var s := 0.0
	var w := absf(zb - za) + a[a.size() / 2].distance_to(b[b.size() / 2])
	for i in a.size() - 1:
		var s2 := s + b[i].distance_to(b[i + 1])
		_quad(st, xf, [Vector3(a[i].x, a[i].y, za), Vector3(b[i].x, b[i].y, zb), Vector3(b[i + 1].x, b[i + 1].y, zb), Vector3(a[i + 1].x, a[i + 1].y, za)],
			[Vector2(za, s), Vector2(za + w, s), Vector2(za + w, s2), Vector2(za, s2)])
		s = s2


## A wall of half width hw standing at depth z, as high as top(x), with an opening: hole(x) is how high it is.
func _holed(st: SurfaceTool, xf: Transform3D, hw: float, half_hole: float, hole: Callable, top: Callable, z := 0.0) -> void:
	var xs: Array = []
	for i in 7:
		xs.append([lerpf(-hw, -half_hole, i / 6.0), 0.0])
	for i in 25:
		var x: float = -half_hole * cos(PI * i / 24.0)
		xs.append([x, hole.call(x)])
	for i in 7:
		xs.append([lerpf(half_hole, hw, i / 6.0), 0.0])
	for i in xs.size() - 1:
		var x0: float = xs[i][0]
		var x1: float = xs[i + 1][0]
		if x1 - x0 < 0.001:
			continue
		var t0: float = top.call(x0)
		var t1: float = top.call(x1)
		_quad(st, xf, [Vector3(x0, xs[i][1], z), Vector3(x1, xs[i + 1][1], z), Vector3(x1, t1, z), Vector3(x0, t0, z)],
			[Vector2(x0, xs[i][1]), Vector2(x1, xs[i + 1][1]), Vector2(x1, t1), Vector2(x0, t0)])


## A band of cut stone round an opening: `wide` across its face, standing `proud` of the wall on the -Z side.
func _band(st: SurfaceTool, xf: Transform3D, inner: PackedVector2Array, outer: PackedVector2Array, z0: float, z1: float) -> void:
	_skin(st, xf, inner, z0, inner, z1)
	_skin(st, xf, outer, z0, inner, z0)
	_skin(st, xf, inner, z1, outer, z1)


func _done(st: SurfaceTool, mat: Material, solid := true) -> MeshInstance3D:
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	m.floors[F].add_child(mi)
	mi.global_position = m.ORIGIN[F]
	if solid:
		var sb := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var sh: ConcavePolygonShape3D = mi.mesh.create_trimesh_shape()
		sh.backface_collision = true
		c.shape = sh
		sb.add_child(c)
		m.floors[F].add_child(sb)
		sb.global_position = m.ORIGIN[F]
	return mi


func _stuff(kind: String, tint: Color, metres: float, rough := 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = load("res://assets/mat/512/%s_a.jpg" % kind)
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/mat/512/%s_n.jpg" % kind)
	mat.normal_scale = 1.1
	mat.roughness = rough
	mat.uv1_scale = Vector3.ONE / metres
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _shader(code: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code.replace("//SCREEN", Bank.SCREEN)
	return mat


# ---------- the parts ----------

## The minimap and its route only understand boxes: the same walls as plain ones, which nothing bumps into.
func _for_the_map() -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 0
	sb.collision_mask = 0
	m.floors[F].add_child(sb)
	sb.global_position = m.ORIGIN[F]
	for side in [-1.0, 1.0]:
		for w in [[HALL + 0.25, 0.5, -16.0, 20.0], [2.6, 0.5, -30.2, 8.4], [2.6, 0.5, 3.6, 19.0], [4.75, 4.6, -26.25, 0.5], [4.75, 4.6, -5.75, 0.5]]:
			var c := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(w[1], 3.0, w[3])
			c.shape = b
			c.position = Vector3(side * w[0], 1.5, w[2])
			sb.add_child(c)



func _floor() -> void:
	m._box(F, Vector3(18, 1, 20.4), Vector3(0, -0.5, -16), Perf.surface("cobble", Color(0.34, 0.31, 0.29), 0.8))
	m._box(F, Vector3(6, 1, 8.2), Vector3(0, -0.5, -30.2), Perf.surface("cobble", Color(0.34, 0.31, 0.29), 0.8))
	m._box(F, Vector3(5.2, 1, 19), Vector3(0, -0.5, 3.6), Bank.room(0, Color(0.60, 0.56, 0.48), Color(0.34, 0.42, 0.36)))
	for x in [-1.9, 1.9]:
		m._box(F, Vector3(0.05, 0.012, 19), Vector3(x, 0.004, 3.6), m._mat(Color(0.75, 0.55, 0.22), 0.35, 0.8), false)
	var line: Array[Transform3D] = []
	for i in 7:
		line.append(Transform3D(Basis(), Vector3(0, -0.03, -32.0 + i * 4.0)))
	Perf.plant(m.floors[F], Bank.mesh("track"), line, Bank.material(), m.ORIGIN[F])


func _chamber() -> void:
	var brick := _stuff("bricks", Color(0.66, 0.56, 0.50), 2.0)
	var dark := _stuff("bricks", Color(0.30, 0.25, 0.23), 2.0)
	var stone := _stuff("ashlar", Color(0.74, 0.69, 0.62), 2.6)
	var here := Transform3D(Basis(), Vector3.ZERO)
	var walls := _st()
	var ribs := _st()
	var stores := _st()
	_skin(walls, here, _vault(), RIB_Z[0], _vault(), RIB_Z[-1])
	var niche_h := func(x: float) -> float: return 1.45 + 1.3 * sqrt(maxf(0.0, 1.0 - pow(x / 1.3, 2.0)))
	var flat := func(_x: float) -> float: return SPRING
	for side in [-1.0, 1.0]:
		for i in 5:
			# local -Z looks into the chamber
			var xf := Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * HALL, 0, RIB_Z[i] + 2.0))
			_holed(walls, xf, 2.0, 1.3, niche_h, flat)
			_band(ribs, xf, _arch(), _arch(0.30), -0.07, 0.12)
			_skin(stores, xf, _arch(), 0.0, _arch(), 1.5)
			_holed(stores, xf, 1.3, 0.01, func(_x: float) -> float: return 0.0, niche_h, 1.5)
			m._put(F, "gate", xf.origin + xf.basis * Vector3(0, 0, 0.08), side * PI / 2.0, 1.0, 0.0)
			m._solid(F, Vector3(0.2, 2.8, 2.7), xf.origin + Vector3(side * 0.08, 1.4, 0))
	for z in RIB_Z:
		var half := 0.30
		_band(ribs, here, _vault(-0.28, true), _vault(0.02, true), z - half, z + half)
		for side in [-1.0, 1.0]:  # the pier each rib stands on
			m._solid(F, Vector3(0.3, 3.4, 0.6), Vector3(side * (HALL - 0.13), 1.7, z))
			m._box(F, Vector3(0.46, 0.5, 0.78), Vector3(side * (HALL - 0.17), 0.25, z), Perf.surface("ashlar", Color(0.58, 0.54, 0.48), 0.9), false)
			m._box(F, Vector3(0.44, 0.16, 0.74), Vector3(side * (HALL - 0.16), SPRING - 0.1, z), Perf.surface("ashlar", Color(0.58, 0.54, 0.48), 0.9), false)
	# the two ends, each with a tunnel mouth in it
	var mouth := func(x: float) -> float: return 1.9 + 1.44 * sqrt(maxf(0.0, 1.0 - pow(x / 2.35, 2.0)))
	var roof := func(x: float) -> float: return SPRING + (CROWN - SPRING) * sqrt(maxf(0.0, 1.0 - pow(x / HALL, 2.0)))
	for e in [[-26.0, PI], [-6.0, 0.0]]:
		var xf := Transform3D(Basis(Vector3.UP, e[1]), Vector3(0, 0, e[0]))
		_holed(walls, xf, HALL, 2.35, mouth, roof)
		_band(ribs, xf, _narrow(), _narrow(0.42), -0.16, 0.10)
	_done(walls, brick)
	_done(ribs, stone, false)
	_done(stores, dark, false)


func _old_line() -> void:
	var brick := _stuff("bricks", Color(0.60, 0.50, 0.45), 2.0)
	var stone := _stuff("ashlar", Color(0.74, 0.69, 0.62), 2.6)
	var here := Transform3D(Basis(), Vector3.ZERO)
	var walls := _st()
	var ribs := _st()
	_skin(walls, here, _narrow(), -34.0, _narrow(), -26.0)
	_holed(walls, here, 2.35, 0.01, func(_x: float) -> float: return 0.0, func(x: float) -> float: return 1.9 + 1.44 * sqrt(maxf(0.0, 1.0 - pow(x / 2.35, 2.0))), -34.0)
	for z in [-33.7, -30.0]:
		_band(ribs, here, _narrow(-0.16), _narrow(0.01), z - 0.22, z + 0.22)
	_done(walls, brick)
	_done(ribs, stone, false)
	# the ladder down from the alley, and the night sky at the top of it
	var iron: Material = m._mat(Color(0.20, 0.17, 0.15), 0.6, 0.6)
	for x in [-0.24, 0.24]:
		m._box(F, Vector3(0.05, 3.3, 0.05), Vector3(1.55 + x, 1.65, -33.3), iron, false)
	for i in 10:
		m._box(F, Vector3(0.5, 0.035, 0.035), Vector3(1.55, 0.25 + i * 0.32, -33.3), iron, false)
	m._put(F, "grate", Vector3(1.5, 3.0, -32.9), 0.0, 0.8, 0.0)


func _new_passage() -> void:
	var here := Transform3D(Basis(), Vector3.ZERO)
	var st := _st()
	# the curve is measured from the left foot; the glaze wants metres up from whichever foot is nearer
	var p := _narrow()
	var total := 0.0
	for i in p.size() - 1:
		total += p[i].distance_to(p[i + 1])
	var s := 0.0
	for i in p.size() - 1:
		var s2 := s + p[i].distance_to(p[i + 1])
		var u0 := minf(s, total - s)
		var u1 := minf(s2, total - s2)
		_quad(st, here, [Vector3(p[i].x, p[i].y, -6), Vector3(p[i].x, p[i].y, 13.16), Vector3(p[i + 1].x, p[i + 1].y, 13.16), Vector3(p[i + 1].x, p[i + 1].y, -6)],
			[Vector2(0, u0), Vector2(19.16, u0), Vector2(19.16, u1), Vector2(0, u1)])
		s = s2
	_done(st, _shader(TILE))
	# what's left of the hall's square doorway round the arch
	var face := _st()
	_holed(face, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 13.16)), 2.6, 2.35, func(x: float) -> float: return 1.9 + 1.44 * sqrt(maxf(0.0, 1.0 - pow(x / 2.35, 2.0))), func(_x: float) -> float: return 3.45)
	_done(face, _stuff("ashlar", Color(0.80, 0.76, 0.68), 2.6), false)
	for i in 6:
		m._put(F, "hoop", Vector3(0, 0, -5.55 + i * 3.7), 0.0, 1.0, 0.0)
	for side in [-1.0, 1.0]:
		m._put(F, "crest", Vector3(0, 3.62, -6.0 if side < 0.0 else 13.2), 0.0 if side < 0.0 else PI, 1.15, 0.0)


func _things() -> void:
	# lanterns on the ribs; only some of them still work hard enough to light anything
	for z in RIB_Z:
		for side in [-1.0, 1.0]:
			m._put(F, "cagelamp", Vector3(side * (HALL - 0.29), 2.55, z), side * PI / 2.0, 1.5, 0.0)
	for z in [-22.0, -10.0]:
		for side in [-1.0, 1.0]:
			m.floor_lights[F].append(m._light(F, Vector3(side * 5.4, 2.9, z), Color(1.0, 0.66, 0.34), 2.3, 9.0))
	m._put(F, "cagelamp", Vector3(-2.18, 2.0, -30.0), -PI / 2.0, 1.3, 0.0)
	m.floor_lights[F].append(m._light(F, Vector3(-1.3, 2.3, -30.0), Color(1.0, 0.66, 0.34), 1.7, 7.0))
	for z in [-3.7, 1.85, 7.4, 11.1]:
		m.floor_lights[F].append(m._light(F, Vector3(0, 2.6, z), Color(1.0, 0.90, 0.70), 1.3, 6.5))
	# moonlight through the drain in the street above
	m._put(F, "grate", Vector3(0, 5.86, -16.0), 0.0, 1.0, 0.0)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.62
	cone.bottom_radius = 1.5
	cone.height = 5.8
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = _shader(BEAM)
	beam.material_override.set_shader_parameter("grain", load("res://assets/mat/512/concrete_a.jpg"))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.set_meta("keep", true)
	m.floors[F].add_child(beam)
	beam.global_position = m.ORIGIN[F] + Vector3(0, 2.9, -16.0)
	m._light(F, Vector3(0, 1.3, -16.0), Color(0.45, 0.58, 1.0), 1.5, 5.5)
	# what the railway left behind, in stacks with room to fight between them
	m._put(F, "buffer", Vector3(0, 0, -33.35), PI, 0.85)
	m._put(F, "cart", Vector3(0, 0.1, -20.2), 0.0)
	m._put(F, "cart", Vector3(5.2, 0.0, -9.2), 1.35)
	m._put(F, "crate", Vector3(-4.7, 0, -21.6), 0.25)
	m._put(F, "crate", Vector3(-5.6, 0, -20.9), -0.1)
	m._put(F, "crate", Vector3(-5.1, 0.81, -21.3), 0.5)
	m._put(F, "crate_long", Vector3(-4.3, 0, -20.6), 1.2)
	m._put(F, "crate", Vector3(4.5, 0, -15.0), -0.2)
	m._put(F, "crate_long", Vector3(4.6, 0.81, -15.0), 0.3)
	m._put(F, "crate", Vector3(5.5, 0, -14.6), 0.1)
	for q in [Vector3(5.9, 0, -23.9), Vector3(5.25, 0, -24.1), Vector3(5.7, 0, -23.2), Vector3(-5.9, 0, -11.9), Vector3(-5.2, 0, -11.5), Vector3(-5.8, 0, -11.1)]:
		m._put(F, "drum", q, q.x * 3.1 + q.z)
	m._put(F, "powderdrum", Vector3(-4.6, 0, -12.1), 0.8)
	m._put(F, "spill", Vector3(-4.0, 0, -12.6), 0.3, 1.0, 0.0)
	m._put(F, "crate_long", Vector3(-3.0, 0, -14.0), -0.5)
	m._put(F, "crate", Vector3(2.9, 0, -9.0), 0.2)
	# the store rooms behind the gates, packed and locked
	var full := [["crate", "crate", "drum"], ["powderdrum", "drum", "drum"], ["crate_long", "crate", "crate"], ["drum", "powderdrum", "crate"], ["crate", "crate_long", "drum"]]
	for side in [-1.0, 1.0]:
		for i in 5:
			var ids: Array = full[(i + (2 if side > 0.0 else 0)) % 5]
			for k in 3:
				var at := Vector3(side * (HALL + 0.75), 0, RIB_Z[i] + 2.0 + (k - 1) * 0.84)
				m._put(F, ids[k], at, side * PI / 2.0 + (k - 1) * 0.12, 0.92, 0.0)
				if ids[k] == "crate" and k != 1:
					m._put(F, "crate", at + Vector3(0, 0.75, 0), side * PI / 2.0 - 0.1, 0.8, 0.0)
	# pipes along both walls of the new passage, in every bay
	for side in [-1.0, 1.0]:
		for i in 2:
			m._put(F, "pipes", Vector3(side * 6.80, 2.95, -24.0 + i * 16.0), side * PI / 2.0, 0.85, 0.0)
