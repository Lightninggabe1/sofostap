class_name Portraits
extends RefCounted
## Little round pictures of every toy (game/ui/faces) and of the furniture (game/ui/pieces),
## photographed from the real models by tools/photo_booth.gd. If one is missing, a felt dot with
## the toy's element icon stands in.

static var _tex := {}


## A toy's model alone, standing with its feet at 0 (no fighting, no AI): title, friends, photos.
static func make(kit: Dictionary) -> Node3D:
	var mdl: Node3D
	match kit["model"]:
		"teddy":
			mdl = Plush.make_teddy()
		"sheep":
			mdl = Plush.make_sheep()
		"simple":
			mdl = Plush.make_simple(kit["spec"])
		"lambkin":
			mdl = preload("res://scripts/lambkin.gd").build()
		"bruin":
			mdl = preload("res://scripts/bruin.gd").build()
		"pip":
			mdl = preload("res://scripts/pip.gd").build()
		"reindeer":
			mdl = preload("res://scripts/reindeer.gd").build()
		"snorlax":
			mdl = preload("res://scripts/snorlax.gd").build()
		"scan":
			mdl = ToyModel.make_scanned(kit["scan"], kit["height"], kit.get("scan_yaw", 0.0), kit.get("props", []), kit.get("fabric", "fleece"))
		_:
			mdl = Plush.make_rabbit(kit.get("fur", Color(0.74, 0.62, 0.48)))
	mdl.scale = Vector3.ONE * kit["scale"]
	var n := Node3D.new()
	n.add_child(mdl)
	return n


static func _get_tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]


static func draw(ci: CanvasItem, id: String, c: Vector2, r: float, kit: Dictionary, dim := false) -> void:
	var col: Color = FX.el_color(kit.get("el", "dust"))
	var t := _get_tex("res://ui/faces/%s.webp" % id)
	ci.draw_circle(c, r, col.darkened(0.5 if t else 0.2))
	if t:
		ci.draw_texture_rect(t, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 0.5) if dim else Color.WHITE)
	else:
		Icons.draw(ci, kit.get("el", "dust"), c, r * 0.6, Color.WHITE, col)
	ci.draw_arc(c, r, 0, TAU, 40, col.lightened(0.25), maxf(r * 0.07, 1.5), true)


static func piece(ci: CanvasItem, f: Dictionary, c: Vector2, r: float, on := true) -> void:
	var t := _get_tex("res://ui/pieces/%s.webp" % f["id"])
	if t:
		ci.draw_texture_rect(t, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color.WHITE if on else Color(0.6, 0.55, 0.65, 0.6))
	else:
		ci.draw_circle(c, r * 0.6, Color(0.8, 0.6, 0.4, 1.0 if on else 0.4))


static func has_face(id: String) -> bool:
	return _get_tex("res://ui/faces/%s.webp" % id) != null
