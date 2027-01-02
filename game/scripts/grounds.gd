extends RefCounted
## Behind Glenwood castle (free roam only): the terrace, the Potion Garden, the Glasshouse and the lake, laid out on the line from the North Turret to
## the water. Out of the conservatory, or round either end of the palace. Twelve beds, one for every plant anybody brews with: the six hardy ones
## outdoors in the west, the six from Balaria and Orlov under glass in the east. What grows here grows more slowly than it does in the wild.

const Land := preload("res://scripts/land6.gd")
const F := "glenwood"
const BACK := -294.0
const MID := -341.0  # the middle of the garden, north to south
const POOL := Vector3(0, 0, MID)
const STONE := Color(0.86, 0.81, 0.71)
const PALE := Color(0.74, 0.69, 0.59)
const STEEL := Color(0.10, 0.13, 0.13)
const COPPER := Color(0.416, 0.612, 0.502)
## [plant, x, z, how many times longer than in the wild it takes to grow back]
const BEDS := [
	["moonpetal", -23.0, -328.0, 1.0], ["emberroot", -38.0, -328.0, 1.0], ["frostmint", -53.0, -328.0, 1.0],
	["sunthistle", -23.0, -354.0, 1.6], ["ironfern", -38.0, -354.0, 1.6], ["bellcap", -53.0, -354.0, 1.6],
	["kelpcurl", 27.0, -332.0, 1.6], ["pearlbud", 38.0, -332.0, 1.6], ["saltstar", 49.0, -332.0, 1.6],
	["wolfmoss", 27.0, -350.0, 5.0], ["ghostcap", 38.0, -350.0, 5.0], ["dragonthorn", 49.0, -350.0, 5.0],
]
const HOUSE := Rect2(18.0, -360.0, 40.0, 38.0)  # the Glasshouse: x, z, width, depth

var ch
var land
var st := SurfaceTool.new()
var glass := SurfaceTool.new()
var L
var gravel: Material = Perf.surface("dirt", Color(0.80, 0.72, 0.58), 0.9)
var young := [[], []]  # outdoors, under glass


func _init(chapter) -> void:
	ch = chapter
	land = ch.land
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)


func bar(size: Vector3, at: Vector3, col := STONE, kind := 0.35, hard := true) -> void:
	CastleKit.block(st, size, at, col, kind)
	if hard:
		land.block(size, at)


func path(x: float, z: float, w: float, d: float, h := 0.03) -> void:
	ch._box(F, Vector3(w, 0.06, d), Vector3(x, h - 0.03, z), gravel, false)


func build() -> void:
	L = load("res://scripts/palace_life.gd").new(ch)
	L.rng.seed = 2027
	_terrace()
	_garden()
	_glasshouse()
	_lake()
	_trees()
	_young()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = CastleKit.material()
	ch.floors[F].add_child(mi)
	L._flush()


func _terrace() -> void:
	ch._box(F, Vector3(124, 0.06, 15), Vector3(0, 0.01, BACK - 7.5), land.m("cobble"), false)
	# a low wall along its edge, open at the three ways down to the garden, an urn on every pier
	for run in [[-62.0, -42.0], [-34.0, -5.0], [5.0, 34.0], [51.0, 62.0]]:
		var a: float = run[0]
		var b: float = run[1]
		bar(Vector3(b - a, 0.7, 0.5), Vector3((a + b) * 0.5, 0.35, BACK - 15.0))
		bar(Vector3(b - a + 0.2, 0.14, 0.7), Vector3((a + b) * 0.5, 0.77, BACK - 15.0), STONE, 0.35, false)
		for x in [a, b]:
			bar(Vector3(0.9, 1.15, 0.9), Vector3(x, 0.575, BACK - 15.0))
			bar(Vector3(1.1, 0.14, 1.1), Vector3(x, 1.2, BACK - 15.0), STONE, 0.35, false)
			var urn := SphereMesh.new()
			urn.radius = 0.42
			urn.height = 0.8
			urn.radial_segments = 14
			urn.rings = 7
			CastleKit.add_mesh(st, urn, Transform3D(Basis(), Vector3(x, 1.62, BACK - 15.0)), COPPER, 0.75)


