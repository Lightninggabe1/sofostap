class_name Larder
extends RefCounted
## Waddle's fish. What is in his tummy is what he and Sheepy have to shoot with, and a meal goes a very long way:
## 60 shots a fish, or ten seconds of the constant stream. Six fish fill him up, and he starts every mission full.
## Soldiers drop fish; what is picked up goes in the bucket until he is fed.

const MOST := 6.0
const BUCKET := 6
const SHOT := 1.0 / 60.0
const STREAM := 0.1  # fish a second

static var tummy := MOST
static var bucket := 0
static var _for := 0
static var _slow := 0.0
static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


static func open(main) -> void:
	var id: int = main.get_instance_id() if main else 0
	if id != _for:
		_for = id
		tummy = MOST
		bucket = 0
		_slow = 0.0


## Every frame, from the toy whose fish they are. Empty and nothing in the bucket: he digs one out in time.
static func tick(t, delta: float) -> void:
	open(t.main)
	if tummy < SHOT and bucket == 0:
		_slow += delta
		if _slow > 6.0:
			_slow = 0.0
			tummy = 1.0
	else:
		_slow = 0.0


static func spend(n: float) -> bool:
	if tummy < n:
		return false
	tummy = maxf(tummy - n, 0.0)
	if tummy < SHOT * 0.5:
		tummy = 0.0
	return true


static func feed(n: float) -> void:
	tummy = minf(tummy + n, MOST)


## As many as he has room for, out of the bucket.
static func meal() -> int:
	var n := mini(bucket, int(ceil(MOST - tummy - 0.05)))
	bucket -= n
	feed(n)
	return n


# ---------- fish lying about ----------

static func wanted(tree: SceneTree) -> bool:
	for t in tree.get_nodes_in_group("toys"):
		if t.kit_id == "waddle" or t.kit_id == "sheepy" and t.has_pal():
			return true
	return false


## enemy.gd, as one goes down.
static func maybe_drop(e) -> void:
	if randf() < 0.25 and wanted(e.get_tree()):
		drop(e.get_tree().current_scene, e.global_position)


static func drop(scene: Node, at: Vector3) -> Node3D:
	var f := Fish.new()
	scene.add_child(f)
	f.global_position = at + Vector3(0, 0.5, 0)
	return f


class Fish extends Node3D:
	var age := 0.0
	var vy := 2.6
	var ground := 0.0
	var taker

	func _ready() -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = Larder.fish_mesh()
		mi.material_override = Larder.scales()
		mi.rotation = Vector3(0, randf() * TAU, PI / 2 * 0.92)  # on its side
		add_child(mi)

	func _physics_process(delta: float) -> void:
		if age == 0.0:
			ground = global_position.y - 0.44
		age += delta
		if age > 30.0:
			queue_free()
			return
		if taker == null:
			if global_position.y > ground or vy > 0.0:
				vy -= 11.0 * delta
				global_position.y = maxf(global_position.y + vy * delta, ground)
			if age > 0.4 and Larder.bucket < Larder.BUCKET:
				for t in get_tree().get_nodes_in_group("toys"):
					if not t.is_down() and t.is_visible_in_tree() and t.global_position.distance_to(global_position) < 1.5:
						taker = t
		elif not is_instance_valid(taker):
			taker = null
		else:
			var to: Vector3 = taker.global_position + Vector3(0, 0.55, 0) - global_position
			global_position += to * minf(14.0 * delta, 1.0)
			scale = Vector3.ONE * clampf(to.length() * 1.4, 0.3, 1.0)
			if to.length() < 0.25:
				Larder.bucket = mini(Larder.bucket + 1, Larder.BUCKET)
				SFX.at("fish", global_position, -6.0)
				queue_free()


## A pilchard: dark blue back, silver sides, pale underneath; about 26 cm at toy size, along x.
static func fish_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[-0.130, 0.004, 0.0], [-0.120, 0.012, -0.001], [-0.100, 0.021, -0.001], [-0.065, 0.029, -0.001], [-0.020, 0.032, -0.002], [0.030, 0.027, -0.001], [0.070, 0.017, 0.0], [0.098, 0.009, 0.0], [0.108, 0.008, 0.0]]
	var n := 12
	var point := func(r: Array, k: int) -> Vector3:
		var a := TAU * k / n
		return Vector3(r[0], r[2] + cos(a) * r[1], sin(a) * r[1] * 0.52)
	var paint := func(p: Vector3, r: Array) -> Color:
		var up: float = (p.y - r[2]) / maxf(r[1], 0.001)
		var c := Color(0.80, 0.83, 0.84).lerp(Color(0.055, 0.095, 0.16), smoothstep(0.15, 0.55, up))
		return c.lerp(Color(0.90, 0.88, 0.82), smoothstep(-0.4, -0.9, up))
	for i in rows.size() - 1:
		for k in n:
			var q := [[rows[i], k], [rows[i + 1], k], [rows[i + 1], k + 1], [rows[i], k + 1]]
			for j in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = point.call(q[j][0], q[j][1])
				st.set_color(paint.call(p, q[j][0]))
				st.set_normal(Vector3(0, p.y - q[j][0][2], p.z * 3.0).normalized())
				st.add_vertex(p)
	var fin := func(pts: Array) -> void:
		for way in [[0, 1, 2], [0, 2, 1]]:
			for j in way:
				st.set_color(Color(0.14, 0.18, 0.23))
				st.set_normal(Vector3(0, 0, 1 if way[1] == 1 else -1))
				st.add_vertex(pts[j])
	fin.call([Vector3(0.100, 0.004, 0), Vector3(0.158, 0.046, 0), Vector3(0.130, 0.0, 0)])  # forked tail
	fin.call([Vector3(0.100, -0.004, 0), Vector3(0.158, -0.046, 0), Vector3(0.130, 0.0, 0)])
	fin.call([Vector3(-0.015, 0.029, 0), Vector3(0.012, 0.052, 0), Vector3(0.028, 0.026, 0)])
	fin.call([Vector3(0.045, -0.022, 0), Vector3(0.066, -0.038, 0), Vector3(0.070, -0.016, 0)])
	for s in [-1.0, 1.0]:  # eyes
		var c := Vector3(-0.112, 0.006, s * 0.0085)
		for k in 8:
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			for v in [Vector3.ZERO, Vector3(cos(a0), sin(a0), 0) * 0.0052, Vector3(cos(a1), sin(a1), 0) * 0.0052]:
				st.set_color(Color(0.01, 0.01, 0.012))
				st.set_normal(Vector3(0, 0, s))
				st.add_vertex(c + v)
	_mesh = st.commit()
	return _mesh


