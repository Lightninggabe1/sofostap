extends Control
## Free roam's one big panel: JOBS (the notice board), SQUAD, MAP (travel by lantern), BAG and
## BREW, plus the strip of furniture along the bottom while you decorate. Drawn by hand like the
## rest of the HUD, for mouse, touch and keyboard. The game is paused behind it (not while
## decorating). Every button is one entry in `items`: {rect, act, on}.

const R := preload("res://scripts/roam_data.gd")
const Missions := preload("res://scripts/missions.gd")
const Games := preload("res://scripts/roam_games.gd")
const Land := preload("res://scripts/land6.gd")
const PANEL := Color(0.12, 0.085, 0.18, 0.97)
const CARD := Color(0.2, 0.15, 0.28, 1.0)
const CARD_ON := Color(0.32, 0.25, 0.45, 1.0)
const EDGE := Color(1.0, 0.93, 0.8, 0.3)
const TEXT := Color(1.0, 0.97, 0.92)
const SUB := Color(0.8, 0.74, 0.85)
const GOLD := Color(1.0, 0.8, 0.38)
const GREEN := Color(0.45, 0.88, 0.55)
const TABS := [["jobs", "JOBS"], ["squad", "SQUAD"], ["travel", "MAP"], ["bag", "BAG"], ["album", "ALBUM"], ["badges", "BADGES"]]

var ch  # roam.gd
var is_open := false
var tab := "jobs"
var items: Array = []
var u := 1.0
var font: Font
var job := 0
var tier := 0
var slot := 0
var pick: Array = []
var note := ""
var note_t := 0.0
var scroll := 0.0
var drag_id := -1  # decorating: the finger on the floor (or -2 the mouse)
var strip_id := -1
var strip_moved := 0.0
var _boxes := {}


func setup(chapter) -> void:
	ch = chapter
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font


func open(which: String) -> void:
	tab = which
	is_open = true
	note_t = 0.0
	pick = []
	for t in ch.main.toys:
		pick.append(t.kit_id)
	if which == "jobs":
		var fresh: String = Missions.next_new()
		for i in R.MISSIONS.size():
			if R.MISSIONS[i]["id"] == fresh:
				job = i
				tier = 0
	ch.main.hud.release_all_touches()
	if which != "decor":
		get_tree().paused = true
		SFX.play("ui_open", -4.0)
	queue_redraw()


func close() -> void:
	if not is_open:
		return
	is_open = false
	if tab == "decor":
		ch.room.end_edit()
	else:
		get_tree().paused = false
		SFX.play("ui_back", -4.0)
		if tab == "squad" or pick != ch.main.toys.map(func(t): return t.kit_id):
			ch.set_squad(pick)
	ch._refresh_objective()
	queue_redraw()


# ---------- the satchel button on the fighting HUD ----------

func button_rect(hud) -> Rect2:
	var g: Rect2 = hud.gear_rect()
	return Rect2(g.position - Vector2(48.0 * hud.pk, 0), g.size)


func draw_button(hud) -> void:
	var r := button_rect(hud)
	var c := r.get_center()
	var col := Color(1.0, 0.78, 0.5)
	UIPatch.patch(hud, c, r.size.x * 0.5, col, hud.pk)
	# a satchel: flap, body, buckle
	var s := r.size.x * 0.26
	var line := maxf(2.0, s * 0.17)
	hud.draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.35), c + Vector2(-s, s * 0.85), c + Vector2(s, s * 0.85), c + Vector2(s, -s * 0.35), c + Vector2(-s, -s * 0.35)]), col, line, true)
	hud.draw_arc(c + Vector2(0, -s * 0.35), s * 0.55, PI, TAU, 12, col, line, true)
	hud.draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.3), c + Vector2(0, s * 0.35), c + Vector2(s, -s * 0.3)]), col, line, true)
	if not hud.show_touch:
		hud._text(r.position + Vector2(0, r.size.y + 13.0 * hud.u), "B", int(11 * hud.u), SUB, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


# ---------- input ----------

func _can_open() -> bool:
	var h = ch.main.hud
	return ch.stage == "roam" and not h.menu_open and not h.cinema and not ch.main.gear_wheel.open and not (h.codex and h.codex.visible) and not ch.director.busy()


func _input(event: InputEvent) -> void:
	if not is_open:
		var at = null
		if event is InputEventScreenTouch and event.pressed:
			at = event.position
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			at = event.position
		var key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B
		if (key or (at != null and ch.main.hud.visible and button_rect(ch.main.hud).has_point(at))) and not ch.main.hud.menu_open:
			if _can_open():
				open("bag")
			elif ch.director.busy():
				ch.main.hud.show_hint("Finish the job first (or give up from MENU)", 3.0)
			get_viewport().set_input_as_handled()
		return
	if tab == "decor":
		_decor_input(event)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_B, KEY_M:
				close()
			KEY_TAB:
				var k := 0
				for i in TABS.size():
					if TABS[i][0] == tab:
						k = i
				tab = TABS[(k + 1) % TABS.size()][0]
				SFX.play("ui_tap", -8.0)
			KEY_UP, KEY_W:
				job = posmod(job - 1, R.MISSIONS.size())
			KEY_DOWN, KEY_S:
				job = posmod(job + 1, R.MISSIONS.size())
			KEY_ENTER, KEY_KP_ENTER:
				if tab == "jobs":
					_act("start")
	elif (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		_click(event.position)
	queue_redraw()
	get_viewport().set_input_as_handled()


func _click(p: Vector2) -> bool:
	for k in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[k]
		if (it["rect"] as Rect2).has_point(p):
			if it["on"]:
				SFX.play("ui_tap", -4.0)
				_act(it["act"])
			else:
				SFX.play("ui_back", -8.0)
			return true
	return false


func _say(s: String) -> void:
	note = s
	note_t = 2.5


func _act(a: String) -> void:
	var q := a.split(":")
	match q[0]:
		"close":
			close()
		"tab":
			tab = q[1]
		"job":
			job = int(q[1])
			tier = 0
			while tier < 2 and Missions.tier_open(R.MISSIONS[job]["id"], tier + 1):
				tier += 1
		"tier":
			tier = int(q[1])
		"start":
			var row: Dictionary = R.MISSIONS[job]
			if Missions.open(row) and Missions.tier_open(row["id"], tier):
				close()
				ch.director.begin(row["id"], tier)
		"slot":
			slot = int(q[1])
		"toy":
			var had := pick.find(q[1])
			if had >= 0:  # already coming: swap places
				pick[had] = pick[slot]
			pick[slot] = q[1]
			slot = (slot + 1) % 3
		"go":
			close()
			ch.travel_to(ch.lantern_point(q[1]), 0.0 if q[1] == "gate" else PI)
		"coach":
			close()
			ch.main.travel(q[1])
		"hats":
			slot = int(q[1])
			tab = "hats"
		"wear":
			var no: String = ch.wear(pick[slot], q[1])
			if no != "":
				_say(no)
				SFX.play("ui_back", -6.0)
		"brew":
			ch.brew(q[1])
		"piece":
			var why: String = ch.room.take(q[1])
			if why != "":
				_say(why)
				SFX.play("ui_back", -6.0)
		"turn":
			ch.room.turn()
		"away":
			ch.room.put_away()
		"walls":
			Stash.d["walls"] = (int(Stash.d["walls"]) + 1) % ch.room.WALLS.size()
			ch.room.paint()
		"floor":
			Stash.d["floor"] = (int(Stash.d["floor"]) + 1) % ch.room.FLOORS.size()
			ch.room.paint()


# ---------- decorating: the strip at the bottom scrolls, the floor above it moves furniture ----------

func _strip() -> Rect2:
	return Rect2(Vector2(0, size.y - 150 * u), Vector2(size.x, 150 * u))


func _decor_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_B, KEY_M, KEY_ENTER:
				close()
			KEY_R:
				ch.room.turn()
			KEY_X, KEY_BACKSPACE, KEY_DELETE:
				ch.room.put_away()
		return
	var id := -9
	var down := false
	var up := false
	var pos := Vector2.ZERO
	var rel := Vector2.ZERO
	if event is InputEventScreenTouch:
		id = event.index
		down = event.pressed
		up = not event.pressed
		pos = event.position
	elif event is InputEventScreenDrag:
		id = event.index
		pos = event.position
		rel = event.relative
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll += (60.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0) * u
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		id = -2
		down = event.pressed
		up = not event.pressed
		pos = event.position
	elif event is InputEventMouseMotion:
		id = -2
		pos = event.position
		rel = event.relative
	else:
		return
	if down:
		if _strip().has_point(pos):
			strip_id = id
			strip_moved = 0.0
		elif not _click(pos):
			drag_id = id
			ch.room.press(pos)
	elif up:
		if id == strip_id:
			strip_id = -1
			if strip_moved < 12.0 * u:
				_click(pos)
		elif id == drag_id:
			drag_id = -1
			ch.room.drop()
	elif id == strip_id and strip_id != -1:
		scroll -= rel.x
		strip_moved += absf(rel.x)
	elif id == drag_id and drag_id != -1:
		ch.room.drag(pos)


# ---------- drawing ----------

func _process(delta: float) -> void:
	var vs := get_viewport_rect().size
	if size != vs:
		position = Vector2.ZERO
		size = vs
	u = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.5, 2.5)
	note_t = maxf(note_t - delta, 0.0)
	if is_open:
		queue_redraw()


func _box(r: Rect2, fill: Color, border := Color.TRANSPARENT, radius := 14.0, bw := 0.0) -> void:
	var key := [fill, border, radius, bw, u]
	if not _boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(int(radius * u))
		sb.border_color = border
		sb.set_border_width_all(int(ceilf(bw * u)))
		_boxes[key] = sb
	draw_style_box(_boxes[key], r)


func _t(p: Vector2, s: String, fs: float, col := TEXT, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(Letters.fit(fs, s), p, s, al, w, int(fs * u), col)


func _w(s: String, fs: float) -> float:
	return Letters.fit(fs, s).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * u)).x


