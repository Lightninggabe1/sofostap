extends "res://scripts/world_map.gd"
## The detailed map of Moonlit (and Hawthorne), as a felt diorama on the same war table.
## Reuses the world map's camera, touch controls, card and mesh helpers; only the land is new.
## Every region is a felt patch sewn onto a neutral felt island, so small tracing gaps read as seams.

const MD := preload("res://scripts/moonlit_data.gd")
const BASE_COL := Color("#CDBB95")
const STITCH := Color("#FFF3D6")
const LABEL_NEAR := 55.0  # small places only get names when zoomed in closer than this

var coast_raw: PackedVector2Array
var sea_poly: PackedVector2Array
var pieces := {}  # id -> Array of clipped PackedVector2Array (picking)
var patches := {}  # id -> Array of smoothed patch outlines (drawing)
var land_mi: MeshInstance3D
var sel_mi: MeshInstance3D
var boats: Node3D
var labels := {}  # id -> Label3D
var _key_built := false
var _near := true


func build() -> void:
	D = MD
	min_d = 10.0
	max_d = 132.0
	dist = max_d
	want_dist = max_d
	focus = "glenwood"
	focus_d = 28.0
	back_level = "worldmap"
	_rng.seed = 2833
	felt_lo = 0.62
	key_energy = 1.0
	sea_ring = 0.0
	sea_cols = [Color("#3A7FB8"), Color("#4F9AD0")]
	places = {}
	for id in MD.KINGDOMS:
		var info: Dictionary = MD.KINGDOMS[id].duplicate()
		var side: Dictionary = MD.SIDES[info["side"]]
		if not info.has("tag"):
			info["tag"] = {"hawthorne": "The kingdom underground", "sea": "The central sea"}.get(info["side"], String(side["name"]).split(" ")[0].capitalize() + " of Moonlit")
		if not info.has("blurb"):
			info["blurb"] = "A %s of Moonlit." % String(side["name"]).split(" ")[0].to_lower()
		info["col"] = side["col"]
		places[id] = info
	_make_materials()
	_build_light()
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.5
	cam.far = 500.0
	add_child(cam)
	cam.make_current()
	_build_moonlit_shapes()
	_build_table()
	_build_sea()  # reads `shapes` (the coast) for the pale shallows
	land_mi = _mi(self, _build_land(false), m_land)
	var props := Acc.new()
	props.ao = true
	var glow := Acc.new()
	for id in patches:
		_landmarks(id, props, glow)
	_mi(self, props.build(), m_prop)
	_mi(self, glow.build(), m_glow)
	_build_boats()
	sel_mi = _mi(self, ArrayMesh.new(), m_prop)
	sel_mi.material_overlay = m_sel
	_build_region_labels()
	lanes = MeshInstance3D.new()  # the base class expects it; Moonlit has no sea lanes
	add_child(lanes)
	ui = MapUI.new()
	ui.map = self
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	layer.add_child(ui)
	_cam_update(1.0)


# ---------- shapes ----------

func _build_moonlit_shapes() -> void:
	coast_raw = MD.px(MD.COAST)
	if _area(coast_raw) < 0.0:
		coast_raw.reverse()
	sea_poly = MD.px(MD.SEA)
	var r := [coast_raw, []]
	for i in coast_raw.size():
		r[1].append(false)
	r = _chaikin(r[0], r[1])
	var coast: PackedVector2Array = r[0]
	for k in coast.size():
		coast[k] += Vector2(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.1, 0.1))
	shapes = {"coast": [coast]}
	var taken := []  # clipped pieces of earlier regions
	for id in MD.KINGDOMS:
		var info: Dictionary = MD.KINGDOMS[id]
		if info.get("water", false):
			centres[id] = MD.at(info["lab"])
			continue
		var raw := MD.px(info["poly"])
		var parts: Array = Geometry2D.intersect_polygons(raw, coast_raw)
		for prev in taken:
			var next := []
			for p in parts:
				next.append_array(Geometry2D.clip_polygons(p, prev))
			parts = next
		var keep := []
		for p in parts:
			if absf(_area(p)) > 0.4:
				keep.append(p)
		pieces[id] = keep
		taken.append_array(keep)
		var outs := []
		for p in keep:
			var q: PackedVector2Array = p
			if _area(q) < 0.0:
				q = q.duplicate()
				q.reverse()
			var sm := []
			for i in q.size():
				sm.append(false)
			var c: PackedVector2Array = _chaikin(q, sm)[0]
			outs.append(_inset(c, 0.15))
		patches[id] = outs
		# centre for picking tests and the intro: middle of the biggest piece, or the label
		var big: PackedVector2Array = PackedVector2Array()
		for p in keep:
			if absf(_area(p)) > absf(_area(big)):
				big = p
		var sum := Vector2.ZERO
		for q in big:
			sum += q
		var c2 := sum / maxf(big.size(), 1)
		if big.is_empty() or not Geometry2D.is_point_in_polygon(c2, big):
			c2 = MD.at(info["lab"])
		centres[id] = c2


