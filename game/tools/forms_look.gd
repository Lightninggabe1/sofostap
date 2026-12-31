extends Node3D
## A toy's moves frame by frame, from the side and behind. Needs a window:
## Godot --path game --resolution 480x480 res://tools/forms_look.tscn -- <folder> [weapon] [move ...]

const Gadgets := preload("res://scripts/gadgets.gd")
const TIMES := {"light": [0.24, 0.14, 0.34], "heavy": [0.55, 0.15, 0.5], "ability": [0.6, 0.18, 0.27], "guard": [0.3, 0.3, 0.3]}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.20, 0.23, 0.30)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	for r in [[Vector3(-0.8, PI + 0.6, 0), 0.8], [Vector3(-0.6, -0.5, 0), 0.5]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = r[0]
		sun.light_energy = r[1]
		add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.30, 0.33, 0.40)
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 36.0
	add_child(cam)
	cam.make_current()
	var who: String = {"witness": "bruin", "verdict": "bruin", "slipstream": "pip", "longline": "pip"}.get(args[1] if args.size() > 1 else "", "lambkin")
	var toy: Node3D = load("res://scripts/%s.gd" % who).build()
	add_child(toy)
	var a = toy.get_meta("rig_anim")
	a.set_physics_process(false)
	a._forms = Forms.all()
	for look in Arsenal.LOOKS:
		if args.size() > 1 and args[1] != look:
			continue
		Gadgets.dress_weapon(toy.get_meta("arms"), look, 1.0)
		await get_tree().process_frame
		var form: Dictionary = a._forms[look]
		var moves := {"guard": [form["guard"]], "heavy": form["heavy"]}
		if form.has("ability"):
			moves["ability"] = form["ability"]
		for i in form["light"].size():
			moves["light%d" % i] = form["light"][i]
		if form.has("reload"):
			moves["reload"] = form["reload"]
		if args.size() > 2:  # the moves that belong to him rather than to the weapon, when asked for by name
			moves.merge(a._forms.get("moves_" + a.kind, {}))
		for m in moves:
			if args.size() > 2 and not str(m).replace(" ", "_") in args.slice(2):
				continue
			a.now = []
			a._ease_to(a._full(form["guard"]).duplicate(true), 1.0)
			a.begin(moves[m])
			var tm: Array = TIMES.get(str(m).rstrip("01234"), TIMES["ability"])
			var dt := 1.0 / 60.0
			var snaps := [0.02, 0.3, 0.45, 0.6, 0.75, 0.9, 1.0, 1.12, 1.25, 1.4, 1.7, 2.0, 2.5, 3.0] if m != "guard" else [0.02]
			var s := 0.0
			for q in snaps:
				var beat := 0.0
				while true:
					beat = a.beat_of(s, tm[0], tm[1], tm[2])
					a.now = a.sample(a.track, beat) if m != "guard" else a.now
					a.show_pose(dt, a.held(1), m != "guard")
					for i in 2:
						if a.held(i):
							a.held(i).want = 0.6 if m != "guard" else 0.0
						a.legs[i].rotation.x = a.now[6][i]
					if beat >= q - 0.001:
						break
					s += dt
				for v in 2:
					cam.look_at_from_position(Vector3(4.2, 1.3, -1.0) if v == 0 else Vector3(1.2, 1.9, 4.0), Vector3(0, 0.62, -0.35))
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d_%03d.png" % [args[0], look, str(m).replace(" ", "-"), v, int(q * 100)])
				s += dt
	get_tree().quit()
