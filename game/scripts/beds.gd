extends Node3D
## The flying beds of Glenwood castle: one for every soft toy, all in one great room under the moon dome (Gabriel, 2027-01-01: "all soft toys sleep
## together in beds which can zoom around and connect with each other"). Left alone they drift through patterns overhead and couple up, head to foot;
## at night the toys are in them. Ride your own, and every bed you fly close to hooks on behind you.

const RADIUS := 17.0
const LINK := 2.36  # from the middle of one bed to the middle of the next, coupled
const REACH := 2.9  # how close a bed has to come to hook on
const TOP := 9.0
const ZOOM := 15.0
const QUILTS := [Color(0.16, 0.24, 0.44), Color(0.20, 0.36, 0.28), Color(0.56, 0.25, 0.20), Color(0.72, 0.56, 0.30), Color(0.50, 0.24, 0.40), Color(0.30, 0.46, 0.52), Color(0.78, 0.50, 0.50), Color(0.66, 0.62, 0.54)]
const SHAPES := ["rings", "ring", "star", "raft", "moon", "eight"]
const NAMES := {"rings": "TWO RINGS", "ring": "ONE GREAT RING", "star": "A STAR", "raft": "ONE ENORMOUS BED", "moon": "A CRESCENT MOON", "eight": "A FIGURE OF EIGHT"}

var ch  # roam.gd
var beds: Array = []  # {id, pos, yaw, vel, toy, train (place in your train, or -1)}
var mm: Array = []
var t := 0.0
var shape := 0
var shape_t := 30.0
var riding := false
var yaw := 0.0
var speed := 0.0
var up_v := 0.0
var zoom_t := 0.0
var trail: Array = []  # where your bed has been: [Vector3, yaw], newest first, a hand's breadth apart
var seat: Node3D  # what the camera follows
var parked: StaticBody3D
var auto := Vector2.INF  # the test's hands
var called := false


func _init(chapter) -> void:
	ch = chapter
	name = "Beds"


func build() -> void:
	position = Manor.BEDS
	for id in ch.main.ToyScript.KITS:
		if not id in ["knight", "sailor", "guard"]:
			beds.append({"id": id, "pos": Vector3.ZERO, "yaw": 0.0, "vel": Vector3.ZERO, "toy": null, "train": -1})
	for part in ["bed", "bed_quilt"]:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = part == "bed_quilt"
		m.mesh = Manor.mesh(part)
		m.instance_count = beds.size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = Bank.material()
		mi.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 16, 40))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("keep", true)
		add_child(mi)
		mm.append(m)
	for i in beds.size():
		mm[1].set_instance_color(i, (QUILTS[(i * 5 + i / 8) % QUILTS.size()] as Color).srgb_to_linear())
		var s := _slot(i)
		beds[i]["pos"] = s[0]
		beds[i]["yaw"] = s[1]
	seat = Node3D.new()
	add_child(seat)
	parked = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(1.4, 1.1, 2.3)
	cs.position.y = 0.55
	parked.add_child(cs)
	add_child(parked)
	_place_mine()
	_draw()


const HOME := Vector3(4.2, 0.0, 11.0)  # where your own bed waits, by the lift


func mine() -> int:
	for i in beds.size():
		if beds[i]["id"] == ch.main.player.kit_id:
			return i
	return 0


func _place_mine() -> void:
	parked.position = HOME
	parked.rotation.y = 0.5


