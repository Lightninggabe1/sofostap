extends "res://scripts/chapter6.gd"
## Free roam: Glenwood on a quiet day (design/roam.md, roadmap Phases 1 to 4). The same land as
## Chapter 6, built from the same scripts, without its war: villagers at work, friends to talk to,
## plants to pick, twelve moon buttons to find, a mission board on the green (missions.gd),
## Snowy's brewing table and a room of your own in the palace (room_decor.gd).
## Everything you own lives in stash.gd. New content is a row in roam_data.gd.

const R := preload("res://scripts/roam_data.gd")
const WeatherScript := preload("res://scripts/weather.gd")
const HappeningsScript := preload("res://scripts/happenings.gd")
const DayScript := preload("res://scripts/daylight.gd")
const MissionsScript := preload("res://scripts/missions.gd")
const PanelScript := preload("res://scripts/roam_panel.gd")
const GamesScript := preload("res://scripts/roam_games.gd")
const RoomScript := preload("res://scripts/room_decor.gd")

var HOME: Vector3
var BOARD: Vector3
var TABLE: Vector3
var DOOR: Vector3
var day  # daylight.gd
var sky  # weather.gd
var extra  # happenings.gd
var toast: Array = []  # the badge just earned, and how long it's been up
var toast_t := 0.0
var badge_t := 3.0
var still_t := 0.0   # how long you've stood still
var hug_with = null  # who's near enough to hug
var director  # missions.gd
var games  # roam_games.gd
var panel  # roam_panel.gd
var room  # room_decor.gd
var plants: Array = []  # {kind, pos, node, t (seconds until it grows back)}
var buttons := {}  # id -> node
## Friends who stand under a roof, so need no umbrella. The sky test checks this against the real roofs.
const UNDER_ROOF := ["littlebright", "edith"]
var friends := {}  # toy id -> {node, line, spot, base}
var lamps: Array = []
var lamp_lights: Array = []
var lamp_t := 0.0
var save_t := 20.0
var calm := 1.0  # eased: 1 with nobody fighting
var pick_pop: Array = []  # little "+1 Moonpetal" notes on the HUD: {text, col, t}
var in_room := false
var castle: Manor  # the inside of the palace, built the first time you go in
var in_castle := false
var fed := {}  # meal or bandage -> when
var quiet := false  # bot tests: no greeting


func _init() -> void:
	super()
	R.use(kingdom())
	HOME = R.HOME
	BOARD = R.BOARD
	TABLE = R.TABLE
	DOOR = R.DOOR
	assault_jobs = []
	peace = true
	reflex = true
	ambience = ""


# ---------- what differs between kingdoms (roam_quincer.gd overrides these) ----------

func kingdom() -> String:
	return "glenwood"


## Which way you face when you arrive.
func home_yaw() -> float:
	return PI


func has_room() -> bool:
	return kingdom() == "glenwood"


## Where the loading camera looks round, so nothing is drawn for the first time in play.
func _lookouts() -> Array:
	return [Land.PALACE + Vector3(0, 4, 26), Land.VILLAGE + Vector3(0, 3, 0), Vector3(0, 3, -20), Vector3(0, 3, 50), Land.MILL + Vector3(6, 3, 6)]


## Lamps that are already part of the place and light up after dark.
func _lamp_posts() -> Array:
	return [Vector3(-4.0, 3.3, -128), Vector3(4.0, 3.3, -112), Vector3(-4.0, 3.3, -66), Vector3(4.0, 3.3, -52), Vector3(-29, 2.2, -100.6), DOOR + Vector3(0, 3.0, 0)]


func _welcome() -> void:
	radio("ELLEN", "No drums. No smoke. Just Glenwood. Let's have a look round.", 4.0)
	radio("SHEEPY", "There's work on the notice board, down on the green. PAID work.", 4.0)


## The big one at the end of a last job, and what the banner says about it.
func boss(at: Vector3):
	return thornknight(at)


## Who you practise on in a lesson (lesson.gd).
func practice_foe(_look: String, at: Vector3):
	return super._wilden(at, 0, "melee")


func boss_text() -> Array:
	return ["THORNKNIGHT", "Wait for the slow swing, then hit back"]


## Buttons found in this kingdom.
func found_here() -> int:
	var n := 0
	for b in R.BUTTONS:
		if (Stash.d["buttons"] as Array).has(b[0]):
			n += 1
	return n


# ---------- building ----------

## The storm-day dressing minus the war.
class PeaceVillage extends "res://scripts/village6.gd":
	func _barricade() -> void:
		pass

	func _life() -> void:
		# the high street: shoppers at the stalls, people passing
		L.cluster(F, ["towna", "towns"], Vector3(-4.7, 0, -80.4), 3, 1.0)
		L.cluster(F, ["towna", "towns", "kid"], Vector3(4.6, 0, -73.0), 3, 1.0)
		L.walker(F, ["towns", "towna"], Vector3(-1.6, 0, -92.0), 0.0, 40.0, 1.0)
		L.walker(F, ["towna"], Vector3(1.7, 0, -104.0), 0.0, 34.0, 0.9)
		L.walker(F, ["porter"], Vector3(0.6, 0, -76.0), 0.0, 26.0, 1.1)
		L.walker(F, ["towns"], Vector3(22.0, 0, -89.3), PI * 0.5, 30.0, 1.0)
		L.walker(F, ["towna"], Vector3(-34.0, 0, -90.6), PI * 0.5, 34.0, 0.95)
		# everyone at the work the storm interrupted
		L.folk(F, "cook", at("baker", -1.4, -1.9), yaw_of("baker"), L.WORK, L.STIR)
		L.folk(F, "groom", at("smithy", -0.6, 0.1), yaw_of("smithy"), L.WORK, L.CHOP)
		L.folk(F, "towna", at("weaver", -2.0, 0.0), yaw_of("weaver"), L.WORK, L.REACH)
		L.folk(F, "gardener", Vector3(-38.0, 0, -64.4), PI, L.WORK, L.BEND)
		L.folk(F, "gardener", Vector3(-27.0, 0, -59.4), PI, L.WORK, L.CHOP)
		L.folk(F, "gardener", Vector3(-59.0, 0, -100.6), 0.4, L.WORK, L.REACH)
		L.folk(F, "towns", Vector3(28.0, 0, -109.4), -PI * 0.5, L.SIT, 1.0)
		# children round the well, a dog that wants to join in
		for k in 4:
			L.folk(F, "kid", Vector3(-20.0 + cos(k * 1.6) * 3.0, 0, -98.5 + sin(k * 1.6) * 2.4), k * 1.6, L.WANDER, 1.8)
		L.folk(F, "dog", Vector3(-23.6, 0, -96.6), 0.5, L.WANDER, 2.4)
		L.folk(F, "cat", Vector3(-24.4, 0.45, -103.4), 0.2, L.SIT)

	func _plots() -> void:
		super()
		_life()


class PeaceFields extends "res://scripts/fields6.gd":
	func build() -> void:
		_bridge()
		_banks()
		_crash_field()
		_middle_field()
		_lookout()
		# the harvest: farmers working the edge of the wheat
		for q in [[Vector3(6.0, 0, 31.6), 0.0], [Vector3(16.0, 0, 31.4), 0.3], [Vector3(-9.0, 0, 7.0), PI]]:
			L.folk(F, "gardener", q[0], q[1], L.WORK, L.CHOP)
		L.folk(F, "horse", Vector3(20.6, 0, 32.4), PI * 0.5, L.WORK, L.GRAZE)
		L._flush()

	func soldier(p: Vector3, yaw: float, mode := 5, size := 0.0, scl := -1.0) -> void:
		if p.z > 0.0 and p.y < 1.0:
			return  # the army has gone home; only the lookout keeps his post
		super(p, yaw, mode, size, scl)


class PeaceCamp extends "res://scripts/camp6.gd":
	func _wilden(_p: Vector3, _yaw: float) -> void:
		pass  # nobody sleeps here now


