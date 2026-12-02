extends RefCounted
## Detail for the world map (design/world-map-detail-brief.md): felt terrain patches,
## contour mountains, thread rivers, stitched roads, and one "kit" per kingdom that shows
## its character. Everything is merged into the map's Acc meshes:
##   a  = props (always shown)     g  = glow (always shown)
##   t  = terrain (always shown)   d  = detail (only when zoomed in)   dg = detail glow
## Moving bits (smoke, bubbles, ships) are built as tiny shader meshes so nothing is
## animated on the CPU.

const W := preload("res://scripts/world_data.gd")
const MD := preload("res://scripts/moonlit_data.gd")
const GROUND := 0.6

var m  # the world map
var rng := RandomNumberGenerator.new()
var avoid := {}  # id -> [[x, y, r], ...] keep-clear circles (pads, landmarks)
var risers := {}  # id -> {kind -> Array of [Vector3 centre, radius, Color, phase]}
var palace_at := Vector2(130.8, 99.0)


func _init(map) -> void:
	m = map


# ---------- shape helpers ----------

func blob(c: Vector2, r: float, seed_k := 0) -> PackedVector2Array:
	var br := RandomNumberGenerator.new()
	br.seed = hash(Vector3(c.x, c.y, seed_k))
	var p := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		p.append(c + Vector2(cos(a), sin(a)) * r * br.randf_range(0.75, 1.22))
	return _smooth(p)


func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		out.append(a.lerp(b, 0.25))
		out.append(a.lerp(b, 0.75))
	return out


## Positive-area copy (what _inset and the stitches expect).
func _pos(p: PackedVector2Array) -> PackedVector2Array:
	if m._area(p) < 0.0:
		var q := p.duplicate()
		q.reverse()
		return q
	return p


var _insets := {}
func land_in(id: String, margin := 0.5) -> Array:
	var key := "%s/%s" % [id, margin]
	if not _insets.has(key):
		var out := []
		for poly in m.shapes[id]:
			for q in Geometry2D.offset_polygon(poly, -margin):
				var qq := _pos(q)
				if absf(m._area(qq)) > 0.3 and not Geometry2D.triangulate_polygon(qq).is_empty():
					out.append(qq)
		_insets[key] = out
	return _insets[key]


## The parts of a blob that sit on a kingdom's land.
func clip_to(id: String, shape: PackedVector2Array, margin := 0.5) -> Array:
	var out := []
	for land in land_in(id, margin):
		for q in Geometry2D.intersect_polygons(shape, land):
			if absf(m._area(q)) > 0.15:
				out.append(_pos(q))
	return out


func inside(id: String, p: Vector2, margin := 0.5) -> bool:
	for land in land_in(id, margin):
		if Geometry2D.is_point_in_polygon(p, land):
			return true
	return false


func clear(id: String, p: Vector2, r := 0.0) -> bool:
	for a in avoid.get(id, []):
		if p.distance_to(Vector2(a[0], a[1])) < a[2] + r:
			return false
	return true


func keep_clear(id: String, x: float, y: float, r: float) -> void:
	if not avoid.has(id):
		avoid[id] = []
	avoid[id].append([x, y, r])


## Jittered spots on a kingdom's land, away from keep-clear circles.
func scatter(id: String, spacing: float, max_n: int, margin := 0.8, within: Array = []) -> Array:
	var out := []
	for land in land_in(id, margin):
		var r := Rect2(land[0], Vector2.ZERO)
		for q in land:
			r = r.expand(q)
		if not within.is_empty():
			var wr := Rect2(within[0][0], Vector2.ZERO)
			for w in within:
				for q in w:
					wr = wr.expand(q)
			r = r.intersection(wr)
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				continue
		var y := r.position.y + spacing * 0.5
		while y < r.end.y:
			var x := r.position.x + spacing * 0.5
			while x < r.end.x:
				var s := Vector2(x, y) + Vector2(rng.randf_range(-0.38, 0.38), rng.randf_range(-0.38, 0.38)) * spacing
				var ok := Geometry2D.is_point_in_polygon(s, land) and clear(id, s, 0.3)
				if ok and not within.is_empty():
					ok = false
					for w in within:
						if Geometry2D.is_point_in_polygon(s, w):
							ok = true
							break
				if ok:
					out.append(s)
				x += spacing
			y += spacing
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out.slice(0, max_n)


# ---------- drawing helpers ----------

## A thin raised felt layer with a little side wall.
func flat(acc, poly: PackedVector2Array, y: float, col: Color, side := 0.07) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():
		return
	for i in range(0, tris.size(), 3):
		acc.tri(m._w(poly[tris[i]], y), m._w(poly[tris[i + 1]], y), m._w(poly[tris[i + 2]], y), col, Vector3.UP)
	var n := poly.size()
	var sc := col.darkened(0.3)
	for i in n:
		var j := (i + 1) % n
		var o: Vector2 = m._out_normal(poly[i], poly[j])
		acc.quad(m._w(poly[i], y - side), m._w(poly[j], y - side), m._w(poly[j], y), m._w(poly[i], y), sc, Vector3(o.x, 0.3, o.y))


## Running stitch, any colour and size.
func stitch(acc, ring: PackedVector2Array, y: float, inset: float, col: Color, dash := 0.32, gap := 0.3, wid := 0.04) -> void:
	var r: PackedVector2Array = m._inset(ring, inset) if inset > 0.0 else ring
	var n := r.size()
	var carry := 0.0
	for i in n:
		var a := r[i]
		var b := r[(i + 1) % n]
		var seg := a.distance_to(b)
		if seg < 0.001:
			continue
		var dir := (b - a) / seg
		var side := Vector2(-dir.y, dir.x) * wid
		var t := carry
		while t < seg:
			var p0 := a + dir * t
			var p1 := a + dir * minf(t + dash, seg)
			acc.quad(m._w(p0 - side, y), m._w(p1 - side, y), m._w(p1 + side, y), m._w(p0 + side, y), col, Vector3.UP)
			t += dash + gap
		carry = t - seg


## A patch: a blob of felt clipped to the land, with a stitched edge.
var fine  # where seams, furrows and rivets go: the zoom-in layer
func patch(id: String, t, c: Vector2, r: float, col: Color, y := GROUND + 0.05, seam := true) -> Array:
	var parts := clip_to(id, blob(c, r), 0.45)
	for p in parts:
		flat(t, p, y, col)
		if seam and r > 1.2:
			stitch(fine if fine else t, p, y + 0.008, 0.16, Color(1, 0.96, 0.85, 1).lerp(col, 0.35))
	return parts


## Stacked felt contours, like a topographic model. Mountains get a white cap.
func contours(id: String, t, c: Vector2, r: float, layers: int, base: Color, snow := false) -> void:
	var shape := blob(c, r, 7)
	for i in layers:
		var k := 1.0 - float(i) / float(layers) * 0.78
		var ring := PackedVector2Array()
		for q in shape:
			ring.append(c + (q - c) * k + Vector2(0.12, -0.1) * i)
		var col := base.darkened(-0.06 * i) if not snow else base.lerp(Color("#8A8E84"), float(i) / layers)
		if snow and i == layers - 1:
			col = Color("#F4F6F8")
		var y := GROUND + 0.06 + 0.24 * (i + 1)
		for p in clip_to(id, ring, 0.35):
			flat(t, p, y, col, 0.24 + 0.06)
	keep_clear(id, c.x, c.y, r * 0.8)


## A smooth ribbon along a polyline (rivers).
func ribbon(acc, pts: Array, w: float, y: float, col: Color) -> void:
	var p := PackedVector2Array(pts)
	for pass_i in 2:
		var q := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			q.append(p[i].lerp(p[i + 1], 0.25))
			q.append(p[i].lerp(p[i + 1], 0.75))
		q.append(p[p.size() - 1])
		p = q
	for i in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x) * w * 0.5
		acc.quad(m._w(a - side - dir * 0.05, y), m._w(b - side + dir * 0.05, y), m._w(b + side + dir * 0.05, y), m._w(a + side - dir * 0.05, y), col, Vector3.UP)


## Dashes along a polyline (roads, rails).
func dashes(acc, pts: Array, y: float, col: Color, dash := 0.5, gap := 0.3, wid := 0.06) -> void:
	var carry := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg := a.distance_to(b)
		var dir := (b - a) / maxf(seg, 0.001)
		var side := Vector2(-dir.y, dir.x) * wid
		var t := carry
		while t < seg:
			var p0 := a + dir * t
			var p1 := a + dir * minf(t + dash, seg)
			acc.quad(m._w(p0 - side, y), m._w(p1 - side, y), m._w(p1 + side, y), m._w(p0 + side, y), col, Vector3.UP)
			t += dash + gap
		carry = t - seg


## A thin bar between two map points at height y (cords, bridges, pipes).
func bar(acc, a: Vector2, b: Vector2, y: float, thick: float, col: Color, y2 := -1.0) -> void:
	if y2 < 0.0:
		y2 = y
	var pa: Vector3 = m._w(a, y)
	var pb: Vector3 = m._w(b, y2)
	var mid := (pa + pb) * 0.5
	var ln := pa.distance_to(pb)
	var bm := BoxMesh.new()
	bm.size = Vector3(thick, thick, ln)
	var xf := Transform3D(Basis.looking_at(pb - pa, Vector3.UP if absf((pb - pa).normalized().y) < 0.95 else Vector3.RIGHT), mid)
	acc.prim(bm, xf, col)


