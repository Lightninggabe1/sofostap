extends Node3D
## The title screen: the squad round a campfire on a hill, the big moon over Moonlit Palace.
## Shown when the game starts with no level asked for (tests and links still go straight in).
## Everything on it is live 3D; the words and buttons are drawn by TitleUI below.

const DayScript := preload("res://scripts/daylight.gd")
const STORY := [["mission", "chapter1", "1", "Minnashore", "The powder bank"], ["chapter2", "chapter2", "2", "Quincer", "The siege"], ["chapter3", "chapter3", "3", "Balaria", "Over the mountains"],
	["chapter4", "chapter4", "4", "Glenwood", "The palace"], ["chapter5", "chapter5", "5", "Powder Ball", "The heist"], ["chapter6", "chapter6", "6", "Green Storm", "The storm at home"], ["chapter7", "chapter7", "7", "Orlov Forest", "Into the dark"]]
const PLAY := [["glenwood", "Free roam", "Glenwood in peacetime: jobs, potions, your own room"], ["quincer", "Free roam: Quincer", "A castle, a town and two camps nobody told to go home"], ["balaria", "Free roam: Balaria", "Boardwalks, a beach and the best fishing anywhere"], ["orlov", "Free roam: Orlov Forest", "The hardest place there is. Rare plants grow there"], ["storm10", "Call the Storm", "Chapter 10's lightning: bring the storm down on the fleet"], ["ferry10", "The Last Ferry", "Chapter 10: ten minutes to empty the docks"], ["battle", "Glenwood Fields", "Command a whole battle"], ["shore", "Seh'b Shore", "Sandbox: spawn soldiers, try every toy"],
	["minnashore", "Bank courtyard", "Waves of soldiers"], ["worldmap", "World map", "The war table"], ["moonlitmap", "Moonlit map", "The kingdom from above"]]
const SEATS := [["ellen", Vector3(-0.95, 0.0, -1.75), 0.32], ["william", Vector3(0.75, 0, -1.9), -0.25], ["sheepy", Vector3(2.2, 0, -0.55), -1.05], ["hedwig", Vector3(-2.35, 0, -0.85), 1.15], ["haneda", Vector3(3.5, 0, -1.9), -0.95], ["bruno", Vector3(-3.25, 0, -2.3), 0.7]]

var main
var cam: Camera3D
var fire: OmniLight3D
var flames: Array = []
var sitters: Array = []
var ui: Control
var codex
var settings
var day
var time := 0.0


