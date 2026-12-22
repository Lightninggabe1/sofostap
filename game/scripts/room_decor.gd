extends Node3D
## Your room in the palace (roadmap Phase 4): buy furniture with gold, put it where you like,
## turn it, put it away. The layout is saved (stash.gd "room"). It sits under the palace, out of
## sight, and only exists on screen while you're in it.
## A cosy room does something: the squad sets off on each job with part of its ultimate charged.

const R := preload("res://scripts/roam_data.gd")
const W := 14.0
const D := 10.0
const H := 3.7
const O := Vector3(0, -60, -165)  # the middle of the floor
const ENTRY := Vector3(0, -59.9, -161.6)
const WALLS := [Color(0.93, 0.86, 0.74), Color(0.62, 0.7, 0.86), Color(0.72, 0.82, 0.68), Color(0.9, 0.7, 0.7), Color(0.46, 0.4, 0.62)]
const FLOORS := [Color(0.62, 0.45, 0.3), Color(0.42, 0.29, 0.2), Color(0.78, 0.66, 0.5)]
## Where friends make themselves at home: [furniture, offset, height, turned by].
const SEATS := {"sofa": [Vector3(-0.45, 0, 0.05), Vector3(0.45, 0, 0.05)], "armchair": [Vector3(0, 0, 0.05)], "bench": [Vector3(0, 0, 0)], "chair": [Vector3(0, 0, 0)],
	"single": [Vector3(0, 0, 0.2)], "double": [Vector3(-0.4, 0, 0.2)]}

var ch  # roam.gd
var pieces: Array = []  # {id, x, z, q, node, size (footprint before turning), h}
var editing := false
var held = null  # the piece being moved
var held_from := Vector3.ZERO  # x, z, quarter turns before the move
var grab := Vector2.ZERO
var cam: Camera3D
var wall_mats: Array = []
var floor_mi: MeshInstance3D
var wall_nodes: Array = []
var hide_when_editing: Array = []
var guests: Array = []
var ring: MeshInstance3D


func _init(chapter) -> void:
	ch = chapter