## One sail or blade: a thin box turned around the hub (map x, y, height hy), facing south.
func blade(acc, x: float, y: float, hy: float, ang: float, ln: float, wid: float, col: Color) -> void:
	var b := Basis(Vector3.BACK, ang)
	var bm := BoxMesh.new()
	bm.size = Vector3(ln, wid, 0.03)
	acc.prim(bm, Transform3D(b, m._w(Vector2(x, y), hy) + b * Vector3(ln * 0.5, 0, 0)), col)


func house(acc, x: float, y: float, s: float, wall: Color, roof: Color, rot := 0.0) -> void:
	m._box(acc, Vector3(0.8 * s, 0.55 * s, 0.65 * s), x, y, GROUND, wall, rot)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.58 * s
	cm.height = 0.42 * s
	cm.radial_segments = 4
	cm.rings = 0
	acc.prim(cm, Transform3D(Basis(Vector3.UP, rot + PI * 0.25).scaled(Vector3(1.0, 1.0, 0.82)), m._w(Vector2(x, y), GROUND + 0.55 * s + 0.21 * s)), roof)


## A cluster of houses around a centre, only where there's land.
func town(id: String, acc, c: Vector2, n: int, s: float, walls: Array, roofs: Array, radius := 1.5) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 6:
		tries += 1
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, radius) * (1.0 if placed > 0 else 0.0)
		if not inside(id, p, 0.4) or not clear(id, p, 0.2):
			continue
		house(acc, p.x, p.y, s * rng.randf_range(0.85, 1.1), walls[rng.randi() % walls.size()], roofs[rng.randi() % roofs.size()], rng.randf_range(-0.4, 0.4))
		placed += 1
	keep_clear(id, c.x, c.y, radius * 0.7)


func tree(acc, x: float, y: float, s: float, col := Color(0.18, 0.45, 0.24)) -> void:
	m._cyl(acc, 0.05 * s, 0.07 * s, 0.3 * s, x, y, GROUND, Color(0.35, 0.22, 0.12), 4)
	m._cyl(acc, 0.0, 0.38 * s, 0.9 * s, x, y, GROUND + 0.2 * s, col, 5)


func round_tree(acc, x: float, y: float, s: float, col := Color(0.2, 0.55, 0.3)) -> void:
	m._cyl(acc, 0.05 * s, 0.07 * s, 0.4 * s, x, y, GROUND, Color(0.4, 0.26, 0.14), 4)
	m._ball(acc, 0.36 * s, x, y, GROUND + 0.6 * s, col, 0.9)


func flag(acc, x: float, y: float, h: float, col: Color) -> void:
	m._cyl(acc, 0.025, 0.025, h, x, y, GROUND, Color(0.3, 0.28, 0.26), 4)
	m._box(acc, Vector3(0.45, 0.28, 0.025), x + 0.22, y, GROUND + h - 0.3, col)


func chimney(id: String, a, x: float, y: float, h: float, r: float, col: Color, puff: float, base := GROUND) -> void:
	m._cyl(a, r * 0.8, r, h, x, y, base, col, 6)
	m._cyl(a, r * 0.85, r * 0.85, 0.12, x, y, base + h - 0.3, Color(0.85, 0.85, 0.82), 6)
	smoke(id, Vector3(x, base + h + puff * 0.6, y), puff)


func smoke(id: String, at: Vector3, size: float, col := Color(0.8, 0.8, 0.82), kind := "smoke") -> void:
	if not risers.has(id):
		risers[id] = {}
	if not risers[id].has(kind):
		risers[id][kind] = []
	var p0 := rng.randf()
	for i in 3:
		risers[id][kind].append([at, size, col, fmod(p0 + i / 3.0, 1.0)])


## Big industrial shed with a saw-tooth roof (a row of little triangular prisms).
func shed(a, x: float, y: float, w: float, dep: float, h: float, wall: Color, roof: Color, rot := 0.0) -> void:
	m._box(a, Vector3(w, h, dep), x, y, GROUND, wall, rot)
	var teeth := maxi(2, int(w / 0.7))
	var r := w / teeth * 0.58
	for i in teeth:
		var ox := -w * 0.5 + (i + 0.5) * w / teeth
		var off := Vector2(cos(rot), -sin(rot)) * ox
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = dep
		cm.radial_segments = 3
		cm.rings = 0
		var b := Basis(Vector3.UP, rot) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI / 6.0)
		a.prim(cm, Transform3D(b, m._w(Vector2(x + off.x, y + off.y), GROUND + h)), roof)


## Half-round corrugated hut lying on the ground.
func quonset(a, x: float, y: float, ln: float, r: float, col: Color, rot := 0.0) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = ln
	cm.radial_segments = 8
	cm.rings = 0
	var b := Basis(Vector3.UP, rot) * Basis(Vector3.BACK, PI * 0.5)
	a.prim(cm, Transform3D(b, m._w(Vector2(x, y), GROUND - 0.02)), col)


func tank(a, x: float, y: float, r: float, h: float, col: Color) -> void:
	m._cyl(a, r, r, h, x, y, GROUND, col, 8)
	m._cyl(a, 0.0, r * 1.02, r * 0.35, x, y, GROUND + h, col.darkened(0.15), 8)


func hourglass(a, g, hx: float, hy: float, s: float, base := GROUND) -> void:
	var gold := Color(0.95, 0.75, 0.3)
	m._cyl(a, 0.7 * s, 0.7 * s, 0.12 * s, hx, hy, base, gold, 10)
	m._cyl(a, 0.7 * s, 0.7 * s, 0.12 * s, hx, hy, base + 2.0 * s, gold, 10)
	for k in 3:
		var ang := TAU * k / 3.0
		m._cyl(a, 0.04 * s, 0.04 * s, 1.9 * s, hx + cos(ang) * 0.6 * s, hy + sin(ang) * 0.6 * s, base + 0.1 * s, gold, 4)
	m._cyl(g, 0.05 * s, 0.55 * s, 0.95 * s, hx, hy, base + 0.12 * s, Color(0.35, 1.0, 0.45), 10)
	m._cyl(g, 0.55 * s, 0.05 * s, 0.95 * s, hx, hy, base + 1.05 * s, Color(0.3, 0.85, 0.4), 10)
	for k in 5:
		var ang := TAU * k / 5.0 + 0.3
		m._ball(g, 0.05 * s, hx + cos(ang) * 0.25 * s, hy + sin(ang) * 0.25 * s, base + 0.4 * s + k * 0.08 * s, Color(1.0, 0.85, 0.3))


## A guarded powder bank: walled yard, two towers, a small hourglass.
func bank(id: String, a, g, x: float, y: float, s := 0.45) -> void:
	var wall := Color(0.32, 0.3, 0.3)
	var half := 1.3
	for e in [[0, -half, 2.6, 0.2], [0, half, 2.6, 0.2], [-half, 0, 0.2, 2.6], [half, 0, 0.2, 2.6]]:
		m._box(a, Vector3(e[2], 0.45, e[3]), x + e[0], y + e[1], GROUND, wall)
	for t in [[-half, -half], [half, half]]:
		m._cyl(a, 0.22, 0.25, 1.1, x + t[0], y + t[1], GROUND, wall.darkened(0.1), 6)
		m._cyl(a, 0.0, 0.32, 0.35, x + t[0], y + t[1], GROUND + 1.1, Color(0.6, 0.15, 0.12), 6)
	hourglass(a, g, x, y, s)
	keep_clear(id, x, y, 1.9)


# ---------- the terrain for one kingdom ----------

func terrain(id: String, t, d = null) -> void:
	fine = d
	rng.seed = hash(id + "terrain")
	for e in W.TERRAIN.get(id, []):
		var c := Vector2(e[0], e[1])
		var r: float = e[2]
		var kind: String = e[3]
		match kind:
			"mountain":
				contours(id, t, c, r, 5, W.TERRAIN_COLS["mountain"], true)
			"hill":
				contours(id, t, c, r, 3, (m.D.KINGDOMS[id]["col"] as Color).darkened(0.15))
			"lake":
				for p in patch(id, t, c, r, W.TERRAIN_COLS["lake"], GROUND + 0.04, false):
					stitch(fine if fine else t, p, GROUND + 0.05, 0.08, Color("#2F6F9A"), 0.25, 0.2, 0.05)
			"farm", "farm2":
				for p in patch(id, t, c, r, W.TERRAIN_COLS[kind]):
					_furrows(fine if fine else t, p, GROUND + 0.058, (W.TERRAIN_COLS[kind] as Color).darkened(0.18))
			"snow":
				for p in patch(id, t, c, r, W.TERRAIN_COLS["snow"], GROUND + 0.05):
					pass
			"metal":
				for p in patch(id, t, c, r, W.TERRAIN_COLS["metal"]):
					_rivets(fine if fine else t, p)
			_:
				patch(id, t, c, r, W.TERRAIN_COLS[kind])
	for rv in W.RIVERS:
		var pts: Array = rv[1]
		if inside(id, pts[0], 0.0):
			var col: Color = Color("#7C8A5A") if rv[0] == "murky" else W.TERRAIN_COLS["lake"]
			ribbon(t, pts, 0.26, GROUND + 0.075, col.darkened(0.25))
			ribbon(t, pts, 0.16, GROUND + 0.08, col)
	for rd in W.ROADS:
		if inside(id, rd[0], 0.0):
			var part := []
			for q in rd:
				part.append(q)
			dashes(fine if fine else t, part, GROUND + 0.085, Color(0.93, 0.87, 0.72), 0.38, 0.3, 0.045)