func _garden() -> void:
	var top := BACK - 15.0
	# gravel: the long walk from the turret to the lake, a way down from each end of the terrace, and the cross walks
	path(0, (top - 364.0) * 0.5, 7.0, top + 364.0)
	path(-46.0, (top - 364.0) * 0.5 + 4.0, 3.4, top + 356.0)
	path(-30.5, MID, 3.4, 42.0)
	path(42.5, (top - 322.0) * 0.5, 4.0, top + 322.0)
	path(0, MID, 126.0, 4.0, 0.035)
	path(0, -317.0, 126.0, 4.0, 0.035)
	path(0, -364.0, 126.0, 4.0, 0.035)
	for s in [-1.0, 1.0]:
		path(s * 62.5, MID, 3.0, 51.0)
	# the round pool in the middle, the moon standing in it
	var ring := CylinderMesh.new()
	ring.top_radius = 11.0
	ring.bottom_radius = 11.0
	ring.height = 0.06
	ring.radial_segments = 48
	var floor_ := MeshInstance3D.new()
	floor_.mesh = ring
	floor_.material_override = gravel
	ch.floors[F].add_child(floor_)
	floor_.position = POOL + Vector3(0, 0.02, 0)
	var n := 24
	for i in n:
		var a := TAU * i / n
		var b := Basis(Vector3.UP, a)
		var bm := BoxMesh.new()
		bm.size = Vector3(TAU * 6.2 / n + 0.1, 0.62, 0.7)
		CastleKit.add_mesh(st, bm, Transform3D(b, POOL + b * Vector3(0, 0.31, 6.2)), STONE, 0.35)
	var pool := CylinderShape3D.new()
	pool.radius = 6.5
	pool.height = 3.0
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = pool
	body.add_child(cs)
	ch.floors[F].add_child(body)
	body.position = POOL + Vector3(0, 0.0, 0)
	var disc := CylinderMesh.new()
	disc.top_radius = 6.0
	disc.bottom_radius = 6.0
	disc.height = 0.04
	disc.radial_segments = 40
	var water := MeshInstance3D.new()
	water.mesh = disc
	water.material_override = land.m("pool")
	ch.floors[F].add_child(water)
	water.position = POOL + Vector3(0, 0.44, 0)
	_moon_dial(POOL + Vector3(0, 0.4, 0))
	for b in BEDS:
		if b[1] < 0.0:
			_bed(b, 10.0, 15.0)
	# clipped hedges shut the garden in, open where the walks go through
	for s in [-1.0, 1.0]:
		for z in [[-319.5, 19.0], [-343.5, 18.5]]:
			ch._hedge(F, Vector3(z[1] * 1.0, 1.7, 1.1), Vector3(s * 65.0, 0, z[0] - z[1] * 0.5), PI * 0.5)
	for s in [-1.0, 1.0]:
		for x in [[13.0, 4.0], [13.0, -4.0]]:  # four clipped drums round the pool
			var drum := CylinderMesh.new()
			drum.top_radius = 1.1
			drum.bottom_radius = 1.2
			drum.height = 1.9
			drum.radial_segments = 20
			var mi := MeshInstance3D.new()
			mi.mesh = drum
			mi.material_override = Nature.hedge_mat()
			ch.floors[F].add_child(mi)
			mi.position = Vector3(s * 9.2, 0.95, MID + x[1] * 2.1)
			land.block(Vector3(1.9, 2, 1.9), mi.position)
	# benches looking at the water
	for s in [-1.0, 1.0]:
		for z in [-7.4, 7.4]:
			var p := Vector3(s * 7.0, 0, MID + z * 1.28)
			bar(Vector3(2.2, 0.12, 0.6), p + Vector3(0, 0.46, 0), PALE)
			for q in [-0.8, 0.8]:
				bar(Vector3(0.2, 0.42, 0.5), p + Vector3(q, 0.21, 0), STONE, 0.35, false)


