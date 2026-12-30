extends Node3D
## Every toy side by side. Needs a window:
## Godot --path game --rendering-method gl_compatibility --resolution 1600x1000 res://tools/toy_lineup.tscn -- <out.png> [yaw] [first] [count] [columns]

var frames := 0
var out := "user://toys.png"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var yaw := float(args[1]) if args.size() > 1 else PI + 0.5
	var first := int(args[2]) if args.size() > 2 else 0
	var count := int(args[3]) if args.size() > 3 else 99
	var cols := int(args[4]) if args.size() > 4 else 9
	var world := self
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.0
	world.add_child(sun)
	if out.contains("folk"):
		_folk(world)
		return
	if out.contains("props"):
		_props(world)
		return
	var kits: Dictionary = load("res://scripts/toy.gd").KITS
	var ids := kits.keys().slice(first, first + count)
	var rows := ceili(ids.size() / float(cols))
	for i in ids.size():
		var n: Node3D = load("res://scripts/portraits.gd").make(kits[ids[i]])
		world.add_child(n)
		n.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.05, (rows - 1 - i / cols) * 1.85, 0)
		n.rotation.y = yaw
		var l := Label3D.new()
		l.text = ids[i]
		l.font_size = 26
		l.position = n.position + Vector3(0, -0.12, 0.3)
		world.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * 1.85 + 0.1
	cam.position = Vector3(0, rows * 0.925 - 0.18, 6)
	world.add_child(cam)
	cam.make_current()


func _process(_d: float) -> void:
	frames += 1
	if frames == 12:
		get_viewport().get_texture().get_image().save_png(out)
		get_tree().quit()


## The weapons and the big props, when the picture's name has "props" in it.
func _props(world: Node3D) -> void:
	var P = load("res://scripts/plush.gd")
	var i := 0
	for id in ["twin", "katana", "greatsword", "scythe", "rapier", "santoku", "cleaver", "yanagiba", "throwknife", "stormhammer", "axe", "smallhammer", "spear", "bostaff", "carrotclub", "tonfa"]:
		var w = P.part(world, id, null, Vector3(-5.6 + i * 0.72, 4.0, 0), Vector3.ONE * 1.3)
		w.rotation = Vector3(PI * 0.5, 0.0, 0.0) if id in ["scythe", "axe", "greatsword", "stormhammer", "smallhammer"] else Vector3(PI * 0.5, PI * 0.42, 0.0)
		i += 1
	var car: Node3D = load("res://scripts/race.gd").papillon(Color(0.95, 0.45, 0.7))
	world.add_child(car)
	car.position = Vector3(-3.9, 1.0, 0)
	car.rotation = Vector3(0.45, PI - 0.6, 0)
	for v in [["notice_board", Vector3(-0.6, 0, 0), PI - 0.3, Color(0.62, 0.43, 0.27), Color(0.95, 0.9, 0.76)], ["lantern", Vector3(1.6, 0, 0), 0.3, Color(0.6, 0.58, 0.55), Color.WHITE], ["signpost", Vector3(2.7, 0, 0), 0.0, Color(0.62, 0.43, 0.27), Color.WHITE], ["flower", Vector3(4.6, 2.2, 0), 0.3, Color(1.0, 0.62, 0.85), Color(1.0, 0.95, 0.6)], ["fang_collar", Vector3(4.6, 0.5, 0), PI, Color(0.3, 0.2, 0.14), Color(0.92, 0.88, 0.76)], ["bark_plate", Vector3(6.2, 1.4, 0), PI, Color(0.36, 0.26, 0.18), Color.WHITE]]:
		P.part(world, v[0], P.fabric(v[3], 0.1), v[1], Vector3.ONE * (0.7 if v[0] in ["flower", "fang_collar", "bark_plate"] else 1.0), P.fabric(v[4], 0.1) if v[4] != Color.WHITE else null).rotation.y = v[2]
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.4
	cam.position = Vector3(0.2, 2.9, 8)
	world.add_child(cam)
	cam.make_current()


## The background people, when the picture's name has "folk" in it (plain shades: the game colours them).
func _folk(world: Node3D) -> void:
	var life = load("res://scripts/palace_life.gd").new(null)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
varying vec3 tint;
void vertex() {
	tint = COLOR.rgb * vec3(0.35, 0.5, 0.8);
	if (UV2.y > 2.5) { tint = vec3(0.9, 0.35, 0.4) * UV.x; } else if (UV2.y > 1.5) { tint = vec3(0.8, 0.68, 0.5) * UV.x; } else if (UV2.y > 0.5) { tint = vec3(UV.x, UV.y, UV2.x); }
}
void fragment() { ALBEDO = tint; ROUGHNESS = 0.85; SPECULAR = 0.0; }"""
	var i := 0
	for look in ["gown", "suit", "cook", "maid", "gardener", "footman", "soldier", "towns", "towna", "kid", "groom", "porter", "dog", "horse"]:
		var mi := MeshInstance3D.new()
		mi.mesh = life._look_mesh(look)
		mi.material_override = mat
		world.add_child(mi)
		mi.position = Vector3(-4.6 + (i % 7) * 1.5, 2.3 if i < 7 else 0.0, 0)
		mi.rotation.y = PI + 0.55
		print("tris ", look, " ", mi.mesh.get_faces().size() / 3)
		i += 1
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.9
	cam.position = Vector3(0, 2.2, 8)
	world.add_child(cam)
	cam.make_current()