func _furrows(t, poly: PackedVector2Array, y: float, col: Color) -> void:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	var x := r.position.x + 0.35
	while x < r.end.x:
		var yy := r.position.y
		while yy < r.end.y:
			var p0 := Vector2(x, yy)
			var p1 := Vector2(x + 0.18, yy + 0.4)
			if Geometry2D.is_point_in_polygon(p0, poly) and Geometry2D.is_point_in_polygon(p1, poly):
				var side := Vector2(0.035, 0)
				t.quad(m._w(p0 - side, y), m._w(p1 - side, y), m._w(p1 + side, y), m._w(p0 + side, y), col, Vector3.UP)
			yy += 0.62
		x += 0.55


func _rivets(t, poly: PackedVector2Array) -> void:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	var x := r.position.x + 0.4
	while x < r.end.x:
		var y := r.position.y + 0.4
		while y < r.end.y:
			if Geometry2D.is_point_in_polygon(Vector2(x, y), poly):
				m._box(t, Vector3(0.09, 0.05, 0.09), x, y, GROUND + 0.05, Color("#C9CED6"))
			y += 0.8
		x += 0.8


# ---------- coasts: beach rims and rocks ----------

const RIMS := {"tonkinese": "#B9B4A6", "royalist": "#D9C79C", "factories": "#8C877E", "wilden": "#B9B4A6", "warzen": "#8C8378",
	"parasol": "#F3D6D8", "opal": "#CFEDEA", "mackard": "#B8BCC6", "cliggard": "#F0DFA8", "quincer": "#E6D3A3",
	"tinselnee": "#8E939C", "moonlit": "#E6D3A3", "hawthorne": "#6E6273"}


## A wider, lower felt slab under each land: the beach. Returns nothing; draws into t.
func rim(id: String, t, poly: PackedVector2Array) -> void:
	if not RIMS.has(id):
		return
	for out in Geometry2D.offset_polygon(poly, 0.45):
		var q := _pos(out)
		if absf(m._area(q)) > 1.0 and not Geometry2D.triangulate_polygon(q).is_empty():
			m._extrude(t, q, GROUND - 0.32, Color(RIMS[id]), -0.4)


func rocks(id: String, a, poly: PackedVector2Array) -> void:
	var p := _pos(poly)
	if absf(m._area(p)) < 15.0:
		return  # tiny islets are rock enough
	var n := clampi(int(p.size() / 6), 3, 8)
	for i in n:
		var k := rng.randi() % p.size()
		var o: Vector2 = m._out_normal(p[k], p[(k + 1) % p.size()])
		var q: Vector2 = p[k] + o * rng.randf_range(0.9, 1.7)
		var near_land := false
		for id2 in m.shapes:
			for poly2 in m.shapes[id2]:
				if Geometry2D.is_point_in_polygon(q, poly2):
					near_land = true
		if near_land:
			continue
		var r := rng.randf_range(0.18, 0.36)
		m._ball(a, r, q.x, q.y, 0.05, Color(0.5, 0.5, 0.5).darkened(rng.randf() * 0.2), 0.55)
		if rng.randf() < 0.5:
			m._ball(a, r * 0.6, q.x + r, q.y + r * 0.5, 0.05, Color(0.56, 0.55, 0.52), 0.5)


# ---------- the kits ----------

func kit(id: String, a, g, t, d, dg) -> void:
	rng.seed = hash(id + "kit")
	for p in W.PADS.get(id, []):
		keep_clear(id, p.x, p.y, 1.0 if id in ["moonlit", "hawthorne", "quincer", "tinselnee", "wilden", "strattle"] else 1.6)
	match id:
		"tonkinese": _tonkinese(a, g, d, dg)
		"royalist": _royalist(a, g, d, dg)
		"factories": _factories(a, g, d, dg)
		"wilden": _wilden(a, g, d)
		"warzen": _warzen(a, g, d)
		"parasol": _parasol(a, g, t, d)
		"opal": _opal(a, g, d, dg)
		"mackard": _mackard(a, g, d, dg)
		"cliggard": _cliggard(a, g, d, dg)
		"quincer": _quincer(a, d)
		"tinselnee": _tinselnee(a, g, d, dg)
		"strattle": _strattle(a, g, d)
		"balaria": _balaria(a, g, d)
		"moonlit": _moonlit(a, g, t, d, dg)
		"hawthorne": _hawthorne(a, g, d)


## Settlements and trees that fill the rest of the land once zoomed in.
func _fill(id: String, d, towns: int, walls: Array, roofs: Array, s := 0.7, trees := 0, tree_col := Color(0.18, 0.45, 0.24)) -> void:
	for c in scatter(id, 4.5, towns, 1.2):
		town(id, d, c, rng.randi_range(4, 8), s, walls, roofs, 1.6)
	var forests := []
	for e in W.TERRAIN.get(id, []):
		if e[3] in ["forest", "jungle"]:
			forests.append_array(clip_to(id, blob(Vector2(e[0], e[1]), e[2]), 0.6))
	if not forests.is_empty():
		for s2 in scatter(id, 0.85, 400, 0.5, forests):
			tree(d, s2.x, s2.y, rng.randf_range(0.45, 0.7), tree_col.darkened(rng.randf() * 0.15))
	for s2 in scatter(id, 2.6, trees, 0.8):
		round_tree(d, s2.x, s2.y, rng.randf_range(0.45, 0.65))


func _tonkinese(a, g, d, dg) -> void:
	for b in [[110, 27.5], [146, 41.5], [153.5, 37.5]]:
		bank("tonkinese", a, g, b[0], b[1])
	# watchtowers on the south coast, looking at Moonlit
	for w in [[136.5, 48.6], [147.5, 44.6], [131, 51.6]]:
		m._cyl(a, 0.2, 0.26, 1.5, w[0], w[1], GROUND, Color(0.42, 0.36, 0.3), 6)
		m._box(a, Vector3(0.62, 0.12, 0.62), w[0], w[1], GROUND + 1.5, Color(0.3, 0.26, 0.22))
		m._cyl(a, 0.0, 0.45, 0.4, w[0], w[1], GROUND + 1.62, Color(0.25, 0.4, 0.22), 4)
		keep_clear("tonkinese", w[0], w[1], 0.8)
	_fill("tonkinese", d, 8, [Color("#C9BFA8"), Color("#B8AE98")], [Color("#5A5F66"), Color("#4C6A4A")], 0.7, 25)


func _royalist(a, g, d, dg) -> void:
	# the ruined palace where SOFOSTAP blew up the Tonkinese king (Gabriel's X)
	var stone := Color(0.62, 0.57, 0.48)
	var cx := 77.0
	var cy := 45.5
	var s := 0.8
	for w in [[-2.0, -1.6, 1.6, 0.9], [0.9, -1.6, 1.4, 1.5], [-2.4, 0.0, 0.25, 2.0, true], [2.4, -0.5, 0.25, 1.1, true], [-1.0, 1.6, 1.8, 0.6], [1.5, 1.6, 1.2, 1.3]]:
		var vertical: bool = w.size() > 4
		var size := (Vector3(0.25, w[3], w[2]) if vertical else Vector3(w[2], w[3], 0.25)) * s
		m._box(a, size, cx + w[0] * s, cy + w[1] * s, GROUND, stone)
	m._cyl(a, 0.55 * s, 0.6 * s, 1.7 * s, cx + 1.9 * s, cy - 1.3 * s, GROUND, stone, 8)
	m._cyl(a, 0.45 * s, 0.45 * s, 2.6 * s, cx - 0.6 * s, cy + 0.2 * s, GROUND + 0.45 * s, stone.darkened(0.15), 8, Vector2(0.0, 1.45))
	for b in [[0.0, 0.0, 2.4, 0.45], [0.3, -0.3, 3.1, 0.6], [0.8, -0.5, 3.9, 0.8]]:
		m._ball(a, b[3] * s, cx + (1.9 + b[0]) * s, cy + (-1.3 + b[1]) * s, GROUND + b[2] * s, Color(0.32, 0.32, 0.35))
	# rubble, and the crown's gold dropped in it
	for r in 9:
		m._box(d, Vector3(0.3, 0.18, 0.25) * rng.randf_range(0.7, 1.4), cx + rng.randf_range(-2.4, 2.4) * s, cy + rng.randf_range(-2, 2) * s, GROUND, stone.darkened(rng.randf() * 0.2), rng.randf() * PI)
	keep_clear("royalist", cx, cy, 2.8)
	# the loyalists' flags: gold on deep red
	for f in [[80.6, 44.3], [73.8, 46.8], [95.5, 51.0], [91.0, 47.5]]:
		flag(a, f[0], f[1], 1.5, Color(0.95, 0.75, 0.25))
	_fill("royalist", d, 5, [Color("#EFE2C4"), Color("#E3D2AE")], [Color("#8A2F2A"), Color("#6E2430")], 0.7, 10)


