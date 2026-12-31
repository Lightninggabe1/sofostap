class_name FlipScene
extends Node3D
## Sheepy takes hold of Waddle: he throws him up, Waddle turns over once in the air with his underside to us, and Sheepy
## catches him by the beak with an arm under his tummy. One shot, about four seconds, with the world held still. Two
## stand-ins play it at the spot where Sheepy stands; any tap or key ends it. It's shown in full once per save, and after
## that Waddle is only flipped over in his arm (arsenal.gd flip).

const LENGTH := 4.1
const UP := 0.95  # when he leaves Sheepy's paws ...
const CAUGHT := 2.85  # ... and when he lands in them
## when, where the camera is, what it looks at, how wide it sees: all from where Sheepy stands, -z ahead of him
const SHOT := [
	[0.00, Vector3(1.85, 0.66, -2.45), Vector3(0.0, 0.52, -0.30), 42.0],
	[0.95, Vector3(1.45, 0.70, -2.70), Vector3(0.0, 0.66, -0.35), 42.0],
	[1.40, Vector3(0.60, 1.10, -2.85), Vector3(0.0, 1.14, -0.50), 42.0],
	[2.45, Vector3(0.12, 1.24, -2.35), Vector3(0.0, 1.17, -0.50), 40.0],
	[2.85, Vector3(0.40, 0.78, -2.30), Vector3(0.0, 0.64, -0.30), 40.0],
	[4.10, Vector3(0.22, 0.66, -1.95), Vector3(0.02, 0.62, -0.25), 38.0]]

var main
var toy
var t := 0.0
var sheep: Node3D
var duck: Node3D  # the stand-in for Waddle, while he's loose
var a  # Sheepy's rig
var arm: Arsenal
var cam: Camera3D
var was: Camera3D
var hidden: Array = []
var let_go := true  # nothing was being pressed a moment ago, so the next press means skip
var said := {}


static func play(m, who) -> FlipScene:
	var s := FlipScene.new()
	s.main = m
	s.toy = who
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(s)
	return s


