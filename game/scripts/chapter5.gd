extends "res://scripts/chapter_base.gd"
## Chapter 5: the Powder Ball. SOFOSTAP sneaks into the Tonkinese palace and blows up the king.
## The papers stolen from the Minnashore bank (Chapter 1) were powder delivery routes, so the
## squad rides in hidden in a powder convoy on the night of King Grumbold IV's Powder Ball.
##
## The palace is HUGE: one connected map about 560 m wide and 650 m deep on a sea cliff. The
## outer bailey and the Powder Road to the south, a grand courtyard, the great Hourglass Hall
## (120 x 120 m, under a glowing glass dome) with the kitchen wing to the east and the study
## wing to the west, the north gallery, and the bell tower on the cliff edge. The powder
## cellars lie under the hall. Guards spawn in only as you get near each zone, so a phone
## can carry it.
##   ROOF   (Edith, Hedwig, Ellen, Flopsy)  parkour: up the curtain wall, along the wall-walk,
##           over the west wing, a wall-run over the courtyard, the north gallery. Hedwig marks
##           the guards, the bell rope is cut, the dome skylight opened.
##   BALL   (Sheepy, Snowy, Haneda, Rocket, Paddington)  disguises (Hitman): Sheepy and
##           Paddington are powder merchants, Haneda takes over the kitchen, Snowy becomes a
##           footman. Rocket kills the cellar lamps and steals the king's ledger from the study.
##   CELLAR (Rudolph, William, Chockles, Little Bright)  charges on the four great pillars,
##           plaster walls smashed open (Red Faction), Little Bright's Rekindle (Helldivers 2).
## Then the Powder Ball brawl under the dome, a standoff (Ghost of Tsushima), chandeliers,
## Champion Goldhorn and his posture (Sekiro), the detonation and the collapse run across the
## roofs to the bell tower, where Dragon catches everyone.
## Nothing fails for good: knocked-out toys come back, and a fall is caught.

const TEAMS := [
	{"id": "servants", "name": "SERVANTS", "floor": "hall", "toys": ["sheepy", "snowy", "haneda", "paddington", "littlebright"], "col": Color(1.0, 0.82, 0.35), "yaw": 0.0},
	{"id": "bell", "name": "BELL", "floor": "hall", "toys": ["hedwig", "edith"], "col": Color(0.55, 0.9, 0.65), "yaw": 0.0},
	{"id": "killers", "name": "KILLERS", "floor": "bailey", "toys": ["ellen", "william", "chockles", "flopsy"], "col": Color(1.0, 0.5, 0.3), "yaw": PI * 0.5},
	{"id": "cams", "name": "CAMS", "floor": "bailey", "toys": ["rocket", "rudolph", "snorlax", "bruno"], "col": Color(0.4, 0.92, 1.0), "yaw": PI * 0.5},
]
const ORIGIN := {"bailey": Vector3(0, 0, 320), "hall": Vector3(0, 0, 40), "roofs": Vector3(-200, 0, 0), "cellars": Vector3(0, -16, 40)}
const FLOOR_NAMES := {"bailey": "THE OUTER BAILEY", "hall": "THE HOURGLASS HALL", "roofs": "THE ROOFTOPS", "cellars": "THE POWDER CELLARS"}
const GREEN := Color(0.45, 0.95, 0.6)  # Tonkinese powder
const GOLD := Color(1.0, 0.8, 0.32)
const ROOF_START := Vector3(-266, 0, 305)
const BALL_START := Vector3(155, 0, 97)
const CELLAR_START := Vector3(54, -16, 80)  # clear of the powder shelves (x 46.5..49.5)
const START_YAW := {"roof": PI * 0.5, "ball": 0.0, "cellar": PI * 0.5, "cams": PI * 0.5, "servants": 0.0, "bell": 0.0, "killers": PI * 0.5}
const PILLARS := {"pillar_e1": Vector3(30, -16, 12), "pillar_e2": Vector3(30, -16, 70), "pillar_w1": Vector3(-30, -16, 12), "pillar_w2": Vector3(-30, -16, 70)}

var sun: DirectionalLight3D
var grade  # the lighting zones and post-processing (grade5.gd)
var cutaway := OS.get_environment("SOFO_CUTAWAY") != ""  # pictures only: build without roofs
var water_mats: Array = []
var wagon: Node3D
var king: Node3D
var hourglass: Node3D
var dome: Node3D
const LifeScript := preload("res://scripts/palace_life.gd")
const HeistScript := preload("res://scripts/heist5.gd")
const CamsScript := preload("res://scripts/cams5.gd")
const ServantsScript := preload("res://scripts/servants5.gd")
const BellScript := preload("res://scripts/bell5.gd")
const KillersScript := preload("res://scripts/killers5.gd")
const GradeScript := preload("res://scripts/grade5.gd")
var servants  # the servants team (servants5.gd)
var bell  # Hedwig's vents and bomb, Edith's shadow kit (bell5.gd)
var killers  # the ambushes outside, the alarm level (killers5.gd)
var duel_pick: Array = []  # the two toys picked to face Goldhorn
var duel: Array = []
var heist  # the heist opening: the cliff climb, the sentry tower, the gate (heist5.gd)
var cams  # the sentry tower's camera screen (cams5.gd)
var cull_eyes: Array = []  # extra camera positions whose rooms are drawn too (the cams' thumbnails)
var life  # PalaceLife: the crowds, furniture, gardens, pigeons and smoke
var cellar_lights: Array = []
var ramp_clear: Array = []
var solid_todo: Array = []  # [size, transform] of every decoration big enough to bump into
const PACE_IN := 0.72  # walking pace indoors and in the cellars: time to look round the rooms
const PACE_OUT := 0.85  # and outside, on the walls and roofs  # AABBs round every stair: building trim is cleared out of them
## Rooms whose insides are only drawn while the camera can see into them: x0, x1, z0, z1, floor, top
const ROOMS := {"hall": [-60.0, 60.0, -20.0, 100.0, 0.0, 30.0], "east": [60.0, 200.0, -10.0, 90.0, 0.0, 20.0],
	"west": [-200.0, -60.0, -10.0, 90.0, 0.0, 20.0], "gallery": [-200.0, 80.0, -88.0, -22.0, 0.0, 20.0]}
var rooms := {}  # "floor|room" -> Node3D holding that room's insides
var cull_on := OS.get_environment("SOFO_NOCULL") == ""
var outdoor_static: Array = []  # everything above ground: none of it can be seen from the cellars
var _in_cellars := false
var _hidden_out: Array = []
var walls := {}  # breakable walls: "wall_a", "wall_b"
var pieces := {}  # collapse-run pieces: id -> {node, drop, at, down}
var chandeliers := {}  # spot id -> Node3D
var zones: Array = []  # guards that spawn as you get near: {c, r, make, list, on, cleared}
var zone_t := 0.0
var marks := 0  # mark and pounce
var pouncing := false
var warm: Prewarm = null
var standoff := {}
var standoff_won := false
var wave := 0
var gold = null
var gold_down := false
var gold_open := false
var gold_phase := 0
var assault_t := 0.0
var run_t := 0.0
var fall_catch := 0
var fight_test := false
var follow_cd := 0.0
var wave_cd := 3.0
var _follow_spots: Array = []


func _init() -> void:
	origin = ORIGIN
	floor_names = FLOOR_NAMES
	one_map = true
	ambience = "amb_field"
	assault_jobs = ["roofs_done", "ball_done", "cellars_done"]
	cur_floor = "bailey"
	reflex = true
	rekindles = 8


# ---------- setup ----------

func build() -> void:
	Perf.pbr = true  # real texture sets (tools/make_pbr.py) on every surface
	Perf.lite = main.lite
	life = LifeScript.new(self)
	_build_env()
	_make_areas()
	_build_land()
	_build_walls()
	_build_bailey()
	_build_courtyard()
	_build_hall()
	_build_wings()
	_build_north()
	_build_cellars()
	_build_roof_route()
	heist = HeistScript.new(self)
	add_child(heist)
	heist.build()
	cams = CamsScript.new(self, heist)
	add_child(cams)
	cams.build()
	servants = ServantsScript.new(self)
	add_child(servants)
	servants.build()
	bell = BellScript.new(self)
	add_child(bell)
	bell.build()
	killers = KillersScript.new(self)
	add_child(killers)
	killers.build()
	_clear_ramps()
	_build_wagon()
	_make_zones()
	_make_spots()
	if OS.get_environment("SOFO_NOLIFE") == "":
		life.build()  # after the spots: the furniture keeps clear of them
	_collect_solids()
	if OS.get_environment("SOFO_ZFIGHT") != "":
		_find_zfights()
	_split_rooms()
	for key in rooms:
		Perf.merge_static(rooms[key], 256.0, true)
	for f in floors:
		Perf.merge_static(floors[f], 256.0, true)  # big cells, plain colours baked together: fewer draw calls on a phone
		# moonlit buildings' shadows were drawn again for every shadow split: only toys and
		# soldiers cast shadows now (the ground still gets them)
		for n in floors[f].find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the moving set pieces: each one bakes into a couple of meshes that still move as one
	var movers: Array = [hourglass, dome]
	movers.append_array(chandeliers.values())
	for id in pieces:
		if not movers.has(pieces[id]["node"]):
			movers.append(pieces[id]["node"])
	for n in movers:
		Perf.merge_static(n, 1024.0, true)
	for f in floors:
		if f != "cellars":
			for n in floors[f].get_children():
				if n is GeometryInstance3D and _static_node(n):
					outdoor_static.append(n)
	outdoor_static.append_array(rooms.values())
	for mi in life.all_mmis:
		if (mi as GeometryInstance3D).material_override == life._folk_mat and mi.get_parent() != floors["cellars"]:
			outdoor_static.append(mi)  # the folk up top: nobody down here sees them either
	_make_fade()
	var order := ["sheepy", "snowy", "haneda", "rocket", "paddington", "edith", "hedwig", "ellen", "flopsy", "rudolph", "william", "chockles", "littlebright", "vanilia", "bruno", "snorlax"]
	for i in order.size():
		var t = main._add_toy(order[i], wagon.global_position + Vector3(0, 1.2, 0))
		t.reparent(floors["bailey"])
		t.parkour = true
		everyone.append(t)
	main.toys = everyone.slice(0, 5)
	for d in TEAMS:
		var ts: Array = []
		for id in d["toys"]:
			ts.append(_toy(id))
		teams.append({"def": d, "toys": ts, "floor": d["floor"], "idx": 0})
	_show_floor("bailey")


## Only the road is warmed before the chapter starts; the palace warms during the convoy ride.
func warm_up(cam: Camera3D) -> void:
	var wc := Camera3D.new()
	wc.far = 300.0
	add_child(wc)
	wc.make_current()
	for yaw in [0.0, PI]:
		wc.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(0, 3, 560))
		await get_tree().process_frame
	main.load_step("The Powder Road")
	if cam:
		cam.make_current()
	wc.queue_free()


func start() -> void:
	_solidify_later()
	main.hud.mission = self
	main.camera_rig.cam.far = 900.0
	main.camera_rig.yaw = 0.0
	wagon.hide()
	main.hud.show_banner("CHAPTER 5", "The Powder Ball · the Tonkinese palace", 3.5)
	# the rest of the palace warms up during the climb (hidden loading)
	var views: Array = []
	for v in [[Vector3(0, 8, 300), Vector3(0, 4, 200)], [Vector3(0, 6, 90), Vector3(0, 20, 40)], [Vector3(0, 30, -10), Vector3(0, 36, 40)],
			[Vector3(-276, 20, 280), Vector3(-276, 18, 100)], [Vector3(-140, 22, 30), Vector3(-120, 20, -40)], [Vector3(130, 3, 60), Vector3(80, 3, 20)],
			[Vector3(-150, 3, 40), Vector3(-190, 3, 40)], [Vector3(40, -12, 80), Vector3(-20, -12, 20)], [Vector3(0, 25, -60), Vector3(0, 40, -100)]]:
		views.append(v)
	warm = Prewarm.start(self, views)
	await heist.opening()


## After the tower and the gate: everyone to their team's post.
func _begin_teams() -> void:
	await _fade(true)
	_to_posts()
	stage = "infiltrate"
	switch_team(0)
	main.camera_rig.yaw = START_YAW["servants"]
	await _fade(false)
	main.hud.show_hint("Four teams at once: tap a tab to switch · SERVANTS: keep your COVER, stand by gossip to listen, carry a tray to go anywhere", 16.0)
	radio("DRAGON", "Everyone's in. Servants, find out everything. Hedwig, the vents. Killers, the barracks road. Rocket, the screens.", 5.0)
	radio("SHEEPY", "Chins up, smiles on. We are the finest staff this palace has ever had.", 3.5)


# ---------- drawing only what can be seen ----------

## Takes the facade trim (boxes and window, shutter and balcony models) out of every stair's
## way: it has no collision, so a stair through it looked like walking through stone.
func _clear_ramps() -> void:
	for f in floors:
		for n in floors[f].get_children():
			if not n.has_meta("facade") or not (n is GeometryInstance3D):
				continue
			var bb: AABB = (n as Node3D).global_transform * (n as GeometryInstance3D).get_aabb()
			for c in ramp_clear:
				if (c as AABB).intersects(bb):
					n.free()
					break
	for key in life.bake_groups:
		var items: Array = life.bake_groups[key]["items"]
		for i in range(items.size() - 1, -1, -1):
			var at: Vector3 = (items[i][1] as Transform3D).origin
			for c in ramp_clear:
				if (c as AABB).grow(1.8).has_point(at):
					items.remove_at(i)
					break


## Everything that looks solid is solid: every decoration box, cylinder, piece of furniture and
## prop big enough to bump into gets a collision box shaped like it (unless it's already inside
## something solid, sits in a doorway or window, or is in a stair's way).
const SOLID_SKIP := ["Door", "Window", "Shutter", "Arch", "Balcony", "Roof", "Chimney", "Banner", "Dormer", "Border"]

func _solid_ok(mat: Material) -> bool:
	if mat is BaseMaterial3D:
		var b := mat as BaseMaterial3D
		return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not b.emission_enabled and b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
	return true  # the model and bits shaders, or the mesh's own materials


func _solid_add(size: Vector3, xf: Transform3D, src := "") -> void:
	if size.y < 0.3 or minf(size.x, size.z) < 0.12 or maxf(size.x, maxf(size.y, size.z)) > 60.0:
		return  # rugs, papers, thin rods, and the big shells (which have their own walls)
	var box := AABB(xf.origin - size * 0.5, size)
	for z in _zip_ends:  # zip-line posts: you run into them to grab the line
		if Vector2(xf.origin.x - z.x, xf.origin.z - z.z).length() < 1.6:
			return
	for c in ramp_clear:
		if (c as AABB).intersects(box):
			return
	solid_todo.append([size, xf, src])


var _zip_ends: Array = []

func _collect_solids() -> void:
	if cutaway:
		return
	for z in get_tree().get_nodes_in_group("zip"):
		_zip_ends.append(z.get_meta("a"))
		_zip_ends.append(z.get_meta("b"))
	for f in floors:
		for n in floors[f].get_children():
			if n is MultiMeshInstance3D and not life.all_mmis.has(n):
				_solid_scatter(n as MultiMeshInstance3D)
				continue
			if not (n is MeshInstance3D) or n.get_script() != null or not (n as Node3D).visible:
				continue
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var nature := mi.mesh.resource_path.contains("/nature/")
			if n.has_meta("keep") and not nature:
				continue
			var mat: Material = mi.material_override if mi.material_override else mi.get_active_material(0)
			if not _solid_ok(mat):
				continue
			var gx := mi.global_transform
			var ab := mi.mesh.get_aabb()
			if nature:
				_solid_plant(ab, gx, "%s plant %s" % [f, mi.mesh.resource_path.get_file()])
			else:
				_solid_add(ab.size * gx.basis.get_scale(), Transform3D(gx.basis.orthonormalized(), gx * ab.get_center()), "%s mesh %s" % [f, mi.mesh.resource_path.get_file() if mi.mesh.resource_path != "" else mi.mesh.get_class()])
	for mi in life.all_mmis:
		if not (mi is MultiMeshInstance3D):
			continue
		var g := mi as MultiMeshInstance3D
		if g.material_override == life._folk_mat or not _solid_ok(g.material_override):
			continue
		var mm := g.multimesh
		var skip := false
		for w in SOLID_SKIP:
			if str(g.get_meta("model", "")).contains(w):
				skip = true
		if skip:
			continue
		var ab := mm.mesh.get_aabb()
		for i in mm.instance_count:
			var xf := g.global_transform * mm.get_instance_transform(i)
			_solid_add(ab.size * xf.basis.get_scale(), Transform3D(xf.basis.orthonormalized(), xf * ab.get_center()), str(g.get_meta("model", "bit")))


## Trees: only the trunk is solid (you walk under the branches); bushes and rocks all of them.
const SOFT_PLANTS := ["Grass", "Flower", "Clover", "Fern", "Plant", "Mushroom", "Petal", "Bush_Flowers"]

func _solid_plant(ab: AABB, gx: Transform3D, src: String) -> void:
	for w in SOFT_PLANTS:
		if src.contains(w):
			return  # you walk through grass and flowers
	var size := ab.size * gx.basis.get_scale()
	var base := gx * Vector3(ab.get_center().x, ab.position.y, ab.get_center().z)
	var b := gx.basis.orthonormalized()
	if size.y > 2.5:
		var w := clampf(0.12 * maxf(size.x, size.z), 0.25, 0.9)
		var h := size.y * 0.5
		_solid_add(Vector3(w, h, w), Transform3D(b, base + Vector3(0, h * 0.5, 0)), src + " trunk")
	else:
		_solid_add(size, Transform3D(b, base + Vector3(0, size.y * 0.5, 0)), src)


func _solid_scatter(g: MultiMeshInstance3D) -> void:
	var mm := g.multimesh
	if mm == null or mm.mesh == null:
		return
	var ab := mm.mesh.get_aabb()
	for i in mm.instance_count:
		_solid_plant(ab, g.global_transform * mm.get_instance_transform(i), "scatter " + mm.mesh.resource_path.get_file())


## Flicker finder (SOFO_ZFIGHT=1): opaque boxes whose faces lie in the same plane and overlap
## draw over each other in turn. Prints each pair once.
func _find_zfights() -> void:
	var faces := {}  # "axis|plane" -> [[aabb, label]]
	for f in floors:
		for n in floors[f].get_children():
			if not (n is MeshInstance3D) or not ((n as MeshInstance3D).mesh is BoxMesh):
				continue
			var mi := n as MeshInstance3D
			var mat: Material = mi.material_override
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var b := mi.global_transform.basis.orthonormalized()
			if absf(absf(b.x.x) - 1.0) > 0.01 and absf(absf(b.x.z) - 1.0) > 0.01:
				continue  # not square to the world
			var bb: AABB = mi.global_transform * mi.get_aabb()
			var label := "%s %s at %s" % [f, str(bb.size.snapped(Vector3.ONE * 0.01)), str(bb.get_center().snapped(Vector3.ONE * 0.1))]
			for ax in 3:
				for sd in 2:  # 0: the face pointing -axis, 1: +axis; only same-facing faces fight
					if ax == 1 and sd == 0:
						continue  # undersides: nobody looks up at them
					var side: float = bb.position[ax] if sd == 0 else bb.end[ax]
					var key := "%d|%d|%d" % [ax, sd, roundi(side * 100.0)]
					if not faces.has(key):
						faces[key] = []
					faces[key].append([bb, label, side, mat])
	var found := 0
	for key in faces:
		var lst: Array = faces[key]
		if lst.size() < 2 or lst.size() > 400:
			continue
		var ax := int(key.get_slice("|", 0))
		for i in lst.size():
			for j in range(i + 1, lst.size()):
				if lst[i][3] == lst[j][3]:
					continue  # same material, same world-space texture: no visible fight
				var a: AABB = lst[i][0]
				var c: AABB = lst[j][0]
				var area := 1.0
				for o in 3:
					if o == ax:
						continue
					area *= maxf(0.0, minf(a.end[o], c.end[o]) - maxf(a.position[o], c.position[o]))
				if area > 0.05:
					found += 1
					if found <= 400:
						print("ZFIGHT axis=%d at %.2f area=%.1f: %s  <>  %s" % [ax, lst[i][2], area, lst[i][1], lst[j][1]])
	print("ZFIGHT total ", found)


func _solidify_later() -> void:
	await get_tree().physics_frame
	var body := StaticBody3D.new()
	body.name = "Solidified"
	body.set_meta("keep", true)
	floors["bailey"].add_child(body)
	body.global_transform = Transform3D.IDENTITY
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var probe := BoxShape3D.new()
	q.shape = probe
	var added := 0
	var t0 := Time.get_ticks_msec()
	for it in solid_todo:
		var size: Vector3 = it[0]
		probe.size = size * 0.7
		q.transform = it[1]
		if not space.intersect_shape(q, 1).is_empty():
			continue  # already inside something solid (a wall, a table's own box, the clutter)
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		col.shape = sh
		body.add_child(col)
		col.global_transform = it[1]
		col.set_meta("src", it[2])
		added += 1
	for n in [hourglass, king]:  # set pieces that move: a body of their own that moves with them
		if n != null and is_instance_valid(n):
			_solid_node(n)
	print("C5 SOLID %d of %d decorations made solid in %d ms" % [added, solid_todo.size(), Time.get_ticks_msec() - t0])
	solid_todo.clear()
	if OS.get_environment("SOFO_SOLIDAUDIT") != "":
		await get_tree().physics_frame
		_solid_audit()


func _solid_node(n: Node3D) -> void:
	var inv := n.global_transform.affine_inverse()
	var bb = null
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = inv * ((c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb())
		bb = b if bb == null else (bb as AABB).merge(b)
	if bb == null:
		return
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (bb as AABB).size * 0.9
	col.shape = sh
	col.position = (bb as AABB).get_center()
	body.add_child(col)
	n.add_child(body)


## Walk-through audit (SOFO_SOLIDAUDIT=1): every visible mesh under the floors, at any depth,
## big enough to bump into and within reach of the ground or a roof, with nothing solid inside.
func _solid_audit() -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	var probe := BoxShape3D.new()
	q.shape = probe
	var tally := {}
	for f in floors:
		for n in floors[f].find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null or _has_char_parent(mi):
				continue
			var mat: Material = mi.material_override if mi.material_override else mi.get_active_material(0)
			if not _solid_ok(mat):
				continue
			var bb: AABB = mi.global_transform * mi.get_aabb()
			if bb.size.y < 0.4 or minf(bb.size.x, bb.size.z) < 0.3 or maxf(bb.size.x, bb.size.z) > 30.0:
				continue
			probe.size = bb.size * 0.6
			q.transform = Transform3D(Basis(), bb.get_center())
			if not space.intersect_shape(q, 1).is_empty():
				continue
			# can anyone get to it? something walkable just under its bottom
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(bb.get_center(), bb.get_center() - Vector3(0, bb.size.y * 0.5 + 2.5, 0), 1))
			if down.is_empty():
				continue
			var key := "%s %s" % [mi.get_parent().name if mi.get_parent() != floors[f] else f, mi.mesh.resource_path.get_file() if mi.mesh.resource_path != "" else mi.mesh.get_class()]
			if not tally.has(key):
				tally[key] = [0, bb.get_center()]
			tally[key][0] += 1
	for key in tally:
		print("SOLIDAUDIT %4d x %s  e.g. at %s" % [tally[key][0], key, str(tally[key][1].snapped(Vector3.ONE * 0.1))])
	print("SOLIDAUDIT kinds=", tally.size())
	get_tree().quit()


## The room a point is inside (clear of its walls and roof), or "".
func room_at(p: Vector3) -> String:
	for id in ROOMS:
		var r: Array = ROOMS[id]
		if p.x > r[0] + 2.0 and p.x < r[1] - 2.0 and p.z > r[2] + 2.0 and p.z < r[3] - 2.0 and p.y > r[4] - 1.0 and p.y < r[5] - 0.8:
			return id
	return ""


func _static_node(n: Node) -> bool:
	if n.get_script() != null or n == dome or n == hourglass:
		return false
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_override != null and (n as GeometryInstance3D).material_override == life._folk_mat:
		return false  # the folk walk in and out
	if n.has_meta("keep") and not life.all_mmis.has(n):
		return false  # set pieces that move or get switched on and off
	return n is MeshInstance3D or n is MultiMeshInstance3D or n is StaticBody3D or n is Light3D


## Moves everything wholly inside a room into that room's own node (before the merge, so each
## room bakes into meshes of its own that can be switched off together).
func _split_rooms() -> void:
	if cutaway:
		return
	for f in ["hall", "roofs"]:
		for n in floors[f].get_children():
			if not _static_node(n):
				continue
			var id := ""
			if n is Light3D:
				id = room_at((n as Node3D).global_position)
			else:
				var bb = _node_box(n)
				if bb == null:
					continue
				id = _room_holding(bb)
			if id == "":
				continue
			var key: String = f + "|" + id
			if not rooms.has(key):
				var h := Node3D.new()
				h.name = "Room_" + id
				floors[f].add_child(h)
				h.global_transform = Transform3D.IDENTITY
				rooms[key] = h
			n.reparent(rooms[key])


func _node_box(n: Node):
	if n is GeometryInstance3D:
		return (n as Node3D).global_transform * (n as GeometryInstance3D).get_aabb()
	var bb = null
	for c in n.get_children():
		if c is GeometryInstance3D:
			var b: AABB = (c as Node3D).global_transform * (c as GeometryInstance3D).get_aabb()
			bb = b if bb == null else (bb as AABB).merge(b)
	return bb


func _room_holding(bb: AABB) -> String:
	for id in ROOMS:
		var r: Array = ROOMS[id]
		if bb.position.x >= r[0] + 1.7 and bb.end.x <= r[1] - 1.7 and bb.position.z >= r[2] + 1.7 and bb.end.z <= r[3] - 1.7 \
				and bb.position.y >= r[4] - 2.0 and bb.end.y <= r[5] - 0.7:
			return id
	return ""


