extends Node
## Chapter 5 as a heist (design/chapter5-rework.md), the opening:
##   the CLIMB: a short, skippable cutscene up the sea cliff under the palace (it hides the
##     palace warming up, as the convoy ride did);
##   the TOWER: Rocket, Rudolph, Snorlax and Bruno quietly take the sentry tower on the cliff
##     edge (three watchmen) and switch on its cameras;
##   the GATE: Vanilia takes down the gate inspector and stands his post in his uniform.
## Then the cams screen (cams5.gd); later steps add the servants, Hedwig's vents and the Killers.

const TOWER := Vector3(-236, 0, -112)  # the sentry tower (the centre of its foot, 22 x 22 m)
const HALF := 11.0
const FLOOR_H := 7.0  # lobby 0, server room 7, control room 14, roof 20.6
const TOP := 14.0  # the control room's floor
const ROOF := 20.6
const EDGE_X := -214.0  # where the squad comes over the cliff
const CLIFF_Z := -140.6  # just off the cliff face, on the sea side
const CAMS := ["bruno", "rocket", "rudolph", "snorlax"]
const GATE_POST := Vector3(6.5, 0, 405.0)

var ch  # chapter5.gd
var watchmen: Array = []
var downed := 0
var screens: Array = []
var screen_mat: StandardMaterial3D
var beam: Node3D
var boat: Node3D
var climb_lights: Array = []
var inspector = null
var uniform := false
var started := 0.0  # when the current stage began (for the test's timings)


func _init(chapter) -> void:
	ch = chapter


func owns(stage: String) -> bool:
	return stage in ["climb", "tower", "gate"]


# ---------- building ----------

func build() -> void:
	var f := "bailey"
	var stone: Material = ch._arch("stone", Color(0.46, 0.44, 0.42), 0.92)
	var rock := Perf.surface("rock", Color(0.3, 0.3, 0.3), 0.95)
	# the foot of the cliff: a strip of boulders between the cliff and the sea
	ch._bx(f, Vector3(640, 1.0, 22), Vector3(0, -40.2, -151), rock, false)
	for i in 14:
		var x := EDGE_X - 60.0 + i * 9.0 + sin(i * 2.3) * 3.0
		ch._bx(f, Vector3(3.0 + fmod(i * 1.7, 3.0), 2.0 + fmod(i * 1.3, 2.5), 3.0), Vector3(x, -39.0, -145.0 - fmod(i * 3.1, 9.0)), rock, false)
	_build_tower(f)
	# the rowing boat that brought them, bobbing at the foot of the cliff
	boat = Node3D.new()
	boat.set_meta("keep", true)
	ch.floors[f].add_child(boat)
	boat.global_position = Vector3(EDGE_X + 6.0, -39.7, -163.0)
	var hull := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(2.6, 0.9, 7.0)
	hull.mesh = hm
	hull.material_override = ch._mat(Color(0.35, 0.24, 0.16))
	boat.add_child(hull)
	var bow := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(2.6, 1.8, 0.9)
	bow.mesh = pm
	bow.material_override = hull.material_override
	boat.add_child(bow)
	bow.rotation = Vector3(-PI * 0.5, 0, 0)
	bow.position = Vector3(0, 0, -4.3)
	var oar := MeshInstance3D.new()
	var om := BoxMesh.new()
	om.size = Vector3(5.5, 0.1, 0.25)
	oar.mesh = om
	oar.material_override = ch._mat(Color(0.6, 0.48, 0.32))
	boat.add_child(oar)
	oar.position = Vector3(0, 0.5, 0.5)
	oar.rotation.y = 0.3
	# the climb's own light: the boat's lantern and a little moonlight on the rock face
	for l in [[Vector3(EDGE_X + 6.0, -38.0, -160.0), Color(1.0, 0.7, 0.4), 2.5, 16.0], [Vector3(EDGE_X, -16.0, -152.0), Color(0.55, 0.65, 0.9), 1.6, 34.0],
			[Vector3(EDGE_X, 2.0, -138.0), Color(0.55, 0.65, 0.9), 1.2, 18.0]]:
		var ll: OmniLight3D = ch._light(f, l[0] - ch.origin[f], l[1], l[2], l[3])
		ll.shadow_enabled = false
		ll.set_meta("keep", true)
		climb_lights.append(ll)
	# the stair round the outer gate's guardhouse (where Vanilia changes): nothing to add


# ---------- the sentry tower: the palace's security headquarters ----------

## A modern security tower on the cliff edge, three floors and a roof full of kit:
##   lobby (0 m): a checkpoint with a metal detector and an x-ray belt, lockers, a gun rack,
##     the duty officer's monitors;
##   server room (7 m): rows of humming racks, cable trays, a generator, the cooling;
##   control room (14 m): glass all round, a wall of 18 camera screens, two rows of consoles,
##     the map table, the radio rack;
##   roof (20.6 m): a radar dome, dishes, masts with red lights, a helipad, the searchlight.
## A steel stair zig-zags up the east face: the server room door at 7 m, the control room at 14.
func _build_tower(f: String) -> void:
	var c := TOWER
	var x0 := c.x - HALF
	var x1 := c.x + HALF
	var z0 := c.z - HALF
	var z1 := c.z + HALF
	var wall: Material = ch._arch("ashlar", Color(0.8, 0.79, 0.76), 0.75)
	var base: Material = ch._arch("granite", Color(0.42, 0.43, 0.45), 0.5)
	var glass: StandardMaterial3D = ch._arch("glass", Color(0.32, 0.5, 0.58), 0.12).duplicate()
	glass.metallic = 0.5
	glass.emission_enabled = true
	glass.emission = Color(0.05, 0.16, 0.2)
	var floor_mat := Perf.surface("tiles", Color(0.52, 0.55, 0.58), 0.6)
	var T := 0.8
	# walls, storey by storey, with their doors (the lobby's from the south, the others off the stair)
	var doors := {0: [["s", c.x, 3.6, 4.2]], 1: [["e", c.z - 3.0, 2.4, 3.4]], 2: [["e", z1 - 1.6, 2.2, 3.4]]}
	for k in 3:
		var y := k * FLOOR_H
		var h := FLOOR_H if k < 2 else ROOF - TOP
		var mat: Material = glass if k == 2 else wall
		for side in ["s", "n", "e", "w"]:
			var along_x: bool = side in ["s", "n"]
			var fixed: float = {"s": z1 - T * 0.5, "n": z0 + T * 0.5, "e": x1 - T * 0.5, "w": x0 + T * 0.5}[side]
			var a0: float = x0 if along_x else z0
			var a1: float = x1 if along_x else z1
			var cur := a0
			for d in doors[k]:
				if d[0] != side:
					continue
				var da: float = d[1] - d[2] * 0.5
				var db: float = d[1] + d[2] * 0.5
				ch._wall_seg(f, along_x, fixed, cur, da, y, y + h, mat, T)
				ch._wall_seg(f, along_x, fixed, da, db, y + d[3], y + h, mat, T)
				cur = db
			ch._wall_seg(f, along_x, fixed, cur, a1, y, y + h, mat, T)
		# the floor above (and the roof)
		var top := y + h
		ch._bx(f, Vector3(HALF * 2, 0.6, HALF * 2), Vector3(c.x, top - 0.3, c.z), wall if k == 2 else floor_mat)
	ch._bx(f, Vector3(HALF * 2 - 1.7, 0.1, HALF * 2 - 1.7), Vector3(c.x, 0.05, c.z), floor_mat, false)  # clear of the walls' faces and the ground
	# a dark granite plinth, bands between the storeys, a deep cornice
	# (rings round the outside walls only: a full slab would cover the floor you walk on)
	_trim_ring(f, 0.15, 0.0, 0.9, base, [["s", c.x, 3.6]])
	_trim_ring(f, 0.2, FLOOR_H - 0.25, FLOOR_H + 0.25, base, [["e", c.z - 3.0, 2.4]])
	_trim_ring(f, 0.2, TOP - 0.25, TOP + 0.25, base, [["e", z1 - 1.6, 2.2]])
	ch._bx(f, Vector3(HALF * 2 + 1.0, 0.7, HALF * 2 + 1.0), Vector3(c.x, ROOF - 0.2, c.z), base, false)
	_tower_windows(f)
	_tower_stair(f)
	_tower_lobby(f)
	_tower_servers(f)
	_tower_control(f)
	_tower_roof(f)
	ch._sign(f, "SECURITY CONTROL", Vector3(c.x, 5.2, z1 + 0.08) - ch.origin[f], 0.0, Color(0.6, 0.95, 1.0), 110)
	for l in [[Vector3(c.x, 5.5, c.z), Color(0.85, 0.92, 1.0), 1.4], [Vector3(c.x, 12.5, c.z), Color(0.5, 0.8, 1.0), 1.2], [Vector3(c.x, 19.2, c.z), Color(0.7, 0.9, 1.0), 1.5]]:
		var lt: OmniLight3D = ch._light(f, l[0] - ch.origin[f], l[1], l[2], 16.0)
		lt.shadow_enabled = false


