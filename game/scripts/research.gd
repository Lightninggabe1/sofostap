class_name Research
extends Node3D
## Paddington's field work. A soldier he has studied shows one weak point (this node, on the soldier) for a while:
## the squad hits him harder, and Paddington's own rounds go for the spot and do double. What he learns about each
## kind of soldier adds up over the mission:
##   1   the weak point shows
##   5   he can read them: their wind-ups take a little longer, so everyone sees the blow coming
##   12  the squad always does a little more to that kind, studied or not

const SQUAD := 1.3
const EYE := 2.0
const ALWAYS := 1.1
const READ := 5
const KNOWN := 12
const NAMES := {"melee": "SOLDIERS", "ranged": "POWDER THROWERS", "shield": "SHIELD-BEARERS", "scientist": "SCIENTISTS", "boss": "OFFICERS"}
## Where each kind is weak: the seam a round would open.
const SPOTS := {"melee": Vector3(0.10, 1.02, -0.20), "ranged": Vector3(-0.17, 0.62, -0.20), "shield": Vector3(0.15, 0.24, -0.16)}

const RETICLE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_test_disabled, shadows_disabled;
uniform float left = 1.0;   // how much of its time is left
uniform float lock = 0.0;   // 0 just found .. 1 settled on the spot
uniform float hit = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.56, 0.13);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * mix(1.0, 1.9, lock);
	vec2 q = abs(p);
	float m = max(q.x, q.y);
	float px = fwidth(p.x) * 1.2;
	// four corners closing in
	float corner = (smoothstep(px, 0.0, abs(m - 0.86) - 0.045)) * step(0.48, min(q.x, q.y));
	// a thin ring that runs down with the time, and the spot itself
	float r = length(p);
	float a = atan(p.x, -p.y) / 6.2832 + 0.5;
	float ring = smoothstep(px, 0.0, abs(r - 0.52) - 0.022) * step(a, left) * lock;
	float dot_ = smoothstep(px, 0.0, r - 0.11 - 0.25 * hit);
	float glow = exp(-r * r * 6.0) * (0.28 + 0.6 * hit) * lock;
	ALBEDO = mix(tint, vec3(1.0, 0.95, 0.85), max(dot_ * 0.6, hit));
	ALPHA = clamp(corner * 0.95 + ring * 0.85 + dot_ + glow, 0.0, 1.0);
}
"""
## The sweep: a low wall of light going out from him, bright along the ground, ruled like a screen.
const WAVE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float gone = 0.0;
void fragment() {
	float up = 1.0 - UV.y;
	float edge = smoothstep(0.055, 0.0, up);
	float rule = smoothstep(0.4, 0.6, fract(up * 14.0));
	ALBEDO = mix(vec3(1.0, 0.42, 0.06), vec3(1.0, 0.86, 0.60), edge);
	ALPHA = (edge * 0.9 + (1.0 - up) * (1.0 - up) * 0.30 * (0.5 + 0.5 * rule)) * (1.0 - gone) * smoothstep(0.0, 0.1, gone + 0.05);
}
"""

static var _known := {}  # kind -> how many he has studied
static var _for := 0  # which mission that belongs to
static var _quad: QuadMesh
static var _shaders := {}

var who
var left := 0.0
var total := 10.0
var age := 0.0
var flash := 0.0
var mat: ShaderMaterial


# ---------- what is known ----------

static func _book(main) -> Dictionary:
	var id: int = main.get_instance_id() if main else 0
	if id != _for:
		_for = id
		_known = {}
	return _known


static func count(main, kind: String) -> int:
	return int(_book(main).get(kind, 0))


static func _kind(e) -> String:
	return "boss" if e.hp_floor > 0.0 or e.is_in_group("boss_ring") else str(e.kind)


## enemy.gd asks on every blow: how much harder does it land?
static func mult(e, extra: Dictionary) -> float:
	if e.weak != null and is_instance_valid(e.weak):
		if extra.has("eye"):
			e.weak.flash = 1.0
			return float(extra["eye"])
		return SQUAD
	return ALWAYS if count(e.main, _kind(e)) >= KNOWN else 1.0