func _near_room(id: String, p: Vector3, m := 1.0) -> bool:
	var r: Array = ROOMS[id]
	return p.x > r[0] - m and p.x < r[1] + m and p.z > r[2] - m and p.z < r[3] + m and p.y > r[4] - 2.0 and p.y < r[5] + m


## Whether any of a room's inside can be seen from c: from inside it, through its doors, or down
## through its glass (the wings' and gallery's glass roofs, the hall's glass dome above its walls).
func _room_seen(id: String, c: Vector3) -> bool:
	if _near_room(id, c):
		return true
	match id:
		"hall":
			return c.y > 29.5 or (c.z > 99.0 and c.y < 30.0) or _near_room("east", c) or _near_room("west", c)
		"east":
			if c.y > 19.5 or _near_room("hall", c):
				return true
			if _near_room("west", c) and absf(c.z - 40.0) < 6.0 + (-60.0 - c.x) / 12.0:
				return true  # down the line of both side doors, across the hall
			return c.z > 89.0 and Vector2(c.x - 155.0, c.z - 90.0).length() < 45.0  # the kitchen door
		"west":
			if c.y > 19.5 or _near_room("hall", c):
				return true
			if _near_room("east", c) and absf(c.z - 40.0) < 6.0 + (c.x - 60.0) / 12.0:
				return true
			return c.z > 89.0 and Vector2(c.x + 130.0, c.z - 90.0).length() < 45.0
		"gallery":
			return c.y > 19.5
	return true


## Under the hall, in the cellars (not just below ground: the cliff climb is too).
func _under_hall(p: Vector3) -> bool:
	return p.y < -1.0 and absf(p.x) < 70.0 and p.z > -30.0 and p.z < 110.0


func _cull_tick(c: Vector3) -> void:
	var under := _under_hall(c)
	if under != _in_cellars:
		_in_cellars = under
		if under:
			_hidden_out.clear()
			for n in outdoor_static:
				if is_instance_valid(n) and n.visible:
					n.visible = false
					_hidden_out.append(n)
		else:
			for n in _hidden_out:
				if is_instance_valid(n):
					n.visible = true
			_hidden_out.clear()
	if under:
		return
	var pp: Vector3 = main.player.global_position if main.player else c
	var see := {}
	for id in ROOMS:
		see[id] = _room_seen(id, c) or _near_room(id, pp)
		for eye in cull_eyes:
			see[id] = see[id] or _room_seen(id, eye)
	for key in rooms:
		var on: bool = see[(key as String).get_slice("|", 1)]
		if rooms[key].visible != on:
			rooms[key].visible = on


func _process(delta: float) -> void:
	_radio_tick(delta)
	_cine_tick(delta)
	var cam := get_viewport().get_camera_3d()
	if cam and not cutaway:
		floors["cellars"].visible = _under_hall(cam.global_position)  # under the hall: unseen from anywhere else
		if cull_on:
			_cull_tick(cam.global_position)
	for t in everyone:
		var at: Vector3 = t.global_position
		t.pace = PACE_IN if _under_hall(at) or room_at(at + Vector3(0, 1, 0)) != "" else PACE_OUT
	_shadows_tick(delta)
	_reflex_tick(delta)
	for m in water_mats:
		(m as StandardMaterial3D).uv1_offset += Vector3(delta * 0.006, delta * 0.01, 0)
	var p = main.player
	if p == null:
		return
	match stage:
		"convoy":
			for t in everyone:
				t.global_position = wagon.global_position + Vector3(0, 1.3, 0) + (Vector3(0, 0.4, -1.4) if t.kit_id == "sheepy" else Vector3.ZERO)
		"infiltrate":
			_hazards_tick(delta)
			brawl = loud.get(cur_floor, false)
			_zones_tick(delta)
			_warnings_tick(delta)
			_loud_tick()
			_disguise_tick()
			_rekindle_tick(delta)
			_follow_tick(delta)
		"duel":
			brawl = true
			_rekindle_tick(delta)
			_duel_tick(delta)
		"standoff":
			_standoff_tick(delta)
		"assault":
			brawl = true
			assault_t += delta
			_rekindle_tick(delta)
			_assault_tick(delta)
		"run":
			_hazards_tick(delta)
			run_t += delta
			_rekindle_tick(delta)
			_follow_tick(delta)
			_run_tick(delta)
		"tower", "gate":
			if not loud.get("bailey", false):  # not mid-fight: nobody gets yanked out of a brawl
				_follow_tick(delta)
	_prompt_tick(delta)


func in_lobby(_t) -> bool:
	return stage in ["convoy", "climb", "tower_done", "gate_done", "nine", "pick", "fall"]


## Extra HUD for the heist: the servants' cover and intel, the alarm level.
func hud_extra(h, sz: Vector2) -> void:
	if stage != "infiltrate":
		return
	servants.draw_hud(h, sz)
	killers.draw_hud(h, sz)


func intensity() -> float:
	if stage == "tower" or stage == "gate":
		return 1.0 if loud.get("bailey", false) else _worry("bailey")
	match stage:
		"assault", "standoff", "run":
			return 1.0
		"infiltrate":
			if loud.get(cur_floor, false):
				return 1.0
			return _worry(cur_floor)
	return 0.15


func team_status(i: int) -> String:
	if heist.owns(stage):
		return heist.status()
	match stage:
		"nine":
			return "The stroke of nine"
		"pick":
			return "Pick two toys to face Champion Goldhorn"
		"duel":
			if gold != null and not gold_down:
				return "Break Champion Goldhorn's posture! (%d%%) · everyone else, hold the doors" % int(_posture() * 100.0)
			return "Hold the doors!"
		"standoff":
			return "Standoff! Hold, then let go when he moves"
		"assault":
			if gold != null and not gold_down:
				return "Break Champion Goldhorn's posture! (%d%%)" % int(_posture() * 100.0)
			return "The Powder Ball brawl! Wave %d" % maxi(wave, 1)
		"fall":
			return "BOOM"
		"run":
			return "RUN! Over the roofs to the bell tower"
		"done":
			return "Done ✓"
	if i < 0 or i >= teams.size():
		return ""
	match teams[i]["def"]["id"]:
		"cams":
			return cams.status()
		"servants":
			return servants.status()
		"bell":
			return bell.status()
		"killers":
			return killers.status()
	return ""


func _locked_reason(id: String) -> String:
	match id:
		"hatch":
			return "Locked: the servants need the vent key (or Rocket forces it from the KITCHEN camera)"
		"plant":
			return "Not yet: Rocket must LOOP the BALLROOM camera, or Goldhorn's office sees you"
		"sword":
			return "Find out first where Goldhorn keeps it (servants: listen to the guests)"
		"schedule":
			return "Who keeps the bell schedule? Listen to the cooks first"
		"vent_key":
			return "Which key? Listen to the maids first"
		"tea", "toast":
			return "Haneda has to be running the kitchen first"
		"tray", "linen":
			return "Only the servants carry trays and linen"
		"bell":
			return "Locked: Hedwig needs to scout the roofs first"
		"skylight":
			return "Locked: cut the bell rope first, or they'll ring it"
		"toast":
			return "Locked: Haneda has to be running the kitchen first"
		"distract":
			return "Locked: Snowy needs his footman disguise"
		"ledger":
			return "Locked: the study guard is still at the door"
		"wall_a":
			if not jobs.get("lamps"):
				return "Locked: Rocket has to cut the cellar power first (CAMS team)"
			return "Only William or Chockles can smash this"
		"wall_b":
			if _pillars() < 4:
				return "Locked: charge all four pillars first"
			return "Only William or Chockles can smash this"
		"pillar_w1", "pillar_w2":
			return "Locked: smash through to the west half first"
		"beacon":
			return "No stars to bring back" if stars.is_empty() else "No Rekindles left: they'll come back at the next checkpoint"
		"pounce":
			return "Silent takedowns earn marks"
	if id.begins_with("wall_"):
		return "Only William or Chockles can smash this"
	return "Not yet"


func _reinforcement(f: String, i: int) -> void:
	if cams and cams.locked > 0.0:
		return  # the cams team locked the barracks down
	var at: Vector3 = stairs.get(f, ORIGIN[f]) + Vector3((i % 3) * 1.4 - 1.4, 0, (i / 3) * 1.4)
	_soldier(f, 0, at, "ranged" if i % 4 == 3 else "melee", GREEN)


## The bell rope is cut: nobody can ring for help in the cellars.
func _area_alarm(f: String) -> void:
	if f == "cellars" and jobs.get("bell"):
		if not loud[f]:
			loud[f] = true
			for e in _area_enemies(f):
				e.alert()
			main.hud.show_banner("THEY'VE SEEN YOU", "The bell rope's cut: no help is coming", 2.5)
		return
	super._area_alarm(f)


func _on_enemy_died(e) -> void:
	main.kills += 1
	# Edith's silent chain: each of her takedowns is a mark for a pounce
	if stage == "infiltrate" and main.player and main.player.kit_id == "edith" and marks < 3:
		marks += 1
		FX.number(main.player.global_position + Vector3(0, 1.9, 0), "MARK +1 (%d)" % marks, Color(1.0, 0.4, 0.35), true)


# ---------- the convoy (hidden loading) ----------

var cine_cam: Camera3D
var cine_skip := false
var cine_from := Vector3.ZERO  # where the camera sits (world, or relative to cine_from_node)
var cine_to := Vector3.ZERO  # what it looks at (world, or relative to cine_to_node)
var cine_from_node: Node3D
var cine_to_node: Node3D
var cine_drift := Vector3.ZERO  # a slow push while the shot holds
var cine_t := 0.0
var portcullis: Node3D
var inspector


## Cut to a new camera angle. Positions are world points, or offsets from a node.
func _shot(from: Vector3, to: Vector3, fov := 50.0, from_node: Node3D = null, to_node: Node3D = null, drift := Vector3.ZERO) -> void:
	cine_from = from
	cine_to = to
	cine_from_node = from_node
	cine_to_node = to_node
	cine_drift = drift
	cine_t = 0.0
	cine_cam.fov = fov
	_cine_tick(0.0)


func _cine_tick(delta: float) -> void:
	if cine_cam == null or not cine_cam.current:
		return
	cine_t += delta
	var from := cine_from + cine_drift * cine_t + (cine_from_node.global_position if cine_from_node else Vector3.ZERO)
	var to := cine_to + (cine_to_node.global_position if cine_to_node else Vector3.ZERO)
	cine_cam.global_position = from
	if from.distance_to(to) > 0.01:
		cine_cam.look_at(to)


## A close-up of someone's face, from in front of where they're looking.
func _face_shot(who: Node3D, dist: float, h: float, side: float) -> void:
	var yaw: float = who.face_yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := fwd.cross(Vector3.UP)
	var at := who.global_position
	_shot(at + fwd * dist + right * side + Vector3(0, h, 0), at + Vector3(0, 1.2, 0), 38.0)


## Wait in a cutscene; returns at once once the player skips.
func _cine_wait(secs: float) -> void:
	var t := 0.0
	while t < secs and not cine_skip:
		await get_tree().process_frame
		t += get_process_delta_time()


func _say(who: String, text: String, secs: float) -> void:
	if cine_skip:
		return
	main.hud.radio(who, text, secs)
	await _cine_wait(secs)


## The convoy at the outer gate: the inspector walks out, looks the wagon over, a barrel
## sneezes, he lets it through and the portcullis goes up. Tap or press any key to skip.
func _gate_scene() -> void:
	cine_skip = false
	cine_cam = Camera3D.new()
	cine_cam.far = 900.0
	add_child(cine_cam)
	cine_cam.make_current()
	main.hud.cinema = true
	# the inspector waits in the gate passage; the portcullis is down
	inspector = _guard("bailey", Vector3(7, 0, 404.5) - ORIGIN["bailey"], 1, PI, [])
	inspector.patrol = []
	var tw := create_tween()
	tw.tween_property(wagon, "position", Vector3(0, 0, 420), 13.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 1: wide, high over the road: the palace walls in the dark, the wagon's lamp coming up the road
	_shot(Vector3(-34, 16, 486), Vector3(0, 9, 400), 46.0, null, null, Vector3(0.6, -0.15, -0.8))
	await _cine_wait(5.0)
	# 2: low beside the wheels, tracking: Sheepy on the driver's seat
	_shot(Vector3(-3.4, 2.3, -6.5), Vector3(0, 2.8, -1.4), 42.0, wagon, wagon)
	await _cine_wait(4.5)
	# 3: the gate: a lantern, a portcullis, someone stepping out
	_shot(Vector3(-5, 2.2, 415), Vector3(6, 1.5, 404.5), 40.0, null, null, Vector3(0.12, 0, -0.1))
	inspector.patrol = [Vector3(2.8, 0, 416.2)]
	inspector.patrol_i = 0
	inspector.wait_t = 0.0
	await _cine_wait(1.6)
	await _say("GATE INSPECTOR", "Halt! State your business. It's half past nine.", 3.2)
	if tw.is_running():
		await _cine_wait(maxf(13.0 - tw.get_total_elapsed_time(), 0.0))
	# 4: over the inspector's shoulder, up at Sheepy
	_shot(Vector3(4.6, 2.6, 413.0), Vector3(0, 2.9, 418.4), 42.0)
	await _say("SHEEPY", "Powder for the king's ball, sir. Sheepy and Son. Very good powder.", 4.0)
	_face_shot(inspector, 2.6, 1.7, 0.6)
	await _say("GATE INSPECTOR", "You're late. And you're a sheep. Papers.", 3.2)
	# 5: he walks down the side of the wagon and knocks on a barrel
	inspector.patrol = [Vector3(2.7, 0, 420.6)]
	inspector.patrol_i = 0
	inspector.wait_t = 0.0
	_shot(Vector3(7.5, 1.5, 424.5), Vector3(0.5, 2.0, 420.0), 40.0)
	await _cine_wait(2.4)
	SFX.at("block", wagon.global_position + Vector3(0.7, 2.3, 0), -4.0)
	await _cine_wait(0.8)
	if not cine_skip:
		var barrel: Node3D = wagon.get_child(3)
		var wob := create_tween()
		wob.tween_property(barrel, "rotation:z", 0.25, 0.08)
		wob.tween_property(barrel, "rotation:z", -0.2, 0.1)
		wob.tween_property(barrel, "rotation:z", 0.0, 0.12)
		FX.puff(wagon.global_position + Vector3(0.7, 2.9, 0), Color(0.6, 1.0, 0.7), 18)
		SFX.at("poof", wagon.global_position + Vector3(0.7, 2.5, 0), -2.0)
	await _say("BARREL", "...hhh... HHH-CHOO.", 2.4)
	_face_shot(inspector, 2.2, 1.6, -0.5)
	await _say("GATE INSPECTOR", "...Bless you?", 2.4)
	_shot(Vector3(-3.4, 2.4, -5.8), Vector3(0, 2.8, -1.4), 38.0, wagon, wagon)
	await _say("SHEEPY", "The powder. It settles. Noisily. It's the extra gold specks, sir. The king asked for them personally.", 5.0)
	# 6: gold wins. He waves them through and the portcullis goes up
	_face_shot(inspector, 2.4, 1.6, 0.7)
	await _say("GATE INSPECTOR", "...Extra gold. Hm. Raise the gate! In you go.", 3.4)
	inspector.patrol = [Vector3(7, 0, 404)]
	inspector.patrol_i = 0
	inspector.wait_t = 0.0
	_shot(Vector3(-9, 3.0, 382), Vector3(0, 4.5, 405), 50.0, null, null, Vector3(0.1, 0.05, 0.25))
	if not cine_skip:
		var up := create_tween()
		up.tween_property(portcullis, "position:y", 11.0, 3.5).set_trans(Tween.TRANS_SINE)
		SFX.at("cannon", Vector3(0, 6, 400), -14.0)
		FX.shake(0.25)
	await _cine_wait(2.6)
	# skipped, or done: put everything where the scene leaves it
	tw.kill()
	wagon.position = Vector3(0, 0, 420)
	portcullis.position.y = 11.0
	inspector.global_position = Vector3(7, 0.1, 404)
	inspector.patrol = []
	inspector.post_yaw = 0.0
	main.hud.cinema = false
	main.camera_rig.global_position = wagon.global_position + Vector3(0, 2, 0)
	main.camera_rig.yaw = 0.0
	main.camera_rig.cam.make_current()
	cine_cam.queue_free()
	cine_cam = null

func _convoy() -> void:
	main.switch_to(0)
	main.camera_rig.global_position = wagon.global_position + Vector3(0, 2, 0)
	await get_tree().create_timer(2.0).timeout
	radio("DRAGON", "Edith's papers were right. Powder convoy, nine o'clock, the night of the king's ball.", 4.5)
	radio("SHEEPY", "Sheepy and Son, Powder Merchants. Everyone else, stay in the barrels and don't sneeze.", 4.5)
	await _gate_scene()
	var tw2 := create_tween()
	tw2.tween_property(wagon, "position", Vector3(40, 0, 335), 9.0).set_trans(Tween.TRANS_SINE)
	radio("PADDINGTON", "Look at the size of it. You could fit Glenwood in that courtyard. Twice.", 4.0)
	radio("DRAGON", "The dome is the Hourglass Hall. The king's in there. The cellars are under it.", 4.5)
	await tw2.finished
	# wait for the palace to finish warming up, if a phone is slow
	if warm and not warm.done:
		radio("SHEEPY", "Unloading. Slowly. Very... slowly...", 3.0)
		await warm.finished
	radio("DRAGON", "Three teams. Roof, Ball, Cellar. When all three are in place, we make some noise.", 4.5, true)
	await get_tree().create_timer(4.0).timeout
	await _fade(true)
	for t in everyone:
		t.process_mode = Node.PROCESS_MODE_INHERIT
		t.visible = true
	_to_posts()
	stage = "infiltrate"
	wagon.hide()
	switch_team(0)
	main.camera_rig.yaw = START_YAW["roof"]
	await _fade(false)
	main.hud.show_hint("Keep running to build speed · green posts are zip lines · gaps are jumped for you · JUMP rolling barrels or DODGE through · red ring = falling barrel · JUMP at a tapestry to wall-run", 16.0)
	radio("EDITH", "Roof team. Up the stair and onto the wall. Quietly.", 3.5)


func _to_posts() -> void:
	cams.start()
	servants.start()
	bell.start()
	killers.start()


## Switching to a team the first time: look toward its job.
func switch_team(i: int) -> void:
	super.switch_team(i)
	if i >= 0 and not teams[i].get("looked", false):
		teams[i]["looked"] = true
		main.camera_rig.yaw = START_YAW[teams[i]["def"]["id"]]
	# the first time on the cams team, straight onto the screens
	if i >= 0 and i < teams.size() and teams[i]["def"]["id"] == "cams" and not cams.opened_once and cams.can_open():
		cams.open()


# ---------- zones: guards spawn as you get near ----------

func _zone(c: Vector3, r: float, make: Callable) -> void:
	zones.append({"c": c, "r": r, "make": make, "list": [], "on": false, "cleared": false})


func _zones_tick(delta: float) -> void:
	zone_t -= delta
	if zone_t > 0.0:
		return
	zone_t = 0.5
	var p: Vector3 = main.player.global_position
	var eye = cams.eye_focus() if cams else null  # guards turn up round the live camera too
	for z in zones:
		if z["cleared"]:
			continue
		var d: float = (p - z["c"]).length()
		if eye != null:
			d = minf(d, ((eye as Vector3) - z["c"]).length())
		if not z["on"] and d < z["r"]:
			z["on"] = true
			z["list"] = z["make"].call()
		elif z["on"] and d > z["r"] + 50.0:
			var alive: Array = (z["list"] as Array).filter(func(e): return is_instance_valid(e) and e.is_alive())
			if alive.is_empty():
				z["cleared"] = true
				continue
			var calm := true
			for e in alive:
				if not e.unaware:
					calm = false
			if calm:
				for e in alive:
					e.queue_free()
				z["on"] = false
				z["list"] = []


## A guard at a world position, patrolling between world points (x, z pairs).
func _g(f: String, at: Vector3, rank: int, yaw: float, route := [], kind := "melee"):
	var e = _guard(f, at - ORIGIN[f], rank, yaw, [], kind)
	var pts: Array = []
	for r in route:
		pts.append(Vector3(r.x, at.y, r.y))
	e.patrol = pts
	if marked and f == "roofs":
		e.set_marked(true)
	if f == "cellars" and jobs.get("lamps"):
		e.view_range *= 0.55
	return e


func _make_zones() -> void:
	# the bailey, below the roof team's climb
	_zone(Vector3(-240, 0, 300), 90.0, func(): return [
		_g("bailey", Vector3(-250, 0, 320), 0, 0.0, [Vector2(-250, 320), Vector2(-250, 280)]),
		_g("bailey", Vector3(-230, 0, 290), 1, PI * 0.5, [Vector2(-230, 290), Vector2(-200, 290)]),
		_g("bailey", Vector3(-262, 0, 270), 0, PI),
	])
	# sentries along the west wall-walk
	for zc in [220.0, 150.0, 80.0]:
		var z0: float = zc
		_zone(Vector3(-280, 18, z0), 70.0, func(): return [
			_g("roofs", Vector3(-280, 18, z0 + 15), 0, PI, [Vector2(-280, z0 + 20), Vector2(-280, z0 - 20)]),
			_g("roofs", Vector3(-280, 18, z0 - 18), 1 if z0 < 100 else 0, 0.0),
		])
	# the west wing roof
	_zone(Vector3(-130, 20, 40), 80.0, func(): return [
		_g("roofs", Vector3(-170, 20, 60), 0, PI * 0.5, [Vector2(-180, 60), Vector2(-90, 60)]),
		_g("roofs", Vector3(-100, 20, 20), 1, -PI * 0.5),
		_g("roofs", Vector3(-150, 20, 5), 0, 0.0, [Vector2(-160, 5), Vector2(-135, 5)]),
	])
	# the north gallery roof
	_zone(Vector3(-60, 20, -55), 90.0, func(): return [
		_g("roofs", Vector3(-90, 20, -40), 0, PI * 0.5, [Vector2(-100, -40), Vector2(-30, -40)]),
		_g("roofs", Vector3(-40, 20, -70), 1, 0.0, [Vector2(-40, -70), Vector2(20, -70)]),
		_g("roofs", Vector3(15, 20, -80), 2, PI),
	])
	# the kitchens and servants' hall
	_zone(Vector3(130, 0, 40), 80.0, func(): return [
		# the staff wing is rooms off corridors now: the beats keep to the corridors
		_g("hall", Vector3(110, 0, 52), 0, PI * 0.5, [Vector2(66, 52), Vector2(150, 52)]),
		_g("hall", Vector3(157, 0, 30), 1, 0.0),
		_g("hall", Vector3(157, 0, 70), 0, 0.0, [Vector2(157, -4), Vector2(157, 84)]),
		_g("hall", Vector3(86, 0, 42), 0, PI),
	])
	# the Hourglass Hall itself
	_zone(Vector3(0, 0, 40), 90.0, func(): return [
		_g("hall", Vector3(-12, 1.0, -9), 2, 0.0),
		_g("hall", Vector3(12, 1.0, -9), 2, 0.0),
		_g("hall", Vector3(-40, 0, 40), 0, PI * 0.5, [Vector2(-45, 10), Vector2(-45, 80)]),
		_g("hall", Vector3(40, 0, 40), 0, -PI * 0.5, [Vector2(45, 80), Vector2(45, 10)]),
		_g("hall", Vector3(0, 0, 90), 1, 0.0),
		_g("hall", Vector3(-20, 0, 60), 0, 0.0, [Vector2(-20, 60), Vector2(20, 60)]),
	])
	# the study wing
	_zone(Vector3(-140, 0, 40), 80.0, func():
		var l := [
			_g("hall", Vector3(-110, 0, 70), 0, PI * 0.5, [Vector2(-160, 70), Vector2(-80, 70)]),
			_g("hall", Vector3(-170, 0, 20), 1, 0.0, [Vector2(-170, 20), Vector2(-170, 65)]),
		]
		if not jobs.get("distract"):
			var sg = _g("hall", Vector3(-150, 0, 40), 2, -PI * 0.5)
			sg.set_meta("study_guard", true)
			l.append(sg)
		return l)
	# the cellars: east half, then west half
	_zone(Vector3(30, -16, 40), 70.0, func(): return [
		_g("cellars", Vector3(20, -16, 40), 0, 0.0, [Vector2(20, 0), Vector2(20, 85)]),
		_g("cellars", Vector3(45, -16, 30), 1, PI * 0.5, [Vector2(52, 30), Vector2(8, 30)]),
		_g("cellars", Vector3(40, -16, 60), 0, PI),
	])
	_zone(Vector3(-30, -16, 40), 45.0, func(): return [
		_g("cellars", Vector3(-20, -16, 20), 0, 0.0, [Vector2(-20, 0), Vector2(-20, 85)]),
		_g("cellars", Vector3(-45, -16, 50), 1, PI * 0.5, [Vector2(-52, 50), Vector2(-8, 50)]),
		_g("cellars", Vector3(-35, -16, 80), 2, 0.0),
	])


# ---------- jobs ----------

func _w(f: String, world: Vector3) -> Vector3:
	return world - ORIGIN[f]


func _make_spots() -> void:
	# the old roof, ball and cellar jobs are gone: the heist's teams make their own spots
	# (servants5.gd, bell5.gd)
	# chandeliers (the brawl)
	for d in [["ch_w", Vector3(-57, 0, 30)], ["ch_e", Vector3(57, 0, 30)], ["ch_s", Vector3(20, 0, 97)]]:
		var cid: String = d[0]
		_spot(cid, "hall", _w("hall", d[1]), "DROP CHANDELIER", "Let the chandelier rope go", "", 0.7, func(): return stage in ["assault", "duel"], func(): _do_chandelier(cid))
	# the escape
	_spot("dragon", "roofs", _w("roofs", Vector3(0, 40, -99)), "DRAGON!", "Jump onto Dragon", "", 0.5, func(): return stage == "run", _do_dragon)
	# last: spots that follow toys (anything at the same place wins over them)
	_spot("beacon", "cellars", Vector3.ZERO, "RAINBOW BEACON", "Little Bright: bring the stars back", "littlebright", 1.0, _beacon_ready, _do_beacon, Color(1.0, 0.7, 0.95))
	_follow_spots = ["beacon", "standoff"]


## Spots belong to an area, but on this map everything's one place: let any team use any spot
## near it (the prompt only looks at spots in cur_floor, so put each spot in every area's list).
func _prompt_tick(delta: float) -> void:
	for s in spots:
		s["floor"] = cur_floor
		# spots that follow a toy only count while they can be used
		if s["id"] in _follow_spots and not s["ready"].call():
			s["floor"] = "-"
			(s["label"] as Label3D).visible = false
	super._prompt_tick(delta)
	# on a map this big, only show markers that are fairly close
	var at: Vector3 = main.player.global_position
	for s in spots:
		if not s["finished"] and (s["pos"] - at).length() > 60.0:
			(s["label"] as Label3D).visible = false


func _pillars() -> int:
	var n := 0
	for id in PILLARS:
		if jobs.get(id):
			n += 1
	return n


func _do_perch() -> void:
	jobs["perch"] = true
	marked = true
	for e in _area_enemies("roofs"):
		e.set_marked(true)
	radio("HEDWIG", "Every guard on these roofs is marked. You'll see them through walls. Bell rope's by the tower, past the courtyard.", 5.0, true)
	radio("ELLEN", "There's a tapestry wall over the courtyard gap. Run along it.", 3.5)
	_refresh_objective()


func _do_bell() -> void:
	jobs["bell"] = true
	FX.burst(_spot_pos("bell") + Vector3(0, 2, 0), "dust", true)
	radio("EDITH", "Bell rope's cut. If anyone shouts tonight, nobody comes running.", 3.5, true)
	radio("RUDOLPH", "Cellar here. That's good news, ho ho.", 2.5)
	_refresh_objective()


func _do_skylight() -> void:
	jobs["skylight"] = true
	jobs["roofs_done"] = true
	radio("ELLEN", "Skylight's open. That's our way out when this goes up. Roof team in place.", 4.0, true)
	_refresh_objective()
	_check_assault()


func _do_chef() -> void:
	jobs["chef"] = true
	radio("HANEDA", "Out of the way. The real chef has arrived. Tonight's dessert is... sushi.", 4.0, true)
	radio("HEAD COOK", "Who are... oh. Oh, that's beautiful. Carry on.", 3.0)
	_refresh_objective()


func _do_footman() -> void:
	jobs["footman"] = true
	FX.puff(_toy("snowy").global_position + Vector3(0, 0.8, 0), Color(0.9, 0.95, 1.0), 30)
	radio("SNOWY", "...Footman.", 2.0, true)
	_refresh_objective()


func _do_lamps() -> void:
	jobs["lamps"] = true
	for l in cellar_lights:
		(l as OmniLight3D).light_energy *= 0.3
	for e in _area_enemies("cellars"):
		e.view_range *= 0.55
	radio("ROCKET", "Cellar lamps are out. Guards down there can barely see their own feet.", 3.5, true)
	radio("WILLIAM", "Thank you, Rocket. Now we can make some noise.", 3.0)
	_refresh_objective()


func _do_toast() -> void:
	jobs["toast"] = true
	radio("SHEEPY", "To King Grumbold! May his powder never run out!", 3.5, true)
	radio("KING GRUMBOLD", "Ha! Now THAT'S a merchant. Sit, sit. Nobody leaves until the sushi's gone.", 4.5)
	_refresh_objective()


func _do_distract() -> void:
	jobs["distract"] = true
	for e in _area_enemies("hall"):
		if e.has_meta("study_guard"):
			var tw := create_tween()
			tw.tween_property(e, "global_position", Vector3(-20, 0.1, 40), 6.0)
			tw.tween_callback(e.queue_free)
	radio("SNOWY", "The king wants his study guard. At once.", 3.0, true)
	radio("STUDY GUARD", "M-me? At once! Yes!", 2.5)
	_refresh_objective()


func _do_ledger() -> void:
	jobs["ledger"] = true
	jobs["ball_done"] = true
	radio("PADDINGTON", "Got the ledger. Oh dear. Every bank in the kingdom... and a tenth of the powder is missing from all of them.", 5.0, true)
	radio("ROCKET", "Missing? Who'd steal from the Tonkinese?", 3.0)
	radio("DRAGON", "Worry about that later. Ball team in place.", 3.0)
	_refresh_objective()
	_check_assault()


func _do_pillar(id: String) -> void:
	jobs[id] = true
	var at: Vector3 = PILLARS[id]
	var charge := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.8, 0.6, 0.5)
	charge.mesh = bm
	charge.material_override = _glow(Color(1.0, 0.35, 0.2), 2.0)
	floors["cellars"].add_child(charge)
	charge.global_position = at + Vector3(0, 1.2, 3.0)
	radio("RUDOLPH", ["One charge. Packed with love.", "Two! Hoo hoo.", "Three. The big fella's next.", "Four! That's every pillar. Now we just need a way out."][_pillars() - 1], 3.0, true)
	_refresh_objective()


