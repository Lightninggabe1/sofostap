extends Node3D
## v0.2 prototype: Ellen, William and Sheepy vs. ranked Tonkinese soldiers in the
## courtyard of the Minnashore powder bank, at night in the rain.

const ToyScript := preload("res://scripts/toy.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const CameraScript := preload("res://scripts/camera_rig.gd")
const HudScript := preload("res://scripts/hud.gd")

const ARENA := 12.0
# each wave lists soldier ranks: 0 grunt, 1 sunglasses, 2 top hat, 3 sunglasses + top hat
const WAVES := [
	[0, 0, 0, 0],
	[0, 0, 0, 0, 1, 1],
	[0, 0, 0, 0, 1, 2],
	[0, 0, 0, 0, 1, 1, 2, 3],
]
const SQUAD := ["ellen", "william", "sheepy"]
const MAX_ATTACKERS := 3

var toys: Array = []
var controlled := 0
var player  # the toy currently being controlled
var camera_rig
var hud
var rain: CPUParticles3D
var wave := -1
var alive := 0
var tokens_used := 0
var kills := 0
var busy := false


func _ready() -> void:
	randomize()
	_setup_input()
	_build_environment()
	_build_arena()
	_build_bank()
	_build_city()
	_build_props()

	camera_rig = CameraScript.new()
	add_child(camera_rig)

	var starts := [Vector3(0, 0.1, 4), Vector3(-1.6, 0.1, 5), Vector3(1.6, 0.1, 5)]
	for i in SQUAD.size():
		var t = ToyScript.new()
		t.setup(SQUAD[i], self)
		add_child(t)
		t.global_position = starts[i]
		t.camera_rig = camera_rig
		t.knocked_out.connect(_on_toy_ko)
		camera_rig.arm.add_excluded_object(t.get_rid())
		toys.append(t)

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HudScript.new()
	hud.main = self
	layer.add_child(hud)
	for t in toys:
		t.combo_changed.connect(hud.set_combo)
	switch_to(0)
	camera_rig.global_position = player.global_position + Vector3(0, 1, 0)

	_build_weather()
	hud.show_banner("MINNASHORE", "The Tonkinese powder bank · Chapter 1", 3.0)
	await get_tree().create_timer(2.0).timeout
	_next_wave()
	if OS.get_environment("SOFO_AUTOTEST") == "1":
		_autotest()


func _process(_delta: float) -> void:
	if rain and player:
		rain.global_position = player.global_position + Vector3(0, 9, 0)


# ---------- squad ----------

func controlled_toy():
	return player


func switch_to(index: int) -> void:
	if index < 0 or index >= toys.size() or toys[index].is_down():
		return
	if player:
		player.controlled = false
		player.move_input = Vector2.ZERO
		player.set_touch_block(false)
	controlled = index
	player = toys[index]
	player.controlled = true
	camera_rig.target = player
	hud.player = player


func switch_next() -> void:
	for step in range(1, toys.size()):
		var i := (controlled + step) % toys.size()
		if not toys[i].is_down():
			switch_to(i)
			return


func nearest_toy(pos: Vector3):
	var best = null
	var best_d := INF
	for t in toys:
		if t.is_down():
			continue
		var d: float = (t.global_position - pos).length()
		if d < best_d:
			best_d = d
			best = t
	return best


func _on_toy_ko() -> void:
	# if the controlled toy goes down, hop to a teammate who's still standing
	if player.is_down():
		switch_next()
	for t in toys:
		if not t.is_down():
			return
	# Tension without frustration: a full wipe costs a little time, never progress.
	busy = true
	hud.show_banner("SQUAD DOWN!", "Little Bright is on her way...", 2.6)
	await get_tree().create_timer(2.6).timeout
	for t in toys:
		t.revive(1.0)
	switch_to(controlled)
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		e.knock = (e.global_position - player.global_position).normalized() * 9.0
	hud.show_banner("BACK ON THEIR FEET", "", 1.5)
	busy = false


# ---------- attack tokens: only a few soldiers swing at once ----------

func request_token() -> bool:
	if tokens_used < MAX_ATTACKERS:
		tokens_used += 1
		return true
	return false


func release_token() -> void:
	tokens_used = maxi(tokens_used - 1, 0)


# ---------- ranks ----------

func leader_near(pos: Vector3) -> bool:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if e.rank >= 1 and e.is_alive() and (e.global_position - pos).length() < 5.0:
			return true
	return false


func leader_down(leader) -> void:
	# lower ranks near a fallen leader lose their nerve for a moment
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if e.rank < leader.rank and (e.global_position - leader.global_position).length() < 7.0:
			e.panic(3.0)


func call_reinforcements(pos: Vector3, count: int) -> void:
	for i in count:
		var a := randf() * TAU
		_spawn_enemy(Vector3(sin(a), 0, cos(a)) * 9.0, 0)
		await get_tree().create_timer(0.4).timeout


# ---------- waves ----------

func _next_wave() -> void:
	wave += 1
	if wave >= WAVES.size():
		busy = true
		hud.wave_text = ""
		hud.show_banner("COURTYARD CLEAR", "The bank doors stand open... (restarting)", 4.0)
		await get_tree().create_timer(4.5).timeout
		wave = -1
		busy = false
		_next_wave()
		return
	_spawn_wave(wave)


func _spawn_wave(index: int) -> void:
	var ranks: Array = WAVES[index]
	hud.wave_text = "WAVE %d / %d" % [index + 1, WAVES.size()]
	if index > 0:
		var sub := "A second-in-command leads them!" if ranks.has(3) else "More soldiers pour out of the bank"
		hud.show_banner("WAVE %d" % (index + 1), sub, 2.2)
	tokens_used = 0
	for i in ranks.size():
		var a := TAU * float(i) / float(ranks.size()) + randf_range(-0.3, 0.3)
		var pos := Vector3(sin(a), 0, cos(a)) * randf_range(7.5, 9.5)
		_spawn_enemy(pos, ranks[i])
		await get_tree().create_timer(0.25).timeout


func _spawn_enemy(pos: Vector3, rank: int) -> void:
	var e = EnemyScript.new()
	e.setup(rank, self)
	add_child(e)
	e.global_position = pos + Vector3(0, 0.1, 0)
	e.died.connect(_on_enemy_died)
	alive += 1
	FX.puff(pos + Vector3(0, 0.5, 0), Color(0.35, 1.0, 0.6), 18, 0.06)


func _on_enemy_died(_e) -> void:
	alive -= 1
	kills += 1
	if alive <= 0 and not busy:
		busy = true
		await get_tree().create_timer(1.2).timeout
		busy = false
		_next_wave()


# ---------- input ----------

func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"light": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE],
		"block": [KEY_L, KEY_SHIFT], "finisher": [KEY_E],
		"switch": [KEY_TAB, KEY_Q], "toy_1": [KEY_1], "toy_2": [KEY_2], "toy_3": [KEY_3],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("light", click)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch"):
		switch_next()
	for i in 3:
		if event.is_action_pressed("toy_%d" % (i + 1)):
			switch_to(i)


