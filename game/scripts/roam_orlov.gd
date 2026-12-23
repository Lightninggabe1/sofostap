extends "res://scripts/roam.gd"
## Free roam in Orlov Forest: Chapter 7's wood after Grizzlemaw, and the hardest kingdom there is.
## Hard means the enemies, nothing else: no stamina, nothing lost when you're beaten, lanterns
## to wake up at. Packs of Beasts, ghosts and Wilden walk their own rounds whether you've taken a
## job or not, and the three rare ingredients (roam_orlov_data.gd) grow where they walk.
##   PACKS  each pack wakes on its own: being seen calls that pack, never the forest. Sneak up
##          from behind for a takedown. Beaten packs come back after PACK_BACK seconds.
##   HARDEN every enemy here hits harder, lasts longer and leaves you less time.

const Forest := preload("res://scripts/land7.gd")
const PACK_BACK := 300.0
const PACK_NEAR := 58.0  # a pack is only put out once you're this close
const PACK_LOST := 40.0  # run this far from its post and it gives up
## The shack's porch, the braziers at the post and the castle's fires.
const LAMPS := [Vector3(2.5, 2.4, 35.2), Vector3(-6, 2.4, 118), Vector3(-34.5, 1.6, -62.2), Vector3(-34.5, 1.6, -69.8), Vector3(-7, 2.4, -151), Vector3(7, 2.4, -151)]
const HARD_HP := 2.0
const HARD_DMG := 3.0
const HARD_SPEED := 1.12


## Ghosts and Beasts ask the night whether they stand in light: here, near any toy is light enough.
class Gloom extends RefCounted:
	var ch
	func lit_at(p: Vector3) -> bool:
		for t in ch.main.toys:
			if (t.global_position - p).length() < 6.5:
				return true
		return false
	func glow_spot(_id: String, _at: Vector3, _r: float) -> void:
		pass


var forest  # land7.gd
var night  # Gloom
var foes  # foes7.gd: the looks, the grabbing, the flapping
var packs: Array = []  # {row, foes, t (seconds until it's back), out}
var pack_t := 0.0


func kingdom() -> String:
	return "orlov"


func home_yaw() -> float:
	return 0.0  # the forest is north of the Plot


func _lookouts() -> Array:
	return [Vector3(0, 3, 122), Vector3(0, 3, 50), Vector3(8, 3, -44), Vector3(-34, 3, -60), Vector3(0, 3, -122)]


func _lamp_posts() -> Array:
	return LAMPS


func _welcome() -> void:
	radio("SMANBOW", "Stay close. The Beasts lost their chief, not their teeth.", 4.5)
	radio("SHEEPY", "Everything in there hits like a cart. Sneak up behind it, or wait for the swing and roll. Or go home. I like home.", 6.0)


func _build_land() -> void:
	land = Land.new(self)  # only for its materials
	night = Gloom.new()
	night.ch = self
	# the forest's own builders know this map as "orlov"
	origin = origin.duplicate()
	floors["orlov"] = floors[F]
	origin["orlov"] = origin[F]
	area_lights["orlov"] = area_lights[F]
	forest = Forest.new(self)
	var mine = land
	land = forest
	forest.mats["floor"] = Perf.surface("grass", Color(0.4, 0.5, 0.34), 0.95)  # light enough to see a Beast against
	for k in ["path", "mud"]:
		forest.mats[k] = Perf.surface("dirt", Color(0.52, 0.44, 0.34), 0.95)
	forest.build()
	preload("res://scripts/dress7.gd").new(self).build()
	land = mine
	for id in ["orlov"]:
		floors.erase(id)
		origin.erase(id)
		area_lights.erase(id)
	# the castle stands open now: no gate, no barricades
	forest.gate_block.free()
	(forest.gate_mesh as Node3D).position.y += 5.6
	for b in forest.barricades:
		(b["mesh"] as Node3D).free()
		(b["body"] as Node).free()
	foes = load("res://scripts/foes7.gd").new(self)
	add_child(foes)
	stairs[F] = Vector3(0, 0, 110)
	day.gloom = 1.0
	_mist()
	for row in R.PACKS:
		packs.append({"row": row, "foes": [], "t": 0.0, "out": false, "hunting": false})


## Low banks of mist, drifting at knee height where the trees open out.
const MISTS := [Vector3(-6, 0.9, 98), Vector3(10, 1.1, 74), Vector3(-10, 0.8, 50), Vector3(14, 1.0, 22), Vector3(-20, 0.8, -14), Vector3(24, 0.9, -24), Vector3(12, 1.0, -52), Vector3(-34, 0.9, -64),
	Vector3(0, 1.0, -98), Vector3(-14, 0.9, -130), Vector3(16, 1.0, -136), Vector3(44, 0.9, 82), Vector3(-44, 0.9, 90), Vector3(46, 0.9, -12)]
