extends Node3D
## Something worth defending (missions.gd, "defend" jobs): soldiers go for it unless a toy gets in their way.
## Soldiers treat it like a toy that never moves: enemy.gd asks it is_down() and calls receive_hit().

const NAMES := {"pumpkin": "THE GREAT PUMPKIN", "pudding": "THE ROYAL PUDDING", "pearl": "THE QUEEN'S PEARL", "lamp": "THE LAST LIGHT"}

const BIG := 1.25

var look := "pumpkin"
var hp := 300.0
var max_hp := 300.0
var body: Node3D
var on_low := Callable()   # called once at half and once at a quarter
var on_lost := Callable()
var _shake := 0.0
var _said := 1.0


func build(what: String, health: float) -> void:
	look = what
	max_hp = health
	hp = health
	set_meta("keep", true)
	body = Node3D.new()
	body.scale = Vector3.ONE * BIG
	add_child(body)
	match look:
		"pumpkin":
			for k in 10:
				var a := k * TAU / 10.0
				_ball( Plush.fabric(Color(0.95, 0.5, 0.14).darkened(0.1 * (k % 2))), Vector3(cos(a) * 0.36, 0.72, sin(a) * 0.36), Vector3(0.86, 1.34, 0.86), 16)
			_ball( Plush.fabric(Color(0.36, 0.5, 0.2)), Vector3(0, 1.5, 0), Vector3(0.2, 0.42, 0.2), 10)
			for k in 3:
				_ball( Plush.fabric(Color(0.3, 0.56, 0.22)), Vector3(cos(k * 2.1) * 0.34, 1.4, sin(k * 2.1) * 0.34), Vector3(0.6, 0.07, 0.36), 10).rotation.y = -k * 2.1
		"pudding":
			_disc(1.0, 0.07, 0.04, Color(0.92, 0.9, 0.84))
			_ball( Plush.fabric(Color(0.42, 0.22, 0.13)), Vector3(0, 0.74, 0), Vector3(1.6, 1.42, 1.6), 24)
			_ball( Plush.fabric(Color(1.0, 0.97, 0.9)), Vector3(0, 1.0, 0), Vector3(1.58, 1.06, 1.58), 24)
			for k in 7:  # the icing runs down
				var a := k * TAU / 7.0
				_ball( Plush.fabric(Color(1.0, 0.97, 0.9)), Vector3(cos(a) * 0.7, 0.84 - 0.12 * (k % 2), sin(a) * 0.7), Vector3(0.28, 0.5, 0.28), 12)
			for k in 3:
				_ball( Plush.fabric(Color(0.86, 0.14, 0.18)), Vector3(cos(k * 2.1) * 0.13, 1.56, sin(k * 2.1) * 0.13), Vector3(0.2, 0.2, 0.2), 10)
			for s in [-1.0, 1.0]:
				_ball( Plush.fabric(Color(0.2, 0.5, 0.24)), Vector3(s * 0.32, 1.52, 0), Vector3(0.42, 0.05, 0.2), 10).rotation.z = s * 0.3
		"lamp":  # a great camp lantern on a stump: brass top and bottom, a fire in the middle
			_ball( Plush.fabric(Color(0.42, 0.3, 0.2)), Vector3(0, 0.2, 0), Vector3(1.7, 0.7, 1.7), 14)
			_disc(0.62, 0.12, 0.58, Color(0.72, 0.52, 0.24))
			_disc(0.62, 0.12, 1.62, Color(0.72, 0.52, 0.24))
			_ball( Plush.fabric(Color(0.72, 0.52, 0.24)), Vector3(0, 1.8, 0), Vector3(0.6, 0.5, 0.6), 12)
			for k in 6:
				_ball( Plush.fabric(Color(0.55, 0.4, 0.2)), Vector3(cos(k * TAU / 6.0) * 0.55, 1.1, sin(k * TAU / 6.0) * 0.55), Vector3(0.07, 1.1, 0.07), 6)
			var fire := StandardMaterial3D.new()
			fire.albedo_color = Color(1.0, 0.7, 0.3)
			fire.emission_enabled = true
			fire.emission = Color(1.0, 0.6, 0.2)
			fire.emission_energy_multiplier = 2.5
			_ball( fire, Vector3(0, 1.08, 0), Vector3(0.6, 0.86, 0.6), 14)
		"pearl":
			for k in 7:  # the shell it sits in
				var a := (k - 3) * 0.36
				var rib := _ball( Plush.fabric(Color(1.0, 0.68, 0.66).darkened(0.08 * (k % 2))), Vector3(sin(a) * 0.62, 0.62 + cos(a) * 0.3, -0.52), Vector3(0.38, 1.4, 0.2), 14)
				rib.rotation.z = -a
			_ball( Plush.fabric(Color(1.0, 0.72, 0.7)), Vector3(0, 0.16, 0.06), Vector3(1.7, 0.36, 1.4), 20)
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(0.98, 0.95, 0.98)
			glow.roughness = 0.12
			glow.metallic = 0.15
			glow.emission_enabled = true
			glow.emission = Color(0.85, 0.7, 0.85)
			glow.emission_energy_multiplier = 0.35
			_ball( glow, Vector3(0, 0.84, 0.08), Vector3(1.12, 1.12, 1.12), 28)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.9
	cy.height = 1.6
	cs.shape = cy
	cs.position.y = 0.8
	sb.add_child(cs)
	add_child(sb)


## A felt ball; `size` is how wide, tall and deep it is.
func _ball(mat: Material, at: Vector3, size: Vector3, segments: int) -> MeshInstance3D:
	return Plush.blob(body, mat, at, size * 0.5, segments)


func _disc(r: float, h: float, y: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 0.8
	c.height = h
	mi.mesh = c
	mi.material_override = Perf.mat(col, 0.4)
	mi.position.y = y
	body.add_child(mi)


func is_down() -> bool:
	return hp <= 0.0


func receive_hit(dmg: float, _attacker, _unblockable: bool) -> String:
	if hp <= 0.0:
		return "none"
	hp = maxf(hp - dmg, 0.0)
	_shake = 1.0
	SFX.at("hit", global_position + Vector3(0, 0.8, 0), -5.0)
	FX.puff(global_position + Vector3(randf_range(-0.5, 0.5), 1.0, randf_range(-0.5, 0.5)), {"pumpkin": Color(1.0, 0.65, 0.3), "pudding": Color(0.6, 0.36, 0.24), "pearl": Color(1.0, 0.85, 0.95), "lamp": Color(1.0, 0.75, 0.35)}[look], 8, 0.06)
	if hp <= 0.0:
		FX.burst(global_position + Vector3(0, 0.8, 0), "dust", true)
		body.visible = false
		if on_lost.is_valid():
			on_lost.call()
	elif on_low.is_valid():
		for q in [0.5, 0.25]:
			if hp / max_hp <= q and _said > q:
				_said = q
				on_low.call(q)
	return "ward"  # (not "hit": no hit-stop, and it isn't a toy being hurt)


## A thrown shot is on its way: it lands a moment later.
func shot(dmg: float) -> void:
	await get_tree().create_timer(0.5).timeout
	receive_hit(dmg, null, true)


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	var w := sin(Time.get_ticks_msec() * 0.045) * _shake
	body.rotation.z = w * 0.06
	body.scale = Vector3(1.0 + w * 0.04, 1.0 - w * 0.05, 1.0 + w * 0.04) * BIG
