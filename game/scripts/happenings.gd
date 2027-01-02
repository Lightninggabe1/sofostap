extends Node
## Small things that happen while you're wandering in free roam (design/roam.md), one at a time, never during a job:
##   trouble   three soldiers bother one of your friends: see them off for gold and experience
##   star      on a clear night a star falls not far away: whoever finds it gets plants and gold
##   pot       a rainbow ends somewhere: get there before it fades
## You can walk away from any of them. They give up by themselves.

const R := preload("res://scripts/roam_data.gd")
const Scans := preload("res://scripts/scans.gd")
const LAST := {"trouble": 100.0, "star": 80.0, "pot": 60.0}  # seconds before it's over

var ch  # roam.gd
var kind := ""
var at := Vector3.ZERO
var left := 0.0
var wait := 75.0      # until the next one
var who := ""         # trouble: the friend
var foes: Array = []
var awake := false
var node: Node3D
var done := {}        # how many of each (tests)
var _bow_seen := false
var fixed := false    # tests: only when asked


func _init(chapter) -> void:
	ch = chapter
	fixed = Stash.test


func on() -> bool:
	return kind != ""


func tick(delta: float) -> void:
	if ch.director.busy() or ch.games.on() or ch.in_room or ch.in_castle or ch.room.editing:
		if on():
			stop()
		wait = maxf(wait, 25.0)  # some peace after a job
		return
	if on():
		_run(delta)
		return
	if fixed:
		return
	# a rainbow always ends somewhere
	if ch.sky.bow > 0.6 and not _bow_seen:
		_bow_seen = true
		if begin("pot"):
			return
	elif ch.sky.bow < 0.05:
		_bow_seen = false
	wait -= delta
	if wait <= 0.0:
		wait = randf_range(110.0, 200.0)
		var night: bool = ch.day.is_night() and ch.sky.cloud < 0.3
		if not begin("star" if night and randf() < 0.6 else "trouble") and night:
			begin("star")


## True if it could be placed.
func begin(what: String) -> bool:
	var p: Vector3 = ch.main.player.global_position
	who = ""
	if what == "trouble":
		if ch.director.finished() == 0:
			return false  # not before their first job
		var near: Array = []
		for f in R.FRIENDS:
			var d: float = p.distance_to(f[1])
			if d > 18.0 and d < 95.0 and absf(f[1].y) < 0.5 and ch.friends.has(f[0]) and ch.friends[f[0]]["node"].visible and _round(f[1], 3).size() == 3:
				near.append(f)
		if near.is_empty():
			return false
		var f: Array = near.pick_random()
		who = f[0]
		at = f[1]
	else:
		var spots: Array = []
		for k in R.PATCHES:  # somewhere plants grow is somewhere you can get to
			for q in R.PATCHES[k]:
				var d: float = p.distance_to(q)
				if d > 22.0 and d < 70.0:
					spots.append(q)
		if spots.is_empty():
			return false
		at = spots.pick_random()
		for q in _round(at, 1):
			at = q
	kind = what
	left = LAST[what]
	awake = false
	var name: String = ch.main.ToyScript.KITS[who]["name"] if who != "" else ""
	match kind:
		"trouble":
			for q in _round(at, 3):
				var e = ch._wilden(q, 0, "melee")
				e.process_mode = Node.PROCESS_MODE_DISABLED  # they stand over your friend until you come
				var to: Vector3 = at - q
				e.rotation.y = 0.0
				if e.get("model"):
					e.model.rotation.y = atan2(-to.x, -to.z)
				foes.append(e)
			ch.radio(name.to_upper(), ["Um. There are three soldiers here and they aren't buying anything. Help?",
				"They want my lunch! Somebody!", "I told them you were my friends. Now they want to meet you. Please hurry."].pick_random(), 5.0, true)
			SFX.play("alarm", -12.0)
		"star":
			_glow(Color(1.0, 0.95, 0.7), 26.0)
			_streak()
			ch.radio("LITTLE BRIGHT", "Did you see that? A star came down! Quick, before it goes out.", 4.5, true)
		"pot":
			_glow(Color(1.0, 0.8, 0.35), 9.0)
			ch.radio("SNOWY", "There's always something at the end of a rainbow. This one's close. Run!", 4.5, true)
	ch._refresh_objective()
	return true


func _run(delta: float) -> void:
	left -= delta
	var d: float = ch.main.player.global_position.distance_to(at)
	if kind == "trouble":
		if not awake and d < 15.0:
			awake = true
			for e in foes:
				if is_instance_valid(e):
					e.process_mode = Node.PROCESS_MODE_INHERIT
			SFX.play("horn_charge", -12.0)
		if awake:
			left = maxf(left, 5.0)  # nobody runs off in the middle of a fight
			if foes.filter(func(e): return is_instance_valid(e) and e.is_alive()).is_empty():
				_saved()
				return
			if d > 60.0:
				left = 0.0
	else:
		if node:
			node.rotation.y += delta * 0.8
			node.scale = Vector3.ONE * clampf(left / 6.0, 0.05, 1.0)
		if d < 1.9:
			_found()
			return
	if left <= 0.0:
		ch.pop({"trouble": "The soldiers got bored and left", "star": "The star went out", "pot": "The rainbow took it back"}[kind], Color(0.8, 0.82, 0.95))
		stop()


