class_name UIPatch
## Icon set B, "Embroidered Patch": every touch button is a rounded-square sew-on patch.
## Dark felt, a thick coloured border, running stitches just inside it, and an outline glyph.
## Meters (ultimate charge, cooldowns) follow the patch's own edge, starting at the top centre
## and going clockwise. Sizes are in screen pixels; `pt` is pixels per iPhone point.

const FELT := Color(0.141, 0.094, 0.204, 0.9)
const SHADE := Color(0.04, 0.024, 0.08, 0.62)
const CORNER := 0.62  # corner radius as a share of the half-size

static var _tex := {}
static var _meshes := {}


## The patch outline as one closed loop, starting at the top centre, clockwise.
static func loop(c: Vector2, r: float, inset := 0.0) -> PackedVector2Array:
	var h := r - inset
	var rad := maxf(r * CORNER - inset, 0.5)
	var x0 := c.x - h
	var x1 := c.x + h
	var y0 := c.y - h
	var y1 := c.y + h
	var pts := PackedVector2Array([Vector2(c.x, y0)])
	var corners := [[Vector2(x1 - rad, y0 + rad), -PI / 2], [Vector2(x1 - rad, y1 - rad), 0.0],
		[Vector2(x0 + rad, y1 - rad), PI / 2], [Vector2(x0 + rad, y0 + rad), PI]]
	var n := 8
	for k in corners:
		var cc: Vector2 = k[0]
		var a0: float = k[1]
		for i in n + 1:
			pts.append(cc + Vector2.from_angle(a0 + PI / 2 * i / n) * rad)
	return pts


## The stretch of a closed loop from share f0 to share f1 of the way round (0..1).
static func segment(pts: PackedVector2Array, f0: float, f1: float) -> PackedVector2Array:
	var closed := pts.duplicate()
	closed.append(pts[0])
	var lens := [0.0]
	for i in range(1, closed.size()):
		lens.append(lens[-1] + closed[i - 1].distance_to(closed[i]))
	var total: float = lens[-1]
	var d0 := clampf(f0, 0.0, 1.0) * total
	var d1 := clampf(f1, 0.0, 1.0) * total
	var out := PackedVector2Array()
	for i in range(1, closed.size()):
		var a: float = lens[i - 1]
		var b: float = lens[i]
		if b < d0 or a > d1 or b == a:
			continue
		var pa := closed[i - 1].lerp(closed[i], (maxf(d0, a) - a) / (b - a))
		var pb := closed[i - 1].lerp(closed[i], (minf(d1, b) - a) / (b - a))
		if out.is_empty() or not out[-1].is_equal_approx(pa):
			out.append(pa)
		out.append(pb)
	return out


## The patch itself: shadow, felt, coloured border, stitches. Made once per look as a single mesh: drawn stitch by
## stitch, the buttons alone were 300 draw calls, and all of it was worked out again every frame.
static func patch(ci: CanvasItem, c: Vector2, r: float, edge: Color, pt: float, fill := FELT) -> void:
	var size := maxf(roundf(r), 1.0)  # a pulsing button is the same mesh, stretched
	var key := [size, edge, fill, pt]
	var mesh: ArrayMesh = _meshes.get(key)
	if mesh == null:
		var s := Shape.new()
		var outer := loop(Vector2.ZERO, size)
		var shadow := PackedVector2Array()
		for p in outer:
			shadow.append(p + Vector2(0, 3.0 * pt))
		s.poly(shadow, Color(0.04, 0.02, 0.08, 0.4 * edge.a))
		s.poly(outer, Color(fill, fill.a * edge.a))
		var bw := 3.0 * pt
		var ring := loop(Vector2.ZERO, size, bw * 0.5)
		ring.append(ring[0])
		s.line(ring, edge, bw, true)
		_stitch_into(s, size, bw + 2.6 * pt, Color(edge.lightened(0.35), 0.8 * edge.a), pt)
		mesh = keep(key, s)
	ci.draw_mesh(mesh, null, Transform2D(0.0, Vector2.ONE * (r / size), 0.0, c))