func _do_wall(id: String) -> void:
	jobs[id] = true
	_smash(walls[id], main.player.global_position)
	if id == "wall_a":
		radio("CHOCKLES", "Knock knock! Hee hee.", 2.5, true)
	else:
		jobs["cellars_done"] = true
		radio("WILLIAM", "That's the kitchen stairs. The ball team has a way down, and we have a way up. Cellar team in place.", 5.0, true)
		_rekindle_all()
		_check_assault()
	_refresh_objective()


func _spot_pos(id: String) -> Vector3:
	for s in spots:
		if s["id"] == id:
			return s["pos"]
	return Vector3.ZERO


# ---------- disguises (after Hitman) ----------

func _inside_palace(p: Vector3) -> bool:
	return p.y > -3.0 and p.y < 6.0 and p.x > -200.0 and p.x < 200.0 and p.z > -20.0 and p.z < 100.0


func _in_kitchen(p: Vector3) -> bool:
	return p.y > -3.0 and p.y < 6.0 and p.x > 60.0 and p.x < 200.0 and p.z > -10.0 and p.z < 90.0


func _disguise_tick() -> void:
	pass  # the servants' cover meter (servants5.gd) does this now


# ---------- mark and pounce (after Splinter Cell: Conviction) ----------

func _pounce_targets() -> Array:
	var p = main.player
	var out: Array = []
	if p == null:
		return out
	var space := get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e.is_alive() and e.unaware and e.is_visible_in_tree()):
			continue
		if (e.global_position - p.global_position).length() > 16.0 or absf(e.global_position.y - p.global_position.y) > 1.5:
			continue
		# only guards you can see and reach: never through a wall, a roof or a floor
		var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 0.8, 0), e.global_position + Vector3(0, 0.8, 0), 1)
		if not space.intersect_ray(q).is_empty():
			continue
		var q2 := PhysicsRayQueryParameters3D.create(e.global_position + Vector3(0, 0.6, 0), e.global_position + Vector3(0, -1.2, 0), 1)
		if space.intersect_ray(q2).is_empty():
			continue  # nothing to land on next to him
		out.append(e)
	out.sort_custom(func(a, b): return (a.global_position - p.global_position).length() < (b.global_position - p.global_position).length())
	return out.slice(0, marks)


## The HUD's POUNCE button (F on a keyboard) shows only while this is true.
func pounce_ready() -> bool:
	if stage == "infiltrate" and bell.shadow_ready():
		return true
	return stage == "infiltrate" and marks > 0 and not _pounce_targets().is_empty()


func pounce_label() -> String:
	return "SHADOW" if stage == "infiltrate" and bell.shadow_ready() else "POUNCE"


func do_pounce() -> void:
	if bell.shadow_ready():
		bell.shadow_step()
		return
	var p = main.player
	var ts := _pounce_targets()
	if ts.is_empty() or pouncing:
		return
	pouncing = true
	marks -= ts.size()
	for e in ts:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		var from: Vector3 = p.global_position
		var to: Vector3 = e.global_position + Vector3(from.x - e.global_position.x, 0, from.z - e.global_position.z).normalized() * 0.9
		to.y = e.global_position.y + 0.1
		MFX.bolt(from + Vector3(0, 0.8, 0), to + Vector3(0, 0.8, 0), Color(1.0, 0.5, 0.45))
		p.global_position = to
		e.unaware = false  # so the blow doesn't count as being seen
		e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		FX.number(e.global_position + Vector3(0, 1.6, 0), "POUNCE!", Color(1.0, 0.5, 0.45), true)
		await get_tree().create_timer(0.3).timeout
	marks = maxi(marks, 0)
	pouncing = false


# ---------- squadmates keep up over the roofs ----------

func _follow_tick(delta: float) -> void:
	follow_cd -= delta
	if follow_cd > 0.0:
		return
	follow_cd = 0.5
	var p = main.player
	if p == null or brawl:
		return
	# anyone more than 14 m from their leader (stuck behind a wall, fallen off a roof, a floor
	# away) is brought back. The leader is the toy you're playing, except the cams team's, which
	# is Rocket at the screens: he never moves, the others come to him.
	var lead = p
	var cams_team: bool = stage == "infiltrate" and team_i >= 0 and teams[team_i]["def"]["id"] == "cams"
	if cams_team:
		var r = cams.rocket()
		if r != null and not r.is_down():
			lead = r
	var k := 0
	for t in main.toys:
		if t == p or t == lead or t.is_down():
			continue
		if cams_team and t.kit_id == "rocket":
			continue  # never pulled off the screens
		k += 1
		var d: Vector3 = t.global_position - lead.global_position
		if d.length() > 14.0 or absf(d.y) > 3.0:
			var back := Vector3(sin(lead.face_yaw), 0, cos(lead.face_yaw))
			var side := Vector3(back.z, 0, -back.x)
			if t.get_parent() != lead.get_parent():
				t.reparent(lead.get_parent())
			t.global_position = lead.global_position + back * 1.6 + side * (k - 2) * 1.0 + Vector3(0, 0.3, 0)
			t.velocity = Vector3.ZERO
			FX.puff(t.global_position + Vector3(0, 0.6, 0), Color(0.85, 0.85, 0.95), 6)


# ---------- where you're going (the minimap's route) ----------

func minimap_goal() -> Variant:
	return _goal()


func _goal() -> Variant:
	if heist.owns(stage):
		return heist.goal()
	if stage == "run":
		return _spot_pos("dragon")
	if team_i < 0 or stage != "infiltrate":
		return null
	match teams[team_i]["def"]["id"]:
		"cams":
			return cams.goal()
		"servants":
			return servants.goal()
		"bell":
			return bell.goal()
		"killers":
			return killers.goal()
	return null


# ---------- the Powder Ball ----------

func _start_assault() -> void:
	stage = "standoff"
	await get_tree().create_timer(1.0).timeout
	radio("DRAGON", "All three teams in place. Now we make some noise.", 3.0, true)
	await get_tree().create_timer(1.5).timeout
	radio("KING GRUMBOLD", "My LEDGER! Someone has been in my study! GUARDS! Seal the hall!", 4.0, true)
	await _fade(true)
	for f in floors:
		for e in _area_enemies(f):
			e.queue_free()
	for z in zones:
		z["cleared"] = true
	_rekindle_all()
	for mi in life.hall_folk:
		mi.hide()  # the guests have fled
		_hidden_out.erase(mi)  # and stay gone when someone comes up from the cellars
	var k := 0
	for t in everyone:
		t.reparent(floors["hall"])
		if t.is_down():
			t.revive(0.8)
		t.global_position = Vector3((k % 7) * 1.8 - 5.4, 0.2, 62.0 + (k / 7) * 1.8)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = null
		k += 1
	team_i = -1
	_show_floor("hall")
	main.toys = everyone
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(0)  # Sheepy
	main.camera_rig.yaw = 0.0
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	# the king's guard captain steps out for a standoff
	var cap = _named(_soldier("hall", 2, Vector3(0, 0, 54), "melee", GREEN), "GUARD CAPTAIN")
	cap.face_yaw = 0.0
	for i in 4:
		_soldier("hall", 0, Vector3(-6 + i * 4, 0, 48), "melee", GREEN)
	standoff = {"cap": cap, "t": randf_range(2.0, 3.5), "now": false, "held": false, "done": false}
	_spot("standoff", "hall", Vector3.ZERO, "STANDOFF", "Hold... let go when he moves!", "sheepy", 999.0, func(): return stage == "standoff", func(): pass, Color(1.0, 0.9, 0.5))
	_objective(team_status(0))
	await _fade(false)
	main.hud.show_banner("STANDOFF", "Hold HOLD... and let go the moment he moves", 3.0)
	radio("SHEEPY", "Just you and me, captain. Everyone else, stay back.", 3.0)


## Standoff: hold the button, let go when the captain moves. Win and three guards fall in a row.
func _standoff_tick(delta: float) -> void:
	if standoff.get("done", true):
		return
	_move_spot("standoff", main.player.global_position)
	var held: bool = main.hud.use_held or Input.is_action_pressed("finisher")
	if held:
		standoff["held"] = true
	if not standoff["held"]:
		return
	standoff["t"] -= delta
	if standoff["t"] <= 0.0 and not standoff["now"]:
		standoff["now"] = true
		standoff["window"] = 0.6
		main.hud.flash(Color(1.0, 0.9, 0.4))
		main.hud.show_banner("NOW!", "", 0.6)
	if standoff["now"]:
		standoff["window"] -= delta
	if not held:
		_end_standoff(standoff["now"] and standoff["window"] > 0.0)
	elif standoff["now"] and standoff["window"] <= 0.0:
		_end_standoff(false)


func _end_standoff(won: bool) -> void:
	standoff["done"] = true
	standoff_won = won
	for s in spots:
		if s["id"] == "standoff":
			s["finished"] = true
			(s["label"] as Label3D).visible = false
	var p = main.player
	if won:
		main.hud.show_banner("STANDOFF WON", "", 1.5)
		var foes := _area_enemies("hall")
		foes.sort_custom(func(a, b): return (a.global_position - p.global_position).length() < (b.global_position - p.global_position).length())
		for e in foes.slice(0, 3):
			MFX.bolt(p.global_position + Vector3(0, 0.9, 0), e.global_position + Vector3(0, 0.9, 0), Color(1.0, 0.95, 0.6))
			p.global_position = e.global_position + Vector3(0.8, 0, 0)
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
			FX.hitstop(0.12)
			await get_tree().create_timer(0.25).timeout
		radio("SHEEPY", "...Too slow, captain.", 2.5, true)
	else:
		main.hud.show_banner("TOO EARLY!", "Fight!", 1.5)
		radio("GUARD CAPTAIN", "Ha! Flinched! At them!", 2.5, true)
	stage = "assault"
	wave = 1
	_wave(1)
	radio("DRAGON", "Hold the hall! The ropes on the walls drop the chandeliers. Red ring means MOVE.", 4.5)


func _wave(w: int) -> void:
	main.hud.show_banner("WAVE %d" % w, "The king's guard", 2.0)
	var doors := [Vector3(0, 0, 96), Vector3(-56, 0, 40), Vector3(56, 0, 40)]
	var n := 10 + w * 3
	for i in n:
		var d: Vector3 = doors[i % 3]
		var kind := "melee"
		if i % 5 == 4:
			kind = "ranged"
		elif i % 7 == 3:
			kind = "shield"
		_soldier("hall", 1 if i % 6 == 5 else 0, d + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), kind, GREEN)
	if w == 2:
		_named(_soldier("hall", 2, Vector3(0, 0, 94), "melee", GREEN), "LORD CHAMBERLAIN")
		radio("LORD CHAMBERLAIN", "This is a BALL! There is a dress code! Remove these animals!", 4.0, true)


func _assault_tick(_delta: float) -> void:
	_gold_tick()
	if gold_down:
		if _area_enemies("hall").is_empty() and stage == "assault":
			_detonate()
		return
	wave_cd -= _delta
	if _area_enemies("hall").size() <= 2 and wave_cd <= 0.0:
		wave_cd = 3.0
		if wave < 3:
			wave += 1
			if wave == 3:
				_goldhorn()
			else:
				_wave(wave)
		elif gold != null and _area_enemies("hall").size() <= 1:
			for i in 5:
				_soldier("hall", 0, Vector3(randf_range(-30, 30), 0, 96), "melee", GREEN)


func _do_chandelier(id: String) -> void:
	var c: Node3D = chandeliers[id]
	var at := Vector3(c.global_position.x, 0.05, c.global_position.z)
	var tw := create_tween()
	tw.tween_property(c, "global_position:y", 0.8, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	FX.shake(0.8)
	FX.burst(at + Vector3(0, 0.5, 0), "fire", true)
	FX.burst(at + Vector3(1, 0.8, -1), "dust", true)
	SFX.at("el_dust", at, 2.0)
	for e in _area_enemies("hall"):
		var d: Vector3 = e.global_position - at
		d.y = 0.0
		if d.length() < 7.0:
			e.take_hit(90.0 if e != gold else 30.0, 60.0, d.normalized() * 8.0 + Vector3(0, 5, 0), true)
	radio(["CHOCKLES", "RUDOLPH", "ELLEN"][randi() % 3], ["Timber!", "Ho ho! Mind your heads!", "That was a very expensive chandelier."][randi() % 3], 2.5)


# ---------- Champion Goldhorn: posture (after Sekiro) ----------

func _goldhorn() -> void:
	gold = _named(_soldier("hall", 3, Vector3(0, 0, 30), "melee", GREEN), "CHAMPION GOLDHORN", Color(1.0, 0.85, 0.45))
	gold.max_hp *= 4.0
	gold.hp = gold.max_hp
	gold.stagger_max = 360.0  # his posture: parries fill it fast, ordinary hits slowly
	gold.hp_floor = gold.hp  # nothing gets through until his posture breaks
	gold.finish_bite = 1.0  # a finisher on a broken posture takes a whole phase: four breaks win
	gold.died.connect(func(_e): _gold_beaten())
	gold.set_meta("boss_ring", 6.0)  # the squad keeps back: this is your duel
	gold.add_to_group("boss_ring")
	for i in 6:
		_soldier("hall", 1, Vector3(-10 + i * 4, 0, 26), "shield" if i % 3 == 0 else "melee", GREEN)
	main.hud.show_banner("CHAMPION GOLDHORN", "Break his posture: PARRY and hit heavy", 3.0)
	radio("GOLDHORN", "Champion Varn Goldhorn, the king's own sword. Forty years, never once knocked down.", 4.5, true)
	radio("ELLEN", "Hitting him does nothing while he's standing tall. Parry him, hit him heavy, break his posture, THEN finish him. Four times.", 5.0)


func _posture() -> float:
	if gold == null or not is_instance_valid(gold):
		return 0.0
	return clampf(gold.stagger / gold.stagger_max, 0.0, 1.0)


func _gold_tick() -> void:
	if gold == null or gold_down or not is_instance_valid(gold):
		return
	# broken, or mid-finisher (the finishing blow lands a moment after he leaves STAGGERED)
	if gold.is_staggered() or gold.state == gold.S.FINISHED:
		if not gold_open:
			gold_open = true
			gold.hp_floor = gold.max_hp * (3 - mini(gold_phase, 3)) / 4.0
			main.hud.show_banner("POSTURE BROKEN!", "Finish him NOW", 1.6)
			if fight_test:
				print("FIGHT posture broken phase=%d at %.0fs" % [gold_phase, assault_t])
	elif gold_open:
		gold_open = false
		if gold.hp <= gold.hp_floor + 0.5:
			gold_phase += 1
			radio("GOLDHORN", ["A scratch!", "You... are better than you look.", "I will NOT fall in front of my king!"][mini(gold_phase - 1, 2)], 3.0, true)
		gold.hp_floor = gold.hp if gold_phase < 4 else 0.0
	_objective(team_status(0))


func _gold_beaten() -> void:
	gold_down = true
	radio("GOLDHORN", "Forty years... Your Majesty... run...", 3.5, true)
	main.hud.show_banner("GOLDHORN FALLS", "Clear the hall", 2.5)
	_refresh_objective()


# ---------- the detonation and the collapse run ----------

func _detonate() -> void:
	stage = "fall"
	radio("KING GRUMBOLD", "Into the vault! Nobody touches me in the vault!", 3.5, true)
	var tw := create_tween()
	tw.tween_property(king, "global_position", hourglass.global_position + Vector3(0, 0.3, 0), 3.0)
	tw.tween_property(hourglass, "position:y", hourglass.position.y - 6.0, 2.5)
	await tw.finished
	radio("RUDOLPH", "He's gone down into the vault... which is right on top of my charges. Ho ho... oh dear. EVERYONE OUT, UP THROUGH THE SKYLIGHT!", 6.0, true)
	await get_tree().create_timer(4.0).timeout
	_escape()


## Everyone up onto the hall roof, and the collapse run to the bell tower.
func _escape() -> void:
	await _fade(true)
	main.toys = everyone
	var k := 0
	for t in everyone:
		t.reparent(floors["roofs"])
		t.process_mode = Node.PROCESS_MODE_INHERIT
		if t.is_down():
			t.revive(0.8)
		t.global_position = Vector3((k % 7) * 1.6 - 4.8, 30.4, 93.0 + (k / 7) * 1.4)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		k += 1
	main.camera_rig.yaw = 0.0
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	_show_floor("roofs")
	stage = "run"
	run_t = 0.0
	brawl = false
	_objective(team_status(0))
	await _fade(false)
	FX.shake(1.0)
	FX.big_moment(Color(1.0, 0.6, 0.3))
	main.hud.show_banner("RUN!", "Over the roofs to the bell tower. Dragon's waiting.", 3.5)
	radio("DRAGON", "I'm at the bell tower! Round the dome, down onto the gallery, up the tower. GO!", 4.5, true)
	_objective(team_status(0))


func _run_tick(_delta: float) -> void:
	var timeline := [[2.0, "blast_1"], [5.0, "dome"], [20.0, "roof_s"], [40.0, "roof_ew"], [55.0, "roof_n"]]
	for step in timeline:
		if run_t >= step[0] and not jobs.get("run_" + step[1], false):
			jobs["run_" + step[1]] = true
			_collapse(step[1])
	# fell into the hall or off the roofs: Dragon swoops and drops you on the gallery
	var p = main.player
	if p.global_position.y < 12.0 and p.global_position.z > -21.0:
		fall_catch += 1
		radio("DRAGON", "Got you! Don't make me do that again.", 2.5, true)
		for t in main.toys:
			t.global_position = Vector3(-30 + randf_range(-2, 2), 20.4, -30 + randf_range(-2, 2))
			t.velocity = Vector3.ZERO
		main.camera_rig.global_position = p.global_position + Vector3(0, 1, 0)


func _collapse(id: String) -> void:
	if id == "blast_1":
		for k in 6:
			FX.burst(Vector3(randf_range(-50, 50), 4, randf_range(0, 90)), "fire", true)
		FX.shake(0.9)
		SFX.at("el_fire", Vector3(0, 30, 50), 4.0)
		return
	if not pieces.has(id):
		return
	var pc: Dictionary = pieces[id]
	if pc["down"]:
		return
	pc["down"] = true
	var n: Node3D = pc["node"]
	var at: Vector3 = n.global_position
	FX.shake(1.0)
	SFX.at("el_dust", at, 4.0, 0.05, true)
	for k in 6:
		FX.burst(at + Vector3(randf_range(-20, 20), randf_range(0, 10), randf_range(-20, 20)), "dust" if k % 2 else "fire", k == 0)
	for b in n.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "position:y", n.position.y - pc["drop"], 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "rotation:z", randf_range(-0.12, 0.12), 3.0)
	if id == "dome":
		radio("ELLEN", "The dome's going! Don't look back, just run!", 3.0, true)


