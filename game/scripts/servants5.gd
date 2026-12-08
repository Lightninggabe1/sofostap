extends Node
## Chapter 5: the SERVANTS team (design/chapter5-rework.md, part 2, team B). Sheepy (head butler,
## does the talking), Snowy (shapeshifts), Haneda (chef), Paddington (waiter) and Little Bright
## (maid) walk in past Vanilia at the gate dressed as palace staff and gather what the others need.
##
## Cover: guards pay a servant no mind. Instead each servant has a COVER meter that fills while a
## guard is watching them do something a servant shouldn't: running, fighting, or standing in the
## royal study without a tray or linen to explain it (a guard staring from close up fills it too).
## Full: the cover is BLOWN for 20 s and guards see them as the intruders they are.
##
## Trays (the kitchen pass) and linen (the servants' hall) are an excuse to be anywhere.
## Eavesdrop: stand quietly by a group that's chatting until the ring fills, to hear their gossip.
## What they learn goes on the INTEL board, and each piece makes another team's job easier:
##   BELL TIME    the bell schedule from the steward's desk (the finale's clock)
##   VENT KEY     the hatch key swapped in the kitchen (Hedwig's way into the vents)
##   GUARDS' TEA  Haneda spikes the barracks tea (reinforcements come slower)
##   PATROL ROUTE overheard from two guards (the Killers know where to wait)
##   GOLDHORN     where he keeps his sword (Edith can steal it)
##   KING'S EAR   Sheepy's toast keeps the king in the hall till nine

const TOYS := ["sheepy", "snowy", "haneda", "paddington", "littlebright"]
const START := Vector3(155, 0, 97)  # outside the kitchen door
const TRAYS := Vector3(110, 0, 30)  # the kitchen pass, between the counters
const LINEN := Vector3(182, 0, 24)  # the servants' hall, by the wardrobe
const DESK := Vector3(-186, 0, 40)  # the steward's desk in the royal study
const HOOK := Vector3(194, 0, 50)  # the head cook's key hook by the pantry
const URN := Vector3(80, 0, 72)  # the guards' tea urn, waiting to go out to the barracks
const COVER_SECS := 20.0
## The gossip: who's chatting, where, what you hear, and what it gives.
const GOSSIP := [
	{"id": "goldhorn", "at": Vector3(-26, 0, 62), "look": "gown", "who": "DUCHESS", "intel": "goldhorn", "lines": [
		["DUCHESS", "Champion Goldhorn never leaves the king's side. Not even to dance."],
		["BARON", "And that sword! He hangs it on the throne's back when he sits. Showing off, I call it."]]},
	{"id": "bell", "at": Vector3(160, 0, 52), "look": "cook", "who": "COOK", "intel": "", "lines": [
		["COOK", "Nine o'clock sharp, the king strikes the great bell and the dancing starts."],
		["UNDER-COOK", "The steward keeps the running order on his desk in the study. Guards the thing with his life."]]},
	{"id": "vent", "at": Vector3(172, 0, 72), "look": "maid", "who": "MAID", "intel": "", "lines": [
		["MAID", "Those old vents behind the bread ovens run right up to the ballroom ceiling."],
		["MAID", "Locked, though. Head cook keeps the hatch key on the hook by the pantry."]]},
	{"id": "route", "at": Vector3(34, 0, 150), "look": "", "who": "GUARD", "intel": "route", "lines": [
		["GUARD", "If the bell rings early, the barracks squads come up the Powder Road, through the market."],
		["SERGEANT", "Same way every time. Past the carts, round the fountain, in the side gate."]]},
]
## The intel board, in order: id, name, what it does for the others.
const INTEL := [
	["schedule", "BELL TIME", "the finale's clock"],
	["vent_key", "VENT KEY", "Hedwig's way in"],
	["tea", "GUARDS' TEA", "slower reinforcements"],
	["route", "PATROL ROUTE", "the Killers' ambushes"],
	["goldhorn", "GOLDHORN", "Edith can take his sword"],
	["toast", "KING'S EAR", "the king stays till nine"],
]