func _region_col(id: String, bright: bool) -> Color:
	var col: Color = MD.SIDES[MD.KINGDOMS[id]["side"]]["col"]
	if id == "cardinals":
		col = MD.SIDES["town"]["col"]  # the orange outskirts ring; the city sits inside
	return col.lerp(Color.WHITE, 0.3) if bright else col


func _region_h(id: String) -> float:
	return 0.5 if id == "hawthorne" else GROUND


## The island and every patch, in one mesh. bright = the KEY view.
func _build_land(bright: bool) -> ArrayMesh:
	var acc := Acc.new()
	_extrude(acc, shapes["coast"][0], 0.45, BASE_COL)
	for id in patches:
		for p in patches[id]:
			if p.size() < 3 or Geometry2D.triangulate_polygon(p).is_empty():
				continue
			_extrude(acc, p, _region_h(id), _region_col(id, bright), 0.3)
			_stitch(acc, p, _region_h(id) + 0.012, 0.25)
		if id == "cardinals":
			for p in patches[id]:
				var inner := _inset(p, 2.6)
				if not Geometry2D.triangulate_polygon(inner).is_empty():
					var red: Color = MD.SIDES["city"]["col"]
					_extrude(acc, inner, GROUND + 0.1, red.lerp(Color.WHITE, 0.3) if bright else red, 0.4)
					_stitch(acc, inner, GROUND + 0.112, 0.25)
					_hatch(acc, p, inner, _region_col(id, bright).darkened(0.25))
	return acc.build()


# ---------- landmarks ----------

## Jittered spots inside a region, kept off its edges and away from special landmarks.
func _spots(id: String, spacing: float, max_n: int, avoid := []) -> Array:
	var out := []
	for p in pieces[id]:
		var r := Rect2(p[0], Vector2.ZERO)
		for q in p:
			r = r.expand(q)
		var y := r.position.y + spacing * 0.5
		while y < r.end.y:
			var x := r.position.x + spacing * 0.5
			while x < r.end.x:
				var s := Vector2(x, y) + Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.35)) * spacing
				var ok := true
				for o in [Vector2.ZERO, Vector2(0.9, 0), Vector2(-0.9, 0), Vector2(0, 0.9), Vector2(0, -0.9)]:
					if not Geometry2D.is_point_in_polygon(s + o, p):
						ok = false
						break
				for a in avoid:
					if s.distance_to(Vector2(a[0], a[1])) < a[2]:
						ok = false
				if ok:
					out.append(s)
				x += spacing
			y += spacing
	# keep a random spread, not just the top rows
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out.slice(0, max_n)


func _area_of(id: String) -> float:
	var s := 0.0
	for p in pieces[id]:
		s += absf(_area(p))
	return s


