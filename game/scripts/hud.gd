extends Control
## HUD and multi-touch controls, drawn by hand so the joystick and
## buttons can be held at the same time on a phone.

var player  # the toy being controlled
var main
var squad_rows := []  # Rect2 per toy, for tapping to switch
var squad_card := Rect2()  # a big squad folded into one card on phones; empty when every toy has a card of its own
var squad_open := false
var squad_t := 0.0  # how long the folded squad has been open
var shown_hp := {}
var show_touch := false
var laid_parkour := false
var hp_ratio := 1.0
var hp_shown := 1.0
var combo := 0
var combo_pop := 0.0
var wave_text := ""
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var finisher_ready := false
var takedown_ready := false  # an unaware guard in reach: the attack button does a silent takedown
var _odd := false
var touches := {}  # touch index -> role
var touch_last := {}  # touch index -> last position (our own deltas; the browser's are unreliable)
var buttons := {}  # role -> {c, r, label}
var stick_home := Vector2.ZERO
var stick_center := Vector2.ZERO
var stick_pos := Vector2.ZERO
var stick_active := false
var u := 1.0
var ts := 1.0  # touch scale for menus and the battle screen
var bs := 1.0  # fighting-button scale (the size option: S / M / L)
var chat_bottom := 0.0  # where the objective, hint and radio stack ends (banners go below it)
var pk := 1.0  # pixels per iPhone point: the touch layout is placed in points (see _layout)
var stick_r := 85.0  # move stick reach, in pixels
const BUTTON_SIZES := {"S": 0.85, "M": 1.0, "L": 1.18}
var button_size := "M"
var font: Font
var menu_open := false
var menu_tab := 0
var mode := "action"  # action: fighting as a toy · rts: commanding a field battle
var rts_items := []  # {rect, action}, rebuilt each frame
var flash_col := Color.WHITE
var flash_t := 0.0
var menu_items := []  # {rect, label, action}
var life_t := 0.0  # seconds since this screen appeared (hints fade out)
var _boxes := {}  # cached rounded StyleBoxes
var minimap  # minimap.gd: the round map under the MENU button
var codex  # the Moonlit Archives screen (codex.gd), opened from the menu
# Chapter 1 mission
var mission  # untyped: mission.gd
var objective := ""
var cinema := false  # a cutscene: black bars, subtitles, nothing else; any tap or key skips
var radio_who := ""
var radio_text := ""
var radio_t := 0.0
var radio_len := 1.0
var hint_text := ""
var hint_t := 0.0
var use_held := false
var team_rows := []  # Rect2 per team tab

# One visual language for every screen: sewn felt patches. Deep plum felt, cream running
# stitches just inside the edge, a soft drop shadow; warm gold for "ready / selected",
# element colours for each toy's abilities.
const INK := Color(0.1, 0.07, 0.16, 0.66)  # felt fill for round buttons
const PANEL := Color(0.13, 0.09, 0.19, 0.9)  # cards and dialogs
const EDGE := Color(1.0, 0.93, 0.8, 0.3)  # cream thread
const TEXT := Color(1.0, 0.97, 0.92)
const SUB := Color(0.84, 0.78, 0.86)
const GOLD := Color(1.0, 0.78, 0.36)
const BLUE := Color(0.4, 0.6, 1.0)
const GREEN := Color(0.45, 0.88, 0.55)
const RED := Color(1.0, 0.42, 0.38)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	FX.hud = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = get_theme_default_font()
	button_size = FX.get_setting("button_size", "M")
	show_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.get_environment("SOFO_TOUCH_UI") == "1"
	get_viewport().size_changed.connect(_layout)
	_layout()
	minimap = preload("res://scripts/minimap.gd").new()
	minimap.hud = self
	add_child(minimap)
	codex = preload("res://scripts/codex.gd").new()
	codex.hud = self
	add_child(codex)


func open_codex() -> void:
	SFX.play("ui_open")
	codex.open()


## Back to the menu underneath.
func close_codex() -> void:
	codex.close()


func _layout() -> void:
	var sz := get_viewport_rect().size
	u = minf(sz.y / 720.0, sz.x / 1280.0)
	# touch controls are sized for thumbs: ~1.5x, but never wider than half the screen
	ts = minf(u * 1.55, sz.x * 0.55 / 520.0) if show_touch else u
	var m := 36.0 * u  # keeps clear of phone notches and rounded corners
	bs = u * BUTTON_SIZES.get(button_size, 1.0) if show_touch else u
	# Gamepad diamond (layout C): LIGHT / HEAVY / DODGE / BLOCK like A B X Y, abilities and ULT
	# stacked up the left of it, and a small TAKEDOWN / HOLD button tucked in the corner by LIGHT.
	# Positions are measured from the bottom-right corner so every move sits inside the thumb's reach.
	# Placed in iPhone points (the iPhone 12 Pro Max is 926 x 428 pt sideways, with 47 pt kept
	# for the notch on each side and 21 pt for the home bar); `pk` turns points into pixels.
	# Nothing sits closer than 8 pt to that safe area, so the notch can be on either side.
	# See design/hud-layout.md for the whole plan.
	pk = sz.y / 428.0
	var sf: float = BUTTON_SIZES.get(button_size, 1.0) if show_touch else 1.0
	# LIGHT is the big button under the right thumb (120 pt in from the right, 85 pt up);
	# every other move has its own fixed slot round it, never sharing, never overlapping.
	var home := Vector2(sz.x - 120.0 * pk, sz.y - 85.0 * pk)
	var at := func(dx: float, dy: float) -> Vector2: return home + Vector2(dx, dy) * pk * sf
	var rr := func(r_pt: float) -> float: return r_pt * pk * sf
	buttons = {
		"light": {"c": home, "r": rr.call(38), "label": "LIGHT"},
		"heavy": {"c": at.call(-100, 0), "r": rr.call(25), "label": "HEAVY"},
		"ability_1": {"c": at.call(-83, -56), "r": rr.call(25), "label": "1"},
		"ability_2": {"c": at.call(-37, -93), "r": rr.call(25), "label": "2"},
		"dodge": {"c": at.call(21, -98), "r": rr.call(25), "label": "DODGE"},
		"ultimate": {"c": at.call(-160, -58), "r": rr.call(30), "label": "ULT"},
		"block": {"c": at.call(-72, -154), "r": rr.call(25), "label": "BLOCK"},
		"finisher": {"c": at.call(-156, 17), "r": rr.call(24), "label": "FINISH"},
		"jump": {"c": at.call(30, -167), "r": rr.call(23), "label": "JUMP"},  # only where a level has parkour
		"pounce": {"c": at.call(-160, -140), "r": rr.call(24), "label": "POUNCE"},  # only when a chain of marked guards is ready
	}
	# free-running levels: JUMP swaps places with DODGE, right by the thumb, and grows a little
	laid_parkour = player != null and player.parkour
	if laid_parkour:
		buttons["jump"]["c"] = at.call(21, -98)
		buttons["jump"]["r"] = rr.call(27)
		buttons["dodge"]["c"] = at.call(30, -167)
		buttons["dodge"]["r"] = rr.call(23)
	stick_r = rr.call(58)
	stick_home = Vector2(152.0 * pk, sz.y - 110.0 * pk)
	if not stick_active:
		stick_center = stick_home
		stick_pos = stick_home


func flash(color: Color) -> void:
	flash_col = color
	flash_t = 0.35


func show_banner(title: String, sub := "", secs := 2.5) -> void:
	banner = title
	banner_sub = sub
	banner_t = secs


## A line of radio chatter from a named speaker.
func radio(who: String, text: String, secs := 3.5) -> void:
	radio_who = who
	radio_text = text
	radio_t = secs
	radio_len = secs
	SFX.play("ui_tap", -8.0)


## A how-to-play line that stays up for a while, then fades.
func show_hint(text: String, secs := 14.0) -> void:
	hint_text = text
	hint_t = secs


func set_health(hp: float, max_hp: float) -> void:
	hp_ratio = hp / max_hp


func set_combo(c: int) -> void:
	if c > combo:
		combo_pop = 1.0
	combo = c


# ---------- touch ----------

func toggle_menu() -> void:
	if codex and codex.visible:
		SFX.play("ui_back")
		close_codex()
		return
	menu_open = not menu_open
	if menu_open:
		menu_tab = 0
		release_all_touches()  # fingers lifted while the menu is up never reach the stick
	get_tree().paused = menu_open
	SFX.play("ui_open" if menu_open else "ui_back")
	if player:
		player.move_input = Vector2.ZERO


func _menu_click(p: Vector2) -> void:
	for item in menu_items:
		if (item["rect"] as Rect2).has_point(p):
			SFX.play("ui_tap")
			_menu_action(item["action"])
			return


func _menu_action(a: String) -> void:
	var parts := a.split(":")
	match parts[0]:
		"mtab":
			menu_tab = int(parts[1])
		"spawn":
			main.spawn(parts[1])
			toggle_menu()
		"toy":
			main.replace_toy(parts[1])
			toggle_menu()
		"clear":
			main.clear_enemies()
		"heal":
			main.heal_squad()
		"ult":
			main.infinite_ult = not main.infinite_ult
		"army":
			main.sandbox_army = parts[1]
		"dummy":
			main.passive_enemies = not main.passive_enemies
		"sound":
			SFX.muted = not SFX.muted
		"bsize":
			button_size = {"S": "M", "M": "L", "L": "S"}[button_size]
			FX.set_setting("button_size", button_size)
			_layout()
		"photo":
			toggle_menu()
			main.photo.open()
		"settings":
			main.settings.open()
		"codex":
			open_codex()
		"close":
			toggle_menu()
		"travel":
			main.travel(parts[1])
		"roam":
			toggle_menu()
			main.mission.menu(parts[1])


func _rts_click(p: Vector2) -> bool:
	for item in rts_items:
		if (item["rect"] as Rect2).has_point(p):
			var parts: PackedStringArray = (item["action"] as String).split(":")
			var bt = main.battle
			SFX.play("ui_select" if parts[0] in ["sel", "all"] else "ui_tap")
			match parts[0]:
				"sel":
					var regs: Array = bt.team_regiments("moonlit")
					var i := int(parts[1])
					if i < regs.size():
						bt.select(regs[i], true)
				"all":
					bt.select_all()
				"speed":
					bt.speed = float(parts[1])
				"drop":
					bt.drop_in(parts[1])
				"menu":
					toggle_menu()
			return true
	return false