func _wrap(s: String, fs: float, w: float) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var tryit := word if line == "" else line + " " + word
		if _w(tryit, fs) > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryit
	out.append(line)
	return out


func _button(r: Rect2, label: String, act: String, on := true, col := GOLD, fs := 19.0) -> void:
	_box(r, col if on else Color(0.3, 0.26, 0.36), Color(1, 1, 1, 0.35 if on else 0.1), 14.0, 2.0)
	_t(r.position + Vector2(0, r.size.y * 0.5 + fs * 0.36 * u), label, fs, Color(0.13, 0.07, 0.02) if on else Color(SUB, 0.7), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	items.append({"rect": r, "act": act, "on": on})


func _draw() -> void:
	items.clear()
	if not is_open or size.x < size.y:
		return
	if tab == "decor":
		_draw_decor()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.05, 0.66))
	var pr := Rect2(Vector2(size.x * 0.5 - 520 * u, 34 * u), Vector2(1040 * u, 652 * u))
	_box(pr, PANEL, GOLD.darkened(0.2), 26.0, 3.0)
	_stitch(pr.grow(-10 * u), 18.0)
	# tabs across the top (the brewing table has only its own)
	var x := pr.position.x + 30 * u
	var y := pr.position.y + 24 * u
	if tab == "brew":
		_t(Vector2(x, y + 34 * u), "SNOWY'S BREWING TABLE", 28, GOLD)
	else:
		for tb in TABS:
			var r := Rect2(Vector2(x, y), Vector2(122 * u, 48 * u))
			var on: bool = tab == tb[0] or (tab == "hats" and tb[0] == "squad")
			_box(r, GOLD if on else CARD, EDGE, 14.0, 0.0 if on else 1.5)
			_t(r.position + Vector2(0, 32 * u), tb[1], 19, Color(0.13, 0.07, 0.02) if on else TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
			items.append({"rect": r, "act": "tab:" + tb[0], "on": true})
			x += 129 * u
	var gx := pr.end.x - 200 * u
	ch.coin(self, Vector2(gx, y + 24 * u), 13 * u)
	_t(Vector2(gx + 22 * u, y + 32 * u), str(Stash.gold()), 23, Color(1.0, 0.86, 0.5))
	var cr := Rect2(Vector2(pr.end.x - 76 * u, y), Vector2(48 * u, 48 * u))
	_box(cr, Color(0.86, 0.34, 0.42), Color(1, 1, 1, 0.3), 24.0, 2.0)
	Icons.draw(self, "close", cr.get_center(), 15 * u, Color.WHITE)
	items.append({"rect": cr.grow(6 * u), "act": "close", "on": true})
	var body := Rect2(pr.position + Vector2(30 * u, 92 * u), pr.size - Vector2(60 * u, 122 * u))
	match tab:
		"jobs":
			_draw_jobs(body)
		"squad":
			_draw_squad(body)
		"travel":
			_draw_map(body)
		"bag":
			_draw_bag(body)
		"album":
			_draw_album(body)
		"badges":
			_draw_badges(body)
		"hats":
			_draw_hats(body)
		"brew":
			_draw_brew(body)


func _stitch(r: Rect2, radius: float) -> void:
	var pts := PackedVector2Array()
	var rad := radius * u
	for q in [[r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5], [r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5]]:
		for k in 5:
			pts.append(q[0] + Vector2.from_angle(q[1] + k * PI / 8.0) * rad)
	pts.append(pts[0])
	for i in pts.size() - 1:
		draw_dashed_line(pts[i], pts[i + 1], Color(1.0, 0.93, 0.8, 0.22), 2.0 * u, 9.0 * u)


func _draw_jobs(b: Rect2) -> void:
	var lw := 420.0 * u
	var rh := (b.size.y - (R.MISSIONS.size() - 1) * 6 * u) / R.MISSIONS.size()
	for i in R.MISSIONS.size():
		var row: Dictionary = R.MISSIONS[i]
		var ok: bool = Missions.open(row)
		var r := Rect2(b.position + Vector2(0, i * (rh + 6 * u)), Vector2(lw, rh))
		_box(r, CARD_ON if i == job else CARD, GOLD if i == job else EDGE, 14.0, 2.5 if i == job else 1.0)
		var col: Color = R.TYPE_COL[row["type"]] if ok else Color(0.4, 0.36, 0.46)
		var c := r.position + Vector2(rh * 0.52, rh * 0.5)
		draw_circle(c, rh * 0.34, col.darkened(0.15))
		Icons.draw(self, R.TYPE_ICON[row["type"]], c, rh * 0.21, Color.WHITE, col)
		_t(r.position + Vector2(rh + 4 * u, rh * 0.45), row["name"] if ok else "Locked", 19, TEXT if ok else SUB)
		_t(r.position + Vector2(rh + 4 * u, rh * 0.82), ("%s · %s" % [str(row["type"]).capitalize(), R.PLACES[row["place"]]["name"]]) if ok else "Finish %d different jobs" % int(row["after"]), 14, SUB)
		if ok:
			var st: Array = Missions.rec(row["id"])["stars"]
			for k in 3:
				var best := int(st[k])
				var sx := r.end.x - (3 - k) * 30 * u + 6 * u
				Missions.star(self, Vector2(sx, r.position.y + rh * 0.36), 10 * u, GOLD if best > 0 else Color(0.36, 0.31, 0.44))
				_t(Vector2(sx - 14 * u, r.position.y + rh * 0.86), "%d/3" % best if best > 0 else R.TIERS[k]["name"], 12, SUB, HORIZONTAL_ALIGNMENT_CENTER, 28 * u)
			if Missions.bonus_id() == row["id"]:
				_box(Rect2(r.end - Vector2(152 * u, rh * 0.98), Vector2(54 * u, 20 * u)), Color(0.9, 0.35, 0.5), Color.TRANSPARENT, 8.0)
				_t(r.end + Vector2(-152 * u, -rh * 0.98 + 15 * u), "TODAY", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 54 * u)
		items.append({"rect": r, "act": "job:%d" % i, "on": ok})
	# the job you've picked
	var row: Dictionary = R.MISSIONS[job]
	var d := Rect2(b.position + Vector2(lw + 22 * u, 0), Vector2(b.size.x - lw - 22 * u, b.size.y))
	_box(d, Color(0.95, 0.9, 0.78), Color(0.62, 0.45, 0.26), 12.0, 3.0)  # a paper notice, pinned
	draw_circle(d.position + Vector2(d.size.x * 0.5, 14 * u), 8 * u, Color(0.82, 0.2, 0.26))
	draw_circle(d.position + Vector2(d.size.x * 0.5 - 2 * u, 12 * u), 3 * u, Color(1.0, 0.6, 0.6))
	var ink := Color(0.24, 0.14, 0.1)
	var ink2 := Color(0.45, 0.32, 0.24)
	var y := d.position.y + 62 * u
	_t(Vector2(d.position.x, y), row["name"], 34, ink, HORIZONTAL_ALIGNMENT_CENTER, d.size.x)
	y += 28 * u
	_t(Vector2(d.position.x, y), "%s at the %s" % [str(row["type"]).to_upper(), str(R.PLACES[row["place"]]["name"]).to_lower()], 15, (R.TYPE_COL[row["type"]] as Color).darkened(0.45), HORIZONTAL_ALIGNMENT_CENTER, d.size.x)
	y += 42 * u
	for ln in _wrap(row["text"], 19, d.size.x - 70 * u):
		_t(Vector2(d.position.x + 35 * u, y), ln, 19, ink)
		y += 27 * u
	y = d.position.y + 236 * u
	var how: Array = {"exterminate": ["Beat every wave", "Nobody knocked out", "Quick work"], "sabotage": ["Wreck all three", "Nobody knocked out", "Quick work"], "defend": ["Keep it safe", "Nobody knocked out", "Barely a scratch"], "infiltrate": ["Get in and out", "Nobody knocked out", "Never spotted"]}[row["type"]]
	if row.get("endless", false):
		how = ["Beat a wave", "Beat 5", "Beat 9"]
	var got := int(Missions.rec(row["id"])["stars"][tier])
	for k in 3:
		var cx := d.position.x + d.size.x * (0.2 + 0.3 * k)
		Missions.star(self, Vector2(cx, y), 17 * u, Color(0.95, 0.68, 0.16) if got > k else Color(0.78, 0.7, 0.56))
		_t(Vector2(cx - 75 * u, y + 36 * u), how[k], 14, ink2, HORIZONTAL_ALIGNMENT_CENTER, 150 * u)
	y += 66 * u
	for k in 3:
		var r := Rect2(Vector2(d.position.x + d.size.x * 0.5 + (k - 1.5) * 128 * u + 6 * u, y), Vector2(116 * u, 50 * u))
		var ok: bool = Missions.tier_open(row["id"], k)
		_box(r, Color(0.36, 0.26, 0.5) if k == tier else (Color(0.86, 0.79, 0.64) if ok else Color(0.88, 0.84, 0.75)), Color(0.5, 0.36, 0.24, 0.6 if ok else 0.25), 12.0, 2.0)
		_t(r.position + Vector2(0, 32 * u), (["Hard", "Cruel", "Brutal"] if R.here == "orlov" else ["Easy", "Tough", "Brutal"])[k], 18, Color.WHITE if k == tier else (ink if ok else Color(ink2, 0.4)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		items.append({"rect": r, "act": "tier:%d" % k, "on": ok})
	y += 84 * u
	ch.coin(self, Vector2(d.position.x + d.size.x * 0.5 - 116 * u, y - 7 * u), 12 * u)
	_t(Vector2(d.position.x + d.size.x * 0.5 - 98 * u, y), "%d gold" % Missions.pay(row, tier), 20, ink)
	_t(Vector2(d.position.x + d.size.x * 0.5 + 14 * u, y), "+%d experience" % int(row["xp"] * R.TIERS[tier]["pay"]), 20, ink)
	_button(Rect2(Vector2(d.position.x + d.size.x * 0.5 - 130 * u, d.end.y - 78 * u), Vector2(260 * u, 58 * u)), "SET OFF", "start", Missions.open(row), Color(0.98, 0.72, 0.28), 24)


func _toy_face(id: String, c: Vector2, r: float, dim := false) -> void:
	Portraits.draw(self, id, c, r, ch.main.ToyScript.KITS[id], dim)


func _draw_squad(b: Rect2) -> void:
	var kits: Dictionary = ch.main.ToyScript.KITS
	for i in 3:
		var r := Rect2(b.position + Vector2(i * (b.size.x + 14 * u) / 3.0, 0), Vector2((b.size.x - 28 * u) / 3.0, 124 * u))
		_box(r, CARD_ON if i == slot else CARD, GOLD if i == slot else EDGE, 16.0, 2.5 if i == slot else 1.0)
		var id: String = pick[i]
		_toy_face(id, r.position + Vector2(60 * u, 62 * u), 46 * u)
		_t(r.position + Vector2(120 * u, 40 * u), kits[id]["name"], 23, TEXT)
		var lv := Stash.level(id)
		_t(r.position + Vector2(120 * u, 66 * u), "Level %d%s" % [lv, " (top)" if lv >= Stash.MAX_LEVEL else ""], 16, GOLD)
		var bar := Rect2(r.position + Vector2(120 * u, 76 * u), Vector2(r.size.x - 140 * u, 9 * u))
		_box(bar, Color(0.08, 0.05, 0.12), Color.TRANSPARENT, 5.0)
		_box(Rect2(bar.position, Vector2(maxf(bar.size.x * Stash.level_ratio(id), 9 * u), bar.size.y)), Color(0.6, 0.75, 1.0), Color.TRANSPARENT, 5.0)
		_t(r.position + Vector2(120 * u, 108 * u), "Health %d · Power +%d%%" % [int(kits[id]["hp"] * Stash.might(id)), int(round((Stash.might(id) - 1.0) * 100.0))], 14, SUB)
		items.append({"rect": r, "act": "slot:%d" % i, "on": true})
		if not kits[id].get("ally", false):
			_button(Rect2(Vector2(r.end.x - 74 * u, r.position.y + 10 * u), Vector2(64 * u, 40 * u)), "Hats", "hats:%d" % i, true, Color(1.0, 0.7, 0.8), 15)
	_t(b.position + Vector2(0, 156 * u), "Tap a place above, then a toy to fill it", 16, SUB)
	var ids: Array = kits.keys().filter(func(k): return not kits[k].get("ally", false))
	var cols := 10
	var cw := b.size.x / cols
	var rows := ceili(ids.size() / float(cols))
	var rh := minf((b.size.y - 170 * u) / rows, 100 * u)
	for k in ids.size():
		var c := b.position + Vector2((k % cols + 0.5) * cw, 172 * u + (k / cols + 0.42) * rh)
		var on := pick.has(ids[k])
		var r := rh * 0.36
		if on:
			draw_circle(c, r + 4 * u, GOLD)
		_toy_face(ids[k], c, r)
		_t(Vector2(c.x - cw * 0.5, c.y + r + 15 * u), kits[ids[k]]["name"], 13, GOLD if on else TEXT, HORIZONTAL_ALIGNMENT_CENTER, cw)
		var lv := Stash.level(ids[k])
		if lv > 1:
			var bc := c + Vector2(r * 0.75, -r * 0.7)
			draw_circle(bc, 11 * u, Color(0.2, 0.3, 0.6))
			_t(bc + Vector2(-11 * u, 5 * u), str(lv), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 22 * u)
		items.append({"rect": Rect2(c - Vector2(cw, rh) * 0.5, Vector2(cw, rh)), "act": "toy:" + ids[k], "on": true})


## Glenwood drawn from the same numbers the land is built with. North is up.
func _draw_map(b: Rect2) -> void:
	var mr := Rect2(b.position, Vector2(560 * u, b.size.y))
	_box(mr, Color(0.52, 0.66, 0.4), Color(0.4, 0.28, 0.18), 14.0, 4.0)
	var where: String = ch.kingdom()
	var k: float = {"glenwood": mr.size.y / 590.0, "quincer": mr.size.y / 290.0, "balaria": mr.size.y / 190.0, "orlov": mr.size.y / 345.0}[where]
	var wide: float = {"glenwood": 1.9, "balaria": 1.0}.get(where, 1.35)
	var mid := mr.get_center()
	var zc: float = {"glenwood": 98.0, "quincer": 80.0, "balaria": 54.0, "orlov": 18.0}[where]
	var at := func(p: Vector3) -> Vector2: return mid + Vector2(p.x * k * wide, (p.z + zc) * k)
	var rc := func(x0: float, z0: float, x1: float, z1: float, col: Color) -> void:
		var a: Vector2 = at.call(Vector3(x0, 0, z0))
		var c: Vector2 = at.call(Vector3(x1, 0, z1))
		draw_rect(Rect2(a, c - a), col)
	if where == "quincer":
		_land_quincer(at, rc)
	elif where == "balaria":
		_box(mr, Color(0.3, 0.6, 0.74), Color(0.4, 0.28, 0.18), 14.0, 4.0)
		_land_balaria(at, rc)
	elif where == "orlov":
		_box(mr, Color(0.24, 0.36, 0.33), Color(0.4, 0.28, 0.18), 14.0, 4.0)
		_land_orlov(at, rc)
	else:
		_land_glenwood(at, rc)
	for z in R.PLACE_LABELS:
		_t((at.call(z[1]) as Vector2) - Vector2(80 * u, 0), z[0], 14, Color(1, 1, 1, 0.92) if z[1].z > 110 or where == "orlov" else Color(0.2, 0.18, 0.12), HORIZONTAL_ALIGNMENT_CENTER, 160 * u)
	for pl in ch.plants:
		if pl["t"] <= 0.0:
			draw_circle(at.call(pl["pos"]), (2.0 if pl["pos"].z < -310.0 else 3.4) * u, (R.PLANTS[pl["kind"]]["col"] as Color).lightened(0.1))
	draw_circle(at.call(ch.BOARD), 7 * u, Color(0.86, 0.3, 0.34))
	for l in R.LANTERN_NAMES:
		var c: Vector2 = at.call(R.LANTERNS[l[0]])
		draw_circle(c, 13 * u, Color(0.16, 0.1, 0.2))
		draw_circle(c, 9 * u, Color(1.0, 0.76, 0.36))
		items.append({"rect": Rect2(c - Vector2(24, 24) * u, Vector2(48, 48) * u), "act": "go:" + l[0], "on": true})
	if not ch.in_room:
		var me: Vector2 = at.call(ch.main.player.global_position)
		var yaw: float = ch.main.player.face_yaw
		var f := Vector2(-sin(yaw), -cos(yaw))
		var s := Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([me + f * 14 * u, me - f * 8 * u + s * 9 * u, me - f * 8 * u - s * 9 * u]), Color(1, 1, 1))
	# the list beside it
	var x := mr.end.x + 24 * u
	var w := b.end.x - x
	_t(Vector2(x, b.position.y + 24 * u), "Travel by lantern", 24, GOLD)
	for i in R.LANTERN_NAMES.size():
		var step := 310.0 / maxf(R.LANTERN_NAMES.size(), 5)
		_button(Rect2(Vector2(x, b.position.y + (44 + i * step) * u), Vector2(w, (step - 8.0) * u)), R.LANTERN_NAMES[i][1], "go:" + R.LANTERN_NAMES[i][0], true, Color(1.0, 0.8, 0.45), 20)
	var others: Array = R.KINGDOMS.keys().filter(func(q: String) -> bool: return q != R.here)
	var ow := (w - (others.size() - 1) * 10 * u) / others.size()
	for i in others.size():
		_button(Rect2(Vector2(x + i * (ow + 10 * u), b.position.y + 354 * u), Vector2(ow, 52 * u)), R.KINGDOMS[others[i]] if others.size() > 2 else "Go to %s" % R.KINGDOMS[others[i]], "coach:" + others[i], true, Color(0.75, 0.62, 1.0), 18)
	var y := b.position.y + 438 * u
	for id in R.PLANT_ORDER:
		draw_circle(Vector2(x + 9 * u, y - 5 * u), 6 * u, R.PLANTS[id]["col"])
		_t(Vector2(x + 26 * u, y), R.PLANTS[id]["name"], 16)
		y += 26 * u
	draw_circle(Vector2(x + 9 * u, y - 5 * u), 7 * u, Color(0.86, 0.3, 0.34))
	_t(Vector2(x + 26 * u, y), "Notice board", 16)


func _land_glenwood(at: Callable, rc: Callable) -> void:
	for wh in [[78.0, 108.0], [42.0, 66.0], [8.0, 30.0]]:
		rc.call(-134.0, wh[0], 134.0, wh[1], Color(0.84, 0.74, 0.42))
	rc.call(-140.0, 113.0, 140.0, 180.0, Color(0.27, 0.42, 0.27))
	rc.call(-46.0, 122.0, 58.0, 174.0, Color(0.46, 0.38, 0.27))
	for h in Land.HEDGES:
		rc.call(-138.0, h - 1.5, 138.0, h + 1.5, Color(0.26, 0.42, 0.22))
	rc.call(-140.0, -46.0, 140.0, -38.0, Color(0.42, 0.62, 0.78))
	rc.call(-3.5, -150.0, 3.5, 130.0, Color(0.74, 0.62, 0.46))
	rc.call(-50.0, -92.5, 50.0, -87.5, Color(0.7, 0.66, 0.6))
	rc.call(-88.0, 37.0, 0.0, 40.5, Color(0.74, 0.62, 0.46))
	rc.call(-6.0, -49.0, 6.0, -35.0, Color(0.82, 0.8, 0.74))
	# the castle: its court, the ward, the palace and its domes; the garden and the lake behind it
	rc.call(-78.0, -200.0, 78.0, -148.0, Color(0.62, 0.7, 0.48))
	rc.call(-25.0, -186.0, 25.0, -148.0, Color(0.78, 0.76, 0.74))
	rc.call(-80.0, -294.0, 80.0, -198.0, Color(0.85, 0.80, 0.70))
	for d in [[0.0, -235.0, 15.0], [-69.0, -208.0, 8.0], [69.0, -208.0, 8.0], [-69.0, -285.0, 8.0], [69.0, -285.0, 8.0], [0.0, -303.0, 7.0]]:
		draw_circle(at.call(Vector3(d[0], 0, d[1])), d[2] * u, Color(0.42, 0.61, 0.50))
	rc.call(-62.0, -364.0, 62.0, -312.0, Color(0.72, 0.66, 0.50))
	for b in preload("res://scripts/grounds.gd").BEDS:
		rc.call(b[1] - 5.0, b[2] - 7.0, b[1] + 5.0, b[2] + 7.0, Color(0.36, 0.28, 0.2))
	rc.call(-75.0, -390.0, 75.0, -369.0, Color(0.42, 0.62, 0.78))
	for c in Land.COTTAGES:
		var p: Vector3 = c[0]
		rc.call(p.x - 4.0, p.z - 3.5, p.x + 4.0, p.z + 3.5, Color(0.66, 0.42, 0.3))
	for id in Land.ENTER:
		var p: Vector3 = Land.ENTER[id][0]
		rc.call(p.x - 4.5, p.z - 4.0, p.x + 4.5, p.z + 4.0, Color(0.8, 0.52, 0.32))
	rc.call(22.0, -117.0, 38.0, -107.0, Color(0.62, 0.62, 0.64))
	draw_circle(at.call(Land.MILL), 8 * u, Color(0.92, 0.88, 0.78))
	for q in 4:
		var dd := Vector2.from_angle(q * PI * 0.5 + 0.5)
		draw_line(at.call(Land.MILL), (at.call(Land.MILL) as Vector2) + dd * 15 * u, Color(0.45, 0.32, 0.2), 3 * u)
	draw_circle(at.call(Vector3(-68, 0, 22)), 6 * u, Color(0.42, 0.62, 0.78))


func _land_quincer(at: Callable, rc: Callable) -> void:
	for x in [-108.0, 72.0]:  # the woods down both sides
		rc.call(x, -200.0, x + 36.0, 40.0, Color(0.36, 0.5, 0.3))
	rc.call(26.0, -24.0, 66.0, 52.0, Color(0.72, 0.68, 0.4))  # the king's vegetable fields
	rc.call(-3.5, -80.0, 3.5, -20.0, Color(0.74, 0.62, 0.46))
	draw_line(at.call(Vector3(0, 0, -78)), at.call(Vector3(-34, 0, -100)), Color(0.74, 0.62, 0.46), 9 * u)
	draw_line(at.call(Vector3(0, 0, -76)), at.call(Vector3(40, 0, -140)), Color(0.74, 0.62, 0.46), 9 * u)
	draw_line(at.call(Vector3(2.6, 0, -185)), at.call(Vector3(13.4, 0, -95)), Color(0.42, 0.62, 0.78), 8 * u)
	rc.call(-20.0, -20.0, 20.0, 20.0, Color(0.78, 0.74, 0.66))
	for c in [Vector3(-20, 0, -20), Vector3(20, 0, -20), Vector3(-20, 0, 20), Vector3(20, 0, 20)]:
		draw_circle(at.call(c), 8 * u, Color(0.62, 0.28, 0.24))
	rc.call(-9.0, 13.0, 9.0, 19.0, Color(0.62, 0.28, 0.24))
	for i in 14:
		var p := Vector3(-31.5 - (i % 4) * 9.0, 0, 18 - (i / 4) * 11.0)
		rc.call(p.x - 2.6, p.z - 2.2, p.x + 2.6, p.z + 2.2, Color(0.8, 0.45, 0.32) if i % 2 == 0 else Color(0.5, 0.44, 0.42))
	draw_circle(at.call(Vector3(-64, 0, -18)), 7 * u, Color(0.92, 0.88, 0.78))
	rc.call(-64.0, -142.0, -4.0, -90.0, Color(0.6, 0.58, 0.55))
	rc.call(21.0, -166.0, 59.0, -139.0, Color(0.56, 0.58, 0.64))
	for t in [Vector3(-52, 0, -106), Vector3(-27, 0, -108), Vector3(-34, 0, -136), Vector3(28, 0, -156), Vector3(52, 0, -148), Vector3(40, 0, -158)]:
		var c: Vector2 = at.call(t)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8) * u, c + Vector2(8, 6) * u, c + Vector2(-8, 6) * u]), Color(0.82, 0.84, 0.9))


