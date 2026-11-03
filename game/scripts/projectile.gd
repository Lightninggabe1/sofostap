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


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = 12
	s.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	s.material = mat
	mi.mesh = s
	add_child(mi)


func _physics_process(delta: float) -> void:
	if done:
		return
	life -= delta
	vel.y -= gravity * delta
	global_position += vel * delta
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
		FX.ring(Vector3(global_position.x, 0.05, global_position.z), radius, color)
		FX.puff(global_position, color, 22, 0.08)
		FX.shake(0.3)
		var targets: Array = get_tree().get_nodes_in_group("toys" if hostile else "enemies")
		for t in targets:
			var flat: Vector3 = t.global_position - global_position
			flat.y = 0.0
			if flat.length() < radius:
				_hit(t, flat.normalized())
	elif target != null:
		if _hit(target, Vector3(vel.x, 0, vel.z).normalized()):
			return  # parried: it's flying back now
		FX.puff(global_position, color, 8, 0.05)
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
