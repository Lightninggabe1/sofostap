extends Node3D
## The enemy soldiers, close up or lined up. Needs a window:
## Godot --path game --resolution 1500x1000 --rendering-method gl_compatibility res://tools/foe_look.tscn -- <out.png> <what> [yaw]
## what: an army and rank ("tonkinese0", "wilden2"), or "kinds". A number after the yaw: only that one, close up.


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var yaw := float(args[2]) if args.size() > 2 else 0.5
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.36, 0.37, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.86, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	for r in [[Vector3(-0.8, PI + 0.7, 0), 1.25, Color(1, 0.95, 0.86)], [Vector3(-0.4, -0.5, 0), 0.5, Color(0.7, 0.8, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = r[0]
		sun.light_energy = r[1]
		sun.light_color = r[2]
		sun.shadow_enabled = r[1] > 1.0
		add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_.mesh = pm
	floor_.material_override = Perf.mat(Color(0.30, 0.29, 0.27))
	add_child(floor_)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	var what: String = args[1]
	var army := what.rstrip("0123456789")
	var row := []
	if army == "kinds":  # the four ways of fighting, for each army
		for a in ["tonkinese", "tinselnee", "sary", "wilden"]:
			for k in ["ranged", "shield"]:
				row.append(Trooper.make(a, 0, k, 1, 0))
		row.append(Trooper.make("tonkinese", 0, "scientist", 6, 0))
		row.append(Trooper.make("beast", 0, "melee", 0, 0))
	elif army == "named":  # the Tonkinese everybody knows
		for t in ["KING GRUMBOLD IV", "CHAMPION GOLDHORN", "GUARD CAPTAIN", "THE COMMANDER", "COMMODORE CRABBE", "FIRST MATE SHELLY"]:
			row.append(Trooper.named(t, 3))
	elif army == "tin_named":
		for t in ["GENERAL RIVETT", "DEMOLITION-MAJOR BRASK", "CAPTAIN BOLT", "SERGEANT COGG", "SERGEANT OVERTIME"]:
			row.append(Trooper.named(t, 3))
	else:
		var rank := int(what.substr(army.length()))
		for n in (Trooper.ROSTER[army][rank] as Array).size():
			row.append(Trooper.make(army, rank, "melee", n, n))
	if args.size() > 3:  # just one, close up
		row = [row[int(args[3])]]
	var across := ceili(row.size() / 2.0) if row.size() > 6 else row.size()
	for i in row.size():
		add_child(row[i])
		row[i].position = Vector3(((across - 1) * 0.5 - i % across) * 0.78, 0, (i / across) * 1.25)
		if i >= across:
			row[i].position.y = 0.62
			var box := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.8, 0.62, 0.9)
			box.mesh = bm
			box.material_override = Perf.mat(Color(0.25, 0.24, 0.23))
			add_child(box)
			box.position = row[i].position - Vector3(0, 0.31, 0)
		row[i].rotation.y = yaw
	cam.fov = 26
	if row.size() == 1:
		cam.look_at_from_position(Vector3(0, 0.95, -1.7), Vector3(0, 0.80, 0))
	else:
		var far := maxf(across * 0.78 * 1.45, 3.2)
		cam.look_at_from_position(Vector3(0, 1.15 if row.size() > across else 0.9, -far), Vector3(0, 0.98 if row.size() > across else 0.62, 0))
	cam.make_current()
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
