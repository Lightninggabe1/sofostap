extends Node
## Grizzlemaw, the Beast chief (design/chapter7-plan.md, section 5), fought twice:
##   THE HALL   in the great hall, lit only by four green bonfires. He stamps them out one by
##              one. In the dark he shrugs off every hit; stand him in a lit bonfire's light
##              (relight one with USE) and he's dazzled and open. At half health he tears the
##              cage door off and swings it. Beaten, he limps off into the dark: "I'll be back."
##   THE SHACK  at 2am he comes back for Dragon and tries to rip the shack's roof off. While
##              he's pulling at the planks his back is open; the rest of the time he fights.
## Also: wake_here() for souls6 (a knocked-out team wakes at the edge of the fight).

var ch  # chapter7.gd
var boss = null
var round_n := 0  # 1: the hall, 2: the shack
var t := 0.0
var stamp_t := 9.0
var pull_t := 12.0
var pulling := 0.0
var phase2 := false
var fled := false
var fight_t := 0.0
var dark_hint_t := 0.0


func _init(chapter) -> void:
	ch = chapter


func wake_here() -> Variant:
	if boss == null or fled:
		return null
	if round_n == 1:
		return ch.Land.HALL + Vector3(0, 0, ch.Land.HALL_D * 0.5 - 2.0)
	return ch.Land.DOOR + Vector3(0, 0, 3)


func status() -> String:
	if round_n == 1:
		if phase2:
			return "Grizzlemaw has the cage door! Keep him in the light"
		return "Keep Grizzlemaw in a bonfire's light (relight them)"
	return "Hit Grizzlemaw while he pulls at the roof"


## Round 1: the great hall.
func start_hall() -> void:
	round_n = 1
	fled = false
	phase2 = false
	fight_t = 0.0
	stamp_t = 9.0
	for i in ch.Land.BONFIRES.size():
		ch.night.relight("bon_%d" % i)
	boss = _make(ch.Land.HALL + Vector3(0, 0, -3))
	ch.souls.thorn_wall("hall", ch.Land.HALL + Vector3(-2.2, 0, ch.Land.HALL_D * 0.5 + 0.6), ch.Land.HALL + Vector3(2.2, 0, ch.Land.HALL_D * 0.5 + 0.6))
	ch.radio("GRIZZLEMAW", "Little toys, in MY hall? The dragon is MINE. The Governor promised.", 4.0, true)
	ch.main.hud.show_banner("GRIZZLEMAW", "The Beast chief", 2.6)


## Round 2: back at the shack, the 2am attack's last wave.
func start_shack() -> void:
	round_n = 2
	fled = false
	phase2 = false
	fight_t = 0.0
	pull_t = 10.0
	pulling = 0.0
	boss = _make(ch.Land.SHACK + Vector3(0, 0, -16))
	ch.radio("GRIZZLEMAW", "Where's my DRAGON? I'll take the roof off and pick him out like a nut!", 4.0, true)


func _make(at: Vector3):
	var e = ch.foes.beast(at, 2)
	e.set_meta("boss", true)
	e.set_meta("never_freeze", true)
	# fight-test bot: 60–120 s each. Finishers take a share of his health, so round 1's length
	# comes from how big that share is, not from the health
	e.max_hp = 12000.0 if round_n == 1 else 1700.0
	e.hp = e.max_hp
	e.finish_bite = 0.06 if round_n == 1 else 0.12
	e.stagger_max = 220.0
	e.damage = 24.0
	e.windup_time = 1.25
	e.model.scale *= 1.3
	e.speed *= 0.95
	ch._named(e, "GRIZZLEMAW", Color(1.0, 0.85, 0.4))
	return e


func _process(delta: float) -> void:
	if boss == null or fled or not is_instance_valid(boss):
		return
	fight_t += delta
	dark_hint_t -= delta
	ch.souls.set_boss("GRIZZLEMAW", "the Beast chief" + (" · round two" if round_n == 2 else ""), boss.hp / boss.max_hp)
	if round_n == 1:
		_hall_tick(delta)
	else:
		_shack_tick(delta)
	if boss.hp <= 1.5:
		_flee()