func _land_orlov(at: Callable, rc: Callable) -> void:
	rc.call(-74.0, -172.0, 74.0, 140.0, Color(0.2, 0.33, 0.27))
	for i in 150:  # the trees, thick everywhere but the clearings
		var p := Vector3(fposmod(i * 37.7, 144.0) - 72.0, 0, fposmod(i * 61.3, 214.0) - 106.0)
		if absf(p.x) < 6.0 or Vector2(p.x, p.z - 30.0).length() < 20.0 or Vector2(p.x - 12.0, p.z + 52.0).length() < 13.0 or Vector2(p.x + 34.0, p.z + 66.0).length() < 12.0:
			continue
		draw_circle(at.call(p), 5.5 * u, Color(0.13, 0.25, 0.2) if i % 2 else Color(0.16, 0.29, 0.22))
	rc.call(-74.0, -26.0, 74.0, -22.0, Color(0.36, 0.6, 0.66))
	var way := PackedVector2Array()
	for q in [Vector2(0, 124), Vector2(-9, 104), Vector2(7, 84), Vector2(-3, 64), Vector2(0, 46), Vector2(0, 12), Vector2(0, -24), Vector2(0, -115)]:
		way.append(at.call(Vector3(q.x, 0, q.y)))
	draw_polyline(way, Color(0.52, 0.42, 0.3), 5 * u, true)
	rc.call(-26.0, 116.0, 26.0, 140.0, Color(0.68, 0.7, 0.66))
	rc.call(-5.0, 26.0, 5.0, 34.0, Color(0.5, 0.34, 0.2))
	rc.call(-35.0, -170.0, 35.0, -115.0, Color(0.32, 0.22, 0.18))
	rc.call(-32.0, -167.0, 32.0, -118.0, Color(0.26, 0.38, 0.28))
	draw_circle(at.call(Vector3(0, 0, -156)), 13 * u, Color(0.42, 0.28, 0.2))
	for pk in ch.packs:  # a red mark where something walks; faint once it's beaten
		var c: Vector2 = at.call(pk["row"]["at"])
		var col := Color(1.0, 0.36, 0.3, 1.0 if pk["t"] <= 0.0 else 0.3)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8) * u, c + Vector2(7, 5) * u, c + Vector2(-7, 5) * u]), col)


