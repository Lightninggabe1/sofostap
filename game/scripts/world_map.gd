extends Node3D
## The Magical World as a toy diorama on the war table in Moonlit Palace.
## Felt sea, stitched felt islands, one little landmark per kingdom.
## Drag to move, pinch or wheel to zoom, twist or right-drag to turn, tap a kingdom to read about it.
## Geography lives in world_data.gd; this file only draws it and handles input.

const Data := preload("res://scripts/world_data.gd")

const PITCH := 0.96  # ~55 degrees down
const FOV := 35.0
const GROUND := 0.6  # land top height
const STRATTLE_Y := 3.0
const CREAM := Color(0.96, 0.92, 0.8)

var main
var D = Data  # the geography script; the Moonlit map swaps in moonlit_data.gd
var places := {}  # id -> info dictionary shown on the card (D.KINGDOMS by default)
var back_level := ""  # a BACK button travels here when set
var selected := ""
var alliances := false
var cam: Camera3D
var ui  # MapUI
var kingdoms := {}  # id -> {node, land, props, glow, label, lift}
var shapes := {}  # id -> Array of smoothed PackedVector2Array (map units), for picking
var centres := {}  # id -> Vector2 (map units)
var lanes: MeshInstance3D
var strattle_node: Node3D

# camera: current values ease towards the wanted ones
var target := Vector3.ZERO
var want_target := Vector3.ZERO
var min_d := 18.0
var max_d := 170.0
var focus := "moonlit"  # the intro glides here
var focus_d := 34.0
var dist := 170.0
var want_dist := 170.0
var yaw := 0.0
var want_yaw := 0.0
var intro_t := 0.0

# touch: fingers tracked by position (browsers renumber them), our own ids
var fingers := {}  # id -> Vector2
var prev := {}  # id -> Vector2 at the last gesture step
var _next_id := 0
var tap_start := Vector2.ZERO
var tap_ms := 0
var tap_ok := false
var mouse_tap := false

var felt: ImageTexture
var m_land: StandardMaterial3D
var m_land_dim: StandardMaterial3D
var m_prop: StandardMaterial3D
var m_prop_dim: StandardMaterial3D
var m_glow: StandardMaterial3D
var m_glow_dim: StandardMaterial3D
var m_sel: StandardMaterial3D
var m_side := {}
var m_line: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var felt_lo := 0.86  # felt texture contrast: darkest fibre brightness
var key_energy := 1.15
var sea_ring := 1.0  # the pale foam line offshore
var sea_cols := [Color(0.07, 0.17, 0.36), Color(0.24, 0.48, 0.66)]  # deep, shallow


# ---------- mesh building ----------

## Collects triangles with vertex colours; becomes one ArrayMesh (one draw call).
class Acc:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ao := false  # darken the bottoms of shapes (fake contact shadow)

	## A triangle facing `want` (Godot draws clockwise faces as the front).
	func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, want: Vector3) -> void:
		var nr := (b - a).cross(d - a)
		if nr.dot(want) > 0.0:
			var t := b
			b = d
			d = t
		var nn := want.normalized()
		v.append_array([a, b, d])
		n.append_array([nn, nn, nn])
		c.append_array([col, col, col])

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, want: Vector3) -> void:
		tri(a, b, d, col, want)
		tri(a, d, e, col, want)

	func prim(mesh: PrimitiveMesh, xf: Transform3D, col: Color) -> void:
		var arr := mesh.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix = arr[Mesh.ARRAY_INDEX]
		var nb := xf.basis.inverse().transposed()
		if ix == null or (ix as PackedInt32Array).is_empty():
			ix = PackedInt32Array(range(vs.size()))
		var lo := INF
		var hi := -INF
		if ao:
			for q in vs:
				lo = minf(lo, q.y)
				hi = maxf(hi, q.y)
		for i in ix:
			v.append(xf * vs[i])
			n.append((nb * ns[i]).normalized())
			if ao and hi - lo > 0.001:
				c.append(col * lerpf(0.6, 1.0, clampf((vs[i].y - lo) / (hi - lo) * 2.0, 0.0, 1.0)))
			else:
				c.append(col)

	func build() -> ArrayMesh:
		var am := ArrayMesh.new()
		if v.is_empty():
			return am
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am


func build() -> void:
	places = D.KINGDOMS
	_rng.seed = 2832  # same torn coasts every time
	_make_materials()
	_build_light()
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.5
	cam.far = 600.0
	add_child(cam)
	cam.make_current()
	_build_shapes()
	_build_table()
	_build_sea()
	for id in D.KINGDOMS:
		_build_kingdom(id)
	_build_decor()
	_build_labels()
	lanes = MeshInstance3D.new()
	lanes.material_override = m_line
	add_child(lanes)
	ui = MapUI.new()
	ui.map = self
	var layer := CanvasLayer.new()
	layer.layer = 0  # under the HUD's menu
	add_child(layer)
	layer.add_child(ui)
	_cam_update(1.0)


## Called once the loading cover is gone: glide from the whole world down to Moonlit.
func start() -> void:
	intro_t = 0.0


## Draws every look once behind the loading cover so phones don't stutter later.
func warm_up() -> void:
	select(focus)
	await get_tree().process_frame
	alliances = true
	_apply_looks()
	await get_tree().process_frame
	alliances = false
	select("")
	await get_tree().process_frame


func _make_materials() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var g := felt_lo + _rng.randf() * (1.0 - felt_lo)
			if _rng.randf() < 0.04:
				g -= 0.08  # odd darker fibre
			img.set_pixel(x, y, Color(g, g, g))
	img.generate_mipmaps()
	felt = ImageTexture.create_from_image(img)
	m_land = _felt_mat(Color.WHITE)
	m_land_dim = _felt_mat(Color(0.5, 0.5, 0.56))
	m_prop = _felt_mat(Color.WHITE)
	m_prop.uv1_scale = Vector3(2, 2, 2)
	m_prop_dim = _felt_mat(Color(0.5, 0.5, 0.56))
	m_prop_dim.uv1_scale = Vector3(2, 2, 2)
	m_glow = _flat_mat(Color.WHITE)
	m_glow_dim = _flat_mat(Color(0.55, 0.55, 0.6))
	m_sel = StandardMaterial3D.new()
	m_sel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_sel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_sel.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_sel.albedo_color = Color(0.3, 0.24, 0.08, 1.0)
	for side in D.SIDES:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(D.SIDES[side]["col"], 0.68)
		m_side[side] = m
	m_line = _flat_mat(Color.WHITE)
	m_line.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _felt_mat(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.albedo_texture = felt
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.7, 0.7, 0.7)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _flat_mat(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	return m


func _build_light() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.035, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.56, 0.5)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true  # the table's far edge melts into the dark room
	env.fog_light_color = Color(0.045, 0.035, 0.03)
	env.fog_density = 0.0025
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.9, 0.75)
	key.light_energy = key_energy
	key.rotation_degrees = Vector3(-52, -35, 0)  # warm lamp from the top-left
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.55, 0.65, 1.0)
	fill.light_energy = 0.3
	fill.rotation_degrees = Vector3(-30, 150, 0)
	add_child(fill)


# ---------- shapes ----------

