extends Node
## Walks a toy into everybody in a level's crowds, standing or strolling, and says who let it through.
##   SOFO_LEVEL=mission Godot --headless --fixed-fps 60 --path game res://tools/bump_test.tscn
var main: Node
var wait := 150
var crowd: Array = []
var i := -1
var t := 0
var dir := Vector3.ZERO
var near := 9.0
var through := 0
var done := 0

func _ready() -> void:
	main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	add_child(main)

func _physics_process(_d: float) -> void:
	wait -= 1
	if wait > 0:
		return
	var you: CharacterBody3D = main.player
	if i < 0:
		for c in main.find_children("CrowdBodies*", "", true, false):
			for w in c.folk:
				if (w["drawn"] as Node3D).is_visible_in_tree():
					crowd.append([c, w])
		print("BUMP %d people" % crowd.size())
		crowd = crowd.slice(0, 140)
		you.set_physics_process(false)
		_next()
		return
	t += 1
	var at: Vector3 = crowd[i][0].where(crowd[i][1])
	if t < 16:  # beside them, keeping up, while a body is found for them
		you.global_position = at + dir * 1.1 + Vector3(0, 0.05, 0)
		return
	var to := at - you.global_position
	to.y = 0
	if t < 60:
		var hit := you.move_and_collide(to.normalized() * minf(0.06, to.length()), false, 0.02)
		near = minf(near, Vector2(at.x - you.global_position.x, at.z - you.global_position.z).length())
		if hit and near < 0.8:
			t = 60
		return
	if near < 0.2:
		through += 1
		print("BUMP FAIL walked through somebody at %s (%s)" % [at.snapped(Vector3.ONE * 0.1), crowd[i][1]["mode"]])
	done += 1
	_next()

func _next() -> void:
	i += 1
	if i >= crowd.size():
		print("BUMP done: %d people, %d let you through" % [done, through])
		get_tree().quit(1 if through > 0 else 0)
		return
	t = 0
	near = 9.0
	dir = Vector3(1, 0, 0).rotated(Vector3.UP, i * 2.4)
