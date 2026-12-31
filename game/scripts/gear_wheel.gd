extends Control
## The gear wheel: every toy's own kit on a ring, like Hitman: World of Assassination.
##
## Press R (or tap the gear button on a phone) and let go: the wheel stays up and time stops.
## Swipe - move the mouse, push WASD / the stick, or drag your finger - and the slice in that
## direction lights up; the whole wedge counts, so you never have to land on a small target.
## Click (or Enter, or tap) to put that gadget, potion or spell into its button and close.
## R again, Esc or right-click closes without changing anything.
##
## Every key has one job, the same for every toy (gadgets.gd LOADOUTS):
##   J  WEAPON    what's in their hands: changes the J attacks and the K heavy (Sheepy's swords)
##   U  MOVE      something they do with their own body: a dash, a leap, a kick, a spin, a slam
##   I  POWER     something they throw, shoot, set down, cast, drink or shout
##   O  ULTIMATE  the big one, when the meter's full
## The wheel shows every choice for every key, grouped round the ring, each group labelled.

const Gadgets := preload("res://scripts/gadgets.gd")

const TEXT := Color(1.0, 0.97, 0.92)
const DIM := Color(0.02, 0.01, 0.06, 0.62)
const SLICE := Color(0.13, 0.09, 0.19, 0.88)
const SLOT_COL := [Color(1.0, 0.62, 0.3), Color(0.72, 0.5, 1.0), Color(1.0, 0.8, 0.3), Color(0.55, 0.85, 1.0), Color(0.6, 1.0, 0.75)]
const SLOT_KEY := ["U", "I", "O", "J", "POTION"]  # slot 3: the weapon in their hands (J attacks with it)
const SLOT_JOB := ["MOVE", "POWER", "ULTIMATE", "WEAPON", "POTIONS"]  # slot 4: free roam's brews (roam.gd), used on the spot

var main
var open := false
var entries: Array = []  # {name, desc, slot, idx (bag index or -1), pick (can equip), on (in its slot now)}
var hover := -1
var aim := Vector2.ZERO  # the direction being pointed, in wheel space
var touch_id := -1
var font: Font
var u := 1.0  # UI scale
var opened_by_touch := false
var _was_paused := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = get_theme_default_font()
	if not InputMap.has_action("gear"):
		InputMap.add_action("gear")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_R
		InputMap.action_add_event("gear", ev)


func _show_touch() -> bool:
	if main != null and main.hud != null:
		return main.hud.show_touch  # same answer as the rest of the touch HUD
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.get_environment("SOFO_TOUCH_UI") == "1"


func _player():
	return main.player if main != null else null


func _can_open() -> bool:
	var p = _player()
	if p == null or not is_instance_valid(p) or p.is_down():
		return false
	if main.hud != null and main.hud.get("menu_open"):
		return false
	if main.get("battle") != null and main.battle.get("mode") == "command":
		return false
	return true


func _gear_button() -> Rect2:
	# a patch in the top-right corner, beside MENU (the HUD owns the layout)
	if main != null and main.hud != null and main.hud.has_method("gear_rect"):
		return main.hud.gear_rect()
	var r := 46.0 * u
	return Rect2(Vector2(size.x - 2.0 * r - 26.0 * u, size.y * 0.42), Vector2(2.0 * r, 2.0 * r))


# ---------- opening and closing ----------

func open_wheel() -> void:
	if open or not _can_open():
		return
	size = get_viewport_rect().size
	entries = _entries(_player())
	if main.mission != null and main.mission.has_method("potion_bag"):
		for b in main.mission.potion_bag():
			entries.append({"name": b["name"], "desc": b["desc"], "slot": 4, "idx": -1, "pick": true, "on": false, "cd": 0.0, "potion": b["id"], "n": b["n"]})
	if entries.is_empty():
		return
	open = true
	hover = -1
	aim = Vector2.ZERO
	_was_paused = get_tree().paused
	get_tree().paused = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	SFX.play("ui_open", -4.0)
	# start on what's equipped in the first slot, so a quick tap changes nothing
	for i in entries.size():
		if entries[i]["on"]:
			hover = i
			break
	queue_redraw()


func close_wheel(equip: bool) -> void:
	if not open:
		return
	open = false
	touch_id = -1
	opened_by_touch = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().paused = _was_paused or (main.hud != null and main.hud.get("menu_open"))
	if equip and hover >= 0 and hover < entries.size():
		_equip(entries[hover])
	else:
		SFX.play("ui_back", -6.0)
	queue_redraw()