## Running stitches round the inside of the patch.
static func _stitch_into(shape: Shape, r: float, inset: float, col: Color, pt: float) -> void:
	var st := loop(Vector2.ZERO, r, inset)
	var total := 0.0
	for i in st.size():
		total += st[i].distance_to(st[(i + 1) % st.size()])
	var dash := 3.0 * pt
	var gap := 2.4 * pt
	var count := maxi(int(total / (dash + gap)), 4)
	var step := 1.0 / count
	for i in count:
		var f0 := i * step
		var s := segment(st, f0, f0 + step * dash / (dash + gap))
		if s.size() >= 2:
			shape.line(s, col, maxf(1.0, 1.3 * pt))


## Remembers a finished shape. The store empties itself if sizes keep changing (somebody dragging a window about).
static func keep(key: Array, shape: Shape) -> ArrayMesh:
	if _meshes.size() > 400:
		_meshes.clear()
	var mesh := shape.mesh()
	_meshes[key] = mesh
	return mesh


## Flat shapes gathered into one list of triangles, in the order they're added, so they cost one draw call together.
class Shape extends RefCounted:
	const SOFT := 1.0  # a line's edges fade out over this many pixels
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()

	## A filled shape without dents (or with every corner in sight of the first).
	func poly(pts: PackedVector2Array, col: Color) -> void:
		var base := v.size()
		v.append_array(pts)
		for i in pts.size():
			c.append(col)
		for i in range(1, pts.size() - 1):
			ix.append(base)
			ix.append(base + i)
			ix.append(base + i + 1)

	func circle(at: Vector2, r: float, col: Color, sides := 14) -> void:
		var pts := PackedVector2Array()
		for i in sides:
			pts.append(at + Vector2.from_angle(TAU * i / sides) * r)
		poly(pts, col)

	## A line with soft edges through the points.
	func line(pts: PackedVector2Array, col: Color, w: float, closed := false) -> void:
		var base := v.size()
		var n := pts.size()
		var clear := Color(col, 0.0)
		var h := w * 0.5
		for i in n:
			var into := pts[i] - pts[i - 1] if i > 0 else (pts[0] - pts[n - 2] if closed else pts[1] - pts[0])
			var out := pts[i + 1] - pts[i] if i < n - 1 else (pts[1] - pts[0] if closed else pts[n - 1] - pts[n - 2])
			var side := (into.normalized() + out.normalized()).normalized().orthogonal()
			for k in [h + SOFT, h, -h, -h - SOFT]:
				v.append(pts[i] + side * k)
			c.append(clear)
			c.append(col)
			c.append(col)
			c.append(clear)
			if i > 0:
				var q := base + i * 4
				for k in 3:
					for t in [q - 4 + k, q - 3 + k, q + 1 + k, q - 4 + k, q + 1 + k, q + k]:
						ix.append(t)

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	## Draws it straight away, for shapes that are different every frame.
	func draw(ci: CanvasItem) -> void:
		if not ix.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), ix, v, c)


## Shade the part of the patch from share f to the end (what is not charged / not cooled yet).
static func shade_from(ci: CanvasItem, c: Vector2, r: float, f: float, col := SHADE) -> void:
	if f >= 1.0:
		return
	var outer := loop(c, r)
	var fan := PackedVector2Array([c])
	fan.append_array(segment(outer, clampf(f, 0.0, 1.0), 1.0))
	if fan.size() >= 3:
		ci.draw_colored_polygon(fan, col)


## A meter drawn along the patch's border, from the top centre clockwise to share f.
static func edge_meter(ci: CanvasItem, c: Vector2, r: float, f: float, col: Color, pt: float) -> void:
	if f <= 0.0:
		return
	var bw := 3.2 * pt
	var s := segment(loop(c, r, bw * 0.5), 0.0, f)
	if s.size() >= 2:
		ci.draw_polyline(s, col, bw, true)


## An outline glyph from ui/icons, tinted.
static func glyph(ci: CanvasItem, name: String, c: Vector2, size: float, col: Color) -> bool:
	if not _tex.has(name):
		var path := "res://ui/icons/%s.svg" % name
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	var t: Texture2D = _tex[name]
	if t == null:
		return false
	ci.draw_texture_rect(t, Rect2(c - Vector2(size, size) * 0.5, Vector2(size, size)), false, col)
	return true