func _slab(size: Vector3, at: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	add_child(mi)
	mi.global_position = O + at
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func build() -> void:
	floor_mi = _slab(Vector3(W, 0.4, D), Vector3(0, -0.2, 0), null, true)
	var wall := func(size: Vector3, at: Vector3) -> MeshInstance3D:
		var mi: MeshInstance3D = _slab(size, at, null, true)
		wall_nodes.append(mi)
		return mi
	wall.call(Vector3(W, H, 0.3), Vector3(0, H * 0.5, -D * 0.5 - 0.15))
	wall.call(Vector3(0.3, H, D), Vector3(-W * 0.5 - 0.15, H * 0.5, 0))
	wall.call(Vector3(0.3, H, D), Vector3(W * 0.5 + 0.15, H * 0.5, 0))
	hide_when_editing.append(wall.call(Vector3(W, H, 0.3), Vector3(0, H * 0.5, D * 0.5 + 0.15)))
	var dark := Perf.surface("planks", Color(0.34, 0.23, 0.15), 0.8)
	hide_when_editing.append(_slab(Vector3(W, 0.2, D), Vector3(0, H + 0.1, 0), Perf.mat(Color(0.8, 0.74, 0.64))))
	for x in [-4.6, 0.0, 4.6]:  # ceiling beams
		hide_when_editing.append(_slab(Vector3(0.3, 0.32, D), Vector3(x, H - 0.14, 0), dark))
	# a panelled skirting and a picture rail on every wall you see
	for y in [0.42, 2.7]:
		var th := 0.84 if y < 1.0 else 0.1
		_slab(Vector3(W, th, 0.06), Vector3(0, y, -D * 0.5 + 0.03), dark)
		_slab(Vector3(0.06, th, D), Vector3(-W * 0.5 + 0.03, y, 0), dark)
		_slab(Vector3(0.06, th, D), Vector3(W * 0.5 - 0.03, y, 0), dark)
	# three tall windows onto the night, with sills and curtains
	var pane := StandardMaterial3D.new()
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.albedo_color = Color(0.36, 0.46, 0.8)
	var curtain := Plush.fabric(Color(0.36, 0.3, 0.68))
	for x in [-4.4, 0.0, 4.4]:
		_slab(Vector3(1.5, 1.6, 0.05), Vector3(x, 1.75, -D * 0.5 + 0.04), pane)
		for s in [-1.0, 1.0]:
			_slab(Vector3(0.09, 1.7, 0.1), Vector3(x + s * 0.76, 1.75, -D * 0.5 + 0.07), dark)
			_slab(Vector3(0.34, 1.95, 0.12), Vector3(x + s * 0.98, 1.65, -D * 0.5 + 0.12), curtain)
		_slab(Vector3(0.06, 1.6, 0.08), Vector3(x, 1.75, -D * 0.5 + 0.07), dark)
		_slab(Vector3(1.5, 0.06, 0.08), Vector3(x, 1.75, -D * 0.5 + 0.07), dark)
		_slab(Vector3(1.75, 0.09, 0.22), Vector3(x, 0.92, -D * 0.5 + 0.12), dark)
		_slab(Vector3(2.5, 0.12, 0.14), Vector3(x, 2.63, -D * 0.5 + 0.12), dark)
	var moon := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.28
	mm.bottom_radius = 0.28
	mm.height = 0.02
	moon.mesh = mm
	moon.material_override = Perf.glow(Color(1.0, 0.96, 0.82), 1.6)
	add_child(moon)
	moon.global_position = O + Vector3(4.65, 2.1, -D * 0.5 + 0.075)
	moon.rotation.x = PI * 0.5
	# the hearth on the west wall
	var stone := Perf.surface("ashlar", Color(0.72, 0.68, 0.62), 0.9)
	var hx := -W * 0.5 + 0.35
	_slab(Vector3(0.7, 1.3, 0.45), Vector3(hx, 0.65, -0.95), stone, true)
	_slab(Vector3(0.7, 1.3, 0.45), Vector3(hx, 0.65, 0.95), stone, true)
	_slab(Vector3(0.8, 0.3, 2.6), Vector3(hx, 1.45, 0), stone, true)
	_slab(Vector3(0.6, H - 1.6, 1.7), Vector3(hx - 0.05, 1.6 + (H - 1.6) * 0.5, 0), stone)
	_slab(Vector3(0.1, 1.2, 1.5), Vector3(hx - 0.25, 0.6, 0), Perf.mat(Color(0.08, 0.06, 0.05)))
	_slab(Vector3(1.1, 0.08, 2.4), Vector3(hx + 0.25, 0.04, 0), stone)
	for k in 3:
		var lg := _slab(Vector3(0.14, 0.14, 0.9), Vector3(hx, 0.17 + 0.1 * (k % 2), -0.12 + k * 0.12), Perf.mat(Color(0.3, 0.19, 0.12)))
		lg.rotation.y = 0.3 - k * 0.3
	for k in 3:
		var fl := Plush.blob(self, Perf.glow(Color(1.0, 0.55 + 0.1 * k, 0.18), 3.0), Vector3.ZERO, Vector3(0.12, 0.3 - k * 0.05, 0.16), 8)
		fl.global_position = O + Vector3(hx + 0.02, 0.42, -0.25 + k * 0.25)
		fl.name = "Flame%d" % k
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.62, 0.3)
	fire.light_energy = 2.2
	fire.omni_range = 8.0
	add_child(fire)
	fire.global_position = O + Vector3(hx + 0.9, 0.9, 0)
	fire.name = "Fire"
	var top := OmniLight3D.new()
	top.light_color = Color(1.0, 0.88, 0.7)
	top.light_energy = 1.1
	top.omni_range = 13.0
	add_child(top)
	top.global_position = O + Vector3(1.0, 3.2, 0)
	# the way out
	hide_when_editing.append(_slab(Vector3(1.7, 2.5, 0.12), Vector3(0, 1.25, D * 0.5 - 0.05), dark))
	cam = Camera3D.new()
	cam.fov = 48.0
	add_child(cam)
	cam.global_position = O + Vector3(0, 12.4, 8.6)
	cam.look_at(O + Vector3(0, 0, 1.3))
	ring = MeshInstance3D.new()
	ring.mesh = BoxMesh.new()
	(ring.mesh as BoxMesh).size = Vector3(1, 0.03, 1)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.5, 1.0, 0.6, 0.4)
	ring.material_override = rm
	ring.visible = false
	add_child(ring)
	paint()
	for p in Stash.d["room"]:
		if p is Array and p.size() == 4 and not R.furniture(p[0]).is_empty():
			_put(p[0], p[1], p[2], int(p[3]))
	ch._spot("room_out", ch.F, O + Vector3(0, 0.1, 4.2), "BACK OUTSIDE", "Back to the courtyard", "", 0.3,
		func() -> bool: return ch.in_room, func() -> void:
			ch._rearm_soon("room_out", 1.0)
			ch.leave_room())
	ch._spot("room_edit", ch.F, O + Vector3(4.9, 0.1, 3.4), "DECORATE", "Decorate the room", "", 0.3,
		func() -> bool: return ch.in_room, func() -> void:
			ch._rearm_soon("room_edit", 1.0)
			begin_edit())
	visible = false