func _factories(a, g, d, dg) -> void:
	var wall := Color("#8E8A84")
	var roof := Color("#2F3136")
	var brick := Color("#A8462E")
	# the powder bank (green hourglass) behind a wall
	bank("factories", a, g, 118.5, 39.5, 0.8)
	# the big works: saw-tooth sheds, tall chimneys belching smoke
	var works := [[104.5, 43.5, 0.3], [109.5, 49.5, -0.2], [123, 44.5, 0.1], [112.5, 37.5, 0.0], [105, 52.5, 0.4]]
	for w in works:
		var x: float = w[0]
		var y: float = w[1]
		var r: float = w[2]
		shed(a, x, y, 2.6, 1.6, 0.75, wall, roof, r)
		shed(a, x + 0.6, y + 1.6, 1.8, 1.0, 0.6, brick, roof, r)
		for k in 3:
			var off := Vector2(cos(r), -sin(r)) * (k - 1) * 0.85
			chimney("factories", a, x + off.x, y - 1.2 + off.y, rng.randf_range(2.0, 2.9), 0.2, brick if k % 2 == 0 else Color("#6A6660"), 0.55)
		keep_clear("factories", x, y + 0.4, 2.4)
	# cooling towers
	for c in [[125.5, 39.5], [107.5, 36.5]]:
		m._cyl(a, 0.75, 1.0, 1.2, c[0], c[1], GROUND, Color("#B7B3AA"), 10)
		m._cyl(a, 0.85, 0.75, 1.0, c[0], c[1], GROUND + 1.2, Color("#C3BFB6"), 10)
		smoke("factories", Vector3(c[0], GROUND + 2.6, c[1]), 0.75, Color(0.9, 0.9, 0.92), "steam")
		keep_clear("factories", c[0], c[1], 1.4)
	# coal heaps and slag
	for h in [[116.5, 44.0, 0.8], [101.5, 47.5, 0.7], [127, 41.5, 0.6]]:
		m._cyl(a, 0.0, h[2], h[2] * 0.8, h[0], h[1], GROUND, Color(0.12, 0.12, 0.13), 7)
		keep_clear("factories", h[0], h[1], h[2] + 0.3)
	# a railway joining the works, with ore carts
	var rail := [Vector2(102, 45.5), Vector2(107.5, 47), Vector2(112, 45), Vector2(116, 42.5), Vector2(121.5, 42.5), Vector2(125.5, 43.5)]
	dashes(d, rail, GROUND + 0.09, Color(0.25, 0.22, 0.2), 0.12, 0.12, 0.2)
	for i in rail.size() - 1:
		var a2: Vector2 = rail[i]
		var b2: Vector2 = rail[i + 1]
		var side := (b2 - a2).normalized().orthogonal() * 0.11
		bar(d, a2 + side, b2 + side, GROUND + 0.1, 0.035, Color(0.55, 0.55, 0.58))
		bar(d, a2 - side, b2 - side, GROUND + 0.1, 0.035, Color(0.55, 0.55, 0.58))
	for cart in [[109.5, 46.3], [110.2, 46.0], [118.5, 42.5], [119.2, 42.5]]:
		m._box(d, Vector3(0.45, 0.25, 0.3), cart[0], cart[1], GROUND + 0.1, Color(0.4, 0.3, 0.22))
		m._ball(d, 0.14, cart[0], cart[1], GROUND + 0.38, Color(0.1, 0.1, 0.1), 0.6)
	# storage tanks
	for k in 4:
		tank(d, 113.5 + k * 0.85, 53.0, 0.36, 0.55, Color("#B8BDC2"))
	keep_clear("factories", 114.8, 53.0, 2.0)
	# conveyors on legs, from coal heap to the works
	bar(d, Vector2(116.5, 44.0), Vector2(113.5, 38.5), GROUND + 0.9, 0.12, Color(0.35, 0.33, 0.3), GROUND + 1.1)
	bar(d, Vector2(101.5, 47.5), Vector2(104.5, 44.5), GROUND + 0.8, 0.12, Color(0.35, 0.33, 0.3))
	# little industrial huts everywhere, many with a smoking stove pipe
	var huts := scatter("factories", 1.7, 46, 0.7)
	for i in huts.size():
		var p: Vector2 = huts[i]
		var rot := rng.randf_range(-0.5, 0.5)
		match i % 4:
			0:
				quonset(d, p.x, p.y, 0.9, 0.32, Color("#A3A7AC"), rot)
			1:
				shed(d, p.x, p.y, 0.9, 0.6, 0.42, Color("#7E7A72"), roof, rot)
			2:
				house(d, p.x, p.y, 0.55, brick, Color("#3E4046"), rot)
			3:
				m._box(d, Vector3(0.7, 0.45, 0.5), p.x, p.y, GROUND, Color("#8B6F52"), rot)
				m._box(d, Vector3(0.75, 0.05, 0.55), p.x, p.y, GROUND + 0.45, Color("#5F6066"), rot)
		if i % 3 == 0:
			m._cyl(d, 0.04, 0.05, 0.75, p.x + 0.2, p.y, GROUND, Color(0.25, 0.25, 0.27), 4)
			smoke("factories", Vector3(p.x + 0.2, GROUND + 0.95, p.y), 0.16, Color(0.55, 0.55, 0.57), "small")
		if i % 5 == 0:
			m._box(dg, Vector3(0.16, 0.12, 0.02), p.x, p.y + 0.33, GROUND + 0.18, Color(1.0, 0.8, 0.4))
	# workers' terraces
	for c in scatter("factories", 3.0, 3, 1.0):
		for k in 5:
			house(d, c.x + k * 0.55, c.y, 0.55, brick.darkened(0.08 * (k % 2)), Color("#3E4046"))


func _wilden(a, g, d) -> void:
	# an army camp around the fort: rows of tents, banners, cannons pointing south
	var canvas := [Color("#D9CBAA"), Color("#C8B88E")]
	for row in 3:
		for k in 4:
			var x := 116.8 + k * 0.85
			var y := 50.4 + row * 1.0
			if row == 2 and k > 1:
				continue
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.55
			cm.height = 0.7
			cm.radial_segments = 4
			cm.rings = 0
			d.prim(cm, Transform3D(Basis(Vector3.UP, PI * 0.25).scaled(Vector3(1.3, 1, 0.7)), m._w(Vector2(x, y), GROUND + 0.25)), canvas[(row + k) % 2])
	for k in 4:
		flag(a, 117.3 + k * 1.4, 49.5, 1.8, Color(0.85, 0.15, 0.12))
	for k in 3:
		var x := 118.8 + k * 1.2
		m._box(d, Vector3(0.3, 0.15, 0.45), x, 57.4, GROUND, Color(0.35, 0.25, 0.18))
		m._cyl(d, 0.07, 0.09, 0.7, x, 57.6, GROUND + 0.2, Color(0.15, 0.15, 0.17), 6, Vector2(1.3, 0.0))
	# a jetty with landing boats
	m._box(a, Vector3(0.5, 0.12, 2.4), 121.3, 60.6, 0.42, Color(0.5, 0.36, 0.24))
	for b in [[120.4, 61.4], [122.2, 61.0]]:
		m._box(a, Vector3(0.55, 0.22, 1.2), b[0], b[1], 0.0, Color(0.3, 0.32, 0.28))
	keep_clear("wilden", 120.5, 54.5, 2.2)
	_fill("wilden", d, 1, [Color("#C9BFA8")], [Color("#7A3A2A")], 0.6, 3)


func _warzen(a, g, d) -> void:
	for dk in [[76.0, 35.5], [82.0, 37.0], [86.0, 34.0], [73.5, 33.0], [80.5, 31.5], [87.5, 37.5], [69.5, 37.5]]:
		var big: bool = dk == [76.0, 35.5] or dk == [82.0, 37.0] or dk == [86.0, 34.0]
		var s := 1.0 if big else 0.6
		m._cyl(a, 0.1 * s, 0.7 * s, 2.2 * s, dk[0], dk[1], GROUND, Color(0.24, 0.21, 0.19), 4)
		m._box(a, Vector3(0.9, 0.25, 0.3) * s, dk[0], dk[1], GROUND + 2.1 * s, Color(0.6, 0.2, 0.15))
		keep_clear("warzen", dk[0], dk[1], 1.0 * s)
	# open-pit mines: rings stepping down into the dark
	for pit in [[79.5, 34.0, 1.6], [71.5, 41.0, 1.1]]:
		for i in 4:
			var r: float = pit[2] * (1.0 - i * 0.22)
			m._cyl(a, r, r, 0.04, pit[0], pit[1], GROUND + 0.03 + i * 0.012, Color(0.42, 0.3, 0.2).darkened(0.1 + i * 0.22), 14)
		keep_clear("warzen", pit[0], pit[1], pit[2] + 0.3)
	# black oil pools by the derricks
	for o in [[77.3, 37.0, 0.9], [83.4, 35.6, 0.7], [87.0, 32.4, 0.6], [74.5, 31.6, 0.5]]:
		for p in clip_to("warzen", blob(Vector2(o[0], o[1]), o[2]), 0.3):
			flat(a, p, GROUND + 0.07, Color(0.06, 0.06, 0.08), 0.03)
		keep_clear("warzen", o[0], o[1], o[2])
	# storage tanks and a pipeline running into the Royalist State
	for k in 3:
		tank(a, 84.3 + k * 0.8, 38.6, 0.33, 0.6, Color("#C9C2B2"))
	var pipe := [Vector2(86.5, 38.8), Vector2(89, 40.2), Vector2(92, 42.2), Vector2(95.5, 45.0)]
	for i in pipe.size() - 1:
		bar(a, pipe[i], pipe[i + 1], GROUND + 0.22, 0.14, Color(0.2, 0.2, 0.22))
		m._ball(a, 0.12, pipe[i + 1].x, pipe[i + 1].y, GROUND + 0.22, Color(0.75, 0.45, 0.15))
	# a harbour on the north coast with a tanker
	m._box(a, Vector3(2.4, 0.15, 0.5), 78.5, 29.2, 0.42, Color(0.5, 0.4, 0.3))
	m._box(a, Vector3(3.4, 0.45, 0.9), 78.5, 27.3, -0.05, Color(0.2, 0.22, 0.25))
	m._box(a, Vector3(0.7, 0.5, 0.8), 77.3, 27.3, 0.4, Color(0.95, 0.95, 0.95))
	for k in 3:
		m._cyl(a, 0.25, 0.25, 0.08, 78.4 + k * 0.6, 27.3, 0.4, Color(0.75, 0.3, 0.2), 8)
	for c in [[76.0, 35.5], [82.0, 37.0], [86.0, 34.0]]:
		smoke("warzen", Vector3(c[0], GROUND + 2.8, c[1]), 0.38, Color(0.3, 0.3, 0.32))
	_fill("warzen", d, 3, [Color("#8C7A66"), Color("#9C8A72")], [Color("#3E3A36")], 0.6, 0)


