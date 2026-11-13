extends Control
## HUD and multi-touch controls, drawn by hand so the joystick and
## buttons can be held at the same time on a phone.

var player  # the toy being controlled
var main
var squad_rows := []  # Rect2 per toy, for tapping to switch
var shown_hp := {}
var show_touch := false
var hp_ratio := 1.0
var hp_shown := 1.0
var combo := 0
var combo_pop := 0.0
var wave_text := ""
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var finisher_ready := false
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
const BUTTON_SIZES := {"S": 0.85, "M": 1.0, "L": 1.18}
var button_size := "M"
var font: Font
var menu_open := false
var mode := "action"  # action: fighting as a toy · rts: commanding a field battle
var rts_items := []  # {rect, action}, rebuilt each frame
var flash_col := Color.WHITE
var flash_t := 0.0
var menu_items := []  # {rect, label, action}
var life_t := 0.0  # seconds since this screen appeared (hints fade out)
var _boxes := {}  # cached rounded StyleBoxes
var codex  # the Moonlit Archives screen (codex.gd), opened from the menu
# Chapter 1 mission
var mission  # untyped: mission.gd
var objective := ""
var radio_who := ""
var radio_text := ""
var radio_t := 0.0
var radio_len := 1.0
var hint_text := ""
var hint_t := 0.0
var use_held := false
var team_rows := []  # Rect2 per team tab

# One visual language for every screen: dark glass panels with soft borders,
# gold for "ready / selected", element colours for each toy's abilities.
const INK := Color(0.06, 0.06, 0.15, 0.62)  # glass fill for buttons
const PANEL := Color(0.07, 0.07, 0.17, 0.8)  # cards and dialogs
const EDGE := Color(1.0, 1.0, 1.0, 0.22)
const TEXT := Color(0.97, 0.95, 1.0)
const SUB := Color(0.76, 0.76, 0.9)
const GOLD := Color(1.0, 0.82, 0.32)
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
	var corner := Vector2(sz.x, sz.y)
	var at := func(x: float, y: float) -> Vector2: return corner - Vector2(x, y) * bs
	buttons = {
		"light": {"c": at.call(151, 85), "r": 55 * bs, "label": "LIGHT"},
		"heavy": {"c": at.call(258, 181), "r": 48 * bs, "label": "HEAVY"},
		"dodge": {"c": at.call(151, 273), "r": 48 * bs, "label": "DODGE"},
		"block": {"c": at.call(56, 181), "r": 41 * bs, "label": "BLOCK"},
		"ability_1": {"c": at.call(377, 81), "r": 41 * bs, "label": "1"},
		"ability_2": {"c": at.call(354, 310), "r": 41 * bs, "label": "2"},
		"ultimate": {"c": at.call(258, 388), "r": 46 * bs, "label": "ULT"},
		"finisher": {"c": at.call(48, 46), "r": 30 * bs, "label": "FINISH"},
	}
	stick_home = Vector2(m + 140 * bs, sz.y - m - 130 * bs)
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
		"dummy":
			main.passive_enemies = not main.passive_enemies
		"sound":
			SFX.muted = not SFX.muted
		"bsize":
			button_size = {"S": "M", "M": "L", "L": "S"}[button_size]
			FX.set_setting("button_size", button_size)
			_layout()
		"codex":
			open_codex()
		"close":
			toggle_menu()
		"travel":
			main.travel(parts[1])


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


func _input(event: InputEvent) -> void:
	if codex and codex.visible:
		codex.handle(event)
		if not (event is InputEventKey):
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
	touch_last[i] = p
	if _menu_rect().grow(8 * u).has_point(p):
		touches[i] = "menu"
		toggle_menu()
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
	for idx in squad_rows.size():
		if (squad_rows[idx] as Rect2).grow(6 * u).has_point(p):
			SFX.play("ui_select")
			main.switch_to(idx)
			touches[i] = "squad"
			return
	for role in buttons:
		if role == "finisher" and not finisher_ready:
			if _use_ready() and p.distance_to(buttons[role]["c"]) <= buttons[role]["r"] * 1.2:
				touches[i] = "use"
				use_held = true
				return
			continue
		if role == "command" and not main.battle:
			continue
		var b: Dictionary = buttons[role]
		if p.distance_to(b["c"]) <= b["r"] * 1.2:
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
				player.press(role)
			return
	if p.x < get_viewport_rect().size.x * 0.42 and not stick_active:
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
		var v := (stick_pos - stick_center) / (85.0 * bs)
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
	elif role == "use":
		use_held = false
	touches.erase(i)
	touch_last.erase(i)


# ---------- drawing ----------

