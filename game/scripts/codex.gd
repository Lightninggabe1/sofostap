extends Control
## The Moonlit Archives: an in-game lore codex (opened from the menu).
## Drawn by hand like the rest of the HUD so touch works without mouse emulation.
## Category tabs along the top, entry list on the left, the entry itself on the right.
## Drag either column to scroll; mouse wheel works too.

const Data := preload("res://scripts/codex_data.gd")

const SHADE := Color(0.02, 0.02, 0.06, 0.82)
const PANEL := Color(0.07, 0.07, 0.17, 1.0)
const CARD := Color(0.11, 0.11, 0.24, 0.9)
const EDGE := Color(1.0, 1.0, 1.0, 0.18)
const TEXT := Color(0.97, 0.95, 1.0)
const SUB := Color(0.76, 0.76, 0.9)
const BODY := Color(0.88, 0.87, 0.96)

var hud  # untyped: the HUD that owns us (for scale and closing)
var cat := 0
var entry := 0
var list_scroll := 0.0
var body_scroll := 0.0
var u := 1.0
var font: Font
var _boxes := {}
var _open_t := 0.0

# hit areas, rebuilt every draw
var _tabs := []  # {rect, i}
var _rows := []  # {rect, i}
var _close := Rect2()
var _list_rect := Rect2()
var _body_rect := Rect2()
var _list_max := 0.0
var _body_max := 0.0

# one finger / mouse press being tracked
var _press := {}  # {pos, start, area, scroll0, moved}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = get_theme_default_font()
	visible = false


func open() -> void:
	visible = true
	_open_t = 0.0
	_press = {}
	queue_redraw()


func close() -> void:
	visible = false
	_press = {}


func _process(delta: float) -> void:
	if visible:
		_open_t += delta
		queue_redraw()


func _entries() -> Array:
	return _unlocked(Data.ENTRIES.get(Data.CATEGORIES[cat]["id"], []))


## Story entries only appear once the chapter that reveals them is finished.
func _unlocked(items: Array) -> Array:
	return items.filter(func(e): return not e.has("unlock") or FX.unlocked(e["unlock"]))


func _accent() -> Color:
	return Data.CATEGORIES[cat]["col"]


# ---------- input (fed by the HUD while we're open) ----------

func handle(event: InputEvent) -> void:
	var pos = null
	var pressed := false
	var released := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				var step := (-60.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 60.0) * u
				if _list_rect.has_point(mb.position):
					list_scroll = clampf(list_scroll + step, 0.0, _list_max)
				else:
					body_scroll = clampf(body_scroll + step, 0.0, _body_max)
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		pos = mb.position
		pressed = mb.pressed
		released = not mb.pressed
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.index != 0:
			return
		pos = st.position
		pressed = st.pressed
		released = not st.pressed
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _press.is_empty():
			return
		if event is InputEventScreenDrag and (event as InputEventScreenDrag).index != 0:
			return
		_drag(event.position)
		return
	if pos == null:
		return
	if pressed:
		var area := "list" if _list_rect.has_point(pos) else ("body" if _body_rect.has_point(pos) else "")
		_press = {"pos": pos, "start": pos, "area": area,
			"scroll0": list_scroll if area == "list" else body_scroll, "moved": false}
	elif released and not _press.is_empty():
		if not _press["moved"]:
			_tap(pos)
		_press = {}


func _drag(p: Vector2) -> void:
	var dy: float = p.y - (_press["start"] as Vector2).y
	if absf(dy) > 10.0 * u:
		_press["moved"] = true
	if not _press["moved"]:
		return
	if _press["area"] == "list":
		list_scroll = clampf(_press["scroll0"] - dy, 0.0, _list_max)
	elif _press["area"] == "body":
		body_scroll = clampf(_press["scroll0"] - dy, 0.0, _body_max)


func _tap(p: Vector2) -> void:
	if _close.grow(8 * u).has_point(p):
		SFX.play("ui_back")
		hud.close_codex()
		return
	for t in _tabs:
		if (t["rect"] as Rect2).has_point(p):
			if cat != t["i"]:
				cat = t["i"]
				entry = 0
				list_scroll = 0.0
				body_scroll = 0.0
				SFX.play("ui_select")
			return
	for r in _rows:
		if (r["rect"] as Rect2).has_point(p) and _list_rect.has_point(p):
			if entry != r["i"]:
				entry = r["i"]
				body_scroll = 0.0
				SFX.play("ui_tap")
			return