var ch
var cover_toys: Array = TOYS.duplicate()  # who the cover meter covers (Hedwig too)
var heard := {}  # gossip id -> true
var listen := {}  # gossip id -> 0..1
var labels := {}  # gossip id -> Label3D
var intel := {}  # intel id -> true
var cover := {}  # toy id -> 0..1 (1: blown)
var blown := {}  # toy id -> seconds left
var carrying := {}  # toy id -> "tray" / "linen"
var props := {}  # toy id -> the tray or linen on them
var livery := {}  # toy id -> the waistcoat and bow tie
var guards: Array = []  # the sergeant and the guard in the courtyard
var watched := false  # a guard has an eye on the player right now (for the HUD)
var why := ""  # what's making them suspicious
var obs_t := 0.0
var active := false


func _init(chapter) -> void:
	ch = chapter


# ---------- building ----------

## The gossiping groups (palace folk, chatting) and the job spots. Before the furniture goes in.
func build() -> void:
	var L = ch.life
	var f := "hall"
	for g in GOSSIP:
		if g["look"] != "":
			for k in 3:
				var a: float = k * TAU / 3.0 + 0.4
				var p: Vector3 = g["at"] + Vector3(sin(a), 0, cos(a)) * 1.3
				L.folk(f, g["look"], p, atan2(g["at"].x - p.x, g["at"].z - p.z) + PI, 0, 0.0, 1.0)  # 0: CHAT
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 46
		l.outline_size = 10
		l.outline_modulate = Color(0.03, 0.03, 0.08)
		l.pixel_size = 0.005
		l.modulate = Color(0.75, 0.9, 1.0)
		l.text = "( … )"
		ch.floors[f].add_child(l)
		l.global_position = g["at"] + Vector3(0, 2.6, 0)
		l.visible = false
		labels[g["id"]] = l
	var yes := func() -> bool: return true
	ch._spot("chef", f, ch._w(f, Vector3(120, 0, 40)), "CHEF'S WHITES", "Haneda: take over the kitchen", "haneda", 1.2, yes, ch._do_chef)
	ch._spot("footman", f, ch._w(f, Vector3(185, 0, 12)), "SHAPESHIFT", "Snowy: become a footman", "snowy", 1.2, yes, ch._do_footman)
	ch._spot("toast", f, ch._w(f, Vector3(6, 1.0, -6)), "TOAST THE KING", "Sheepy: raise a glass to the king (keeps him here till nine)", "sheepy", 1.5,
		func(): return ch.jobs.get("chef", false), _do_toast)
	ch._spot("distract", f, ch._w(f, Vector3(-55, 0, 46)), "SEND HIM AWAY", "Snowy: 'the king wants his guard at once!'", "snowy", 1.2,
		func(): return ch.jobs.get("footman", false), ch._do_distract)
	ch._spot("tray", f, ch._w(f, TRAYS), "TRAY", "Take a tray of drinks (go anywhere)", "", 0.4, func(): return _servant_here(), func(): _take("tray"))
	ch._spot("linen", f, ch._w(f, LINEN), "LINEN", "Take an armful of linen (go anywhere)", "", 0.4, func(): return _servant_here(), func(): _take("linen"))
	ch._spot("schedule", f, ch._w(f, DESK), "TAKE SCHEDULE", "Copy the bell schedule from the steward's desk", "", 1.6,
		func(): return heard.has("bell"), _do_schedule)
	ch._spot("vent_key", f, ch._w(f, HOOK), "SWAP KEY", "Swap the vent hatch key for a fake", "", 1.2, func(): return heard.has("vent"), _do_key)
	ch._spot("tea", f, ch._w(f, URN), "SPIKE TEA", "Haneda: a little something in the guards' tea", "haneda", 1.4,
		func(): return ch.jobs.get("chef", false), _do_tea)


## The servants file in through the kitchen door, in livery. Two guards gossip in the courtyard.
func start() -> void:
	active = true
	var k := 0
	for id in TOYS:
		var t = ch._toy(id)
		t.reparent(ch.floors["hall"])
		t.global_position = START + Vector3((k - 2) * 1.3, 0.2, 0)
		t.velocity = Vector3.ZERO
		t.face_yaw = 0.0
		t.ai_post = null
		t.process_mode = Node.PROCESS_MODE_INHERIT
		cover[id] = 0.0
		dress(t)
		k += 1
	var g: Vector3 = GOSSIP[3]["at"]
	guards = [ch._g("hall", g + Vector3(-1.0, 0, 0), 1, -PI * 0.5, []), ch._g("hall", g + Vector3(1.0, 0, 0), 0, PI * 0.5, [])]
	ch._named(guards[0], "SERGEANT")