func build() -> void:
	Stash.load_all()
	day = DayScript.new()
	add_child(day)
	day.clock = float(Stash.d["clock"])
	day.build(self, main.lite)
	sky = WeatherScript.new(self)
	add_child(sky)
	sky.build()
	lap("day.build")
	env = day.env
	Perf.pbr = true  # real grass, stone and boards, and sunny: no puddles
	Perf.lite = main.lite
	Perf.dry = true
	nature_start(day.sun)
	_make_areas()
	lap("_make_areas")
	_build_land()
	_brew_corner()
	lap("_brew_corner")
	_lanterns()
	lap("_lanterns")
	Solids.add(self, floors)
	Perf.merge_static(floors[F], 128.0, true)
	lap("Perf.merge_static")
	_grow_nature()
	lap("_grow_nature")
	_make_fade()
	_grow_plants()
	lap("_grow_plants")
	_hide_buttons()
	_place_friends()
	nature.others = func() -> Array: return friends.values().map(func(q): return q.get("node"))
	lap("_place_friends")
	room = RoomScript.new(self)
	add_child(room)
	room.build()
	lap("room.build")
	director = MissionsScript.new(self)
	add_child(director)
	games = GamesScript.new(self)
	add_child(games)
	games.build()
	extra = HappeningsScript.new(self)
	add_child(extra)
	lap("games.build")
	_fixed_spots()
	_add_hug_spot()
	lap("_fixed_spots")
	var ids: Array = Stash.d["squad"]
	for i in 3:
		var id: String = ids[i] if i < ids.size() and main.ToyScript.KITS.has(ids[i]) else ["ellen", "william", "sheepy"][i]
		_spawn_toy(id, HOME + Vector3(i * 1.3 - 1.3, 0.1, i * 0.4), -1)
	_refresh_friends()
	lap("toys")
	_show_floor(F)


## Putting the phone away or closing the tab: keep everything.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and is_inside_tree():
		Stash.save()


func _build_land() -> void:
	land = Land.new(self)
	land.build()
	lap("land.build")
	PeaceVillage.new(self).build()
	lap("PeaceVillage")
	PeaceCamp.new(self).build()
	lap("PeaceCamp")
	PeaceFields.new(self).build()
	lap("PeaceFields")
	preload("res://scripts/mill6.gd").new(self).build()
	lap("mill6")
	preload("res://scripts/palace6.gd").new(self).build()
	lap("palace6")
	preload("res://scripts/grounds.gd").new(self).build()
	lap("grounds")
	stairs[F] = Vector3(0, 0, 106)
	_horizon()


## Rolling hills all round, so the fields end in country and not in a ruled line: low green ones
## close by, blue-grey ones behind them to the north and west (the way to Quincer).
func _horizon() -> void:
	var near := Perf.surface("grass", Color(0.36, 0.5, 0.27), 0.95)
	var far := Perf.surface("grass", Color(0.33, 0.44, 0.36), 0.95)
	for h in [[-225, -120, 62, 20], [-240, -20, 74, 26], [-222, 80, 60, 17], [-232, 170, 70, 24], [228, -150, 66, 22], [236, -50, 72, 18], [224, 50, 60, 25], [240, 150, 76, 21],
			[-150, 268, 62, 19], [-50, 284, 74, 24], [60, 272, 62, 17], [160, 280, 74, 23], [-130, -470, 66, 25], [-20, -500, 84, 34], [110, -476, 70, 24], [225, -400, 62, 28], [-225, -390, 64, 30], [-232, -260, 62, 22], [232, -270, 60, 24]]:
		_peak(F, Vector3(h[0], -1.5, h[1]), h[2], h[3], near, int(absf(h[0] + h[1])))
	for h in [[-360, -290, 110, 70], [-210, -590, 120, 82], [-40, -630, 130, 95], [140, -610, 120, 76], [-370, -60, 110, 62], [-360, 130, 110, 54], [350, -200, 110, 58], [360, 40, 110, 50]]:
		_peak(F, Vector3(h[0], -3.0, h[1]), h[2], h[3], far, int(absf(h[0])))


## Which part of the world gets real grass and shadows (nature.gd).
func _grow_nature() -> void:
	nature_grow(Rect2(-150, -200, 300, 400), [floors[F]])


func _spawn_toy(id: String, pos: Vector3, slot: int):
	var t = main._add_toy(id, pos, slot)
	t.reparent(floors[F])
	t.parkour = true
	fit(t)
	everyone.append(t)
	return t


## A toy's level makes it tougher and stronger (free roam only).
func fit(t) -> void:
	var k := Stash.might(t.kit_id)
	var full: bool = t.hp >= t.max_hp
	t.might = k
	t.max_hp = roundf(t.kit["hp"] * k)
	if full:
		t.hp = t.max_hp
	Hats.dress(t.model, t.kit_id)


func warm_up(cam: Camera3D) -> void:
	var wc := Camera3D.new()
	wc.far = 460.0
	add_child(wc)
	wc.make_current()
	for p in _lookouts():
		for yaw in [0.0, PI * 0.5, PI, PI * 1.5]:
			wc.global_transform = Transform3D(Basis(Vector3.UP, yaw), p)
			await get_tree().process_frame
	main.load_step(R.KINGDOMS[kingdom()])
	if cam:
		cam.make_current()
	wc.queue_free()


func start() -> void:
	main.hud.mission = self
	main.camera_rig.yaw = home_yaw()
	main.camera_rig.cam.far = 460.0
	stage = "roam"
	panel = PanelScript.new()
	panel.setup(self)
	main.hud.get_parent().add_child(panel)
	if OS.get_environment("SOFO_AREASHOTS") != "":
		return
	if OS.get_environment("SOFO_SOLIDAUDIT") != "":
		await get_tree().physics_frame
		await get_tree().physics_frame
		await Scans.solid_audit(floors[F])
		_spawn_check()
		get_tree().quit()
		return
	main.hud.show_banner(str(R.KINGDOMS[kingdom()]).to_upper(), "Free roam · %s" % day.hour_name().capitalize(), 3.0)
	if not quiet and Stash.first("welcome" if kingdom() == "glenwood" else "welcome_" + kingdom()):
		_welcome()
	_refresh_objective()


# ---------- the things that stand about ----------

## Snowy's brewing corner: against the palace's west wall, beyond the field kitchen's tables.
## Glenwood's notice board stands on its green already (village6.gd); other kingdoms get this one.
func _notice_board() -> void:
	var b := BOARD + Vector3(0, 0, -1.0)
	_own_model("notice_board", b, PI, Color(0.62, 0.43, 0.27), Color(0.95, 0.9, 0.76))
	_wall_box(F, b + Vector3(0, 1.2, 0), Vector3(2.5, 2.4, 0.3))


## One of our own models (models_src/world_props.sculta), standing in the world.
func _own_model(id: String, at: Vector3, yaw: float, col: Color, second := Color.WHITE) -> void:
	var mi := Plush.part(floors[F], id, Plush.fabric(col, 0.1), Vector3.ZERO, Vector3.ONE, Plush.fabric(second, 0.1) if second != Color.WHITE else null)
	mi.set_meta("keep", true)
	mi.global_position = origin[F] + at
	mi.rotation.y = yaw


func _brew_corner() -> void:
	var c := R.SNOWY_AT
	var wood: Material = land.m("planks")
	var kit := PalaceLife.new(self)
	_box(F, Vector3(2.6, 0.12, 1.0), c + Vector3(0, 0.86, 1.1), wood)
	for x in [-1.15, 1.15]:
		_box(F, Vector3(0.14, 0.8, 0.9), c + Vector3(x, 0.4, 1.1), wood, false)
	kit.model(F, "Potion_1", c + Vector3(-0.9, 0.93, 1.0), 0.3, 1.2)
	kit.model(F, "SmallBottles_1", c + Vector3(-0.3, 0.93, 1.2), 0.0, 1.2)
	kit.model(F, "Bottle_1", c + Vector3(0.9, 0.93, 1.2), 0.0, 1.0)
	kit.model(F, "Shelf_Small_Bottles", c + Vector3(-1.9, 1.1, 0.0), PI * 0.5, 1.2)
	kit._flush()
	var i := 0
	for id in R.PLANT_ORDER:  # three bowls, one of each plant, so you can see what he brews with
		var p := c + Vector3(-0.5 + i * 0.42, 0.96, 0.82)
		_cyl(F, 0.13, 0.09, 0.09, p, _mat(Color(0.55, 0.4, 0.28)), 10, false)
		var mi := MeshInstance3D.new()
		mi.mesh = plant_mesh(id)
		mi.scale = Vector3.ONE * 0.35
		mi.set_meta("keep", true)
		floors[F].add_child(mi)
		mi.global_position = p + Vector3(0, 0.02, 0)
		i += 1