## enemy.gd, winding up: soldiers he can read take longer over it.
static func slow(e) -> float:
	return 1.22 if count(e.main, _kind(e)) >= READ else 1.0


# ---------- studying ----------

## One soldier: marks him for `secs`, and it counts `n` towards his kind.
static func study(t, e, secs: float, n := 1) -> void:
	if not e.is_alive():
		return
	var again: bool = e.weak != null and is_instance_valid(e.weak)
	if again:
		e.weak.left = maxf(e.weak.left, secs)
		e.weak.total = e.weak.left
	else:
		var w := Research.new()
		w.who = e
		w.left = secs
		w.total = secs
		e.weak = w
		e.add_child(w)
	if again and n < 2:
		return
	var k := _kind(e)
	var book := _book(t.main)
	var was: int = book.get(k, 0)
	book[k] = was + n
	if t.main.hud and was < KNOWN and book[k] >= KNOWN:
		t.main.hud.show_banner("FIELD NOTES", "%s: every blow counts for more now" % NAMES.get(k, k.to_upper()), 2.4)
		SFX.play("study_up", -4.0)
	elif t.main.hud and was < READ and book[k] >= READ:
		t.main.hud.show_banner("FIELD NOTES", "%s: you can see their blows coming" % NAMES.get(k, k.to_upper()), 2.4)
		SFX.play("study_up", -4.0)


## The sweep (Study), or one long look at one soldier (Hard Stare).
static func sweep(t, fx: Dictionary) -> void:
	var r: float = fx["radius"]
	SFX.at("study", t.global_position + Vector3(0, 0.8, 0), -2.0 if t.controlled else -10.0, 0.0, false, 0.0)
	if fx.get("one", false):
		var e = t._enemy_towards(t._forward(), r)
		if e != null:
			study(t, e, fx.get("secs", 18.0), int(fx.get("n", 3)))
		return
	var pace: float = r / 0.55
	if not fx.get("quiet", false):
		_wave(t, r, 0.55)
	for e in t._enemies():
		if not e.is_alive() or e.get("unaware") and not t.controlled:
			continue
		var d: float = ((e.global_position - t.global_position) * Vector3(1, 0, 1)).length()
		if d <= r:
			t.get_tree().create_timer(d / pace).timeout.connect(func():
				if is_instance_valid(t) and is_instance_valid(e):
					study(t, e, fx.get("secs", 10.0)))


static func _wave(t, r: float, secs: float) -> void:
	if not _shaders.has("wave"):
		_shaders["wave"] = Shader.new()
		_shaders["wave"].code = WAVE
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.0
	cy.bottom_radius = 1.0
	cy.height = 1.0
	cy.radial_segments = 64
	cy.rings = 1
	cy.cap_top = false
	cy.cap_bottom = false
	mi.mesh = cy
	var m := ShaderMaterial.new()
	m.shader = _shaders["wave"]
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.get_tree().current_scene.add_child(mi)
	mi.global_position = t.global_position + Vector3(0, 0.62, 0)
	mi.scale = Vector3(0.3, 1.2, 0.3)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r, 0.9, r), secs)
	tw.tween_method(func(v: float): m.set_shader_parameter("gone", v), 0.0, 1.0, secs * 1.15)
	tw.chain().tween_callback(mi.queue_free)


## Case Closed: a thin circle on the ground drawing in on him.
static func close_in(t, fx: Dictionary) -> void:
	SFX.at("case_ring", t.global_position + Vector3(0, 0.6, 0), 0.0 if t.controlled else -8.0, 0.0, false, 0.0)
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.994
	tm.outer_radius = 1.0
	tm.rings = 72
	tm.ring_segments = 4
	mi.mesh = tm
	var m := MFX.umat(Color(1.0, 0.56, 0.13, 0.9), false, true)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.get_tree().current_scene.add_child(mi)
	mi.global_position = t.global_position + Vector3(0, 0.06, 0)
	var r: float = fx["radius"]
	mi.scale = Vector3(r, 1, r)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.7, 1, 0.7), fx["secs"]).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)