func _mi(mesh: Mesh, at: Vector3, mat: Material, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.scale = scl
	mi.rotation = rot
	add_child(mi)
	return mi


func _model(path: String, at: Vector3, yaw := 0.0, scl := 1.0) -> Node3D:
	var n: Node3D = (load("res://assets/" + path) as PackedScene).instantiate()
	add_child(n)
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scl
	return n


func build() -> void:
	day = DayScript.new()
	add_child(day)
	day.build(self, main.lite)
	day.running = false
	day.clock = 0.93
	day.apply()
	day.sky_mat.set_shader_parameter("moon_dir", Vector3(0.2, 0.235, -0.92))
	day.fireflies.position = Vector3(0, 1.0, -4)
	day.fireflies.emitting = true
	day.env.fog_density = 0.006
	# the hilltop, falling away behind the camp
	var grass := Perf.surface("grass", Color(0.2, 0.3, 0.19), 1.0)
	var hill := SphereMesh.new()
	hill.radius = 60.0
	hill.height = 120.0
	hill.radial_segments = 64
	hill.rings = 48
	_mi(hill, Vector3(0, -60.0, 0), grass)
	var far := SphereMesh.new()
	far.radius = 1.0
	far.height = 2.0
	far.radial_segments = 32
	far.rings = 16
	for h in [[Vector3(-70, -34, -120), Vector3(90, 40, 50), 0.16], [Vector3(80, -40, -150), Vector3(110, 50, 50), 0.13], [Vector3(10, -32, -190), Vector3(80, 46, 40), 0.1]]:
		_mi(far, h[0], Perf.mat(Color(h[2] * 0.75, h[2] * 0.95, h[2] * 1.5)), h[1])
	# Moonlit Palace on the far hill, lamps lit
	var stone := Perf.mat(Color(0.13, 0.15, 0.27))
	var roof := Perf.mat(Color(0.09, 0.1, 0.22))
	var lamp := Perf.glow(Color(1.0, 0.75, 0.35), 2.4)
	var box := BoxMesh.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 10
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 10
	var c := Vector3(-14, 7.5, -178)
	_mi(box, c + Vector3(0, 4, 0), stone, Vector3(34, 12, 10))
	_mi(box, c + Vector3(0, 12, -2), stone, Vector3(16, 10, 8))
	for t in [[-17.0, 17.0, 2.8], [17.0, 17.0, 2.8], [-8.0, 25.0, 2.3], [8.0, 25.0, 2.3], [0.0, 33.0, 3.0]]:
		var th: float = t[1]
		_mi(tube, c + Vector3(t[0], th * 0.5 - 2.0, 1), stone, Vector3(t[2], th, t[2]))
		_mi(cone, c + Vector3(t[0], th + 1.4, 1), roof, Vector3(t[2] * 1.4, 7.0, t[2] * 1.4))
		for k in 3:
			_mi(box, c + Vector3(t[0], th * (0.4 + 0.2 * k) - 2.0, 1 + t[2]), lamp, Vector3(0.6, 1.1, 0.3))
	for k in 7:
		_mi(box, c + Vector3(-12 + k * 4.0, 5.0, 5.1), lamp, Vector3(0.8, 1.6, 0.3))
	# pines that frame the view, a tent on the left
	for p in [[1, Vector3(-9.5, -0.9, -8), 1.5, 0.3], [2, Vector3(-13, -1.6, -13), 1.9, 1.2], [3, Vector3(-7.6, -1.0, -13.5), 1.3, 2.0], [2, Vector3(10.5, -1.0, -7.5), 1.6, 2.2], [1, Vector3(14.5, -2.0, -12), 2.0, 0.6], [3, Vector3(8.8, -1.4, -14), 1.35, 4.0], [1, Vector3(-17, -2.4, -6), 1.8, 5.0], [3, Vector3(18.5, -2.9, -6.5), 1.8, 1.0]]:
		_model("nature/Pine_%d.gltf" % p[0], p[1], p[3], p[2])
	var tent := Detail.tent(Color(0.42, 0.4, 0.7))
	add_child(tent)
	tent.position = Vector3(-5.9, -0.42, -5.2)
	tent.rotation.y = 0.75
	for r in [["Rock_Medium_1", Vector3(5.6, -0.35, -3.6), 0.5, 0.5], ["Rock_Medium_3", Vector3(6.5, -0.45, -2.7), 0.35, 2.0], ["Bush_Common", Vector3(-7.6, -0.5, -3.4), 0.8, 0.0], ["Bush_Common_Flowers", Vector3(7.7, -0.55, -5.2), 0.8, 1.0], ["Fern_1", Vector3(4.9, -0.25, -1.6), 0.8, 0.0], ["Mushroom_Common", Vector3(-3.4, -0.12, 0.7), 0.7, 0.0], ["Flower_3_Group", Vector3(3.3, -0.12, 0.9), 0.6, 0.0], ["Flower_3_Group", Vector3(-4.6, -0.2, -0.4), 0.6, 2.0]]:
		_model("nature/%s.gltf" % r[0], r[1], r[3], r[2])
	# the fire: a ring of stones, crossed logs, flames, light and sparks
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 12
	ball.rings = 6
	for k in 10:
		var a := k * TAU / 10.0
		_mi(ball, Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62), Perf.mat(Color(0.4, 0.39, 0.42).darkened(0.12 * (k % 3))), Vector3(0.27, 0.2, 0.22), Vector3(0, -a, 0))
	var bark := Perf.surface("planks", Color(0.36, 0.23, 0.14), 0.95)
	for k in 4:
		_mi(tube, Vector3(0, 0.13 + 0.05 * (k % 2), 0), bark, Vector3(0.075, 0.95, 0.075), Vector3(PI * 0.5, k * PI * 0.25 + 0.2, 0))
	for k in 6:
		var f := _mi(ball, Vector3(cos(k * 1.05) * 0.13, 0.36, sin(k * 1.05) * 0.13), Perf.glow([Color(1.0, 0.42, 0.1), Color(1.0, 0.62, 0.16), Color(1.0, 0.85, 0.4)][k % 3], 2.6), Vector3(0.24, 0.62, 0.24))
		flames.append(f)
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.6, 0.28)
	fire.omni_range = 11.0
	fire.position = Vector3(0, 1.0, 0.1)
	fire.shadow_enabled = not main.lite
	add_child(fire)
	var sp := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.014
	sm.height = 0.028
	sm.radial_segments = 6
	sm.rings = 3
	sp.mesh = sm
	sp.material_override = Perf.glow(Color(1.0, 0.6, 0.2), 4.0)
	sp.amount = 22
	sp.lifetime = 2.6
	sp.position = Vector3(0, 0.5, 0)
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.2
	sp.direction = Vector3.UP
	sp.spread = 14.0
	sp.gravity = Vector3(0.1, 0.25, 0)
	sp.initial_velocity_min = 0.6
	sp.initial_velocity_max = 1.3
	add_child(sp)
	# logs to sit against
	for l in [[Vector3(-0.1, 0.17, -2.55), PI * 0.5, 3.6], [Vector3(-4.1, 0.05, -1.5), 0.62, 1.7]]:
		_mi(tube, l[0], bark, Vector3(0.2, l[2], 0.2), Vector3(PI * 0.5, l[1], 0))
	for s in SEATS:
		var kit: Dictionary = main.ToyScript.KITS.get(s[0], {})
		if kit.is_empty():
			continue
		var n := Portraits.make(kit)
		add_child(n)
		n.position = s[1] + Vector3(0, -(s[1] as Vector3).length_squared() / 120.0, 0)
		n.rotation.y = PI + float(s[2])
		Plush.add_ground_shadow(n, 0.4)
		sitters.append({"n": n, "yaw": n.rotation.y, "ph": randf() * TAU})
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 600.0
	add_child(cam)
	_aim()
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = TitleUI.new()
	ui.title = self
	layer.add_child(ui)
	codex = preload("res://scripts/codex.gd").new()
	codex.hud = self
	layer.add_child(codex)
	settings = Settings.new()
	layer.add_child(settings)


