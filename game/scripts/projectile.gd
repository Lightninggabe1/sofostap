extends Node3D
## Anything thrown or fired: carrots, bombs, snowballs, magic bolts, enemy powder shots.
## Friendly ones hit soldiers; hostile ones hit toys. Parrying a hostile one sends it back.

var vel := Vector3.ZERO
var hostile := false
var source  # who fired it (a toy gets ultimate charge from its hits)
var dmg := 10.0
var stagger := 10.0
var radius := 0.0  # > 0: explodes and hits everything nearby
var freeze := 0.0
var launch := 0.0
var gravity := 0.0  # > 0 for lobbed bombs and carrots
var life := 2.0
var color := Color.WHITE
var size := 0.1
var hit_r := 0.65
var done := false
var el := ""  # element look: carrot, fire, ice, dark, magic, gun... (hostile shots: powder)
var body: Node3D
var look := ""  # "kit:ABILITY" for a move-specific look (move_fx.gd)
var spin := 0.0


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	if look != "" and MFX.projectile(self, look):
		return
	match el:
		"carrot":
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = size * 0.8
			cm.height = size * 4.0
			cone.mesh = cm
			cone.material_override = FX._mat(Color(1.0, 0.5, 0.1), 0.3)
			cone.rotation.x = PI / 2
			body.add_child(cone)
			for k in 3:
				var leaf := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(size * 0.25, size * 0.25, size * 1.4)
				leaf.mesh = lm
				leaf.material_override = FX._mat(Color(0.3, 0.8, 0.3))
				leaf.position = Vector3(0, 0, size * 2.4)
				leaf.rotation = Vector3(0.4 * (k - 1), 0.4 * (k - 1), 0)
				body.add_child(leaf)
		"fire":
			_ball(Color(0.1, 0.1, 0.12), 0.0, size)  # a round black bomb with a lit fuse
			var fuse := MeshInstance3D.new()
			var fm := SphereMesh.new()
			fm.radius = size * 0.3
			fm.height = size * 0.6
			fuse.mesh = fm
			fuse.material_override = FX._mat(Color(1.0, 0.7, 0.2), 6.0)
			fuse.position.y = size * 1.1
			body.add_child(fuse)
			_trail(Color(1.0, 0.6, 0.2), 0.03)
		"ice":
			_ball(Color(0.95, 0.98, 1.0), 0.4, size)
			_trail(Color(0.85, 0.95, 1.0), 0.03)
		"gun":
			var streak := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(size * 0.6, size * 0.6, size * 8.0)
			streak.mesh = sm
			streak.material_override = FX._mat(Color(1.0, 0.85, 0.4), 5.0)
			body.add_child(streak)
		_:
			_ball(color, 2.5, size)
			_trail(color, size * 0.4)
			var glow := OmniLight3D.new()
			glow.light_color = color
			glow.light_energy = 1.5
			glow.omni_range = 2.5
			body.add_child(glow)


func _ball(c: Color, glow: float, r: float) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.material_override = FX._mat(c, glow)
	body.add_child(mi)


func _trail(c: Color, r: float) -> void:
	var p := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 6
	s.rings = 3
	s.material = FX._mat(c, 2.0)
	p.mesh = s
	p.amount = 24
	p.lifetime = 0.35
	p.local_coords = false
	p.gravity = Vector3.ZERO
	p.initial_velocity_max = 0.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	add_child(p)


func _physics_process(delta: float) -> void:
	if done:
		return
	life -= delta
	vel.y -= gravity * delta
	global_position += vel * delta
	if vel.length() > 0.1:
		body.look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.FORWARD)
		if el == "carrot":
			body.rotate_object_local(Vector3.FORWARD, 18.0 * delta)
		if spin > 0.0:
			body.rotate_object_local(Vector3.RIGHT, spin * delta)
	if gravity > 0.0 and global_position.y <= 0.1:
		_finish(null)
		return
	if life <= 0.0:
		_finish(null)
		return
	var targets: Array = get_tree().get_nodes_in_group("toys" if hostile else "enemies")
	for t in targets:
		if hostile and t.is_down():
			continue
		if not hostile and not t.is_alive():
			continue
		if (t.global_position + Vector3(0, 0.6, 0)).distance_to(global_position) < hit_r:
			_finish(t)
			return


func _finish(target) -> void:
	done = true
	if radius > 0.0:
		if not (look != "" and MFX.impact(look, global_position, radius)):
			FX.ring(Vector3(global_position.x, 0.05, global_position.z), radius, FX.el_color(el) if el != "" else color)
			FX.burst(global_position, el if el != "" else "powder", true)
		FX.word(global_position + Vector3(0, 0.8, 0), el if el != "" else "powder", radius > 2.0)
		FX.shake(0.35)
		var targets: Array = get_tree().get_nodes_in_group("toys" if hostile else "enemies")
		for t in targets:
			var flat: Vector3 = t.global_position - global_position
			flat.y = 0.0
			if flat.length() < radius:
				_hit(t, flat.normalized())
	elif target != null:
		if _hit(target, Vector3(vel.x, 0, vel.z).normalized()):
			return  # parried: it's flying back now
		if not (look != "" and MFX.impact(look, global_position, radius)):
			FX.burst(global_position, el if el != "" else "powder")
	queue_free()


## Returns true if the shot was parried and should keep flying.
func _hit(t, dir: Vector3) -> bool:
	if hostile:
		if not t.is_down():
			return t.receive_hit(dmg, self, false) == "parry"
	elif t.is_alive():
		t.take_hit(dmg, stagger, dir * 2.5, launch > 0.0, {"launch": launch, "freeze": freeze, "source": source})
	return false


## Called when a toy parries this shot: it flies back at the soldiers.
func parried() -> void:
	hostile = false
	vel = -vel * 1.4
	life = 1.5
	dmg *= 2.0
	color = Color(1.0, 0.85, 0.3)
	done = false
	FX.word(global_position + Vector3(0, 0.6, 0), "magic")