# ---------- the mark on one soldier ----------

func _ready() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(0.62, 0.62)
	if not _shaders.has("reticle"):
		_shaders["reticle"] = Shader.new()
		_shaders["reticle"].code = RETICLE
	mat = ShaderMaterial.new()
	mat.shader = _shaders["reticle"]
	mat.render_priority = 9
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_place(0.0)


func spot() -> Vector3:
	return global_position


func _place(k: float) -> void:
	var at: Vector3 = SPOTS.get(who.kind, SPOTS["melee"]) * float(who.size)
	position = Vector3(0, 0.65 * who.size, 0).lerp(at.rotated(Vector3.UP, who.face_yaw), k)


func _process(delta: float) -> void:
	age += delta
	left -= delta
	flash = maxf(flash - delta * 5.0, 0.0)
	if left <= 0.0 or not is_instance_valid(who) or not who.is_alive():
		if is_instance_valid(who) and who.weak == self:
			who.weak = null
		queue_free()
		return
	var k := smoothstep(0.0, 0.32, age)
	_place(k)
	mat.set_shader_parameter("lock", k)
	mat.set_shader_parameter("left", left / total)
	mat.set_shader_parameter("hit", flash)


# ---------- shooting what he has studied ----------

## A string of aimed rounds (Quickdraw, Crossfire, Case Closed): each finds a soldier, the studied ones first, and
## leaves the gun whose turn it is.
static func volley(t, fx: Dictionary) -> void:
	var had := {}  # rounds each soldier has taken, so that nobody is passed over as they move about
	for k in int(fx["n"]):
		t.get_tree().create_timer(float(fx.get("gap", 0.08)) * k).timeout.connect(_one.bind(t, fx, k, had))


static func _one(t, fx: Dictionary, k: int, had: Dictionary) -> void:
	if not is_instance_valid(t) or not t.is_inside_tree() or t.state != t.S.ABILITY:
		return  # knocked over: the rest stays in the cylinders
	var fwd: Vector3 = t._forward()
	var found: Array = []
	for e in t._enemies():
		if not e.is_alive():
			continue
		var to: Vector3 = (e.global_position - t.global_position) * Vector3(1, 0, 1)
		var d := to.length()
		if d > fx["range"] or (d > 0.4 and fwd.dot(to / d) < fx.get("wide", 0.3)):
			continue
		var marked: bool = e.weak != null and is_instance_valid(e.weak)
		found.append([(0.0 if marked else 100.0) + d + 1000.0 * int(had.get(e.get_instance_id(), 0)), e, marked])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var marks := found.filter(func(f): return f[2])
	if not marks.is_empty():
		found = marks
	var arm := k % 2
	var rig = t.rig_anim
	if found.is_empty():
		if rig and rig.held(1):
			rig.shot(t, {"arm": arm if rig.held(0) else 1}, t.global_position + Vector3(0, 0.8, 0) + fwd * float(fx["range"]))
		return
	var e = found[0][1]
	had[e.get_instance_id()] = int(had.get(e.get_instance_id(), 0)) + 1
	var at: Vector3 = e.weak.spot() if e.weak != null and is_instance_valid(e.weak) else e.global_position + Vector3(0, 0.7, 0)
	if fx.get("turn", false):
		t.face_yaw = t._yaw_to(e.global_position)
	if rig and rig.held(1):
		rig.shot(t, {"arm": arm if rig.held(0) else 1}, at)
	var push: Vector3 = ((e.global_position - t.global_position) * Vector3(1, 0, 1)).normalized()
	e.take_hit(fx["dmg"] * t.buff_dmg * t.might, fx["stagger"], push * fx.get("knock", 1.5), true, {"source": t, "eye": EYE})
	if t.controlled and k % 3 == 0:
		FX.shake(0.12)