func _landmarks(id: String, a: Acc, g: Acc) -> void:
	_rng.seed = hash(id)
	var side: String = MD.KINGDOMS[id]["side"]
	var ar := _area_of(id)
	var avoid := []
	match id:
		"rhea":
			_box(a, Vector3(1.3, 0.03, 15.0), 6.0, 8.5, GROUND, Color(0.42, 0.4, 0.42))
			for x in [5.6, 6.4]:
				_box(a, Vector3(0.18, 0.05, 15.0), x, 8.5, GROUND, Color(0.12, 0.11, 0.13))
		"baudet":
			_excavator(a, 19.0, 16.0, 2.2)
			avoid.append([21.0, 16.0, 6.0])
		"noinian":
			for s in [[33.0, 21.0, 0.4], [36.0, 22.5, -0.2], [39.0, 23.5, 0.3]]:
				_box(a, Vector3(3.4, 0.03, 0.7), s[0], s[1], GROUND, Color(0.5, 0.33, 0.2), s[2])
		"portgrover":
			_box(a, Vector3(0.45, 0.12, 2.8), 50.8, 30.6, 0.28, Color(0.55, 0.4, 0.28), 0.6)
		"minnashore":
			_box(a, Vector3(2.6, 1.3, 2.0), 69.0, 16.0, GROUND, Color(0.14, 0.14, 0.17))
			_box(g, Vector3(2.62, 0.08, 2.02), 69.0, 16.0, GROUND + 1.0, Color(0.3, 0.9, 0.4))
			_hourglass(a, g, 72.0, 16.5, 1.0)
			avoid.append([70.0, 16.0, 3.5])
		"hawthorne":
			_hawthorne(a, g)
			return
		"cardinals":
			for c in [[21.5, 63.0], [24.5, 65.5], [23.5, 61.0]]:
				_church(a, c[0], c[1], 1.0, GROUND + 0.1)
			avoid.append([23.0, 63.0, 5.0])
		"glenwood":
			_palace(a, g, 35.0, 81.0, 1.8)
			_church(a, 29.0, 84.0, 1.1, GROUND)
			avoid.append([35.0, 81.0, 4.0])
			avoid.append([29.0, 84.0, 1.8])
		"hallow":
			for c in [[56.0, 60.2], [61.0, 59.2]]:
				_crane(a, c[0], c[1])
			avoid.append([58.5, 59.6, 3.0])
		"galbraith":
			_factory(a, 74.5, 59.0, 1.4)
			return
		"beem":
			_factory(a, 71.0, 69.5, 0.8)
			return
		"streak":
			var neon := [Color(1.0, 0.35, 0.8), Color(0.3, 0.95, 1.0), Color(1.0, 0.85, 0.3)]
			var i := 0
			for t in [[101.8, 59.0, 3.2], [101.0, 62.5, 4.4], [100.1, 66.0, 3.6], [99.1, 69.5, 4.8], [98.1, 72.5, 3.0]]:
				_box(a, Vector3(1.0, t[2], 1.0), t[0], t[1], GROUND, Color(0.16, 0.15, 0.2))
				var y := 0.5
				while y < t[2]:
					_box(g, Vector3(1.02, 0.07, 1.02), t[0], t[1], GROUND + y, neon[(i + int(y)) % 3])
					y += 0.6
				i += 1
			_cyl(g, 0.05, 0.25, 4.0, 101.4, 64.0, GROUND, Color(1.0, 0.96, 0.75), 6, Vector2(0.35, 0.25))
			_cyl(g, 0.05, 0.25, 4.0, 98.8, 71.0, GROUND, Color(1.0, 0.96, 0.75), 6, Vector2(-0.3, -0.2))
			return
		"sehb":
			var cols := [Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.3), Color(0.3, 0.8, 0.85), Color(0.98, 0.96, 0.92)]
			var k := 0
			for s in _spots(id, 2.0, 9):
				if k % 3 == 2:
					_palm(a, s.x, s.y)
				else:
					_cyl(a, 0.04, 0.04, 0.9, s.x, s.y, GROUND, Color(0.95, 0.95, 0.95), 4)
					_cyl(a, 0.04, 0.75, 0.3, s.x, s.y, GROUND + 0.8, cols[k % cols.size()], 8)
				k += 1
			return
		"percula":
			for st in [[3.0, Color(0.6, 0.58, 0.55)], [2.2, Color(0.5, 0.48, 0.46)], [1.4, Color(0.4, 0.38, 0.37)], [0.7, Color(0.3, 0.29, 0.29)]]:
				_cyl(a, st[0], st[0], 0.08, 72.0, 82.0, GROUND + (3.0 - st[0]) * 0.05, st[1], 16)
			avoid.append([72.0, 82.0, 3.6])
	_generic(id, side, ar, a, avoid)


