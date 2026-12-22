class_name Umbrella
extends Node3D
## The umbrella a friend puts up when it rains (roam.gd). Eight felt panels in two colours on a wooden stick.

const PAIRS := [[Color(0.9, 0.3, 0.36), Color(1.0, 0.94, 0.86)], [Color(0.3, 0.55, 0.85), Color(1.0, 0.94, 0.86)],
	[Color(1.0, 0.78, 0.3), Color(0.98, 0.56, 0.3)], [Color(0.55, 0.4, 0.78), Color(0.95, 0.72, 0.85)], [Color(0.34, 0.66, 0.5), Color(0.92, 0.95, 0.75)]]
const RIBS := 8
static var _tops := {}

var amount := 0.0
var top: MeshInstance3D


## `tall` and `wide`: the size of whoever is holding it.
func _init(which: int, tall: float, wide: float) -> void:
	var r := clampf(wide * 0.72, 0.4, 0.9)
	var up := tall + 0.1
	var pole := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.014
	c.bottom_radius = 0.018
	c.height = up + r * 0.42 - tall * 0.3
	c.radial_segments = 8
	c.rings = 1
	pole.mesh = c
	pole.material_override = Plush.fabric(Color(0.5, 0.34, 0.2), 0.1)
	pole.position = Vector3(0, tall * 0.3 + c.height * 0.5, 0)
	add_child(pole)
	top = MeshInstance3D.new()
	top.mesh = _canopy(which % PAIRS.size())
	top.position.y = up
	top.set_meta("r", r)
	add_child(top)
	position = Vector3(-wide * 0.36, 0, -0.12)
	rotation.z = -0.1
	set_meta("keep", true)
	set_open(0.0)


func set_open(k: float) -> void:
	amount = k
	visible = k > 0.02
	var r: float = top.get_meta("r")
	top.scale = Vector3(r * lerpf(0.12, 1.0, k), r * lerpf(1.7, 1.0, k), r * lerpf(0.12, 1.0, k))


## A shallow dome 1 wide each way, scalloped between the ribs.
static func _canopy(which: int) -> ArrayMesh:
	if _tops.has(which):
		return _tops[which]
	var mesh := ArrayMesh.new()
	for half in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in RIBS:
			if k % 2 != half:
				continue
			for i in 4:
				for j in 4:
					var q := [_at(k, i, j), _at(k, i + 1, j), _at(k, i + 1, j + 1), _at(k, i, j + 1)]
					for v in [0, 1, 2, 0, 2, 3]:
						st.set_uv(Vector2(q[v].x, q[v].z))
						st.add_vertex(q[v])
		st.generate_normals()
		st.commit(mesh)
		var m: StandardMaterial3D = Plush.fabric(PAIRS[which][half]).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(half, m)
	_tops[which] = mesh
	return mesh


## i goes out from the middle, j across one panel.
static func _at(k: int, i: int, j: int) -> Vector3:
	var out := i / 4.0
	var side := j / 4.0
	var a := (k + side) * TAU / RIBS
	var sag := sin(side * PI)
	var r := out * (1.0 - 0.07 * sag * out)
	return Vector3(cos(a) * r, 0.42 * (1.0 - out * out) + 0.05 * sag * out * out, sin(a) * r)