static func scales() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 g = vec2(at.x * 150.0, at.y * 190.0);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	float edge = length(fract(g) - vec2(0.5, 0.5));
	float body = step(at.x, 0.098) * step(-0.098, at.x);
	ALBEDO = COLOR.rgb * (1.0 - 0.16 * body * smoothstep(0.32, 0.55, edge));
	ROUGHNESS = 0.24;
	METALLIC = 0.35 * body;
	SPECULAR = 0.7;
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


# ---------- slippery ground ----------

static var _wet: Array = []


## A patch the stream has left: the first time a soldier steps in it his feet go from under him.
static func puddle(t, at: Vector3) -> void:
	_wet = _wet.filter(func(p): return is_instance_valid(p))
	for p in _wet:
		if p.global_position.distance_to(at) < 0.9:
			p.age = minf(p.age, 0.5)  # topped up
			return
	if _wet.size() >= 10:
		_wet.pop_front().queue_free()
	var p := Puddle.new()
	p.t = t
	t.get_tree().current_scene.add_child(p)
	p.global_position = at + Vector3(0, 0.02, 0)
	_wet.append(p)


class Puddle extends Node3D:
	const LIFE := 7.0
	var t
	var age := 0.0
	var seen: Array = []
	var disc: MeshInstance3D

	func _ready() -> void:
		disc = MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# one pool with a soft, uneven edge that stands a little proud of the ground, and a few drops round it
		var blobs := [[Vector3.ZERO, 0.52, 30]]
		for q in 6:
			blobs.append([Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.60, 0.85), randf_range(0.03, 0.09), 9])
		for b in blobs:
			var n: int = b[2]
			var a := randf() * TAU
			var rim := func(i: int, k: float) -> Vector3:
				var u := TAU * i / n
				var r: float = b[1] * (1.0 + 0.10 * sin(u * 2.0 + a) + 0.07 * sin(u * 3.0 - a * 2.0) + 0.04 * sin(u * 5.0 + a * 3.0))
				return b[0] + Vector3(cos(u), 0, sin(u)) * r * k
			for i in n:
				var inner := [rim.call(i, 0.86) + Vector3(0, 0.018, 0), rim.call((i + 1) % n, 0.86) + Vector3(0, 0.018, 0)]
				var outer := [rim.call(i, 1.0), rim.call((i + 1) % n, 1.0)]
				for v in [[b[0] + Vector3(0, 0.022, 0), 0.0], [inner[0], 0.25], [inner[1], 0.25], [inner[0], 0.25], [outer[0], 1.0], [outer[1], 1.0], [inner[0], 0.25], [outer[1], 1.0], [inner[1], 0.25]]:
					st.set_normal((Vector3.UP + ((v[0] - b[0]) * Vector3(1, 0, 1)).normalized() * float(v[1])).normalized())
					st.add_vertex(v[0])
		disc.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(Rounds.MUCK, 0.9)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.28
		m.metallic_specular = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		disc.material_override = m
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)
		scale = Vector3(0.2, 1, 0.2)

	func _physics_process(delta: float) -> void:
		age += delta
		var k := minf(age * 4.0, 1.0)
		scale = Vector3(k, 1, k)
		(disc.material_override as StandardMaterial3D).albedo_color.a = 0.9 * clampf((LIFE - age) / 1.5, 0.0, 1.0)
		if age > LIFE or not is_instance_valid(t):
			queue_free()
			return
		for e in get_tree().get_nodes_in_group("enemies"):
			if seen.has(e) or not e.is_alive() or e.get("unaware"):
				continue
			var to: Vector3 = e.global_position - global_position
			if absf(to.y) < 0.8 and Vector2(to.x, to.z).length() < 0.75:
				seen.append(e)
				var go: Vector3 = e.velocity * Vector3(1, 0, 1)
				e.take_hit(4.0, 32.0, (go.normalized() if go.length() > 0.3 else -e._forward()) * 6.0, true, {"source": t})
