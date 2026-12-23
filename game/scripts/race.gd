extends Node
## A Papillon race in free roam: a hovering butterfly car you drive yourself, three laps against the
## other two toys in your squad. It goes by itself; you steer, brake, flutter (a hop) and boost.
## Flowers on the track fill your nectar and a boost drinks a third of it. The tall golden ones need a flutter.
## One of roam_games.gd's games. A track is a row in TRACKS: a loop of points, flowers by metres along it.
## Who may drive: everyone for now. The law (over 16) waits for the toys' ages from Gabriel.

const LAPS := 3
const TOP := 17.0
const BOOST := 25.0
const HOVER := 0.45
const PAY := [60, 35, 15]
const COLS := [Color(1.0, 0.45, 0.62), Color(0.35, 0.62, 1.0), Color(1.0, 0.72, 0.25)]
const TRACKS := {
	"glenwood": {"id": "fields", "name": "Glenwood Fields", "post": Vector3(-6.5, 0, 47.0), "start": 24.0,
		"pts": [Vector2(0, 28), Vector2(0, 46), Vector2(3.0, 61), Vector2(0.5, 73), Vector2(3, 88), Vector2(16, 100), Vector2(34, 96), Vector2(50, 90), Vector2(66, 98), Vector2(82, 95),
			Vector2(88, 84), Vector2(88, 72), Vector2(88, 54), Vector2(88, 36), Vector2(86, 22), Vector2(74, 13), Vector2(56, 13), Vector2(38, 11), Vector2(20, 11), Vector2(6, 16)],
		"flowers": [44, 48, 52, 88, 92, 96, 128, 132, 136, 186, 190, 194, 232, 236, 240, 268, 272, 276], "tall": [66, 150, 214, 256]},
}

var ch  # roam.gd
var track: Dictionary = {}
var curve: Curve3D
var length := 0.0
var cars: Array = []  # {id, body, art, wings, s (metres raced), lane, col, boost_t, place}
var host: Node3D  # everything that's only there during the race
var flowers: Array = []  # {node, pos, tall, back (seconds until it's open again)}
var count := 0.0
var t := 0.0
var nectar := 1.0
var speed := 0.0
var yaw := 0.0
var steer := 0.0
var vel := Vector3.ZERO
var up_v := 0.0
var lost_t := 0.0
var bump_t := 0.0
var end_t := 0.0
var auto := Vector2.INF  # the test's hands on the wheel


func _init(chapter) -> void:
	ch = chapter


static func here(kingdom: String) -> bool:
	return TRACKS.has(kingdom)


func build() -> void:
	track = TRACKS[ch.kingdom()]
	curve = Curve3D.new()
	curve.bake_interval = 0.5
	var p: Array = track["pts"]
	for i in p.size() + 1:
		var a: Vector2 = p[posmod(i - 1, p.size())]
		var b: Vector2 = p[i % p.size()]
		var c: Vector2 = p[(i + 1) % p.size()]
		var way := (c - a).normalized()
		curve.add_point(Vector3(b.x, 0, b.y), Vector3(-way.x, 0, -way.y) * a.distance_to(b) * 0.33, Vector3(way.x, 0, way.y) * b.distance_to(c) * 0.33)
	length = curve.get_baked_length()
	# one parked by the start, so you can see what it is before you race it
	var parked := papillon(COLS[0])
	ch.floors[ch.F].add_child(parked)
	parked.set_meta("keep", true)
	parked.global_position = ch.origin[ch.F] + track["post"] + Vector3(-1.6, HOVER, 1.4)
	parked.rotation.y = -2.2


func point(s: float) -> Vector3:
	return ch.origin[ch.F] + curve.sample_baked(fposmod(s, length), true)


func way(s: float) -> Vector3:
	return (point(s + 0.6) - point(s - 0.6)).normalized()


# ---------- the car ----------

