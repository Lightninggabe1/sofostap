extends Node
## Sheepy's body, measured off photos of the real toy (photos/sheepy) and skinned from them by
## models_src/sheepy_finish.py: head, ears, arms, legs and tail each on a joint, with tufts of his own
## wool standing on top. toy.gd swings his arms and ears as it does for every toy; this gives him the
## rest: walking legs, a head that keeps level, a tail that wags.

## Where each joint sits. sheepy_finish.py reads these too, so there is one set of numbers.
const HEAD := Vector3(0, 0.64, 0.01)
const EAR := Vector3(0.16, 0.235, 0.0)
const ARM := Vector3(0.172, 0.555, 0.0)
const LEG := Vector3(0.112, 0.188, 0.0)
const TAIL := Vector3(0, 0.30, 0.13)

const Gadgets := preload("res://scripts/gadgets.gd")
static var _stock := {}  # each toy's meshes and cloth, loaded once: {"mesh", "skin", "tuft"}

## What changes from toy to toy (bruin.gd and pip.gd are built on this script).
var kind := "sheepy"
var arm_at := ARM
var hand := HAND
var hip := 0.32  # the height he leans and spins about

var body: Node3D
var head: Node3D
var tail: Node3D
var legs: Array[Node3D] = []
var ears: Array[Node3D] = []
var clock := randf() * TAU
var stride := 0.0
var walk := 0.0  # 0 standing .. 1 running
var _was := Vector3.ZERO

# his own four weapons (arsenal.gd), swung through the poses in forms.gd
const GRIP := {"silverwake": Vector3(0, 0, 0.095), "eventide": Vector3(0, 0, 0.10), "duskhammer": Vector3(0, -0.045, 0.035), "nightpiercer": Vector3(0, -0.035, 0.015),
	"witness": Vector3(0, -0.045, 0.040), "verdict": Vector3(0, -0.045, 0.040), "scanner": Vector3(0, -0.075, 0.0), "slipstream": Vector3(0, 0, 0.02), "longline": Vector3.ZERO,
	"waddle": Vector3(0, -0.125, 0.14)}
const GRIP2 := {"eventide": Vector3(0, 0, 0.24), "duskhammer": Vector3(0, -0.055, 0.03), "nightpiercer": Vector3(0, -0.03, -0.14),
	"verdict": Vector3(0, -0.045, -0.305), "waddle": Vector3(-0.07, -0.11, -0.13)}  # where the left paw goes
const WORN := ["slipstream"]  # strapped along the arm: it points wherever the arm does
const MOUNT := {"longline": Vector3(0.240, 0.745, 0.06)}  # sits on the body, not in a paw
const HAND := 0.20
static var _forms := {}
var arms: Array[Node3D] = []
var pivot: Node3D
var now: Array = []  # the pose he's in: [_, [lean, spin, tilt, rise], hand, blade, hand, blade, legs, twirl]
var track: Array = []  # the move he's in, from the pose he started it in
var last_t := 0.0
var last_state := -1
var jolts := [0.0, 0.0]  # a gun going off in either paw
var aims := [null, null]  # [where in the world that barrel is pointed, for how much longer]
var prop: Arsenal  # something else in his left paw for a moment (Paddington's scanner)
var shots := 0
var ups := [Vector3.UP, Vector3.UP]
var was_b := [Vector3.FORWARD, Vector3.FORWARD]
var was_tip := [Vector3.ZERO, Vector3.ZERO]
var trails: Array = [null, null]
var stance := 0.0  # how far his legs belong to the pose rather than to walking
var motes: CPUParticles3D


static func build() -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/lambkin.gd").new()
	a.name = "Lambkin"
	a._make(root)
	root.add_child(a)
	return root


static func _load(k: String) -> Dictionary:
	if _stock.has(k):
		return _stock[k]
	var got := {"mesh": {}}
	var sc: Node = (load("res://models/parts/%s_toy.glb" % k) as PackedScene).instantiate()
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		got["mesh"][str(mi.name)] = mi.mesh
	sc.free()
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://models/parts/%s_skin.webp" % k)
	skin.normal_enabled = true
	skin.normal_texture = load("res://models/parts/%s_bump.webp" % k)
	skin.roughness = 1.0
	skin.metallic_specular = 0.1
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP  # light soaks into wool
	var sh := Shader.new()
	sh.code = TUFTS
	var tuft := ShaderMaterial.new()
	tuft.shader = sh
	tuft.set_shader_parameter("skin", skin.albedo_texture)
	tuft.set_shader_parameter("bump", skin.normal_texture)
	got["skin"] = skin
	got["tuft"] = tuft
	_stock[k] = got
	return got