# ---------- every frame ----------

func _process(delta: float) -> void:
	if not active or ch.stage != "infiltrate":
		return
	for id in blown.keys():
		blown[id] -= delta
		if blown[id] <= 0.0:
			blown.erase(id)
			cover[id] = 0.0
			ch.radio(_name(id), "Back in character. Nobody remembers my face. Probably.", 2.5)
	for id in cover_toys:
		var t = ch._toy(id)
		var on := not blown.has(id) and _in_grounds(t.global_position)
		if on:
			t.set_meta("servant", true)
		elif t.has_meta("servant"):
			t.remove_meta("servant")
		if livery.has(id):
			(livery[id] as Node3D).visible = not blown.has(id)
	var p = ch.main.player
	if p and p.kit_id in cover_toys and not blown.has(p.kit_id):
		_cover_tick(p, delta)
	else:
		watched = false
	_listen_tick(delta)


## Whether a guard is watching the player, and what about the player is fishy.
func _cover_tick(p, delta: float) -> void:
	obs_t -= delta
	if obs_t <= 0.0:
		obs_t = 0.2
		watched = false
		var close := false
		var eye_d := INF
		for e in ch.get_tree().get_nodes_in_group("enemies"):
			if not e.is_alive() or not e.unaware:
				continue
			var to: Vector3 = p.global_position - e.global_position
			if absf(to.y) > 3.0:
				continue
			to.y = 0.0
			var d := to.length()
			if d > 11.0:
				continue
			if e._forward().dot(to / maxf(d, 0.01)) < e.view_cos and d > 1.2:
				continue
			var q := PhysicsRayQueryParameters3D.create(e.global_position + Vector3(0, 1.1, 0), p.global_position + Vector3(0, 0.6, 0), 1)
			if not ch.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				continue
			watched = true
			eye_d = minf(eye_d, d)
		close = eye_d < 3.0
		why = ""
		if watched:
			var v: Vector3 = p.velocity
			v.y = 0.0
			if p.state == p.S.ATTACK or p.state == p.S.ABILITY:
				why = "fighting"
			elif v.length() > 4.6:
				why = "running"
			elif _restricted(p.global_position) and not carrying.has(p.kit_id):
				why = "no business here"
			elif close:
				why = "he's staring"
	var id: String = p.kit_id
	if carrying.has(id) and (p.state == p.S.ATTACK or p.state == p.S.ABILITY):
		_drop(id)
	var rate := -0.12
	match why:
		"fighting":
			rate = 0.9
		"running":
			rate = 0.45
		"no business here":
			rate = 0.3
		"he's staring":
			rate = 0.06
	cover[id] = clampf(cover.get(id, 0.0) + rate * delta, 0.0, 1.0)
	if cover[id] >= 1.0:
		_blow(p)


func _blow(t) -> void:
	blown[t.kit_id] = COVER_SECS
	_drop(t.kit_id)
	ch.main.hud.show_banner("COVER BLOWN", "%s looks nothing like a servant for %ds" % [_name(t.kit_id), int(COVER_SECS)], 2.5)
	ch.radio(_name(t.kit_id), ["Oh dear. He's looking right at me.", "Act natural. ACT NATURAL."][randi() % 2], 2.0, true)