## A lantern on an iron post at each travel point.
func _lanterns() -> void:
	for id in R.LANTERNS:
		var p: Vector3 = R.LANTERNS[id]
		_own_model("lantern", p, 0.0, Color(0.6, 0.58, 0.55))
		_wall_box(F, p + Vector3(0, 0.15, 0), Vector3(0.7, 0.3, 0.7))
		lamps.append(p + Vector3(0, 2.3, 0))
	for p in _lamp_posts() + [R.SNOWY_AT + Vector3(0.6, 2.2, 0.4)]:
		lamps.append(p)
	# a few real lights that hop to whichever lamps are nearest, after dark
	for k in (2 if main.lite else 5):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.74, 0.42)
		l.light_energy = 0.0
		l.omni_range = 9.0
		add_child(l)
		lamp_lights.append(l)


static var _plant_meshes := {}

## Two surfaces a plant (leaves, bloom), shared: 32 of them cost next to nothing.
static func plant_mesh(kind: String) -> ArrayMesh:
	if _plant_meshes.has(kind):
		return _plant_meshes[kind]
	var leaf := SurfaceTool.new()
	var bloom := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	bloom.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 5
	var add := func(st: SurfaceTool, at: Vector3, scl: Vector3, rot := Vector3.ZERO) -> void:
		st.append_from(ball, 0, Transform3D(Basis.from_euler(rot).scaled_local(scl), at))
	var green := Color(0.3, 0.52, 0.28)
	match kind:
		"moonpetal":  # a crescent of pale petals round a bright heart, on a tall stem
			add.call(leaf, Vector3(0, 0.24, 0), Vector3(0.05, 0.5, 0.05))
			for s in [-1.0, 1.0]:
				add.call(leaf, Vector3(s * 0.14, 0.12, 0), Vector3(0.3, 0.05, 0.13), Vector3(0, 0, s * 0.5))
			for k in 6:
				var a := k * TAU / 6.0
				add.call(bloom, Vector3(cos(a) * 0.13, 0.54, sin(a) * 0.13), Vector3(0.24, 0.06, 0.13), Vector3(0, -a, 0.55))
			add.call(bloom, Vector3(0, 0.55, 0), Vector3(0.12, 0.12, 0.12))
			green = Color(0.32, 0.48, 0.42)
		"emberroot":  # a fat glowing root half out of the ground, feathery top
			add.call(bloom, Vector3(0, 0.12, 0), Vector3(0.3, 0.42, 0.3))
			add.call(bloom, Vector3(0.17, 0.05, 0.08), Vector3(0.16, 0.2, 0.16))
			for k in 5:
				var a := k * TAU / 5.0
				add.call(leaf, Vector3(cos(a) * 0.1, 0.44, sin(a) * 0.1), Vector3(0.06, 0.36, 0.06), Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
			green = Color(0.36, 0.46, 0.2)
		"sunthistle":  # a spiky golden globe on a leafy stalk
			add.call(leaf, Vector3(0, 0.3, 0), Vector3(0.05, 0.6, 0.05))
			for k in 4:
				var a := k * TAU / 4.0
				add.call(leaf, Vector3(cos(a) * 0.12, 0.16 + (k % 2) * 0.12, sin(a) * 0.12), Vector3(0.26, 0.04, 0.09), Vector3(0, -a, 0.6))
			for k in 9:
				var a := k * TAU / 9.0
				add.call(bloom, Vector3(cos(a) * 0.1, 0.66 + (k % 3) * 0.05, sin(a) * 0.1), Vector3(0.2, 0.05, 0.05), Vector3(0, -a, 0.2 + (k % 3) * 0.45))
			add.call(bloom, Vector3(0, 0.68, 0), Vector3(0.18, 0.18, 0.18))
			green = Color(0.4, 0.5, 0.24)
		"ironfern":  # tall steel-blue fronds, curling over
			for k in 7:
				var a := k * TAU / 7.0
				add.call(leaf, Vector3(cos(a) * 0.08, 0.24, sin(a) * 0.08), Vector3(0.05, 0.5, 0.05), Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
				add.call(bloom, Vector3(cos(a) * 0.24, 0.5, sin(a) * 0.24), Vector3(0.24, 0.06, 0.1), Vector3(0, -a, -0.5))
			green = Color(0.34, 0.42, 0.46)
		"bellcap":  # three little red-capped mushrooms
			for q in [[0.0, 0.0, 1.0], [0.2, 0.1, 0.7], [-0.14, 0.16, 0.6]]:
				add.call(leaf, Vector3(q[0], 0.16 * q[2], q[1]), Vector3(0.09, 0.34, 0.09) * q[2])
				add.call(bloom, Vector3(q[0], 0.36 * q[2], q[1]), Vector3(0.36, 0.26, 0.36) * q[2])
			green = Color(0.9, 0.86, 0.76)
		"kelpcurl":  # ribbons of sea-green, curling at the tips
			for k in 5:
				var a := k * TAU / 5.0
				for j in 3:
					add.call(leaf if j < 2 else bloom, Vector3(cos(a) * (0.08 + j * j * 0.05), 0.16 + j * 0.24, sin(a) * (0.08 + j * j * 0.05)), Vector3(0.14, 0.28, 0.04), Vector3(sin(a) * 0.3 * j, -a, -cos(a) * 0.3 * j))
			green = Color(0.2, 0.44, 0.34)
		"pearlbud":  # a half-open shell of a flower with a pearl in it
			for k in 6:
				var a := k * TAU / 6.0
				add.call(leaf, Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17), Vector3(0.22, 0.3, 0.06), Vector3(0, -a + PI * 0.5, 0) + Vector3(0.5, 0, 0))
			add.call(bloom, Vector3(0, 0.27, 0), Vector3(0.24, 0.24, 0.24))
			green = Color(0.86, 0.62, 0.68)
		"wolfmoss":  # a shaggy tuft with bright tips
			for k in 9:
				var a := k * TAU / 9.0
				var out := 0.06 + 0.12 * (k % 3)
				add.call(leaf, Vector3(cos(a) * out, 0.16, sin(a) * out), Vector3(0.07, 0.34 - out * 0.6, 0.07), Vector3(sin(a) * out * 2.4, 0, -cos(a) * out * 2.4))
				add.call(bloom, Vector3(cos(a) * out * 1.5, 0.33 - out * 0.35, sin(a) * out * 1.5), Vector3(0.07, 0.07, 0.07))
			green = Color(0.46, 0.55, 0.5)
		"ghostcap":  # three pale mushrooms, the caps glowing
			for k in [[0.0, 0.0, 0.34, 0.3], [0.16, 0.08, 0.2, 0.2], [-0.13, 0.12, 0.24, 0.17]]:
				add.call(leaf, Vector3(k[0], k[2] * 0.5, k[1]), Vector3(0.07, k[2], 0.07))
				add.call(bloom, Vector3(k[0], k[2], k[1]), Vector3(k[3], k[3] * 0.62, k[3]))
			green = Color(0.82, 0.84, 0.9)
		"dragonthorn":  # a black bramble with one red flame of a flower
			for k in 6:
				var a := k * TAU / 6.0
				add.call(leaf, Vector3(cos(a) * 0.15, 0.17, sin(a) * 0.15), Vector3(0.05, 0.42, 0.05), Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7))
			for k in 4:
				var a := k * TAU / 4.0
				add.call(bloom, Vector3(cos(a) * 0.05, 0.42, sin(a) * 0.05), Vector3(0.1, 0.3, 0.06), Vector3(sin(a) * 0.35, -a, -cos(a) * 0.35))
			green = Color(0.24, 0.16, 0.22)
		"saltstar":  # a five-pointed white star on a short stem, crusted with salt
			add.call(leaf, Vector3(0, 0.14, 0), Vector3(0.06, 0.28, 0.06))
			for k in 5:
				var a := k * TAU / 5.0
				add.call(bloom, Vector3(cos(a) * 0.16, 0.32, sin(a) * 0.16), Vector3(0.34, 0.07, 0.12), Vector3(0, -a, 0.12))
				add.call(leaf, Vector3(cos(a + 0.6) * 0.16, 0.06, sin(a + 0.6) * 0.16), Vector3(0.24, 0.05, 0.12), Vector3(0, -a - 0.6, 0.2))
			green = Color(0.56, 0.66, 0.5)
		_:  # frostmint: a low rosette of icy leaves
			for ring in 2:
				for k in 6:
					var a := (k + ring * 0.5) * TAU / 6.0
					var rr := 0.2 - ring * 0.09
					add.call(bloom if ring == 1 else leaf, Vector3(cos(a) * rr, 0.12 + ring * 0.14, sin(a) * rr), Vector3(0.26, 0.05, 0.16), Vector3(0, -a, 0.6 + ring * 0.3))
			add.call(bloom, Vector3(0, 0.34, 0), Vector3(0.09, 0.16, 0.09))
			green = Color(0.36, 0.66, 0.58)
	var mesh := leaf.commit()
	mesh = bloom.commit(mesh)
	mesh.surface_set_material(0, Perf.mat(green, 0.8))
	mesh.surface_set_material(1, Perf.glow(R.PLANTS[kind]["col"], 1.5 if kind in ["moonpetal", "emberroot", "frostmint"] else 0.9))
	_plant_meshes[kind] = mesh
	return mesh