## The moon on its edge in the pool, copper gone green round a pale stone disc: it tells the time by its shadow, if there's any sun.
func _moon_dial(at: Vector3) -> void:
	var foot := CylinderMesh.new()
	foot.top_radius = 0.7
	foot.bottom_radius = 1.0
	foot.height = 1.4
	foot.radial_segments = 20
	CastleKit.add_mesh(st, foot, Transform3D(Basis(), at + Vector3(0, 0.6, 0)), STONE, 0.35)
	var c := at + Vector3(0, 3.6, 0)
	var k := 36
	for i in k:  # a crescent: thick at the bottom, gone at the top
		var a := TAU * (i + 0.5) / k
		var fat := 0.12 + 0.62 * pow(0.5 - 0.5 * cos(a), 1.3)
		var r := 2.3 - fat * 0.5
		var bm := BoxMesh.new()
		bm.size = Vector3(TAU * 2.3 / k + 0.06, fat, 0.5)
		CastleKit.add_mesh(st, bm, Transform3D(Basis(Vector3.BACK, a), c + Basis(Vector3.BACK, a) * Vector3(0, r, 0)), COPPER, 0.75)
	var ball := SphereMesh.new()
	ball.radius = 0.9
	ball.height = 1.8
	ball.radial_segments = 24
	ball.rings = 12
	CastleKit.add_mesh(st, ball, Transform3D(Basis(), c + Vector3(0, 0.3, 0)), STONE, 0.35)


## A raised bed of one plant: stone kerb, dark earth, its name on a slate.
func _bed(b: Array, w: float, d: float) -> void:
	var at := Vector3(b[1], 0, b[2])
	for s in [-1.0, 1.0]:
		bar(Vector3(w, 0.34, 0.36), at + Vector3(0, 0.17, s * (d * 0.5 - 0.18)), STONE, 0.35, false)
		bar(Vector3(0.36, 0.34, d - 0.72), at + Vector3(s * (w * 0.5 - 0.18), 0.17, 0), STONE, 0.35, false)
	ch._box(F, Vector3(w - 0.6, 0.3, d - 0.6), at + Vector3(0, 0.13, 0), land.m("mud"), false)
	# low enough to step up on, so you can walk in among them
	var step := BoxShape3D.new()
	step.size = Vector3(w, 0.24, d)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = step
	body.add_child(cs)
	ch.floors[F].add_child(body)
	body.position = at + Vector3(0, 0.12, 0)
	var rows := int(d / 1.9)
	var cols := int(w / 1.5)
	for i in rows:  # rows of young ones nobody picks yet, and the grown ones among them
		for k in cols:
			var p := at + Vector3(-w * 0.5 + 1.0 + k * (w - 2.0) / maxf(1.0, cols - 1), 0.26, -d * 0.5 + 1.1 + i * (d - 2.2) / maxf(1.0, rows - 1))
			var grown := Basis(Vector3.UP, p.x * 2.3 + p.z * 1.7).scaled(Vector3.ONE * (0.55 + 0.25 * absf(sin(p.x * 3.1 + p.z))))
			(young[1 if at.x > 0.0 else 0] as Array).append(Transform3D(grown, p))
	for q in [Vector2(0, 0), Vector2(-0.30, -0.30), Vector2(0.30, 0.30), Vector2(-0.30, 0.30), Vector2(0.30, -0.30)]:
		if b[3] > 2.0 and q.x > 0.0:
			continue  # the rare ones: three to a bed
		ch.grow_plant(b[0], at + Vector3(q.x * w, 0.28, q.y * d), b[3])
	var near := 1.0 if at.z < MID else -1.0
	var post := at + Vector3(0, 0, near * (d * 0.5 + 0.5))
	bar(Vector3(1.5, 0.62, 0.08), post + Vector3(0, 0.72, 0), Color(0.13, 0.15, 0.17), 0.0, false)
	bar(Vector3(0.08, 0.6, 0.06), post + Vector3(0, 0.3, 0), STEEL, 0.0, false)
	for side in [0.0, PI]:
		var l := Label3D.new()
		l.text = (ch.R.PLANTS[b[0]]["name"] as String).to_upper()
		l.font = Letters.head()
		l.font_size = 40
		l.pixel_size = 0.0042
		l.modulate = Color(0.95, 0.90, 0.78)
		l.outline_size = 0
		l.visibility_range_end = 26.0
		ch.floors[F].add_child(l)
		l.position = post + Vector3(0, 0.72, 0.05 * cos(side))
		l.rotation.y = side