func _build_shapes() -> void:
	# points used by two kingdoms are borders: they stay put so neighbours still fit
	var count := {}
	for id in D.KINGDOMS:
		for p in D.polygons(id):
			for q in p:
				var key := Vector2i(roundi(q.x * 100), roundi(q.y * 100))
				count[key] = count.get(key, 0) + 1
	for id in D.KINGDOMS:
		var list := []
		var is_islet := false
		var raw_list: Array = D.polygons(id)
		var n_lands: int = D.LANDS.get(id, []).size()
		for i in raw_list.size():
			var raw: PackedVector2Array = raw_list[i]
			is_islet = i >= n_lands
			var shared := []
			for q in raw:
				shared.append(count.get(Vector2i(roundi(q.x * 100), roundi(q.y * 100)), 0) > 1)
			var r := [raw, shared]
			for pass_i in 2:
				r = _chaikin(r[0], r[1])
			var pts: PackedVector2Array = r[0]
			var sh: Array = r[1]
			var amp := 0.08 if is_islet else 0.2
			for k in pts.size():
				if not sh[k]:
					pts[k] += Vector2(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp))
			if _area(pts) < 0.0:
				pts.reverse()
			list.append(pts)
		shapes[id] = list
		var big: PackedVector2Array = list[0]
		var sum := Vector2.ZERO
		for q in big:
			sum += q
		centres[id] = sum / big.size()
	centres["moonlit"] = Vector2(130.8, 97.5)


## One pass of corner cutting; border points (shared) are kept exactly.
func _chaikin(p: PackedVector2Array, shared: Array) -> Array:
	var out := PackedVector2Array()
	var osh := []
	var n := p.size()
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		var sa: bool = shared[i]
		var sb: bool = shared[(i + 1) % n]
		if sa:
			out.append(a)
			osh.append(true)
		if sa and sb:
			continue
		if not sa:
			out.append(a.lerp(b, 0.25))
			osh.append(false)
		if not sb:
			out.append(a.lerp(b, 0.75))
			osh.append(false)
	return [out, osh]


func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


## Moves each point inward by d (polygon must have positive area).
func _inset(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var a := p[(i - 1 + n) % n]
		var b := p[i]
		var c := p[(i + 1) % n]
		var n1 := _out_normal(a, b)
		var n2 := _out_normal(b, c)
		var m := (n1 + n2)
		m = n1 if m.length() < 0.01 else m.normalized()
		out.append(b - m * d / maxf(m.dot(n1), 0.5))
	return out


func _out_normal(a: Vector2, b: Vector2) -> Vector2:
	var e := (b - a).normalized()
	return Vector2(e.y, -e.x)


func _w(p: Vector2, y: float) -> Vector3:
	return D.to_world(p, y)


## A felt slab: flat top, a soft bevelled lip, and sides that go down below the sea.
func _extrude(acc: Acc, poly: PackedVector2Array, h: float, col: Color, bottom := -0.4) -> PackedVector2Array:
	var top_col := col
	var lip_col := col.darkened(0.12)
	var side_col := col.darkened(0.42)
	var inner := _inset(poly, 0.25)
	var tris := Geometry2D.triangulate_polygon(inner)
	if tris.is_empty():
		inner = poly
		tris = Geometry2D.triangulate_polygon(poly)
	for i in range(0, tris.size(), 3):
		acc.tri(_w(inner[tris[i]], h), _w(inner[tris[i + 1]], h), _w(inner[tris[i + 2]], h), top_col, Vector3.UP)
	var lip := h - 0.18
	var n := poly.size()
	for i in n:
		var j := (i + 1) % n
		var o := _out_normal(poly[i], poly[j])
		acc.quad(_w(poly[i], lip), _w(poly[j], lip), _w(inner[j], h), _w(inner[i], h), lip_col, Vector3(o.x, 1.2, o.y))
		acc.quad(_w(poly[i], bottom), _w(poly[j], bottom), _w(poly[j], lip), _w(poly[i], lip), side_col, Vector3(o.x, 0, o.y))
	return inner


## Cream running stitch along a ring.
func _stitch(acc: Acc, ring: PackedVector2Array, y: float, inset := 0.22) -> void:
	var r := _inset(ring, inset)
	var n := r.size()
	var carry := 0.0
	for i in n:
		var a := r[i]
		var b := r[(i + 1) % n]
		var seg := a.distance_to(b)
		if seg < 0.001:
			continue
		var dir := (b - a) / seg
		var side := Vector2(-dir.y, dir.x) * 0.05
		var t := carry
		while t < seg:
			var t2 := minf(t + 0.42, seg)
			var p0 := a + dir * t
			var p1 := a + dir * t2
			acc.quad(_w(p0 - side, y), _w(p1 - side, y), _w(p1 + side, y), _w(p0 + side, y), CREAM, Vector3.UP)
			t += 0.85
		carry = t - seg


# ---------- table and sea ----------

func _build_table() -> void:
	var acc := Acc.new()
	var wood := Color(0.36, 0.22, 0.13)
	var dark := Color(0.24, 0.14, 0.08)
	var w: float = D.SHEET.x + 12.0
	var d: float = D.SHEET.y + 12.0
	acc.prim(_boxm(Vector3(w + 14, 4, d + 14)), Transform3D(Basis(), Vector3(0, -2.2, 0)), dark)
	for s in [-1, 1]:
		acc.prim(_boxm(Vector3(w + 12, 1.6, 6)), Transform3D(Basis(), Vector3(0, 0.3, s * (d * 0.5 + 3))), wood)
		acc.prim(_boxm(Vector3(6, 1.6, d)), Transform3D(Basis(), Vector3(s * (w * 0.5 + 3), 0.3, 0)), wood)
	var mi := MeshInstance3D.new()
	mi.mesh = acc.build()
	mi.material_override = m_prop
	add_child(mi)


func _build_sea() -> void:
	# a soft mask of where land is, so the sea gets paler near the coasts
	var res := 2.0
	var iw := int(D.SHEET.x / res)
	var ih := int(D.SHEET.y / res)
	var grid := PackedFloat32Array()
	grid.resize(iw * ih)
	var all_polys := []
	for id in shapes:
		for p in shapes[id]:
			var r := Rect2(p[0], Vector2.ZERO)
			for q in p:
				r = r.expand(q)
			all_polys.append([p, r.grow(1.0)])
	for y in ih:
		for x in iw:
			var mp := Vector2((x + 0.5) * res, (y + 0.5) * res)
			for e in all_polys:
				if (e[1] as Rect2).has_point(mp) and Geometry2D.is_point_in_polygon(mp, e[0]):
					grid[y * iw + x] = 1.0
					break
	for pass_i in 4:
		var nxt := PackedFloat32Array()
		nxt.resize(iw * ih)
		for y in ih:
			for x in iw:
				var s := 0.0
				for oy in [-1, 0, 1]:
					for ox in [-1, 0, 1]:
						s += grid[clampi(y + oy, 0, ih - 1) * iw + clampi(x + ox, 0, iw - 1)]
				nxt[y * iw + x] = maxf(grid[y * iw + x] * 0.98, s / 9.0 * 1.6)
		grid = nxt
	var img := Image.create(iw, ih, false, Image.FORMAT_L8)
	for y in ih:
		for x in iw:
			var g := clampf(grid[y * iw + x], 0.0, 1.0)
			img.set_pixel(x, y, Color(g, g, g))
	var coast := ImageTexture.create_from_image(img)

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D coast : filter_linear, repeat_disable;
uniform sampler2D felt : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.07, 0.17, 0.36);
uniform vec3 shallow : source_color = vec3(0.24, 0.48, 0.66);
uniform vec2 sheet = vec2(180.0, 135.0);
uniform float ring = 1.0;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 suv = (wp + sheet * 0.5) / sheet;
	float c = texture(coast, suv).r;
	float n1 = texture(felt, wp * 0.09 + vec2(TIME * 0.006, TIME * 0.003)).r;
	float n2 = texture(felt, wp * 0.025 - vec2(TIME * 0.004, 0.0)).r;
	float band = smoothstep(0.08, 0.55, c);
	vec3 col = mix(deep, shallow, band);
	col += ring * vec3(0.05, 0.06, 0.05) * smoothstep(0.62, 0.7, c) * (1.0 - smoothstep(0.7, 0.85, c));
	col *= 0.82 + 0.3 * mix(n1, n2, 0.5);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("coast", coast)
	mat.set_shader_parameter("felt", felt)
	mat.set_shader_parameter("ring", sea_ring)
	mat.set_shader_parameter("deep", sea_cols[0])
	mat.set_shader_parameter("shallow", sea_cols[1])
	var plane := PlaneMesh.new()
	plane.size = D.SHEET + Vector2(12, 12)
	mat.set_shader_parameter("sheet", D.SHEET)
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = mat
	add_child(sea)