func _parasol(a, g, t, d) -> void:
	# patchwork quilt over the whole land
	var cols := [Color("#F2A7B8"), Color("#F6D27A"), Color("#A9D8C2"), Color("#C9B3E6"), Color("#F4C29A")]
	var x := 36.0
	var ix := 0
	while x < 58.0:
		var y := 30.0
		var iy := 0
		while y < 61.0:
			var sq := PackedVector2Array([Vector2(x, y), Vector2(x + 2.2, y), Vector2(x + 2.2, y + 2.2), Vector2(x, y + 2.2)])
			var col: Color = cols[(ix * 2 + iy * 3 + (ix * iy) % 2) % cols.size()]
			for p in clip_to("parasol", sq, 0.45):
				flat(t, _pos(p), GROUND + 0.04, col, 0.04)
				var cc := Vector2(x + 1.1, y + 1.1)
				if Geometry2D.is_point_in_polygon(cc, p):
					for dd in [Vector2(0.18, 0.18), Vector2(0.18, -0.18)]:
						var side: Vector2 = dd.orthogonal().normalized() * 0.03
						t.quad(m._w(cc - dd - side, GROUND + 0.045), m._w(cc + dd - side, GROUND + 0.045), m._w(cc + dd + side, GROUND + 0.045), m._w(cc - dd + side, GROUND + 0.045), Color(1, 1, 1, 1), Vector3.UP)
			y += 2.2
			iy += 1
		x += 2.2
		ix += 1
	var umb := [Color(1.0, 0.45, 0.65), Color(1.0, 0.85, 0.3), Color(0.3, 0.8, 0.8), Color(0.65, 0.45, 0.95), Color(0.98, 0.96, 0.92)]
	for s in [[46.0, 45.0], [48.0, 46.5], [44.5, 47.5], [47.0, 49.0], [49.5, 43.5], [44.0, 43.0], [45.5, 51.5], [42.5, 39.0]]:
		keep_clear("parasol", s[0], s[1], 0.7)
	# fabric bolts
	for b in [[51.5, 48.5, 0.3], [44.5, 55.5, -0.6], [40.5, 36.5, 1.1]]:
		m._cyl(a, 0.32, 0.32, 1.3, b[0], b[1], GROUND + 0.32, umb[int(b[0]) % 5], 10, Vector2(PI * 0.5, b[2]))
		m._cyl(a, 0.08, 0.08, 1.5, b[0], b[1], GROUND + 0.32, Color(0.6, 0.45, 0.3), 6, Vector2(PI * 0.5, b[2]))
		keep_clear("parasol", b[0], b[1], 1.0)
	# a windmill with cloth sails
	m._cyl(a, 0.3, 0.45, 1.6, 50.5, 40.0, GROUND, Color(0.95, 0.9, 0.85), 8)
	m._cyl(a, 0.0, 0.42, 0.45, 50.5, 40.0, GROUND + 1.6, Color(0.85, 0.45, 0.55), 8)
	for k in 4:
		blade(a, 50.5, 40.48, GROUND + 1.5, k * PI * 0.5 + 0.3, 0.95, 0.24, umb[k])
	keep_clear("parasol", 50.5, 40.0, 1.0)
	# more parasols, washing lines with little flags
	for p in scatter("parasol", 2.2, 10, 0.8):
		var h := rng.randf_range(0.8, 1.1)
		m._cyl(d, 0.03, 0.03, h, p.x, p.y, GROUND, Color(0.9, 0.9, 0.9), 4)
		m._cyl(d, 0.03, 0.7, 0.28, p.x, p.y, GROUND + h - 0.1, umb[rng.randi() % umb.size()], 8)
	for w in [[39.5, 41.5, 42.5, 41.0], [48.5, 52.5, 51.0, 51.0], [43.0, 57.0, 45.0, 58.0]]:
		var pa := Vector2(w[0], w[1])
		var pb := Vector2(w[2], w[3])
		m._cyl(d, 0.03, 0.03, 0.8, pa.x, pa.y, GROUND, Color(0.5, 0.35, 0.2), 4)
		m._cyl(d, 0.03, 0.03, 0.8, pb.x, pb.y, GROUND, Color(0.5, 0.35, 0.2), 4)
		bar(d, pa, pb, GROUND + 0.78, 0.02, Color(0.95, 0.95, 0.9))
		for k in 5:
			var q := pa.lerp(pb, (k + 0.5) / 5.0)
			m._box(d, Vector3(0.22, 0.25, 0.02), q.x, q.y, GROUND + 0.5, umb[k], -(pb - pa).angle())
	_fill("parasol", d, 4, [Color("#FFF4F0"), Color("#FBE7EA")], [Color("#E58BA0"), Color("#9C7BC9"), Color("#E9B65A")], 0.6, 6)


func _opal(a, g, d, dg) -> void:
	var cols := [Color("#1FB5C9"), Color("#C23FA8"), Color("#7E4FE0"), Color("#3FD0A0")]
	for c in [[55.5, 44.0], [65.5, 44.5], [60.0, 50.0], [63.5, 39.5], [57.5, 48.5]]:
		for k in 4:
			var tilt := Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
			var h := rng.randf_range(0.6, 1.4)
			m._cyl(g, 0.0, 0.2 + h * 0.08, h, c[0] + rng.randf_range(-0.4, 0.4), c[1] + rng.randf_range(-0.4, 0.4), GROUND - 0.05, cols[(k + int(c[0])) % 4], 4, tilt)
		keep_clear("opal", c[0], c[1], 0.9)
	for c in [[60.0, 42.0], [61.0, 43.0], [59.2, 43.3], [63.0, 46.0], [57.0, 37.5]]:
		keep_clear("opal", c[0], c[1], 1.0)
	# mine entrances in the hillsides, with little cart tracks
	for mi in [[57.2, 38.9, 0.0], [64.6, 37.4, 0.5]]:
		m._cyl(a, 0.42, 0.42, 0.3, mi[0], mi[1], GROUND + 0.35, Color(0.55, 0.42, 0.3), 8, Vector2(PI * 0.5, mi[2]))
		m._cyl(a, 0.3, 0.3, 0.32, mi[0], mi[1], GROUND + 0.35, Color(0.05, 0.05, 0.07), 8, Vector2(PI * 0.5, mi[2]))
		dashes(d, [Vector2(mi[0], mi[1] + 0.3), Vector2(mi[0] + 0.4, mi[1] + 2.0)], GROUND + 0.09, Color(0.35, 0.3, 0.25), 0.1, 0.1, 0.15)
	# a lighthouse with a crystal lamp on the south point
	var lx := 60.0
	var ly := 52.6
	for k in 4:
		m._cyl(a, 0.3 - k * 0.04, 0.34 - k * 0.04, 0.45, lx, ly, GROUND + k * 0.45, Color.WHITE if k % 2 == 0 else Color("#3FA6A0"), 8)
	m._ball(g, 0.25, lx, ly, GROUND + 2.05, Color("#BFF6FF"))
	keep_clear("opal", lx, ly, 0.9)
	_fill("opal", d, 3, [Color("#FFFFFF"), Color("#F1F6F7")], [Color("#3FA6A0"), Color("#5BB8C9")], 0.6, 4)


