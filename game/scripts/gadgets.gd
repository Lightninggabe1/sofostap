extends RefCounted
## Gadgets, potions and spells: the moves that need more than a dash, a burst or a shot.
##
## Rocket rummages in his trash can, Little Bright mixes potions and Smanbow leafs through her
## spellbook: one of their ability slots is a BAG of moves. Each use takes the next one out, and
## the button shows what's coming. toy.gd hands any effect type it doesn't know to run() here.
##
## Effect types (an ability's "fx" entries):
##   beam    a straight line from the chest: hits everything along it (laser arms, frost lance)
##   turret  puts down a sentry bot that shoots the nearest soldier for a while
##   trap    puts down a trap that snaps shut on the first soldier to walk over it
##   flask   lobs a potion; where it lands it leaves a pool (heals, sleeps, burns or pulls)
##   chain   lightning that jumps from soldier to soldier
##   blink   a short teleport forward, with a burst where you leave and where you land
##   pull    yanks every soldier nearby in towards you

const ProjectileScript := preload("res://scripts/projectile.gd")

const CYAN := Color(0.36, 0.9, 1.0)
const RED := Color(1.0, 0.3, 0.25)
const STEEL := Color(0.75, 0.78, 0.85)
const GREEN := Color(0.45, 1.0, 0.55)
const PINK := Color(1.0, 0.55, 0.85)
const GOLD := Color(1.0, 0.85, 0.35)
const PURPLE := Color(0.7, 0.3, 1.0)
const ICE := Color(0.6, 0.88, 1.0)
const VIOLET := Color(0.55, 0.35, 1.0)

## What's in each bag, by slot (null keeps the kit's own ability). All the moves in one bag
## share a cooldown, so the button's timer reads the same whichever comes next.
const BAGS := {
	"rocket": [[
		{"name": "LASER ARMS", "cd": 4.0, "dur": 0.55, "anim": "throw", "fx": [
			{"t": "beam", "at": 0.15, "length": 13.0, "width": 0.9, "dmg": 26.0, "stagger": 30.0, "color": RED, "ticks": 3, "interval": 0.08}]},
		{"name": "CHAINSAW", "cd": 4.0, "dur": 0.75, "anim": "lunge", "fx": [
			{"t": "dash", "at": 0.05, "dist": 5.0, "dmg": 10.0, "stagger": 16.0},
			{"t": "aoe", "at": 0.1, "radius": 1.8, "dmg": 7.0, "stagger": 10.0, "ticks": 6, "interval": 0.09, "color": STEEL}]},
		{"name": "BEAR TRAP", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [
			{"t": "trap", "at": 0.15, "dist": 2.5, "radius": 1.6, "dmg": 30.0, "stagger": 50.0, "freeze": 3.0, "life": 14.0, "color": STEEL}]},
		{"name": "SENTRY BOT", "cd": 4.0, "dur": 0.45, "anim": "throw", "fx": [
			{"t": "turret", "at": 0.15, "life": 7.0, "interval": 0.45, "range": 13.0, "dmg": 9.0, "stagger": 10.0, "color": CYAN}]},
	], [
		{"name": "ROBO ARMS", "cd": 5.0, "dur": 0.7, "anim": "spin", "fx": [
			{"t": "pull", "at": 0.08, "radius": 6.5, "dmg": 6.0, "stagger": 20.0, "color": STEEL},
			{"t": "aoe", "at": 0.35, "radius": 2.4, "dmg": 14.0, "stagger": 22.0, "ticks": 2, "interval": 0.15, "color": Color(0.7, 0.75, 0.8)}]},
	]],
	"littlebright": [null, [
		{"name": "HEALING DRAUGHT", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "ally", "radius": 3.2, "life": 5.0, "interval": 0.5, "heal": 7.0, "color": GREEN}]},
		{"name": "SLEEP MIST", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 3.0, "life": 4.0, "interval": 0.5, "sleep": 2.5, "color": PINK}]},
		{"name": "SWIFT TONIC", "cd": 5.0, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "buff", "at": 0.2, "heal": 10.0, "speed": 1.4, "dmg_mult": 1.2, "dur": 7.0, "allies": 7.0, "color": GOLD}]},
		{"name": "FIZZ BOMB", "cd": 5.0, "dur": 0.5, "anim": "throw", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "radius": 2.8, "life": 2.5, "interval": 0.4, "dmg": 9.0, "stagger": 14.0, "burst": 22.0, "panic": 2.0, "color": Color(1.0, 0.6, 0.2)}]},
	]],
	"smanbow": [[
		{"name": "BLAST", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [
			{"t": "proj", "at": 0.15, "dmg": 22.0, "stagger": 28.0, "speed": 20.0, "radius": 1.6, "color": Color(1.0, 0.45, 0.7), "size": 0.14}]},
		{"name": "CHAIN BOLT", "cd": 3.5, "dur": 0.45, "anim": "raise", "fx": [
			{"t": "chain", "at": 0.15, "range": 11.0, "hop": 6.0, "hops": 5, "dmg": 18.0, "stagger": 22.0, "color": Color(0.75, 0.6, 1.0)}]},
		{"name": "FROST LANCE", "cd": 3.5, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "beam", "at": 0.15, "length": 14.0, "width": 1.0, "dmg": 20.0, "stagger": 25.0, "freeze": 2.0, "color": ICE}]},
		{"name": "GRAVITY WELL", "cd": 3.5, "dur": 0.5, "anim": "raise", "fx": [
			{"t": "flask", "at": 0.15, "aim": "enemy", "orb": true, "radius": 4.0, "life": 3.0, "interval": 0.25, "dmg": 4.0, "stagger": 6.0, "pull": 7.0, "burst": 20.0, "color": PURPLE}]},
		{"name": "BLINK", "cd": 3.5, "dur": 0.4, "anim": "raise", "fx": [
			{"t": "blink", "at": 0.05, "dist": 7.0, "radius": 2.4, "dmg": 16.0, "stagger": 30.0, "launch": 4.0, "color": VIOLET}]},
	], null],
}


