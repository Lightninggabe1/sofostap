extends Node3D
## Hallow Harbour's citizens in two rows, front and back. Needs a window:
## Godot --path game --rendering-method mobile --resolution 1800x1000 res://tools/citizens_look.tscn -- <out.png>

var frames := 0


func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.30, 0.31, 0.33)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.78, 0.82, 0.92)
	e.environment.ambient_light_energy = 0.5
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.65, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.4
	cam.position = Vector3(0, 1.95, 9)
	add_child(cam)
	cam.current = true
	var who = load("res://scripts/toy.gd").KITS  # Sheepy, for size
	var sh: Node3D = load("res://scripts/portraits.gd").make(who["sheepy"])
	add_child(sh)
	sh.position = Vector3(4.55, 0.05, 0)
	sh.rotation.y = PI - 0.35
	for row in 2:
		var f = load("res://scripts/ferry10.gd").new()  # only to borrow its cast
		f.ferry = Node3D.new()
		f.add_child(f.ferry)
		f._people()
		var cast: Array = [f.marrow, f.tilda, f.boy, f.wren, f.osk, f.sisters[0], f.sisters[1]] + f.crowd.slice(0, 7)
		for k in cast.size():
			var c: Node3D = cast[k]
			c.get_parent().remove_child(c)
			add_child(c)
			c.position = Vector3(-4.35 + (k % 7) * 1.28, 2.3 if k < 7 else 0.05, 0) if row == 0 else Vector3(-4.35 + (k % 7) * 1.28 + 0.55, 2.3 if k < 7 else 0.05, -1.5)
			c.rotation.y = PI - 0.35 if row == 0 else 0.5
			if row == 1:
				c.scale = Vector3.ONE * 0.62
			if c == f.wren:
				f.worn.visible = row == 1


func _process(_d: float) -> void:
	frames += 1
	if frames == 20:
		var base := 0.0
		for c in get_children():  # how tall each is, next to Sheepy
			if c is Node3D and not (c is Camera3D or c is Light3D or (c.scale.x < 0.9)):
				var top := 0.0
				for m in c.find_children("*", "MeshInstance3D", true, false):
					if m.is_visible_in_tree():
						top = maxf(top, (m.global_transform * m.get_aabb()).end.y)
				top -= c.global_position.y
				if base == 0.0:
					base = top
				print("HEIGHT %s %.2f of Sheepy's" % [c.kind if c is Citizen10 else "sheepy", top / base])
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		get_tree().quit()