# ---------- kingdoms ----------

func _build_kingdom(id: String) -> void:
	var info: Dictionary = D.KINGDOMS[id]
	var col: Color = info["col"]
	var node := Node3D.new()
	add_child(node)
	var land := Acc.new()
	var props := Acc.new()
	var glow := Acc.new()
	var h := GROUND
	if id == "hawthorne":
		h = GROUND - 0.15  # sunk, as it lives underground now
	if id == "strattle":
		node.position.y = STRATTLE_Y
		strattle_node = node
	var water := []
	for poly in shapes[id]:
		if id == "balaria":
			water.append(_build_lagoon(land, poly, col))
			continue
		_extrude(land, poly, h, col, -1.2 if id == "strattle" else -0.4)
		_stitch(props, poly, h + 0.012)
	match id:
		"moonlit": _lm_moonlit(props, glow)
		"hawthorne": _lm_hawthorne(props, glow, h)
		"tonkinese": _lm_tonkinese(props, glow)
		"wilden": _lm_wilden(props)
		"warzen": _lm_warzen(props)
		"tinselnee": _lm_tinselnee(props, glow)
		"quincer": _lm_quincer(props)
		"parasol": _lm_parasol(props)
		"opal": _lm_opal(glow)
		"cliggard": _lm_cliggard(props, glow)
		"mackard": _lm_mackard(props, glow)
		"balaria": _lm_balaria(glow)
		"strattle": _lm_strattle(props)
	var k := {"node": node, "lift": 0.0, "base_y": node.position.y}
	k["land"] = _mi(node, land.build(), m_land)
	k["props"] = _mi(node, props.build(), m_prop)
	k["glow"] = _mi(node, glow.build(), m_glow) if not glow.v.is_empty() else null
	for wpoly in water:
		var wacc := Acc.new()
		var tris := Geometry2D.triangulate_polygon(wpoly)
		for i in range(0, tris.size(), 3):
			wacc.tri(_w(wpoly[tris[i]], 0.42), _w(wpoly[tris[i + 1]], 0.42), _w(wpoly[tris[i + 2]], 0.42), Color.WHITE, Vector3.UP)
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.35, 0.75, 0.9, 0.42)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.roughness = 0.15
		_mi(node, wacc.build(), wm)
	kingdoms[id] = k
	if id == "strattle":
		_build_strattle_shadow()


func _mi(parent: Node, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Balaria: a reef ring around a sunken lagoon. Returns the lagoon outline (for the water).
func _build_lagoon(acc: Acc, poly: PackedVector2Array, col: Color) -> PackedVector2Array:
	var h := GROUND
	var mid := _inset(poly, 0.25)
	var inner := _inset(poly, 1.6)
	if Geometry2D.triangulate_polygon(inner).is_empty():
		inner = _inset(poly, 0.9)
	var lip := h - 0.18
	var n := poly.size()
	var floor_y := 0.05
	for i in n:
		var j := (i + 1) % n
		var o := _out_normal(poly[i], poly[j])
		acc.quad(_w(poly[i], -0.4), _w(poly[j], -0.4), _w(poly[j], lip), _w(poly[i], lip), col.darkened(0.42), Vector3(o.x, 0, o.y))
		acc.quad(_w(poly[i], lip), _w(poly[j], lip), _w(mid[j], h), _w(mid[i], h), col.darkened(0.12), Vector3(o.x, 1.2, o.y))
		acc.quad(_w(mid[i], h), _w(mid[j], h), _w(inner[j], h), _w(inner[i], h), col.lightened(0.15), Vector3.UP)
		acc.quad(_w(inner[i], h), _w(inner[j], h), _w(inner[j], floor_y), _w(inner[i], floor_y), col.darkened(0.3), Vector3(-o.x, 0, -o.y))
	var tris := Geometry2D.triangulate_polygon(inner)
	for i in range(0, tris.size(), 3):
		acc.tri(_w(inner[tris[i]], floor_y), _w(inner[tris[i + 1]], floor_y), _w(inner[tris[i + 2]], floor_y), Color(0.16, 0.32, 0.42), Vector3.UP)
	return inner


func _build_strattle_shadow() -> void:
	var c: Vector2 = centres["strattle"]
	var disc := CylinderMesh.new()
	disc.top_radius = 3.0
	disc.bottom_radius = 3.0
	disc.height = 0.02
	disc.radial_segments = 20
	disc.rings = 1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0.05, 0.32)
	var mi := MeshInstance3D.new()
	mi.mesh = disc
	mi.material_override = m
	mi.position = _w(c, 0.03)
	add_child(mi)


func _build_decor() -> void:
	var acc := Acc.new()
	for flat in D.DECOR:
		var p := PackedVector2Array()
		for i in range(0, flat.size(), 2):
			p.append(Vector2(flat[i], flat[i + 1]))
		if _area(p) < 0.0:
			p.reverse()
		_extrude(acc, p, GROUND - 0.2, Color(0.55, 0.52, 0.42))
	_mi(self, acc.build(), m_land)


# ---------- landmark helpers (map units for x/y, height above the sea) ----------

func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _box(acc: Acc, size: Vector3, mx: float, my: float, y: float, col: Color, rot := 0.0) -> void:
	acc.prim(_boxm(size), Transform3D(Basis(Vector3.UP, rot), _w(Vector2(mx, my), y + size.y * 0.5)), col)


## Cylinder or cone standing on y. tilt tips it over (radians, around x then z).
func _cyl(acc: Acc, rt: float, rb: float, h: float, mx: float, my: float, y: float, col: Color, seg := 8, tilt := Vector2.ZERO) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 0
	var b := Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y)
	var base := _w(Vector2(mx, my), y)
	acc.prim(cm, Transform3D(b, base + b * Vector3(0, h * 0.5, 0)), col)


func _ball(acc: Acc, r: float, mx: float, my: float, y: float, col: Color, squash := 1.0) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	acc.prim(s, Transform3D(Basis().scaled(Vector3(1, squash, 1)), _w(Vector2(mx, my), y)), col)


func _tree(acc: Acc, mx: float, my: float, s := 1.0) -> void:
	_cyl(acc, 0.06 * s, 0.08 * s, 0.35 * s, mx, my, GROUND, Color(0.35, 0.22, 0.12), 5)
	_cyl(acc, 0.0, 0.42 * s, 1.0 * s, mx, my, GROUND + 0.25 * s, Color(0.18, 0.45, 0.24), 7)


# ---------- landmarks ----------

