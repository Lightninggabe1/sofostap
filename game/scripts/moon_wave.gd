extends Node3D
## A crescent of moonlight off Sheepy's Moon Threads: flies straight ahead and cuts each soldier it
## passes once, fading as it goes. "cross" lays a second crescent over the first.

const SPEED := 17.0
var who
var fx := {}
var dir := Vector3.FORWARD
var gone := 0.0
var cut: Array = []
var mat: StandardMaterial3D


func setup(t, effect: Dictionary, way: Vector3) -> void:
	who = t
	fx = effect
	dir = way
	t.get_tree().current_scene.add_child(self)
	global_position = t.global_position + Vector3(0, 0.75, 0) + dir * 0.5
	look_at(global_position + dir)
	mat = MFX.umat(fx.get("color", Color(0.62, 0.75, 1.0)) * 1.6, true, true)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	var tilt := randf_range(-0.5, 0.5)
	for k in (2 if fx.get("cross", false) else 1):
		var mi := MeshInstance3D.new()
		mi.mesh = _crescent(fx["width"])
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.z = tilt + (0.0 if not fx.get("cross", false) else (0.7 if k == 0 else -0.7))
		add_child(mi)
	SFX.at("swing", global_position, -4.0 if t.controlled else -12.0, 0.2, false, 0.0)


## A moon lying across the way it flies, bright along its front edge and thinning to nothing behind.
static func _crescent(w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	for i in n:
		var q: Array = []
		for s in [i, i + 1]:
			var a := lerpf(-1.25, 1.25, float(s) / n)
			var rim := Vector3(sin(a) * w, 0, -cos(a) * w * 0.62)
			q.append([rim, rim + Vector3(0, 0, w * 0.55 * pow(cos(a / 1.25 * PI / 2), 0.8))])
		for v in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
			st.set_color(Color(1, 1, 1, 1) if v[1] == 0 else Color(0, 0, 0, 0))
			st.add_vertex(q[v[0]][v[1]])
	return st.commit()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(who):
		queue_free()
		return
	var step := SPEED * delta
	gone += step
	global_position += dir * step
	var left: float = 1.0 - gone / fx["range"]
	if left <= 0.0:
		queue_free()
		return
	mat.albedo_color.a = clampf(left * 2.0, 0.0, 1.0)
	for e in who._enemies():
		if not e.is_alive() or e in cut:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if absf(to.dot(dir)) < 0.55 and absf(to.dot(dir.cross(Vector3.UP))) < fx["width"] + 0.25:
			cut.append(e)
			e.take_hit(fx["dmg"] * who.buff_dmg * who.might, fx["stagger"], dir * 1.5, false, {"source": who})
			MFX.sparks(e.global_position + Vector3(0, 0.8, 0), Color(0.75, 0.85, 1.0), 7)
