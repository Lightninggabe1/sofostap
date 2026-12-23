extends RefCounted
## Chapter 7's map (design/chapter7-plan.md, section 3): one connected stretch of Orlov Forest.
## South to north (north is -Z): Galbraith's Plot gate and the magical gate, the forest path,
## the woodcutter's shack in its clearing, the deep wood (stream, glades, the Wilden post) and
## the Beasts' castle, grown out of the biggest tree in the forest.
## Blockout: real collision everywhere (every trunk has a collider), the dressing comes in
## Phase 3 to plans approved first.

const F := "orlov"

const PLOT := Vector3(0, 0, 132)  # the factory yard, just outside the fence
const MAGIC_GATE := Vector3(9, 0, 128)  # the brass and rune arch where the portal comes out
const FENCE_Z := 140.0
const PATH := [Vector2(0, 124), Vector2(-9, 104), Vector2(7, 84), Vector2(-3, 64), Vector2(0, 46)]
const SEARCH := [Vector3(-14, 0, 100), Vector3(14, 0, 78)]  # the two spots searched on the way in
const SHACK := Vector3(0, 0, 30)  # the shack's centre; its door faces south
const SHACK_W := 10.0
const SHACK_D := 8.0
const DOOR := Vector3(0, 0, 34.6)  # just outside the front door
const HEARTH := Vector3(-3.2, 0, 31.6)  # inside, against the west wall
const BUNKS := [Vector3(-3.0, 0, 27.2), Vector3(-0.6, 0, 27.2), Vector3(1.8, 0, 27.2), Vector3(3.6, 0, 27.6)]
const WINDOWS := [Vector3(-5.0, 1.2, 30.0), Vector3(5.0, 1.2, 30.0), Vector3(0, 1.2, 26.0)]  # W, E, N
const LOOKOUTS := {"south": Vector3(0, 0, 48), "east": Vector3(19, 0, 31), "west": Vector3(-19, 0, 29), "north": Vector3(2, 0, 13)}
const OUTSIDE_BEDS := [Vector3(7.5, 0, 36.5), Vector3(9.0, 0, 35.0)]  # Smanbow and Fizz, under the eaves
const STREAM_Z := -24.0
const GLADE := Vector3(12, 0, -52)
const POST := Vector3(-40, 0, -66)  # the Wilden post round the sealed stone
const LOG := [Vector3(30, 0, -10), Vector3(44, 0, -40)]  # the fallen giant: walk along it
const CASTLE := Vector3(0, 0, -140)  # the yard's centre
const CW := 70.0  # the castle's outer wall: x -35..35
const CN := -170.0  # z of its north wall
const CS := -115.0  # z of its south wall (the gate)
const GATE := Vector3(0, 0, -115)
const WINCH := Vector3(7, 0, -119)
const HOLLOW_OUT := Vector3(-45, 0, -128)  # the root hollow, outside the west wall
const HOLLOW_IN := Vector3(-30, 0, -128)  # where it comes up, inside
const HALL := Vector3(0, 0, -156)  # the great hall (inside the trunk), door on its south side
const HALL_W := 24.0
const HALL_D := 18.0
const BONFIRES := [Vector3(-7, 0, -151), Vector3(7, 0, -151), Vector3(-7, 0, -161), Vector3(7, 0, -161)]
const CAGE := Vector3(0, 0, -163.2)
const BARRICADES := [Vector3(-6, 0, -126), Vector3(6, 0, -134)]
const GATE_WAIT := Vector3(0, 0, -100)  # the gate group, hidden in the trees
const LANTERNS := {
	"plot": Vector3(-6, 0, 122),
	"hearth": Vector3(-3.5, 0, 37.0),
	"glade": GLADE + Vector3(-3, 0, 2),
	"hollow": HOLLOW_OUT + Vector3(-1, 0, 6),
}
const PORTALS := [Vector3(-6, 0, 44), Vector3(-3, 0, 46), Vector3(0, 0, 47), Vector3(3, 0, 46), Vector3(6, 0, 44)]
## Sheepy's decoy loop: from the clearing, out past the Wilden post, and back to the last portal.
const RUN := [Vector3(-14, 0, 18), Vector3(-30, 0, -20), POST + Vector3(10, 0, 6), Vector3(-6, 0, -40), Vector3(10, 0, -6), Vector3(0, 0, 44)]