func _lm_moonlit(a: Acc, g: Acc) -> void:
	var cx := 130.8
	var cy := 99.0
	var stone := Color(0.94, 0.9, 0.82)
	var roof := Color(0.3, 0.45, 0.88)
	var gold := Color(1.0, 0.8, 0.3)
	_box(a, Vector3(2.4, 0.7, 1.6), cx, cy, GROUND, stone)
	for ox in [-1.2, 1.2]:
		for oy in [-0.8, 0.8]:
			_cyl(a, 0.28, 0.3, 1.3, cx + ox, cy + oy, GROUND, stone, 8)
			_cyl(a, 0.0, 0.38, 0.65, cx + ox, cy + oy, GROUND + 1.3, roof, 8)
	_box(a, Vector3(1.0, 1.0, 0.8), cx, cy, GROUND + 0.7, stone)
	_cyl(a, 0.0, 0.72, 0.85, cx, cy, GROUND + 1.7, gold, 4)
	_cyl(a, 0.03, 0.03, 1.1, cx, cy, GROUND + 2.4, Color(0.3, 0.3, 0.3), 4)
	_box(a, Vector3(0.55, 0.32, 0.03), cx + 0.28, cy, GROUND + 3.15, gold)
	for t in [[129.0, 95.6, 1.0], [130.2, 96.4, 0.8], [132.6, 95.4, 0.9], [129.1, 97.6, 0.75], [132.4, 97.0, 0.7]]:
		_tree(a, t[0], t[1], t[2])
	for w in [[cx - 0.6, cy + 0.81], [cx + 0.6, cy + 0.81], [cx, cy + 0.81]]:
		_box(g, Vector3(0.18, 0.22, 0.02), w[0], w[1], GROUND + 0.3, Color(1.0, 0.85, 0.5))


func _lm_hawthorne(a: Acc, g: Acc, h: float) -> void:
	var path := [Vector2(134.4, 95.4), Vector2(135.6, 96.6), Vector2(135.2, 97.8), Vector2(136.6, 98.8), Vector2(137.6, 100.2)]
	for i in path.size() - 1:
		var p: Vector2 = path[i]
		var q: Vector2 = path[i + 1]
		var mid := (p + q) * 0.5
		var ang := -atan2(q.y - p.y, q.x - p.x)
		var ln := p.distance_to(q) + 0.2
		_box(a, Vector3(ln, 0.06, 0.55), mid.x, mid.y, h - 0.02, Color(0.08, 0.05, 0.1), ang)
		_box(g, Vector3(ln, 0.05, 0.2), mid.x, mid.y, h + 0.02, Color(0.75, 0.35, 1.0), ang)
	for t in [[135.0, 99.8], [137.7, 96.6], [136.3, 94.9]]:
		_cyl(a, 0.03, 0.08, 1.1, t[0], t[1], h, Color(0.2, 0.16, 0.2), 5)
		_cyl(a, 0.01, 0.04, 0.5, t[0], t[1], h + 0.6, Color(0.2, 0.16, 0.2), 4, Vector2(0.0, 0.8))
		_cyl(a, 0.01, 0.04, 0.4, t[0], t[1], h + 0.75, Color(0.2, 0.16, 0.2), 4, Vector2(0.0, -0.9))


func _lm_tonkinese(a: Acc, g: Acc) -> void:
	for m in [[102, 30, 4.0, 3.0], [108, 23.5, 3.0, 2.4], [140, 30, 4.0, 3.2], [147.5, 38.5, 3.0, 2.2], [112, 41, 2.6, 1.8], [133, 35, 2.8, 2.0], [96, 41, 2.4, 1.6]]:
		var r: float = m[2]
		var h: float = m[3]
		_cyl(a, 0.0, r, h, m[0], m[1], GROUND - 0.05, Color(0.36, 0.4, 0.32), 7)
		_cyl(a, 0.0, r * 0.4, h * 0.4, m[0], m[1], GROUND - 0.05 + h * 0.6, Color(0.95, 0.95, 0.97), 7)
	# the ruined palace where the Tonkinese king fell
	var stone := Color(0.56, 0.52, 0.45)
	var cx := 125.0
	var cy := 37.0
	for w in [[-2.0, -1.6, 1.6, 0.9], [0.9, -1.6, 1.4, 1.5], [-2.4, 0.0, 0.25, 2.0, true], [2.4, -0.5, 0.25, 1.1, true], [-1.0, 1.6, 1.8, 0.6], [1.5, 1.6, 1.2, 1.3]]:
		var vertical: bool = w.size() > 4
		var size := Vector3(0.25, w[3], w[2]) if vertical else Vector3(w[2], w[3], 0.25)
		_box(a, size, cx + w[0], cy + w[1], GROUND, stone)
	_cyl(a, 0.55, 0.6, 1.7, cx + 1.9, cy - 1.3, GROUND, stone, 8)
	_cyl(a, 0.45, 0.45, 2.6, cx - 0.6, cy + 0.2, GROUND + 0.45, stone.darkened(0.15), 8, Vector2(0.0, 1.45))
	for s in [[0.0, 0.0, 2.4, 0.45], [0.3, -0.3, 3.1, 0.6], [0.8, -0.5, 3.9, 0.8]]:
		_ball(a, s[3], cx + 1.9 + s[0], cy - 1.3 + s[1], GROUND + s[2], Color(0.32, 0.32, 0.35))
	# a dark powder hourglass: green with gold specks
	var hx := 118.5
	var hy := 37.5
	var gold := Color(0.95, 0.75, 0.3)
	_cyl(a, 0.7, 0.7, 0.12, hx, hy, GROUND, gold, 10)
	_cyl(a, 0.7, 0.7, 0.12, hx, hy, GROUND + 2.0, gold, 10)
	for k in 3:
		var ang := TAU * k / 3.0
		_cyl(a, 0.04, 0.04, 1.9, hx + cos(ang) * 0.6, hy + sin(ang) * 0.6, GROUND + 0.1, gold, 4)
	_cyl(g, 0.05, 0.55, 0.95, hx, hy, GROUND + 0.12, Color(0.35, 1.0, 0.45), 10)
	_cyl(g, 0.55, 0.05, 0.95, hx, hy, GROUND + 1.05, Color(0.3, 0.85, 0.4), 10)


func _lm_wilden(a: Acc) -> void:
	var cx := 120.5
	var cy := 54.5
	var wall := Color(0.48, 0.32, 0.22)
	_box(a, Vector3(3.0, 0.7, 0.25), cx, cy - 1.5, GROUND, wall)
	_box(a, Vector3(3.0, 0.7, 0.25), cx, cy + 1.5, GROUND, wall)
	_box(a, Vector3(0.25, 0.7, 3.0), cx - 1.5, cy, GROUND, wall)
	_box(a, Vector3(0.25, 0.7, 3.0), cx + 1.5, cy, GROUND, wall)
	for ox in [-1.5, 1.5]:
		for oy in [-1.5, 1.5]:
			_cyl(a, 0.3, 0.32, 1.1, cx + ox, cy + oy, GROUND, wall.darkened(0.1), 6)
	_cyl(a, 0.04, 0.04, 1.8, cx, cy, GROUND, Color(0.25, 0.25, 0.25), 4)
	_box(a, Vector3(0.7, 0.42, 0.03), cx + 0.36, cy, GROUND + 1.35, Color(0.85, 0.15, 0.12))


