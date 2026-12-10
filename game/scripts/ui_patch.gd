class_name UIPatch
## Icon set B, "Embroidered Patch": every touch button is a rounded-square sew-on patch.
## Dark felt, a thick coloured border, running stitches just inside it, and an outline glyph.
## Meters (ultimate charge, cooldowns) follow the patch's own edge, starting at the top centre
## and going clockwise. Sizes are in screen pixels; `pt` is pixels per iPhone point.

const FELT := Color(0.141, 0.094, 0.204, 0.9)
const SHADE := Color(0.04, 0.024, 0.08, 0.62)
const CORNER := 0.62  # corner radius as a share of the half-size

static var _tex := {}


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


## The patch itself: shadow, felt, coloured border, stitches.
static func patch(ci: CanvasItem, c: Vector2, r: float, edge: Color, pt: float, fill := FELT) -> void:
	var outer := loop(c, r)
	var shadow := PackedVector2Array()
	for p in outer:
		shadow.append(p + Vector2(0, 3.0 * pt))
	ci.draw_colored_polygon(shadow, Color(0.04, 0.02, 0.08, 0.4 * edge.a))
	ci.draw_colored_polygon(outer, Color(fill, fill.a * edge.a))
	var bw := 3.0 * pt
	var ring := loop(c, r, bw * 0.5)
	ring.append(ring[0])
	ci.draw_polyline(ring, edge, bw, true)
	stitches(ci, c, r, bw + 2.6 * pt, Color(edge.lightened(0.35), 0.8 * edge.a), pt)


## Running stitches round the inside of the patch.
static func stitches(ci: CanvasItem, c: Vector2, r: float, inset: float, col: Color, pt: float) -> void:
	var st := loop(c, r, inset)
	var closed := st.duplicate()
	closed.append(st[0])
	var total := 0.0
	for i in range(1, closed.size()):
		total += closed[i - 1].distance_to(closed[i])
	var dash := 3.0 * pt
	var gap := 2.4 * pt
	var count := maxi(int(total / (dash + gap)), 4)
	var step := 1.0 / count
	for i in count:
		var f0 := i * step
		var s := segment(st, f0, f0 + step * dash / (dash + gap))
		if s.size() >= 2:
			ci.draw_polyline(s, col, maxf(1.0, 1.3 * pt), true)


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
