extends Control
## The minimap: a round map under the MENU button that turns with the camera. Underneath is a
## live top-down view of the level, with everything higher than your head sliced off, so you
## see the rooms you're in, not the roof. It's redrawn a few times a second.
## On top: the route to where you're going (a dashed line that walks round the walls and through
## the doors, route_finder.gd, with an arrow on the rim where it leaves the map), soldiers (with their view cones while they haven't seen you), your squad,
## friendly soldiers, and every interactable (bright diamond = ready, hollow = locked).
## The level says where you're going with minimap_goal(); otherwise it's the nearest job your
## toy can do.

const RANGE := 38.0  # metres from the centre to the rim
const CUT := 2.8  # slice everything this far above your feet off the map
const PAD := 6.0  # extra metres rendered round the edge, so the picture still fills the circle between redraws
const MAP_LAYER := 20  # Label3Ds go on this render layer, which the map camera skips
const ENEMY := Color(1.0, 0.32, 0.28)
const WARY := Color(1.0, 0.75, 0.25)
const ALLY := Color(0.45, 0.88, 0.55)
const ROUTE := Color(1.0, 0.86, 0.4)

var hud
var view: SubViewport
var cam: Camera3D
var cam_at := Vector3.ZERO  # where the map camera was for the picture now showing
var shot_at := Vector3.ZERO  # where it is for the picture being drawn now
var redraw_t := 0.0
var live := false  # false: no picture (headless, phones), just the markers on a plain disc
var tex_px := 256
var rf := preload("res://scripts/route_finder.gd").new()
var rf_root: Node = null
var rf_wait := 0.0  # let the level finish building (and make its decorations solid) first
var path := PackedVector3Array()
var path_t := 0.0
var path_goal = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	live = DisplayServer.get_name() != "headless" and not FX.lite and OS.get_environment("SOFO_NOMAPVIEW") != "1"
	if live:
		_make_view()


func _make_view() -> void:
	view = SubViewport.new()
	view.size = Vector2i(tex_px, tex_px)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED  # no lights or shadows: cheap, and flat colours read well
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 0
	view.transparent_bg = false
	add_child(view)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = (RANGE + PAD) * 2.0
	cam.near = 0.05
	cam.far = 120.0
	cam.cull_mask = 0xFFFFF & ~(1 << (MAP_LAYER - 1))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.045, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	cam.environment = env
	view.add_child(cam)
	cam.current = true
	# floating labels (job markers, names, "!") would be blobs of text on the map
	get_tree().node_added.connect(_hide_label)
	for n in get_tree().root.find_children("*", "Label3D", true, false):
		_hide_label(n)


func _hide_label(n: Node) -> void:
	if n is Label3D:
		(n as Label3D).layers = 1 << (MAP_LAYER - 1)


## Where the map sits on screen: right under the MENU button.
func disc() -> Dictionary:
	var pk: float = hud.pk
	var mr: Rect2 = hud._menu_rect()
	var r := 36.0 * pk  # 72 pt across, its right edge in line with MENU's
	var c := Vector2(mr.end.x - r, mr.end.y + 8.0 * pk + r)
	return {"c": c, "r": r}


func shown() -> bool:
	if hud == null or hud.main == null or hud.main.player == null:
		return false
	if hud.cinema or hud.menu_open or hud.mode != "action":
		return false
	if hud.codex and hud.codex.visible:
		return false
	var sz := get_viewport_rect().size
	return sz.x >= sz.y


func _process(delta: float) -> void:
	visible = shown()
	_route_tick(delta)
	if live:
		if not visible:
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		else:
			redraw_t -= delta
			if redraw_t <= 0.0:
				redraw_t = 0.2
				cam_at = shot_at  # the picture asked for last time is the one showing now
				var p: Vector3 = hud.main.player.global_position
				shot_at = Vector3(p.x, p.y + CUT, p.z)
				# north up; the disc turns it to match the camera when drawing
				cam.global_transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), shot_at)
				view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if visible:
		queue_redraw()


## Keeps the route fresh: the level's boxes are gathered a slice a frame, then the way is found
## again every 0.8 s, or at once when the goal moves.
func _route_tick(delta: float) -> void:
	var main = hud.main if hud else null
	var root: Node = main.mission if main and main.mission is Node else null
	if root != rf_root:
		rf_root = root
		rf_wait = 3.0
		path = PackedVector3Array()
		rf.ready = false
		rf.boxes.clear()
	if root == null or main.player == null:
		return
	if rf_wait > 0.0:
		rf_wait -= delta
		if rf_wait <= 0.0:
			rf.start(root)
		return
	if not rf.ready:
		rf.step()
		return
	if not visible:
		return
	var g = _goal(main.mission, main.player)
	path_t -= delta
	var moved: bool = g != path_goal and (g == null or path_goal == null or (g as Vector3).distance_to(path_goal) > 1.0)
	if g == null:
		path = PackedVector3Array()
		path_goal = null
	elif moved or path_t <= 0.0:
		path_t = 0.8
		path_goal = g
		path = rf.route(main.player.global_position, g)


