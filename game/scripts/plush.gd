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
	root.set_meta("hip", hip)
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


## William: tall teddy bear with massive fists.
static func make_teddy() -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.4)
	var fur := fabric(Color(0.48, 0.32, 0.2))
	var light := fabric(Color(0.78, 0.6, 0.42))
	var eye := gloss(Color(0.03, 0.03, 0.05))
	blob(body, fur, Vector3(0, 0.38, 0), Vector3(0.27, 0.33, 0.24))
	blob(body, light, Vector3(0, 0.36, -0.15), Vector3(0.17, 0.21, 0.1))
	var head := Node3D.new()
	head.position = Vector3(0, 0.82, 0)
	body.add_child(head)
	blob(head, fur, Vector3.ZERO, Vector3(0.21, 0.19, 0.19))
	blob(head, light, Vector3(0, -0.05, -0.15), Vector3(0.09, 0.07, 0.07))
	blob(head, eye, Vector3(-0.075, 0.035, -0.165), Vector3(0.024, 0.026, 0.012), 12)
	blob(head, eye, Vector3(0.075, 0.035, -0.165), Vector3(0.024, 0.026, 0.012), 12)
	blob(head, eye, Vector3(0, -0.02, -0.215), Vector3(0.03, 0.02, 0.018), 12)
	for side in [-1.0, 1.0]:
		blob(head, fur, Vector3(side * 0.15, 0.15, 0.01), Vector3(0.07, 0.07, 0.045))
		blob(head, light, Vector3(side * 0.15, 0.15, -0.02), Vector3(0.045, 0.045, 0.02))
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.28, 0.55, 0)
		body.add_child(arm)
		capsule(arm, fur, Vector3(0, -0.13, 0), 0.075, 0.3)
		blob(arm, fur, Vector3(0, -0.3, 0), Vector3(0.11, 0.11, 0.11))  # the massive fists
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		blob(body, fur, Vector3(side * 0.13, 0.07, -0.05), Vector3(0.11, 0.075, 0.15))
		blob(body, light, Vector3(side * 0.13, 0.06, -0.19), Vector3(0.07, 0.05, 0.02))
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	return root


## Sheepy: woolly sheep with dual blades.
static func make_sheep() -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.32)
	var wool := fabric(Color(0.93, 0.91, 0.86), 0.7)
	var face := fabric(Color(0.2, 0.18, 0.2))
	var eye := gloss(Color(0.95, 0.95, 0.95))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.8, 0.85, 0.95)
	steel.metallic = 0.9
	steel.roughness = 0.25
	# lumpy wool: a cluster of puffs
	for p in [Vector3(0, 0.3, 0), Vector3(0.1, 0.36, 0.06), Vector3(-0.1, 0.36, 0.06), Vector3(0.08, 0.22, -0.08), Vector3(-0.08, 0.22, -0.08), Vector3(0, 0.42, 0.05)]:
		blob(body, wool, p, Vector3(0.16, 0.16, 0.16), 16)
	var head := Node3D.new()
	head.position = Vector3(0, 0.62, -0.03)
	body.add_child(head)
	blob(head, face, Vector3(0, -0.02, -0.03), Vector3(0.12, 0.14, 0.13))
	for p in [Vector3(0, 0.1, 0.02), Vector3(0.07, 0.08, 0.04), Vector3(-0.07, 0.08, 0.04)]:
		blob(head, wool, p, Vector3(0.08, 0.07, 0.08), 12)
	blob(head, eye, Vector3(-0.05, 0.01, -0.14), Vector3(0.02, 0.024, 0.01), 10)
	blob(head, eye, Vector3(0.05, 0.01, -0.14), Vector3(0.02, 0.024, 0.01), 10)
	for side in [-1.0, 1.0]:
		var ear := blob(head, face, Vector3(side * 0.14, 0.0, 0.0), Vector3(0.06, 0.025, 0.035), 10)
		ear.rotation.z = side * -0.4
	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.2, 0.4, 0)
		body.add_child(arm)
		capsule(arm, face, Vector3(0, -0.09, 0), 0.04, 0.2)
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.015, 0.035, 0.36)
		blade.mesh = bm
		blade.material_override = steel
		blade.position = Vector3(0, -0.19, -0.16)
		arm.add_child(blade)
		arm.rotation = Vector3(0, 0, side * 0.35)
		arms.append(arm)
	for side in [-1.0, 1.0]:
		blob(body, face, Vector3(side * 0.09, 0.05, -0.02), Vector3(0.05, 0.05, 0.07), 10)
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	return root


## Tonkinese soldier. All soldiers are Pokémon in looks; this is a round stand-in
## until their models exist. Rank is shown by dresswear:
## 0 nothing, 1 sunglasses, 2 top hat, 3 sunglasses + top hat.
static func make_guard(rank: int) -> Node3D:
	var root := Node3D.new()
	var body := _frame(root, 0.35)
	var tones := [Color(0.34, 0.46, 0.32), Color(0.3, 0.42, 0.34), Color(0.24, 0.33, 0.28), Color(0.18, 0.26, 0.22)]
	var skin := fabric(tones[rank])
	var belly := fabric(Color(0.86, 0.8, 0.6))
	var black := gloss(Color(0.03, 0.03, 0.04))
	var eye := gloss(Color(0.03, 0.03, 0.05))
	var powder := StandardMaterial3D.new()
	powder.albedo_color = Color(0.2, 1.0, 0.5)
	powder.emission_enabled = true
	powder.emission = Color(0.25, 1.0, 0.55)
	powder.emission_energy_multiplier = 2.5
	blob(body, skin, Vector3(0, 0.36, 0), Vector3(0.27, 0.31, 0.25))
	blob(body, belly, Vector3(0, 0.32, -0.15), Vector3(0.17, 0.2, 0.1))
	blob(body, powder, Vector3(0, 0.5, -0.24), Vector3(0.03, 0.03, 0.012), 10)  # Tonkinese badge
	var head := Node3D.new()
	head.position = Vector3(0, 0.78, 0)
	body.add_child(head)
	blob(head, skin, Vector3.ZERO, Vector3(0.19, 0.17, 0.17))
	if rank == 1 or rank == 3:
		for side in [-1.0, 1.0]:
			blob(head, black, Vector3(side * 0.07, 0.015, -0.155), Vector3(0.055, 0.035, 0.015), 12)
		var bridge := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.05, 0.012, 0.012)
		bridge.mesh = bb
		bridge.material_override = black
		bridge.position = Vector3(0, 0.025, -0.165)
		head.add_child(bridge)
	else:
		blob(head, eye, Vector3(-0.07, 0.01, -0.15), Vector3(0.025, 0.03, 0.012), 12)
		blob(head, eye, Vector3(0.07, 0.01, -0.15), Vector3(0.025, 0.03, 0.012), 12)
	if rank >= 2:
		var hat := Node3D.new()
		hat.position = Vector3(0, 0.13, 0.01)
		hat.rotation.z = 0.08
		head.add_child(hat)
		var felt := fabric(Color(0.06, 0.05, 0.08), 0.25)
		for spec in [[0.21, 0.02, 0.0, felt], [0.13, 0.24, 0.13, felt], [0.133, 0.045, 0.04, powder]]:
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = spec[0]
			cyl.bottom_radius = spec[0]
			cyl.height = spec[1]
			mi.mesh = cyl
			mi.material_override = spec[3]
			mi.position.y = spec[2]
			hat.add_child(mi)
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
	root.set_meta("head", head)
	root.set_meta("arms", arms)
	root.set_meta("skin", skin)
	return root