var ch  # chapter7.gd
var mats := {}
var trunks: StaticBody3D
var gate_block: Node3D  # the bone gate: gone once the winch is turned
var gate_mesh: Node3D
var barricades: Array = []  # {mesh, body}
var windows := []  # {planks: [MeshInstance3D], body}
var cage_door: Node3D
var cage_block: StaticBody3D


func _init(chapter) -> void:
	ch = chapter


func m(key: String) -> Material:
	if mats.has(key):
		return mats[key]
	var out: Material
	match key:
		"floor":
			out = Perf.surface("grass", Color(0.16, 0.2, 0.14), 0.95)
		"path":
			out = Perf.surface("dirt", Color(0.26, 0.22, 0.17), 0.9)
		"mud":
			out = Perf.surface("dirt", Color(0.2, 0.16, 0.12), 0.7)
		"planks":
			out = Perf.surface("planks", Color(0.36, 0.27, 0.2), 0.85)
		"logs":
			out = Perf.mat(Color(0.3, 0.22, 0.16), 0.95)
		"bark":
			out = Perf.mat(Color(0.2, 0.15, 0.11), 0.95)
		"bone":
			out = Perf.mat(Color(0.82, 0.78, 0.66), 0.8)
		"darkstone":
			out = Perf.surface("rock", Color(0.24, 0.24, 0.27), 0.9)
		"stone":
			out = Perf.surface("rock", Color(0.42, 0.42, 0.44), 0.9)
		"concrete":
			out = Perf.surface("plaster", Color(0.55, 0.55, 0.53), 0.9)
		"fence":
			out = Perf.mat(Color(0.3, 0.32, 0.34), 0.5, 0.6)
		"brass":
			out = Perf.mat(Color(0.75, 0.6, 0.3), 0.35, 0.8)
		"roof":
			out = Perf.mat(Color(0.22, 0.2, 0.18), 0.95)
		"water":
			var w := StandardMaterial3D.new()
			w.albedo_color = Color(0.06, 0.09, 0.12)
			w.roughness = 0.06
			w.metallic = 0.3
			out = w
		"moss":
			out = Perf.mat(Color(0.16, 0.26, 0.12), 0.95)
		"leaf":
			out = Plush.fabric(Color(0.32, 0.5, 0.22))
		"leaf_dark":
			out = Plush.fabric(Color(0.2, 0.34, 0.16))
		"reed":
			out = Perf.mat(Color(0.66, 0.6, 0.38), 0.95)
		"wilden_stone":  # the sealed stone: Tonkinese green and gold
			out = Perf.mat(Color(0.2, 0.36, 0.22), 0.5, 0.3)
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
	trunks = StaticBody3D.new()
	trunks.name = "Trunks"
	ch.floors[F].add_child(trunks)
	_ground()
	_plot()
	_shack()
	_deep_wood()
	_castle()
	_forest()
	_edges()


# ---------- the land ----------

func _ground() -> void:
	ch._box(F, Vector3(150, 1, 340), Vector3(0, -0.5, -20), m("floor"))
	# the path in, from the Plot gate to the clearing, as short straight pieces
	for i in PATH.size() - 1:
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i + 1]
		var mid := (a + b) * 0.5
		var d := b - a
		box(Vector3(3.2, 0.04, d.length() + 3.0), Vector3(mid.x, 0.02, mid.y), m("path"), atan2(d.x, d.y), false)
	# a trodden track on north from the clearing to the castle gate
	box(Vector3(2.6, 0.04, 92), Vector3(4, 0.02, -40), m("path"), 0.08, false)
	box(Vector3(2.6, 0.04, 30), Vector3(0, 0.02, -100), m("path"), 0.0, false)
	# the clearing: bare trodden earth round the shack
	ch._cyl(F, 21.0, 21.0, 0.05, SHACK + Vector3(0, 0.025, 2), m("mud"), 24, false)


func _edges() -> void:
	block(Vector3(2, 12, 340), Vector3(-72, 6, -20))
	block(Vector3(2, 12, 340), Vector3(72, 6, -20))
	block(Vector3(150, 12, 2), Vector3(0, 6, 150))
	block(Vector3(150, 12, 2), Vector3(0, 6, -186))