func _lm_warzen(a: Acc) -> void:
	for d in [[76.0, 35.5], [82.0, 37.0], [86.0, 34.0]]:
		_cyl(a, 0.1, 0.7, 2.2, d[0], d[1], GROUND, Color(0.24, 0.21, 0.19), 4)
		_box(a, Vector3(0.9, 0.25, 0.3), d[0], d[1], GROUND + 2.1, Color(0.6, 0.2, 0.15))
	for m in [[72.0, 39.0, 1.3], [79.0, 39.0, 1.0], [84.5, 31.5, 1.1], [70.5, 34.0, 0.9]]:
		_cyl(a, 0.0, m[2], m[2] * 0.7, m[0], m[1], GROUND, Color(0.42, 0.31, 0.21), 7)


func _lm_tinselnee(a: Acc, g: Acc) -> void:
	var cx := 100.5
	var cy := 103.0
	_box(a, Vector3(2.2, 1.1, 1.6), cx, cy, GROUND, Color(0.44, 0.46, 0.52))
	_box(a, Vector3(2.3, 0.15, 1.7), cx, cy, GROUND + 1.1, Color(0.3, 0.32, 0.36))
	for ox in [-0.6, 0.6]:
		_cyl(a, 0.22, 0.25, 2.1, cx + ox, cy - 0.3, GROUND + 0.6, Color(0.36, 0.36, 0.4), 8)
	_ball(a, 0.35, cx - 0.6, cy - 0.5, GROUND + 3.2, Color(0.75, 0.75, 0.78))
	_ball(a, 0.5, cx - 0.4, cy - 0.8, GROUND + 3.8, Color(0.82, 0.82, 0.85))
	_cyl(a, 0.25, 0.35, 0.4, 100.5, 108.0, GROUND, Color(0.4, 0.42, 0.48), 8)
	_ball(g, 0.5, 100.5, 108.0, GROUND + 0.9, Color(0.92, 0.94, 1.0))


func _lm_quincer(a: Acc) -> void:
	var cx := 94.5
	var cy := 104.5
	var stone := Color(0.7, 0.62, 0.5)
	_box(a, Vector3(1.4, 1.7, 1.4), cx, cy, GROUND, stone)
	for i in 4:
		var t := -0.55 + i * 0.37
		_box(a, Vector3(0.22, 0.25, 0.22), cx + t, cy - 0.6, GROUND + 1.7, stone)
		_box(a, Vector3(0.22, 0.25, 0.22), cx + t, cy + 0.6, GROUND + 1.7, stone)
		_box(a, Vector3(0.22, 0.25, 0.22), cx - 0.6, cy + t, GROUND + 1.7, stone)
		_box(a, Vector3(0.22, 0.25, 0.22), cx + 0.6, cy + t, GROUND + 1.7, stone)
	for p in [[93.2, 102.6], [95.8, 106.6], [93.4, 107.6]]:
		_cyl(a, 0.38, 0.4, 1.2, p[0], p[1], GROUND, stone.darkened(0.08), 8)
		_cyl(a, 0.0, 0.48, 0.7, p[0], p[1], GROUND + 1.2, Color(0.62, 0.25, 0.2), 8)


func _lm_parasol(a: Acc) -> void:
	var cols := [Color(1.0, 0.45, 0.65), Color(1.0, 0.85, 0.3), Color(0.3, 0.8, 0.8), Color(0.65, 0.45, 0.95), Color(0.98, 0.96, 0.92)]
	var spots := [[46.0, 45.0], [48.0, 46.5], [44.5, 47.5], [47.0, 49.0], [49.5, 43.5], [44.0, 43.0], [45.5, 51.5], [42.5, 39.0]]
	for i in spots.size():
		var s = spots[i]
		var h := 0.9 + (i % 3) * 0.25
		_cyl(a, 0.04, 0.04, h, s[0], s[1], GROUND, Color(0.9, 0.9, 0.9), 4)
		_cyl(a, 0.04, 0.85, 0.35, s[0], s[1], GROUND + h - 0.1, cols[i % cols.size()], 8)


func _lm_opal(g: Acc) -> void:
	var cols := [Color(0.55, 0.95, 1.0), Color(1.0, 0.6, 0.9), Color(0.72, 0.55, 1.0)]
	var spots := [[60.0, 42.0, 2.6], [61.0, 43.0, 1.9], [59.2, 43.3, 1.6], [61.8, 41.5, 1.4], [58.5, 41.0, 1.2], [63.0, 46.0, 1.8], [62.0, 47.0, 1.2], [57.0, 37.5, 1.5]]
	for i in spots.size():
		var s = spots[i]
		var tilt := Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.35))
		_cyl(g, 0.0, 0.32 + s[2] * 0.08, s[2], s[0], s[1], GROUND - 0.1, cols[i % 3], 6, tilt)


func _lm_cliggard(a: Acc, g: Acc) -> void:
	for p in [[61.0, 107.0], [62.6, 102.5], [60.4, 109.6], [63.6, 100.4], [67.0, 103.0], [68.0, 106.0], [62.0, 105.0]]:
		var lean := Vector2(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.25, 0.25))
		_cyl(a, 0.05, 0.09, 1.1, p[0], p[1], GROUND, Color(0.45, 0.32, 0.18), 5, lean)
		var top := Basis(Vector3.RIGHT, lean.x) * Basis(Vector3.BACK, lean.y) * Vector3(0, 1.1, 0)
		_ball(a, 0.55, p[0] + top.x, p[1] + top.z, GROUND + top.y, Color(0.18, 0.58, 0.26), 0.35)
	_ball(a, 0.42, 61.6, 107.9, GROUND + 0.3, Color(0.1, 0.1, 0.12), 0.8)
	_cyl(g, 0.34, 0.34, 0.05, 61.6, 107.9, GROUND + 0.6, Color(0.4, 1.0, 0.35), 10)
	_ball(g, 0.1, 61.5, 107.8, GROUND + 0.8, Color(0.5, 1.0, 0.5))
	_ball(g, 0.07, 61.8, 108.0, GROUND + 1.0, Color(0.5, 1.0, 0.5))


func _lm_mackard(a: Acc, g: Acc) -> void:
	var neon := [Color(0.2, 0.95, 1.0), Color(1.0, 0.3, 0.85)]
	var towers := [[18.6, 68.0, 3.0], [19.2, 71.5, 4.6], [18.2, 74.5, 3.6], [17.5, 78.5, 2.6], [20.0, 66.0, 2.2]]
	for i in towers.size():
		var t = towers[i]
		var h: float = t[2]
		_box(a, Vector3(0.7, h, 0.7), t[0], t[1], GROUND, Color(0.14, 0.16, 0.22))
		var y := 0.6
		while y < h:
			_box(g, Vector3(0.72, 0.06, 0.72), t[0], t[1], GROUND + y, neon[(i + int(y)) % 2])
			y += 0.7
		_cyl(g, 0.01, 0.03, 0.6, t[0], t[1], GROUND + h, neon[i % 2], 4)


func _lm_balaria(g: Acc) -> void:
	for d in [[157.0, 80.0, 1.3], [154.5, 83.5, 0.9], [159.8, 84.0, 1.0], [155.5, 77.5, 0.7]]:
		_ball(g, d[2], d[0], d[1], 0.05, Color(0.35, 0.92, 0.88), 0.55)
		_cyl(g, 0.02, 0.05, d[2] * 0.9 + 0.2, d[0], d[1], 0.05, Color(0.9, 1.0, 0.95), 4)


