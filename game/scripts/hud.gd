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
var buttons := {}  # role -> {c, r, label}
var stick_home := Vector2.ZERO
var stick_center := Vector2.ZERO
var stick_pos := Vector2.ZERO
var stick_active := false
var u := 1.0
var ts := 1.0  # touch-control scale
var font: Font
var menu_open := false
var flash_col := Color.WHITE
var flash_t := 0.0
var menu_items := []  # {rect, label, action}

const INK := Color(0.055, 0.045, 0.12, 0.6)
const EDGE := Color(0.95, 0.9, 1.0, 0.35)
const TEXT := Color(0.96, 0.93, 1.0)
const GOLD := Color(1.0, 0.84, 0.35)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	FX.hud = self
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = get_theme_default_font()
	show_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.get_environment("SOFO_TOUCH_UI") == "1"
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var sz := get_viewport_rect().size
	u = minf(sz.y / 720.0, sz.x / 1280.0)
	# touch controls are sized for thumbs: ~1.5x, but never wider than half the screen
	ts = minf(u * 1.55, sz.x * 0.55 / 520.0) if show_touch else u
	var m := 36.0 * u  # keeps clear of phone notches and rounded corners
	buttons = {
		"light": {"c": Vector2(sz.x - m - 115 * ts, sz.y - m - 110 * ts), "r": 70 * ts, "label": "LIGHT"},
		"heavy": {"c": Vector2(sz.x - m - 280 * ts, sz.y - m - 58 * ts), "r": 50 * ts, "label": "HEAVY"},
		"block": {"c": Vector2(sz.x - m - 250 * ts, sz.y - m - 210 * ts), "r": 46 * ts, "label": "BLOCK"},
		"dodge": {"c": Vector2(sz.x - m - 90 * ts, sz.y - m - 280 * ts), "r": 46 * ts, "label": "DODGE"},
		"ability_1": {"c": Vector2(sz.x - m - 420 * ts, sz.y - m - 55 * ts), "r": 44 * ts, "label": "1"},
		"ability_2": {"c": Vector2(sz.x - m - 395 * ts, sz.y - m - 170 * ts), "r": 44 * ts, "label": "2"},
		"ultimate": {"c": Vector2(sz.x - m - 250 * ts, sz.y - m - 345 * ts), "r": 50 * ts, "label": "ULT"},
		"finisher": {"c": Vector2(sz.x - m - 430 * ts, sz.y - m - 300 * ts), "r": 54 * ts, "label": "FINISH"},
		"switch": {"c": Vector2(m + 150 * ts, sz.y - m - 320 * ts), "r": 44 * ts, "label": "SWITCH"},
		"menu": {"c": Vector2(sz.x - m - 50 * ts, m + 30 * ts), "r": 34 * ts, "label": "MENU"},
	}
	stick_home = Vector2(m + 150 * ts, sz.y - m - 140 * ts)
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


func set_health(hp: float, max_hp: float) -> void:
	hp_ratio = hp / max_hp


func set_combo(c: int) -> void:
	if c > combo:
		combo_pop = 1.0
	combo = c


# ---------- touch ----------

func toggle_menu() -> void:
	menu_open = not menu_open
	get_tree().paused = menu_open
	if player:
		player.move_input = Vector2.ZERO


func _menu_click(p: Vector2) -> void:
	for item in menu_items:
		if (item["rect"] as Rect2).has_point(p):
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
		"close":
			toggle_menu()
		"travel":
			main.travel(parts[1])


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var b: Dictionary = buttons["menu"]
		if menu_open:
			_menu_click(event.position)
			get_viewport().set_input_as_handled()
			return
		if event.position.distance_to(b["c"]) <= b["r"]:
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
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_touch_move(event.index, event.position, event.relative)
		get_viewport().set_input_as_handled()


func _touch_down(i: int, p: Vector2) -> void:
	for idx in squad_rows.size():
		if (squad_rows[idx] as Rect2).grow(6 * u).has_point(p):
			main.switch_to(idx)
			touches[i] = "squad"
			return
	for role in buttons:
		if role == "finisher" and not finisher_ready:
			continue
		var b: Dictionary = buttons[role]
		if p.distance_to(b["c"]) <= b["r"] * 1.2:
			touches[i] = role
			if role == "block":
				player.set_touch_block(true)
			elif role == "switch":
				main.switch_next()
			elif role == "menu":
				toggle_menu()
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
		var v := (stick_pos - stick_center) / (85.0 * ts)
		if v.length() > 1.0:
			v = v.normalized()
		player.move_input = v
	elif role == "cam":
		player.camera_rig.rotate_by(rel * 1.3)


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
	touches.erase(i)


# ---------- drawing ----------

