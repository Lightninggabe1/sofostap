## Snorlax's body: Brumbo's shape from models_src/snorlax.py, in three pieces (body, and each arm on its own
## shoulder) so the arms can swing. Looks only: the name, stats and moves stay Snorlax's.
extends RefCounted

const K := 0.316  # model units to game units
const LIFT := Vector3(0, 0.042, 0)  # the model's feet are at -0.042; this lifts them onto the floor
const HEAD_AT := Vector3(0, 2.02, -0.12)
const HEAD_SCALE := Vector3(0.78, 0.70, 0.74)
const SHOULDER := {"arm_l": Vector3(-0.80, 1.55, -0.15), "arm_r": Vector3(0.80, 1.55, -0.15)}

static var _mat: StandardMaterial3D


## One material for every piece: the fleece, with the model's own vertex colours as the albedo.
static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = Plush.fabric(Color.WHITE).duplicate()
		_mat.vertex_color_use_as_albedo = true
	return _mat


static func build() -> Node3D:
	var root := Node3D.new()
	var body := Plush._frame(root, 0.3)
	var scene: Node = (load("res://models/parts/snorlax_toy.glb") as PackedScene).instantiate()
	var mat := _material()

	var body_mesh := _piece(scene, "body")
	body_mesh.scale = Vector3.ONE * K
	body_mesh.position = LIFT * K
	body_mesh.material_override = mat
	body.add_child(body_mesh)

	var arms: Array[Node3D] = []
	for arm_name in ["arm_l", "arm_r"]:  # toy.gd swings arms[0] (left) and arms[1] (right)
		var joint := Node3D.new()
		joint.name = arm_name
		joint.position = (SHOULDER[arm_name] + LIFT) * K
		body.add_child(joint)
		var arm_mesh := _piece(scene, arm_name)
		arm_mesh.scale = Vector3.ONE * K  # the arm's vertices are already measured from its shoulder
		arm_mesh.material_override = mat
		joint.add_child(arm_mesh)
		arms.append(joint)

	var head := Node3D.new()
	head.name = "Head"
	head.position = (HEAD_AT + LIFT) * K
	body.add_child(head)
	var skull := Node3D.new()  # hats.gd reads this first child for the head's size
	skull.scale = HEAD_SCALE * K
	head.add_child(skull)

	scene.free()
	root.set_meta("arms", arms)
	root.set_meta("ears", [])
	root.set_meta("head", head)
	return root


## Takes one named piece out of the imported scene, so it can be placed on its own.
static func _piece(scene: Node, piece_name: String) -> MeshInstance3D:
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == piece_name:
			mi.get_parent().remove_child(mi)
			mi.owner = null  # it belonged to the imported scene; it is about to be added elsewhere
			return mi
	push_error("snorlax_toy.glb has no piece named %s" % piece_name)
	return MeshInstance3D.new()