static func has_bag(id: String) -> bool:
	return BAGS.has(id)


## The moves in slot i's bag, or [] if that slot is a plain ability.
static func bag(id: String, i: int) -> Array:
	if not BAGS.has(id):
		return []
	var b = BAGS[id][i]
	return b if b != null else []


## Run one effect toy.gd doesn't know. Returns false if it isn't one of ours either.
static func run(t, fx: Dictionary) -> bool:
	match fx["t"]:
		"beam":
			var ticks: int = fx.get("ticks", 1)
			for k in ticks:
				t.get_tree().create_timer(fx.get("interval", 0.0) * k).timeout.connect(_beam.bind(t, fx, k == 0))
		"turret":
			_turret(t, fx)
		"trap":
			_trap(t, fx)
		"flask":
			_flask(t, fx)
		"chain":
			_chain(t, fx)
		"blink":
			_blink(t, fx)
		"pull":
			_pull(t, fx)
		_:
			return false
	return true


# ---------- helpers ----------

static func _hit(t, e, fx: Dictionary, dir: Vector3, mult := 1.0) -> void:
	if not is_instance_valid(e) or not e.is_alive():
		return
	if fx.get("panic", 0.0) > 0.0:
		e.panic(fx["panic"])
	var dmg: float = fx.get("dmg", 0.0) * mult * (t.buff_dmg if is_instance_valid(t) else 1.0)
	e.take_hit(dmg, fx.get("stagger", 0.0), dir, true, {"source": t if is_instance_valid(t) else null,
		"launch": fx.get("launch", 0.0), "freeze": fx.get("freeze", 0.0), "quiet": dmg <= 0.0})