func _land_balaria(at: Callable, rc: Callable) -> void:
	for d in [[Vector3(-31, 0, -26), 7.0], [Vector3(33, 0, -38), 6.0], [Vector3(-14, 0, -68), 9.0], [Vector3(9, 0, -84), 6.5], [Vector3(-34, 0, -92), 8.0], [Vector3(-46, 0, -20), 4.5]]:
		var c: Vector2 = at.call(d[0])
		var r := ((at.call(d[0] + Vector3(d[1], 0, 0)) as Vector2) - c).x
		draw_circle(c, r, Color(0.6, 0.86, 0.94))
		draw_circle(c, r * 0.4, Color(1.0, 0.66, 0.56))
	var plank := Color(0.66, 0.5, 0.34)
	for q in [[Vector3(0, 0, -29), Vector3(0, 0, -13)], [Vector3(-14, 0, -35.6), Vector3(-46, 0, -52)], [Vector3(14, 0, -39.6), Vector3(37, 0, -66)]]:
		draw_line(at.call(q[0]), at.call(q[1]), plank, 9 * u)
	rc.call(-79.0, -73.0, -45.0, -47.0, Color(0.6, 0.58, 0.55))
	rc.call(-64.0, -47.0, -60.0, -39.0, plank)
	rc.call(-45.0, -57.5, -39.5, -54.5, plank)
	rc.call(26.0, -132.0, 90.0, -64.0, Color(0.93, 0.84, 0.6))
	rc.call(28.0, -131.0, 88.0, -104.0, Color(0.66, 0.63, 0.58))
	rc.call(28.0, -106.0, 56.0, -103.0, Color(0.42, 0.4, 0.4))
	rc.call(60.0, -106.0, 88.0, -103.0, Color(0.42, 0.4, 0.4))
	draw_circle(at.call(Vector3(58, 0, -124)), 9 * u, Color(0.42, 0.4, 0.4))
	draw_circle(at.call(Vector3(-75, 0, -50)), 7 * u, Color(0.95, 0.92, 0.86))
	draw_circle(at.call(Vector3(-75, 0, -50)), 3.5 * u, Color(0.86, 0.3, 0.3))
	rc.call(-15.0, -47.0, 15.0, -29.0, plank.lightened(0.12))
	rc.call(-4.5, -12.0, 4.5, 14.0, Color(0.5, 0.36, 0.24))
	draw_colored_polygon(PackedVector2Array([at.call(Vector3(-4.5, 0, -12)), at.call(Vector3(0, 0, -17)), at.call(Vector3(4.5, 0, -12))]), Color(0.5, 0.36, 0.24))
	for z in [-6.0, 6.0]:
		rc.call(-3.4, z - 0.6, 3.4, z + 0.6, Color(0.97, 0.95, 0.88))