func _lm_strattle(a: Acc) -> void:
	var c: Vector2 = centres["strattle"]
	# rocky underside: the island is torn out of the ground and floats
	_cyl(a, 2.55, 0.25, 2.6, c.x, c.y, -3.8, Color(0.42, 0.36, 0.3), 9)
	_cyl(a, 0.32, 0.36, 1.4, c.x + 0.4, c.y - 0.3, GROUND, Color(0.96, 0.96, 1.0), 8)
	_ball(a, 0.38, c.x + 0.4, c.y - 0.3, GROUND + 1.45, Color(1.0, 0.82, 0.35))
	_tree(a, c.x - 1.0, c.y + 0.6, 0.6)
	_tree(a, c.x - 0.4, c.y + 1.2, 0.5)
	for cl in [[-2.8, -0.6, 0.9, 0.8], [-3.4, 0.0, 0.7, 0.7], [2.9, 0.8, 1.0, 1.1], [3.5, 0.3, 0.6, 0.9]]:
		_ball(a, cl[3], c.x + cl[0], c.y + cl[1], cl[2], Color(0.97, 0.97, 1.0), 0.6)


# ---------- labels ----------

func _build_labels() -> void:
	var lines := Acc.new()
	for id in D.KINGDOMS:
		var info: Dictionary = D.KINGDOMS[id]
		var lab: Vector2 = info["lab"]
		var y := 1.6 + (STRATTLE_Y + 3.4 if id == "strattle" else 0.0)
		var l := Label3D.new()
		l.text = info["name"].to_upper()
		l.font_size = 56
		l.outline_size = 16
		l.modulate = CREAM
		l.outline_modulate = Color(0.06, 0.04, 0.05, 0.85)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.pixel_size = 0.00034
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
		l.position = _w(lab, y)
		add_child(l)
		kingdoms[id]["label"] = l
		var c: Vector2 = centres[id]
		if lab.distance_to(c) > 4.5 and id != "strattle":
			var dir := (c - lab).normalized()
			var p0 := lab + dir * 1.2
			var p1 := c - dir * 1.5
			var side := Vector2(-dir.y, dir.x) * 0.07
			var yy := GROUND + 0.05
			lines.quad(_w(p0 - side, yy), _w(p1 - side, yy), _w(p1 + side, yy), _w(p0 + side, yy), Color(CREAM, 0.75), Vector3.UP)
	_mi(self, lines.build(), m_line)


# ---------- selection ----------

func select(id: String) -> void:
	if id != "" and not kingdoms.has(id):
		id = ""
	selected = id
	_apply_looks()
	_build_lanes()
	if ui:
		ui.queue_redraw()


func _apply_looks() -> void:
	for id in kingdoms:
		var k: Dictionary = kingdoms[id]
		var dim: bool = selected != "" and id != selected
		var land: MeshInstance3D = k["land"]
		land.material_override = m_land_dim if dim else m_land
		(k["props"] as MeshInstance3D).material_override = m_prop_dim if dim else m_prop
		if k["glow"]:
			(k["glow"] as MeshInstance3D).material_override = m_glow_dim if dim else m_glow
		if alliances:
			land.material_overlay = m_side[D.KINGDOMS[id]["side"]]
		else:
			land.material_overlay = m_sel if id == selected else null
		(k["label"] as Label3D).modulate = Color(CREAM, 0.45) if dim else CREAM


## Dashed sea lanes from the selected kingdom (for the campaign later).
func _build_lanes() -> void:
	var acc := Acc.new()
	for r in D.ROUTES:
		if selected == "" or not (selected in r):
			continue
		var a: Vector2 = centres[r[0]]
		var b: Vector2 = centres[r[1]]
		var seg := a.distance_to(b)
		var dir := (b - a) / seg
		var side := Vector2(-dir.y, dir.x) * 0.12
		var t := 3.0
		while t < seg - 3.0:
			var p0 := a + dir * t
			var p1 := a + dir * minf(t + 1.0, seg - 3.0)
			acc.quad(_w(p0 - side, 0.06), _w(p1 - side, 0.06), _w(p1 + side, 0.06), _w(p0 + side, 0.06), Color(1.0, 0.9, 0.6, 0.7), Vector3.UP)
			t += 2.0
	lanes.mesh = acc.build()


## Which kingdom is under this screen point ("" for the sea).
func pick(p: Vector2) -> String:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	if strattle_node:
		var sp = _hit(o, d, strattle_node.position.y + GROUND)
		if sp != null:
			for poly in shapes["strattle"]:
				if Geometry2D.is_point_in_polygon(sp, poly):
					return "strattle"
	var mp = _hit(o, d, GROUND)
	if mp == null:
		return ""
	for id in shapes:
		if id == "strattle":
			continue
		for poly in shapes[id]:
			if Geometry2D.is_point_in_polygon(mp, poly):
				return id
	return ""


func _hit(o: Vector3, d: Vector3, y: float):
	if absf(d.y) < 0.0001:
		return null
	var t := (y - o.y) / d.y
	if t < 0.0:
		return null
	return D.to_map(o + d * t)


func open_region(id: String) -> void:
	var lvl: String = places.get(id, {}).get("region", "")
	if lvl != "" and main:
		main.travel(lvl)


func open_archives() -> void:
	if selected == "" or main == null or main.hud == null:
		return
	var hud = main.hud
	hud.open_codex()
	var codex = hud.codex
	var CD = preload("res://scripts/codex_data.gd")
	for ci in CD.CATEGORIES.size():
		if CD.CATEGORIES[ci]["id"] == places[selected].get("codex_cat", "kingdoms"):
			codex.cat = ci
			var list: Array = codex._entries()
			for ei in list.size():
				if list[ei]["title"] == places[selected].get("codex", ""):
					codex.entry = ei
			codex.body_scroll = 0.0


func toggle_alliances() -> void:
	alliances = not alliances
	_apply_looks()


func recentre() -> void:
	want_target = Vector3.ZERO
	want_dist = max_d
	want_yaw = 0.0


# ---------- camera ----------

func _process(delta: float) -> void:
	if intro_t >= 0.0:
		intro_t += delta
		if intro_t > 0.5 and intro_t - delta <= 0.5:
			want_target = _w(centres[focus], 0.0)
			want_dist = focus_d
		if intro_t > 3.0:
			intro_t = -1.0
	_cam_update(delta)
	if ui:
		ui.queue_redraw()
	if strattle_node:
		strattle_node.position.y = STRATTLE_Y + sin(Time.get_ticks_msec() * 0.0008) * 0.25
	for id in kingdoms:
		var k: Dictionary = kingdoms[id]
		var goal := 0.3 if id == selected else 0.0
		if absf(k["lift"] - goal) > 0.001:
			k["lift"] = lerpf(k["lift"], goal, 1.0 - exp(-10.0 * delta))
			var node: Node3D = k["node"]
			if node != strattle_node:
				node.position.y = k["lift"]


func _cam_update(delta: float) -> void:
	want_dist = clampf(want_dist, min_d, max_d)
	want_target.x = clampf(want_target.x, -D.SHEET.x * 0.5, D.SHEET.x * 0.5)
	want_target.z = clampf(want_target.z, -D.SHEET.y * 0.5, D.SHEET.y * 0.5)
	var rate := 2.2 if intro_t >= 0.0 else 10.0
	var k := 1.0 - exp(-rate * delta)
	target = target.lerp(want_target, k)
	dist = lerpf(dist, want_dist, k)
	yaw = lerp_angle(yaw, want_yaw, k)
	var b := Basis(Vector3.UP, yaw)
	cam.global_position = target + b * Vector3(0, sin(PITCH), cos(PITCH)) * dist
	cam.look_at(target, Vector3.UP)