static func _alive(t, at: Vector3, r: float) -> Array:
	var out: Array = []
	for e in t.get_tree().get_nodes_in_group("enemies"):
		if e.is_alive():
			var d: Vector3 = e.global_position - at
			d.y = 0.0
			if d.length() < r:
				out.append(e)
	return out


static func _scene(t) -> Node:
	return t.get_tree().current_scene


static func _glow(c: Color, energy := 3.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = pos
	return mi


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func _cyl(rt: float, rb: float, h: float, sides := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


## Where a thrown thing should land: on the nearest soldier, the most hurt friend, or ahead.
static func _aim_spot(t, aim: String, reach: float) -> Vector3:
	if aim == "ally":
		var best = null
		var worst := 0.98
		for o in t.get_tree().get_nodes_in_group("toys"):
			if o.is_down() or (o.global_position - t.global_position).length() > reach:
				continue
			var frac: float = o.hp / o.max_hp
			if frac < worst:
				worst = frac
				best = o
		if best != null:
			return best.global_position
		return t.global_position + t._forward() * 1.5
	var e = t._nearest_enemy(reach)
	if e != null:
		return e.global_position
	return t.global_position + t._forward() * 6.0


# ---------- beam: laser arms, frost lance ----------

static func _beam(t, fx: Dictionary, first: bool) -> void:
	if not is_instance_valid(t) or not t.is_inside_tree():
		return
	var fwd: Vector3 = t._forward()
	var e0 = t._nearest_enemy(fx["length"])
	if e0 != null:
		var to: Vector3 = e0.global_position - t.global_position
		to.y = 0.0
		if to.length() > 0.1 and to.normalized().dot(fwd) > 0.5:
			fwd = to.normalized()  # snap onto a soldier roughly in front
			t.face_yaw = t._yaw_of(fwd)
	var a: Vector3 = t.global_position + Vector3(0, 0.85, 0) + fwd * 0.5
	var length: float = fx["length"]
	# stop at walls
	var ray := PhysicsRayQueryParameters3D.create(a, a + fwd * length)
	ray.exclude = [t.get_rid()]
	ray.collision_mask = 1
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and not (hit["collider"] in t.get_tree().get_nodes_in_group("enemies")):
		length = maxf((hit["position"] - a).length(), 1.0)
	var col: Color = fx.get("color", RED)
	# the beam: a bright core and a soft glow round it
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = a + fwd * length * 0.5
	root.look_at(a + fwd * length, Vector3.UP)
	var core := _mesh(root, _box(Vector3(0.09, 0.09, length)), _glow(Color(1, 1, 1).lerp(col, 0.35), 6.0), Vector3.ZERO)
	var halo := _mesh(root, _box(Vector3(0.32, 0.32, length)), _glow(col, 2.5, 0.45), Vector3.ZERO)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector3(0.1, 0.1, 1), 0.35)
	tw.tween_property(halo, "scale", Vector3(0.1, 0.1, 1), 0.35)
	tw.chain().tween_callback(root.queue_free)
	FX.flash(a, col, 3.0, 4.0, 0.15)
	if first:
		SFX.at("el_ice" if fx.has("freeze") else "shoot", a, -4.0)
	var w: float = fx.get("width", 0.8)
	var mult := 1.0 / float(fx.get("ticks", 1))
	for e in t.get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive():
			continue
		var rel: Vector3 = e.global_position + Vector3(0, 0.6, 0) - a
		var along := rel.dot(fwd)
		if along < 0.0 or along > length:
			continue
		var side := rel - fwd * along
		side.y = 0.0
		if side.length() < w:
			_hit(t, e, fx, fwd * 3.0, mult)
			FX.burst(e.global_position + Vector3(0, 0.7, 0), "ice" if fx.has("freeze") else "fire")


# ---------- turret: Rocket's sentry bot ----------

static func _turret(t, fx: Dictionary) -> void:
	var right: Vector3 = t._forward().cross(Vector3.UP)
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = t.global_position + t._forward() * 1.2 + right * 0.8
	var col: Color = fx.get("color", CYAN)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.34, 0.37, 0.44)
	dark.metallic = 0.6
	dark.roughness = 0.4
	# a little trash-can robot: a bin body, a domed lid with an eye, a gun on top, three legs
	_mesh(root, _cyl(0.24, 0.2, 0.5), dark, Vector3(0, 0.45, 0))
	_mesh(root, _ball(0.24), dark, Vector3(0, 0.7, 0))
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.78, 0)
	_mesh(head, _box(Vector3(0.08, 0.08, 0.5)), dark, Vector3(0, 0.05, -0.25))
	_mesh(head, _ball(0.06), _glow(col, 5.0), Vector3(0, 0.06, -0.2))
	for k in 3:
		var a := TAU * k / 3.0
		var leg := _mesh(root, _box(Vector3(0.05, 0.45, 0.05)), dark, Vector3(cos(a) * 0.2, 0.2, sin(a) * 0.2))
		leg.rotation = Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4)
	var ring := _mesh(root, _cyl(0.5, 0.5, 0.02, 24), _glow(col, 2.0, 0.35), Vector3(0, 0.02, 0))
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 1.0
	glow.omni_range = 3.0
	root.add_child(glow)
	glow.position.y = 0.9
	root.scale = Vector3(1, 0.05, 1)
	var pop := root.create_tween()
	pop.tween_property(root, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	FX.puff(root.global_position + Vector3(0, 0.3, 0), Color(0.6, 0.62, 0.7), 10, 0.06)
	SFX.at("poof", root.global_position, -4.0)
	MFX.label(root.global_position + Vector3(0, 1.3, 0), "SENTRY ONLINE", col, 44)
	var timer := Timer.new()
	timer.wait_time = fx.get("interval", 0.5)
	root.add_child(timer)
	var left := [fx.get("life", 6.0)]
	timer.timeout.connect(func() -> void:
		left[0] -= timer.wait_time
		ring.rotation.y += 0.6
		if left[0] <= 0.0 or not is_instance_valid(t):
			var tw := root.create_tween()
			tw.tween_property(root, "scale", Vector3(1, 0.05, 1), 0.15)
			tw.tween_callback(root.queue_free)
			FX.puff(root.global_position + Vector3(0, 0.4, 0), Color(0.6, 0.62, 0.7), 8, 0.06)
			timer.stop()
			return
		var best = null
		var bd: float = fx.get("range", 12.0)
		for e in root.get_tree().get_nodes_in_group("enemies"):
			if e.is_alive():
				var d: float = (e.global_position - root.global_position).length()
				if d < bd:
					bd = d
					best = e
		if best == null:
			return
		var to: Vector3 = best.global_position - root.global_position
		to.y = 0.0
		head.look_at(head.global_position + to, Vector3.UP)
		var p = ProjectileScript.new()
		p.source = t
		p.dmg = fx["dmg"] * t.buff_dmg
		p.stagger = fx["stagger"]
		p.color = col
		p.size = 0.05
		p.el = "gun"
		p.vel = to.normalized() * 30.0
		root.get_tree().current_scene.add_child(p)
		p.global_position = head.global_position + to.normalized() * 0.4
		FX.flash(p.global_position, col, 2.0, 2.5, 0.08))
	timer.start()


# ---------- trap: Rocket's bear trap ----------

static func _trap(t, fx: Dictionary) -> void:
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = t.global_position + t._forward() * fx.get("dist", 2.0)
	root.global_position.y = t.global_position.y + 0.02
	var col: Color = fx.get("color", STEEL)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.62, 0.64, 0.7)
	steel.metallic = 0.8
	steel.roughness = 0.3
	_mesh(root, _cyl(0.45, 0.45, 0.06, 16), steel, Vector3(0, 0.03, 0))
	var jaws: Array = []
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		root.add_child(hinge)
		hinge.position = Vector3(0, 0.06, 0)
		var jaw := _mesh(hinge, _box(Vector3(0.9, 0.04, 0.42)), steel, Vector3(0, 0, s * 0.21))
		for k in 5:
			_mesh(jaw, _box(Vector3(0.05, 0.12, 0.05)), steel, Vector3(-0.36 + k * 0.18, 0.06, s * 0.19))
		hinge.rotation.x = s * 1.3  # wide open
		jaws.append([hinge, s])
	var blink := _mesh(root, _ball(0.05), _glow(Color(1.0, 0.3, 0.2), 4.0), Vector3(0, 0.1, 0))
	FX.puff(root.global_position + Vector3(0, 0.2, 0), Color(0.6, 0.62, 0.7), 6, 0.05)
	SFX.at("poof", root.global_position, -6.0)
	var timer := Timer.new()
	timer.wait_time = 0.1
	root.add_child(timer)
	var left := [fx.get("life", 12.0)]
	timer.timeout.connect(func() -> void:
		left[0] -= 0.1
		blink.visible = fmod(left[0], 0.8) < 0.4
		if left[0] <= 0.0:
			root.queue_free()
			return
		var near: Array = _alive(t, root.global_position, fx.get("radius", 1.5)) if is_instance_valid(t) else []
		if near.is_empty():
			return
		timer.stop()
		for j in jaws:
			var tw := root.create_tween()
			tw.tween_property(j[0], "rotation:x", 0.0, 0.06)
		FX.shake(0.3)
		SFX.at("block", root.global_position, 0.0)
		MFX.label(root.global_position + Vector3(0, 1.4, 0), "SNAP!", col, 64)
		FX.burst(root.global_position + Vector3(0, 0.5, 0), "dust", true)
		for e in near:
			_hit(t, e, fx, Vector3.ZERO)
		var gone := root.create_tween()
		gone.tween_interval(fx.get("freeze", 2.0))
		gone.tween_property(root, "scale", Vector3(1, 0.05, 1), 0.2)
		gone.tween_callback(root.queue_free))
	timer.start()