func _equip(e: Dictionary) -> void:
	var p = _player()
	if e["slot"] == 4:
		main.mission.use_potion(e["potion"])
		return
	if p == null or not e["pick"]:
		SFX.play("ui_back", -6.0)
		return
	if e["on"]:
		SFX.play("ui_tap", -6.0)
		return
	if e["slot"] == 3:
		p.equip_weapon(e["idx"])
	elif e["slot"] == 2:
		p.equip_ult(e["idx"])
	else:
		p.equip_from_bag(e["slot"], e["idx"])
	SFX.play("ui_select", -2.0)
	if main.hud.cinema:
		return  # Sheepy is picking Waddle up: nothing hangs over that
	MFX.label(p.global_position + Vector3(0, 1.75, 0), e["name"], SLOT_COL[e["slot"]], 40, 0.3, 1.2)


# ---------- what's on the wheel ----------

static func _entries(p) -> Array:
	var out: Array = []
	var ws: Array = Gadgets.weapons(p.kit_id)
	for k in ws.size():
		out.append({"name": ws[k]["name"], "desc": ws[k]["desc"], "slot": 3, "idx": k, "pick": true, "on": p.weapon_i == k, "cd": 0.0})
	for slot in 3:
		var b: Array = p.ult_moves() if slot == 2 else p.bag_moves(slot)
		if b.size() >= 2:
			var now: int = p.ult_i if slot == 2 else p.bag_i[slot]
			for k in b.size():
				out.append({"name": b[k]["name"], "desc": describe(b[k]), "slot": slot, "idx": k, "pick": true,
					"on": now == k, "cd": b[k].get("cd", 0.0)})
		else:
			var ab: Dictionary = p.kit["ult"] if slot == 2 else p.kit["abilities"][slot]
			out.append({"name": ab["name"], "desc": describe(ab), "slot": slot, "idx": -1, "pick": false, "on": true, "cd": ab.get("cd", 0.0)})
	return out


## A one-line "what does it do" for any move: its own words if it has them, else read off its effects.
static func describe(ab: Dictionary) -> String:
	if ab.has("desc"):
		return ab["desc"]
	var bits: Array = []
	for fx in ab.get("fx", []):
		var s := ""
		match fx["t"]:
			"dash":
				s = "charges forward through soldiers"
			"leap":
				s = "leaps onto the nearest soldier"
			"proj":
				s = ("throws %d shots" % fx["count"]) if fx.get("count", 1) > 1 else ("lobs a bomb" if fx.get("lob", false) else "fires a shot")
				if fx.get("radius", 0.0) > 0.0:
					s += " that explodes"
			"barrage":
				s = "rains down %d shots" % fx["count"]
			"aoe":
				s = "hits everyone around" if fx.get("dmg", 0.0) > 0.0 else "scares everyone around"
				if fx.get("ticks", 1) > 2:
					s += ", again and again"
			"buff":
				var parts: Array = []
				if fx.has("heal"):
					parts.append("heals")
				if fx.has("dmg_mult"):
					parts.append("powers up")
				if fx.has("dr"):
					parts.append("shields")
				if fx.has("speed"):
					parts.append("speeds up")
				if fx.get("revive", false):
					parts.append("revives")
				s = " and ".join(parts) + (" friends nearby" if fx.get("allies", 0.0) > 0.0 else " yourself")
		if s != "":
			if fx.get("freeze", 0.0) > 0.0:
				s += ", freezing them"
			if fx.get("panic", 0.0) > 0.0 and fx["t"] != "aoe":
				s += ", panicking them"
			if not bits.has(s):
				bits.append(s)
	if bits.is_empty():
		return ""
	var line: String = ", then ".join(bits)
	return line.substr(0, 1).to_upper() + line.substr(1) + "."


# ---------- input ----------

func _process(_delta: float) -> void:
	var vs := get_viewport_rect().size
	if size != vs:
		position = Vector2.ZERO
		size = vs  # under a CanvasLayer there's no parent Control to stretch us
	u = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.6, 2.0)
	if open:
		if not _can_open() and not (main.hud != null and main.hud.get("menu_open")):
			close_wheel(false)
			return
		# keys / stick point too
		var k := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if k.length() > 0.5:
			_point(k)
	elif _show_touch():
		queue_redraw()  # the gear button


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("gear") and not event.is_echo():
		if open:
			close_wheel(false)  # R again: put it away, nothing changed
		else:
			open_wheel()
		get_viewport().set_input_as_handled()
		return
	if not open:
		if event is InputEventScreenTouch and event.pressed and _show_touch() and _gear_button().has_point(event.position) and _can_open():
			open_wheel()
			opened_by_touch = true
			touch_id = -1  # this finger opened it; the next touch chooses
			get_viewport().set_input_as_handled()
		return
	# the wheel is up: it takes every input
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_M:
			close_wheel(false)
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J]:
			close_wheel(true)
	elif event is InputEventMouseMotion:
		_point(event.position - _center())
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_point(event.position - _center())
			close_wheel(true)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			close_wheel(false)
	elif event is InputEventScreenTouch:
		var d: Vector2 = event.position - _center()
		if event.pressed:
			touch_id = event.index
			if d.length() > _outer() * 1.15:
				close_wheel(false)  # a tap outside the ring puts it away
				return
			_point(d)
		elif event.index == touch_id:
			touch_id = -1
			# lifting the finger on a slice picks it; in the middle it's just a look
			if d.length() > _inner() and d.length() < _outer() * 1.15:
				close_wheel(true)
	elif event is InputEventScreenDrag and (event.index == touch_id or touch_id == -1):
		_point(event.position - _center())
	get_viewport().set_input_as_handled()