## Trees with real trunks: a MultiMesh for looks, one cylinder collider each in one body.
func trees(path: String, center: Vector2, size: Vector2, count: int, smin: float, smax: float, skip: Callable, seed: int, trunk_r := 0.45) -> void:
	var ps: PackedScene = load("res://assets/" + path)
	var inst: Node3D = ps.instantiate()
	var parts := inst.find_children("*", "MeshInstance3D", true, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var xfs: Array[Transform3D] = []
	var tries := 0
	while xfs.size() < count and tries < count * 5:
		tries += 1
		var p := center + Vector2(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y)
		if skip.call(p):
			continue
		var s := rng.randf_range(smin, smax)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, 0, p.y)))
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = trunk_r * s
		cs.height = 6.0
		col.shape = cs
		trunks.add_child(col)
		col.position = Vector3(p.x, 3.0, p.y)
	for src in parts:
		var mi := src as MeshInstance3D
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i] * mi.transform)
		mm.mesh = _green_leaves(mi.mesh)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_meta("keep", true)
		if mi.mesh.get_surface_count() == 1:
			mmi.material_override = mm.mesh.surface_get_material(0)
		ch.floors[F].add_child(mmi)
	inst.free()


## Orlov is green (the mood sheet): the twisted trees' red autumn leaves get the green leaf
## texture, tinted toward a deep moss green. Other trees keep theirs, a touch darker.
var _leaf_cache := {}

func _green_leaves(mesh: Mesh) -> Mesh:
	if _leaf_cache.has(mesh):
		return _leaf_cache[mesh]
	var out: Mesh = mesh.duplicate()
	for i in out.get_surface_count():
		var mat := out.surface_get_material(i) as BaseMaterial3D
		if mat == null or not ("Leaves" in String(mat.resource_name) or (mat.albedo_texture and "Leaves" in mat.albedo_texture.resource_path)):
			continue
		var g := mat.duplicate() as BaseMaterial3D
		if mat.albedo_texture and "Twisted" in mat.albedo_texture.resource_path:
			g.albedo_texture = load("res://assets/nature/Leaves_NormalTree_C.png")
		g.albedo_color = Color(0.55, 0.78, 0.5)
		out.surface_set_material(i, g)
	_leaf_cache[mesh] = out
	return out


func _forest() -> void:
	var clear := func(p: Vector2) -> bool:
		# keep the path, the clearing, the track, the glade, the post, the castle and its
		# surroundings, and the Plot yard clear of trunks
		if p.y > 112.0:
			return true
		for i in PATH.size() - 1:
			var a: Vector2 = PATH[i]
			var b: Vector2 = PATH[i + 1]
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 4.5:
				return true
		if p.distance_to(Vector2(SHACK.x, SHACK.z + 2)) < 25.0:
			return true
		if absf(p.x - 4.0 - (p.y + 40.0) * 0.08) < 4.0 and p.y < 10.0 and p.y > -86.0:
			return true  # the track north
		if absf(p.x) < 4.0 and p.y < -84.0:
			return true
		if absf(p.y - STREAM_Z) < 3.0:
			return true
		if p.distance_to(Vector2(GLADE.x, GLADE.z)) < 12.0 or p.distance_to(Vector2(POST.x, POST.z)) < 13.0:
			return true
		if p.y < -104.0 and absf(p.x) < 45.0:
			return true  # the castle and the ground just round it
		if p.distance_to(Vector2(HOLLOW_OUT.x, HOLLOW_OUT.z)) < 8.0:
			return true
		if p.distance_to(Vector2(GATE_WAIT.x, GATE_WAIT.z)) < 6.0:
			return true
		for k in LOG.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, Vector2(LOG[k].x, LOG[k].z), Vector2(LOG[k + 1].x, LOG[k + 1].z)).distance_to(p) < 3.0:
				return true
		return false
	trees("nature/TwistedTree_1.gltf", Vector2(0, -20), Vector2(140, 250), 120, 1.6, 2.4, clear, 71, 0.5)
	trees("nature/CommonTree_3.gltf", Vector2(0, 40), Vector2(140, 150), 70, 1.6, 2.2, clear, 72, 0.45)
	trees("nature/Pine_2.gltf", Vector2(0, -100), Vector2(140, 150), 60, 1.5, 2.2, clear, 73, 0.45)
	ch._scatter(F, "nature/Fern_1.gltf", Vector2(0, -10), Vector2(140, 260), 140, 1.0, 1.7, clear, 74)
	ch._scatter(F, "nature/Mushroom_Common.gltf", Vector2(0, -10), Vector2(140, 260), 90, 1.4, 2.4, clear, 75)


