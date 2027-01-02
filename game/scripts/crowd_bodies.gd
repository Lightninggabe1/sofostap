class_name CrowdBodies
extends Node3D
## Makes a PalaceLife crowd solid. The graphics chip moves those people, so nothing else knew where they were and you walked straight
## through them. This works out the same steps for the few who are near you and stands a body in each one's place. Walkers nudge you
## aside; you can still dash between them. The camera ignores them (layer 4, not the world's layer 1).

const LAYER := 8
const POOL := 10
const REACH := 5.0
const FORM := [Vector2(0, 0), Vector2(-0.38, 0), Vector2(0.38, 0), Vector2(-0.55, 1.2), Vector2(0.55, 1.2), Vector2(0, 1.7), Vector2(-0.75, 0.7), Vector2(0.8, 0.9), Vector2(0, 2.5)]
const SMALL := {"cat": 0.16, "dog": 0.22, "hen": 0.14, "chicken": 0.14, "duck": 0.14, "kid": 0.2, "horse": 0.5, "cow": 0.5, "sheep": 0.35, "pig": 0.32, "goat": 0.3}

var ch  # the chapter (its main.player is who bumps into people)
var mats: Array = []  # the crowd's materials: they take the time from here, so both agree
var now := 0.0
var folk: Array = []  # {p, turn, mode, phase, size, spd, form, r, drawn, far}
var paths: Array = []
var near: Array = []
var bodies: Array = []
var look_t := 0.0


func add(look: String, xf: Transform3D, cd: Color, drawn: Node3D, rows: Array) -> void:
	var mode := (int(cd.g + 0.5)) % 16
	if look == "bird" or mode == PalaceLife.FLY:
		return
	paths = rows
	var spd := fmod(cd.a, 10.0)
	var far := 0.6
	match mode:
		PalaceLife.STROLL, PalaceLife.MARCH: far = cd.b * 0.5
		PalaceLife.WALTZ: far = cd.b
		PalaceLife.WANDER: far = maxf(fmod(cd.b, 100.0), 1.0) * 1.5
		PalaceLife.ROUTE: far = 0.0
	var p := xf.origin
	if mode == PalaceLife.ROUTE:
		for q in rows[int(cd.b + 0.5)]:
			far = maxf(far, Vector2(q[0], q[1]).distance_to(Vector2(p.x, p.z)) + 3.0)
	var scl := xf.basis.x.length()
	folk.append({"p": p, "turn": xf.basis.orthonormalized(), "mode": mode, "phase": fposmod(cd.r, 1.0), "size": cd.b, "spd": spd, "form": int(cd.a / 10.0),
		"r": SMALL.get(look, 0.27) * scl, "drawn": drawn, "far": far, "low": look in SMALL and look != "horse" and look != "cow"})


## Where somebody's feet are right now: the same sums as the shader in palace_life.gd.
func where(w: Dictionary) -> Vector3:
	var size: float = w["size"]
	var spd: float = w["spd"]
	var phase: float = w["phase"]
	var t := now * spd + phase * TAU
	var off := Vector3.ZERO
	match w["mode"]:
		PalaceLife.WALTZ:
			off = Vector3(cos(t), 0, sin(t)) * size
		PalaceLife.STROLL, PalaceLife.MARCH:
			var l := maxf(size, 0.5)
			var u := fposmod((now * spd + phase * 2.0 * l) / (2.0 * l), 1.0)
			off.x = l * (0.5 - absf(2.0 * u - 1.0))
		PalaceLife.WANDER:
			var r := maxf(fmod(size, 100.0), 1.0)
			var q := now * spd / (0.6 * r) + phase * 40.0
			var s := q - 0.92 * sin(q)
			off = Vector3(sin(0.71 * s + phase * 7.0), 0, sin(0.53 * s + phase * 13.0)) * r
			return w["p"] + (w["turn"] as Basis) * off
		PalaceLife.ROUTE:
			return _on_route(w)
	return w["p"] + (w["turn"] as Basis) * off * (w["r"] / 0.27 if w["mode"] in [PalaceLife.WALTZ, PalaceLife.STROLL, PalaceLife.MARCH] and not w["low"] else 1.0)


func _on_route(w: Dictionary) -> Vector3:
	var row: Array = paths[int(w["size"] + 0.5)]
	var whole := maxf(row[-1][2], 0.1)
	var s := fposmod(now + w["phase"] * whole, whole)
	var i := 0
	while i < row.size() - 2 and row[i + 1][2] <= s:
		i += 1
	var a: Array = row[i]
	var b: Array = row[i + 1]
	var pos := Vector2(a[0], a[1])
	var yaw: float = a[4]
	if s >= a[3]:
		var d := Vector2(b[0], b[1]) - pos
		pos += d * clampf((s - a[3]) / maxf(b[2] - a[3], 0.001), 0.0, 1.0)
		yaw = atan2(-d.x, -d.y)
	var f: Vector2 = FORM[clampi(w["form"], 0, 8)]
	pos += Vector2(cos(yaw), -sin(yaw)) * f.x - Vector2(-sin(yaw), -cos(yaw)) * f.y
	return Vector3(pos.x, (w["p"] as Vector3).y, pos.y)


func _process(delta: float) -> void:
	now = fposmod(now + delta, 3600.0)
	for m in mats:
		(m as ShaderMaterial).set_shader_parameter("now", now)


func _physics_process(delta: float) -> void:
	var main = ch.get("main") if ch != null else null
	var you = main.player if main != null else null
	if you == null or not is_instance_valid(you):
		_settle(0)
		return
	var at: Vector3 = you.global_position
	look_t -= delta
	if look_t <= 0.0:
		look_t = 0.2
		near.clear()
		var found: Array = []
		for w in folk:
			var p: Vector3 = w["p"]
			var far: float = w["far"] + REACH
			if absf(p.x - at.x) > far or absf(p.z - at.z) > far or absf(p.y - at.y) > 3.0:
				continue
			if not is_instance_valid(w["drawn"]) or not (w["drawn"] as Node3D).is_visible_in_tree():
				continue
			var d := where(w).distance_squared_to(at)
			if d < REACH * REACH:
				found.append([d, w])
		if found.size() > POOL:
			found.sort_custom(func(a, b): return a[0] < b[0])
			found.resize(POOL)
		for f in found:
			near.append(f[1])
	for i in near.size():
		if i >= bodies.size():
			bodies.append(_body())
		var b: StaticBody3D = bodies[i]
		var w: Dictionary = near[i]
		if not b.has_meta("who") or b.get_meta("who") != w:
			b.set_meta("who", w)
			var s: CylinderShape3D = (b.get_child(0) as CollisionShape3D).shape
			s.radius = w["r"]
			s.height = 0.6 if w["low"] else 1.5
			b.get_child(0).position.y = s.height * 0.5
			b.collision_layer = LAYER
		b.global_position = where(w)
	_settle(near.size())


## Bodies nobody needs go out of the way.
func _settle(from: int) -> void:
	for i in range(from, bodies.size()):
		if bodies[i].collision_layer != 0:
			bodies[i].collision_layer = 0
			bodies[i].remove_meta("who")


func _body() -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = CylinderShape3D.new()
	b.add_child(c)
	add_child(b)
	return b
