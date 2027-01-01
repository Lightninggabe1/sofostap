extends Node3D
## Battle-test prototype. Default level: Seh'b Shore, an open beach sandbox where
## any soldier can be spawned from the menu. SOFO_LEVEL=minnashore runs the
## v0.2 wave mode in the Minnashore bank courtyard instead.

const ToyScript := preload("res://scripts/toy.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const CameraScript := preload("res://scripts/camera_rig.gd")
const HudScript := preload("res://scripts/hud.gd")
const BattleScript := preload("res://scripts/battle.gd")
const MissionScript := preload("res://scripts/mission.gd")
## Squad chapters from Chapter 2 on (chapter_base.gd): level name -> script.
const CHAPTERS := {
	"chapter2": preload("res://scripts/chapter2.gd"),
	"chapter3": preload("res://scripts/chapter3.gd"),
	"chapter4": preload("res://scripts/chapter4.gd"),
	"chapter5": preload("res://scripts/chapter5.gd"),
	"chapter6": preload("res://scripts/chapter6.gd"),
	"chapter7": preload("res://scripts/chapter7.gd"),
	"glenwood": preload("res://scripts/roam.gd"),  # free roam: Chapter 6's land in peacetime
	"quincer": preload("res://scripts/roam_quincer.gd"),  # free roam: Chapter 2's valley in peacetime
	"orlov": preload("res://scripts/roam_orlov.gd"),  # free roam: Chapter 7's wood, the hard one
	"balaria": preload("res://scripts/roam_balaria.gd"),  # free roam: Chapter 3's bay after the deal
}
const WorldMapScript := preload("res://scripts/world_map.gd")
const MoonlitMapScript := preload("res://scripts/moonlit_map.gd")

const ARENA := 12.0
# each wave lists soldier ranks: 0 grunt, 1 sunglasses, 2 top hat, 3 sunglasses + top hat
const WAVES := [
	[0, 0, 0, 0],
	[0, 0, 0, 0, 1, 1],
	[0, 0, 0, 0, 1, 2],
	[0, 0, 0, 0, 1, 1, 2, 3],
]
const MAP_LEVELS := ["worldmap", "moonlitmap"]
const SQUAD := ["ellen", "william", "sheepy"]
const MAX_ATTACKERS := 4

var toys: Array = []
var allies: Array = []  # friendly soldiers who fight beside the squad (soldiers target them too)
var controlled := 0
var player  # the toy currently being controlled
var camera_rig
var hud
var settings  # settings.gd, opened from the menu
var photo  # photo_mode.gd, from the menu or P
var _started := 0  # when play began, for the end card
var gear_wheel  # gear_wheel.gd: press R, swipe, click
var rain: CPUParticles3D
var wave := -1
var alive := 0
var tokens_used := 0
var kills := 0
var busy := false
var level := "shore"
var infinite_ult := false
var sandbox_army := "tonkinese"  # sandbox: whose soldiers the menu brings in
var passive_enemies := false  # sandbox: soldiers stand still as training dummies
var sea: MeshInstance3D
var battle  # the field battle manager, only on the battle level
var mission  # Chapter 1 (mission.gd) or Chapter 2 (chapter2.gd), only on those levels
var end_card
var world_map  # the 3D Magical World map (world_map.gd), only on the worldmap level
var stats := {}  # fight measurements for bot playtests
var load_label: Label
## Phones and the web build get a lighter look: no shadows, no MSAA, a slightly
## lower 3D resolution. ?SOFO_LITE=0 / =1 forces it off / on.
var lite := false
var _load_t0 := 0
var _load_done := 0
var _load_total := 3.0  # loading steps expected, so the bar knows where 100% is
var load_fill: Control
var _cover_layer: CanvasLayer
var _cover: ColorRect


## Note a loading step: printed, shown on the loading screen, and moves the loading bar on.
## With ?SOFO_EXP=times the screen lists how long each step took.
func load_step(text: String) -> void:
	var ms := Time.get_ticks_msec() - _load_t0
	print("LOAD %s %dms" % [text, ms])
	_load_done += 1
	if load_label == null:
		return
	if "times" in env("SOFO_EXP"):
		load_label.text += "\n%s  %.1fs" % [text, ms / 1000.0]
	else:
		var nice := {"first frames": "Drawing the first frames...", "effects": "Ready!"}
		load_label.text = nice.get(text, "Building..." if text.begins_with("built") else "Preparing " + text + "...")
	_set_load_bar(float(_load_done) / maxf(_load_total, 1.0))


func _set_load_bar(k: float) -> void:
	if load_fill == null:
		return
	var w: float = load_fill.get_parent().size.x * clampf(k, 0.04, 1.0)
	var tw := load_fill.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(load_fill, "size:x", w, 0.25)


func stat(key: String, amount := 1.0) -> void:
	stats[key] = stats.get(key, 0.0) + amount


func _ready() -> void:
	if DisplayServer.get_name() == "headless":  # its window is square, which hides things that don't fit: be screen-shaped
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_load_t0 = Time.get_ticks_msec()
	randomize()
	lite = OS.has_feature("web") or OS.has_feature("mobile")
	if env("SOFO_LITE") != "":
		lite = env("SOFO_LITE") == "1"
	elif int(Settings.value("graphics")) > 0:
		lite = int(Settings.value("graphics")) == 2
	Settings.apply()
	FX.lite = lite
	FX.loaded = false
	if lite:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		add_child(Sharpness.new())
	get_viewport().mesh_lod_threshold = 4.0 if lite else 1.5  # how many pixels off a far-away model may be
	if env("SOFO_LEVEL") != "":
		level = env("SOFO_LEVEL")
	elif not _testing():
		level = "title"
	if FX.next_level != "":
		level = FX.next_level
	# put the loading screen up before building anything, so a slow phone shows a bar
	# instead of a blank screen while the level is made
	if level == "mission":
		_load_total = 3.0 + 4 + MissionScript.BANK_FLOORS.size()
	elif level in CHAPTERS:
		_load_total = 3.0 + CHAPTERS[level].ORIGIN.size()
	_make_cover()
	set_process(false)
	set_process_unhandled_input(false)
	load_label.text = "Building the world..."
	_set_load_bar(0.04)
	for i in 2:
		await get_tree().process_frame
	_setup_input()
	_start_audio()
	if level == "title":
		await _title()
		return
	if level == "mission" or level in CHAPTERS:
		FX.set_setting("last_level", level)  # the title screen's Continue
	if level == "minnashore":
		_build_environment()
		_build_arena()
		_build_bank()
		_build_city()
		_build_props()
	elif level == "battle":
		_build_battlefield()
	elif level == "mission" or level in CHAPTERS or level in MAP_LEVELS:
		pass  # mission.gd / world_map.gd build their own worlds below
	else:
		_build_shore()

	if not level in MAP_LEVELS:
		camera_rig = CameraScript.new()
		add_child(camera_rig)

	if level == "mission" or level in CHAPTERS:
		mission = (MissionScript if level == "mission" else CHAPTERS[level]).new()
		mission.main = self
		add_child(mission)
		mission.build()
		if env("SOFO_LOOKSHOTS") != "":
			_look_shots.call_deferred(env("SOFO_LOOKSHOTS"))
	elif level in MAP_LEVELS:
		world_map = (MoonlitMapScript if level == "moonlitmap" else WorldMapScript).new()
		world_map.main = self
		add_child(world_map)
		world_map.build()
	elif level != "battle":  # in battle, toys only appear when dropped in
		var starts := [Vector3(0, 0.1, 4), Vector3(-1.6, 0.1, 5), Vector3(1.6, 0.1, 5)]
		for i in SQUAD.size():
			_add_toy(SQUAD[i], starts[i])

	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS  # the menu works while paused
	add_child(layer)
	hud = HudScript.new()
	hud.main = self
	layer.add_child(hud)
	gear_wheel = preload("res://scripts/gear_wheel.gd").new()  # R: pick gadgets, potions and spells
	gear_wheel.main = self
	layer.add_child(gear_wheel)
	settings = Settings.new()
	settings.hud = hud
	layer.add_child(settings)
	photo = PhotoMode.new()
	photo.main = self
	layer.add_child(photo)
	FX.chapter_done.connect(_on_chapter_done)
	for t in toys:
		t.combo_changed.connect(hud.set_combo)
	if level == "battle":
		hud.mode = "rts"
		battle = BattleScript.new()
		battle.setup(self)
		add_child(battle)
	elif level in MAP_LEVELS:
		hud.mode = "map"
		world_map.ui.queue_redraw()
	else:
		switch_to(0)
		camera_rig.global_position = player.global_position + Vector3(0, 1, 0)
	load_step("built " + level)
	set_process(true)
	set_process_unhandled_input(true)
	await _warm_up()
	load_step("ready")
	FX.loaded = true
	_started = Time.get_ticks_msec()
	if env("SOFO_PHOTOTEST") != "":
		_photo_test(env("SOFO_PHOTOTEST"))
	if env("SOFO_SCREENTEST") != "":
		_screen_test(env("SOFO_SCREENTEST"))

	if level == "battle":
		pass
	elif level == "mission" or level in CHAPTERS:
		mission.start()
	elif level in MAP_LEVELS:
		if level == "moonlitmap":
			hud.show_banner("MOONLIT", "The Kingdom of King Gabriel and Queen Hannah", 3.0)
		else:
			hud.show_banner("THE MAGICAL WORLD", "The war table in Moonlit Palace", 3.0)
		world_map.start()
	elif level == "minnashore":
		_build_weather()
		hud.show_banner("MINNASHORE", "The Tonkinese powder bank · Chapter 1", 3.0)
		await get_tree().create_timer(2.0).timeout
		_next_wave()
	else:
		hud.show_banner("SEH'B SHORE", "Sandbox · open MENU to spawn soldiers and swap toys", 3.5)
		await get_tree().create_timer(1.5).timeout
		spawn("mixed")
	if env("SOFO_AUTOTEST") == "1":
		_autotest()
	if env("SOFO_BATTLETEST") != "":
		_battle_test(env("SOFO_BATTLETEST"))
	if env("SOFO_TOUCHTEST") != "":
		_touch_test()
	if env("SOFO_FXTEST") != "":
		_fx_test()
	# SOFO_CHTEST=<folder> runs any squad chapter's smoke test (SOFO_CH2TEST still works)
	var ch_test := env("SOFO_CHTEST") if env("SOFO_CHTEST") != "" else env("SOFO_CH2TEST")
	if ch_test != "" and level in CHAPTERS:
		mission.run_test(ch_test)
	if env("SOFO_MISSIONTEST") != "":
		_mission_test(env("SOFO_MISSIONTEST"))
	if env("SOFO_MAPTEST") != "" and world_map:
		world_map.run_test()
	if env("SOFO_PROBE") != "":
		probe()
		get_tree().quit()
	if env("SOFO_PERF") != "":
		var pr = load("res://tools/perf_run.gd").new()
		add_child(pr)
		pr.run(self, env("SOFO_PERF"))
	if env("SOFO_SHOWCASE") != "":
		_showcase(env("SOFO_SHOWCASE"))
	if env("SOFO_GADGETTEST") != "":
		_gadget_test(env("SOFO_GADGETTEST"))
	if env("SOFO_DRAGONTEST") != "":
		_dragon_test(env("SOFO_DRAGONTEST"))
	if env("SOFO_SHEEPYTEST") != "":
		_sheepy_test(env("SOFO_SHEEPYTEST"))
	if env("SOFO_KITTEST") != "":
		var kt = load("res://tools/kit_test.gd").new()
		add_child(kt)
		kt.run(self, env("SOFO_KITTEST"))


## The title screen (title.gd) needs none of the fighting: no toys, no HUD, no camera rig.
func _title() -> void:
	var title = preload("res://scripts/title.gd").new()
	title.main = self
	add_child(title)
	title.build()
	load_step("built title")
	for i in 4:
		await get_tree().process_frame
	load_step("first frames")
	load_step("ready")
	var tw := create_tween()
	tw.tween_property(_cover, "modulate:a", 0.0, 0.5)
	await tw.finished
	_cover_layer.queue_free()
	load_label = null
	load_fill = null
	FX.loaded = true
	if env("SOFO_TITLETEST") != "":
		await _title_test(title, env("SOFO_TITLETEST"))


## A chapter has just saved itself as finished: let the last lines play out, then the end card.
func _on_chapter_done(key: String, first: bool) -> void:
	if (_testing() and env("SOFO_ENDCARD") == "") or not (level == "mission" or level.begins_with("chapter")):
		return
	var secs := (Time.get_ticks_msec() - _started) / 1000
	var quiet := 0.0
	while quiet < 2.0:
		await get_tree().create_timer(0.25).timeout
		var talking: bool = hud.cinema or not mission.radio_q.is_empty() or mission.radio_t > 0.0
		quiet = 0.0 if talking else quiet + 0.25
	var card = preload("res://scripts/chapter_end.gd").new()
	hud.get_parent().add_child(card)
	card.setup(self, key, secs, first)
	end_card = card


## A test or a link that asks for something never lands on the title screen.
func _testing() -> bool:
	for k in ["AUTOTEST", "BATTLETEST", "TOUCHTEST", "FXTEST", "CHTEST", "CH2TEST", "CH1TEST", "MISSIONTEST", "MAPTEST", "PROBE", "SHOWCASE", "GADGETTEST", "SHEEPYTEST", "KITTEST", "LOOKSHOTS", "HITCH", "SCREENTEST", "PHOTOTEST"]:
		if env("SOFO_" + k) != "":
			return true
	return false


## SOFO_TITLETEST=<folder>: every page, every button in reach, then on into free roam.
func _title_test(title, folder: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var bad := 0
	for page in ["main", "story", "more"]:
		title.ui.page = page
		for i in 8:
			await get_tree().process_frame
		_save_shot("%s/title_%s.png" % [folder, page])
		var rects: Array = title.ui.items.map(func(i): return i["rect"])
		for a in rects.size():
			if not get_viewport().get_visible_rect().encloses(rects[a]):
				bad += 1
			for b in a:
				if (rects[a] as Rect2).intersects(rects[b]):
					bad += 1
		print("TITLE page %s: %d buttons, %d bad" % [page, rects.size(), bad])
		if rects.is_empty():
			bad += 1
	title.ui._act("codex")
	await get_tree().process_frame
	if not title.codex.visible:
		bad += 1
	title.close_codex()
	print("TITLE ", "FAIL" if bad else "ok")
	get_tree().quit(1 if bad else 0)


## SOFO_PHOTOTEST=<folder>: every photo mode button by touch; everyone must end up where they stood.
func _photo_test(folder: String) -> void:
	Stash.reset_for_test()
	await get_tree().create_timer(3.0).timeout
	var bad := 0
	var stood: Array = toys.map(func(t): return t.global_position)
	hud.toggle_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	_save_shot(folder + "/menu.png")
	print("SCREEN size ", get_viewport().get_visible_rect().size)
	for k in hud._menu_pages().size():
		hud._menu_action("mtab:%d" % k)
		await get_tree().process_frame
		await get_tree().process_frame
		_save_shot("%s/menu_%d.png" % [folder, k])
		bad += _screen_check("menu page %d" % k, hud.menu_items)
		for i in hud.menu_items:  # big enough for a thumb
			if (i["rect"] as Rect2).size.y < 40.0 * hud.u:
				bad += 1
				print("PHOTO FAIL: %s is too small to press" % i["label"])
	hud._menu_action("mtab:0")
	await get_tree().process_frame
	await get_tree().process_frame
	var way: Array = hud.menu_items.filter(func(i): return i["action"] == "photo")
	if way.is_empty() and hud.mode in ["rts", "map"]:
		print("PHOTO ", "FAIL" if bad else "ok (no photos here)")
		get_tree().quit(1 if bad else 0)
		return
	if way.is_empty():
		print("PHOTO FAIL: not in the menu")
		get_tree().quit(1)
		return
	_touch((way[0]["rect"] as Rect2).get_center(), true)
	_touch((way[0]["rect"] as Rect2).get_center(), false)
	for i in 3:
		await get_tree().process_frame
	if not photo.is_open or not get_tree().paused or hud.visible:
		bad += 1
		print("PHOTO FAIL: didn't open")
	bad += _screen_check("photo", photo.items)
	var n := 0
	for a in ["pose", "pose", "look", "squad", "pose", "frame", "who", "pose", "look", "pose", "frame", "time", "pose", "look", "frame", "pose", "look", "time", "time", "pose", "look", "time", "sky", "sky", "sky", "sky", "snap"]:
		for it in photo.items.duplicate():
			if it["act"] == a:
				_touch((it["rect"] as Rect2).get_center(), true)
				_touch((it["rect"] as Rect2).get_center(), false)
				await get_tree().create_timer(0.15).timeout
				if a in ["pose", "squad", "frame", "time", "sky"]:
					n += 1
					photo.hide_ui = n % 2 == 0
					await get_tree().process_frame
					await get_tree().process_frame
					_save_shot("%s/photo_%02d_%s.png" % [folder, n, a])
					photo.hide_ui = false
					await get_tree().process_frame
				break
	var y0: float = photo.yaw
	var e := InputEventScreenDrag.new()
	_touch(get_viewport().get_visible_rect().size * Vector2(0.4, 0.4), true)
	e.position = get_viewport().get_screen_transform() * (get_viewport().get_visible_rect().size * Vector2(0.5, 0.4))
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_equal_approx(photo.yaw, y0):
		bad += 1
		print("PHOTO FAIL: a drag doesn't turn the camera")
	photo.act("close")
	await get_tree().process_frame
	if get_tree().paused or not hud.visible or not camera_rig.cam.current:
		bad += 1
		print("PHOTO FAIL: didn't close properly")
	for i in toys.size():
		if (toys[i].global_position - stood[i]).length() > 1.5:
			bad += 1
			print("PHOTO FAIL: %s was left at %s" % [toys[i].kit_id, toys[i].global_position])
	var sky = mission.get("sky") if mission else null
	if sky and (sky.rain > 0.0 or sky.bow > 0.0 or not sky._was.is_empty()):
		bad += 1
		print("PHOTO FAIL: left the weather changed")
	print("PHOTO ", "FAIL" if bad else "ok")
	get_tree().quit(1 if bad else 0)


## SOFO_SCREENTEST=<folder>: the settings screen and the end-of-chapter card, by touch.
func _screen_test(folder: String) -> void:
	Stash.reset_for_test()
	await get_tree().create_timer(1.5).timeout
	var bad := 0
	var old := {}
	for r in Settings.ROWS:
		old[r[0]] = Settings.value(r[0])
	settings.open()
	for i in 4:
		await get_tree().process_frame
	_save_shot(folder + "/settings.png")
	bad += _screen_check("settings", settings.items)
	for it in settings.items.duplicate():
		if it["act"] == "close":
			continue
		var r: Array = Settings.ROWS[it["row"]]
		var spot: Vector2 = (it["rect"] as Rect2).get_center()
		_touch(spot, true)
		_touch(spot, false)
		await get_tree().process_frame
		var v = Settings.value(r[0])
		var ok: bool = absf(float(v) - 0.5) < 0.06 if it["act"] == "slide" else (v == r[4][it["k"]] if r[3] is String else int(v) == it["k"])
		if not ok:
			bad += 1
			print("SCREEN %s did not change: %s" % [r[0], v])
	for k in old:
		settings._put(k, old[k])
	var x: Vector2 = (settings.items[0]["rect"] as Rect2).get_center()
	_touch(x, true)
	_touch(x, false)
	await get_tree().process_frame
	if settings.is_open or get_tree().paused:
		bad += 1
		print("SCREEN settings did not close")
	for key in ["chapter1", "chapter7"]:
		var card = preload("res://scripts/chapter_end.gd").new()
		hud.get_parent().add_child(card)
		card.setup(self, key, 754, key == "chapter1")
		await get_tree().create_timer(2.2).timeout
		_save_shot("%s/end_%s.png" % [folder, key])
		bad += _screen_check(key, card.items)
		var stay: Vector2 = (card.items[1]["rect"] as Rect2).get_center()
		_touch(stay, true)
		_touch(stay, false)
		await get_tree().process_frame
		if not card.closed:
			bad += 1
			print("SCREEN card did not close")
	print("SCREEN ", "FAIL" if bad else "ok")
	get_tree().quit(1 if bad else 0)


func _screen_check(what: String, list: Array) -> int:
	var bad := 0
	for i in list.size():
		var a: Rect2 = list[i]["rect"]
		if not get_viewport().get_visible_rect().encloses(a):
			bad += 1
		for j in i:
			if a.intersects(list[j]["rect"]):
				bad += 1
	print("SCREEN %s: %d buttons, %d bad" % [what, list.size(), bad])
	return bad + (1 if list.is_empty() else 0)


func _touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_screen_transform() * p
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _add_toy(id: String, pos: Vector3, slot := -1):
	var t = ToyScript.new()
	t.setup(id, self)
	add_child(t)
	t.global_position = pos
	t.camera_rig = camera_rig
	t.knocked_out.connect(_on_toy_ko)
	camera_rig.arm.add_excluded_object(t.get_rid())
	if slot < 0:
		toys.append(t)
	else:
		toys[slot] = t
	if hud:
		t.combo_changed.connect(hud.set_combo)
	return t


## Music and background sound for this level.
func _start_audio() -> void:
	SFX.far_world = level == "battle"
	match level:
		"battle":
			SFX.ambience("amb_field")
			SFX.music("music_battle")
			SFX.music_follows_intensity = false
		"chapter7":
			SFX.ambience("amb_shore")
			SFX.music("music_fight")
			SFX.music_follows_intensity = true
		"title":
			SFX.ambience("amb_night")
			SFX.music("music_roam")
			SFX.music_follows_intensity = false
		"glenwood", "quincer", "balaria", "orlov":
			SFX.ambience("amb_shore" if level == "balaria" else "amb_day")
			SFX.music("music_roam")
			SFX.music_follows_intensity = false
		"chapter6":
			SFX.ambience("amb_storm")
			SFX.music("music_battle")
			SFX.music_follows_intensity = true
		"minnashore", "mission", "chapter2", "chapter3", "chapter4", "chapter5":
			SFX.ambience("amb_field")
			SFX.music("music_fight")
			SFX.music_follows_intensity = true
		_:
			SFX.ambience("amb_shore")
			SFX.music("music_fight")
			SFX.music_follows_intensity = true


## Fight music swells when soldiers are close to the toy you control.
func _update_intensity() -> void:
	if mission:
		SFX.intensity = mission.intensity()
		return
	var t = controlled_toy()
	if t == null:
		SFX.intensity = 0.0
		return
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(t.global_position) < 16.0:
			n += 1
	SFX.intensity = clampf(n / 3.0, 0.0, 1.0)


# Phones build each new look (material, light setup, effect) the first time it is
# drawn, which made the first seconds and every area change stutter. Draw it all
# once behind a cover while loading so that cost is paid up front.
func _make_cover() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_cover_layer = layer
	var cover := ColorRect.new()
	cover.color = Color(0.07, 0.05, 0.11)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	_cover = cover
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	cover.add_child(box)
	var title := Label.new()
	title.text = "SOFOSTAP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36))
	title.add_theme_color_override("font_shadow_color", Color(0.42, 0.24, 0.06))
	title.add_theme_constant_override("shadow_offset_y", 3)
	box.add_child(title)
	if OS.has_feature("web"):
		var step := Label.new()
		step.text = "STEP 3 OF 3 · GETTING READY"
		step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		step.add_theme_font_size_override("font_size", 14)
		step.add_theme_color_override("font_color", Color(0.84, 0.78, 0.86))
		box.add_child(step)
	var track := Panel.new()
	track.custom_minimum_size = Vector2(420, 22)
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.17, 0.125, 0.22)
	ts.set_corner_radius_all(11)
	track.add_theme_stylebox_override("panel", ts)
	box.add_child(track)
	var fill := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(1.0, 0.75, 0.3)
	fs.set_corner_radius_all(11)
	fs.border_width_bottom = 4
	fs.border_color = Color(0.85, 0.55, 0.15)
	fill.add_theme_stylebox_override("panel", fs)
	fill.position = Vector2.ZERO
	fill.size = Vector2(16, 22)
	track.add_child(fill)
	load_fill = fill
	var lbl := Label.new()
	lbl.text = "Loading..."
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lbl)
	load_label = lbl


