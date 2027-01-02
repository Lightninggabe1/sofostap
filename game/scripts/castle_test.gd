extends RefCounted
## Checks Glenwood castle from the inside (SOFO_LEVEL=glenwood SOFO_PART=f): walk everywhere from the front door, and fly the beds.
var ch
var ok: Callable
const CELL := 0.5


func _init(chapter, say: Callable) -> void:
	ch = chapter
	ok = say


## Everywhere a toy can get to on foot from `from`: cell -> height.
func flood(from: Vector3) -> Dictionary:
	var sp: PhysicsDirectSpaceState3D = ch.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.34
	body.height = 1.1
	q.shape = body
	q.collision_mask = 1
	var been := {}
	var todo: Array = [[Vector2i(roundi(from.x / CELL), roundi(from.z / CELL)), from.y]]
	while not todo.is_empty():
		var c: Array = todo.pop_back()
		var key := Vector3i(c[0].x, roundi(c[1] / 3.0), c[0].y)
		if been.has(key):
			continue
		var at := Vector3(c[0].x * CELL, c[1], c[0].y * CELL)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.75, 0), at - Vector3(0, 0.8, 0), 1)
		ray.hit_from_inside = false
		var hit := sp.intersect_ray(ray)
		if hit.is_empty() or absf(hit["position"].y - c[1]) > 0.62:
			continue
		at.y = hit["position"].y
		q.transform = Transform3D(Basis(), at + Vector3(0, 0.55 + 0.34, 0))
		if not sp.intersect_shape(q, 1).is_empty():
			continue
		been[key] = at.y
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			todo.append([c[0] + d, at.y])
	return been


func run() -> void:
	var t0 := Time.get_ticks_msec()
	await ch.enter_castle()
	print("CASTLE built and entered in ", Time.get_ticks_msec() - t0, " ms")
	await ch._t_wait(0.4)
	var p = ch.main.player
	ok.call(ch.in_castle and ch.castle.visible and not ch.floors[ch.F].visible and absf(p.global_position.y - Manor.O.y) < 1.0, "in through the great doors, standing in the Moon Hall")
	for o in ch.main.toys:  # a friend right beside you at the door: the button is still the door's
		if o != p:
			o.global_position = p.global_position + Vector3(0.9, 0.1, 0)
	ch.still_t = 5.0
	ch.calm = 1.0
	await ch._t_wait(0.3)
	ok.call(ch.hug_with != null and ch.prompt != null and ch.prompt["id"] != "hug", "a friend close by doesn't take the door's button")
	var been := flood(p.global_position)
	var up: Dictionary = flood(Manor.O + Vector3(3, 18.1, -72.0))
	var tip: Dictionary = flood(Manor.at(0, 139, 25.1))
	been.merge(up)
	been.merge(tip)
	ch.castle.open_club(true)
	await ch._t_wait(0.3)
	been.merge(flood(Manor.at(0, 139, 25.1)))
	if OS.get_environment("SOFO_MAP") != "":  # the heights reached on the stairs, as a picture in letters
		for z in range(-95, -74):
			var line := ""
			for x in range(-28, 29):
				var best := -1.0
				for l in range(-67, -62):
					best = maxf(best, been.get(Vector3i(x, l, roundi((z + Manor.O.z) / CELL)), -999.0) - Manor.O.y)
				line += "." if best < -0.5 else str(int(best))
			print("MAP %d %s" % [z, line])
	var per := {}
	for k in been:
		var at := Vector3(k.x * CELL, been[k] + 0.5, k.z * CELL)
		var id: String = ch.castle.room_at(at)
		per[id] = int(per.get(id, 0)) + 1
	var shut := []
	for id in Manor.ROOMS:
		var v: Array = Manor.ROOMS[id]
		var area: float = (v[3] - v[1]) * (v[4] - v[2])
		var n: float = int(per.get(id, 0)) * CELL * CELL
		print("CASTLE %-10s %4d of %4d m2 walkable" % [id, n, area])
		if n < area * 0.3:
			shut.append(id)
	ok.call(shut.is_empty(), "every room can be walked to%s" % ("" if shut.is_empty() else ": not " + ", ".join(shut)))
	var far := []
	var n_spots := 0
	for s in ch.spots:
		var id: String = s["id"]
		var at: Vector3 = s["pos"]
		if at.y > -100.0:
			continue
		n_spots += 1
		var near := false
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				for dy in [-1, 0, 1]:
					near = near or been.has(Vector3i(roundi(at.x / CELL) + dx, roundi(at.y / 3.0) + dy, roundi(at.z / CELL) + dz))
		if not near:
			far.append(id)
	ok.call(far.is_empty() and n_spots > 20, "all %d things to press can be reached%s" % [n_spots, "" if far.is_empty() else ": not " + ", ".join(far)])
	await beds()
	await ch.leave_castle()
	await ch._t_wait(0.4)
	ok.call(not ch.in_castle and ch.floors[ch.F].visible and p.global_position.y > -1.0 and not ch.day.indoors, "out again into the fresh air")


func beds() -> void:
	var b = ch.castle.beds
	await ch.travel_to(Manor.O + Manor.BEDS + Vector3(0, 0.1, 13.5), 0.0)
	await ch._t_wait(0.5)
	ok.call(b.beds.size() >= 25, "%d beds under the dome" % b.beds.size())
	# left alone they couple up exactly
	b.shape = 1
	b.shape_t = 99.0
	await ch._t_wait(7.0)
	var off := 0.0
	for i in b.beds.size():
		if i != b.mine():
			off = maxf(off, (b.beds[i]["pos"] as Vector3).distance_to(b._slot(i)[0]))
	ok.call(off < 0.9, "they fall into line (%.2f m out at worst)" % off)
	ch.games.start_beds()
	await ch._t_wait(0.3)
	ok.call(ch.games.kind == "beds" and b.riding, "up you get")
	b.auto = Vector2(0.55, -1.0)
	var t := 0.0
	while t < 14.0 and b.linked() < 8:
		await ch._t_wait(0.5)
		t += 0.5
	ok.call(b.linked() >= 4, "fly close and they hook on: %d" % b.linked())
	b.press("call")
	await ch._t_wait(4.0)
	ok.call(b.linked() == b.beds.size() - 1, "call them all: %d in one line" % (b.linked() + 1))
	var worst := 0.0
	var inside := 0.0
	for q in b.beds:
		if q["train"] >= 0:
			worst = maxf(worst, (q["pos"] as Vector3).distance_to(b._behind((q["train"] + 1) * b.LINK)[0]))
		inside = maxf(inside, Vector2(q["pos"].x, q["pos"].z).length())
	ok.call(worst < 1.2 and inside < 18.2, "the line holds together (%.2f m) inside the walls (%.1f m)" % [worst, inside])
	b.auto = Vector2.INF
	ch.games.stop()
	await ch._t_wait(0.4)
	ok.call(not b.riding and ch.main.player.process_mode == Node.PROCESS_MODE_INHERIT and absf(ch.main.player.global_position.y - Manor.O.y - Manor.BEDS.y) < 1.5 and ch.main.camera_rig.target == ch.main.player, "and down you get")