func _do_dragon() -> void:
	stage = "done"
	await _fade(true)
	for t in everyone:
		t.global_position = Vector3(randf_range(-4, 4), 40.4, -99 + randf_range(-3, 3))
		t.velocity = Vector3.ZERO
		t.face_yaw = PI
	for id in pieces:
		_collapse(id)
	main.camera_rig.yaw = PI  # look back south over the palace
	await _fade(false)
	FX.big_moment(Color(1.0, 0.7, 0.3))
	FX.shake(1.2)
	for k in 10:
		FX.burst(Vector3(randf_range(-60, 60), randf_range(5, 30), randf_range(-10, 100)), "fire", true)
	SFX.play("victory")
	radio("DRAGON", "Hold on to my scales, everyone. Look back. Just once.", 4.0, true)
	await get_tree().create_timer(4.5).timeout
	# the king's crown, blown clear, rolls to a stop on the tower top
	var crown := Node3D.new()
	crown.set_meta("keep", true)
	floors["roofs"].add_child(crown)
	var band := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.3
	cm.height = 0.3
	band.mesh = cm
	band.material_override = _mat(GOLD, 0.25, 0.9)
	crown.add_child(band)
	for i in 5:
		var pt := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.14, 0.22, 0.05)
		pt.mesh = pm
		pt.material_override = band.material_override
		crown.add_child(pt)
		pt.position = Vector3(cos(i * TAU / 5) * 0.32, 0.25, sin(i * TAU / 5) * 0.32)
		pt.rotation.y = -i * TAU / 5 + PI * 0.5
	crown.global_position = Vector3(6, 41.0, -92)
	crown.rotation.z = PI * 0.5
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(crown, "global_position", Vector3(1.5, 40.6, -96), 2.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(crown, "rotation:x", -TAU * 2.0, 2.5).set_ease(Tween.EASE_OUT)
	radio("PADDINGTON", "...Is that his crown?", 2.5)
	radio("WILLIAM", "King Grumbold is gone. The Tonkinese will be fighting over that crown for years.", 4.5)
	radio("EDITH", "And somebody has been taking a tenth of every bank's powder. That ledger was very interesting.", 4.5)
	radio("DRAGON", "Home, SOFOSTAP. Everyone's here. Everyone.", 3.5)
	FX.unlock("chapter5")
	main.hud.show_banner("THE POWDER BALL", "Chapter 5 complete", 7.0)
	_objective("Chapter 5 complete")


# ---------- building the palace ----------

func _build_env() -> void:
	env = Environment.new()  # the sky, fog, glow and grade are set by grade5.gd, zone by zone
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# a big moon over the sea, behind the palace
	sun = DirectionalLight3D.new()
	sun.light_color = Color(0.7, 0.8, 1.0)
	sun.light_energy = 0.6
	sun.shadow_enabled = not main.lite
	sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS  # 4 splits drew every shadow caster 4 times
	add_child(sun)
	sun.look_at_from_position(Vector3(-60, 120, -200), Vector3.ZERO)
	grade = GradeScript.new()
	add_child(grade)
	grade.setup(self, env, sun)
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 30.0
	mm.height = 60.0
	moon.mesh = mm
	moon.material_override = _glow(Color(0.95, 0.95, 0.85), 2.5)
	moon.set_meta("keep", true)
	add_child(moon)
	moon.global_position = Vector3(-200, 260, -700)


## World-position box in area f.
func _bx(f: String, size: Vector3, center: Vector3, mat: Material, solid := true) -> Node3D:
	return _box(f, size, center - ORIGIN[f], mat, solid)


func _cy(f: String, r: float, h: float, center: Vector3, mat: Material, sides := 16, solid := true) -> Node3D:
	return _cyl(f, r, r, h, center - ORIGIN[f], mat, sides, solid)


func _wall_seg(f: String, along_x: bool, fixed: float, a: float, b: float, ya: float, yb: float, mat: Material, t := 2.0) -> void:
	if b - a < 0.05 or yb - ya < 0.05:
		return
	if along_x:
		_bx(f, Vector3(b - a, yb - ya, t), Vector3((a + b) * 0.5, (ya + yb) * 0.5, fixed), mat)
	else:
		_bx(f, Vector3(t, yb - ya, b - a), Vector3(fixed, (ya + yb) * 0.5, (a + b) * 0.5), mat)


## A building: four walls with door gaps and a flat walkable roof at y0 + h. Doors are
## {side: "s"|"n"|"e"|"w", at: centre along the wall, w: width, h: height}. Glowing windows
## run round the outside.
func _building(f: String, x0: float, x1: float, z0: float, z1: float, h: float, wall: Material, doors := [], y0 := 0.0, roofed := true, windows := true, glass := false) -> void:
	var T := 2.0
	for side in ["s", "n", "e", "w"]:
		var along_x: bool = side in ["s", "n"]
		var a0: float = x0 if along_x else z0
		var a1: float = x1 if along_x else z1
		var fixed: float = {"s": z1 - T * 0.5, "n": z0 + T * 0.5, "e": x1 - T * 0.5, "w": x0 + T * 0.5}[side]
		var cuts: Array = []
		for d in doors:
			if d["side"] == side:
				cuts.append([d["at"] - d["w"] * 0.5, d["at"] + d["w"] * 0.5, d.get("h", 6.0)])
		cuts.sort_custom(func(a, b): return a[0] < b[0])
		cuts.append([a1, a1, h])
		var cur := a0
		for c in cuts:
			_wall_seg(f, along_x, fixed, cur, c[0], y0, y0 + h, wall)
			if c[1] > c[0] and c[2] < h:
				_wall_seg(f, along_x, fixed, c[0], c[1], y0 + c[2], y0 + h, wall)
			cur = maxf(cur, c[1])
		if windows and y0 >= 0.0:
			_facade(f, side, along_x, fixed, a0, a1, y0, h, cuts, roofed or not glass)
	if roofed and not cutaway and glass:
		life.glass_roof(f, x0, x1, z0, z1, y0 + h)  # a skylight: see the life below as you run over it
	elif roofed and not cutaway:
		_bx(f, Vector3(x1 - x0, 0.8, z1 - z0), Vector3((x0 + x1) * 0.5, y0 + h - 0.4, (z0 + z1) * 0.5), _mat(Color(0.32, 0.3, 0.34)))
	if roofed and not cutaway:
		# a cornice so the roof edge reads from far away
		_bx(f, Vector3(x1 - x0 + 1.2, 0.6, z1 - z0 + 1.2), Vector3((x0 + x1) * 0.5, y0 + h - 1.1, (z0 + z1) * 0.5), _mat(Color(0.75, 0.62, 0.35), 0.5, 0.4), false)


## A round guard tower's crown: a granite plinth, lit slit windows up the shaft, a glass watch
## cab under a flat steel roof, an antenna with a red light, a floodlight and a camera.
func _tower_top(f: String, top: Vector3, r: float, mat: Material) -> void:
	var base := Vector3(top.x, 0.0, top.z)
	life.bit_cell = "fill"
	_cyl(f, r, r + 0.6, 1.6, base + Vector3(0, 0.8, 0) - ORIGIN[f], _arch("granite", Color(0.4, 0.4, 0.42), 0.5), 14, false)
	# bands of lit slit windows up the shaft
	for k in 6:
		var a := TAU * k / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		for y in [8.0, 16.0]:
			life.bit(f, "box", Vector3(top.x, y, top.z) + out * (r + 0.02), Color(0.6, 0.85, 1.0), Vector3(0.6, 2.4, 0.08), a, 0.5)
	# a glass watch cab on a slab, a flat steel roof, an antenna, a floodlight and a camera
	_cyl(f, r + 0.8, r + 0.8, 0.5, top + Vector3(0, 0.25, 0) - ORIGIN[f], mat, 16, false)
	var cab := StandardMaterial3D.new()
	cab.albedo_color = Color(0.3, 0.5, 0.58)
	cab.metallic = 0.5
	cab.roughness = 0.12
	cab.emission_enabled = true
	cab.emission = Color(0.12, 0.3, 0.36)
	_cyl(f, r - 0.4, r - 0.4, 2.6, top + Vector3(0, 1.8, 0) - ORIGIN[f], cab, 16, false)
	_cyl(f, r + 0.4, r + 0.4, 0.35, top + Vector3(0, 3.25, 0) - ORIGIN[f], _arch("metal", Color(0.55, 0.57, 0.6), 0.4), 16, false)
	life.bit(f, "cyl", top + Vector3(r * 0.4, 6.0, 0), Color(0.75, 0.76, 0.78), Vector3(0.12, 5.0, 0.12))
	life.bit(f, "ball", top + Vector3(r * 0.4, 8.6, 0), Color(1.0, 0.1, 0.08), Vector3(0.3, 0.3, 0.3), 0.0, 3.0)
	var inward := Vector3(-top.x, 0, -top.z).normalized() if Vector2(top.x, top.z).length() > 1.0 else Vector3(0, 0, -1)
	life.bit(f, "box", top + Vector3(0, 3.7, 0) + inward * (r - 0.6), Color(1.0, 0.98, 0.9), Vector3(1.0, 0.45, 0.7), atan2(inward.x, inward.z), 3.0)
	life.bit(f, "box", top + Vector3(0, -0.6, 0) + inward * (r + 0.3), Color(0.9, 0.91, 0.93), Vector3(0.3, 0.28, 0.6), atan2(inward.x, inward.z))
	life.bit_cell = ""


## The palace's own surfaces (Medieval Village MegaKit textures, greyscale so `col` tints them,
## with bump maps), laid on in world space like Perf.surface.
var _arch_mats := {}

func _arch(kind: String, col: Color, rough := 0.9, real := true) -> Material:
	# the palace is present-day (see design/chapter5-rework.md): cut limestone cladding, not
	# brick; dark granite, not rubble; metal roofing, not clay tiles
	kind = {"stone": "ashlar", "rubble": "granite", "tiles": "metal"}.get(kind, kind)
	var key := "%s|%s|%.2f|%s" % [kind, col.to_html(), rough, real]
	if _arch_mats.has(key):
		return _arch_mats[key]
	if real and Perf.pbr and kind in ["plaster", "ashlar"]:
		# real plaster and cut stone (tools/make_pbr.py); granite, metal and glass stay ours
		_arch_mats[key] = Perf.real(kind, col, rough)
		return _arch_mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.albedo_texture = load("res://assets/arch/%s.png" % kind)
	if not main.lite:  # bump maps are a second texture read on every wall pixel: not on phones
		m.normal_enabled = true
		m.normal_texture = load("res://assets/arch/%s_n.png" % kind)
		m.normal_scale = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / {"plaster": 4.0, "stone": 3.2, "tiles": 3.0, "rubble": 2.6, "ashlar": 3.2, "granite": 2.4, "metal": 3.0, "glass": 6.0}.get(kind, 3.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if main.lite else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_arch_mats[key] = m
	return m


## Dress one outside wall of a building like a palace: a rough stone base, stone pilasters
## between the window bays (wide quoins at the corners), a ledge under each row of windows,
## a frieze and cornice, real windows (some shuttered, a few with balconies), stone door
## frames, and a balustrade with urns round the roof. All of it is scenery: nothing here is
## solid, so every climb, run and jump plays as before. Models are batched by PalaceLife.
func _facade(f: String, side: String, along_x: bool, fixed: float, a0: float, a1: float, y0: float, h: float, cuts: Array, parapet: bool) -> void:
	var before: int = floors[f].get_child_count()
	_facade_dress(f, side, along_x, fixed, a0, a1, y0, h, cuts, parapet)
	for i in range(before, floors[f].get_child_count()):
		floors[f].get_child(i).set_meta("facade", true)  # trim only: cleared off any stair later


func _facade_dress(f: String, side: String, along_x: bool, fixed: float, a0: float, a1: float, y0: float, h: float, cuts: Array, parapet: bool) -> void:
	var sgn := 1.0 if side in ["s", "e"] else -1.0
	var face := fixed + sgn * 1.0
	var yaw: float = {"s": 0.0, "n": PI, "e": PI * 0.5, "w": -PI * 0.5}[side]
	var at := func(a: float, y: float, d: float) -> Vector3:
		return Vector3(a, y, face + sgn * d) if along_x else Vector3(face + sgn * d, y, a)
	var sz := func(l: float, hh: float, d: float) -> Vector3:
		return Vector3(l, hh, d) if along_x else Vector3(d, hh, l)
	var doors: Array = cuts.filter(func(c): return c[1] > c[0])
	var in_door := func(a: float, y: float, pad: float) -> bool:
		for c in doors:
			if a > c[0] - pad and a < c[1] + pad and y < y0 + c[2] + 1.0:
				return true
		return false
	var spans := func(y: float, pad: float) -> Array:  # the runs of wall at height y between doors
		var out: Array = []
		var cur := a0 - 0.4
		for c in doors:
			if y < y0 + c[2] + 1.0:
				out.append([cur, c[0] - pad])
				cur = c[1] + pad
		out.append([cur, a1 + 0.4])
		return out.filter(func(r): return r[1] - r[0] > 0.3)
	var rubble := _arch("rubble", Color(0.6, 0.57, 0.54))
	var stone := _arch("stone", Color(0.93, 0.89, 0.8), 0.85)
	var trim := _arch("plaster", Color(0.97, 0.94, 0.86), 0.8)
	# the base, the ledges under each window row, the frieze and cornice
	for r in spans.call(y0 + 0.5, 0.0):
		_bx(f, sz.call(r[1] - r[0], 1.4, 0.5), at.call((r[0] + r[1]) * 0.5, y0 + 0.7, 0.25), rubble, false)
	var ws := 2.1  # window scale: the kit's windows are house-sized, these are a palace's
	var rows: Array = []  # window centres, a floor every 6 m
	var yr := y0 + 3.8
	while yr < y0 + h - 4.2:
		rows.append(yr)
		yr += 6.0
	for yw in rows:
		var yl: float = yw - 0.86 * ws - 0.15
		for r in spans.call(yl, 0.3):
			_bx(f, sz.call(r[1] - r[0], 0.3, 0.3), at.call((r[0] + r[1]) * 0.5, yl, 0.15), stone, false)
	_bx(f, sz.call(a1 - a0 + 0.8, 0.9, 0.18), at.call((a0 + a1) * 0.5, y0 + h - 2.3, 0.09), trim, false)
	_bx(f, sz.call(a1 - a0 + 1.6, 0.45, 0.85), at.call((a0 + a1) * 0.5, y0 + h - 1.6, 0.42), stone, false)
	# pilasters on the bay lines, quoins at the corners
	var n := int((a1 - a0) / 9.0)
	for i in n + 1:
		var a := a0 + i * 9.0 if i < n else a1
		var corner := i == 0 or i == n
		var w := 1.8 if corner else 1.0
		a += (w * 0.5 if i == 0 else (-w * 0.5 if i == n else 0.0))
		if in_door.call(a, y0 + 1.0, w * 0.5):
			continue
		_bx(f, sz.call(w, h - 3.6, 0.32), at.call(a, y0 + 1.4 + (h - 3.6) * 0.5 - 0.1, 0.16), stone, false)
		_bx(f, sz.call(w + 0.4, 0.5, 0.5), at.call(a, y0 + h - 2.95, 0.25), stone, false)
	# windows: tall panes in slim bronze frames with a transom, warm light in most; a glass
	# balcony on some first-floor bays
	var walls_rng := RandomNumberGenerator.new()
	walls_rng.seed = hash([f, side, a0, fixed])
	life.bit_cell = "facade"
	var frame_col := Color(0.22, 0.2, 0.18)
	for i in n:
		var a := a0 + 4.5 + i * 9.0
		for row in rows.size():
			var y: float = rows[row]
			if in_door.call(a, y - 1.0 * ws, 1.6):
				continue
			var lit := (i * 7 + row * 3) % 5 != 0
			var glass_col := Color(1.0, 0.86, 0.62) if lit else Color(0.12, 0.16, 0.22)
			var wide := (i + row) % 3 == 0
			var w: float = 3.4 if wide else 2.2
			life.bit(f, "box", at.call(a, y, 0.06), frame_col, sz.call(w + 0.3, 3.9, 0.12))
			life.bit(f, "box", at.call(a, y, 0.13), glass_col, sz.call(w, 3.6, 0.04), 0.0, 0.5 if lit else 0.0)
			life.bit(f, "box", at.call(a, y + 0.9, 0.16), frame_col, sz.call(w, 0.1, 0.06))  # the transom
			if wide:
				life.bit(f, "box", at.call(a, y - 0.45, 0.16), frame_col, sz.call(0.1, 2.7, 0.06))
			_bx(f, sz.call(w + 0.8, 0.22, 0.45), at.call(a, y - 1.95, 0.2), stone, false)  # the sill
			if row == 1 and i % 3 == 1:  # a balcony: a slab and a glass balustrade on a steel rail
				var yb := y - 2.0
				_bx(f, sz.call(4.0, 0.25, 1.8), at.call(a, yb, 0.9), stone, false)
				life.bit(f, "box", at.call(a, yb + 0.6, 1.75), Color(0.55, 0.7, 0.75), sz.call(3.9, 0.95, 0.04))
				life.bit(f, "box", at.call(a, yb + 1.1, 1.75), Color(0.75, 0.76, 0.78), sz.call(4.0, 0.06, 0.08))
	# rectangular granite portals round every doorway, with a lit strip over each
	var granite := _arch("granite", Color(0.4, 0.4, 0.42), 0.5)
	for c in doors:
		var dw: float = c[1] - c[0]
		var dh: float = c[2]
		if dh >= h - 1.0:
			continue
		var mid: float = (c[0] + c[1]) * 0.5
		for e in [c[0] - 0.35, c[1] + 0.35]:
			_bx(f, sz.call(0.7, dh, 0.5), at.call(e, y0 + dh * 0.5, 0.25), granite, false)
		_bx(f, sz.call(dw + 1.4, 0.8, 0.5), at.call(mid, y0 + dh + 0.4, 0.25), granite, false)
		life.bit(f, "box", at.call(mid, y0 + dh + 0.4, 0.52), Color(1.0, 0.92, 0.75), sz.call(dw * 0.7, 0.12, 0.04), 0.0, 1.2)
	# (no balustrade round the roofs: the roof team runs and jumps over every edge, and a rail
	# that looks solid but isn't reads as walking through a wall)
	life.bit_cell = ""


## A climbing staircase of crates against a wall (vault from each to the next). face: a point on
## the wall's face at ground level, out: away from the wall, along: the way the steps climb,
## from y0 to the top y1 (the last vault is onto the wall top itself).
func _steps(f: String, face: Vector3, out: Vector3, along: Vector3, y0: float, y1: float, ground := 0.0) -> void:
	var rise := y1 - y0
	var n := int(ceil(rise / 2.0)) - 1
	var crate := Perf.surface("planks", Color(0.55, 0.4, 0.25), 0.85)
	for i in n:
		var top: float = y0 + rise * (i + 1) / float(n + 1)
		var c: Vector3 = face + out * 0.8 + along * 1.7 * i
		_bx(f, Vector3(1.6, top - ground, 1.6), Vector3(c.x, (top + ground) * 0.5, c.z), crate)


## A smooth stair you just run up (no climbing): an invisible 33-degree slope under wooden
## steps. Starts at `start` (its y is the bottom), runs along `along`, rises `rise`. The steps
## are filled down to `ground`. Returns the top end.
func _ramp(f: String, start: Vector3, along: Vector3, rise: float, ground := 0.0, width := 2.4) -> Vector3:
	var run := absf(rise) * 1.54
	var top := start + along * run + Vector3(0, rise, 0)
	var fwd := (top - start).normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var nrm := side.cross(fwd)
	# the space the stair and whoever climbs it need: wall trim never pokes into it
	var clear := AABB(start, Vector3.ZERO).expand(top)
	clear.position.y = minf(ground, start.y)
	clear.end.y = top.y + 2.6
	ramp_clear.append(clear.grow(width * 0.5 + 0.4))
	var sb := StaticBody3D.new()
	floors[f].add_child(sb)
	var slope_b := Basis(side, nrm, side.cross(nrm))
	# the slope runs on 0.35 m into the floor below, but stops dead at the top: it used to run on
	# past the top too and stand ~0.2 m proud of the landing, a lip you dropped off every time
	var length := start.distance_to(top)
	sb.global_transform = Transform3D(slope_b, (start + top) * 0.5 - nrm * 0.25 - fwd * 0.175)
	sb.set_meta("ramp", [start, top])  # the minimap's routes go up and down floors by these
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 0.5, length + 0.35)
	col.shape = sh
	sb.add_child(col)
	var wood := Perf.surface("concrete", Color(0.64, 0.64, 0.62), 0.9)
	var n := maxi(int(run / 0.75), 2)
	# each tread's top sits on the slope at the tread's middle, so feet neither sink nor float
	var sink: float = absf(rise) / float(n) * 0.5 - 0.04
	for i in n:
		var y: float = start.y + rise * (i + 1) / float(n)
		var c: Vector3 = start + along * run * (i + 0.5) / float(n)
		_bx(f, Vector3(width, y - ground, run / n) if absf(along.x) < 0.5 else Vector3(run / n, y - ground, width), Vector3(c.x, (y + ground) * 0.5 - sink, c.z), wood, false)
	# the steps are filled down to `ground`, so the space under the slope is solid too (you
	# could walk in under a stair before)
	var k := 0
	while k * 1.5 < run:
		var y_lo: float = start.y + rise * minf(k * 1.5, run) / run
		var y_hi: float = start.y + rise * minf((k + 1) * 1.5, run) / run
		var h: float = minf(y_lo, y_hi) - ground - 0.35
		if h > 0.2:
			var seg: float = minf(1.5, run - k * 1.5)
			var c: Vector3 = start + along * (k * 1.5 + seg * 0.5)
			_block(f, Vector3(width, h, seg) if absf(along.x) < 0.5 else Vector3(seg, h, width), Vector3(c.x, ground + h * 0.5, c.z))
		k += 1
	# rails along both sides, so you can see where it goes from far off, and solid, so you can't
	# step off the side halfway up (they used to be paint: you walked straight through)
	for s2 in [-1.0, 1.0]:
		var off: Vector3 = side * width * 0.5 * s2
		_rod(f, start + off + Vector3(0, 1.0, 0) - ORIGIN[f], top + off + Vector3(0, 1.0, 0) - ORIGIN[f], 0.05, _mat(Color(0.95, 0.78, 0.15), 0.4, 0.6))
		var rail := StaticBody3D.new()
		floors[f].add_child(rail)
		rail.global_transform = Transform3D(slope_b, (start + top) * 0.5 + off + side * 0.06 * s2 + nrm * 0.6)
		var rc := CollisionShape3D.new()
		var rs := BoxShape3D.new()
		rs.size = Vector3(0.12, 1.2, maxf(length - 0.6, 0.5))  # clear of each end, so you can step on and off
		rc.shape = rs
		rail.add_child(rc)
	return top


## A zip line from a to b (world points, the rope's height): run into the green post at a and
## you ride it. Posts go down to ground_a / ground_b.
func _zip(f: String, a: Vector3, b: Vector3, ground_a: float, ground_b: float) -> void:
	var z := Node3D.new()
	z.add_to_group("zip")
	z.set_meta("a", a)
	z.set_meta("b", b)
	floors[f].add_child(z)
	var rope := _mat(Color(0.85, 0.8, 0.65))
	var length := a.distance_to(b)
	var sag := minf(length * 0.006, 0.6)
	var segs := 6
	for i in segs:
		var u0 := i / float(segs)
		var u1 := (i + 1) / float(segs)
		var p0 := a.lerp(b, u0) - Vector3(0, sin(u0 * PI) * sag, 0)
		var p1 := a.lerp(b, u1) - Vector3(0, sin(u1 * PI) * sag, 0)
		_rod(f, p0 - ORIGIN[f], p1 - ORIGIN[f], 0.06, rope)
	var post := _mat(Color(0.4, 0.3, 0.22))
	_rod(f, Vector3(a.x, ground_a, a.z) - ORIGIN[f], a + Vector3(0, 0.6, 0) - ORIGIN[f], 0.14, post)
	_rod(f, Vector3(b.x, ground_b, b.z) - ORIGIN[f], b + Vector3(0, 0.6, 0) - ORIGIN[f], 0.14, post)
	# a bright pennant and a glowing ring on the start post: "grab here"
	_bx(f, Vector3(0.06, 0.7, 1.1), a + Vector3(0, 1.1, 0.5), _glow(GREEN, 1.5), false)
	_cy(f, 1.3, 0.08, Vector3(a.x, ground_a + 0.05, a.z), _glow(GREEN, 2.0), 12, false)


# ---------- roof hazards ----------

var chutes: Array = []  # {"a": start, "dir", "len", "t"}
var rollers: Array = []  # {"node", "pos", "dir", "side", "gone", "vy", "hit"}
var hoists: Array = []  # {"p": ground point, "barrel", "ring", "state", "t", "y"}
var _barrel_mesh: Mesh


func _barrel() -> MeshInstance3D:
	if _barrel_mesh == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.5
		c.bottom_radius = 0.5
		c.height = 1.3
		c.radial_segments = 10
		c.rings = 0
		_barrel_mesh = c
	var m := MeshInstance3D.new()
	m.mesh = _barrel_mesh
	m.material_override = _mat(Color(0.5, 0.33, 0.18))
	for y in [-0.42, 0.42]:
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.53
		bm.bottom_radius = 0.53
		bm.height = 0.08
		bm.radial_segments = 10
		bm.rings = 0
		band.mesh = bm
		band.material_override = _mat(Color(0.22, 0.2, 0.2), 0.5, 0.5)
		m.add_child(band)
		band.position.y = y
	m.set_meta("keep", true)
	return m


## A stack of barrels at a: every few seconds one rolls off along dir while you're coming.
func _chute(f: String, a: Vector3, dir: Vector3, length: float) -> void:
	var side := dir.cross(Vector3.UP).normalized()
	for i in 3:
		var b := _barrel()
		floors[f].add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, rng_seeded(i) * 0.4), a - dir * 1.4 + side * (i - 1) * 1.05 + Vector3(0, 0.65, 0))
	var b2 := _barrel()
	floors[f].add_child(b2)
	b2.global_transform = Transform3D(Basis.IDENTITY, a - dir * 1.4 + Vector3(0, 1.95, 0))
	chutes.append({"a": a, "dir": dir, "len": length, "t": 1.0, "f": f})


func rng_seeded(i: int) -> float:
	return float((i * 7919) % 13) / 13.0


## A hoist on a post: a barrel hangs over the path and drops when you come close.
func _hoist(f: String, p: Vector3) -> void:
	var post := _mat(Color(0.4, 0.3, 0.2))
	_rod(f, p + Vector3(1.6, 0, 0) - ORIGIN[f], p + Vector3(1.6, 6.2, 0) - ORIGIN[f], 0.12, post)
	_rod(f, p + Vector3(1.6, 6.0, 0) - ORIGIN[f], p + Vector3(-0.2, 6.0, 0) - ORIGIN[f], 0.1, post)
	_rod(f, p + Vector3(0, 6.0, 0) - ORIGIN[f], p + Vector3(0, 5.3, 0) - ORIGIN[f], 0.03, _mat(Color(0.85, 0.8, 0.65)))
	var b := _barrel()
	floors[f].add_child(b)
	b.global_position = p + Vector3(0, 4.6, 0)
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.4
	rm.bottom_radius = 1.4
	rm.height = 0.04
	rm.radial_segments = 16
	ring.mesh = rm
	ring.material_override = _glow(Color(1.0, 0.25, 0.2), 2.0)
	ring.set_meta("keep", true)
	floors[f].add_child(ring)
	ring.global_position = p + Vector3(0, 0.06, 0)
	ring.hide()
	hoists.append({"p": p, "barrel": b, "ring": ring, "state": "up", "t": 0.0, "vy": 0.0})


