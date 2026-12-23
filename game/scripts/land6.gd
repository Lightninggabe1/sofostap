extends RefCounted
## Chapter 6's map (design/chapter6-plan.md, section 2): one connected stretch of Glenwood, north
## to south: the rebuilt palace, the village on the slope, the stream and its stone bridge, the
## farm fields cut by three hedgerows, and Glenwood Forest with Wilden's camp in its edge.
## Everything is in sight of everything else; the palace keep shows from the forest.
## North is -Z. One area ("glenwood"), its origin at the world origin.

const F := "glenwood"

# where things are (world x, z)
const PALACE := Vector3(0, 0, -165)
const GATE_Z := -149.0  # the palace's south wall and gate
const VILLAGE := Vector3(0, 0, -100)
const GREEN := Vector3(-20, 0, -98.5)  # the village green and its well (north of the lane)
const CHAPEL := Vector3(30, 0, -112)
const STREAM_Z := -42.0
const BRIDGE_HALF := 5.0  # the bridge is 10 m wide, on the road
const FORDS := [-72.0, 72.0]  # shallow crossings either side
const HEDGES := [72.0, 36.0, 2.0]  # the three hedgerows, front (south) to back
const HEDGE_GAPS := [0.0, -46.0, 46.0, -88.0, 88.0]  # gateways through each hedge
const MILL := Vector3(-62, 0, 46)
const MILL_TOP := 10.0  # the mill's gallery floor
const FARM := Vector3(-84, 0, 18)
const FIREBREAK := [Vector3(-82, 0, 54), Vector3(-30, 0, 54), Vector3(30, 0, 54), Vector3(82, 0, 54)]
const FOREST_Z := 112.0  # the treeline
const CAMP := Vector3(0, 0, 148)
const TENT := Vector3(28, 0, 160)  # Hask's grand tent
const DRUMS := Vector3(-26, 0, 150)  # the drum stage
const COOKERY := Vector3(48, 0, 146)
const PINE := Vector3(-56, 0, 120)  # Hedwig's lookout pine
const CATAPULTS := [Vector3(-44, 0, 126), Vector3(12, 0, 130), Vector3(52, 0, 124)]
const MUD_BANK := Vector3(-34, 0, 112)  # where Lasagna slides out of the forest
const FOREST_HIDE := Vector3(-98, 0, 116)  # where the forest team starts, in the ferns
const RAI := Vector3(0, 0, 62)  # Rai's banner behind the front hedge
const THUMP_FIELD := Vector3(0, 0, -16)  # between the bridge and the back hedge
const LANTERNS := {
	"gate": Vector3(6, 0, -141),
	"green": Vector3(-11, 0, -94),
	"bridge": Vector3(9, 0, -50),
	"mill": Vector3(-52, 0, 38),
	"forest": Vector3(-88, 0, 106),
}
## Things Colonel Thump's beetle can slam into (centre, radius): haystacks, the cart, the
## bridge piers and the old stone byre.
const CRASH := [
	[Vector3(-15, 0, -12), 2.2], [Vector3(16, 0, -20), 2.2], [Vector3(-8, 0, -26), 2.0],
	[Vector3(22, 0, -4), 2.0], [Vector3(-26, 0, -2), 2.6], [Vector3(-6.5, 0, -34), 1.6],
	[Vector3(6.5, 0, -34), 1.6], [Vector3(30, 0, -22), 3.0],
]

var ch  # chapter6.gd
var mats := {}
var wheat_boxes: Array = []  # Rect2 (x, z) of every wheat block, for the stalk fringe


func _init(chapter) -> void:
	ch = chapter