## A band of trim round the tower's foot or a storey line: from `out` metres outside the walls to
## the walls' inner face, from ya to yb, with gaps [side, centre, width] for the doors.
func _trim_ring(f: String, out: float, ya: float, yb: float, mat: Material, gaps: Array) -> void:
	var c := TOWER
	var e := HALF + out
	var t := out + 0.7  # stops 0.1 m inside the wall, so no face lies on the wall's inner face
	for side in ["s", "n", "e", "w"]:
		var along_x: bool = side in ["s", "n"]
		var fixed: float = {"s": c.z + e - t * 0.5, "n": c.z - e + t * 0.5, "e": c.x + e - t * 0.5, "w": c.x - e + t * 0.5}[side]
		# the south and north runs take the corners; east and west fit between them, a hair
		# short so their ends don't sit face to face with the corner pieces
		var trim := 0.0 if along_x else t + 0.02
		var a0: float = (c.x if along_x else c.z) - e + trim
		var a1: float = (c.x if along_x else c.z) + e - trim
		var cur := a0
		for g in gaps:
			if g[0] != side:
				continue
			_trim_seg(f, along_x, fixed, cur, g[1] - g[2] * 0.5, ya, yb, mat, t)
			cur = g[1] + g[2] * 0.5
		_trim_seg(f, along_x, fixed, cur, a1, ya, yb, mat, t)


func _trim_seg(f: String, along_x: bool, fixed: float, a: float, b: float, ya: float, yb: float, mat: Material, t: float) -> void:
	if b - a < 0.05:
		return
	if along_x:
		ch._bx(f, Vector3(b - a, yb - ya, t), Vector3((a + b) * 0.5, (ya + yb) * 0.5, fixed), mat, false)
	else:
		ch._bx(f, Vector3(t, yb - ya, b - a), Vector3(fixed, (ya + yb) * 0.5, (a + b) * 0.5), mat, false)


## Ribbon windows round the two concrete storeys (lit glass, painted on: the walls stay solid),
## CCTV on the corners, floodlights under the cornice.
func _tower_windows(f: String) -> void:
	var c := TOWER
	var L = ch.life
	L.bit_cell = "fill"
	for side in [[Vector3(0, 0, 1), 0.0], [Vector3(0, 0, -1), PI], [Vector3(1, 0, 0), PI * 0.5], [Vector3(-1, 0, 0), -PI * 0.5]]:
		var n: Vector3 = side[0]
		var along := Vector3(n.z, 0, -n.x)
		for y in [3.4, 10.4]:
			for i in range(-3, 4):
				var p: Vector3 = c + n * (HALF + 0.04) + along * (i * 3.0) + Vector3(0, y, 0)
				if y < 5.0 and n.z > 0.5 and absf(i * 3.0) < 3.0:
					continue  # the lobby door
				if n.x > 0.5:
					continue  # the stair side: blank concrete behind the steps
				L.bit(f, "box", p, Color(0.55, 0.8, 0.95), Vector3(2.4, 1.9, 0.08), side[1], 0.5)
				L.bit(f, "box", p + Vector3(0, -1.05, 0) + n * 0.12, Color(0.3, 0.31, 0.33), Vector3(2.6, 0.12, 0.3), side[1])
		# CCTV at both corners of each face, and floodlights looking down
		for s2 in [-1.0, 1.0]:
			var corner: Vector3 = c + n * (HALF + 0.3) + along * (HALF - 0.6) * s2 + Vector3(0, 6.4, 0)
			_cctv(f, corner, n)
			L.bit(f, "box", c + n * (HALF + 0.5) + along * 6.0 * s2 + Vector3(0, ROOF - 1.0, 0), Color(1, 1, 0.9), Vector3(0.9, 0.35, 0.6), side[1], 3.0)
	L.bit_cell = ""


## A security camera on a wall bracket, looking out along n.
func _cctv(f: String, at: Vector3, n: Vector3) -> void:
	var L = ch.life
	var yaw := atan2(n.x, n.z)
	L.bit(f, "box", at - n * 0.15, Color(0.85, 0.86, 0.88), Vector3(0.12, 0.12, 0.4), yaw)
	L.bit(f, "box", at + n * 0.2 + Vector3(0, -0.12, 0), Color(0.92, 0.93, 0.95), Vector3(0.3, 0.26, 0.6), yaw)
	L.bit(f, "ball", at + n * 0.52 + Vector3(0, -0.12, 0), Color(1.0, 0.15, 0.1), Vector3(0.1, 0.1, 0.1), yaw, 3.0)


## The steel stair up the east face: 0 -> 7 m going north, a concrete landing core, 7 -> 14 m
## coming back south, and a landing at the control room door.
func _tower_stair(f: String) -> void:
	var x1 := TOWER.x + HALF
	var z1 := TOWER.z + HALF
	var lane_a := x1 + 1.4
	var lane_b := x1 + 3.8
	var conc := Perf.surface("concrete", Color(0.62, 0.62, 0.6), 0.9)
	ch._ramp(f, Vector3(lane_a, 0, z1 - 1.6), Vector3(0, 0, -1), FLOOR_H, 0.0)
	var a_top := z1 - 1.6 - FLOOR_H * 1.54
	ch._bx(f, Vector3(4.8, FLOOR_H, 3.2), Vector3(x1 + 2.6, FLOOR_H * 0.5, a_top - 1.6), conc)
	ch._ramp(f, Vector3(lane_b, FLOOR_H, a_top), Vector3(0, 0, 1), FLOOR_H, 0.0)
	ch._bx(f, Vector3(4.8, 0.5, 3.8), Vector3(x1 + 2.6, TOP - 0.25, z1 - 1.3), conc)
	for p in [Vector3(x1 + 4.9, 0, z1 + 0.6), Vector3(x1 + 4.9, 0, z1 - 4.0)]:
		ch.life.bit(f, "box", p + Vector3(0, TOP * 0.5 - 0.3, 0), Color(0.3, 0.31, 0.33), Vector3(0.3, TOP - 0.5, 0.3))


## Kenney furniture, centred on `at` whatever its pivot. Front faces +Z before yaw.
var _k_centre := {}

