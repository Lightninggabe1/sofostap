class_name Perf
extends RefCounted
## Speed helpers shared by every level.
##   trim(mesh)          lowers the default (very high) segment counts of round primitives
##   merge_static(root)  bakes plain boxes/props into a few big meshes, one per material per cell
##   mat(...)            hands out one shared material per look instead of a new one per box

const CELL := 16.0  # merged meshes stay this size so each still gets its own nearby lights

static var _mats := {}
## Real CC0 texture sets (tools/make_pbr.py) instead of the made-up surface patterns. A level
## turns it on before it builds (Chapter 5 does; the other chapters come next).
static var pbr := false
static var lite := false  # phones and web: 512 px, no normal maps
static var dry := false  # a sunny chapter: no wet sheen or puddles on the stone and the paths


## Godot's spheres default to 64 x 32 segments (4,000 triangles); a soft toy's nose doesn't
## need that. Only ever lowers a count, never raises it.
static func trim(mesh: Mesh) -> void:
	if mesh == null or mesh.has_meta("trimmed"):
		return
	mesh.set_meta("trimmed", true)
	if mesh is SphereMesh:
		var r: float = (mesh as SphereMesh).radius
		var seg := clampi(int(10 + r * 30.0), 12, 28)
		mesh.radial_segments = mini(mesh.radial_segments, seg)
		mesh.rings = mini(mesh.rings, maxi(seg / 2, 6))
	elif mesh is CapsuleMesh:
		var r: float = (mesh as CapsuleMesh).radius
		var seg := clampi(int(10 + r * 30.0), 12, 24)
		mesh.radial_segments = mini(mesh.radial_segments, seg)
		mesh.rings = mini(mesh.rings, 4)
	elif mesh is CylinderMesh:
		var r: float = maxf((mesh as CylinderMesh).top_radius, (mesh as CylinderMesh).bottom_radius)
		mesh.radial_segments = mini(mesh.radial_segments, clampi(int(8 + r * 24.0), 8, 24))
		mesh.rings = mini(mesh.rings, 1)
	elif mesh is TorusMesh:
		mesh.rings = mini(mesh.rings, 24)
		mesh.ring_segments = mini(mesh.ring_segments, 10)


## The simpler versions the importer made of a surface, for when it's far away: [[how far off it may be, triangles], ...].
## Meshes put together from parts have to carry these along themselves, or they're drawn in full at any distance.
static func lods_of(mesh: Mesh, surface: int) -> Array:
	var out := []
	var d := RenderingServer.mesh_get_surface(mesh.get_rid(), surface)
	var short: bool = int(d.get("vertex_count", 0)) < 65536
	for l in d.get("lods", []):
		var b: PackedByteArray = l["index_data"]
		var ix := PackedInt32Array()
		if short:
			ix.resize(b.size() / 2)
			for i in ix.size():
				ix[i] = b.decode_u16(i * 2)
		else:
			ix = b.to_int32_array()
		out.append([float(l["edge_length"]), ix])
	return out


## The simplest version that's off by no more than `slack`, or the full one.
static func lod_within(full: PackedInt32Array, lods: Array, slack: float) -> PackedInt32Array:
	var best := full
	for l in lods:
		if l[0] <= slack and (l[1] as PackedInt32Array).size() < best.size():
			best = l[1]
	return best


