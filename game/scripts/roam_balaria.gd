extends "res://scripts/roam.gd"
## Free roam in Balaria: Chapter 3's Kelp Bay after the deal. The Glimmora Star is moored at a new
## market quay, boardwalks run out to the Kelp Rocks and the old toll fort, Queen Maressa's fleet
## rides on the surface, and the tops of her sunken city shine through the water. Fall in the sea
## and you bob straight back out. This kingdom's tables are in roam_balaria_data.gd.

const ROCKS := Vector3(-62, 0, -58)
const FORT := Vector3(58, 0, -84)
const WOOD := Color(0.62, 0.46, 0.3)
const WOOD_DK := Color(0.4, 0.29, 0.2)
const CORAL := [Color(1.0, 0.55, 0.5), Color(1.0, 0.76, 0.42), Color(0.72, 0.56, 0.9)]
const CLOTH := [Color(0.25, 0.6, 0.78), Color(0.98, 0.94, 0.86), Color(1.0, 0.62, 0.5), Color(0.98, 0.8, 0.4)]


class Nobody extends RefCounted:
	signal died(e)


## Chapter 3's own building code, run without its war: no guards, jobs, gunboat or toll signs.
class Bay extends "res://scripts/chapter3.gd":
	func _ready() -> void:
		set_process(false)

	func _process(_d: float) -> void:
		pass

	func build() -> void:
		Perf.pbr = true
		Perf.lite = main.lite
		Perf.dry = true
		_make_areas()
		_water("ship", Vector2(520, 520), Vector3(0, -0.6, -40))
		_build_bay()
		_build_ship()
		_build_rocks()
		_build_fort()
		for n in [gate, chain, gunboat, bow_cannon]:
			(n as Node3D).get_parent().remove_child(n)
			n.free()
		(flag.get_child(0) as MeshInstance3D).material_override = Plush.fabric(BALARIA)  # their flag now
		maressa.position = Vector3(-7.6, 1.3, -24.6)
		for s in fleet:  # up on the surface, riding low
			(s as Node3D).position.y = -1.5
			var fin := (s as Node3D).get_child(1) as MeshInstance3D  # a whale's fin, not a placard
			var pm := PrismMesh.new()
			pm.left_to_right = 0.85
			pm.size = Vector3(3.6, 2.4, 0.3)
			fin.mesh = pm
			fin.rotation.y = PI * 0.5
			fin.material_override = Plush.fabric(Color(0.28, 0.52, 0.64))
		for id in caged:  # everybody's out; the admiral minds the quay
			(cage_doors[id] as Node3D).rotation.y = -1.9
		(caged["cage"] as Node3D).global_position = Vector3(11.4, 0, -39.6)
		(caged["cage"] as Node3D).rotation.y = 1.9
		(caged["cage_1"] as Node3D).global_position = Vector3(2.6, 0, -1.6)
		(caged["cage_2"] as Node3D).global_position = Vector3(-2.8, 0, 4.4)
		(caged["cage_3"] as Node3D).global_position = Vector3(-71.6, 0, -47.8)
		for id in caged:
			(caged[id] as Node3D).set_meta("keep", true)
		Solids.add(self, floors)
		for f in floors:
			Perf.merge_static(floors[f], 128.0, true)

	## The low fences that kept each team on its island are gone; the fort's own walls stay.
	func _barrier(f: String, size: Vector3, local: Vector3) -> void:
		if size.y >= 6.0:
			super(f, size, local)

	func _box(f: String, size: Vector3, local: Vector3, mat: Material, solid := true) -> Node3D:
		if f == "ship" and local.is_equal_approx(Vector3(0, 0.5, -15.8)):
			local.y = -0.7  # the rail across the bow: it's a gangway now
			solid = false
		return super(f, size, local, mat, solid)

	func _prop(f: String, path: String, local: Vector3, yaw := 0.0, scl := 1.0, solid := false, keep := false) -> Node3D:
		if f == "rocks" and local.is_equal_approx(Vector3(28, -0.6, 14)):
			local = Vector3(35, -0.6, -3)  # the boardwalk goes through here now
		var n := super(f, path, local, yaw, scl, solid, keep or "banner_green" in path)  # (null when it joins a batch)
		if "banner_green" in path:  # Balaria's blue over the gate
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = Plush.fabric(BALARIA)
		return n

	func _guard(_f: String, _local: Vector3, _rank: int, _yaw: float, _route := [], _kind := "melee"):
		return Nobody.new()

	func _named(e, _title: String, _c := Color.WHITE):
		return e

	func _spot(_id: String, _f: String, _local: Vector3, _verb: String, _text: String, _who: String, _secs: float, _ready_: Callable, _done: Callable, _col := Color.WHITE) -> void:
		pass

	func _sign(f: String, text: String, local: Vector3, yaw: float, col: Color, size := 64) -> void:
		if text == "ADMIRAL KELP":
			return
		if text.begins_with("TOLL"):
			text = "FREE PORT — NO TOLLS"
			col = Color(0.6, 0.95, 1.0)
		super(f, text, local, yaw, col, size)