func paint() -> void:
	var wm := Perf.surface("plaster", WALLS[int(Stash.d["walls"]) % WALLS.size()], 0.95)
	for w in wall_nodes:
		(w as MeshInstance3D).material_override = wm
	floor_mi.material_override = Perf.surface("planks", FLOORS[int(Stash.d["floor"]) % FLOORS.size()], 0.7)


func show_room(on: bool) -> void:
	visible = on
	if on:
		_seat_guests()


func _process(_delta: float) -> void:
	if not visible:
		return
	var t := Time.get_ticks_msec() * 0.001
	for k in 3:
		var f: Node3D = get_node_or_null("Flame%d" % k)
		if f:
			f.scale.y = (0.3 - k * 0.05) * (1.0 + 0.25 * sin(t * (7.0 + k * 2.3) + k))
	(get_node("Fire") as OmniLight3D).light_energy = 2.1 + 0.3 * sin(t * 9.0) * sin(t * 5.3)


# ---------- furniture ----------

## A piece's model: a prop from the packs, or one built here (prizes you can't buy).
static func model_of(f: Dictionary) -> Node3D:
	if f["path"] == "balaria_bubble":  # a bubble of Balaria's sea on a brass foot, with a coral tower lit up inside
		var lamp := Node3D.new()
		var put := func(mesh: PrimitiveMesh, mat: Material, y: float, s: Vector3) -> void:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			mi.position.y = y
			mi.scale = s
			lamp.add_child(mi)
		var gold := Perf.mat(Color(0.9, 0.68, 0.26), 0.35)
		put.call(CylinderMesh.new(), gold, 0.06, Vector3(0.6, 0.06, 0.6))
		put.call(CylinderMesh.new(), gold, 0.24, Vector3(0.12, 0.16, 0.12))
		put.call(TorusMesh.new(), gold, 0.44, Vector3(0.24, 0.24, 0.24))
		put.call(CylinderMesh.new(), Perf.mat(Color(0.93, 0.86, 0.68), 0.9), 0.5, Vector3(0.44, 0.03, 0.44))
		put.call(CylinderMesh.new(), Perf.glow(Color(1.0, 0.55, 0.5), 0.6), 0.7, Vector3(0.13, 0.2, 0.13))
		var roof := CylinderMesh.new()
		roof.top_radius = 0.0
		put.call(roof, Perf.mat(Color(0.7, 0.32, 0.34), 0.7), 0.97, Vector3(0.2, 0.08, 0.2))
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.55, 0.88, 1.0, 0.28)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		glass.emission_enabled = true
		glass.emission = Color(0.25, 0.6, 0.75)
		glass.emission_energy_multiplier = 0.4
		put.call(SphereMesh.new(), glass, 0.82, Vector3(0.84, 0.84, 0.84))
		return lamp
	if f["path"] != "quincer_clock":
		return (load("res://assets/" + f["path"]) as PackedScene).instantiate()
	# Rivett's clock: a tall case, a big pale face stopped at a quarter past six, two brass bells
	var n := Node3D.new()
	var wood := Perf.mat(Color(0.4, 0.26, 0.16), 0.6)
	var brass := Perf.mat(Color(0.9, 0.68, 0.26), 0.35)
	var dark := Perf.mat(Color(0.12, 0.1, 0.12), 0.6)
	var add := func(mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = at
		mi.rotation = rot
		n.add_child(mi)
	var box := func(s: Vector3) -> BoxMesh:
		var m := BoxMesh.new()
		m.size = s
		return m
	var disc := func(r: float, h: float) -> CylinderMesh:
		var m := CylinderMesh.new()
		m.top_radius = r
		m.bottom_radius = r
		m.height = h
		m.radial_segments = 24
		return m
	add.call(box.call(Vector3(0.8, 0.22, 0.5)), wood, Vector3(0, 0.11, 0))
	add.call(box.call(Vector3(0.6, 1.3, 0.38)), wood, Vector3(0, 0.85, 0))
	add.call(box.call(Vector3(0.4, 0.95, 0.02)), dark, Vector3(0, 0.85, 0.2))
	add.call(box.call(Vector3(0.03, 0.6, 0.03)), brass, Vector3(0, 0.95, 0.22))
	add.call(disc.call(0.11, 0.04), brass, Vector3(0, 0.62, 0.22), Vector3(PI * 0.5, 0, 0))
	add.call(disc.call(0.44, 0.36), wood, Vector3(0, 1.86, 0), Vector3(PI * 0.5, 0, 0))
	add.call(disc.call(0.38, 0.04), Perf.mat(Color(0.95, 0.92, 0.82), 0.7), Vector3(0, 1.86, 0.19), Vector3(PI * 0.5, 0, 0))
	for k in 12:
		var a := k * TAU / 12.0
		add.call(box.call(Vector3(0.025, 0.07 if k % 3 == 0 else 0.04, 0.02)), dark, Vector3(sin(a) * 0.32, 1.86 + cos(a) * 0.32, 0.215), Vector3(0, 0, -a))
	add.call(box.call(Vector3(0.035, 0.2, 0.02)), dark, Vector3(0.0, 1.76, 0.225))
	add.call(box.call(Vector3(0.28, 0.025, 0.02)), dark, Vector3(0.13, 1.86, 0.225))
	for s in [-1.0, 1.0]:
		var bell := SphereMesh.new()
		bell.radius = 0.13
		bell.height = 0.26
		add.call(bell, brass, Vector3(s * 0.22, 2.32, 0))
	return n


func _put(id: String, x: float, z: float, q: int) -> Dictionary:
	var f := R.furniture(id)
	var n := Node3D.new()
	add_child(n)
	var inst := model_of(f)
	n.add_child(inst)
	inst.scale = Vector3.ONE * float(f["s"])
	PalaceLife.paint_props(inst)
	# measure it, then centre it on its own footprint
	var box := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = n.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var c := box.get_center()
	inst.position -= Vector3(c.x, box.position.y, c.z)
	if not f.get("rug", false):
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(box.size.x * 0.92, maxf(box.size.y, 0.4), box.size.z * 0.92)
		cs.shape = sh
		cs.position.y = sh.size.y * 0.5
		sb.add_child(cs)
		n.add_child(sb)
	else:
		n.position.y = 0.01
	if f.get("light", false):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.5)
		l.light_energy = 1.0
		l.omni_range = 4.5
		l.position.y = box.size.y * 0.9
		n.add_child(l)
	var p := {"id": id, "x": x, "z": z, "q": q, "node": n, "size": Vector2(box.size.x, box.size.z), "h": box.size.y, "rug": f.get("rug", false)}
	pieces.append(p)
	_place(p)
	return p