func _hazards_tick(delta: float) -> void:
	var pl = main.player
	if pl == null or not pl.parkour:
		return
	var pp: Vector3 = pl.global_position
	# barrels start rolling while you're coming at them
	for c in chutes:
		c["t"] -= delta
		var to: Vector3 = pp - c["a"]
		var ahead: float = to.dot(c["dir"])
		if c["t"] <= 0.0 and ahead > 4.0 and ahead < c["len"] and absf(to.y) < 3.0 and (to - c["dir"] * ahead).length() < 4.0:
			c["t"] = randf_range(2.4, 3.6)
			var b := _barrel()
			floors[c["f"]].add_child(b)
			var side: Vector3 = (c["dir"] as Vector3).cross(Vector3.UP).normalized()
			rollers.append({"node": b, "pos": c["a"] + Vector3(0, 0.5, 0), "dir": c["dir"], "side": side, "gone": 0.0, "vy": 0.0, "hit": false, "len": c["len"], "spin": 0.0})
			SFX.at("block", c["a"], -6.0)
	for i in range(rollers.size() - 1, -1, -1):
		var r: Dictionary = rollers[i]
		var step: float = 8.5 * delta
		r["pos"] += r["dir"] * step
		r["gone"] += step
		r["spin"] += step / 0.5
		var under := _hz_ray(r["pos"] + Vector3(0, 0.3, 0), r["pos"] + Vector3(0, -0.9, 0))
		if under.is_empty():
			r["vy"] -= 20.0 * delta
			r["pos"].y += r["vy"] * delta
		else:
			r["vy"] = 0.0
			r["pos"].y = under["position"].y + 0.5
		var n: MeshInstance3D = r["node"]
		var side: Vector3 = r["side"]
		# the barrel lies across the path, its axis along `side`, rolling forward
		var d: Vector3 = r["dir"]
		var basis := Basis(side, r["spin"]) * Basis(d, side, d.cross(side))
		n.global_transform = Transform3D(basis, r["pos"])
		if not r["hit"]:
			var rel: Vector3 = pp - (r["pos"] - Vector3(0, 0.5, 0))
			var along: float = rel.dot(r["dir"])
			var across: float = rel.dot(side)
			if absf(along) < 0.75 and absf(across) < 0.95 and rel.y < 0.85 and rel.y > -0.6:
				r["hit"] = true
				_hz_hit(pl, n, 7.0, "BONK!")
		if r["gone"] > r["len"] + 6.0 or r["pos"].y < -2.0:
			FX.puff(r["pos"], Color(0.6, 0.45, 0.3), 10)
			n.queue_free()
			rollers.remove_at(i)
	# hoists: a red ring warns you, then the barrel drops
	for h in hoists:
		var b: MeshInstance3D = h["barrel"]
		var ring: MeshInstance3D = h["ring"]
		var gp: Vector3 = h["p"]
		var flat := Vector2(pp.x - gp.x, pp.z - gp.z).length()
		match h["state"]:
			"up":
				if flat < 7.5 and absf(pp.y - gp.y) < 2.5:
					h["state"] = "armed"
					h["t"] = 0.75
					ring.show()
			"armed":
				h["t"] -= delta
				var s := 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.03)
				ring.scale = Vector3(s, 1, s)
				b.rotation.z = sin(Time.get_ticks_msec() * 0.04) * 0.12
				if h["t"] <= 0.0:
					h["state"] = "fall"
					h["vy"] = 0.0
			"fall":
				h["vy"] -= 26.0 * delta
				b.global_position.y += h["vy"] * delta
				if b.global_position.y <= gp.y + 0.65:
					b.global_position.y = gp.y + 0.65
					FX.puff(gp + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 22)
					FX.burst(gp + Vector3(0, 0.6, 0), "dust", false)
					SFX.at("hit_heavy", gp, -2.0)
					if flat < 1.5 and pp.y - gp.y < 1.6:
						_hz_hit(pl, b, 10.0, "CRASH!")
					ring.hide()
					h["state"] = "down"
					h["t"] = 5.0
			"down":
				h["t"] -= delta
				if h["t"] <= 0.0 and flat > 9.0:
					b.global_position = gp + Vector3(0, 4.6, 0)
					b.rotation = Vector3.ZERO
					h["state"] = "up"


func _hz_ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)


func _hz_hit(pl, by: Node3D, dmg: float, text: String) -> void:
	var res: String = pl.receive_hit(dmg, by, true)
	if res == "hit":
		FX.number(pl.global_position + Vector3(0, 1.8, 0), text, Color(1.0, 0.6, 0.3), true)
		FX.shake(0.35)
		pl.flow = 0.0


## Ramp up to a 4 m plank walk, a gap too wide to jump with a tapestry wall along it, the far
## plank walk, and a ramp back down. Jump at the wall to run along it across the gap.
func _wallrun_course(f: String, start: Vector3, along: Vector3) -> void:
	var h := 4.0
	var top := _ramp(f, start, along, h, start.y, 1.8)
	var side := along.cross(Vector3.UP).normalized()
	var stone := _mat(Color(0.62, 0.58, 0.52))
	var plank := Perf.surface("planks", Color(0.58, 0.42, 0.26), 0.85)
	# the first plank walk
	var a := top + along * 0.2
	_bx(f, (along.abs() * 5.0 + side.abs() * 1.8) + Vector3(0, 0.3, 0), a + along * 2.5 + Vector3(0, -0.15, 0), plank)
	_bx(f, (along.abs() * 0.5 + side.abs() * 0.5) + Vector3(0, h - 0.3, 0), a + along * 2.5 + Vector3(0, -h * 0.5 - 0.15, 0), stone)
	# the gap and the wall beside it
	var g0 := a + along * 5.0
	var g1 := g0 + along * 8.5
	var wall_c := (g0 + g1) * 0.5 + side * 1.1 + Vector3(0, 1.2, 0)
	_runwall(f, wall_c, (along.abs() * 13.0 + side.abs() * 1.0) + Vector3(0, 5.0, 0), Color(0.55, 0.18, 0.28))
	# the far plank walk and the way down
	_bx(f, (along.abs() * 5.0 + side.abs() * 1.8) + Vector3(0, 0.3, 0), g1 + along * 2.5 + Vector3(0, -0.15, 0), plank)
	_bx(f, (along.abs() * 0.5 + side.abs() * 0.5) + Vector3(0, h - 0.3, 0), g1 + along * 2.5 + Vector3(0, -h * 0.5 - 0.15, 0), stone)
	var end := g1 + along * 5.0 + along * h * 1.54
	_ramp(f, Vector3(end.x, start.y, end.z), -along, h, start.y, 1.8)
	# a pennant so you can see it from across the roof
	_rod(f, a + Vector3(0, 0, 0) - ORIGIN[f], a + Vector3(0, 3.5, 0) - ORIGIN[f], 0.06, _mat(Color(0.3, 0.25, 0.2)))
	_bx(f, Vector3(0.05, 0.8, 1.2), a + Vector3(0, 3.0, 0.6), _glow(Color(0.55, 0.18, 0.28), 1.2), false)


## A low crate or skylight you vault without slowing down.
func _vault(f: String, at: Vector3, size: Vector3) -> void:
	_bx(f, size, at + Vector3(0, size.y * 0.5, 0), Perf.surface("planks", Color(0.55, 0.4, 0.25), 0.85))


## A ramp up onto a row of sheds with 3 m gaps between them, and a ramp back down.
func _parkour_course(f: String, start: Vector3, along: Vector3, sheds: int) -> void:
	var h := 2.4
	var top := _ramp(f, start, along, h, start.y)
	var side := along.cross(Vector3.UP)
	var roofs := [Color(0.62, 0.22, 0.2), Color(0.2, 0.42, 0.32), Color(0.25, 0.3, 0.5)]
	var at := top + along * 0.2
	for i in sheds:
		var c := at + along * 2.0
		_bx(f, (along.abs() * 4.0 + side.abs() * 3.2) + Vector3(0, h, 0), c - Vector3(0, h * 0.5, 0), _arch("plaster", Color(0.78, 0.72, 0.6), 0.88))
		_bx(f, (along.abs() * 4.2 + side.abs() * 3.4) + Vector3(0, 0.12, 0), c + Vector3(0, 0.02, 0), _mat(roofs[i % 3]), false)
		at += along * 7.0
	var down := at - along * 3.0 + along * 3.7
	_ramp(f, Vector3(down.x, start.y, down.z), -along, h, start.y)


## A tapestry wall you can wall-run along.
func _runwall(f: String, center: Vector3, size: Vector3, col: Color) -> void:
	var sb := _bx(f, size, center, _mat(Color(0.35, 0.3, 0.28)))
	sb.add_to_group("runwall")
	# the tapestries: bright cloth on both faces so you can tell where to run
	var thin_x := size.x < size.z
	for s in [-1.0, 1.0]:
		var off := Vector3(s * (size.x * 0.5 + 0.06), 0, 0) if thin_x else Vector3(0, 0, s * (size.z * 0.5 + 0.06))
		var cs := Vector3(0.05, size.y * 0.8, size.z * 0.9) if thin_x else Vector3(size.x * 0.9, size.y * 0.8, 0.05)
		_bx(f, cs, center + off, Plush.fabric(col), false)
		var trim := Vector3(0.08, 0.5, size.z * 0.92) if thin_x else Vector3(size.x * 0.92, 0.5, 0.08)
		_bx(f, trim, center + off + Vector3(0, size.y * 0.4, 0), _mat(GOLD, 0.4, 0.6), false)


## A drum you bounce off.
func _bouncer(f: String, at: Vector3) -> void:
	var sb := _cy(f, 1.3, 1.0, at + Vector3(0, 0.5, 0), Plush.fabric(Color(0.85, 0.2, 0.25)), 12)
	sb.add_to_group("bouncer")
	_cy(f, 1.32, 0.12, at + Vector3(0, 1.0, 0), _mat(Color(0.95, 0.9, 0.8)), 12, false)


func _build_land() -> void:
	var f := "bailey"
	# the crag: grass and paving from the cliff to the road
	_bx(f, Vector3(640, 1, 700), Vector3(0, -0.5, 215), Perf.surface("grass", Color(0.2, 0.3, 0.2), 0.95))
	_bx(f, Vector3(560, 0.04, 520), Vector3(0, 0.02, 150), Perf.surface("cobble", Color(0.42, 0.4, 0.38), 0.95), false)
	# the Powder Road, down the crag to the south
	var road := Perf.surface("asphalt", Color(0.2, 0.2, 0.22), 0.9)
	_bx(f, Vector3(12, 0.06, 170), Vector3(0, 0.05, 480), road, false)
	for z in range(400, 566, 8):  # the centre line
		_bx(f, Vector3(0.2, 0.02, 4.0), Vector3(0, 0.09, z + 2.0), _mat(Color(0.95, 0.9, 0.7)), false)
	# the sea to the north, below the cliff
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.04, 0.12, 0.2)
	water.roughness = 0.1
	water.metallic = 0.3
	water.albedo_texture = Perf._surface_texture("rock")
	water.uv1_scale = Vector3(60, 60, 1)
	water_mats.append(water)
	_bx(f, Vector3(1600, 0.4, 800), Vector3(0, -40, -560), water, false)
	_bx(f, Vector3(640, 40, 6), Vector3(0, -20, -137), Perf.surface("rock", Color(0.3, 0.3, 0.3), 0.95), false)
	# edges of the map
	_block(f, Vector3(2, 120, 720), Vector3(-321, 60, 215))
	_block(f, Vector3(2, 120, 720), Vector3(321, 60, 215))
	_block(f, Vector3(640, 120, 2), Vector3(0, 60, -135))
	_block(f, Vector3(640, 120, 2), Vector3(0, 60, 566))
	# fields and trees down the crag either side of the road
	var not_road := func(p: Vector2) -> bool: return absf(p.x) < 8.0
	_scatter(f, "nature/Pine_1.gltf", Vector2(-150, 160), Vector2(250, 150), 26, 1.4, 2.2, not_road, 3)
	_scatter(f, "nature/Pine_2.gltf", Vector2(150, 160), Vector2(250, 150), 26, 1.4, 2.2, not_road, 4)
	_scatter(f, "nature/Rock_Medium_1.gltf", Vector2(0, 180), Vector2(500, 100), 20, 1.5, 3.0, not_road, 5)
	stairs[f] = Vector3(0, 0, 390)
	stairs["hall"] = Vector3(0, 0, 96)
	stairs["roofs"] = Vector3(-280, 18, 120)
	stairs["cellars"] = CELLAR_START


## An invisible wall.
func _block(f: String, size: Vector3, center: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	floors[f].add_child(sb)
	sb.global_position = center
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	return sb


## The curtain walls: an outer ring round the whole palace (18 m, with a wall-walk on top),
## a gatehouse on the Powder Road, an inner wall splitting the bailey from the courtyard,
## and round towers outside the walls.
func _build_walls() -> void:
	var f := "bailey"
	var stone := _arch("stone", Color(0.48, 0.45, 0.43), 0.92)
	# west and east walls, cliff to the road
	_bx(f, Vector3(4, 18, 500), Vector3(-280, 9, 150), stone)
	_bx(f, Vector3(4, 18, 500), Vector3(280, 9, 150), stone)
	# the south wall with the outer gate
	_bx(f, Vector3(270, 18, 4), Vector3(-145, 9, 400), stone)
	_bx(f, Vector3(270, 18, 4), Vector3(145, 9, 400), stone)
	_bx(f, Vector3(20, 6, 4), Vector3(0, 15, 400), stone)
	# the inner wall with the grand gate (the same height, so the wall-walk crosses it)
	_bx(f, Vector3(266, 18, 4), Vector3(-145, 9, 260), stone)
	_bx(f, Vector3(266, 18, 4), Vector3(145, 9, 260), stone)
	_bx(f, Vector3(24, 6, 4), Vector3(0, 15, 260), stone)
	# a steel security fence along the outer edge of the wall-walks (outer side only, so it
	# never blocks the walk), floodlight masts and cameras along it
	life.bit_cell = "fill"
	var steel := Color(0.42, 0.44, 0.47)
	for x in [-281.7, 281.7]:
		for z in range(-95, 400, 5):
			life.bit(f, "box", Vector3(x, 19.1, z), steel, Vector3(0.12, 2.2, 0.12))
		for yy in [18.6, 19.6, 20.15]:
			life.bit(f, "box", Vector3(x, yy, 152.5), steel, Vector3(0.06, 0.06, 495.0))
		for z in range(-80, 400, 40):
			life.bit(f, "cyl", Vector3(x, 22.0, z), steel, Vector3(0.22, 8.0, 0.22))
			life.bit(f, "box", Vector3(x - signf(x) * 0.6, 25.8, z), Color(1.0, 0.98, 0.9), Vector3(1.0, 0.4, 0.7), 0.0, 3.0)
			life.bit(f, "box", Vector3(x - signf(x) * 0.5, 23.0, z), Color(0.9, 0.91, 0.93), Vector3(0.6, 0.28, 0.3), PI * 0.5)
			life.bit(f, "ball", Vector3(x - signf(x) * 0.85, 23.0, z), Color(1.0, 0.15, 0.1), Vector3(0.1, 0.1, 0.1), 0.0, 3.0)
	life.bit_cell = ""
	# buttresses down the outsides, a rough base and a ledge on every face of the walls
	var rough := _arch("rubble", Color(0.6, 0.57, 0.54))
	for z in range(-80, 400, 24):
		for x in [-283.2, 283.2]:
			_bx(f, Vector3(2.4, 12, 3.0), Vector3(x, 6, z), stone)
			_bx(f, Vector3(1.4, 4, 2.4), Vector3(x + signf(x) * -0.5, 14, z), stone)
	for x in range(-266, 267, 24):
		if absf(x) > 16:
			_bx(f, Vector3(3.0, 12, 2.4), Vector3(x, 6, 403.2), stone)
			_bx(f, Vector3(2.0, 16.4, 0.5), Vector3(x, 8.2, 397.75), stone)  # pilasters on the bailey side (solid: you run along them)
			for z in [262.25, 257.75]:
				_bx(f, Vector3(2.0, 16.4, 0.5), Vector3(x, 8.2, z), stone)
	# granite portals round both gates, on both faces, each with a lit band over it
	var granite := _arch("granite", Color(0.36, 0.37, 0.39), 0.45)
	life.bit_cell = "fill"
	for g in [[400.0, 20.0], [260.0, 24.0]]:
		for side in [1.0, -1.0]:
			var zf: float = g[0] + side * 2.3
			for e in [-1.0, 1.0]:
				_bx(f, Vector3(1.6, 12.0, 0.6), Vector3(e * (g[1] * 0.5 + 0.8), 6.0, zf), granite, false)
			_bx(f, Vector3(g[1] + 3.2, 1.6, 0.6), Vector3(0, 12.8, zf), granite, false)
			life.bit(f, "box", Vector3(0, 12.8, zf + side * 0.32), Color(0.75, 0.92, 1.0), Vector3(g[1] * 0.8, 0.25, 0.04), 0.0, 1.2)
	life.bit_cell = ""
	# (the base barely stands proud, and the ledge is on the outer faces only: the roof team's
	# stair climbs the inside of the west wall)
	for wall in [[Vector3(4.3, 1.6, 500), Vector3(-280, 0.8, 150)], [Vector3(4.3, 1.6, 500), Vector3(280, 0.8, 150)],
			[Vector3(270, 1.6, 4.3), Vector3(-145, 0.8, 400)], [Vector3(270, 1.6, 4.3), Vector3(145, 0.8, 400)],
			[Vector3(266, 1.6, 4.3), Vector3(-145, 0.8, 260)], [Vector3(266, 1.6, 4.3), Vector3(145, 0.8, 260)]]:
		_bx(f, wall[0], wall[1], rough, false)
	for ledge in [[Vector3(0.45, 0.35, 500), Vector3(-282.2, 16.4, 150)], [Vector3(0.45, 0.35, 500), Vector3(282.2, 16.4, 150)],
			[Vector3(270, 0.35, 0.45), Vector3(-145, 16.4, 402.2)], [Vector3(270, 0.35, 0.45), Vector3(145, 16.4, 402.2)]]:
		_bx(f, ledge[0], ledge[1], stone, false)
	# round towers outside the walls
	var tower := _arch("stone", Color(0.48, 0.45, 0.43), 0.92)
	var roof := _arch("tiles", Color(0.2, 0.42, 0.3), 0.8)
	for p in [Vector2(-288, 400), Vector2(288, 400), Vector2(-288, 300), Vector2(288, 300), Vector2(-288, 200), Vector2(288, 200),
			Vector2(-288, 100), Vector2(288, 100), Vector2(-288, 0), Vector2(288, 0), Vector2(-288, -95), Vector2(288, -95), Vector2(-16, 406), Vector2(16, 406)]:
		_cy(f, 6.0, 26.0, Vector3(p.x, 13, p.y), tower, 14)
		_tower_top(f, Vector3(p.x, 26.0, p.y), 6.0, tower)
	# the portcullis: down until the convoy is let in (never solid: it's scenery)
	portcullis = Node3D.new()
	portcullis.set_meta("keep", true)
	floors[f].add_child(portcullis)
	portcullis.global_position = Vector3(0, 0, 400)
	var iron := _mat(Color(0.32, 0.34, 0.37), 0.35, 0.7)
	var add_bar := func(size: Vector3, pos: Vector3, mat: Material) -> void:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		bar.mesh = bm
		bar.material_override = mat
		portcullis.add_child(bar)
		bar.position = pos
	for i in 7:
		add_bar.call(Vector3(20, 1.1, 0.14), Vector3(0, 1.4 + i * 1.5, 0), iron)
	for x in [-9.8, -3.3, 3.3, 9.8]:
		add_bar.call(Vector3(0.4, 12.0, 0.3), Vector3(x, 6.0, 0), iron)
	for i in 10:
		add_bar.call(Vector3(2.0, 0.5, 0.32), Vector3(-9 + i * 2.0, 0.35, 0), _mat(Color(0.95, 0.78, 0.1) if i % 2 == 0 else Color(0.1, 0.1, 0.1)))
	# the gate's banners
	for x in [-30.0, 30.0]:
		_bx(f, Vector3(4, 12, 0.3), Vector3(x * 0.25, 10, 402.2), Plush.fabric(Color(0.15, 0.4, 0.25)), false)
	var l := _light(f, Vector3(0, 8, 396) - ORIGIN[f], Color(0.85, 0.92, 1.0), 3.0, 30.0)
	l.shadow_enabled = false
	life.bit_cell = "fill"
	var booth := Vector3(14.5, 0, 409.0)
	life.bit(f, "box", booth + Vector3(0, 0.5, 0), Color(0.75, 0.76, 0.78), Vector3(3.0, 1.0, 3.0))
	life.bit(f, "box", booth + Vector3(0, 1.9, 0), Color(0.5, 0.75, 0.85), Vector3(2.9, 1.8, 2.9), 0.0, 0.5)
	life.bit(f, "box", booth + Vector3(0, 2.95, 0), Color(0.3, 0.31, 0.33), Vector3(3.6, 0.3, 3.6))
	life.bit(f, "box", booth + Vector3(0, 3.3, 1.81), Color(0.75, 0.92, 1.0), Vector3(2.2, 0.35, 0.04), 0.0, 1.2)
	# the barrier, raised for the evening's guests
	life.bit(f, "box", Vector3(10.5, 0.6, 412.0), Color(0.3, 0.31, 0.33), Vector3(0.6, 1.2, 0.6))
	for k in 6:
		var u := 0.6 + k * 1.0
		life.bit(f, "box", Vector3(10.5 - cos(1.1) * u, 1.15 + sin(1.1) * u, 412.0), Color(0.9, 0.15, 0.12) if k % 2 == 0 else Color(0.95, 0.95, 0.95),
			Vector3(1.0, 0.16, 0.16), 0.0, 0.0, Color.BLACK, -1.1)
	life.bit_cell = ""


func _build_bailey() -> void:
	var f := "bailey"
	var plaster := _arch("plaster", Color(0.78, 0.72, 0.6), 0.88)
	# barracks blocks down both sides
	for z in [370.0, 330.0, 290.0]:
		_building(f, -250, -170, z - 12, z + 12, 12, plaster, [{"side": "e", "at": z, "w": 4, "h": 4}])
		_building(f, 170, 250, z - 12, z + 12, 12, plaster, [{"side": "w", "at": z, "w": 4, "h": 4}])
	# the powder dock where the convoy unloads, and stacked powder barrels
	for i in 6:
		_prop(f, "dungeon/barrel_large.gltf", Vector3(52 + (i % 3) * 2.0, 0, 330 + (i / 3) * 2.0) - ORIGIN[f], 0.0, 2.0)
	_prop(f, "dungeon/crates_stacked.gltf", Vector3(60, 0, 336) - ORIGIN[f], 0.0, 2.0)
	# the hourglass fountain
	_cy(f, 11.0, 1.0, Vector3(0, 0.5, 330), Perf.surface("rock", Color(0.6, 0.6, 0.62), 0.8), 24)
	_cy(f, 10.0, 0.2, Vector3(0, 1.0, 330), _glow(Color(0.2, 0.6, 0.45), 1.2), 24, false)
	_hourglass_model(f, Vector3(0, 1.0, 330), 2.2)
	var fl := _light(f, Vector3(0, 6, 330) - ORIGIN[f], GREEN, 3.0, 26.0)
	fl.shadow_enabled = false
	# hedges and street lights
	for z in range(280, 395, 14):
		for x in [-120.0, -60.0, 60.0, 120.0]:
			_bx(f, Vector3(18, 1.6, 2.2), Vector3(x, 0.8, z), _mat(Color(0.14, 0.3, 0.18)), true)
	for z in range(270, 400, 20):
		for x in [-10.0, 10.0]:
			_cy(f, 0.12, 5.0, Vector3(x, 2.5, z), _mat(Color(0.3, 0.31, 0.33), 0.4, 0.6), 6, false)
			_bx(f, Vector3(1.4, 0.12, 0.3), Vector3(x - signf(x) * 0.6, 5.0, z), _mat(Color(0.3, 0.31, 0.33), 0.4, 0.6), false)
			_bx(f, Vector3(0.9, 0.08, 0.4), Vector3(x - signf(x) * 1.0, 4.92, z), _glow(Color(0.95, 0.97, 1.0), 2.5), false)


func _hourglass_model(f: String, base: Vector3, s: float) -> Node3D:
	var n := Node3D.new()
	n.set_meta("keep", true)
	floors[f].add_child(n)
	n.global_position = base
	var gold_m := _mat(GOLD, 0.3, 0.8)
	var glass := _glow(Color(0.5, 1.0, 0.65), 1.8)
	for y in [0.15, 2.35]:
		var plate := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.4
		cm.bottom_radius = 1.4
		cm.height = 0.3
		plate.mesh = cm
		plate.material_override = gold_m
		n.add_child(plate)
		plate.position.y = y
	for k in 2:
		var cone := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 1.1 if k == 1 else 0.08
		cm2.bottom_radius = 0.08 if k == 1 else 1.1
		cm2.height = 0.95
		cone.mesh = cm2
		cone.material_override = glass
		n.add_child(cone)
		cone.position.y = 0.3 + 0.48 + k * 0.95
	n.scale = Vector3.ONE * s
	return n


func _build_courtyard() -> void:
	var f := "hall"
	var paving := Perf.surface("tiles", Color(0.55, 0.52, 0.48), 0.85)
	_bx(f, Vector3(200, 0.05, 140), Vector3(0, 0.05, 180), paving, false)
	# colonnades either side of the courtyard
	var col := _arch("plaster", Color(0.86, 0.8, 0.68), 0.85)
	for z in range(110, 255, 12):
		for x in [-95.0, 95.0]:
			_cy(f, 1.0, 12.0, Vector3(x, 6, z), col, 10)
	for x in [-95.0, 95.0]:
		_bx(f, Vector3(6, 1.2, 150), Vector3(x, 12.6, 180), col, false)
	# statues of old kings on plinths
	for p in [Vector2(-40, 200), Vector2(40, 200), Vector2(-40, 150), Vector2(40, 150)]:
		_bx(f, Vector3(4, 3, 4), Vector3(p.x, 1.5, p.y), _mat(Color(0.5, 0.5, 0.52)))
		life.folk(f, "statue", Vector3(p.x, 3, p.y), PI, life.STILL, 0.0, 1.0, 0.0, 0, 3.0)
	# the powder lift down to the cellars (the cellar team's way in)
	_bx(f, Vector3(8, 0.4, 8), Vector3(90, 0.2, 130), _mat(Color(0.3, 0.32, 0.3), 0.4, 0.7), false)
	_sign(f, "POWDER LIFT", Vector3(90, 5, 126) - ORIGIN[f], 0.0, GREEN, 96)


## The Hourglass Hall: 120 x 120 m, 30 m to the roof, a drum and a glowing glass dome 40 m
## across in the middle of the roof, the king's dais at the north end and a giant hourglass
## (the vault) in the centre.
func _build_hall() -> void:
	var f := "hall"
	var wall := _arch("plaster", Color(0.86, 0.8, 0.68), 0.85)
	var doors := [{"side": "s", "at": 0.0, "w": 16.0, "h": 16.0}, {"side": "e", "at": 40.0, "w": 10.0, "h": 10.0}, {"side": "w", "at": 40.0, "w": 10.0, "h": 10.0}]
	_building(f, -60, 60, -20, 100, 30, wall, doors, 0.0, false)
	# the front portico: four great columns either side of the doors, an entablature and a stepped pediment
	var pale := _arch("stone", Color(0.93, 0.89, 0.8), 0.85)
	for x in [-24.0, -18.0, -12.0, 12.0, 18.0, 24.0]:
		_cy(f, 1.25, 1.0, Vector3(x, 0.5, 105.5), pale, 14, false)
		_cy(f, 0.95, 18.0, Vector3(x, 9.5, 105.5), pale, 14)
		_bx(f, Vector3(2.4, 0.8, 2.4), Vector3(x, 18.6, 105.5), pale, false)
	_bx(f, Vector3(52, 1.6, 8.0), Vector3(0, 19.8, 104.0), pale, false)
	_bx(f, Vector3(54, 0.5, 9.0), Vector3(0, 20.85, 104.2), pale, false)
	for k in 5:
		_bx(f, Vector3(50 - k * 10.5, 1.3, 7.0), Vector3(0, 21.75 + k * 1.3, 103.6), pale, false)
	_bx(f, Vector3(3.0, 3.0, 0.3), Vector3(0, 23.6, 107.2), _glow(Color(1.0, 0.8, 0.4), 1.2), false)  # the royal crest
	# the roof: four strips round the dome and corner fills
	# the roof: four strips round the dome and corner fills, each a piece that falls in the
	# collapse run
	var roof := _mat(Color(0.3, 0.28, 0.3))
	_run_piece("roof_s", Vector3(0, 0, 90), 25.0)
	_run_piece("roof_ew", Vector3(0, 0, 40), 25.0)
	_run_piece("roof_n", Vector3(0, 0, -10), 25.0)
	_bx(f, Vector3(120, 0.8, 20), Vector3(0, 29.6, -10), roof).reparent(pieces["roof_n"]["node"])
	_bx(f, Vector3(120, 0.8, 20), Vector3(0, 29.6, 90), roof).reparent(pieces["roof_s"]["node"])
	for x in [-50.0, 50.0]:
		_bx(f, Vector3(20, 0.8, 80), Vector3(x, 29.6, 40), roof).reparent(pieces["roof_ew"]["node"])
	for c in [Vector2(-34, 6), Vector2(34, 6), Vector2(-34, 74), Vector2(34, 74)]:
		_bx(f, Vector3(12, 0.8, 12), Vector3(c.x, 29.6, c.y), roof).reparent(pieces["roof_ew"]["node"])
	# the drum and dome
	dome = Node3D.new()
	dome.set_meta("keep", true)
	floors[f].add_child(dome)
	dome.global_position = Vector3(0, 30, 40)
	pieces["dome"] = {"node": dome, "drop": 30.0, "down": false}
	var drum := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 40.0
	dm.bottom_radius = 40.0
	dm.height = 6.0
	dm.radial_segments = 40
	dm.cap_top = false
	dm.cap_bottom = false
	drum.mesh = dm
	var dmat := _arch("plaster", Color(0.9, 0.84, 0.7), 0.8, false).duplicate() as StandardMaterial3D
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	drum.material_override = dmat
	dome.add_child(drum)
	drum.position.y = 3.0
	var shell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 40.0
	sm.height = 40.0
	sm.is_hemisphere = true
	sm.radial_segments = 40
	sm.rings = 12
	shell.mesh = sm
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.95, 0.78, 0.35, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.72, 0.3)
	glass.emission_energy_multiplier = 1.2
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.2
	shell.material_override = glass
	dome.add_child(shell)
	shell.position.y = 6.0
	# ribs
	for i in 12:
		var rib := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 39.6
		tm.outer_radius = 40.4
		tm.rings = 24
		tm.ring_segments = 4
		rib.mesh = tm
		rib.material_override = _mat(GOLD, 0.3, 0.8)
		dome.add_child(rib)
		rib.position.y = 6.0
		rib.rotation = Vector3(PI * 0.5, i * PI / 12.0, 0)
	var lantern := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 3.0
	lm.height = 6.0
	lantern.mesh = lm
	lantern.material_override = _glow(GREEN, 4.0)
	dome.add_child(lantern)
	lantern.position.y = 46.0
	var drum_col := StaticBody3D.new()
	dome.add_child(drum_col)
	var dc := CollisionShape3D.new()
	var dsh := CylinderShape3D.new()
	dsh.radius = 40.0
	dsh.height = 8.0
	dc.shape = dsh
	drum_col.add_child(dc)
	drum_col.position.y = 4.0
	drum_col.add_to_group("noclimb")
	var dl := _light(f, Vector3(0, 26, 40) - ORIGIN[f], Color(1.0, 0.8, 0.45), 3.5, 90.0)
	dl.shadow_enabled = false
	# inside: a marble floor, the dais, the hourglass vault, tables, chandeliers
	_bx(f, Vector3(116, 0.06, 116), Vector3(0, 0.06, 40), Perf.surface("marble", Color(0.85, 0.82, 0.76), 0.6), false)
	# the red carpet: the processional axis from the doors to the dance floor, and on to the throne
	var red := Perf.surface("carpet", Color(0.55, 0.08, 0.12), 0.95)
	_bx(f, Vector3(6, 0.08, 41.6), Vector3(0, 0.1, 78.8), red, false)
	_bx(f, Vector3(6, 0.08, 28), Vector3(0, 0.1, 8), red, false)
	_bx(f, Vector3(30, 1.0, 10), Vector3(0, 0.5, -12), _mat(Color(0.45, 0.35, 0.2), 0.5, 0.3))
	_bx(f, Vector3(4, 4, 2), Vector3(0, 3, -15.5), _mat(GOLD, 0.3, 0.8))  # the throne's back
	hourglass = _hourglass_model(f, Vector3(0, 0, 40), 4.0)
	for d in [["ch_w", Vector3(-30, 18, 30)], ["ch_e", Vector3(30, 18, 30)], ["ch_s", Vector3(0, 18, 85)]]:
		var c := Node3D.new()
		c.set_meta("keep", true)
		floors[f].add_child(c)
		c.global_position = d[1]
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 2.6
		rm.outer_radius = 3.2
		ring.mesh = rm
		ring.material_override = _mat(GOLD, 0.3, 0.8)
		c.add_child(ring)
		for i in 8:
			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.3
			bm.height = 0.6
			bulb.mesh = bm
			bulb.material_override = _glow(Color(1.0, 0.85, 0.55), 3.0)
			c.add_child(bulb)
			bulb.position = Vector3(cos(i * TAU / 8) * 2.9, 0.4, sin(i * TAU / 8) * 2.9)
		var chain := MeshInstance3D.new()
		var chm := CylinderMesh.new()
		chm.top_radius = 0.06
		chm.bottom_radius = 0.06
		chm.height = 11.0
		chain.mesh = chm
		chain.material_override = _mat(Color(0.3, 0.28, 0.25), 0.5, 0.6)
		c.add_child(chain)
		chain.position.y = 5.5
		chandeliers[d[0]] = c
	# the king on his throne
	king = Plush.make_trooper(3)
	king.set_meta("keep", true)
	floors[f].add_child(king)
	king.global_position = Vector3(0, 1.0, -13)
	king.scale = Vector3.ONE * 2.2
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.17
	cm.height = 0.16
	crown.mesh = cm
	crown.material_override = _glow(GOLD, 1.5)
	king.add_child(crown)
	crown.position.y = 1.32
	_named(king, "KING GRUMBOLD IV", GOLD)
	var hl := _light(f, Vector3(-30, 10, 40) - ORIGIN[f], Color(1.0, 0.8, 0.55), 2.5, 45.0)
	hl.shadow_enabled = false
	var hl2 := _light(f, Vector3(30, 10, 40) - ORIGIN[f], Color(1.0, 0.8, 0.55), 2.5, 45.0)
	hl2.shadow_enabled = false