func _glasshouse() -> void:
	var x0 := HOUSE.position.x
	var x1 := x0 + HOUSE.size.x
	var z0 := HOUSE.position.y
	var z1 := z0 + HOUSE.size.y
	var eave := 5.0
	var ridge := 9.5
	var cx := (x0 + x1) * 0.5
	ch._box(F, Vector3(HOUSE.size.x, 0.06, HOUSE.size.y), Vector3(cx, 0.03, (z0 + z1) * 0.5), land.m("cobble"), false)
	# a knee wall of stone, doors in the middle of the south, west and north sides
	var gap := 2.0
	var side := func(a: Vector3, b: Vector3, door: float) -> void:
		var d := (b - a).normalized()
		var run := a.distance_to(b)
		for seg in ([[0.0, door - gap], [door + gap, run]] if door > 0.0 else [[0.0, run]]):
			var mid: Vector3 = a + d * (seg[0] + seg[1]) * 0.5
			var l: float = seg[1] - seg[0]
			bar(Vector3(absf(d.x) * l + 0.5, 0.8, absf(d.z) * l + 0.5), mid + Vector3(0, 0.4, 0))
			land.block(Vector3(absf(d.x) * l + 0.3, eave, absf(d.z) * l + 0.3), mid + Vector3(0, eave * 0.5, 0))
			_pane(a + d * seg[0] + Vector3(0, 0.8, 0), a + d * seg[1] + Vector3(0, 0.8, 0), a + d * seg[1] + Vector3(0, eave, 0), a + d * seg[0] + Vector3(0, eave, 0))
			var m := int(round(l / 2.2))
			for i in m + 1:
				bar(Vector3(0.10, eave - 0.8, 0.10), a + d * lerpf(seg[0], seg[1], float(i) / m) + Vector3(0, 0.8 + (eave - 0.8) * 0.5, 0), STEEL, 0.0, false)
			bar(Vector3(absf(d.x) * l + 0.08, 0.08, absf(d.z) * l + 0.08), mid + Vector3(0, 3.1, 0), STEEL, 0.0, false)
		bar(Vector3(absf(d.x) * run + 0.2, 0.2, absf(d.z) * run + 0.2), (a + b) * 0.5 + Vector3(0, eave, 0), STEEL, 0.0, false)
	side.call(Vector3(x0, 0, z1), Vector3(x1, 0, z1), 42.5 - x0)
	side.call(Vector3(x0, 0, z0), Vector3(x1, 0, z0), 42.5 - x0)
	side.call(Vector3(x0, 0, z0), Vector3(x0, 0, z1), MID - z0)
	side.call(Vector3(x1, 0, z0), Vector3(x1, 0, z1), -1.0)
	# the roof: a curved back like an old palm house, ribs every 3.8 m
	var bow := func(t: float) -> Vector3:  # 0 at the west eave, 1 at the east
		var a := PI * (1.0 - t)
		return Vector3(cx + cos(a) * HOUSE.size.x * 0.5, eave + sin(a) * (ridge - eave), 0)
	for k in 12:
		var a: Vector3 = bow.call(k / 12.0)
		var b: Vector3 = bow.call((k + 1) / 12.0)
		_pane(a + Vector3(0, 0, z1), b + Vector3(0, 0, z1), b + Vector3(0, 0, z0), a + Vector3(0, 0, z0))
		var ang := atan2(b.y - a.y, b.x - a.x)
		for i in 11:
			var bm := BoxMesh.new()
			bm.size = Vector3(a.distance_to(b) + 0.06, 0.16, 0.12)
			CastleKit.add_mesh(st, bm, Transform3D(Basis(Vector3.BACK, ang), (a + b) * 0.5 + Vector3(0, 0, lerpf(z0, z1, i / 10.0))), STEEL, 0.0)
		if k > 0:
			bar(Vector3(0.10, 0.10, HOUSE.size.y), a + Vector3(0, 0, (z0 + z1) * 0.5), STEEL, 0.0, false)
		for z in [z0, z1]:  # the two gable ends
			_tri(a + Vector3(0, 0, z), b + Vector3(0, 0, z), Vector3(b.x, eave, z), Vector3(a.x, eave, z))
			bar(Vector3(0.08, a.y - eave + 0.01, 0.08), Vector3(a.x, (a.y + eave) * 0.5, z), STEEL, 0.0, false)
	bar(Vector3(0.5, 0.35, HOUSE.size.y + 0.6), Vector3(cx, ridge + 0.1, (z0 + z1) * 0.5), COPPER, 0.75, false)
	var mi := MeshInstance3D.new()
	mi.mesh = glass.commit()
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.70, 0.86, 0.84, 0.15)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.08
	gm.metallic_specular = 0.9
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep", true)
	ch.floors[F].add_child(mi)
	for b in BEDS:
		if b[1] > 0.0:
			_bed(b, 7.0, 11.0)
	# palms in the corners, where the roof is lowest and it's warmest
	for q in [Vector3(x0 + 1.8, 0, z0 + 1.8), Vector3(x1 - 1.8, 0, z0 + 1.8), Vector3(x0 + 1.8, 0, z1 - 1.8), Vector3(x1 - 1.8, 0, z1 - 1.8)]:
		var palm := MeshInstance3D.new()
		palm.mesh = Manor.mesh("palm")
		palm.material_override = Bank.material()
		ch.floors[F].add_child(palm)
		palm.position = q
		palm.scale = Vector3.ONE * 1.5
		land.block(Vector3(1.1, 2, 1.1), q + Vector3(0, 1, 0))