func _process(delta: float) -> void:
	if main:
		for t in main.toys:
			var target: float = t.hp / t.max_hp
			shown_hp[t] = lerpf(shown_hp.get(t, target), target, 1.0 - exp(-3.0 * delta))
	banner_t = maxf(banner_t - delta, 0.0)
	radio_t = maxf(radio_t - delta, 0.0)
	hint_t = maxf(hint_t - delta, 0.0)
	life_t += delta
	flash_t = maxf(flash_t - delta, 0.0)
	combo_pop = maxf(combo_pop - delta * 4.0, 0.0)
	finisher_ready = player != null and player.finisher_target != null
	queue_redraw()


func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(font, pos, s, align, width, size, maxi(int(5 * u), 2), Color(0.02, 0.02, 0.07, col.a * 0.7))
	draw_string(font, pos, s, align, width, size, col)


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
		sb.border_color = border
		sb.set_border_width_all(maxi(int(round(border_w * u)), 1))
		sb.set_corner_radius_all(int(r))
		sb.anti_aliasing = true
		sb.shadow_color = Color(0, 0, 0, 0.18)
		sb.shadow_size = int(4 * u)
		_boxes[key] = sb
	draw_style_box(sb, rect)


func _bar(rect: Rect2, ratio: float, col: Color, ghost := -1.0) -> void:
	_panel(rect, Color(0.02, 0.02, 0.06, 0.85), Color(0, 0, 0, 0), -1.0, 0.0)
	if ghost > ratio:
		_panel(Rect2(rect.position, Vector2(maxf(rect.size.x * ghost, rect.size.y), rect.size.y)), Color(1, 1, 1, 0.35), Color(0, 0, 0, 0), -1.0, 0.0)
	if ratio > 0.0:
		_panel(Rect2(rect.position, Vector2(maxf(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y), rect.size.y)), col, Color(0, 0, 0, 0), -1.0, 0.0)


func _menu_rect() -> Rect2:
	var sz := get_viewport_rect().size
	var m := 28.0 * u
	var k := ts if mode == "rts" else bs * 1.1
	return Rect2(Vector2(sz.x - m - 104 * k, m), Vector2(104 * k, 46 * k))


func _command_rect() -> Rect2:
	var mr := _menu_rect()
	return Rect2(mr.position - Vector2(150 * ts + 10 * ts, 0), Vector2(150 * ts, mr.size.y))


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
	if mode == "rts" and main and main.battle:
		_draw_rts(sz)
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
	_draw_corner_buttons(sz)
	if combo > 1:
		var s := int((40 + 18 * combo_pop) * u)
		var cx := sz.x - m
		var cy := m + 110 * u
		_text(Vector2(cx - 300 * u, cy), "%d" % combo, s, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 300 * u - 70 * u)
		_text(Vector2(cx - 66 * u, cy - 4 * u), "HITS", int(16 * u), SUB)
	_draw_banner(sz, sz.y * (0.3 if mission else 0.2))
	if not show_touch:
		_draw_ability_strip(sz, m)
		if life_t < 14.0:
			var a := clampf((14.0 - life_t) / 2.0, 0.0, 1.0)
			var hint := "WASD move · J light · K heavy (hold) · Space dodge · L block/parry · U I abilities · O ult · E finisher · Tab switch · M menu · right-drag look"
			var hr := Rect2(Vector2(m, sz.y - m - 30 * u), Vector2(sz.x - 2.0 * m, 30 * u))
			_panel(hr, Color(PANEL, PANEL.a * a), Color(EDGE, EDGE.a * a))
			_label(hr, hint, int(13 * u), Color(SUB, a))
	else:
		_draw_stick()
		for role in buttons:
			if role == "menu" or role == "command":
				continue
			_draw_button(role, buttons[role])
	if menu_open:
		_draw_menu(sz)


func _draw_squad(m: float) -> void:
	# one card per toy; the one you control is wider with a gold edge; tap a card to switch
	squad_rows.clear()
	if main == null:
		return
	for idx in main.toys.size():
		var t = main.toys[idx]
		var active: bool = t == player
		var w := (270.0 if active else 210.0) * u
		var h := 46.0 * u
		var row := Rect2(Vector2(m, m + idx * (h + 8 * u)), Vector2(w, h))
		squad_rows.append(row)
		_panel(row, PANEL if active else Color(PANEL, 0.55), GOLD if active else EDGE, 12 * u, 2.0 if active else 1.5)
		var dot := row.position + Vector2(20 * u, h * 0.5)
		draw_circle(dot, 9 * u, _el_color_of(t))
		_text(dot + Vector2(-4 * u, 5 * u), str(idx + 1), int(13 * u), Color(0.05, 0.05, 0.1))
		var name_col := RED if t.is_down() else (TEXT if active else SUB)
		_text(row.position + Vector2(38 * u, 20 * u), t.display_name() + ("  · DOWN" if t.is_down() else ""), int((17 if active else 15) * u), name_col)
		var ratio: float = t.hp / t.max_hp
		_bar(Rect2(row.position + Vector2(38 * u, 28 * u), Vector2(w - 52 * u, 8 * u)), ratio, GREEN if ratio > 0.35 else RED, shown_hp.get(t, ratio))