func _grow_plants() -> void:
	for kind in R.PLANT_ORDER:
		for p in R.PATCHES[kind]:
			grow_plant(kind, p)


## One plant to pick. `slow`: how many times longer than usual before it's back.
func grow_plant(kind: String, p: Vector3, slow := 1.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = plant_mesh(kind)
	mi.set_meta("keep", true)
	mi.visibility_range_end = 60.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floors[F].add_child(mi)
	mi.global_position = p
	mi.rotation.y = p.x * 1.7
	mi.scale = Vector3.ONE * 1.25
	plants.append({"kind": kind, "pos": p, "node": mi, "t": 0.0, "grow": R.REGROW * slow})


func _hide_buttons() -> void:
	# a big gold coat button: a rim, a dished middle, four holes
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.78, 0.3)
	gold.metallic = 0.7
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.2)
	gold.emission_energy_multiplier = 0.6
	for b in R.BUTTONS:
		if (Stash.d["buttons"] as Array).has(b[0]):
			continue
		var n := Node3D.new()
		n.set_meta("keep", true)
		floors[F].add_child(n)
		n.global_position = b[1]
		var disc := CylinderMesh.new()
		disc.top_radius = 0.2
		disc.bottom_radius = 0.2
		disc.height = 0.05
		disc.radial_segments = 20
		disc.rings = 1
		var rim := TorusMesh.new()
		rim.inner_radius = 0.16
		rim.outer_radius = 0.24
		rim.rings = 20
		rim.ring_segments = 8
		for mesh in [disc, rim]:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = gold
			mi.rotation.x = PI * 0.5
			mi.visibility_range_end = 45.0
			n.add_child(mi)
		for k in 4:
			var hole := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.03
			hm.bottom_radius = 0.03
			hm.height = 0.065
			hm.radial_segments = 8
			hm.rings = 1
			hole.mesh = hm
			hole.material_override = Perf.mat(Color(0.25, 0.14, 0.04))
			hole.rotation.x = PI * 0.5
			hole.position = Vector3(0.06 * (1 if k % 2 else -1), 0.06 * (1 if k / 2 else -1), 0)
			hole.visibility_range_end = 20.0
			n.add_child(hole)
		buttons[b[0]] = n


## A toy that stands about: just its model (no fighting, no AI).
## Buy a hat (once) and put it on, or take it off if they're already wearing it. "" or why not.
func wear(toy: String, hat: String) -> String:
	if Hats.worn(toy) == hat:
		Stash.d["wears"].erase(toy)
	else:
		if Stash.get_n("hats", hat) == 0:
			var price := int(Hats.row(hat)[2])
			if Stash.gold() < price:
				return "%d more gold needed" % (price - Stash.gold())
			Stash.add_gold(-price)
			Stash.add("hats", hat, 1)
			SFX.play("coin")
		Stash.d["wears"][toy] = hat
	for t in main.toys:
		if t.kit_id == toy:
			Hats.dress(t.model, toy)
	if friends.has(toy):
		Hats.dress(friends[toy]["node"].get_child(0), toy)
	SFX.play("ui_order", -4.0)
	Stash.save()
	return ""


