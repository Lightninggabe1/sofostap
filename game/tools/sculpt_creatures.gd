extends SceneTree
## Sculpts the enemy creatures as smooth, seamless meshes (soft shapes blended together, the way
## a sculptor would), paints them with vertex colours, and saves them for the game to load.
## Run: Godot --headless --path game -s res://tools/sculpt_creatures.gd
##
## Tonkinese trooper: an original critter. Big round head, huge glossy eyes (added in the game),
## tall pointed ears tipped with dark-powder green, a curly tail ending in a glowing powder bulb,
## and the Tonkinese uniform: dark green tunic, belt, gold buttons. Faces -Z.
## Parts match Plush.make_guard's rig: body (origin on the ground), head (at y 0.78), arm (shoulder).

const STEP := 0.0095
const OUT := "res://models/creatures/"

const SKIN := Color(0.64, 0.76, 0.84)
const BELLY := Color(0.95, 0.9, 0.78)
const POWDER := Color(0.35, 0.95, 0.5)
const GOLD := Color(1.0, 0.78, 0.3)
const DARK := Color(0.12, 0.09, 0.1)
const UNIFORMS := [Color(0.27, 0.42, 0.3), Color(0.22, 0.36, 0.28), Color(0.17, 0.28, 0.23), Color(0.12, 0.2, 0.17)]

var uniform := UNIFORMS[0]
var rank := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_net(_head_sdf, _head_col, Vector3(-0.3, -0.25, -0.3), Vector3(0.3, 0.42, 0.28)), "trooper_head")
	# one body for every rank (rank shows on the sleeves, glasses and hats), so the download stays small
	_save(_net(_body_sdf, _body_col, Vector3(-0.34, -0.02, -0.32), Vector3(0.34, 0.74, 0.48)), "trooper_body")
	for r in 4:
		rank = r
		uniform = UNIFORMS[0]
		_save(_net(_arm_sdf, _arm_col, Vector3(-0.12, -0.36, -0.13), Vector3(0.12, 0.09, 0.12)), "trooper_arm_%d" % r)
	quit()