## Where bed i belongs in the pattern of the moment: [position, yaw].
func _slot(i: int) -> Array:
	var n := beds.size()
	var what: String = SHAPES[shape]
	if called:
		what = "raft"
	var turn := t * 0.10
	var lay := func(c: Vector3, along: Vector3) -> Array:
		return [c, atan2(-along.x, -along.z)]
	match what:
		"rings":
			var inner := i < 10
			var k := i if inner else i - 10
			var m := 10 if inner else n - 10
			var a := TAU * k / m + (turn * 1.6 if inner else -turn)
			var r := 7.0 if inner else 13.0
			var d := Vector3(sin(a), 0, cos(a))
			return lay.call(d * r + Vector3(0, 4.4 + 0.4 * sin(a * 2.0 + t * 0.5) if inner else 3.0 + 0.3 * sin(a * 3.0 - t * 0.4), 0), Vector3(cos(a), 0, -sin(a)) * (1.0 if inner else -1.0))
		"ring":
			var r := n * LINK / TAU
			var a := TAU * i / n + turn
			return lay.call(Vector3(sin(a) * r, 3.6 + 0.5 * sin(a * 2.0 + t * 0.3), cos(a) * r), Vector3(cos(a), 0, -sin(a)))
		"star":
			var arm := i % 7
			var k := i / 7
			var a := TAU * arm / 7.0 + turn * 0.7
			var d := Vector3(sin(a), 0, cos(a))
			return lay.call(d * (4.6 + k * LINK) + Vector3(0, 3.4 + 0.18 * k, 0), d)
		"raft":
			var col := i % 7
			var row := i / 7
			var rows := ceili(n / 7.0)
			var b := Basis(Vector3.UP, turn * 0.5)
			return lay.call(b * Vector3((col - 3) * 1.44, 0, (row - (rows - 1) * 0.5) * LINK) + Vector3(0, 3.3 + 0.12 * sin(t * 0.6), 0), b * Vector3.FORWARD)
		"moon":  # two arcs that meet at the tips
			var outer := i < 16
			var k := i if outer else i - 16
			var m := 16 if outer else n - 16
			var span := 2.05 if outer else 1.62
			var a := lerpf(-span, span, (k + (0.0 if outer else 0.5)) / (m - (1.0 if outer else 0.0)))
			var c := Vector3(0, 3.6, 0) if outer else Vector3(0, 3.6, 3.9)
			var r := 9.2 if outer else 7.9
			var b := Basis(Vector3.UP, turn * 0.6)
			return lay.call(b * Vector3(sin(a) * r, 0, -cos(a) * r) + b * c + Vector3(0, 0.25 * sin(a * 2.0 + t * 0.4), 0), b * Vector3(cos(a), 0, sin(a)))
		_:  # round and round a figure of eight, over and under itself
			var g := func(s: float) -> Vector3:
				return Vector3(sin(s) * 13.6, 3.9 + 1.25 * sin(s * 0.5 + PI * 0.25), sin(s * 2.0) * 7.0)
			var s := TAU * i / n + t * 0.16
			return lay.call(g.call(s), g.call(s + 0.02) - g.call(s - 0.02))


func night() -> bool:
	return ch.day.is_night()


## At night the toys are in bed. Only so many real ones: the rest have the covers pulled right up.
func _tuck() -> void:
	var on := night() and is_visible_in_tree()
	var room := 8 if ch.main.lite else 16
	for i in beds.size():
		var b: Dictionary = beds[i]
		var want: bool = on and room > 0 and not ch.main.toys.any(func(q): return q.kit_id == b["id"]) and b["id"] != "dragon"
		if want:
			room -= 1
		if want and b["toy"] == null:
			var n := Portraits.make(ch.main.ToyScript.KITS[b["id"]])
			n.set_meta("keep", true)
			add_child(n)
			var mdl: Node3D = n.get_child(0)
			mdl.rotation.x = PI * 0.5
			mdl.position = Vector3(0, 0.62, -0.42)
			mdl.scale *= 0.92
			b["toy"] = n
		elif not want and b["toy"] != null:
			(b["toy"] as Node3D).queue_free()
			b["toy"] = null


var _tuck_t := 0.0