## A holder for a collapse-run piece: the roof strips are moved under it after building.
func _run_piece(id: String, at: Vector3, drop: float) -> void:
	var n := Node3D.new()
	n.set_meta("keep", true)
	floors["hall"].add_child(n)
	n.global_position = at
	pieces[id] = {"node": n, "drop": drop, "down": false}


## The kitchen wing (east) and the study wing (west), 140 m long each.
func _build_wings() -> void:
	var f := "hall"
	var wall := _arch("plaster", Color(0.78, 0.72, 0.6), 0.88)
	_building(f, 60, 200, -10, 90, 20, wall, [{"side": "w", "at": 40.0, "w": 10.0, "h": 10.0}, {"side": "s", "at": 155.0, "w": 6.0, "h": 5.0}], 0.0, true, true, true)
	_building(f, -200, -60, -10, 90, 20, wall, [{"side": "e", "at": 40.0, "w": 10.0, "h": 10.0}, {"side": "s", "at": -130.0, "w": 6.0, "h": 5.0}], 0.0, true, true, true)
	# the staff wing's rooms are built by hand in rooms5.gd (east())
	_sign(f, "KITCHENS", Vector3(155, 7, 91.2) - ORIGIN[f], 0.0, Color(1.0, 0.9, 0.7), 96)
	# the study wing's rooms are built by hand in rooms5.gd (west()); the steward's desk and its
	# ledger stay here because the heist uses them
	_bx(f, Vector3(4, 1.2, 2.2), Vector3(-186, 0.6, 37), _mat(Color(0.35, 0.2, 0.1), 0.5))
	_bx(f, Vector3(0.6, 0.1, 0.8), Vector3(-186, 1.25, 37), _glow(GREEN, 1.5), false)  # the ledger
	_sign(f, "ROYAL STUDY", Vector3(-130, 7, 91.2) - ORIGIN[f], 0.0, Color(1.0, 0.9, 0.7), 96)
	var sl := _light(f, Vector3(-170, 8, 40) - ORIGIN[f], Color(1.0, 0.75, 0.45), 2.5, 45.0)
	sl.shadow_enabled = false


## The north gallery (70 m deep, 280 m long) joining the wings, and the bell tower on the cliff.
func _build_north() -> void:
	var f := "roofs"
	var wall := _arch("plaster", Color(0.78, 0.72, 0.6), 0.88)
	_building(f, -200, 80, -88, -22, 20, wall, [], 0.0, true, true, true)
	var stone := _arch("stone", Color(0.48, 0.45, 0.43), 0.92)
	_bx(f, Vector3(20, 40, 22), Vector3(0, 20, -99), stone)
	# the belfry: four posts, a bell and a pointed roof
	for p in [Vector2(-9, -108), Vector2(9, -108), Vector2(-9, -90), Vector2(9, -90)]:
		_bx(f, Vector3(1.4, 10, 1.4), Vector3(p.x, 45, p.y), stone, false)
	_cyl(f, 0.0, 15.0, 14.0, Vector3(0, 57, -99) - ORIGIN[f], _arch("tiles", Color(0.2, 0.42, 0.3), 0.8), 4, false)
	_cyl(f, 1.5, 4.0, 5.0, Vector3(0, 46, -99) - ORIGIN[f], _mat(GOLD, 0.3, 0.8), 16, false)
	# the bell rope hangs down to the gallery roof
	_rod(f, Vector3(0, 44, -99) - ORIGIN[f], Vector3(0, 21, -87) - ORIGIN[f], 0.08, _mat(Color(0.6, 0.5, 0.3)))
	# steps up the tower's east face for the escape
	# two smooth flights: up the east face, round the corner, up the north face
	_ramp(f, Vector3(11.2, 20, -88), Vector3(0, 0, -1), 13.0, 20.0)
	_bx(f, Vector3(2.4, 33, 4.4), Vector3(11.2, 16.5, -110.2), stone)
	_ramp(f, Vector3(10, 33, -111.2), Vector3(-1, 0, 0), 7.0, 0.0)
	var tl := _light(f, Vector3(0, 42, -99) - ORIGIN[f], Color(1.0, 0.75, 0.45), 2.5, 30.0)
	tl.shadow_enabled = false


## The powder cellars under the hall: a 120 x 120 m vault, four great pillars holding the hall
## up, rows of powder hourglasses, a plaster wall splitting east from west, and a plaster patch
## in the east wall over the old kitchen stairs.
func _build_cellars() -> void:
	var f := "cellars"
	var stone := _arch("stone", Color(0.36, 0.34, 0.33), 0.92)
	_bx(f, Vector3(124, 1, 124), Vector3(0, -16.5, 40), Perf.surface("cobble", Color(0.32, 0.3, 0.28), 0.95))
	# a ceiling of its own: from down here everything above ground is switched off, the hall floor too
	_bx(f, Vector3(124, 0.4, 124), Vector3(0, -0.3, 40), stone, false)
	_bx(f, Vector3(2, 16, 124), Vector3(-61, -8.5, 40), stone)
	_bx(f, Vector3(124, 16, 2), Vector3(0, -8.5, -21), stone)
	_bx(f, Vector3(124, 16, 2), Vector3(0, -8.5, 101), stone)
	# east wall with the plaster patch (wall B) at z -14..-2
	_bx(f, Vector3(2, 16, 89), Vector3(61, -8.5, 56.5), stone)
	_bx(f, Vector3(2, 16, 7), Vector3(61, -8.5, -17.5), stone)
	_bx(f, Vector3(2, 8, 12), Vector3(61, -4.5, -8), stone)
	# the middle wall, with the plaster section (wall A) at z 34..46
	_bx(f, Vector3(2, 15, 54), Vector3(0, -8.5, 7), stone)
	_bx(f, Vector3(2, 15, 54), Vector3(0, -8.5, 73), stone)
	_bx(f, Vector3(2, 7, 12), Vector3(0, -5, 40), stone)
	var plaster := _arch("plaster", Color(0.78, 0.72, 0.6), 0.88)
	walls["wall_a"] = _breakable(f, Vector3(0, -16, 40) - ORIGIN[f], Vector3(12, 8, 1.6), plaster, PI * 0.5, 4, 3)
	walls["wall_b"] = _breakable(f, Vector3(61, -16, -8) - ORIGIN[f], Vector3(12, 8, 1.6), plaster, PI * 0.5, 4, 3)
	_bx(f, Vector3(10, 16, 14), Vector3(68, -8.5, -8), stone, false)  # the stair passage behind
	_sign(f, "TO THE KITCHENS", Vector3(64, -10, -8) - ORIGIN[f], -PI * 0.5, Color(1.0, 0.85, 0.5), 80)
	# the pillars
	for id in PILLARS:
		var at: Vector3 = PILLARS[id]
		_cy(f, 3.0, 15.0, at + Vector3(0, 7.5, 0), stone, 16)
		_cy(f, 3.6, 1.2, at + Vector3(0, 0.6, 0), stone, 16, false)
		_cy(f, 3.6, 1.2, at + Vector3(0, 14.4, 0), stone, 16, false)
	# rows of powder hourglasses on shelves
	for x in [-48.0, -40.0, -12.0, 12.0, 40.0, 48.0]:
		for z in range(-10, 95, 14):
			_bx(f, Vector3(3, 3, 6), Vector3(x, -14.5, z), _mat(Color(0.3, 0.22, 0.14)))
			_bx(f, Vector3(2, 1.2, 5), Vector3(x, -12.4, z), _glow(GREEN, 1.4), false)
	for x in [-30.0, 30.0]:
		var l := _light(f, Vector3(x, -6, 40) - ORIGIN[f], GREEN, 2.0, 50.0)
		l.shadow_enabled = false
		cellar_lights.append(l)
	stairs[f] = CELLAR_START


## The roof team's route, from the bailey to the hall roof: crates up the inside of the west
## wall, the wall-walk north, a covered bridge to the west wing, the wing roof, a tapestry
## wall over the courtyard gap, the gallery roof, then buttress steps up the hall's north face.
func _build_roof_route() -> void:
	var f := "roofs"
	# hazards: barrels rolled down the run at you (jump them or dodge through), and barrels
	# dropped from hoists (a red ring shows where: keep moving or dodge)
	_chute(f, Vector3(-280, 18, 151), Vector3(0, 0, 1), 26.0)
	_chute(f, Vector3(-204, 18, 40), Vector3(-1, 0, 0), 40.0)
	_chute(f, Vector3(-8, 20, -76.4), Vector3(-52, 0, 36).normalized(), 55.0)
	_chute(f, Vector3(-60, 20, -40), Vector3(-1, 0, 0.23).normalized(), 50.0)
	for p in [Vector3(-280, 18, 170), Vector3(-240, 18, 39), Vector3(-130, 20, 1.5), Vector3(-75, 20, -36.5), Vector3(-30, 20, -61), Vector3(-15, 20, -71.5)]:
		_hoist(f, p)
	# wall-run courses: up onto a high plank walk, then a gap too wide to jump with a tapestry
	# wall alongside: jump at it and run along it to the far side
	_wallrun_course(f, Vector3(-110, 20, 28), Vector3(1, 0, 0))
	_wallrun_course(f, Vector3(-190, 20, -75), Vector3(1, 0, 0))
	# low walls across the paths: vault, vault, vault
	for p in [Vector3(-246, 18, 39.5), Vector3(-228, 18, 40.5), Vector3(-158, 20, 4), Vector3(-126, 20, 0.5),
			Vector3(-105, 20, -29.5), Vector3(-82, 20, -35), Vector3(-45, 20, -50.5), Vector3(-22, 20, -66.5)]:
		_vault(f, p, Vector3(2.2, 0.9, 2.2))
	# a long wooden stair straight up the curtain wall: just keep running
	_ramp(f, Vector3(-276.8, 0, 302), Vector3(0, 0, -1), 18.0)
	_building(f, -278, -200, 30, 50, 18, _arch("plaster", Color(0.78, 0.72, 0.6), 0.88), [])
	# zip lines: down the wall-walk, off the wall onto the bridge roof, across to the wing roof
	_zip(f, Vector3(-280, 24, 262), Vector3(-280, 21.6, 176), 18.0, 18.0)
	_zip(f, Vector3(-280, 24, 150), Vector3(-252, 21.6, 40), 18.0, 18.0)
	_zip(f, Vector3(-215, 23.5, 40), Vector3(-166, 22.3, 4), 18.0, 20.0)
	# things to vault on the wall-walk and the roofs (waist high: you go over without slowing)
	for z in [268.0, 168.0, 158.0, 120.0, 95.0, 70.0]:
		_vault(f, Vector3(-280, 18, z), Vector3(3.4, 1.0, 1.0))
	for p in [Vector3(-262, 18, 36), Vector3(-238, 18, 44), Vector3(-225, 18, 38)]:
		_vault(f, p, Vector3(1.4, 1.1, 1.4))
	# a run of roof sheds with gaps on the wing and gallery roofs: run along the top and
	# you leap each gap without pressing anything
	_parkour_course(f, Vector3(-190, 20, 70), Vector3(1, 0, 0), 7)
	_parkour_course(f, Vector3(-110, 20, -60), Vector3(1, 0, 0), 8)
	for p in [Vector3(-140, 20, 4), Vector3(-90, 20, -32), Vector3(-30, 20, -50), Vector3(-10, 20, -70)]:
		_vault(f, p, Vector3(1.3, 1.0, 1.3))
	# the wall-run gap between the west wing and the gallery
	_runwall(f, Vector3(-119, 22, -16), Vector3(1.0, 16, 10), Color(0.12, 0.45, 0.3))
	_runwall(f, Vector3(-160, 22, -16), Vector3(1.0, 16, 10), Color(0.12, 0.45, 0.3))
	# crates back up from the courtyard if you fall
	_ramp(f, Vector3(-122, 0, -11.2), Vector3(-1, 0, 0), 20.0)
	# a drum on the wing roof, for fun (and a quick way onto the bridge roof)
	_bouncer(f, Vector3(-90, 20, 50))
	_bouncer(f, Vector3(-40, 20, -50))
	# buttresses up the hall's north face from the gallery roof
	_ramp(f, Vector3(13, 20, -21.2), Vector3(1, 0, 0), 10.0, 20.0, 2.0)
	# banners hanging off the wall-walk
	for z in range(50, 300, 40):
		_bx(f, Vector3(0.1, 8, 3), Vector3(-277.9, 12, z), Plush.fabric(Color(0.12, 0.45, 0.3)), false)


func _build_wagon() -> void:
	wagon = Node3D.new()
	wagon.set_meta("keep", true)
	floors["bailey"].add_child(wagon)
	wagon.position = Vector3(0, 0, 545)
	var wood := _mat(Color(0.45, 0.3, 0.18))
	var bed := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.0, 1.0, 5.0)
	bed.mesh = bm
	bed.material_override = wood
	wagon.add_child(bed)
	bed.position.y = 1.2
	for i in 6:
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 1.1
		b.mesh = cm
		b.material_override = _mat(Color(0.4, 0.28, 0.16))
		wagon.add_child(b)
		b.position = Vector3(-0.7 + (i % 2) * 1.4, 2.25, -1.4 + (i / 2) * 1.4)
	for p in [Vector3(-1.6, 0.6, -1.6), Vector3(1.6, 0.6, -1.6), Vector3(-1.6, 0.6, 1.6), Vector3(1.6, 0.6, 1.6)]:
		var w := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.6
		wm.bottom_radius = 0.6
		wm.height = 0.2
		w.mesh = wm
		w.material_override = wood
		wagon.add_child(w)
		w.position = p
		w.rotation.z = PI * 0.5
	var lamp := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.2
	lm.height = 0.4
	lamp.mesh = lm
	lamp.material_override = _glow(Color(1.0, 0.75, 0.4), 4.0)
	wagon.add_child(lamp)
	lamp.position = Vector3(1.4, 2.6, -2.4)


# ---------- tests ----------