func still_toy(id: String, parent: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := Portraits.make(main.ToyScript.KITS[id])
	n.set_meta("toy", id)
	n.set_meta("keep", true)
	parent.add_child(n)
	Hats.dress(n.get_child(0), id)
	n.global_position = at
	n.rotation.y = yaw
	Plush.add_ground_shadow(n, 0.45)
	return n


func _place_friends() -> void:
	var list: Array = R.FRIENDS.duplicate()
	list.append(["snowy", R.SNOWY_AT, PI, []])
	for f in list:
		if not main.ToyScript.KITS.has(f[0]):
			continue
		var n := still_toy(f[0], floors[F], f[1], f[2])
		# solid, so you can't stand inside a friend
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CapsuleShape3D.new()
		sh.radius = 0.32
		sh.height = 1.1
		cs.shape = sh
		cs.position.y = 0.55
		sb.add_child(cs)
		n.add_child(sb)
		friends[f[0]] = {"node": n, "line": 0, "yaw": f[2], "phase": randf() * TAU, "body": sb}
		var size := _toy_size(n)
		var um := Umbrella.new(friends.size() - 1, size.y, size.x)
		n.add_child(um)
		friends[f[0]]["umbrella"] = um
		if f[0] == "snowy":
			continue
		var id: String = f[0]
		var lines: Array = f[3]
		var who: String = main.ToyScript.KITS[id]["name"]
		_spot("talk_" + id, F, f[1] + Vector3(0, 0.2, 0), who.to_upper(), "Talk to %s" % who.capitalize(), "", 0.15,
			func() -> bool: return friends[id]["node"].visible and not director.busy() and _near(f[1], 9.0),
			func() -> void: _talk(id, who, lines), Color(1.0, 0.93, 0.8))


## How big a still toy is, standing up: hats and shadow not counted.
func _toy_size(n: Node3D) -> Vector3:
	var box := AABB()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var up := mi
		while up != n and up.name != "Hat" and up != null:
			up = up.get_parent()
		if up != n or (mi as MeshInstance3D).get_aabb().size.y < 0.01:
			continue
		var b: AABB = n.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	return Vector3(box.size.x, box.end.y, box.size.z)


## Umbrellas up (1) or down (0), for friends with nothing over their heads. `now` skips the opening.
func brollies(want: float, now := false, delta := 0.0) -> void:
	for id in friends:
		var um: Umbrella = friends[id]["umbrella"]
		if is_equal_approx(um.amount, want) or not (friends[id]["node"] as Node3D).visible:
			continue
		if not id in UNDER_ROOF:
			um.position.y = 0.0 if Hats.worn(id) == "" else 0.16  # over the top of a tall hat
			um.set_open(want if now else move_toward(um.amount, want, delta * 2.5))


func _talk(id: String, who: String, lines: Array) -> void:
	var fr: Dictionary = friends[id]
	var f: Array = games.favour(id)
	var thanks: String = games.do_favour(id)
	# hello first, then the favour, then their own chatter in between
	var say: String = lines[fr["line"] % lines.size()]
	if thanks != "":
		say = thanks
	elif not f.is_empty() and fr["line"] % 2 == 1:
		say = f[0]
	radio(who.to_upper(), say, 4.6, true)
	save_t = minf(save_t, 1.5)
	fr["line"] += 1
	if Stash.first("met_" + id):
		Stash.add_gold(5)
		pop("+5 gold", Color(1.0, 0.8, 0.35))
		SFX.play("coin", -6.0)
	_rearm_soon("talk_" + id)


func _rearm_soon(id: String, secs := 1.2) -> void:
	await get_tree().create_timer(secs).timeout
	_rearm(id)


func _near(p: Vector3, d: float) -> bool:
	return main.player != null and (main.player.global_position - p).length() < d


## Friends who are walking with you aren't also standing at home.
func _refresh_friends() -> void:
	for id in friends:
		var here := true
		for t in main.toys:
			if is_instance_valid(t) and t.kit_id == id:
				here = false
		var n: Node3D = friends[id]["node"]
		n.visible = here
		(friends[id]["body"] as StaticBody3D).collision_layer = 1 if here else 0


func _fixed_spots() -> void:
	var free := func() -> bool: return not director.busy()
	_spot("board", F, BOARD, "NOTICE BOARD", "Read the notice board", "", 0.2,
		func() -> bool: return not director.busy() and _near(BOARD, 26.0), func() -> void: open_panel("jobs", "board"))
	_spot("brew", F, TABLE, "BREW", "Brew with Snowy", "", 0.2,
		func() -> bool: return not director.busy() and _near(TABLE, 22.0), func() -> void: open_panel("brew", "brew"))
	if has_room():
		_spot("door", F, DOOR, "GLENWOOD CASTLE", "Go inside", "", 0.4,
			func() -> bool: return not director.busy() and _near(DOOR, 26.0), func() -> void: enter_castle())
		_spot("garden", F, R.GARDEN_DOOR + Vector3(0, 0, 1.2), "CONSERVATORY", "Go inside", "", 0.3,
			func() -> bool: return not director.busy() and _near(R.GARDEN_DOOR, 14.0), func() -> void:
				_rearm_soon("garden", 0.6)
				travel_to(Manor.at(42.5, 142.0, 0.1), PI))
	for id in R.LANTERNS:
		var p: Vector3 = R.LANTERNS[id]
		_spot("lantern_" + id, F, p, "TRAVEL", "Travel by lantern", "", 0.3,
			func() -> bool: return not director.busy() and _near(p, 10.0), func() -> void: open_panel("travel", "lantern_" + id), Color(1.0, 0.76, 0.4))
	free.call()


func _add_hug_spot() -> void:
	_spot("hug", F, Vector3(0, -500, 0), "HUG", "Hug", "", 0.35, func() -> bool: return hug_with != null, _hug, Color(1.0, 0.65, 0.78))


func open_panel(tab: String, spot := "") -> void:
	if spot != "":
		_rearm_soon(spot, 0.6)
	panel.open(tab)


## The buttons in MENU.
func menu(what: String) -> void:
	match what:
		"quit":
			if games.on():
				games.stop()
			else:
				director.on_wipe()
		"home":
			travel_to(HOME, home_yaw())
		_:
			open_panel(what)


# ---------- going places ----------

func travel_to(at: Vector3, yaw := NAN) -> void:
	await _fade(true)
	if in_room and at != room.ENTRY:  # by lantern, for a job, or back to the gate
		_out_of_room()
	if in_castle != (at.y < Manor.O.y + 100.0):
		if in_castle:
			_out_of_castle()
		else:
			_into_castle()
	for i in main.toys.size():
		var t = main.toys[i]
		if t.is_down():
			t.revive(1.0)
		t.global_position = at + Vector3(i * 1.2 - 1.2, 0.2, 0.0)
		t.velocity = Vector3.ZERO
		if not is_nan(yaw):
			t.face_yaw = yaw
	if not is_nan(yaw):
		main.camera_rig.yaw = yaw
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	await get_tree().create_timer(0.15).timeout
	await _fade(false)


func lantern_point(id: String) -> Vector3:
	return R.LANTERNS[id] + Vector3(1.3, 0, 1.6)


## The inside stands apart from the world, and only one of the two is ever drawn.
func _into_castle() -> void:
	if castle == null:
		castle = Manor.new(self)
		add_child(castle)
		castle.build()
	in_castle = true
	_house_toys()
	castle.visible = true
	castle.refresh()
	for n in [floors[F], nature, sky]:
		(n as Node3D).visible = false
	cur_floor = Manor.F
	day.main_floor_hidden = true
	day.indoors = true
	day.apply()


## The squad belongs to whichever of the two is being drawn.
func _house_toys() -> void:
	var home: Node3D = castle if in_castle else floors[F]
	for t in main.toys:
		if is_instance_valid(t) and t.get_parent() != home and (t.get_parent() == castle or t.get_parent() == floors[F]):
			t.reparent(home)


func _out_of_castle() -> void:
	in_castle = false
	_house_toys()
	castle.visible = false
	for n in [floors[F], nature, sky]:
		(n as Node3D).visible = true
	cur_floor = F
	day.main_floor_hidden = false
	day.indoors = in_room
	day.apply()


func enter_castle() -> void:
	_rearm_soon("door", 0.6)
	await travel_to(Manor.O + Manor.ENTRY, 0.0)
	main.hud.show_banner("GLENWOOD CASTLE", "Home of the soft toys of Moonlit", 2.8)


func leave_castle(garden := false) -> void:
	await travel_to(R.GARDEN_DOOR if garden else DOOR + Vector3(0, 0.1, 1.2), PI if not garden else 0.0)


## Spar with Flopsy's straw soldier in the Training Hall.
func train() -> void:
	games.start_lesson("hall")


## A meal, or a visit to the infirmary: everyone's whole again. A meal sends you off with a third of your big move ready, once in a while.
func feed(where: String) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var fresh: bool = now - float(fed.get(where, -999.0)) > 240.0
	fed[where] = now
	for t in main.toys:
		if t.is_down():
			t.revive(1.0)
		t.hp = t.max_hp()if t.has_method("max_hp") else t.kit["hp"]
		if where == "canteen" and fresh:
			t.ult = minf(t.ult + 34.0, 100.0)
	SFX.play("drink", -2.0)
	FX.puff(main.player.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.55), 14, 0.05)
	pop("Everyone's fed and ready" if where == "canteen" else "Good as new", Color(0.7, 1.0, 0.7))


## Paddington's radio: what's going on, in a sentence.
func news() -> void:
	radio("PADDINGTON", str(suggestion()[0]) + ".", 4.4, true)


func sleep() -> void:
	await _fade(true)
	day.clock = 0.29 if day.is_night() else 0.90
	day.apply()
	for t in main.toys:
		if t.is_down():
			t.revive(1.0)
		t.hp = t.kit["hp"]
	await get_tree().create_timer(0.5).timeout
	await _fade(false)
	main.hud.show_banner("GOOD NIGHT" if day.is_night() else "GOOD MORNING", "Everyone's in bed" if day.is_night() else "All rested", 2.6)


func enter_room() -> void:
	if in_room:
		return
	_rearm_soon("m_room", 0.6)
	in_room = true
	room.show_room(true)
	await travel_to(room.ENTRY, 0.0)
	if not in_room:
		return  # changed your mind on the stairs
	day.indoors = true
	day.apply()
	main.hud.show_banner("YOUR ROOM", "Moonlit Palace · cosiness %d" % room.cosy(), 2.4)


func leave_room() -> void:
	if not in_room:
		return
	await travel_to(Manor.at(42.5, 138.5, Manor.UP + 0.1), PI)


func _out_of_room() -> void:
	in_room = false
	day.indoors = in_castle
	if room.editing:
		panel.close()
	if room.editing:
		room.end_edit()
	day.indoors = false
	day.apply()
	room.show_room(false)


# ---------- the squad ----------

