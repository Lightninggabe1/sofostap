extends Node
## Chapter 6's soulslike layer (design/chapter6-plan.md, section 4b). Mechanics learned from
## that kind of game, not copied from any one of them:
##   LANTERNS   Moonlit lanterns are the checkpoints. Hold USE to light one; at a lit lantern,
##              REST heals the team, refills flasks and stamina, and makes it your team's
##              waking place. It's also a quiet moment: the music drops away.
##   KNOCKED OUT  when the whole team is down, a card comes up and everyone wakes at the last
##              lantern that team lit. Nothing is lost (toys are never lost); the enemies stay
##              as hurt as you left them.
##   STAMINA    attacks, dodges and blocked hits spend it (toy.gd `stamina_on`).
##   FLASKS     3 honey flasks each, refilled at a lantern (toy.gd `flasks`, the FLASK button).
##   NOTES      8 letters, lists and diaries in the world; each goes into the Archives.
##   THORNS     boss arenas close behind you with a wall of burning thorns.
##   BOSS BAR   a long bar with the boss's name along the bottom of the screen.

const FLASKS := 3
const NOTES := [
	{"id": "letter", "at": Vector3(-42, 0, 168), "title": "A soldier's letter home",
		"text": "Dear Mum. The Governor says we march at dawn and that Glenwood has the best parade road in the south. I don't know what a parade road is. My bark is itching. Please send moss. Your son, Fern."},
	{"id": "seating", "at": Vector3(30.5, 0, 158.5), "title": "Hask's seating plan",
		"text": "VICTORY PARADE, GLENWOOD. Front row: the Governor. Second row: the Governor's mirror. Third row: the Governor's portrait. Musicians to play only songs about the Governor."},
	{"id": "diary", "at": Vector3(-15.5, 0, -109.5), "title": "A villager's diary",
		"text": "They rebuilt the palace in a hundred days. Thistle says it's stronger now. I hope she's right. This morning the forest looked closer than yesterday. Probably the fog."},
	{"id": "orders", "at": Vector3(-30, 0, 147), "title": "Drum orders",
		"text": "While the drums play, nobody runs. If the drums stop, keep marching anyway. (The Governor says the drums will not stop.)"},
	{"id": "recipe", "at": Vector3(45, 0, 141), "title": "Resin cookery",
		"text": "Pine resin, boiled. Pour into gourds. Light the fuse. Throw. Do NOT throw at the Governor's tent again."},
	{"id": "rai", "at": Vector3(3, 0, 60), "title": "Rai's order of battle",
		"text": "Front hedge: hold as long as you can, then fall back by the gates in good order. Back hedge: nobody passes. The bridge: nobody, ever. - Rai"},
	{"id": "miller", "at": Vector3(-59, 0, 40), "title": "The miller's note",
		"text": "Gone to the palace with the flour. Wind's from the south-west today, strong. If anyone needs the sails turned, the brake lever's up top."},
	{"id": "orlov", "at": Vector3(-86, 0, 122), "title": "A muddy page",
		"text": "...the beasts of Orlov will not come out by day. The Governor promised them something for the night. Nobody told us what..."},
]

var ch  # chapter6.gd
var lit := {}  # lantern id -> true
var last := {}  # team id -> lantern id (where that team wakes)
var heads := {}  # lantern id -> the glowing head
var lantern_lights := {}  # lantern id -> OmniLight3D (only the last one rested at)
var card_t := 0.0  # the KNOCKED OUT card
var card_sub := ""
var rest_t := 0.0  # the quiet moment after resting
var boss_name := ""
var boss_sub := ""
var boss_ratio := -1.0  # -1: no bar
var boss_shown := 1.0
var thorns := {}  # id -> [Node3D]
var notes_read := 0
var waking := false


func _init(chapter) -> void:
	ch = chapter


func build() -> void:
	var post_mat: Material = ch._mat(Color(0.2, 0.18, 0.16), 0.6, 0.4)
	for id in ch.Land.LANTERNS:
		var at: Vector3 = ch.Land.LANTERNS[id]
		ch._cyl(ch.F, 0.1, 0.14, 2.4, at + Vector3(0, 1.2, 0), post_mat, 8)
		var head := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.16
		hm.bottom_radius = 0.24
		hm.height = 0.5
		hm.radial_segments = 6
		head.mesh = hm
		head.material_override = ch._glow(Color(0.45, 0.5, 0.6), 0.3)
		head.set_meta("keep", true)  # it lights up later: not merged
		ch.floors[ch.F].add_child(head)
		head.global_position = at + Vector3(0, 2.65, 0)
		heads[id] = head
		var lid: String = "lantern_" + id
		ch._spot(lid, ch.F, at + Vector3(0.9, 0, 0), "LIGHT THE LANTERN", "Hold to light the lantern (you'll wake here if the team goes down)", "", 1.0,
			func(): return not lit.has(id),
			func(): _light(id), Color(1.0, 0.82, 0.45))
		ch._spot("rest_" + id, ch.F, at + Vector3(-0.9, 0, 0), "REST", "Hold to rest: heals the team and refills flasks", "", 1.2,
			func(): return lit.has(id) and ch.can_rest(),
			func(): _rest(id), Color(1.0, 0.9, 0.6))
	for n in NOTES:
		var at: Vector3 = n["at"]
		var paper := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.32, 0.02, 0.24)
		paper.mesh = pm
		paper.material_override = ch._glow(Color(0.95, 0.9, 0.75), 0.5)
		paper.set_meta("keep", true)
		ch.floors[ch.F].add_child(paper)
		paper.global_position = at + Vector3(0, 0.95, 0)
		paper.rotation.y = randf() * TAU
		var nid: String = "note_" + n["id"]
		ch._spot(nid, ch.F, at, "READ", "Hold to read", "", 0.5,
			func(): return true,
			func(): _read(n, paper), Color(0.95, 0.9, 0.75))