# ---------- flask: potions (and Smanbow's gravity orb) ----------

static func _flask(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", GREEN)
	var goal := _aim_spot(t, fx.get("aim", "enemy"), 14.0)
	var start: Vector3 = t.global_position + Vector3(0, 1.0, 0) + t._forward() * 0.4
	var flask := Node3D.new()
	_scene(t).add_child(flask)
	flask.global_position = start
	if fx.get("orb", false):
		_mesh(flask, _ball(0.22), _glow(col, 4.0), Vector3.ZERO)
		_mesh(flask, _ball(0.12), _glow(Color(0.05, 0.0, 0.1), 0.0), Vector3.ZERO)
	else:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.9, 0.95, 1.0, 0.35)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		_mesh(flask, _ball(0.15), glass, Vector3.ZERO)
		_mesh(flask, _ball(0.12), _glow(col, 2.5), Vector3(0, -0.02, 0))
		_mesh(flask, _cyl(0.05, 0.06, 0.16, 8), glass, Vector3(0, 0.18, 0))
		_mesh(flask, _cyl(0.06, 0.05, 0.06, 8), _glow(Color(0.55, 0.38, 0.25), 0.0), Vector3(0, 0.28, 0))
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.2
	light.omni_range = 2.0
	flask.add_child(light)
	var flight := clampf(Vector2(goal.x - start.x, goal.z - start.z).length() / 12.0, 0.3, 0.9)
	var tw := flask.create_tween()
	tw.tween_method(func(u: float) -> void:
		var p := start.lerp(goal, u)
		p.y = lerpf(start.y, goal.y + 0.1, u) + sin(u * PI) * 2.2
		flask.global_position = p
		flask.rotation.z = u * 8.0, 0.0, 1.0, flight)
	tw.tween_callback(func() -> void:
		var at := flask.global_position
		flask.queue_free()
		_pool(t, fx, Vector3(at.x, goal.y, at.z)))
	SFX.at("throw", start, -6.0)


