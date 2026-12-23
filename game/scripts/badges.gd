class_name Badges
extends RefCounted
## Badges (design/roam.md): little goals for every way of playing. Each is one row; `count` says how far along you are.
## They're sewn on once and stay. They pay gold, nothing else, so nobody has to chase them.

## [id, name, what to do, how many, gold, icon]
const LIST := [
	["job", "First day", "Finish a job", 1, 20, "enemy"],
	["glenwood", "Pride of Glenwood", "Finish every job in Glenwood", 10, 100, "star"],
	["quincer", "Pride of Quincer", "Finish every job in Quincer", 10, 100, "star"],
	["balaria", "Pride of Balaria", "Finish every job in Balaria", 10, 100, "star"],
	["orlov", "Out of the woods", "Finish every job in Orlov Forest", 10, 300, "star"],
	["brutal", "Tough stuffing", "Win a job on Brutal", 1, 80, "enemy"],
	["ghost", "Just the wind", "Three stars on 3 infiltrations", 3, 60, "toy"],
	["guard", "Not on my watch", "Three stars on a defend job", 1, 50, "shield"],
	["night", "Still standing", "Beat 9 waves in one endless job", 9, 80, "shield"],
	["level10", "Best toy ever", "Get a toy to level 10", 10, 150, "heart"],
	["pick", "Green paws", "Pick 60 plants", 60, 40, "leaf"],
	["brew", "Snowy's apprentice", "Brew 15 potions", 15, 60, "flask"],
	["fishall", "Nothing left to catch", "Catch every fish there is", 0, 120, "fish"],
	["runs", "Light on your feet", "Gold on 5 lantern runs", 5, 80, "bolt"],
	["buttons", "Button box", "Find 20 moon buttons", 20, 80, "button"],
	["friends", "Everybody's friend", "Make 8 true friends", 8, 100, "heart"],
	["cosy", "Home sweet home", "Get your room to 60 cosy", 60, 60, "home"],
	["photo", "Say cheese", "Take a photo", 1, 15, "camera"],
	["hug", "Group hug", "Hug 8 different toys", 8, 40, "heart"],
	["rescue", "To the rescue", "Help a friend in trouble", 1, 25, "shield"],
	["star", "Make a wish", "Find a fallen star", 1, 25, "star"],
	["storm", "Rain or shine", "Win a job in the rain", 1, 30, "drop"],
	["gold", "Deep pockets", "Earn 2000 gold", 2000, 60, "button"],
	["rainbow", "Somewhere over it", "See a rainbow", 1, 25, "bow"],
	["splash", "Man overboard", "Fall in the sea", 1, 10, "drop"],
]


static func data(kingdom: String):
	return load("res://scripts/roam_%s_data.gd" % kingdom)


## Every kingdom's table of one kind. Glenwood's own are kept aside by R.use() when you're elsewhere.
static func table(kingdom: String, what: String) -> Variant:
	var R := preload("res://scripts/roam_data.gd")
	return R.glenwood(what) if kingdom == "glenwood" else data(kingdom).get(what)


static func goal(row: Array) -> int:
	return all_fish().size() if row[0] == "fishall" else (table(row[0], "MISSIONS").size() if row[0] in ["glenwood", "quincer", "balaria", "orlov"] else int(row[3]))


static func all_fish() -> Array:
	var out: Array = []
	for k in ["glenwood", "quincer", "balaria", "orlov"]:
		for f in table(k, "FISH"):
			if not f[0] in out:
				out.append(f[0])
	return out


static func count(id: String, ch) -> int:
	var d: Dictionary = Stash.d
	var n := 0
	match id:
		"job":
			for k in d["missions"]:
				n += int(d["missions"][k]["wins"])
		"glenwood", "quincer", "balaria", "orlov":
			for m in table(id, "MISSIONS"):
				n += int(int((d["missions"] as Dictionary).get(m["id"], {"wins": 0})["wins"]) > 0)
		"brutal":
			for k in d["missions"]:
				n += int(int(d["missions"][k]["stars"][2]) > 0)
		"ghost":
			for kg in ["glenwood", "quincer", "balaria", "orlov"]:
				for m in table(kg, "MISSIONS"):
					if m["type"] == "infiltrate" and (d["missions"] as Dictionary).has(m["id"]):
						n += int((d["missions"][m["id"]]["stars"] as Array).max() >= 3)
		"guard":
			for kg in ["glenwood", "quincer", "balaria", "orlov"]:
				for m in table(kg, "MISSIONS"):
					if m["type"] == "defend" and (d["missions"] as Dictionary).has(m["id"]):
						n += int((d["missions"][m["id"]]["stars"] as Array).max() >= 3)
		"night":
			for k in ["waves", "waves_quincer", "waves_balaria"]:
				n = maxi(n, int((d["best"] as Dictionary).get(k, 0)))
		"level10":
			for k in d["xp"]:
				n = maxi(n, Stash.level(k))
		"pick":
			n = int(d["picked"])
		"brew":
			n = int(d["brewed"])
		"fishall":
			for f in d["caught"]:
				n += int(int(d["caught"][f]) > 0)
		"runs":
			var Games = load("res://scripts/roam_games.gd")
			for kg in ["glenwood", "quincer", "balaria", "orlov"]:
				for r in table(kg, "RUNS"):
					var best := float((d["best"] as Dictionary).get("run_" + r[0], 0.0))
					n += int(best > 0.0 and best <= Games.run_times(r)[0])
		"buttons":
			n = (d["buttons"] as Array).size()
		"friends":
			for k in d["hearts"]:
				n += int(int(d["hearts"][k]) >= 2)
		"hug":
			n = (d.get("hugs", {}) as Dictionary).size()
		"gold":
			n = int(d["earned"])
		"cosy":
			n = ch.room.cosy() if ch and ch.get("room") else 0
		_:  # the ones that just happen: photo, rainbow, splash, storm, rescue, star
			n = int(d["seen"].get("did_" + id, false))
	return n