func _ready() -> void:
	global_position = toy.global_position
	rotation.y = toy.face_yaw
	get_tree().paused = true
	let_go = not Input.is_anything_pressed()
	was = get_viewport().get_camera_3d()
	main.hud.cinema = true
	# whoever stands between him and the camera
	for g in ["enemies", "toys"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and n.visible and (n.global_position - global_position).length() < 4.0:
				n.visible = false
				hidden.append(n)

	sheep = load("res://scripts/lambkin.gd").build()
	add_child(sheep)
	a = sheep.get_meta("rig_anim")
	a.set_physics_process(false)
	a._forms = Forms.all()
	load("res://scripts/gadgets.gd").dress_weapon(sheep.get_meta("arms"), "waddle", 1.0)
	arm = a.held(1)
	var hold: Array = a._full(a._forms["waddle"]["guard"])
	var paws := func(when: float, body: Array, side: float, up: float, out: float, legs: Array) -> Array:
		return [when, body, Vector3(side, up, -out), Vector3.FORWARD, Vector3(-side, up, -out), Vector3.FORWARD, legs]
	a.now = a._full(paws.call(0.0, [-0.10, 0, 0, 0.0], 0.55, -0.62, 0.55, [0.15, -0.15])).duplicate(true)
	a.begin([
		paws.call(0.45, [-0.42, 0, 0, -0.06], 0.42, -0.50, 0.75, [0.45, -0.40]),  # down, both paws round him
		paws.call(0.80, [-0.50, 0, 0, -0.10], 0.40, -0.58, 0.72, [0.60, -0.55]),
		paws.call(1.02, [0.16, 0, 0, 0.05], 0.34, 0.72, 0.60, [0.20, -0.20]),  # and up
		paws.call(1.60, [0.20, 0, 0, 0.0], 0.46, 0.42, 0.78, [0.24, -0.24]),
		paws.call(2.50, [0.14, -0.10, 0, -0.02], 0.44, 0.30, 0.85, [0.34, -0.34]),
		[2.86, [-0.24, -0.70, 0, -0.10], hold[2], hold[3], null, null, [0.70, -0.65]],  # caught: his knees take it
		[3.25, [-0.03, -0.86, 0, 0.0], hold[2], hold[3], null, null, [0.36, -0.36]],
		[4.10, [-0.08, -0.85, 0, -0.01], hold[2], hold[3], null, null, [0.36, -0.36]]])

	duck = load("res://scripts/pip.gd").build()
	add_child(duck)
	var d = duck.get_meta("rig_anim")
	d.carried = true
	cam = Camera3D.new()
	add_child(cam)
	cam.near = 0.05
	var lamp := OmniLight3D.new()  # he's nearly black: enough light to see him by
	lamp.light_color = Color(1.0, 0.95, 0.88)
	lamp.light_energy = 0.9
	lamp.omni_range = 5.0
	lamp.omni_attenuation = 0.7
	lamp.position = Vector3(0.9, 0.5, 0.2)
	cam.add_child(lamp)
	_pose(0.0)
	cam.make_current()


func _process(delta: float) -> void:
	var pressed := Input.is_anything_pressed()
	if t > 0.35 and pressed and let_go:
		finish()
		return
	let_go = not pressed
	t += minf(delta, 0.05)
	if t >= LENGTH:
		finish()
		return
	_pose(minf(delta, 0.05))


func _pose(dt: float) -> void:
	a.now = a.sample(a.track, t)
	a.show_pose(maxf(dt, 0.001), arm, false)
	for i in 2:
		a.legs[i].rotation.x = a.now[6][i]
	var caught := t >= CAUGHT
	arm.visible = caught
	duck.visible = not caught
	if not caught:
		_fly()
	_say(0.42, "squeeze", -14.0)
	_say(UP - 0.06, "swing_heavy", -6.0)
	_say(2.42, "swing", -8.0)
	_say(CAUGHT, "squeeze", -5.0)
	if caught and not said.has("dust"):
		said["dust"] = true
		arm.kick(0.9)
		MFX.haze(global_position + Vector3(0, 0.08, 0), Color(0.62, 0.57, 0.50, 0.35), 7, 0.6, 0.3, Vector2(0.6, 1.6), 0.8)
	# the camera
	var k := 0
	while k < SHOT.size() - 2 and t > SHOT[k + 1][0]:
		k += 1
	var f := smoothstep(0.0, 1.0, inverse_lerp(SHOT[k][0], SHOT[k + 1][0], t))
	var from: Vector3 = to_global(SHOT[k][1].lerp(SHOT[k + 1][1], f))
	var at: Vector3 = to_global(SHOT[k][2].lerp(SHOT[k + 1][2], f))
	cam.fov = lerpf(SHOT[k][3], SHOT[k + 1][3], f)
	if caught:  # the catch is felt, once
		from.y -= 0.05 * exp(-(t - CAUGHT) * 9.0) * cos((t - CAUGHT) * 26.0)
	cam.look_at_from_position(_clear(at, from), at)


## Waddle in the air. First he's lifted; then he goes over quickly, hangs with his underside to us, and comes round.
func _fly() -> void:
	var s := 0.92
	var centre := Vector3(0, 0.45 * s, -0.62)
	var turn := 0.0
	var roll := 0.0
	if t > UP:
		var u := t - UP
		centre.y += 0.86 * (1.0 - exp(-u * 5.0)) + 0.03 * u
		turn = deg_to_rad(78.0 * (1.0 - exp(-u * 4.5)) + 12.0 * u)
		roll = 0.22 * sin(u * 1.4)
	else:
		centre.y += 0.03 * smoothstep(0.45, 0.7, t) - 0.03 * smoothstep(0.7, UP, t)
	var b := Basis(Vector3.RIGHT, turn) * Basis(Vector3.UP, roll)
	var fall := clampf(inverse_lerp(2.38, CAUGHT, t), 0.0, 1.0)
	if fall > 0.0:  # over once more, half round, and down into the arm
		var f := fall * fall * (3.0 - 2.0 * fall)
		var home := global_transform.affine_inverse() * (arm.get_child(0) as Node3D).global_transform
		var end := home.basis.orthonormalized()
		var goal := home * Vector3(0, 0.45, 0)
		s = lerpf(s, home.basis.x.length(), f)
		centre = centre.lerp(goal, fall * fall)
		b = Basis(Vector3.RIGHT, f * TAU) * Basis(b.get_rotation_quaternion().slerp(end.get_rotation_quaternion(), f))
	duck.transform = Transform3D(b.scaled(Vector3.ONE * s), centre - b * Vector3(0, 0.45 * s, 0))


## Nothing solid between the lens and what it looks at.
func _clear(at: Vector3, from: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at, from, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return from if hit.is_empty() else at.lerp(hit["position"], 0.92)


func _say(when: float, sound: String, db: float) -> void:
	var id := "%s%.2f" % [sound, when]
	if t >= when and not said.has(id):
		said[id] = true
		SFX.play(sound, db)


func finish() -> void:
	set_process(false)
	for n in hidden:
		if is_instance_valid(n):
			n.visible = true
	if is_instance_valid(was):
		was.make_current()
	main.hud.cinema = false
	get_tree().paused = false
	queue_free()