# ---------- drawing ----------

func _draw() -> void:
	var sz := get_viewport_rect().size
	u = minf(sz.y / 720.0, sz.x / 1280.0)
	var fade := clampf(_open_t / 0.15, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, sz), Color(SHADE, SHADE.a * fade))
	var m := 30.0 * u
	var outer := Rect2(Vector2(m, m), sz - Vector2(m, m) * 2.0)
	_panel(outer, PANEL, EDGE, 18 * u)
	var accent := _accent()
	var pad := 22.0 * u

	# header
	var hy := outer.position.y + pad
	_text(Vector2(outer.position.x + pad, hy + 26 * u), "MOONLIT ARCHIVES", int(28 * u), TEXT)
	var count := 0
	for c in Data.CATEGORIES:
		count += _unlocked(Data.ENTRIES.get(c["id"], [])).size()
	_text(Vector2(outer.position.x + pad + 290 * u, hy + 25 * u), "%d entries" % count, int(15 * u), SUB)
	_close = Rect2(Vector2(outer.end.x - pad - 120 * u, hy - 2 * u), Vector2(120 * u, 40 * u))
	_panel(_close, CARD, EDGE)
	_label(_close, "CLOSE", int(16 * u), TEXT)

	# category tabs
	_tabs.clear()
	var ty := hy + 52 * u
	var th := 40.0 * u
	var tx := outer.position.x + pad
	var avail := outer.size.x - pad * 2.0
	var n := Data.CATEGORIES.size()
	var gap := 8.0 * u
	var tw := (avail - gap * (n - 1)) / n
	for i in n:
		var c: Dictionary = Data.CATEGORIES[i]
		var r := Rect2(Vector2(tx + i * (tw + gap), ty), Vector2(tw, th))
		var on := i == cat
		_panel(r, Color(c["col"], 0.9) if on else CARD, Color(c["col"], 0.9) if not on else Color(1, 1, 1, 0.4))
		_label(r, c["name"], int(15 * u), Color(0.05, 0.05, 0.12) if on else TEXT)
		_tabs.append({"rect": r, "i": i})

	# columns
	var top := ty + th + 16 * u
	var bottom := outer.end.y - pad
	var list_w := clampf(outer.size.x * 0.3, 220 * u, 360 * u)
	_list_rect = Rect2(Vector2(outer.position.x + pad, top), Vector2(list_w, bottom - top))
	_body_rect = Rect2(Vector2(_list_rect.end.x + 18 * u, top), Vector2(outer.end.x - pad - _list_rect.end.x - 18 * u, bottom - top))
	_draw_list(accent)
	_draw_entry(accent)


func _draw_list(accent: Color) -> void:
	_rows.clear()
	var items := _entries()
	var rh := 50.0 * u
	var gap := 6.0 * u
	_list_max = maxf(0.0, items.size() * (rh + gap) - gap - _list_rect.size.y)
	list_scroll = clampf(list_scroll, 0.0, _list_max)
	for i in items.size():
		var y := _list_rect.position.y + i * (rh + gap) - list_scroll
		if y + rh < _list_rect.position.y or y > _list_rect.end.y:
			continue
		var r := Rect2(Vector2(_list_rect.position.x, y), Vector2(_list_rect.size.x - 10 * u, rh))
		var on := i == entry
		_clip_panel(r, Color(accent, 0.22) if on else CARD, Color(accent, 0.9) if on else Color(0, 0, 0, 0))
		if on:
			_clip_rect(Rect2(r.position + Vector2(0, 8 * u), Vector2(4 * u, rh - 16 * u)), accent)
		var e: Dictionary = items[i]
		_clip_text(Vector2(r.position.x + 16 * u, y + 22 * u), e["title"], int(16 * u), TEXT, r.size.x - 26 * u)
		_clip_text(Vector2(r.position.x + 16 * u, y + 40 * u), e["tag"], int(12 * u), SUB, r.size.x - 26 * u)
		_rows.append({"rect": r, "i": i})
	_scrollbar(_list_rect, list_scroll, _list_max, accent)