func _saved() -> void:
	var name: String = ch.main.ToyScript.KITS[who]["name"]
	done["trouble"] = done.get("trouble", 0) + 1
	Stash.add_gold(25)
	for t in ch.main.toys:
		Stash.add("xp", t.kit_id, 15)
		ch.fit(t)
	SFX.play("victory", -8.0)
	ch.main.hud.show_banner("%s IS SAFE" % name.to_upper(), "+25 gold · +15 experience each", 2.6)
	ch.radio(name.to_upper(), ["You came! I knew you'd come. I was nearly sure.", "Thank you! I had them right where they wanted me.", "My heroes. Do you want half my lunch?"].pick_random(), 4.0, true)
	Badges.did("rescue")
	_end()


func _found() -> void:
	done[kind] = done.get(kind, 0) + 1
	SFX.play("coin")
	FX.burst(at + Vector3(0, 0.8, 0), "magic", true)
	if kind == "star":
		Stash.add_gold(15)
		var id: String = R.PLANT_ORDER.pick_random()
		Stash.add("plants", id, 3)
		ch.main.hud.show_banner("A FALLEN STAR", "+15 gold · +3 %s" % R.PLANTS[id]["name"], 2.6)
		Badges.did("star")
	else:
		Stash.add_gold(40)
		ch.main.hud.show_banner("THE END OF THE RAINBOW", "+40 gold", 2.6)
	_end()


func stop() -> void:
	for e in foes:
		if is_instance_valid(e) and e.is_alive():
			FX.puff(e.global_position + Vector3(0, 0.5, 0), ch.PUFF, 12, 0.06)
			e.queue_free()
	_end()


func _end() -> void:
	foes.clear()
	kind = ""
	if node:
		node.queue_free()
		node = null
	Stash.save()
	ch._refresh_objective()


func objective() -> String:
	if kind == "trouble":
		return "%s needs help" % str(ch.main.ToyScript.KITS[who]["name"]).capitalize()
	return {"star": "Find the fallen star", "pot": "Get to the end of the rainbow"}.get(kind, "")


## Up to n clear places to stand round a point.
func _round(p: Vector3, n: int) -> Array:
	var out: Array = []
	var space: PhysicsDirectSpaceState3D = ch.get_world_3d().direct_space_state
	for ring in [2.0, 2.8]:
		for k in 8:
			var q: Vector3 = p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0 + ring) * ring
			q.y = p.y
			if out.size() < n and Scans.clear_at(ch, q) and out.all(func(o: Vector3) -> bool: return o.distance_to(q) > 1.3) \
					and not space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.6, 0), q - Vector3(0, 0.6, 0), 1)).is_empty():
				out.append(q)
	return out


## Something shining on the ground, with a column of light you can see from the other side of town.
func _glow(col: Color, tall: float) -> void:
	node = Node3D.new()
	node.set_meta("keep", true)
	ch.floors[ch.F].add_child(node)
	node.global_position = at
	if kind == "star":
		for k in 5:
			var b := Plush.blob(node, Perf.glow(col, 2.4), Vector3(0, 0.55, 0), Vector3(0.12, 0.34, 0.1), 10)
			b.rotation.z = k * TAU / 5.0
			b.position += Vector3(-sin(b.rotation.z), cos(b.rotation.z), 0) * 0.2
	else:
		Plush.blob(node, Plush.fabric(Color(0.2, 0.18, 0.24)), Vector3(0, 0.32, 0), Vector3(0.42, 0.34, 0.42), 16)
		for k in 7:
			Plush.blob(node, Perf.glow(col, 0.9), Vector3(cos(k * 1.05) * 0.2, 0.62 + 0.05 * (k % 2), sin(k * 1.05) * 0.2), Vector3(0.12, 0.05, 0.12), 10)
	var beam := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.5
	cy.bottom_radius = 0.5
	cy.height = tall
	cy.cap_top = false
	cy.cap_bottom = false
	beam.mesh = cy
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 col : source_color;
void fragment() {
	ALBEDO = col;
	ALPHA = 0.3 * smoothstep(0.0, 1.0, UV.y);
}
"""
	sm.shader = sh
	sm.set_shader_parameter("col", col)
	beam.material_override = sm
	beam.position.y = tall * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(beam)


## The star on its way down.
func _streak() -> void:
	var s := Node3D.new()
	s.set_meta("keep", true)
	ch.floors[ch.F].add_child(s)
	Plush.blob(s, Perf.glow(Color(1.0, 0.97, 0.8), 4.0), Vector3.ZERO, Vector3(0.7, 0.7, 0.7), 10)
	Plush.blob(s, Perf.glow(Color(0.8, 0.88, 1.0), 2.0), Vector3(0, 0, 5.0), Vector3(0.3, 0.3, 5.0), 10)
	var from := at + Vector3(-60, 75, -45)
	s.global_position = from
	s.look_at(at)
	node.visible = false
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", at, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var it: WeakRef = weakref(node)  # it may be found or gone before the streak lands
	tw.tween_callback(func() -> void:
		var n: Node3D = it.get_ref()
		if n != null:
			n.visible = true
			FX.burst(n.global_position + Vector3(0, 0.6, 0), "magic", true)
			SFX.at("el_magic", n.global_position, 2.0, 0.0, true)
		s.queue_free())