func _k(f: String, name: String, at: Vector3, yaw := 0.0, s := 2.0) -> void:
	var path := "office/%s.glb" % name
	if not _k_centre.has(path):
		var inst: Node3D = (load("res://assets/" + path) as PackedScene).instantiate()
		var box := AABB()
		var first := true
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != inst:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var b: AABB = t * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		inst.free()
		_k_centre[path] = Vector3(box.get_center().x, 0, box.get_center().z)
	var off: Vector3 = Basis(Vector3.UP, yaw) * (_k_centre[path] * s)
	ch._prop(f, path, at - off - ch.origin[f], yaw, s)


func _ceiling_lights(f: String, y: float) -> void:
	for i in [-1, 1]:
		for j in [-1, 0, 1]:
			ch.life.bit(f, "box", TOWER + Vector3(i * 5.0, y - 0.1, j * 6.0), Color(0.95, 0.97, 1.0), Vector3(2.6, 0.08, 0.7), 0.0, 1.2)


## The lobby: in through the south door, past the detector and the x-ray belt.
func _tower_lobby(f: String) -> void:
	var c := TOWER
	var L = ch.life
	L.bit_cell = "fill"
	var grey := Color(0.55, 0.57, 0.6)
	var z1 := c.z + HALF
	# the metal detector arch and the x-ray machine just inside the door
	for x in [-1.1, 1.1]:
		L.bit(f, "box", Vector3(c.x + x, 1.25, z1 - 3.5), grey, Vector3(0.3, 2.5, 0.6))
	L.bit(f, "box", Vector3(c.x, 2.6, z1 - 3.5), grey, Vector3(2.5, 0.3, 0.6))
	L.bit(f, "box", Vector3(c.x, 2.45, z1 - 3.2), Color(0.3, 1.0, 0.5), Vector3(0.5, 0.08, 0.05), 0.0, 1.2)
	L.bit(f, "box", Vector3(c.x + 5.0, 0.55, z1 - 3.6), Color(0.62, 0.64, 0.68), Vector3(1.3, 1.1, 3.2))
	L.bit(f, "box", Vector3(c.x + 5.0, 1.12, z1 - 3.6), Color(0.12, 0.12, 0.13), Vector3(0.9, 0.05, 3.4))
	L.bit(f, "box", Vector3(c.x + 5.0, 1.1, z1 - 1.6), Color(0.7, 0.72, 0.75), Vector3(1.5, 1.2, 0.9))  # the scanner hood
	_k(f, "computerScreen", Vector3(c.x + 6.2, 1.1, z1 - 4.8), -PI * 0.5)
	# lockers down the east wall
	for i in 9:
		var z := c.z + 7.0 - i * 1.0
		L.bit(f, "box", Vector3(c.x + HALF - 1.1, 1.2, z), Color(0.35, 0.45, 0.55) if i % 2 == 0 else Color(0.33, 0.42, 0.52), Vector3(0.6, 2.4, 0.95))
		L.bit(f, "box", Vector3(c.x + HALF - 1.42, 1.3, z + 0.3), Color(0.8, 0.82, 0.85), Vector3(0.04, 0.3, 0.06))
	# the gun rack on the north wall
	L.bit(f, "box", Vector3(c.x - 2.0, 1.4, c.z - HALF + 1.0), Color(0.25, 0.26, 0.28), Vector3(5.0, 2.2, 0.3))
	for i in 7:
		L.bit(f, "box", Vector3(c.x - 4.2 + i * 0.7, 1.4, c.z - HALF + 1.25), Color(0.08, 0.08, 0.09), Vector3(0.12, 1.6, 0.14))
	# the duty officer's desk and monitors on the west wall
	for z in [-2.4, 0.0, 2.4]:
		_k(f, "desk", Vector3(c.x - HALF + 1.6, 0, c.z + z), PI * 0.5)
		_k(f, "computerScreen", Vector3(c.x - HALF + 1.4, 0.76, c.z + z - 0.35), PI * 0.5)
		_k(f, "computerScreen", Vector3(c.x - HALF + 1.4, 0.76, c.z + z + 0.4), PI * 0.5)
	for i in 3:
		for j in 2:
			L.bit(f, "box", Vector3(c.x - HALF + 0.86, 2.6 + j * 1.0, c.z - 2.4 + i * 2.4), Color(0.4, 0.8, 1.0), Vector3(0.05, 0.85, 1.5), 0.0, 1.2)
	# coffee, a sofa, plants, a bin, the telly
	_k(f, "sideTableDrawers", Vector3(c.x - HALF + 1.4, 0, c.z - HALF + 1.6), PI * 0.5)
	_k(f, "kitchenCoffeeMachine", Vector3(c.x - HALF + 1.4, 1.0, c.z - HALF + 1.6), PI * 0.5)
	_k(f, "loungeSofa", Vector3(c.x - 5.5, 0, c.z + HALF - 1.6), PI)
	_k(f, "tableCoffeeGlass", Vector3(c.x - 5.5, 0, c.z + HALF - 3.4), 0.0)
	for p in [Vector3(c.x - 2.6, 0, c.z + HALF - 1.4), Vector3(c.x + 2.6, 0, c.z + HALF - 1.4), Vector3(c.x + 6.5, 0, c.z - HALF + 1.4)]:
		_k(f, "pottedPlant", p, 0.0, 2.4)
	_k(f, "trashcan", Vector3(c.x + 3.6, 0, c.z + HALF - 1.4), 0.0)
	_k(f, "televisionModern", Vector3(c.x + 1.5, 2.6, c.z - HALF + 0.9), 0.0)
	_ceiling_lights(f, FLOOR_H - 0.6)
	L.bit_cell = ""


## The server room: three rows of racks, blinking, with the guard's aisle down the middle.
func _tower_servers(f: String) -> void:
	var c := TOWER
	var y := FLOOR_H
	var L = ch.life
	L.bit_cell = "fill"
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for row in [[c.z + 5.5, 1.0], [c.z - 6.0, -1.0], [c.z + 9.0, 1.0]]:
		var zr: float = row[0]
		var face: float = row[1] * -1.0  # the fronts look into the aisle
		for i in 12:
			var x := c.x - 6.8 + i * 1.0
			L.bit(f, "box", Vector3(x, y + 1.35, zr), Color(0.08, 0.09, 0.1), Vector3(0.92, 2.7, 1.1))
			for k in 4:
				var col: Color = [Color(0.3, 1.0, 0.45), Color(0.3, 0.7, 1.0), Color(1.0, 0.75, 0.2)][rng.randi() % 3]
				L.bit(f, "box", Vector3(x + rng.randf_range(-0.25, 0.25), y + 0.5 + k * 0.55, zr + face * 0.56), col, Vector3(0.3, 0.04, 0.02), 0.0, 1.2)
		# cable trays over each row
		L.bit(f, "box", Vector3(c.x - 1.3, y + 3.3, zr), Color(0.85, 0.7, 0.15), Vector3(12.4, 0.12, 0.7))
	# the generator, the cooling units and a workstation at the end of the aisle
	L.bit(f, "box", Vector3(c.x + 7.5, y + 1.0, c.z - 8.5), Color(0.95, 0.75, 0.12), Vector3(3.0, 2.0, 1.8))
	L.bit(f, "box", Vector3(c.x + 7.5, y + 1.2, c.z - 7.55), Color(0.15, 0.15, 0.16), Vector3(2.2, 1.0, 0.08))
	for z in [-5.0, 5.0]:
		L.bit(f, "box", Vector3(c.x - HALF + 1.4, y + 1.1, c.z + z), Color(0.88, 0.9, 0.92), Vector3(1.0, 2.2, 1.6))
		L.bit(f, "box", Vector3(c.x - HALF + 1.92, y + 1.6, c.z + z), Color(0.3, 0.32, 0.35), Vector3(0.04, 0.9, 1.2))
	_k(f, "desk", Vector3(c.x - HALF + 1.6, y, c.z - 1.0), PI * 0.5)
	_k(f, "laptop", Vector3(c.x - HALF + 1.5, y + 0.76, c.z - 1.0), PI * 0.5)
	_k(f, "cardboardBoxClosed", Vector3(c.x + 8.5, y, c.z + 9.0), 0.3)
	_k(f, "cardboardBoxOpen", Vector3(c.x + 8.2, y, c.z + 7.6), -0.4)
	_ceiling_lights(f, TOP - 0.6)
	L.bit_cell = ""


