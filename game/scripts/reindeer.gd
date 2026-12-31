extends "res://scripts/lambkin.gd"
## The bomb expert's body, from photos of the real toy, built by models_src/reindeer_finish.py: egg-round caramel
## reindeer, felt antlers, red scarf, blue nose, eyes shut happy (painted). Walking and fighting come from lambkin.gd.

# reindeer_finish.py reads these too, so there is one set of numbers
const HEAD_AT := Vector3(0, 0.655, -0.020)
const ARM_AT := Vector3(0.178, 0.505, -0.005)
const LEG_AT := Vector3(0.120, 0.120, -0.050)
const TAIL_AT := Vector3(0, 0.235, 0.215)


static func build() -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/reindeer.gd").new()
	a.name = "Reindeer"
	a.kind = "reindeer"
	a.arm_at = ARM_AT
	a.hand = 0.18
	a.hip = 0.28
	a._make(root)
	root.add_child(a)
	return root


func _make(root: Node3D) -> void:
	body = Plush._frame(root, hip)
	_put(body, "body")
	head = _joint(body, HEAD_AT)
	var crown := _joint(head, Vector3(0, 0.130, 0.0))  # hats.gd reads where to sit, and how big, off a head's first child
	crown.scale = Vector3(0.18, 0.18, 0.17)
	_put(head, "head")
	tail = _joint(body, TAIL_AT)
	_put(tail, "tail")
	pivot = body.get_parent()
	for side in [-1.0, 1.0]:
		arms.append(_pair(body, "arm", ARM_AT, side))
		legs.append(_pair(body, "leg", LEG_AT, side))
	root.set_meta("arms", arms)
	root.set_meta("head", head)
	root.set_meta("rig_anim", self)