func _generic(id: String, side: String, ar: float, a: Acc, avoid: Array) -> void:
	match side:
		"city":
			var tall := 1.6 if id == "highscapes" else 1.0
			# each city has its own building stone; roofs come in a few colours
			var stones := [[Color("#EFE4CF"), Color("#D9C9A8")], [Color("#B5553C"), Color("#C9714F")], [Color("#8E98A8"), Color("#A9B1BE")], [Color("#E8D7B5"), Color("#C98F6B")]]
			var pal: Array = stones[abs(hash(id)) % stones.size()]
			var roofs := [Color("#3E5C8A"), Color("#2F6E5C"), Color("#8A3B2E"), Color("#4A4458")]
			for s in _spots(id, 1.5, clampi(int(ar / 5.5), 5, 26), avoid):
				for k in _rng.randi_range(1, 3):
					var p2: Vector2 = s + Vector2(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.45, 0.45)) * float(k > 0)
					var h := _rng.randf_range(0.5, 2.0) * tall * (1.6 if _rng.randf() < 0.15 else 1.0)
					var w := _rng.randf_range(0.5, 0.85)
					var col: Color = pal[_rng.randi() % 2]
					_box(a, Vector3(w, h, w * _rng.randf_range(0.8, 1.2)), p2.x, p2.y, GROUND, col)
					_box(a, Vector3(w * 0.8, 0.1, w * 0.8), p2.x, p2.y, GROUND + h, roofs[_rng.randi() % roofs.size()])
		"town":
			for s in _spots(id, 2.0, clampi(int(ar / 5.0), 4, 12), avoid):
				_house(a, s.x, s.y, _rng.randf_range(0.9, 1.2))
		"village":
			var n := clampi(int(ar / 8.0), 3, 6)
			var spots := _spots(id, 2.4, n + 4, avoid)
			for i in spots.size():
				var s: Vector2 = spots[i]
				if i < n:
					_house(a, s.x, s.y, _rng.randf_range(0.7, 0.95))
				else:
					_tree(a, s.x, s.y, _rng.randf_range(0.7, 1.0))
		"desert":
			for s in _spots(id, 3.0, clampi(int(ar / 12.0), 3, 6), avoid):
				_ball(a, _rng.randf_range(1.0, 1.6), s.x, s.y, GROUND - 0.05, Color(0.9, 0.78, 0.45), 0.22)
		"forest":
			for s in _spots(id, 1.7, clampi(int(ar / 3.5), 3, 40), avoid):
				_tree(a, s.x, s.y, _rng.randf_range(0.8, 1.25))


func _house(a: Acc, x: float, y: float, s: float) -> void:
	var walls := [Color(0.95, 0.92, 0.85), Color(0.9, 0.82, 0.68), Color(0.85, 0.88, 0.92)]
	_box(a, Vector3(0.8 * s, 0.55 * s, 0.7 * s), x, y, GROUND, walls[_rng.randi() % walls.size()])
	_cyl(a, 0.0, 0.62 * s, 0.45 * s, x, y, GROUND + 0.55 * s, Color(0.72, 0.3, 0.22), 4)


func _palm(a: Acc, x: float, y: float) -> void:
	_cyl(a, 0.05, 0.08, 1.2, x, y, GROUND, Color(0.45, 0.32, 0.18), 5, Vector2(0.15, 0.1))
	_ball(a, 0.55, x + 0.12, y + 0.18, GROUND + 1.2, Color(0.2, 0.6, 0.28), 0.35)


func _church(a: Acc, x: float, y: float, s: float, base: float) -> void:
	_box(a, Vector3(0.9 * s, 0.8 * s, 1.5 * s), x, y, base, Color(0.95, 0.93, 0.88))
	_cyl(a, 0.0, 0.75 * s, 0.5 * s, x, y + 0.2 * s, base + 0.8 * s, Color(0.45, 0.45, 0.52), 4)
	_box(a, Vector3(0.5 * s, 1.5 * s, 0.5 * s), x, y - 0.65 * s, base, Color(0.95, 0.93, 0.88))
	_cyl(a, 0.0, 0.38 * s, 1.1 * s, x, y - 0.65 * s, base + 1.5 * s, Color(0.45, 0.45, 0.52), 4)
	_box(a, Vector3(0.05, 0.4 * s, 0.05), x, y - 0.65 * s, base + 2.6 * s, Color(1.0, 0.82, 0.32))


