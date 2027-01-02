extends Node
## Fighting lessons in free roam: Bruno at Glenwood's palace gate teaches the whole of it, Dragon
## in Orlov Forest teaches the late swing. One practice soldier whose hits do no damage, one thing
## at a time, and nobody can fail. The words name the button you really have (touch or keys).
## It's one of roam_games.gd's games, so nothing else starts while it's on.
## A step: what to do, how many times, what counts (toy.gd's tally, or "hits" / "beaten"),
## and which attacks he uses meanwhile.

const LESSONS := {
	"bruno": {"who": "BRUNO", "name": "Bruno's lesson", "gold": 40, "foe": "soldier",
		"spot": Vector3(-5.4, 0, -136.0), "ring": Vector3(-1.0, 0, -127.0),
		"hello": "He's stuffed with straw and he can't hurt you. Let's see what you've got.",
		"steps": [
			{"say": "Hit him with {light}", "n": 4, "what": "hits", "drill": [], "tip": "Keep pressing. The hits join up."},
			{"say": "He's swinging! Roll with {dodge}", "n": 3, "what": "dodged", "drill": ["swing"], "tip": "When he glows and a ! pops up, that's the swing coming."},
			{"say": "Hold {block} and take one on the arm", "n": 2, "what": "block", "drill": ["swing"], "tip": "Yellow means you can block it."},
			{"say": "Red can't be blocked. Roll it", "n": 2, "what": "dodged", "drill": ["overhead"], "tip": "Two !! and red? Don't block. Roll."},
			{"say": "Wear him out, then press {finisher}", "n": 1, "what": "beaten", "drill": ["swing"], "tip": "Fill the bar under his health and he'll wobble. That's your moment."},
		],
		"bye": "That's all there is to it. The rest is just doing it when you're frightened."},
	"hall": {"who": "FLOPSY", "name": "Sparring", "gold": 20, "foe": "soldier", "floor": "in",
		"spot": Manor.O + Vector3(-67.5, 0.1, -88.0), "ring": Manor.O + Vector3(-67.5, 0.1, -90.0),
		"hello": "Round one! He's only straw. Show me everything!",
		"steps": [
			{"say": "Land {light} over and over", "n": 12, "what": "hits", "drill": ["swing"], "tip": "Don't stop for the bags. The bags aren't going anywhere."},
			{"say": "Roll out of the way with {dodge}", "n": 4, "what": "dodged", "drill": ["swing", "overhead"], "tip": "Roll THROUGH him. It feels wrong. It's right."},
			{"say": "Hold {block}", "n": 3, "what": "block", "drill": ["swing"], "tip": "Feet apart, ears back."},
			{"say": "Finish it! {finisher}", "n": 1, "what": "beaten", "drill": ["combo"], "tip": "Wear him out first, then go."},
		],
		"bye": "You're getting good at this! Same time tomorrow?"},
	"dragon": {"who": "DRAGON", "name": "Dragon's lesson", "gold": 60, "foe": "beast",
		"spot": Vector3(-15.0, 0, 120.5), "ring": Vector3(-9.0, 0, 111.0),
		"hello": "This one's only smoke. The real ones do that, but it hurts.",
		"steps": [
			{"say": "Early, late, early. Watch, then roll with {dodge}", "n": 4, "what": "dodged", "drill": ["swing"], "tip": "Don't roll when the glow starts. Roll when it's brightest."},
			{"say": "Roll at the very last moment", "n": 1, "what": "perfect", "drill": ["swing", "overhead"], "tip": "Leave it as late as you dare. The world slows down when you get it right."},
			{"say": "Two in a row. Roll both", "n": 4, "what": "dodged", "drill": ["combo"], "tip": "They swing twice. Everyone forgets the second one."},
			{"say": "Roll, then hit back: {heavy}", "n": 5, "what": "hits", "drill": ["swing"], "tip": "Two hits, then get out. Greedy toys get flattened."},
		],
		"bye": "Good. Now do it with your fur on fire and you'll be nearly as good as me."},
}

var ch  # roam.gd
var id := ""
var step_i := 0
var done_n := 0
var foe
var from := 0  # the tally when this step began
var hp_was := 0.0
var tip_t := 0.0
var pause := 0.0
var swinging := false
var tally_was := 0
var rolled := 0.0  # seconds since the last roll
var extra := 0  # swings that missed because you'd rolled away


func _init(chapter) -> void:
	ch = chapter


static func here(kingdom: String) -> String:
	return {"glenwood": "bruno", "orlov": "dragon"}.get(kingdom, "")


static func learnt(which: String) -> bool:
	return (Stash.d["best"] as Dictionary).has("lesson_" + which)


func start(which: String) -> void:
	id = which
	step_i = -1
	var L: Dictionary = LESSONS[id]
	var p = ch.main.player
	p.global_position = L["ring"] + Vector3(0, 0.1, 3.4)
	p.face_yaw = 0.0
	ch.main.camera_rig.yaw = 0.0
	var k := 0
	for t in ch.main.toys:  # the other two sit this one out
		if t == p:
			continue
		t.global_position = L["ring"] + Vector3(-5.0 - k * 1.3, 0.1, 2.0)
		t.velocity = Vector3.ZERO
		t.process_mode = Node.PROCESS_MODE_DISABLED
		k += 1
	_new_foe()
	ch.radio(L["who"], L["hello"], 3.6, true)
	pause = 1.4