func _center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.46)  # a little high: the ability bar is underneath


func _outer() -> float:
	return minf(size.x, size.y) * (0.36 if entries.size() > 10 else 0.33)


func _inner() -> float:
	return _outer() * 0.42


## Light up the wedge in direction d (from the middle); tiny movements keep what's lit.
func _point(d: Vector2) -> void:
	if d.length() < _inner() * 0.35 and not (d.length() <= 1.0 and d.length() > 0.5):
		return
	aim = d.normalized()
	var n := entries.size()
	var a := fposmod(atan2(aim.y, aim.x) + PI * 0.5 + PI / n, TAU)  # 0 = straight up, clockwise
	var i := int(a / (TAU / n)) % n
	if i != hover:
		hover = i
		SFX.play("ui_tap", -14.0, 0.0, 0.0)
	queue_redraw()


# ---------- drawing ----------

func _draw() -> void:
	if not open:
		if _show_touch() and _can_open():
			var r := _gear_button()
			var c := r.get_center()
			var pk: float = main.hud.pk if main != null and main.hud != null else u
			UIPatch.patch(self, c, r.size.x * 0.5, Color(0.79, 0.72, 0.91), pk)
			if not UIPatch.glyph(self, "gear", c, r.size.x * 0.48, Color(0.79, 0.72, 0.91).lightened(0.25)):
				_gear(c, r.size.x * 0.26, TEXT)
		return
	var c := _center()
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	var ro := _outer()
	var ri := _inner()
	var n := entries.size()
	var step := TAU / n
	for i in n:
		var e: Dictionary = entries[i]
		var a0 := -PI * 0.5 + step * i - step * 0.5 + 0.02
		var a1 := a0 + step - 0.04
		var lit := i == hover
		var col: Color = SLOT_COL[e["slot"]]
		var fill := SLICE.lerp(col, 0.55 if lit else (0.22 if e["on"] else 0.0))
		var grow := 1.06 if lit else 1.0
		_wedge(c, ri, ro * grow, a0, a1, fill)
		_arc(c, ro * grow, a0, a1, col if (lit or e["on"]) else Color(col, 0.35), 4.0 * u if lit else 2.0 * u)
		var mid := (a0 + a1) * 0.5
		var tp := c + Vector2(cos(mid), sin(mid)) * (ri + ro * grow) * 0.5
		var fs := int((20.0 if n <= 6 else (17.0 if n <= 10 else 14.0)) * u)
		var words: PackedStringArray = str(e["name"]).split(" ")
		var lines := [str(e["name"])] if words.size() == 1 else [" ".join(words.slice(0, words.size() / 2)), " ".join(words.slice(words.size() / 2))]
		var y0 := tp.y - (lines.size() - 1) * fs * 0.55
		for l in lines.size():
			_text(Vector2(tp.x - 90 * u, y0 + l * fs * 1.1 + fs * 0.35), lines[l], fs, TEXT if (lit or e["on"]) else Color(TEXT, 0.75), 180 * u)
		# the group's label outside the ring, once, over the middle of its run of slices
		if i == 0 or entries[i - 1]["slot"] != e["slot"]:
			var j := i
			while j + 1 < n and entries[j + 1]["slot"] == e["slot"]:
				j += 1
			var gm := -PI * 0.5 + step * (i + j) * 0.5
			var lp := c + Vector2(cos(gm), sin(gm)) * (ro * 1.06 + 30.0 * u)
			if lp.y > c.y + ro * 0.8:  # never under the ring, where the ability bar is: out to the side
				lp = Vector2(c.x + (ro + 70.0 * u) * (1.0 if cos(gm) >= 0.0 else -1.0), c.y + ro * 0.8)
			_text(lp + Vector2(-80 * u, 6 * u), "POTIONS" if e["slot"] == 4 else "%s · %s" % [SLOT_KEY[e["slot"]], SLOT_JOB[e["slot"]]], int(15 * u), col, 160 * u)
		# which button it goes in, and a tick on what's in there now
		var badge := c + Vector2(cos(mid), sin(mid)) * (ro * grow - 16.0 * u)
		draw_circle(badge, 12.0 * u, col)
		_text(badge + Vector2(-12 * u, 6 * u), str(e["n"]) if e["slot"] == 4 else SLOT_KEY[e["slot"]], int(14 * u), Color(0.08, 0.05, 0.12), 24 * u)
		if e["on"] and e["pick"]:
			var o := c + Vector2(cos(mid), sin(mid)) * (ri + 16.0 * u)  # drawn: the web font has no tick
			draw_polyline(PackedVector2Array([o + Vector2(-6, 0) * u, o + Vector2(-2, 5) * u, o + Vector2(6, -6) * u]), col, 2.6 * u, true)
	# the middle: what's lit, what it does
	draw_circle(c, ri - 6.0 * u, Color(0.09, 0.06, 0.14, 0.96))
	var p = _player()
	var who: String = p.kit["name"] if p != null else ""
	_text(c + Vector2(-ri, -ri * 0.48), who, int(15 * u), Color(TEXT, 0.6), ri * 2.0)
	if hover >= 0:
		var e: Dictionary = entries[hover]
		_text(c + Vector2(-ri, -ri * 0.15), e["name"], int(22 * u), SLOT_COL[e["slot"]], ri * 2.0)
		_text(c + Vector2(-ri, -ri * 0.15 - 22.0 * u), SLOT_JOB[e["slot"]], int(11 * u), Color(SLOT_COL[e["slot"]], 0.8), ri * 2.0)
		var desc_lines := _wrap(e["desc"], int(14 * u), ri * 1.6)
		for l in desc_lines.size():
			_text(c + Vector2(-ri * 0.8, ri * 0.12 + l * 18.0 * u), desc_lines[l], int(14 * u), TEXT, ri * 1.6)
		var foot := ""
		if e["slot"] == 4:
			foot = "%d IN YOUR BAG · CHOOSE TO USE ONE" % e["n"]
		elif e["pick"]:
			foot = "IN %s NOW" % SLOT_KEY[e["slot"]] if e["on"] else "CLICK TO EQUIP ON %s" % SLOT_KEY[e["slot"]]
		_text(c + Vector2(-ri, ri * 0.86), foot, int(12 * u), Color(TEXT, 0.55), ri * 2.0)
	# a pointer from the middle towards what's lit
	if aim != Vector2.ZERO:
		draw_line(c + aim * (ri - 4.0 * u), c + aim * (ri + 12.0 * u), Color(1, 1, 1, 0.8), 4.0 * u)
	var hint := "TIME STOPPED · swipe to choose · click to equip · R or Esc to close" if not _show_touch() else "TIME STOPPED · swipe to choose · tap to equip · tap outside to close"
	_text(Vector2(0, size.y - 40.0 * u), hint, int(15 * u), Color(TEXT, 0.7), size.x)