func _warm_up() -> void:
	var layer := _cover_layer
	var cover := _cover
	load_label.text = "Getting the city ready..."
	var was_muted: bool = SFX.muted
	SFX.muted = true
	var cam: Camera3D = get_viewport().get_camera_3d()
	for i in 2:
		await get_tree().process_frame
	load_step("first frames")
	if mission:
		await mission.warm_up(cam)
	if world_map:
		await world_map.warm_up()
	var before := get_children()
	if cam and not world_map:
		var front := cam.global_position - cam.global_transform.basis.z * 3.0
		for el in ["karate", "dark", "fire", "ice", "stink", "carrot", "dust", "gun", "magic"]:
			FX.burst(front, el, true)
		MFX.warm_up(front)
	for i in 4:
		await get_tree().process_frame
	# the warm-up effects have done their job (shaders ready): hide them before the cover lifts
	# (they free themselves on their own timers)
	for c in get_children():
		if not c in before and c is Node3D:
			(c as Node3D).visible = false
	load_step("effects")
	SFX.muted = was_muted
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(cover, "modulate:a", 0.0, 0.3)
	await tw.finished
	layer.queue_free()
	load_label = null
	load_fill = null


func _process(delta: float) -> void:
	if env("SOFO_HITCH") != "":
		_hitch_log()
	_fight_tick(delta)
	_update_intensity()
	if alive > 0:
		stat("fight_secs", delta)
	if rain and player:
		rain.global_position = player.global_position + Vector3(0, 9, 0)
	if sea:
		var m: StandardMaterial3D = sea.material_override
		m.uv1_offset += Vector3(delta * 0.01, delta * 0.02, 0)