func _units_per_px() -> float:
	var vh := get_viewport().get_visible_rect().size.y
	return dist * 2.0 * tan(deg_to_rad(FOV * 0.5)) / maxf(vh, 1.0)


func _pan(delta_px: Vector2) -> void:
	var b := Basis(Vector3.UP, yaw)
	var right := b * Vector3.RIGHT
	var fwd := b * Vector3.FORWARD
	var k := _units_per_px()
	want_target += (-right * delta_px.x + fwd * delta_px.y / sin(PITCH)) * k
	intro_t = -1.0


func _zoom(factor: float) -> void:
	want_dist *= factor
	intro_t = -1.0


# ---------- input ----------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[_next_id] = event.position
			_next_id += 1
			if fingers.size() == 1:
				tap_start = event.position
				tap_ms = Time.get_ticks_msec()
				tap_ok = true
			else:
				tap_ok = false
		else:
			var id := _nearest(event.position)
			if id >= 0:
				fingers.erase(id)
			if tap_ok and fingers.is_empty() and Time.get_ticks_msec() - tap_ms < 350 and event.position.distance_to(tap_start) < 22.0:
				_tap(event.position)
			if fingers.is_empty():
				tap_ok = false
		prev = fingers.duplicate()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var id := _nearest(event.position)
		if id >= 0:
			fingers[id] = event.position
			if event.position.distance_to(tap_start) > 22.0:
				tap_ok = false
			_gesture()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device != -1:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					tap_start = event.position
					tap_ms = Time.get_ticks_msec()
					mouse_tap = true
				else:
					if mouse_tap and event.position.distance_to(tap_start) < 6.0:
						_tap(event.position)
					mouse_tap = false
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_zoom(0.88)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_zoom(1.0 / 0.88)
	elif event is InputEventMouseMotion and event.device != -1:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if event.position.distance_to(tap_start) > 6.0:
				mouse_tap = false
			_pan(event.relative)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			want_yaw += event.relative.x * 0.006
	elif event is InputEventMagnifyGesture:
		_zoom(1.0 / maxf(event.factor, 0.01))
	elif event is InputEventPanGesture:
		_zoom(1.0 + event.delta.y * 0.04)


## Pausing (the MENU) or leaving the app hides finger lifts from us; forget every finger.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		fingers.clear()
		prev.clear()
		tap_ok = false
		mouse_tap = false