var bay
var _bob := 0.0


func kingdom() -> String:
	return "balaria"


func _lookouts() -> Array:
	return [Vector3(0, 3, -38), Vector3(0, 3, -4), Vector3(-60, 3, -58), Vector3(56, 3, -80), Vector3(58, 3, -114)]


func _lamp_posts() -> Array:
	return [Vector3(-14.4, 2.4, -38.6), Vector3(14.4, 2.4, -37.4), Vector3(-30, 2.4, -42.2), Vector3(25.5, 2.4, -50.6), Vector3(3.6, 2.4, -46.4)]


func _welcome() -> void:
	radio("QUEEN MARESSA", "Welcome back to my bay, dry ones. The market is open and the water is perfect.", 5.0)
	radio("SHEEPY", "Notice board's on the quay. Try not to fall in. I've fallen in four times.", 5.0)


func _build_land() -> void:
	land = Land.new(self)  # only for its materials
	bay = Bay.new()
	bay.main = main
	add_child(bay)
	bay.build()
	bay._sign("fort", "LOST PROPERTY — IS THIS YOURS?", Vector3(-19, 3.4, -44.0), 0.0, Color(0.6, 0.95, 1.0), 44)
	stairs[F] = Vector3(0, 0, -34)
	_build_quay()
	_build_domes()
	_life()