## The codex asks its owner to close it.
func close_codex() -> void:
	codex.close()


func _aim() -> void:
	var sway := Vector3(sin(time * 0.13) * 0.35, sin(time * 0.19) * 0.1, 0)
	cam.position = Vector3(-1.1, 1.35, 7.6) + sway
	cam.look_at(Vector3(-1.5, 1.75, -4.0) + sway * 0.3)


func _process(delta: float) -> void:
	time += delta
	_aim()
	for i in flames.size():
		var f: Node3D = flames[i]
		var k := sin(time * (6.0 + i * 1.7) + i * 2.0)
		f.scale = Vector3(0.22 - 0.03 * k, 0.55 + 0.17 * k, 0.22 - 0.03 * k)
		f.position.y = 0.34 + f.scale.y * 0.16
	fire.light_energy = 3.4 + 0.5 * sin(time * 9.0) * sin(time * 5.1) + 0.2 * sin(time * 17.0)
	for s in sitters:
		var b := sin(time * 1.7 + s["ph"])
		(s["n"] as Node3D).scale = Vector3(1.0 - 0.008 * b, 1.0 + 0.016 * b, 1.0 - 0.008 * b)
		(s["n"] as Node3D).rotation.y = s["yaw"] + 0.12 * sin(time * 0.4 + s["ph"] * 2.0)