func _wedge(c: Vector2, r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var seg := 18
	for k in seg + 1:
		var a := lerpf(a0, a1, float(k) / seg)
		pts.append(c + Vector2(cos(a), sin(a)) * r1)
	for k in seg + 1:
		var a := lerpf(a1, a0, float(k) / seg)
		pts.append(c + Vector2(cos(a), sin(a)) * r0)
	draw_colored_polygon(pts, col)


func _arc(c: Vector2, r: float, a0: float, a1: float, col: Color, w: float) -> void:
	draw_arc(c, r, a0, a1, 24, col, w, true)


func _gear(c: Vector2, r: float, col: Color) -> void:
	for k in 8:
		var a := TAU * k / 8.0
		draw_line(c + Vector2(cos(a), sin(a)) * r * 0.8, c + Vector2(cos(a), sin(a)) * r * 1.3, col, r * 0.42)
	draw_circle(c, r, col)
	draw_circle(c, r * 0.42, Color(0.1, 0.07, 0.16))


func _text(pos: Vector2, s: String, fs: int, col: Color, width: float) -> void:
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, width, fs, maxi(int(4 * u), 2), Color(0.02, 0.02, 0.07, col.a * 0.7))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, width, fs, col)


func _wrap(s: String, fs: int, width: float) -> Array:
	var out: Array = []
	var line := ""
	for w in s.split(" "):
		var test := w if line == "" else line + " " + w
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and line != "":
			out.append(line)
			line = w
		else:
			line = test
	if line != "":
		out.append(line)
	return out
