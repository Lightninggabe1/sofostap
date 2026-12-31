class_name Rounds
extends RefCounted
## What leaves Paddington's and Waddle's weapons, and what Sheepy squeezes out of Waddle: muzzle flash, smoke, the
## round itself, the harpoon and its line. Who gets hurt is toy.gd's business (hook and blast are the exceptions).

const HOT := Color(1.0, 0.90, 0.72)
const AMBER := Color(1.0, 0.56, 0.13)
const SMOKE := Color(0.46, 0.45, 0.43, 0.34)
const ROPE := Color(0.62, 0.49, 0.30)
const MUCK := Color(0.115, 0.075, 0.035)

static var _mats := {}
static var _flash_mesh: ArrayMesh
static var _blob: SphereMesh


## lambkin.gd hands every shot here. True: drawn.
static func fire(rig, t, a: Dictionary, end: Vector3) -> bool:
	var w: Arsenal = rig.held(1)
	var hard: float = minf(a.get("power", 1.0), 1.6)
	var quiet: float = 0.0 if t.controlled else -9.0
	match w.look:
		"witness":
			for i in ([0, 1] if int(a["arm"]) == 2 else [int(a["arm"])]):
				var g: Arsenal = rig.held(i)
				if g == null:
					continue
				rig.aim_at(i, end)
				rig.recoil(0.85 * hard, i)
				powder(t, g.muzzle(), end, 0.8 * hard)
				FX.flash(g.muzzle(), Color(1.0, 0.72, 0.36), 3.2, 4.0, 0.06)
				SFX.at("revolver", g.muzzle(), quiet - 1.0, 0.05, false, 0.0)
		"verdict":
			rig.aim_at(1, end)
			rig.recoil(1.0 * hard)
			powder(t, w.muzzle(), end, 1.7 * hard)
			_line(t, w.muzzle(), end, 0.022 * hard, AMBER, 0.22)
			FX.flash(w.muzzle(), Color(1.0, 0.72, 0.36), 6.0, 6.0, 0.09)
			SFX.at("long_rifle", w.muzzle(), quiet, 0.03, false, 0.0)
			if t.controlled:
				FX.shake(0.22 * hard)
		"longline":
			rig.aim_at(1, end)
			rig.recoil(0.9)
			harpoon(t, w, end, 0.10)
			SFX.at("harpoon", w.muzzle(), quiet, 0.05, false, 0.0)
		"waddle":
			rig.recoil(0.6)
			pellet(t, w.muzzle(), end)
			SFX.at("squeeze", w.muzzle(), quiet - 3.0, 0.12, false, 0.0)
	return true


# ---------- gunpowder ----------

## A cartridge going off: a white-hot star at the muzzle for two frames, a short hot streak on its way, smoke after.
static func powder(t, from: Vector3, end: Vector3, size: float) -> void:
	var way := (end - from).normalized()
	var root := _node(t, from, way)
	var star := MeshInstance3D.new()
	star.mesh = _star()
	star.material_override = _own(Color(1, 1, 1), true)
	star.scale = Vector3(1, 1, 1.25) * 0.34 * size
	star.rotation.z = randf() * TAU
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(star)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(star, "scale", star.scale * Vector3(0.5, 0.5, 1.5), 0.06)
	tw.tween_property(star.material_override, "albedo_color:a", 0.0, 0.035).set_delay(0.03)
	# the round: a streak that gets there at once, but can be seen to travel
	var dist := from.distance_to(end)
	var streak := MeshInstance3D.new()
	streak.mesh = _stick()
	streak.material_override = _mat(Color(1.0, 0.84, 0.55, 0.85))
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var long := minf(1.6, dist * 0.6)
	streak.scale = Vector3(0.011 * size, 0.011 * size, long)
	streak.position.z = -long * 0.5
	root.add_child(streak)
	tw.tween_property(streak, "position:z", -maxf(dist - long * 0.5, long * 0.5), 0.05)
	tw.tween_property(streak, "scale:x", 0.0, 0.03).set_delay(0.045)
	tw.chain().tween_interval(0.1)
	tw.chain().tween_callback(root.queue_free)
	FX.particles(from + way * 0.10, "ball", _soft(SMOKE), int(3 + 3 * size), 0.075 * size, Vector2(0.3, 1.3), -0.7, 0.75, 24.0, way, true)
	MFX.sparks(end, Color(1.0, 0.78, 0.45), int(4 + 4 * size), Vector2(2, 6))
	FX.particles(end, "ball", _soft(Color(0.60, 0.57, 0.52, 0.45)), 3, 0.06 * size, Vector2(0.3, 1.0), -0.3, 0.45, 60.0, -way, true)