# ---------- Galbraith's Plot (present day) ----------

func _plot() -> void:
	var p := PLOT
	# the factory fence across the south, with the gatehouse
	for side in [-1.0, 1.0]:  # the fence either side of the open gateway (7 m)
		ch._box(F, Vector3(68.5, 3.0, 0.2), Vector3(side * (3.5 + 34.25), 1.5, FENCE_Z), m("fence"))
	ch._box(F, Vector3(4.0, 3.4, 4.0), Vector3(-6, 1.7, FENCE_Z + 2.5), m("concrete"))  # gatehouse
	ch._box(F, Vector3(50, 0.06, 18), Vector3(0, 0.03, p.z + 1.0), m("concrete"), false)  # the loading yard
	# the magical gate: a tall arch of brass with rune stones, facing north into the forest
	var g := MAGIC_GATE
	ch._box(F, Vector3(0.7, 5.5, 0.9), g + Vector3(-2.2, 2.75, 0), m("brass"))
	ch._box(F, Vector3(0.7, 5.5, 0.9), g + Vector3(2.2, 2.75, 0), m("brass"))
	ch._box(F, Vector3(5.1, 0.8, 0.9), g + Vector3(0, 5.9, 0), m("brass"))
	ch._sign(F, "GALBRAITH'S PLOT", Vector3(-6, 3.9, FENCE_Z + 0.4), PI, Color(0.95, 0.9, 0.75), 72)


# ---------- the woodcutter's shack ----------

## Two rooms (the front room with the hearth, the back room with the bunks), a front door
## south, three windows that can be boarded up, a porch, and the yard round it.
func _shack() -> void:
	var c := SHACK
	var w := SHACK_W
	var d := SHACK_D
	var h := 3.0
	var t := 0.3
	var wall := m("logs")
	# south wall with the door (1.6 m), north wall with a window, west and east with windows
	box(Vector3((w - 1.6) * 0.5, h, t), c + Vector3(-(w + 1.6) * 0.25, h * 0.5, d * 0.5), wall)
	box(Vector3((w - 1.6) * 0.5, h, t), c + Vector3((w + 1.6) * 0.25, h * 0.5, d * 0.5), wall)
	box(Vector3(1.6, h - 2.2, t), c + Vector3(0, 2.2 + (h - 2.2) * 0.5, d * 0.5), wall)
	for side in [-1.0, 1.0]:  # west and east, a window 1.4 wide centred
		var x: float = side * w * 0.5
		box(Vector3(t, h, (d - 1.4) * 0.5), c + Vector3(x, h * 0.5, -(d + 1.4) * 0.25), wall)
		box(Vector3(t, h, (d - 1.4) * 0.5), c + Vector3(x, h * 0.5, (d + 1.4) * 0.25), wall)
		box(Vector3(t, 0.8, 1.4), c + Vector3(x, 0.4, 0), wall)
		box(Vector3(t, h - 2.0, 1.4), c + Vector3(x, 2.0 + (h - 2.0) * 0.5, 0), wall)
	box(Vector3((w - 1.4) * 0.5, h, t), c + Vector3(-(w + 1.4) * 0.25, h * 0.5, -d * 0.5), wall)
	box(Vector3((w - 1.4) * 0.5, h, t), c + Vector3((w + 1.4) * 0.25, h * 0.5, -d * 0.5), wall)
	box(Vector3(1.4, 0.8, t), c + Vector3(0, 0.4, -d * 0.5), wall)
	box(Vector3(1.4, h - 2.0, t), c + Vector3(0, 2.0 + (h - 2.0) * 0.5, -d * 0.5), wall)
	# the inner wall between the rooms, with a doorway on the east side
	box(Vector3(w - 2.6, h, 0.2), c + Vector3(-1.3, h * 0.5, -0.6), wall)
	box(Vector3(1.0, h - 2.2, 0.2), c + Vector3(w * 0.5 - 1.6, 2.2 + (h - 2.2) * 0.5, -0.6), wall)
	box(Vector3(w, 0.06, d), c + Vector3(0, 0.03, 0), m("planks"), 0.0, false)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w + 1.2, 2.0, d + 2.4)
	roof.mesh = pm
	roof.material_override = m("roof")
	ch.floors[F].add_child(roof)
	roof.global_position = c + Vector3(0, h + 1.0, 0.4)
	block(Vector3(w + 1.2, 1.0, d + 2.4), c + Vector3(0, h + 0.5, 0.4))  # the roof is solid: toys stand on it, not in it
	# the hearth (stone, against the west wall of the front room), a table, the bunks
	ch._box(F, Vector3(1.0, 1.2, 1.6), HEARTH + Vector3(-0.9, 0.6, 0), m("stone"))
	for b in BUNKS:
		ch._box(F, Vector3(0.9, 0.4, 1.9), (b as Vector3) + Vector3(0, 0.2, 0), m("planks"))
	# the porch and the yard: woodpile, chopping block, well
	ch._box(F, Vector3(w, 0.15, 2.2), c + Vector3(0, 0.075, d * 0.5 + 1.1), m("planks"), false)
	ch._cyl(F, 0.9, 1.0, 0.9, c + Vector3(10.0, 0.45, -6.0), m("stone"), 12)
	# the three windows' planks: shown when boarded, gone when torn off
	for i in WINDOWS.size():
		var wp: Vector3 = WINDOWS[i]
		var across := i == 2  # the north window runs along x
		var planks: Array = []
		for k in 3:
			var size := Vector3(1.5, 0.22, 0.08) if across else Vector3(0.08, 0.22, 1.5)
			var pl := box(size, wp + Vector3(0, -0.4 + k * 0.4, 0) + (Vector3(0, 0, -0.2) if across else Vector3(signf(wp.x) * 0.2, 0, 0)), m("planks"), 0.0, false)
			pl.set_meta("keep", true)
			planks.append(pl)
		var body := block(Vector3(1.5, 1.4, 0.4) if across else Vector3(0.4, 1.4, 1.5), wp)
		windows.append({"planks": planks, "body": body, "left": 3})