## Stand by a chatting group, quietly and in cover, until the ring fills.
func _listen_tick(delta: float) -> void:
	var p = ch.main.player
	for g in GOSSIP:
		var id: String = g["id"]
		var l: Label3D = labels[id]
		if heard.has(id):
			l.visible = false
			continue
		var d: float = p.global_position.distance_to(g["at"]) if p else INF
		l.visible = d < 30.0
		if id == "route" and (guards.is_empty() or not is_instance_valid(guards[0]) or not guards[0].is_alive()):
			l.visible = false
			continue  # nobody left to overhear
		var ok: bool = p != null and p.kit_id in cover_toys and not blown.has(p.kit_id) and d < 4.2 and Vector2(p.velocity.x, p.velocity.z).length() < 3.0
		if ok:
			listen[id] = listen.get(id, 0.0) + delta / 4.0
			var n := int(listen[id] * 5.0)
			l.text = "LISTENING " + "■".repeat(n) + "□".repeat(5 - n)
			l.modulate = Color(0.5, 1.0, 0.7)
			if listen[id] >= 1.0:
				_heard(g)
		else:
			l.text = "( … )" if d > 6.0 else "( … ) stand still nearby"
			l.modulate = Color(0.75, 0.9, 1.0)


func _heard(g: Dictionary) -> void:
	var id: String = g["id"]
	heard[id] = true
	listen.erase(id)
	for ln in g["lines"]:
		ch.radio(ln[0], ln[1], 3.8)
	if g["intel"] != "":
		_intel(g["intel"])
	else:
		ch.main.hud.show_banner("OVERHEARD", {"bell": "The steward's desk, in the royal study", "vent": "The key hook, by the pantry"}.get(id, ""), 2.5)
	ch._refresh_objective()


func _intel(id: String) -> void:
	if intel.has(id):
		return
	intel[id] = true
	ch.jobs[id] = true
	for it in INTEL:
		if it[0] == id:
			ch.main.hud.show_banner("INTEL: " + it[1], it[2], 2.6)
	if ch.main.player:
		FX.number(ch.main.player.global_position + Vector3(0, 1.9, 0), "INTEL +1", Color(0.5, 0.9, 1.0), true)
	SFX.play("ui_order")
	if done():
		ch.jobs["servants_done"] = true
		ch.radio("SHEEPY", "That's everything, Dragon. The servants have done their bit. Now we smile and pour drinks.", 4.0)
		ch.radio("DRAGON", "Lovely work. Keep smiling till nine.", 3.0)
		ch._check_finale()
	ch._refresh_objective()


func done() -> bool:
	for it in INTEL:
		if not intel.has(it[0]):
			return false
	return true


# ---------- jobs ----------

func _do_toast() -> void:
	ch._do_toast()
	_intel("toast")


func _do_schedule() -> void:
	ch.radio("PADDINGTON", "Nine o'clock: the king's speech, then he strikes the bell. Nine-oh-two: dancing. I've copied it all.", 4.0, true)
	_intel("schedule")


func _do_key() -> void:
	ch.radio(_name(ch.main.player.kit_id), "Real key in my pocket, fake key on the hook. Hedwig, your vents are open.", 3.5, true)
	ch.radio("HEDWIG", "Thank you, darling.", 2.0)
	_intel("vent_key")


func _do_tea() -> void:
	ch.radio("HANEDA", "A little wasabi in every cup. The barracks will be on the loo all night.", 3.5, true)
	_intel("tea")


func _take(what: String) -> void:
	var t = ch.main.player
	_drop(t.kit_id)
	carrying[t.kit_id] = what
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	if what == "tray":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32
		cm.bottom_radius = 0.32
		cm.height = 0.04
		mi.mesh = cm
		mi.material_override = ch._mat(Color(0.85, 0.85, 0.88), 0.3, 0.8)
		for k in 3:
			var gl := MeshInstance3D.new()
			var gm := CylinderMesh.new()
			gm.top_radius = 0.05
			gm.bottom_radius = 0.03
			gm.height = 0.16
			gl.mesh = gm
			gl.material_override = ch._glow(Color(1.0, 0.85, 0.5), 0.6)
			gl.position = Vector3(cos(k * 2.1) * 0.16, 0.1, sin(k * 2.1) * 0.16)
			n.add_child(gl)
		n.position = Vector3(0.25, 0.95, -0.2)
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.3, 0.38)
		mi.mesh = bm
		mi.material_override = ch._mat(Color(0.96, 0.96, 0.94), 0.95)
		n.position = Vector3(0, 0.7, -0.35)
	n.add_child(mi)
	t.model.add_child(n)
	props[t.kit_id] = n
	SFX.play("ui_tap")
	ch.radio(_name(t.kit_id), "Nobody stops a servant carrying " + ("drinks." if what == "tray" else "towels."), 2.5)
	# the pile is still there for the next one
	var id: String = what
	get_tree().create_timer(1.5).timeout.connect(func(): ch._rearm(id))


