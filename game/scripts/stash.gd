class_name Stash
extends RefCounted
## What you own in free roam: gold, plants, potions, furniture, toy levels and mission records.
## Kept on the device in user://stash.cfg, apart from the story's progress.cfg, so old saves
## carry on working. Numbered (VERSION), and the last good copy is kept as stash.bak: if the
## main file is ever cut short, the backup is read instead.

const PATH := "user://stash.cfg"
const BAK := "user://stash.bak"
const VERSION := 1
const MAX_LEVEL := 10
const CARRY := 3  # how many of each potion fit in the bag

static var d := {}
static var _loaded := false
static var test := false  # bot tests set this: nothing is written to the real save


static func _fresh() -> Dictionary:
	return {
		"gold": 60,
		"plants": {},      # plant id -> count
		"potions": {},     # potion id -> count
		"xp": {},          # toy id -> xp
		"squad": ["ellen", "william", "sheepy"],
		"missions": {},    # mission id -> {"wins", "best"}
		"buttons": [],     # moon-button ids found
		"owned": {},       # furniture id -> count owned (placed or not)
		"room": [],        # placed furniture: [id, x, z, quarter turns]
		"walls": 0, "floor": 0,
		"seen": {},        # one-time hints and greetings
		"best": {},        # lantern runs (seconds), the Long Night (waves), hide and seek (seconds left)
		"fish": {},        # fish id -> in the bag now
		"caught": {},      # fish id -> how many ever
		"hats": {},        # hat id -> bought
		"wears": {},       # toy id -> hat id
		"hugs": {},        # toy id -> hugs given
		"badges": [],      # badges sewn on
		"hearts": {},      # toy id -> favours done
		"clock": 0.4,     # time of day, 0..1
		"brewed": 0, "picked": 0, "earned": 0,
	}


static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	d = _fresh()
	if test:
		return
	for p in [PATH, BAK]:
		var cfg := ConfigFile.new()
		if cfg.load(p) != OK or not cfg.has_section_key("stash", "version"):
			continue
		for k in d:
			var v = cfg.get_value("stash", k, d[k])
			if typeof(v) == typeof(d[k]) or (v is int and d[k] is float) or (v is float and d[k] is int):
				d[k] = v
		return


static func save() -> void:
	if test:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("stash", "version", VERSION)
	for k in d:
		cfg.set_value("stash", k, d[k])
	# the old file becomes the backup only if it reads back whole
	var old := ConfigFile.new()
	if old.load(PATH) == OK and old.has_section_key("stash", "version"):
		old.save(BAK)
	cfg.save(PATH)


static func reset_for_test() -> void:
	test = true
	_loaded = true
	d = _fresh()


static func get_n(bag: String, id: String) -> int:
	load_all()
	return int((d[bag] as Dictionary).get(id, 0))


static func add(bag: String, id: String, n: int) -> void:
	load_all()
	d[bag][id] = maxi(get_n(bag, id) + n, 0)


static func gold() -> int:
	load_all()
	return int(d["gold"])


static func add_gold(n: int) -> void:
	load_all()
	d["gold"] = maxi(int(d["gold"]) + n, 0)
	if n > 0:
		d["earned"] = int(d["earned"]) + n


## The first time only: true once per key.
static func first(key: String) -> bool:
	load_all()
	if d["seen"].get(key, false):
		return false
	d["seen"][key] = true
	return true


# ---------- toy levels ----------

## Level 1 needs nothing; each level asks for a bit more than the last (60, 90, 120...).
static func level(id: String) -> int:
	var left := get_n("xp", id)
	var lv := 1
	while lv < MAX_LEVEL and left >= need(lv):
		left -= need(lv)
		lv += 1
	return lv


static func need(lv: int) -> int:
	return 30 + lv * 30


## How far into the current level, 0..1.
static func level_ratio(id: String) -> float:
	var left := get_n("xp", id)
	var lv := 1
	while lv < MAX_LEVEL and left >= need(lv):
		left -= need(lv)
		lv += 1
	return 1.0 if lv >= MAX_LEVEL else clampf(float(left) / need(lv), 0.0, 1.0)


## Damage and health grow 5% a level: noticeable by level 4, never a different game.
static func might(id: String) -> float:
	return 1.0 + 0.05 * (level(id) - 1)