# ---------- fair fights ----------
# Squadmates (and friendly knights) each keep one enemy busy, shadow-boxing without
# hurting it, until the player has beaten their share of the fight themselves:
# 3 in a small fight, 5 in a big one (fewer if there aren't enough to go round).

var fight := {}  # enemy instance id -> true: everyone who has joined the current fight
var fight_kills := 0
var fight_quota := 0
var fight_quiet := 0.0
var fight_stall := 0.0


func duel_held() -> bool:
	return fight_quota > 0 and fight_kills < fight_quota


## Is this enemy part of a fight where squadmates are only holding their opponents?
func held_for(e) -> bool:
	return duel_held() and fight.has(e.get_instance_id())


func in_fight(e) -> bool:
	return fight.has(e.get_instance_id())


## The player beat one of the fight's enemies.
func fight_kill(e) -> void:
	if not duel_held() or not in_fight(e):
		return
	fight_kills += 1
	if env("SOFO_FIGHTLOG") != "":
		print("FIGHT player kill %d/%d held_hits=%d" % [fight_kills, fight_quota, stats.get("held_hits", 0)])
	if fight_kills >= fight_quota and player:
		FX.number(player.global_position + Vector3(0, 2.2, 0), "SQUAD, GO!", Color(1.0, 0.85, 0.35), true)


func _fight_tick(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var engaged := 0
	var free := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive() or e.unaware or e.kind == "scientist" or not e.is_visible_in_tree():
			continue
		if (e.global_position - player.global_position).length() > 26.0:
			continue
		engaged += 1
		var id: int = e.get_instance_id()
		if not fight.has(id):
			if fight.is_empty():
				fight_kills = 0
			fight[id] = true
		var by = e.get("duel_by")
		if by == null or not is_instance_valid(by) or by.is_down() or by.get("duel_target") != e:
			free += 1
	if engaged == 0:
		if not fight.is_empty():
			fight_quiet += delta
			if fight_quiet > 4.0:
				if env("SOFO_FIGHTLOG") != "":
					print("FIGHT over size=%d kills=%d/%d held_hits=%d" % [fight.size(), fight_kills, fight_quota, stats.get("held_hits", 0)])
				fight.clear()
				fight_quota = 0
				fight_kills = 0
		return
	fight_quiet = 0.0
	var was := fight_quota
	fight_quota = maxi(fight_quota, _fight_quota())
	if fight_quota != was and env("SOFO_FIGHTLOG") != "":
		print("FIGHT size=%d quota=%d kills=%d" % [fight.size(), fight_quota, fight_kills])
	# never leave the player with nobody to fight: if every enemy is being held, let the squad loose
	if duel_held() and free == 0:
		fight_stall += delta
		if fight_stall > 2.5:
			fight_kills = fight_quota
			if env("SOFO_FIGHTLOG") != "":
				print("FIGHT released: nobody left for the player")
	else:
		fight_stall = 0.0


func _fight_quota() -> int:
	# squadmates with nobody spare to hold just stay with the player
	var big: bool = fight.size() >= 8 or (mission != null and mission.get("brawl") == true)
	return clampi(fight.size(), 1, 5 if big else 3)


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
	for t in toys + allies:
		if t.is_down() or not t.is_visible_in_tree() or t.process_mode == Node.PROCESS_MODE_DISABLED:  # (sitting a lesson out)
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
	if mission and mission.has_method("on_wipe"):
		mission.on_wipe()  # Chapter 6: everyone wakes at the last lantern they lit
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
	if passive_enemies:
		return false
	# in a mission brawl the fight is spread over the whole squad, so more soldiers swing at once
	var cap := MAX_ATTACKERS * 3 if mission and mission.get("brawl") == true else MAX_ATTACKERS
	if tokens_used < cap:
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
	SFX.play("alarm", -6.0)
	if mission:
		mission.reinforce(pos, count)
		return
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


func _spawn_enemy(pos: Vector3, rank: int, kind := "melee") -> void:
	var e = EnemyScript.new()
	if level in ["shore", "minnashore"]:
		e.army = sandbox_army
	e.setup(rank, self, kind)
	add_child(e)
	e.global_position = pos + Vector3(0, 0.1, 0)
	e.died.connect(_on_enemy_died)
	alive += 1
	FX.puff(pos + Vector3(0, 0.5, 0), Color(0.35, 1.0, 0.6), 18, 0.06)


func _on_enemy_died(_e) -> void:
	alive -= 1
	kills += 1
	if level == "minnashore" and alive <= 0 and not busy:
		busy = true
		await get_tree().create_timer(1.2).timeout
		busy = false
		_next_wave()


# ---------- sandbox ----------

const SPAWNS := {
	"grunt": [[0, "melee"], [0, "melee"], [0, "melee"]],
	"sunglasses": [[1, "melee"]],
	"tophat": [[2, "melee"]],
	"boss": [[3, "melee"]],
	"ranged": [[0, "ranged"], [0, "ranged"]],
	"shield": [[0, "shield"], [0, "shield"]],
	"mixed": [[0, "melee"], [0, "melee"], [0, "shield"], [0, "ranged"], [1, "melee"], [2, "melee"]],
}


func spawn(key: String) -> void:
	var group: Array = SPAWNS[key]
	var fwd := Vector3(0, 0, -1)
	if player:
		fwd = player._forward()
	var centre: Vector3 = (player.global_position if player else Vector3.ZERO) + fwd * 7.0
	for i in group.size():
		var a := TAU * float(i) / float(group.size())
		var pos := centre + Vector3(sin(a), 0, cos(a)) * (1.5 if group.size() > 1 else 0.0)
		pos.x = clampf(pos.x, -20, 20)
		pos.z = clampf(pos.z, -12, 20)
		_spawn_enemy(Vector3(pos.x, 0, pos.z), group[i][0], group[i][1])


func travel(to: String) -> void:
	FX.next_level = to
	if level in ["glenwood", "quincer", "balaria", "orlov"]:
		Stash.save()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func clear_enemies() -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		e.queue_free()
	alive = 0
	tokens_used = 0


func heal_squad() -> void:
	for t in toys:
		t.revive(1.0)
		t.cooldowns = [0.0, 0.0]


func replace_toy(id: String) -> void:
	# swap the controlled toy for another one from the roster
	var old = player
	var slot := controlled
	var pos: Vector3 = old.global_position
	camera_rig.arm.remove_excluded_object(old.get_rid())
	old.remove_from_group("toys")
	old.queue_free()
	player = null
	var t = _add_toy(id, pos, slot)
	FX.puff(pos + Vector3(0, 0.6, 0), Color(1, 1, 1), 20)
	switch_to(slot)


# ---------- input ----------

func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"light": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE],
		"block": [KEY_L, KEY_SHIFT], "finisher": [KEY_E],
		"switch": [KEY_TAB, KEY_Q],
		"ability_1": [KEY_U], "ability_2": [KEY_I], "ultimate": [KEY_O], "menu": [KEY_M, KEY_ESCAPE], "command": [KEY_C], "toy_1": [KEY_1], "toy_2": [KEY_2], "toy_3": [KEY_3], "team": [KEY_G], "pounce": [KEY_F],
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
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P and not hud.menu_open:
		photo.open()
		return
	if event.is_action_pressed("menu"):
		hud.toggle_menu()
	if event.is_action_pressed("command") and battle and battle.mode == "hero":
		battle.back_to_command()
	if event.is_action_pressed("switch") and not (player and player.parkour and event is InputEventKey and (event.keycode == KEY_Q or event.physical_keycode == KEY_Q)):
		switch_next()
	if event.is_action_pressed("pounce") and mission and mission.has_method("pounce_ready") and mission.pounce_ready():
		mission.do_pounce()
	if event.is_action_pressed("team") and mission:
		mission.next_team()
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
	moon.shadow_enabled = not lite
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


var _window_texs: Array = []


## Lit-window pattern for tower blocks; a few variants are made once and reused.
func _window_texture() -> ImageTexture:
	if _window_texs.size() >= 3:
		return _window_texs[randi() % _window_texs.size()]
	var tex := _make_window_texture()
	_window_texs.append(tex)
	return tex


## Rows of windows at night: each a frame with a bar across, some lit, some with a blind or curtains half drawn,
## brighter towards the ceiling; the dark ones just catch a little sky.
func _make_window_texture() -> ImageTexture:
	var img := Image.create(256, 512, false, Image.FORMAT_RGB8)
	img.fill(Color.BLACK)
	var palette := [Color(1.0, 0.76, 0.46), Color(1.0, 0.66, 0.36), Color(0.98, 0.84, 0.62), Color(0.62, 0.74, 0.9)]
	for y in 14:
		for x in 6:
			var at := Vector2i(x * 42 + 12, y * 36 + 7)
			var lit := randf() < 0.36
			var c: Color = palette[mini(randi() % 5, 3)] * randf_range(0.30, 0.85) if lit else Color(0.020, 0.026, 0.045)
			for row in 24:
				img.fill_rect(Rect2i(at.x, at.y + row, 20, 1), c * (1.0 - 0.55 * row / 24.0))
			if lit:
				match randi() % 4:
					0:  # a blind, part way down
						img.fill_rect(Rect2i(at.x, at.y, 20, randi_range(6, 16)), c * 0.42)
					1:  # curtains
						img.fill_rect(Rect2i(at.x, at.y, 5, 24), c * 0.30)
						img.fill_rect(Rect2i(at.x + 15, at.y, 5, 24), c * 0.30)
					2:  # a lamp in the corner of the room
						img.fill_rect(Rect2i(at.x + 12, at.y + 9, 4, 4), c * 1.15)
			img.fill_rect(Rect2i(at.x + 9, at.y, 2, 24), Color.BLACK)
			img.fill_rect(Rect2i(at.x, at.y + 9, 20, 2), Color.BLACK)
			img.fill_rect(Rect2i(at.x - 2, at.y + 24, 24, 2), Color(0.03, 0.03, 0.04))
	img.generate_mipmaps()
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


# ---------- Seh'b Shore: the soft toys' holiday beach, at sunset ----------

