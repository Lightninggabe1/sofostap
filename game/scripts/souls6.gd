extends Node
## Chapter 6's lanterns and boss fights (design/chapter6-plan.md, section 4b; trimmed by Gabriel
## to the lanterns, the Thornknights and what the boss fights need):
##   LANTERNS   Moonlit lanterns are the checkpoints. Hold USE to light one; at a lit lantern,
##              REST heals the team and makes it your team's waking place. It's also a quiet
##              moment: the music drops away.
##   KNOCKED OUT  when the whole team is down, everyone wakes at the last lantern that team lit.
##   THORNS     boss arenas close behind you with a wall of burning thorns.
##   BOSS BAR   the boss's name and health along the bottom of the screen.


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
		ch._spot("rest_" + id, ch.F, at + Vector3(-0.9, 0, 0), "REST", "Hold to rest: heals the team", "", 1.2,
			func(): return lit.has(id) and ch.can_rest(),
			func(): _rest(id), Color(1.0, 0.9, 0.6))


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
		FX.puff(t.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.5), 10)
	rest_t = 4.0
	ch.main.hud.show_banner("RESTED", "Health restored · you'll wake here", 2.4)
	# the spot comes back so you can rest again later
	await get_tree().create_timer(3.0).timeout
	ch._rearm("rest_" + id)


## Where a team wakes: its last lantern, else its own start.
func wake_point(team: String) -> Vector3:
	if last.has(team):
		return ch.Land.LANTERNS[last[team]] + Vector3(0.9, 0, 0.9)  # beside the post, not in it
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
		k += 1
	ch.main.switch_to(maxi(ch.main.controlled, 0))
	ch.main.camera_rig.global_position = ch.main.player.global_position + Vector3(0, 1, 0)
	# the soldiers who were beating on you drift back to their posts (they keep their wounds)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and (e.global_position - where).length() < 20.0:
			e.knock = (e.global_position - where).normalized() * 10.0
	await ch._fade(false)
	waking = false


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
