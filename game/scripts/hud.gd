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
var font: Font

const INK := Color(0.055, 0.045, 0.12, 0.6)
const EDGE := Color(0.95, 0.9, 1.0, 0.35)
const TEXT := Color(0.96, 0.93, 1.0)
const GOLD := Color(1.0, 0.84, 0.35)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = get_theme_default_font()
	show_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.get_environment("SOFO_TOUCH_UI") == "1"
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var sz := get_viewport_rect().size
	u = minf(sz.y / 720.0, sz.x / 1280.0)
	var m := 36.0 * u  # keeps clear of phone notches and rounded corners
	buttons = {
		"light": {"c": Vector2(sz.x - m - 120 * u, sz.y - m - 110 * u), "r": 72 * u, "label": "LIGHT"},
		"heavy": {"c": Vector2(sz.x - m - 290 * u, sz.y - m - 62 * u), "r": 54 * u, "label": "HEAVY"},
		"dodge": {"c": Vector2(sz.x - m - 80 * u, sz.y - m - 285 * u), "r": 50 * u, "label": "DODGE"},
		"block": {"c": Vector2(sz.x - m - 250 * u, sz.y - m - 225 * u), "r": 50 * u, "label": "BLOCK"},
		"finisher": {"c": Vector2(sz.x - m - 420 * u, sz.y - m - 175 * u), "r": 60 * u, "label": "FINISH"},
		"switch": {"c": Vector2(m + 150 * u, sz.y - m - 320 * u), "r": 44 * u, "label": "SWITCH"},
	}
	stick_home = Vector2(m + 150 * u, sz.y - m - 140 * u)
	if not stick_active:
		stick_center = stick_home
		stick_pos = stick_home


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

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not show_touch:
		show_touch = true  # first touch on a device that didn't report a touchscreen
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
		var v := (stick_pos - stick_center) / (85.0 * u)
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
	touches.erase(i)


# ---------- drawing ----------

func _process(delta: float) -> void:
	if main:
		for t in main.toys:
			var target: float = t.hp / t.max_hp
			shown_hp[t] = lerpf(shown_hp.get(t, target), target, 1.0 - exp(-3.0 * delta))
	banner_t = maxf(banner_t - delta, 0.0)
	combo_pop = maxf(combo_pop - delta * 4.0, 0.0)
	finisher_ready = player != null and player.finisher_target != null
	queue_redraw()


func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(font, pos, s, align, width, size, int(6 * u), Color(0.03, 0.02, 0.08, col.a * 0.8))
	draw_string(font, pos, s, align, width, size, col)


func _draw() -> void:
	var sz := get_viewport_rect().size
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

	if not show_touch:
		_text(Vector2(m, sz.y - m), "WASD move · J/click light · K heavy · Space dodge · L block (tap just before a hit to parry) · E finisher · Tab or 1-3 switch toy · right-drag camera", int(16 * u), Color(0.8, 0.78, 0.92, 0.8))
		return

	# joystick
	draw_circle(stick_center, 85 * u, INK)
	draw_arc(stick_center, 85 * u, 0, TAU, 48, EDGE, 2.0 * u, true)
	var knob := stick_center + (stick_pos - stick_center).limit_length(85 * u)
	draw_circle(knob, 34 * u, Color(0.95, 0.9, 1.0, 0.55))

	# buttons
	for role in buttons:
		var b: Dictionary = buttons[role]
		var held: bool = touches.values().has(role)
		if role == "finisher":
			if not finisher_ready:
				continue
			var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
			draw_circle(b["c"], b["r"], Color(GOLD, 0.35 + 0.25 * pulse))
			draw_arc(b["c"], b["r"], 0, TAU, 48, GOLD, 3.0 * u, true)
		else:
			draw_circle(b["c"], b["r"], Color(0.95, 0.9, 1.0, 0.3) if held else INK)
			draw_arc(b["c"], b["r"], 0, TAU, 48, EDGE, 2.0 * u, true)
		var fs := int((20 if role == "light" else 16) * u)
		_text(b["c"] + Vector2(-b["r"], fs * 0.35), b["label"], fs, TEXT, HORIZONTAL_ALIGNMENT_CENTER, b["r"] * 2.0)