# ---------- the deep wood ----------

func _deep_wood() -> void:
	# the stream, with stepping stones where the track crosses
	Nature.stream(ch._box(F, Vector3(146, 0.06, 4.0), Vector3(0, 0.0, STREAM_Z), m("water"), false) as MeshInstance3D, Color(0.04, 0.12, 0.16), Color(0.16, 0.3, 0.32))
	for k in 5:
		ch._cyl(F, 0.55, 0.65, 0.3, Vector3(2.0 + k * 0.9 - 1.8, 0.12, STREAM_Z - 1.6 + k * 0.8), m("stone"), 8, false)
	# the fallen giant: a long log you can walk along
	var a: Vector3 = LOG[0]
	var b: Vector3 = LOG[1]
	var dd := b - a
	var lg := box(Vector3(2.4, 2.4, dd.length()), (a + b) * 0.5 + Vector3(0, 1.0, 0), m("bark"), atan2(dd.x, dd.z))
	lg.name = "FallenGiant"
	box(Vector3(2.0, 1.0, 3.0), a + Vector3(0, 0.5, -1.0), m("bark"), atan2(dd.x, dd.z))  # a ramp of roots up onto it
	# the glade: a moonlit ring of mushrooms and a stone
	ch._cyl(F, 1.0, 1.3, 0.8, GLADE + Vector3(2, 0.4, -2), m("stone"), 8)
	# the Wilden post: a ring of reed fences round the sealed stone, a lean-to and a fire pit
	ch._box(F, Vector3(2.2, 2.2, 2.2), POST + Vector3(0, 1.1, 0), m("wilden_stone"))
	# its thorn fence is dressed in dress7.gd; a solid ring behind it, open to the east
	for k in 8:
		var ang := k * TAU / 8.0
		if k == 0:
			continue  # the way in, facing the track
		block(Vector3(5.6, 1.4, 0.6), POST + Vector3(cos(ang) * 7.5, 0.7, sin(ang) * 7.5), -ang + PI * 0.5)
	ch._box(F, Vector3(3.0, 0.1, 2.0), POST + Vector3(-4, 1.8, -3), m("leaf_dark"), false)


# ---------- the Beasts' castle ----------