## Where a potion lands: a glowing pool that works on whoever stands in it.
static func _pool(t, fx: Dictionary, at: Vector3) -> void:
	if not is_instance_valid(t):
		return
	var col: Color = fx.get("color", GREEN)
	var r: float = fx.get("radius", 3.0)
	FX.burst(at + Vector3(0, 0.4, 0), "magic", true)
	FX.ring(at + Vector3(0, 0.05, 0), r, col)
	SFX.at("poof" if not fx.get("orb", false) else "el_dark", at, -2.0)
	if fx.get("burst", 0.0) > 0.0:
		for e in _alive(t, at, r):
			var d: Vector3 = e.global_position - at
			d.y = 0.0
			_hit(t, e, {"dmg": fx["burst"], "stagger": 30.0, "panic": fx.get("panic", 0.0)}, d.normalized() * 4.0)
	var root := Node3D.new()
	_scene(t).add_child(root)
	root.global_position = at + Vector3(0, 0.04, 0)
	var disc := _mesh(root, _cyl(r, r, 0.03, 32), _glow(col, 1.4, 0.2 if fx.get("orb", false) else 0.32), Vector3.ZERO)
	var rim := _mesh(root, _cyl(r, r, 0.05, 32), _glow(col, 3.0, 0.0), Vector3.ZERO)
	rim.visible = false
	var fog := CPUParticles3D.new()
	fog.mesh = _ball(0.25)
	fog.material_override = _glow(col, 1.5, 0.35)
	fog.amount = 18
	fog.lifetime = 1.4
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fog.emission_sphere_radius = r * 0.8
	fog.direction = Vector3.UP
	fog.spread = 20.0
	fog.gravity = Vector3(0, 0.6, 0)
	fog.initial_velocity_min = 0.2
	fog.initial_velocity_max = 0.6
	fog.scale_amount_min = 0.6
	fog.scale_amount_max = 1.6
	root.add_child(fog)
	fog.position.y = 0.3
	if fx.get("orb", false):
		var core := _mesh(root, _ball(0.5), _glow(Color(0.08, 0.0, 0.15), 0.0), Vector3(0, 1.0, 0))
		var halo := _mesh(root, _ball(0.75), _glow(col, 3.0, 0.4), Vector3(0, 1.0, 0))
		var spin := core.create_tween().set_loops()
		spin.tween_property(halo, "scale", Vector3.ONE * 1.25, 0.25)
		spin.tween_property(halo, "scale", Vector3.ONE, 0.25)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.5
	light.omni_range = r + 1.5
	root.add_child(light)
	light.position.y = 1.0
	var timer := Timer.new()
	timer.wait_time = fx.get("interval", 0.5)
	root.add_child(timer)
	var left := [fx.get("life", 4.0)]
	var slept := {}
	timer.timeout.connect(func() -> void:
		left[0] -= timer.wait_time
		disc.rotation.y += 0.3
		if left[0] <= 0.0 or not is_instance_valid(t):
			timer.stop()
			fog.emitting = false
			var tw := root.create_tween()
			tw.tween_property(disc, "scale", Vector3(0.05, 1, 0.05), 0.4)
			tw.tween_interval(1.0)
			tw.tween_callback(root.queue_free)
			return
		var c := root.global_position
		if fx.has("heal"):
			for o in root.get_tree().get_nodes_in_group("toys"):
				if o.is_down():
					continue
				var d: Vector3 = o.global_position - c
				d.y = 0.0
				if d.length() < r and o.hp < o.max_hp:
					o.apply_buff({"heal": fx["heal"], "color": col})
		for e in _alive(t, c, r):
			var d: Vector3 = e.global_position - c
			d.y = 0.0
			if fx.has("sleep") and not slept.has(e):
				slept[e] = true
				_hit(t, e, {"dmg": 0.0, "stagger": 0.0, "freeze": fx["sleep"]}, Vector3.ZERO)
				MFX.label(e.global_position + Vector3(0, 1.6, 0), "Zzz", col, 56, 1.2, 1.6)
			if fx.has("pull"):
				# drag them towards the middle; the closer they get, the harder it squeezes
				var inward: Vector3 = -d.normalized() * fx["pull"] * clampf(d.length() / r, 0.3, 1.0)
				_hit(t, e, fx, inward)
			elif fx.get("dmg", 0.0) > 0.0:
				_hit(t, e, fx, d.normalized() * 1.0))
	timer.start()


