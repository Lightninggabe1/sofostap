class_name Perf
extends RefCounted
## Speed helpers shared by every level.
##   trim(mesh)          lowers the default (very high) segment counts of round primitives
##   merge_static(root)  bakes plain boxes/props into a few big meshes, one per material per cell
##   mat(...)            hands out one shared material per look instead of a new one per box

const CELL := 16.0  # merged meshes stay this size so each still gets its own nearby lights

static var _mats := {}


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


## One shared material per (colour, roughness, metal). Don't change what this returns.
static func mat(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var key := [col, rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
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
static func merge_static(root: Node3D) -> int:
	var inv := root.global_transform.affine_inverse()
	var groups := {}  # [material, cell] -> SurfaceTool
	var gone: Array = []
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
		var cell := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
		var key := [m.material_override, cell]
		var st: SurfaceTool = groups.get(key)
		if st == null:
			st = SurfaceTool.new()
			groups[key] = st
		st.append_from(m.mesh, 0, xf)
		gone.append(m)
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
