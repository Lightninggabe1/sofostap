extends Node3D
## A Total War-style field battle: the Moonlit Army (led by Commander-General Rai)
## against the invading Wilden State. Command regiments from above, or drop a
## SOFOSTAP toy onto the field and fight in third person.

const RegimentScript := preload("res://scripts/regiment.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const MAX_PROMOTED := 7  # soldiers turned into full fighters around a dropped-in hero
const HEROES := ["ellen", "william", "sheepy"]

var main
var regiments: Array = []
var selected: Array = []
var mode := "rts"  # rts | hero
var speed := 1.0  # 0 = paused
var cam: Camera3D
var focus := Vector3(0, 0, 14)
var cam_dist := 46.0
var cam_yaw := 0.0
var touches := {}  # index -> {start, pos, time}
var pinch_d := 0.0
var promote_t := 0.0
var promoted: Array = []
var reinforced := false
var over := false
var start_strength := 0
var ai_t := 0.0
var shells: Array = []  # {node, from, to, t, dur, team}
var rai_lines_said := {}


func setup(m) -> void:
	main = m


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 400.0
	add_child(cam)
	cam.make_current()
	_place_camera()
	# Moonlit Army (south, facing north) vs Wilden State (north, facing south)
	var moon := [["cannon", Vector3(0, 0, 30)], ["rifles", Vector3(-12, 0, 18)], ["rifles", Vector3(12, 0, 18)],
		["melee", Vector3(-4, 0, 14)], ["melee", Vector3(5, 0, 14)], ["cavalry", Vector3(-26, 0, 16)]]
	var wild := [["cannon", Vector3(0, 0, -34)], ["rifles", Vector3(-14, 0, -20)], ["rifles", Vector3(0, 0, -22)], ["rifles", Vector3(14, 0, -20)],
		["melee", Vector3(-6, 0, -14)], ["melee", Vector3(6, 0, -14)], ["cavalry", Vector3(26, 0, -16)]]
	for u in moon:
		_add_regiment("moonlit", u[0], u[1], 0.0)
	for u in wild:
		_add_regiment("wilden", u[0], u[1], PI)
	start_strength = strength("moonlit")
	rai("The Wilden State is attacking! Hold the line and wait for my signal.", "start")


func _add_regiment(team: String, kind: String, at: Vector3, yaw: float):
	var r = RegimentScript.new()
	r.setup(team, kind, at, yaw, self)
	add_child(r)
	regiments.append(r)
	r.routed.connect(_on_routed)
	return r


func rai(text: String, key := "") -> void:
	if key != "" and rai_lines_said.has(key):
		return
	rai_lines_said[key] = true
	main.hud.show_banner("RAI", text, 3.5)


# ---------- queries ----------

func team_regiments(team: String) -> Array:
	return regiments.filter(func(r): return r.team == team and r.count() > 0)


func strength(team: String) -> int:
	var n := 0
	for r in team_regiments(team):
		if not r.routing:
			n += r.count_standing()
	return n


func nearest_regiment(p: Vector3, team: String):
	var best = null
	var best_d := INF
	for r in regiments:
		if r.team == team and r.active():
			var d: float = (r.centre - p).length()
			if d < best_d:
				best_d = d
				best = r
	return best


# ---------- main loop ----------

func _process(delta: float) -> void:
	if mode == "rts":
		_pan_keys(delta)
		_place_camera()


func _physics_process(delta: float) -> void:
	var d := delta * speed
	if d <= 0.0:
		return
	for r in regiments:
		r.sim(d)
	_update_shells(d)
	ai_t -= d
	if ai_t <= 0.0:
		ai_t = 1.5
		_enemy_ai()
		_check_state()
	if mode == "hero":
		promote_t -= delta
		if promote_t <= 0.0:
			promote_t = 0.4
			_promote()


func _enemy_ai() -> void:
	for r in team_regiments("wilden"):
		if r.routing or r.target_reg != null:
			continue
		var t = null
		if r.kind == "cavalry":
			# cavalry hunt the soft targets: cannons and rifles
			for cand in team_regiments("moonlit"):
				if cand.active() and (cand.kind == "cannon" or cand.kind == "rifles"):
					if t == null or (cand.centre - r.centre).length() < (t.centre - r.centre).length():
						t = cand
		if t == null:
			t = nearest_regiment(r.centre, "moonlit")
		if t:
			if r.kind == "cannon" and (t.centre - r.centre).length() > r.stats["range"]:
				continue  # cannons wait for targets to come into range
			r.order_attack(t)


func _check_state() -> void:
	if over:
		return
	var ours := strength("moonlit")
	var theirs := strength("wilden") + promoted.filter(func(e): return is_instance_valid(e) and e.is_alive()).size()
	if theirs == 0:
		over = true
		main.hud.show_banner("VICTORY!", "The Wilden State retreats from Glenwood Fields", 6.0)
		SFX.play("victory")
		return
	# Tension without frustration: when things look grim, help arrives.
	if not reinforced and ours < start_strength * 0.45:
		reinforced = true
		rai("Reinforcements from Balaria! Push them back!", "reinforce")
		FX.big_moment(Color(0.4, 0.7, 1.0))
		for x in [-10.0, 10.0]:
			var r = _add_regiment("moonlit", "rifles", Vector3(x, 0, 40), 0.0)
			r.order_move(Vector3(x, 0, 16))
		_add_regiment("moonlit", "melee", Vector3(0, 0, 44), 0.0).order_move(Vector3(0, 0, 12))
	elif ours < start_strength * 0.7:
		rai("They're pressing hard! Flank them: hits from the side break their nerve.", "flank")


func _on_routed(r) -> void:
	SFX.at("horn_rout", r.centre + Vector3(0, 2, 0), 0.0, 0.0, true, 1.0)
	if r.team == "wilden":
		rai("They're running! Keep up the pressure!", "first_rout")
	else:
		rai("Our %s are falling back! Cover them!" % r.display_name().to_lower(), "our_rout")


# ---------- cannon shells ----------

func fire_shell(from: Vector3, to: Vector3, target_team: String) -> void:
	var s := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	s.mesh = sm
	s.material_override = FX._mat(Color(0.1, 0.1, 0.1), 0.0)
	add_child(s)
	s.global_position = from
	var dur := clampf(from.distance_to(to) / 22.0, 0.8, 2.4)
	shells.append({"node": s, "from": from, "to": to, "t": 0.0, "dur": dur, "team": target_team})


func _update_shells(d: float) -> void:
	for sh in shells.duplicate():
		sh["t"] += d
		var k: float = sh["t"] / sh["dur"]
		var p: Vector3 = (sh["from"] as Vector3).lerp(sh["to"], k)
		p.y += sin(k * PI) * sh["dur"] * 6.0
		(sh["node"] as Node3D).global_position = p
		if k >= 1.0:
			var at: Vector3 = sh["to"]
			FX.burst(at + Vector3(0, 0.3, 0), "fire", true)
			FX.word(at + Vector3(0, 1.2, 0), "fire")
			if mode == "rts":
				FX.shake(0.1)
			for r in regiments:
				if r.team == sh["team"]:
					r.kill_at(at, 2.6)
			for e in promoted:
				if sh["team"] == "wilden" and is_instance_valid(e) and e.is_alive() and (e.global_position - at).length() < 2.6:
					e.take_hit(30.0, 40.0, (e.global_position - at).normalized() * 4.0, true, {"launch": 6.0})
			(sh["node"] as Node).queue_free()
			shells.erase(sh)


# ---------- hero drop-in ----------

func drop_in(id: String) -> void:
	var existing = null
	for t in main.toys:
		if t.kit_id == id:
			existing = t
	var t = existing
	if t == null:
		var at := Vector3(focus.x, 0.1, focus.z)
		t = main._add_toy(id, at)
		FX.burst(at + Vector3(0, 0.5, 0), "magic", true)
		FX.word(at + Vector3(0, 1.5, 0), "magic", true)
	main.switch_to(main.toys.find(t))
	main.camera_rig.cam.make_current()
	main.camera_rig.global_position = t.global_position + Vector3(0, 1, 0)
	mode = "hero"
	SFX.far_world = false
	speed = maxf(speed, 1.0)
	main.hud.mode = "action"
	main.hud.show_banner(t.display_name() + " DROPS IN!", "Tap COMMAND to return to the overview", 2.5)
	SFX.play("el_dust", 2.0)


func back_to_command() -> void:
	if main.player:
		focus = Vector3(main.player.global_position.x, 0, main.player.global_position.z + 10.0)
		main.player.controlled = false  # the toy keeps fighting on its own
		main.player.move_input = Vector2.ZERO
	mode = "rts"
	SFX.far_world = true
	cam.make_current()
	main.hud.mode = "rts"


func _promote() -> void:
	var hero = main.player
	if hero == null or hero.is_down():
		return
	promoted = promoted.filter(func(e): return is_instance_valid(e) and e.is_alive())
	var room := MAX_PROMOTED - promoted.size()
	if room <= 0:
		return
	for r in regiments:
		if r.team != "wilden" or r.routing:
			continue
		for p in r.promote_near(hero.global_position, 9.0, room):
			var e = EnemyScript.new()
			var rank := 1 if r.kind == "cavalry" else 0
			e.setup(rank, main, "ranged" if r.kind == "rifles" and randf() < 0.4 else "melee")
			main.add_child(e)
			e.global_position = p + Vector3(0, 0.1, 0)
			promoted.append(e)
			room -= 1
		if room <= 0:
			return


# ---------- selection & orders (called by the HUD and by taps on the field) ----------

func select(r, additive := false) -> void:
	if not additive:
		for s in selected:
			s.selected = false
		selected.clear()
	if r in selected:
		r.selected = false
		selected.erase(r)
	else:
		r.selected = true
		selected.append(r)


func select_all() -> void:
	for s in selected:
		s.selected = false
	selected.clear()
	for r in team_regiments("moonlit"):
		if r.active():
			r.selected = true
			selected.append(r)


func _tap(screen: Vector2) -> void:
	var hit = _ground_point(screen)
	if hit == null:
		return
	var p: Vector3 = hit
	var r = null
	var best := 5.0
	for reg in regiments:
		if reg.count() == 0:
			continue
		var d: float = (reg.centre - p).length()
		if d < best:
			best = d
			r = reg
	if r != null and r.team == "moonlit":
		select(r, true)
		SFX.play("ui_select")
	elif r != null and r.team == "wilden" and not selected.is_empty():
		var cav := false
		for s in selected:
			s.order_attack(r)
			cav = cav or s.kind == "cavalry"
		SFX.play("horn_charge" if cav else "ui_attack", -3.0 if cav else 0.0)
		FX.ring(r.centre + Vector3(0, 0.1, 0), 3.0, Color(1.0, 0.35, 0.3), 0.5)
	elif not selected.is_empty():
		# spread the selected regiments in a line around the tapped point
		var n := selected.size()
		for i in n:
			var off := (i - (n - 1) / 2.0) * 11.0
			selected[i].order_move(p + Vector3(off, 0, 0))
		SFX.play("ui_order")
		FX.ring(p + Vector3(0, 0.1, 0), 2.0, Color(1.0, 0.85, 0.3), 0.5)


func _ground_point(screen: Vector2):
	var from := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return null
	var t := -from.y / dir.y
	return from + dir * t if t > 0.0 else null


# ---------- overview camera ----------

func _place_camera() -> void:
	var pitch := deg_to_rad(-52.0)
	var back := Vector3(0, -sin(pitch), cos(pitch)) * cam_dist
	cam.global_position = focus + back.rotated(Vector3.UP, cam_yaw)
	cam.look_at(focus, Vector3.UP)


func _pan_keys(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	focus += Vector3(v.x, 0, v.y) * cam_dist * 0.8 * delta
	focus.x = clampf(focus.x, -50, 50)
	focus.z = clampf(focus.z, -50, 50)


func _unhandled_input(event: InputEvent) -> void:
	if mode != "rts":
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist * 0.9, 15.0, 90.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist * 1.1, 15.0, 90.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_touch(-1, event.position, event.pressed)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_drag(-1, event.position, event.relative)
	elif event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)


func _touch(i: int, p: Vector2, pressed: bool) -> void:
	if pressed:
		touches[i] = {"start": p, "pos": p, "time": Time.get_ticks_msec(), "moved": false}
		pinch_d = 0.0
	elif touches.has(i):
		var t: Dictionary = touches[i]
		if not t["moved"] and Time.get_ticks_msec() - t["time"] < 450 and touches.size() == 1:
			_tap(p)
		touches.erase(i)


func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not touches.has(i):
		return
	touches[i]["pos"] = p
	if (p - touches[i]["start"]).length() > 14.0:
		touches[i]["moved"] = true
	if touches.size() >= 2:
		var pts: Array = touches.values().map(func(t): return t["pos"])
		var d: float = (pts[0] as Vector2).distance_to(pts[1])
		if pinch_d > 0.0:
			cam_dist = clampf(cam_dist * pinch_d / maxf(d, 1.0), 15.0, 90.0)
		pinch_d = d
	elif touches[i]["moved"]:
		var k := cam_dist / 600.0
		focus -= Vector3(rel.x, 0, rel.y).rotated(Vector3.UP, cam_yaw) * k
		focus.x = clampf(focus.x, -50, 50)
		focus.z = clampf(focus.z, -50, 50)