func _new_foe() -> void:
	var L: Dictionary = LESSONS[id]
	foe = ch.practice_foe(L["foe"], L["ring"])
	if L.has("floor"):
		var at: Vector3 = foe.global_position
		foe.reparent(ch.floors[L["floor"]])
		foe.global_position = at
	foe.damage = 0.0
	foe.max_hp = 9999.0
	foe.hp = 9999.0
	foe.red_chance = 0.0
	foe.set_meta("never_freeze", true)
	foe.drill = ["none"]


func step() -> Dictionary:
	var L: Dictionary = LESSONS.get(id, {})
	return L["steps"][step_i] if not L.is_empty() and step_i >= 0 and step_i < L["steps"].size() else {}


## "{dodge}" becomes DODGE on a touch screen, and the key on a keyboard.
func words(text: String) -> String:
	var touch: bool = ch.main.hud.show_touch
	return text.format({"light": "the paw button" if touch else "J", "heavy": "HEAVY" if touch else "K", "dodge": "DODGE" if touch else "SPACE",
		"block": "BLOCK" if touch else "L", "finisher": "the finisher button" if touch else "E"})


func objective() -> String:
	var s := step()
	if s.is_empty():
		return LESSONS[id]["name"] if id != "" else ""
	return "%s · %d of %d" % [words(s["say"]), done_n, s["n"]] if int(s["n"]) > 1 else words(s["say"])


func _count(what: String) -> int:
	var y: Dictionary = ch.main.player.tally
	return int(y.get("dodged", 0)) + int(y.get("perfect", 0)) if what == "dodged" else int(y.get(what, 0))


func tick(delta: float) -> void:
	if not is_instance_valid(foe) or not foe.is_inside_tree():
		foe = null
	var p = ch.main.player
	if pause > 0.0:
		pause -= delta
		if pause <= 0.0:
			_next()
		return
	var s := step()
	if s.is_empty():
		return
	# nobody wanders off, and he always has something left to hit
	var ring: Vector3 = LESSONS[id]["ring"]
	if p.global_position.distance_to(ring) > 26.0:
		ch.games.stop("Come back when you want to finish it")
		return
	rolled = 0.0 if p.state == p.S.DODGE else rolled + delta
	if foe:
		var now: bool = foe.state == foe.S.ATTACK
		if now and not swinging:
			tally_was = p.tally.values().reduce(func(a, b): return a + b, 0)
		elif swinging and not now and rolled < 0.9 and p.tally.values().reduce(func(a, b): return a + b, 0) == tally_was:
			extra += 1
		swinging = now
		if foe.state == foe.S.CHASE:
			foe.think_t = minf(foe.think_t, 0.35)
	var was := done_n
	match s["what"]:
		"hits":
			if foe and foe.hp < hp_was - 0.5:
				done_n += 1
			if foe:
				hp_was = foe.hp
		"beaten":
			if foe == null or not foe.still_up():
				done_n = 1
		_:
			done_n = _count(s["what"]) - from + (extra if s["what"] == "dodged" else 0)
	if s["what"] != "beaten" and foe:
		foe.hp = maxf(foe.hp, 5000.0)
		hp_was = foe.hp
		foe.stagger = minf(foe.stagger, foe.stagger_max * 0.6)
	done_n = mini(done_n, int(s["n"]))
	if done_n != was:
		tip_t = 7.0
		ch.pop("%d of %d" % [done_n, s["n"]], Color(0.7, 1.0, 0.75))
		SFX.play("pick", -8.0)
		ch._refresh_objective()
	if done_n >= int(s["n"]):
		pause = 1.1
		if foe:
			foe.drill = ["none"]
		return
	tip_t -= delta
	if tip_t <= 0.0:
		tip_t = 11.0
		ch.radio(LESSONS[id]["who"], words(s["tip"]), 4.5, true)


func _next() -> void:
	step_i += 1
	var s := step()
	if s.is_empty():
		_finish()
		return
	done_n = 0
	tip_t = 0.2
	from = _count(s["what"])
	extra = 0
	if foe == null:
		_new_foe()
	foe.drill = s["drill"] if not (s["drill"] as Array).is_empty() else ["none"]
	if s["what"] == "beaten":
		foe.max_hp = 90.0
		foe.hp = 90.0
		foe.stagger = 0.0
		foe.stagger_max = 45.0
	hp_was = foe.hp
	ch._refresh_objective()


func _finish() -> void:
	var L: Dictionary = LESSONS[id]
	var key := "lesson_" + id
	var first := not learnt(id)
	if first:
		Stash.d["best"][key] = 1
		Stash.add_gold(L["gold"])
	ch.main.hud.show_banner("WELL FOUGHT", "+%d gold" % L["gold"] if first else "As good as ever", 2.6)
	SFX.play("victory", -8.0)
	ch.radio(L["who"], L["bye"], 4.5, true)
	ch.games.stop()


func stop() -> void:
	if is_instance_valid(foe):
		FX.puff(foe.global_position + Vector3(0, 0.7, 0), Color(1.0, 0.95, 0.8), 14, 0.05)
		foe._release_token()
		foe.queue_free()
	foe = null
	id = ""
	for t in ch.main.toys:
		t.process_mode = Node.PROCESS_MODE_INHERIT