func _mackard(a, g, d, dg) -> void:
	var neon := [Color(0.2, 0.95, 1.0), Color(1.0, 0.3, 0.85), Color(0.6, 1.0, 0.4)]
	for t in [[15.5, 72.8, 2.0], [17.0, 76.0, 3.0], [16.2, 74.4, 1.4], [20.4, 70.2, 2.4], [18.8, 81.5, 1.8], [14.0, 73.8, 1.2], [21.2, 68.0, 1.6]]:
		var h: float = t[2]
		m._box(a, Vector3(0.55, h, 0.55), t[0], t[1], GROUND, Color(0.2, 0.22, 0.3))
		var y := 0.4
		while y < h:
			m._box(g, Vector3(0.57, 0.05, 0.57), t[0], t[1], GROUND + y, neon[(int(t[0]) + int(y * 3.0)) % 3])
			y += 0.5
	for t in [[18.6, 68.0], [19.2, 71.5], [18.2, 74.5], [17.5, 78.5], [20.0, 66.0]]:
		keep_clear("mackard", t[0], t[1], 0.7)
	# a dome and two landing pads
	m._ball(g, 0.75, 14.2, 71.5, GROUND, Color(0.75, 0.95, 1.0), 0.7)
	for p in [[16.4, 79.0], [20.5, 75.4]]:
		m._cyl(a, 0.6, 0.6, 0.06, p[0], p[1], GROUND, Color(0.3, 0.32, 0.38), 12)
		m._cyl(g, 0.55, 0.55, 0.02, p[0], p[1], GROUND + 0.07, Color(0.2, 0.95, 1.0), 12)
		m._cyl(a, 0.42, 0.42, 0.03, p[0], p[1], GROUND + 0.08, Color(0.3, 0.32, 0.38), 12)
	# harbour cranes on the west coast and wind turbines on the north tip
	for c in [[12.2, 72.6], [13.2, 74.8]]:
		m._box(a, Vector3(0.18, 2.0, 0.18), c[0], c[1], GROUND, Color(0.95, 0.75, 0.2))
		m._box(a, Vector3(1.6, 0.14, 0.14), c[0] - 0.5, c[1], GROUND + 2.0, Color(0.95, 0.75, 0.2))
	for tb in [[20.8, 64.6], [21.4, 66.0], [19.8, 63.8]]:
		m._cyl(a, 0.04, 0.07, 1.8, tb[0], tb[1], GROUND, Color(0.95, 0.95, 0.97), 5)
		for k in 3:
			blade(a, tb[0], tb[1] + 0.08, GROUND + 1.8, k * TAU / 3.0 + 0.5, 0.55, 0.07, Color(0.95, 0.95, 0.97))
	# the monorail loop (the train is a moving bead, added by the map)
	var loop: PackedVector2Array = m._inset(_pos(m.shapes["mackard"][0]), 1.0)
	for i in loop.size():
		var p := loop[i]
		var q := loop[(i + 1) % loop.size()]
		bar(d, p, q, GROUND + 0.7, 0.1, Color(0.85, 0.87, 0.92))
		if i % 3 == 0:
			m._cyl(d, 0.04, 0.05, 0.7, p.x, p.y, GROUND, Color(0.6, 0.62, 0.68), 4)
	m.monorail = loop
	# small modern blocks once zoomed in
	for p in scatter("mackard", 1.0, 26, 0.45):
		var h := rng.randf_range(0.3, 0.9)
		m._box(d, Vector3(0.45, h, 0.45), p.x, p.y, GROUND, Color(0.75, 0.78, 0.84).darkened(rng.randf() * 0.3))
		m._box(dg, Vector3(0.46, 0.04, 0.46), p.x, p.y, GROUND + h * 0.6, neon[rng.randi() % 3])


func _cliggard(a, g, d, dg) -> void:
	var trees := [[61.0, 107.0], [62.6, 102.5], [60.4, 109.6], [63.6, 100.4], [67.0, 103.0], [68.0, 106.0], [62.0, 105.0]]
	for p in trees:
		keep_clear("cliggard", p[0], p[1], 0.5)
	# the giant tree
	m._cyl(a, 0.25, 0.38, 2.4, 62.6, 104.2, GROUND, Color(0.4, 0.27, 0.15), 7)
	for b in [[0.0, 0.0, 2.6, 1.1], [0.5, 0.3, 2.3, 0.8], [-0.5, -0.2, 2.4, 0.8], [0.0, 0.0, 3.2, 0.7]]:
		m._ball(a, b[3], 62.6 + b[0], 104.2 + b[1], GROUND + b[2], Color(0.15, 0.55, 0.25).lightened(b[2] * 0.04), 0.7)
	keep_clear("cliggard", 62.6, 104.2, 1.2)
	# cauldrons, bubbling
	for c in [[63.7, 101.7, Color(0.75, 0.4, 1.0)], [60.6, 110.3, Color(1.0, 0.5, 0.8)]]:
		m._ball(a, 0.32, c[0], c[1], GROUND + 0.22, Color(0.1, 0.1, 0.12), 0.8)
		m._cyl(g, 0.26, 0.26, 0.04, c[0], c[1], GROUND + 0.45, c[2], 10)
		smoke("cliggard", Vector3(c[0], GROUND + 0.6, c[1]), 0.1, c[2].lightened(0.3), "bubbles")
	smoke("cliggard", Vector3(61.6, GROUND + 0.8, 107.9), 0.1, Color(0.5, 1.0, 0.5), "bubbles")
	# stilt huts on the shore
	var thatch := Color("#C9A35A")
	for h in [[59.6, 108.6], [64.0, 99.8], [61.3, 111.0], [64.3, 103.4], [62.4, 108.4]]:
		for o in [Vector2(-0.22, -0.22), Vector2(0.22, -0.22), Vector2(-0.22, 0.22), Vector2(0.22, 0.22)]:
			m._cyl(d, 0.03, 0.03, 0.45, h[0] + o.x, h[1] + o.y, GROUND - 0.1, Color(0.4, 0.28, 0.16), 4)
		m._box(d, Vector3(0.6, 0.3, 0.6), h[0], h[1], GROUND + 0.35, Color(0.72, 0.55, 0.32))
		m._cyl(d, 0.0, 0.52, 0.38, h[0], h[1], GROUND + 0.65, thatch, 6)
	# herb garden: rows of coloured beads
	for r in 4:
		for k in 5:
			m._ball(d, 0.07, 61.4 + k * 0.22, 105.6 + r * 0.26, GROUND + 0.05, [Color(0.9, 0.3, 0.5), Color(0.95, 0.85, 0.3), Color(0.6, 0.4, 0.9), Color(0.4, 0.85, 0.5)][r])
	# rope bridges between the islets
	for br in [[Vector2(64.5, 104.0), Vector2(66.3, 103.2)], [Vector2(67.3, 103.8), Vector2(67.8, 105.2)], [Vector2(67.5, 106.6), Vector2(66.5, 107.5)], [Vector2(66.6, 108.6), Vector2(67.5, 109.5)]]:
		bar(d, br[0], br[1], GROUND + 0.1, 0.03, Color(0.8, 0.7, 0.5))
		var n := int(br[0].distance_to(br[1]) / 0.2)
		for k in n:
			var q: Vector2 = br[0].lerp(br[1], (k + 0.5) / n)
			m._box(d, Vector3(0.24, 0.03, 0.08), q.x, q.y, GROUND + 0.07, Color(0.55, 0.38, 0.22), -(br[1] - br[0]).angle() + PI * 0.5)
	# canoes
	for c in [[66.0, 100.8, 0.4], [63.6, 111.9, -0.3], [57.9, 106.8, 1.2]]:
		m._box(a, Vector3(1.0, 0.16, 0.26), c[0], c[1], 0.0, Color(0.6, 0.35, 0.18), c[2])
	# jungle trees
	var jungle := []
	for e in W.TERRAIN["cliggard"]:
		jungle.append_array(clip_to("cliggard", blob(Vector2(e[0], e[1]), e[2]), 0.3))
	for s in scatter("cliggard", 0.65, 60, 0.3, jungle):
		if rng.randf() < 0.3:
			m._cyl(d, 0.04, 0.06, 0.8, s.x, s.y, GROUND, Color(0.45, 0.32, 0.18), 4, Vector2(0.12, 0.08))
			m._ball(d, 0.35, s.x + 0.08, s.y + 0.1, GROUND + 0.8, Color(0.2, 0.6, 0.28), 0.35)
		else:
			round_tree(d, s.x, s.y, rng.randf_range(0.5, 0.75), Color(0.12, 0.5, 0.25).lightened(rng.randf() * 0.15))
	for c in W.ISLETS["cliggard"]:
		round_tree(d, c[0], c[1], 0.6, Color(0.2, 0.6, 0.3))


func _quincer(a, d) -> void:
	var stone := Color(0.7, 0.62, 0.5)
	keep_clear("quincer", 94.5, 104.5, 1.2)
	for p in [[93.2, 102.6], [95.8, 106.6], [93.4, 107.6]]:
		keep_clear("quincer", p[0], p[1], 0.6)
	# the curtain wall facing Tinselnee, with gate towers
	m._box(a, Vector3(0.28, 0.7, 11.0), 96.55, 105.0, GROUND, stone)
	for k in 9:
		m._box(a, Vector3(0.3, 0.16, 0.3), 96.55, 100.0 + k * 1.25, GROUND + 0.7, stone)
	for y in [100.5, 104.8, 109.5]:
		m._cyl(a, 0.38, 0.42, 1.2, 96.4, y, GROUND, stone.darkened(0.06), 8)
		m._cyl(a, 0.0, 0.5, 0.6, 96.4, y, GROUND + 1.2, Color(0.62, 0.25, 0.2), 8)
		flag(a, 96.4, y, 2.3, Color(0.35, 0.45, 0.9))
		keep_clear("quincer", 96.4, y, 0.6)
	# a windmill and thatched cottages
	m._cyl(a, 0.22, 0.3, 1.1, 92.9, 109.9, GROUND, Color(0.92, 0.88, 0.8), 8)
	m._cyl(a, 0.0, 0.3, 0.3, 92.9, 109.9, GROUND + 1.1, Color("#C9A35A"), 8)
	for k in 4:
		blade(a, 92.9, 110.22, GROUND + 1.05, k * PI * 0.5 + 0.4, 0.6, 0.14, Color(0.85, 0.82, 0.75))
	keep_clear("quincer", 92.9, 109.9, 0.6)
	for p in scatter("quincer", 0.95, 10, 0.4):
		house(d, p.x, p.y, 0.45, Color("#E6D6B0"), Color("#C9A35A"), rng.randf_range(-0.5, 0.5))