## Take these three toys out. Anyone already in the squad keeps their place and health.
func set_squad(ids: Array) -> void:
	var idx: int = clampi(main.controlled, 0, 2)
	for i in 3:
		var old = main.toys[i]
		if old.kit_id == ids[i]:
			continue
		var pos: Vector3 = old.global_position
		main.camera_rig.arm.remove_excluded_object(old.get_rid())
		everyone.erase(old)
		old.remove_from_group("toys")
		if main.player == old:
			main.player = null
		old.queue_free()
		_spawn_toy(ids[i], pos, i)
		FX.puff(pos + Vector3(0, 0.6, 0), Color(1, 1, 1), 16)
	Stash.d["squad"] = ids.duplicate()
	main.switch_to(idx)
	_refresh_friends()
	if in_room:
		room._seat_guests()
	Stash.save()


# ---------- potions (gear_wheel.gd shows them; one press uses one) ----------

func potion_bag() -> Array:
	var out: Array = []
	for id in R.POTIONS:
		var n := Stash.get_n("potions", id)
		if n > 0:
			out.append({"id": id, "n": n, "name": R.POTIONS[id]["name"], "desc": R.POTIONS[id]["desc"], "col": R.POTIONS[id]["col"]})
	return out


func use_potion(id: String) -> bool:
	var p = main.player
	if p == null or p.is_down() or Stash.get_n("potions", id) <= 0:
		SFX.play("ui_back", -6.0)
		return false
	Stash.add("potions", id, -1)
	var fx: Dictionary = (R.POTIONS[id]["fx"] as Dictionary).duplicate()
	p._run_effect(fx)
	SFX.play("drink" if fx["t"] == "buff" else "throw", -2.0)
	MFX.label(p.global_position + Vector3(0, 1.8, 0), R.POTIONS[id]["name"], R.POTIONS[id]["col"], 44, 0.3, 1.2)
	Stash.save()
	return true


func can_brew(id: String) -> String:
	if Stash.get_n("potions", id) >= Stash.CARRY:
		return "BAG FULL"
	for pl in R.POTIONS[id]["needs"]:
		if Stash.get_n("plants", pl) < R.POTIONS[id]["needs"][pl]:
			return "NEED PLANTS"
	return ""


func brew(id: String) -> bool:
	if can_brew(id) != "":
		SFX.play("ui_back", -6.0)
		return false
	for pl in R.POTIONS[id]["needs"]:
		Stash.add("plants", pl, -int(R.POTIONS[id]["needs"][pl]))
	Stash.add("potions", id, 1)
	Stash.d["brewed"] = int(Stash.d["brewed"]) + 1
	SFX.play("brew", -2.0)
	Stash.save()
	if Stash.first("brewed_once"):
		radio("SNOWY", "Good. It's in your bag. Open the gear wheel to use it.", 4.0)
	_refresh_objective()
	return true


# ---------- every frame ----------

func _process(delta: float) -> void:
	_radio_tick(delta)
	if mill_sails:
		mill_sails.rotation.z += delta * 0.35
	var p = main.player
	if p == null:
		return
	for q in pick_pop.duplicate():
		q["t"] -= delta
		if q["t"] <= 0.0:
			pick_pop.erase(q)
	director.tick(delta)
	games.tick(delta)
	if in_castle:
		_house_toys()  # somebody new may have joined
		castle.tick(delta)
	extra.tick(delta)
	_freeze_far(delta)
	brawl = director.brawling()
	if director.sneaking():
		_warnings_tick(delta)
		_loud_tick()
	if room.editing or games.on():
		if games.on() and not games.kind in ["fish", "lesson", "beds"]:
			_follow_tick(delta)
		for s in spots:
			(s["label"] as Node3D).visible = false
		prompt = null
		prompt_text = ""
		prompt_usable = false
	else:
		if not in_room:
			_follow_tick(delta)
		_prompt_tick(delta)
		if prompt != null and not prompt["ready"].call():
			prompt_text = ""  # nothing here is locked, only busy
		var eye: Vector3 = main.camera_rig.cam.global_position
		for s in spots:  # a label right in front of the lens is only in the way
			if (s["label"] as Node3D).visible and (s["label"] as Node3D).global_position.distance_to(eye) < 2.6:
				(s["label"] as Node3D).visible = false
	_gather(delta, p)
	_life_tick(delta)
	sky.tick(delta)
	_badge_tick(delta)
	_hug_tick(delta)
	var want := 0.0 if _foes_near(24.0) else 1.0
	calm = move_toward(calm, want, delta * 2.0)
	for t in main.toys:
		t.pace = 1.0 + 0.35 * calm * (0.0 if in_room else (0.6 if in_castle else 1.0))
	save_t -= delta
	if save_t <= 0.0:
		save_t = 20.0
		Stash.d["clock"] = day.clock
		Stash.save()


## Stand still by one of your squad for a moment and you can hug them: a little health and a little ultimate each.
func _hug_tick(delta: float) -> void:
	var p = main.player
	still_t = 0.0 if p.move_input.length() > 0.1 or director.busy() or extra.on() or room.editing or p.is_down() else still_t + delta
	hug_with = null
	if still_t > 2.0 and calm > 0.9:
		var bd := 2.3
		for o in main.toys:
			var d: float = o.global_position.distance_to(p.global_position)
			if o != p and not o.is_down() and d < bd:
				bd = d
				hug_with = o
	for s in spots:
		if s["id"] == "hug":
			s["pos"] = (p.global_position + hug_with.global_position) * 0.5 if hug_with else Vector3(0, -500, 0)
			(s["label"] as Label3D).global_position = (hug_with.global_position + Vector3(0, 1.75, 0)) if hug_with else s["pos"]
			if hug_with:
				s["text"] = "Hug %s" % hug_with.display_name().capitalize()


func _hug() -> void:
	_rearm_soon("hug", 25.0)
	var a = main.player
	var b = hug_with
	if b == null or not is_instance_valid(b):
		return
	still_t = 0.0
	var to: Vector3 = b.global_position - a.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.FORWARD
	var was := []
	for t in [a, b]:
		t.set_physics_process(false)
		t.set_process(false)
		t.velocity = Vector3.ZERO
		was.append([t.arms[0].rotation, t.arms[1].rotation, t.pivot.rotation])
	a.face_yaw = atan2(-to.x, -to.z)
	b.face_yaw = atan2(to.x, to.z)
	a.model.rotation.y = a.face_yaw
	b.model.rotation.y = b.face_yaw
	var mid: Vector3 = (a.global_position + b.global_position) * 0.5
	var gap := 0.36
	var tw := create_tween().set_parallel()
	tw.tween_property(a, "global_position", mid - to * gap, 0.3)
	tw.tween_property(b, "global_position", mid + to * gap, 0.3)
	for t in [a, b]:
		tw.tween_property(t.arms[0], "rotation", Vector3(1.35, 0, 0.45), 0.35)
		tw.tween_property(t.arms[1], "rotation", Vector3(1.35, 0, -0.45), 0.35)
		tw.tween_property(t.pivot, "rotation", Vector3(-0.1, 0, 0.07), 0.35)
	SFX.play("levelup", -12.0)
	MFX.stars(mid + Vector3(0, 1.5, 0), Color(1.0, 0.55, 0.7), 12)
	await get_tree().create_timer(1.3).timeout
	for i in 2:
		var t = [a, b][i]
		if not is_instance_valid(t):
			continue  # swapped out of the squad meanwhile
		t.arms[0].rotation = was[i][0]
		t.arms[1].rotation = was[i][1]
		t.pivot.rotation = was[i][2]
		t.set_physics_process(true)
		t.set_process(true)
		t.hp = minf(t.hp + 15.0, t.max_hp)
		t.ult = minf(t.ult + 8.0, 100.0)
	if is_instance_valid(b):
		pop(["%s squeezes back", "%s needed that", "%s won't let go"].pick_random() % b.display_name().capitalize(), Color(1.0, 0.7, 0.8))
		Stash.add("hugs", b.kit_id, 1)
		save_t = minf(save_t, 1.5)