func _draw_corner_buttons(sz: Vector2) -> void:
	var mr := _menu_rect()
	_panel(mr, PANEL)
	_label(mr, "MENU", int(15 * (ts if mode == "rts" else bs * 1.1)), TEXT)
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
	var w := maxf(font.get_string_size(banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x, font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x) + 60 * u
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
	draw_circle(stick_center, 85 * bs, Color(INK, 0.45))
	draw_arc(stick_center, 85 * bs, 0, TAU, 64, EDGE, 2.0 * u, true)
	draw_arc(stick_center, 60 * bs, 0, TAU, 64, Color(EDGE, 0.1), 1.0 * u, true)
	var knob := stick_center + (stick_pos - stick_center).limit_length(85 * bs)
	draw_circle(knob, 36 * bs, Color(0.95, 0.93, 1.0, 0.5 if stick_active else 0.32))
	draw_arc(knob, 36 * bs, 0, TAU, 48, Color(1, 1, 1, 0.5), 2.0 * u, true)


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
	match role:
		"ability_1":
			return player.cooldowns[0] / player.kit["abilities"][0]["cd"]
		"ability_2":
			return player.cooldowns[1] / player.kit["abilities"][1]["cd"]
		"ultimate":
			return 1.0 - player.ult / 100.0
	return 0.0


func _ability_seconds(role: String) -> float:
	match role:
		"ability_1":
			return player.cooldowns[0]
		"ability_2":
			return player.cooldowns[1]
	return 0.0


func _draw_button(role: String, b: Dictionary) -> void:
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
		var col := GOLD if i == 2 else _el_color_of(player)
		_panel(rect, PANEL, Color(col, 0.9) if wait <= 0.0 else EDGE, 12 * u, 2.0)
		var key_r := Rect2(rect.position + Vector2(8 * u, 9 * u), Vector2(28 * u, 28 * u))
		_panel(key_r, Color(col, 0.85 if wait <= 0.0 else 0.25), Color(0, 0, 0, 0), 7 * u, 0.0)
		_label(key_r, keys[i], int(15 * u), Color(0.05, 0.05, 0.1) if wait <= 0.0 else TEXT)
		var name := _ability_label(roles[i]) if i < 2 else "ULTIMATE"
		_text(rect.position + Vector2(46 * u, 22 * u), name, int(15 * u), TEXT if wait <= 0.0 else SUB)
		_bar(Rect2(rect.position + Vector2(46 * u, 29 * u), Vector2(w - 58 * u, 6 * u)), 1.0 - wait, col)


func _draw_menu(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.02, 0.06, 0.6))
	menu_items.clear()
	var kits: Dictionary = main.ToyScript.KITS
	var sections := [
		["SPAWN SOLDIERS", [["3 Grunts", "spawn:grunt"], ["Sunglasses", "spawn:sunglasses"], ["Top hat", "spawn:tophat"], ["2nd-in-command", "spawn:boss"], ["2 Throwers", "spawn:ranged"], ["2 Shields", "spawn:shield"], ["Mixed squad", "spawn:mixed"]]],
		["SWAP YOUR TOY", []],
		["TRAVEL", [["Chapter 1: Minnashore bank", "travel:mission"], ["Seh'b Shore", "travel:shore"], ["Bank courtyard (waves)", "travel:minnashore"], ["Glenwood Fields battle", "travel:battle"], ["World map", "travel:worldmap"], ["Moonlit map", "travel:moonlitmap"]]],
		["ARCHIVES", [["Moonlit Archives (lore)", "codex"]]],
		["OPTIONS", [["Clear soldiers", "clear"], ["Heal squad", "heal"], ["Infinite ult: %s" % ("ON" if main.infinite_ult else "OFF"), "ult"], ["Dummies: %s" % ("ON" if main.passive_enemies else "OFF"), "dummy"], ["Sound: %s" % ("OFF" if SFX.muted else "ON"), "sound"], ["Button size: %s" % button_size, "bsize"]]],
	]
	if mode == "rts" or mode == "map":
		sections.remove_at(1)  # no toy to swap while commanding
		sections.remove_at(0)
	else:
		for id in kits:
			sections[1][1].append([kits[id]["name"], "toy:" + id])
	var cols := 5
	var pad := 24.0 * u
	var panel_w := minf(sz.x - 60 * u, 1100 * u)
	var bw := (panel_w - pad * 2.0 - (cols - 1) * 10 * u) / cols
	var bh := 42.0 * u
	var rows := 0
	for sec in sections:
		rows += ceili(float((sec[1] as Array).size()) / cols)
	var panel_h := 70 * u + sections.size() * 34 * u + rows * (bh + 10 * u) + 60 * u
	var panel := Rect2(Vector2(sz.x * 0.5 - panel_w * 0.5, maxf(sz.y * 0.5 - panel_h * 0.5, 10 * u)), Vector2(panel_w, panel_h))
	_panel(panel, Color(0.06, 0.06, 0.15, 0.95), EDGE, 20 * u, 1.5)
	_text(panel.position + Vector2(pad, 44 * u), "MENU", int(26 * u), GOLD)
	var close_r := Rect2(panel.position + Vector2(panel_w - pad - 110 * u, 16 * u), Vector2(110 * u, 38 * u))
	_panel(close_r, Color(1, 1, 1, 0.12))
	_label(close_r, "CLOSE ✕", int(15 * u), TEXT)
	menu_items.append({"rect": close_r, "label": "close", "action": "close"})
	var y := panel.position.y + 70 * u
	for sec in sections:
		_text(Vector2(panel.position.x + pad, y + 20 * u), sec[0], int(14 * u), SUB)
		y += 30 * u
		var items: Array = sec[1]
		for k in items.size():
			var col_i := k % cols
			if k > 0 and col_i == 0:
				y += bh + 10 * u
			var rect := Rect2(Vector2(panel.position.x + pad + col_i * (bw + 10 * u), y), Vector2(bw, bh))
			var current: bool = player != null and items[k][1] == "toy:" + str(player.kit_id)
			_panel(rect, Color(GOLD, 0.3) if current else Color(1, 1, 1, 0.08), GOLD if current else EDGE, 10 * u, 1.5)
			_label(rect, items[k][0], int(15 * u), TEXT)
			menu_items.append({"rect": rect, "label": items[k][0], "action": items[k][1]})
		y += bh + 14 * u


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