func run_test(folder: String) -> void:
	fight_test = OS.get_environment("SOFO_FIGHT") == "1"
	var tag := "C5"
	if cutaway:
		await _cutaway_shots(folder)
		return
	if OS.get_environment("SOFO_ARCHSHOTS") != "":
		await _arch_shots(folder)
		return
	if OS.get_environment("SOFO_PROPSHOTS") != "":
		await _prop_shots(folder)
		return
	if OS.get_environment("SOFO_FOLKSHOTS") != "":
		await _folk_shots(folder)
		return
	if OS.get_environment("SOFO_ROOMSHOTS") != "":
		await _room_shots(folder)
		return
	if OS.get_environment("SOFO_ROUTEPROBE") != "":
		await _route_probe()
		return
	if OS.get_environment("SOFO_SHOULDERSHOTS") != "":
		await _shoulder_shots(folder)
		return
	if OS.get_environment("SOFO_PERFROUTE") != "":
		await _perf_route()
		return
	await _t_wait(2.0)
	_t_shot(folder, tag, "01_climb")
	await heist.test(folder, tag)
	if OS.get_environment("SOFO_CAMSHOTS") != "":
		# pictures of the cams team only (in a window): the screens, the hacks, the tower's defence
		await _t_wait(2.0)
		await _cams_test(folder, tag)
		get_tree().quit()
		return
	if OS.get_environment("SOFO_CINESHOTS") != "" or OS.get_environment("SOFO_HEISTONLY") != "":
		get_tree().quit()
		return
	print("C5 stage=", stage, " team=", team_i, " player=", main.player.kit_id)
	# ---- the servants: cover, the jobs, eavesdropping, a tray, the intel
	switch_team(0)
	await _t_wait(1.5)
	_t_shot(folder, tag, "09_servants")
	print("C5 SERVANTS cover meta=", main.player.has_meta("servant"), " player=", main.player.kit_id)
	await _test_job("haneda", "chef")
	await _test_job("haneda", "tea")
	await _test_job("sheepy", "toast")
	await _test_job("snowy", "footman")
	await _test_job("snowy", "distract")
	for g in servants.GOSSIP:
		main.switch_to(main.toys.find(_toy("paddington")))
		var p = main.player
		p.global_position = g["at"] + Vector3(2.6, 0.2, 0.0)
		p.velocity = Vector3.ZERO
		var w := 0.0
		while not servants.heard.has(g["id"]) and w < 9.0:
			await _t_wait(0.25)
			w += 0.25
		print("C5 SERVANTS listened %s=%s after %.1fs cover=%.2f" % [g["id"], servants.heard.has(g["id"]), w, servants.cover.get("paddington", 0.0)])
		if g["id"] == "goldhorn":
			_t_shot(folder, tag, "10_eavesdrop")
	await _test_job("paddington", "tray")
	print("C5 SERVANTS carrying=", servants.carrying)
	await _test_job("paddington", "schedule")
	await _test_job("littlebright", "vent_key")
	print("C5 SERVANTS intel=%d/%d done=%s status=%s" % [servants.intel.size(), servants.INTEL.size(), jobs.get("servants_done", false), team_status(0)])
	# ---- the cams team: the screens, the hacks, defending the tower
	await _cams_test(folder, tag)
	# ---- the bell team: Hedwig into the vents and along the duct; the ballroom looped; the bomb
	switch_team(1)
	await _t_wait(1.0)
	await _test_job("hedwig", "hatch")
	await _t_wait(1.5)
	print("C5 BELL in_vents=", bell.in_vents, " y=%.1f" % main.player.global_position.y)
	var t0 := Time.get_ticks_msec()
	var stuck := await _bot_route([Vector3(57.4, bell.DUCT_Y, 60.0), Vector3(57.4, bell.DUCT_Y, -17.0), Vector3(30.0, bell.DUCT_Y, -17.6), Vector3(9.6, bell.DUCT_Y, -17.0), Vector3(9.0, bell.DUCT_Y, -12.2)])
	print("C5 BELL duct took %.0fs stuck=%d knocks=%d at=%s" % [(Time.get_ticks_msec() - t0) / 1000.0, stuck, bell.knocks, main.player.global_position])
	_t_shot(folder, tag, "13_duct")
	cams.looped["ballroom"] = 40.0
	await _t_hold("plant", 6.0)
	await _t_wait(6.0)
	print("C5 BELL planted=", bell.planted, " hedwig_at=", _toy("hedwig").global_position)
	_t_shot(folder, tag, "14_planted")
	main.switch_to(main.toys.find(_toy("edith")))
	await _test_job("edith", "sword")
	# Edith's shadow step, in the courtyard with its lights out
	main.player.global_position = Vector3(0, 0.2, 150)
	cams._lights_off("courtyard")
	main.camera_rig.yaw = 0.0
	await _t_wait(0.5)
	var from: Vector3 = main.player.global_position
	var ready: bool = pounce_ready()
	do_pounce()
	await _t_wait(0.3)
	print("C5 BELL sword=%s shadow_ready=%s stepped=%.1fm status=%s" % [bell.sword_taken, ready, from.distance_to(main.player.global_position), team_status(1)])
	cams._lights_on("courtyard")
	# ---- the Killers: a squad that gets through (the alarm), then three ambushes
	switch_team(2)
	await _t_wait(1.0)
	killers._send()
	for e in killers.squad:
		e.global_position = killers.ROUTE[-1] + Vector3(randf_range(-1, 1), 0.3, 1.0)
		e.patrol_i = e.patrol.size() - 1
	await _t_wait(1.5)
	print("C5 KILLERS alarm=", killers.alarm, " reached=", killers.reached)
	for n in 6:  # three to stop; one that slips past the bot just means another comes
		if killers.stopped >= 3:
			break
		killers.next_t = 0.0
		await _t_wait(1.0)
		var sq: Array = killers._alive()
		# the Killers wait at the first ambush mark and jump the squad as it passes
		var ft := 0.0
		for t in main.toys:
			t.global_position = killers.AMBUSH[0] + Vector3(randf_range(-2, 2), 0.3, 4.0)
			t.velocity = Vector3.ZERO
		while not killers._alive().is_empty() and ft < 120.0:
			await get_tree().physics_frame
			var d := get_physics_process_delta_time()
			ft += d
			var near = null
			for e in killers._alive():
				if near == null or e.global_position.distance_to(main.player.global_position) < near.global_position.distance_to(main.player.global_position):
					near = e
			if near != null and near.global_position.distance_to(main.player.global_position) < 30.0:
				_bot_fight(d, near)
		if n == 0:
			_t_shot(folder, tag, "15_ambush")
		for e in killers._alive():
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
		await _t_wait(1.0)
		print("C5 KILLERS squad %d took %.0fs stopped=%d cut=%s" % [n + 1, ft, killers.stopped, killers.cut])
	# ---- nine o'clock: the bell, Goldhorn, the duel
	var w2 := 0.0
	while stage != "pick" and w2 < 60.0:
		cine_skip = true
		await _t_wait(0.5)
		w2 += 0.5
	print("C5 FINALE stage=%s pick=%s sword=%s" % [stage, duel_pick.map(func(t): return t.kit_id), jobs.get("sword", false)])
	_t_shot(folder, tag, "16_pick")
	_start_duel()
	await _t_wait(1.0)
	_t_shot(folder, tag, "17_duel")
	if fight_test:
		await _fight_finale()
	else:
		for k in 60:
			await _t_wait(0.7)
			if gold != null and is_instance_valid(gold) and not gold_down:
				gold.parried()
				await _t_wait(0.15)
				gold.take_hit(gold.max_hp * 0.3, 0.0, Vector3.ZERO, true, {"quiet": true})
				var w := 0.0
				while is_instance_valid(gold) and gold.is_alive() and gold.is_staggered() and w < 8.0:
					await _t_wait(0.2)
					w += 0.2
			if stage != "duel":
				break
	print("C5 gold down=", gold_down, " phase=", gold_phase, " stage=", stage)
	while stage != "run":
		await _t_wait(0.5)
	_t_shot(folder, tag, "10_run")
	var t2 := Time.get_ticks_msec()
	var run_stuck := await _bot_route([Vector3(-50, 30, 90), Vector3(-50, 30, -10), Vector3(-50, 20, -30), Vector3(11.2, 20, -86.5),
		Vector3(11.2, 33, -108.8), Vector3(11.2, 33, -111.2), Vector3(-0.3, 40, -111.2), Vector3(1, 40, -106), Vector3(1, 40, -99)])
	print("C5 ROUTE collapse run took %.0fs stuck=%d catches=%d y=%.1f" % [(Time.get_ticks_msec() - t2) / 1000.0, run_stuck, fall_catch, main.player.global_position.y])
	await _test_use("dragon")
	await _t_wait(14.0)
	_t_shot(folder, tag, "11_end")
	print("C5 done stage=", stage, " unlocked=", FX.unlocked("chapter5"), " kills=", main.kills)
	get_tree().quit()


## The cams team in the test: the screens, every hack, guards coming to check on the tower
## (taken down from behind), and the tower lost and taken back.
func _cams_test(folder: String, tag: String) -> void:
	switch_team(3)
	main.switch_to(0)  # Rocket
	await _t_wait(1.5)
	print("C5 CAMS open=", cams.is_open, " player=", main.player.kit_id, " status=", team_status(3))
	if not cams.is_open:
		cams.open()
	await _t_wait(3.0)  # the thumbnails fill in
	_t_shot(folder, tag, "06a_cams_ballroom")
	for i in [0, 7, 3]:
		cams.set_live(i)
		await _t_wait(1.2)
	cams.set_live(5)
	await _t_wait(1.5)
	_t_shot(folder, tag, "06b_cams_kitchen")
	cams.act("tag")
	cams.act("power")
	cams.act("lights")
	cams.act("loop")
	await _t_wait(0.6)
	_t_shot(folder, tag, "06c_cams_hacks")
	cams.set_live(2)
	await _t_wait(0.5)
	cams.act("lock")
	print("C5 CAMS hacks=%d tags=%d lamps=%s looped=%s dark=%s locked=%.0f in_view=%d" % [cams.hacks, cams.tags, jobs.get("lamps", false), cams.looped.keys(), cams.dark.keys(), cams.locked, cams.guards_in_view().size()])
	# visitors: two guards walk up the tower
	cams.set_live(7)
	cams.send_check()
	await _t_wait(2.0)
	_t_shot(folder, tag, "06d_cams_visitors")
	cams.close()
	main.switch_to(main.toys.find(_toy("bruno")))
	await _bot_route([Vector3(-236.0, 14, -119.6)])
	var t0 := Time.get_ticks_msec()
	for e in cams.checkers.duplicate():
		var w := 0.0
		while is_instance_valid(e) and e.is_alive() and e.unaware and not (e.global_position.y > 13.0 and e.patrol_i >= 8) and w < 150.0:
			await _t_wait(0.5)
			w += 0.5
		if is_instance_valid(e):
			print("C5 CAMS checker up after %.0fs at %s step=%d lost=%s" % [w, e.global_position, e.patrol_i, cams.lost])
		await heist._sneak_takedown(e, [])
	print("C5 CAMS defence took %.0fs checking=%s lost=%s loud=%s" % [(Time.get_ticks_msec() - t0) / 1000.0, cams.checking(), cams.lost, loud.get("bailey", false)])
	_t_shot(folder, tag, "06e_tower_defended")
	# the tower lost, and taken back
	cams.send_check()
	for e in cams.checkers:
		e.global_position = cams.CHECK_ROUTE[-1] + Vector3(0, 0.2, 0)
		e.patrol_i = e.patrol.size() - 1
	await _t_wait(1.5)
	var was_lost: bool = cams.lost
	for e in cams.checkers:
		if is_instance_valid(e):
			e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
	await _t_wait(1.5)
	print("C5 CAMS lost=%s retaken=%s checks=%d" % [was_lost, not cams.lost, cams.checks])
	# back on the screens from another toy: the button is there and hands over to Rocket
	print("C5 CAMS reopen player=%s button=%s label=%s" % [main.player.kit_id, cams.can_open(), cams.button_label()])
	cams.open()
	print("C5 CAMS reopened=%s player=%s" % [cams.is_open, main.player.kit_id])
	if not cams.is_open:
		await _bot_route([heist.TOWER + Vector3(-4.8, heist.TOP, 0.0)])
		cams.open()
	# loop the ballroom, for Hedwig
	cams.set_live(4)
	cams.act("loop")
	print("C5 CAMS ballroom looped=", cams.looped.has("ballroom"))
	cams.close()


## Tests: drive the toy you're playing through world waypoints like a player would: steer
## toward each point, run, and press JUMP when it stops making progress. A point the bot
## can't reach in 20 s is skipped by teleporting (counted as stuck).
var t_zips := 0
var t_on_zip := false
var t_top_speed := 0.0
var t_wallruns := 0
var t_on_wall := false


## A picture just into each of the first wall-runs (SOFO_WRSHOT=1, in a window), then quit.
func _wr_shot(n: int) -> void:
	for k in [1, 2]:
		await _t_wait(0.25)
		_t_shot(OS.get_environment("SOFO_CHTEST"), "C5", "wallrun_%d_%d" % [n, k])
	if n >= 3:
		get_tree().quit()


func _bot_route(points: Array) -> int:
	var p = main.player
	var stuck := 0
	for wp in points:
		var target: Vector3 = wp
		var t := 0.0
		var still := 0.0
		var last: Vector3 = p.global_position
		var limit: float = 12.0 + (target - last).length() / 4.0  # long legs get longer
		while true:
			await get_tree().physics_frame
			var d := get_physics_process_delta_time()
			t += d
			var to: Vector3 = target - p.global_position
			var flat := Vector3(to.x, 0, to.z)
			if flat.length() < 0.9 and absf(to.y) < 1.4:
				break
			if t > limit:
				stuck += 1
				print("C5 STUCK going to ", target, " at ", p.global_position)
				var sb: Node = floors["bailey"].get_node_or_null("Solidified")
				if sb:
					for c in sb.get_children():
						if (c as Node3D).global_position.distance_to(p.global_position) < 3.5:
							print("   near: ", c.get_meta("src"), " at ", (c as Node3D).global_position, " size ", ((c as CollisionShape3D).shape as BoxShape3D).size)
				p.global_position = target + Vector3(0, 0.3, 0)
				p.velocity = Vector3.ZERO
				break
			main.camera_rig.yaw = atan2(-flat.x, -flat.z)
			p.move_input = Vector2(0, -1)
			if p.zip_u >= 0.0 and not t_on_zip:
				t_zips += 1
			t_on_zip = p.zip_u >= 0.0
			t_top_speed = maxf(t_top_speed, Vector2(p.velocity.x, p.velocity.z).length() if p.zip_u < 0.0 else 0.0)
			if p.wallrun_t > 0.0 and not t_on_wall:
				t_wallruns += 1
				if OS.get_environment("SOFO_WRSHOT") != "":
					_wr_shot(t_wallruns)
			t_on_wall = p.wallrun_t > 0.0
			# a player would fight past a guard standing in the way
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.is_alive() and (e.global_position - p.global_position).length() < 2.5:
					e.take_hit(999.0, 0.0, Vector3.ZERO, true, {"quiet": true})
			var moved: float = (p.global_position - last).length()
			last = p.global_position
			still = still + d if moved < d * 1.0 else 0.0
			if still > 0.5:
				p.press("jump")
				still = 0.0
	p.move_input = Vector2.ZERO
	return stuck


func _fight_finale() -> void:
	var t0 := assault_t
	var t := 0.0
	while not gold_down and t < 400.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		_bot_fight(d, gold)
		if gold != null and is_instance_valid(gold) and fmod(t, 10.0) < d:
			print("FIGHT t=%.0f wave=%d gold_hp=%.0f/%.0f posture=%.0f%% foes=%d downs=%d" % [assault_t - t0, wave, gold.hp, gold.max_hp, _posture() * 100.0, _area_enemies("hall").size(), everyone.filter(func(x): return x.is_down()).size()])
			var pl = main.player
			print("FIGHT   player=%s down=%s state=%d dist=%.1f fin=%s gold_state=%d gold_y=%.1f p_y=%.1f toys=%d" % [pl.kit_id, pl.is_down(), pl.state, (gold.global_position - pl.global_position).length(), pl.finisher_target, gold.state, gold.global_position.y, pl.global_position.y, main.toys.size()])
	print("FIGHT finale took %.0fs gold_down=%s" % [assault_t - t0, gold_down])
	for k in 10:
		_t_kill_all("hall")
		await _t_wait(1.0)
		if stage not in ["assault", "duel"]:
			break


## Pictures only (SOFO_FOLKSHOTS=1 SOFO_CHTEST=<folder>, in a window): close looks at the folk
## at work round the palace, two pictures a second apart at each place.
func _folk_shots(folder: String) -> void:
	AudioServer.set_bus_mute(0, true)
	while stage == "convoy" or stage == "climb":
		cine_skip = true
		await _t_wait(0.5)
	main.hud.visible = false
	main.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 55.0
	cam.make_current()
	var lit := DirectionalLight3D.new()
	add_child(lit)
	lit.rotation_degrees = Vector3(-55, 30, 0)
	lit.light_energy = 0.8
	for s in [["kitchen", Vector3(118, 3.2, 31), Vector3(126, 0.6, 40)], ["ballroom", Vector3(-30, 4.5, 80), Vector3(-45, 0.6, 70)],
			["study", Vector3(-118, 3.2, 30), Vector3(-130, 0.6, 42)], ["gallery", Vector3(-70, 3.2, -62), Vector3(-82, 0.6, -55)],
			["garden", Vector3(-30, 3.5, 132), Vector3(-20, 0.6, 145)], ["orchard", Vector3(-160, 3.5, 150), Vector3(-170, 0.6, 165)],
			["stable", Vector3(150, 3.5, 140), Vector3(165, 0.6, 152)], ["veg", Vector3(150, 3.5, -30), Vector3(160, 0.6, -48)],
			["drying", Vector3(215, 3.5, 12), Vector3(232, 0.6, 28)], ["market", Vector3(-100, 3.5, 300), Vector3(-100, 0.6, 318)],
			["training", Vector3(80, 3.5, 300), Vector3(95, 0.6, 318)], ["cellars", Vector3(-30, -12.5, 20), Vector3(-40, -15.4, 32)]]:
		cam.make_current()
		cam.global_position = s[1]
		cam.look_at(s[2])
		for k in 40:
			await get_tree().process_frame
		_t_shot(folder, "FOLK", s[0] + "_a")
		await _t_wait(1.2)
		_t_shot(folder, "FOLK", s[0] + "_b")
	print("C5 folk shots done")
	get_tree().quit()


## Minimap routes (SOFO_ROUTEPROBE=1, headless): a few walks through the palace, printed.
func _route_probe() -> void:
	var rf = main.hud.minimap.rf
	var t := 0.0
	while not rf.ready and t < 60.0:
		await _t_wait(0.5)
		t += 0.5
	print("ROUTE boxes=%d ramps=%d ready=%s after %.1fs" % [rf.boxes.size(), rf.ramps.size(), rf.ready, t])
	for pr in [["study->hall", Vector3(-175, 0, 45), Vector3(0, 0, 60)], ["kitchen->canteen", Vector3(110, 0, 30), Vector3(80, 0, 75)],
			["salon->archive", Vector3(-128, 0, 20), Vector3(-100, 0, 70)], ["courtyard->hall", Vector3(0, 0, 200), Vector3(0, 0, 60)],
			["map room->council", Vector3(-180, 0, 5), Vector3(-175, 0, 70)],
			["tower ground->control", Vector3(-218.5, 0, -80), Vector3(-244, 14, -120)], ["tower 7->control", Vector3(-221.2, 7, -110), Vector3(-244, 14, -120)]]:
		var t0 := Time.get_ticks_usec()
		var path: PackedVector3Array = rf.route(pr[1], pr[2])
		var length := 0.0
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
		var pts := []
		for q in path:
			pts.append("(%d,%d)" % [roundi(q.x), roundi(q.z)])
		print("ROUTE %s corners=%d len=%.0f straight=%.0f %d us: %s" % [pr[0], path.size(), length, pr[1].distance_to(pr[2]), Time.get_ticks_usec() - t0, " ".join(pts)])
	get_tree().quit()


## Pictures only (SOFO_SHOULDERSHOTS=1 SOFO_CHTEST=<folder>, in a window): the real play camera
## behind the toy in a handful of places, to judge how the shoulder view frames the game.
func _shoulder_shots(folder: String) -> void:
	AudioServer.set_bus_mute(0, true)
	while stage == "convoy" or stage == "climb":
		cine_skip = true
		await _t_wait(0.5)
	var p = main.player
	var rig = main.camera_rig
	for s in [["gate", Vector3(0, 2, 330), 0.0], ["courtyard", Vector3(0, 2, 220), 0.0], ["hall", Vector3(0, 2, 75), 0.0],
			["hall_side", Vector3(40, 2, 60), PI * 0.5], ["wing_corridor", Vector3(-100, 2, -40), PI * 0.5],
			["study", Vector3(-170, 2, 45), PI * 0.5], ["canteen", Vector3(80, 2, 75), PI * 0.5], ["kitchen", Vector3(115, 2, 35), 0.0]]:
		p.global_position = s[1]
		if "velocity" in p:
			p.velocity = Vector3.ZERO
		rig.yaw = s[2]
		rig.pitch = rig.PITCH
		rig.global_position = s[1] + Vector3(0, 1, 0)
		await _t_wait(1.6)
		_t_shot(folder, "C5", "sh_" + s[0])
	get_tree().quit()


## Pictures only (SOFO_ROOMSHOTS=1 SOFO_CHTEST=<folder>, in a window): the hand-designed rooms
## (rooms5.gd, heist5 control room) from the angles in design/plans, for review.
func _room_shots(folder: String) -> void:
	AudioServer.set_bus_mute(0, true)
	while stage == "convoy" or stage == "climb":
		cine_skip = true
		await _t_wait(0.5)
	main.hud.visible = false
	main.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 62.0
	var only := OS.get_environment("SOFO_ROOMONLY")
	for s in [["hall_overview", Vector3(0, 26, 97), Vector3(0, 0, 30)], ["hall_dance", Vector3(16, 6, 72), Vector3(0, 1, 40)],
			["hall_bar_buffet", Vector3(46, 5, 94), Vector3(54, 1, 55)], ["hall_orchestra", Vector3(-34, 5, 32), Vector3(-52, 1, 10)],
			["hall_throne", Vector3(0, 5, 22), Vector3(0, 3, -14)], ["hall_tables", Vector3(38, 4, 94), Vector3(26, 0.5, 72)],
			["wing_from_above", Vector3(132, 17, 58), Vector3(110, 0, 30)], ["wing_south_above", Vector3(182, 17, 72), Vector3(132, 0, 40)],
			["kitchen", Vector3(124, 2.6, 46), Vector3(102, 1, 22)], ["servery", Vector3(64, 4, 46), Vector3(92, 1, 24)],
			["canteen", Vector3(93, 4, 88), Vector3(70, 0.5, 62)], ["general", Vector3(150, 4.5, 87.5), Vector3(124, 1, 62)],
			["changing", Vector3(196, 4, 28), Vector3(170, 1, 2)], ["laundry", Vector3(196, 4.5, 88), Vector3(170, 0.5, 64)],
			["quarters", Vector3(150, 4, 16), Vector3(130, 0.5, -6)], ["corridor", Vector3(157, 2.2, 86), Vector3(157, 1.5, 20)],
			["control_a", Vector3(-227.5, 17.2, -103.5), Vector3(-244, 15.0, -114)], ["control_b", Vector3(-245.5, 17.4, -121.5), Vector3(-233, 14.5, -108)],
			["control_top", Vector3(-236, 19.6, -102.0), Vector3(-236, 14, -114)],
			["w_study", Vector3(-164.5, 4.5, 31.5), Vector3(-190, 1, 48)], ["w_library", Vector3(-152, 4.5, 28), Vector3(-190, 1, 18)],
			["w_council", Vector3(-152, 4.5, 86), Vector3(-180, 1, 70)], ["w_salon", Vector3(-121.5, 4.5, 30), Vector3(-134, 1, 0)],
			["w_secretary", Vector3(-151.5, 3.5, 32), Vector3(-160, 1, 55)], ["w_maproom", Vector3(-151, 4, 12), Vector3(-162, 1, -5)],
			["w_cards", Vector3(-137, 4, 30), Vector3(-145, 1, -5)], ["w_music", Vector3(-106, 4, 13), Vector3(-117, 1, -5)],
			["w_smoking", Vector3(-89, 4, 7), Vector3(-102, 1, -5)], ["w_gun", Vector3(-71, 4, 7), Vector3(-84, 1, -6)],
			["w_stacks", Vector3(-167, 4.5, 13), Vector3(-190, 1, -5)], ["w_ante", Vector3(-151, 3.5, 62), Vector3(-196, 1, 58)],
			["h_corner", Vector3(-46, 4, 88), Vector3(-58, 0.5, 97)], ["c_potting", Vector3(-84, 4, 244), Vector3(-96, 0.5, 254)],
			["w_billiards", Vector3(-64, 4.5, 30), Vector3(-90, 1, 14)], ["w_corridor", Vector3(-64, 2.5, 40), Vector3(-150, 1.5, 40)],
			["w_garden", Vector3(-116, 4.5, 86), Vector3(-140, 1, 56)], ["w_treasury", Vector3(-84, 4, 50), Vector3(-66, 1, 80)],
			["w_above", Vector3(-100, 17, 80), Vector3(-150, 0, 30)],
			["g_above", Vector3(-150, 19, -35), Vector3(-110, 0, -62)], ["g_maps", Vector3(-48, 7, -30), Vector3(-25, 1, -55)],
			["c_steps", Vector3(0, 12, 106), Vector3(0, 0, 180)], ["c_bandstand", Vector3(-38, 4, 170), Vector3(-60, 2, 180)],
			["c_parterre", Vector3(-48, 5, 112), Vector3(-65, 0, 130)]]:
		if only != "" and not str(s[0]).begins_with(only):
			continue
		cam.make_current()
		cam.global_position = s[1]
		cam.look_at(s[2])
		main.camera_rig.global_position = s[1]
		cull_eyes = [s[1]]
		_show_floor("bailey" if str(s[0]).begins_with("control") else ("roofs" if str(s[0]).begins_with("g_") else "hall"))
		for k in 50:
			await get_tree().process_frame
		_t_shot(folder, "ROOM", s[0])
	print("C5 room shots done")
	get_tree().quit()


## Pictures only (SOFO_ARCHSHOTS=1 SOFO_CHTEST=<folder>, in a window): the palace's buildings
## from outside: the portico, the wings, the gallery, the barracks, the towers, a roof edge.
func _arch_shots(folder: String) -> void:
	AudioServer.set_bus_mute(0, true)
	while stage == "convoy" or stage == "climb":
		cine_skip = true
		await _t_wait(0.5)
	main.hud.visible = false
	main.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 62.0
	var only := OS.get_environment("SOFO_ARCHONLY")
	for s in [["sentry_tower", Vector3(-192, 9, -88), Vector3(-236, 11, -112)], ["sentry_far", Vector3(-150, 30, -40), Vector3(-236, 10, -112)],
			["gate_out", Vector3(-14, 5, 445), Vector3(0, 7, 402)], ["wall_walk", Vector3(-277, 21.5, 250), Vector3(-280, 19.5, 190)],
			["guard_tower", Vector3(-262, 24, 220), Vector3(-288, 26, 200)], ["bailey_cars", Vector3(-50, 7, 300), Vector3(-28, 1, 335)],
			["market", Vector3(-118, 5, 300), Vector3(-150, 1.5, 330)],
			["glitch_roof", Vector3(4, 22.2, -50), Vector3(12, 20.5, -22)], ["glitch_roof2", Vector3(-20, 22.2, -45), Vector3(10, 20.5, -22)],
			["stair_wing", Vector3(-100, 7, -17), Vector3(-140, 10, -10)], ["stair_wall", Vector3(-266, 9, 312), Vector3(-277, 8, 288)],
			["bridge_roof", Vector3(-255, 23, 46), Vector3(-205, 19, 40)], ["stair_tower", Vector3(28, 30, -78), Vector3(11, 27, -100)],
			["portico", Vector3(0, 7, 150), Vector3(0, 13, 100)], ["wing_south", Vector3(150, 5, 135), Vector3(125, 10, 90)],
			["wing_close", Vector3(118, 3, 104), Vector3(135, 9, 90)], ["study_wing", Vector3(-110, 6, 135), Vector3(-140, 10, 90)],
			["gallery", Vector3(115, 6, -45), Vector3(80, 10, -60)], ["barracks", Vector3(-150, 6, 335), Vector3(-200, 7, 300)],
			["tower", Vector3(-262, 30, 322), Vector3(-288, 27, 300)], ["inner_gate", Vector3(30, 6, 310), Vector3(0, 14, 260)],
			["roof_edge", Vector3(150, 24, 70), Vector3(120, 20, 92)], ["overview", Vector3(60, 70, 280), Vector3(0, 10, 50)]]:
		if only != "" and not (s[0] as String).begins_with(only):
			continue
		cam.make_current()
		cam.global_position = s[1]
		cam.look_at(s[2])
		for k in 40:
			await get_tree().process_frame
		_t_shot(folder, "ARCH", s[0])
	print("C5 arch shots done")
	get_tree().quit()