func _draw_bag(b: Rect2) -> void:
	var cw := (b.size.x - 40 * u) / 3.0
	_t(b.position + Vector2(0, 22 * u), "Plants", 22, GOLD)
	var pw := (cw * 1.98 - 30 * u) / 4.0  # a column for each kingdom
	var plants: Array = R.PLANTS.keys()
	for i in plants.size():
		var id: String = plants[i]
		var r := Rect2(b.position + Vector2((i / 3) * (pw + 10 * u), (36 + (i % 3) * 74) * u), Vector2(pw, 64 * u))
		_box(r, CARD, EDGE if R.PLANT_ORDER.has(id) else Color(EDGE, 0.1), 14.0, 1.0)
		_plant(id, r.position + Vector2(24 * u, 32 * u), 14 * u)
		_t(r.position + Vector2(46 * u, 27 * u), R.PLANTS[id]["name"], 13)
		_t(r.position + Vector2(46 * u, 49 * u), R.KINGDOMS.values()[i / 3].get_slice(" ", 0), 12.5, SUB)
		_t(r.position + Vector2(r.size.x - 56 * u, 49 * u), "x%d" % Stash.get_n("plants", id), 16, TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 50 * u)
	_t(b.position + Vector2(0, 284 * u), "Potions (use them from the gear wheel)", 22, GOLD)
	var potions: Array = R.POTIONS.keys()
	for i in potions.size():
		var id: String = potions[i]
		var r := Rect2(b.position + Vector2((i / 3) * (pw + 10 * u), (298 + (i % 3) * 52) * u), Vector2(pw, 46 * u))
		_box(r, CARD, EDGE, 12.0, 1.0)
		_flask(r.position + Vector2(22 * u, 24 * u), 11 * u, R.POTIONS[id]["col"], Stash.get_n("potions", id) > 0)
		_t(r.position + Vector2(42 * u, 21 * u), str(R.POTIONS[id]["name"]).capitalize(), 14)
		_t(r.position + Vector2(42 * u, 38 * u), "%d of %d" % [Stash.get_n("potions", id), Stash.CARRY], 12, SUB)
	_t(b.position + Vector2(0, 474 * u), "Room cosiness %d · jobs start with your ultimate %d%% charged" % [ch.room.cosy(), int(ch.room.rested())], 16, SUB)
	_t(b.position + Vector2(0, 500 * u), "%d stars · %d jobs done · %d gold earned" % [Missions.total_stars(), Missions.total_wins(), int(Stash.d["earned"])], 16, SUB)
	var x := b.position.x + cw * 1.98 + 26 * u
	var found: Array = Stash.d["buttons"]
	_t(Vector2(x, b.position.y + 22 * u), "Moon buttons  %d of %d" % [ch.found_here(), R.BUTTONS.size()], 22, GOLD)
	for i in R.BUTTONS.size():
		var y := b.position.y + (58 + i * 38) * u
		var got := found.has(R.BUTTONS[i][0])
		if got:
			ch.coin(self, Vector2(x + 12 * u, y - 6 * u), 12 * u)
		else:
			draw_arc(Vector2(x + 12 * u, y - 6 * u), 11 * u, 0, TAU, 20, Color(SUB, 0.6), 2 * u, true)
		_t(Vector2(x + 34 * u, y), R.BUTTONS[i][2], 16.5, SUB if got else TEXT)