# ---------- world ----------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.7)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.1, 0.2)
	env.fog_density = 0.028
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.66, 0.74, 1.0)
	moon.light_energy = 0.8
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 35.0
	add_child(moon)
	moon.look_at_from_position(Vector3(-10, 20, 8), Vector3.ZERO)


func _mat(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(col: Color, energy := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	if solid:
		var sb := StaticBody3D.new()
		sb.position = pos
		add_child(sb)
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		sb.add_child(col)
		sb.add_child(mi)
	else:
		mi.position = pos
		add_child(mi)
	return mi


func _build_arena() -> void:
	# wet paving: glossy with rougher patches, so lights smear across it
	var ground := StaticBody3D.new()
	add_child(ground)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(80, 1, 80)
	col.shape = sh
	col.position.y = -0.5
	ground.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	mi.mesh = pm
	var gm := _mat(Color(0.085, 0.08, 0.11), 1.0)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	gm.roughness_texture = tex
	gm.roughness = 0.6
	gm.metallic_specular = 0.35
	gm.uv1_scale = Vector3(10, 10, 10)
	mi.material_override = gm
	ground.add_child(mi)

	# invisible walls keep the fight in the courtyard
	for w in [[Vector3(0, 1, -ARENA), Vector3(ARENA * 2, 2, 0.5)], [Vector3(0, 1, ARENA), Vector3(ARENA * 2, 2, 0.5)],
			[Vector3(-ARENA, 1, 0), Vector3(0.5, 2, ARENA * 2)], [Vector3(ARENA, 1, 0), Vector3(0.5, 2, ARENA * 2)]]:
		var sb := StaticBody3D.new()
		sb.position = w[0]
		add_child(sb)
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = w[1]
		c.shape = b
		sb.add_child(c)

	var probe := ReflectionProbe.new()
	probe.size = Vector3(40, 14, 40)
	probe.position = Vector3(0, 6, 0)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.box_projection = true
	add_child(probe)


func _build_bank() -> void:
	var stone := _mat(Color(0.25, 0.23, 0.33))
	_box(Vector3(26, 16, 5), Vector3(0, 8, -16), stone)
	for i in 3:
		_box(Vector3(16 - i * 1.2, 0.35, 2.4 - i * 0.6), Vector3(0, 0.175 + i * 0.35, -12.9 + i * 0.3), stone)
	var col_mat := _mat(Color(0.33, 0.3, 0.45), 0.7)
	for i in 6:
		var c := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.45
		cyl.bottom_radius = 0.55
		cyl.height = 8.5
		c.mesh = cyl
		c.material_override = col_mat
		c.position = Vector3(-6.25 + i * 2.5, 1.05 + 4.25, -13.0)
		add_child(c)
	_box(Vector3(16.5, 1.1, 2.4), Vector3(0, 9.9, -13.2), stone, false)
	# the doors leak green powder light
	_box(Vector3(3.2, 5.4, 0.1), Vector3(0, 3.75, -13.45), _glow(Color(0.25, 1.0, 0.55), 2.2), false)
	_box(Vector3(2.6, 5.0, 0.12), Vector3(0, 3.55, -13.4), _mat(Color(0.05, 0.04, 0.07), 0.5), false)
	var door_light := OmniLight3D.new()
	door_light.light_color = Color(0.3, 1.0, 0.6)
	door_light.light_energy = 3.0
	door_light.omni_range = 9.0
	door_light.position = Vector3(0, 3, -11.5)
	add_child(door_light)
	var sign := Label3D.new()
	sign.text = "MINNASHORE TRUST"
	sign.font_size = 200
	sign.pixel_size = 0.009
	sign.modulate = Color(2.4, 0.9, 2.6)
	sign.outline_size = 0
	sign.position = Vector3(0, 9.9, -11.95)
	add_child(sign)
	var sign_light := OmniLight3D.new()
	sign_light.light_color = Color(0.85, 0.4, 1.0)
	sign_light.light_energy = 2.0
	sign_light.omni_range = 12.0
	sign_light.position = Vector3(0, 8.5, -10)
	add_child(sign_light)


func _window_texture() -> ImageTexture:
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	var palette := [Color(1.0, 0.8, 0.5), Color(1.0, 0.68, 0.38), Color(0.55, 0.9, 1.0), Color(0.85, 0.75, 1.0)]
	for y in 14:
		for x in 6:
			if randf() < 0.42:
				var c: Color = palette[randi() % palette.size()] * randf_range(0.35, 1.0)
				img.fill_rect(Rect2i(x * 10 + 3, y * 9 + 2, 5, 5), c)
	return ImageTexture.create_from_image(img)


func _build_city() -> void:
	var towers := [
		[Vector3(10, 22, 10), Vector3(-19, 0, -6)], [Vector3(10, 27, 10), Vector3(19, 0, -5)],
		[Vector3(8, 18, 8), Vector3(-16, 0, 11)], [Vector3(9, 20, 9), Vector3(16, 0, 12)],
		[Vector3(9, 16, 8), Vector3(0, 0, 21)],
	]
	for i in 8:
		towers.append([Vector3(randf_range(6, 10), randf_range(26, 44), randf_range(6, 10)), Vector3(-30 + i * 8.5, 0, -32 + randf_range(-3, 3))])
	for t in towers:
		var size: Vector3 = t[0]
		var m := _mat(Color(0.15, 0.13, 0.22))
		m.emission_enabled = true
		m.emission = Color.BLACK  # the window texture is added on top, so the base must be black
		m.emission_texture = _window_texture()
		m.emission_energy_multiplier = 1.0
		m.uv1_scale = Vector3(maxf(1, size.x / 6.0), maxf(1, size.y / 12.0), 1)
		_box(size, t[1] + Vector3(0, size.y / 2.0, 0), m)

	# CASINO sign and cyan trim: Minnashore's rich, shady side
	var casino := Label3D.new()
	casino.text = "C\nA\nS\nI\nN\nO"
	casino.font_size = 160
	casino.pixel_size = 0.01
	casino.line_spacing = -30
	casino.modulate = Color(2.8, 0.7, 1.6)
	casino.position = Vector3(13.9, 8, -3)
	casino.rotation.y = -PI / 2
	add_child(casino)
	var pink := OmniLight3D.new()
	pink.light_color = Color(1.0, 0.35, 0.65)
	pink.light_energy = 2.5
	pink.omni_range = 10
	pink.position = Vector3(12, 6, -3)
	add_child(pink)
	var cyan := _glow(Color(0.3, 0.95, 1.0), 4.0)
	_box(Vector3(0.08, 0.08, 10), Vector3(-13.95, 4, -6), cyan, false)
	_box(Vector3(0.08, 0.08, 10), Vector3(-13.95, 4.3, -6), cyan, false)
	var cl := OmniLight3D.new()
	cl.light_color = Color(0.3, 0.95, 1.0)
	cl.light_energy = 1.5
	cl.omni_range = 8
	cl.position = Vector3(-12.5, 3.5, -6)
	add_child(cl)

	# warm street lamps against the cool night
	for p in [Vector3(-7, 0, 6), Vector3(7.5, 0, 7)]:
		var pole := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.1
		cyl.height = 5.2
		pole.mesh = cyl
		pole.material_override = _mat(Color(0.1, 0.09, 0.14), 0.4, 0.6)
		pole.position = p + Vector3(0, 2.6, 0)
		add_child(pole)
		_box(Vector3(0.7, 0.14, 0.3), p + Vector3(0.3, 5.2, 0), _glow(Color(1.0, 0.7, 0.4), 5.0), false)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.66, 0.38)
		l.light_energy = 3.0
		l.omni_range = 11.0
		l.position = p + Vector3(0.3, 4.9, 0)
		add_child(l)


func _hourglass(pos: Vector3, s: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	root.rotation.y = randf() * TAU
	add_child(root)
	var brass := _mat(Color(0.75, 0.55, 0.2), 0.35, 0.85)
	var glass := _mat(Color(0.85, 1.0, 0.95, 0.18), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.rim_enabled = true
	glass.rim = 1.0
	var powder := _glow(Color(0.2, 1.0, 0.5), 2.6)
	for spec in [[0.0, 0.03], [0.56, 0.03]]:
		var d := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.2
		cyl.bottom_radius = 0.2
		cyl.height = spec[1]
		d.mesh = cyl
		d.material_override = brass
		d.position.y = spec[0] + 0.015
		root.add_child(d)
	for half in [[0.17, 0.0, 0.03], [0.0, 0.17, 0.3]]:  # top radius, bottom radius, y
		var g := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = maxf(half[0], 0.025)
		cone.bottom_radius = maxf(half[1], 0.025)
		cone.height = 0.27
		g.mesh = cone
		g.material_override = glass
		g.position.y = half[2] + 0.135
		root.add_child(g)
	var top := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.12
	tc.bottom_radius = 0.02
	tc.height = 0.12
	top.mesh = tc
	top.material_override = powder
	top.position.y = 0.4
	root.add_child(top)
	var pile := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.02
	pc.bottom_radius = 0.14
	pc.height = 0.1
	pile.mesh = pc
	pile.material_override = powder
	pile.position.y = 0.08
	root.add_child(pile)


func _build_props() -> void:
	var wood := _mat(Color(0.36, 0.24, 0.16), 0.85)
	var crates := [
		[Vector3(-5, 0, -3), 1.0], [Vector3(-6.1, 0, -2.2), 0.9], [Vector3(-5.5, 1.0, -2.6), 0.8],
		[Vector3(5.5, 0, -5), 1.1], [Vector3(6.6, 0, -4), 0.9], [Vector3(-2, 0, -9), 1.0], [Vector3(3, 0, -9.5), 0.9],
	]
	for c in crates:
		var s: float = c[1]
		var p: Vector3 = c[0]
		_box(Vector3(s, s, s), p + Vector3(0, s / 2.0, 0), wood)
		if randf() < 0.75:
			_hourglass(p + Vector3(0, s, 0), s * 1.2)
	for p in [Vector3(-5.2, 1.5, -2.6), Vector3(5.6, 1.4, -4.6), Vector3(0, 1.4, -9.2)]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.3, 1.0, 0.55)
		l.light_energy = 1.2
		l.omni_range = 4.0
		l.position = p
		add_child(l)


func _build_weather() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 1400
	rain.lifetime = 0.9
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(14, 0.5, 14)
	rain.direction = Vector3(0.05, -1, 0)
	rain.spread = 0.0
	rain.initial_velocity_min = 13.0
	rain.initial_velocity_max = 17.0
	rain.gravity = Vector3.ZERO
	rain.local_coords = false
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.42, 0.012)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.7, 0.78, 1.0, 0.35)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = dm
	rain.mesh = drop
	add_child(rain)

	var motes := CPUParticles3D.new()
	motes.amount = 120
	motes.lifetime = 6.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(8, 0.3, 6)
	motes.position = Vector3(0, 0.2, -5)
	motes.direction = Vector3.UP
	motes.spread = 25.0
	motes.initial_velocity_min = 0.15
	motes.initial_velocity_max = 0.4
	motes.gravity = Vector3.ZERO
	var dot := SphereMesh.new()
	dot.radius = 0.015
	dot.height = 0.03
	dot.material = _glow(Color(1.0, 0.82, 0.3), 4.0)
	motes.mesh = dot
	add_child(motes)


