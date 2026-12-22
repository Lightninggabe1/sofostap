class_name Icons
extends RefCounted
## SOFOSTAP icon set: simple, chunky glyphs drawn with shapes (no image files), so they stay
## crisp at any size. draw(ci, kind, centre, radius, colour) draws one onto a CanvasItem.
## Kinds: light heavy dodge block ult finish hold menu close · karate dark fire ice stink
## carrot dust gun magic · enemy toy pin book gear heal sound size skull
## ability kinds: a_dash a_proj a_spin a_burst a_buff a_leap a_shout


static func _pts(c: Vector2, r: float, arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(c + Vector2(p[0], p[1]) * r)
	return out


static func _star(c: Vector2, r: float, n: int, inner: float, rot := -PI / 2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var a := rot + PI * i / n
		out.append(c + Vector2.from_angle(a) * (r if i % 2 == 0 else r * inner))
	return out


static func draw(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color, bg := Color(0, 0, 0, 0)) -> void:
	var w := maxf(r * 0.16, 1.5)
	match kind:
		"light":  # quick hit: a punchy burst
			ci.draw_colored_polygon(_star(c, r * 0.8, 8, 0.48), col)
		"heavy":  # big fist: a knuckled block
			ci.draw_colored_polygon(_pts(c, r, [[-0.6, -0.45], [0.6, -0.45], [0.7, 0.35], [0.4, 0.6], [-0.4, 0.6], [-0.7, 0.35]]), col)
			for k in 3:
				var x := (k - 1) * r * 0.36
				ci.draw_line(c + Vector2(x, -0.45 * r), c + Vector2(x, -0.05 * r), bg if bg.a > 0 else Color(0, 0, 0, 0.35), w * 0.8, true)
		"dodge":  # double chevron
			for k in 2:
				var o := Vector2((k - 0.5) * r * 0.62, 0)
				ci.draw_polyline(_pts(c + o, r, [[-0.3, -0.55], [0.25, 0], [-0.3, 0.55]]), col, w * 1.3, true)
		"block":  # shield
			ci.draw_colored_polygon(_pts(c, r, [[0, -0.75], [0.62, -0.5], [0.55, 0.15], [0, 0.78], [-0.55, 0.15], [-0.62, -0.5]]), col)
		"ult":  # crown
			ci.draw_colored_polygon(_pts(c, r, [[-0.7, 0.45], [-0.7, -0.35], [-0.35, 0.05], [0, -0.6], [0.35, 0.05], [0.7, -0.35], [0.7, 0.45]]), col)
		"finish":  # lightning bolt
			ci.draw_colored_polygon(_pts(c, r, [[0.15, -0.8], [-0.45, 0.1], [-0.02, 0.1], [-0.2, 0.8], [0.45, -0.15], [0.02, -0.15]]), col)
		"hold":  # pointing hand -> a tap ring with a dot
			ci.draw_arc(c, r * 0.55, 0, TAU, 32, col, w, true)
			ci.draw_circle(c, r * 0.22, col)
		"menu":
			for k in 3:
				var y := (k - 1) * r * 0.42
				ci.draw_line(c + Vector2(-r * 0.55, y), c + Vector2(r * 0.55, y), col, w * 1.2, true)
		"close":
			ci.draw_line(c + Vector2(-r, -r) * 0.45, c + Vector2(r, r) * 0.45, col, w * 1.2, true)
			ci.draw_line(c + Vector2(r, -r) * 0.45, c + Vector2(-r, r) * 0.45, col, w * 1.2, true)
		"karate", "magic":  # four-point sparkle star
			ci.draw_colored_polygon(_star(c, r * 0.8, 4, 0.32), col)
			if kind == "magic":
				ci.draw_colored_polygon(_star(c + Vector2(r * 0.55, -r * 0.5), r * 0.3, 4, 0.35), col)
		"dark":  # crescent moon
			ci.draw_circle(c, r * 0.62, col)
			ci.draw_circle(c + Vector2(r * 0.3, -r * 0.18), r * 0.52, bg if bg.a > 0 else Color(0.1, 0.05, 0.2))
		"fire":  # flame
			ci.draw_colored_polygon(_pts(c, r, [[0, -0.8], [0.3, -0.35], [0.55, 0.15], [0.4, 0.55], [0, 0.72], [-0.4, 0.55], [-0.55, 0.15], [-0.25, -0.15], [-0.1, -0.45]]), col)
		"ice":  # snowflake
			for k in 3:
				var d := Vector2.from_angle(PI * k / 3.0 + PI / 2) * r * 0.75
				ci.draw_line(c - d, c + d, col, w, true)
			ci.draw_circle(c, r * 0.16, col)
		"stink":  # puffy cloud
			ci.draw_circle(c + Vector2(-r * 0.35, r * 0.12), r * 0.34, col)
			ci.draw_circle(c + Vector2(r * 0.35, r * 0.12), r * 0.34, col)
			ci.draw_circle(c + Vector2(0, -r * 0.18), r * 0.42, col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.35, r * 0.05), Vector2(r * 0.7, r * 0.41)), col)
		"carrot":
			ci.draw_colored_polygon(_pts(c, r, [[-0.15, -0.35], [0.35, -0.35], [0.1, 0.8]]), col)
			ci.draw_colored_polygon(_pts(c, r, [[0.1, -0.35], [-0.2, -0.8], [0.12, -0.55], [0.35, -0.85], [0.25, -0.35]]), col)
		"dust":  # paw print
			ci.draw_circle(c + Vector2(0, r * 0.25), r * 0.36, col)
			for k in 3:
				ci.draw_circle(c + Vector2((k - 1) * r * 0.42, -r * 0.35 - (0.0 if k == 1 else -r * 0.08)), r * 0.17, col)
		"gun":  # bullet / pellet
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.24), Vector2(r * 0.75, r * 0.48)), col)
			ci.draw_circle(c + Vector2(r * 0.15, 0), r * 0.24, col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.3), Vector2(r * 0.16, r * 0.6)), col)
		"enemy", "skull":  # a guard's face: round head, two eyes
			ci.draw_circle(c, r * 0.62, col)
			var eye := bg if bg.a > 0 else Color(0.1, 0.05, 0.12)
			ci.draw_circle(c + Vector2(-r * 0.22, -r * 0.05), r * 0.12, eye)
			ci.draw_circle(c + Vector2(r * 0.22, -r * 0.05), r * 0.12, eye)
			if kind == "skull":
				ci.draw_rect(Rect2(c + Vector2(-r * 0.2, r * 0.25), Vector2(r * 0.4, r * 0.1)), eye)
		"toy":  # bear head
			ci.draw_circle(c + Vector2(-r * 0.45, -r * 0.42), r * 0.24, col)
			ci.draw_circle(c + Vector2(r * 0.45, -r * 0.42), r * 0.24, col)
			ci.draw_circle(c + Vector2(0, r * 0.08), r * 0.58, col)
		"pin":  # map pin
			ci.draw_circle(c + Vector2(0, -r * 0.2), r * 0.45, col)
			ci.draw_colored_polygon(_pts(c, r, [[-0.4, -0.05], [0.4, -0.05], [0, 0.8]]), col)
			ci.draw_circle(c + Vector2(0, -r * 0.2), r * 0.17, bg if bg.a > 0 else Color(0.1, 0.05, 0.2))
		"book":
			ci.draw_colored_polygon(_pts(c, r, [[-0.75, -0.5], [-0.05, -0.35], [-0.05, 0.6], [-0.75, 0.45]]), col)
			ci.draw_colored_polygon(_pts(c, r, [[0.75, -0.5], [0.05, -0.35], [0.05, 0.6], [0.75, 0.45]]), col)
		"gear":
			ci.draw_colored_polygon(_star(c, r * 0.72, 8, 0.72, 0.0), col)
			ci.draw_circle(c, r * 0.24, bg if bg.a > 0 else Color(0.1, 0.05, 0.2))
		"a_dash":  # a forward arrow with speed lines
			ci.draw_colored_polygon(_pts(c, r, [[-0.05, -0.55], [0.7, 0], [-0.05, 0.55], [-0.05, 0.22], [-0.25, 0.22], [-0.25, -0.22], [-0.05, -0.22]]), col)
			for k in 3:
				var y := (k - 1) * r * 0.34
				ci.draw_line(c + Vector2(-0.8 * r, y), c + Vector2(-0.42 * r, y), col, w, true)
		"a_proj":  # a ball flying, with a trail
			ci.draw_circle(c + Vector2(0.3 * r, -0.2 * r), r * 0.34, col)
			ci.draw_line(c + Vector2(-0.7 * r, 0.5 * r), c + Vector2(0.0, 0.0), col, w * 1.1, true)
			ci.draw_line(c + Vector2(-0.45 * r, 0.62 * r), c + Vector2(0.08 * r, 0.18 * r), Color(col, col.a * 0.6), w * 0.8, true)
			ci.draw_line(c + Vector2(-0.75 * r, 0.2 * r), c + Vector2(-0.1 * r, -0.12 * r), Color(col, col.a * 0.6), w * 0.8, true)
		"a_spin":  # a whirl: circular arrow
			ci.draw_arc(c, r * 0.55, -PI * 0.15, PI * 1.45, 28, col, w * 1.3, true)
			var tip := c + Vector2.from_angle(-PI * 0.15) * r * 0.55
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.3, -0.12) * r, tip + Vector2(0.3, -0.12) * r, tip + Vector2(0.0, 0.3) * r]), col)
		"a_burst":  # a blast round you: dot and ring
			ci.draw_circle(c, r * 0.24, col)
			ci.draw_arc(c, r * 0.62, 0, TAU, 32, col, w * 1.2, true)
		"a_buff":  # power up: a thick up-arrow
			ci.draw_colored_polygon(_pts(c, r, [[0, -0.75], [0.62, -0.05], [0.24, -0.05], [0.24, 0.7], [-0.24, 0.7], [-0.24, -0.05], [-0.62, -0.05]]), col)
		"a_leap":  # jump arc landing on a ground line
			ci.draw_arc(c + Vector2(0, 0.25 * r), r * 0.55, PI, TAU - 0.5, 20, col, w * 1.2, true)
			var end := c + Vector2(0, 0.25 * r) + Vector2.from_angle(TAU - 0.5) * r * 0.55
			ci.draw_colored_polygon(PackedVector2Array([end + Vector2(-0.22, -0.05) * r, end + Vector2(0.2, -0.1) * r, end + Vector2(0.08, 0.3) * r]), col)
			ci.draw_line(c + Vector2(-0.75 * r, 0.62 * r), c + Vector2(0.75 * r, 0.62 * r), col, w, true)
		"a_shout":  # a scare: exclamation with waves
			ci.draw_rect(Rect2(c + Vector2(-0.12 * r, -0.62 * r), Vector2(0.24 * r, 0.8 * r)), col)
			ci.draw_circle(c + Vector2(0, 0.5 * r), r * 0.14, col)
			ci.draw_arc(c, r * 0.62, -0.7, 0.7, 10, col, w, true)
			ci.draw_arc(c, r * 0.62, PI - 0.7, PI + 0.7, 10, col, w, true)
		"heal":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.18, -r * 0.6), Vector2(r * 0.36, r * 1.2)), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.18), Vector2(r * 1.2, r * 0.36)), col)
		"sound":
			ci.draw_colored_polygon(_pts(c, r, [[-0.7, -0.22], [-0.35, -0.22], [0.1, -0.6], [0.1, 0.6], [-0.35, 0.22], [-0.7, 0.22]]), col)
			ci.draw_arc(c + Vector2(0.1 * r, 0), r * 0.45, -0.9, 0.9, 12, col, w, true)
		"camera":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.45), Vector2(r * 1.6, r * 1.1)), col, false, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.35, -r * 0.72), Vector2(r * 0.7, r * 0.27)), col)
			ci.draw_arc(c + Vector2(0, r * 0.1), r * 0.34, 0, TAU, 20, col, w)
		"size":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.6), Vector2(r * 1.2, r * 1.2)), col, false, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.25, -r * 0.05), Vector2(r * 0.6, r * 0.6)), col)
		_:
			ci.draw_circle(c, r * 0.4, col)