# ---------- chain: Smanbow's chain bolt ----------

static func _chain(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", VIOLET)
	var first = t._nearest_enemy(fx.get("range", 10.0))
	var from: Vector3 = t.global_position + Vector3(0, 1.0, 0) + t._forward() * 0.4
	if first == null:
		MFX.bolt(from, from + t._forward() * 5.0 + Vector3(0, -0.6, 0), col)
		return
	t.face_yaw = t._yaw_to(first.global_position)
	var hit: Array = []
	var cur = first
	var mult := 1.0
	for k in int(fx.get("hops", 4)):
		if cur == null:
			break
		var to: Vector3 = cur.global_position + Vector3(0, 0.8, 0)
		MFX.bolt(from, to, col)
		FX.flash(to, col, 2.5, 3.0, 0.12)
		_hit(t, cur, fx, (to - from).normalized() * 2.0, mult)
		hit.append(cur)
		from = to
		mult *= 0.85  # each jump a little weaker
		var nxt = null
		var bd: float = fx.get("hop", 6.0)
		for e in t.get_tree().get_nodes_in_group("enemies"):
			if e.is_alive() and not hit.has(e):
				var d: float = (e.global_position - cur.global_position).length()
				if d < bd:
					bd = d
					nxt = e
		cur = nxt
	SFX.at("el_magic", t.global_position, -3.0)
	if hit.size() >= 3:
		MFX.label(first.global_position + Vector3(0, 2.0, 0), "CHAIN x%d" % hit.size(), col, 56)


# ---------- blink: Smanbow's short teleport ----------

static func _blink(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", VIOLET)
	var fwd: Vector3 = t._forward()
	var a: Vector3 = t.global_position
	var dist: float = fx.get("dist", 6.0)
	var ray := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.6, 0), a + Vector3(0, 0.6, 0) + fwd * dist)
	ray.exclude = [t.get_rid()]
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		dist = maxf((hit["position"] - (a + Vector3(0, 0.6, 0))).length() - 0.7, 0.0)
	var b := a + fwd * dist
	for p in [a, b]:
		FX.ring(p + Vector3(0, 0.05, 0), fx.get("radius", 2.0), col)
		FX.burst(p + Vector3(0, 0.6, 0), "dark", true)
		for e in _alive(t, p, fx.get("radius", 2.0)):
			var d: Vector3 = e.global_position - p
			d.y = 0.0
			_hit(t, e, fx, d.normalized() * 4.0)
	t.global_position = b
	t.velocity = Vector3.ZERO
	t.invuln = maxf(t.invuln, 0.35)
	SFX.at("dodge", b + Vector3(0, 0.5, 0), -2.0)


# ---------- pull: Rocket's robo arms grab everyone in reach ----------

static func _pull(t, fx: Dictionary) -> void:
	var col: Color = fx.get("color", STEEL)
	var c: Vector3 = t.global_position
	for e in _alive(t, c, fx.get("radius", 6.0)):
		var d: Vector3 = e.global_position - c
		d.y = 0.0
		if d.length() < 1.2:
			continue
		MFX.bolt(c + Vector3(0, 0.9, 0), e.global_position + Vector3(0, 0.8, 0), col, 0.25)
		_hit(t, e, fx, -d.normalized() * clampf(d.length() * 2.2, 4.0, 13.0))
	FX.ring(c + Vector3(0, 0.05, 0), fx.get("radius", 6.0), col)
	SFX.at("swing_heavy", c, -4.0)