## A badge earned: sew it on, once there's a quiet moment to show it.
func _badge_tick(delta: float) -> void:
	toast_t += delta
	if not toast.is_empty() and toast_t > 4.2:
		toast = []
	badge_t -= delta
	if badge_t > 0.0 or not toast.is_empty():
		return
	badge_t = 1.5
	if sky.bow > 0.7 and not in_room and not in_castle:
		Badges.did("rainbow")
	if director.busy() or not director.result.is_empty() or main.hud.banner_t > 0.0 or panel.is_open or games.on() or room.editing:
		return
	var row := Badges.earned(self)
	if not row.is_empty():
		Badges.sew(row)
		toast = row
		toast_t = 0.0
		SFX.play("levelup", -5.0)
	elif director.finished() > 0 and Stash.gold() >= 60 and (Stash.d["hats"] as Dictionary).is_empty() and Stash.first("hat_hint"):
		radio("LITTLE BRIGHT", "You've enough gold for a hat! They're in your bag: Squad, then Hats.", 5.0)


func _foes_near(d: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and (e.global_position - main.player.global_position).length() < d:
			return true
	return false


## Walk over a plant to pick it (any of your three toys can); buttons spin until you find them.
func _gather(delta: float, p) -> void:
	if in_room or in_castle:
		return
	for pl in plants:
		if pl["t"] > 0.0:
			pl["t"] -= delta * (1.7 if sky.raining() else 1.0)
			if pl["t"] <= 0.0:
				var n: Node3D = pl["node"]
				n.visible = true
				n.scale = Vector3.ONE * 0.1
				n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.25, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			continue
		if absf(pl["pos"].x - p.global_position.x) > 8.0 or absf(pl["pos"].z - p.global_position.z) > 8.0:
			continue
		for t in main.toys:
			if (t.global_position - (pl["pos"] as Vector3)).length() < (1.5 if t == p else 0.9):
				_pick(pl)
				break
	var now := Time.get_ticks_msec() * 0.001
	for id in buttons.keys():
		var n: Node3D = buttons[id]
		n.rotation.y = now * 1.6
		if (n.global_position - (p.global_position + Vector3(0, 0.7, 0))).length() < 1.7:
			_find_button(id)


func _pick(pl: Dictionary) -> void:
	var kind: String = pl["kind"]
	var n := 2 if kind == "moonpetal" and day.is_night() else 1
	pl["t"] = pl.get("grow", R.REGROW)
	save_t = minf(save_t, 1.5)
	(pl["node"] as Node3D).visible = false
	Stash.add("plants", kind, n)
	Stash.d["picked"] = int(Stash.d["picked"]) + n
	var col: Color = R.PLANTS[kind]["col"]
	FX.puff((pl["pos"] as Vector3) + Vector3(0, 0.4, 0), col, 12, 0.05)
	SFX.play("pick", -4.0, 0.06)
	pop("+%d %s" % [n, R.PLANTS[kind]["name"]], col)
	_refresh_objective()


func _find_button(id: String) -> void:
	var n: Node3D = buttons[id]
	buttons.erase(id)
	(Stash.d["buttons"] as Array).append(id)
	FX.burst(n.global_position, "magic", true)
	n.queue_free()
	Stash.add_gold(R.BUTTON_GOLD)
	SFX.play("coin")
	var got := found_here()
	main.hud.show_banner("MOON BUTTON", "%d of %d found · +%d gold" % [got, R.BUTTONS.size(), R.BUTTON_GOLD], 2.4)
	if got == R.BUTTONS.size():
		Stash.add("owned", R.BUTTON_PRIZE, 1)
		SFX.play("victory")
		radio("EDITH", "That's every last one. There's something special waiting in your room%s. You've earned it." % ("" if has_room() else ", back in Glenwood"), 5.0, true)
	Stash.save()


func pop(text: String, col: Color) -> void:
	pick_pop.append({"text": text, "col": col, "t": 1.8})
	if pick_pop.size() > 4:
		pick_pop.pop_front()


## Friends breathe and look at you; the lamps come on at dusk; birds by day, crickets by night.
func _life_tick(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var pp: Vector3 = main.player.global_position
	brollies(1.0 if sky.raining() and not in_castle else 0.0, false, delta)
	for id in friends:
		var fr: Dictionary = friends[id]
		var n: Node3D = fr["node"]
		var to := pp - n.global_position
		if not n.visible or to.length() > 40.0:
			continue
		var want: float = atan2(-to.x, -to.z) if to.length() < 5.0 and id != "snorlax" else float(fr["yaw"])
		n.rotation.y = lerp_angle(n.rotation.y, want, 1.0 - exp(-4.0 * delta))
		var br := sin(now * (0.9 if id == "snorlax" else 1.9) + fr["phase"])
		n.scale = Vector3(1.0 - 0.008 * br, 1.0 + 0.016 * br, 1.0 - 0.008 * br)
	lamp_t -= delta
	if lamp_t > 0.0:
		return
	lamp_t = 0.5
	SFX.ambience("amb_night" if day.is_night() else "amb_day")
	var glow: float = maxf(day.night() * 1.7, day.gloom * 1.3) if not in_room and not in_castle else 0.0
	var near := lamps.duplicate()
	near.sort_custom(func(a, b): return (a - pp).length_squared() < (b - pp).length_squared())
	for k in lamp_lights.size():
		var l: OmniLight3D = lamp_lights[k]
		l.visible = glow > 0.05
		l.light_energy = glow
		l.global_position = near[k]


# ---------- what the HUD asks ----------

func team_id() -> String:
	return ""


func in_lobby(_t) -> bool:
	return false


func team_status(_i: int) -> String:
	return ""


func intensity() -> float:
	return director.intensity()


func can_rest() -> bool:
	return not _foes_near(18.0)


func _refresh_objective() -> void:
	if games.on():
		_objective(games.objective())
		return
	if director.busy():
		_objective(director.objective())
		return
	_objective(extra.objective() if extra != null and extra.on() else suggestion()[0])


## What to do next, for anyone who isn't sure: [words, where].
func suggestion() -> Array:
	if director.finished() == 0:
		var teach: String = games.lesson.here(kingdom())
		if teach != "" and not games.lesson.learnt(teach):
			var L: Dictionary = games.lesson.LESSONS[teach]
			return ["%s will show you how to fight" % str(L["who"]).capitalize(), L["spot"]]
		return ["Take a job from the notice board", BOARD]
	if int(Stash.d["brewed"]) == 0 and kingdom() == "glenwood":
		for id in R.POTION_ORDER:
			if can_brew(id) == "":
				return ["Brew a potion at Snowy's table", TABLE]
		return ["Pick glowing plants for Snowy's potions", _nearest_plant()]
	if has_room() and (Stash.d["room"] as Array).is_empty():
		return ["Find your room upstairs in the castle and make it yours", DOOR]
	var left: int = R.BUTTONS.size() - found_here()
	if director.next_new() != "":
		return ["New job on the notice board", BOARD]
	return ["%s is yours to roam" % R.KINGDOMS[kingdom()] if left == 0 else "Moon buttons still hidden: %d" % left, null]


func _nearest_plant() -> Variant:
	var best = null
	var bd := INF
	for pl in plants:
		if pl["t"] > 0.0:
			continue
		var d: float = (pl["pos"] - main.player.global_position).length()
		if d < bd:
			bd = d
			best = pl["pos"]
	return best


func minimap_goal() -> Variant:
	if in_room or in_castle:
		return null
	if games.on():
		return games.goal()
	if director.busy():
		return director.goal()
	return extra.at if extra.on() else suggestion()[1]


func on_wipe() -> void:
	if games.on():
		games.stop()
	if extra.on():
		extra.stop()
	director.on_wipe()


## Under the objective: gold and the time of day, then what you just picked up.
func hud_row(hud, sz: Vector2, y: float) -> float:
	var u: float = hud.u
	var fs := int(15 * u)
	var gold_s := str(Stash.gold())
	var hour: String = day.hour_name() + (" · " + sky.label() if sky.label() != "" else "")
	var w: float = hud.font.get_string_size(gold_s + hour, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 92 * u
	var r := Rect2(Vector2(sz.x * 0.5 - w * 0.5, y), Vector2(w, 28 * u))
	hud._panel(r, Color(hud.PANEL, 0.72), hud.EDGE)
	var c := r.position + Vector2(18 * u, 14 * u)
	coin(hud, c, 8 * u)
	hud._text(r.position + Vector2(32 * u, 19.5 * u), gold_s, fs, Color(1.0, 0.86, 0.5))
	var x: float = 32 * u + hud.font.get_string_size(gold_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24 * u
	var sky := r.position + Vector2(x, 14 * u)
	if day.is_night():  # a crescent
		hud.draw_circle(sky, 7 * u, Color(0.95, 0.94, 0.8))
		hud.draw_circle(sky + Vector2(3.4 * u, -1.6 * u), 6 * u, Color(0.15, 0.11, 0.21))
	else:
		hud.draw_circle(sky, 5.5 * u, Color(1.0, 0.8, 0.35))
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8.0)
			hud.draw_line(sky + d * 7.0 * u, sky + d * 9.5 * u, Color(1.0, 0.8, 0.35), 1.5 * u)
	hud._text(r.position + Vector2(x + 15 * u, 19.5 * u), hour, fs, hud.SUB)
	return 34 * u


static func coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Color(0.86, 0.58, 0.16))
	ci.draw_circle(c, r * 0.8, Color(1.0, 0.8, 0.36))
	for k in 4:
		ci.draw_circle(c + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * r * 0.32, r * 0.13, Color(0.6, 0.36, 0.06))


func hud_extra(hud, sz: Vector2) -> void:
	var u: float = hud.u
	for i in pick_pop.size():
		var q: Dictionary = pick_pop[i]
		var a := clampf(q["t"] / 0.4, 0.0, 1.0)
		hud._text(Vector2(0, sz.y * 0.56 - (pick_pop.size() - 1 - i) * 24 * u - (1.8 - q["t"]) * 10 * u), q["text"], int(19 * u), Color(q["col"], a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if not toast.is_empty():
		_draw_toast(hud, sz)
	director.draw(hud, sz)
	games.draw(hud, sz)
	if panel and not panel.is_open and not room.editing:
		panel.draw_button(hud)


func _draw_toast(hud, sz: Vector2) -> void:
	var u: float = hud.u
	var k := clampf(toast_t / 0.35, 0.0, 1.0) * clampf((4.2 - toast_t) / 0.35, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var w := 330 * u
	var r := Rect2(Vector2(sz.x * 0.5 - w * 0.5, sz.y * 0.3 - (1.0 - k) * 30 * u), Vector2(w, 74 * u))
	hud._panel(r, Color(hud.PANEL, 0.94 * k), Color(hud.GOLD, k))
	if k > 0.5:
		Badges.draw_patch(hud, toast, r.position + Vector2(42 * u, 37 * u), 27 * u * minf(1.0, 0.7 + 0.3 * k), true)
		hud._text(r.position + Vector2(82 * u, 25 * u), "NEW BADGE", int(13 * u), hud.GOLD)
		hud._text(r.position + Vector2(82 * u, 46 * u), toast[1], int(19 * u), hud.TEXT)
		hud._text(r.position + Vector2(82 * u, 63 * u), "+%d gold" % int(toast[4]), int(13 * u), Color(1.0, 0.86, 0.5))


# ---------- checks and tests ----------

func _spawn_check() -> void:
	var pts := {"home": HOME, "board": BOARD, "brew": TABLE}
	if has_room():
		pts["door"] = DOOR
	for b in R.FRIENDS + [["snowy", R.SNOWY_AT]]:  # room to stand next to them, on some side
		pts["beside_" + b[0]] = b[1] + Vector3(0, 0, 1.0)
		for k in 8:
			var q: Vector3 = b[1] + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0) * 1.0
			if Scans.clear_at(floors[F], q):
				pts["beside_" + b[0]] = q
	for id in R.LANTERNS:
		pts["lantern_" + id] = lantern_point(id)
	for id in R.PLACES:
		var pl: Dictionary = R.PLACES[id]
		pts["drop_" + id] = pl["drop"]
		pts["exit_" + id] = pl["exit"]
		pts["prize_" + id] = pl["prize"]
		for i in pl["spawn"].size():
			pts["%s_spawn%d" % [id, i]] = pl["spawn"][i]
		for i in pl["beats"].size():
			pts["%s_post%d" % [id, i]] = pl["beats"][i][0]
			for j in pl["beats"][i][2].size():
				var q: Vector2 = pl["beats"][i][2][j]
				pts["%s_beat%d_%d" % [id, i, j]] = Vector3(q.x, 0, q.y)
	for h in R.HIDES:
		pts["hide_%d" % R.HIDES.find(h)] = h[0]
	for f in R.FISH_SPOTS:
		pts["fish_" + f[0]] = f[1]
	if games.lesson.here(kingdom()) != "":
		var L: Dictionary = games.lesson.LESSONS[games.lesson.here(kingdom())]
		pts["lesson"] = L["spot"]
		pts["lesson_ring"] = L["ring"]
		pts["lesson_you"] = L["ring"] + Vector3(0, 0, 3.4)
		pts["lesson_mates"] = L["ring"] + Vector3(-5.6, 0, 2.0)
	pts["hide_host"] = R.HIDE_HOST + Vector3(0.6, 0, -1.0)
	for run in R.RUNS:
		pts["run_%s_start" % run[0]] = run[2] + Vector3(-1.4, 0, 0.6)
		var a := Vector3(run[2].x - 1.4, 0, run[2].z + 0.6)
		for i in run[3].size():
			var b := Vector3(run[3][i].x, 0, run[3][i].y)
			pts["run_%s_%d" % [run[0], i]] = b
			_leg_check("%s ring %d" % [run[0], i], a, b)
			a = b
	for pl in plants:
		pts["%s_%d" % [pl["kind"], plants.find(pl)]] = pl["pos"]
	Scans.spawn_check(floors[F], pts)
	if OS.get_environment("SOFO_FREEMAP") != "":  # "x0,x1,z0,z1,step": the whole ground, clear or not
		var g := OS.get_environment("SOFO_FREEMAP").split_floats(",")
		var ball := SphereShape3D.new()
		ball.radius = 0.7
		var z := g[2]
		while z <= g[3]:
			var line := ""
			var x := g[0]
			while x <= g[1]:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = ball
				q.collision_mask = 1
				q.transform.origin = Vector3(x, 0.95, z)
				line += "." if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else "#"
				x += g[4]
			print("MAP %4d %s" % [int(z), line])
			z += g[4]
	if OS.get_environment("SOFO_FREE") != "":  # SOFO_FREE="x,z": which spots round there are clear
		var c := OS.get_environment("SOFO_FREE").split_floats(",")
		for z in range(-5, 6):
			var row := ""
			for x in range(-6, 7):
				var q := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.3
				cap.height = 1.0
				q.shape = cap
				q.collision_mask = 1
				q.transform = Transform3D(Basis(), Vector3(c[0] + x * 0.5, 0.75, c[1] + z * 0.5))
				row += "." if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else "#"
			print("FREE z=%.1f %s" % [c[1] + z * 0.5, row])


## A straight run between two rings shouldn't meet a wall.
func _leg_check(what: String, a: Vector3, b: Vector3) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.35
	q.shape = s
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), a + Vector3(0, 0.9, 0))
	q.motion = b - a
	var hit := get_world_3d().direct_space_state.cast_motion(q)
	if hit[0] < 0.999:
		print("LEGCHECK %s blocked at %s" % [what, str((a + (b - a) * hit[0]).snapped(Vector3.ONE * 0.1))])
	var steps := int(a.distance_to(b)) + 1
	for k in steps:
		var p := a.lerp(b, float(k) / steps)
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.6, 0), 1)).is_empty():
			print("LEGCHECK %s: no floor at %s" % [what, str(p.snapped(Vector3.ONE * 0.1))])
			break


func run_test(folder: String) -> void:
	await preload("res://scripts/roam_test.gd").new().run(self, folder)


func _exit_tree() -> void:
	Perf.pbr = false  # the next level picks its own surfaces
	Perf.dry = false