static func _line(t, a: Vector3, b: Vector3, wide: float, col: Color, secs: float) -> void:
	var root := _node(t, a, (b - a).normalized())
	var mi := MeshInstance3D.new()
	mi.mesh = _stick()
	mi.material_override = _own(Color(col, 0.75))
	mi.scale = Vector3(wide, wide, a.distance_to(b))
	mi.position.z = -a.distance_to(b) * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(mi.material_override, "albedo_color:a", 0.0, secs)
	tw.tween_property(mi, "scale:x", wide * 0.2, secs)
	tw.chain().tween_callback(root.queue_free)


# ---------- the harpoon ----------

## Out on its line, into whoever it was meant for, and wound back.
static func harpoon(t, w: Arsenal, end: Vector3, there: float, keep := 0.0) -> Node3D:
	var from := w.muzzle()
	var root := _node(t, from, (end - from).normalized())
	var spear := MeshInstance3D.new()
	spear.mesh = Arsenal._mesh["longline_spear"]
	spear.material_override = w.steel
	root.add_child(spear)
	var rope := MeshInstance3D.new()
	rope.mesh = _stick()
	rope.material_override = _mat(ROPE, false)
	root.add_child(rope)
	var line := Line.new()
	line.gun = w
	line.spear = spear
	line.rope = rope
	root.add_child(line)
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", end, there)
	tw.tween_callback(func():
		MFX.sparks(end, Color(0.80, 0.86, 0.90), 7, Vector2(2, 5)))
	if keep > 0.0:
		line.on = true
		tw.tween_interval(keep)
	else:
		tw.tween_interval(0.05)
	tw.tween_callback(func(): line.home = true)
	tw.tween_interval(0.14)
	tw.tween_callback(root.queue_free)
	return root


## Keeps the rope between the reel and the spear, and brings the spear home at the end.
class Line extends Node:
	var gun: Arsenal
	var spear: Node3D
	var rope: Node3D
	var home := false
	var on := false
	var who: Node3D  # stuck in him: it goes where he goes

	func _process(delta: float) -> void:
		var root := get_parent() as Node3D
		if not is_instance_valid(gun) or not gun.is_inside_tree():
			root.visible = false
			return
		var from := gun.muzzle()
		if who and is_instance_valid(who) and not home:
			root.global_position = who.global_position + Vector3(0, 0.7, 0)
		if home:
			root.global_position = root.global_position.lerp(from, 1.0 - exp(-22.0 * delta))
		var d := root.global_position.distance_to(from)
		if d > 0.05:
			var way := (root.global_position - from) / d
			if absf(way.y) < 0.98:
				root.look_at(root.global_position + way)
		rope.scale = Vector3(0.012, 0.012, d)
		rope.position = Vector3(0, 0, d * 0.5)


