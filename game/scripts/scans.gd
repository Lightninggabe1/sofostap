extends RefCounted
## Checks any chapter can run on itself (design/chapter-checklist.md, mistakes 17 and 18).
## Chapter 5 grew its own copies; these work on any `floors` dictionary.
##   Scans.zfights(floors)          SOFO_ZFIGHT=1: opaque boxes whose faces share a plane and
##                                  overlap (they flicker). Run before merging meshes.
##   await Scans.solid_audit(node)  SOFO_SOLIDAUDIT=1: visible things you could walk into that
##                                  have nothing solid inside them.
##   Scans.spawn_check(node, pts)   points (spawns, teleports, wake spots) inside something solid.


static func zfights(floors: Dictionary) -> int:
	var faces := {}  # "axis|side|plane" -> [[aabb, label, plane, material]]
	for f in floors:
		for n in (floors[f] as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not (mi.mesh is BoxMesh) or not mi.is_visible_in_tree():
				continue
			var mat: Material = mi.material_override
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var b := mi.global_transform.basis.orthonormalized()
			if absf(absf(b.x.x) - 1.0) > 0.01 and absf(absf(b.x.z) - 1.0) > 0.01:
				continue  # not square to the world
			var bb: AABB = mi.global_transform * mi.get_aabb()
			var label := "%s %s at %s" % [f, str(bb.size.snapped(Vector3.ONE * 0.01)), str(bb.get_center().snapped(Vector3.ONE * 0.1))]
			for ax in 3:
				for sd in 2:
					if ax == 1 and sd == 0:
						continue  # undersides: nobody looks up at them
					var side: float = bb.position[ax] if sd == 0 else bb.end[ax]
					var key := "%d|%d|%d" % [ax, sd, roundi(side * 100.0)]
					if not faces.has(key):
						faces[key] = []
					faces[key].append([bb, label, side, mat])
	var found := 0
	for key in faces:
		var lst: Array = faces[key]
		if lst.size() < 2 or lst.size() > 400:
			continue
		var ax := int(key.get_slice("|", 0))
		for i in lst.size():
			for j in range(i + 1, lst.size()):
				if lst[i][3] == lst[j][3]:
					continue  # same material: no visible fight
				var a: AABB = lst[i][0]
				var c: AABB = lst[j][0]
				var area := 1.0
				for o in 3:
					if o != ax:
						area *= maxf(0.0, minf(a.end[o], c.end[o]) - maxf(a.position[o], c.position[o]))
				if area > 0.05:
					found += 1
					if found <= 200:
						print("ZFIGHT axis=%d at %.2f area=%.1f: %s  <>  %s" % [ax, lst[i][2], area, lst[i][1], lst[j][1]])
	print("ZFIGHT total ", found)
	return found


static func _solid_ok(mat: Material) -> bool:
	if mat is BaseMaterial3D:
		var b := mat as BaseMaterial3D
		return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not b.emission_enabled and b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
	return true


static func _in_character(n: Node, stop: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != stop:
		if p is CharacterBody3D:
			return true
		p = p.get_parent()
	return false


## Prints each kind of walk-through thing once with a count. Call after a physics frame.
static func solid_audit(root: Node3D) -> int:
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var probe := BoxShape3D.new()
	q.shape = probe
	var tally := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null or _in_character(mi, root) or mi.has_meta("ghostly"):
			continue
		var mat: Material = mi.material_override if mi.material_override else mi.get_active_material(0)
		if not _solid_ok(mat):
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if bb.size.y < 0.4 or minf(bb.size.x, bb.size.z) < 0.3 or maxf(bb.size.x, bb.size.z) > 30.0:
			continue
		probe.size = bb.size * 0.6
		q.transform = Transform3D(Basis(), bb.get_center())
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(bb.get_center(), bb.get_center() - Vector3(0, bb.size.y * 0.5 + 2.5, 0), 1))
		if down.is_empty():
			continue  # nobody can get to it
		var key := "%s %s" % [mi.get_parent().name, mi.mesh.resource_path.get_file() if mi.mesh.resource_path != "" else mi.mesh.get_class()]
		if not tally.has(key):
			tally[key] = [0, bb.get_center()]
		tally[key][0] += 1
	var total := 0
	for key in tally:
		total += tally[key][0]
		print("SOLIDAUDIT %4d x %s  e.g. at %s" % [tally[key][0], key, str(tally[key][1].snapped(Vector3.ONE * 0.1))])
	print("SOLIDAUDIT kinds=%d things=%d" % [tally.size(), total])
	return total


## Points a toy will be put at (named): any inside a wall, a trunk or furniture are printed.
## Is there room for a toy to stand here?
static func clear_at(root: Node3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.0
	q.shape = cap
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.75, 0))
	return root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


static func spawn_check(root: Node3D, points: Dictionary) -> int:
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.0
	q.shape = cap
	var bad := 0
	for id in points:
		var p: Vector3 = points[id]
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.75, 0))
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.6, 0), 1)).is_empty():
			bad += 1
			print("SPAWNCHECK no floor: %s at %s" % [id, str(p.snapped(Vector3.ONE * 0.1))])
			continue
		if not space.intersect_shape(q, 1).is_empty():
			bad += 1
			var near := ""
			for k in 160:  # the nearest clear spot, to move it to
				var a := p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16.0) * (0.4 + 0.4 * floorf(k / 16.0))
				if clear_at(root, a):
					near = " · clear at " + str(a.snapped(Vector3.ONE * 0.1))
					break
			print("SPAWNCHECK blocked: %s at %s%s" % [id, str(p.snapped(Vector3.ONE * 0.1)), near])
	print("SPAWNCHECK %d of %d blocked" % [bad, points.size()])
	return bad
