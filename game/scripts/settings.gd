class_name Settings
extends Control
## The settings screen, opened from MENU or the title screen. Everything is kept on the device
## (progress.cfg, through FX.set_setting) and read back once when the game starts.
## Works with a finger, the mouse or the keyboard (arrows, Enter, Esc).

const PANEL := Color(0.12, 0.085, 0.18, 0.98)
const CARD := Color(0.2, 0.15, 0.28)
const GOLD := Color(1.0, 0.8, 0.38)
const TEXT := Color(1.0, 0.97, 0.92)
const SUB := Color(0.8, 0.74, 0.85)
## [key, label, kind, default, choices]
const ROWS := [
	["music_vol", "Music", "slide", 1.0],
	["sfx_vol", "Sounds", "slide", 1.0],
	["look_speed", "Look speed", "slide", 0.5],
	["shake", "Camera shake", "slide", 1.0],
	["flashes", "Lightning flashes", "pick", 0, ["Normal", "Softer"]],
	["invert_y", "Look up and down", "pick", 0, ["Normal", "Flipped"]],
	["button_size", "Button size", "pick", "M", ["S", "M", "L"]],
	["graphics", "Graphics", "pick", 0, ["Automatic", "Best looking", "Fastest"]],
]

static var cache := {}

var hud  # may be null (title screen)
var is_open := false
var items: Array = []
var row := 0
var drag := ""
var drag_id := -9
var u := 1.0
var font: Font
var was_paused := false
var bars := {}  # key -> Rect2


static func value(key: String):
	if not cache.has(key):
		var d = null
		for r in ROWS:
			if r[0] == key:
				d = r[3]
		var v = FX.get_setting(key, d)
		cache[key] = v if typeof(v) == typeof(d) or (v is float and d is int) or (v is int and d is float) else d
	return cache[key]


## Push the saved values out to whatever uses them.
static func apply() -> void:
	SFX.music_vol = float(value("music_vol"))
	SFX.sfx_vol = float(value("sfx_vol"))
	FX.shake_scale = float(value("shake"))


## Half on the slider is the speed the game was tuned with; the ends are a third and three times.
static func look_scale() -> float:
	return pow(3.0, (float(value("look_speed")) - 0.5) * 2.0)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	visible = false


func open() -> void:
	is_open = true
	visible = true
	was_paused = get_tree().paused
	get_tree().paused = true
	SFX.play("ui_open", -4.0)
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false
	drag = ""
	get_tree().paused = was_paused
	SFX.play("ui_back", -4.0)


func _put(key: String, v, save := true) -> void:
	cache[key] = v
	apply()
	if save:
		FX.set_setting(key, v)
	if key == "button_size" and hud:
		hud.button_size = v
		hud._layout()
	queue_redraw()


func _bump(r: Array, dir: int) -> void:
	if r[2] == "slide":
		_put(r[0], clampf(snappedf(float(value(r[0])) + dir * 0.1, 0.1), 0.0, 1.0))
	else:
		var list: Array = r[4]
		var i: int = list.find(value(r[0])) if r[3] is String else int(value(r[0]))
		i = posmod(i + dir, list.size())
		_put(r[0], list[i] if r[3] is String else i)
	SFX.play("ui_tap", -4.0)


func _input(e: InputEvent) -> void:
	if not is_open:
		return
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()  # the finger itself has already been dealt with
		return
	if e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_ESCAPE, KEY_M:
				if not e.echo:
					close()
			KEY_UP, KEY_W:
				row = posmod(row - 1, ROWS.size())
			KEY_DOWN, KEY_S:
				row = posmod(row + 1, ROWS.size())
			KEY_LEFT, KEY_A:
				_bump(ROWS[row], -1)
			KEY_RIGHT, KEY_D, KEY_ENTER, KEY_SPACE:
				_bump(ROWS[row], 1)
	var id := -9
	var down := false
	var up := false
	var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		id = e.index
		down = e.pressed
		up = not e.pressed
		p = e.position
	elif e is InputEventScreenDrag:
		id = e.index
		p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		id = -2
		down = e.pressed
		up = not e.pressed
		p = e.position
	elif e is InputEventMouseMotion:
		id = -2
		p = e.position
	if down:
		for it in items:
			if (it["rect"] as Rect2).has_point(p):
				_tap(it, p, id)
				break
	elif up and id == drag_id:
		if drag != "":
			FX.set_setting(drag, value(drag))
			SFX.play("ui_tap", -4.0)
		drag = ""
		drag_id = -9
	elif drag != "" and id == drag_id:
		_slide(drag, p)
	queue_redraw()
	get_viewport().set_input_as_handled()