func _pane(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(a, b, c, d)


func _tri(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b - a).cross(d - a).normalized()
	for p in [a, c, b, a, d, c]:
		glass.set_normal(n)
		glass.add_vertex(p)


func _lake() -> void:
	var z := -379.0
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 21)
	water.mesh = pm
	water.material_override = land.m("pool")
	ch.floors[F].add_child(water)
	water.position = Vector3(0, 0.10, z - 1.0)
	# a stone edge along the garden side, the jetty at the end of the long walk
	for s in [-1.0, 1.0]:
		bar(Vector3(72.5, 0.34, 0.8), Vector3(s * 38.75, 0.17, z + 10.0))
		land.block(Vector3(72.5, 3, 0.6), Vector3(s * 38.75, 1.5, z + 9.6))
		land.block(Vector3(0.4, 3, 11.0), Vector3(s * 2.3, 1.5, z + 4.6))
		land.block(Vector3(0.6, 3, 24.0), Vector3(s * 75.2, 1.5, z))
		bar(Vector3(0.8, 0.34, 21.0), Vector3(s * 75.0, 0.17, z - 1.0), STONE, 0.35, false)
	land.block(Vector3(5, 3, 0.4), Vector3(0, 1.5, z - 1.0))
	ch._box(F, Vector3(4.2, 0.22, 11.4), Vector3(0, 0.20, z + 4.6), land.m("planks"), true)
	for k in 4:
		for s in [-1.0, 1.0]:
			bar(Vector3(0.24, 1.3, 0.24), Vector3(s * 2.15, 0.55, z + 9.4 - k * 3.3), Color(0.30, 0.21, 0.14), 0.85, false)


func _young() -> void:
	var sc: Node = (load("res://assets/nature/Fern_1.gltf") as PackedScene).instantiate()
	var src: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	for part in young:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src.mesh
		mm.instance_count = part.size()
		for i in part.size():
			mm.set_instance_transform(i, part[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 95.0
		ch.floors[F].add_child(mi)
	sc.free()


func _trees() -> void:
	var tree := func(kind: String, x: float, z: float, s: float) -> void:
		ch._prop(F, "nature/%s.gltf" % kind, Vector3(x, 0, z), x * 1.3 + z, s)
		ch._cyl(F, 0.32, 0.4, 3.0, Vector3(x, 1.5, z), land.m("bark"), 7)
	# an avenue down each side of the garden, and woods closing off the ends of the lake
	for s in [-1.0, 1.0]:
		for i in 7:
			tree.call("CommonTree_2", s * 72.0, -302.0 - i * 10.4, 1.5 + 0.1 * (i % 3))
		for q in [[92, -300], [104, -318], [88, -336], [112, -344], [96, -360], [118, -376], [86, -382], [132, -306], [128, -330], [134, -362], [106, -388]]:
			tree.call("CommonTree_2" if (q[0] + q[1]) % 3 else "Pine_1", s * q[0], q[1], 1.5)