func _place(p: Dictionary) -> void:
	var n: Node3D = p["node"]
	n.global_position = O + Vector3(p["x"], 0.012 if p["rug"] else 0.0, p["z"])
	n.rotation.y = p["q"] * PI * 0.5


func _foot(p: Dictionary) -> Rect2:
	var s: Vector2 = p["size"]
	if int(p["q"]) % 2 == 1:
		s = Vector2(s.y, s.x)
	return Rect2(Vector2(p["x"], p["z"]) - s * 0.5, s)


## Inside the walls, off the hearth and the doorway, and not through anything else.
func fits(p: Dictionary) -> bool:
	var r := _foot(p)
	if r.position.x < -W * 0.5 or r.end.x > W * 0.5 or r.position.y < -D * 0.5 or r.end.y > D * 0.5:
		return false
	if p["rug"]:
		return true
	var small := r.grow(-0.04)
	if small.intersects(Rect2(-W * 0.5, -1.3, 1.5, 2.6)) or small.intersects(Rect2(-1.2, D * 0.5 - 2.2, 2.4, 2.2)):
		return false
	for o in pieces:
		if o != p and not o["rug"] and small.intersects(_foot(o).grow(-0.04)):
			return false
	return true


func placed(id: String) -> int:
	return pieces.filter(func(p): return p["id"] == id).size()