## Fish, lantern runs and friends: everything there is to collect or beat.
func _draw_album(b: Rect2) -> void:
	_t(b.position + Vector2(0, 22 * u), "Fish", 22, GOLD)
	var cw := (b.size.x - 30 * u) / 4.0
	for i in R.FISH.size():
		var f: Array = R.FISH[i]
		var n := Stash.get_n("caught", f[0])
		var r := Rect2(b.position + Vector2((i % 4) * (cw + 10 * u), (34 + (i / 4) * 92) * u), Vector2(cw, 82 * u))
		_box(r, CARD, EDGE, 12.0, 1.0)
		Games.draw_fish(self, f, r.position + Vector2(44 * u, 41 * u), 25 * u, n > 0)
		_t(r.position + Vector2(84 * u, 32 * u), f[1] if n > 0 else "?", 15, TEXT if n > 0 else SUB)
		var sub: String = "%d caught · %d in bag" % [n, Stash.get_n("fish", f[0])] if n > 0 else ("After dark" if f[6] else ({"pond": "In the pond", "stream": "In the stream", "brook": "In the brook", "deep": "Deep water", "bay": "Off the quay", "reef": "Off the rocks", "": "Anywhere"}[f[5]]))
		_t(r.position + Vector2(84 * u, 54 * u), sub, 12.5, SUB)
	var y := b.position.y + 246 * u
	_t(Vector2(b.position.x, y), "Records", 22, GOLD)
	var lw := b.size.x * 0.36
	var rows: Array = []
	for run in R.RUNS:
		var best := float(Stash.d["best"].get("run_" + run[0], 0.0))
		var times := Games.run_times(run)
		rows.append([run[1], "%.1f s" % best if best > 0.0 else "gold: %.1f s" % times[0], -1 if best <= 0.0 else (0 if best <= times[0] else (1 if best <= times[1] else 2))])
	var hs := float(Stash.d["best"].get("hide", 0.0))
	rows.append(["Hide and seek", "%d s to spare" % int(hs) if hs > 0.0 else "not yet", 0 if hs > 0.0 else -1])
	var wv := int(Stash.d["best"].get(Missions.waves_key(), 0))
	var night := ""
	for row in R.MISSIONS:
		if row.get("endless", false):
			night = row["name"]
	rows.append([night, "%d waves" % wv if wv > 0 else "not yet", -1 if wv == 0 else (0 if wv >= 9 else (1 if wv >= 5 else 2))])
	for i in rows.size():
		var r := Rect2(Vector2(b.position.x, y + (12 + i * 52) * u), Vector2(lw, 46 * u))
		_box(r, CARD, EDGE, 12.0, 1.0)
		var medal: int = rows[i][2]
		draw_circle(r.position + Vector2(26 * u, 23 * u), 12 * u, [Color(1.0, 0.78, 0.3), Color(0.82, 0.86, 0.94), Color(0.8, 0.52, 0.32)][medal] if medal >= 0 else Color(0.3, 0.25, 0.4))
		_t(r.position + Vector2(50 * u, 29 * u), rows[i][0], 16.5)
		_t(r.position + Vector2(0, 29 * u), rows[i][1], 15, SUB, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16 * u)
	var x := b.position.x + lw + 24 * u
	var fw := (b.end.x - x - 12 * u) / 2.0
	_t(Vector2(x, y), "Friends", 22, GOLD)
	var ids: Array = R.FAVOURS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var r := Rect2(Vector2(x + (i % 2) * (fw + 12 * u), y + (12 + (i / 2) * 65) * u), Vector2(fw, 59 * u))
		_box(r, CARD, EDGE, 12.0, 1.0)
		_toy_face(id, r.position + Vector2(32 * u, 29.5 * u), 23 * u)
		_t(r.position + Vector2(64 * u, 24 * u), ch.main.ToyScript.KITS[id]["name"], 16)
		var hearts := Stash.get_n("hearts", id)
		for k in 2:
			heart(self, Vector2(r.end.x - (44 - k * 24) * u, r.position.y + 19 * u), 9 * u, Color(1.0, 0.42, 0.55) if k < hearts else Color(0.36, 0.3, 0.44))
		var f: Array = Games.favour(id)
		var want: String = "A true friend" if f.is_empty() else ("Say hello first" if not (Stash.d["seen"] as Dictionary).has("met_" + id) else "Would like " + _wants(f))
		_t(r.position + Vector2(64 * u, 45 * u), want, 13, GREEN if want.begins_with("Would") and Games.can_do(f) else SUB)