static func has(id: String) -> bool:
	return id in (Stash.d.get("badges", []) as Array)


## Something that just happened (a photo, a rainbow, a splash).
static func did(id: String) -> void:
	Stash.load_all()
	if not Stash.d["seen"].get("did_" + id, false):
		Stash.d["seen"]["did_" + id] = true


## The next badge that has been earned and not yet sewn on: its row, or [].
static func earned(ch) -> Array:
	for row in LIST:
		if not has(row[0]) and count(row[0], ch) >= goal(row):
			return row
	return []


static func sew(row: Array) -> void:
	if not Stash.d.has("badges"):
		Stash.d["badges"] = []
	(Stash.d["badges"] as Array).append(row[0])
	Stash.add_gold(int(row[4]))
	Stash.save()


## A round felt patch with a stitched edge.
static func draw_patch(ci: CanvasItem, row: Array, c: Vector2, r: float, on: bool) -> void:
	var i := LIST.find(row)
	var felt := Color.from_hsv(fmod(i * 0.137 + 0.02, 1.0), 0.5, 0.8) if on else Color(0.25, 0.21, 0.34)
	var ink := Color(1.0, 0.97, 0.9) if on else Color(0.42, 0.37, 0.52)
	ci.draw_circle(c, r, felt.darkened(0.28))
	ci.draw_circle(c, r * 0.92, felt)
	for k in 16:
		var a := k * TAU / 16.0
		ci.draw_arc(c, r * 0.8, a, a + 0.22, 3, Color(ink, 0.75), r * 0.06)
	var s := r * 0.46
	match row[5]:
		"star":
			var p := PackedVector2Array()
			for k in 10:
				p.append(c + Vector2.from_angle(-PI * 0.5 + k * TAU / 10.0) * s * (1.15 if k % 2 == 0 else 0.5))
			ci.draw_colored_polygon(p, ink)
		"heart":
			ci.draw_circle(c + Vector2(-s * 0.46, -s * 0.25), s * 0.52, ink)
			ci.draw_circle(c + Vector2(s * 0.46, -s * 0.25), s * 0.52, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.9, 0.0), c + Vector2(s * 0.9, 0.0), c + Vector2(0, s * 1.05)]), ink)
		"leaf":
			var p := PackedVector2Array()
			for k in 9:
				p.append(c + Vector2(-s + k * s * 0.25, -sin(k * PI / 8.0) * s * 0.7))
			for k in range(7, 0, -1):
				p.append(c + Vector2(-s + k * s * 0.25, sin(k * PI / 8.0) * s * 0.7))
			ci.draw_colored_polygon(p, ink)
			ci.draw_line(c + Vector2(-s, 0), c + Vector2(s * 0.7, 0), felt, s * 0.14)
		"flask":
			ci.draw_circle(c + Vector2(0, s * 0.32), s * 0.72, ink)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.24, -s * 1.05), Vector2(s * 0.48, s * 0.9)), ink)
		"fish":
			var p := PackedVector2Array()
			for k in 14:
				var a := k * TAU / 14.0
				p.append(c + Vector2(cos(a) * s * 0.85 - s * 0.15, sin(a) * s * 0.5))
			ci.draw_colored_polygon(p, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.5, 0), c + Vector2(s * 1.1, -s * 0.5), c + Vector2(s * 1.1, s * 0.5)]), ink)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.3, -s), c + Vector2(-s * 0.6, s * 0.15), c + Vector2(-s * 0.05, s * 0.15)]), ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, s), c + Vector2(s * 0.6, -s * 0.15), c + Vector2(s * 0.05, -s * 0.15)]), ink)
		"button":
			ci.draw_circle(c, s, ink)
			for k in 4:
				ci.draw_circle(c + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * s * 0.36, s * 0.15, felt)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.05, 0), c + Vector2(0, -s), c + Vector2(s * 1.05, 0)]), ink)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.7, 0), Vector2(s * 1.4, s * 0.85)), ink)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.2, s * 0.25), Vector2(s * 0.4, s * 0.6)), felt)
		"shield":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.75, s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.75, s * 0.2)]), ink)
		"bow":
			for k in 3:
				ci.draw_arc(c + Vector2(0, s * 0.55), s * (1.1 - k * 0.32), PI, TAU, 14, [Color(1.0, 0.5, 0.5), Color(1.0, 0.9, 0.5), Color(0.55, 0.8, 1.0)][k] if on else ink.darkened(k * 0.15), s * 0.24)
		"drop":
			ci.draw_circle(c + Vector2(0, s * 0.3), s * 0.62, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.55, s * 0.05), c + Vector2(0, -s), c + Vector2(s * 0.55, s * 0.05)]), ink)
		_:
			preload("res://scripts/icons.gd").draw(ci, row[5], c, s * 1.1, ink)