## Moonlit Palace, like the world map's, at any size.
func _palace(a: Acc, g: Acc, cx: float, cy: float, s: float) -> void:
	var stone := Color(0.94, 0.9, 0.82)
	var roof := Color(0.3, 0.45, 0.88)
	var gold := Color(1.0, 0.8, 0.3)
	_box(a, Vector3(2.4, 0.7, 1.6) * s, cx, cy, GROUND, stone)
	for ox in [-1.2, 1.2]:
		for oy in [-0.8, 0.8]:
			_cyl(a, 0.28 * s, 0.3 * s, 1.3 * s, cx + ox * s, cy + oy * s, GROUND, stone, 8)
			_cyl(a, 0.0, 0.38 * s, 0.65 * s, cx + ox * s, cy + oy * s, GROUND + 1.3 * s, roof, 8)
	_box(a, Vector3(1.0, 1.0, 0.8) * s, cx, cy, GROUND + 0.7 * s, stone)
	_cyl(a, 0.0, 0.72 * s, 0.85 * s, cx, cy, GROUND + 1.7 * s, gold, 4)
	_cyl(a, 0.03 * s, 0.03 * s, 1.1 * s, cx, cy, GROUND + 2.4 * s, Color(0.3, 0.3, 0.3), 4)
	_box(a, Vector3(0.55, 0.32, 0.03) * s, cx + 0.28 * s, cy, GROUND + 3.15 * s, gold)
	for w in [-0.6, 0.0, 0.6]:
		_box(g, Vector3(0.18, 0.22, 0.02) * s, cx + w * s, cy + 0.81 * s, GROUND + 0.3 * s, Color(1.0, 0.85, 0.5))


func _hourglass(a: Acc, g: Acc, hx: float, hy: float, s: float) -> void:
	var gold := Color(0.95, 0.75, 0.3)
	_cyl(a, 0.7 * s, 0.7 * s, 0.12 * s, hx, hy, GROUND, gold, 10)
	_cyl(a, 0.7 * s, 0.7 * s, 0.12 * s, hx, hy, GROUND + 2.0 * s, gold, 10)
	for k in 3:
		var ang := TAU * k / 3.0
		_cyl(a, 0.04 * s, 0.04 * s, 1.9 * s, hx + cos(ang) * 0.6 * s, hy + sin(ang) * 0.6 * s, GROUND + 0.1 * s, gold, 4)
	_cyl(g, 0.05 * s, 0.55 * s, 0.95 * s, hx, hy, GROUND + 0.12 * s, Color(0.35, 1.0, 0.45), 10)
	_cyl(g, 0.55 * s, 0.05 * s, 0.95 * s, hx, hy, GROUND + 1.05 * s, Color(0.3, 0.85, 0.4), 10)


## The big black excavator drawn in Baudet Desert.
func _excavator(a: Acc, x: float, y: float, s := 1.0) -> void:
	var body := Color(0.16, 0.16, 0.18)
	var trim := Color(0.95, 0.75, 0.2)
	_box(a, Vector3(2.0, 0.35, 1.3) * s, x, y, GROUND, Color(0.1, 0.1, 0.11))
	_box(a, Vector3(1.5, 0.7, 1.1) * s, x, y, GROUND + 0.35 * s, body)
	_box(a, Vector3(1.52, 0.08, 1.12) * s, x, y, GROUND + 0.8 * s, trim)
	_box(a, Vector3(0.6, 0.6, 0.6) * s, x - 0.4 * s, y - 0.15 * s, GROUND + 1.05 * s, Color(0.3, 0.45, 0.6))
	_cyl(a, 0.12 * s, 0.14 * s, 2.2 * s, x + 0.6 * s, y, GROUND + 0.9 * s, body, 6, Vector2(0.0, -0.9))
	_cyl(a, 0.1 * s, 0.12 * s, 1.6 * s, x + 2.3 * s, y, GROUND + 2.3 * s, body, 6, Vector2(0.0, 2.6))
	_box(a, Vector3(0.6, 0.45, 0.7) * s, x + 2.9 * s, y, GROUND, Color(0.25, 0.25, 0.27))


## Crayon cross-hatching between an outer ring and an inner patch (the Conurbation's outskirts).
func _hatch(acc: Acc, outer: PackedVector2Array, inner: PackedVector2Array, col: Color) -> void:
	var r := Rect2(outer[0], Vector2.ZERO)
	for q in outer:
		r = r.expand(q)
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x + fmod(y * 0.7, 0.9)
		while x < r.end.x:
			var c := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(c, outer) and not Geometry2D.is_point_in_polygon(c, inner):
				for d in [Vector2(0.28, 0.28), Vector2(0.28, -0.28)]:
					var side := Vector2(-d.y, d.x).normalized() * 0.035
					acc.quad(_w(c - d - side, GROUND + 0.01), _w(c + d - side, GROUND + 0.01), _w(c + d + side, GROUND + 0.01), _w(c - d + side, GROUND + 0.01), col, Vector3.UP)
			x += 0.9
		y += 0.9