func m(key: String) -> Material:
	if mats.has(key):
		return mats[key]
	var out: Material
	match key:
		"grass":
			out = Perf.surface("grass", Color(0.36, 0.44, 0.26), 0.95)
		"mud":
			out = Perf.surface("dirt", Color(0.36, 0.28, 0.2), 0.7)
		"road":
			out = Perf.surface("dirt", Color(0.48, 0.4, 0.3), 0.85)
		"cobble":
			out = Perf.surface("cobble", Color(0.55, 0.53, 0.5), 0.8)
		"stone":
			out = Perf.surface("rock", Color(0.66, 0.64, 0.6), 0.9)
		"ashlar":
			out = Perf.surface("ashlar", Color(0.74, 0.72, 0.68), 0.85)
		"planks":
			out = Perf.surface("planks", Color(0.46, 0.34, 0.24), 0.85)
		"plaster":
			out = Perf.surface("plaster", Color(0.88, 0.84, 0.76), 0.9)
		"thatch":
			out = Perf.surface("dirt", Color(0.62, 0.5, 0.3), 0.95)
		"roof_blue":
			out = Plush.fabric(Color(0.3, 0.36, 0.7))
		"wheat":
			out = Nature.wheat_mat()
		"stubble":
			out = Perf.mat(Color(0.5, 0.44, 0.28), 0.95)
		"hedge":
			out = Nature.hedge_mat()
		"water":
			out = Nature.water_mat(Color(0.07, 0.2, 0.26), Color(0.26, 0.46, 0.48), Vector2(0.09, 0.0), 8.0, Vector2(0, STREAM_Z))
		"pool":
			out = Nature.water_mat(Color(0.08, 0.22, 0.28), Color(0.3, 0.5, 0.52), Vector2(0.015, 0.01))
		"bark":
			out = Perf.mat(Color(0.3, 0.22, 0.15), 0.95)
		"moss":
			out = Perf.mat(Color(0.28, 0.4, 0.18), 0.95)
		"leaf":
			out = Plush.fabric(Color(0.32, 0.5, 0.22))
		"leaf_dark":
			out = Plush.fabric(Color(0.2, 0.34, 0.16))
		"reed":
			out = Perf.mat(Color(0.66, 0.6, 0.38), 0.95)
		"moon":
			out = Plush.fabric(Color(0.3, 0.36, 0.78))
		_:
			out = Perf.mat(Color.MAGENTA)
	mats[key] = out
	return out