## The words and buttons.
class TitleUI extends Control:
	const GOLD := Color(1.0, 0.8, 0.38)
	const TEXT := Color(1.0, 0.97, 0.92)
	const SUB := Color(0.84, 0.79, 0.9)
	var title
	var page := "main"
	var items: Array = []
	var focus := 0
	var u := 1.0
	var font: Font
	var t := 0.0
	var done := {}
	var last := ""
	var going := false
	var _boxes := {}

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font = ThemeDB.fallback_font
		for s in STORY:
			done[s[0]] = FX.unlocked(s[1])
		last = str(FX.get_setting("last_level", ""))
		Stash.load_all()

	func _name(id: String) -> String:
		for s in STORY:
			if s[0] == id:
				return "Chapter %s · %s" % [s[2], s[3]]
		return {"glenwood": "Free roam · Glenwood", "quincer": "Free roam · Quincer", "balaria": "Free roam · Balaria", "orlov": "Free roam · Orlov Forest"}.get(id, "")

	func _process(delta: float) -> void:
		t += delta
		size = get_viewport_rect().size
		u = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.5, 2.5)
		queue_redraw()

	func _input(e: InputEvent) -> void:
		if title.codex.visible or going or title.settings.is_open:
			return
		var p = null
		if e is InputEventScreenTouch and e.pressed:
			p = e.position
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			p = e.position
		elif e is InputEventMouseMotion:
			for i in items.size():
				if (items[i]["rect"] as Rect2).has_point(e.position):
					focus = i
		elif e is InputEventKey and e.pressed and not e.echo:
			match e.physical_keycode:
				KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
					focus = posmod(focus + 1, maxi(items.size(), 1))
					SFX.play("ui_tap", -10.0)
				KEY_UP, KEY_W, KEY_LEFT, KEY_A:
					focus = posmod(focus - 1, maxi(items.size(), 1))
					SFX.play("ui_tap", -10.0)
				KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_J:
					if focus < items.size():
						_act(items[focus]["act"])
				KEY_ESCAPE:
					if page != "main":
						_act("page:main")
		if p != null:
			for it in items:
				if (it["rect"] as Rect2).has_point(p):
					_act(it["act"])
					return

	func _act(a: String) -> void:
		var q := a.split(":")
		SFX.play("ui_select", -2.0)
		match q[0]:
			"page":
				page = q[1]
				focus = 0
			"go":
				going = true
				var tw := create_tween()
				tw.tween_property(self, "modulate:a", 0.0, 0.25)
				await tw.finished
				title.main.travel(q[1])
			"codex":
				title.codex.open()
			"settings":
				title.settings.open()

	func _box(r: Rect2, fill: Color, border: Color, bw := 2.0, radius := 16.0) -> void:
		var key := [fill, border, bw, radius, u]
		if not _boxes.has(key):
			var sb := StyleBoxFlat.new()
			sb.bg_color = fill
			sb.border_color = border
			sb.set_border_width_all(int(ceilf(bw * u)))
			sb.set_corner_radius_all(int(radius * u))
			_boxes[key] = sb
		draw_style_box(_boxes[key], r)

	func _t(p: Vector2, s: String, fs: float, col := TEXT, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
		draw_string_outline(Letters.fit(fs, s), p, s, al, w, int(fs * u), int(5 * u), Color(0.05, 0.03, 0.1, 0.6 * col.a))
		draw_string(Letters.fit(fs, s), p, s, al, w, int(fs * u), col)

	func _button(r: Rect2, label: String, sub: String, act: String, big := false) -> void:
		var on := focus == items.size()
		var rr := r.grow(3 * u) if on else r
		_box(rr, Color(0.98, 0.74, 0.3) if big else (Color(0.34, 0.26, 0.5, 0.96) if on else Color(0.17, 0.12, 0.26, 0.9)), Color(1, 0.95, 0.8, 0.9 if on else 0.32), 2.5 if on else 1.5)
		var ink := Color(0.16, 0.08, 0.02) if big else TEXT
		var mid := rr.position.y + rr.size.y * 0.5
		var fs := 22.0
		while sub == "" and fs > 12.0 and Letters.head().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * u)).x > rr.size.x - 36 * u:
			fs -= 1.0
		draw_string(Letters.head(), Vector2(rr.position.x + 18 * u, mid + (8 if sub == "" else -1) * u), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * u), ink)
		if sub != "":
			draw_string(font, Vector2(rr.position.x + 18 * u, mid + 19 * u), sub, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 34 * u, int(14 * u), Color(ink, 0.75))
		items.append({"rect": r, "act": act})

	## The name in carved capitals, pale stone lit from above, over a fine gold rule with a moon in the middle of it.
	func _logo(at: Vector2, fs: float, fade := 1.0) -> void:
		var f := Letters.head()
		var x := at.x
		for ch in "SOFOSTAP":
			draw_string_outline(f, Vector2(x, at.y + 3 * u), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), int(10 * u), Color(0.02, 0.02, 0.08, 0.5 * fade))
			draw_string(f, Vector2(x, at.y + 2 * u), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), Color(0.50, 0.42, 0.34, fade))
			draw_string(f, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), Color(0.97, 0.94, 0.87, fade))
			x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x + fs * 0.05
		var y := at.y + 17 * u
		var mid := (at.x + x) * 0.5
		var r := 7.0 * u
		for side in [[at.x + 3 * u, mid - 16 * u], [mid + 16 * u, x - fs * 0.05 - 3 * u]]:
			draw_line(Vector2(side[0], y), Vector2(side[1], y), Color(GOLD, 0.85 * fade), 1.6 * u, true)
		var moon := PackedVector2Array()
		for i in 15:
			var a := -PI * 0.62 + PI * 1.24 * i / 14.0
			moon.append(Vector2(mid + cos(PI - a) * r, y + sin(a) * r))
		for i in 15:
			var a := PI * 0.62 - PI * 1.24 * i / 14.0
			moon.append(Vector2(mid + r * 0.42 + cos(PI - a * 0.97) * r * 0.82, y + sin(a) * r * 0.9))
		draw_colored_polygon(moon, Color(GOLD, fade))

	func _draw() -> void:
		items.clear()
		var in_k := clampf(t * 1.5, 0.0, 1.0)
		var x := maxf(64 * u, size.x * 0.055)
		if size.x < size.y:
			_t(Vector2(0, size.y * 0.3), "SOFOSTAP", 60, GOLD, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			_t(Vector2(0, size.y * 0.3 + 60 * u), "Turn your phone sideways to play", 30, TEXT, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			return
		if title.codex.visible or title.settings.is_open:
			return
		# a soft shade down the left so the words stay readable
		var shade := PackedColorArray([Color(0.03, 0.02, 0.09, 0.72), Color(0.03, 0.02, 0.09, 0.0), Color(0.03, 0.02, 0.09, 0.0), Color(0.03, 0.02, 0.09, 0.72)])
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.62, 0), Vector2(size.x * 0.62, size.y), Vector2(0, size.y)]), shade)
		if page == "main":
			_logo(Vector2(x, size.y * 0.5 - 172 * u), 80 * u, in_k)
			_t(Vector2(x + 4 * u, size.y * 0.5 - 122 * u), "A soft-toy war in the Kingdom of Moonlit", 21, Color(SUB, in_k))
			var y := size.y * 0.5 - 84 * u
			var w := 400 * u
			var cont := _name(last)
			if cont != "":
				_button(Rect2(x, y, w, 68 * u), "Continue", cont, "go:" + last, true)
				y += 80 * u
			else:
				_button(Rect2(x, y, w, 68 * u), "Begin the story", "Chapter 1 · Minnashore", "go:mission", true)
				y += 80 * u
			_button(Rect2(x, y, w, 60 * u), "Free roam", "Level %d squad · %d gold" % [_squad_level(), Stash.gold()], "go:glenwood")
			y += 70 * u
			var n := 0
			for s in STORY:
				n += int(done[s[0]])
			_button(Rect2(x, y, w, 60 * u), "Story chapters", "%d of 7 finished" % n, "page:story")
			y += 70 * u
			_button(Rect2(x, y, (w - 20 * u) / 3.0, 54 * u), "More", "", "page:more")
			_button(Rect2(x + (w + 10 * u) / 3.0, y, (w - 20 * u) / 3.0, 54 * u), "Lore", "", "codex")
			_button(Rect2(x + (w + 10 * u) * 2.0 / 3.0, y, (w - 20 * u) / 3.0, 54 * u), "Settings", "", "settings")
			_t(Vector2(0, size.y - 22 * u), "Made by Gabriel and Hannah", 15, Color(SUB, 0.8 * in_k), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40 * u)
		else:
			var story := page == "story"
			_t(Vector2(x, 92 * u), "Story chapters" if story else "More to play", 38, GOLD)
			var list: Array = STORY if story else PLAY
			var w := 410 * u
			for i in list.size():
				var many := list.size() > 8  # a fifth row has to clear the Back button
				var tall: float = 90.0 if not many else (86.0 if list.size() <= 10 else 72.0)  # and a sixth
				var r := Rect2(x + (i % 2) * (w + 18 * u), ((116 if many else 132) + (i / 2) * (tall + (14 if not many else (11 if list.size() <= 10 else 8)))) * u, w, tall * u)
				if story:
					var s: Array = list[i]
					_button(r, "%s  %s" % [s[2], s[3]], s[4], "go:" + s[0])
					if done[s[0]]:
						var c := Vector2(r.end.x - 34 * u, r.get_center().y)
						draw_circle(c, 17 * u, Color(0.36, 0.74, 0.46))
						draw_polyline(PackedVector2Array([c + Vector2(-8, 0) * u, c + Vector2(-2, 7) * u, c + Vector2(9, -7) * u]), Color.WHITE, 4 * u, true)
				else:
					_button(r, list[i][1], list[i][2], "go:" + list[i][0])
			_button(Rect2(x, size.y - 92 * u, 170 * u, 58 * u), "Back", "", "page:main")

	func _squad_level() -> int:
		var n := 1
		for id in Stash.d["squad"]:
			n = maxi(n, Stash.level(id))
		return n