func _tinselnee(a, g, d, dg) -> void:
	keep_clear("tinselnee", 100.5, 103.0, 1.6)
	keep_clear("tinselnee", 100.5, 108.0, 0.7)
	for c in [[101.8, 101.0], [99.0, 101.6]]:
		chimney("tinselnee", a, c[0], c[1], 2.2, 0.18, Color(0.36, 0.36, 0.4), 0.36)
		keep_clear("tinselnee", c[0], c[1], 0.5)
	smoke("tinselnee", Vector3(100.1, GROUND + 4.2, 102.5), 0.4, Color(0.7, 0.7, 0.73))
	# slag heaps, ingots, a battery facing Quincer, rails to the dock
	for h in [[102.6, 109.6, 0.7], [98.2, 99.9, 0.5]]:
		m._cyl(a, 0.0, h[2], h[2] * 0.75, h[0], h[1], GROUND, Color(0.42, 0.42, 0.45), 7)
		keep_clear("tinselnee", h[0], h[1], h[2])
	for k in 6:
		m._box(dg, Vector3(0.36, 0.12, 0.16), 98.6 + (k % 3) * 0.4, 109.3 + (k / 3) * 0.2, GROUND + (k / 3) * 0.0 + 0.01, Color(0.88, 0.9, 0.95))
	for k in 2:
		m._box(d, Vector3(0.4, 0.2, 0.4), 97.9, 103.6 + k * 1.1, GROUND, Color(0.3, 0.3, 0.33))
		m._cyl(d, 0.06, 0.08, 0.7, 97.7, 103.6 + k * 1.1, GROUND + 0.2, Color(0.15, 0.15, 0.17), 6, Vector2(0.0, -1.3))
	var rail := [Vector2(101.2, 104.5), Vector2(102.2, 106.5), Vector2(103.3, 108.6)]
	dashes(d, rail, GROUND + 0.09, Color(0.25, 0.22, 0.2), 0.1, 0.1, 0.16)
	m._box(d, Vector3(0.35, 0.2, 0.25), 102.2, 106.5, GROUND + 0.08, Color(0.45, 0.45, 0.5))
	m._box(a, Vector3(0.45, 0.12, 1.6), 104.2, 109.0, 0.42, Color(0.45, 0.42, 0.4), 0.5)
	for p in scatter("tinselnee", 1.0, 8, 0.4):
		m._box(d, Vector3(0.55, 0.35, 0.4), p.x, p.y, GROUND, Color("#9AA0AC"), rng.randf() * 0.6)
		m._box(d, Vector3(0.6, 0.05, 0.45), p.x, p.y, GROUND + 0.35, Color("#5A606C"))


func _strattle(a, g, d) -> void:
	var c: Vector2 = m.centres["strattle"]
	# the torn-off underside: stacked rings narrowing downwards
	for i in 3:
		m._cyl(a, 2.3 - i * 0.6, 1.9 - i * 0.65, 0.7, c.x + 0.1 * i, c.y - 0.1 * i, -1.25 - i * 0.7, Color(0.48, 0.4, 0.32).darkened(i * 0.08), 9)
	# two thin waterfalls off the edge
	for wf in [[c.x - 2.55, c.y + 0.6], [c.x + 1.9, c.y + 1.8]]:
		for k in 5:
			var w := 0.32 - k * 0.04
			m._box(g, Vector3(w, 0.62, w * 0.5), wf[0], wf[1], GROUND - 0.6 - k * 0.6, Color(0.7, 0.88, 1.0, 1.0).lerp(Color(0.9, 0.97, 1.0), k * 0.2))
	# white towers with gold caps
	for tw in [[c.x - 0.8, c.y - 1.2, 1.0], [c.x + 1.4, c.y + 0.6, 0.8], [c.x - 1.4, c.y + 0.2, 0.7]]:
		m._cyl(a, 0.16, 0.2, tw[2], tw[0], tw[1], GROUND, Color(0.97, 0.97, 1.0), 8)
		m._cyl(a, 0.0, 0.24, 0.35, tw[0], tw[1], GROUND + tw[2], Color(1.0, 0.82, 0.35), 8)
	# a satellite rock with a rainbow ribbon bridge
	var sat := c + Vector2(3.9, -1.6)
	m._cyl(a, 0.9, 0.9, 0.3, sat.x, sat.y, GROUND - 0.3, Color(0.55, 0.75, 0.45), 10)
	m._cyl(a, 0.85, 0.1, 1.1, sat.x, sat.y, GROUND - 1.4, Color(0.48, 0.4, 0.32), 8)
	round_tree(a, sat.x, sat.y, 0.7)
	var rb := [Color(1.0, 0.4, 0.4), Color(1.0, 0.8, 0.3), Color(0.4, 0.85, 0.5), Color(0.4, 0.6, 1.0)]
	for k in 4:
		var off := Vector2(0, (k - 1.5) * 0.07)
		bar(g, c + Vector2(2.4, -0.9) + off, sat - Vector2(0.75, -0.3) + off, GROUND + 0.05, 0.06, rb[k])
	# tethered balloons
	for b in [[c.x + 0.6, c.y - 1.8, Color(1.0, 0.5, 0.4)], [c.x - 1.8, c.y + 1.4, Color(0.5, 0.75, 1.0)]]:
		bar(d, Vector2(b[0], b[1]), Vector2(b[0] + 0.1, b[1]), GROUND, 0.02, Color(0.9, 0.9, 0.9), GROUND + 1.7)
		m._ball(a, 0.32, b[0] + 0.1, b[1], GROUND + 1.95, b[2], 1.2)
	for s in scatter("strattle", 0.9, 6, 0.5):
		house(d, s.x, s.y, 0.45, Color(0.97, 0.97, 1.0), Color(0.55, 0.7, 0.95))


func _balaria(a, g, d) -> void:
	var lagoon: PackedVector2Array = m._inset(_pos(m.shapes["balaria"][0]), 1.6)
	var reef: PackedVector2Array = m._inset(_pos(m.shapes["balaria"][0]), 0.9)
	var floor_y := 0.05
	var domes := []
	for dm in [[157.0, 80.0, 1.3], [154.5, 83.5, 0.9], [159.8, 84.0, 1.0], [155.5, 77.5, 0.7], [160.5, 79.0, 0.6], [157.5, 86.0, 0.7], [152.8, 80.5, 0.55]]:
		var p := Vector2(dm[0], dm[1])
		if not Geometry2D.is_point_in_polygon(p, lagoon):
			continue
		if dm[2] < 0.75:
			m._ball(g, dm[2], p.x, p.y, floor_y, Color(0.45, 0.9, 1.0), 0.55)
		domes.append(p)
	# tubes between the domes
	for i in domes.size() - 1:
		bar(a, domes[i], domes[i + 1], floor_y + 0.12, 0.12, Color(0.6, 0.85, 0.9))
	# coral and kelp
	for s in scatter("balaria", 0.7, 30, 1.8):
		if not Geometry2D.is_point_in_polygon(s, lagoon):
			continue
		if rng.randf() < 0.55:
			var col: Color = [Color(1.0, 0.5, 0.6), Color(1.0, 0.65, 0.3), Color(0.95, 0.4, 0.8)][rng.randi() % 3]
			for k in 3:
				m._cyl(d, 0.03, 0.06, 0.32, s.x, s.y, floor_y, col, 4, Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)))
		else:
			m._box(d, Vector3(0.06, 0.32, 0.03), s.x, s.y, floor_y, Color(0.25, 0.6, 0.3), rng.randf() * PI)
	# pearls along the reef, and a buoy so the kingdom is easy to find
	for i in range(0, reef.size(), 4):
		m._ball(a, 0.11, reef[i].x, reef[i].y, GROUND + 0.04, Color(0.97, 0.95, 0.92))
	var bp := reef[int(reef.size() * 0.62)]
	m._cyl(a, 0.22, 0.28, 0.5, bp.x, bp.y, GROUND, Color(0.95, 0.3, 0.25), 8)
	m._ball(a, 0.18, bp.x, bp.y, GROUND + 0.55, Color(0.95, 0.95, 0.95))
	flag(a, bp.x, bp.y, 1.6, Color(0.25, 0.55, 0.85))
	for p in domes.slice(0, 3):
		smoke("balaria", Vector3(p.x + 0.4, floor_y + 0.2, p.y), 0.07, Color(0.85, 0.97, 1.0), "bubbles")


