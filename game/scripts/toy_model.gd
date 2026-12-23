class_name ToyModel
extends RefCounted
## Turns a TRELLIS export into something that reads as a soft toy:
## TRELLIS marks everything ~fully metallic (which renders dark and flat) and
## lights are baked into the colours, so we drop the metal, make it fully rough,
## and add a soft fabric rim so the edges catch the light.


static var _plush_mats := {}


static func plushify(node: Node, fabric := "fleece") -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var src: Material = mi.get_active_material(s)
			if _plush_mats.has(src):
				mi.set_surface_override_material(s, _plush_mats[src])
				continue
			var m: StandardMaterial3D = src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()
			_plush_mats[src] = m
			m.metallic = 0.0
			m.metallic_texture = null
			m.roughness = 1.0
			m.roughness_texture = null
			m.rim_enabled = true
			m.rim = 0.6
			m.rim_tint = 0.4
			Plush.rounder(m)
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.cull_mode = BaseMaterial3D.CULL_BACK
			Plush.cloth(m, fabric, 9.0)
			if fabric == "fur":
				Plush.fur_shells(m)
			mi.set_surface_override_material(s, m)


## Wraps a scanned model in the same pivot/body rig as the stand-ins, so rolls,
## leans, squash and spins all still work. Scans are one solid piece, so the
## arm and ear "bones" are empty placeholders.
## yaw turns the scan to face -Z (TRELLIS isn't consistent); props: "blades" adds swords to the arm joints.
static func make_scanned(path: String, height: float, yaw := 0.0, props: Array = [], fabric := "fleece") -> Node3D:
	var root := Node3D.new()
	var hip := height * 0.4
	var pivot := Node3D.new()
	pivot.position.y = hip
	root.add_child(pivot)
	var body := Node3D.new()
	body.position.y = -hip
	pivot.add_child(body)
	# phones and the web use the slimmed copy (tools/slim_scans.gd): about a quarter of the
	# triangles, and the full scan isn't even in the web download
	var lite_scene := path.get_basename() + "_lite.scn"
	var scan: Node3D
	if (OS.has_feature("web") or OS.has_feature("mobile") or OS.get_environment("SOFO_LITE") == "1") and ResourceLoader.exists(lite_scene):
		scan = load(lite_scene).instantiate()
	else:
		scan = load(path).instantiate()
	plushify(scan, fabric)
	# TRELLIS exports are 1 unit tall, centred on the origin, facing -Z
	scan.scale = Vector3.ONE * height
	scan.position.y = height * 0.5
	scan.rotation.y = yaw
	body.add_child(scan)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * height * 0.3, height * 0.55, 0)
		body.add_child(arm)
		if props.has("blades"):
			var blade := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.015, 0.035, 0.42) * height * 1.4
			blade.mesh = bm
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color(0.82, 0.86, 0.95)
			steel.metallic = 0.9
			steel.roughness = 0.25
			blade.material_override = steel
			blade.position = Vector3(side * 0.05, -height * 0.22, -height * 0.25)
			arm.add_child(blade)
		arms.append(arm)
	root.set_meta("pivot", pivot)
	root.set_meta("body", body)
	root.set_meta("hip", hip)
	root.set_meta("arms", arms)
	root.set_meta("ears", [])
	return root
