class_name PhotoMode
extends Control
## Photo mode (MENU > OPTIONS > Take a photo, or P). The world stops; you fly a camera round your
## toys, pose them, pick the light, a look and a frame, and keep the picture. Nothing here
## changes the game: everybody goes back where they stood when you close it.

const Scans := preload("res://scripts/scans.gd")
const GOLD := Color(1.0, 0.82, 0.4)
const PANEL := Color(0.13, 0.1, 0.2, 0.86)
const TEXT := Color(1.0, 0.96, 0.88)

## [name, left arm, right arm, how the body leans, lift, ears]
const POSES := [
	["As they were"],
	["Hooray", Vector3(0.25, 0, -2.45), Vector3(0.25, 0, 2.45), Vector3(0.08, 0, 0), 0.0, 0.7],
	["Wave", Vector3(0, 0, -0.35), Vector3(0.35, 0, 2.3), Vector3(0, 0, 0.12), 0.0, 0.3],
	["Hero", Vector3(0.35, 0, -0.95), Vector3(0.35, 0, 0.95), Vector3(0.14, 0.2, 0), 0.0, 0.1],
	["Star jump", Vector3(0.1, 0, -2.0), Vector3(0.1, 0, 2.0), Vector3.ZERO, 0.55, -0.4],
	["Flying", Vector3(0.2, 0, -2.8), Vector3(0.2, 0, 2.8), Vector3(-1.15, 0, 0), 0.8, 1.2],
	["Shy", Vector3(1.4, 0, 0.9), Vector3(1.4, 0, -0.9), Vector3(-0.08, 0, 0.16), 0.0, -0.3],
	["En garde", Vector3(0.4, 0, -1.2), Vector3(1.6, 0, 0.1), Vector3(-0.12, 0.4, 0), 0.0, 0.5],
	["Nap time", Vector3(0.2, 0, -0.9), Vector3(0.2, 0, 0.9), Vector3(1.45, 0, 0), -0.1, -0.6],
]
const LOOKS := ["Plain", "Storybook", "Golden", "Moonlight", "Old film", "Dream"]
const FRAMES := ["No frame", "Postcard", "Gold", "Film"]
const TIMES := [["Now", -1.0], ["Dawn", 0.27], ["Midday", 0.5], ["Sunset", 0.74], ["Night", 0.0]]

const SKIES := [["Now", ""], ["Clear", "fine"], ["Cloudy", "grey"], ["Rain", "rain"], ["Rainbow", "bow"]]

