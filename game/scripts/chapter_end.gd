extends Control
## The card at the end of a story chapter: how long it took, a reward for free roam the first
## time, and where to go next. main.gd puts it up when a chapter saves itself as finished, once
## the last of the talking is over. It doesn't pause the game: walk about behind it if you like.

const ORDER := [["chapter1", "mission", "Chapter 1", "Minnashore"], ["chapter2", "chapter2", "Chapter 2", "Quincer"], ["chapter3", "chapter3", "Chapter 3", "Balaria"], ["chapter4", "chapter4", "Chapter 4", "Glenwood"],
	["chapter5", "chapter5", "Chapter 5", "Powder Ball"], ["chapter6", "chapter6", "Chapter 6", "Green Storm"], ["chapter7", "chapter7", "Chapter 7", "Orlov Forest"]]
const REWARD := 80
const GOLD := Color(1.0, 0.8, 0.38)

var main
var idx := 0
var secs := 0
var first := false
var t := 0.0
var items: Array = []
var font: Font
var u := 1.0
var closed := false
var stats: Array = []


static func index_of(key: String) -> int:
	for i in ORDER.size():
		if ORDER[i][0] == key:
			return i
	return -1


func setup(m, key: String, seconds: int, first_time: bool) -> void:
	main = m
	idx = index_of(key)
	secs = seconds
	first = first_time
	font = ThemeDB.fallback_font
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	stats = [["Time", "%d:%02d" % [secs / 60, secs % 60]], ["Enemies beaten", str(int(main.kills))]]
	if first:
		Stash.add_gold(REWARD)
		Stash.save()
		stats.append(["Gold for free roam", "+%d" % REWARD])
	SFX.play("victory", -6.0)


func _process(delta: float) -> void:
	if closed or get_tree().paused:
		return
	t += delta
	size = get_viewport_rect().size
	queue_redraw()


func _act(a: String) -> void:
	SFX.play("ui_select", -2.0)
	if a == "stay":
		closed = true
		queue_redraw()
		return
	closed = true
	main.travel(a)


func _input(e: InputEvent) -> void:
	if closed or t < 0.6 or get_tree().paused:
		return
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var p = null
	if e is InputEventScreenTouch and e.pressed:
		p = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		p = e.position
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ENTER and not items.is_empty():
		_act(items[0]["act"])
		get_viewport().set_input_as_handled()
	if p == null:
		return
	for it in items:
		if (it["rect"] as Rect2).has_point(p):
			_act(it["act"])
			get_viewport().set_input_as_handled()
			return


func _t(p: Vector2, s: String, fs: float, col: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(Letters.fit(fs, s), p, s, al, w, int(fs * u), col)


func _box(r: Rect2, col: Color, border: Color, bw: float, radius := 18.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = border
	sb.set_border_width_all(int(ceilf(bw * u)))
	sb.set_corner_radius_all(int(radius * u))
	draw_style_box(sb, r)


func _draw() -> void:
	items.clear()
	if closed or main == null:
		return
	u = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.5, 2.5)
	var k := clampf(t * 2.5, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var pr := Rect2(Vector2(size.x * 0.5 - 330 * u, size.y * 0.5 - 215 * u + (1.0 - k) * 40 * u), Vector2(660 * u, 430 * u))
	modulate.a = k
	_box(pr, Color(0.12, 0.085, 0.18, 0.97), GOLD, 3.0, 26.0)
	var o: Array = ORDER[idx]
	# a wax seal with the chapter's number
	var c := Vector2(size.x * 0.5, pr.position.y + 6 * u)
	for i in 10:
		draw_circle(c + Vector2.from_angle(i * TAU / 10.0) * 30 * u, 13 * u, Color(0.78, 0.2, 0.28))
	draw_circle(c, 34 * u, Color(0.78, 0.2, 0.28))
	draw_arc(c, 27 * u, 0, TAU, 32, Color(1.0, 0.6, 0.6, 0.6), 2.5 * u, true)
	_t(c + Vector2(-40 * u, 13 * u), str(idx + 1), 36, Color(1.0, 0.93, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 80 * u)
	_t(Vector2(pr.position.x, pr.position.y + 92 * u), "%s COMPLETE" % str(o[2]).to_upper(), 34, GOLD, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
	_t(Vector2(pr.position.x, pr.position.y + 122 * u), o[3], 20, Color(0.8, 0.74, 0.85), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
	var sw := pr.size.x / stats.size()
	for i in stats.size():
		var x := pr.position.x + i * sw
		var show := clampf((t - 0.5 - i * 0.25) * 4.0, 0.0, 1.0)
		_t(Vector2(x, pr.position.y + 182 * u), stats[i][1], 30, Color(1.0, 0.97, 0.92, show), HORIZONTAL_ALIGNMENT_CENTER, sw)
		_t(Vector2(x, pr.position.y + 206 * u), stats[i][0], 15, Color(0.8, 0.74, 0.85, show), HORIZONTAL_ALIGNMENT_CENTER, sw)
	var y := pr.position.y + 240 * u
	var last := idx >= ORDER.size() - 1
	var big := Rect2(Vector2(pr.position.x + 40 * u, y), Vector2(pr.size.x - 80 * u, 72 * u))
	_box(big, Color(0.98, 0.74, 0.3), Color(1, 1, 1, 0.5), 2.0)
	var label: String = "Free roam in Glenwood" if last else "%s · %s" % [ORDER[idx + 1][2], ORDER[idx + 1][3]]
	_t(big.position + Vector2(0, 45 * u), label, 25, Color(0.15, 0.07, 0.02), HORIZONTAL_ALIGNMENT_CENTER, big.size.x)
	items.append({"rect": big, "act": "glenwood" if last else ORDER[idx + 1][1]})
	var rest := [["Stay here", "stay"], ["Title screen", "title"]] if last else [["Stay here", "stay"], ["Free roam", "glenwood"], ["Title screen", "title"]]
	var bw := (big.size.x - (rest.size() - 1) * 12 * u) / rest.size()
	for i in rest.size():
		var r := Rect2(Vector2(big.position.x + i * (bw + 12 * u), y + 88 * u), Vector2(bw, 58 * u))
		_box(r, Color(0.24, 0.18, 0.34), Color(1.0, 0.93, 0.8, 0.35), 1.5)
		_t(r.position + Vector2(0, 37 * u), rest[i][0], 19, Color(1.0, 0.97, 0.92), HORIZONTAL_ALIGNMENT_CENTER, bw)
		items.append({"rect": r, "act": rest[i][1]})