func _build_shore() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.27, 0.55)
	sky_mat.sky_horizon_color = Color(1.0, 0.62, 0.42)
	sky_mat.ground_horizon_color = Color(0.95, 0.6, 0.45)
	sky_mat.ground_bottom_color = Color(0.3, 0.22, 0.28)
	sky_mat.sun_angle_max = 30.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.85  # the sunset sky is bright: keep whites from blowing out
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.66, 0.55)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 1.2
	sun.shadow_enabled = not lite
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-20, 9, -30), Vector3.ZERO)

	# sand
	var ground := StaticBody3D.new()
	add_child(ground)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(140, 1, 140)
	col.shape = sh
	col.position.y = -0.5
	ground.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(140, 140)
	mi.mesh = pm
	var sand := _mat(Color(0.86, 0.76, 0.6), 1.0)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	tex.as_normal_map = true
	tex.bump_strength = 4.0
	sand.normal_enabled = true
	sand.normal_texture = tex
	sand.normal_scale = 0.4
	sand.uv1_scale = Vector3(30, 30, 30)
	mi.material_override = sand
	ground.add_child(mi)

	# the sea along the north edge, with a strip of wet sand and foam
	sea = MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(160, 70)
	sea.mesh = sp
	var water := _mat(Color(0.12, 0.42, 0.55), 0.08, 0.2)
	water.metallic_specular = 1.0
	var wn := NoiseTexture2D.new()
	var wnoise := FastNoiseLite.new()
	wnoise.frequency = 0.08
	wn.noise = wnoise
	wn.seamless = true
	wn.as_normal_map = true
	water.normal_enabled = true
	water.normal_texture = wn
	water.normal_scale = 0.5
	water.uv1_scale = Vector3(20, 10, 1)
	sea.material_override = water
	sea.position = Vector3(0, 0.03, -50)
	add_child(sea)
	_box(Vector3(160, 0.02, 3), Vector3(0, 0.015, -14.2), _mat(Color(0.7, 0.58, 0.45), 0.3), false)
	_box(Vector3(160, 0.03, 0.5), Vector3(0, 0.03, -15.4), _mat(Color(0.97, 0.97, 0.95), 0.6), false)

	# keep the fight on the beach: water to the north, dunes elsewhere
	for w in [[Vector3(0, 1, -15.5), Vector3(80, 2, 0.5)], [Vector3(0, 1, 26), Vector3(80, 2, 0.5)],
			[Vector3(-26, 1, 5), Vector3(0.5, 2, 44)], [Vector3(26, 1, 5), Vector3(0.5, 2, 44)]]:
		var sb := StaticBody3D.new()
		sb.position = w[0]
		add_child(sb)
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = w[1]
		c.shape = b
		sb.add_child(c)
	var dune := _mat(Color(0.88, 0.74, 0.56), 1.0)
	for p in [Vector3(-30, 0, 10), Vector3(30, 0, 6), Vector3(0, 0, 32), Vector3(-22, 0, 30), Vector3(22, 0, 30)]:
		var d := MeshInstance3D.new()
		var ds := SphereMesh.new()
		d.mesh = ds
		d.material_override = dune
		d.position = p
		d.scale = Vector3(9, 2.5, 7)
		add_child(d)

	_build_holiday_home(Vector3(15, 0, 14))
	var rock := _mat(Color(0.48, 0.45, 0.47), 0.9)
	for r in [[Vector3(-9, 0, -6), 1.4], [Vector3(-10.5, 0, -4.8), 0.8], [Vector3(10, 0, -8), 1.1], [Vector3(-16, 0, 9), 1.6], [Vector3(6, 0, 12), 0.7]]:
		var size: float = r[1]
		var sb := StaticBody3D.new()
		sb.position = r[0]
		add_child(sb)
		var c := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = size * 0.9
		cs.height = size * 1.4
		c.shape = cs
		c.position.y = size * 0.5
		sb.add_child(c)
		var rm := MeshInstance3D.new()
		var rs := SphereMesh.new()
		rs.radial_segments = 9
		rs.rings = 5
		rm.mesh = rs
		rm.material_override = rock
		rm.scale = Vector3(size * 1.1, size * 0.75, size)
		rm.position.y = size * 0.35
		rm.rotation.y = randf() * TAU
		sb.add_child(rm)
	for p in [Vector3(-6, 0, 10), Vector3(-19, 0, -2), Vector3(18, 0, -3)]:
		_umbrella(p)
	for p in [Vector3(-21, 0, 16), Vector3(21, 0, 4), Vector3(9, 0, 20)]:
		_palm(p)


# ---------- Glenwood Fields: open farmland for the field battle ----------

func _build_battlefield() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.5, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_horizon_color = Color(0.7, 0.8, 0.85)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 1.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.82, 0.9)
	env.fog_density = 0.0015
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.45
	sun.shadow_enabled = not lite
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-30, 50, 20), Vector3.ZERO)

	var ground := StaticBody3D.new()
	add_child(ground)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(300, 1, 300)
	col.shape = sh
	col.position.y = -0.5
	ground.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	mi.mesh = pm
	var grass := _mat(Color(0.28, 0.48, 0.2), 1.0)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 3.0
	grass.normal_enabled = true
	grass.normal_texture = tex
	grass.uv1_scale = Vector3(40, 40, 40)
	mi.material_override = grass
	ground.add_child(mi)
	# a dirt road through the middle and patchwork fields
	_box(Vector3(5, 0.02, 160), Vector3(18, 0.01, 0), _mat(Color(0.55, 0.45, 0.32)), false)
	for f in [[Vector3(-40, 0.01, 30), Color(0.75, 0.68, 0.35)], [Vector3(40, 0.01, -35), Color(0.45, 0.6, 0.3)], [Vector3(-42, 0.01, -40), Color(0.62, 0.55, 0.3)]]:
		_box(Vector3(24, 0.02, 30), f[0], _mat(f[1]), false)
	# distant hills
	var hill := _mat(Color(0.32, 0.5, 0.3), 1.0)
	for p in [Vector3(-90, 0, -80), Vector3(0, 0, -110), Vector3(90, 0, -70), Vector3(-100, 0, 60), Vector3(100, 0, 70)]:
		var h := MeshInstance3D.new()
		h.mesh = SphereMesh.new()
		h.material_override = hill
		h.position = p
		h.scale = Vector3(45, 14, 30)
		add_child(h)
	# trees and Glenwood's cottages along the edges
	var trunk := _mat(Color(0.4, 0.28, 0.18))
	var leaves := Plush.fabric(Color(0.25, 0.5, 0.25))
	for i in 26:
		var a := randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * randf_range(55, 75)
		var t := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.25
		cyl.bottom_radius = 0.35
		cyl.height = 3.0
		t.mesh = cyl
		t.material_override = trunk
		t.position = p + Vector3(0, 1.5, 0)
		add_child(t)
		var crown := MeshInstance3D.new()
		crown.mesh = SphereMesh.new()
		crown.material_override = leaves
		crown.position = p + Vector3(0, 4.0, 0)
		crown.scale = Vector3.ONE * randf_range(2.2, 3.2)
		add_child(crown)
	var wall := Plush.fabric(Color(0.95, 0.9, 0.82), 0.2)
	var roof_mat := Plush.fabric(Color(0.6, 0.3, 0.25), 0.2)
	for p in [Vector3(-30, 0, 52), Vector3(-20, 0, 56), Vector3(25, 0, 54), Vector3(36, 0, 50)]:
		_box(Vector3(6, 3.5, 5), p + Vector3(0, 1.75, 0), wall, false)
		var roof := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.0
		rm.bottom_radius = 4.6
		rm.height = 2.4
		rm.radial_segments = 4
		roof.mesh = rm
		roof.material_override = roof_mat
		roof.position = p + Vector3(0, 4.7, 0)
		roof.rotation.y = PI / 4
		add_child(roof)