func _draw_mission(sz: Vector2, m: float) -> void:
	# team tabs, top centre: tap to jump to another team
	team_rows.clear()
	var teams: Array = mission.teams
	var show_tabs: bool = mission.stage == "infiltrate" or mission.stage == "escape"
	var y := m
	if show_tabs:
		var tw := 132.0 * u
		var th := 38.0 * u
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
		var maxw := minf(sz.x * 0.62, 760 * u)
		var lines := _wrap_text(radio_text, maxw - 90 * u, fs3)
		var h := 30 * u + lines.size() * fs3 * 1.3
		var r3 := Rect2(Vector2(sz.x * 0.5 - maxw * 0.5, y + 4 * u), Vector2(maxw, h))
		_panel(r3, Color(0.05, 0.05, 0.12, 0.88 * a), Color(_speaker_col(radio_who), a), 12 * u, 1.5)
		var badge := r3.position + Vector2(28 * u, h * 0.5)
		draw_circle(badge, 17 * u, Color(_speaker_col(radio_who), a))
		_text(badge + Vector2(-17 * u, 6 * u), radio_who.substr(0, 1), int(17 * u), Color(0.06, 0.05, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, 34 * u)
		_text(r3.position + Vector2(56 * u, 18 * u), radio_who, int(12 * u), Color(_speaker_col(radio_who), a))
		for li in lines.size():
			_text(r3.position + Vector2(56 * u, 22 * u + (li + 1) * fs3 * 1.15), lines[li], fs3, Color(TEXT, a))
	# what you can do right here
	if mission.prompt_text != "":
		var fs4 := int(17 * u)
		var txt: String = mission.prompt_text
		if mission.prompt_usable and not show_touch:
			txt = "E · " + txt
		var w4 := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs4).x + 44 * u
		var r4 := Rect2(Vector2(sz.x * 0.5 - w4 * 0.5, sz.y * 0.64), Vector2(w4, 38 * u))
		var usable: bool = mission.prompt_usable
		_panel(r4, PANEL, Color(0.5, 0.85, 1.0) if usable else EDGE, -1.0, 2.0)
		_label(r4, txt, fs4, TEXT if usable else SUB)
		var k: float = mission.hold_ratio()
		if k > 0.0:
			_bar(Rect2(r4.position + Vector2(20 * u, r4.size.y + 6 * u), Vector2(w4 - 40 * u, 7 * u)), k, Color(0.5, 0.85, 1.0))
	# a takedown is available
	elif player and player.finisher_target and not player.finisher_target.is_staggered() and not show_touch:
		var t5 := "Press E · silent TAKEDOWN"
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