const LOOK_SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform int look = 0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec2 q = SCREEN_UV - 0.5;
	float edge = smoothstep(0.35, 0.8, length(q));
	if (look == 1) { // storybook: flatter colours on warm paper
		c = mix(vec3(g), c, 1.25);
		c = mix(c, floor(c * 7.0 + 0.5) / 7.0, 0.55);
		c = mix(c * vec3(1.04, 1.0, 0.92), vec3(0.98, 0.94, 0.84), edge * 0.75);
	} else if (look == 2) {
		c = mix(vec3(g), c, 1.15) * vec3(1.14, 1.02, 0.82) + vec3(0.03, 0.015, 0.0);
		c *= 1.0 - edge * 0.35;
	} else if (look == 3) {
		c = mix(vec3(g), c, 0.45) * vec3(0.62, 0.78, 1.2);
		c *= 1.0 - edge * 0.5;
	} else if (look == 4) {
		c = vec3(g) * vec3(1.08, 0.97, 0.8);
		c = (c - 0.5) * 1.15 + 0.5;
		c += (fract(sin(dot(floor(SCREEN_UV * 420.0), vec2(12.9898, 78.233))) * 43758.5) - 0.5) * 0.07;
		c *= 1.0 - edge * 0.65;
	} else if (look == 5) { // everything bright glows a little
		vec3 b = vec3(0.0);
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 0.5236;
			b += texture(screen, SCREEN_UV + vec2(cos(a), sin(a)) * vec2(0.008, 0.015) * (1.0 + float(i % 3))).rgb;
		}
		c = mix(c, 1.0 - (1.0 - c) * (1.0 - b / 12.0 * 0.6), 0.75) * vec3(1.03, 0.98, 1.04);
	}
	COLOR = vec4(c, 1.0);
}
"""

var main
var is_open := false
var items := []
var cam: Camera3D
var glass: ColorRect
var u := 1.0
var font: Font

var yaw := 0.0
var pitch := 0.15
var dist := 2.6
var lift := 0.0
var who := 0
var pose := 0
var look := 0
var frame := 0
var time_i := 0
var sky_i := 0
var squad := false
var said := ""
var said_t := 0.0
var flash := 0.0
var hide_ui := false
var saved_path := ""

var _paused := false
var _stood := []  # where everyone stood: [toy, transform, yaw]
var _tags := []
var _clock := 0.0
var _fingers := {}
var _mouse := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	glass = ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.show_behind_parent = true  # under the frame and the buttons, over the world
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = LOOK_SHADER
	glass.material = mat
	glass.visible = false
	add_child(glass)
	visible = false


## Not in the middle of a cutscene, a duel or a fall: there has to be somebody to photograph.
func can_open() -> bool:
	return not is_open and main.player != null and main.player.is_visible_in_tree() and not main.player.is_down() and main.camera_rig != null \
		and main.camera_rig.cam.current


func open() -> void:
	if not can_open():
		return
	is_open = true
	visible = true
	_paused = get_tree().paused
	get_tree().paused = true
	main.hud.visible = false
	main.gear_wheel.visible = false
	_tags.clear()
	for l in main.find_children("*", "Label3D", true, false):
		if (l as Label3D).visible:
			l.visible = false
			_tags.append(l)
	_stood.clear()
	for t in main.toys:
		_stood.append([t, t.global_transform, t.model.rotation, t.pivot.transform, t.arms.map(func(a): return a.rotation), t.ears.map(func(e): return e.rotation)])
	who = maxi(main.toys.find(main.player), 0)
	pose = 0
	squad = false
	frame = 0
	time_i = 0
	sky_i = 0
	dist = 2.6
	lift = 0.0
	pitch = 0.12
	yaw = _facing(main.player)
	if _day():
		_clock = _day().clock
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.05
	cam.far = main.camera_rig.cam.far
	main.add_child(cam)
	cam.make_current()
	_set_look(0)
	_say("Drag to look round · pinch or scroll to zoom")
	_aim()
	SFX.play("ui_open", -4.0)


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	glass.visible = false
	_fingers.clear()
	_mouse = false
	_put_back()
	if _sky() and sky_i != 0:
		_sky().pretend("")
	if _day() and time_i != 0:
		_day().clock = _clock
		_day().apply()
	for l in _tags:
		if is_instance_valid(l):
			l.visible = true
	_tags.clear()
	if cam:
		cam.queue_free()
		cam = null
	main.camera_rig.cam.make_current()
	main.hud.visible = true
	main.gear_wheel.visible = true
	get_tree().paused = _paused
	SFX.play("ui_back", -4.0)


func _put_back() -> void:
	for s in _stood:
		var t = s[0]
		if not is_instance_valid(t):
			continue
		t.global_transform = s[1]
		t.model.rotation = s[2]
		t.pivot.transform = s[3]
		for i in t.arms.size():
			t.arms[i].rotation = s[4][i]
		for i in t.ears.size():
			t.ears[i].rotation = s[5][i]


func _day():
	return main.mission.get("day") if main.get("mission") else null


## The weather, where there is any (free roam).
func _sky():
	return main.mission.get("sky") if main.get("mission") else null


## The direction the camera should stand in, to see this toy's face.
func _facing(t) -> float:
	var f: Vector3 = -t.model.global_transform.basis.z
	return atan2(f.x, f.z)


func _subject():
	return main.toys[clampi(who, 0, main.toys.size() - 1)]


func _strike() -> void:
	_put_back()
	var a = _subject()
	if squad:
		# the others line up either side, facing the same way, wherever there's floor to stand on
		var side: Vector3 = a.model.global_transform.basis.x.normalized()
		var k := 0
		for t in main.toys:
			if t == a or t.is_down():
				continue
			var s := (1.0 if k % 2 == 0 else -1.0) * (1.12 + 1.0 * (k / 2))
			k += 1
			for way in [s, -s, s * 1.8, -s * 1.8]:
				var p: Vector3 = a.global_position + side * way - a.model.global_transform.basis.z.normalized() * -0.12
				if Scans.clear_at(a, p) and _free_of(p, t):
					t.global_position = p
					break
			t.model.rotation.y = a.model.rotation.y
	if pose > 0:
		var q: Array = POSES[pose]
		for t in main.toys:
			if t.is_down() or (t != a and not squad):
				continue
			t.pivot.rotation = q[3]
			t.pivot.position.y = t.hip + float(q[4])
			t.arms[0].rotation = q[1]
			t.arms[1].rotation = q[2]
			for e in t.ears:
				e.rotation.x = q[5]


func _free_of(p: Vector3, me) -> bool:
	for t in main.toys:
		if t != me and t.global_position.distance_to(p) < 0.6:
			return false
	return true


func _set_look(i: int) -> void:
	look = i
	glass.visible = is_open and look > 0
	(glass.material as ShaderMaterial).set_shader_parameter("look", look)


func _say(s: String) -> void:
	said = s
	said_t = 3.0


func act(a: String) -> void:
	match a:
		"close":
			close()
			return
		"snap":
			snap()
			return
		"who":
			who = (who + 1) % main.toys.size()
			yaw = _facing(_subject())
			_strike()
			_say(_subject().display_name())
		"pose":
			pose = (pose + 1) % POSES.size()
			_strike()
			_say(POSES[pose][0])
		"squad":
			squad = not squad
			_strike()
			dist = maxf(dist, 3.6) if squad else 2.6
			_say("Everybody in!" if squad else "Just %s" % _subject().display_name())
		"look":
			_set_look((look + 1) % LOOKS.size())
			_say(LOOKS[look])
		"frame":
			frame = (frame + 1) % FRAMES.size()
			_say(FRAMES[frame])
		"time":
			time_i = (time_i + 1) % TIMES.size()
			_day().clock = _clock if time_i == 0 else float(TIMES[time_i][1])
			_day().apply()
			_say(TIMES[time_i][0])
		"sky":
			sky_i = (sky_i + 1) % SKIES.size()
			_sky().pretend(SKIES[sky_i][1])
			_say(SKIES[sky_i][0])
	SFX.play("ui_tap", -4.0)


## Take it: one frame without the buttons, then save that.
func snap() -> void:
	if hide_ui:
		return
	hide_ui = true
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_keep(get_viewport().get_texture().get_image())
	hide_ui = false
	flash = 1.0
	Badges.did("photo")
	SFX.play("ui_open", 0.0)
	queue_redraw()


func _keep(img: Image) -> void:
	var now := Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")
	var file := "SOFOSTAP %s.png" % now
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), file, "image/png")
		_say("Saved to your downloads")
		return
	var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var dir := (pics + "/SOFOSTAP") if pics != "" else OS.get_user_data_dir() + "/photos"
	if OS.get_environment("SOFO_PHOTOTEST") != "":
		dir = OS.get_environment("SOFO_PHOTOTEST")
	DirAccess.make_dir_recursive_absolute(dir)
	saved_path = dir + "/" + file
	if img.save_png(saved_path) == OK:
		_say("Saved in Pictures, SOFOSTAP" if pics != "" else "Saved")
	else:
		saved_path = ""
		_say("That one didn't save, sorry")


func _aim() -> void:
	var t = _subject()
	var at: Vector3 = t.global_position + Vector3(0, 0.62 + lift, 0)
	if pose > 0:
		at.y += maxf(float(POSES[pose][4]), 0.0) * 0.8
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var d := dist
	var q := PhysicsRayQueryParameters3D.create(at, at + dir * (dist + 0.3), 1)
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		d = maxf(at.distance_to(hit["position"]) - 0.3, 0.5)
	cam.global_position = at + dir * d
	cam.look_at(at)


func _turn(rel: Vector2) -> void:
	yaw -= rel.x * 0.006
	pitch = clampf(pitch + rel.y * 0.004, -0.2, 1.3)


func _zoom(k: float) -> void:
	dist = clampf(dist * k, 0.9, 9.0)


func _process(delta: float) -> void:
	if not is_open:
		return
	if size != get_viewport_rect().size:
		size = get_viewport_rect().size
	said_t = maxf(said_t - delta, 0.0)
	flash = maxf(flash - delta * 3.0, 0.0)
	_aim()
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not is_open:
		return
	get_viewport().set_input_as_handled()
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE, KEY_P, KEY_M:
				act("close")
			KEY_SPACE, KEY_ENTER:
				act("snap")
			KEY_TAB:
				act("who")
			KEY_1:
				act("pose")
			KEY_2:
				act("squad")
			KEY_3:
				act("look")
			KEY_4:
				act("frame")
			KEY_5:
				if _day():
					act("time")
	elif e is InputEventScreenTouch:
		if e.pressed:
			if not _press(e.position):
				_fingers[e.index] = e.position
		else:
			_fingers.erase(e.index)
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		var old: Vector2 = _fingers[e.index]
		if _fingers.size() == 1:
			_turn(e.position - old)
		else:
			for k in _fingers:
				if k != e.index:  # two fingers: closer together or further apart, up or down
					var o: Vector2 = _fingers[k]
					_zoom(clampf(old.distance_to(o) / maxf(e.position.distance_to(o), 1.0), 0.8, 1.25))
					lift = clampf(lift + (e.position.y - old.y) * 0.0015, -0.4, 1.2)
					break
		_fingers[e.index] = e.position
	elif e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				_mouse = e.pressed and not (e.button_index == MOUSE_BUTTON_LEFT and _press(e.position))
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(0.92)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(1.09)
	elif e is InputEventMouseMotion and _mouse:
		_turn(e.relative)


func _press(p: Vector2) -> bool:
	if hide_ui:
		return true
	for it in items:
		if (it["rect"] as Rect2).has_point(p):
			act(it["act"])
			return true
	return false


func _round(r: Rect2, col: Color, radius: float, border := Color.TRANSPARENT, bw := 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius * u))
	sb.border_color = border
	sb.set_border_width_all(int(ceilf(bw * u)))
	draw_style_box(sb, r)


func _draw() -> void:
	items.clear()
	if not is_open:
		return
	u = clampf(minf(size.x / 1280.0, size.y / 720.0), 0.5, 2.5)
	_draw_frame()
	if hide_ui:
		return
	var buttons := [["who", "Who", _subject().display_name()], ["pose", "Pose", POSES[pose][0]], ["squad", "Squad", "Everybody" if squad else "Just one"], ["look", "Look", LOOKS[look]], ["frame", "Frame", FRAMES[frame]]]
	if _day() and not _day().indoors:
		buttons.append(["time", "Time", TIMES[time_i][0]])
		if _sky():
			buttons.append(["sky", "Weather", SKIES[sky_i][0]])
	var bw := 138.0 * u
	var bh := 78.0 * u
	var gap := 10.0 * u
	var x := size.x * 0.5 - (buttons.size() * (bw + gap) - gap) * 0.5 - 40 * u
	var y := size.y - bh - 26 * u
	for b in buttons:
		var r := Rect2(Vector2(x, y), Vector2(bw, bh))
		_round(r, PANEL, 18.0, Color(1.0, 0.93, 0.8, 0.35), 2.0)
		draw_string(font, r.position + Vector2(0, 30 * u), b[1], HORIZONTAL_ALIGNMENT_CENTER, bw, int(15 * u), GOLD)
		draw_string(font, r.position + Vector2(6 * u, 58 * u), b[2], HORIZONTAL_ALIGNMENT_CENTER, bw - 12 * u, int(19 * u), TEXT)
		items.append({"rect": r.grow(gap * 0.4), "act": b[0]})
		x += bw + gap
	# the shutter, under the right thumb
	var c := Vector2(size.x - 110 * u, size.y * 0.5)
	draw_circle(c, 56 * u, Color(0.1, 0.07, 0.16, 0.7))
	draw_arc(c, 53 * u, 0, TAU, 48, Color.WHITE, 5 * u, true)
	draw_circle(c, 42 * u, GOLD)
	items.append({"rect": Rect2(c - Vector2.ONE * 62 * u, Vector2.ONE * 124 * u), "act": "snap"})
	var k := Vector2(size.x - 110 * u, 66 * u)
	draw_circle(k, 36 * u, Color(0.86, 0.34, 0.42))
	Icons.draw(self, "close", k, 15 * u, Color.WHITE)
	items.append({"rect": Rect2(k - Vector2.ONE * 40 * u, Vector2.ONE * 80 * u), "act": "close"})
	if said_t > 0.0:
		var w := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * u)).x + 52 * u
		var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, 34 * u), Vector2(w, 50 * u))
		_round(r, Color(PANEL, 0.86 * minf(said_t, 1.0)), 25.0)
		draw_string(font, r.position + Vector2(0, 33 * u), said, HORIZONTAL_ALIGNMENT_CENTER, w, int(22 * u), Color(TEXT, minf(said_t, 1.0)))
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.85))


func _draw_frame() -> void:
	var s := size
	match frame:
		1:  # a postcard: cream edges, the names of who's in it
			var m := 26.0 * u
			var foot := 92.0 * u
			var cream := Color(0.98, 0.95, 0.88)
			for r in [Rect2(0, 0, s.x, m), Rect2(0, s.y - foot, s.x, foot), Rect2(0, 0, m, s.y), Rect2(s.x - m, 0, m, s.y)]:
				draw_rect(r, cream)
			if hide_ui:
				var names: String = ", ".join(main.toys.map(func(t): return t.display_name())) if squad else _subject().display_name()
				draw_string(font, Vector2(m + 18 * u, s.y - 34 * u), names, HORIZONTAL_ALIGNMENT_LEFT, s.x * 0.6, int(30 * u), Color(0.3, 0.2, 0.28))
				draw_string(font, Vector2(s.x * 0.6, s.y - 34 * u), "Greetings from " + place_name(), HORIZONTAL_ALIGNMENT_RIGHT, s.x * 0.4 - m - 18 * u, int(22 * u), Color(0.62, 0.45, 0.3))
		2:  # a gold frame with a button in each corner
			var g := 16.0 * u
			draw_rect(Rect2(Vector2.ONE * g, s - Vector2.ONE * g * 2), GOLD.darkened(0.15), false, 9 * u)
			draw_rect(Rect2(Vector2.ONE * g * 1.9, s - Vector2.ONE * g * 3.8), GOLD.lightened(0.3), false, 2.5 * u)
			for c in [Vector2(g, g), Vector2(s.x - g, g), Vector2(g, s.y - g), Vector2(s.x - g, s.y - g)]:
				var b: Vector2 = c + (s * 0.5 - c).sign() * 8 * u
				draw_circle(b, 21 * u, GOLD.darkened(0.3))
				draw_circle(b, 18 * u, GOLD)
				for k in 4:
					draw_circle(b + Vector2(6, 0).rotated(k * PI * 0.5 + PI * 0.25) * u, 2.6 * u, GOLD.darkened(0.6))
		3:  # wide black bars, like the cinema
			var h := s.y * 0.11
			draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
			draw_rect(Rect2(0, s.y - h, s.x, h), Color.BLACK)


func place_name() -> String:
	return {"mission": "Minnashore", "minnashore": "Minnashore", "chapter2": "Quincer", "chapter3": "Balaria", "chapter4": "Glenwood", "chapter5": "the Powder Ball",
		"chapter6": "Glenwood", "chapter7": "Orlov Forest", "shore": "Seh'b Shore", "battle": "Glenwood Fields", "glenwood": "Glenwood", "quincer": "Quincer", "balaria": "Balaria", "orlov": "Orlov Forest"}.get(main.level, "the Kingdom of Moonlit")