func _hall_tick(delta: float) -> void:
	# in the dark he can't be hurt; in a bonfire's light he's dazzled
	var lit: bool = ch.night.lit_at(boss.global_position)
	var floor_hp: float = boss.max_hp * 0.5 if not phase2 else 1.0
	boss.hp_floor = floor_hp if lit else maxf(boss.hp, floor_hp)
	if not lit and dark_hint_t <= 0.0 and (boss.global_position - ch.main.player.global_position).length() < 5.0:
		dark_hint_t = 9.0
		FX.number(boss.global_position + Vector3(0, 3.0, 0), "IN THE DARK", Color(0.6, 0.7, 1.0))
		ch.main.hud.show_hint("He shrugs it off in the dark: relight a bonfire and fight him in its light")
	if not phase2 and boss.hp <= boss.max_hp * 0.5 + 1.0:
		phase2 = true
		boss.damage = 30.0
		boss.windup_time = 1.0
		ch.land.cage_door.hide()
		ch.land.cage_block.queue_free()
		FX.puff(ch.Land.CAGE + Vector3(0, 1.5, 1.8), Color(0.8, 0.75, 0.6), 18)
		ch.main.hud.show_banner("THE CAGE DOOR", "Grizzlemaw rips it off and swings it", 2.4)
		ch.radio("DRAGON", "Hey! That was MY door! ...Wait, no, this is better. Get him!", 3.5, true)
	# the stamp: every so often he stamps out the lit bonfire nearest him
	stamp_t -= delta
	if stamp_t <= 0.0:
		stamp_t = 11.0 if not phase2 else 9.0
		var best := -1
		var bd := INF
		for i in ch.Land.BONFIRES.size():
			if ch.night.is_lit("bon_%d" % i):
				var d: float = (ch.Land.BONFIRES[i] - boss.global_position).length()
				if d < bd:
					bd = d
					best = i
		if best >= 0:
			ch.night.snuff("bon_%d" % best)
			MFX.explosion(boss.global_position + Vector3(0, 0.3, 0), 0.8)
			SFX.at("hit_heavy", boss.global_position, 2.0, 0.1, true)
			for tt in ch.main.toys:
				if not tt.is_down() and (tt.global_position - boss.global_position).length() < 3.2:
					tt.receive_hit(14.0, boss, true)
			ch.main.hud.show_banner("STAMP!", "A bonfire's out: relight it", 1.6)


func _shack_tick(delta: float) -> void:
	if pulling > 0.0:
		pulling -= delta
		boss.hp_floor = 1.0
		if pulling <= 0.0:
			boss.process_mode = Node.PROCESS_MODE_INHERIT
			FX.puff(ch.Land.SHACK + Vector3(0, 3.6, -3), Color(0.45, 0.35, 0.25), 12)
		return
	boss.hp_floor = maxf(boss.hp, 1.0)  # turned to face you, he shrugs it off
	if dark_hint_t <= 0.0 and (boss.global_position - ch.main.player.global_position).length() < 4.0:
		dark_hint_t = 10.0
		FX.number(boss.global_position + Vector3(0, 3.0, 0), "SHRUGS IT OFF", Color(0.85, 0.8, 0.7))
		ch.main.hud.show_hint("Wait for him to go for the roof: then his back is open")
	pull_t -= delta
	if pull_t <= 0.0:
		# he tires: the longer it drags on, the sooner he goes back and the longer he heaves
		var tired := clampf((fight_t - 45.0) / 45.0, 0.0, 1.0)
		pulling = lerpf(6.0, 10.0, tired)
		pull_t = lerpf(15.0, 13.0, tired)
		# he lumbers to the shack's back wall and heaves at the roof
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		var to: Vector3 = ch.Land.SHACK + Vector3(0, 0, -ch.Land.SHACK_D * 0.5 - 1.4)
		var tw := create_tween()
		tw.tween_property(boss, "global_position", Vector3(to.x, boss.global_position.y, to.z), 1.0)
		boss.rotation.y = PI
		ch.radio("BRUNO", "He's tearing the roof! Hit him while he's at it!", 2.5)
		ch.main.hud.show_banner("HE'S AT THE ROOF", "His back is open: hit him now!", 2.0)


func _flee() -> void:
	fled = true
	ch.souls.hide_boss()
	ch.souls.clear_thorns("hall")
	boss.hp_floor = 1.0
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	boss.remove_from_group("enemies")
	var away: Vector3 = boss.global_position + Vector3(0, 0, -30) if round_n == 2 else ch.Land.HALL + Vector3(-ch.Land.HALL_W * 0.5 + 1.2, 0, -6)
	var tw := create_tween()
	tw.tween_property(boss, "global_position", Vector3(away.x, boss.global_position.y, away.z), 4.0)
	tw.tween_callback(boss.queue_free)
	print("C7 Grizzlemaw round %d took %.1fs" % [round_n, fight_t])
	if round_n == 1:
		ch.radio("GRIZZLEMAW", "Ow. OW. Keep your lizard, then. ...For tonight.", 3.5, true)
		ch.hall_won()
	else:
		ch.radio("GRIZZLEMAW", "Not worth it! NOT worth it! My roof-pulling arm hurts!", 3.5, true)
		ch.shack_won()
	boss = null