func spare(id: String) -> int:
	return Stash.get_n("owned", id) - placed(id)


## Take a piece out of storage, or buy it, and stand it in the first free place.
func take(id: String) -> String:
	drop()
	var f := R.furniture(id)
	var bought := false
	if spare(id) <= 0:
		if f.get("prize", false):
			return "Find all twelve moon buttons"
		if Stash.gold() < int(f["price"]):
			return "Not enough gold"
		Stash.add_gold(-int(f["price"]))
		Stash.add("owned", id, 1)
		bought = true
	var p := _put(id, 0.0, 0.0, 0)
	for rr in 40:  # spiral out from the middle until it fits
		var a := rr * 2.4
		p["x"] = snappedf(cos(a) * rr * 0.17, 0.25)
		p["z"] = snappedf(sin(a) * rr * 0.12, 0.25)
		if fits(p):
			break
	if not fits(p):
		pieces.erase(p)
		(p["node"] as Node).queue_free()
		_store()
		return "No space left: it's in storage" if bought else "No space for it"
	_place(p)
	SFX.play("coin" if bought else "place", -4.0)
	_hold(p)
	_store()
	return ""


func _hold(p) -> void:
	held = p
	if p != null:
		held_from = Vector3(p["x"], p["z"], p["q"])
	_ring()


func _ring() -> void:
	ring.visible = editing and held != null
	if not ring.visible:
		return
	var r := _foot(held).grow(0.08)
	ring.scale = Vector3(r.size.x, 1, r.size.y)
	ring.global_position = O + Vector3(r.get_center().x, 0.03, r.get_center().y)
	(ring.material_override as StandardMaterial3D).albedo_color = Color(0.5, 1.0, 0.6, 0.42) if fits(held) else Color(1.0, 0.3, 0.3, 0.5)


## Let go: it stays if it fits, or goes back where it was.
func drop() -> void:
	if held == null:
		return
	if not fits(held):
		held["x"] = held_from.x
		held["z"] = held_from.y
		held["q"] = int(held_from.z)
		SFX.play("ui_back", -6.0)
	_place(held)
	held_from = Vector3(held["x"], held["z"], held["q"])
	_ring()
	_store()


func turn() -> void:
	if held == null:
		return
	held["q"] = (int(held["q"]) + 1) % 4
	_place(held)
	_ring()
	SFX.play("ui_tap", -4.0)
	if fits(held):
		held_from = Vector3(held["x"], held["z"], held["q"])
		_store()


func put_away() -> void:
	if held == null:
		return
	pieces.erase(held)
	(held["node"] as Node).queue_free()
	held = null
	_ring()
	SFX.play("place", -6.0)
	_store()


func floor_at(p: Vector2) -> Vector2:
	var a := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	var k := (O.y - a.y) / d.y
	var q := a + d * k - O
	return Vector2(q.x, q.z)


## A finger or the mouse on the floor: pick up what's under it.
func press(p: Vector2) -> void:
	var q := floor_at(p)
	var hit = null
	for o in pieces:  # solid things before the rug they stand on; a little slack for tall pieces
		var r := _foot(o).grow(0.12)
		r.position.y -= float(o["h"]) * 0.35
		r.size.y += float(o["h"]) * 0.35
		if r.has_point(q) and (hit == null or hit["rug"]):
			hit = o
	if hit != held:
		drop()
	_hold(hit)
	if hit != null:
		grab = Vector2(hit["x"], hit["z"]) - q
		SFX.play("ui_tap", -8.0)