static func _wing(outline: Array, mat: Material, parent: Node3D, lift := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(1, outline.size() - 1):
		for q in [outline[0], outline[i], outline[i + 1]]:
			st.add_vertex(Vector3(q.x, lift, q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _paint(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m


## A plush butterfly you sit in. It faces -z like the toys do. Its wing pivots are in the "wings" meta.
static func papillon(col: Color) -> Node3D:
	var n := Node3D.new()
	var body := _paint(col.darkened(0.12))
	var trim := _paint(Color(0.98, 0.93, 0.84))
	var dark := _paint(Color(0.2, 0.14, 0.26))
	Plush.blob(n, body, Vector3(0, 0.12, 0.05), Vector3(0.52, 0.34, 1.05), 18)
	Plush.blob(n, trim, Vector3(0, 0.3, 0.12), Vector3(0.44, 0.24, 0.58), 16)  # the padded rim of the seat
	Plush.blob(n, dark, Vector3(0, 0.36, 0.1), Vector3(0.34, 0.2, 0.44), 14)
	Plush.blob(n, body, Vector3(0, 0.26, -0.92), Vector3(0.34, 0.3, 0.32), 16)  # its head
	for side in [-1.0, 1.0]:
		Plush.blob(n, _paint(Color(1.0, 0.95, 0.7), 1.6), Vector3(side * 0.17, 0.32, -1.16), Vector3(0.09, 0.09, 0.06), 10)  # headlamp eyes
		var feeler := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.012
		cy.bottom_radius = 0.022
		cy.height = 0.5
		cy.radial_segments = 6
		feeler.mesh = cy
		feeler.material_override = dark
		feeler.position = Vector3(side * 0.2, 0.7, -1.04)
		feeler.rotation = Vector3(-0.5, 0, side * -0.45)
		n.add_child(feeler)
		Plush.blob(n, trim, Vector3(side * 0.31, 0.93, -1.17), Vector3(0.06, 0.06, 0.06), 8)
	var wings: Array = []
	var pale := _paint(col.lerp(Color.WHITE, 0.62), 0.25)
	var full := _paint(col, 0.3)
	for side in [-1.0, 1.0]:
		var piv := Node3D.new()
		piv.position = Vector3(side * 0.42, 0.3, 0.0)
		n.add_child(piv)
		var fore := [Vector2(0, -0.1), Vector2(0.3, -0.75), Vector2(0.85, -1.0), Vector2(1.3, -0.85), Vector2(1.36, -0.4), Vector2(1.0, 0.05), Vector2(0.4, 0.16)]
		var hind := [Vector2(0, 0.05), Vector2(0.5, 0.14), Vector2(0.95, 0.3), Vector2(1.06, 0.7), Vector2(0.78, 1.05), Vector2(0.4, 0.95), Vector2(0.12, 0.5)]
		for w in [fore, hind]:
			_wing(w.map(func(q): return Vector2(q.x * side, q.y)), full, piv)
			var mid := Vector2.ZERO
			for q in w:
				mid += q / w.size()
			for lift in [0.02, -0.02]:
				_wing(w.map(func(q): return Vector2((mid.x + (q.x - mid.x) * 0.62) * side, mid.y + (q.y - mid.y) * 0.62)), pale, piv, lift)
		piv.set_meta("side", side)
		wings.append(piv)
	n.set_meta("wings", wings)
	Plush.add_ground_shadow(n, 0.9)
	return n


func _flap(c: Dictionary, fast: float) -> void:
	c["beat"] = float(c.get("beat", 0.0)) + fast
	for w in (c["art"] as Node3D).get_meta("wings"):
		w.rotation.z = float(w.get_meta("side")) * (0.38 + sin(c["beat"]) * 0.32)


# ---------- a race ----------

func start() -> void:
	var F: String = ch.F
	host = Node3D.new()
	host.set_meta("keep", true)
	ch.floors[F].add_child(host)
	_edges()
	for s in track["flowers"]:
		_flower(float(s), false)
	for s in track["tall"]:
		_flower(float(s), true)
	for i in 6:
		_arch(float(track["start"]) + length * i / 6.0, i == 0)
	var ids: Array = [ch.main.player]
	for m in ch.main.toys:
		if m != ch.main.player:
			ids.append(m)
	for i in ids.size():
		var toy = ids[i]
		toy.velocity = Vector3.ZERO
		toy.move_input = Vector2.ZERO
		toy.visible = false
		toy.process_mode = Node.PROCESS_MODE_DISABLED
		var body := CharacterBody3D.new()
		body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		body.collision_layer = 0
		body.collision_mask = 1 if i == 0 else 0
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.6
		cs.shape = sh
		cs.position.y = 0.35
		body.add_child(cs)
		host.add_child(body)
		var art := papillon(COLS[i % COLS.size()])
		body.add_child(art)
		var who: Node3D = ch.still_toy(toy.kit_id, art, Vector3.ZERO, 0.0)
		who.position = Vector3(0, 0.12, 0.12)
		who.scale = Vector3.ONE * 0.92
		var s: float = float(track["start"]) - (4.0 if i == 0 else 1.6)
		var lane: float = [0.0, -2.3, 2.3][i % 3]
		cars.append({"id": toy, "body": body, "art": art, "s": s, "lane": lane, "home": lane, "col": COLS[i % COLS.size()], "boost_t": 0.0, "next_boost": randf_range(6.0, 11.0), "pace": [1.0, 1.06, 1.0][i % 3], "place": i + 1, "v": 0.0, "done": 0.0})
		var w := way(s)
		body.global_position = point(s) + Vector3(-w.z, 0, w.x) * lane + Vector3(0, HOVER, 0)
		body.rotation.y = atan2(-w.x, -w.z)
	yaw = cars[0]["body"].rotation.y
	speed = 0.0
	vel = Vector3.ZERO
	up_v = 0.0
	nectar = 1.0
	t = 0.0
	lost_t = 0.0
	end_t = 0.0
	count = 3.6
	var rig = ch.main.camera_rig
	rig.target = cars[0]["body"]
	rig.drive = 1.0
	rig.yaw = yaw
	rig.pitch = -0.2
	SFX.play("ui_order")


func stop() -> void:
	for m in ch.main.toys:
		m.visible = true
		m.process_mode = Node.PROCESS_MODE_INHERIT
	var at: Vector3 = ch.origin[ch.F] + track["post"] + Vector3(2.0, 0.1, 0)
	for i in ch.main.toys.size():
		var m = ch.main.toys[i]
		m.global_position = at + Vector3(0 if m == ch.main.player else 0.6 * i, 0, 0.0 if m == ch.main.player else 1.4 + i * 0.7)
	if host:
		host.queue_free()
	host = null
	cars.clear()
	flowers.clear()
	var rig = ch.main.camera_rig
	rig.target = ch.main.player
	rig.drive = 0.0
	rig.pitch = -0.22


## Petals floating just above the wheat along both sides of the track, pink on the left and blue on the right.
func _edges() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.16
	s.radial_segments = 8
	s.rings = 4
	mm.mesh = s
	var n := int(length / 2.4)
	mm.instance_count = n * 2
	for i in n:
		var at := length * i / n
		var p := point(at)
		var w := way(at)
		for k in 2:
			var side := -1.0 if k == 0 else 1.0
			mm.set_instance_transform(i * 2 + k, Transform3D(Basis.IDENTITY, p + Vector3(-w.z, 0, w.x) * side * 3.6 + Vector3(0, 1.3, 0)))
			mm.set_instance_color(i * 2 + k, Color(1.0, 0.5, 0.75) if k == 0 else Color(0.5, 0.8, 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = Vector3.ZERO


func _arch(s: float, first: bool) -> void:
	var n := Node3D.new()
	host.add_child(n)
	n.global_position = point(s)
	var w := way(s)
	n.rotation.y = atan2(-w.x, -w.z)
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.5
	tm.outer_radius = 3.75
	tm.rings = 28
	tm.ring_segments = 6
	mi.mesh = tm
	mi.rotation.x = PI * 0.5
	mi.material_override = _paint(Color(1.0, 0.8, 0.35) if first else Color(0.72, 0.5, 1.0), 0.5)
	n.add_child(mi)
	if first:
		var l := Label3D.new()
		l.text = "START"
		l.font_size = 120
		l.outline_size = 24
		l.pixel_size = 0.006
		l.position = Vector3(0, 4.2, 0)
		n.add_child(l)


func _flower(s: float, tall: bool) -> void:
	var n := Node3D.new()
	host.add_child(n)
	var w := way(s)
	var lane := 0.0 if tall else 1.7 * sin(s * 0.09)
	n.global_position = point(s) + Vector3(-w.z, 0, w.x) * lane + Vector3(0, 2.3 if tall else 0.75, 0)
	var petal := _paint(Color(1.0, 0.8, 0.25) if tall else Color(1.0, 0.62, 0.85), 0.6)
	var r := 0.3 if tall else 0.2
	Plush.blob(n, _paint(Color(1.0, 0.95, 0.6), 0.9), Vector3.ZERO, Vector3.ONE * r * 0.7, 8)
	for i in 5:
		var a := TAU * i / 5.0
		Plush.blob(n, petal, Vector3(cos(a), sin(a), 0) * r * 1.15, Vector3(r * 0.75, r * 0.75, r * 0.3), 8)
	flowers.append({"node": n, "tall": tall, "back": 0.0})


func press(what: String) -> void:
	if cars.is_empty() or count > 0.0 or end_t > 0.0:
		return
	var c: Dictionary = cars[0]
	if what == "boost" and nectar >= 1.0 and c["boost_t"] <= 0.3:
		nectar -= 1.0
		c["boost_t"] = 1.7
		SFX.play("dodge", -2.0)
		FX.burst(c["body"].global_position, "magic")
	elif what == "hop" and c["body"].global_position.y <= HOVER + ch.origin[ch.F].y + 0.15:
		up_v = 6.6
		SFX.play("ui_tap", -4.0)


func _wheel() -> Vector2:
	if auto != Vector2.INF:
		return auto
	var v: Vector2 = ch.main.player.move_input
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x = -1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x = 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y = 1.0
	return v


func tick(delta: float) -> void:
	if cars.is_empty():
		return
	for f in flowers:
		(f["node"] as Node3D).rotation.y += delta * 2.0
		if f["back"] > 0.0:
			f["back"] -= delta
			f["node"].visible = f["back"] <= 0.0
	if count > 0.0:
		var was := ceili(count)
		count -= delta
		if ceili(count) != was and was <= 4:
			SFX.play("ui_tap" if count > 0.0 else "horn_charge", -4.0)
		for c in cars:
			_flap(c, delta * 7.0)
		return
	t += delta
	_drive(cars[0], delta)
	for i in range(1, cars.size()):
		_rival(cars[i], delta)
	_places()
	ch.main.player.global_position = cars[0]["body"].global_position  # the map and the day follow you
	if end_t > 0.0:
		end_t -= delta
		if end_t <= 0.0:
			ch.games.stop()
	elif raced(cars[0]) >= length * LAPS:
		_finish()
	elif t > 240.0:
		ch.games.stop("The wings got tired")


## Metres since the start line.
func raced(c: Dictionary) -> float:
	return float(c["s"]) - float(track["start"])


func _drive(c: Dictionary, delta: float) -> void:
	var body: CharacterBody3D = c["body"]
	var w := _wheel()
	if end_t > 0.0:  # over the line: it drives itself while the result is up
		var to := point(c["s"] + 9.0) - body.global_position
		w = Vector2(clampf(angle_difference(yaw, atan2(-to.x, -to.z)) * -2.5, -1.0, 1.0), 0.0)
	c["boost_t"] = maxf(c["boost_t"] - delta, 0.0)
	var top := BOOST if c["boost_t"] > 0.0 else (TOP * 0.6 if end_t > 0.0 else TOP)
	if w.y > 0.45:
		top *= 0.35
	speed = move_toward(speed, top, delta * (22.0 if c["boost_t"] > 0.0 else (9.0 if speed < top else 13.0)))
	steer = lerpf(steer, clampf(w.x, -1.0, 1.0), 1.0 - exp(-9.0 * delta))
	yaw -= steer * delta * lerpf(1.2, 2.1, clampf(speed / 9.0, 0.0, 1.0))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	vel = vel.lerp(fwd * speed, 1.0 - exp(-5.0 * delta))  # a little slide in the corners
	var floor_y: float = ch.origin[ch.F].y + HOVER + sin(t * 3.0) * 0.05
	up_v -= 15.0 * delta
	var y := body.global_position.y + up_v * delta
	if y <= floor_y:
		y = floor_y
		up_v = 0.0
	body.velocity = vel
	body.move_and_slide()
	body.global_position.y = y
	bump_t -= delta
	if body.get_slide_collision_count() > 0:
		var real := Vector2(body.velocity.x, body.velocity.z).length()
		if speed - real > 3.0 and bump_t <= 0.0:
			bump_t = 0.5
			SFX.play("block", -4.0)
			FX.shake(0.25)
		speed = maxf(minf(speed, real + 2.0), 4.0)
		vel = body.velocity
	for i in range(1, cars.size()):  # nudging past each other
		var gap: Vector3 = body.global_position - cars[i]["body"].global_position
		gap.y = 0.0
		if gap.length() < 1.7 and gap.length() > 0.01:
			body.global_position += gap.normalized() * (1.7 - gap.length()) * 0.4
			cars[i]["lane"] = clampf(cars[i]["lane"] - signf(gap.dot(_right(cars[i]["s"]))) * 2.0 * delta, -2.4, 2.4)
	body.rotation.y = yaw
	c["art"].rotation = Vector3(clampf(up_v * 0.04, -0.2, 0.25), 0, lerpf(c["art"].rotation.z, -steer * 0.42, 1.0 - exp(-8.0 * delta)))
	_flap(c, delta * (26.0 if c["boost_t"] > 0.0 or up_v > 0.0 else 11.0))
	if c["boost_t"] > 0.0 and int(t * 20.0) != int((t - delta) * 20.0):
		FX.puff(body.global_position + fwd * -1.1, c["col"], 3)
	# how far round: only believed when it moves on smoothly, so cutting across a field doesn't count
	var now := curve.get_closest_offset(body.global_position - ch.origin[ch.F])
	var off := (point(now) - body.global_position) * Vector3(1, 0, 1)
	var step := wrapf(now - fposmod(c["s"], length), -length * 0.5, length * 0.5)
	if absf(step) < 12.0 and off.length() < 9.0:
		c["s"] += step
		lost_t = 0.0
	else:
		lost_t += delta
		if lost_t > 2.0:
			_put_back()
	for f in flowers:
		if f["back"] <= 0.0 and (f["node"] as Node3D).global_position.distance_to(body.global_position + Vector3(0, 0.4, 0)) < 1.35:
			f["back"] = 6.0
			f["node"].visible = false
			nectar = minf(nectar + (1.0 if f["tall"] else 0.34), 3.0)
			SFX.play("perfect" if f["tall"] else "pick", -8.0, 0.05)
			FX.burst(f["node"].global_position, "magic")
	var rig = ch.main.camera_rig
	rig.yaw = lerp_angle(rig.yaw, yaw, 1.0 - exp(-7.0 * delta))
	rig.pitch = -0.2
	rig.speed_fx = lerpf(rig.speed_fx, 1.0 if c["boost_t"] > 0.0 else clampf(speed / TOP, 0.0, 1.0) * 0.45, 1.0 - exp(-4.0 * delta))


func _put_back() -> void:
	var s: float = cars[0]["s"]
	var w := way(s)
	cars[0]["body"].global_position = point(s) + Vector3(0, HOVER, 0)
	yaw = atan2(-w.x, -w.z)
	ch.main.camera_rig.yaw = yaw
	speed = 6.0
	vel = w * speed
	lost_t = 0.0
	ch.pop("Back on the track", Color(0.8, 0.9, 1.0))


func _right(s: float) -> Vector3:
	var w := way(s)
	return Vector3(-w.z, 0, w.x)


## The others keep to the track, slow for bends, boost now and then, and never get hopelessly far away.
func _rival(c: Dictionary, delta: float) -> void:
	c["next_boost"] -= delta
	c["boost_t"] = maxf(c["boost_t"] - delta, 0.0)
	if c["next_boost"] <= 0.0:
		c["next_boost"] = randf_range(7.0, 13.0)
		c["boost_t"] = 1.4
	var bend := way(c["s"]).angle_to(way(c["s"] + 7.0))
	var want: float = TOP * c["pace"] * (1.0 - clampf(bend * 0.28, 0.0, 0.3))
	var gap: float = c["s"] - cars[0]["s"]
	want *= clampf(1.0 - gap * 0.004, 0.88, 1.09)
	if c["boost_t"] > 0.0:
		want = maxf(want, BOOST * 0.86)
	c["v"] = move_toward(c["v"], want, delta * 9.0)
	c["s"] += c["v"] * delta
	c["lane"] = lerpf(c["lane"], c["home"] * (0.6 + 0.4 * sin(t * 0.6 + c["home"])), 1.0 - exp(-0.8 * delta))
	var body: Node3D = c["body"]
	var w := way(c["s"])
	body.global_position = point(c["s"]) + _right(c["s"]) * c["lane"] + Vector3(0, HOVER + sin(t * 3.0 + c["home"]) * 0.05, 0)
	var turn := angle_difference(body.rotation.y, atan2(-w.x, -w.z))
	body.rotation.y += turn * (1.0 - exp(-10.0 * delta))
	c["art"].rotation.z = lerpf(c["art"].rotation.z, clampf(turn * 3.0, -0.4, 0.4), 1.0 - exp(-6.0 * delta))
	_flap(c, delta * (26.0 if c["boost_t"] > 0.0 else 11.0))


func _places() -> void:
	if end_t > 0.0:
		return
	var order := cars.duplicate()
	order.sort_custom(func(a, b): return a["s"] > b["s"])
	for i in order.size():
		order[i]["place"] = i + 1


func _finish() -> void:
	var place: int = cars[0]["place"]
	var pay: int = PAY[place - 1]
	var key := "race_" + str(track["id"])
	var best := float(Stash.d["best"].get(key, 999.0))
	if t < best:
		Stash.d["best"][key] = snappedf(t, 0.01)
	Stash.add_gold(pay)
	Stash.save()
	SFX.play("victory", -4.0)
	ch.main.hud.show_banner(["FIRST!", "SECOND", "THIRD"][place - 1], "%s · %.1f s%s · +%d gold" % [track["name"], t, " · your best" if t < best else "", pay], 4.0)
	end_t = 4.2


func lap() -> int:
	return clampi(int(floorf(raced(cars[0]) / length)) + 1, 1, LAPS) if not cars.is_empty() else 1


func objective() -> String:
	return "%s · lap %d of %d" % [track["name"], lap(), LAPS]


func goal() -> Variant:
	return point(cars[0]["s"] + 26.0) if not cars.is_empty() else null


# ---------- the screen ----------

func _buttons(sz: Vector2, k: float) -> Dictionary:
	return {"boost": [Vector2(sz.x - 118.0 * k, sz.y - 92.0 * k), 52.0 * k], "hop": [Vector2(sz.x - 240.0 * k, sz.y - 62.0 * k), 38.0 * k]}


func touched(p: Vector2, sz: Vector2) -> bool:
	if p.x < sz.x * 0.5 or p.y < sz.y * 0.3:
		return false
	var b := _buttons(sz, ch.main.hud.pk)
	press("hop" if p.distance_to(b["hop"][0]) < p.distance_to(b["boost"][0]) else "boost")
	return true


func key(code: int) -> bool:
	if code in [KEY_J, KEY_SHIFT, KEY_E, KEY_W, KEY_UP]:
		press("boost")
	elif code in [KEY_SPACE, KEY_K]:
		press("hop")
	else:
		return false
	return true


func draw(hud, sz: Vector2) -> void:
	if cars.is_empty():
		return
	var u: float = hud.u
	if count > 0.0:
		hud._text(Vector2(0, sz.y * 0.4), str(mini(ceili(count), 3)), int(90 * u), hud.GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		hud._text(Vector2(0, sz.y * 0.4 + 34 * u), "It goes by itself. You steer." if hud.show_touch else "A and D steer · S brakes · J boosts · SPACE flutters", int(17 * u), hud.TEXT, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	elif t < 0.9:
		hud._text(Vector2(0, sz.y * 0.4), "GO!", int(80 * u), hud.GOLD, HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if end_t <= 0.0:
		hud._text(Vector2(0, maxf(sz.y * 0.27, hud.chat_bottom + 34 * u)), ["1st", "2nd", "3rd"][cars[0]["place"] - 1], int(34 * u), cars[0]["col"].lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	# nectar: three petals over the boost button, or bottom middle with a keyboard
	var b := _buttons(sz, hud.pk)
	var c: Vector2 = b["boost"][0] if hud.show_touch else Vector2(sz.x * 0.5, sz.y - 50 * u)
	if hud.show_touch:
		for k in b:
			var on: bool = k == "hop" or nectar >= 1.0
			hud.draw_circle(b[k][0], b[k][1], Color(0.12, 0.08, 0.2, 0.75))
			hud.draw_arc(b[k][0], b[k][1], 0, TAU, 40, (Color(1.0, 0.55, 0.8) if k == "boost" else Color(0.55, 0.85, 1.0)) if on else Color(0.4, 0.36, 0.5), 4 * u, true)
			hud._text(b[k][0] + Vector2(-60 * u, 6 * u), "BOOST" if k == "boost" else "FLUTTER", int((17 if k == "boost" else 13) * u), hud.TEXT if on else hud.SUB, HORIZONTAL_ALIGNMENT_CENTER, 120 * u)
	for i in 3:
		var at := c + (Vector2((i - 1) * 30 * u, -b["boost"][1] - 18 * u) if hud.show_touch else Vector2((i - 1) * 30 * u, 0))
		var full := clampf(nectar - i, 0.0, 1.0)
		hud.draw_circle(at, 11 * u, Color(0.12, 0.08, 0.2, 0.8))
		hud.draw_circle(at, 9 * u * full, Color(1.0, 0.55, 0.8) if full >= 1.0 else Color(0.75, 0.45, 0.65))