## The control room (design/plans/ch5-control-room.svg): laid out like an ops centre round
## the camera wall. A front row of consoles, a raised platform with the rear row and the
## supervisor's desk, the map table behind; each corner does one job: comms (NE), a break nook
## behind glass (SW), the entry with lockers (SE). The middle stays clear for the fights.
func _tower_control(f: String) -> void:
	var c := TOWER
	var y := TOP
	var L = ch.life
	# the camera wall: 3 rows of 6 screens on the west wall (live feeds from step 3 on)
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.04, 0.05, 0.06)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.35, 0.8, 1.0)
	screen_mat.emission_energy_multiplier = 0.0
	var sm := BoxMesh.new()
	sm.size = Vector3(0.06, 1.35, 2.45)
	for row in 3:
		for i in 6:
			var s := MeshInstance3D.new()
			s.mesh = sm
			s.material_override = screen_mat
			s.set_meta("keep", true)
			ch.floors[f].add_child(s)
			s.global_position = Vector3(c.x - HALF + 0.85, y + 1.5 + row * 1.5, c.z - 7.5 + i * 2.6)
			screens.append(s)
	L.bit_cell = "fill"
	L.bit(f, "box", Vector3(c.x - HALF + 0.82, y + 3.0, c.z - 1.0), Color(0.1, 0.1, 0.11), Vector3(0.04, 4.8, 16.0))
	L.bit(f, "box", _cr(-9.8, -1.0, 0.45), Color(0.13, 0.14, 0.16), Vector3(0.8, 0.9, 14.8))  # the equipment ledge
	for i in 14:
		L.bit(f, "box", _cr(-9.38, -7.8 + i * 1.05, 0.7), [Color(0.2, 1.0, 0.4), Color(1.0, 0.25, 0.2)][i % 2], Vector3(0.03, 0.05, 0.05), 0.0, 1.2)
	# the front row: four consoles in a shallow curve, facing the wall
	var front := [-4.8, -1.6, 1.6, 4.8]
	for i in 4:
		var z: float = front[i]
		var xr: float = -6.1 + (0.35 if i in [0, 3] else 0.0)
		# Kenney pieces face +Z at yaw 0 (a desk chair's sitter too): the screens face east to the
		# operator, the operator faces west to the camera wall
		_k(f, "desk", _cr(xr, z), PI * 0.5)
		_k(f, "computerScreen", _cr(xr - 0.2, z - 0.4, 0.76), PI * 0.5)
		_k(f, "computerScreen", _cr(xr - 0.2, z + 0.4, 0.76), PI * 0.5)
		_k(f, "computerKeyboard", _cr(xr + 0.2, z, 0.76), PI * 0.5)
		_k(f, "chairDesk", _cr(xr + 1.3, z), -PI * 0.5)
		# what an operator keeps at hand: a mug and the shift's notes
		L.bit(f, "cyl", _cr(xr + 0.35, z + 0.8, 0.86), [Color(0.95, 0.95, 0.95), Color(0.8, 0.3, 0.25)][i % 2], Vector3(0.16, 0.2, 0.16))
		L.bit(f, "box", _cr(xr + 0.3, z - 0.85, 0.77), Color(0.96, 0.96, 0.92), Vector3(0.4, 0.02, 0.3), 0.2)
	# the platform (a low dais, not a step you trip on), the rear row and the supervisor
	L.bit(f, "box", _cr(0.6, 0.0, 0.06), Color(0.24, 0.27, 0.3), Vector3(8.4, 0.12, 14.4))
	L.bit(f, "box", _cr(-3.55, 0.0, 0.125), Color(0.35, 0.8, 1.0), Vector3(0.06, 0.02, 14.4), 0.0, 1.2)  # a lit edge
	for z in [-3.75, -1.25, 1.25, 3.75]:
		_k(f, "desk", _cr(-1.9, z, 0.12), PI * 0.5)
		_k(f, "computerScreen", _cr(-2.1, z, 0.88), PI * 0.5)
		_k(f, "computerKeyboard", _cr(-1.7, z, 0.88), PI * 0.5)
		_k(f, "chairDesk", _cr(-0.6, z, 0.12), -PI * 0.5)
	_k(f, "desk", _cr(2.2, 0.0, 0.12), PI * 0.5)
	_k(f, "laptop", _cr(2.2, -0.4, 0.88), PI * 0.5)
	_k(f, "chairDesk", _cr(3.5, 0.0, 0.12), -PI * 0.5)
	L.bit(f, "cyl", _cr(2.3, 0.9, 1.15), Color(0.2, 0.2, 0.2), Vector3(0.06, 0.5, 0.06))
	L.bit(f, "ball", _cr(2.3, 0.9, 1.42), Color(1.0, 0.75, 0.4), Vector3(0.3, 0.2, 0.3), 0.0, 3.0)  # the one warm lamp
	# the map table: the palace glowing on its top
	L.bit(f, "box", _cr(7.1, 0.0, 0.5), Color(0.15, 0.16, 0.18), Vector3(2.2, 1.0, 4.0))
	L.bit(f, "box", _cr(7.1, 0.0, 1.02), Color(0.2, 0.55, 0.9), Vector3(2.0, 0.04, 3.7), 0.0, 1.2)
	for p in [Vector3(0.4, 0, -0.8), Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 1.2), Vector3(-0.3, 0, -1.4)]:
		L.bit(f, "box", _cr(7.1 + p.x, p.z, 1.1), Color(0.6, 0.9, 1.0), Vector3(0.5, 0.12, 0.4), 0.0, 1.2)
	L.bit(f, "ball", _cr(7.4, 0.2, 1.15), Color(1.0, 0.3, 0.2), Vector3(0.18, 0.18, 0.18), 0.0, 3.0)
	# the comms bay (NE): the radio rack along the north wall, red standby lights
	L.bit(f, "box", _cr(8.0, -9.6, 1.3), Color(0.12, 0.12, 0.13), Vector3(4.0, 2.6, 1.0))
	for k in 5:
		for j in 4:
			L.bit(f, "box", _cr(6.5 + j * 1.0, -9.08, 0.6 + k * 0.45), Color(1.0, 0.25, 0.2) if (k + j) % 3 == 0 else Color(0.3, 1.0, 0.5), Vector3(0.5, 0.05, 0.02), 0.0, 1.2)
	_k(f, "radio", _cr(7.0, -9.6, 2.6), 0.0)
	_k(f, "speaker", _cr(9.6, -8.4), 0.0)
	# the break nook (SW) behind a glass partition: a sofa looking out to sea, the coffee bar
	L.bit(f, "box", _cr(-8.1, 6.15, 1.4), Color(0.55, 0.75, 0.85), Vector3(4.2, 2.8, 0.15))
	L.bit(f, "box", _cr(-8.1, 6.15, 2.85), Color(0.3, 0.32, 0.34), Vector3(4.2, 0.1, 0.2))
	_k(f, "loungeSofa", _cr(-8.0, 7.2), 0.0)
	L.bit(f, "box", _cr(-9.8, 8.6, 0.5), Color(0.55, 0.45, 0.35), Vector3(0.8, 1.0, 3.0))
	_k(f, "kitchenCoffeeMachine", _cr(-9.8, 8.0, 1.0), PI * 0.5)
	_k(f, "kitchenFridgeSmall", _cr(-9.7, 9.7), PI * 0.5)
	_k(f, "pottedPlant", _cr(-4.0, 9.6), 0.0, 2.4)
	L.bit(f, "ball", _cr(-9.6, 9.0, 2.4), Color(1.0, 0.75, 0.4), Vector3(0.35, 0.35, 0.35), 0.0, 3.0)
	# the entry (SE): lockers on the east wall, the badge reader by the door
	for i in 3:
		L.bit(f, "box", _cr(9.75, 6.5 + i * 0.6, 1.0), Color(0.45, 0.5, 0.56), Vector3(0.7, 2.0, 0.56))
	L.bit(f, "box", _cr(10.15, 7.9, 1.3), Color(0.1, 0.1, 0.1), Vector3(0.05, 0.3, 0.2))
	L.bit(f, "box", _cr(10.12, 7.9, 1.38), Color(0.2, 1.0, 0.4), Vector3(0.02, 0.05, 0.08), 0.0, 1.2)
	# the duty roster on the north wall, a plant in the corner
	L.bit(f, "box", _cr(-4.0, -HALF + 0.85, 2.4), Color(0.95, 0.96, 0.97), Vector3(4.0, 2.0, 0.06))
	for i in 5:
		L.bit(f, "box", _cr(-5.4 + i * 0.7, -HALF + 0.9, 2.6 - (i % 2) * 0.4), Color(0.2, 0.35, 0.8), Vector3(0.5, 0.06, 0.02))
	_k(f, "pottedPlant", _cr(9.5, 4.5), 0.0, 2.4)
	# cool light strips over the console rows (dim, so the screens glow)
	for x in [-5.0, -0.8]:
		L.bit(f, "box", _cr(x, -0.5, ROOF - TOP - 0.7), Color(0.85, 0.93, 1.0), Vector3(0.4, 0.08, 12.0), 0.0, 1.2)
	L.bit_cell = ""