func tick(delta: float) -> void:
	if not is_visible_in_tree() and not riding:
		return
	t += delta
	_tuck_t -= delta
	if _tuck_t <= 0.0:
		_tuck_t = 1.0
		_tuck()
	shape_t -= delta
	if shape_t <= 0.0:
		shape_t = 34.0
		shape = (shape + 1) % SHAPES.size()
	var me := mine()
	if riding:
		_fly(beds[me], delta)
	for i in beds.size():
		var b: Dictionary = beds[i]
		if riding and i == me:
			continue
		var goal: Array
		var quick := 3.2
		if b["train"] >= 0:
			goal = _behind((b["train"] + 1) * LINK)
			quick = 9.0
		elif i == me:
			goal = [HOME + Vector3(0, 0.05 + 0.03 * sin(t * 1.3), 0), 0.5]
		else:
			goal = _slot(i)
		var to: Vector3 = goal[0] - b["pos"]
		var want := (to * quick).limit_length(22.0 if b["train"] >= 0 else 7.5)
		b["vel"] = (b["vel"] as Vector3).lerp(want, 1.0 - exp(-(14.0 if b["train"] >= 0 else 2.6) * delta))
		b["pos"] += b["vel"] * delta
		var v: Vector3 = b["vel"]
		var face: float = goal[1]
		if to.length() > 1.6 and Vector2(v.x, v.z).length() > 1.0:
			face = atan2(-v.x, -v.z)
		b["yaw"] = lerp_angle(b["yaw"], face, 1.0 - exp(-5.0 * delta))
	_draw()


func _draw() -> void:
	for i in beds.size():
		var b: Dictionary = beds[i]
		var v: Vector3 = b["vel"]
		var bank := 0.0 if riding and i == mine() else clampf(v.rotated(Vector3.UP, -float(b["yaw"])).x * 0.03, -0.3, 0.3)
		if riding and i == mine():
			bank = lean
		var xf := Transform3D(Basis(Vector3.UP, b["yaw"]) * Basis(Vector3.BACK, -bank), b["pos"])
		for m in mm:
			m.set_instance_transform(i, xf)
		if b["toy"] != null:
			(b["toy"] as Node3D).transform = xf


# ---------- riding ----------

var lean := 0.0
var _steer := 0.0


func start() -> void:
	riding = true
	called = false
	var b: Dictionary = beds[mine()]
	yaw = b["yaw"]
	speed = 0.0
	up_v = 3.2
	zoom_t = 0.0
	trail = [[b["pos"], yaw]]
	(parked.get_child(0) as CollisionShape3D).disabled = true
	var k := 0
	for m in ch.main.toys:
		m.velocity = Vector3.ZERO
		m.move_input = Vector2.ZERO
		m.process_mode = Node.PROCESS_MODE_DISABLED
		if m != ch.main.player:  # your squad hop into theirs and come along
			for i in beds.size():
				if beds[i]["id"] == m.kit_id:
					beds[i]["train"] = k
					k += 1
	var rig = ch.main.camera_rig
	seat.position = b["pos"]
	rig.target = seat
	rig.drive = 1.0
	rig.yaw = yaw
	rig.pitch = -0.36
	SFX.play("ui_order")


func stop() -> void:
	riding = false
	for b in beds:
		b["train"] = -1
	(parked.get_child(0) as CollisionShape3D).disabled = false
	beds[mine()]["vel"] = Vector3.ZERO
	for i in ch.main.toys.size():
		var m = ch.main.toys[i]
		m.process_mode = Node.PROCESS_MODE_INHERIT
		m.rotation = Vector3.ZERO
		m.velocity = Vector3.ZERO
		m.global_position = global_position + HOME + Vector3(-2.2 - i * 0.9, 0.15, 1.2 + i * 0.3)
	var rig = ch.main.camera_rig
	rig.target = ch.main.player
	rig.drive = 0.0
	rig.pitch = -0.22


func linked() -> int:
	return beds.filter(func(b): return b["train"] >= 0).size()


func _wheel() -> Vector2:
	if auto != Vector2.INF:
		return auto
	var v: Vector2 = ch.main.player.move_input
	for q in [[KEY_A, KEY_LEFT, Vector2(-1, 0)], [KEY_D, KEY_RIGHT, Vector2(1, 0)], [KEY_W, KEY_UP, Vector2(0, -1)], [KEY_S, KEY_DOWN, Vector2(0, 1)]]:
		if Input.is_physical_key_pressed(q[0]) or Input.is_physical_key_pressed(q[1]):
			v += q[2]
	return v.limit_length(1.0)