## The bunches of wool standing on him: flat cut-outs seen from both sides, lit the same from either.
const TUFTS := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D bump : hint_normal, filter_linear_mipmap;

void fragment() {
	vec4 s = texture(skin, UV);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL_MAP = texture(bump, UV).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	ALBEDO = s.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
	ALPHA = s.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(skin, 0));
}
"""


func _put(parent: Node3D, id: String) -> void:
	var got := _cloth()
	for k in [id, id + "_tufts"]:
		if got["mesh"].has(k):
			var mi := MeshInstance3D.new()
			mi.name = k.capitalize().replace(" ", "")
			mi.mesh = got["mesh"][k]
			mi.material_override = got["skin"] if k == id else got["tuft"]
			if k != id:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)


func _cloth() -> Dictionary:
	return _load(kind)


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Left ear, arm and leg are the right ones in a mirror; the holder does the mirroring so the
## joint inside takes the same turns as any other toy's.
func _pair(parent: Node3D, id: String, at: Vector3, side: float) -> Node3D:
	var j := _joint(parent, at * Vector3(side, 1, 1))
	var m := _joint(j, Vector3.ZERO)
	m.scale.x = side
	_put(m, id)
	return j


func _make(root: Node3D) -> void:
	body = Plush._frame(root, 0.32)
	_put(body, "body")
	_put(body, "scarf")
	head = _joint(body, HEAD)
	var crown := _joint(head, Vector3(0, 0.166, 0.01))  # hats.gd reads where to sit, and how big, off a head's first child
	crown.scale = Vector3(0.2, 0.215, 0.18)
	_put(head, "head")
	for side in [-1.0, 1.0]:
		var eye := Plush.blob(head, Plush.gloss(Color(0.012, 0.012, 0.016)), Vector3(side * 0.060, 0.272, -0.163), Vector3(0.0255, 0.0255, 0.021), 20)
		eye.rotation = Vector3(-0.35, side * -0.32, 0)
	tail = _joint(body, TAIL)
	_put(tail, "tail")
	pivot = body.get_parent()
	for side in [-1.0, 1.0]:
		arms.append(_pair(body, "arm", ARM, side))
		ears.append(_pair(head, "ear", EAR, side))
		legs.append(_pair(body, "leg", LEG, side))
	root.set_meta("arms", arms)
	root.set_meta("ears", ears)
	root.set_meta("head", head)
	root.set_meta("rig_anim", self)


## On his own two feet: how fast he's really going comes from how far he moved (in step with the
## physics: between two of its steps he hasn't moved at all).
func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not body.is_inside_tree():
		return
	clock += delta
	var at := body.global_position
	var v := (at - _was) / delta
	_was = at
	v.y = 0.0
	var pace := v.length()
	if pace > 30.0:  # moved by the story, not by his legs
		pace = 0.0
	walk = lerpf(walk, clampf(pace / 4.0, 0.0, 1.0), 1.0 - exp(-12.0 * delta))
	stride += delta * (3.0 + 9.5 * walk)
	for i in 2:
		legs[i].rotation.x = lerpf(sin(stride + PI * i) * 0.75 * walk, now[6][i] if stance > 0.0 else 0.0, stance)
	var look := 0.0
	if stance > 0.0 and absf(now[1][1]) < 1.4:  # he keeps his eyes on them while his shoulders turn
		look = clampf(-now[1][1] * 0.8, -0.75, 0.75)
	head.rotation = Vector3(sin(clock * 1.3) * 0.025 + 0.10 * walk, sin(clock * 0.6) * 0.05 * (1.0 - walk) + look, sin(stride) * 0.05 * walk)
	if tail:
		tail.rotation = Vector3(0.15 * sin(clock * 2.1), sin(clock * (3.0 + 9.0 * walk)) * (0.12 + 0.3 * walk), 0)


# ---------- fighting ----------

func pose(_t, p: Dictionary, _delta: float) -> Dictionary:  # drake.gd's way in; his is fight()
	return p


func held(i: int) -> Arsenal:
	if i == 0 and prop != null:
		return prop
	var w := arms[i].get_node_or_null("Weapon")
	return w.get_child(0) as Arsenal if w and w.get_child_count() > 0 else null


## toy.gd asks every frame. True: he has posed himself, weapon and all.
func fight(t, delta: float, move: float) -> bool:
	var w := held(1)
	var S: Dictionary = t.S
	if _forms.is_empty():
		_forms = Forms.all()
	if w == null or _untold(t) or t.wallrun_t > 0.0 or not (t.state in [S.FREE, S.ATTACK, S.ABILITY]):
		stance = move_toward(stance, 0.0, delta * 8.0)
		last_state = -1
		_trail(delta, false)
		take_prop("")
		if w:
			w.want = 0.0
		return false
	var form: Dictionary = _forms[w.look]
	var fresh: bool = t.state != last_state or t.state_t < last_t * 0.5
	last_state = t.state
	last_t = t.state_t
	var beat := 0.0
	var keys: Array = []
	var glow := 0.0
	if t.state == S.ATTACK:
		var a: Dictionary = t.attack
		var heavy: bool = t._is_heavy(a)
		keys = form[a["pose"]] if a.has("pose") else form["heavy"] if heavy else form["light"][t.combo_step % form["light"].size()]
		beat = beat_of(t.state_t, a["start"], a["active"], a["recover"])
		glow = 0.55
		if heavy:
			glow = 1.0 if t.charged else clampf(beat, 0.0, 1.0) * 0.7 if beat < 1.0 else 0.8 * clampf(3.0 - beat, 0.0, 1.0)
			_gather(w, beat < 0.95 and w.pal == null)
	elif t.state == S.ABILITY:
		var own: Array = _own_move(t)
		keys = own if not own.is_empty() else form.get("ability", form["heavy"])
		if t.dive > 0.0 and t.ability["fx"][0].has("side"):
			keys = Forms.flip(keys)
		var at: float = t.ability.get("beat", t.ability["dur"] / 3.0)
		beat = beat_of(t.state_t, at, (t.ability["dur"] - at) * 0.4, (t.ability["dur"] - at) * 0.6)
		glow = 1.0 if beat < 2.0 else 0.4
		_gather(w, w.look == "duskhammer" and beat < 0.9)
		if fresh:
			shots = 0
		if kind == "sheepy" and w.pal == null and t.ability_done.size() > shots:
			shots = t.ability_done.size()
			if Gadgets.LOOKS[w.look].size() > 3:
				recoil(1.4 if w.look == "duskhammer" else 0.8)
				if w.look == "nightpiercer":
					SFX.at("pulse", w.muzzle(), -3.0 if t.controlled else -12.0, 0.06, false, 0.0)
	else:
		_gather(w, false)
	take_prop(t.ability.get("prop", "") if t.state == S.ABILITY and beat < 2.6 else "")
	for i in 2:
		if held(i):
			held(i).want = glow
	if keys.is_empty():
		var g: Array = _full(form["block"] if t.is_blocking() else form["guard"]).duplicate(true)
		var bob := sin(t.anim_t)
		g[1][0] -= 0.16 * move
		g[1][1] *= 1.0 - 0.45 * move
		g[1][3] += sin(clock * 1.7) * 0.005 + absf(bob) * 0.045 * move
		g[2] = (g[2] + Vector3(0, 0.03 * sin(clock * 1.7), 0.35 * bob * move)).normalized()
		if g[4] != null:
			g[4] = (g[4] + Vector3(0, 0.03 * sin(clock * 1.7), -0.45 * bob * move)).normalized()
		_ease_to(g, 1.0 - exp(-13.0 * delta))
		stance = lerpf(stance, 1.0 - move, 1.0 - exp(-10.0 * delta))
	else:
		if fresh or track.is_empty() or not is_same(track[-1], _full(keys[-1])):
			begin(keys)
		now = sample(track, beat)
		stance = move_toward(stance, 1.0, delta * 12.0)
	show_pose(delta, w, not keys.is_empty())
	var ear: float = 0.15 + 0.35 * move if keys.is_empty() else 0.75
	for i in ears.size():
		ears[i].rotation.x = lerpf(ears[i].rotation.x, ear + sin(clock * 1.3 + i) * 0.04, 1.0 - exp(-11.0 * delta))
	return true


## The poses for a move that doesn't belong to the weapon in his paws (forms.gd MOVES), or [].
func _own_move(t) -> Array:
	var book: Dictionary = _forms.get("moves_" + kind, {})
	return book.get(t.ability["name"], [])


## A move nobody has written poses for: toy.gd swings his arms the plain way. (Sheepy uses his weapon's.)
func _untold(t) -> bool:
	if kind == "sheepy" or t.state != t.S.ABILITY or not _own_move(t).is_empty():
		return false
	return t.ability["name"] != Gadgets.weapons(t.kit_id)[t.weapon_i]["ability"]["name"]


## Puts something else in his left paw for a moment; "" gives him his own weapon back.
func take_prop(look: String) -> void:
	if (prop.look if prop else "") == look:
		return
	if prop:
		prop.get_parent().queue_free()
		prop = null
	var own := held(0)
	if own:
		own.visible = look == ""
	if look != "":
		var hinge := Node3D.new()
		hinge.name = "Prop"
		arms[0].add_child(hinge)
		prop = Arsenal.build(look)
		hinge.add_child(prop)


## 0..1 winding up, 1..2 cutting, 2..3 following through.
static func beat_of(s: float, start: float, active: float, recover: float) -> float:
	if s < start:
		return s / maxf(start, 0.001)
	if s < start + active:
		return 1.0 + (s - start) / maxf(active, 0.001)
	return minf(2.0 + (s - start - active) / maxf(recover, 0.001), 3.0)


static var _filled := {}


## Fills in what a pose leaves out, once.
static func _full(k: Array) -> Array:
	var id := hash(k)
	if not _filled.has(id):
		var o := k.duplicate(true)
		for i in [2, 3, 4, 5]:
			if o[i] != null:
				o[i] = o[i].normalized()
		if o.size() < 8:
			o.append(0.0)
		_filled[id] = o
	return _filled[id]


func begin(keys: Array) -> void:
	if now.is_empty():
		now = _full(_forms[held(1).look]["guard"]).duplicate(true)
	var from := now.duplicate(true)
	from[0] = 0.0
	from[1][1] = wrapf(from[1][1], -PI, PI)
	from[7] = 0.0
	if from[4] == null and _full(keys[0])[4] != null:
		from[4] = _left_paw(from)
		from[5] = Vector3.FORWARD
	track = [from]
	for k in keys:
		track.append(_full(k))


func _left_paw(p: Array) -> Vector3:
	var id := held(1).look
	var b := Basis.looking_at(p[3], ups[1] if absf(ups[1].dot(p[3])) < 0.95 else Vector3.BACK)
	return (arm_at * Vector3(2, 0, 0) + p[2] * hand + b * (GRIP2.get(id, GRIP[id]) - GRIP[id])).normalized()


## A curve through b and c that never swings past a key: where the numbers turn round, it stops there.
static func _curve(a: float, b: float, c: float, d: float, f: float, span: float, pt: float, qt: float) -> float:
	var m := (c - b) / span
	var m0 := (b - a) / maxf(-pt, 0.001)
	var m1 := (d - c) / maxf(qt - span, 0.001)
	var t0 := 0.0 if m0 * m <= 0.0 else signf(m) * minf(absf(m0 + m) * 0.5, 3.0 * minf(absf(m0), absf(m)))
	var t1 := 0.0 if m1 * m <= 0.0 else signf(m) * minf(absf(m1 + m) * 0.5, 3.0 * minf(absf(m1), absf(m)))
	var f2 := f * f
	var f3 := f2 * f
	return b * (2.0 * f3 - 3.0 * f2 + 1.0) + t0 * span * (f3 - 2.0 * f2 + f) + c * (3.0 * f2 - 2.0 * f3) + t1 * span * (f3 - f2)


## The pose at a beat: a smooth curve through the keys.
static func sample(tr: Array, beat: float) -> Array:
	var i := 0
	while i < tr.size() - 2 and beat > tr[i + 1][0]:
		i += 1
	var b: Array = tr[i]
	var c: Array = tr[i + 1]
	var a: Array = tr[maxi(i - 1, 0)]
	var d: Array = tr[mini(i + 2, tr.size() - 1)]
	var span: float = maxf(c[0] - b[0], 0.001)
	var f := clampf((beat - b[0]) / span, 0.0, 1.0)
	var pt: float = a[0] - b[0] if i > 0 else -span
	var qt: float = d[0] - b[0] if d != c else span * 2.0
	var o := [beat, [0.0, 0.0, 0.0, 0.0], null, null, null, null, [0.0, 0.0], 0.0]
	for k in 4:
		o[1][k] = _curve(a[1][k], b[1][k], c[1][k], d[1][k], f, span, pt, qt)
	for k in [2, 3, 4, 5]:
		if b[k] != null and c[k] != null:
			var p: Vector3 = a[k] if a[k] != null else b[k]
			var q: Vector3 = d[k] if d[k] != null else c[k]
			var v := Vector3.ZERO
			for x in 3:
				v[x] = _curve(p[x], b[k][x], c[k][x], q[x], f, span, pt, qt)
			o[k] = v.normalized()
		elif c[k] != null:
			o[k] = c[k]  # the left paw lets go
	for k in 2:
		o[6][k] = lerpf(b[6][k], c[6][k], smoothstep(0.0, 1.0, f))
	o[7] = lerpf(b[7], c[7], f)
	return o


func _ease_to(g: Array, k: float) -> void:
	if now.is_empty():
		now = g
		return
	now[1][1] = wrapf(now[1][1], -PI, PI)
	now[7] = 0.0
	for i in 4:
		now[1][i] = lerpf(now[1][i], g[1][i], k)
	if g[4] != null and now[4] == null:
		now[4] = _left_paw(now)
		now[5] = Vector3.FORWARD
	elif g[4] == null:
		now[4] = null
		now[5] = null
	for i in [2, 3, 4, 5]:
		if g[i] != null:
			now[i] = _turn(now[i], g[i], k)
	for i in 2:
		now[6][i] = lerpf(now[6][i], g[6][i], k)


## From one direction towards another, the short way round (over the front if they're opposite).
static func _turn(a: Vector3, b: Vector3, k: float) -> Vector3:
	if a.dot(b) < -0.98:
		a = (a + Vector3(0.1, -0.2, -0.3)).normalized()
	return a.slerp(b, k).normalized()


## Puts him into `now`: body, both arms, and each weapon turned so that its edge leads the cut.
func show_pose(delta: float, w: Arsenal, moving := true) -> void:
	var jolt := 0.0
	for i in 2:
		jolts[i] = move_toward(jolts[i], 0.0, delta * 6.0)
		jolt = maxf(jolt, jolts[i])
		if aims[i] != null:
			aims[i][1] -= delta
			if aims[i][1] <= 0.0:
				aims[i] = null
	var b: Array = now[1]
	var gun: bool = Gadgets.LOOKS[w.look].size() > 3
	pivot.basis = Basis.from_euler(Vector3(b[0] + jolt * 0.10, 0, b[2])) * Basis(Vector3.UP, b[1])
	pivot.position.y = hip + b[3]
	body.position.y = -hip
	var frame := pivot.basis.inverse() if gun else Basis.IDENTITY  # guns stay on target whatever he does under them
	var dirs := [now[4], now[2]]
	var blades := [now[5], now[3]]
	for i in [1, 0]:
		var h = dirs[i]
		if h == null:
			continue
		h = frame * h
		var a := held(i)
		if aims[i] != null and (a != null or MOUNT.has(w.look)):  # this barrel is on somebody
			var to: Vector3 = body.global_transform.affine_inverse() * (aims[i][0] as Vector3) - arms[i].position
			blades[i] = frame.inverse() * to.normalized()
			if not MOUNT.has(w.look):
				h = (to.normalized() + Vector3(0, -0.05, 0)).normalized()
		if a == null:
			arms[i].quaternion = _to(h)
			continue
		var dir: Vector3 = frame * blades[i]
		var up: Vector3 = frame * Vector3.UP
		if a.look in WORN:
			dir = h
		if gun and jolts[i] > 0.0:
			var side := dir.cross(up).normalized()
			var kick: float = jolts[i] * KICK.get(a.look, 0.07)
			dir = dir.rotated(side, kick)
			h = (h as Vector3).rotated(side, kick * 0.6)
		if not gun:
			# which way is the edge going? turn it into the cut
			var sweep: Vector3 = (pivot.basis * dir - was_b[i]) / maxf(delta, 0.001)
			was_b[i] = pivot.basis * dir
			var fast := clampf((sweep.length() - 3.0) / 6.0, 0.0, 1.0) if moving else 0.0
			var to: Vector3 = Vector3.UP.lerp(pivot.basis.inverse() * -sweep.normalized(), fast)
			ups[i] = (ups[i] as Vector3).lerp(to, 1.0 - exp(-(30.0 if fast > 0.3 else 9.0) * delta))
			up = ups[i]
		up = up - dir * up.dot(dir)
		if up.length() < 0.05:
			up = Vector3.BACK - dir * Vector3.BACK.dot(dir)
		arms[i].quaternion = _to(h)
		if a.look in WORN:  # his flipper rolls so that its narrow side lies along the blade's edge
			var z := up.normalized()
			arms[i].basis = Basis((-dir).cross(z), -dir, z)
		var hold := Basis.looking_at(dir, up.normalized())
		if now[7] != 0.0:
			hold = hold * Basis(Vector3.RIGHT, now[7])  # round his finger
		var node := a.get_parent() as Node3D
		var s: float = a.scale.x
		node.basis = arms[i].basis.inverse() * hold
		if MOUNT.has(a.look):
			node.position = arms[i].basis.inverse() * (MOUNT[a.look] - hold * Vector3(0, 0, -0.06 * jolts[i]) - arms[i].position)
		else:
			node.position = Vector3(0, -hand * (0.55 if a.look in WORN else 1.0), 0) - node.basis * (GRIP[a.look] * s)
		if i == 1 and dirs[0] == null:  # the left paw goes to the same weapon
			var at: Vector3 = arms[1].position + arms[1].basis * node.position + hold * (GRIP2[w.look] * s)
			arms[0].quaternion = _to((at - arms[0].position).normalized())
	_trail(delta, moving and not gun)


## How far each gun's muzzle jumps when it goes off.
const KICK := {"duskhammer": 0.55, "witness": 0.62, "verdict": 0.20, "longline": 0.10, "waddle": 0.03}


static func _to(h: Vector3) -> Quaternion:
	return Quaternion(Vector3.DOWN, h) if h.y < 0.999 else Quaternion(Vector3.RIGHT, PI)


func _trail(delta: float, on: bool) -> void:
	for i in 2:
		var a := held(i)
		if a == null or not a.is_inside_tree() or not Arsenal.TIP.has(a.look):
			if trails[i]:
				trails[i].queue_free()
				trails[i] = null
			continue
		if trails[i] == null:
			trails[i] = BladeTrail.new()
			add_child(trails[i])
			if Arsenal.GLOW.has(a.look):
				trails[i].tint(Arsenal.GLOW[a.look])
		var e := a.edge()
		var fast: float = (body.global_basis.inverse() * (e[1] - body.global_position) - was_tip[i]).length() / maxf(delta, 0.001) if on else 0.0
		var swing: float = (e[1] - body.global_position - was_tip[i]).length() / maxf(delta, 0.001) if on else 0.0
		was_tip[i] = e[1] - body.global_position
		trails[i].feed(e[0], e[1], clampf((swing - 5.0) / 7.0, 0.0, 1.0) if fast > 0.0 else 0.0, delta)


## Light drawn into the weapon while he holds it back.
func _gather(w: Arsenal, on: bool) -> void:
	if motes and not is_instance_valid(motes):
		motes = null
	if on and (motes == null or motes.get_parent() != w):
		if motes:
			motes.queue_free()
		motes = CPUParticles3D.new()
		motes.amount = 26
		motes.lifetime = 0.42
		motes.local_coords = true
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		motes.emission_sphere_radius = 0.75
		motes.gravity = Vector3.ZERO
		motes.radial_accel_min = -9.0
		motes.radial_accel_max = -7.0
		motes.initial_velocity_max = 0.0
		motes.position = Vector3(0, 0.05, -Arsenal.REACH[w.look][1] * 0.45)
		motes.particle_flag_align_y = true
		var bit := BoxMesh.new()
		bit.size = Vector3(0.010, 0.085, 0.010)
		motes.mesh = bit
		motes.material_override = MFX.umat(Arsenal.GLOW.get(w.look, Color(0.45, 0.70, 1.0)), false)
		w.add_child(motes)
	if motes:
		motes.emitting = on


func recoil(hard: float, which := 1) -> void:
	jolts[which] = maxf(jolts[which], hard)
	if held(which):
		held(which).kick(minf(hard, 1.2))


## Points one barrel (0 left, 1 right) at a place in the world for a moment.
func aim_at(which: int, at: Vector3, secs := 0.28) -> void:
	aims[which] = [at, secs]


## toy.gd: a cut has just landed (or missed).
func landed(t, a: Dictionary) -> void:
	var w := held(1)
	if w == null or w.look != "eventide":
		return
	if a.get("crash", false):
		crash(t, 1.4 if t._is_heavy(a) else 1.0)


## The big blade meets the ground.
func crash(t, size: float) -> void:
	var at: Vector3 = t.global_position + t._forward() * 1.25
	MFX.cracks(at, Color(0.42, 0.68, 1.0), 7, 1.5 * size, false)
	MFX.sparks(at + Vector3(0, 0.15, 0), Color(0.75, 0.88, 1.0), int(16 * size), Vector2(4, 9))
	FX.puff(at + Vector3(0, 0.1, 0), Color(0.62, 0.64, 0.70), int(12 * size), 0.10)
	FX.flash(at + Vector3(0, 0.4, 0), Color(0.5, 0.7, 1.0), 4.0 * size, 5.0, 0.16)
	SFX.at("blade_crash", at, 0.0 if t.controlled else -8.0)
	if t.controlled:
		FX.shake(0.55 * size)


## toy.gd: a round leaves the barrel. True: drawn here.
func shot(t, a: Dictionary, end: Vector3) -> bool:
	var w := held(1)
	if w == null or Gadgets.LOOKS[w.look].size() < 4:
		return false
	if kind != "sheepy" or w.pal != null:
		return Rounds.fire(self, t, a, end)
	var big: bool = w.look == "duskhammer"
	var hard: float = a.get("power", 1.0) * (1.25 if big and t._is_heavy(t.attack) else 1.0)
	recoil((1.0 if big else 0.7) * minf(hard, 1.5))
	var from := w.muzzle()
	var way := (end - from).normalized()
	var wide := (0.05 if big else 0.018) * hard
	var root := Node3D.new()
	t.get_tree().current_scene.add_child(root)
	root.global_position = (from + end) * 0.5
	if absf(way.y) < 0.98 and from.distance_to(end) > 0.05:
		root.look_at(end, Vector3.UP)
	var tw := root.create_tween().set_parallel(true)
	for k in 2:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.radial_segments = 6
		cy.rings = 1
		cy.height = from.distance_to(end)
		cy.top_radius = wide * (0.35 if k == 0 else 1.0)
		cy.bottom_radius = cy.top_radius * 0.4
		mi.mesh = cy
		mi.rotation.x = -PI / 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := MFX.umat(Color(0.90, 0.97, 1.0) if k == 0 else Color(0.25, 0.52, 1.0, 0.55), false, true)
		mi.material_override = m
		root.add_child(mi)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.10 + (0.10 if big else 0.02))
	# rings thrown off the muzzle
	for k in (3 if big else 1):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.80
		tm.outer_radius = 1.0
		tm.rings = 20
		tm.ring_segments = 4
		ring.mesh = tm
		ring.rotation.x = PI / 2
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := MFX.umat(Color(0.35, 0.62, 1.0, 0.8), false, true)
		ring.material_override = m
		root.add_child(ring)
		ring.global_position = from + way * (0.05 + 0.22 * k)
		ring.scale = Vector3.ONE * 0.03
		var r := (0.20 - 0.05 * k) * (1.0 if big else 0.5) * hard
		tw.tween_property(ring, "scale", Vector3(r, r * 0.4, r), 0.13)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.16)
	tw.chain().tween_callback(root.queue_free)
	MFX.sparks(end, Color(0.7, 0.85, 1.0), 10 if big else 4, Vector2(2, 6))
	FX.flash(from, Color(0.5, 0.7, 1.0), 4.0 if big else 2.0, 4.0, 0.09)
	SFX.at("handcannon" if big else "pulse", from, (0.0 if t.controlled else -9.0) - (0.0 if big else 4.0), 0.05, false, 0.0)
	return true