## A point in the control room: metres from the tower's centre, on its floor.
func _cr(lx: float, lz: float, ly := 0.0) -> Vector3:
	return Vector3(TOWER.x + lx, TOP + ly, TOWER.z + lz)


## The roof: a parapet, the radar dome, two dishes, masts with red lights, a helipad and the
## searchlight sweeping the sea.
func _tower_roof(f: String) -> void:
	var c := TOWER
	var y := ROOF
	var L = ch.life
	var white := Color(0.92, 0.93, 0.95)
	var wall: Material = ch._arch("ashlar", Color(0.8, 0.79, 0.76), 0.75)
	for side in [[Vector3(HALF * 2, 1.0, 0.4), Vector3(0, 0.5, HALF - 0.2)], [Vector3(HALF * 2, 1.0, 0.4), Vector3(0, 0.5, -HALF + 0.2)],
			[Vector3(0.4, 1.0, HALF * 2), Vector3(HALF - 0.2, 0.5, 0)], [Vector3(0.4, 1.0, HALF * 2), Vector3(-HALF + 0.2, 0.5, 0)]]:
		ch._bx(f, side[0], c + Vector3(0, y, 0) + side[1], wall)
	L.bit_cell = "fill"
	# the radar
	L.bit(f, "cyl", Vector3(c.x - 6.0, y + 0.8, c.z - 6.0), Color(0.6, 0.62, 0.65), Vector3(2.4, 1.6, 2.4))
	L.bit(f, "ball", Vector3(c.x - 6.0, y + 3.4, c.z - 6.0), white, Vector3(4.6, 4.6, 4.6))
	# dishes on posts, tilted at the sky
	for p in [Vector3(6.0, 0, -6.5), Vector3(6.0, 0, 6.0)]:
		L.bit(f, "cyl", c + p + Vector3(0, y + 0.9, 0), Color(0.4, 0.42, 0.45), Vector3(0.3, 1.8, 0.3))
		L.bit(f, "cyl", c + p + Vector3(0, y + 2.3, 0), white, Vector3(2.6, 0.25, 2.6), 0.6, 0.0, Color.BLACK, 0.8)
		L.bit(f, "cyl", c + p + Vector3(0.5, y + 2.7, 0), Color(0.4, 0.42, 0.45), Vector3(0.08, 1.4, 0.08), 0.6, 0.0, Color.BLACK, 0.8)
	# masts with blinking red lights
	for p in [Vector3(-9.5, 0, 9.5), Vector3(9.5, 0, -9.5), Vector3(-9.5, 0, -1.0)]:
		L.bit(f, "cyl", c + p + Vector3(0, y + 4.5, 0), Color(0.75, 0.76, 0.78), Vector3(0.18, 9.0, 0.18))
		for k in 3:
			L.bit(f, "box", c + p + Vector3(0, y + 2.5 + k * 2.5, 0), Color(0.75, 0.76, 0.78), Vector3(1.2, 0.06, 0.06), k * 0.7)
		L.bit(f, "ball", c + p + Vector3(0, y + 9.1, 0), Color(1.0, 0.1, 0.08), Vector3(0.35, 0.35, 0.35), 0.0, 3.0)
	# the helipad
	L.bit(f, "cyl", Vector3(c.x + 1.0, y + 0.03, c.z + 2.0), Color(0.18, 0.19, 0.2), Vector3(10.0, 0.04, 10.0))
	L.bit(f, "ring", Vector3(c.x + 1.0, y + 0.07, c.z + 2.0), Color(0.95, 0.85, 0.2), Vector3(9.0, 0.6, 9.0))
	for b in [[Vector3(-1.3, 0, 0), Vector3(0.6, 0.05, 4.0)], [Vector3(1.3, 0, 0), Vector3(0.6, 0.05, 4.0)], [Vector3(0, 0, 0), Vector3(2.4, 0.05, 0.6)]]:
		L.bit(f, "box", Vector3(c.x + 1.0, y + 0.08, c.z + 2.0) + b[0], white, b[1])
	# air-con units along the south edge
	for i in 3:
		L.bit(f, "box", Vector3(c.x - 6.0 + i * 3.2, y + 0.7, c.z + 9.2), Color(0.8, 0.81, 0.83), Vector3(2.4, 1.4, 1.4))
		L.bit(f, "cyl", Vector3(c.x - 6.0 + i * 3.2, y + 1.42, c.z + 9.2), Color(0.25, 0.26, 0.28), Vector3(1.0, 0.05, 1.0))
	L.bit_cell = ""
	# the searchlight on the north edge
	L.bit(f, "cyl", Vector3(c.x, y + 0.8, c.z - 8.5), Color(0.3, 0.31, 0.33), Vector3(1.4, 1.6, 1.4))
	var lamp: Node3D = ch._cy(f, 0.8, 1.2, Vector3(c.x, y + 2.0, c.z - 8.5), ch._glow(Color(1.0, 0.95, 0.8), 4.0), 10, false)
	lamp.set_meta("keep", true)
	beam = Node3D.new()
	beam.set_meta("keep", true)
	ch.floors[f].add_child(beam)
	beam.global_position = Vector3(c.x, y + 2.0, c.z - 8.5)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 7.0
	cm.height = 60.0
	cm.radial_segments = 12
	cm.rings = 1
	cone.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(0.16, 0.15, 0.11)  # added on top of the night: a faint beam
	cone.material_override = bm
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(cone)
	cone.position = Vector3(0, -2.0, -30.0)
	cone.rotation.x = PI * 0.5 + 0.07