func _fly(b: Dictionary, delta: float) -> void:
	var w := _wheel()
	zoom_t = maxf(zoom_t - delta, 0.0)
	var top := ZOOM if zoom_t > 0.0 else TOP * clampf(-w.y * 1.25, -0.3, 1.0)
	if zoom_t <= 0.0 and absf(w.x) > 0.3 and w.y <= 0.2:
		top = maxf(top, TOP * 0.45)
	speed = move_toward(speed, top, delta * (26.0 if zoom_t > 0.0 else 11.0))
	_steer = lerpf(_steer, clampf(w.x, -1.0, 1.0), 1.0 - exp(-7.0 * delta))
	yaw -= _steer * delta * 2.5
	lean = _steer * 0.38 * clampf(speed / TOP, 0.0, 1.0)
	var at: Vector3 = b["pos"]
	var vel := Vector3(-sin(yaw), 0, -cos(yaw)) * speed
	up_v = lerpf(up_v, clampf((1.5 - at.y) * 0.5, -1.1, 1.1), 1.0 - exp(-1.3 * delta))  # it likes to float at head height
	at += (vel + Vector3(0, up_v, 0)) * delta
	var flat := Vector2(at.x, at.z)
	var edge := RADIUS - maxf(0.0, at.y - 8.5) * 1.1  # the dome closes in above
	if flat.length() > edge:  # slide along the wall, and come round with it
		var n := flat.normalized()
		flat = n * edge
		var along := Vector2(-n.y, n.x)
		if along.dot(Vector2(vel.x, vel.z)) < 0.0:
			along = -along
		yaw = lerp_angle(yaw, atan2(-along.x, -along.y), 1.0 - exp(-5.0 * delta))
	if at.y < 4.4 and Vector2(flat.x, flat.y - 16.9).length() < 2.6:  # round the lift
		flat = Vector2(0, 16.9) + (flat - Vector2(0, 16.9)).normalized() * 2.6
	at = Vector3(flat.x, clampf(at.y, 0.3, 11.5), flat.y)
	b["pos"] = at
	b["yaw"] = yaw
	if at.distance_to(trail[0][0]) > 0.2:
		trail.push_front([at, yaw])
		if trail.size() > 420:
			trail.pop_back()
	# hook up
	var n := linked()
	var tail: Vector3 = at if n == 0 else _behind(n * LINK)[0]
	for i in beds.size():
		var o: Dictionary = beds[i]
		if o["train"] >= 0 or i == mine():
			continue
		if minf((o["pos"] as Vector3).distance_to(at), (o["pos"] as Vector3).distance_to(tail)) < REACH:
			_hook(o, n)
			break
	# everyone aboard goes where their bed goes
	_sit(ch.main.player, b)
	for m in ch.main.toys:
		if m != ch.main.player:
			for o in beds:
				if o["id"] == m.kit_id:
					_sit(m, o)
	seat.position = at
	ch.main.camera_rig.yaw = lerp_angle(ch.main.camera_rig.yaw, yaw, 1.0 - exp(-4.0 * delta))


func _sit(toy, b: Dictionary) -> void:
	toy.global_transform = Transform3D(Basis(Vector3.UP, b["yaw"]), global_position + b["pos"] + Vector3(0, 0.66, 0) + Basis(Vector3.UP, b["yaw"]) * Vector3(0, 0, 0.15))


func _hook(o: Dictionary, n: int) -> void:
	o["train"] = n
	ch._refresh_objective()
	SFX.play("block", -6.0, 0.1)
	var who: String = ch.main.ToyScript.KITS[o["id"]]["name"]
	ch.pop("%s hooked on · %d linked" % [who.capitalize(), n + 2], Color(1.0, 0.85, 0.5))
	FX.puff(global_position + o["pos"], Color(1.0, 0.86, 0.5), 10, 0.05)
	if n + 2 == beds.size():
		ch.main.hud.show_banner("THE WHOLE HOUSEHOLD", "All %d beds in one line" % beds.size(), 3.5)
		SFX.play("ui_order")