## A plank path over the water, flat on top, with posts and a rope along both sides.
func _walk(L, a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var yaw := atan2(d.x, d.z)
	var n := _box(F, Vector3(w, 0.4, d.length()), (a + b) * 0.5 - Vector3(0, 0.2, 0), land.m("planks")) as Node3D
	n.rotation.y = yaw
	var side := Vector3(d.z, 0, -d.x).normalized() * (w * 0.5 - 0.1)
	var posts := maxi(int(d.length() / 5.0), 1)
	for s in [-1.0, 1.0]:
		for k in posts + 1:
			var p: Vector3 = a.lerp(b, float(k) / posts) + side * s
			L.bit(F, "cyl", p + Vector3(0, 0.05, 0), WOOD_DK, Vector3(0.22, 1.5, 0.22))
			if k < posts:
				var q: Vector3 = a.lerp(b, float(k + 1) / posts) + side * s
				L.bit(F, "box", (p + q) * 0.5 + Vector3(0, 0.62, 0), Color(0.85, 0.76, 0.58), Vector3(0.06, 0.06, p.distance_to(q)), yaw)


## The market quay: north of the ship's bow, where the two boardwalks meet.
func _build_quay() -> void:
	var L := PalaceLife.new(self)
	var c := Vector3(0, 0, -38)
	_box(F, Vector3(30, 0.5, 18), c - Vector3(0, 0.25, 0), land.m("planks"))
	_box(F, Vector3(30.4, 0.35, 18.4), c - Vector3(0, 0.5, 0), Perf.surface("planks", Color(0.36, 0.27, 0.2), 0.9), false)
	_walk(L, Vector3(0, 0, -29.2), Vector3(0, 0, -15.2), 4.0)
	_walk(L, Vector3(-14.6, 0, -35.8), Vector3(-46.0, 0, -52.0), 4.4)
	_walk(L, Vector3(14.6, 0, -40.0), Vector3(37.0, 0, -66.0), 4.4)
	# mooring posts round the edge, a striped rug of deck paint in the middle
	for x in [-14.7, -7.5, 7.5, 14.7]:
		for z in [-46.7, -29.3]:
			L.bit(F, "cyl", Vector3(x, 0.1, z), WOOD_DK, Vector3(0.36, 1.4, 0.36))
			L.bit(F, "cyl", Vector3(x, 0.72, z), Color(0.95, 0.92, 0.84), Vector3(0.42, 0.14, 0.42))
	for k in 3:
		L.bit(F, "ring", Vector3(0, 0.03, -38), [Color(0.95, 0.92, 0.84), Color(0.25, 0.6, 0.78), Color(1.0, 0.8, 0.4)][k], Vector3(7.0 - k * 1.6, 0.05, 7.0 - k * 1.6))
	# four stalls, two each side, all facing the middle
	for s in [["fish", Vector3(12.2, 0, -33.6), -1.0], ["shells", Vector3(-12.2, 0, -33.0), 1.0], ["kelp", Vector3(12.2, 0, -44.0), -1.0]]:
		var p: Vector3 = s[1]
		var way: float = s[2]
		L.model(F, "Stall_Empty", p, way * PI * 0.5, 1.0, WOOD)
		land.block(Vector3(1.0, 2.0, 1.9), p + Vector3(0, 1.0, 0))
		match s[0]:
			"fish":
				for k in 6:
					var q := p + Vector3(way * 0.1, 1.02, -0.62 + k * 0.25)
					L.bit(F, "ball", q, [Color(0.75, 0.84, 0.95), Color(1.0, 0.6, 0.45), Color(0.45, 0.7, 0.55)][k % 3], Vector3(0.44, 0.1, 0.16))
					L.bit(F, "cone", q - Vector3(way * 0.26, 0, 0), Color(0.6, 0.7, 0.82), Vector3(0.16, 0.16, 0.05), 0.0, 0.0, Color.BLACK, way * PI * 0.5)
				L.model(F, "Bucket_Wooden_1", p + Vector3(way * 0.3, 0, 1.4), 0.4, 1.2)
			"shells":
				for k in 7:
					var q := p + Vector3(way * (0.02 + (k % 2) * 0.2), 1.02, -0.66 + k * 0.22)
					L.bit(F, "cone" if k % 3 == 0 else "ball", q, CORAL[k % 3].lightened(0.25), Vector3(0.2, 0.24 if k % 3 == 0 else 0.12, 0.2))
			"kelp":
				for k in 5:
					L.bit(F, "cyl", p + Vector3(0, 1.12, -0.6 + k * 0.3), Color(0.24, 0.5, 0.3).lightened(0.08 * (k % 3)), Vector3(0.16, 0.36, 0.16))
				L.model(F, "Barrel", p + Vector3(way * 0.2, 0, 1.5), 0.0, 1.0, WOOD)
		L.folk(F, "towns", p + Vector3(way * 1.5, 0, 0.2), way * -PI * 0.5 + PI, L.CHAT)
	# crates and a coil of rope waiting for the next boat
	for q in [Vector3(5.6, 0, -29.9), Vector3(6.6, 0, -30.0), Vector3(6.1, 0.72, -29.95)]:
		L.model(F, "Crate_Wooden", q, q.x, 0.8, WOOD)
	land.block(Vector3(2.2, 1.4, 1.0), Vector3(6.1, 0.7, -30.0))
	for k in 4:
		L.bit(F, "ring", Vector3(-7.4, 0.08 + k * 0.1, -30.4), Color(0.85, 0.76, 0.58), Vector3(0.9 - k * 0.06, 0.16, 0.9 - k * 0.06))
	# bunting from post to post across the quay
	for z in [-32.0, -43.0]:
		for x in [-8.6, 8.6]:
			L.bit(F, "cyl", Vector3(x, 2.1, z), WOOD_DK, Vector3(0.16, 4.2, 0.16))
		for k in 15:
			var t := (k + 0.5) / 15.0
			L.bit(F, "cone", Vector3(-8.6 + t * 17.2, 4.1 - sin(t * PI) * 0.7, z), CLOTH[k % 4], Vector3(0.4, 0.5, 0.05), 0.0, 0.0, Color.BLACK, PI)
	L._flush()


## The roofs of the sunken city: glass domes breaking the surface, coral towers glowing inside.
func _build_domes() -> void:
	var L := PalaceLife.new(self)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.9, 1.0, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	glass.emission_enabled = true
	glass.emission = Color(0.2, 0.55, 0.7)
	glass.emission_energy_multiplier = 0.25
	for d in [[Vector3(-31, 0, -26), 7.0], [Vector3(33, 0, -38), 6.0], [Vector3(-14, 0, -68), 9.0], [Vector3(9, 0, -84), 6.5], [Vector3(-34, 0, -92), 8.0], [Vector3(-46, 0, -20), 4.5]]:
		var at: Vector3 = d[0]
		var r: float = d[1]
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 28
		sm.rings = 14
		mi.mesh = sm
		mi.material_override = glass
		mi.set_meta("keep", true)
		floors[F].add_child(mi)
		mi.global_position = at - Vector3(0, r * 0.32, 0)
		L.bit(F, "cyl", at + Vector3(0, -0.5, 0), Color(0.88, 0.82, 0.66), Vector3(r * 1.7, 0.3, r * 1.7))  # the street inside
		L.bit(F, "ring", at + Vector3(0, -0.5, 0), Color(0.9, 0.72, 0.34), Vector3(r * 2.02, 0.5, r * 2.02))
		for k in 4:
			var a := k * TAU / 4.0 + r
			var h := r * (0.62 if k == 0 else 0.3 + 0.07 * k)
			var p := at + (Vector3.ZERO if k == 0 else Vector3(cos(a), 0, sin(a)) * r * 0.45)
			var col: Color = CORAL[(k + int(r)) % 3]
			L.bit(F, "cyl", p + Vector3(0, h * 0.4 - 0.4, 0), col, Vector3(r * 0.2, h * 0.8, r * 0.2))
			L.bit(F, "cone", p + Vector3(0, h * 0.8 - 0.4 + r * 0.09, 0), col.darkened(0.25), Vector3(r * 0.26, r * 0.2, r * 0.26))
			for w in 3:
				var b := w * TAU / 3.0 + a
				L.bit(F, "ball", p + Vector3(cos(b) * r * 0.1, h * 0.5, sin(b) * r * 0.1), Color(1.0, 0.9, 0.6), Vector3.ONE * r * 0.05, 0.0, 1.2)
	L._flush()


func _life() -> void:
	var L := PalaceLife.new(self)
	L.cluster(F, ["towna", "towns"], Vector3(-4.6, 0, -40.6), 3, 1.0)
	L.cluster(F, ["towns", "kid"], Vector3(5.0, 0, -39.0), 3, 0.9)
	L.walker(F, ["porter"], Vector3(0, 0, -30.8), 0.0, 9.0, 1.0)
	L.walker(F, ["towna"], Vector3(-30.3, 0, -43.9), atan2(16.2, -31.4), 22.0, 0.9)
	L.walker(F, ["porter"], Vector3(25.8, 0, -53.0), atan2(26.0, 22.4), 22.0, 1.0)
	L.folk(F, "musician", Vector3(-7.4, 0, -36.8), 0.8, L.CHAT)
	# on the beach, now that nobody's shooting at it
	for k in 4:
		L.folk(F, "kid", FORT + Vector3(10.0 + cos(k * 1.6) * 1.8, 0, 12.0 + sin(k * 1.6) * 1.6), k * 1.6, L.WANDER, 1.8)
	L.folk(F, "dog", FORT + Vector3(14.0, 0, 10.0), 0.5, L.WANDER, 2.4)
	L.folk(F, "gardener", FORT + Vector3(-25.0, 0, 11.6), 0.4, L.WORK, L.BEND)  # shell collecting
	L._flush()


func _brew_corner() -> void:
	super()
	_notice_board()


const QUEEN := ["Your toys float. I find that very trusting of you.", "The city goes all the way down. You're looking at the roofs.", "The fleet says hello. It's a long, low noise. That was it.",
	"Admiral Kelp has never been late for tea since you let him out.", "Grubb sent ME a bill. For using the sea. MY sea."]
var _queen_line := 0


func _grow_nature() -> void:
	nature_grow(Rect2(-95, -145, 200, 185), [floors[F]] + bay.floors.values())


func _fixed_spots() -> void:
	super()
	_spot("queen", F, Vector3(-7.4, 0, -29.8), "QUEEN MARESSA", "Talk to the Tide-Queen", "", 0.2,
		func() -> bool: return not director.busy() and _near(Vector3(-7.4, 0, -29.8), 9.0),
		func() -> void:
			radio("QUEEN MARESSA", QUEEN[_queen_line % QUEEN.size()], 4.6, true)
			_queen_line += 1
			_rearm_soon("queen"), Color(0.6, 0.95, 1.0))


func _process(delta: float) -> void:
	super(delta)
	if bay == null:
		return
	_bob += delta
	for i in bay.fleet.size():
		(bay.fleet[i] as Node3D).position.y = -1.5 + sin(_bob * 0.7 + i * 1.3) * 0.12
	bay.maressa.position.y = 1.3 + sin(_bob * 0.9) * 0.18


## The sea: anyone who falls in bobs back out where they last stood dry (squadmates and soldiers
## come up beside you, so nobody is left treading water).
func _physics_process(delta: float) -> void:
	for t in main.toys:
		_wet(t, delta)
	for e in director.foes if director else []:
		if is_instance_valid(e) and e.is_alive():
			_wet(e, delta)


func _wet(t, delta: float) -> void:
	var p: Vector3 = t.global_position
	if p.y > -0.7:
		if p.y > -0.15 and t.is_on_floor():
			var c: float = t.get_meta("dry_t", 0.0) - delta
			if c <= 0.0:  # remember where they stood a moment ago, not the very edge
				c = 0.25
				t.set_meta("dry", t.get_meta("dry_next", p))
				t.set_meta("dry_next", p)
			t.set_meta("dry_t", c)
		return
	FX.puff(Vector3(p.x, -0.4, p.z), Color(0.75, 0.92, 1.0), 22, 0.09)
	SFX.at("dodge", p)
	var to: Vector3 = t.get_meta("dry", HOME)
	if not t.get("controlled") and main.player != null and main.player.global_position.y > -0.2 and t in main.toys:
		to = main.player.get_meta("dry", main.player.global_position)
	t.global_position = to + Vector3(0, 0.3, 0)
	t.velocity = Vector3.ZERO
	t.set_meta("dry_next", to)
	splashes += 1
	if t in main.toys:
		Badges.did("splash")


var splashes := 0


## Grubb's toll men wear what they wore in Chapter 3.
func _dress(_e) -> void:
	pass


func boss(at: Vector3):
	var e = _wilden(at, 3, "melee")
	e.max_hp = 320.0
	e.hp = 320.0
	e.stagger_max = 170.0
	e.windup_time = 1.05
	e.damage = 24.0
	e.speed *= 0.9
	_named(e, "TOLL-MASTER GRUBB", Color(0.3, 0.75, 0.45))
	return e


func boss_text() -> Array:
	return ["TOLL-MASTER GRUBB", "Big, slow swings. Dodge early, then hit back"]


func _exit_tree() -> void:
	Perf.pbr = false
	Perf.dry = false