## Pictures only (SOFO_PROPSHOTS=1 SOFO_CHTEST=<folder>, in a window): a close look at one
## of each kind of furniture and store the filler placed, from in front.
func _prop_shots(folder: String) -> void:
	AudioServer.set_bus_mute(0, true)
	while stage == "convoy" or stage == "climb":
		cine_skip = true
		await _t_wait(0.5)
	main.hud.visible = false
	main.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 60.0
	var want := {"shelves": 4, "dresser": 1, "cabinet": 1, "crates": 1, "table": 2, "sacks": 1, "barrels": 1,
		"veg_crates": 1, "pots": 1, "desk": 1, "book_piles": 1, "candelabra": 1, "bench": 1, "kegs": 1,
		"wash_tubs": 1, "stall": 2, "dummy": 1, "weapon_rack": 1, "side_table": 1, "pedestal": 2}
	var got := {}
	for st in life.fill.sites:
		var kind: String = st["kind"]
		var one: String = kind + "_" + st["f"]
		if not want.has(kind) or got.has(one):
			continue
		got[one] = 1
		var p: Vector3 = st["p"]
		var b := Basis(Vector3.UP, st["yaw"])
		cam.make_current()
		cam.global_position = p + b * Vector3(1.4, 2.2, -4.2)
		cam.look_at(p + Vector3(0, 0.9, 0))
		for k in 30:
			await get_tree().process_frame
		_t_shot(folder, "PROP", one)
	# the wall furniture Chapter 5 has no room for (Chapters 2 and 4 use it): a test row far out
	# on its own floor and light, wall at -z, fronts facing +z
	var fl = life.fill
	fl.cur_area = -1
	life.groups = {}
	life.bit_groups = {}
	life.model_groups = {}
	life.smoke = []
	var row := [["books", 2.8], ["jars", 2.6], ["kegs", 2.8], ["dresser", 2.4], ["cabinet", 2.0], ["side_table", 2.0], ["pedestal", 1.0], ["table", 3.0], ["desk", 2.4], ["bench", 2.2], ["stall", 3.2]]
	var base := Vector3(0, 0, -420)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 30)
	ground.mesh = pm
	add_child(ground)
	ground.global_position = base + Vector3(20, 0, 0)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-50, 20, 0)
	for i in row.size():
		var c := base + Vector3(i * 4.0, 0, 0)
		var what: String = row[i][0]
		var w: float = row[i][1]
		match what:
			"books", "jars", "kegs": fl._shelves("hall", c, 0.0, w, what)
			"dresser": fl._dresser("hall", c, 0.0, w)
			"cabinet": fl._cabinet("hall", c, 0.0, w)
			"side_table": fl._side_table("hall", c, 0.0, w)
			"pedestal": fl._pedestal("hall", c, 0.0)
			"table": fl._table("hall", c, 0.0, "food")
			"desk": fl._desk("hall", c, 0.0)
			"bench": fl._bench("hall", c, 0.0)
			"stall": fl._stall("hall", c, 0.0)
	life._flush()
	for i in row.size():
		var c := base + Vector3(i * 4.0, 0, 0)
		cam.make_current()
		cam.global_position = c + Vector3(0.8, 2.0, 4.2)
		cam.look_at(c + Vector3(0, 1.0, 0))
		for k in 20:
			await get_tree().process_frame
		_t_shot(folder, "PROP", "wall_%s" % row[i][0])
	print("C5 prop shots done ", got)
	get_tree().quit()


## Pictures only (SOFO_CUTAWAY=1 with SOFO_CHTEST=<folder>, in a window): the palace from the air
## with the roofs off, then the cellars seen through the ground (the near plane cuts it away).
func _cutaway_shots(folder: String) -> void:
	AudioServer.set_bus_mute(0, true)
	for id in pieces:
		pieces[id]["node"].visible = false
	main.hud.visible = false
	main.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	for mi in life.all_mmis:
		mi.visibility_range_end = 0.0  # show every crowd from up here
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000.0
	cam.make_current()
	var lit := DirectionalLight3D.new()  # a soft daylight so the rooms read from above
	add_child(lit)
	lit.rotation_degrees = Vector3(-60, 30, 0)
	lit.light_energy = 1.2
	await _t_wait(3.0)
	for s in [["01_whole_palace", Vector3(230, 430, 520), Vector3(-10, 0, 140), 50.0, 0.05],
			["02_hall_and_wings", Vector3(60, 190, 230), Vector3(0, 0, 40), 50.0, 0.05],
			["03_hall_close", Vector3(25, 75, 120), Vector3(0, 0, 30), 55.0, 0.05],
			["04_cellars", Vector3(0, 210, 41), Vector3(0, -16, 40), 38.0, 211.5],
			["05_bailey_gate", Vector3(-150, 160, 470), Vector3(0, 0, 320), 50.0, 0.05]]:
		cam.fov = s[3]
		cam.near = s[4]
		cam.global_position = s[1]
		if s[0] == "04_cellars":
			cam.rotation = Vector3(-PI * 0.5, 0, 0)
		else:
			cam.look_at(s[2])
		for k in 20:
			await get_tree().process_frame
		_t_shot(folder, "C5", s[0])
	print("C5 cutaway done")
	get_tree().quit()


## Which kinds of thing the draws go to: hides each kind in turn and prints the drop.
func _perf_split() -> void:
	var kinds := {"folk": [], "life": [], "merged": [], "lights": [], "chars": [], "other": []}
	for n in find_children("*", "Node3D", true, false):
		if not (n as Node3D).is_visible_in_tree():
			continue
		if n is Light3D and not (n is DirectionalLight3D):
			kinds["lights"].append(n)
		elif n is CharacterBody3D:
			kinds["chars"].append(n)
		elif n is MultiMeshInstance3D and (n as GeometryInstance3D).material_override == life._folk_mat:
			kinds["folk"].append(n)
		elif n is MultiMeshInstance3D and life.all_mmis.has(n):
			kinds["life"].append(n)
		elif n is MeshInstance3D and n.get_parent() != null and (n.get_parent().get_parent() == self or n.get_parent().name.begins_with("Room_")) and not _has_char_parent(n):
			kinds["merged"].append(n)
		elif n is GeometryInstance3D and not _has_char_parent(n):
			kinds["other"].append(n)
	var line := "  split:"
	for k in kinds:
		for n in kinds[k]:
			if is_instance_valid(n):
				n.visible = false
		for i in 5:
			await get_tree().process_frame
		var dc := 0
		for i in 20:
			await get_tree().process_frame
			dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		line += " %s(%d)=-%d" % [k, kinds[k].size(), 0]
		line = line.trim_suffix("-0") + str(dc / 20)
		for n in kinds[k]:
			if is_instance_valid(n):
				n.visible = true
	print(line)


func _has_char_parent(n: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != self:
		if p is CharacterBody3D:
			return true
		p = p.get_parent()
	return false


## Frame cost along the roof route (SOFO_PERFROUTE=1 SOFO_CHTEST=<folder>, in a window): stands
## the roof team's toy at each point, looks along the route, and prints draw calls and triangles.
func _perf_route() -> void:
	AudioServer.set_bus_mute(0, true)
	while stage == "convoy" or stage == "climb":
		cine_skip = true
		await _t_wait(0.5)
	var p = main.player
	var pts := [["wall top", Vector3(-279.6, 18, 290), PI], ["wall-walk", Vector3(-280, 18, 160), PI], ["bridge", Vector3(-240, 18, 41), -PI * 0.5],
		["wing roof", Vector3(-160, 20, 30), -PI * 0.6], ["wall-run", Vector3(-120, 20, -8), PI], ["gallery roof", Vector3(-60, 20, -40), -PI * 0.7],
		["hall roof", Vector3(0, 30.4, 93), PI], ["ballroom", Vector3(0, 0, 90), PI], ["courtyard", Vector3(0, 0, 200), PI], ["bailey", Vector3(0, 0, 360), PI],
		["kitchen", Vector3(80, 0, 40), -PI * 0.5], ["study", Vector3(-80, 0, 40), PI * 0.5], ["orchard", Vector3(-140, 0, 175), PI * 0.5],
		["stable yard", Vector3(140, 0, 175), -PI * 0.5], ["veg garden", Vector3(150, 0, -55), -PI * 0.5], ["market", Vector3(-60, 0, 330), PI * 0.5],
		["training", Vector3(60, 0, 330), -PI * 0.5], ["cellars", Vector3(54, -16, 78), PI * 0.75], ["garden", Vector3(-40, 0, 150), -PI * 0.3]]
	for pt in pts:
		p.global_position = pt[1] + Vector3(0, 0.2, 0)
		p.velocity = Vector3.ZERO
		main.camera_rig.yaw = pt[2]
		main.camera_rig.global_position = p.global_position + Vector3(0, 1, 0)
		for k in 30:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var dc := 0
		var prims := 0
		for k in 60:
			await get_tree().process_frame
			dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("PERF %-12s draws=%4d tris=%7d frame=%.1fms" % [pt[0], dc / 60, prims / 60, (Time.get_ticks_usec() - t0) / 60000.0])
		if OS.get_environment("SOFO_PERFSPLIT") != "":
			await _perf_split()
		var shots := OS.get_environment("SOFO_CHTEST")
		if shots != "":
			_t_shot(shots, "PERF", pt[0].replace(" ", "_"))
		if pt[0] in ["wing roof", "gallery roof"]:
			_perf_breakdown()
	get_tree().quit()


func _perf_breakdown() -> void:
	var cam := get_viewport().get_camera_3d()
	var planes := cam.get_frustum()
	var by := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n
		if not g.is_visible_in_tree():
			continue
		var box: AABB = g.global_transform * g.get_aabb()
		var inside := true
		for pl in planes:
			var c := box.get_center()
			var e := box.size * 0.5
			var r := absf(pl.normal.x) * e.x + absf(pl.normal.y) * e.y + absf(pl.normal.z) * e.z
			if pl.distance_to(c) > r:
				inside = false
				break
		if not inside:
			continue
		if g.visibility_range_end > 0.0 and cam.global_position.distance_to(box.get_center()) > g.visibility_range_end + box.size.length() * 0.5:
			continue
		var owner := "static"
		var q: Node = g
		while q:
			if q.has_method("receive_hit") and q.has_method("revive"):
				owner = "toy " + str(q.get("kit_id"))
				break
			if q.has_method("take_hit") and q.has_method("alert"):
				owner = "enemy"
				break
			q = q.get_parent()
		if g is MultiMeshInstance3D:
			owner = "multimesh"
		if owner == "static":
			var mo = g.get("material_override")
			var why: String = ("flat" if String(g.name).contains("Flat") else ("tex " + (mo.albedo_texture.resource_name if mo is StandardMaterial3D and mo.albedo_texture else ("fabric" if mo is StandardMaterial3D and mo.rim_enabled else str(mo.get_class()) if mo else "none")))) if (String(g.name).contains("Merged") or String(g.name).contains("Flat")) else ("keep" if g.has_meta("keep") or (g.get_parent() and g.get_parent().has_meta("keep")) else ("nomat" if g.get("material_override") == null else ("multi" if g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).mesh.get_surface_count() != 1 else "other")))
			owner = "static/" + why + ("" if why.begins_with("tex") or why == "flat" or why.begins_with("fabric") or why.begins_with("Shader") else " " + String(g.get_parent().name).left(14))
		var key := owner + (" +shadow" if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "")
		by[key] = by.get(key, 0) + 1
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	for k in keys.slice(0, 30):
		print("   ", k, ": ", by[k])


## Only the toy you're playing casts a real shadow: squadmates' and soldiers' shadows were
## another hundred draw calls a frame on the roofs.
var shadow_cd := 0.0
var shadow_owner = null

func _shadows_tick(delta: float) -> void:
	shadow_cd -= delta
	if shadow_cd > 0.0:
		return
	shadow_cd = 0.5
	var p = main.player
	for t in everyone:
		var want: bool = t == p
		if not t.has_meta("far_off"):
			t.set_meta("far_off", true)
			for n in t.find_children("*", "GeometryInstance3D", true, false):
				(n as GeometryInstance3D).visibility_range_end = 90.0  # a toy 90 m off is a few pixels
		if t.get_meta("shadow_on", true) == want:
			continue
		t.set_meta("shadow_on", want)
		for n in t.find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.has_meta("shadow_off"):
			e.set_meta("shadow_off", true)
			for n in e.find_children("*", "GeometryInstance3D", true, false):
				(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				(n as GeometryInstance3D).visibility_range_end = 110.0


## Spotted where the cams have looped the feed: he can still fight, but nobody comes to help.
func on_spotted(e) -> void:
	if e.has_meta("squad"):
		for m in killers.squad:
			if is_instance_valid(m) and m.is_alive() and m.unaware:
				m.alert()
		main.hud.show_banner("AMBUSH!", "Drop the squad before it reaches the hall", 1.8)
		return
	if stage == "infiltrate" and cams and cams.covered(e.global_position):
		main.hud.show_banner("SPOTTED!", "The feed's looped: nobody's coming. Drop him.", 2.0)
		if reflex and reflex_cd <= 0.0:
			_reflex()
		return
	super.on_spotted(e)


func _trainee(f: String, rank: int) -> void:
	if cams and cams.locked > 0.0:
		return
	super._trainee(f, rank)


# ---------- the stroke of nine (the finale) ----------

## Every team's part done (the servants' intel, the bomb in the bell, the road cut): nine o'clock.
func _check_finale() -> void:
	if stage != "infiltrate":
		return
	if jobs.get("servants_done", false) and jobs.get("bomb_planted", false) and jobs.get("killers_done", false):
		_stroke_of_nine()


## The king climbs the dais and lifts the hammer... and Goldhorn sees the wire.
func _stroke_of_nine() -> void:
	stage = "nine"
	if cams.is_open:
		cams.close()
	await get_tree().create_timer(1.5).timeout
	radio("DRAGON", "Everyone's done their bit. It's nine o'clock. Into the hall, everyone, and look like you belong.", 4.0, true)
	await get_tree().create_timer(3.0).timeout
	await _fade(true)
	for f in floors:
		for e in _area_enemies(f):
			e.queue_free()
	for z in zones:
		z["cleared"] = true
	_rekindle_all()
	# the squad in the hall: servants by the tables, the Killers and Edith by the doors; the
	# tower team stays at the screens, Vanilia at the gate
	var k := 0
	for t in everyone:
		if t.kit_id in ["rocket", "rudolph", "snorlax", "bruno", "vanilia"]:
			continue
		t.reparent(floors["hall"])
		if t.is_down():
			t.revive(0.8)
		t.global_position = Vector3(-14.0 + (k % 6) * 5.6, 0.2, 14.0 + (k / 6) * 5.0)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = null
		k += 1
	team_i = -1
	_show_floor("hall")
	main.toys = everyone.filter(func(t): return t.kit_id not in ["rocket", "rudolph", "snorlax", "bruno", "vanilia"])
	if main.player:
		main.player.controlled = false
		main.player.move_input = Vector2.ZERO
	main.player = null
	main.switch_to(0)
	cine_skip = false
	cine_cam = Camera3D.new()
	cine_cam.far = 900.0
	add_child(cine_cam)
	cine_cam.make_current()
	main.hud.cinema = true
	await _fade(false)
	_shot(Vector3(0, 6, 30), Vector3(0, 3, -12), 50.0, null, null, Vector3(0, -0.4, -2.0))
	await _say("KING GRUMBOLD", "My friends! My powder! My PARTY! At the stroke of nine, as every year... the Great Bell!", 4.5)
	var tw := create_tween()
	tw.tween_property(king, "global_position", bell.BELL + Vector3(-2.4, 0, 1.8), 2.5)
	_shot(bell.BELL + Vector3(-8, 4, 10), bell.BELL + Vector3(0, 3, 0), 45.0)
	await _cine_wait(2.6)
	await _say("KING GRUMBOLD", "Hmm-hm. Hammer, please.", 2.2)
	gold = _named(_soldier("hall", 3, bell.BELL + Vector3(3.2, 0, 3.0), "melee", GREEN), "CHAMPION GOLDHORN", Color(1.0, 0.85, 0.45))
	gold.face_yaw = PI * 0.75
	gold.process_mode = Node.PROCESS_MODE_DISABLED  # he waits for the duel
	_shot(bell.BELL + Vector3(6, 2.5, 7), bell.BELL + Vector3(2.5, 1.6, 2.0), 40.0)
	await _say("GOLDHORN", "Majesty, wait. There's a wire inside the bell.", 3.0)
	await _say("GOLDHORN", "...and new servants. A great many new servants. SEIZE THEM!", 3.5)
	main.hud.cinema = false
	main.camera_rig.cam.make_current()
	cine_cam.queue_free()
	cine_cam = null
	_open_pick()


# ---------- picking the two who face Goldhorn ----------

func _open_pick() -> void:
	stage = "pick"
	duel_pick = [_toy("ellen"), _toy("edith")]
	main.hud.mode = "pick"
	main.hud.release_all_touches()
	main.hud.show_banner("WHO FACES GOLDHORN?", "Pick two · everyone else holds the doors", 3.0)
	if jobs.get("sword", false):
		radio("EDITH", "And he's looking for his sword. Oh dear. He'll have to make do with a candlestick.", 4.0)


var pick_rects: Array = []  # [Rect2, toy or "fight"]


func draw_pick(h, sz: Vector2) -> void:
	var u: float = h.u
	pick_rects.clear()
	h.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.02, 0.05, 0.72))
	h._text(Vector2(0, 70 * u), "WHO FACES CHAMPION GOLDHORN?", int(30 * u), Color(1.0, 0.85, 0.45), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	h._text(Vector2(0, 104 * u), "Pick two. Everyone else holds the doors." + ("  (He has no sword: Edith took it.)" if jobs.get("sword", false) else ""), int(16 * u), Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	var cols := 4
	var cw := 230.0 * u
	var chh := 58.0 * u
	var gap := 12.0 * u
	var x0: float = sz.x * 0.5 - (cols * cw + (cols - 1) * gap) * 0.5
	var y0: float = 140.0 * u
	for i in main.toys.size():
		var t = main.toys[i]
		var r := Rect2(Vector2(x0 + (i % cols) * (cw + gap), y0 + (i / cols) * (chh + gap)), Vector2(cw, chh))
		var on: bool = duel_pick.has(t)
		h._panel(r, Color(0.4, 0.3, 0.08, 0.92) if on else Color(0.06, 0.06, 0.12, 0.9), Color(1.0, 0.85, 0.45) if on else Color(0.4, 0.42, 0.5), 12 * u, 2.5 if on else 1.5)
		h.draw_circle(r.position + Vector2(24 * u, chh * 0.5), 10 * u, h._el_color_of(t))
		h._text(r.position + Vector2(44 * u, chh * 0.5 + 6 * u), t.display_name(), int(18 * u), Color(1, 1, 1) if on else Color(0.8, 0.82, 0.88))
		if on:
			h._text(r.position + Vector2(0, chh * 0.5 + 6 * u), "✓  ", int(18 * u), Color(1.0, 0.85, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, cw)
		pick_rects.append([r, t])
	var rows := int(ceil(main.toys.size() / float(cols)))
	var fr := Rect2(Vector2(sz.x * 0.5 - 130 * u, y0 + rows * (chh + gap) + 20 * u), Vector2(260 * u, 60 * u))
	var ready := duel_pick.size() == 2
	h._panel(fr, Color(0.55, 0.12, 0.08, 0.95) if ready else Color(0.2, 0.2, 0.25, 0.8), Color(1.0, 0.6, 0.4) if ready else Color(0.5, 0.5, 0.55), -1.0, 2.5)
	h._label(fr, "FIGHT!" + ("" if h.show_touch else "  (Enter)"), int(24 * u), Color(1, 1, 1) if ready else Color(0.6, 0.6, 0.65))
	pick_rects.append([fr, "fight"])


func pick_tap(p: Vector2) -> void:
	for pr in pick_rects:
		if not (pr[0] as Rect2).has_point(p):
			continue
		if pr[1] is String:
			if duel_pick.size() == 2:
				_start_duel()
			return
		var t = pr[1]
		if duel_pick.has(t):
			duel_pick.erase(t)
		else:
			duel_pick.append(t)
			if duel_pick.size() > 2:
				duel_pick.pop_front()
		SFX.play("ui_select")
		return


func pick_key(k: int) -> void:
	if (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE) and duel_pick.size() == 2:
		_start_duel()


# ---------- the duel ----------

func _start_duel() -> void:
	main.hud.mode = "action"
	stage = "duel"
	duel = duel_pick.duplicate()
	var others: Array = main.toys.filter(func(t): return not duel.has(t))
	# the two face him by the bell; the rest go to the three doors
	var doors := [Vector3(0, 0, 90), Vector3(-50, 0, 40), Vector3(50, 0, 40)]
	for i in others.size():
		var t = others[i]
		t.global_position = doors[i % 3] + Vector3((i / 3) * 1.6 - 1.6, 0.2, 0)
		t.velocity = Vector3.ZERO
	for i in duel.size():
		duel[i].global_position = bell.BELL + Vector3(-2.0 + i * 4.0, 0.2, 9.0)
		duel[i].velocity = Vector3.ZERO
		duel[i].face_yaw = 0.0
	main.toys = duel
	main.allies = others  # the door guards come for them too
	if main.player:
		main.player.controlled = false
	main.player = null
	main.switch_to(0)
	main.camera_rig.yaw = 0.0
	main.camera_rig.global_position = main.player.global_position + Vector3(0, 1, 0)
	king.global_position = Vector3(0, 1.0, -13)
	# Goldhorn: posture first (Sekiro), four breaks; weaker without his sword
	gold.max_hp *= 4.0 * (0.65 if jobs.get("sword", false) else 1.0)
	gold.hp = gold.max_hp
	gold.stagger_max = 540.0 * (0.8 if jobs.get("sword", false) else 1.0)  # a duel of two: about two minutes for a player
	gold.hp_floor = gold.hp
	gold.finish_bite = 1.0
	if jobs.get("sword", false):
		gold.damage *= 0.6
		_named(gold, "GOLDHORN (WITH A CANDLESTICK)", Color(1.0, 0.85, 0.45))
	gold.died.connect(func(_e): _gold_beaten())
	gold.set_meta("boss_ring", 6.0)
	gold.add_to_group("boss_ring")
	gold.process_mode = Node.PROCESS_MODE_INHERIT
	brawl = true
	assault_t = 0.0
	wave_cd = 0.0
	main.hud.show_banner("CHAMPION GOLDHORN", "%s and %s · break his posture: PARRY, hit heavy" % [duel[0].display_name(), duel[1].display_name()], 3.0)
	radio("GOLDHORN", "Forty years the king's sword. Never once knocked down.", 3.5, true)
	radio("ELLEN", "Parry him, hit him heavy, break his posture, THEN finish him. Four times. Everyone else: hold those doors!", 5.0)
	_objective(team_status(0))


func _duel_tick(delta: float) -> void:
	assault_t += delta
	_gold_tick()
	if gold_down:
		if stage == "duel":
			_bell_boom()
		return
	# guards pour in at the doors while the duel lasts: the others hold them
	wave_cd -= delta
	if wave_cd <= 0.0:
		wave_cd = 4.0
		var n := _area_enemies("hall").size() - 1
		if n < 6:
			var doors := [Vector3(0, 0, 96), Vector3(-56, 0, 40), Vector3(56, 0, 40)]
			for i in 3:
				var d: Vector3 = doors[(i + int(assault_t)) % 3]
				_soldier("hall", 0, d + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), "ranged" if i == 2 else "melee", GREEN)


## Goldhorn staggers back into the bell, it swings, the clapper hits Rudolph's bomb: BOOM.
func _bell_boom() -> void:
	stage = "fall"
	main.allies = []
	await get_tree().create_timer(1.2).timeout
	radio("GOLDHORN", "Forty years... and beaten by... toys...", 3.0, true)
	var bt := create_tween()
	bt.tween_property(bell.bell, "rotation:x", 0.45, 0.5).set_trans(Tween.TRANS_SINE)
	bt.tween_property(bell.bell, "rotation:x", -0.35, 0.7).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.4).timeout
	SFX.play("ui_order", 6.0)
	radio("KING GRUMBOLD", "...DONNNG?", 1.5, true)
	await get_tree().create_timer(1.6).timeout
	FX.big_moment(Color(1.0, 0.6, 0.3))
	FX.shake(1.2)
	for k in 8:
		FX.burst(bell.BELL + Vector3(randf_range(-8, 8), randf_range(1, 8), randf_range(-6, 6)), "fire", k < 2)
	SFX.at("el_fire", bell.BELL, 6.0)
	bell.bell.visible = false
	king.visible = false
	radio("RUDOLPH", "HO HO HO! That's the loudest note that bell ever played!", 3.5, true)
	radio("DRAGON", "The dome's coming down! Up through the skylight, everyone, to the bell tower!", 4.0)
	await get_tree().create_timer(3.0).timeout
	_escape()



## Tests: hold USE on a spot (teleported next to it) for up to `secs`.
func _t_hold(id: String, secs: float) -> void:
	for s in spots:
		if s["id"] == id:
			main.player.global_position = s["pos"] + Vector3(0.6, 0.1, 0.0)
	await get_tree().create_timer(0.3).timeout
	main.hud.use_held = true
	var t := 0.0
	while t < secs:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var done := false
		for s in spots:
			if s["id"] == id:
				done = s["finished"]
		if done:
			break
	main.hud.use_held = false
	print("held ", id, " %.1fs prompt='%s'" % [t, prompt_text])


func _exit_tree() -> void:
	Perf.pbr = false  # the other chapters keep their own surfaces until they get theirs
