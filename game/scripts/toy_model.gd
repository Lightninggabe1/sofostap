class_name ToyModel
extends RefCounted
## Turns a TRELLIS export into something that reads as a soft toy:
## TRELLIS marks everything ~fully metallic (which renders dark and flat) and
## lights are baked into the colours, so we drop the metal, make it fully rough,
## and add a soft fabric rim so the edges catch the light.


static func plushify(node: Node) -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var src: Material = mi.get_active_material(s)
			var m: StandardMaterial3D = src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()
			m.metallic = 0.0
			m.metallic_texture = null
			m.roughness = 1.0
			m.roughness_texture = null
			m.rim_enabled = true
			m.rim = 0.6
			m.rim_tint = 0.4
			m.cull_mode = BaseMaterial3D.CULL_BACK
			mi.set_surface_override_material(s, m)


## Wraps a scanned model in the same pivot/body rig as the stand-ins, so rolls,
## leans, squash and spins all still work. Scans are one solid piece, so the
## arm and ear "bones" are empty placeholders.
static func make_scanned(path: String, height: float) -> Node3D:
	var root := Node3D.new()
	var hip := height * 0.4
	var pivot := Node3D.new()
	pivot.position.y = hip
	root.add_child(pivot)
	var body := Node3D.new()
	body.position.y = -hip
	pivot.add_child(body)
	var scan: Node3D = load(path).instantiate()
	plushify(scan)
	# TRELLIS exports are 1 unit tall, centred on the origin, facing -Z
	scan.scale = Vector3.ONE * height
	scan.position.y = height * 0.5
	body.add_child(scan)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * height * 0.3, height * 0.55, 0)
		body.add_child(arm)
		arms.append(arm)
	root.set_meta("pivot", pivot)
	root.set_meta("body", body)
	root.set_meta("hip", hip)
	root.set_meta("arms", arms)
	root.set_meta("ears", [])
	return root
