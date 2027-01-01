class_name Prewarm
extends Node
## Hidden loading. The slow part of showing a new area for the first time is the graphics
## card building the shaders and uploading the textures for everything in it, which freezes
## the game for a moment (a long one on a phone). Prewarm looks at a list of views through a
## small off-screen camera that shares the game world, so that work happens while the player
## is busy with something else (holding a button, riding a lift) instead of in the middle of
## a fight. Nothing is drawn on the screen.

signal finished

const FRAMES_PER_VIEW := 2

var views: Array = []  # [[from: Vector3, to: Vector3], ...]
var done := false
var _vp: SubViewport
var _cam: Camera3D
var _i := 0
var _f := 0


## Starts warming the given views at once, under parent. Await `finished`, or check `done`.
static func start(parent: Node, view_list: Array) -> Prewarm:
	var p := Prewarm.new()
	p.views = view_list
	parent.add_child(p)
	return p


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = SubViewport.new()
	_vp.size = Vector2i(320, 180)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = get_viewport().msaa_3d  # same pipeline settings as the screen, so the same shaders
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.far = 220.0
	_vp.add_child(_cam)
	_cam.current = true
	_aim()


func progress() -> float:
	return float(_i) / maxf(views.size(), 1.0)


func _aim() -> void:
	if _i < views.size():
		_cam.look_at_from_position(views[_i][0], views[_i][1])


func _process(_delta: float) -> void:
	if done:
		return
	_f += 1
	if _f < FRAMES_PER_VIEW:
		return
	_f = 0
	_i += 1
	if _i < views.size():
		_aim()
		return
	done = true
	finished.emit()
	queue_free()