func _process(delta: float) -> void:
	if beam and is_instance_valid(beam):
		beam.rotation.y = sin(Time.get_ticks_msec() * 0.00018) * 1.1  # sweeps the sea, back and forth
	if boat and boat.visible:
		var t := Time.get_ticks_msec() * 0.001
		boat.rotation = Vector3(sin(t * 0.9) * 0.05, 0.25, sin(t * 1.3) * 0.06)
	if ch.stage == "tower" or ch.stage == "gate":
		ch._warnings_tick(delta)
		ch._loud_tick()


func status() -> String:
	match ch.stage:
		"climb":
			return "Up the sea cliff"
		"tower":
			return "Take the sentry tower quietly: the watchmen (%d/%d)" % [downed, watchmen.size()]
		"gate":
			if inspector and is_instance_valid(inspector) and inspector.is_alive():
				return "Vanilia: take down the gate inspector without being seen"
			return "Vanilia: put on his uniform at the gate post"
	return ""


func goal() -> Variant:
	match ch.stage:
		"tower":
			for w in watchmen:
				if is_instance_valid(w) and w.is_alive():
					return w.global_position
		"gate":
			if inspector and is_instance_valid(inspector) and inspector.is_alive():
				return inspector.global_position
			if not uniform:
				return GATE_POST
	return null


# ---------- the climb ----------

## Every toy at the foot of the cliff, then up it in a short cutscene. Tap to skip.
func opening() -> void:
	ch.stage = "climb"
	started = _now()
	ch._objective(status())
	for t in ch.everyone:
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.visible = true
	await _climb_scene()
	for l in climb_lights:
		(l as Light3D).visible = false
	boat.visible = false
	# wait for the palace to finish warming up, if a phone is slow
	if ch.warm and not ch.warm.done:
		ch.main.hud.show_banner("", "The palace is waking up…", 2.0)
		await ch.warm.finished
	await _start_tower()


func _climb_scene() -> void:
	ch.cine_skip = false
	ch.cine_cam = Camera3D.new()
	ch.cine_cam.far = 900.0
	ch.add_child(ch.cine_cam)
	ch.cine_cam.make_current()
	ch.main.hud.cinema = true
	var climbers: Array = ch.everyone.duplicate()
	var tws: Array = []
	# everyone on the boulders at the foot, facing the rock
	var n := climbers.size()
	for i in n:
		var t = climbers[i]
		var x := EDGE_X - 9.0 + 18.0 * i / float(n - 1)
		t.global_position = Vector3(x, -38.4, CLIFF_Z - 1.6 - fmod(i * 1.7, 2.0))
		t.face_yaw = PI
		t.model.rotation.y = PI
	# 1: wide from the sea: the boat, the rock, the palace lit up far above
	ch._shot(Vector3(EDGE_X + 40, -31, -215), Vector3(EDGE_X, -8, -140), 46.0, null, null, Vector3(-0.8, 0.5, 0.9))
	ch.radio("DRAGON", "The cliff's sheer, so nobody guards it. Up you go. Quietly.", 4.0, true)
	for i in n:
		tws.append(_climb(climbers[i], i))
	await ch._cine_wait(4.5)
	# 2: close, beside the climbers: Edith first, of course
	ch._shot(Vector3(EDGE_X + 7, -22, CLIFF_Z - 7), Vector3(EDGE_X - 2, -17, CLIFF_Z), 42.0, null, null, Vector3(0, 0.9, 0))
	await ch._say("EDITH", "Handholds every half metre. Somebody built this wall to be climbed.", 4.0)
	# 3: Flopsy hops up past everyone; Hedwig doesn't bother climbing
	var flop = ch._toy("flopsy")
	ch._shot(Vector3(EDGE_X - 10, -10, CLIFF_Z - 9), Vector3(0, 0.6, 0), 44.0, null, flop)
	await ch._say("FLOPSY", "Wheee! Hup! Hup!", 2.2)
	await ch._say("HEDWIG", "Some of us have WINGS, Flopsy. Show-off.", 2.8)
	# 4: from the top, looking down: Bruno and Rudolph hauling Snorlax up on a rope
	var snor = ch._toy("snorlax")
	ch._shot(Vector3(5.0, 8.0, -8.0), Vector3(0, 0.6, 0), 48.0, snor, snor)  # out over the sea, following him up
	await ch._say("SNORLAX", "...Are we there yet.", 2.4)
	await ch._say("BRUNO", "Stop. Eating. The rope.", 2.6)
	# 5: over the edge, the sentry tower ahead
	ch._shot(Vector3(EDGE_X + 16, 1.6, -137.0), TOWER + Vector3(0, 11, 0), 52.0, null, null, Vector3(-0.3, 0.08, 0))
	await ch._cine_wait(1.0)
	await ch._say("DRAGON", "That's the sentry tower. Rocket, Rudolph, Snorlax, Bruno: take it, and its cameras. Not a sound.", 5.0)
	await ch._say("DRAGON", "Vanilia: the main gate. Everyone else, keep your heads down until it's ours.", 4.0)
	# skipped, or done
	for tw in tws:
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	ch.main.hud.cinema = false
	ch.main.camera_rig.cam.make_current()
	ch.cine_cam.queue_free()
	ch.cine_cam = null


## One toy up the cliff, hand over hand (Flopsy in big leaps, Hedwig flies, Snorlax is hauled).
func _climb(t, i: int) -> Tween:
	var x: float = t.global_position.x
	var tw: Tween = ch.create_tween()
	var wait := 0.6 + fmod(i * 0.37, 1.6)
	tw.tween_interval(wait)
	tw.tween_property(t, "global_position", Vector3(x, -37.0, CLIFF_Z), 0.4)
	var y := -37.0
	match t.kit_id:
		"hedwig":
			tw.tween_property(t, "global_position", Vector3(x, 0.4, CLIFF_Z + 1.0), 5.0).set_trans(Tween.TRANS_SINE)
		"flopsy":
			while y < -2.0:
				y = minf(y + 5.0, -2.0)
				tw.tween_property(t, "global_position", Vector3(x, y, CLIFF_Z), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.5)
		"snorlax":
			tw.tween_interval(4.0)
			tw.tween_property(t, "global_position", Vector3(x, -2.0, CLIFF_Z - 0.6), 15.0).set_trans(Tween.TRANS_SINE)
		_:
			var step := 1.1 + fmod(i * 0.23, 0.5)
			var secs := 0.32 + fmod(i * 0.11, 0.2)
			var k := 0
			while y < -2.0:
				y = minf(y + step, -2.0)
				k += 1
				var lean := 0.12 if k % 2 == 0 else -0.12
				tw.tween_property(t, "global_position", Vector3(x, y, CLIFF_Z), secs).set_trans(Tween.TRANS_QUAD)
				tw.parallel().tween_property(t.model, "rotation:z", lean, secs)
	# over the edge
	tw.tween_property(t, "global_position", Vector3(x, 1.0, -135.6), 0.35)
	tw.tween_property(t, "global_position", Vector3(x, 0.2, -132.4 + fmod(i * 1.3, 2.0)), 0.3)
	tw.parallel().tween_property(t.model, "rotation:z", 0.0, 0.3)
	return tw