## World point -> screen, for a map centred on `at` turned to the camera's yaw.
func _to_screen(w: Vector3, at: Vector3, yaw: float, c: Vector2, k: float) -> Vector2:
	var dx := w.x - at.x
	var dz := w.z - at.z
	var s := sin(yaw)
	var co := cos(yaw)
	return c + Vector2(co * dx - s * dz, s * dx + co * dz) * k


func _draw() -> void:
	if hud == null or hud.main == null or hud.main.player == null:
		return  # the first frame can draw before any toy is in (the battle, the maps)
	var d := disc()
	var c: Vector2 = d["c"]
	var r: float = d["r"]
	var u: float = hud.u
	var main = hud.main
	var p = main.player
	var at: Vector3 = p.global_position
	var yaw: float = main.camera_rig.yaw if main.camera_rig else 0.0
	var k := r / RANGE
	draw_circle(c, r, Color(0.05, 0.045, 0.09, 0.82))
	# the picture: a round polygon whose corners look up where they fall on the last top-down shot
	if live and cam_at != Vector3.ZERO:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var span := (RANGE + PAD) * 2.0
		for i in 48:
			var q := c + Vector2.from_angle(TAU * i / 48.0) * r
			var v := (q - c).rotated(-yaw) / k  # metres east / south of you
			pts.append(q)
			uvs.append(Vector2((at.x + v.x - cam_at.x) / span + 0.5, (at.z + v.y - cam_at.z) / span + 0.5))
		draw_colored_polygon(pts, Color(1, 1, 1, 0.8), uvs, view.get_texture())
		draw_circle(c, r, Color(0.04, 0.03, 0.08, 0.25))  # dim it a little so the markers pop
	var ink := UIPatch.Shape.new()  # walls and markers, all in one draw call
	if not live and rf.ready:
		_draw_walls(ink, at, yaw, c, r, k)
	var mission = main.mission
	# interactables
	if mission and "spots" in mission:
		var one_map: bool = mission.get("one_map") == true
		for s in mission.spots:
			if s["finished"] or s["floor"] == "-":
				continue
			if not one_map and s["floor"] != mission.cur_floor:
				continue
			var lbl = s.get("label")
			if lbl != null and is_instance_valid(lbl) and not lbl.visible and (s["pos"] - at).length() > 60.0:
				continue
			var sp := _to_screen(s["pos"], at, yaw, c, k)
			if sp.distance_to(c) > r - 4.0 * u:
				continue
			var ready: bool = s["ready"].call()
			var mine: bool = s["who"] == "" or s["who"] == p.kit_id
			var col: Color = s["col"] if ready else Color(0.62, 0.62, 0.72)
			var dz := (5.5 if mine and ready else 4.2) * u
			var pts := PackedVector2Array([sp + Vector2(0, -dz), sp + Vector2(dz, 0), sp + Vector2(0, dz), sp + Vector2(-dz, 0), sp + Vector2(0, -dz)])
			if ready:
				draw_colored_polygon(pts, Color(col, 1.0 if mine else 0.55))
				draw_polyline(pts, Color(0.05, 0.04, 0.1, 0.9), 1.2 * u)
			else:
				draw_polyline(pts, Color(col, 0.75), 1.4 * u)
	# soldiers
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var ep: Vector3 = e.global_position
		var sp := _to_screen(ep, at, yaw, c, k)
		if sp.distance_to(c) > r - 3.0 * u:
			continue
		var a := 1.0 if absf(ep.y - at.y) < 3.5 else 0.35  # another floor
		var fy: float = e.face_yaw
		var fwd := Vector2(-sin(fy), -cos(fy)).rotated(yaw)
		var col := ENEMY
		if e.unaware:
			col = WARY if e.suspicion > 0.25 else Color(0.9, 0.4, 0.38)
			# what they can see
			var reach: float = e.view_range * k
			var half := acos(clampf(e.view_cos, -1.0, 1.0))
			var cone := PackedVector2Array([sp])
			for i in 7:
				var t := -half + 2.0 * half * i / 6.0
				cone.append(sp + fwd.rotated(t) * reach)
			ink.poly(cone, Color(WARY if e.suspicion > 0.25 else Color(1, 1, 1), 0.13 * a))
		var size := 3.2 * u
		if e.hp_floor > 0.0 or e.size > 1.3:
			size = 5.5 * u
		elif e.rank >= 2:
			size = 4.0 * u
		ink.circle(sp, size + 1.2 * u, Color(0.05, 0.03, 0.06, 0.8 * a))
		ink.circle(sp, size, Color(col, a))
		ink.line(PackedVector2Array([sp, sp + fwd * (size + 3.0 * u)]), Color(col, a), 1.5 * u)
		if e.marked:
			var halo := PackedVector2Array()
			for i in 13:
				halo.append(sp + Vector2.from_angle(TAU * i / 12.0) * (size + 3.0 * u))
			ink.line(halo, Color(1, 1, 1, 0.6 * a), 1.0 * u, true)
	# friendly soldiers
	for f in main.allies:
		if not is_instance_valid(f):
			continue
		var sp := _to_screen(f.global_position, at, yaw, c, k)
		if sp.distance_to(c) < r - 3.0 * u:
			ink.circle(sp, 2.6 * u, Color(ALLY, 0.85))
	# the squad
	for t in main.toys:
		if t == p or not is_instance_valid(t) or not t.is_inside_tree():
			continue
		var sp := _to_screen(t.global_position, at, yaw, c, k)
		if sp.distance_to(c) > r - 4.0 * u:
			continue
		if t.is_down():
			ink.line(PackedVector2Array([sp - Vector2(3, 3) * u, sp + Vector2(3, 3) * u]), Color(0.8, 0.8, 0.85), 1.6 * u)
			ink.line(PackedVector2Array([sp - Vector2(3, -3) * u, sp + Vector2(3, -3) * u]), Color(0.8, 0.8, 0.85), 1.6 * u)
		else:
			ink.circle(sp, 4.4 * u, Color(1, 1, 1, 0.9))
			ink.circle(sp, 3.2 * u, hud._el_color_of(t))
	ink.draw(self)
	# the route
	var g = _goal(mission, p)
	var dist_txt := ""
	if g != null:
		var gw: Vector3 = g
		var pts: Array[Vector2] = []
		if path.size() >= 2 and path_goal != null and (path_goal as Vector3).distance_to(gw) < 1.5:
			pts.append(c)  # from you, wherever you've got to since
			for i in range(1, path.size()):
				pts.append(_to_screen(path[i], at, yaw, c, k))
		else:
			pts = [c, _to_screen(gw, at, yaw, c, k)]
		_draw_route(pts, c, r, u, _to_screen(gw, at, yaw, c, k))
		var flat := 0.0
		if pts.size() > 2:
			var prev := Vector2(at.x, at.z)
			for i in range(1, path.size()):
				var q := Vector2(path[i].x, path[i].z)
				flat += prev.distance_to(q)
				prev = q
		else:
			flat = Vector2(gw.x - at.x, gw.z - at.z).length()
		dist_txt = "%d m" % int(flat)
		var dy := gw.y - at.y
		if dy > 3.0:
			dist_txt += "  ▲ up"
		elif dy < -3.0:
			dist_txt += "  ▼ down"
	# you, in the middle, pointing where you face
	var pf := Vector2(-sin(p.face_yaw), -cos(p.face_yaw)).rotated(yaw)
	var ps := pf.orthogonal()
	var arrow := PackedVector2Array([c + pf * 8.0 * u, c - pf * 5.0 * u + ps * 5.5 * u, c - pf * 2.5 * u, c - pf * 5.0 * u - ps * 5.5 * u])
	draw_colored_polygon(arrow, Color(1, 1, 1))
	draw_polyline(arrow + PackedVector2Array([arrow[0]]), Color(0.05, 0.04, 0.1), 1.2 * u)
	# rim, north tick
	draw_arc(c, r - 1.0 * u, 0, TAU, 48, Color(1.0, 0.93, 0.8, 0.55), 2.0 * u)
	var n := c + Vector2(0, -1).rotated(yaw) * (r - 9.0 * u)
	_text(n + Vector2(0, 4.5 * u), "N", int(11 * u), Color(1, 1, 1, 0.75))
	if dist_txt != "":
		var fs := int(12 * u)
		var w: float = hud.font.get_string_size(dist_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16 * u
		var lr := Rect2(Vector2(c.x - w * 0.5, c.y + r + 5 * u), Vector2(w, 19 * u))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.09, 0.19, 0.9)
		sb.set_corner_radius_all(int(lr.size.y * 0.5))
		draw_style_box(sb, lr)
		_text(lr.get_center() + Vector2(0, fs * 0.36), dist_txt, fs, ROUTE)


