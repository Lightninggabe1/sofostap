extends SceneTree
## Makes phone-weight copies of the TRELLIS scans: models/<name>_lite.res (mesh, ~12k triangles)
## and models/<name>_lite.scn (the whole scan with that mesh; the web build ships only these).
## Run: Godot --headless --path game -s res://tools/slim_scans.gd

const TARGET := 12000


func _init() -> void:
	for name in ["sheepy", "waddle"]:
		var sc: Node = load("res://models/%s.glb" % name).instantiate()
		var mis := sc.find_children("*", "MeshInstance3D", true, false)
		var src: Mesh = mis[0].mesh
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr: Array = src.surface_get_arrays(s)
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_material(s))
			im.generate_lods(25.0, 60.0, [])
			var full: int = arr[Mesh.ARRAY_INDEX].size() / 3
			var best: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for l in im.get_surface_lod_count(0):
				var idx: PackedInt32Array = im.get_surface_lod_indices(0, l)
				best = idx
				if idx.size() / 3 <= TARGET:
					break
			# drop unused vertices so the phone doesn't transform them
			var remap := {}
			var keep: PackedInt32Array = []
			for i in best:
				if not remap.has(i):
					remap[i] = keep.size()
					keep.append(i)
			var na := []
			na.resize(Mesh.ARRAY_MAX)
			for k in Mesh.ARRAY_MAX:
				var a = arr[k]
				if a == null or k == Mesh.ARRAY_INDEX:
					continue
				var per: int = a.size() / arr[Mesh.ARRAY_VERTEX].size()
				var b = a.duplicate()
				b.resize(keep.size() * per)
				for j in keep.size():
					for p in per:
						b[j * per + p] = a[keep[j] * per + p]
				na[k] = b
			var ni := PackedInt32Array()
			ni.resize(best.size())
			for j in best.size():
				ni[j] = remap[best[j]]
			na[Mesh.ARRAY_INDEX] = ni
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
			print("%s surface %d: %d -> %d tris, %d verts" % [name, s, full, ni.size() / 3, keep.size()])
		ResourceSaver.save(out, "res://models/%s_lite.res" % name)
		# a whole ready-to-use scene too, so phones never have to load the full scan at all
		mis[0].mesh = load("res://models/%s_lite.res" % name)
		sc.scene_file_path = ""  # pack it as its own scene, not as a link back to the .glb
		var ps := PackedScene.new()
		ps.pack(sc)
		ResourceSaver.save(ps, "res://models/%s_lite.scn" % name)
		sc.free()
	quit()