func _umbrella(p: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.04
	cyl.height = 2.6
	pole.mesh = cyl
	pole.material_override = _mat(Color(0.95, 0.95, 0.92))
	pole.position = p + Vector3(0, 1.3, 0)
	add_child(pole)
	var colours := [Color(0.95, 0.35, 0.35), Color(0.98, 0.95, 0.9), Color(0.35, 0.6, 0.95)]
	var top := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 1.5
	cone.height = 0.6
	cone.radial_segments = 12
	top.mesh = cone
	top.material_override = Plush.fabric(colours[randi() % colours.size()])
	top.position = p + Vector3(0, 2.7, 0)
	add_child(top)
	_box(Vector3(0.9, 0.03, 1.8), p + Vector3(0.9, 0.02, 0.6), Plush.fabric(colours[randi() % colours.size()]), false)


func _palm(p: Vector3) -> void:
	var trunk_mat := _mat(Color(0.5, 0.36, 0.24))
	var leaf_mat := Plush.fabric(Color(0.25, 0.55, 0.3))
	var top := p
	for i in 6:
		var seg := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.16
		cyl.bottom_radius = 0.2
		cyl.height = 0.9
		seg.mesh = cyl
		seg.material_override = trunk_mat
		top += Vector3(0.12 * i * 0.3, 0.85, 0)
		seg.position = top
		seg.rotation.z = -0.08 * i
		add_child(seg)
	for i in 6:
		var leaf := MeshInstance3D.new()
		var ls := SphereMesh.new()
		leaf.mesh = ls
		leaf.material_override = leaf_mat
		var a := TAU * i / 6.0
		leaf.position = top + Vector3(sin(a) * 1.0, 0.3, cos(a) * 1.0)
		leaf.scale = Vector3(0.35, 0.08, 1.2)
		leaf.rotation = Vector3(0.35, a, 0)
		add_child(leaf)


func _build_holiday_home(p: Vector3) -> void:
	# the soft toys' holiday home: a pastel beach house with warm windows
	var wall := Plush.fabric(Color(0.98, 0.86, 0.8), 0.2)
	_box(Vector3(6, 3.2, 5), p + Vector3(0, 1.6, 0), wall)
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.0
	rm.bottom_radius = 4.6
	rm.height = 2.2
	rm.radial_segments = 4
	roof.mesh = rm
	roof.material_override = Plush.fabric(Color(0.35, 0.6, 0.75), 0.2)
	roof.position = p + Vector3(0, 4.3, 0)
	roof.rotation.y = PI / 4
	roof.scale = Vector3(1.0, 1.0, 0.85)
	add_child(roof)
	var glow := _glow(Color(1.0, 0.78, 0.45), 2.2)
	for x in [-1.6, 1.6]:
		_box(Vector3(1.0, 1.0, 0.05), p + Vector3(x, 1.9, -2.52), glow, false)
	_box(Vector3(1.1, 2.0, 0.05), p + Vector3(0, 1.0, -2.52), _mat(Color(0.45, 0.3, 0.25)), false)
	var porch := OmniLight3D.new()
	porch.light_color = Color(1.0, 0.75, 0.45)
	porch.light_energy = 1.5
	porch.omni_range = 6.0
	porch.position = p + Vector3(0, 2.6, -3.3)
	add_child(porch)
	var sign := Label3D.new()
	sign.text = "SEH'B SHORE"
	sign.font_size = 90
	sign.pixel_size = 0.008
	sign.modulate = Color(0.25, 0.3, 0.45)
	sign.position = p + Vector3(0, 3.0, -2.56)
	sign.rotation.y = PI
	add_child(sign)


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

## SOFO_FXTEST=1: every toy uses both abilities and its ultimate on a row of guards.
## SOFO_SLICE=2/4: the second quarter of a long list, so four copies can share one test.
func _slice(list: Array) -> Array:
	var q := env("SOFO_SLICE").split("/")
	if q.size() < 2:
		return list
	var out: Array = []
	for i in list.size():
		if i % int(q[1]) == int(q[0]) - 1:
			out.append(list[i])
	return out


func _fx_test() -> void:
	await get_tree().create_timer(1.5).timeout
	var ids: Array = _slice(ToyScript.KITS.keys())
	for id in ids:
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		for k in 3:
			_spawn_enemy(player.global_position + player._forward() * (3.0 + k) + Vector3(k - 1, 0, 0), 0)
		replace_toy(id)
		await get_tree().create_timer(0.3).timeout
		var shots := env("SOFO_SHOT")  # folder: saves a frame of each move mid-effect
		for i in 2:
			player.cooldowns[i] = 0.0
			player._try_ability(i)
			await get_tree().create_timer(0.4).timeout
			if shots != "":
				_save_shot("%s/%s_%d.png" % [shots, id, i])
			await get_tree().create_timer(1.6).timeout
		player._start_ability(player.kit["ult"])
		await get_tree().create_timer(0.6).timeout
		if shots != "":
			_save_shot("%s/%s_ult.png" % [shots, id])
		await get_tree().create_timer(2.4).timeout
		print("FXTEST ", id, " nodes=", get_tree().get_node_count(), " fps=", Engine.get_frames_per_second())
	print("FXTEST done")
	get_tree().quit()


func _autotest() -> void:
	var shot_path := env("SOFO_SHOT")
	var t := 0.0
	var secs := float(env("SOFO_TEST_SECS")) if env("SOFO_TEST_SECS") != "" else 14.0
	while t < secs:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
		if absf(fmod(t, 4.0)) < 0.1:
			switch_next()
		if level == "shore" and alive < 3 and absf(fmod(t, 3.0)) < 0.1:
			spawn(["mixed", "boss", "shield", "ranged"][int(t / 3.0) % 4])
		if absf(fmod(t, 5.0) - 2.0) < 0.1:
			player.press(["ability_1", "ability_2", "ultimate"][int(t) % 3])
		if absf(t - 20.0) < 0.1:
			replace_toy("snowy")
		if absf(t - 30.0) < 0.1:
			replace_toy("rudolph")
		if absf(t - 8.0) < 0.1:
			infinite_ult = true
		if shot_path != "" and absf(t - (secs - 1.0)) < 0.1:
			hud.toggle_menu()
			if env("SOFO_CODEX") != "":
				hud.open_codex()
				hud.codex.cat = int(env("SOFO_CODEX"))
				hud.codex.entry = 1
		if shot_path != "" and absf(t - (secs - 0.6)) < 0.1:
			_save_shot(shot_path.replace(".png", "_menu.png"))
		if env("SOFO_DEBUG") == "1" and absf(fmod(t, 2.0)) < 0.1:
			var dbg: Array = get_tree().get_nodes_in_group("enemies")
			print("t=%.0f alive=%d player=%s %s" % [t, alive, player.global_position.snapped(Vector3.ONE * 0.1), ", ".join(dbg.map(func(e): return str(e.global_position.snapped(Vector3.ONE * 0.1)) + str(e.state))) ])
		var target = player._nearest_enemy(30.0)
		if target:
			var to: Vector3 = target.global_position - player.global_position
			to.y = 0
			player.move_input = Vector2(to.x, to.z).normalized() if to.length() > 1.3 else Vector2.ZERO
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
		if shot_path != "" and absf(fmod(t, 5.0) - 2.4) < 0.1:
			_save_shot(shot_path.replace(".png", "_%d.png" % int(t)))
	print("AUTOTEST done: wave=%d kills=%d controlled=%s hp=%.0f" % [wave + 1, kills, player.display_name(), player.hp])
	var es: float = maxf(stats.get("enemy_secs", 0.0), 0.01)
	print("FIGHTSTATS attacks_per_enemy_min=%.1f idle_pct=%.0f hits_on_toys_per_min=%.1f avg_seconds_to_beat=%.1f flinches_per_attack=%.1f" % [
		stats.get("attacks", 0.0) / es * 60.0, stats.get("idle_secs", 0.0) / es * 100.0,
		stats.get("toy_hits", 0.0) / maxf(stats.get("fight_secs", 0.01), 0.01) * 60.0,
		stats.get("life_secs", 0.0) / maxf(stats.get("deaths", 0.0), 1.0),
		stats.get("flinches", 0.0) / maxf(stats.get("attacks", 0.0), 1.0)])
	get_tree().quit()


# ---------- effects showcase (SOFO_SHOWCASE=<folder>): each toy fires at dummies, screenshot each ----------

func _showcase(folder: String) -> void:
	passive_enemies = true
	infinite_ult = true
	clear_enemies()
	var only := env("SOFO_ONLY")
	var shots := [["ellen", "ability_1"], ["william", "ultimate"], ["sheepy", "ability_2"], ["snowy", "ability_2"],
		["rudolph", "ability_1"], ["smanbow", "ultimate"], ["waddle", "ultimate"], ["bruno", "ability_1"],
		["vanilia", "ability_1"], ["snorlax", "ultimate"]]
	for shot in shots:
		if only != "" and shot[0] != only:
			continue
		clear_enemies()
		replace_toy(shot[0])
		player.global_position = Vector3(0, 0.1, 2)
		camera_rig.yaw = 0.0
		camera_rig.global_position = player.global_position + Vector3(0, 1.15, 0)
		for k in 3:
			_spawn_enemy(Vector3(-1.2 + k * 1.2, 0, -1.5 - (k % 2) * 1.5), 0)
		await get_tree().create_timer(0.6).timeout
		if env("SOFO_POSE") != "":
			camera_rig.pitch = -0.12
			await get_tree().create_timer(0.8).timeout
			_save_shot("%s/%s_pose.png" % [folder, shot[0]])
		player.cooldowns = [0.0, 0.0]
		player.press(shot[1])
		var wait := 0.75 if shot[1] == "ultimate" else 0.45
		if shot[0] == "rudolph" or shot[0] == "vanilia":
			wait = 0.9
		await get_tree().create_timer(wait).timeout
		_save_shot("%s/%s.png" % [folder, shot[0]])
	get_tree().quit()


# ---------- Dragon's claws and flame (SOFO_DRAGONTEST=<folder>): checks each rule, and takes
# pictures when there's a window ----------

## A picture from the side while he's at it, then back to the player's own view.
func _dragon_side(path: String, from: Vector3, at: Vector3) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 50.0
	cam.look_at_from_position(player.global_position + from, player.global_position + at)
	cam.make_current()
	await get_tree().create_timer(0.12).timeout
	_save_shot(path)
	cam.queue_free()
	camera_rig.find_children("*", "Camera3D", true, false)[0].make_current()


func _dragon_test(folder: String) -> void:
	passive_enemies = true
	await get_tree().create_timer(0.8).timeout
	var bad := 0
	var check := func(what: String, ok: bool) -> int:
		print("DRAGON %s %s" % ["ok  " if ok else "FAIL", what])
		return 0 if ok else 1
	var line := func(z: float) -> Array:
		clear_enemies()
		player.global_position = Vector3(0, 0.1, 3)
		player.face_yaw = 0.0
		camera_rig.yaw = 0.0
		for t in toys:
			if t != player:
				t.global_position = Vector3(9, 0.1, 9)
		var before := get_tree().get_nodes_in_group("enemies")
		for j in 3:
			_spawn_enemy(Vector3(-0.7 + j * 0.7, 0, z), 0)
		return get_tree().get_nodes_in_group("enemies").filter(func(e): return not before.has(e))
	var life := func(foes: Array) -> float:
		var sum := 0.0
		for e in foes:
			if is_instance_valid(e):
				sum += maxf(e.hp, 0.0)
		return sum
	replace_toy("dragon")
	var foes: Array = line.call(-0.5)
	await get_tree().create_timer(0.4).timeout
	if folder.begins_with("/"):  # a look at him from the front
		var cam := Camera3D.new()
		add_child(cam)
		cam.fov = 38.0
		for v in [["front", Vector3(1.0, 1.0, -2.9)], ["side", Vector3(3.1, 1.0, 0.2)], ["back", Vector3(-1.5, 1.5, 2.8)]]:
			cam.global_position = player.global_position + v[1]
			cam.look_at(player.global_position + Vector3(0, 0.62, 0))
			cam.make_current()
			await get_tree().create_timer(0.25).timeout
			_save_shot("%s/look_%s.png" % [folder, v[0]])
		cam.queue_free()
		camera_rig.find_children("*", "Camera3D", true, false)[0].make_current()

	# the flame: burns enemies in front, stops when told, then has to cool down
	foes = line.call(-0.5)
	for e in foes:
		e.speed = 0.0  # they'd sidestep out of the fire, and this is about the fire
	await get_tree().create_timer(0.3).timeout
	var hp0: float = life.call(foes)
	player.press("ability_2")
	await get_tree().create_timer(0.25).timeout
	_save_shot(folder + "/flame_gulp.png")
	await get_tree().create_timer(1.25).timeout
	_save_shot(folder + "/flame.png")
	if folder.begins_with("/"):
		await _dragon_side(folder + "/flame_side.png", Vector3(4.2, 1.5, 1.2), Vector3(0, 0.8, -1.8))
	bad += check.call("flame is on, and costs no energy", player.channels.has("flame") and player.energy >= 100.0)
	bad += check.call("flame hurts who's in front (%.0f)" % (hp0 - life.call(foes)), hp0 - life.call(foes) > 40.0)
	player.press("ability_2")
	await get_tree().create_timer(0.1).timeout
	var short: float = player.cooldowns[1]
	bad += check.call("pressing again stops it, and he cools down (%.1f s)" % short, player.channels.is_empty() and not player.flame_lit and short > 3.0 and short < 10.0)
	player.press("ability_2")
	await get_tree().create_timer(0.7).timeout
	bad += check.call("no fire while he cools down", player.channels.is_empty())
	bad += check.call("his nostrils smoke", player.rig_anim.smoke != null and player.rig_anim.smoke.emitting)
	_save_shot(folder + "/smoke.png")
	await get_tree().create_timer(short).timeout
	bad += check.call("then the smoke stops and it's ready", not player.rig_anim.smoke.emitting and player.ability_ready(1))

	# behind him: nobody is burnt; and a full burn ends by itself with the whole cooldown
	foes = line.call(6.5)
	await get_tree().create_timer(0.3).timeout
	hp0 = life.call(foes)
	player.press("ability_2")
	await get_tree().create_timer(1.2).timeout
	bad += check.call("flame spares who's behind", is_equal_approx(hp0, life.call(foes)))
	await get_tree().create_timer(3.5).timeout
	bad += check.call("a full burn ends by itself, then a long cooldown (%.1f s)" % player.cooldowns[1], player.channels.is_empty() and player.cooldowns[1] > 12.0)

	# the claws: faster string, healing, can't be knocked out while there's energy
	player.energy = 100.0
	foes = line.call(1.9)
	await get_tree().create_timer(0.3).timeout
	player.hp = 60.0
	hp0 = life.call(foes)
	player.press("ability_1")
	await get_tree().create_timer(0.42).timeout
	_save_shot(folder + "/claws_out.png")
	await get_tree().create_timer(0.4).timeout
	if folder.begins_with("/"):
		await _dragon_side(folder + "/claws_front.png", Vector3(1.0, 1.1, -2.3), Vector3(0, 0.75, 0))
	bad += check.call("claws are out, with a five-hit string", player.channels.has("claws") and player.kit["light"].size() == 5)
	for n in 8:
		for j in foes.size():  # they shuffle about: keep them within reach
			if is_instance_valid(foes[j]):
				foes[j].global_position = player.global_position + player._forward() * 1.2 + Vector3((j - (foes.size() - 1) / 2.0) * 0.6, 0, 0)
		player.press("light")
		await get_tree().create_timer(0.16).timeout
		if n in [1, 2, 5]:
			_save_shot("%s/claws_hit%d.png" % [folder, n])
	bad += check.call("claws hurt (%.0f) and heal him (60 to %.0f)" % [hp0 - life.call(foes), player.hp], hp0 - life.call(foes) > 40.0 and player.hp > 62.0)
	await get_tree().create_timer(0.5).timeout
	player.invuln = 0.0
	player.receive_hit(999.0, null, true)
	bad += check.call("too angry to be knocked out", not player.is_down() and player.hp >= 1.0)
	player.invuln = 0.0
	player.energy = 100.0
	player.cooldowns[1] = 0.0
	await get_tree().create_timer(0.5).timeout
	player.press("ability_2")  # both at once
	await get_tree().create_timer(0.9).timeout
	_save_shot(folder + "/both.png")
	bad += check.call("claws and flame together", player.channels.size() == 2)
	player.press("ability_1")
	player.press("ability_2")
	await get_tree().create_timer(0.2).timeout
	bad += check.call("claws burnt energy (%.0f left)" % player.energy, player.energy < 97.0)
	bad += check.call("his own string is back", player.channels.is_empty() and player.kit["light"] == ToyScript.KITS["dragon"]["light"])
	player.invuln = 0.0
	var him = player  # (once he's down, the player is somebody else)
	him.receive_hit(9999.0, null, true)
	bad += check.call("without the claws he can be knocked out", him.is_down())
	print("DRAGON done, %d failed" % bad)
	get_tree().quit(1 if bad else 0)


# ---------- gadget test (SOFO_GADGETTEST=<folder>): every move in Rocket's, Little Bright's and
# Smanbow's bags against a few dummies; prints what each did and takes a picture of each ----------

func _gadget_test(folder: String) -> void:
	passive_enemies = true
	var G := preload("res://scripts/gadgets.gd")
	await get_tree().create_timer(1.0).timeout
	var only := env("SOFO_ONLY")
	for id in _slice(G.LOADOUTS.keys()):
		if only != "" and id != only:
			continue
		replace_toy(id)
		for slot in 3:
			var b: Array = player.ult_moves() if slot == 2 else player.bag_moves(slot)
			if b.size() < 2:
				continue
			for k in b.size():
				clear_enemies()
				replace_toy(id)
				player.global_position = Vector3(0, 0.1, 3)
				player.face_yaw = 0.0
				camera_rig.yaw = 0.0
				camera_rig.global_position = player.global_position + Vector3(0, 1.15, 0)
				for j in 5:
					_spawn_enemy(Vector3(-2.4 + j * 1.2, 0, -2.5 - (j % 2) * 2.5), 0)
				for t in toys:
					if t != player:
						t.global_position = player.global_position + Vector3(1.5, 0, 0.5)
					t.hp = t.max_hp * 0.4
				await get_tree().create_timer(0.5).timeout
				var foes: Array = get_tree().get_nodes_in_group("enemies")
				var hp0 := 0.0
				for e in foes:
					hp0 += e.hp
				var toy_hp0 := 0.0
				for t in toys:
					toy_hp0 += t.hp
				player.cooldowns = [0.0, 0.0]
				if slot == 2:
					player.equip_ult(k)
					player.ult = 100.0
					player.press("ultimate")
				else:
					player.equip_from_bag(slot, k)
					player.press("ability_%d" % (slot + 1))
				await get_tree().create_timer(0.6).timeout
				_save_shot("%s/%s_%s.png" % [folder, id, str(b[k]["name"]).to_lower().replace(" ", "_")])
				await get_tree().create_timer(2.4).timeout
				var hp1 := 0.0
				var frozen := 0
				for e in foes:
					if is_instance_valid(e):
						hp1 += maxf(e.hp, 0.0)
						if e.frozen_t > 0.0:
							frozen += 1
				var toy_hp1 := 0.0
				for t in toys:
					toy_hp1 += t.hp
				print("GADGET %s slot%d %-16s dmg=%.0f frozen=%d healed=%.0f next=%s" % [id, slot + 1, b[k]["name"], hp0 - hp1, frozen,
					toy_hp1 - toy_hp0, (player.kit["ult"] if slot == 2 else player.kit["abilities"][slot])["name"]])
	if env("SOFO_SLICE") in ["", "1/6"]:
		await _weapon_test(folder)
		await _wheel_test(folder)
	get_tree().quit()


## Every weapon: a full light string, a heavy and the U move against dummies.
func _weapon_test(folder: String) -> void:
	var G := preload("res://scripts/gadgets.gd")
	for id in G.WEAPONS:
		var ws: Array = G.weapons(id)
		for k in ws.size():
			clear_enemies()
			replace_toy(id)
			player.equip_weapon(k)
			player.global_position = Vector3(0, 0.1, 1.0)
			player.face_yaw = 0.0
			camera_rig.yaw = 0.0
			for j in 4:
				_spawn_enemy(Vector3(-1.5 + j * 1.0, 0, -0.6 - (j % 2) * 0.8), 0)
			for t in toys:
				if t != player:
					t.global_position = Vector3(8, 0.1, 8)
			await get_tree().create_timer(0.4).timeout
			var foes: Array = get_tree().get_nodes_in_group("enemies")
			var hp0 := 0.0
			for e in foes:
				hp0 += e.hp
			for n in player.kit["light"].size():
				player.press("light")
				await get_tree().create_timer(0.3).timeout
			_save_shot("%s/weapon_%s_%s.png" % [folder, id, str(ws[k]["name"]).to_lower().replace(" ", "_").replace("'", "")])
			await get_tree().create_timer(0.5).timeout
			player.press("heavy")
			await get_tree().create_timer(0.9).timeout
			player.cooldowns = [0.0, 0.0]
			player.press("ability_1")
			await get_tree().create_timer(1.0).timeout
			var hp1 := 0.0
			for e in foes:
				if is_instance_valid(e):
					hp1 += maxf(e.hp, 0.0)
			print("WEAPON %s %-13s hits=%d dmg=%.0f u=%s look_ok=%s" % [id, ws[k]["name"], player.kit["light"].size(), hp0 - hp1,
				player.kit["abilities"][0]["name"], player.arms[1].get_children().any(func(c): return c.name.begins_with("Weapon"))])


## Sheepy's own four weapons, one by one (SOFO_LEVEL=shore SOFO_SHEEPYTEST=<folder>): what each does, near and far.
func _sheepy_test(folder: String) -> void:
	passive_enemies = true
	await get_tree().create_timer(0.8).timeout
	var bad := 0
	var check := func(what: String, ok: bool) -> int:
		print("SHEEPY %s %s" % ["ok  " if ok else "FAIL", what])
		return 0 if ok else 1
	var line := func(z: float, n: int) -> Array:  # n soldiers in a row at z, him at z = 3 facing them
		clear_enemies()
		player.global_position = Vector3(0, 0.1, 3)
		player.velocity = Vector3.ZERO
		player.face_yaw = 0.0
		player.cooldowns = [0.0, 0.0]
		camera_rig.yaw = 0.0
		for t in toys:
			if t != player:
				t.global_position = Vector3(9, 0.1, 9)
		var before := get_tree().get_nodes_in_group("enemies")
		for j in n:
			_spawn_enemy(Vector3((j - (n - 1) / 2.0) * 0.8, 0, z), 0)
		var fresh := get_tree().get_nodes_in_group("enemies").filter(func(e): return not before.has(e))
		for e in fresh:  # enough stuffing to count every hit
			e.hp = 900.0
		return fresh
	var hurt := func(foes: Array) -> Array:  # how much each has lost
		return foes.map(func(e): return (900.0 - e.hp) if is_instance_valid(e) else 900.0)
	var sum := func(a: Array) -> float:
		return a.reduce(func(x, y): return x + y, 0.0)
	var side := func(name: String) -> void:  # from beside him, for the pictures
		if not folder.begins_with("/"):
			return
		_save_shot("%s/%s_play.png" % [folder, name])  # as he's played
		var cam := Camera3D.new()
		add_child(cam)
		cam.fov = 45.0
		cam.global_position = player.global_position + Vector3(3.6, 1.5, 0.6)
		cam.look_at(player.global_position + Vector3(0, 0.7, -1.3))
		cam.make_current()
		await get_tree().process_frame
		await get_tree().process_frame
		_save_shot("%s/%s.png" % [folder, name])
		cam.queue_free()
		camera_rig.find_children("*", "Camera3D", true, false)[0].make_current()

	replace_toy("sheepy")
	var G := preload("res://scripts/gadgets.gd")
	var ws: Array = G.weapons("sheepy")
	bad += check.call("he has a body of his own, with arms and ears that move", player.model.has_node("Lambkin") and player.arms.size() == 2 and player.ears.size() == 2)
	bad += check.call("he starts with Silverwake, his own four come first", player.weapon_i == 0 and ws.slice(0, 4).map(func(w): return w["name"]) == ["SILVERWAKE", "EVENTIDE", "DUSKHAMMER", "NIGHTPIERCER"])
	for k in ws.size():
		player.equip_weapon(k)
		var held := [0, 0]
		for i in 2:
			for c in player.arms[i].get_children():
				if c.name.begins_with("Weapon"):
					held[i] += 1
		var want := [1 if G.LOOKS[ws[k]["look"]][1] else 0, 1]
		bad += check.call("%s is in his paws %s" % [ws[k]["name"], held], held == want and player.kit["abilities"][0]["name"] == ws[k]["ability"]["name"])

	# Silverwake: cuts up close, and its crescents reach somebody no blade could
	player.equip_weapon(0)
	var foes: Array = line.call(1.4, 3)
	await get_tree().create_timer(0.3).timeout
	for i in 4:
		player.press("light")
		await get_tree().create_timer(0.24).timeout
		if i == 1:
			await side.call("silverwake_cut")
	await get_tree().create_timer(0.5).timeout
	var got: float = sum.call(hurt.call(foes))
	bad += check.call("Silverwake cuts up close (%.0f)" % got, got > 80.0)
	foes = line.call(-5.0, 1)
	await get_tree().create_timer(0.3).timeout
	player.press("heavy")
	await get_tree().create_timer(0.42).timeout
	await side.call("silverwake_wave")
	await get_tree().create_timer(0.8).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("a crescent flies to a soldier 8 m off (%.0f)" % got, got > 10.0)
	foes = line.call(-3.0, 5)
	await get_tree().create_timer(0.3).timeout
	player.press("ability_1")
	await get_tree().create_timer(0.45).timeout
	await side.call("silverwake_volley")
	await get_tree().create_timer(0.8).timeout
	var each: Array = hurt.call(foes)
	bad += check.call("Crescent Storm cuts a whole row %s" % [each], each.filter(func(h): return h > 0.0).size() >= 4)

	# Eventide: slow and enormous
	player.equip_weapon(1)
	foes = line.call(0.9, 3)
	await get_tree().create_timer(0.3).timeout
	player.press("light")
	await get_tree().create_timer(0.3).timeout
	await side.call("eventide_swing")
	await get_tree().create_timer(0.7).timeout
	each = hurt.call(foes)
	bad += check.call("one swing of Eventide sweeps all three %s" % [each], each.all(func(h): return h >= 25.0))
	foes = line.call(0.9, 3)
	await get_tree().create_timer(0.3).timeout
	player.press("heavy")
	await get_tree().create_timer(1.6).timeout
	each = hurt.call(foes)
	bad += check.call("its slam hits hardest %s" % [each], each.all(func(h): return h >= 50.0))
	foes = line.call(-3.5, 1)
	await get_tree().create_timer(0.3).timeout
	player.press("ability_1")
	await get_tree().create_timer(0.32).timeout
	await side.call("eventide_corkscrew")
	await get_tree().create_timer(0.34).timeout
	await side.call("eventide_tidebreak")
	await get_tree().create_timer(0.6).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("Tidebreak runs along the ground (%.0f)" % got, got >= 40.0)

	# Duskhammer: one press, one shot, one soldier
	player.equip_weapon(2)
	foes = line.call(-8.0, 1)
	await get_tree().create_timer(0.3).timeout
	player.press("light")
	await get_tree().create_timer(0.13).timeout
	await side.call("duskhammer_shot")
	await get_tree().create_timer(0.6).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("one press of Duskhammer is one shot, 11 m away (%.0f)" % got, is_equal_approx(got, 34.0 * player.might))
	foes = line.call(-8.0, 1)
	await get_tree().create_timer(0.3).timeout
	player.press("heavy")
	await get_tree().create_timer(1.1).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("its charged round hits harder (%.0f)" % got, got >= 57.0)
	foes = line.call(-1.0, 1) + []
	for z in [-3.0, -5.0]:
		var before := get_tree().get_nodes_in_group("enemies")
		_spawn_enemy(Vector3(0, 0, z), 0)
		for e in get_tree().get_nodes_in_group("enemies"):
			if not before.has(e):
				e.hp = 900.0
				foes.append(e)
	await get_tree().create_timer(0.3).timeout
	player.press("ability_1")
	for n in 21:  # they shuffle about: keep them in line until it goes off
		for i in 3:
			foes[i].global_position = Vector3(0, 0.1, 0.8 - i * 2.5)
		await get_tree().physics_frame
	await get_tree().create_timer(0.08).timeout
	await side.call("duskhammer_sunder")
	await get_tree().create_timer(0.6).timeout
	each = hurt.call(foes)
	bad += check.call("Sundering Shot goes through three in a line %s" % [each], each.all(func(h): return h > 40.0))

	# Nightpiercer: one press, three rounds
	player.equip_weapon(3)
	foes = line.call(-8.0, 1)
	await get_tree().create_timer(0.3).timeout
	player.press("light")
	await get_tree().create_timer(0.16).timeout
	await side.call("nightpiercer_burst")
	await get_tree().create_timer(0.6).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("one squeeze of Nightpiercer is three rounds (%.0f)" % got, is_equal_approx(got, 30.0 * player.might))
	foes = line.call(-8.0, 1)
	await get_tree().create_timer(0.3).timeout
	player.press("heavy")
	await get_tree().create_timer(1.3).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("its heavy is six (%.0f)" % got, got >= 59.0)
	foes = line.call(-4.0, 5)
	await get_tree().create_timer(0.3).timeout
	player.press("ability_1")
	await get_tree().create_timer(0.4).timeout
	await side.call("nightpiercer_starfall")
	await get_tree().create_timer(0.8).timeout
	each = hurt.call(foes)
	bad += check.call("Starfall rakes the crowd %s" % [each], each.filter(func(h): return h > 0.0).size() >= 3)

	# behind him, nobody is touched
	foes = line.call(6.0, 1)
	await get_tree().create_timer(0.3).timeout
	player.face_yaw = 0.0
	player.press("light")
	await get_tree().create_timer(0.3).timeout
	got = sum.call(hurt.call(foes))
	bad += check.call("a soldier behind him is only hit if he turns round (%.0f)" % got, got == 0.0 or absf(wrapf(player.face_yaw, -PI, PI)) > 1.5)

	# and he walks on his own legs
	clear_enemies()
	player.move_input = Vector2(0, -1)
	await get_tree().create_timer(0.5).timeout
	bad += check.call("his legs swing when he walks", player.model.get_node("Lambkin").walk > 0.5)
	await side.call("walking")
	player.move_input = Vector2.ZERO
	print("SHEEPY ", "FAIL" if bad else "all ok")
	get_tree().quit(1 if bad else 0)


## The gear wheel: opens and freezes time, swiping lights a slice, clicking equips it.
func _wheel_test(folder: String) -> void:
	for id in ["rocket", "littlebright", "smanbow", "sheepy", "rudolph", "ellen", "william", "chockles", "haneda", "thor", "vanilia"]:
		clear_enemies()
		replace_toy(id)
		for j in 3:
			_spawn_enemy(Vector3(-1.2 + j * 1.2, 0, -2.5), 0)
		await get_tree().create_timer(0.5).timeout
		var before: String = player.kit["abilities"][0]["name"] + "/" + player.kit["abilities"][1]["name"]
		var press := InputEventKey.new()
		press.physical_keycode = KEY_R
		press.pressed = true
		Input.parse_input_event(press)
		await get_tree().process_frame
		await get_tree().process_frame
		var release := InputEventKey.new()
		release.physical_keycode = KEY_R
		release.pressed = false
		Input.parse_input_event(release)
		await get_tree().process_frame
		var still_open: bool = gear_wheel.open
		var frozen: bool = get_tree().paused
		# swipe down-right, towards the third or so slice
		var c: Vector2 = gear_wheel._center()
		var mv := InputEventMouseMotion.new()
		mv.position = c + Vector2(1, 1).normalized() * gear_wheel._outer() * 0.7
		Input.parse_input_event(mv)
		await get_tree().process_frame
		await get_tree().process_frame
		var lit: String = gear_wheel.entries[gear_wheel.hover]["name"] if gear_wheel.hover >= 0 else "-"
		_save_shot("%s/wheel_%s.png" % [folder, id])
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = mv.position
		Input.parse_input_event(click)
		await get_tree().process_frame
		await get_tree().process_frame
		var after: String = player.kit["abilities"][0]["name"] + "/" + player.kit["abilities"][1]["name"]
		print("WHEEL %s slices=%d open_after_release=%s frozen=%s lit=%s before=%s after=%s closed=%s unfrozen=%s" % [id,
			gear_wheel.entries.size(), still_open, frozen, lit, before, after, not gear_wheel.open, not get_tree().paused])
		await get_tree().create_timer(0.3).timeout


# ---------- battle smoke test (SOFO_LEVEL=battle SOFO_BATTLETEST=<folder>) ----------

func _battle_test(folder: String) -> void:
	var shot := func(name: String) -> void:
		_save_shot("%s/%s.png" % [folder, name])
	await get_tree().create_timer(2.5).timeout
	shot.call("1_overview")
	battle.select_all()
	for r in battle.selected:
		if r.kind != "cannon":
			r.order_move(Vector3(r.centre.x, 0, -2))
	battle.speed = 2.0
	await get_tree().create_timer(6.0).timeout
	battle.focus = Vector3(0, 0, -6)
	battle.cam_dist = 30.0
	await get_tree().create_timer(0.5).timeout
	shot.call("2_clash")
	print("BATTLETEST speed at clash=", battle.speed, " time_scale=", Engine.time_scale)
	await get_tree().create_timer(4.0).timeout
	var e = battle.nearest_regiment(Vector3.ZERO, "wilden")
	if e:
		battle.focus = e.centre + Vector3(0, 0, 4)
	battle.drop_in("ellen")
	for k in 12:
		await get_tree().create_timer(0.3).timeout
		var t = player._nearest_enemy(20.0)
		if t:
			var to: Vector3 = t.global_position - player.global_position
			camera_rig.yaw = atan2(-to.x, -to.z)
			player.move_input = Vector2(0, -1) if to.length() > 1.5 else Vector2.ZERO
			player.press(["light", "heavy", "ability_1"][k % 3])
	shot.call("3_hero")
	battle.back_to_command()
	battle.cam_dist = 55.0
	battle.focus = Vector3(0, 0, 0)
	await get_tree().create_timer(10.0).timeout
	shot.call("4_later")
	print("BATTLETEST moonlit=%d wilden=%d promoted=%d over=%s" % [battle.strength("moonlit"), battle.strength("wilden"), battle.promoted.size(), battle.over])
	get_tree().quit()


# ---------- Chapter 1 smoke test (SOFO_LEVEL=mission SOFO_MISSIONTEST=<folder>) ----------

func _mission_test(folder: String) -> void:
	var m = mission
	var shot := func(name: String) -> void:
		_save_shot("%s/%s.png" % [folder, name])
		print("MT shot ", name, " floor=", m.cur_floor, " stage=", m.stage, " obj=", hud.objective)
	var wait := func(secs: float) -> void:
		await get_tree().create_timer(secs).timeout
	await wait.call(3.0)
	shot.call("01_city")
	player.global_position = Vector3(5, 0.1, -40)
	await wait.call(1.5)
	shot.call("02_street")
	player.global_position = Vector3(21.0, 0.1, -52.5)
	camera_rig.yaw = -PI / 2
	await wait.call(1.0)
	shot.call("03_tunnel_door")
	await _mt_use("boards")
	await wait.call(2.0)
	shot.call("04_tunnel")
	player.global_position = m.ORIGIN["tunnel"] + Vector3(1.9, 0.1, -6.5)
	await _mt_use("call")
	await wait.call(6.0)
	shot.call("05_admin_start")
	if env("SOFO_SPOTTEST") != "":
		var g = null
		for e in m._floor_enemies("admin"):
			if e.unaware and e.patrol.is_empty() and e.kind != "scientist":
				g = e
				break
		player.global_position = g.global_position + g._forward() * 4.0
		await wait.call(0.6)
		print("MT spot sus=%.2f unaware=%s" % [g.suspicion, g.unaware])
		shot.call("s1_noticing")
		await wait.call(1.5)
		print("MT spot unaware=%s warnings=%d" % [g.unaware, m.warnings.size()])
		await wait.call(3.5)
		print("MT spot loud=%s enemies=%d" % [m.loud["admin"], m._floor_enemies("admin").size()])
		shot.call("s2_loud")
		get_tree().quit()
		return
	# a silent takedown
	var target = null
	for e in m._floor_enemies("admin"):
		if e.unaware and e.rank == 0 and e.patrol.is_empty():
			target = e
			break
	player.global_position = target.global_position - target._forward() * 1.2
	await wait.call(0.3)
	print("MT takedown target ok=", player.finisher_target == target)
	shot.call("06_takedown_ready")
	player.press("light")  # takedowns are on the attack button
	await wait.call(1.2)
	print("MT takedown alive_after=", target.is_alive(), " loud=", m.loud["admin"])
	# the admin jobs
	await _mt_job("rocket", "hack")
	shot.call("07_hacked")
	await _mt_job("hedwig", "scout")
	# meeting rooms
	m.switch_team(1)
	await wait.call(1.0)
	shot.call("08_meeting")
	await _mt_job("paddington", "bug")
	Engine.time_scale = 4.0
	await wait.call(34.0 * 4.0 / 4.0)
	Engine.time_scale = 1.0
	print("MT codes=", m.jobs.get("codes", false))
	# lab
	m.switch_team(2)
	await wait.call(1.0)
	print("MT snowy disguised=", m._toy("snowy").disguised)
	shot.call("09_lab_disguised")
	await _mt_job("snowy", "vault")
	await wait.call(1.5)
	await _mt_job("snowy", "sample")
	shot.call("10_vault")
	await _mt_job("smanbow", "notes")
	# admin safe last, which sets off the alarm
	m.switch_team(0)
	await _mt_job("edith", "safe")
	await wait.call(3.0)
	print("MT stage=", m.stage, " loud=", m.loud)
	shot.call("11_alarm")
	# being spotted (on the meeting floor, which is loud now anyway: test on a fresh guard check)
	for f in ["admin", "meeting", "lab"]:
		var ti := ["admin", "meeting", "lab"].find(f)
		m.switch_team(ti)
		await wait.call(0.8)
		for e in m._floor_enemies(f):
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await wait.call(0.5)
		player.global_position = m.ORIGIN[f] + Vector3(1.8, 0.1, 11.4)
		await _mt_use("elev_" + f)
		await wait.call(1.5)
	await wait.call(2.0)
	shot.call("12_tunnel_fight")
	print("MT all_out=", m._all_out(), " wave=", m.tunnel_wave)
	for k in 3:
		await wait.call(2.0)
		for e in m._floor_enemies("tunnel"):
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await wait.call(3.0)
	shot.call("13_complete")
	print("MT done stage=", m.stage, " wave=", m.tunnel_wave, " unlocked=", FX.unlocked("chapter1"), " kills=", kills)
	get_tree().quit()


func _mt_use(id: String) -> void:
	for s in mission.spots:
		if s["id"] == id:
			player.global_position = s["pos"] + Vector3(0.6, 0.1, 0.0)
			break
	await get_tree().create_timer(0.3).timeout
	hud.use_held = true
	var t := 0.0
	while t < 6.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var done := false
		for s in mission.spots:
			if s["id"] == id and s["finished"]:
				done = true
		if done:
			break
	hud.use_held = false
	print("MT used ", id, " after %.1fs prompt='%s'" % [t, mission.prompt_text])


func _mt_job(toy_id: String, spot_id: String) -> void:
	var t = mission._toy(toy_id)
	var idx: int = toys.find(t)
	if idx >= 0:
		switch_to(idx)
	await _mt_use(spot_id)


## Saves a screenshot, except in headless test runs (nothing is drawn there).
# Test switches: environment variables on desktop, ?NAME=value in the URL on web.
static var _env_cache := {}


static func env(name: String) -> String:
	if _env_cache.has(name):
		return _env_cache[name]
	var v := OS.get_environment(name)
	if v == "" and OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % name)
		v = str(q) if q != null else ""
	_env_cache[name] = v
	return v