func _crane(a: Acc, x: float, y: float) -> void:
	var c := Color(0.95, 0.5, 0.18)
	_box(a, Vector3(0.25, 3.0, 0.25), x, y, GROUND, c)
	_box(a, Vector3(0.2, 0.2, 3.0), x, y - 1.0, GROUND + 3.0, c)
	_box(a, Vector3(1.6, 0.2, 0.8), x, y + 0.6, 0.22, Color(0.45, 0.35, 0.28))


func _factory(a: Acc, x: float, y: float, s: float) -> void:
	var wall := Color(0.62, 0.62, 0.66)
	for i in 3:
		var ox := (i - 1) * 1.3 * s
		_box(a, Vector3(1.2 * s, 0.9 * s, 2.4 * s), x + ox, y, GROUND, wall)
		_box(a, Vector3(1.2 * s, 0.08, 1.4 * s), x + ox, y - 0.3 * s, GROUND + 1.15 * s, Color(0.4, 0.42, 0.48), 0.0)
		_box(a, Vector3(0.06, 0.45 * s, 2.4 * s), x + ox + 0.55 * s, y, GROUND + 0.9 * s, Color(0.75, 0.85, 0.95))
	for i in 3:
		var cx := x + (i - 1) * 1.1 * s
		_cyl(a, 0.2 * s, 0.24 * s, 2.6 * s, cx, y + 1.6 * s, GROUND, Color(0.5, 0.36, 0.3), 8)
		_ball(a, 0.35 * s, cx + 0.2, y + 1.6 * s, GROUND + 2.9 * s, Color(0.72, 0.72, 0.75))
		_ball(a, 0.5 * s, cx + 0.5, y + 1.4 * s, GROUND + 3.5 * s, Color(0.8, 0.8, 0.82))


func _hawthorne(a: Acc, g: Acc) -> void:
	var h := _region_h("hawthorne")
	var cracks := [[Vector2(84, 10), Vector2(90, 16), Vector2(88, 24), Vector2(95, 30)],
		[Vector2(100, 12), Vector2(104, 20), Vector2(110, 22), Vector2(114, 30)],
		[Vector2(91, 40), Vector2(98, 44), Vector2(105, 42), Vector2(112, 48)],
		[Vector2(114, 8), Vector2(118, 14), Vector2(117, 20)]]
	for path in cracks:
		for i in path.size() - 1:
			var p: Vector2 = path[i]
			var q: Vector2 = path[i + 1]
			var mid := (p + q) * 0.5
			var ang := -atan2(q.y - p.y, q.x - p.x)
			var ln := p.distance_to(q) + 0.4
			_box(a, Vector3(ln, 0.06, 1.3), mid.x, mid.y, h - 0.02, Color(0.08, 0.05, 0.1), ang)
			_box(g, Vector3(ln, 0.05, 0.45), mid.x, mid.y, h + 0.02, Color(0.75, 0.35, 1.0), ang)
	for s in _spots("hawthorne", 6.0, 12, []):
		_cyl(a, 2.2, 2.4, 0.04, s.x, s.y, h, Color("#4A2A70"), 9)
	for s in _spots("hawthorne", 3.0, 30, [[84, 10, 1.5]]):
		if _rng.randf() < 0.5:
			_ball(a, _rng.randf_range(0.5, 1.0), s.x, s.y, h, Color(0.25, 0.2, 0.28), 0.6)
		else:
			_cyl(a, 0.04, 0.12, 1.6, s.x, s.y, h, Color(0.2, 0.16, 0.2), 5)
			_cyl(a, 0.01, 0.06, 0.7, s.x, s.y, h + 0.9, Color(0.2, 0.16, 0.2), 4, Vector2(0.0, 0.8))


