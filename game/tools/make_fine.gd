extends SceneTree
## Phone-weight copies of fine furniture from Horrd (horrd.com, CC0): each piece becomes one mesh with one shared material (scripts/fine.gd).
## Godot --headless --path game -s res://tools/make_fine.gd -- <folder of the original .glb files>      -> models/parts/fine/<id>.res, <id>_g.res for glass
## COLOR is the tint, COLOR.a the kind of stuff; UV is the original's; UV2 is roughness and metal (2 + n: glows n).

const PLAIN := 0.1
const WOOD := 0.3
const VELVET := 0.5
const TWEED := 0.7
const CRYSTAL := 0.9
## piece -> {the original's material: [triangles to keep, tint, kind, roughness, metal]}. Left out: what nobody can see from a metre away.
const PIECES := {
	"chaise": {"Peacock cotton velvet": [17000, Color.WHITE, VELVET, 0.8, 0.0], "Deep petrol covered buttons": [900, Color(0.03, 0.16, 0.18), PLAIN, 0.8, 0.0], "Ebony": [500, Color(0.34, 0.27, 0.25), WOOD, 0.35, 0.0]},
	"wingback": {"Moorland herringbone": [17000, Color.WHITE, TWEED, 0.88, 0.0], "Walnut": [1600, Color.WHITE, WOOD, 0.35, 0.0]},
	"secretary_desk": {"Walnut": [6500, Color.WHITE, WOOD, 0.34, 0.0], "Brass": [700, Color(0.52, 0.327, 0.15), PLAIN, 0.38, 1.0], "Burnished pulls": [2400, Color(0.72, 0.403, 0.115), PLAIN, 0.24, 1.0], "Lock recess": [100, Color(0.018, 0.006, 0.002), PLAIN, 0.6, 0.0]},
	"hourglass": {"Walnut": [1000, Color.WHITE, WOOD, 0.32, 0.0], "Bronzed recess": [300, Color(0.124, 0.051, 0.016), PLAIN, 0.43, 0.9], "Warm quartz": [900, Color(0.80, 0.68, 0.50), PLAIN, 0.84, 0.0], "Spun honey brass": [1100, Color(0.75, 0.435, 0.135), PLAIN, 0.26, 1.0]},
	"crystal_chandelier": {"Fire gilt bronze": [8500, Color(0.78, 0.50, 0.17), PLAIN, 0.24, 1.0], "Recess bronze": [900, Color(0.225, 0.093, 0.023), PLAIN, 0.33, 1.0], "Rock crystal": [6500, Color(0.99, 0.985, 0.977), CRYSTAL, 0.05, 0.0], "Blown envelope": [700, Color(1.0, 0.78, 0.48), PLAIN, 0.2, 5.0], "Beeswax": [900, Color(0.91, 0.69, 0.40), PLAIN, 0.4, 2.25]},
	"tiered_chandelier": {"Hairline antique bronze": [5000, Color(0.40, 0.235, 0.115), PLAIN, 0.3, 1.0], "Optical crystal": [7500, Color(0.994, 0.975, 0.94), CRYSTAL, 0.05, 0.0], "Warm LED ribbon": [1500, Color(1.0, 0.76, 0.46), PLAIN, 0.3, 4.4], "Nickel": [200, Color(0.6, 0.54, 0.47), PLAIN, 0.27, 1.0]},
}
const GLASS := {"hourglass": {"Blown crystal": [1800, Color.WHITE, PLAIN, 0.05, 0.0]}}


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	for id in PIECES:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(from.path_join(id + ".glb"), st) != OK:
			printerr("can't read ", id)
			continue
		var sc: Node = doc.generate_scene(st)
		_piece(sc, id, PIECES[id])
		if GLASS.has(id):
			_piece(sc, id + "_g", GLASS[id])
		sc.free()
	quit()


func _piece(sc: Node, id: String, stuff: Dictionary) -> void:
	var bits := []  # [arrays, transform, material name]
	var full := {}
	for mi in sc.find_children("*", "", true, false):
		if not (mi is MeshInstance3D or mi is ImporterMeshInstance3D):
			continue
		var m: Mesh = mi.mesh if mi is MeshInstance3D else mi.mesh.get_mesh()
		var xf := Transform3D()
		var up: Node = mi
		while up is Node3D:
			xf = up.transform * xf
			up = up.get_parent()
		for s in m.get_surface_count():
			var mat: Material = m.surface_get_material(s)
			if mat == null or not stuff.has(mat.resource_name):
				continue
			var arr := m.surface_get_arrays(s)
			bits.append([arr, Transform3D(Basis(Vector3.UP, PI)) * xf, mat.resource_name])  # fronts look along -Z, like the castle's own
			full[mat.resource_name] = full.get(mat.resource_name, 0) + arr[Mesh.ARRAY_INDEX].size() / 3
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var got := {}
	for b in bits:
		var q: Array = stuff[b[2]]
		var arr: Array = b[0]
		var share: float = minf(1.0, float(q[0]) / full[b[2]])
		var idx := _slim(arr, maxi(4, int(arr[Mesh.ARRAY_INDEX].size() / 3 * share)))
		got[b[2]] = got.get(b[2], 0) + idx.size() / 3
		var xf: Transform3D = b[1]
		var nb := xf.basis.inverse().transposed()
		var seen := {}
		for i in idx:
			if not seen.has(i):
				seen[i] = v.size()
				v.append(xf * arr[Mesh.ARRAY_VERTEX][i])
				n.append((nb * arr[Mesh.ARRAY_NORMAL][i]).normalized())
				c.append(Color(q[1], q[2]))
				uv.append(arr[Mesh.ARRAY_TEX_UV][i])
				uv2.append(Vector2(q[3], q[4]))
			ix.append(seen[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, out)
	if id != "crystal_chandelier":  # its chains break up when they are simplified any further
		im.generate_lods(40.0, 60.0, [])
	var mesh := im.get_mesh()
	mesh.resource_name = id
	ResourceSaver.save(mesh, "res://models/parts/fine/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %d corners, then %s | %s of %s | %s" % [id, ix.size() / 3, v.size(), range(im.get_surface_lod_count(0)).map(func(l): return im.get_surface_lod_indices(0, l).size() / 3), got, full, mesh.get_aabb()])


## The fewest triangles the engine's own simplifier gives without going far under what was asked.
func _slim(arr: Array, want: int) -> PackedInt32Array:
	var best: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if best.size() / 3 <= want:
		return best
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 60.0, [])
	for l in im.get_surface_lod_count(0):
		var idx := im.get_surface_lod_indices(0, l)
		print("   ", want, " -> ", idx.size() / 3) if OS.has_environment("SOFO_STEPS") else null
		if absf(log(float(idx.size()) / 3.0 / want)) < absf(log(float(best.size()) / 3.0 / want)):
			best = idx
	return best