var mist_mat: ShaderMaterial


func _mist() -> void:
	var sh := Shader.new()
	sh.code = load("res://scripts/night7.gd").MIST_SHADER
	mist_mat = ShaderMaterial.new()
	mist_mat.shader = sh
	mist_mat.set_shader_parameter("strength", 0.62)
	for i in MISTS.size():
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * (24.0 + (i % 3) * 4.0)
		mi.mesh = pm
		mi.material_override = mist_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
		mi.set_meta("keep", true)
		mi.set_meta("ghostly", true)
		floors[F].add_child(mi)
		mi.global_position = MISTS[i]


func _brew_corner() -> void:
	super()
	_notice_board()


func _grow_nature() -> void:
	nature_grow(Rect2(-75, -190, 150, 340), [floors[F]])


# ---------- the enemies ----------

## foes7.gd asks the chapter's land for bark and bone.
## A ghost can be hit by lamplight, or while it's swinging at you: jobs put them where there's no lamp.
func hit_passes(e) -> bool:
	if e.state in [e.S.WINDUP, e.S.ATTACK, e.S.RECOVER, e.S.STAGGERED, e.S.BLAST]:
		return false
	if not e.has_meta("ghost") or night.lit_at(e.global_position):
		return false
	if randf() < 0.3:
		FX.number(e.global_position + Vector3(0, 1.4, 0), "WAIT FOR ITS SWING", Color(0.7, 0.8, 1.0))
	return true


func harden(e) -> Node:
	e.max_hp *= HARD_HP
	e.hp = e.max_hp
	e.damage *= HARD_DMG
	e.speed *= HARD_SPEED
	e.stagger_max *= 1.7
	e.fierce = true
	return e


## What a job's wave is made of: Wilden, with Beasts among them and a ghost now and then.
func _wilden(at: Vector3, rank: int, kind := "melee"):
	var roll := randf()
	if kind == "melee" and rank >= 1 and roll < 0.6:
		var b = harden(foes.beast(at, rank - 1))
		b.tough = 0.6
		return b
	if kind == "melee" and rank == 0 and roll < 0.3:
		return harden(foes.ghost(at))
	return harden(super(at, rank, kind))


func boss(at: Vector3):
	var e = foes.beast(at, 2)
	e.set_meta("boss", true)  # he doesn't carry anyone off
	e.max_hp = 700.0
	e.hp = 700.0
	e.stagger_max = 200.0
	e.windup_time = 1.0
	e.damage = 24.0
	e.model.scale *= 1.18
	e.tough = 0.15
	gnaws.append(e)
	_named(e, "OLD GNAW", Color(0.7, 1.0, 0.6))
	return harden(e)


## At half health Old Gnaw stops being patient, and two ghosts come to watch.
var gnaws: Array = []


func _gnaw_tick() -> void:
	for e in gnaws.duplicate():
		if not is_instance_valid(e) or not e.is_alive():
			gnaws.erase(e)
		elif e.hp < e.max_hp * 0.5:
			gnaws.erase(e)
			e.speed *= 1.3
			e.damage *= 1.15
			e.stagger = 0.0
			FX.ring(e.global_position + Vector3(0, 0.05, 0), 5.0, Color(0.6, 1.0, 0.5), 0.8)
			SFX.at("hurt", e.global_position, 0.0, 0.1, true)
			main.hud.show_banner("OLD GNAW IS ANGRY", "Faster now. Give him room", 2.4)
			var to: Vector3 = main.player.global_position - e.global_position  # between him and you, so never in a wall
			to.y = 0.0
			for s in [-1.0, 1.0]:
				var g = harden(foes.ghost(e.global_position + to * 0.5 + Vector3(to.z, 0, -to.x).normalized() * s * 0.9))
				if director.busy():
					director.foes.append(g)
				for pk in packs:
					if e in pk["foes"]:
						(pk["foes"] as Array).append(g)


func boss_text() -> Array:
	return ["OLD GNAW", "He was here before the trees. Don't trade blows with him"]


func practice_foe(look: String, at: Vector3):
	var e = harden(foes.beast(at, 0) if look == "beast" else super._wilden(at, 0, "melee"))
	e.set_meta("boss", true)  # he doesn't carry anyone off
	return e


func _pack_foe(kind: String, at: Vector3, beat: Array) -> Node:
	var e
	match kind:
		"beast", "elder":
			e = foes.beast(at, 1 if kind == "elder" else 0)
		"ghost":
			e = foes.ghost(at)
		"crow":
			e = foes.bird(at)
		"gnaw":
			e = boss(at)
			e.max_hp *= 1.5
			e.hp = e.max_hp
		"shield":
			e = super._wilden(at, 1, "shield")
		"captain":
			e = super._wilden(at, 2, "melee")
		_:
			e = super._wilden(at, 1, "melee")
	if kind != "gnaw":
		harden(e)
	if kind in ["beast", "elder", "captain"]:
		e.tough = 0.6 if kind == "beast" else 0.4
	if kind != "crow":
		e.setup_stealth(self, F, beat, randf() * TAU)
	else:
		e.setup_stealth(self, F, [], randf() * TAU)
	return e