## Longline's K and Deep Haul: a line into each of up to `n` soldiers in front. Small ones are dragged to his feet;
## a big one stays where he is, and Waddle goes to him.
static func hook(t, fx: Dictionary) -> int:
	var w: Arsenal = t.rig_anim.held(1) if t.rig_anim else null
	if w == null or w.look != "longline":
		return 0
	var fwd: Vector3 = t._forward()
	var found: Array = []
	for e in t._enemies():
		if e.is_alive():
			var to: Vector3 = e.global_position - t.global_position
			to.y = 0.0
			if to.length() < fx["range"] and to.length() > 0.2 and fwd.dot(to.normalized()) > fx.get("wide", 0.75):
				found.append([to.length(), e])
	found.sort_custom(func(a, b): return a[0] < b[0])
	found = found.slice(0, int(fx.get("n", 1)))
	SFX.at("harpoon", w.muzzle(), 0.0 if t.controlled else -9.0, 0.03, false, 0.0)
	t.rig_anim.recoil(1.0)
	if found.is_empty():
		harpoon(t, w, w.muzzle() + fwd * float(fx["range"]) * 0.8, 0.12)
		return 0
	SFX.at("reel", w.muzzle(), -4.0 if t.controlled else -12.0, 0.03, false, 0.0)
	var k := 0
	for f in found:
		var e = f[1]
		var d: float = f[0]
		var at: Vector3 = e.global_position + Vector3(0, 0.7, 0)
		var root := harpoon(t, w, at, 0.09, 0.34)
		(root.get_child(2) as Line).who = e
		var dir: Vector3 = (e.global_position - t.global_position) * Vector3(1, 0, 1) / d
		var big: bool = e.rank >= 2 or e.size > 1.25 or e.hp_floor > 0.0 or e.is_in_group("boss_ring")
		var power: float = t.buff_dmg * t.might * fx.get("power", 1.0)
		if big:  # he's the one who moves
			e.take_hit(fx["dmg"] * power, fx["stagger"] * power, dir * 0.5, true, {"source": t})
			if k == 0:
				t.dash_dir = dir
				t.dash_t = clampf((d - 1.4) / 16.0, 0.05, 0.5)
				t.dash_speed = 16.0
				t.dash_fx = {"dmg": 0.0, "stagger": 0.0}
				t.dash_hit = [e]
				t.invuln = maxf(t.invuln, 0.4)
				t.hauled = t.dash_t
		else:
			# knock falls away at a steady rate in enemy.gd, so the speed is worked out from how far he has to come
			var spot: Vector3 = t.global_position + dir.rotated(Vector3.UP, (k - (found.size() - 1) * 0.5) * 0.35) * 1.35
			var go: Vector3 = (spot - e.global_position) * Vector3(1, 0, 1)
			e.take_hit(fx["dmg"] * power, fx["stagger"] * power, go * PULL, true, {"source": t, "launch": fx.get("launch", 0.0)})
		k += 1
	if t.controlled:
		FX.shake(0.2)
	return found.size()


const PULL := 7.0  # enemy.gd lets a knock die away at this rate a second


# ---------- what comes out of Waddle ----------

static func _drop() -> Mesh:
	if _blob == null:
		_blob = SphereMesh.new()
		_blob.radius = 0.5
		_blob.height = 1.0
		_blob.radial_segments = 8
		_blob.rings = 4
	return _blob


static func muck() -> StandardMaterial3D:
	if not _mats.has("muck"):
		var m := StandardMaterial3D.new()
		m.albedo_color = MUCK
		m.roughness = 0.22
		m.metallic_specular = 0.7
		_mats["muck"] = m
	return _mats["muck"]


static func pellet(t, from: Vector3, end: Vector3, size := 1.0) -> void:
	var way := (end - from).normalized()
	var root := _node(t, from, way)
	var mi := MeshInstance3D.new()
	mi.mesh = _drop()
	mi.material_override = muck()
	mi.scale = Vector3(0.050, 0.050, 0.15) * size
	root.add_child(mi)
	var secs := clampf(from.distance_to(end) / 60.0, 0.03, 0.22)
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", end, secs)
	tw.tween_callback(func():
		splat(end, way, size)
		root.queue_free())
	FX.particles(from, "chunk", muck(), 2, 0.012, Vector2(1.5, 3.5), 9.0, 0.3, 18.0, way)


static func splat(at: Vector3, way: Vector3, size := 1.0) -> void:
	FX.particles(at, "chunk", muck(), int(5 * size), 0.022, Vector2(1.0, 3.2), 9.0, 0.45, 70.0, (-way + Vector3.UP * 0.6).normalized())


## One slice of the constant stream: drops laid along its arc, falling away with distance.
static func stream(t, w: Arsenal, dir: Vector3, reach: float) -> void:
	var c := w.get_node_or_null("Stream") as CPUParticles3D
	if c == null:
		c = CPUParticles3D.new()
		c.name = "Stream"
		var bead := SphereMesh.new()
		bead.radius = 0.034
		bead.height = 0.36
		bead.radial_segments = 6
		bead.rings = 3
		bead.material = muck()
		c.mesh = bead
		c.amount = 120
		c.lifetime = 0.5
		c.local_coords = false
		c.direction = Vector3(0, 0.10, -1)
		c.spread = 0.9
		c.gravity = Vector3(0, -7.0, 0)
		c.particle_flag_align_y = true
		c.scale_amount_min = 0.7
		c.scale_amount_max = 1.25
		w.add_child(c)
		c.position = Vector3(0, 0.035, -0.39)
	c.initial_velocity_min = reach * 1.95
	c.initial_velocity_max = reach * 2.15
	c.emitting = true
	w.wet = 0.14


