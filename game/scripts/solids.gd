class_name Solids
extends Node
## Everything that looks solid is solid. Chapter 5 did this for itself; this does it for every other level.
## Solids.add(chapter, floors) goes just before the level's pieces are merged: it notes every decoration big enough to bump into,
## and once the level is standing it gives each one that has nothing solid inside it a shape of its own. Left alone: grass and
## flowers, glowing and see-through things, anything that moves (meta "keep"), anything marked "ghostly", the places where you use
## something, and doorways (an arch gets its real shape, not a box that would fill it).

const SKIP := ["Door", "Window", "Shutter", "Arch", "Balcony", "Roof", "Chimney", "Banner", "Dormer", "Border"]
const SOFT := ["Grass", "Flower", "Clover", "Fern", "Plant", "Mushroom", "Petal", "Wheat", "Crop", "Leaf", "Vine", "Ivy", "Lily", "Reed"]
const A_FRAME := 160  # so many get looked at in one go

var ch
var todo := {}  # floor name -> [[size, transform, mesh or null, name]]
var bodies := {}  # "floor|cell" -> StaticBody3D
var made := 0
var wait := 2
var tally := {}


static func add(chapter: Node3D, floors: Dictionary) -> void:
	var s := Solids.new()
	s.name = "Solids"
	s.ch = chapter
	for f in floors:
		s.todo[f] = []
		for n in (floors[f] as Node3D).get_children():
			s._look_at(f, n)
	chapter.add_child(s)


func _look_at(f: String, n: Node) -> void:
	if not (n is GeometryInstance3D) or n.get_script() != null or not (n as Node3D).visible or n.has_meta("ghostly") or n.has_meta("walks"):
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			return
		var nature := mi.mesh.resource_path.contains("/nature/")
		if n.has_meta("keep") and not nature:
			return
		if _plain(mi.material_override if mi.material_override else mi.get_active_material(0)):
			_note(f, mi.mesh, mi.global_transform, nature, mi.mesh.resource_path.get_file().get_slice("::", 0))
	elif n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or mm.instance_count > 1500 or not _plain((n as GeometryInstance3D).material_override):
			return
		var label := str(n.get_meta("model", mm.mesh.resource_path.get_file().get_slice("::", 0)))
		var nature := mm.mesh.resource_path.contains("/nature/")
		for at in Perf.spots(n):
			_note(f, mm.mesh, (n as Node3D).global_transform * (at as Transform3D), nature, label)


static func _plain(mat: Material) -> bool:
	if mat is BaseMaterial3D:
		var b := mat as BaseMaterial3D
		return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not b.emission_enabled and b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat != Bank.glass()


func _note(f: String, mesh: Mesh, gx: Transform3D, nature: bool, label: String) -> void:
	for w in SKIP:
		if label.contains(w):
			return
	for w in SOFT:
		if label.contains(w) and not label.contains("Planter"):
			return
	var ab := mesh.get_aabb()
	var size := ab.size * gx.basis.get_scale()
	var b := gx.basis.orthonormalized()
	var mid := gx * ab.get_center()
	if nature and size.y > 2.5:  # a tree: only the trunk, you walk under its branches
		var w := clampf(0.12 * maxf(size.x, size.z), 0.25, 0.9)
		mid = gx * Vector3(ab.get_center().x, ab.position.y, ab.get_center().z) + Vector3(0, size.y * 0.25, 0)
		size = Vector3(w, size.y * 0.5, w)
	# how big it stands in the world, whichever way it's turned
	var tall := absf(b.x.y) * size.x + absf(b.y.y) * size.y + absf(b.z.y) * size.z
	if tall < 0.35 or minf(size.x, minf(size.y, size.z)) < 0.05 or maxf(size.x, size.z) < 0.3 or maxf(size.x, maxf(size.y, size.z)) > 40.0:
		return  # rugs, papers, rods, pictures, and the big shells (which have their own walls)
	if minf(size.x, size.z) < 0.12 and size.y < 1.0:
		return
	var exact: Mesh = null
	if not (mesh is BoxMesh) and not nature and maxf(size.x, maxf(size.y, size.z)) > 1.8:
		exact = mesh
	todo[f].append([size, Transform3D(b, mid), exact, label if label != "" else mesh.get_class(), gx])


func _physics_process(_delta: float) -> void:
	if wait > 0:
		wait -= 1
		return
	var left := A_FRAME
	var space := (ch as Node3D).get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var probe := BoxShape3D.new()
	q.shape = probe
	for f in todo.keys():
		var floor: Node3D = ch.floors[f]
		if not floor.can_process():
			continue  # a floor that's asleep has no shapes to check against: its turn comes when you get there
		var list: Array = todo[f]
		while left > 0 and not list.is_empty():
			left -= 1
			var it: Array = list.pop_back()
			var at: Transform3D = it[1]
			if _in_use(it[0], at):
				continue
			probe.size = (it[0] as Vector3) * 0.7
			q.transform = at
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty():
				continue  # there's something solid in it already
			probe.size = it[0]
			q.collision_mask = 2 | 4
			if not space.intersect_shape(q, 1).is_empty():
				continue  # somebody's standing there
			_give(f, it)
		if list.is_empty():
			todo.erase(f)
			if OS.get_environment("SOFO_SOLIDAUDIT") != "":
				print("SOLIDS %s: %d made solid so far %s" % [f, made, tally])
	if todo.is_empty():
		set_physics_process(false)


## Where you stand to use something stays clear.
func _in_use(size: Vector3, at: Transform3D) -> bool:
	var inv := at.affine_inverse()
	for s in (ch.spots if "spots" in ch else []):
		var p: Vector3 = inv * ((s["pos"] as Vector3) + Vector3(0, 0.6, 0))
		if absf(p.x) < size.x * 0.5 + 0.35 and absf(p.z) < size.z * 0.5 + 0.35 and absf(p.y) < size.y * 0.5 + 0.8:
			return true
	return false


func _give(f: String, it: Array) -> void:
	var at: Transform3D = it[1]
	var key := "%s|%d|%d" % [f, floori(at.origin.x / 32.0), floori(at.origin.z / 32.0)]
	var body: StaticBody3D = bodies.get(key)
	if body == null:
		body = StaticBody3D.new()
		body.name = "Solid"
		body.set_meta("keep", true)
		body.set_meta("prop", true)  # the minimap leaves these out
		ch.floors[f].add_child(body)
		body.global_transform = Transform3D.IDENTITY
		bodies[key] = body
	var col := CollisionShape3D.new()
	if it[2] != null:
		var faces: PackedVector3Array = (it[2] as Mesh).get_faces()
		if faces.size() > 9000:
			return
		var gx: Transform3D = it[4]
		for i in faces.size():
			faces[i] = gx * faces[i]
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(faces)
		sh.backface_collision = true
		col.shape = sh
		body.add_child(col)
	else:
		var sh := BoxShape3D.new()
		sh.size = it[0]
		col.shape = sh
		body.add_child(col)
		col.transform = at
	made += 1
	if OS.get_environment("SOFO_SOLIDAUDIT") == "all":
		print("MADE %s %s size %s at %s" % [f, it[3], (it[0] as Vector3).snapped(Vector3.ONE * 0.01), at.origin.snapped(Vector3.ONE * 0.1)])
	tally[it[3]] = tally.get(it[3], 0) + 1