func _build_boats() -> void:
	var acc := Acc.new()
	for b in MD.BOATS:
		var p := MD.at(Vector2(b[0], b[1]))
		var rot := deg_to_rad(b[3])
		var start := acc.v.size()
		match b[2]:
			"cargo":
				_box(acc, Vector3(5.0, 0.5, 1.2), p.x, p.y, -0.1, Color(0.2, 0.25, 0.45), rot)
				var cols := [Color(0.85, 0.3, 0.2), Color(0.25, 0.6, 0.35), Color(0.95, 0.75, 0.25)]
				for i in 4:
					var off := Vector2(cos(rot), -sin(rot)) * (i - 1.8) * 0.9
					_box(acc, Vector3(0.8, 0.4, 0.9), p.x + off.x, p.y + off.y, 0.4, cols[i % 3], rot)
				var bridge := Vector2(cos(rot), -sin(rot)) * 2.0
				_box(acc, Vector3(0.6, 0.8, 1.0), p.x + bridge.x, p.y + bridge.y, 0.4, Color(0.95, 0.95, 0.95), rot)
			"ship", "ferry":
				_box(acc, Vector3(2.4, 0.4, 0.8), p.x, p.y, -0.05, Color(0.95, 0.95, 0.95) if b[2] == "ferry" else Color(0.25, 0.25, 0.3), rot)
				_box(acc, Vector3(1.2, 0.4, 0.6), p.x, p.y, 0.35, Color(0.9, 0.9, 0.92), rot)
				_cyl(acc, 0.12, 0.12, 0.4, p.x, p.y, 0.75, Color(0.85, 0.25, 0.2), 6)
			"sail":
				_box(acc, Vector3(1.4, 0.3, 0.5), p.x, p.y, -0.05, Color(0.95, 0.95, 0.9), rot)
				_cyl(acc, 0.03, 0.03, 1.6, p.x, p.y, 0.25, Color(0.4, 0.3, 0.2), 4)
				_box(acc, Vector3(0.7, 1.2, 0.03), p.x + 0.35 * cos(rot), p.y - 0.35 * sin(rot), 0.45, Color(0.98, 0.98, 1.0), rot)
			"kayak":
				_box(acc, Vector3(1.0, 0.18, 0.28), p.x, p.y, -0.02, Color(0.95, 0.75, 0.2), rot)
			_:
				_box(acc, Vector3(1.2, 0.3, 0.5), p.x, p.y, -0.05, Color(0.15, 0.15, 0.18) if b[2] != "speed" else Color(0.85, 0.2, 0.2), rot)
				_box(acc, Vector3(0.5, 0.3, 0.4), p.x, p.y, 0.25, Color(0.9, 0.9, 0.92), rot)
		# the boats were too small to see: grow each one around its own spot
		var k := 1.4 if b[2] == "cargo" else 2.2
		var wp := _w(p, 0.0)
		for i in range(start, acc.v.size()):
			acc.v[i] = wp + (acc.v[i] - wp) * k
	boats = Node3D.new()
	add_child(boats)
	_mi(boats, acc.build(), m_prop)


# ---------- labels ----------

func _build_region_labels() -> void:
	for id in MD.KINGDOMS:
		var info: Dictionary = MD.KINGDOMS[id]
		var tier := 1.3 if info["side"] in ["hawthorne", "sea"] else (1.0 if info["side"] == "city" or info.has("codex") else 0.78)
		var l := _make_label(String(info["name"]).to_upper(), MD.at(info["lab"]), 2.0)
		l.pixel_size *= tier
		labels[id] = l
	for d in MD.DECOR_LABELS:
		var l := _make_label(d[0], MD.at(d[1]), 0.6)
		l.modulate = Color(CREAM, 0.7)
		l.font_size = 44