## Every playable toy gets stamina and flasks for this chapter.
func equip(t) -> void:
	t.stamina_on = true
	t.stamina = 100.0
	t.flasks = FLASKS


# ---------- lanterns ----------

func _light(id: String) -> void:
	lit[id] = true
	var head: MeshInstance3D = heads[id]
	head.material_override = ch._glow(Color(1.0, 0.72, 0.35), 3.0)
	FX.burst(head.global_position, "fire")
	SFX.at("el_fire", head.global_position, -4.0)
	ch.main.hud.show_banner("LANTERN LIT", ch.LANTERN_NAMES[id], 2.2)
	_set_last(id)


func _set_last(id: String) -> void:
	var team: String = ch.team_id()
	if team != "":
		last[team] = id
	else:
		for k in ["line", "fire", "village", "forest"]:
			last[k] = id
	# only the lantern you last used gets a real light (phones can't afford five)
	for k in lantern_lights.keys():
		(lantern_lights[k] as OmniLight3D).queue_free()
	lantern_lights.clear()
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 1.4
	l.omni_range = 7.0
	ch.floors[ch.F].add_child(l)
	l.global_position = (heads[id] as Node3D).global_position
	lantern_lights[id] = l


func _rest(id: String) -> void:
	_set_last(id)
	for t in ch.main.toys:
		if t.is_down():
			t.revive(1.0)
		t.hp = t.max_hp
		t.health_changed.emit(t.hp, t.max_hp)
		t.flasks = FLASKS
		t.stamina = 100.0
		FX.puff(t.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.5), 10)
	rest_t = 4.0
	ch.main.hud.show_banner("RESTED", "Health and flasks refilled · you'll wake here", 2.4)
	# the spot comes back so you can rest again later
	await get_tree().create_timer(3.0).timeout
	ch._rearm("rest_" + id)


## Where a team wakes: its last lantern, else its own start.
func wake_point(team: String) -> Vector3:
	if last.has(team):
		return ch.Land.LANTERNS[last[team]]
	return ch.team_start(team)


func on_wipe() -> void:
	if waking:
		return
	waking = true
	var team: String = ch.team_id()
	var where: Vector3 = wake_point(team)
	var lname: String = ch.LANTERN_NAMES.get(last.get(team, ""), "where you started")
	var boss_spot = ch.bloom.wake_here()  # a boss fight starts again right at its edge
	if boss_spot != null:
		where = boss_spot
		lname = "the edge of the fight"
	card_t = 4.2
	card_sub = "Waking at " + lname
	SFX.play("defeat", -6.0)
	await get_tree().create_timer(2.6).timeout
	await ch._fade(true)
	var k := 0
	for t in ch.main.toys:
		t.revive(1.0)
		t.global_position = where + Vector3((k % 3) * 1.4 - 1.4, 0.2, 2.0 + (k / 3) * 1.4)
		t.velocity = Vector3.ZERO
		t.flasks = FLASKS
		t.stamina = 100.0
		k += 1
	ch.main.switch_to(maxi(ch.main.controlled, 0))
	ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	# the soldiers who were beating on you drift back to their posts (they keep their wounds)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and (e.global_position - where).length() < 20.0:
			e.knock = (e.global_position - where).normalized() * 10.0
	await ch._fade(false)
	waking = false


# ---------- notes ----------

func _read(n: Dictionary, paper: Node3D) -> void:
	paper.hide()
	notes_read += 1
	FX.unlock("ch6_note_" + n["id"])
	ch.main.hud.show_banner(n["title"], "Added to the Archives (%d/%d)" % [notes_read, NOTES.size()], 2.5)
	ch.radio("NOTE", n["text"], 7.0)


# ---------- thorns: boss arenas close behind you ----------