func _drop(id: String) -> void:
	carrying.erase(id)
	if props.has(id) and is_instance_valid(props[id]):
		(props[id] as Node).queue_free()
	props.erase(id)


## Something done with the hands (an attack, a takedown) drops whatever they carried.
func on_attack(t) -> void:
	if carrying.has(t.kit_id):
		_drop(t.kit_id)


# ---------- looks ----------

## A black waistcoat-ish band and a white bow tie at the neck.
func dress(t) -> void:
	if livery.has(t.kit_id):
		return
	var ab := AABB()
	var first := true
	for mi in t.model.find_children("*", "MeshInstance3D", true, false):
		var gx: Transform3D = t.model.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		var b: AABB = gx * (mi as MeshInstance3D).get_aabb()
		ab = b if first else ab.merge(b)
		first = false
	var n := Node3D.new()
	t.model.add_child(n)
	var w: float = ab.size.x
	var neck: float = ab.end.y * (0.45 if t.kit_id in ["littlebright", "haneda"] else 0.5)
	var bow: Material = ch._mat(Color(0.95, 0.95, 0.95), 0.6)
	for s in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		var cm := PrismMesh.new()
		cm.size = Vector3(w * 0.18, w * 0.14, w * 0.06)
		c.mesh = cm
		c.material_override = bow
		c.rotation.z = s * PI * 0.5
		c.position = Vector3(s * w * 0.08, neck, ab.position.z - 0.01)
		n.add_child(c)
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = w * 0.47
	bm.bottom_radius = w * 0.5
	bm.height = ab.size.y * 0.16
	band.mesh = bm
	band.material_override = ch._mat(Color(0.08, 0.08, 0.1), 0.7)
	band.position = Vector3(0, neck - ab.size.y * 0.13, ab.get_center().z)
	n.add_child(band)
	livery[t.kit_id] = n


# ---------- places ----------

func _in_grounds(p: Vector3) -> bool:
	return absf(p.x) < 280.0 and p.z > -100.0 and p.z < 402.0 and p.y > -3.0


## Where a servant has no business without a tray or linen: the royal study, the king's dais.
func _restricted(p: Vector3) -> bool:
	if p.x > -200.0 and p.x < -60.0 and p.z > -10.0 and p.z < 90.0 and p.y < 8.0:
		return true
	return Vector2(p.x - 0.0, p.z + 6.0).length() < 9.0 and p.y > 0.5


func _servant_here() -> bool:
	return ch.main.player != null and ch.main.player.kit_id in cover_toys


func _name(id: String) -> String:
	return String(ch.main.ToyScript.KITS[id]["name"]).to_upper()


# ---------- for the team tab, the HUD and the trail ----------

func status() -> String:
	if done():
		return "Servants: everything gathered ✓"
	if not ch.jobs.get("chef", false):
		return "Haneda: put on the chef's whites in the kitchen"
	var left: Array = []
	for it in INTEL:
		if not intel.has(it[0]):
			left.append(it[1])
	return "Gather intel (%d/%d): %s" % [intel.size(), INTEL.size(), ", ".join(left.slice(0, 3))]


func goal() -> Variant:
	var p = ch.main.player
	if p == null:
		return null
	var id: String = p.kit_id
	if id == "haneda" and not ch.jobs.get("chef", false):
		return Vector3(120, 0, 40)
	if id == "haneda" and not intel.has("tea"):
		return URN
	if id == "sheepy" and ch.jobs.get("chef", false) and not intel.has("toast"):
		return Vector3(6, 1, -6)
	if id == "snowy" and not ch.jobs.get("footman", false):
		return Vector3(185, 0, 12)
	if id == "snowy" and not ch.jobs.get("distract", false):
		return Vector3(-55, 0, 46)
	if heard.has("vent") and not intel.has("vent_key"):
		return HOOK
	if heard.has("bell") and not intel.has("schedule"):
		return DESK
	var best = null
	for g in GOSSIP:
		if not heard.has(g["id"]) and (best == null or p.global_position.distance_to(g["at"]) < p.global_position.distance_to(best)):
			best = g["at"]
	return best