func _make_label(text: String, at: Vector2, y: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 52
	l.outline_size = 14
	l.modulate = CREAM
	l.outline_modulate = Color("#3A2A1A")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.0003
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.position = _w(at, y)
	add_child(l)
	return l


func _always_named(id: String) -> bool:
	var side: String = MD.KINGDOMS[id]["side"]
	return side in ["city", "hawthorne", "sea"] or MD.KINGDOMS[id].has("codex")


func _update_labels() -> void:
	var near := dist < LABEL_NEAR
	if near == _near:
		return
	_near = near
	for id in labels:
		(labels[id] as Label3D).visible = near or _always_named(id) or id == selected


func _process(delta: float) -> void:
	super._process(delta)
	_update_labels()
	if boats:
		boats.position.y = sin(Time.get_ticks_msec() * 0.0012) * 0.06


# ---------- selection and picking ----------

func select(id: String) -> void:
	if id != "" and not places.has(id):
		id = ""
	selected = id
	var acc := Acc.new()
	if id != "" and patches.has(id):
		for p in patches[id]:
			if Geometry2D.triangulate_polygon(p).is_empty():
				continue
			_extrude(acc, p, _region_h(id) + 0.3, _region_col(id, alliances).lightened(0.1), 0.3)
			_stitch(acc, p, _region_h(id) + 0.312)
	sel_mi.mesh = acc.build()
	_near = not _near  # force a label refresh so the picked name always shows
	_update_labels()
	if ui:
		ui.queue_redraw()


func _apply_looks() -> void:
	if alliances != _key_built:
		_key_built = alliances
		land_mi.mesh = _build_land(alliances)
		select(selected)


func pick(p: Vector2) -> String:
	var mp = _hit(cam.project_ray_origin(p), cam.project_ray_normal(p), GROUND)
	if mp == null:
		return ""
	for id in pieces:
		for poly in pieces[id]:
			if Geometry2D.is_point_in_polygon(mp, poly):
				return id
	if Geometry2D.is_point_in_polygon(mp, sea_poly):
		return "glimmora"
	return ""


func recentre() -> void:
	want_target = Vector3(0, 0, 5)
	want_dist = max_d
	want_yaw = 0.0


# ---------- bot test (SOFO_LEVEL=moonlitmap SOFO_MAPTEST=1) ----------

func run_test() -> void:
	await get_tree().create_timer(0.8).timeout
	var fails := []
	for id in MD.KINGDOMS:
		if not labels.has(id):
			fails.append("no label " + id)
		if not MD.KINGDOMS[id].get("water", false) and (patches.get(id, []) as Array).is_empty():
			fails.append("no land " + id)
	var tris := 0
	var meshes := 0
	for n in find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = n.mesh
		if m and m.get_surface_count() > 0:
			meshes += 1
			tris += (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	var n_labels := labels.size() + MD.DECOR_LABELS.size()
	print("MAPTEST moonlit meshes=%d labels=%d tris=%d" % [meshes, n_labels, tris])
	if meshes + n_labels > 60:
		fails.append("too many draw calls")
	if tris > 50000:
		fails.append("too many triangles")
	for b in MD.BOATS:
		if not Geometry2D.is_point_in_polygon(MD.at(Vector2(b[0], b[1])), sea_poly) and b[2] != "cargo":
			fails.append("boat on land at %s" % [b])
	intro_t = -1.0
	want_yaw = 0.0
	yaw = 0.0
	for id in MD.KINGDOMS:
		want_target = _w(centres[id], 0.0)
		target = want_target
		want_dist = 30.0
		dist = 30.0
		_cam_update(0.0)
		var sp := cam.unproject_position(_w(centres[id], GROUND))
		_touch(true, sp)
		_touch(false, sp)
		if selected != id:
			fails.append("tap on %s picked '%s'" % [id, selected])
	var c := get_viewport().get_visible_rect().size * 0.5
	var t0 := want_target
	_touch(true, c)
	_drag(c + Vector2(80, 0))
	_drag(c + Vector2(160, 0))
	_touch(false, c + Vector2(160, 0))
	if want_target.distance_to(t0) < 1.0:
		fails.append("pan did nothing")
	var d0 := want_dist
	_touch(true, c - Vector2(50, 0))
	_touch(true, c + Vector2(50, 0))
	_drag(c + Vector2(150, 0))
	_touch(false, c + Vector2(150, 0))
	_touch(false, c - Vector2(50, 0))
	if want_dist >= d0:
		fails.append("pinch did not zoom in")
	alliances = true
	_apply_looks()
	alliances = false
	_apply_looks()
	var shot: String = main.env("SOFO_SHOT") if main else ""
	if shot != "":
		select("")
		recentre()
		target = Vector3.ZERO
		dist = max_d
		_cam_update(0.0)
		await get_tree().create_timer(0.6).timeout
		main._save_shot(shot)
		want_target = _w(Vector2(33, 78), 0.0)
		want_dist = 30.0
		select("glenwood")
		await get_tree().create_timer(1.5).timeout
		main._save_shot(shot.replace(".png", "-glenwood.png"))
		want_target = _w(Vector2(80, 30), 0.0)
		want_dist = 45.0
		want_yaw = 0.5
		select("")
		await get_tree().create_timer(1.5).timeout
		main._save_shot(shot.replace(".png", "-sea.png"))
		want_target = _w(Vector2(100, 66), 0.0)
		want_dist = 32.0
		want_yaw = -0.3
		await get_tree().create_timer(1.5).timeout
		main._save_shot(shot.replace(".png", "-east.png"))
	if fails.is_empty():
		print("MAPTEST OK")
	else:
		print("MAPTEST FAIL: ", ", ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