## The hat shop: twelve hats for whichever of the squad you opened it for.
func _draw_hats(b: Rect2) -> void:
	var id: String = pick[slot]
	var name: String = str(ch.main.ToyScript.KITS[id]["name"]).capitalize()
	for i in 3:
		var c := b.position + Vector2((46 + i * 92) * u, 46 * u)
		if i == slot:
			draw_circle(c, 43 * u, GOLD)
		_toy_face(pick[i], c, 38 * u)
		items.append({"rect": Rect2(c - Vector2(45, 45) * u, Vector2(90, 90) * u), "act": "hats:%d" % i, "on": true})
	_t(b.position + Vector2(296 * u, 40 * u), "A hat for %s" % name, 25, TEXT)
	_t(b.position + Vector2(296 * u, 66 * u), "Buy it once and any of your toys can wear it. Tap it again to take it off.", 15, SUB)
	_button(Rect2(Vector2(b.end.x - 100 * u, b.position.y + 10 * u), Vector2(100 * u, 46 * u)), "Squad", "tab:squad", true, Color(0.75, 0.62, 1.0), 18)
	var cw := (b.size.x - 50 * u) / 6.0
	var rh := 200.0 * u
	for i in Hats.LIST.size():
		var h: Array = Hats.LIST[i]
		var r := Rect2(b.position + Vector2((i % 6) * (cw + 10 * u), 104 * u + (i / 6) * (rh + 12 * u)), Vector2(cw, rh))
		var on: bool = Hats.worn(id) == h[0]
		var mine := Stash.get_n("hats", h[0]) > 0
		_box(r, CARD_ON if on else CARD, GOLD if on else EDGE, 14.0, 2.5 if on else 1.0)
		var tex := preload("res://scripts/portraits.gd")._get_tex("res://ui/pieces/hat_%s.webp" % h[0])
		draw_circle(r.position + Vector2(cw * 0.5, 64 * u), 52 * u, Color(0.62, 0.56, 0.78, 0.5))  # so the black ones show
		if tex:
			draw_texture_rect(tex, Rect2(r.position + Vector2(cw * 0.5 - 56 * u, 8 * u), Vector2(112, 112) * u), false)
		_t(Vector2(r.position.x, r.position.y + 142 * u), h[1], 16, TEXT, HORIZONTAL_ALIGNMENT_CENTER, cw)
		if on or mine:
			_t(Vector2(r.position.x, r.position.y + 172 * u), "Wearing it" if on else "Put it on", 15, GREEN if on else GOLD, HORIZONTAL_ALIGNMENT_CENTER, cw)
		else:
			ch.coin(self, r.position + Vector2(cw * 0.5 - 24 * u, 167 * u), 10 * u)
			_t(r.position + Vector2(cw * 0.5 - 8 * u, 173 * u), str(h[2]), 17, Color(1.0, 0.86, 0.5) if Stash.gold() >= int(h[2]) else Color(0.9, 0.45, 0.45))
		items.append({"rect": r, "act": "wear:" + h[0], "on": true})


func _draw_badges(b: Rect2) -> void:
	var cw := (b.size.x - 40 * u) / 5.0
	var got := 0
	for i in Badges.LIST.size():
		var row: Array = Badges.LIST[i]
		var on := Badges.has(row[0])
		got += int(on)
		var r := Rect2(b.position + Vector2((i % 5) * (cw + 10 * u), (34 + (i / 5) * 98) * u), Vector2(cw, 90 * u))
		_box(r, CARD.lightened(0.06) if on else CARD, GOLD.darkened(0.25) if on else EDGE, 12.0, 1.5 if on else 1.0)
		Badges.draw_patch(self, row, r.position + Vector2(30 * u, 45 * u), 22 * u, on)
		var x := r.position.x + 59 * u
		_t(Vector2(x, r.position.y + 21 * u), row[1], 15, TEXT if on else SUB.lightened(0.15))
		var lines: Array = _wrap(row[2], 12.5, cw - 66 * u)
		for k in mini(lines.size(), 3):
			_t(Vector2(x, r.position.y + (37 + k * 14) * u), lines[k], 12.5, SUB)
		var need := Badges.goal(row)
		if on:
			_t(Vector2(x, r.position.y + 82 * u), "Sewn on", 12.5, GREEN)
		elif need > 1:
			var n := mini(Badges.count(row[0], ch), need)
			var bar := Rect2(Vector2(x, r.position.y + 75 * u), Vector2(cw - 116 * u, 6 * u))
			_box(bar, Color(0.12, 0.09, 0.18), Color.TRANSPARENT, 3.0)
			if n > 0:
				_box(Rect2(bar.position, Vector2(maxf(bar.size.x * n / need, 6 * u), bar.size.y)), GOLD, Color.TRANSPARENT, 3.0)
			_t(Vector2(r.end.x - 60 * u, r.position.y + 82 * u), "%d/%d" % [n, need], 12, SUB, HORIZONTAL_ALIGNMENT_RIGHT, 50 * u)
		else:
			_t(Vector2(x, r.position.y + 82 * u), "+%d gold" % int(row[4]), 12, Color(1.0, 0.86, 0.5))
	_t(b.position + Vector2(0, 22 * u), "Badges  %d of %d" % [got, Badges.LIST.size()], 22, GOLD)


func _wants(f: Array) -> String:
	var out: Array = []
	for bag in f[1]:
		for k in f[1][bag]:
			var name := ""
			match bag:
				"plants":
					name = R.PLANTS[k]["name"]
				"potions":
					name = str(R.POTIONS[k]["name"]).capitalize()
				_:
					for q in R.FISH:
						if q[0] == k:
							name = q[1]
			out.append("%d %s" % [f[1][bag][k], name.to_lower()])
	return " and ".join(out)


static func heart(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-r * 0.45, -r * 0.25), r * 0.55, col)
	ci.draw_circle(c + Vector2(r * 0.45, -r * 0.25), r * 0.55, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.95, 0), c + Vector2(r * 0.95, 0), c + Vector2(0, r)]), col)


func _plant(id: String, c: Vector2, r: float) -> void:
	var col: Color = R.PLANTS[id]["col"]
	draw_circle(c, r * 1.25, Color(col, 0.16))
	match id:
		"moonpetal":
			for k in 6:
				draw_circle(c + Vector2.from_angle(k * TAU / 6.0) * r * 0.58, r * 0.36, col)
			draw_circle(c, r * 0.32, Color(1.0, 1.0, 0.9))
		"emberroot":
			for k in 3:
				draw_line(c + Vector2(0, -r * 0.3), c + Vector2((k - 1) * r * 0.5, -r), Color(0.45, 0.7, 0.35), r * 0.17)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.3), c + Vector2(r * 0.55, -r * 0.3), c + Vector2(r * 0.3, r * 0.5), c + Vector2(0, r), c + Vector2(-r * 0.3, r * 0.5)]), col)
		"sunthistle":
			draw_line(c + Vector2(0, r * 0.1), c + Vector2(0, r), Color(0.45, 0.6, 0.3), r * 0.17)
			for k in 12:
				var d := Vector2.from_angle(k * TAU / 12.0)
				draw_line(c + Vector2(0, -r * 0.2), c + Vector2(0, -r * 0.2) + d * r * 0.85, col, r * 0.13)
			draw_circle(c + Vector2(0, -r * 0.2), r * 0.42, col.lightened(0.25))
		"ironfern":
			for k in 5:
				var a := -PI * 0.5 + (k - 2) * 0.5
				var tip := c + Vector2(0, r * 0.9) + Vector2.from_angle(a) * r * 1.7
				draw_line(c + Vector2(0, r * 0.9), tip, col.darkened(0.25), r * 0.13)
				draw_circle(tip, r * 0.24, col)
		"kelpcurl":
			for k in 3:
				var bx := (k - 1) * r * 0.55
				var pts := PackedVector2Array()
				for j in 9:
					pts.append(c + Vector2(bx + sin(j * 0.8 + k) * r * 0.22, r * (0.95 - j * 0.23)))
				draw_polyline(pts, col.darkened(0.12 * k), r * 0.26, true)
		"pearlbud":
			for k in 5:
				var d := Vector2.from_angle(PI + 0.35 + k * (PI - 0.7) / 4.0)
				draw_circle(c + Vector2(0, r * 0.35) + d * r * 0.55, r * 0.36, Color(0.86, 0.58, 0.66).lightened(0.08 * (k % 2)))
			draw_circle(c + Vector2(0, r * 0.15), r * 0.42, Color(1.0, 0.95, 0.96))
			draw_circle(c + Vector2(-r * 0.12, r * 0.02), r * 0.12, Color.WHITE)
		"saltstar":
			var star := PackedVector2Array()
			for k in 10:
				star.append(c + Vector2.from_angle(-PI * 0.5 + k * TAU / 10.0) * r * (1.0 if k % 2 == 0 else 0.4))
			draw_colored_polygon(star, col)
			draw_circle(c, r * 0.2, Color(1.0, 0.86, 0.5))
		"bellcap":
			for q in [[0.0, -0.1, 1.0], [0.62, 0.35, 0.6], [-0.6, 0.45, 0.5]]:
				var m := c + Vector2(q[0], q[1]) * r
				draw_line(m, m + Vector2(0, r * 0.75 * q[2]), Color(0.95, 0.9, 0.8), r * 0.3 * q[2])
				draw_circle(m, r * 0.52 * q[2], col)
				draw_circle(m + Vector2(-r * 0.18, -r * 0.12) * q[2], r * 0.12 * q[2], Color(1, 1, 1, 0.85))
		_:
			for k in 5:
				var a := -PI * 0.5 + (k - 2) * 0.62
				var d := Vector2.from_angle(a)
				var s := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.6), c + Vector2(0, r * 0.6) + d * r * 0.8 + s * r * 0.26, c + Vector2(0, r * 0.6) + d * r * 1.55, c + Vector2(0, r * 0.6) + d * r * 0.8 - s * r * 0.26]), col.darkened(0.12 * (k % 2)))