func _moonlit(a, g, t, d, dg) -> void:
	# Moonlit on the world map: a mini felt patchwork of the detailed Moonlit map
	var src := Rect2()
	var coast := MD.px(MD.COAST)
	src = Rect2(coast[0], Vector2.ZERO)
	for q in coast:
		src = src.expand(q)
	var dst := Rect2(m.shapes["moonlit"][0][0], Vector2.ZERO)
	for q in m.shapes["moonlit"][0]:
		dst = dst.expand(q)
	var fit := func(p: Vector2) -> Vector2:
		return dst.position + (p - src.position) / src.size * dst.size
	var gl: Vector2 = fit.call(MD.at(MD.KINGDOMS["glenwood"]["lab"]))
	# keep the palace on the island
	var cen: Vector2 = m.centres["moonlit"]
	for i in 30:
		var ok := true
		for o in [Vector2(-1.4, -1.1), Vector2(1.4, -1.1), Vector2(-1.4, 1.1), Vector2(1.4, 1.1)]:
			if not inside("moonlit", gl + o, 0.2):
				ok = false
		if ok:
			break
		gl = gl.lerp(cen, 0.15)
	palace_at = gl
	keep_clear("moonlit", gl.x, gl.y, 1.6)
	m._palace(a, g, gl.x, gl.y, 0.7)
	var regions := []
	for id2 in MD.KINGDOMS:
		var info: Dictionary = MD.KINGDOMS[id2]
		if info.get("water", false) or id2 == "hawthorne":
			continue
		var poly := PackedVector2Array()
		for q in MD.px(info["poly"]):
			poly.append(fit.call(q))
		var col: Color = MD.SIDES[info["side"]]["col"]
		for p in clip_to("moonlit", poly, 0.3):
			var q2: PackedVector2Array = m._inset(p, 0.05)
			if Geometry2D.triangulate_polygon(q2).is_empty():
				continue
			flat(t, q2, GROUND + 0.04, col.darkened(0.05), 0.04)
			regions.append([info["side"], q2, id2])
	var sea := PackedVector2Array()
	for q in MD.px(MD.SEA):
		sea.append(fit.call(q))
	for p in clip_to("moonlit", sea, 0.3):
		flat(t, p, GROUND + 0.055, Color("#4F9AD0"), 0.05)
		var bc: Vector2 = p[int(p.size() * 0.3)].lerp(p[int(p.size() * 0.8)], 0.5)
		m._box(d, Vector3(0.3, 0.08, 0.12), bc.x, bc.y, GROUND + 0.06, Color.WHITE, 0.3)
	# tiny towns, trees and the factories once zoomed in
	for r in regions:
		var side: String = r[0]
		var poly: PackedVector2Array = r[1]
		var spots := []
		var rr := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			rr = rr.expand(q)
		var step := 0.42
		var y := rr.position.y + step * 0.5
		while y < rr.end.y:
			var x := rr.position.x + step * 0.5
			while x < rr.end.x:
				var s := Vector2(x + rng.randf_range(-0.1, 0.1), y + rng.randf_range(-0.1, 0.1))
				if Geometry2D.is_point_in_polygon(s, poly) and clear("moonlit", s, 0.1):
					spots.append(s)
				x += step
			y += step
		match side:
			"city":
				for s in spots:
					if rng.randf() < 0.75:
						var h := rng.randf_range(0.12, 0.42)
						m._box(d, Vector3(0.16, h, 0.16), s.x, s.y, GROUND + 0.04, Color("#EFE4CF").darkened(rng.randf() * 0.2))
			"town", "village":
				for s in spots:
					if rng.randf() < (0.5 if side == "town" else 0.3):
						house(d, s.x, s.y, 0.24, Color(0.96, 0.93, 0.86), Color(0.72, 0.3, 0.22), rng.randf())
			"forest":
				for s in spots:
					if rng.randf() < 0.8:
						tree(d, s.x, s.y, 0.32, Color(0.15, 0.4, 0.22))
			"factory":
				if not spots.is_empty():
					var s: Vector2 = spots[0]
					m._box(d, Vector3(0.4, 0.18, 0.25), s.x, s.y, GROUND + 0.04, Color(0.62, 0.62, 0.66))
					chimney("moonlit", a, s.x + 0.15, s.y - 0.1, 0.55, 0.05, Color(0.5, 0.36, 0.3), 0.09)
			"desert":
				for s in spots.slice(0, 2):
					m._ball(d, 0.2, s.x, s.y, GROUND + 0.03, Color(0.9, 0.78, 0.45), 0.25)
		if r[2] == "minnashore" and not spots.is_empty():
			var s: Vector2 = spots[spots.size() / 2]
			m._box(a, Vector3(0.3, 0.18, 0.24), s.x, s.y, GROUND + 0.04, Color(0.14, 0.14, 0.17))
			m._box(g, Vector3(0.31, 0.03, 0.25), s.x, s.y, GROUND + 0.18, Color(0.3, 0.9, 0.4))
		if r[2] == "streak":
			for s in spots.slice(0, 4):
				m._box(dg, Vector3(0.12, 0.35, 0.12), s.x, s.y, GROUND + 0.04, [Color(1.0, 0.35, 0.8), Color(0.3, 0.95, 1.0)][rng.randi() % 2])


func _hawthorne(a, g, d) -> void:
	var h := GROUND - 0.15
	# more cracks branching off the main one, glowing purple inside
	for path in [[Vector2(135.6, 96.6), Vector2(137.2, 95.6), Vector2(138.3, 95.9)], [Vector2(136.6, 98.8), Vector2(137.9, 98.4), Vector2(138.5, 99.4)], [Vector2(135.2, 97.8), Vector2(134.3, 99.0), Vector2(134.6, 100.6)]]:
		for i in path.size() - 1:
			var p: Vector2 = path[i]
			var q: Vector2 = path[i + 1]
			var mid := (p + q) * 0.5
			var ang := -atan2(q.y - p.y, q.x - p.x)
			var ln := p.distance_to(q) + 0.1
			m._box(a, Vector3(ln, 0.06, 0.2), mid.x, mid.y, h - 0.02, Color(0.08, 0.05, 0.1), ang)
			m._box(g, Vector3(ln, 0.05, 0.07), mid.x, mid.y, h + 0.02, Color(0.75, 0.35, 1.0), ang)
	# cave mouths with a faint purple light
	for cv in [[137.9, 100.0], [138.2, 97.2], [134.4, 94.6]]:
		m._ball(a, 0.45, cv[0], cv[1], h, Color(0.25, 0.2, 0.28), 0.8)
		m._ball(g, 0.2, cv[0], cv[1] + 0.3, h + 0.1, Color(0.55, 0.25, 0.8), 0.9)
	# a ruined wall along the Moonlit border
	var y := 94.0
	while y < 101.2:
		if rng.randf() < 0.7:
			m._box(a, Vector3(0.22, rng.randf_range(0.2, 0.55), 0.7), 133.85, y, h, Color(0.38, 0.33, 0.4))
		y += 0.8
	for s in scatter("hawthorne", 0.9, 8, 0.4):
		m._cyl(d, 0.03, 0.07, 0.8, s.x, s.y, h, Color(0.2, 0.16, 0.2), 4)
		m._cyl(d, 0.01, 0.04, 0.35, s.x, s.y, h + 0.45, Color(0.2, 0.16, 0.2), 4, Vector2(0.0, 0.8))
	for p in [[135.0, 96.0], [136.2, 98.4], [137.2, 99.7], [135.4, 99.3]]:
		smoke("hawthorne", Vector3(p[0], h + 0.2, p[1]), 0.06, Color(0.8, 0.45, 1.0), "motes")


# ---------- moving bits: shader meshes ----------

static var _riser_shader: Shader

const RISER := """
shader_type spatial;
render_mode cull_back, depth_draw_never, specular_disabled;
uniform float rise = 1.6;
uniform float period = 4.0;
uniform float grow = 1.6;
uniform float drift = 0.5;
uniform bool glow = false;
varying float fade;
void vertex() {
	vec3 c = vec3(UV.x, UV2.x, UV.y);
	float t = fract(TIME / period + UV2.y);
	vec3 off = VERTEX - c;
	VERTEX = c + off * (0.55 + grow * t) + vec3(drift * t, rise * t, drift * 0.4 * t);
	fade = (1.0 - t) * smoothstep(0.0, 0.15, t);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	if (glow) { EMISSION = COLOR.rgb * 0.8; }
	ALPHA = fade * COLOR.a;
}
"""

const KINDS := {
	"smoke": {"rise": 2.4, "period": 5.0, "grow": 1.9, "drift": 0.9, "alpha": 0.85},
	"steam": {"rise": 2.0, "period": 6.0, "grow": 1.5, "drift": 0.5, "alpha": 0.75},
	"small": {"rise": 0.9, "period": 3.5, "grow": 1.6, "drift": 0.3, "alpha": 0.7},
	"bubbles": {"rise": 0.9, "period": 2.5, "grow": 0.3, "drift": 0.0, "alpha": 0.9, "glow": true},
	"motes": {"rise": 1.4, "period": 4.5, "grow": 0.0, "drift": 0.15, "alpha": 1.0, "glow": true},
}


## Builds the moving puffs for one kingdom and parents them to its node.
func build_risers(id: String, node: Node3D) -> Array:
	var out := []
	if not risers.has(id):
		return out
	for kind in risers[id]:
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var cs := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var sp := SphereMesh.new()
		sp.radial_segments = 6
		sp.rings = 3
		sp.radius = 1.0
		sp.height = 2.0
		var arr := sp.get_mesh_arrays()
		var sv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var si: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var k: Dictionary = KINDS[kind]
		for p in risers[id][kind]:
			var c: Vector3 = m._w(Vector2(p[0].x, p[0].z), p[0].y)
			var r: float = p[1]
			var col: Color = p[2]
			col.a = k["alpha"]
			for i in si:
				vs.append(c + sv[i] * r)
				ns.append(sn[i])
				cs.append(col)
				uv.append(Vector2(c.x, c.z))
				uv2.append(Vector2(c.y, p[3]))
		var mesh := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = vs
		a[Mesh.ARRAY_NORMAL] = ns
		a[Mesh.ARRAY_COLOR] = cs
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mat := ShaderMaterial.new()
		if _riser_shader == null:
			_riser_shader = Shader.new()
			_riser_shader.code = RISER
		mat.shader = _riser_shader  # shared: compiled once
		mat.set_shader_parameter("rise", k["rise"])
		mat.set_shader_parameter("period", k["period"])
		mat.set_shader_parameter("grow", k["grow"])
		mat.set_shader_parameter("drift", k["drift"])
		mat.set_shader_parameter("glow", k.get("glow", false))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		node.add_child(mi)
		out.append(mi)
	return out