# ---------- the packs ----------

func _process(delta: float) -> void:
	super(delta)
	if main.player == null:
		return
	brawl = brawl or hunted()
	mist_mat.set_shader_parameter("tint", env.fog_light_color.lightened(0.22))
	_gnaw_tick()
	pack_t -= delta
	if pack_t <= 0.0:
		pack_t = 0.4
		for pk in packs:
			_pack_tick(pk, 0.4)


func hunted() -> bool:
	return packs.any(func(pk): return pk["out"] and pk["hunting"])


func _left(pk: Dictionary) -> Array:
	return (pk["foes"] as Array).filter(func(e): return is_instance_valid(e) and e.still_up())


func _pack_tick(pk: Dictionary, delta: float) -> void:
	var row: Dictionary = pk["row"]
	var from: Vector3 = main.player.global_position - row["at"]
	from.y = 0.0
	var far := from.length()
	if not pk["out"]:
		pk["t"] = maxf(pk["t"] - delta, 0.0)
		# never out of thin air: only from far enough off that the fog hides it
		if pk["t"] <= 0.0 and far < PACK_NEAR and far > 22.0 and not director.busy() and not extra.on():
			put_out(pk)
		return
	var left := _left(pk)
	if left.is_empty():
		_pack_beaten(pk)
		return
	if director.busy():  # a job has the forest to itself
		_call_off(pk)
		return
	for e in left:
		if e.hp < e.max_hp and e.unaware:  # hit from a long way off
			on_spotted(e)
	if pk["hunting"]:
		var near := INF
		for e in left:
			near = minf(near, (e.global_position - main.player.global_position).length())
		if far > PACK_LOST and near > 16.0:
			_call_off(pk)
			pop("You got away", Color(0.75, 0.95, 0.85))
	elif far > PACK_NEAR + 14.0:
		_call_off(pk)


func put_out(pk: Dictionary) -> void:
	var row: Dictionary = pk["row"]
	var kinds: Array = row["foes"]
	pk["out"] = true
	pk["hunting"] = false
	pk["foes"] = []
	for i in kinds.size():
		var off := Vector3([0.0, 1.8, -1.8][i % 3], 0, 0.0 if i == 0 else 1.2)
		var beat: Array = (row["beat"] as Array).map(func(b): return Vector3(b.x + off.x, 0, b.y + off.z))
		var e = _pack_foe(kinds[i], row["at"] + off, beat)
		(pk["foes"] as Array).append(e)


## They go home, healed: nothing you did to them counts, nothing they did to you is undone.
func _call_off(pk: Dictionary) -> void:
	for e in _left(pk):
		foes.drop(e)
		FX.puff(e.global_position + Vector3(0, 0.7, 0), Color(0.6, 0.75, 0.7), 10, 0.05)
		e.queue_free()
	pk["foes"] = []
	pk["out"] = false
	pk["hunting"] = false


func _pack_beaten(pk: Dictionary) -> void:
	var row: Dictionary = pk["row"]
	pk["out"] = false
	pk["hunting"] = false
	pk["foes"] = []
	pk["t"] = PACK_BACK
	Stash.add("plants", row["drop"], row["n"])
	Stash.d["picked"] = int(Stash.d["picked"]) + int(row["n"])
	var col: Color = R.PLANTS[row["drop"]]["col"]
	pop("Pack beaten! +%d %s" % [row["n"], R.PLANTS[row["drop"]]["name"]], col)
	if row.has("gold"):
		Stash.d["gold"] = int(Stash.d["gold"]) + int(row["gold"])
		pop("+%d gold" % row["gold"], Color(1.0, 0.85, 0.4))
		main.hud.show_banner("OLD GNAW IS DOWN", "He'll be back. So will you", 3.0)
	SFX.play("pick", -2.0)
	save_t = minf(save_t, 1.5)
	_refresh_objective()


## Being seen calls that pack, and only that pack.
func on_spotted(e) -> void:
	if director.sneaking():
		super(e)
		return
	for pk in packs:
		if e in pk["foes"]:
			if not pk["hunting"]:
				main.hud.show_banner("THEY'VE SEEN YOU", "Fight, or run for it", 1.8)
			pk["hunting"] = true
			for f in _left(pk):
				f.alert()


func intensity() -> float:
	return maxf(director.intensity(), 0.75 if hunted() else 0.0)


func on_wipe() -> void:
	for pk in packs:
		if pk["out"]:
			_call_off(pk)
	super()
