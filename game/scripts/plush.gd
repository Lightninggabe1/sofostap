class_name Plush
extends RefCounted
## Builds stand-in plush characters out of soft shapes until the real
## TRELLIS models are ready. Models face -Z (Godot's forward).
## Every model has a "pivot" (at hip height, for rolls and falls) holding a "body".


static func fabric(color: Color, rim := 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic = 0.0
	m.rim_enabled = true  # soft fabric sheen around the edges
	m.rim = rim
	m.rim_tint = 0.35
	return m


static func gloss(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.2
	return m


static func blob(parent: Node3D, mat: Material, pos: Vector3, scl: Vector3, segments := 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = segments
	s.rings = int(segments / 2.0)
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func capsule(parent: Node3D, mat: Material, pos: Vector3, radius: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 16
	c.rings = 6
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _frame(root: Node3D, hip: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position.y = hip
	root.add_child(pivot)
	var body := Node3D.new()
	body.name = "Body"
	body.position.y = -hip
	pivot.add_child(body)
	root.set_meta("pivot", pivot)
	root.set_meta("body", body)
	return body


## Ellen and the other Jellycat rabbits.
static func make_rabbit(fur_col: Color) -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.3)
	var fur := fabric(fur_col)
	var pale := fabric(fur_col.lightened(0.4))
	var inner := fabric(Color(0.94, 0.74, 0.72))
	var eye := gloss(Color(0.03, 0.03, 0.05))
	blob(body, fur, Vector3(0, 0.27, 0), Vector3(0.21, 0.25, 0.19))
	blob(body, pale, Vector3(0, 0.25, -0.12), Vector3(0.13, 0.16, 0.08))
	var head := Node3D.new()
	head.position = Vector3(0, 0.57, 0)
	body.add_child(head)
	blob(head, fur, Vector3.ZERO, Vector3(0.17, 0.155, 0.155))
	blob(head, pale, Vector3(0, -0.045, -0.115), Vector3(0.07, 0.05, 0.05))
	blob(head, eye, Vector3(-0.062, 0.025, -0.135), Vector3(0.022, 0.026, 0.012), 12)
	blob(head, eye, Vector3(0.062, 0.025, -0.135), Vector3(0.022, 0.026, 0.012), 12)
	blob(head, fabric(Color(0.48, 0.3, 0.3)), Vector3(0, -0.025, -0.163), Vector3(0.016, 0.011, 0.01), 10)
	var ears: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(side * 0.07, 0.1, 0.01)
		head.add_child(ear)
		var e := capsule(ear, fur, Vector3(0, 0.19, 0), 0.05, 0.4)
		e.scale = Vector3(1, 1, 0.45)
		var ei := capsule(ear, inner, Vector3(0, 0.19, -0.02), 0.03, 0.31)
		ei.scale = Vector3(1, 1, 0.2)
		ear.rotation = Vector3(0.15, 0, side * -0.22)
		ears.append(ear)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.19, 0.38, 0)
		body.add_child(arm)
		capsule(arm, fur, Vector3(0, -0.09, 0), 0.045, 0.2)
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	var feet: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var foot := Node3D.new()
		foot.position = Vector3(side * 0.1, 0.06, 0)
		body.add_child(foot)
		blob(foot, fur, Vector3(0, 0, -0.04), Vector3(0.075, 0.055, 0.11))
		feet.append(foot)
	blob(body, fabric(Color(1, 1, 1)), Vector3(0, 0.16, 0.19), Vector3(0.06, 0.06, 0.06), 12)
	root.set_meta("head", head)
	root.set_meta("ears", ears)
	root.set_meta("arms", arms)
	root.set_meta("feet", feet)
	return root


## Tonkinese guard. All soldiers are Pokémon in looks; this is a round stand-in
## until their models exist. Returns the body material so the AI can flash it.
static func make_guard(elite: bool) -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.35)
	var skin := fabric(Color(0.3, 0.42, 0.3) if not elite else Color(0.2, 0.28, 0.24))
	var belly := fabric(Color(0.86, 0.8, 0.6))
	var gold := fabric(Color(0.85, 0.66, 0.2), 0.3)
	gold.roughness = 0.5
	gold.metallic = 0.6
	var eye := gloss(Color(0.03, 0.03, 0.05))
	blob(body, skin, Vector3(0, 0.36, 0), Vector3(0.27, 0.31, 0.25))
	blob(body, belly, Vector3(0, 0.32, -0.15), Vector3(0.17, 0.2, 0.1))
	var head := Node3D.new()
	head.position = Vector3(0, 0.78, 0)
	body.add_child(head)
	blob(head, skin, Vector3.ZERO, Vector3(0.19, 0.17, 0.17))
	blob(head, eye, Vector3(-0.07, 0.01, -0.15), Vector3(0.025, 0.03, 0.012), 12)
	blob(head, eye, Vector3(0.07, 0.01, -0.15), Vector3(0.025, 0.03, 0.012), 12)
	# gold helmet with a green powder badge: Tonkinese colours
	blob(head, gold, Vector3(0, 0.07, 0.01), Vector3(0.2, 0.12, 0.19))
	var badge := StandardMaterial3D.new()
	badge.albedo_color = Color(0.2, 1.0, 0.5)
	badge.emission_enabled = true
	badge.emission = Color(0.25, 1.0, 0.55)
	badge.emission_energy_multiplier = 2.5
	blob(head, badge, Vector3(0, 0.1, -0.18), Vector3(0.035, 0.035, 0.015), 12)
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.26, 0.5, 0)
		body.add_child(arm)
		capsule(arm, skin, Vector3(0, -0.12, 0), 0.065, 0.28)
		blob(arm, skin, Vector3(0, -0.27, 0), Vector3(0.08, 0.08, 0.08), 12)
		arm.rotation = Vector3(0, 0, side * 0.4)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		blob(body, skin, Vector3(side * 0.13, 0.07, -0.03), Vector3(0.1, 0.07, 0.13))
	if elite:
		for side in [-1.0, 1.0]:
			blob(body, gold, Vector3(side * 0.24, 0.6, 0), Vector3(0.12, 0.07, 0.12))
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("skin", skin)
	return root