# ---------- the sentry tower ----------

func _start_tower() -> void:
	await ch._fade(true)
	# the cams team by the cliff edge; everyone else waits low behind the rocks, out of sight
	var k := 0
	for t in ch.everyone:
		t.model.rotation.z = 0.0
		t.velocity = Vector3.ZERO
		if t.kit_id in CAMS:
			t.global_position = Vector3(EDGE_X - 4.0 + CAMS.find(t.kit_id) * 1.4, 0.2, -132.0)
			t.face_yaw = PI * 0.75
			t.process_mode = Node.PROCESS_MODE_INHERIT
		else:
			t.global_position = Vector3(EDGE_X + 8.0 + (k % 6) * 1.5, 0.2, -133.0 + (k / 6) * 1.3)
			t.face_yaw = PI
			t.process_mode = Node.PROCESS_MODE_DISABLED
			k += 1
	var cams: Array = []
	for id in CAMS:
		cams.append(ch._toy(id))
	ch.main.toys = cams
	if ch.main.player:
		ch.main.player.controlled = false
	ch.main.player = null
	ch.main.switch_to(0)
	ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	ch.main.camera_rig.yaw = PI * 0.75  # toward the tower
	# the watchmen: at the foot of the stair, walking the cliff, the duty officer in the lobby,
	# the technician in the server room, and the chief at the camera wall
	watchmen = [
		ch._g("bailey", Vector3(-221.5, 0, -97.5), 0, PI, []),
		ch._g("bailey", Vector3(TOWER.x - 14, 0, -129.5), 0, PI * 0.5, [Vector2(-260, -129.5), Vector2(-230, -129.5)]),
		ch._g("bailey", Vector3(-243.5, 0, -112), 0, PI * 0.5, []),
		ch._g("bailey", Vector3(-236, FLOOR_H, -113.5), 0, PI * 0.5, [Vector2(-243, -113.5), Vector2(-229, -113.5)]),
		ch._g("bailey", Vector3(-243.5, TOP, -112), 1, PI * 0.5, []),
	]
	for w in watchmen:
		ch._named(w, "WATCHMAN")
		w.died.connect(_on_watchman_down)
	downed = 0
	ch.stage = "tower"
	started = _now()
	ch._objective(status())
	await ch._fade(false)
	ch.main.hud.show_banner("THE SENTRY TOWER", "Bruno · Rocket · Rudolph · Snorlax", 3.0)
	ch.main.hud.show_hint("Sneak up behind a watchman and ATTACK for a silent takedown · their cones show where they look · switch toys any time", 10.0)
	ch.radio("BRUNO", "Stay out of their lamps. Behind, and low. Like this.", 3.5)


func _on_watchman_down(_e = null) -> void:
	downed += 1
	ch._objective(status())
	if downed < watchmen.size():
		ch.radio(["ROCKET", "RUDOLPH", "BRUNO", "SNORLAX"][downed - 1], ["One down. Nobody heard a thing.", "Two. He's having a nice little nap now.",
			"The duty officer's off duty.", "...zzz. Oh. Four? The server man's asleep too. Like me."][downed - 1], 3.0)
		return
	_tower_taken()


func _tower_taken() -> void:
	ch.stage = "tower_done"
	await ch.get_tree().create_timer(1.2).timeout
	await ch._fade(true)
	# the cams team settles into the camera room
	var spots := [[Vector3(-4.4, 0, 0.0), PI * 0.5], [Vector3(6.0, 0, 2.6), 0.0], [Vector3(-1.0, 0, -7.6), PI], [Vector3(9.6, 0, -4.0), -PI * 0.5]]
	var ids := ["rocket", "rudolph", "snorlax", "bruno"]
	for i in 4:
		var t = ch._toy(ids[i])
		t.global_position = TOWER + Vector3(0, TOP + 0.2, 0) + spots[i][0]
		t.velocity = Vector3.ZERO
		t.face_yaw = spots[i][1]
		t.model.rotation.y = t.face_yaw
		t.process_mode = Node.PROCESS_MODE_DISABLED
	var tw: Tween = ch.create_tween()
	tw.tween_property(screen_mat, "emission_energy_multiplier", 1.6, 1.2)
	ch.cine_skip = false
	ch.cine_cam = Camera3D.new()
	ch.cine_cam.far = 900.0
	ch.add_child(ch.cine_cam)
	ch.cine_cam.make_current()
	ch.main.hud.cinema = true
	await ch._fade(false)
	ch._shot(TOWER + Vector3(8.0, TOP + 3.6, 8.0), TOWER + Vector3(-9.0, TOP + 2.4, -1.0), 50.0, null, null, Vector3(-0.25, -0.05, -0.1))
	await ch._say("ROCKET", "Ooh. Eighteen screens, and all of them are mine now. Every hall, every door.", 4.0)
	await ch._say("RUDOLPH", "And a nice warm room for building a bomb in. Ho ho.", 3.2)
	await ch._say("DRAGON", "Good. The tower holds, the cameras see. Now the gate.", 3.2)
	ch.main.hud.cinema = false
	ch.main.camera_rig.cam.make_current()
	ch.cine_cam.queue_free()
	ch.cine_cam = null
	await _start_gate()


# ---------- the gate ----------

func _start_gate() -> void:
	await ch._fade(true)
	var v = ch._toy("vanilia")
	v.global_position = Vector3(-24.0, 0.2, 416.0)
	v.velocity = Vector3.ZERO
	v.face_yaw = -PI * 0.5
	v.process_mode = Node.PROCESS_MODE_INHERIT
	ch.main.toys = [v]
	if ch.main.player:
		ch.main.player.controlled = false
	ch.main.player = null
	ch.main.switch_to(0)
	ch.main.camera_rig.global_position = v.global_position + Vector3(0, 1, 0)
	ch.main.camera_rig.yaw = -PI * 0.5
	ch.portcullis.position.y = 0.0
	# the inspector paces outside the gate, looking down the road
	inspector = ch._g("bailey", GATE_POST, 0, PI, [Vector2(2.0, 407.0), Vector2(11.0, 407.0)])
	ch._named(inspector, "GATE INSPECTOR")
	inspector.died.connect(_on_inspector_down)
	ch.stage = "gate"
	started = _now()
	ch._objective(status())
	await ch._fade(false)
	ch.main.hud.show_banner("THE MAIN GATE", "Vanilia", 2.5)
	ch.radio("VANILIA", "One inspector. One lovely uniform. Mine.", 3.0)


func _on_inspector_down(_e = null) -> void:
	ch._objective(status())
	ch._spot("uniform", "bailey", GATE_POST - ch.origin["bailey"], "UNIFORM", "Hold to put on the inspector's uniform", "vanilia", 1.5,
		func(): return ch.stage == "gate" and not uniform, _put_on_uniform)
	ch.radio("VANILIA", "Shh. Have a carrot. Sleep.", 2.5)


func _put_on_uniform() -> void:
	uniform = true
	ch.jobs["uniform"] = true
	var v = ch._toy("vanilia")
	FX.puff(v.global_position + Vector3(0, 0.8, 0), Color(0.45, 0.6, 0.5), 26)
	_cap(v)
	ch.stage = "gate_done"
	ch.radio("VANILIA", "Evening, sir. Papers? No? In you go. Next!", 3.5, true)
	await ch.get_tree().create_timer(2.0).timeout
	await ch._fade(true)
	# Vanilia stands the post from now on; the gate is ours
	v.global_position = GATE_POST + Vector3(0, 0.2, 0)
	v.velocity = Vector3.ZERO
	v.face_yaw = PI
	v.model.rotation.y = PI
	v.process_mode = Node.PROCESS_MODE_DISABLED
	ch.portcullis.position.y = 11.0
	for t in ch.everyone:
		if not t.kit_id in ["vanilia", "bruno", "snorlax"]:
			t.process_mode = Node.PROCESS_MODE_INHERIT
	ch.radio("DRAGON", "Gate's ours, tower's ours. Everyone in. Teams, to your places.", 4.0, true)
	await ch._begin_teams()