func _tap(it: Dictionary, p: Vector2, id: int) -> void:
	if it["act"] == "close":
		close()
		return
	row = it["row"]
	var r: Array = ROWS[row]
	if it["act"] == "slide":
		drag = r[0]
		drag_id = id
		_slide(drag, p)
	else:
		_put(r[0], (r[4] as Array)[it["k"]] if r[3] is String else it["k"])
		SFX.play("ui_tap", -4.0)


func _slide(key: String, p: Vector2) -> void:
	var b: Rect2 = bars[key]
	_put(key, clampf(snappedf((p.x - b.position.x) / b.size.x, 0.05), 0.0, 1.0), false)


func _process(_d: float) -> void:
	if is_open:
		var vs := get_viewport_rect().size
		if vs != size:
			size = vs
			queue_redraw()


func _box(r: Rect2, col: Color, radius := 14.0, border := Color.TRANSPARENT, bw := 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius * u))
	sb.border_color = border
	sb.set_border_width_all(int(ceilf(bw * u)))
	draw_style_box(sb, r)


func _t(p: Vector2, s: String, fs: float, col := TEXT, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(Letters.fit(fs, s), p, s, al, w, int(fs * u), col)


func _draw() -> void:
	items.clear()
	if not is_open:
		return
	u = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.5, 2.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.05, 0.72))
	var rh := 68.0 * u
	var pr := Rect2(Vector2(size.x * 0.5 - 400 * u, size.y * 0.5 - (ROWS.size() * rh + 126 * u) * 0.5), Vector2(800 * u, ROWS.size() * rh + 126 * u))
	_box(pr, PANEL, 26.0, GOLD.darkened(0.2), 3.0)
	_t(pr.position + Vector2(36 * u, 56 * u), "SETTINGS", 30, GOLD)
	var cr := Rect2(Vector2(pr.end.x - 78 * u, pr.position.y + 20 * u), Vector2(50, 50) * u)
	_box(cr, Color(0.86, 0.34, 0.42), 25.0, Color(1, 1, 1, 0.3), 2.0)
	Icons.draw(self, "close", cr.get_center(), 15 * u, Color.WHITE)
	items.append({"rect": cr.grow(6 * u), "act": "close"})
	for i in ROWS.size():
		var r: Array = ROWS[i]
		var y := pr.position.y + 84 * u + i * rh
		var line := Rect2(Vector2(pr.position.x + 24 * u, y), Vector2(pr.size.x - 48 * u, rh - 8 * u))
		_box(line, CARD if i != row else CARD.lightened(0.09), 14.0, Color(1.0, 0.93, 0.8, 0.5 if i == row else 0.12), 1.5)
		_t(line.position + Vector2(22 * u, 38 * u), r[1], 20)
		var a := line.position.x + 270 * u
		var w := line.end.x - a - 24 * u
		if r[2] == "slide":
			var v := float(value(r[0]))
			var b := Rect2(Vector2(a, y + 24 * u), Vector2(w - 70 * u, 12 * u))
			bars[r[0]] = b
			_box(b, Color(0.07, 0.05, 0.11), 6.0)
			_box(Rect2(b.position, Vector2(maxf(b.size.x * v, 12 * u), b.size.y)), GOLD, 6.0)
			draw_circle(Vector2(b.position.x + b.size.x * v, b.get_center().y), 15 * u, Color(1.0, 0.95, 0.85))
			draw_circle(Vector2(b.position.x + b.size.x * v, b.get_center().y), 10 * u, GOLD.darkened(0.1))
			_t(Vector2(b.end.x + 24 * u, y + 37 * u), "Off" if v <= 0.0 and r[0] != "look_speed" else "%d" % int(round(v * 100)), 17, SUB)
			items.append({"rect": b.grow_individual(20 * u, 22 * u, 20 * u, 22 * u), "act": "slide", "row": i})
		else:
			var list: Array = r[4]
			var cw := (w - (list.size() - 1) * 8 * u) / list.size()
			for k in list.size():
				var on: bool = value(r[0]) == list[k] if r[3] is String else int(value(r[0])) == k
				var c := Rect2(Vector2(a + k * (cw + 8 * u), y + 8 * u), Vector2(cw, rh - 24 * u))
				_box(c, GOLD if on else Color(0.12, 0.09, 0.18), 12.0, Color(1, 1, 1, 0.2), 1.5)
				_t(c.position + Vector2(0, c.size.y * 0.5 + 6 * u), {"S": "Small", "M": "Medium", "L": "Large"}.get(list[k], list[k]), 17, Color(0.14, 0.07, 0.02) if on else TEXT, HORIZONTAL_ALIGNMENT_CENTER, cw)
				items.append({"rect": c.grow(4 * u), "act": "pick", "row": i, "k": k})
	_t(Vector2(pr.position.x, pr.end.y - 16 * u), "Graphics changes when the next place loads", 14, SUB, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