## The dashed way along the route's corners (screen points, the first is you). Where it leaves
## the disc, an arrow on the rim; if the goal is on the map, a star on it.
func _draw_route(pts: Array[Vector2], c: Vector2, r: float, u: float, goal_s: Vector2) -> void:
	var rim := r - 9.0 * u
	var dash := 5.0 * u
	var gap := dash * 0.9
	var on := true
	var left := dash
	var ink := UIPatch.Shape.new()
	var skip := 9.0 * u  # start clear of your own arrow
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg := b - a
		var n := seg.length()
		if n < 0.01:
			continue
		var dir := seg / n
		var t := 0.0
		var leaving := false
		# where this leg crosses the rim, if it does
		if (b - c).length() > rim:
			var f := a - c
			var bq := f.dot(dir)
			var cq := f.length_squared() - rim * rim
			var disc_q := bq * bq - cq
			n = maxf(-bq + sqrt(maxf(disc_q, 0.0)), 0.0) if disc_q >= 0.0 else 0.0
			leaving = true
		while t < n:
			var step := minf(left, n - t)
			if on and t + step > skip:
				ink.line(PackedVector2Array([a + dir * maxf(t, skip), a + dir * (t + step)]), Color(ROUTE, 0.95), 2.4 * u)
			t += step
			left -= step
			if left <= 0.001:
				on = not on
				left = dash if on else gap
		skip = 0.0
		if i > 0 and not leaving:
			ink.circle(a, 1.8 * u, Color(ROUTE, 0.9))  # a corner: turn here
		if leaving:
			var tip := c + (a + dir * n - c).normalized() * (r - 3.0 * u)
			var od := (tip - c).normalized()
			var side := od.orthogonal()
			ink.poly(PackedVector2Array([tip, tip - od * 9.0 * u + side * 5.5 * u, tip - od * 9.0 * u - side * 5.5 * u]), ROUTE)
			ink.draw(self)
			return
	ink.draw(self)
	if goal_s.distance_to(c) < rim:
		_star(goal_s, 6.5 * u, ROUTE)