## Grown, not built: a ring wall of huge trunks lashed with bones round a yard, a bone gate
## on a winch, and the great hall inside the biggest trunk of all, where Dragon is caged.
func _castle() -> void:
	var trunk := m("bark")
	var bone := m("bone")
	var half := CW * 0.5
	# east and north walls of upright trunks (solid boxes behind them); the west wall is
	# built round the root hollow in _hollow()
	block(Vector3(2.0, 9, CS - CN), Vector3(half, 4.5, (CS + CN) * 0.5))
	block(Vector3(CW, 9, 2.0), Vector3(0, 4.5, CN))
	# the south wall either side of the gate (6 m wide)
	block(Vector3(half - 3.0, 9, 2.0), Vector3(-(half + 3.0) * 0.5, 4.5, CS))
	block(Vector3(half - 3.0, 9, 2.0), Vector3((half + 3.0) * 0.5, 4.5, CS))
	var posts: Array = []
	var z := CN
	while z <= CS:
		posts.append(Vector2(-half, z))
		posts.append(Vector2(half, z))
		z += 2.2
	var x := -half
	while x <= half:
		posts.append(Vector2(x, CN))
		if absf(x) > 3.6:
			posts.append(Vector2(x, CS))
		x += 2.2
	for p in posts:
		var hgt := 8.0 + fmod(absf(p.x * 1.7 + p.y * 0.9), 3.0)
		ch._cyl(F, 0.9, 1.15, hgt, Vector3(p.x, hgt * 0.5, p.y), trunk, 7, false)
	# a band of lashed bones along the walls' tops
	for zz in [CS, CN]:
		ch._box(F, Vector3(CW, 0.5, 0.5), Vector3(0, 6.5, zz + (1.0 if zz == CN else -1.0)), bone, false)
	# the gate: a bone portcullis that rises on the winch
	gate_mesh = Node3D.new()
	gate_mesh.set_meta("keep", true)
	ch.floors[F].add_child(gate_mesh)
	gate_mesh.global_position = GATE
	for k in 7:
		var bar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.18
		cm.height = 6.0
		cm.radial_segments = 6
		bar.mesh = cm
		bar.material_override = bone
		gate_mesh.add_child(bar)
		bar.position = Vector3(-2.7 + k * 0.9, 3.0, 0)
	gate_block = block(Vector3(6.0, 6, 1.2), GATE + Vector3(0, 3, 0))
	ch._cyl(F, 0.6, 0.7, 1.0, WINCH + Vector3(0, 0.5, 0), bone, 8)
	# the root hollow: a tunnel of roots under the west wall (the wall's collider has a gap
	# under it: a low crawl 1.6 m high)
	_hollow()
	# the yard: fire pits, gnawed logs, the bone barricades
	for b in BARRICADES:
		var bm := _bone_heap(b, bone)
		bm.set_meta("keep", true)
		var bb := block(Vector3(7.0, 2.4, 1.2), (b as Vector3) + Vector3(0, 1.2, 0))
		barricades.append({"mesh": bm, "body": bb})
	_hall()


