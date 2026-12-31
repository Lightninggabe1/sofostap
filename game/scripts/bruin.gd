extends "res://scripts/lambkin.gd"
## Paddington's body, measured off photos of the real toy by models_src/paddington_finish.py: fleece bear, duffle coat,
## felt hat and card tag. Walking and fighting come from lambkin.gd; his own poses are in forms.gd.

# paddington_finish.py reads these too, so there is one set of numbers
const HEAD_AT := Vector3(0, 0.615, 0.0)
const ARM_AT := Vector3(0.178, 0.535, 0.0)
const LEG_AT := Vector3(0.098, 0.2165, 0.0)
const TAG := Vector3(0.036, 0.586, -0.203)

var hat: Node3D
var tag: Node3D
var _swing := Vector2.ZERO  # the tag's own swing, and how fast it's going
var _lean := 0.0


static func build() -> Node3D:
	var root := Node3D.new()
	var a = load("res://scripts/bruin.gd").new()
	a.name = "Bruin"
	a.kind = "paddington"
	a.arm_at = ARM_AT
	a.hand = 0.21
	a._make(root)
	root.add_child(a)
	return root


func _make(root: Node3D) -> void:
	body = Plush._frame(root, hip)
	_put(body, "body")
	head = _joint(body, HEAD_AT)
	var crown := _joint(head, Vector3(0, 0.135, 0.01))  # hats.gd reads where to sit, and how big, off a head's first child
	crown.scale = Vector3(0.2, 0.19, 0.17)
	_put(head, "head")
	hat = _joint(head, Vector3.ZERO)
	hat.name = "OwnHat"
	_put(hat, "hat")
	for at in [Vector3(-0.0830, 0.1210, -0.1475), Vector3(0.0885, 0.1280, -0.1380)]:  # small, and sunk in the fold of his brow
		var eye := Plush.blob(head, Plush.gloss(Color(0.012, 0.010, 0.010)), at, Vector3(0.0100, 0.0122, 0.0085), 14)
		eye.rotation = Vector3(-0.1, signf(at.x) * -0.45, signf(at.x) * 0.25)
	tag = _joint(body, TAG)
	tag.rotation.z = 0.36
	_put(tag, "tag")
	pivot = body.get_parent()
	for side in [-1.0, 1.0]:
		arms.append(_pair(body, "arm", ARM_AT, side))
		legs.append(_pair(body, "leg", LEG_AT, side))
	root.set_meta("arms", arms)
	root.set_meta("head", head)
	root.set_meta("rig_anim", self)


func _physics_process(delta: float) -> void:
	super(delta)
	if delta <= 0.0 or not body.is_inside_tree():
		return
	# the tag flaps on its string: it lags behind whatever his body does
	var lean: float = pivot.rotation.x + walk * 0.35 * sin(stride * 2.0)
	_swing.y += ((_lean - lean) * 22.0 - _swing.x * 70.0 - _swing.y * 5.0) * delta
	_lean = lerpf(_lean, lean, 1.0 - exp(-14.0 * delta))
	_swing.x = clampf(_swing.x + _swing.y * delta, -0.15, 0.9)
	tag.rotation.x = maxf(_swing.x, 0.0)


## The cylinders: swung out while he loads, spun as they shut, and the rounds left showing on each gun.
func fight(t, delta: float, move: float) -> bool:
	if hat:
		hat.visible = not get_parent().has_meta("hat") and hat_off <= 0.0  # one of his hats at a time
	hat_off = maxf(hat_off - delta, 0.0)
	var done := super(t, delta, move)
	var busy: bool = done and t.state == t.S.ATTACK and t.attack.get("pose", "") == "reload"
	var beat := beat_of(t.state_t, t.attack["start"], t.attack["active"], t.attack["recover"]) if busy else 0.0
	for i in 2:
		var w := held(i)
		if w == null or w.drums.is_empty():
			continue
		var was := w.out
		w.out = smoothstep(0.25, 0.55, beat) * (1.0 - smoothstep(2.05, 2.25, beat)) if busy else move_toward(w.out, 0.0, delta * 9.0)
		if busy and beat > 1.9 and w.whirl <= 0.0 and was > 0.5:
			w.whirl = 24.0
		w.rounds = clampi((t.rounds + (1 if i == 0 else 0)) / 2, 0, 6) if w.look == "witness" else t.rounds
	if done and t.state == t.S.ABILITY and t.ability["name"] in ["HARD STARE", "CASE CLOSED"]:
		head.rotation.x = -0.30 if t.state_t < 0.8 else head.rotation.x  # brim down
	return done


var hat_off := 0.0  # seconds until it's back on his head