func _process(delta: float) -> void:
	if main:
		for t in main.toys:
			var target: float = t.hp / t.max_hp
			shown_hp[t] = lerpf(shown_hp.get(t, target), target, 1.0 - exp(-3.0 * delta))
	banner_t = maxf(banner_t - delta, 0.0)
	flash_t = maxf(flash_t - delta, 0.0)
	combo_pop = maxf(combo_pop - delta * 4.0, 0.0)
	finisher_ready = player != null and player.finisher_target != null
	queue_redraw()


func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(font, pos, s, align, width, size, int(6 * u), Color(0.03, 0.02, 0.08, col.a * 0.8))
	draw_string(font, pos, s, align, width, size, col)


func _draw() -> void:
	var sz := get_viewport_rect().size
	if flash_t > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(flash_col, flash_t * 1.2))
	if sz.x < sz.y:
		# the game is played sideways; ask portrait phones to rotate
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.04, 0.035, 0.1, 0.94))
		var fs := int(sz.x / 14.0)
		_text(Vector2(0, sz.y * 0.47), "Turn your phone", fs, TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_text(Vector2(0, sz.y * 0.47 + fs * 1.3), "sideways to play", fs, TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		return
	var m := 36.0 * u

	# squad: one row per toy, the controlled one highlighted; tap a row to switch
	squad_rows.clear()
	if main:
		for idx in main.toys.size():
			var t = main.toys[idx]
			var active: bool = t == player
			var top := Vector2(m, m + idx * 44 * u)
			var w := (300.0 if active else 220.0) * u
			var row := Rect2(top, Vector2(w, 36 * u))
			squad_rows.append(row)
			draw_rect(row, Color(0.05, 0.04, 0.1, 0.55 if active else 0.35))
			if active:
				draw_rect(Rect2(top, Vector2(4 * u, 36 * u)), GOLD)
			var name_col := TEXT if not t.is_down() else Color(1.0, 0.45, 0.4)
			var label: String = "%d  %s" % [idx + 1, t.display_name()] + ("  DOWN" if t.is_down() else "")
			_text(top + Vector2(12 * u, 16 * u), label, int((18 if active else 15) * u), name_col)
			var bar := Rect2(top + Vector2(12 * u, 23 * u), Vector2(w - 24 * u, 7 * u))
			var ratio: float = t.hp / t.max_hp
			draw_rect(bar, Color(0.02, 0.02, 0.05, 0.8))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * shown_hp.get(t, ratio), bar.size.y)), Color(1, 1, 1, 0.45))
			var col := Color(0.45, 0.95, 0.6) if ratio > 0.35 else Color(1.0, 0.35, 0.3)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), col)

	# wave
	_text(Vector2(0, m + 10 * u), wave_text, int(22 * u), TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	# combo
	if combo > 1:
		var s := int((46 + 22 * combo_pop) * u)
		_text(Vector2(sz.x - m - 400 * u, sz.y * 0.36), "%d HITS" % combo, s, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 400 * u)

	# banner
	if banner_t > 0.0:
		var a := clampf(banner_t / 0.4, 0.0, 1.0)
		_text(Vector2(0, sz.y * 0.32), banner, int(54 * u), Color(TEXT, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		if banner_sub != "":
			_text(Vector2(0, sz.y * 0.32 + 46 * u), banner_sub, int(24 * u), Color(0.75, 0.72, 0.9, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	var mb: Dictionary = buttons["menu"]
	draw_circle(mb["c"], mb["r"], INK)
	draw_arc(mb["c"], mb["r"], 0, TAU, 40, EDGE, 2.0 * u, true)
	_text(mb["c"] + Vector2(-mb["r"], 5 * ts), "MENU", int(14 * ts), TEXT, HORIZONTAL_ALIGNMENT_CENTER, mb["r"] * 2.0)

	if not show_touch:
		_text(Vector2(m, sz.y - m), "WASD move · J/click light · K heavy (hold to charge) · Space dodge · L block/parry · U, I abilities · O ultimate · E finisher · Tab switch · M menu · right-drag camera", int(15 * u), Color(0.8, 0.78, 0.92, 0.8))
		_draw_ability_strip(sz, m)
	else:
		# joystick
		draw_circle(stick_center, 85 * ts, INK)
		draw_arc(stick_center, 85 * ts, 0, TAU, 48, EDGE, 2.0 * u, true)
		var knob := stick_center + (stick_pos - stick_center).limit_length(85 * ts)
		draw_circle(knob, 34 * ts, Color(0.95, 0.9, 1.0, 0.55))
		for role in buttons:
			if role == "menu":
				continue
			_draw_button(role, buttons[role])
	if menu_open:
		_draw_menu(sz)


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
	match role:
		"ability_1":
			return player.cooldowns[0] / player.kit["abilities"][0]["cd"]
		"ability_2":
			return player.cooldowns[1] / player.kit["abilities"][1]["cd"]
		"ultimate":
			return 1.0 - player.ult / 100.0
	return 0.0


func _draw_button(role: String, b: Dictionary) -> void:
	var held: bool = touches.values().has(role)
	var c: Vector2 = b["c"]
	var r: float = b["r"]
	var label: String = b["label"]
	if role == "finisher":
		if not finisher_ready:
			return
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
		draw_circle(c, r, Color(GOLD, 0.35 + 0.25 * pulse))
		draw_arc(c, r, 0, TAU, 48, GOLD, 3.0 * u, true)
	elif role.begins_with("ability") or role == "ultimate":
		label = _ability_label(role)
		var wait := _ability_wait(role)
		var ready := wait <= 0.0
		var col := GOLD if role == "ultimate" else Color(0.6, 0.85, 1.0)
		draw_circle(c, r, Color(col, 0.28) if ready else INK)
		if ready:
			var pulse2 := 0.7 + 0.3 * sin(Time.get_ticks_msec() / 150.0)
			draw_arc(c, r, 0, TAU, 48, Color(col, pulse2), 3.0 * u, true)
		else:
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * (1.0 - wait), 48, col, 3.0 * u, true)
	else:
		draw_circle(c, r, Color(0.95, 0.9, 1.0, 0.3) if held else INK)
		draw_arc(c, r, 0, TAU, 48, EDGE, 2.0 * u, true)
	var fs := int((20 if role == "light" else (12 if label.length() > 7 else 15)) * ts)
	_text(c + Vector2(-r, fs * 0.35), label, fs, TEXT, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)


func _draw_ability_strip(sz: Vector2, m: float) -> void:
	# desktop: three ability slots above the controls hint
	if player == null:
		return
	var keys := ["U", "I", "O"]
	var roles := ["ability_1", "ability_2", "ultimate"]
	var w := 170.0 * u
	var x0 := sz.x * 0.5 - w * 1.5 - 10 * u
	for i in 3:
		var rect := Rect2(Vector2(x0 + i * (w + 10 * u), sz.y - m - 70 * u), Vector2(w, 40 * u))
		var wait := _ability_wait(roles[i])
		var col := GOLD if i == 2 else Color(0.6, 0.85, 1.0)
		draw_rect(rect, INK)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * (1.0 - wait), 4 * u)), col)
		draw_rect(rect, Color(col, 0.9) if wait <= 0.0 else EDGE, false, 2.0 * u)
		_text(rect.position + Vector2(10 * u, 27 * u), "%s  %s" % [keys[i], _ability_label(roles[i])], int(16 * u), TEXT)


func _draw_menu(sz: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.025, 0.08, 0.82))
	menu_items.clear()
	var sections := [
		["SPAWN SOLDIERS", [["3 Grunts", "spawn:grunt"], ["Sunglasses", "spawn:sunglasses"], ["Top hat", "spawn:tophat"], ["2nd-in-command", "spawn:boss"], ["2 Throwers", "spawn:ranged"], ["2 Shields", "spawn:shield"], ["Mixed squad", "spawn:mixed"]]],
		["SWAP YOUR TOY", []],
		["TRAVEL", [["Seh'b Shore (sandbox)", "travel:shore"], ["Minnashore bank (waves)", "travel:minnashore"]]],
		["OPTIONS", [["Clear soldiers", "clear"], ["Heal squad", "heal"], ["Infinite ult: %s" % ("ON" if main.infinite_ult else "OFF"), "ult"], ["Dummies: %s" % ("ON" if main.passive_enemies else "OFF"), "dummy"], ["Close", "close"]]],
	]
	for id in player.KITS:
		sections[1][1].append([player.KITS[id]["name"], "toy:" + id])
	var cols := 5
	var bw := (sz.x - 120 * u) / cols - 12 * u
	var bh := 46 * u
	var y := 40 * u
	_text(Vector2(0, y), "SANDBOX MENU", int(30 * u), GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	y += 30 * u
	for sec in sections:
		_text(Vector2(60 * u, y + 24 * u), sec[0], int(16 * u), Color(0.8, 0.78, 0.92))
		y += 34 * u
		var items: Array = sec[1]
		for k in items.size():
			var col_i := k % cols
			if k > 0 and col_i == 0:
				y += bh + 10 * u
			var rect := Rect2(Vector2(60 * u + col_i * (bw + 12 * u), y), Vector2(bw, bh))
			var current: bool = items[k][1] == "toy:" + str(player.kit_id)
			draw_rect(rect, Color(0.95, 0.9, 1.0, 0.18) if not current else Color(GOLD, 0.35))
			draw_rect(rect, EDGE, false, 2.0 * u)
			_text(Vector2(rect.position.x, rect.position.y + bh * 0.62), items[k][0], int(17 * u), TEXT, HORIZONTAL_ALIGNMENT_CENTER, bw)
			menu_items.append({"rect": rect, "label": items[k][0], "action": items[k][1]})
		y += bh + 18 * u