## Lets go of every held control: the stick springs back and held buttons release.
## Used whenever the game might miss a finger lifting (menu, codex, the browser losing focus).
func release_all_touches() -> void:
	for i in touches.keys():
		_touch_up(i)
	touches.clear()
	touch_last.clear()
	stick_active = false
	stick_center = stick_home
	stick_pos = stick_home
	if player:
		player.move_input = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all_touches()


func _input(event: InputEvent) -> void:
	if cinema:
		if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
			if mission and "cine_skip" in mission:
				mission.cine_skip = true
		get_viewport().set_input_as_handled()
		return
	if codex and codex.visible:
		if not touches.is_empty():
			release_all_touches()
		codex.handle(event)
		if not (event is InputEventKey):
			get_viewport().set_input_as_handled()
		return
	# Chapter 5's duel pick: a full-screen choice of two toys
	if mode == "pick" and mission and mission.has_method("pick_tap") and not menu_open:
		var kp = null
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			kp = event.position
		elif event is InputEventScreenTouch and event.pressed:
			kp = event.position
		elif event is InputEventKey and event.pressed and not event.echo:
			mission.pick_key(event.keycode)
		if kp != null:
			if _menu_rect().grow(6 * u).has_point(kp):
				toggle_menu()
			else:
				mission.pick_tap(kp)
		if not (event is InputEventKey):
			get_viewport().set_input_as_handled()
		return
	# Chapter 5's camera screen: taps go to the screen, the HUD's own tabs and cards still work
	if mode == "cams" and _mcams() != null and not menu_open:
		if event is InputEventKey and event.pressed and not event.echo:
			if mission.cams.key(event.keycode):
				get_viewport().set_input_as_handled()
			return
		var cp = null
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			cp = event.position
		elif event is InputEventScreenTouch and event.pressed:
			cp = event.position
			if not show_touch:
				show_touch = true
				_layout()
		if cp != null:
			if _menu_rect().grow(6 * u).has_point(cp):
				toggle_menu()
			else:
				var done := false
				for ti in team_rows.size():
					if (team_rows[ti] as Rect2).grow(4 * u).has_point(cp):
						mission.switch_team(ti)
						done = true
						break
				if not done and _squad_folded() and squad_card.grow(4 * u).has_point(cp):
					squad_open = not squad_open
					squad_t = 0.0
					done = true
				if not done:
					for idx in squad_rows.size():
						if (squad_rows[idx] as Rect2).grow(4 * u).has_point(cp):
							SFX.play("ui_select")
							main.switch_to(idx)
							squad_open = false
							done = true
							break
				if not done:
					mission.cams.tap(cp)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
		return
	if _cams_button_on():
		var bp = null
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			bp = event.position
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
			mission.cams.open()
			get_viewport().set_input_as_handled()
			return
		if bp != null and _cams_button_rect().grow(4 * u).has_point(bp):
			mission.cams.open()
			get_viewport().set_input_as_handled()
			return
	# the world map: the HUD only owns its MENU button; everything else goes to the map
	if mode == "map" and not menu_open:
		var pp = null
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pp = event.position
		elif event is InputEventScreenTouch and event.pressed:
			pp = event.position
			if not show_touch:
				show_touch = true
				_layout()
		if pp != null and _menu_rect().grow(6 * u).has_point(pp):
			toggle_menu()
			get_viewport().set_input_as_handled()
		return
	# commanding a battle: the HUD only takes taps on its own buttons; the rest go to the field
	if mode == "rts" and not menu_open and main and main.battle:
		var press_pos = null
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			press_pos = event.position
		elif event is InputEventScreenTouch and event.pressed:
			press_pos = event.position
			if not show_touch:
				show_touch = true
				_layout()
		if press_pos != null and _rts_click(press_pos):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and main and main.battle:
		if not menu_open and _command_rect().grow(6 * u).has_point(event.position):
			main.battle.back_to_command()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mission and not menu_open:
		for i in team_rows.size():
			if (team_rows[i] as Rect2).has_point(event.position):
				mission.switch_team(i)
				get_viewport().set_input_as_handled()
				return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if menu_open:
			_menu_click(event.position)
			get_viewport().set_input_as_handled()
			return
		if _menu_rect().grow(6 * u).has_point(event.position):
			toggle_menu()
			get_viewport().set_input_as_handled()
			return
	if menu_open and event is InputEventScreenTouch:
		if event.pressed:
			_menu_click(event.position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and not show_touch:
		show_touch = true  # first touch on a device that didn't report a touchscreen
		_layout()
	if not show_touch or player == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(_free_slot(event.index), event.position)
		else:
			_touch_up(_match_touch(event.position))
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_touch_move(_match_touch(event.position), event.position, event.relative)
		get_viewport().set_input_as_handled()


## Phone browsers can renumber fingers when one lifts, which swapped the camera finger and the
## joystick finger and sent the view flying. We track fingers by where they are instead.
func _match_touch(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for k in touch_last:
		var d: float = (touch_last[k] as Vector2).distance_to(p)
		if d < best_d:
			best_d = d
			best = k
	return best


func _free_slot(i: int) -> int:
	while touch_last.has(i):
		i += 1
	return i


func _touch_down(i: int, p: Vector2) -> void:
	if touch_last.size() >= 4:
		release_all_touches()  # nobody plays with 5 fingers: the old ones were lost
		i = 0
	touch_last[i] = p
	if _menu_rect().grow(8 * u).has_point(p):
		touches[i] = "menu"
		toggle_menu()
		return
	if mission and "games" in mission and mission.games.touched(p):
		touches[i] = "game"
		return
	if main.battle and _command_rect().grow(8 * u).has_point(p):
		touches[i] = "command"
		main.battle.back_to_command()
		return
	if mission:
		for ti in team_rows.size():
			if (team_rows[ti] as Rect2).grow(4 * u).has_point(p):
				mission.switch_team(ti)
				touches[i] = "team"
				return
		if _cams_button_on() and _cams_button_rect().grow(6 * u).has_point(p):
			touches[i] = "cams"
			mission.cams.open()
			return
	if _squad_folded() and squad_card.grow(6 * u).has_point(p):
		SFX.play("ui_select")
		squad_open = not squad_open
		squad_t = 0.0
		touches[i] = "squad"
		return
	for idx in squad_rows.size():
		if (squad_rows[idx] as Rect2).grow((3.0 if squad_open else 6.0) * u).has_point(p):
			SFX.play("ui_select")
			squad_open = false
			main.switch_to(idx)
			touches[i] = "squad"
			return
	squad_open = false  # a touch anywhere else plays on as usual, and folds the squad away
	# the buttons sit close in the thumb ring, so a touch goes to the nearest one it reaches
	# (measured against each button's size), never just the first in the list
	var hit := ""
	var hit_k := 1.22
	for role in buttons:
		if role == "jump" and not (player and player.parkour):
			continue
		if role == "pounce" and not _pounce_ready():
			continue
		if role == "finisher" and not finisher_ready and not _use_ready():
			continue
		if role == "command" and not main.battle:
			continue
		var kk: float = p.distance_to(buttons[role]["c"]) / buttons[role]["r"]
		if kk <= hit_k:
			hit = role
			hit_k = kk
	if hit != "":
		var role := hit
		if role == "pounce":
			touches[i] = role
			mission.do_pounce()
			return
		if role == "finisher" and not finisher_ready:
			touches[i] = "use"
			use_held = true
			return
		touches[i] = role
		if role == "block":
			player.set_touch_block(true)
		elif role == "menu":
			toggle_menu()
		elif role == "command":
			if main.battle:
				main.battle.back_to_command()
		elif role == "heavy":
			player.set_touch_heavy(true)
			player.press("heavy")
		else:
			if role == "light":
				player.set_touch_light(true)
			player.press(role)
		return
	if p.x < get_viewport_rect().size.x * 0.42:
		# a new finger on the left always gets the stick, even if an old stick finger was
		# never seen lifting (iOS swallows some releases) - otherwise you could get stuck
		for k in touches.keys():
			if touches[k] == "stick":
				touches.erase(k)
				touch_last.erase(k)
		touches[i] = "stick"
		stick_active = true
		stick_center = p
		stick_pos = p
	else:
		touches[i] = "cam"


func _touch_move(i: int, p: Vector2, rel: Vector2) -> void:
	var role: String = touches.get(i, "")
	if role == "stick":
		stick_pos = p
		var v := (stick_pos - stick_center) / stick_r
		if v.length() > 1.0:
			v = v.normalized()
		player.move_input = v
	elif role == "cam":
		# Phone browsers sometimes report a drag's movement against an old finger position,
		# which flung the camera in random directions. Measure it ourselves, and ignore jumps.
		var d: Vector2 = p - touch_last.get(i, p)
		if d.length() < 70.0 * u:
			player.camera_rig.rotate_by(d * 1.0)
	touch_last[i] = p


func _touch_up(i: int) -> void:
	var role: String = touches.get(i, "")
	if role == "stick":
		stick_active = false
		stick_center = stick_home
		stick_pos = stick_home
		player.move_input = Vector2.ZERO
	elif role == "block":
		player.set_touch_block(false)
	elif role == "heavy" and player:
		player.set_touch_heavy(false)
	elif role == "light" and player:
		player.set_touch_light(false)
	elif role == "use":
		use_held = false
	touches.erase(i)
	touch_last.erase(i)


# ---------- drawing ----------

func _process(delta: float) -> void:
	if (player != null and player.parkour) != laid_parkour:
		_layout()
	if main:
		for t in main.toys:
			var target: float = t.hp / t.max_hp
			shown_hp[t] = lerpf(shown_hp.get(t, target), target, 1.0 - exp(-3.0 * delta))
	banner_t = maxf(banner_t - delta, 0.0)
	radio_t = maxf(radio_t - delta, 0.0)
	hint_t = maxf(hint_t - delta, 0.0)
	squad_t += delta
	if squad_t > 6.0:
		squad_open = false
	life_t += delta
	flash_t = maxf(flash_t - delta, 0.0)
	combo_pop = maxf(combo_pop - delta * 4.0, 0.0)
	finisher_ready = player != null and player.finisher_target != null and player.finisher_target.is_staggered()
	takedown_ready = player != null and player.finisher_target != null and not player.finisher_target.is_staggered()
	# laying out every button and line of text again is slow on a phone: every other picture is enough,
	# except while a thumb is on the glass, when the stick has to follow it
	_odd = not _odd
	if _odd or not show_touch or not touches.is_empty() or menu_open or cinema:
		queue_redraw()


func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var tick := s.find("✓")
	if tick >= 0:
		# the web font has no tick (it shows a broken box), so draw one in the gap
		s = s.replace("✓", "   ")
		var x := pos.x + font.get_string_size(s.substr(0, tick), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var over := width - font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if width > 0.0 and align == HORIZONTAL_ALIGNMENT_CENTER:
			x += over * 0.5
		elif width > 0.0 and align == HORIZONTAL_ALIGNMENT_RIGHT:
			x += over
		var o := Vector2(x, pos.y)
		draw_polyline(PackedVector2Array([o + Vector2(0.08, -0.34) * size, o + Vector2(0.28, -0.1) * size, o + Vector2(0.66, -0.64) * size]), col, size * 0.13, true)
	draw_string_outline(Letters.fit(size / u, s), pos, s, align, width, size, maxi(int(5 * u), 2), Color(0.02, 0.02, 0.07, col.a * 0.7))
	draw_string(Letters.fit(size / u, s), pos, s, align, width, size, col)


## Text vertically centred in a rect.
func _label(rect: Rect2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, pad := 0.0) -> void:
	_text(Vector2(rect.position.x + pad, rect.position.y + rect.size.y * 0.5 + size * 0.36), s, size, col, align, rect.size.x - pad * 2.0)


## Rounded panel. radius < 0 makes a pill.
func _panel(rect: Rect2, fill: Color, border := EDGE, radius := -1.0, border_w := 1.5) -> void:
	var r := rect.size.y * 0.5 if radius < 0.0 else radius
	var key := "%s|%s|%d|%d" % [fill, border, int(r), int(border_w * u * 10)]
	var sb: StyleBoxFlat = _boxes.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_border_width_all(0)  # design language: solid shapes, no outlines
		sb.set_corner_radius_all(int(r))
		sb.anti_aliasing = true
		sb.shadow_color = Color(0.02, 0.0, 0.05, 0.3)
		sb.shadow_size = int(6 * u)
		sb.shadow_offset = Vector2(0, 3 * u)
		_boxes[key] = sb
	draw_style_box(sb, rect)


## Running stitches round a circular button, all in one piece.
func _stitch_ring(c: Vector2, r: float, col: Color) -> void:
	var w := maxf(1.0, 1.2 * u)
	var key := ["ring", roundf(r), col, w]
	var mesh: ArrayMesh = UIPatch._meshes.get(key)
	if mesh == null:
		var s := UIPatch.Shape.new()
		var n := 22
		for i in n:
			var pts := PackedVector2Array()
			for k in 3:
				pts.append(Vector2.from_angle(TAU * (i + k * 0.25) / n) * roundf(r))
			s.line(pts, col, w)
		mesh = UIPatch.keep(key, s)
	draw_mesh(mesh, null, Transform2D(0.0, c))


## Running stitches sewn just inside a panel's edge, along its straight sides.
func _stitch(rect: Rect2, radius: float, col: Color) -> void:
	var inset := 5.0 * u
	var rr := rect.grow(-inset)
	var cr := maxf(radius - inset, 0.0)
	var dash := 5.0 * u
	var w := maxf(1.0, 1.2 * u)
	if rr.size.x > cr * 2.0 + dash:
		draw_dashed_line(rr.position + Vector2(cr, 0), rr.position + Vector2(rr.size.x - cr, 0), col, w, dash)
		draw_dashed_line(rr.position + Vector2(cr, rr.size.y), rr.position + Vector2(rr.size.x - cr, rr.size.y), col, w, dash)
	if rr.size.y > cr * 2.0 + dash:
		draw_dashed_line(rr.position + Vector2(0, cr), rr.position + Vector2(0, rr.size.y - cr), col, w, dash)
		draw_dashed_line(rr.position + Vector2(rr.size.x, cr), rr.position + Vector2(rr.size.x, rr.size.y - cr), col, w, dash)


func _bar(rect: Rect2, ratio: float, col: Color, ghost := -1.0) -> void:
	_panel(rect, Color(0.02, 0.02, 0.06, 0.85), Color(0, 0, 0, 0), -1.0, 0.0)
	if ghost > ratio:
		_panel(Rect2(rect.position, Vector2(maxf(rect.size.x * ghost, rect.size.y), rect.size.y)), Color(1, 1, 1, 0.35), Color(0, 0, 0, 0), -1.0, 0.0)
	if ratio > 0.0:
		_panel(Rect2(rect.position, Vector2(maxf(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y), rect.size.y)), col, Color(0, 0, 0, 0), -1.0, 0.0)


## The top of the free space in the right-hand column (under the minimap, or the MENU button).
func right_top() -> float:
	if minimap and minimap.visible:
		var d: Dictionary = minimap.disc()
		return d["c"].y + d["r"] + 30.0 * u
	return _menu_rect().end.y + 12.0 * u


func _menu_rect() -> Rect2:
	var sz := get_viewport_rect().size
	if mode == "rts":
		var m := 28.0 * u
		return Rect2(Vector2(sz.x - m - 104 * ts, m), Vector2(104 * ts, 46 * ts))
	# a 40 pt patch in the top-right corner, 55 pt in from the edge (clear of the notch)
	return Rect2(Vector2(sz.x - 95.0 * pk, 12.0 * pk), Vector2(40.0 * pk, 40.0 * pk))


## The gear-wheel button: a patch just left of MENU (gear_wheel.gd asks for it here).
func gear_rect() -> Rect2:
	var mr := _menu_rect()
	return Rect2(mr.position - Vector2(48.0 * pk, 0), mr.size)


## Left edge for cards and panels: clear of the notch on touch screens.
func _left_edge(m: float) -> float:
	return maxf(m, 59.0 * pk) if show_touch else m


func _command_rect() -> Rect2:
	var mr := _menu_rect() if mode == "rts" else gear_rect()
	return Rect2(mr.position - Vector2(150 * ts + 8 * pk, 0), Vector2(150 * ts, mr.size.y))


func _el_color_of(t) -> Color:
	return FX.el_color(t.kit.get("el", "dust")) if t else GOLD


# ---------- fighting HUD ----------

func _draw() -> void:
	var sz := get_viewport_rect().size
	if flash_t > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(flash_col, flash_t * 1.2))
	if sz.x < sz.y:
		# the game is played sideways; ask portrait phones to rotate
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.04, 0.035, 0.1, 0.96))
		var fs := int(sz.x / 14.0)
		_text(Vector2(0, sz.y * 0.47), "Turn your phone", fs, TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_text(Vector2(0, sz.y * 0.47 + fs * 1.3), "sideways to play", fs, SUB, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		return
	if cinema:
		_draw_cinema(sz)
		return
	if mode == "rts" and main and main.battle:
		_draw_rts(sz)
		return
	if mode == "pick" and mission and mission.has_method("draw_pick"):
		mission.draw_pick(self, sz)
		_draw_corner_buttons(sz)
		_draw_banner(sz, sz.y * 0.86)
		if menu_open:
			_draw_menu(sz)
		return
	if mode == "cams" and _mcams() != null:
		mission.cams.draw(self, sz)
		_draw_squad(28.0 * u)
		_draw_mission(sz, 28.0 * u)
		_draw_squad_drawer(28.0 * u)
		_draw_corner_buttons(sz)
		_draw_banner(sz, sz.y * 0.3)
		if menu_open:
			_draw_menu(sz)
		return
	if mode == "map":
		_draw_corner_buttons(sz)
		_draw_banner(sz, sz.y * 0.22)
		if menu_open:
			_draw_menu(sz)
		return
	var m := 28.0 * u
	_draw_squad(m)
	if wave_text != "" and mission == null:
		var wr := Rect2(Vector2(sz.x * 0.5 - 90 * u, m), Vector2(180 * u, 36 * u))
		_panel(wr, PANEL)
		_label(wr, wave_text, int(17 * u), TEXT)
	if mission:
		_draw_mission(sz, m)
		if mission.has_method("hud_extra"):
			mission.hud_extra(self, sz)
		if _cams_button_on():
			var cr := _cams_button_rect()
			var pulse := 0.6 + 0.4 * sin(life_t * 4.0)
			_panel(cr, Color(0.04, 0.16, 0.22, 0.9), Color(0.4, 0.95, 1.0, pulse), -1.0, 2.5)
			var cl: String = mission.cams.button_label() if mission.cams.has_method("button_label") else "SCREENS"
			_label(cr, cl + ("" if show_touch else "  (C)"), int(17 * u if cl.length() < 10 else 14 * u), Color(0.85, 1.0, 1.0))
	_draw_corner_buttons(sz)
	if combo > 1:
		var s := int((40 + 18 * combo_pop) * u)
		var cx := sz.x - 144.0 * pk + 26.0 * u  # left of the minimap, under the gear button
		var cy := 106.0 * pk
		_text(Vector2(cx - 300 * u, cy), "%d" % combo, s, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 300 * u - 70 * u)
		_text(Vector2(cx - 66 * u, cy - 4 * u), "HITS", int(16 * u), SUB)
	_draw_banner(sz, maxf(sz.y * 0.3, chat_bottom + 4 * u) if mission else sz.y * 0.2)
	if mission and "games" in mission and mission.games and mission.games.kind in ["race", "beds"]:
		if show_touch:
			_draw_stick()
	elif not show_touch:
		_draw_ability_strip(sz, m)
		if life_t < 14.0:
			var a := clampf((14.0 - life_t) / 2.0, 0.0, 1.0)
			var hint := "WASD move · J light · K heavy (hold) · Space dodge · Q jump (Ch 5) · L block/parry · U move · I power · O ult · R gear wheel · E finisher · Tab switch · M menu · right-drag look"
			var hr := Rect2(Vector2(m, sz.y - m - 30 * u), Vector2(sz.x - 2.0 * m, 30 * u))
			_panel(hr, Color(PANEL, PANEL.a * a), Color(EDGE, EDGE.a * a))
			_label(hr, hint, int(13 * u), Color(SUB, a))
	else:
		_draw_stick()
		for role in buttons:
			if role == "menu" or role == "command":
				continue
			if role == "jump" and not (player and player.parkour):
				continue
			if role == "pounce" and not _pounce_ready():
				continue
			_draw_button(role, buttons[role])
	_draw_ammo(sz)
	_draw_squad_drawer(m)
	if menu_open:
		_draw_menu(sz)


## What's left in a weapon that runs out: rounds in the cylinders, or fish in Waddle and in the bucket.
func _draw_ammo(sz: Vector2) -> void:
	if player == null or player.is_down():
		return
	var n: int = player._mag()
	var fish: bool = player.kit_id == "waddle" or player.has_pal()
	if n <= 0 and not fish:
		return
	var w := (196.0 if fish else 160.0) * u
	var h := 30.0 * u
	var r := Rect2(Vector2(sz.x * 0.5 - w * 0.5, sz.y - (34.0 if show_touch else 146.0) * u - h), Vector2(w, h))
	_panel(r, Color(PANEL, 0.62), Color(EDGE, 0.5), 8 * u, 1.0)
	if fish:
		var step := (w - 48 * u) / 6.0
		for i in 6:
			var c := r.position + Vector2(9 * u + step * (i + 0.5), h * 0.5)
			var k := clampf(Larder.tummy - i, 0.0, 1.0)
			_fish_mark(c, step * 0.42, Color(1, 1, 1, 0.16), 1.0)
			if k > 0.0:
				_fish_mark(c, step * 0.42, Color(0.66, 0.80, 0.88) if Larder.tummy > 1.0 else Color(1.0, 0.62, 0.40), k)
		_text(r.position + Vector2(w - 34 * u, h * 0.5 + 5 * u), "+%d" % Larder.bucket, int(13 * u), TEXT if Larder.bucket > 0 else SUB)
	else:
		var step := (w - 16 * u) / n
		for i in n:
			var c := Rect2(r.position + Vector2(8 * u + step * i + 1.5 * u, 6 * u), Vector2(step - 3 * u, h - 12 * u))
			draw_rect(c, Color(1.0, 0.62, 0.20) if i < player.rounds else Color(1, 1, 1, 0.13))


## A fish seen from the side, `k` of it filled from the tail.
func _fish_mark(c: Vector2, s: float, col: Color, k: float) -> void:
	var top: PackedVector2Array = []
	var low: PackedVector2Array = []
	for i in 9:
		var f := float(i) / 8.0 * k
		var y := (0.42 - 0.34 * f / 0.22) if f < 0.22 else 0.08 + 0.36 * sin(PI * pow((f - 0.22) / 0.78, 0.8))
		top.append(c + Vector2(1.0 - 2.0 * f, -maxf(y, 0.03)) * s)
		low.append(c + Vector2(1.0 - 2.0 * f, maxf(y, 0.03)) * s)
	low.reverse()
	draw_colored_polygon(top + low, col)


func _draw_cinema(sz: Vector2) -> void:
	var bar := sz.y * 0.12
	draw_rect(Rect2(Vector2.ZERO, Vector2(sz.x, bar)), Color(0, 0, 0))
	draw_rect(Rect2(Vector2(0, sz.y - bar), Vector2(sz.x, bar)), Color(0, 0, 0))
	if radio_t > 0.0 and radio_text != "":
		var a := clampf(radio_t / 0.3, 0.0, 1.0)
		var fs := int(20 * u)
		var lines := _wrap_text(radio_text, sz.x * 0.7, fs)
		var y := sz.y - bar - lines.size() * fs * 1.25 - 14 * u
		_text(Vector2(0, y), radio_who, int(14 * u), Color(_speaker_col(radio_who), a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		for li in lines.size():
			_text(Vector2(0, y + (li + 1) * fs * 1.25), lines[li], fs, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	_text(Vector2(0, sz.y - bar * 0.4), "tap to skip" if show_touch else "any key to skip", int(12 * u), Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER, sz.x - 30 * u)


## More toys than this and a phone folds the cards away: thirteen of them used to run down the whole left side, over the
## joystick, and took the thumb's touches.
const SQUAD_ROOM := 4


func _squad_folded() -> bool:
	return show_touch and main != null and main.toys.size() > SQUAD_ROOM


func _draw_squad(m: float) -> void:
	# one card per toy; the one you control is wider with a gold edge; tap a card to switch
	squad_rows.clear()
	squad_card = Rect2()
	if main == null:
		return
	if _squad_folded():
		_draw_squad_folded(m)
		return
	squad_open = false
	for idx in main.toys.size():
		var t = main.toys[idx]
		var active: bool = t == player
		var w := (270.0 if active else 210.0) * u
		var h := 46.0 * u
		var row := Rect2(Vector2(_left_edge(m), m + idx * (h + 8 * u)), Vector2(w, h))
		squad_rows.append(row)
		_squad_card(row, t, str(idx + 1), active)


func _squad_card(row: Rect2, t, tag: String, active: bool) -> void:
	_panel(row, PANEL if active else Color(PANEL, 0.55), GOLD if active else EDGE, 12 * u, 2.0 if active else 1.5)
	var dot := row.position + Vector2(20 * u, row.size.y * 0.5)
	draw_circle(dot, 9 * u, _el_color_of(t))
	if tag != "":
		_text(dot + Vector2(-4 * u, 5 * u), tag, int(13 * u), Color(0.05, 0.05, 0.1))
	var name_col := RED if t.is_down() else (TEXT if active else SUB)
	_text(row.position + Vector2(38 * u, 20 * u), t.display_name() + ("  · DOWN" if t.is_down() else ""), int((17 if active else 15) * u), name_col)
	var ratio: float = t.hp / t.max_hp
	_bar(Rect2(row.position + Vector2(38 * u, 28 * u), Vector2(row.size.x - 52 * u, 8 * u)), ratio, GREEN if ratio > 0.35 else RED, shown_hp.get(t, ratio))


## A big squad on a phone: your own card, and under it a pip for everybody else (green fine, red hurt, grey down).
## Tap the card to open the rest.
func _draw_squad_folded(m: float) -> void:
	if player == null:
		return
	squad_card = Rect2(Vector2(_left_edge(m), m), Vector2(270, 66) * u)
	_squad_card(Rect2(squad_card.position, Vector2(270, 46) * u), player, "", true)
	var tip := squad_card.position + Vector2(251, 15) * u  # the little arrow: there's more here
	var up := -1.0 if squad_open else 1.0
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-6, -3 * up) * u, tip + Vector2(6, -3 * up) * u, tip + Vector2(0, 4 * up) * u]), GOLD)
	var s := UIPatch.Shape.new()
	var x := squad_card.position.x + 14 * u
	for t in main.toys:
		var r: float = t.hp / t.max_hp
		var col := Color(0.55, 0.53, 0.6) if t.is_down() else (GREEN if r > 0.35 else RED)
		var at := Vector2(x, squad_card.position.y + 57 * u)
		s.circle(at, 6.4 * u, Color(0.05, 0.03, 0.09, 0.75))
		s.circle(at, 4.2 * u, col)
		if t == player:
			s.circle(at, 2.0 * u, Color.WHITE)
		x += 18.5 * u
	s.draw(self)


## The whole squad, laid out above the joystick. It closes when you pick somebody, touch anywhere else, or leave it.
func _draw_squad_drawer(m: float) -> void:
	if not squad_open or not _squad_folded():
		return
	var top := squad_card.end.y + 8 * u
	var room := stick_home.y - stick_r - 14 * pk - top
	var gap := 7.0 * pk
	var rows := maxi(int((room + gap) / (34.0 * pk + gap)), 1)
	var cols := ceili(main.toys.size() / float(rows))
	rows = ceili(main.toys.size() / float(cols))
	var cell := Vector2(104.0 * pk, minf((room - gap * (rows + 1)) / rows, 40.0 * pk))
	var box := Rect2(Vector2(squad_card.position.x, top), Vector2(cols * (cell.x + gap) + gap, rows * (cell.y + gap) + gap))
	_panel(box, Color(0.09, 0.06, 0.14, 0.94), EDGE, 14 * u)
	for idx in main.toys.size():
		var r := Rect2(box.position + Vector2(gap, gap) + Vector2(idx % cols, idx / cols) * (cell + Vector2(gap, gap)), cell)
		squad_rows.append(r)
		var t = main.toys[idx]
		_panel(r, Color(0.36, 0.27, 0.1, 0.95) if t == player else Color(0.2, 0.15, 0.28, 0.95), EDGE, 10 * u)
		draw_circle(r.position + Vector2(12 * pk, r.size.y * 0.5), 5.5 * pk, _el_color_of(t))
		_text(r.position + Vector2(23 * pk, r.size.y * 0.5 - 0.5 * pk), t.display_name(), int(10.5 * pk), RED if t.is_down() else TEXT, HORIZONTAL_ALIGNMENT_LEFT, cell.x - 26 * pk)
		var k: float = t.hp / t.max_hp
		_bar(Rect2(r.position + Vector2(23 * pk, r.size.y * 0.5 + 6 * pk), Vector2(cell.x - 32 * pk, 5 * pk)), k, GREEN if k > 0.35 else RED)


## The room just under the squad's cards, for one more bar (missions.gd: the thing you're defending).
func squad_end() -> Rect2:
	var last: Rect2 = squad_card if squad_card.has_area() else squad_rows[-1] if not squad_rows.is_empty() else Rect2(Vector2(20, 120) * u, Vector2(210, 46) * u)
	return Rect2(Vector2(last.position.x, last.end.y + 12 * u), Vector2(210 * u, 40 * u))


func _draw_corner_buttons(sz: Vector2) -> void:
	var mr := _menu_rect()
	if mode == "rts":
		_panel(mr, PANEL)
		var ms := mr.size.y * 0.5
		Icons.draw(self, "menu", mr.position + Vector2(ms, ms), ms * 0.6, TEXT)
		_label(Rect2(mr.position + Vector2(ms * 1.4, 0), mr.size - Vector2(ms * 1.4, 0)), "MENU", int(14 * ts), TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		_patch_button(mr.get_center(), mr.size.x * 0.5, PATCH_COL["ui"], "menu", menu_open)
		if not show_touch:
			_text(mr.position + Vector2(0, mr.size.y + 13.0 * u), "M", int(11 * u), SUB, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x)
	if main and main.battle:
		var cr := _command_rect()
		_panel(cr, Color(0.18, 0.3, 0.7, 0.85), BLUE)
		_label(cr, "COMMAND" + ("" if show_touch else " (C)"), int(14 * ts), TEXT)


func _draw_banner(sz: Vector2, y: float, max_w := -1.0) -> void:
	if banner_t <= 0.0 or banner == "":
		return
	var a := clampf(banner_t / 0.4, 0.0, 1.0)
	var is_rai := banner == "RAI"
	var title_size := int((20 if is_rai else 40) * u)
	var sub_size := int(18 * u)
	var w := maxf(font.get_string_size(banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x, Letters.fit(title_size / u, banner).get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x) + 60 * u
	w = minf(w, sz.x * 0.8 if max_w < 0.0 else max_w)
	var h := (title_size + (sub_size + 14 * u if banner_sub != "" else 0.0)) + 30 * u
	var r := Rect2(Vector2(sz.x * 0.5 - w * 0.5, y), Vector2(w, h))
	_panel(r, Color(PANEL, PANEL.a * a), Color(GOLD if is_rai else EDGE, a), 16 * u, 2.0)
	if is_rai:
		# Commander-General Rai speaking: a little Raichu-orange badge
		draw_circle(r.position + Vector2(0, r.size.y * 0.5), 20 * u, Color(1.0, 0.6, 0.2, a))
		_text(r.position + Vector2(-8 * u, r.size.y * 0.5 + 7 * u), "R", int(20 * u), Color(0.15, 0.08, 0.02, a))
	_text(r.position + Vector2(0, 14 * u + title_size * 0.85), "COMMANDER-GENERAL RAI" if is_rai else banner, title_size, Color(GOLD if is_rai else TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, w)
	if banner_sub != "":
		_text(r.position + Vector2(0, 14 * u + title_size + 10 * u + sub_size * 0.85), banner_sub, sub_size, Color(TEXT if is_rai else SUB, a), HORIZONTAL_ALIGNMENT_CENTER, w)


func _draw_stick() -> void:
	# a felt ring with running stitches, and a cream knob
	draw_circle(stick_center, stick_r, Color(INK, 0.5 if stick_active else 0.28))
	_stitch_ring(stick_center, stick_r - 4.0 * pk, Color(EDGE, 0.7))
	var knob := stick_center + (stick_pos - stick_center).limit_length(stick_r)
	_plush_circle(knob, stick_r * 0.42, Color(1.0, 0.95, 0.9, 0.85 if stick_active else 0.45))


func _ability_label(role: String) -> String:
	if player == null:
		return ""
	match role:
		"ability_1":
			return player.kit["abilities"][0]["name"]
		"ability_2":
			return player.kit["abilities"][1]["name"]
		"ultimate":
			return "ULT"
	return ""


## 0..1 how far from ready (cooldown left) for abilities; ultimate uses its meter.
func _ability_wait(role: String) -> float:
	if player == null:
		return 1.0
	if _burning(role):
		return 0.0
	if _burns(role) and _ability_seconds(role) <= 0.0 and _burn_left(role) * 100.0 < player.CHANNEL_MIN:
		return 1.0 - player.energy / player.CHANNEL_MIN
	match role:
		"ability_1":
			return player.cooldowns[0] / player.kit["abilities"][0]["cd"]
		"ability_2":
			return player.cooldowns[1] / player.kit["abilities"][1]["cd"]
		"ultimate":
			return 1.0 - player.ult / 100.0
	return 0.0


## A move that stays on (Dragon's claws and flame), whether it's on now, and how much is left in it.
func _burns(role: String) -> bool:
	return role in ["ability_1", "ability_2"] and player.channel_id(0 if role == "ability_1" else 1) != ""


func _burning(role: String) -> bool:
	return _burns(role) and player.channels.has(player.channel_id(0 if role == "ability_1" else 1))


func _burn_left(role: String) -> float:
	return player.channel_left(0 if role == "ability_1" else 1)


func _ability_seconds(role: String) -> float:
	match role:
		"ability_1":
			return player.cooldowns[0]
		"ability_2":
			return player.cooldowns[1]
	return 0.0


## The two abilities never look alike: ability 1 wears the toy's element colour, ability 2 the
## same colour turned round the colour wheel, and each gets an icon for what it does.
func _ability_color(role: String) -> Color:
	var base := _el_color_of(player)
	if role == "ability_2":
		# turn round the colour wheel to whichever hue sits furthest from every other button
		var best := fposmod(base.h + 0.14, 1.0)
		var best_gap := -1.0
		for step in [0.14, -0.14, 0.22, -0.22, 0.3, -0.3]:
			var cand := fposmod(base.h + step, 1.0)
			var gap := 1.0
			for other in [base.h, ROLE_COL["light"].h, ROLE_COL["heavy"].h, ROLE_COL["dodge"].h, ROLE_COL["block"].h, ROLE_COL["ultimate"].h]:
				var d := absf(cand - other)
				gap = minf(gap, minf(d, 1.0 - d))
			if gap > best_gap:
				best_gap = gap
				best = cand
		var h := best
		return Color.from_hsv(h, clampf(base.s, 0.55, 0.85), clampf(base.v * 0.88, 0.55, 0.9))
	return Color.from_hsv(base.h, clampf(base.s, 0.5, 0.9), clampf(base.v, 0.6, 1.0))


func _ability_icon(role: String) -> String:
	var a: Dictionary = player.kit["abilities"][0 if role == "ability_1" else 1]
	var fx: Array = a.get("fx", [])
	if fx.is_empty():
		return str(player.kit.get("el", "dust"))
	var f: Dictionary = fx[0]
	match str(f.get("t", "")):
		"leap":
			return "a_leap"
		"dash":
			return "a_dash"
		"proj":
			return "a_proj"
		"buff":
			if f.has("heal"):
				return "heal"
			if f.has("dr"):
				return "block"
			return "a_buff"
		"aoe":
			if f.get("panic", 0.0) > 0.0:
				return "a_shout"
			if a.get("anim", "") == "spin":
				return "a_spin"
			return "a_burst"
	return str(player.kit.get("el", "dust"))


const ROLE_COL := {
	"light": Color(1.0, 0.45, 0.55), "heavy": Color(1.0, 0.58, 0.25), "dodge": Color(0.25, 0.78, 0.7),
	"block": Color(0.42, 0.56, 1.0), "ultimate": Color(1.0, 0.72, 0.2), "finisher": Color(1.0, 0.75, 0.2),
	"jump": Color(0.55, 0.85, 0.45), "pounce": Color(1.0, 0.4, 0.35),
}
const ROLE_ICON := {"light": "light", "heavy": "heavy", "dodge": "dodge", "block": "block", "ultimate": "ult", "finisher": "finish", "jump": "a_leap", "pounce": "a_dash"}


## A puffy filled circle: soft shadow below, the colour, a lighter cap on top. No outline.
func _plush_circle(c: Vector2, r: float, col: Color) -> void:
	# soft drop shadow, a darker "lip" (the button's side, so it reads as pressable),
	# the face, and a glossy cap on top: the same bevel on every button and tile
	draw_circle(c + Vector2(0, r * 0.16), r * 1.04, Color(0.02, 0.0, 0.05, 0.28 * col.a))
	draw_circle(c + Vector2(0, r * 0.1), r, Color(col.darkened(0.38), col.a))
	draw_circle(c, r * 0.97, col)
	draw_circle(c + Vector2(0, -r * 0.22), r * 0.68, Color(col.lightened(0.22), col.a * 0.45))


## A dark pie over a button showing how much cooldown is left (0..1).
func _cooldown_pie(c: Vector2, r: float, left: float) -> void:
	if left <= 0.0:
		return
	var pts := PackedVector2Array([c])
	var n := 32
	for i in n + 1:
		pts.append(c + Vector2.from_angle(-PI / 2 + TAU * left * i / n) * r)
	draw_colored_polygon(pts, Color(0.05, 0.02, 0.1, 0.6))


## Set B "Embroidered Patch" colours: one per move, matching the gear wheel's U / I / O slots.
const PATCH_COL := {
	"light": Color(1.0, 0.48, 0.66), "heavy": Color(1.0, 0.4, 0.33), "ability_1": Color(1.0, 0.62, 0.3),
	"ability_2": Color(0.72, 0.5, 1.0), "dodge": Color(0.25, 0.78, 0.7), "block": Color(0.42, 0.56, 1.0),
	"ultimate": Color(1.0, 0.8, 0.3), "finisher": Color(1.0, 0.76, 0.3), "jump": Color(0.55, 0.85, 0.45),
	"pounce": Color(1.0, 0.45, 0.4), "use": Color(0.5, 0.85, 1.0), "takedown": Color(0.55, 0.85, 1.0),
	"ui": Color(0.79, 0.72, 0.91),
}
const PATCH_GLYPH := {
	"light": "light", "heavy": "heavy", "ability_1": "move", "ability_2": "power", "dodge": "dodge",
	"block": "block", "ultimate": "ult", "finisher": "finish", "jump": "jump", "pounce": "pounce",
}


## One touch button as a sewn patch, with its glyph; dim = not ready.
func _patch_button(c: Vector2, r: float, col: Color, glyph: String, held := false, dim := false) -> void:
	var rr := r * (0.94 if held else 1.0)
	var edge := Color(col.darkened(0.45), 0.9) if dim else col
	var fill := Color(UIPatch.FELT.lightened(0.12), 0.95) if held else UIPatch.FELT
	UIPatch.patch(self, c, rr, edge, pk, fill)
	var gcol := Color(col.lightened(0.25), 0.35) if dim else col.lightened(0.25)
	if not UIPatch.glyph(self, glyph, c, rr * 0.95, gcol):
		Icons.draw(self, glyph, c, rr * 0.5, gcol)


func _draw_button(role: String, b: Dictionary) -> void:
	var held: bool = touches.values().has(role)
	var c: Vector2 = b["c"]
	var r: float = b["r"]
	if role in ["ability_1", "ability_2"] and player:
		var wait := _ability_wait(role)
		var ready := wait <= 0.0
		var on := _burning(role)
		_patch_button(c, r * (1.0 + 0.05 * sin(Time.get_ticks_msec() / 90.0)) if on else r, PATCH_COL[role], PATCH_GLYPH[role], held or on, not ready)
		if _burns(role) and (on or _burn_left(role) < 1.0):  # what's left runs round the patch's border
			UIPatch.edge_meter(self, c, r, _burn_left(role), Color(1.0, 0.8, 0.4), pk)
		if not ready:
			# the cooldown left is shaded, following the patch's own shape
			UIPatch.shade_from(self, c, r, 1.0 - wait)
			var fsz := int(r * 0.62)
			if _ability_seconds(role) > 0.0:
				_text(c + Vector2(-r, fsz * 0.36), "%.0f" % ceilf(_ability_seconds(role)), fsz, TEXT, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
		return
	if role == "ultimate" and player:
		var charge := clampf(player.ult / 100.0, 0.0, 1.0)
		var col: Color = PATCH_COL["ultimate"]
		if charge >= 1.0:
			var pulse := 1.0 + 0.04 * sin(Time.get_ticks_msec() / 160.0)
			_patch_button(c, r * pulse, col, "ult", held)
			return
		# not charged: the patch is dim and the uncharged part is shaded; the charge runs
		# round the patch's border from the top, clockwise, like the cooldowns
		_patch_button(c, r, col, "ult", held, true)
		UIPatch.shade_from(self, c, r, charge)
		UIPatch.edge_meter(self, c, r, charge, col, pk)
		var tag := Rect2(c + Vector2(-16.0 * pk, r + 3.0 * pk), Vector2(32.0 * pk, 12.0 * pk))
		_panel(tag, PANEL)
		_label(tag, "%d%%" % int(charge * 100.0), int(8.5 * pk), col)
		return
	if role == "finisher":
		if finisher_ready:
			var pulse2 := 1.0 + 0.06 * sin(Time.get_ticks_msec() / 120.0)
			_patch_button(c, r * pulse2, PATCH_COL["finisher"], "finish", held)
		elif _use_ready():
			var k: float = mission.hold_ratio()
			_patch_button(c, r, PATCH_COL["use"], "hold", use_held)
			if k > 0.0:
				UIPatch.edge_meter(self, c, r, k, Color.WHITE, pk)
		return
	if role == "light" and takedown_ready:
		# the attack button turns into the silent takedown while a guard's in reach
		var pulse3 := 1.0 + 0.06 * sin(Time.get_ticks_msec() / 120.0)
		_patch_button(c, r * pulse3, PATCH_COL["takedown"], "finish", held)
		return
	if PATCH_COL.has(role):
		_patch_button(c, r, PATCH_COL[role], PATCH_GLYPH.get(role, role), held)
		return
	_draw_button_old(role, b)


func _draw_button_old(role: String, b: Dictionary) -> void:
	var held: bool = touches.values().has(role)
	var c: Vector2 = b["c"]
	var r: float = b["r"]
	var label: String = b["label"]
	var label_col := TEXT
	if role == "finisher":
		if not finisher_ready and not _use_ready():
			draw_arc(c, r, 0, TAU, 48, Color(EDGE, 0.12), 1.5 * u, true)
			return
		if not finisher_ready:
			if _use_ready():
				# doubles as the hold-to-use button on missions
				var k: float = mission.hold_ratio()
				draw_circle(c, r, Color(0.3, 0.75, 1.0, 0.35 + 0.3 * float(use_held)))
				draw_arc(c, r, 0, TAU, 64, Color(0.5, 0.85, 1.0), 2.5 * u, true)
				if k > 0.0:
					draw_arc(c, r - 4 * u, -PI / 2, -PI / 2 + TAU * k, 64, Color(1, 1, 1, 0.95), 6.0 * u, true)
				var fs2 := int(11 * bs)
				_text(c + Vector2(-r, fs2 * 0.36), "HOLD", fs2, TEXT, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
			return
		label = "FINISH"
		if player and player.finisher_target and not player.finisher_target.is_staggered():
			label = "TAKEDOWN"
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
		draw_circle(c, r * (1.0 + 0.05 * pulse), Color(GOLD, 0.45 + 0.25 * pulse))
		draw_arc(c, r, 0, TAU, 64, GOLD, 3.0 * u, true)
		label_col = Color(0.12, 0.07, 0.0)
	elif role.begins_with("ability") or role == "ultimate":
		label = _ability_label(role)
		var wait := _ability_wait(role)
		var ready := wait <= 0.0
		var col := GOLD if role == "ultimate" else _el_color_of(player)
		draw_circle(c, r, Color(col, 0.38) if ready else Color(INK, 0.75))
		draw_arc(c, r - 3 * u, -PI / 2, -PI / 2 + TAU * (1.0 - wait), 64, Color(col, 0.95), 5.0 * u, true)
		if ready:
			var pulse2 := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 160.0)
			draw_arc(c, r + 3 * u, 0, TAU, 64, Color(col, 0.5 * pulse2), 2.0 * u, true)
		elif role == "ultimate":
			label = "%d%%" % int((1.0 - wait) * 100.0)
			label_col = SUB
		else:
			label_col = SUB
			_text(c + Vector2(-r, r * 0.62), "%.0f" % ceilf(_ability_seconds(role)), int(13 * bs), SUB, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)
	else:
		draw_circle(c, r, Color(1, 1, 1, 0.28) if held else INK)
		draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, 0.5) if held else EDGE, 2.0 * u, true)
	var fs := int((19 if role == "light" else (9 if role == "finisher" else (11 if label.length() > 8 else 14))) * bs)
	_text(c + Vector2(-r, fs * 0.36), label, fs, label_col, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)


func _draw_ability_strip(sz: Vector2, m: float) -> void:
	# desktop: three ability slots, bottom centre
	if player == null:
		return
	var keys := ["U", "I", "O"]
	var roles := ["ability_1", "ability_2", "ultimate"]
	var w := 190.0 * u
	var h := 46.0 * u
	var x0 := sz.x * 0.5 - w * 1.5 - 12 * u
	for i in 3:
		var rect := Rect2(Vector2(x0 + i * (w + 12 * u), sz.y - m - 30 * u - h - 12 * u), Vector2(w, h))
		var wait := _ability_wait(roles[i])
		var col := GOLD if i == 2 else _ability_color(roles[i])
		_panel(rect, PANEL, Color(col, 0.9) if wait <= 0.0 else EDGE, 12 * u, 4.0 if _burning(roles[i]) else 2.0)
		var key_r := Rect2(rect.position + Vector2(8 * u, 9 * u), Vector2(28 * u, 28 * u))
		_panel(key_r, Color(col, 0.85 if wait <= 0.0 else 0.25), Color(0, 0, 0, 0), 7 * u, 0.0)
		_label(key_r, keys[i], int(15 * u), Color(0.05, 0.05, 0.1) if wait <= 0.0 else TEXT)
		var name := _ability_label(roles[i]) if i < 2 else "ULTIMATE"
		_text(rect.position + Vector2(46 * u, 22 * u), name, int(15 * u), TEXT if wait <= 0.0 else SUB)
		_bar(Rect2(rect.position + Vector2(46 * u, 29 * u), Vector2(w - 58 * u, 6 * u)), _burn_left(roles[i]) if _burns(roles[i]) and wait <= 0.0 else 1.0 - wait, col)


const MENU_COL := {
	"SPAWN SOLDIERS": Color(0.95, 0.4, 0.4), "SWAP YOUR TOY": Color(1.0, 0.6, 0.8), "TRAVEL": Color(0.4, 0.65, 1.0),
	"CHEATS": Color(0.95, 0.4, 0.4), "ARCHIVES": Color(0.72, 0.5, 1.0), "OPTIONS": Color(0.55, 0.75, 0.7), "FREE ROAM": Color(1.0, 0.7, 0.3),
}
const MENU_ICON := {"FREE ROAM": "toy", "SPAWN SOLDIERS": "enemy", "SWAP YOUR TOY": "toy", "TRAVEL": "pin", "ARCHIVES": "book", "OPTIONS": "gear"}
const OPTION_ICON := {"clear": "close", "heal": "heal", "ult": "ult", "dummy": "enemy", "sound": "sound", "settings": "gear", "photo": "camera", "spawn:boss": "skull", "travel:title": "pin"}


## The menu's pages: [name, [[section, [[label, action], ...]], ...]]. The first is what people open it for.
func _menu_pages() -> Array:
	var kits: Dictionary = main.ToyScript.KITS
	var travel := ["TRAVEL", [["Title screen", "travel:title"], ["Glenwood", "travel:glenwood"], ["Quincer", "travel:quincer"], ["Balaria", "travel:balaria"], ["Orlov Forest", "travel:orlov"], ["Ch 1 · Minnashore", "travel:mission"], ["Ch 2 · Quincer", "travel:chapter2"], ["Ch 3 · Balaria", "travel:chapter3"], ["Ch 4 · Glenwood", "travel:chapter4"], ["Ch 5 · Powder Ball", "travel:chapter5"], ["Ch 6 · Green Storm", "travel:chapter6"], ["Ch 7 · Orlov Forest", "travel:chapter7"], ["Seh'b Shore", "travel:shore"], ["Bank courtyard", "travel:minnashore"], ["Fields battle", "travel:battle"], ["World map", "travel:worldmap"], ["Moonlit map", "travel:moonlitmap"]]]
	var options := ["OPTIONS", [["Settings", "settings"], ["Take a photo", "photo"], ["Sound: %s" % ("OFF" if SFX.muted else "ON"), "sound"], ["Title screen", "travel:title"]]]
	var archives := ["ARCHIVES", [["Moonlit lore", "codex"]]]
	if main.level in ["glenwood", "quincer", "balaria", "orlov"]:  # free roam: its own things first, and none of the sandbox's cheats
		var here := [["Stop this", "roam:quit"]] if main.mission.director.busy() else [["My bag", "roam:bag"], ["My squad", "roam:squad"], ["Jobs", "roam:jobs"], ["Lantern map", "roam:travel"], ["Back to the gate", "roam:home"]]
		return [["Menu", [["FREE ROAM", here], options, archives]], ["Travel", [travel]]]
	var cheats := ["CHEATS", [["Clear soldiers", "clear"], ["Heal squad", "heal"], ["Infinite ult: %s" % ("ON" if main.infinite_ult else "OFF"), "ult"], ["Dummies: %s" % ("ON" if main.passive_enemies else "OFF"), "dummy"]]]
	if mode == "rts" or mode == "map":  # no toy to swap while commanding, or to photograph
		(options[1] as Array).remove_at(1)
		return [["Menu", [options, archives, cheats]], ["Travel", [travel]]]
	var toys := ["SWAP YOUR TOY", []]
	for id in kits:
		if not kits[id].get("ally", false):
			(toys[1] as Array).append([kits[id]["name"], "toy:" + id])
	var spawn := ["SPAWN SOLDIERS", [["3 Grunts", "spawn:grunt"], ["Sunglasses", "spawn:sunglasses"], ["Top hat", "spawn:tophat"], ["2nd-in-command", "spawn:boss"], ["2 Throwers", "spawn:ranged"], ["2 Shields", "spawn:shield"], ["Mixed squad", "spawn:mixed"]]]
	var sides := ["THEIR SIDE", []]
	for q in [["tonkinese", "Royalists"], ["tinselnee", "Tinselnee"], ["sary", "Sary State"], ["sary_hidden", "Sary in disguise"], ["wilden", "Wilden"], ["beast", "Orlov beasts"]]:
		(sides[1] as Array).append([("> " if main.sandbox_army == q[0] else "") + q[1], "army:" + q[0]])
	return [["Menu", [options, archives]], ["Travel", [travel]], ["Toys", [toys]], ["Soldiers", [sides, spawn, cheats]]]


func _draw_menu(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.02, 0.06, 0.6))
	menu_items.clear()
	var kits: Dictionary = main.ToyScript.KITS
	var pages := _menu_pages()
	menu_tab = clampi(menu_tab, 0, pages.size() - 1)
	var sections: Array = pages[menu_tab][1]
	var pad := 24.0 * u
	var gap := 10.0 * u
	var panel_w := minf(sz.x - 60 * u, 1100 * u)
	var panel_h := minf(sz.y - 20 * u, 640 * u)
	var panel := Rect2((sz - Vector2(panel_w, panel_h)) * 0.5, Vector2(panel_w, panel_h))
	_panel(panel, Color(0.12, 0.08, 0.18, 0.97), EDGE, 22 * u, 0.0)
	for k in pages.size():
		var tr := Rect2(panel.position + Vector2(pad + k * 172 * u, 16 * u), Vector2(162 * u, 54 * u))
		_panel(tr, GOLD if k == menu_tab else Color(0.24, 0.18, 0.34), EDGE, 14 * u, 0.0)
		_label(tr, pages[k][0], int(21 * u), Color(0.12, 0.06, 0.0) if k == menu_tab else TEXT)
		menu_items.append({"rect": tr, "label": pages[k][0], "action": "mtab:%d" % k})
	var close_r := Rect2(panel.position + Vector2(panel_w - pad - 54 * u, 16 * u), Vector2(54 * u, 54 * u))
	_plush_circle(close_r.get_center(), 25 * u, Color(0.9, 0.35, 0.45))
	Icons.draw(self, "close", close_r.get_center(), 22 * u, Color.WHITE)
	menu_items.append({"rect": close_r, "label": "close", "action": "close"})
	# buttons as tall as the page allows, up to a comfortable thumb
	var cols := 5 if pages[menu_tab][0] == "Toys" else 4
	var rows := 0
	for sec in sections:
		rows += ceili(float((sec[1] as Array).size()) / cols)
	var bw := (panel_w - pad * 2.0 - (cols - 1) * gap) / cols
	var bh := minf((panel_h - 84 * u - 14 * u - sections.size() * 36 * u) / rows - gap, 68 * u)
	var y := panel.position.y + 84 * u
	for sec in sections:
		var sec_col: Color = MENU_COL.get(sec[0], SUB)
		draw_circle(Vector2(panel.position.x + pad + 5 * u, y + 15 * u), 5 * u, sec_col)
		_text(Vector2(panel.position.x + pad + 16 * u, y + 21 * u), sec[0], int(16 * u), sec_col.lightened(0.3))
		y += 32 * u
		var items: Array = sec[1]
		for k in items.size():
			var col_i := k % cols
			if k > 0 and col_i == 0:
				y += bh + gap
			var rect := Rect2(Vector2(panel.position.x + pad + col_i * (bw + gap), y), Vector2(bw, bh))
			var act: String = items[k][1]
			var current: bool = player != null and act == "toy:" + str(player.kit_id)
			var tile_col: Color = sec_col
			var icon: String = MENU_ICON.get(sec[0], "gear")
			if act.begins_with("toy:"):
				var kit: Dictionary = kits[act.substr(4)]
				tile_col = FX.el_color(kit.get("el", "dust"))
				icon = kit.get("el", "dust")
			elif act in OPTION_ICON:
				icon = OPTION_ICON[act]
			_panel(rect, GOLD.darkened(0.15) if current else tile_col.darkened(0.55), EDGE, 12 * u, 0.0)
			var ic := rect.position + Vector2(bh * 0.5, bh * 0.5)
			_plush_circle(ic, bh * 0.34, GOLD if current else tile_col)
			Icons.draw(self, icon, ic, bh * 0.22, Color.WHITE, tile_col)
			var room := bw - bh * 1.05
			var fs := int(20 * u)
			while fs > 8 and font.get_string_size(items[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
				fs -= 1  # long names get smaller, not cut off
			_label(Rect2(rect.position + Vector2(bh * 0.95, 0), rect.size - Vector2(bh, 0)), items[k][0], fs, Color(0.12, 0.06, 0.0) if current else TEXT, HORIZONTAL_ALIGNMENT_LEFT)
			menu_items.append({"rect": rect, "label": items[k][0], "action": act})
		y += bh + gap + 4 * u


# ---------- battle command screen ----------

func _rts_button(rect: Rect2, label: String, action: String, active := false, col := INK, size := 15.0) -> void:
	_panel(rect, Color(GOLD, 0.32) if active else col, GOLD if active else EDGE, 12 * u, 2.0 if active else 1.5)
	_label(rect, label, int(size * ts), TEXT)
	rts_items.append({"rect": rect, "action": action})


func _unit_icon(c: Vector2, kind: String, col: Color, r: float) -> void:
	# tiny glyphs so unit types read at a glance
	match kind:
		"rifles":
			draw_line(c + Vector2(-r, r * 0.6), c + Vector2(r, -r * 0.6), col, 3.0 * u, true)
			draw_line(c + Vector2(-r * 0.2, r * 0.1), c + Vector2(-r * 0.1, r * 0.7), col, 3.0 * u, true)
		"melee":
			draw_line(c + Vector2(-r, -r), c + Vector2(r, r), col, 3.0 * u, true)
			draw_line(c + Vector2(r, -r), c + Vector2(-r, r), col, 3.0 * u, true)
		"cavalry":
			draw_arc(c + Vector2(0, r * 0.2), r * 0.8, PI * 1.1, PI * 1.9 + PI, 24, col, 3.0 * u, true)
		"cannon":
			draw_circle(c + Vector2(-r * 0.3, r * 0.3), r * 0.55, col)
			draw_line(c + Vector2(-r * 0.3, r * 0.3), c + Vector2(r, -r * 0.5), col, 4.0 * u, true)


func _draw_rts(sz: Vector2) -> void:
	rts_items.clear()
	var bt = main.battle
	var m := 26.0 * u
	# top centre: who's winning, then speed
	var ours: int = bt.strength("moonlit")
	var theirs: int = bt.strength("wilden")
	var total := maxf(ours + theirs, 1.0)
	var top := Rect2(Vector2(sz.x * 0.5 - 230 * ts, m), Vector2(460 * ts, 64 * ts))
	_panel(top, PANEL, EDGE, 16 * u)
	_text(top.position + Vector2(16 * ts, 24 * ts), "MOONLIT  %d" % ours, int(15 * ts), BLUE.lightened(0.3))
	_text(top.position + Vector2(0, 24 * ts), "%d  WILDEN" % theirs, int(15 * ts), GREEN, HORIZONTAL_ALIGNMENT_RIGHT, top.size.x - 16 * ts)
	var sb := Rect2(top.position + Vector2(16 * ts, 36 * ts), Vector2(top.size.x - 32 * ts, 12 * ts))
	_panel(sb, Color(0.25, 0.6, 0.32), Color(0, 0, 0, 0), -1.0, 0.0)
	_panel(Rect2(sb.position, Vector2(maxf(sb.size.x * ours / total, sb.size.y), sb.size.y)), Color(0.3, 0.48, 0.98), Color(0, 0, 0, 0), -1.0, 0.0)
	var labels := ["PAUSE", "1×", "2×"]
	var speeds := [0.0, 1.0, 2.0]
	var sw := 74.0 * ts
	var sx := sz.x * 0.5 - (sw * 3 + 12 * ts) * 0.5
	for k in 3:
		_rts_button(Rect2(Vector2(sx + k * (sw + 6 * ts), top.end.y + 8 * ts), Vector2(sw, 36 * ts)), labels[k], "speed:%s" % speeds[k], is_equal_approx(bt.speed, speeds[k]), INK, 13.0)
	# top left: SOFOSTAP heroes ready to drop in
	var dl := Rect2(Vector2(m, m), Vector2(200 * ts, 40 * ts + bt.HEROES.size() * 50 * ts))
	_panel(dl, PANEL, EDGE, 16 * u)
	_text(dl.position + Vector2(14 * ts, 26 * ts), "SOFOSTAP · DROP IN", int(13 * ts), GOLD)
	for k in bt.HEROES.size():
		var id: String = bt.HEROES[k]
		var kit: Dictionary = main.ToyScript.KITS[id]
		var br := Rect2(dl.position + Vector2(10 * ts, 38 * ts + k * 50 * ts), Vector2(dl.size.x - 20 * ts, 42 * ts))
		_panel(br, Color(1, 1, 1, 0.08), EDGE, 12 * u)
		draw_circle(br.position + Vector2(20 * ts, br.size.y * 0.5), 9 * ts, FX.el_color(kit.get("el", "dust")))
		_label(br, kit["name"], int(15 * ts), TEXT, HORIZONTAL_ALIGNMENT_LEFT, 38 * ts)
		rts_items.append({"rect": br, "action": "drop:" + id})
	# top right: menu
	_rts_button(_menu_rect(), "MENU", "menu")
	# bottom: unit cards (tap to select, again to deselect)
	var regs: Array = bt.team_regiments("moonlit")
	var all_w := 78.0 * ts
	var cw := minf(150.0 * ts, (sz.x - 2.0 * m - all_w - 10 * ts) / maxf(regs.size(), 1) - 8.0 * ts)
	var ch := 84.0 * ts
	var fit := clampf(cw / (140.0 * ts), 0.62, 1.0)  # text shrinks when many regiments share the row
	var x := m
	var cy := sz.y - m - ch
	for i in regs.size():
		var reg = regs[i]
		var rect := Rect2(Vector2(x, cy - (8 * ts if reg.selected else 0.0)), Vector2(cw, ch))
		var fill := Color(0.4, 0.1, 0.12, 0.85) if reg.routing else Color(0.09, 0.13, 0.32, 0.85)
		_panel(rect, fill, GOLD if reg.selected else EDGE, 14 * u, 2.5 if reg.selected else 1.5)
		_unit_icon(rect.position + Vector2(20 * ts * fit, 24 * ts), reg.kind, GOLD if reg.selected else BLUE.lightened(0.3), 9 * ts * fit)
		_text(rect.position + Vector2(36 * ts * fit, 30 * ts), reg.display_name(), int(14 * ts * fit), TEXT, HORIZONTAL_ALIGNMENT_LEFT, cw - 40 * ts * fit)
		_text(rect.position + Vector2(10 * ts, 56 * ts), "ROUTING" if reg.routing else "%d / %d" % [reg.count_standing(), reg.initial], int(13 * ts * fit), RED if reg.routing else SUB)
		_bar(Rect2(rect.position + Vector2(12 * ts, ch - 18 * ts), Vector2(cw - 24 * ts, 7 * ts)), reg.morale / 100.0, BLUE if reg.morale > 30.0 else RED)
		rts_items.append({"rect": rect, "action": "sel:%d" % i})
		x += cw + 8 * ts
	_rts_button(Rect2(Vector2(x, cy), Vector2(all_w, ch)), "ALL", "all")
	# how to play, fades after a while
	if life_t < 16.0:
		var a := clampf((16.0 - life_t) / 2.0, 0.0, 1.0)
		var hint := "Tap to select · tap ground to move · tap enemy to attack · drag to pan · pinch to zoom" if show_touch else "Click a regiment or card to select · click ground to move · click an enemy to attack · WASD pan · wheel zoom"
		var hr := Rect2(Vector2(m, cy - 46 * ts), Vector2(minf(sz.x - 2.0 * m, 720 * ts), 32 * ts))
		_panel(hr, Color(PANEL, PANEL.a * a), Color(EDGE, EDGE.a * a))
		_label(hr, hint, int(13 * ts), Color(SUB, a))
	_draw_banner(sz, top.end.y + 56 * ts, sz.x - 2.0 * (dl.end.x + 16 * u))  # stay clear of the side panels
	if menu_open:
		_draw_menu(sz)


# ---------- Chapter 1 mission layer ----------

func _use_ready() -> bool:
	return mission != null and mission.prompt_usable


func _pounce_ready() -> bool:
	return mission != null and mission.has_method("pounce_ready") and mission.pounce_ready()


func _draw_mission(sz: Vector2, m: float) -> void:
	# team tabs, top centre: tap to jump to another team
	team_rows.clear()
	var teams: Array = mission.teams
	var show_tabs: bool = mission.stage == "infiltrate" or mission.stage == "escape"
	var y := m
	if show_tabs:
		var tw := 118.0 * u
		var th := 34.0 * u
		var gap := 8.0 * u
		var total := teams.size() * tw + (teams.size() - 1) * gap
		var x0 := sz.x * 0.5 - total * 0.5
		for i in teams.size():
			var d: Dictionary = teams[i]["def"]
			var r := Rect2(Vector2(x0 + i * (tw + gap), y), Vector2(tw, th))
			team_rows.append(r)
			var on: bool = i == mission.team_i
			var col: Color = d["col"]
			_panel(r, Color(col, 0.85) if on else PANEL, col if not on else Color(1, 1, 1, 0.5), -1.0, 2.0 if on else 1.5)
			var name: String = d["name"] if d["name"].length() <= 9 else d["name"].split(" ")[0]
			var done: bool = mission.team_status(i).ends_with("✓")
			_label(r, name + ("  ✓" if done else ""), int(14 * u), Color(0.06, 0.05, 0.1) if on else TEXT)
		if not show_touch:
			_text(Vector2(x0 + total + 10 * u, y + th * 0.68), "G", int(13 * u), SUB)
		y += th + 8 * u
	# the current objective
	if objective != "":
		var fs := int(16 * u)
		var w := font.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 56 * u
		var r2 := Rect2(Vector2(sz.x * 0.5 - w * 0.5, y), Vector2(w, 32 * u))
		_panel(r2, PANEL, GOLD, -1.0, 1.5)
		draw_circle(r2.position + Vector2(18 * u, 16 * u), 5 * u, GOLD)
		_text(r2.position + Vector2(32 * u, 21 * u), objective, fs, TEXT)
		y += 40 * u
	if mission.has_method("hud_row"):  # the chapter's own gauge (chapter 7: baubles and the clock)
		y += mission.hud_row(self, sz, y)
	# how to play, early on
	if hint_t > 0.0 and hint_text != "":
		var a6 := clampf(hint_t / 1.5, 0.0, 1.0)
		var fs6 := int(14 * u)
		var w6 := minf(font.get_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs6).x + 40 * u, sz.x - 2.0 * (m + 290.0 * u))
		var r6 := Rect2(Vector2(sz.x * 0.5 - w6 * 0.5, y), Vector2(w6, 30 * u))
		_panel(r6, Color(PANEL, PANEL.a * a6), Color(EDGE, EDGE.a * a6))
		_label(r6, hint_text, fs6, Color(SUB, a6))
		y += 36 * u
	# radio chatter
	if radio_t > 0.0 and radio_text != "":
		var a := clampf(radio_t / 0.3, 0.0, 1.0) * clampf((radio_len - radio_t) / 0.15 + 0.3, 0.0, 1.0)
		var fs3 := int(16 * u)
		var maxw := minf(sz.x * 0.34, 470 * u)
		# centred under the objective (and hint), between the squad cards and the minimap
		maxw = minf(sz.x * 0.3, 420 * u)
		var rx := sz.x * 0.5 + maxw * 0.5  # right edge of the card
		var ry := y
		var lines := _wrap_text(radio_text, maxw - 76 * u, fs3)
		var h := 34 * u + lines.size() * fs3 * 1.3
		var r3 := Rect2(Vector2(rx - maxw, ry), Vector2(maxw, h))
		_panel(r3, Color(0.05, 0.05, 0.12, 0.88 * a), Color(_speaker_col(radio_who), a), 12 * u, 1.5)
		var badge := r3.position + Vector2(28 * u, h * 0.5)
		draw_circle(badge, 17 * u, Color(_speaker_col(radio_who), a))
		_text(badge + Vector2(-17 * u, 6 * u), radio_who.substr(0, 1), int(17 * u), Color(0.06, 0.05, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, 34 * u)
		_text(r3.position + Vector2(56 * u, 18 * u), radio_who, int(12 * u), Color(_speaker_col(radio_who), a))
		for li in lines.size():
			_text(r3.position + Vector2(56 * u, 22 * u + (li + 1) * fs3 * 1.15), lines[li], fs3, Color(TEXT, a))
		y += h + 6 * u
	chat_bottom = y
	# what you can do right here
	if mission.prompt_text != "":
		var fs4 := int(17 * u)
		var txt: String = mission.prompt_text
		if mission.prompt_usable and not show_touch:
			txt = "E · " + txt
		var w4 := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs4).x + 44 * u
		var mid := sz.x * 0.5
		if show_touch:  # keep it between the stick and the ultimate, shrinking long ones to fit
			var left := stick_center.x + stick_r + 10 * pk
			var right: float = buttons["ultimate"]["c"].x - buttons["ultimate"]["r"] - 10 * pk
			while w4 > right - left and fs4 > int(11 * u):
				fs4 -= 1
				w4 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs4).x + 44 * u
			mid = clampf(mid, left + w4 * 0.5, maxf(right - w4 * 0.5, left + w4 * 0.5))
		var r4 := Rect2(Vector2(mid - w4 * 0.5, sz.y * 0.64), Vector2(w4, 38 * u))
		var usable: bool = mission.prompt_usable
		_panel(r4, PANEL, Color(0.5, 0.85, 1.0) if usable else EDGE, -1.0, 2.0)
		_label(r4, txt, fs4, TEXT if usable else SUB)
		var k: float = mission.hold_ratio()
		if k > 0.0:
			_bar(Rect2(r4.position + Vector2(20 * u, r4.size.y + 6 * u), Vector2(w4 - 40 * u, 7 * u)), k, Color(0.5, 0.85, 1.0))
	# a takedown is available
	elif takedown_ready and not show_touch:
		var t5 := "Press J (attack) · silent TAKEDOWN"
		var fs5 := int(17 * u)
		var w5 := font.get_string_size(t5, HORIZONTAL_ALIGNMENT_LEFT, -1, fs5).x + 44 * u
		var r5 := Rect2(Vector2(sz.x * 0.5 - w5 * 0.5, sz.y * 0.64), Vector2(w5, 38 * u))
		_panel(r5, PANEL, Color(0.5, 0.85, 1.0), -1.0, 2.0)
		_label(r5, t5, fs5, TEXT)



func _speaker_col(who: String) -> Color:
	match who:
		"DRAGON":
			return Color(1.0, 0.75, 0.3)
		"THSG", "TOP HAT":
			return Color(0.35, 1.0, 0.55)
		"RIVETT":
			return Color(0.78, 0.82, 0.92)
		"KING ALDWYN":
			return Color(1.0, 0.85, 0.35)
		"MARESSA", "ADMIRAL KELP":
			return Color(0.6, 0.92, 1.0)
		"CRABBE", "NIBS":
			return Color(0.35, 1.0, 0.55)
		"VANILIA", "SNORLAX":
			return Color(1.0, 0.72, 0.42) if who == "VANILIA" else Color(1.0, 0.56, 0.64)
		"ELLEN", "WILLIAM", "SHEEPY", "WADDLE":
			return Color(1.0, 0.56, 0.64)
		"EDITH", "HEDWIG", "ROCKET":
			return Color(1.0, 0.72, 0.42)
		"PADDINGTON", "BRUNO", "HANEDA":
			return Color(0.56, 0.83, 1.0)
		"SNOWY", "SMANBOW", "RUDOLPH":
			return Color(0.78, 0.61, 1.0)
	return GOLD


func _wrap_text(s: String, width: float, size: int) -> Array:
	var out := []
	var line := ""
	for word in s.split(" "):
		var test := word if line == "" else line + " " + word
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			out.append(line)
			line = word
		else:
			line = test
	if line != "":
		out.append(line)
	return out


## Chapter 5: Rocket at the camera wall can open the screens.
## Chapter 5's cameras screen. Other missions may have a "cams" of their own (Chapter 1's is a list), so check it's the screen.
func _mcams() -> Object:
	if mission == null:
		return null
	var c = mission.get("cams")
	return c if c is Object and c.has_method("can_open") else null


func _cams_button_on() -> bool:
	return mode == "action" and _mcams() != null and mission.cams.can_open() and not menu_open


func _cams_button_rect() -> Rect2:
	var y: float = squad_card.end.y if squad_card.has_area() else (squad_rows[-1] as Rect2).end.y if not squad_rows.is_empty() else 28.0 * u
	return Rect2(Vector2(_left_edge(28.0 * u), y + 14.0 * u), Vector2(250.0 * u, 48.0 * u))
