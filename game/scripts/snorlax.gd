extends "res://scripts/lambkin.gd"
## Snorlax's body, sewn in plush by models_src/snorlax.py. Looks only: his name, stats and moves are in toy.gd.
## Walking comes from lambkin.gd; he is slow, rolls from foot to foot, and breathes like someone asleep.

# snorlax.py reads these too, so there is one set of numbers
const HEAD_AT := Vector3(0, 0.618, -0.030)
const ARM_AT := Vector3(0.246, 0.492, -0.035)
const LEG_AT := Vector3(0.156, 0.108, -0.010)


static func build() -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/snorlax.gd").new()
	a.name = "Snorlax"
	a.kind = "snorlax"
	a.arm_at = ARM_AT
	a.hand = 0.20
	a.hip = 0.30
	a._make(root)
	root.add_child(a)
	return root


func _make(root: Node3D) -> void:
	body = Plush._frame(root, hip)
	_put(body, "body")
	head = _joint(body, HEAD_AT)
	var crown := _joint(head, Vector3(0, 0.050, -0.006))  # hats.gd reads where to sit, and how big, off a head's first child
	crown.scale = Vector3(0.232, 0.196, 0.216)
	_put(head, "head")
	pivot = body.get_parent()
	for side in [-1.0, 1.0]:
		arms.append(_pair(body, "arm", ARM_AT, side))
		legs.append(_pair(body, "leg", LEG_AT, side))
	root.set_meta("arms", arms)
	root.set_meta("head", head)
	root.set_meta("rig_anim", self)


func _physics_process(delta: float) -> void:
	super(delta)
	if delta <= 0.0 or not body.is_inside_tree():
		return
	var breath := sin(clock * 1.1)
	body.scale = Vector3(1.0 + breath * 0.008, 1.0 + breath * 0.012, 1.0 + breath * 0.014)
	head.rotation.x += 0.05 + 0.05 * sin(clock * 0.55) * (1.0 - walk)  # nodding off
	head.rotation.z += sin(stride) * 0.04 * walk
	for l in legs:  # short legs under a big belly: small steps
		l.rotation.x *= 0.55