## Phones get no top-down picture: draw the walls and big furniture round you instead, the
## same solid boxes the route walks round, so the way through the doors makes sense.
func _draw_walls(ink: UIPatch.Shape, at: Vector3, yaw: float, c: Vector2, r: float, k: float) -> void:
	var reach := RANGE * 1.42
	var col := Color(0.78, 0.74, 0.86, 0.42)
	var circle := PackedVector2Array()
	for i in 32:
		circle.append(c + Vector2.from_angle(TAU * i / 32.0) * (r - 1.0))
	for b in rf.near(Rect2(at.x - reach, at.z - reach, reach * 2.0, reach * 2.0), true):
		if not rf.blocks(b, at.y):
			continue
		var q := PackedVector2Array([
			_to_screen(Vector3(b.position.x, 0, b.position.z), at, yaw, c, k),
			_to_screen(Vector3(b.end.x, 0, b.position.z), at, yaw, c, k),
			_to_screen(Vector3(b.end.x, 0, b.end.z), at, yaw, c, k),
			_to_screen(Vector3(b.position.x, 0, b.end.z), at, yaw, c, k)])
		var outside := 0
		for v in q:
			if v.distance_to(c) > r - 1.0:
				outside += 1
		if outside == 0:
			ink.poly(q, col)
		else:
			for part in Geometry2D.intersect_polygons(q, circle):  # cut off at the rim
				if part.size() >= 3:
					ink.poly(part, col)


## Centred text (the HUD's own helpers draw on the HUD, not here).
func _text(mid: Vector2, s: String, fs: int, col: Color) -> void:
	var w: float = hud.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(hud.font, mid - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(3 * hud.u), Color(0.03, 0.02, 0.06, 0.9))
	draw_string(hud.font, mid - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _star(at: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(at + Vector2(cos(a), sin(a)) * (rad if i % 2 == 0 else rad * 0.45))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.05, 0.04, 0.1), 1.2)


## Where you're going: the level's own answer, else the nearest job your toy can do now.
func _goal(mission, p) -> Variant:
	if mission == null:
		return null
	if mission.has_method("minimap_goal"):
		var g = mission.minimap_goal()
		if g != null:
			return g
	if not "spots" in mission:
		return null
	var best = null
	var best_d := INF
	var one_map: bool = mission.get("one_map") == true
	for s in mission.spots:
		if s["finished"] or s["floor"] == "-":
			continue
		if not one_map and s["floor"] != mission.cur_floor:
			continue
		if s["who"] != "" and s["who"] != p.kit_id:
			continue
		if not s["ready"].call():
			continue
		var dd: float = (s["pos"] - p.global_position).length()
		if dd < best_d:
			best_d = dd
			best = s["pos"]
	return best