## The cover meter under the objective, and the intel board on the right.
func draw_hud(h, sz: Vector2) -> void:
	var u: float = h.u
	var p = ch.main.player
	if p and p.kit_id in cover_toys:
		var cy: float = 112 * u + (36 * u if h.hint_t > 0.0 and h.hint_text != "" else 0.0)  # below the hint line while it shows
		var r := Rect2(Vector2(sz.x * 0.5 - 150 * u, cy), Vector2(300 * u, 26 * u))
		h._panel(r, Color(0.04, 0.04, 0.08, 0.8), Color(0.5, 0.6, 0.7, 0.6), -1.0, 1.5)
		var id: String = p.kit_id
		if blown.has(id):
			h._label(r, "COVER BLOWN · %ds" % int(ceil(blown[id])), int(14 * u), Color(1.0, 0.45, 0.4))
		else:
			var c: float = cover.get(id, 0.0)
			var col := Color(0.4, 0.95, 0.55).lerp(Color(1.0, 0.3, 0.25), c)
			h._bar(Rect2(r.position + Vector2(90 * u, 9 * u), Vector2(r.size.x - 100 * u, 8 * u)), c, col)
			var txt := "COVER" if why == "" or not watched else why.to_upper()
			h._text(r.position + Vector2(10 * u, 18 * u), txt, int(12 * u), col if watched else Color(0.8, 0.85, 0.9))
		if carrying.has(id):
			h._text(r.position + Vector2(0, r.size.y + 16 * u), "Carrying " + ("a tray: go anywhere" if carrying[id] == "tray" else "linen: go anywhere"), int(13 * u), Color(0.85, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	# phones: the right side is the ability buttons, so a compact, bigger board goes on the left
	# under the squad cards: the count, then what's still to find
	if h.show_touch:
		var k := 1.35
		var top: float = 28 * u + ch.main.toys.size() * 54.0 * u + 10 * u
		var missing: Array = []
		for it in INTEL:
			if not intel.has(it[0]):
				missing.append(it[1])
		var lines := 1 + mini(missing.size(), 2)
		var br := Rect2(Vector2(28 * u, top), Vector2(250 * u, (16 + 18 * lines) * k * u))
		h._panel(br, Color(0.04, 0.04, 0.08, 0.8), Color(0.5, 0.85, 1.0, 0.6), 10 * u, 1.5)
		h._text(br.position + Vector2(10 * u, 20 * k * u), "INTEL  %d/%d" % [intel.size(), INTEL.size()], int(14 * k * u), Color(0.6, 0.9, 1.0))
		for i in lines - 1:
			var more := " +%d" % (missing.size() - 2) if i == 1 and missing.size() > 2 else ""
			h._text(br.position + Vector2(10 * u, (20 + 18 * (i + 1)) * k * u), "· " + missing[i] + more, int(12 * k * u), Color(0.78, 0.8, 0.86))
		return
	# the board: small, on the right, under the radio card
	var bw := 210.0 * u
	var rh := 21.0 * u
	var x: float = sz.x - 28 * u - bw
	var y: float = maxf(sz.y * 0.36, h.right_top() + 40 * u)
	var head := Rect2(Vector2(x, y), Vector2(bw, rh + 4 * u))
	h._panel(Rect2(head.position, Vector2(bw, rh * (INTEL.size() + 1) + 10 * u)), Color(0.04, 0.04, 0.08, 0.72), Color(0.5, 0.85, 1.0, 0.5), 10 * u, 1.2)
	h._text(head.position + Vector2(10 * u, 16 * u), "INTEL  %d/%d" % [intel.size(), INTEL.size()], int(12 * u), Color(0.6, 0.9, 1.0))
	for i in INTEL.size():
		var it: Array = INTEL[i]
		var got := intel.has(it[0])
		var yy: float = y + rh * (i + 1) + 16 * u
		h._text(Vector2(x + 10 * u, yy), ("✓ " if got else "· ") + it[1], int(12 * u), Color(0.6, 1.0, 0.7) if got else Color(0.7, 0.72, 0.78))