## The place on your trail that far behind you.
func _behind(dist: float) -> Array:
	var last: Vector3 = beds[mine()]["pos"]
	var left := dist
	for q in trail:
		var d := last.distance_to(q[0])
		if d >= left:
			return [last.lerp(q[0], left / maxf(d, 0.001)), q[1]]
		left -= d
		last = q[0]
	var e: Array = trail[-1]
	return [(e[0] as Vector3) + Vector3(sin(e[1]), 0, cos(e[1])) * left, e[1]]


func press(what: String) -> void:
	ch._refresh_objective.call_deferred()
	match what:
		"zoom":
			if zoom_t <= 0.2:
				zoom_t = 1.5
				SFX.play("dodge", -2.0)
		"up":
			up_v = 4.6
			SFX.play("ui_tap", -4.0)
		"call":  # everybody hooks on at once; again, and they all let go
			if linked() >= beds.size() - 1:
				for b in beds:
					b["train"] = -1
				SFX.play("ui_back", -4.0)
			else:
				var n := linked()
				for i in beds.size():
					if i != mine() and beds[i]["train"] < 0:
						beds[i]["train"] = n
						n += 1
				SFX.play("ui_order")
				ch.main.hud.show_banner("ALL ABOARD", "%d beds, one line" % beds.size(), 2.4)
		"off":
			ch.games.stop()


func objective() -> String:
	return "%d of %d beds linked" % [linked() + 1, beds.size()]


func _buttons(sz: Vector2, k: float) -> Dictionary:
	return {"zoom": [Vector2(sz.x - 118.0 * k, sz.y - 92.0 * k), 50.0 * k], "up": [Vector2(sz.x - 232.0 * k, sz.y - 62.0 * k), 36.0 * k],
		"call": [Vector2(sz.x - 210.0 * k, sz.y - 158.0 * k), 34.0 * k], "off": [Vector2(sz.x - 112.0 * k, sz.y - 200.0 * k), 30.0 * k]}


const WORDS := {"zoom": "ZOOM", "up": "RISE", "call": "ALL", "off": "GET OFF"}


func touched(p: Vector2, sz: Vector2) -> bool:
	if p.x < sz.x * 0.5 or p.y < sz.y * 0.25:
		return false
	var b := _buttons(sz, ch.main.hud.pk)
	for id in b:
		if p.distance_to(b[id][0]) < float(b[id][1]) * 1.15:
			press(id)
			return true
	return false


func key(code: int) -> bool:
	var what: String = {KEY_J: "zoom", KEY_SHIFT: "zoom", KEY_SPACE: "up", KEY_K: "call", KEY_E: "off"}.get(code, "")
	if what == "":
		return false
	press(what)
	return true


func draw(hud, sz: Vector2) -> void:
	var u: float = hud.u
	if t < 0.0:
		return
	if hud.show_touch:
		var b := _buttons(sz, hud.pk)
		for id in b:
			hud.draw_circle(b[id][0], b[id][1], Color(0.06, 0.08, 0.14, 0.72))
			hud.draw_arc(b[id][0], b[id][1], 0, TAU, 40, Color(0.90, 0.74, 0.42), 2.5 * u, true)
			var s := int((17.0 if id == "zoom" else 12.0) * u)
			var label: String = WORDS[id] if id != "call" or linked() < beds.size() - 1 else "LET GO"
			hud._text(b[id][0] + Vector2(-60 * u, s * 0.36), label, s, hud.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 120 * u)
	else:
		hud._text(Vector2(0, sz.y - 30 * u), "WASD fly · J zoom · SPACE rise · K call every bed · E get off", int(15 * u), hud.SUB, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