func _nearest(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for id in fingers:
		var d: float = (fingers[id] as Vector2).distance_to(p)
		if d < best_d:
			best_d = d
			best = id
	return best


func _gesture() -> void:
	var ids := fingers.keys()
	for id in ids:
		if not prev.has(id):
			prev = fingers.duplicate()
			return
	if ids.size() == 1:
		_pan(fingers[ids[0]] - prev[ids[0]])
	elif ids.size() >= 2:
		var a0: Vector2 = prev[ids[0]]
		var b0: Vector2 = prev[ids[1]]
		var a1: Vector2 = fingers[ids[0]]
		var b1: Vector2 = fingers[ids[1]]
		_pan((a1 + b1) * 0.5 - (a0 + b0) * 0.5)
		var d0 := a0.distance_to(b0)
		var d1 := a1.distance_to(b1)
		if d0 > 10.0 and d1 > 10.0:
			_zoom(d0 / d1)
			want_yaw += wrapf((b1 - a1).angle() - (b0 - a0).angle(), -PI, PI)
	prev = fingers.duplicate()


func _tap(p: Vector2) -> void:
	if ui and ui.click(p):
		return
	if main and main.hud and main.hud._menu_rect().grow(8.0).has_point(p):
		return
	var id := pick(p)
	if id != "" or selected != "":
		SFX.play("ui_select" if id != "" else "ui_back")
	select(id)


# ---------- bot test (SOFO_MAPTEST=1, headless) ----------

func run_test() -> void:
	await get_tree().create_timer(0.8).timeout
	var fails := []
	for id in D.KINGDOMS:
		var k = kingdoms.get(id)
		if k == null or (k["land"] as MeshInstance3D).mesh.get_surface_count() == 0 or k.get("label") == null:
			fails.append("missing " + id)
		select(id)
		if selected != id:
			fails.append("select " + id)
	select("")
	var tris := 0
	var meshes := 0
	for n in find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = n.mesh
		if m and m.get_surface_count() > 0:
			meshes += 1
			var arr := m.surface_get_arrays(0)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix = arr[Mesh.ARRAY_INDEX]
			tris += ((ix as PackedInt32Array).size() if ix != null and (ix as PackedInt32Array).size() > 0 else vs.size()) / 3
	print("MAPTEST meshes=%d labels=%d tris=%d" % [meshes, kingdoms.size(), tris])
	if meshes + kingdoms.size() > 60:
		fails.append("too many draw calls")
	if tris > 40000:
		fails.append("too many triangles")
	intro_t = -1.0
	want_target = Vector3.ZERO
	target = Vector3.ZERO
	want_dist = 60.0
	dist = 60.0
	_cam_update(0.0)
	var c := get_viewport().get_visible_rect().size * 0.5
	# one-finger pan
	_touch(true, c)
	_drag(c + Vector2(60, 0))
	_drag(c + Vector2(120, 0))
	_touch(false, c + Vector2(120, 0))
	if want_target.distance_to(Vector3.ZERO) < 1.0:
		fails.append("pan did nothing")
	# pinch outwards zooms in
	var d0 := want_dist
	_touch(true, c - Vector2(50, 0))
	_touch(true, c + Vector2(50, 0))
	_drag(c + Vector2(150, 0))
	_touch(false, c + Vector2(150, 0))
	_touch(false, c - Vector2(50, 0))
	if want_dist >= d0:
		fails.append("pinch did not zoom in")
	if not fingers.is_empty():
		fails.append("fingers left over")
	# tap Moonlit
	want_target = _w(centres["moonlit"], 0.0)
	target = want_target
	want_dist = 40.0
	dist = 40.0
	want_yaw = 0.0
	yaw = 0.0
	_cam_update(0.0)
	var sp := cam.unproject_position(_w(centres["moonlit"], GROUND))
	_touch(true, sp)
	_touch(false, sp)
	if selected != "moonlit":
		fails.append("tap picked '%s' not moonlit" % selected)
	# tap the sea closes it
	var sea := cam.unproject_position(_w(Vector2(125, 88), 0.0))
	_touch(true, sea)
	_touch(false, sea)
	if selected != "":
		fails.append("tapping the sea kept '%s'" % selected)
	for id in D.KINGDOMS:
		var hit := pick(cam.unproject_position(_w(centres[id], GROUND + (strattle_node.position.y if id == "strattle" else 0.0))))
		if hit != id:
			fails.append("centre of %s picks '%s'" % [id, hit])
	var shot: String = main.env("SOFO_SHOT") if main else ""
	if shot != "":
		recentre()
		dist = max_d
		target = Vector3.ZERO
		_cam_update(0.0)
		await get_tree().create_timer(0.5).timeout
		main._save_shot(shot)
		want_target = _w(centres["moonlit"], 0.0)
		want_dist = 34.0
		select("moonlit")
		await get_tree().create_timer(1.5).timeout
		main._save_shot(shot.replace(".png", "-moonlit.png"))
		want_target = _w(Vector2(80, 40), 0.0)
		want_dist = 80.0
		want_yaw = 0.4
		alliances = true
		select("")
		await get_tree().create_timer(1.5).timeout
		main._save_shot(shot.replace(".png", "-north.png"))
	if fails.is_empty():
		print("MAPTEST OK")
	else:
		print("MAPTEST FAIL: ", ", ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)


func _touch(down: bool, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = down
	e.position = p
	e.index = fingers.size()
	_unhandled_input(e)


func _drag(p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = p
	_unhandled_input(e)


# ---------- screen overlay: info card and buttons ----------

class MapUI extends Control:
	const PANEL := Color(0.07, 0.07, 0.17, 0.86)
	const EDGE := Color(1.0, 1.0, 1.0, 0.22)
	const TEXT := Color(0.97, 0.95, 1.0)
	const SUB := Color(0.76, 0.76, 0.9)
	const GOLD := Color(1.0, 0.82, 0.32)

	var map
	var u := 1.0
	var font: Font
	var buttons := []  # {rect, action}
	var card := Rect2()
	var _boxes := {}

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = get_theme_default_font()
		get_viewport().size_changed.connect(queue_redraw)

	## True if the tap landed on our UI (and did what it asked).
	func click(p: Vector2) -> bool:
		for b in buttons:
			if (b["rect"] as Rect2).has_point(p):
				SFX.play("ui_tap")
				match b["action"]:
					"alliances":
						map.toggle_alliances()
					"recentre":
						map.recentre()
					"archives":
						map.open_archives()
					"region":
						map.open_region(map.selected)
					"back":
						if map.main:
							map.main.travel(map.back_level)
				queue_redraw()
				return true
		return map.selected != "" and card.has_point(p)

	func _draw() -> void:
		var sz := get_viewport_rect().size
		if sz.x < sz.y:
			return  # the HUD asks to turn the phone
		u = minf(sz.y / 720.0, sz.x / 1280.0)
		var touch: bool = map.main and map.main.hud and map.main.hud.show_touch
		var k := u * (1.4 if touch else 1.0)
		buttons.clear()
		var mr: Rect2 = map.main.hud._menu_rect() if map.main and map.main.hud else Rect2(sz.x - 140 * u, 28 * u, 104 * u, 46 * u)
		var bh := mr.size.y
		var bw := 150.0 * k
		var r1 := Rect2(Vector2(mr.position.x - 10 * u - bw, mr.position.y), Vector2(bw, bh))
		var r2 := Rect2(Vector2(r1.position.x - 10 * u - bw, mr.position.y), Vector2(bw, bh))
		_panel(r1, Color(0.18, 0.3, 0.7, 0.85) if map.alliances else PANEL, Color(0.4, 0.6, 1.0) if map.alliances else EDGE)
		_label(r1, map.D.KEY_LABEL, int(14 * k), TEXT)
		_panel(r2, PANEL)
		_label(r2, "RECENTRE", int(14 * k), TEXT)
		buttons.append({"rect": r1, "action": "alliances"})
		buttons.append({"rect": r2, "action": "recentre"})
		if map.alliances:
			var y := r1.end.y + 10 * u
			for side in map.D.SIDES:
				var s: Dictionary = map.D.SIDES[side]
				var lr := Rect2(Vector2(r1.position.x + bw - 110 * k, y), Vector2(110 * k, 26 * k))
				_panel(lr, PANEL)
				draw_circle(lr.position + Vector2(16 * k, lr.size.y * 0.5), 6 * k, s["col"])
				_text(lr.position + Vector2(30 * k, lr.size.y * 0.5 + 5 * k), s["name"], int(12 * k), TEXT)
				y += 30 * k
		var m := 28.0 * u
		if map.back_level != "":
			var br := Rect2(Vector2(m, mr.position.y), Vector2(170 * k, bh))
			_panel(br, PANEL)
			_label(br, "< WORLD MAP", int(14 * k), TEXT)
			buttons.append({"rect": br, "action": "back"})
		if map.selected == "":
			card = Rect2()
			var hint := "Tap a kingdom" + ("  ·  drag to move  ·  pinch to zoom  ·  twist to turn" if touch else "  ·  drag to move  ·  wheel to zoom  ·  right-drag to turn")
			var fs := int(15 * k)
			var w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 40 * u
			var hr := Rect2(Vector2(sz.x * 0.5 - w * 0.5, sz.y - m - 40 * k), Vector2(w, 40 * k))
			_panel(hr, PANEL)
			_label(hr, hint, fs, SUB)
			return
		var info: Dictionary = map.places[map.selected]
		var side: Dictionary = map.D.SIDES[info["side"]]
		var cw := minf(sz.x * 0.38, 520 * k)
		var pad := 20.0 * k
		var body_fs := int(16 * k)
		var body_h := font.get_multiline_string_size(info["blurb"], HORIZONTAL_ALIGNMENT_LEFT, cw - pad * 2.0, body_fs).y
		var acts := []
		if info.has("codex"):
			acts.append(["OPEN IN ARCHIVES", "archives"])
		if info.has("region"):
			acts.append(["OPEN %s MAP" % String(info["name"]).to_upper(), "region"])
		var ch := pad + 34 * k + 26 * k + 34 * k + body_h + pad + (60 * k if not acts.is_empty() else 0.0)
		card = Rect2(Vector2(m, sz.y - m - ch), Vector2(cw, ch))
		_panel(card, PANEL, Color(info["col"], 0.8), 18 * u)
		var y := card.position.y + pad + 26 * k
		_text(Vector2(card.position.x + pad, y), info["name"], int(28 * k), GOLD)
		y += 26 * k
		_text(Vector2(card.position.x + pad, y), info["tag"], int(15 * k), SUB)
		y += 14 * k
		var chip_w := font.get_string_size(side["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * k)).x + 24 * k
		var chip := Rect2(Vector2(card.position.x + pad, y), Vector2(chip_w, 24 * k))
		_panel(chip, Color(side["col"], 0.25), side["col"])
		_label(chip, side["name"], int(12 * k), TEXT)
		y += 34 * k + body_fs
		draw_multiline_string(font, Vector2(card.position.x + pad, y), info["blurb"], HORIZONTAL_ALIGNMENT_LEFT, cw - pad * 2.0, body_fs, -1, TEXT)
		y += body_h
		var bx := card.position.x + pad
		for a in acts:
			var bw2 := minf(font.get_string_size(a[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k)).x + 44 * k, (cw - pad * 3.0) / acts.size())
			var ar := Rect2(Vector2(bx, card.end.y - pad - 44 * k), Vector2(bw2, 44 * k))
			_panel(ar, Color(1, 1, 1, 0.12), GOLD)
			_label(ar, a[0], int(13 * k), TEXT)
			buttons.append({"rect": ar, "action": a[1]})
			bx += bw2 + 10 * k

	func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
		draw_string_outline(font, pos, s, align, width, size, maxi(int(4 * u), 2), Color(0.02, 0.02, 0.07, col.a * 0.6))
		draw_string(font, pos, s, align, width, size, col)

	func _label(rect: Rect2, s: String, size: int, col: Color) -> void:
		_text(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + size * 0.36), s, size, col, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)

	func _panel(rect: Rect2, fill: Color, border := EDGE, radius := -1.0) -> void:
		var r := rect.size.y * 0.5 if radius < 0.0 else radius
		var key := "%s|%s|%d|%d" % [fill, border, int(r), int(u * 100)]
		var sb: StyleBoxFlat = _boxes.get(key)
		if sb == null:
			sb = StyleBoxFlat.new()
			sb.bg_color = fill
			sb.border_color = border
			sb.set_border_width_all(maxi(int(round(1.5 * u)), 1))
			sb.set_corner_radius_all(int(r))
			sb.anti_aliasing = true
			_boxes[key] = sb
		draw_style_box(sb, rect)