## Two fish at once: a cone of it, and everyone in the cone goes over backwards.
static func blast(t, fx: Dictionary) -> void:
	var w: Arsenal = t.rig_anim.held(1) if t.rig_anim else null
	if w == null or w.pal == null:
		return
	var share := clampf(Larder.tummy / float(fx["fish"]), 0.25, 1.0)  # with less in him there's less to come out
	Larder.tummy = maxf(Larder.tummy - float(fx["fish"]), 0.0)
	var fwd: Vector3 = t._forward()
	t.rig_anim.recoil(2.0)
	SFX.at("blast_wet", w.muzzle(), 1.0 if t.controlled else -8.0, 0.03, false, 0.0)
	for k in 14:
		var way := fwd.rotated(Vector3.UP, randf_range(-0.34, 0.34)) + Vector3(0, randf_range(-0.06, 0.12), 0)
		pellet(t, w.muzzle(), w.muzzle() + way * randf_range(4.0, 7.5), randf_range(1.2, 2.6))
	FX.particles(w.muzzle(), "chunk", muck(), 26, 0.03, Vector2(5, 13), 9.0, 0.6, 20.0, fwd)
	FX.particles(w.muzzle() + fwd * 0.3, "ball", _soft(Color(0.33, 0.27, 0.19, 0.5)), 9, 0.20, Vector2(1.5, 5.0), 0.3, 0.8, 22.0, fwd, true)
	for e in t._enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = (e.global_position - t.global_position) * Vector3(1, 0, 1)
		var d := to.length()
		if d < fx["range"] and (d < 0.6 or fwd.dot(to / d) > 0.78):
			e.take_hit(fx["dmg"] * share * t.buff_dmg * t.might, fx["stagger"] * share, fwd * fx["knock"], true, {"source": t, "launch": fx["launch"]})
	for d in [2.6, 4.4, 6.2]:
		Larder.puddle(t, t.global_position + fwd * d)
	t.velocity -= fwd * 5.0
	if t.controlled:
		FX.shake(0.5)


# ---------- meshes and materials ----------

static func _node(t, at: Vector3, way: Vector3) -> Node3D:
	var root := Node3D.new()
	t.get_tree().current_scene.add_child(root)
	root.global_position = at
	if way.length() > 0.5 and absf(way.y) < 0.98:
		root.look_at(at + way)
	return root


## A stick one long, along z.
static func _stick() -> Mesh:
	if not _mats.has("stick"):
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		_mats["stick"] = b
	return _mats["stick"]


static func _mat(c: Color, bright := true) -> StandardMaterial3D:
	var k := c.to_html() + str(bright)
	if not _mats.has(k):
		_mats[k] = _own(c) if bright else null
		if not bright:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.roughness = 0.9
			_mats[k] = m
	return _mats[k]


static func _own(c: Color, vertex := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	m.vertex_color_use_as_albedo = vertex
	return m


static func _soft(c: Color) -> StandardMaterial3D:
	return _mat(c)


## The flash: five long tongues of burning powder round a white core, thinning to nothing at their tips.
static func _star() -> ArrayMesh:
	if _flash_mesh:
		return _flash_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tongues := [[Vector3(0, 0, -1), 0.16]]
	for i in 5:
		var a := TAU * i / 5.0
		tongues.append([Vector3(cos(a) * 0.52, sin(a) * 0.52, -0.42 - 0.1 * (i % 2)), 0.085])
	for q in tongues:
		var tip: Vector3 = q[0]
		for turn in 2:
			var side := tip.cross(Vector3.UP if absf(tip.normalized().y) < 0.9 else Vector3.RIGHT).normalized().rotated(tip.normalized(), turn * PI / 2) * float(q[1])
			var mid := tip * 0.35
			for v in [[Vector3.ZERO, 1], [mid + side, 0], [mid - side, 0], [mid + side, 0], [tip, 2], [mid - side, 0]]:
				st.set_color([Color(1.0, 0.72, 0.32, 0.85), Color(1.0, 0.97, 0.90, 1.0), Color(1.0, 0.42, 0.08, 0.0)][v[1]])
				st.add_vertex(v[0])
	_flash_mesh = st.commit()
	return _flash_mesh