## One shared material per (colour, roughness, metal). Don't change what this returns.
static func mat(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var key := [col, rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	# full metal only looks right with rich reflections; here it just goes black, so tone it down
	m.roughness = maxf(rough, 0.35)
	m.metallic = metal * 0.45
	_mats[key] = m
	return m


## One shared glowing material per (colour, strength). Don't change what this returns.
static func glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	var key := ["glow", col, energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


## Bakes the plain, never-moving meshes under root into one mesh per material per CELL-sized
## square. Takes a MeshInstance3D when it sits directly under root, or directly under a
## StaticBody3D that does (the collision body stays). Skips anything with a script, more than
## one surface, no material_override, or meta "keep" on itself or its body.
## Returns how many meshes were folded in.
static func merge_static(root: Node3D, cell := CELL, bake := false) -> int:
	if Nature.now:
		Nature.now.survey(root)
	var inv := root.global_transform.affine_inverse()
	var groups := {}  # [material, cell] -> SurfaceTool
	var gone: Array = []
	var flat := {}  # cell -> arrays: every plain or glowing colour in the cell, one draw call
	var candidates: Array = []
	for ch in root.get_children():
		if ch is MeshInstance3D:
			candidates.append(ch)
		elif ch is StaticBody3D and ch.get_script() == null and not ch.has_meta("keep"):
			for g in ch.get_children():
				if g is MeshInstance3D:
					candidates.append(g)
	for mi in candidates:
		var m: MeshInstance3D = mi
		if m.get_script() != null or m.has_meta("keep") or not m.visible:
			continue
		if m.mesh == null or m.mesh.get_surface_count() != 1 or m.material_override == null:
			continue
		if m.material_override is BaseMaterial3D and (m.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue  # see-through things keep their own sorting
		var xf: Transform3D = inv * m.global_transform
		var at := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
		if bake and _flat_ok(m.material_override):
			_flat_add(flat, at, m.mesh, xf, m.material_override)
			gone.append(m)
			continue
		var paint: bool = m.material_override.has_meta("paint")
		var key := [_painted(m.material_override) if paint else m.material_override, at]
		var st: SurfaceTool = groups.get(key)
		if st == null:
			st = SurfaceTool.new()
			groups[key] = st
		if paint:
			_paint_add(st, m.mesh, xf, m.material_override)
		else:
			st.append_from(m.mesh, 0, xf)
		gone.append(m)
	for at in flat:
		var out := MeshInstance3D.new()
		out.mesh = (flat[at] as SurfaceTool).commit()
		out.material_override = flat_material()
		out.name = "Flat"
		root.add_child(out)
	for key in groups:
		var st: SurfaceTool = groups[key]
		var out := MeshInstance3D.new()
		out.mesh = st.commit()
		out.material_override = key[0]
		out.name = "Merged"
		root.add_child(out)
	for m in gone:
		m.get_parent().remove_child(m)
		m.free()
	return gone.size()


## Where each copy in a batch stands. Asking the batch itself is slow on a phone and, without a window (tests), always answers
## "the middle of the map", so whoever makes a batch of things you can bump into leaves the list in its "spots".
static func spots(m: MultiMeshInstance3D) -> Array:
	if m.has_meta("spots"):
		return m.get_meta("spots")
	var out := []
	for i in m.multimesh.instance_count:
		out.append(m.multimesh.get_instance_transform(i))
	return out


const PATCH := 36.0

## Many copies of one plant. Big ones (trees) are planted in patches instead of as one lot. One lot is drawn whole if any of it is in view, and
## as finely as its nearest plant: Orlov drew all 120 of its great trees, a million triangles, whichever way you looked.
## Patches out of view are skipped, far ones are drawn simpler.
static func plant(parent: Node3D, mesh: Mesh, xfs: Array[Transform3D], mat: Material = null, at := Vector3.INF) -> Array:
	var tris := 0
	for i in mesh.get_surface_count():
		var n: int = (mesh as ArrayMesh).surface_get_array_index_len(i) if mesh is ArrayMesh else 0
		tris += n / 3
	var big := tris > 1500  # little flowers and grass cost less as one lot than as a draw call for each patch
	var cells := {}
	for xf in xfs:
		var c := Vector2i(floori(xf.origin.x / PATCH), floori(xf.origin.z / PATCH)) if big else Vector2i.ZERO
		if not cells.has(c):
			cells[c] = []
		cells[c].append(xf)
	var out := []
	for c in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[c].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, cells[c][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.set_meta("spots", cells[c])
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
		if at != Vector3.INF:
			mmi.global_position = at
		out.append(mmi)
	return out


## A shared textured material for big surfaces: "tiles", "carpet", "planks", "panels",
## "concrete", "asphalt", "rock", and outdoors "grass", "sand", "dirt", "cobble". The texture is mapped in world space, so merged and
## stretched boxes all get the same, correctly sized pattern. Don't change what this returns.
static func surface(kind: String, col: Color, rough := 0.9) -> Material:
	var key := ["surface", kind, col, rough, pbr, dry]
	if _mats.has(key):
		return _mats[key]
	if pbr and PBR_SCALE.has(kind):
		_mats[key] = real(kind, col, rough)
		_mats[key].set_meta("kind", kind)
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.set_meta("kind", kind)
	m.albedo_color = col
	m.roughness = rough
	m.albedo_texture = _surface_texture(kind)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	var metres: float = {"tiles": 3.2, "carpet": 1.5, "planks": 4.0, "panels": 2.4, "concrete": 4.0, "asphalt": 5.0, "rock": 3.0, "grass": 6.0, "sand": 5.0, "dirt": 5.0, "cobble": 3.0, "rooftiles": 2.2, "bricks": 1.6, "plaster": 3.0}.get(kind, 3.0)
	m.uv1_scale = Vector3.ONE / metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.set_meta("dye", col)
	m.set_meta("paint", [kind, "plain", snappedf(rough, 0.01)])
	m.set_meta("shine", rough)
	_mats[key] = m
	return m


static func _surface_texture(kind: String) -> Texture2D:
	var key := "tex_" + kind
	if _mats.has(key):
		return _mats[key]
	const S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = kind.hash()
	n.frequency = 0.06
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var tile_tone := {}
	for y in S:
		for x in S:
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5  # 0..1 blotches (not seamless; only faint)
			var g := 1.0
			match kind:
				"tiles":
					var cx := x / 32
					var cy := y / 32
					var k := Vector2i(cx, cy)
					if not tile_tone.has(k):
						tile_tone[k] = rng.randf_range(0.92, 1.0)
					g = tile_tone[k] - v * 0.04
					if x % 32 < 2 or y % 32 < 2:
						g = 0.62  # grout
				"carpet":
					g = 0.84 + rng.randf() * 0.16 - v * 0.05
				"planks":
					var row := y / 16
					if not tile_tone.has(row):
						tile_tone[row] = rng.randf_range(0.82, 1.0)
					var off: int = (row * 37) % S
					g = tile_tone[row] - absf(sin((x + off) * 0.21 + v * 3.0)) * 0.06
					if y % 16 == 0 or (x + off) % 64 == 0:
						g = 0.55  # gaps between boards
				"panels":
					g = 0.95 - v * 0.05
					if x % 32 < 2:
						g = 0.7  # grooves
					elif x % 32 < 4:
						g = 1.06  # lit edge
					if y > S * 0.68 and y < S * 0.7:
						g = 0.72  # dado rail
				"concrete":
					g = 0.86 + v * 0.12 + rng.randf() * 0.04
				"asphalt":
					g = 0.8 + rng.randf() * 0.25 + v * 0.08
				"rock":
					var w := n.get_noise_2d(x * 2.0, y * 2.0) * 0.5 + 0.5
					g = 0.72 + v * 0.2 + w * 0.12
				"rooftiles":
					# overlapping rows of round-bottomed clay tiles, each a little different
					var row := y / 16
					var xx := x + (row % 2) * 8
					var k := Vector2i(xx / 16, row)
					if not tile_tone.has(k):
						tile_tone[k] = rng.randf_range(0.8, 1.0)
					var fx := float(xx % 16) / 16.0 - 0.5
					var fy := float(y % 16) / 16.0
					var curve := 0.82 + 0.18 * sqrt(maxf(0.0, 1.0 - 4.0 * fx * fx))  # rounded lower lip
					g = tile_tone[k] * (0.78 + fy * 0.26) - v * 0.05
					if fy > curve or absf(fx) > 0.47:
						g = 0.42  # shadow under the next row and between tiles
				"bricks":
					var row := y / 8
					var xx := x + (row % 2) * 12
					var k := Vector2i(xx / 24, row)
					if not tile_tone.has(k):
						tile_tone[k] = rng.randf_range(0.78, 1.0)
					g = tile_tone[k] - v * 0.06 + rng.randf() * 0.04
					if y % 8 == 0 or xx % 24 == 0:
						g = 1.12  # pale mortar
				"plaster":
					g = 0.9 + v * 0.08 + rng.randf() * 0.025 - (0.06 if n.get_noise_2d(x * 3.0, y * 3.0) > 0.45 else 0.0)
			g = clampf(g, 0.0, 1.0)
			var tint := Color(g, g, g)
			match kind:
				"grass":
					# patches of yellow-green and blue-green, with little blade flecks
					var w := n.get_noise_2d(x * 0.5, y * 0.5) * 0.5 + 0.5
					var fleck := 1.0 + (0.18 if rng.randf() < 0.12 else 0.0) - (0.15 if rng.randf() < 0.08 else 0.0)
					tint = Color(0.85 + w * 0.3, 0.92 + v * 0.16, 0.8 + (1.0 - w) * 0.2) * (0.78 + v * 0.22) * fleck
				"sand":
					var rip := sin((x + v * 18.0) * 0.35) * 0.04
					tint = Color(1, 1, 1) * (0.9 + v * 0.08 + rip + rng.randf() * 0.05)
				"dirt":
					tint = Color(1.0, 0.96, 0.92) * (0.72 + v * 0.22 + rng.randf() * 0.08 - (0.12 if rng.randf() < 0.04 else 0.0))
				"cobble":
					var row := y / 16
					var xx := x + (row % 2) * 8
					var cx := xx % 16
					var cy := y % 16
					var edge := mini(mini(cx, 16 - cx), mini(cy, 16 - cy))
					var stone := 0.8 + n.get_noise_2d(float(xx / 16) * 37.0, float(row) * 37.0) * 0.25
					tint = Color(1, 1, 1) * (0.5 if edge < 2 else stone - (0.08 if edge < 3 else 0.0))
			img.set_pixel(x, y, Color(clampf(tint.r, 0, 1), clampf(tint.g, 0, 1), clampf(tint.b, 0, 1)))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_mats[key] = tex
	return tex



# ---------- flat colours: one material for every plain and glowing colour ----------

const FLAT_SHADER := """
shader_type spatial;
render_mode cull_back;
void fragment() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 c = COLOR.rgb;
#else
	vec3 c = pow(COLOR.rgb, vec3(2.2));
#endif
	ALBEDO = c;
	ROUGHNESS = UV2.y;
	METALLIC = COLOR.a;
	EMISSION = c * UV2.x;
}
"""
static var _flat_mat: ShaderMaterial


static func flat_material() -> ShaderMaterial:
	if _flat_mat == null:
		_flat_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = FLAT_SHADER
		_flat_mat.shader = sh
	return _flat_mat


## A material whose look is just a colour (maybe glowing in that colour): no texture, no
## see-through, no rim, emission the same colour as the albedo.
static func _flat_ok(mat: Material) -> bool:
	if not (mat is StandardMaterial3D):
		return false
	var m: StandardMaterial3D = mat
	if m.albedo_texture or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.rim_enabled or m.vertex_color_use_as_albedo:
		return false
	if m.emission_enabled and not m.emission.is_equal_approx(m.albedo_color):
		return false
	return true


static func _flat_add(flat: Dictionary, at: Vector2i, mesh: Mesh, xf: Transform3D, mat: StandardMaterial3D) -> void:
	var st: SurfaceTool = flat.get(at)
	if st == null:
		st = SurfaceTool.new()
		flat[at] = st
	var src := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = src[Mesh.ARRAY_NORMAL]
	arr[Mesh.ARRAY_INDEX] = src[Mesh.ARRAY_INDEX]
	var col := mat.albedo_color
	col.a = mat.metallic
	var cs := PackedColorArray()
	cs.resize(vs.size())
	cs.fill(col)
	arr[Mesh.ARRAY_COLOR] = cs
	var u2 := PackedVector2Array()
	u2.resize(vs.size())
	u2.fill(Vector2(mat.emission_energy_multiplier if mat.emission_enabled else 0.0, mat.roughness))
	arr[Mesh.ARRAY_TEX_UV2] = u2
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(am, 0, xf)


# ---------- real materials ----------

## How many metres one repeat of each set covers, how strongly its colour detail shows
## (0 = flat tint, 1 = the photo's full contrast), and whether rain lies on it.
const PBR_SCALE := {
	"marble": [3.0, 0.7, false], "parquet": [2.0, 0.8, false], "planks": [2.6, 0.8, false],
	"tiles": [2.4, 0.6, false], "concrete": [4.0, 0.7, false], "plaster": [3.0, 0.5, false],
	"panels": [2.4, 0.7, false], "ashlar": [3.6, 0.6, false], "rock": [3.0, 0.8, true],
	"cobble": [2.4, 0.8, true], "sand": [3.0, 0.7, true], "dirt": [3.0, 0.7, true],
	"grass": [3.0, 0.7, false], "rooftiles": [2.2, 0.8, true], "bricks": [2.0, 0.7, true],
	"carpet": [1.2, 0.6, false], "asphalt": [4.0, 0.6, true],
}
const PBR_SET := {"asphalt": "concrete"}  # kinds that borrow another kind's textures
static var _surface_shader: Shader
static var _puddles: Texture2D

const SURFACE_CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 0.8;
uniform float inv_metres = 0.33;
uniform float detail = 0.7;
uniform float wet = 0.0;
uniform bool use_normal = true;
uniform bool painted = false;  // joined pieces of many colours: the tint and the shine come with the mesh
uniform bool wide = false;  // open ground: break up the repeats
uniform sampler2D tex_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D puddles : filter_linear_mipmap, repeat_enable;
global uniform sampler2D land_map : filter_linear_mipmap, repeat_disable;
global uniform vec4 land_rect;
global uniform sampler2D sun_map : filter_linear, repeat_disable;
global uniform vec4 sun_rect;
global uniform vec4 sun_shade;
varying vec3 wpos;
varying vec3 wnrm;
varying vec4 look;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	look = vec4(tint.rgb, rough);
	if (painted) {
		look = COLOR;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		look.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
#endif
	}
}

void fragment() {
	// box projection: one texture read per map, along the face's main axis
	vec3 an = abs(wnrm);
	vec2 uv;
	vec3 t;
	vec3 b;
	if (an.y >= an.x && an.y >= an.z) {
		uv = wpos.xz;
		t = vec3(1.0, 0.0, 0.0);
		b = vec3(0.0, 0.0, -1.0);
	} else if (an.x >= an.z) {
		uv = vec2(wpos.z * sign(wnrm.x), -wpos.y);
		t = vec3(0.0, 0.0, sign(wnrm.x));
		b = vec3(0.0, 1.0, 0.0);
	} else {
		uv = vec2(-wpos.x * sign(wnrm.z), -wpos.y);
		t = vec3(-sign(wnrm.z), 0.0, 0.0);
		b = vec3(0.0, 1.0, 0.0);
	}
	uv *= inv_metres;
	vec3 a = texture(tex_a, uv).rgb * 2.0;
	float grain = detail;
	if (wide) {
		// the same picture again, five times bigger and turned, so no two metres match; and the
		// fine grain fades out with distance, or it lines up into a plaid
		vec3 big = texture(tex_a, vec2(uv.x * 0.17 + uv.y * 0.09, uv.y * 0.17 - uv.x * 0.09)).rgb;
		float d = length(VERTEX);
		grain *= mix(1.0, 0.25, smoothstep(12.0, 60.0, d));
		a = mix(a, a * (0.55 + big.g * 0.9), 0.6);
	}
	vec3 col = look.rgb * mix(vec3(1.0), a, grain);
	if (wide) {
		float roll = sin(wpos.x * 0.047 + sin(wpos.z * 0.031) * 2.1) * sin(wpos.z * 0.053 + 1.7);
		col *= vec3(1.0 + 0.09 * roll, 1.0 + 0.05 * roll, 1.0 - 0.05 * roll);
	}
	float r = look.a;
	vec3 n = wnrm;
	if (use_normal) {
		vec3 nt = texture(tex_n, uv).rgb;
		r = clamp(look.a * mix(1.0, nt.b * 2.0, 0.45), 0.04, 1.0);  // the shine varies, but gently
		vec2 d = nt.rg * 2.0 - 1.0;
		n = normalize(wnrm + (t * d.x + b * d.y) * 0.55);
	}
	if (wet > 0.0) {
		// rain on the ground: the whole surface a little darker and glossier, and puddles in
		// the low spots that go dark, smooth and flat and mirror the moon and the lamps
		float up = smoothstep(0.7, 0.95, wnrm.y);
		float p = texture(puddles, wpos.xz * 0.035).r;
		float pud = smoothstep(0.52, 0.6, p) * up * wet;
		float damp = wet * (0.55 + 0.45 * up);
		col *= mix(1.0, 0.62, damp);
		col *= mix(1.0, 0.55, pud);
		r = mix(r, r * 0.45, damp);
		r = mix(r, 0.03, pud);
		n = normalize(mix(n, wnrm, pud));
	}
	if (wnrm.y > 0.7 && wpos.y < 0.3 && wpos.y > -0.3) {
		// nature.gd: the sun's shadows, and a soft dark foot round everything that stands here
		vec2 lu = (wpos.xz - land_rect.xy) / land_rect.zw;
		if (lu.x > 0.0 && lu.y > 0.0 && lu.x < 1.0 && lu.y < 1.0) {
			col *= 1.0 - 0.5 * smoothstep(0.05, 0.9, textureLod(land_map, lu, 1.6).b);
		}
		vec2 su = (wpos.xz - sun_rect.xy) / sun_rect.zw;
		vec2 edge = smoothstep(vec2(0.5), vec2(0.42), abs(su - 0.5));
		col *= mix(vec3(1.0), sun_shade.rgb, texture(sun_map, su).r * sun_shade.a * edge.x * edge.y);
	}
	ALBEDO = col;
	ROUGHNESS = r;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
"""


## A material from a real texture set: the room's own colour, with the set's grain, veins,
## grout and bumps on top, and its roughness (the shine) varying across the surface.
static func real(kind: String, col: Color, rough := 0.8, wet := -1.0) -> ShaderMaterial:
	if _surface_shader == null:
		_surface_shader = Shader.new()
		_surface_shader.code = SURFACE_CODE
	var set_name: String = PBR_SET.get(kind, kind)
	var spec: Array = PBR_SCALE.get(kind, [3.0, 0.7, false])
	var folder := "512" if lite else "1k"
	var m := ShaderMaterial.new()
	m.shader = _surface_shader
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("inv_metres", 1.0 / spec[0])
	m.set_shader_parameter("detail", spec[1])
	m.set_shader_parameter("tex_a", load("res://assets/mat/%s/%s_a.jpg" % [folder, set_name]))
	m.set_shader_parameter("tex_n", load("res://assets/mat/%s/%s_n.jpg" % [folder, set_name]))
	m.set_shader_parameter("use_normal", not lite)
	m.set_shader_parameter("wide", kind in ["grass", "dirt", "sand"])
	var w: float = wet if wet >= 0.0 else (0.8 if spec[2] and not dry else 0.0)
	m.set_shader_parameter("wet", w)
	if w > 0.0:
		m.set_shader_parameter("puddles", _puddle_tex())
	m.set_meta("tint", col)
	m.set_meta("dye", col)
	m.set_meta("paint", [kind, w, lite])
	m.set_meta("shine", rough)
	return m


## One material for a whole kind of surface, whatever its colours: joined pieces carry those in the mesh. Each tint of
## plaster or stone used to be a draw call of its own in every part of a level.
static func _painted(m: Material) -> Material:
	var key := ["painted", m.get_meta("paint")]
	if not _mats.has(key):
		var p: Material = m.duplicate()
		if p is ShaderMaterial:
			p.set_shader_parameter("painted", true)
		else:
			p.albedo_color = Color.WHITE
			p.vertex_color_use_as_albedo = true
			p.vertex_color_is_srgb = true
		_mats[key] = p
	return _mats[key]


static func _paint_add(st: SurfaceTool, mesh: Mesh, xf: Transform3D, m: Material) -> void:
	var src := mesh.surface_get_arrays(0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		arr[k] = src[k]
	var col: Color = m.get_meta("dye")
	col.a = m.get_meta("shine")
	var cs := PackedColorArray()
	cs.resize((src[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cs.fill(col)
	arr[Mesh.ARRAY_COLOR] = cs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(am, 0, xf)


## Kenney's castle kit paints every piece from one small palette. This keeps those colours
## (blue roofs, red flags) but lays real cut-stone grain over the stony ones, in world space,
## and tones their toy-pink sand down towards real stone.
const KIT_STONE_CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D colormap : source_color, filter_linear_mipmap;
uniform sampler2D detail_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float inv_metres = 0.28;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = texture(colormap, UV).rgb;
	vec3 w = abs(wnrm);
	w /= (w.x + w.y + w.z);
	vec3 p = wpos * inv_metres;
	float d = dot(texture(detail_tex, p.zy).rgb, vec3(0.333)) * w.x
		+ dot(texture(detail_tex, p.xz).rgb, vec3(0.333)) * w.y
		+ dot(texture(detail_tex, p.xy).rgb, vec3(0.333)) * w.z;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 g = c;
#else
	vec3 g = pow(c, vec3(1.0 / 2.2));  // judge the colour as it looks
#endif
	float hi = max(g.r, max(g.g, g.b));
	float sat = hi - min(g.r, min(g.g, g.b));
	float stone = (g.r >= g.g && g.g >= g.b && sat < 0.45 && hi > 0.4) ? 1.0 : 0.0;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l) * vec3(1.05, 1.0, 0.92), 0.75 * stone);
	c *= mix(1.0, d / 0.5, mix(0.25, 0.85, stone));
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
"""
static var _kit_shader: Shader


## The stone version of a castle-kit material (cached per original).
static func kit_stone(base: Material) -> Material:
	var key := ["kit_stone", base, lite]
	if _mats.has(key):
		return _mats[key]
	var out := base
	if base is BaseMaterial3D and (base as BaseMaterial3D).albedo_texture:
		if _kit_shader == null:
			_kit_shader = Shader.new()
			_kit_shader.code = KIT_STONE_CODE
		var m := ShaderMaterial.new()
		m.shader = _kit_shader
		m.set_shader_parameter("colormap", (base as BaseMaterial3D).albedo_texture)
		m.set_shader_parameter("detail_tex", load("res://assets/mat/%s/ashlar_a.jpg" % ("512" if lite else "1k")))
		out = m
	_mats[key] = out
	return out


## Give every mesh under root that came from the castle kit its stone material.
static func stone_kit(root: Node, path: String) -> void:
	if not pbr or not path.begins_with("castle/"):
		return
	var list: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		list.append(root)
	for mi in list:
		var m: MeshInstance3D = mi
		if m.mesh and m.mesh.get_surface_count() == 1:
			m.material_override = kit_stone(m.material_override if m.material_override else m.get_active_material(0))


static func _puddle_tex() -> Texture2D:
	if _puddles == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 0.012
		n.fractal_octaves = 3
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = n
		t.generate_mipmaps = true
		_puddles = t
	return _puddles