func _save(m: ArrayMesh, name: String) -> void:
	ResourceSaver.save(m, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d tris" % [name, m.surface_get_array_len(0) / 3 if m.get_surface_count() > 0 else 0])


# ---------- shapes ----------

static func ell(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q := (p - c) / r
	var k0 := q.length()
	var k1 := ((p - c) / (r * r)).length()
	return k0 * (k0 - 1.0) / maxf(k1, 1e-6)


static func cap(p: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)
	return (pa - ba * h).length() - r


## a capsule that thins from ra at a to rb at b
static func cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)
	return (pa - ba * h).length() - lerpf(ra, rb, h)


static func smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


# ---------- head (local to the head node) ----------

func _ear(p: Vector3, s: float) -> float:
	# tall, slightly outward, leaf-shaped ear
	return cone(p, Vector3(s * 0.12, 0.1, 0.02), Vector3(s * 0.21, 0.34, 0.05), 0.07, 0.012)


func _head_sdf(p: Vector3) -> float:
	var d := ell(p, Vector3.ZERO, Vector3(0.215, 0.19, 0.195))
	for s in [-1.0, 1.0]:
		d = smin(d, ell(p, Vector3(s * 0.11, -0.07, -0.09), Vector3(0.085, 0.07, 0.08)), 0.06)  # cheeks
		d = smin(d, _ear(p, s), 0.035)
	d = smin(d, ell(p, Vector3(0, -0.06, -0.15), Vector3(0.07, 0.05, 0.05)), 0.04)  # snout
	return d


func _head_col(p: Vector3) -> Color:
	for s in [-1.0, 1.0]:
		if _ear(p, s) < 0.02 and p.y > 0.12:
			var tip := smoothstep(0.22, 0.27, p.y)
			var inner := p.z < 0.0 and absf(p.x - s * (0.12 + (p.y - 0.1) * 0.37)) < 0.03
			var c := SKIN.lerp(BELLY, 0.55) if inner else SKIN
			return c.lerp(POWDER, tip)
	var nose := ell(p, Vector3(0, -0.03, -0.198), Vector3(0.026, 0.018, 0.02))
	if nose < 0.0:
		return DARK
	# a small "w" smile under the nose
	var sx := absf(p.x)
	if p.z < -0.17 and sx < 0.04 and absf(p.y - (-0.07 + 0.25 * absf(sx - 0.02) - 0.005)) < 0.0055:
		return DARK
	var m := ell(p, Vector3(0, -0.065, -0.15), Vector3(0.1, 0.075, 0.075))
	if m < 0.01:
		return BELLY.lerp(SKIN, smoothstep(-0.005, 0.01, m))
	# a lighter brow stripe over the head
	if p.z > -0.12 and absf(p.x) < 0.025 and p.y > 0.08:
		return SKIN.lightened(0.15)
	return SKIN


# ---------- body (origin on the ground) ----------

func _tail(p: Vector3) -> float:
	# a thick tail sweeping up behind in an S-curve
	var d := cone(p, Vector3(0, 0.18, 0.18), Vector3(0.03, 0.3, 0.38), 0.085, 0.055)
	d = smin(d, cone(p, Vector3(0.03, 0.3, 0.38), Vector3(0.0, 0.5, 0.36), 0.055, 0.04), 0.03)
	return d


func _bulb(p: Vector3) -> float:
	# a glowing dark-powder crystal on the tip
	return cone(p, Vector3(0, 0.52, 0.355), Vector3(0, 0.7, 0.32), 0.07, 0.008)


func _body_sdf(p: Vector3) -> float:
	var d := ell(p, Vector3(0, 0.36, 0), Vector3(0.265, 0.3, 0.245))
	for s in [-1.0, 1.0]:
		d = smin(d, cap(p, Vector3(s * 0.12, 0.2, 0.0), Vector3(s * 0.13, 0.08, -0.01), 0.085), 0.06)
		d = smin(d, ell(p, Vector3(s * 0.13, 0.05, -0.05), Vector3(0.09, 0.055, 0.125)), 0.04)  # feet
	d = smin(d, _tail(p), 0.05)
	d = smin(d, _bulb(p), 0.03)
	# tunic hem and collar stand a little proud of the body
	d = smin(d, ell(p, Vector3(0, 0.6, 0), Vector3(0.16, 0.05, 0.15)), 0.03)
	d -= 0.006 * smoothstep(0.2, 0.22, p.y) * (1.0 - smoothstep(0.62, 0.66, p.y))
	# gold buttons
	for y in [0.31, 0.41, 0.51]:
		d = minf(d, ell(p, Vector3(0, y, _front_z(y) + 0.004), Vector3(0.022, 0.022, 0.012)))
	return d


static func _front_z(y: float) -> float:
	var t := (y - 0.36) / 0.3
	return -0.251 * sqrt(maxf(1.0 - t * t, 0.0))


func _body_col(p: Vector3) -> Color:
	if _bulb(p) < 0.01:
		return POWDER
	if _tail(p) < 0.01 and p.z > 0.22:
		return SKIN
	for y in [0.31, 0.41, 0.51]:
		if (p - Vector3(0, y, _front_z(y))).length() < 0.028 and p.z < 0.0:
			return GOLD
	if p.y < 0.1:
		return DARK.lerp(uniform, 0.2)  # boots
	if p.y < 0.2:
		return uniform.darkened(0.25)  # trousers
	if p.y < 0.265 and p.y > 0.225:
		if p.z < 0.0 and absf(p.x) < 0.04:
			return GOLD  # buckle
		return DARK  # belt
	if p.y > 0.57:
		return uniform.lightened(0.12)  # collar
	# badge: a powder-green diamond on the chest
	var b := p - Vector3(0.13, 0.47, -0.2)
	if absf(b.x) + absf(b.y) < 0.035 and p.z < -0.1:
		return POWDER
	if p.z < 0.0 and absf(p.x) < 0.012:
		return uniform.darkened(0.2)  # button placket
	return uniform


# ---------- arm (shoulder at the origin, hanging down) ----------

func _arm_sdf(p: Vector3) -> float:
	var d := cone(p, Vector3(0, 0.0, 0), Vector3(0, -0.21, -0.01), 0.075, 0.062)
	d = smin(d, ell(p, Vector3(0, -0.27, -0.015), Vector3(0.078, 0.075, 0.08)), 0.04)  # paw
	for s in [-1.0, 0.0, 1.0]:  # three stubby fingers
		d = smin(d, ell(p, Vector3(s * 0.035, -0.325, -0.04), Vector3(0.026, 0.03, 0.03)), 0.02)
	return d


func _arm_col(p: Vector3) -> Color:
	if p.y < -0.205:
		return SKIN
	if p.y < -0.17:
		return uniform.lightened(0.12)  # cuff
	if rank >= 2 and p.y > -0.02:
		return GOLD  # officer's epaulette
	for i in rank:
		if absf(p.y + 0.06 + i * 0.03) < 0.008:
			return GOLD  # a gold stripe per rank
	return uniform


# ---------- surface nets: a smooth mesh from a distance function ----------

func _net(sdf: Callable, col: Callable, lo: Vector3, hi: Vector3) -> ArrayMesh:
	var n := Vector3i(((hi - lo) / STEP).ceil())
	var sx := n.x + 1
	var sy := n.y + 1
	var vals := PackedFloat32Array()
	vals.resize(sx * sy * (n.z + 1))
	for k in n.z + 1:
		for j in sy:
			for i in sx:
				vals[i + sx * (j + sy * k)] = sdf.call(lo + Vector3(i, j, k) * STEP)
	var cell_vert := {}
	var verts := PackedVector3Array()
	var corners := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	for k in n.z:
		for j in n.y:
			for i in n.x:
				var v := []
				var neg := 0
				for c in corners:
					var f: float = vals[(i + c.x) + sx * ((j + c.y) + sy * (k + c.z))]
					v.append(f)
					if f < 0.0:
						neg += 1
				if neg == 0 or neg == 8:
					continue
				var sum := Vector3.ZERO
				var cnt := 0
				for e in edges:
					var a: float = v[e[0]]
					var b: float = v[e[1]]
					if (a < 0.0) != (b < 0.0):
						var t := a / (a - b)
						sum += Vector3(corners[e[0]]).lerp(Vector3(corners[e[1]]), t)
						cnt += 1
				var p: Vector3 = lo + (Vector3(i, j, k) + sum / cnt) * STEP
				# settle the point onto the surface
				var g := _grad(sdf, p)
				p -= g * float(sdf.call(p))
				cell_vert[Vector3i(i, j, k)] = verts.size()
				verts.append(p)
	var idx := PackedInt32Array()
	for k in range(1, n.z):
		for j in range(1, n.y):
			for i in range(1, n.x):
				var f0: float = vals[i + sx * (j + sy * k)]
				for axis in 3:
					var o := Vector3i(1, 0, 0) if axis == 0 else (Vector3i(0, 1, 0) if axis == 1 else Vector3i(0, 0, 1))
					var f1: float = vals[(i + o.x) + sx * ((j + o.y) + sy * (k + o.z))]
					if (f0 < 0.0) == (f1 < 0.0):
						continue
					var u := Vector3i(0, 1, 0) if axis == 0 else Vector3i(0, 0, 1) if axis == 1 else Vector3i(1, 0, 0)
					var w := Vector3i(0, 0, 1) if axis == 0 else Vector3i(1, 0, 0) if axis == 1 else Vector3i(0, 1, 0)
					var c0 := Vector3i(i, j, k)
					var q := [c0 - u - w, c0 - w, c0, c0 - u]
					if not (cell_vert.has(q[0]) and cell_vert.has(q[1]) and cell_vert.has(q[2]) and cell_vert.has(q[3])):
						continue
					var a: int = cell_vert[q[0]]
					var b: int = cell_vert[q[1]]
					var c: int = cell_vert[q[2]]
					var d: int = cell_vert[q[3]]
					if f0 < 0.0:
						idx.append_array([a, c, b, a, d, c])
					else:
						idx.append_array([a, b, c, a, c, d])
	# keep only the points the triangles use
	var remap := PackedInt32Array()
	remap.resize(verts.size())
	remap.fill(-1)
	var used := PackedVector3Array()
	for t in idx.size():
		var o := idx[t]
		if remap[o] < 0:
			remap[o] = used.size()
			used.append(verts[o])
		idx[t] = remap[o]
	verts = used
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for p in verts:
		normals.append(_grad(sdf, p))
		colors.append(col.call(p))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


static func _grad(sdf: Callable, p: Vector3) -> Vector3:
	const H := 0.002
	return Vector3(
		float(sdf.call(p + Vector3(H, 0, 0))) - float(sdf.call(p - Vector3(H, 0, 0))),
		float(sdf.call(p + Vector3(0, H, 0))) - float(sdf.call(p - Vector3(0, H, 0))),
		float(sdf.call(p + Vector3(0, 0, H))) - float(sdf.call(p - Vector3(0, 0, H)))).normalized()