## A wall of burning thorns from a to b: solid, flaming, and impossible to miss.
func thorn_wall(id: String, a: Vector3, b: Vector3) -> void:
	var nodes: Array = thorns.get(id, [])
	var d := b - a
	var length_m := d.length()
	var yaw := atan2(d.x, d.z)
	var mid := (a + b) * 0.5
	var wall: MeshInstance3D = ch.land.box(Vector3(0.9, 2.6, length_m), mid + Vector3(0, 1.3, 0), ch.land.m("bark"), yaw, false)
	var sb: StaticBody3D = ch.land.block(Vector3(1.2, 5.0, length_m), mid + Vector3(0, 2.5, 0), yaw)
	nodes.append(wall)
	nodes.append(sb)
	# thorn spikes along the top
	for k in int(length_m / 1.2):
		var sp := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.16
		cm.height = 0.9
		cm.radial_segments = 5
		sp.mesh = cm
		sp.material_override = ch.land.m("bark")
		ch.floors[ch.F].add_child(sp)
		sp.global_position = a.lerp(b, (k + 0.5) / (length_m / 1.2)) + Vector3(randf_range(-0.3, 0.3), 2.7, 0)
		sp.rotation = Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
		nodes.append(sp)
	var n := maxi(1, int(length_m / 6.0))
	for k in n:
		ch.storm.fire("thorn_%s_%d" % [id, thorns.size() * 10 + k], a.lerp(b, (k + 0.5) / n) + Vector3(0, 2.4, 0), 1.6, false)
	thorns[id] = nodes
	FX.puff(mid + Vector3(0, 1.5, 0), Color(0.4, 0.3, 0.2), 20, 0.12)


func clear_thorns(id: String) -> void:
	for nd in thorns.get(id, []):
		if is_instance_valid(nd):
			(nd as Node).queue_free()
	thorns.erase(id)
	for fid in ch.storm.fires.keys():
		if (fid as String).begins_with("thorn_" + id + "_"):
			ch.storm.put_out(fid)


# ---------- the HUD bits ----------

func set_boss(title: String, sub: String, ratio: float) -> void:
	boss_name = title
	boss_sub = sub
	boss_ratio = ratio


func hide_boss() -> void:
	boss_ratio = -1.0


func _process(delta: float) -> void:
	card_t = maxf(card_t - delta, 0.0)
	if rest_t > 0.0:
		rest_t -= delta
		SFX.intensity = 0.0
	if boss_ratio >= 0.0:
		boss_shown = lerpf(boss_shown, boss_ratio, 1.0 - exp(-delta * 3.0))


func draw(hud, sz: Vector2) -> void:
	var u: float = hud.u
	var p = ch.main.player
	# stamina: a thin bar under the card of the toy you're playing
	if p != null and p.stamina_on:
		var idx: int = ch.main.toys.find(p)
		if idx >= 0 and idx < hud.squad_rows.size():
			var row: Rect2 = hud.squad_rows[idx]
			var r := Rect2(row.position + Vector2(38 * u, row.size.y - 7 * u), Vector2(row.size.x - 52 * u, 4 * u))
			hud.draw_rect(r, Color(0, 0, 0, 0.45))
			var s: float = p.stamina / 100.0
			hud.draw_rect(Rect2(r.position, Vector2(r.size.x * s, r.size.y)), Color(0.95, 0.85, 0.35) if s > 0.25 else Color(1.0, 0.5, 0.3))
	# the boss bar
	if boss_ratio >= 0.0:
		var w := sz.x * 0.56
		var bar := Rect2(Vector2((sz.x - w) * 0.5, sz.y * 0.9), Vector2(w, 9 * u))
		hud._text(Vector2(bar.position.x, bar.position.y - 8 * u), boss_name, int(19 * u), Color(1.0, 0.95, 0.88))
		if boss_sub != "":
			hud._text(Vector2(bar.position.x, bar.position.y - 8 * u), boss_sub, int(13 * u), Color(0.84, 0.78, 0.86), HORIZONTAL_ALIGNMENT_RIGHT, w)
		hud.draw_rect(bar.grow(2 * u), Color(0.05, 0.03, 0.03, 0.8))
		hud.draw_rect(Rect2(bar.position, Vector2(w * boss_shown, bar.size.y)), Color(0.95, 0.75, 0.4))
		hud.draw_rect(Rect2(bar.position, Vector2(w * boss_ratio, bar.size.y)), Color(0.78, 0.18, 0.12))
	# KNOCKED OUT
	if card_t > 0.0:
		var a := clampf(minf(card_t, 4.2 - card_t) * 1.5, 0.0, 1.0)
		hud.draw_rect(Rect2(Vector2(0, sz.y * 0.4), Vector2(sz.x, sz.y * 0.2)), Color(0.0, 0.0, 0.0, 0.6 * a))
		hud._text(Vector2(0, sz.y * 0.5), "KNOCKED OUT", int(54 * u), Color(0.95, 0.4, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		hud._text(Vector2(0, sz.y * 0.5 + 34 * u), card_sub, int(17 * u), Color(0.95, 0.9, 0.85, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