# ---------- automated smoke test (SOFO_AUTOTEST=1) ----------

func _autotest() -> void:
	var shot_path := OS.get_environment("SOFO_SHOT")
	var t := 0.0
	var secs := float(OS.get_environment("SOFO_TEST_SECS")) if OS.get_environment("SOFO_TEST_SECS") != "" else 14.0
	while t < secs:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
		if absf(fmod(t, 4.0)) < 0.1:
			switch_next()
		var target = player._nearest_enemy(30.0)
		if target:
			var to: Vector3 = target.global_position - player.global_position
			to.y = 0
			player.move_input = Vector2(to.x, to.z).normalized() if to.length() > 1.3 else Vector2.ZERO
			camera_rig.yaw = 0.0 if t < 11.5 else -1.1
			var r := randf()
			if player.finisher_target:
				player.press("finisher")
			elif t > 8.0 and t < 11.0:
				player.move_input = Vector2.ZERO  # stand still so the guards get their swings in
			elif r < 0.55:
				player.press("light")
			elif r < 0.7:
				player.press("heavy")
			elif r < 0.78:
				player.press("dodge")
		if shot_path != "" and absf(fmod(t, 10.0) - 6.0) < 0.1:
			get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "_%d.png" % int(t)))
	print("AUTOTEST done: wave=%d kills=%d controlled=%s hp=%.0f" % [wave + 1, kills, player.display_name(), player.hp])
	get_tree().quit()