## An invisible wall.
func block(size: Vector3, at: Vector3, yaw := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	ch.floors[F].add_child(sb)
	sb.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	return sb


## A box that can turn (ch._box only sits square to the world).
func box(size: Vector3, at: Vector3, mat: Material, yaw := 0.0, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	ch.floors[F].add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	if solid:
		block(size, at, yaw)
	return mi


func build() -> void:
	_ground()
	_palace()
	_village()
	_stream()
	_fields()
	_mill_and_farm()
	_forest()
	_camp()
	_edges()


# ---------- the land ----------

func _ground() -> void:
	ch._box(F, Vector3(300, 1, 440), Vector3(0, -0.5, 0), m("grass"))
	# the road from the palace gate, through the village, over the bridge, through the fields
	# and into the forest
	ch._box(F, Vector3(6, 0.04, 80), Vector3(0, 0.02, -110), m("cobble"), false)
	ch._box(F, Vector3(6, 0.04, 66), Vector3(0, 0.02, -5), m("road"), false)
	ch._box(F, Vector3(6, 0.04, 33), Vector3(0, 0.02, -53.5), m("road"), false)  # village to the bridge (meets the cobbles at -70)
	ch._box(F, Vector3(6, 0.04, 110), Vector3(0, 0.02, 85), m("mud"), false)
	# the farm tracks: the headland behind the back hedge, the farm track to the mill and on to the road
	ch._box(F, Vector3(84.5, 0.04, 2.7), Vector3(-46.25, 0.022, 4.25), m("road"), false)
	ch._box(F, Vector3(3.0, 0.04, 11.0), Vector3(-88.0, 0.022, 33.5), m("road"), false)
	ch._box(F, Vector3(85.5, 0.04, 2.8), Vector3(-46.75, 0.022, 39.0), m("road"), false)
	# the lane across the village
	ch._box(F, Vector3(100, 0.04, 4.5), Vector3(0, 0.025, LANE_Z), m("cobble"), false)


## The world stops at the sea cliffs (west), the downs (east), behind the palace and deep in
## the forest.
func _edges() -> void:
	block(Vector3(2, 10, 440), Vector3(-146, 5, 0))
	block(Vector3(2, 10, 440), Vector3(146, 5, 0))
	block(Vector3(300, 10, 2), Vector3(0, 5, -214))
	block(Vector3(300, 10, 2), Vector3(0, 5, 196))


# ---------- the palace (rebuilt after Chapter 4: whole again, and this time it holds) ----------

func _palace() -> void:
	const S := 4.0
	var p := PALACE
	ch._box(F, Vector3(34, 0.06, 34), p + Vector3(0, 0.03, 0), m("cobble"), false)
	for i in 7:
		ch._prop(F, "castle/wall.glb", p + Vector3(-12.0 + i * 4.0, 0, -16), 0.0, S)
		ch._prop(F, "castle/wall.glb", p + Vector3(-16, 0, -12.0 + i * 4.0), PI * 0.5, S)
		ch._prop(F, "castle/wall.glb", p + Vector3(16, 0, -12.0 + i * 4.0), PI * 0.5, S)
	for x in [-14.0, -10.0, -6.0, 6.0, 10.0, 14.0]:
		ch._prop(F, "castle/wall.glb", p + Vector3(x, 0, 16), 0.0, S)
	block(Vector3(34, 6, 1.6), p + Vector3(0, 3, -16))
	block(Vector3(1.6, 6, 34), p + Vector3(-16, 3, 0))
	block(Vector3(1.6, 6, 34), p + Vector3(16, 3, 0))
	block(Vector3(12, 6, 1.6), p + Vector3(-10, 3, 16))
	block(Vector3(12, 6, 1.6), p + Vector3(10, 3, 16))
	for c in [Vector3(-16, 0, -16), Vector3(16, 0, -16), Vector3(-16, 0, 16), Vector3(16, 0, 16)]:
		ch._prop(F, "castle/tower-square-base.glb", p + c, 0.0, S, true)
		ch._prop(F, "castle/tower-square-mid-windows.glb", p + c + Vector3(0, 1.01 * S, 0), 0.0, S)
		ch._prop(F, "castle/tower-square-top-roof-high.glb", p + c + Vector3(0, 2.02 * S, 0), 0.0, S)
	# the gatehouse
	for x in [-4.0, 4.0]:
		ch._prop(F, "castle/tower-square-base.glb", p + Vector3(x, 0, 16), 0.0, S, true)
		ch._prop(F, "castle/tower-square-mid-windows.glb", p + Vector3(x, 1.01 * S, 16), 0.0, S)
		ch._prop(F, "castle/tower-square-top-roof.glb", p + Vector3(x, 2.02 * S, 16), 0.0, S)
	ch._box(F, Vector3(6.0, 1.6, 2.4), p + Vector3(0, 6.2, 16), m("ashlar"), false)
	# the keep: tall, lit windows, blue roof, two spires: you see it from the forest
	var keep := p + Vector3(0, 0, -9)
	ch._box(F, Vector3(20, 10, 9), keep + Vector3(0, 5, 0), m("ashlar"))
	var glass: Material = ch._glow(Color(1.0, 0.78, 0.45), 1.6)
	for x in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
		ch._box(F, Vector3(1.0, 2.4, 0.1), keep + Vector3(x, 6.0, 4.55), glass, false)
		if absf(x) > 2.0:
			ch._box(F, Vector3(1.0, 1.6, 0.1), keep + Vector3(x, 2.2, 4.55), glass, false)
	ch._box(F, Vector3(3.2, 4.0, 0.2), keep + Vector3(0, 2.0, 4.6), ch._mat(Color(0.3, 0.2, 0.14)), false)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(21.0, 4.5, 10.0)
	roof.mesh = pm
	roof.material_override = m("moon")
	ch.floors[F].add_child(roof)
	roof.global_position = keep + Vector3(0, 12.25, 0)
	for side in [-1.0, 1.0]:
		var y := 0.0
		for part in [["castle/tower-hexagon-base.glb", 1.31], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-mid.glb", 0.46], ["castle/tower-hexagon-roof.glb", 0.83]]:
			ch._prop(F, part[0], keep + Vector3(side * 8.5, y, -2.0), 0.0, 5.0, y == 0.0)
			y += part[1] * 5.0
		ch._prop(F, "castle/flag-wide.glb", keep + Vector3(side * 8.5, y, -2.0), 0.0, 3.0)
	# the wall-walk over the gate: home guard cannons pointing south
	# (the cannons themselves are palace6.gd's)
	ch._prop(F, "dungeon/banner_green.gltf", p + Vector3(-9, 0.4, 17.0), PI, 1.2)
	ch._prop(F, "dungeon/banner_green.gltf", p + Vector3(9, 0.4, 17.0), PI, 1.2)
	ch._sign(F, "MOONLIT PALACE", keep + Vector3(0, 8.0, 4.7), 0.0, Color(0.85, 0.9, 1.0), 72)


# ---------- the village ----------

## Cottages you only see from outside (solid blocks) and four you go into: walls with a
## doorway, a floor and a roof you can see under from the door.
## Closed cottages: [centre, yaw]. A cottage's door is on its -Z side at yaw 0, so the ones
## north of the lane turn round (PI) to face it (design/ch6-village-plan.md).
const COTTAGES := [
	[Vector3(-12, 0, -122), PI], [Vector3(14, 0, -124), PI], [Vector3(-36, 0, -120), PI],
	[Vector3(-48, 0, -84), 0.0], [Vector3(46, 0, -122), PI], [Vector3(36, 0, -80), 0.0],
	[Vector3(-16, 0, -72), 0.0], [Vector3(52, 0, -80), 0.0], [Vector3(-56, 0, -128), PI],
	[Vector3(60, 0, -104), PI * 0.5],
]
const LANE_Z := -90.0  # the lane across the village
const ENTER := {
	"family": [Vector3(-14, 0, -108), 0.0, 8.0, 6.0],  # centre, yaw, width, depth (door on the +Z side)
	"baker": [Vector3(16, 0, -84), PI, 8.0, 6.0],
	"weaver": [Vector3(-38, 0, -104), 0.0, 8.0, 6.0],
	"smithy": [Vector3(-30, 0, -80), PI, 9.0, 7.0],
}

func _village() -> void:
	var walls := [m("plaster"), Plush.fabric(Color(0.92, 0.86, 0.74))]
	var roofs := [Plush.fabric(Color(0.55, 0.42, 0.26)), Plush.fabric(Color(0.45, 0.36, 0.22)), Plush.fabric(Color(0.5, 0.3, 0.22))]
	for i in COTTAGES.size():
		var c: Array = COTTAGES[i]
		ch._house(F, c[0], 7.0, 5.5, walls[i % 2], roofs[i % 3], c[1], 2 if i % 4 == 1 else 1)
	for id in ENTER:
		var e: Array = ENTER[id]
		room(e[0], e[1], e[2], e[3], 3.2)
	_chapel()
	# the green: grass and the well (village6.gd dresses it)
	ch._box(F, Vector3(22, 0.05, 11), Vector3(-20, 0.03, -98.5), Perf.surface("grass", Color(0.4, 0.5, 0.28), 0.95), false)
	ch._cyl(F, 1.1, 1.2, 0.9, GREEN + Vector3(0, 0.45, 0), m("stone"), 12)
	for x in [-1.0, 1.0]:
		ch._box(F, Vector3(0.18, 2.0, 0.18), GREEN + Vector3(x, 1.0, 0), m("planks"), false)
	ch._box(F, Vector3(2.4, 0.15, 0.6), GREEN + Vector3(0, 2.05, 0), m("planks"), false)
	# the village sign over the road, read as you come up from the bridge
	for x in [-3.6, 3.6]:
		box(Vector3(0.25, 4.0, 0.25), Vector3(x, 2.0, -60), m("planks"))
	ch._box(F, Vector3(7.6, 0.9, 0.12), Vector3(0, 3.4, -60.05), m("planks"), false)
	ch._sign(F, "GLENWOOD", Vector3(0, 3.4, -59.95), 0.0, Color(1.0, 0.9, 0.7), 64)


## A room you can walk into: four walls (the +Z wall, before yaw, has a 1.8 m doorway), a
## floor, and a pitched roof.
func room(c: Vector3, yaw: float, w: float, d: float, h: float, wall_key := "plaster", roof_key := "thatch", back_gap := INF) -> void:
	var b := Basis(Vector3.UP, yaw)
	var t := 0.3
	var wall: Material = m(wall_key)
	var parts := []
	if back_gap == INF:
		parts.append([Vector3(w, h, t), Vector3(0, h * 0.5, -d * 0.5)])
	else:  # a second, narrower way in through the back wall, centred at x = back_gap
		var l0 := (back_gap - 0.9) + w * 0.5
		var l1 := w * 0.5 - (back_gap + 0.9)
		parts.append([Vector3(l0, h, t), Vector3(-w * 0.5 + l0 * 0.5, h * 0.5, -d * 0.5)])
		parts.append([Vector3(l1, h, t), Vector3(w * 0.5 - l1 * 0.5, h * 0.5, -d * 0.5)])
		parts.append([Vector3(1.8, h - 2.1, t), Vector3(back_gap, 2.1 + (h - 2.1) * 0.5, -d * 0.5)])
	parts.append_array([
		[Vector3(t, h, d), Vector3(-w * 0.5, h * 0.5, 0)],
		[Vector3(t, h, d), Vector3(w * 0.5, h * 0.5, 0)],
		[Vector3((w - 1.8) * 0.5, h, t), Vector3(-(w + 1.8) * 0.25, h * 0.5, d * 0.5)],
		[Vector3((w - 1.8) * 0.5, h, t), Vector3((w + 1.8) * 0.25, h * 0.5, d * 0.5)],
		[Vector3(1.8, h - 2.3, t), Vector3(0, 2.3 + (h - 2.3) * 0.5, d * 0.5)],
	])
	for pp in parts:
		box(pp[0], c + b * pp[1], wall, yaw)
	box(Vector3(w, 0.06, d), c + Vector3(0, 0.03, 0), m("planks"), yaw, false)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w + 0.8, 2.2, d + 0.8)
	roof.mesh = pm
	roof.material_override = m(roof_key)
	ch.floors[F].add_child(roof)
	roof.global_transform = Transform3D(b, c + Vector3(0, h + 1.1, 0))


## The chapel faces the high street (its door on the west), with a bell tower over the
## doorway and a low churchyard wall round it.
func _chapel() -> void:
	var c := CHAPEL
	room(c, -PI * 0.5, 10.0, 16.0, 5.0)
	# the bell tower stands over the doorway on two legs, the way in between them
	var t := c + Vector3(-9.2, 0, 0)
	for side in [-1.0, 1.0]:
		box(Vector3(2.4, 4.6, 0.7), t + Vector3(0, 2.3, side * 1.3), m("stone"))
	ch._box(F, Vector3(2.6, 4.4, 3.4), t + Vector3(0, 6.8, 0), m("stone"), false)
	ch._box(F, Vector3(2.0, 0.3, 1.9), t + Vector3(0, 4.45, 0), m("stone"), false)  # the arch's lintel
	var spire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 2.3
	cm.height = 4.0
	cm.radial_segments = 4
	spire.mesh = cm
	spire.material_override = m("thatch")
	ch.floors[F].add_child(spire)
	spire.global_position = t + Vector3(0, 11.0, 0)
	spire.rotation.y = PI * 0.25
	# the churchyard wall, a gate on the west
	var stone: Material = m("stone")
	box(Vector3(24.0, 0.8, 0.45), Vector3(30, 0.4, -123), stone)
	box(Vector3(24.0, 0.8, 0.45), Vector3(30, 0.4, -101), stone)
	box(Vector3(0.45, 0.8, 22.0), Vector3(42, 0.4, -112), stone)
	box(Vector3(0.45, 0.8, 9.5), Vector3(18, 0.4, -118.25), stone)
	box(Vector3(0.45, 0.8, 9.5), Vector3(18, 0.4, -105.75), stone)
	for z in [-113.6, -110.4]:
		ch._cyl(F, 0.28, 0.3, 1.3, Vector3(18, 0.65, z), stone, 8)


# ---------- the stream and the bridge ----------

func _stream() -> void:
	var z := STREAM_Z
	# water a little below the grass, with muddy banks
	ch._box(F, Vector3(296, 0.1, 8), Vector3(0, 0.03, z), m("water"), false)
	for side in [-1.0, 1.0]:
		ch._box(F, Vector3(296, 0.06, 1.4), Vector3(0, 0.035, z + side * 4.6), m("mud"), false)
	# you can't wade except at the bridge and the two fords
	var xs := [-148.0]
	for f in FORDS:
		xs.append(f - 4.0)
		xs.append(f + 4.0)
	xs.append(-BRIDGE_HALF)
	xs.append(BRIDGE_HALF)
	xs.append(148.0)
	xs.sort()
	for i in range(0, xs.size(), 2):
		var a: float = xs[i]
		var b: float = xs[i + 1]
		if b - a > 0.5:
			block(Vector3(b - a, 4, 7), Vector3((a + b) * 0.5, 2, z))
	# the fords: stepping stones
	for f in FORDS:
		for k in 5:
			ch._cyl(F, 0.7, 0.8, 0.25, Vector3(f + (k - 2) * 1.6, 0.12, z + (k - 2) * 1.6), m("stone"), 8, false)
	# the bridge: a stone deck, parapets and piers
	ch._box(F, Vector3(BRIDGE_HALF * 2.0, 0.5, 14), Vector3(0, 0.25, z), m("ashlar"), false)
	for x in [-BRIDGE_HALF - 0.3, BRIDGE_HALF + 0.3]:
		ch._box(F, Vector3(0.6, 1.0, 14), Vector3(x, 1.0, z), m("ashlar"))
	for p in [Vector3(-6.5, 0, -34), Vector3(6.5, 0, -34), Vector3(-6.5, 0, -50), Vector3(6.5, 0, -50)]:
		ch._box(F, Vector3(2.2, 2.2, 2.2), p + Vector3(0, 1.1, 0), m("stone"))


# ---------- the fields ----------

func _fields() -> void:
	# wheat between the hedges, with a stubble strip along each hedge and the road kept clear
	for i in HEDGES.size():
		var z: float = HEDGES[i]
		var xs: Array = [-142.0]
		for g in HEDGE_GAPS:
			xs.append(g - 3.0)
			xs.append(g + 3.0)
		xs.append(142.0)
		xs.sort()
		for k in range(0, xs.size(), 2):
			var a: float = xs[k]
			var b: float = xs[k + 1]
			if b - a < 0.5:
				continue
			var hm := box(Vector3(b - a, 1.7, 1.8), Vector3((a + b) * 0.5, 0.85, z), m("hedge"))
			hm.mesh = Nature.hedge(Vector3(b - a, 1.75, 1.8))
			hm.global_position.y = 0.0
		# a gate frame in each gap
		for g in HEDGE_GAPS:
			if g == 0.0:
				continue
			for s in [-1.0, 1.0]:
				ch._box(F, Vector3(0.25, 1.5, 0.25), Vector3(g + s * 3.0, 0.75, z), m("planks"), false)
	# wheat blocks: you wade through them (not solid), knee-high
	# [z from, z to, x gaps]: the firebreak strip cuts the middle band at z 54 (ploughed), and
	# Wilden's marching lanes cut the front band at x ±46 (design/ch6-fields-plan.md)
	# the 4th list: x ranges cut out of the west side round the farmstead and the mill yard
	# (design/ch6-mill-plan.md)
	var bands := [[78.0, 108.0, [-46.0, 46.0], []], [42.0, 53.4, [], [[-76.0, -48.0]]], [54.6, 66.0, [], []], [8.0, 30.0, [], [[-116.0, -62.0]]]]
	wheat_boxes.clear()
	for bd in bands:
		var xs: Array = [4.0, 134.0]
		for g in bd[2]:
			if g > 0.0:
				xs.insert(1, g - 1.6)
				xs.insert(2, g + 1.6)
		for side in [-1.0, 1.0]:
			for k in range(0, xs.size(), 2):
				var a: float = side * xs[k]
				var c: float = side * xs[k + 1]
				var pieces: Array = [Rect2(minf(a, c), bd[0], absf(c - a), bd[1] - bd[0])]
				for cut in bd[3]:
					var next: Array = []
					for pc in pieces:
						var q: Rect2 = pc
						if cut[1] <= q.position.x or cut[0] >= q.end.x:
							next.append(q)
							continue
						if cut[0] > q.position.x:
							next.append(Rect2(q.position.x, q.position.y, cut[0] - q.position.x, q.size.y))
						if cut[1] < q.end.x:
							next.append(Rect2(cut[1], q.position.y, q.end.x - cut[1], q.size.y))
					pieces = next
				for pc in pieces:
					var r: Rect2 = pc
					ch._box(F, Vector3(r.size.x, 0.7, r.size.y), Vector3(r.get_center().x, 0.35, r.get_center().y), m("wheat"), false)
					wheat_boxes.append(r)
	# Rai's banner and the Moonlit army's camp behind the front hedge
	ch._cyl(F, 0.1, 0.1, 6.0, RAI + Vector3(0, 3.0, 0), m("planks"), 6, false)
	ch._box(F, Vector3(2.2, 1.6, 0.05), RAI + Vector3(1.1, 5.0, 0), m("moon"), false)
	# haystacks, a cart and the old byre in the Thump field (things to crash his beetle into)
	for c in CRASH:
		var at: Vector3 = c[0]
		var r: float = c[1]
		if absf(at.z + 34.0) < 0.5:
			continue  # the bridge piers are already there
		# only the colliders here: fields6.gd draws the byre, the hay cart and the haystacks
		if r >= 3.0:
			block(Vector3(6, 3.2, 4.5), at + Vector3(0, 1.6, 0))  # the byre
		elif r >= 2.4:
			block(Vector3(3.6, 1.6, 2.0), at + Vector3(0, 0.8, 0))  # the cart
		else:
			block(Vector3(r * 1.5, 2.4, r * 1.5), at + Vector3(0, 1.2, 0))  # a haystack


func _mill_and_farm() -> void:
	# the windmill: a stone tower, a gallery round the top, four sails. Thor climbs it.
	var p := MILL
	ch._cyl(F, 3.2, 4.2, MILL_TOP, p + Vector3(0, MILL_TOP * 0.5, 0), m("stone"), 14)
	ch._cyl(F, 4.6, 4.6, 0.3, p + Vector3(0, MILL_TOP + 0.15, 0), m("planks"), 16)  # the gallery floor (solid: you stand on it)
	ch._cyl(F, 2.4, 3.2, 3.4, p + Vector3(0, MILL_TOP + 2.0, 0), m("plaster"), 12, false)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 2.8
	cm.height = 2.6
	cap.mesh = cm
	cap.material_override = m("thatch")
	ch.floors[F].add_child(cap)
	cap.global_position = p + Vector3(0, MILL_TOP + 5.0, 0)
	# the gallery rail, with a gap at the ladder
	for k in 12:
		var a := k * TAU / 12.0
		if k == 3:
			continue
		ch._box(F, Vector3(0.12, 1.0, 2.3), p + Vector3(cos(a) * 4.5, MILL_TOP + 0.8, sin(a) * 4.5), m("planks"), false)
	var sails := Node3D.new()
	sails.name = "MillSails"
	sails.set_meta("keep", true)
	ch.floors[F].add_child(sails)
	sails.global_position = p + Vector3(0, MILL_TOP + 2.4, 3.0)
	# lattice sails: a spar, two rails, cross-bars and a canvas on each, baked into two meshes
	# (the frame and the canvas) so they still turn as one node
	var frame := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(st: SurfaceTool, size: Vector3, at: Vector3, k: int) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		st.append_from(bm, 0, Transform3D(Basis(Vector3(0, 0, 1), -k * PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), at))
	for k in 4:
		add.call(frame, Vector3(0.24, 8.6, 0.24), Vector3(0, 4.7, 0), k)
		for x in [0.25, 1.75]:
			add.call(frame, Vector3(0.08, 7.2, 0.08), Vector3(x, 5.0, 0.06), k)
		for j in 10:
			add.call(frame, Vector3(1.6, 0.07, 0.07), Vector3(1.0, 1.6 + j * 0.76, 0.06), k)
		add.call(cloth, Vector3(1.42, 6.8, 0.03), Vector3(1.0, 5.0, -0.06), k)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.45
	hub.bottom_radius = 0.55
	hub.height = 0.9
	frame.append_from(hub, 0, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, 0.2)))
	for pair in [[frame, m("planks")], [cloth, m("reed")]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (pair[0] as SurfaceTool).commit()
		mi.material_override = pair[1]
		sails.add_child(mi)
	ch.mill_sails = sails
	# the farm: house, yard wall, pigsty, trough
	ch._house(F, FARM + Vector3(-6, 0, -6), 9.0, 6.0, m("plaster"), Plush.fabric(Color(0.5, 0.4, 0.24)), 0.0, 2)
	for x in [-2.0, 8.0]:
		ch._box(F, Vector3(0.6, 1.0, 12), FARM + Vector3(x, 0.5, 4), m("stone"))
	ch._box(F, Vector3(3.0, 1.0, 0.6), FARM + Vector3(-0.8, 0.5, 10), m("stone"))  # a gap the pigs went through
	ch._box(F, Vector3(4.6, 1.0, 0.6), FARM + Vector3(6.0, 0.5, 10), m("stone"))
	ch._box(F, Vector3(2.2, 0.6, 0.8), FARM + Vector3(5, 0.3, 2), m("planks"))


# ---------- Glenwood Forest and the Wilden camp ----------

func _forest() -> void:
	var clear := func(p: Vector2) -> bool:
		# keep the camp, the road and the forest team's path clear of trunks
		if absf(p.x) < 6.0:
			return true
		if Vector2(p.x - CAMP.x, (p.y - CAMP.z) * 1.6).length() < 66.0:
			return true
		return Vector2(p.x - FOREST_HIDE.x, p.y - FOREST_HIDE.z).length() < 8.0
	ch._scatter(F, "nature/Pine_1.gltf", Vector2(0, 175), Vector2(290, 50), 70, 1.2, 1.9, clear, 31)
	ch._scatter(F, "nature/Pine_2.gltf", Vector2(-90, 140), Vector2(110, 60), 30, 1.1, 1.7, clear, 32)
	ch._scatter(F, "nature/Pine_3.gltf", Vector2(90, 140), Vector2(110, 60), 30, 1.1, 1.7, clear, 33)
	ch._scatter(F, "nature/CommonTree_2.gltf", Vector2(0, 118), Vector2(280, 12), 26, 1.1, 1.6, clear, 34)
	ch._scatter(F, "nature/Fern_1.gltf", Vector2(0, 130), Vector2(280, 40), 90, 1.0, 1.6, clear, 35)  # none inside the camp (camp6 places its own)
	# Hedwig's lookout pine: the tallest tree on the edge
	ch._prop(F, "nature/Pine_1.gltf", PINE, 0.0, 3.0)
	ch._cyl(F, 0.7, 0.9, 8.0, PINE + Vector3(0, 4.0, 0), m("bark"), 8)  # only the trunk is solid
	# the mud bank Lasagna slides down
	var bank := box(Vector3(10, 0.4, 8), MUD_BANK + Vector3(0, 0.0, 2), m("mud"), 0.0, false)
	bank.rotation.x = -0.12


func _camp() -> void:
	var c := CAMP
	ch._box(F, Vector3(124, 0.05, 66), c + Vector3(0, 0.03, 0), m("mud"), false)
	# Hask's grand tent: woven leaves on bent saplings. Its front door faces north onto the
	# parade ground (guarded); a back flap on the south side isn't (design/ch6-camp-plan.md)
	var t := TENT
	room(t, PI, 12.0, 9.0, 3.4, "leaf_dark", "leaf_dark", -4.0)  # yaw PI: local x -4 is world x 32
	ch._box(F, Vector3(2.4, 0.9, 1.2), t + Vector3(0, 0.45, 1.8), m("bark"))  # his writing table
	ch._cyl(F, 1.4, 1.4, 0.08, Vector3(24.6, 0.05, 158.4), m("pool"), 16, false)  # his mirror pool
	# the drum stage: a raised platform of logs and four big drums
	var d := DRUMS
	ch._box(F, Vector3(11, 1.0, 7), d + Vector3(0, 0.5, 0), m("bark"))
	for k in 4:
		ch._cyl(F, 0.9, 0.8, 1.3, d + Vector3(-3.6 + k * 2.4, 1.65, 0.8), m("reed"), 12)
	# the resin cookery: a fire pit and pots
	ch._cyl(F, 1.6, 1.8, 0.4, COOKERY + Vector3(0, 0.2, 0), m("stone"), 12)
	for k in 5:
		var a := k * TAU / 5.0
		ch._cyl(F, 0.4, 0.5, 0.8, COOKERY + Vector3(cos(a) * 3.0, 0.4, sin(a) * 3.0), m("bark"), 8)
	# the catapults: bent saplings on log frames (stand-ins until the Wilden kit)
	for i in CATAPULTS.size():
		var at: Vector3 = CATAPULTS[i]
		var holder := Node3D.new()
		holder.name = "Catapult%d" % i
		holder.set_meta("keep", true)
		ch.floors[F].add_child(holder)
		holder.global_position = at
		holder.rotation.y = PI
		ch._kit(holder, "castle/siege-catapult.glb", Vector3.ZERO, 0.0, 3.2)
		var wreck := Node3D.new()
		wreck.name = "CatapultWreck%d" % i
		wreck.set_meta("keep", true)
		ch.floors[F].add_child(wreck)
		wreck.global_position = at
		wreck.rotation.y = PI
		ch._kit(wreck, "castle/siege-catapult-demolished.glb", Vector3.ZERO, 0.0, 3.2)
		wreck.hide()
		block(Vector3(4.5, 3, 5), at + Vector3(0, 1.5, 0))
		ch.catapults.append({"node": holder, "wreck": wreck, "crew": [], "down": false, "at": at})