var _hitch_t := 0


func _hitch_log() -> void:
	var now := Time.get_ticks_msec()
	if _hitch_t > 0 and now - _hitch_t > 120:
		print("HITCH %dms floor=%s stage=%s" % [now - _hitch_t, mission.cur_floor if mission else "-", mission.stage if mission else "-"])
	_hitch_t = now


## Scene cost report (SOFO_PROBE=1): what a frame has to draw. Only visible nodes count.
func probe() -> void:
	var c := {"mesh": 0, "multimesh": 0, "omni": 0, "spot": 0, "dir": 0, "shadow": 0, "label3d": 0, "particles": 0, "tris": 0}
	var mats := {}
	var by_owner := {}
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		for ch in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D and n.mesh:
			c["mesh"] += 1
			var mi := n as MeshInstance3D
			if mi.material_override:
				mats[mi.material_override] = true
			for si in mi.mesh.get_surface_count():
				var m = mi.get_active_material(si)
				if m:
					mats[m] = true
				var arr = mi.mesh.surface_get_arrays(si)
				var idx = arr[Mesh.ARRAY_INDEX]
				var tr: int = (idx.size() if idx else arr[Mesh.ARRAY_VERTEX].size()) / 3
				c["tris"] += tr
				var who: Node = mi
				while who and who.get_script() == null:
					who = who.get_parent()
				var key: String = (who.get_script().resource_path.get_file() + ":" + str(who.get("kit_id") if who.get("kit_id") else "")) if who else "?"
				key += " " + mi.mesh.get_class()
				by_owner[key] = by_owner.get(key, 0) + tr
		elif n is MultiMeshInstance3D:
			c["multimesh"] += 1
		elif n is OmniLight3D:
			c["omni"] += 1
		elif n is SpotLight3D:
			c["spot"] += 1
		elif n is DirectionalLight3D:
			c["dir"] += 1
		elif n is Label3D:
			c["label3d"] += 1
		elif n is CPUParticles3D or n is GPUParticles3D:
			c["particles"] += 1
		if n is Light3D and (n as Light3D).shadow_enabled:
			c["shadow"] += 1
	c["materials"] = mats.size()
	var shaders := {}
	for m in mats:
		if m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			shaders[[b.transparency, b.shading_mode, b.emission_enabled, b.emission_texture != null, b.albedo_texture != null, b.vertex_color_use_as_albedo, b.billboard_mode, b.cull_mode, b.no_depth_test, b.normal_enabled]] = true
		else:
			shaders[m.get_class() + str(m.get("shader"))] = true
	c["shader_kinds"] = shaders.size()
	print("PROBE %s %s" % [level, c])
	var keys := by_owner.keys()
	keys.sort_custom(func(a, b): return by_owner[a] > by_owner[b])
	for k in keys.slice(0, 12):
		print("   %7d  %s" % [by_owner[k], k])