## A barricade the Beasts heaped up: long bones laid across, sharpened ribs leaning out of them.
## One mesh, so the whole thing goes when Rudolph's bomb does.
func _bone_heap(at: Vector3, mat: Material) -> MeshInstance3D:
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.13
	shaft.bottom_radius = 0.13
	shaft.height = 1.0
	shaft.radial_segments = 7
	shaft.rings = 1
	var spike := shaft.duplicate() as CylinderMesh
	spike.top_radius = 0.015
	var knob := SphereMesh.new()
	knob.radius = 0.21
	knob.height = 0.42
	knob.radial_segments = 8
	knob.rings = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 13.0 + at.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# long bones, laid in four courses that get narrower as they go up
	for row in 4:
		for k in 3:
			var long := rng.randf_range(2.3, 2.9)
			var c := Vector3((k - 1) * (2.15 - row * 0.12), 0.22 + row * 0.4, rng.randf_range(-0.22, 0.22))
			var turn := Basis(Vector3.UP, rng.randf_range(-0.16, 0.16)) * Basis(Vector3.BACK, PI * 0.5 + rng.randf_range(-0.12, 0.12))
			st.append_from(shaft, 0, Transform3D(turn * Basis.from_scale(Vector3(1, long, 1)), c))
			for e in [-0.5, 0.5]:
				for side in [-0.11, 0.11]:
					st.append_from(knob, 0, Transform3D(Basis(), c + turn * Vector3(side, e * long, 0)))
	# ribs, points up, leaning toward whoever comes through the gate
	for k in 9:
		var tall := rng.randf_range(1.9, 2.6)
		var lean := Basis(Vector3.RIGHT, rng.randf_range(0.15, 0.4)) * Basis(Vector3.BACK, rng.randf_range(-0.25, 0.25))
		st.append_from(spike, 0, Transform3D(lean * Basis.from_scale(Vector3(1, tall, 1)), Vector3(-3.1 + k * 0.78, tall * 0.46, 0.3)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	ch.floors[F].add_child(mi)
	mi.global_position = at
	return mi


## The tunnel: the west wall's solid box is split so there's a 3 m gap at the hollow, and a
## low root roof keeps it a crawl. Roots arch over both mouths.
func _hollow() -> void:
	var half := CW * 0.5
	var z := HOLLOW_OUT.z
	# the west wall's collider, in two parts round the gap
	var north_len := z - 1.5 - CN
	var south_len := CS - (z + 1.5)
	block(Vector3(2.0, 9, north_len), Vector3(-half, 4.5, CN + north_len * 0.5))
	block(Vector3(2.0, 9, south_len), Vector3(-half, 4.5, z + 1.5 + south_len * 0.5))
	block(Vector3(2.0, 7.4, 3.0), Vector3(-half, 1.6 + 3.7, z))  # the wall above the crawl
	# the root tunnel from outside to in: a low roof and two side walls
	var len_t := HOLLOW_IN.x - HOLLOW_OUT.x
	var mid := (HOLLOW_IN + HOLLOW_OUT) * 0.5
	box(Vector3(len_t, 0.5, 3.2), mid + Vector3(0, 1.85, 0), m("bark"))
	box(Vector3(len_t, 1.6, 0.4), mid + Vector3(0, 0.8, -1.6), m("bark"))
	box(Vector3(len_t, 1.6, 0.4), mid + Vector3(0, 0.8, 1.6), m("bark"))
	for end in [HOLLOW_OUT, HOLLOW_IN]:
		var arch := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.6
		tm.outer_radius = 2.1
		arch.mesh = tm
		arch.material_override = m("bark")
		ch.floors[F].add_child(arch)
		arch.global_position = (end as Vector3) + Vector3(0, 0.4, 0)
		arch.rotation = Vector3(0, 0, PI * 0.5)


## The great hall: inside the biggest trunk, a round-ish room of bark walls with four green
## bonfires, a throne of antlers and roots on the north side, and the cage behind it.
func _hall() -> void:
	var c := HALL
	var w := HALL_W
	var d := HALL_D
	var h := 7.0
	var wall := m("bark")
	# south wall with a 4 m doorway
	box(Vector3((w - 4.0) * 0.5, h, 0.8), c + Vector3(-(w + 4.0) * 0.25, h * 0.5, d * 0.5), wall)
	box(Vector3((w - 4.0) * 0.5, h, 0.8), c + Vector3((w + 4.0) * 0.25, h * 0.5, d * 0.5), wall)
	box(Vector3(4.0, h - 4.0, 0.8), c + Vector3(0, 4.0 + (h - 4.0) * 0.5, d * 0.5), wall)
	box(Vector3(0.8, h, d), c + Vector3(-w * 0.5, h * 0.5, 0), wall)
	box(Vector3(0.8, h, d), c + Vector3(w * 0.5, h * 0.5, 0), wall)
	box(Vector3(w, h, 0.8), c + Vector3(0, h * 0.5, -d * 0.5), wall)
	box(Vector3(w, 0.06, d), c + Vector3(0, 0.03, 0), m("darkstone"), 0.0, false)
	# the trunk goes on up above the hall's roof: the castle's great tree
	ch._cyl(F, 9.0, 13.0, 1.0, c + Vector3(0, h + 0.5, 0), wall, 12, false)
	ch._cyl(F, 6.0, 9.0, 22.0, c + Vector3(0, h + 12.0, 0), wall, 10, false)
	# the throne: antlers and roots, against the north wall
	ch._box(F, Vector3(3.0, 1.2, 2.0), c + Vector3(-7.5, 0.6, -d * 0.5 + 1.4), m("logs"))
	for side in [-1.0, 1.0]:
		ch._rod(F, c + Vector3(-7.5 + side * 1.2, 1.2, -d * 0.5 + 0.8), c + Vector3(-7.5 + side * 2.2, 4.0, -d * 0.5 + 0.6), 0.12, m("bone"))
	block(Vector3(5.2, 4.0, 1.4), c + Vector3(-7.5, 2.0, -d * 0.5 + 0.9))  # the antlers are solid
	# green torches along the walls (glowing, not lights) and one soft fill light, so the hall
	# reads; the bonfires still decide where Grizzlemaw can be hurt
	var torch := ch._glow(Color(0.5, 1.0, 0.55), 5.0) as Material
	for k in 3:
		for side in [-1.0, 1.0]:
			var at: Vector3 = c + Vector3(side * (w * 0.5 - 0.55), 2.6, -d * 0.5 + 3.0 + k * 5.5)
			ch._box(F, Vector3(0.25, 0.25, 0.5), at + Vector3(0, -0.45, 0), m("bone"), false)
			var flame := MeshInstance3D.new()
			var fm := SphereMesh.new()
			fm.radius = 0.16
			fm.height = 0.42
			flame.mesh = fm
			flame.material_override = torch
			flame.set_meta("keep", true)
			flame.set_meta("ghostly", true)
			ch.floors[F].add_child(flame)
			flame.global_position = at
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.6, 0.95, 0.7)
	fill.light_energy = 2.4
	fill.omni_range = 19.0
	fill.omni_attenuation = 0.8
	ch.floors[F].add_child(fill)
	fill.global_position = c + Vector3(0, 5.5, 0)
	var moon_in := OmniLight3D.new()  # the moonbeam on the cage
	moon_in.light_color = Color(0.65, 0.75, 1.0)
	moon_in.light_energy = 1.2
	moon_in.omni_range = 6.0
	ch.floors[F].add_child(moon_in)
	moon_in.global_position = CAGE + Vector3(0, 4.5, 0)
	# bonfire rings (chapter7 lights them)
	for b in BONFIRES:
		ch._cyl(F, 0.9, 1.0, 0.35, (b as Vector3) + Vector3(0, 0.175, 0), m("darkstone"), 10, false)
	# the cage: bone bars round Dragon, in the middle of the north side
	var cg := CAGE
	for k in 9:
		var ang := k * TAU / 9.0
		if k == 0:
			continue  # the door, facing south
		ch._cyl(F, 0.09, 0.09, 3.2, cg + Vector3(sin(ang) * 1.8, 1.6, cos(ang) * 1.8), m("bone"), 6)
	cage_door = Node3D.new()
	cage_door.set_meta("keep", true)
	ch.floors[F].add_child(cage_door)
	cage_door.global_position = cg + Vector3(0, 0, 1.8)
	for k in 3:
		var bar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.09
		cm.height = 3.2
		bar.mesh = cm
		bar.material_override = m("bone")
		cage_door.add_child(bar)
		bar.position = Vector3(-0.5 + k * 0.5, 1.6, 0)
	cage_block = block(Vector3(1.6, 3.2, 0.3), cg + Vector3(0, 1.6, 1.8))  # the door, until it's torn off
	var lid: Node3D = ch._cyl(F, 2.0, 2.0, 0.3, cg + Vector3(0, 3.3, 0), m("bone"), 9, false)  # the cage's lid
	lid.set_meta("ghostly", true)  # overhead: nothing to walk into


func open_gate() -> void:
	gate_block.queue_free()
	var tw: Tween = ch.create_tween()
	tw.tween_property(gate_mesh, "position:y", gate_mesh.position.y + 5.6, 2.0).set_trans(Tween.TRANS_SINE)


func break_barricade(i: int) -> void:
	var b: Dictionary = barricades[i]
	(b["mesh"] as Node3D).hide()
	(b["body"] as Node).queue_free()


func tear_planks(i: int) -> void:
	var w: Dictionary = windows[i]
	w["left"] = maxi(w["left"] - 1, 0)
	for k in 3:
		(w["planks"][k] as Node3D).visible = k < w["left"]
	(w["body"] as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT if w["left"] > 0 else Node.PROCESS_MODE_DISABLED
	(w["body"] as StaticBody3D).collision_layer = 1 if w["left"] > 0 else 0


func nail_planks(i: int) -> void:
	var w: Dictionary = windows[i]
	w["left"] = 3
	for k in 3:
		(w["planks"][k] as Node3D).visible = true
	(w["body"] as StaticBody3D).collision_layer = 1