func _flask(c: Vector2, r: float, col: Color, full := true) -> void:
	var glass := Color(0.9, 0.93, 1.0, 0.85 if full else 0.4)
	if full:
		draw_circle(c + Vector2(0, r * 0.25), r * 0.72, col)
		draw_circle(c + Vector2(-r * 0.25, r * 0.05), r * 0.14, Color(1, 1, 1, 0.7))
	draw_arc(c + Vector2(0, r * 0.25), r * 0.76, -PI * 0.5 + 0.4, PI * 1.5 - 0.4, 28, glass, r * 0.11, true)
	draw_line(c + Vector2(-r * 0.28, -r * 0.45), c + Vector2(-r * 0.28, -r * 0.95), glass, r * 0.11)
	draw_line(c + Vector2(r * 0.28, -r * 0.45), c + Vector2(r * 0.28, -r * 0.95), glass, r * 0.11)
	draw_rect(Rect2(c + Vector2(-r * 0.32, -r * 1.22), Vector2(r * 0.64, r * 0.3)), Color(0.66, 0.46, 0.28))


func _draw_brew(b: Rect2) -> void:
	var cw := (b.size.x - 36 * u) / 3.0
	for i in 3:
		var id: String = R.POTION_ORDER[i]
		var p: Dictionary = R.POTIONS[id]
		var r := Rect2(b.position + Vector2(i * (cw + 18 * u), 0), Vector2(cw, b.size.y))
		_box(r, CARD, p["col"], 18.0, 2.0)
		_flask(r.position + Vector2(cw * 0.5, 84 * u), 46 * u, p["col"])
		_t(r.position + Vector2(0, 168 * u), p["name"], 25, (p["col"] as Color).lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, cw)
		var y := r.position.y + 202 * u
		for ln in _wrap(p["desc"], 16, cw - 44 * u):
			_t(Vector2(r.position.x, y), ln, 16, TEXT, HORIZONTAL_ALIGNMENT_CENTER, cw)
			y += 22 * u
		y = r.position.y + 318 * u
		for pl in p["needs"]:
			var have := Stash.get_n("plants", pl)
			var need := int(p["needs"][pl])
			_plant(pl, Vector2(r.position.x + 48 * u, y), 15 * u)
			_t(Vector2(r.position.x + 78 * u, y + 6 * u), R.PLANTS[pl]["name"], 17)
			_t(Vector2(r.end.x - 96 * u, y + 6 * u), "%d / %d" % [have, need], 18, GREEN if have >= need else Color(1.0, 0.5, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, 70 * u)
			y += 44 * u
		_t(Vector2(r.position.x, r.end.y - 88 * u), "In your bag: %d of %d" % [Stash.get_n("potions", id), Stash.CARRY], 15, SUB, HORIZONTAL_ALIGNMENT_CENTER, cw)
		var why: String = ch.can_brew(id)
		_button(Rect2(Vector2(r.position.x + 30 * u, r.end.y - 72 * u), Vector2(cw - 60 * u, 54 * u)), "BREW" if why == "" else why, "brew:" + id, why == "", (p["col"] as Color).lightened(0.15), 21)


func _draw_decor() -> void:
	var s := _strip()
	draw_rect(s, Color(0.12, 0.085, 0.18, 0.95))
	draw_line(s.position, s.position + Vector2(size.x, 0), GOLD.darkened(0.2), 3 * u)
	var cw := 132.0 * u
	var pad := 70.0 * u
	var list: Array = R.FURNITURE
	var full := list.size() * (cw + 8 * u) + pad * 2.0
	scroll = clampf(scroll, 0.0, maxf(full - size.x, 0.0))
	for i in list.size():
		var f: Dictionary = list[i]
		var r := Rect2(Vector2(pad + i * (cw + 8 * u) - scroll, s.position.y + 14 * u), Vector2(cw, 118 * u))
		if r.end.x < 0 or r.position.x > size.x:
			continue
		var spare: int = ch.room.spare(f["id"])
		var can: bool = spare > 0 or (not f.get("prize", false) and Stash.gold() >= int(f["price"]))
		_box(r, CARD_ON if spare > 0 else CARD, GREEN if spare > 0 else EDGE, 14.0, 2.0 if spare > 0 else 1.0)
		Portraits.piece(self, f, r.position + Vector2(cw * 0.5, 40 * u), 34 * u, can)
		_t(r.position + Vector2(0, 88 * u), f["name"], 14, TEXT if can else SUB, HORIZONTAL_ALIGNMENT_CENTER, cw)
		if spare > 0:
			_t(r.position + Vector2(0, 108 * u), "Place (%d)" % spare, 14, GREEN, HORIZONTAL_ALIGNMENT_CENTER, cw)
		elif f.get("prize", false):
			_t(r.position + Vector2(0, 108 * u), "%s buttons" % {"clock": "10 Quincer", "bubble": "10 Balaria"}.get(f["id"], "12 Glenwood"), 13, SUB, HORIZONTAL_ALIGNMENT_CENTER, cw)
		else:
			ch.coin(self, r.position + Vector2(cw * 0.5 - 18 * u, 103 * u), 7 * u)
			_t(r.position + Vector2(cw * 0.5 - 6 * u, 108 * u), str(f["price"]), 15, Color(1.0, 0.86, 0.5) if can else Color(1.0, 0.5, 0.45))
		items.append({"rect": r, "act": "piece:" + f["id"], "on": true})
	# what you can do with the piece you're holding, and the room itself
	var y := 24 * u
	var x := size.x - 190 * u - 60 * u
	_button(Rect2(Vector2(x, y), Vector2(190 * u, 56 * u)), "DONE", "close", true, GREEN, 22)
	var has: bool = ch.room.held != null
	_button(Rect2(Vector2(x, y + 74 * u), Vector2(190 * u, 52 * u)), "TURN", "turn", has, Color(0.6, 0.75, 1.0), 19)
	_button(Rect2(Vector2(x, y + 134 * u), Vector2(190 * u, 52 * u)), "PUT AWAY", "away", has, Color(1.0, 0.62, 0.6), 19)
	_button(Rect2(Vector2(60 * u, y + 74 * u), Vector2(170 * u, 52 * u)), "WALLS", "walls", true, Color(0.86, 0.76, 1.0), 19)
	_button(Rect2(Vector2(60 * u, y + 134 * u), Vector2(170 * u, 52 * u)), "FLOOR", "floor", true, Color(0.9, 0.74, 0.55), 19)
	var card := Rect2(Vector2(60 * u, y), Vector2(250 * u, 56 * u))
	_box(card, PANEL, EDGE, 14.0, 1.5)
	ch.coin(self, card.position + Vector2(26 * u, 28 * u), 12 * u)
	_t(card.position + Vector2(46 * u, 36 * u), str(Stash.gold()), 21, Color(1.0, 0.86, 0.5))
	_t(card.position + Vector2(118 * u, 35 * u), "Cosy %d" % ch.room.cosy(), 19, Color(1.0, 0.7, 0.6))
	var msg := note if note_t > 0.0 else ("Drag to move it · it goes back if it doesn't fit" if has else "Tap something below to buy or place it")
	var mw := _w(msg, 17) + 44 * u
	_box(Rect2(Vector2(size.x * 0.5 - mw * 0.5, y + 6 * u), Vector2(mw, 40 * u)), PANEL, GOLD if note_t > 0.0 else EDGE, 14.0, 1.5)
	_t(Vector2(size.x * 0.5 - mw * 0.5, y + 32 * u), msg, 17, TEXT, HORIZONTAL_ALIGNMENT_CENTER, mw)
