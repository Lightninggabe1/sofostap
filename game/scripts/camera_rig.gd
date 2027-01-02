extends Node3D
## Over-the-shoulder camera (Helldivers-style): close behind the toy, shifted right,
## so the toy sits left of centre and is always seen from the back.
## Desktop: hold right mouse to look around. Phone: right-side drags look around,
## and the camera gently swings round to follow joystick steering.

const SHOULDER := 0.72  # how far right of the toy the camera sits: the toy fills the left third, the way ahead stays clear
const DISTANCE := 1.75  # far enough back to see over the toy's head and where you're going
const COMBAT_DISTANCE := 2.6  # eases back when soldiers are close, so a fight fits on screen
const PIVOT_H := 1.03  # the arm swings round a point just above the toy's head (toys are 1 m tall)
const PITCH := -0.22  # resting tilt: a little above, looking slightly down past the toy
const FOLLOW_RATE := 0.8  # phones only: how quickly the camera swings round behind sideways movement
const FOLLOW_PAUSE := 2.5  # seconds after a manual look before auto-follow resumes

var target: Node3D
var yaw := 0.0
var pitch := PITCH
var trauma := 0.0
var cam: Camera3D
var arm: SpringArm3D
var noise_t := 0.0
var since_look := 99.0
var fov_kick := 0.0
var drive := 0.0  # 1 behind the wheel of a Papillon: further back, straight behind, no shoulder
var tip: Node3D  # where the spring arm says the camera should be; the camera eases toward it
var combat := 0.0  # 0..1, eased
var combat_check := 0.0
var combat_want := 0.0
var room := SHOULDER  # how far right there is space to stand before a wall, eased
var speed_fx := 0.0  # parkour flow, eased: widens the view as the toy speeds up


func _ready() -> void:
	arm = SpringArm3D.new()
	arm.spring_length = DISTANCE
	arm.margin = 0.25
	# only walls pull the camera in; soldiers right behind you used to shove it into your toy's
	# back. Anyone too close to the lens is hidden instead (enemy.gd).
	arm.collision_mask = 1
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	arm.shape = probe
	add_child(arm)
	tip = Node3D.new()
	arm.add_child(tip)
	cam = Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.05
	cam.far = 200.0
	add_child(cam)
	# a soft light just behind the lens, so the toy's back isn't a dark blob with the lamps ahead of it
	if OS.get_environment("SOFO_LITE") == "" and not OS.has_feature("web"):
		var fill := OmniLight3D.new()
		fill.light_color = Color(1.0, 0.95, 0.88)
		fill.light_energy = 0.55
		fill.omni_range = 4.5
		fill.omni_attenuation = 1.6
		fill.light_specular = 0.1
		fill.position = Vector3(-0.4, 0.3, 0.2)
		cam.add_child(fill)
	cam.make_current()
	FX.camera_rig = self


## Quick zoom-in that eases back out, for big moments.
func punch(amount: float) -> void:
	fov_kick = amount


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func rotate_by(delta_px: Vector2) -> void:
	var k := Settings.look_scale()
	yaw -= delta_px.x * 0.006 * k
	pitch = clampf(pitch - delta_px.y * 0.004 * k * (-1.0 if int(Settings.value("invert_y")) == 1 else 1.0), -0.9, 0.15)
	since_look = 0.0


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotate_by(event.relative)


func _process(delta: float) -> void:
	since_look += delta
	combat_check -= delta
	if combat_check <= 0.0 and target:
		combat_check = 0.25
		combat_want = 0.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_alive() and not e.get("unaware") and e.global_position.distance_to(target.global_position) < 7.0:
				combat_want = 1.0
				break
	combat = lerpf(combat, combat_want, 1.0 - exp(-(2.5 if combat_want > combat else 0.8) * delta))
	if drive > 0.0:
		combat_want = 0.0
	var fl: float = target.get("flow") if target and target.get("flow") != null else 0.0
	if drive <= 0.0:
		speed_fx = lerpf(speed_fx, fl, 1.0 - exp(-3.0 * delta))
	arm.spring_length = lerpf(DISTANCE, COMBAT_DISTANCE, combat) + 0.9 * speed_fx + 5.4 * drive
	if target:
		var goal := target.global_position + Vector3(0, PIVOT_H + 1.25 * drive, 0)
		if target.get("wallrun_t") != null and float(target.get("wallrun_t")) > 0.0:
			goal += (target.get("wall_n") as Vector3) * 1.2  # wall-running: stand off the wall, not squashed into it
		global_position = global_position.lerp(goal, 1.0 - exp(-(12.0 + 14.0 * drive) * delta))
		_follow(delta)
	rotation = Vector3(0, yaw, 0)
	arm.rotation = Vector3(pitch, 0, 0)
	var want := tip.global_transform
	var k := 1.0 - exp(-(14.0 + 10.0 * drive) * delta)
	cam.global_transform = Transform3D(want.basis, cam.global_position.lerp(want.origin, k)) if cam.global_position.distance_to(want.origin) < 6.0 else want
	trauma = maxf(trauma - delta * 1.6, 0.0)
	fov_kick = lerpf(fov_kick, 0.0, 1.0 - exp(-4.0 * delta))
	cam.fov = 62.0 + 4.0 * combat + 12.0 * speed_fx - fov_kick
	var s := trauma * trauma
	noise_t += delta * 40.0
	# the arm keeps the camera out of the wall behind you; this keeps its step to the right out of the wall beside you
	var side := want.basis.x
	var beside := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + side * (SHOULDER + 0.3), 1))
	var free := SHOULDER if beside.is_empty() else maxf(cam.global_position.distance_to(beside["position"]) - 0.3, 0.0)
	room = free if free < room else lerpf(room, free, 1.0 - exp(-5.0 * delta))  # in at once, out gently
	cam.h_offset = room * (1.0 - drive) + sin(noise_t * 1.3) * 0.14 * s
	cam.v_offset = cos(noise_t * 1.7) * 0.11 * s
	cam.rotation.z = sin(noise_t * 0.9) * 0.035 * s


## Steering sideways slowly turns the camera that way, so the toy stays seen from behind.
func _follow(delta: float) -> void:
	# only while free-running on a phone (it fought the player's own look-around in fights)
	if speed_fx < 0.4 or not target.get("parkour") or target.get("zip_u") == null:
		return
	if since_look < 1.2 or not ("velocity" in target):
		return
	if target.zip_u >= 0.0:
		var zv: Vector3 = target.zip_b - target.zip_a
		yaw = lerp_angle(yaw, atan2(-zv.x, -zv.z), 1.0 - exp(-2.0 * delta))
		return
	if since_look < FOLLOW_PAUSE or not ("velocity" in target):
		return
	if FX.hud == null or not FX.hud.show_touch:
		return  # with a mouse you steer the camera yourself
	var v: Vector3 = target.velocity
	v.y = 0.0
	if v.length() < 1.0:
		return
	var move := v.normalized()
	if move.dot(forward()) < -0.3:
		return  # backing up: don't spin the camera round
	var side := forward().cross(Vector3.UP).dot(move)  # -1..1, how sideways the movement is
	yaw -= side * FOLLOW_RATE * delta