## The inspector's green cap and coat, on whoever wears his uniform.
func _cap(t) -> void:
	var ab := AABB()
	var first := true
	for mi in t.model.find_children("*", "MeshInstance3D", true, false):
		var gx: Transform3D = t.model.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		var b: AABB = gx * (mi as MeshInstance3D).get_aabb()
		ab = b if first else ab.merge(b)
		first = false
	# a rabbit's ears stand well above her head: the cap sits on the head, between them
	var top: float = ab.end.y * (0.66 if t.kit_id in ["vanilia", "ellen", "flopsy", "haneda"] else 0.97)
	var cap := Node3D.new()
	t.model.add_child(cap)
	var s: float = ab.size.x * 0.45  # cap sizes below are for a head about 0.6 wide
	cap.scale = Vector3.ONE * s / 0.45
	cap.position = Vector3(0, top, 0)
	var green := Plush.fabric(Color(0.15, 0.4, 0.25))
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.22
	cm.height = 0.2
	crown.mesh = cm
	crown.material_override = green
	cap.add_child(crown)
	crown.position = Vector3(0, -0.02, 0)
	var peak := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.3, 0.04, 0.18)
	peak.mesh = pm
	peak.material_override = ch._mat(Color(0.1, 0.1, 0.1), 0.4)
	cap.add_child(peak)
	peak.position = Vector3(0, -0.1, -0.24)
	var badge := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.1, 0.03)
	badge.mesh = bm
	badge.material_override = ch._glow(Color(1.0, 0.8, 0.32), 1.5)
	cap.add_child(badge)
	badge.position = Vector3(0, 0, -0.23)


## The camera wall in the control room, on or off (off while the tower is lost).
func screens_on(on: bool) -> void:
	var tw: Tween = ch.create_tween()
	tw.tween_property(screen_mat, "emission_energy_multiplier", 1.6 if on else 0.0, 0.6)


func _now() -> float:
	return Time.get_ticks_msec() * 0.001


# ---------- test ----------

## The bot plays the opening: watches the climb, takes the tower and the gate.
func test(folder: String, tag: String) -> void:
	var cine_shots := OS.get_environment("SOFO_CINESHOTS") != ""
	var ck := 0
	var tc := _now()
	while ch.stage == "climb" or ch.stage == "":
		await ch._t_wait(2.0 if cine_shots else 0.5)
		if cine_shots and ch.cine_cam:
			ck += 1
			ch._t_shot(folder, tag, "climb_%02d" % ck)
	print("C5 HEIST climb took %.0fs" % (_now() - tc))
	await ch._t_wait(1.0)
	ch._t_shot(folder, tag, "02_tower_start")
	var t0 := _now()
	var p = ch.main.player
	# the watchman at the foot of the stair, from behind
	await _sneak_takedown(watchmen[0], [Vector3(-219.0, 0, -126.0), Vector3(-218.5, 0, -104.0)])
	# the one on the cliff path: wait behind the stair for him to walk away, then follow
	await _sneak_takedown(watchmen[1], [Vector3(-218.0, 0, -99.0), Vector3(-218.5, 0, -120.0)])
	# the duty officer, in through the lobby door
	await ch._bot_route([Vector3(-218.5, 0, -124.0), Vector3(-218.5, 0, -98.0), Vector3(-236.0, 0, -98.0)])
	await _sneak_takedown(watchmen[2], [Vector3(-236.0, 0, -103.0), Vector3(-236.0, 0, -106.0)])
	ch._t_shot(folder, tag, "03_lobby")
	# up the stair to the server room
	ch.main.switch_to(1)  # Rocket
	p = ch.main.player
	await ch._bot_route([Vector3(-236.0, 0, -98.0), Vector3(-223.6, 0, -99.5), Vector3(-223.6, 0, -102.4), Vector3(-223.6, FLOOR_H, -113.0), Vector3(-223.6, FLOOR_H, -115.0)])
	ch._t_shot(folder, tag, "04_tower_stair")
	await _sneak_takedown(watchmen[3], [Vector3(-226.5, FLOOR_H, -115.0), Vector3(-228.5, FLOOR_H, -115.0)])
	ch._t_shot(folder, tag, "05_servers")
	# and on up to the control room
	await ch._bot_route([Vector3(-226.5, FLOOR_H, -115.0), Vector3(-223.0, FLOOR_H, -115.0), Vector3(-221.2, FLOOR_H, -113.6), Vector3(-221.2, TOP, -103.0),
		Vector3(-222.8, TOP, -102.6), Vector3(-226.0, TOP, -102.6), Vector3(-228.5, TOP, -102.8), Vector3(-240.0, TOP, -104.0)])
	await _sneak_takedown(watchmen[4], [])
	ch._t_shot(folder, tag, "06_control")
	print("C5 HEIST tower took %.0fs downed=%d loud=%s player=%s y=%.1f" % [_now() - t0, downed, ch.loud.get("bailey", false), p.kit_id, p.global_position.y])
	var w := 0.0
	while ch.stage != "gate" and w < 30.0:
		await ch._t_wait(0.5)
		w += 0.5
	ch.cine_skip = true
	await ch._t_wait(1.5)
	ch._t_shot(folder, tag, "07_tower_cams")
	var t1 := _now()
	await _sneak_takedown(inspector, [Vector3(-12.0, 0, 416.0), Vector3(-4.0, 0, 411.0)])
	await ch._test_use("uniform")
	print("C5 HEIST gate took %.0fs uniform=%s stage=%s" % [_now() - t1, uniform, ch.stage])
	ch._t_shot(folder, tag, "08_gate")
	w = 0.0
	while ch.stage != "infiltrate" and w < 30.0:
		await ch._t_wait(0.5)
		w += 0.5


## Walk the bot up behind a guard (via `path`), wait until he's looking away, and take him down.
func _sneak_takedown(e, path: Array) -> void:
	var p = ch.main.player
	if not path.is_empty():
		await ch._bot_route(path)
	var t := 0.0
	while is_instance_valid(e) and e.is_alive() and t < 40.0:
		await ch.get_tree().physics_frame
		var d: float = ch.get_physics_process_delta_time()
		t += d
		var fwd := Vector3(-sin(e.face_yaw), 0, -cos(e.face_yaw))
		var behind: Vector3 = e.global_position - fwd * 1.1
		var to: Vector3 = behind - p.global_position
		to.y = 0.0
		var looking_at_us: bool = fwd.dot((p.global_position - e.global_position).normalized()) > -0.2
		var walking: bool = e.patrol.size() > 0
		if to.length() > 0.5 and not (looking_at_us and (walking or to.length() > 4.0)):
			ch.main.camera_rig.yaw = atan2(-to.x, -to.z)
			p.move_input = Vector2(0, -1)
		else:
			p.move_input = Vector2.ZERO
		if e.can_takedown(p) and p.finisher_target == e:
			p.press("light")
	p.move_input = Vector2.ZERO
	if is_instance_valid(e) and e.is_alive():
		print("C5 HEIST takedown failed on ", e.global_position, " unaware=", e.unaware)
		e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await ch._t_wait(0.8)
