extends Node3D
## Third-person orbit camera with trauma-based shake.
## Desktop: hold right mouse to orbit. Phone: the HUD forwards right-side drags.

var target: Node3D
var yaw := 0.0
var pitch := -0.32
var trauma := 0.0
var cam: Camera3D
var arm: SpringArm3D
var noise_t := 0.0


func _ready() -> void:
	arm = SpringArm3D.new()
	arm.spring_length = 5.0
	arm.margin = 0.2
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 200.0
	arm.add_child(cam)
	cam.make_current()
	FX.camera_rig = self


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func rotate_by(delta_px: Vector2) -> void:
	yaw -= delta_px.x * 0.006
	pitch = clampf(pitch - delta_px.y * 0.004, -1.05, -0.08)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotate_by(event.relative)


func _process(delta: float) -> void:
	if target:
		var goal := target.global_position + Vector3(0, 1.0, 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-10.0 * delta))
	rotation = Vector3(0, yaw, 0)
	arm.rotation = Vector3(pitch, 0, 0)
	trauma = maxf(trauma - delta * 1.6, 0.0)
	var s := trauma * trauma
	noise_t += delta * 40.0
	cam.h_offset = sin(noise_t * 1.3) * 0.14 * s
	cam.v_offset = cos(noise_t * 1.7) * 0.11 * s
	cam.rotation.z = sin(noise_t * 0.9) * 0.035 * s