func _draw_entry(accent: Color) -> void:
	var items := _entries()
	if items.is_empty():
		return
	entry = clampi(entry, 0, items.size() - 1)
	var e: Dictionary = items[entry]
	var r := _body_rect
	_panel(r, Color(0.04, 0.04, 0.11, 0.7), EDGE, 14 * u)
	var p := 26.0 * u
	var w := r.size.x - p * 2.0 - 12 * u
	var size := int(18 * u)
	var line_h := size * 1.45
	var lines := _wrap(e["body"], w, size)
	var head_h := 92.0 * u
	var content_h := head_h + lines.size() * line_h + p
	_body_max = maxf(0.0, content_h - r.size.y + p)
	body_scroll = clampf(body_scroll, 0.0, _body_max)
	var y := r.position.y + p - body_scroll
	# title, tag and an accent rule
	_clip_text(Vector2(r.position.x + p, y + 30 * u), e["title"], int(32 * u), TEXT, w)
	_clip_text(Vector2(r.position.x + p, y + 58 * u), e["tag"], int(15 * u), accent.lightened(0.2), w)
	_clip_rect(Rect2(Vector2(r.position.x + p, y + 72 * u), Vector2(64 * u, 3 * u)), accent)
	y += head_h
	for line in lines:
		_clip_text(Vector2(r.position.x + p, y + size), line, size, BODY, w)
		y += line_h
	_scrollbar(r.grow(-6 * u), body_scroll, _body_max, accent)
	if _body_max > 0.0 and body_scroll < _body_max - 4.0:
		# a soft hint that there's more below
		_text(Vector2(r.position.x, r.end.y - 12 * u), "▼", int(14 * u), Color(SUB, 0.7), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


## Splits text into lines that fit `width`, keeping blank lines between paragraphs.
func _wrap(s: String, width: float, size: int) -> Array:
	var out := []
	for para in s.split("\n"):
		if para.strip_edges() == "":
			out.append("")
			continue
		var line := ""
		for word in para.split(" "):
			var test := word if line == "" else line + " " + word
			if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
				out.append(line)
				line = word
			else:
				line = test
		out.append(line)
	return out


func _scrollbar(r: Rect2, scroll: float, max_scroll: float, accent: Color) -> void:
	if max_scroll <= 0.0:
		return
	var track := Rect2(Vector2(r.end.x - 4 * u, r.position.y + 4 * u), Vector2(3 * u, r.size.y - 8 * u))
	draw_rect(track, Color(1, 1, 1, 0.08))
	var frac := r.size.y / (r.size.y + max_scroll)
	var h := maxf(track.size.y * frac, 24 * u)
	var y := track.position.y + (track.size.y - h) * (scroll / max_scroll)
	draw_rect(Rect2(Vector2(track.position.x, y), Vector2(track.size.x, h)), Color(accent, 0.8))


# Things inside a scrolling column must not spill over its edges.
func _area_for(x: float) -> Rect2:
	return _list_rect if x < _body_rect.position.x else _body_rect


func _clip_text(pos: Vector2, s: String, size: int, col: Color, width: float) -> void:
	var area := _area_for(pos.x)
	if pos.y - size * 0.8 < area.position.y or pos.y > area.end.y:
		return
	_text(pos, s, size, col, HORIZONTAL_ALIGNMENT_LEFT, width)


func _clip_rect(r: Rect2, col: Color) -> void:
	var area := _area_for(r.position.x)
	var c := r.intersection(area)
	if c.has_area():
		draw_rect(c, col)


func _clip_panel(r: Rect2, fill: Color, border: Color) -> void:
	var area := _area_for(r.position.x)
	if r.position.y < area.position.y or r.end.y > area.end.y:
		# partly scrolled out: draw it squared-off and cut to the column
		var c := r.intersection(area)
		if c.has_area():
			draw_rect(c, fill)
		return
	_panel(r, fill, border, 10 * u)


func _text(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string_outline(Letters.fit(size / u, s), pos, s, align, width, size, maxi(int(4 * u), 2), Color(0.02, 0.02, 0.07, col.a * 0.6))
	draw_string(Letters.fit(size / u, s), pos, s, align, width, size, col)


func _label(rect: Rect2, s: String, size: int, col: Color) -> void:
	_text(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + size * 0.36), s, size, col, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)


func _panel(rect: Rect2, fill: Color, border := EDGE, radius := -1.0) -> void:
	var r := rect.size.y * 0.5 if radius < 0.0 else radius
	var key := "%s|%s|%d" % [fill, border, int(r)]
	var sb: StyleBoxFlat = _boxes.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fill
		sb.border_color = border
		sb.set_border_width_all(maxi(int(round(1.5 * u)), 1))
		sb.set_corner_radius_all(int(r))
		sb.anti_aliasing = true
		_boxes[key] = sb
	draw_style_box(sb, rect)