## Pictures only (SOFO_LOOKSHOTS=<folder>, in a window, any chapter): what the models look like
## where you play. The shoulder view four ways round, then close-ups of your toy and the
## nearest enemy, the HUD hidden. Then quit.
func _look_shots(folder: String) -> void:
	await get_tree().create_timer(9.0).timeout
	if mission and "cine_skip" in mission:
		mission.cine_skip = true
	await get_tree().create_timer(2.0).timeout
	hud.visible = false
	var tag: String = level
	for i in 4:
		camera_rig.yaw = player.face_yaw + i * PI * 0.5
		await get_tree().create_timer(1.2).timeout
		_save_shot("%s/%s_look_%d.png" % [folder, tag, i])
	if env("SOFO_ARMY") != "":  # a squad of that army (tonkinese, tinselnee, wilden, beast) in front of you
		camera_rig.yaw = player.face_yaw
		var ahead := Vector3(-sin(player.face_yaw), 0, -cos(player.face_yaw))
		var squad := []
		for t in toys:
			t.process_mode = Node.PROCESS_MODE_DISABLED
			t.visible = t == player
		for e in get_tree().get_nodes_in_group("enemies"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.visible = false
		for i in 9:
			var e = EnemyScript.new()
			e.army = env("SOFO_ARMY")
			e.setup([0, 1, 0, 2, 0, 3, 0, 1, 0][i], self, ["melee", "melee", "shield", "melee", "melee", "melee", "ranged", "melee", "melee"][i])
			add_child(e)
			e.set_physics_process(false)
			e.global_position = player.global_position + ahead * (3.4 + (i % 2) * 1.5) + ahead.cross(Vector3.UP) * (i - 4) * 0.95
			e.face_yaw = player.face_yaw + PI
			squad.append(e)
		for k in 40:
			for e in squad:
				e.velocity = Vector3.ZERO
				e._animate(0.03)
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		_save_shot("%s/%s_squad_%s.png" % [folder, tag, env("SOFO_ARMY")])
		print("LOOKSHOTS squad: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " triangles, ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " draw calls, ", Engine.get_frames_per_second(), " fps")
		get_tree().quit()
		return
	camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	var p: Vector3 = player.global_position
	var front := Vector3(-sin(player.face_yaw), 0, -cos(player.face_yaw))
	cam.look_at_from_position(p + front * 2.2 + Vector3(0.6, 1.0, 0), p + Vector3(0, 0.55, 0))
	await get_tree().create_timer(0.6).timeout
	_save_shot("%s/%s_toy.png" % [folder, tag])
	var best = null
	var best_d := 1e9
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = (e.global_position - p).length()
		if e.is_alive() and d < best_d:
			best_d = d
			best = e
	if best:
		var ep: Vector3 = best.global_position
		var to := (p - ep)
		to.y = 0.0
		to = to.normalized() if to.length() > 0.1 else Vector3.BACK
		cam.look_at_from_position(ep + to * 3.2 + Vector3(0.8, 1.6, 0), ep + Vector3(0, 0.9, 0))
		await get_tree().create_timer(0.6).timeout
		_save_shot("%s/%s_enemy.png" % [folder, tag])
	if mission and "BOARD" in mission:  # free roam: the notice board, a lantern and the parked racer
		var o: Vector3 = mission.origin[mission.F]
		var sights := {"board": mission.BOARD + Vector3(0, 1.4, -1.0), "lantern": mission.R.LANTERNS.values()[0] + Vector3(0, 1.6, 0)}
		if "race" in mission.games and mission.games.race and mission.games.race.track.has("post"):
			sights["racer"] = mission.games.race.track["post"] + Vector3(0, 0.8, 0)
		for id in sights:
			var at: Vector3 = o + sights[id]
			cam.look_at_from_position(at + Vector3(1.8, 0.9, 4.2), at)
			player.global_position = at + Vector3(1.4, 0.2 - (at.y - o.y), 1.0)
			await get_tree().create_timer(1.5).timeout
			_save_shot("%s/%s_%s.png" % [folder, tag, id])
	print("LOOKSHOTS done ", tag)
	get_tree().quit()


func _save_shot(path: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	get_viewport().get_texture().get_image().save_png(path)


# ---------- two-thumb touch test (SOFO_TOUCHTEST=1, headless) ----------

func _touch_test() -> void:
	await get_tree().create_timer(1.0).timeout
	# an iPhone 12 Pro Max held sideways (926 x 428 pt), whatever size the headless window is
	get_window().size = Vector2i(1389, 642)
	await get_tree().process_frame
	hud.show_touch = true
	hud._layout()
	var send := func(ev: InputEvent) -> void:
		hud._input(ev)
		await get_tree().process_frame
	var touch := func(i: int, p: Vector2, down: bool) -> InputEventScreenTouch:
		var e := InputEventScreenTouch.new()
		e.index = i
		e.position = p
		e.pressed = down
		return e
	var drag := func(i: int, p: Vector2, rel: Vector2) -> InputEventScreenDrag:
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = p
		e.relative = rel
		return e
	var sz: Vector2 = hud.get_viewport_rect().size
	var stick := Vector2(200, sz.y - 180)
	var cam := Vector2(sz.x * 0.55, sz.y * 0.4)
	await send.call(touch.call(0, stick, true))
	await send.call(touch.call(1, cam, true))
	var yaw0: float = camera_rig.yaw
	for k in 5:
		cam += Vector2(20, 0)
		await send.call(drag.call(1, cam, Vector2(20, 0)))
	var yaw1: float = camera_rig.yaw
	# the left thumb lifts, and the browser renumbers the right thumb from 1 to 0
	await send.call(touch.call(0, stick, false))
	for k in 5:
		cam += Vector2(20, 0)
		await send.call(drag.call(0, cam, Vector2(500, 0)))
	var yaw2: float = camera_rig.yaw
	print("TOUCHTEST first_drag=%.3f after_renumber=%.3f move_input=%s stick_active=%s" % [yaw1 - yaw0, yaw2 - yaw1, player.move_input, hud.stick_active])
	await send.call(touch.call(0, cam, false))
	# stuck-stick cases: (1) the finger lifts while the menu is open
	await send.call(touch.call(0, stick, true))
	await send.call(drag.call(0, stick + Vector2(40, 0), Vector2(40, 0)))
	hud.toggle_menu()
	await send.call(touch.call(0, stick + Vector2(40, 0), false))
	hud.toggle_menu()
	var after_menu: Vector2 = player.move_input
	await send.call(touch.call(0, stick, true))
	await send.call(drag.call(0, stick + Vector2(0, -50), Vector2(0, -50)))
	var moved1: Vector2 = player.move_input
	# (2) iOS never sends the release at all; the next left touch must still steer
	await send.call(touch.call(1, stick + Vector2(30, 0), true))
	await send.call(drag.call(1, stick + Vector2(80, 0), Vector2(50, 0)))
	var moved2: Vector2 = player.move_input
	var ok := after_menu == Vector2.ZERO and moved1.y < -0.3 and moved2.x > 0.3
	print("TOUCHTEST stuck after_menu=%s moved_after_menu=%s moved_after_lost_release=%s %s" % [after_menu, moved1, moved2, "OK" if ok else "FAIL"])
	# the touch layout: every button inside the iPhone safe area (47 pt each side, 21 pt at the
	# bottom), and no two buttons touching; checked in points, with JUMP in both of its places
	var pk: float = hud.pk
	var bad := []
	for parkour in [false, true]:
		player.parkour = parkour
		hud._layout()
		var shown := ["light", "heavy", "ability_1", "ability_2", "dodge", "ultimate", "block", "finisher", "jump", "pounce"]
		for a_i in shown.size():
			var ba: Dictionary = hud.buttons[shown[a_i]]
			var ca: Vector2 = ba["c"] / pk
			var ra: float = ba["r"] / pk
			if ca.x - ra < 55.0 or ca.x + ra > sz.x / pk - 55.0 or ca.y + ra > sz.y / pk - 29.0 or ca.y - ra < 0.0:
				bad.append("%s outside safe area" % shown[a_i])
			for b_i in range(a_i + 1, shown.size()):
				var bb: Dictionary = hud.buttons[shown[b_i]]
				var gap: float = (ca - bb["c"] / pk).length() - ra - bb["r"] / pk
				if gap < 6.0:
					bad.append("%s/%s gap %.1f pt" % [shown[a_i], shown[b_i], gap])
		for rect in [hud._menu_rect(), hud.gear_rect()]:
			for role in shown:
				var bc: Vector2 = hud.buttons[role]["c"]
				if (rect as Rect2).grow(hud.buttons[role]["r"]).has_point(bc):
					bad.append("%s under the top-right buttons" % role)
	player.parkour = false
	hud._layout()
	print("TOUCHTEST layout %.0fx%.0f pt %s %s" % [sz.x / pk, sz.y / pk, "OK" if bad.is_empty() else "FAIL", bad])
	# SOFO_TOUCHSHOT=<file.png>: a picture of the touch HUD mid-fight (needs a window)
	if env("SOFO_TOUCHSHOT") != "":
		SFX.muted = true
		player.ult = 70.0
		player.cooldowns[1] = player.kit["abilities"][1]["cd"] * 0.6
		hud.set_combo(12)
		await get_tree().create_timer(0.3).timeout
		_save_shot(env("SOFO_TOUCHSHOT"))
	get_tree().quit()