func drag(p: Vector2) -> void:
	if held == null:
		return
	var q := floor_at(p) + grab
	held["x"] = snappedf(clampf(q.x, -W * 0.5, W * 0.5), 0.25)
	held["z"] = snappedf(clampf(q.y, -D * 0.5, D * 0.5), 0.25)
	_place(held)
	_ring()


func _store() -> void:
	var out: Array = []
	for p in pieces:
		out.append([p["id"], p["x"], p["z"], p["q"]])
	Stash.d["room"] = out
	Stash.save()


## Each thing adds a little; a second copy of the same thing adds half, a third a quarter.
func cosy() -> int:
	var seen := {}
	var total := 0.0
	for p in pieces:
		var n: int = seen.get(p["id"], 0)
		seen[p["id"]] = n + 1
		total += float(R.furniture(p["id"]).get("cosy", 2)) / pow(2.0, n)
	return int(round(total))


## How much of the ultimate the squad starts a job with (0 to 50).
func rested() -> float:
	return minf(cosy(), 50.0)


# ---------- decorating ----------

func begin_edit() -> void:
	editing = true
	held = null
	for g in guests:
		(g as Node3D).visible = false
	for n in hide_when_editing:
		(n as Node3D).visible = false
	for t in ch.main.toys:
		t.visible = false
		t.process_mode = Node.PROCESS_MODE_DISABLED
	cam.make_current()
	_studio(true)
	ch.panel.open("decor")


## Decorating: the HUD, the floating labels and the sky make way for the room.
func _studio(on: bool) -> void:
	ch.main.hud.visible = not on
	ch.main.gear_wheel.visible = not on
	for s in ch.spots:
		(s["label"] as Node3D).visible = false
	ch.day.env.background_mode = Environment.BG_COLOR if on else Environment.BG_SKY
	ch.day.env.background_color = Color(0.05, 0.035, 0.09)


func end_edit() -> void:
	drop()
	held = null
	editing = false
	_ring()
	for n in hide_when_editing:
		(n as Node3D).visible = true
	for i in ch.main.toys.size():
		var t = ch.main.toys[i]
		t.visible = true
		t.process_mode = Node.PROCESS_MODE_INHERIT
		t.global_position = ENTRY + Vector3(i * 0.9 - 0.9, 0.1, 0)
		t.velocity = Vector3.ZERO
	ch.main.camera_rig.cam.make_current()
	_studio(false)
	_seat_guests()
	Stash.save()
	ch.main.hud.show_banner("COSINESS %d" % cosy(), "Each job starts with your ultimate %d%% charged" % int(rested()), 3.0)


## Up to four friends who aren't in the squad settle on whatever there is to sit on.
func _seat_guests() -> void:
	for g in guests:
		(g as Node).queue_free()
	guests.clear()
	var pool: Array = ["sophie", "boubou", "waddle", "flopsy", "pip", "grey", "melon", "lasagna", "rudolph", "doudou"].filter(func(id: String) -> bool:
		if not ch.main.ToyScript.KITS.has(id):
			return false
		for t in ch.main.toys:
			if t.kit_id == id:
				return false
		return true)
	pool.shuffle()
	for p in pieces:
		if not SEATS.has(p["id"]):
			continue
		for s in SEATS[p["id"]]:
			if pool.is_empty() or guests.size() >= 4:
				return
			var yaw: float = p["q"] * PI * 0.5
			var at: Vector3 = O + Vector3(p["x"], 0, p["z"]) + Basis(Vector3.UP, yaw) * (s as Vector3)
			at.y = O.y + _seat_y(p)
			guests.append(ch.still_toy(pool.pop_back(), self, at, yaw + PI))


## The height of the seat: look straight down onto the piece's middle.
func _seat_y(p: Dictionary) -> float:
	return {"sofa": 0.42, "armchair": 0.42, "bench": 0.42, "chair": 0.46, "single": 0.5, "double": 0.5}.get(p["id"], 0.4)
