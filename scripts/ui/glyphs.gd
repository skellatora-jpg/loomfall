class_name Glyphs
## Crisp vector glyphs for commands, abilities, items and resources (drawn with CanvasItem calls).

const INK := Color(0.05, 0.04, 0.08)


static func draw(ci: CanvasItem, name: String, r: Rect2, col: Color) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.5
	var w := maxf(2.0, s * 0.12)
	match name:
		"sword":
			_poly(ci, [c + Vector2(-0.55, 0.55) * s, c + Vector2(0.45, -0.55) * s, c + Vector2(0.6, -0.6) * s, c + Vector2(0.55, -0.45) * s, c + Vector2(-0.45, 0.6) * s], col)
			ci.draw_line(c + Vector2(-0.6, 0.25) * s, c + Vector2(-0.25, 0.6) * s, col, w * 1.3)
			ci.draw_line(c + Vector2(-0.55, 0.55) * s, c + Vector2(-0.75, 0.75) * s, col.darkened(0.3), w * 1.4)
		"stop":
			var pts := []
			for i in 8:
				var a := PI / 8 + i * TAU / 8
				pts.append(c + Vector2(cos(a), sin(a)) * s * 0.7)
			_poly(ci, pts, Color(0.85, 0.25, 0.25))
			ci.draw_rect(Rect2(c - Vector2(0.35, 0.08) * s, Vector2(0.7, 0.16) * s), Color.WHITE)
		"shield":
			_poly(ci, [c + Vector2(-0.55, -0.6) * s, c + Vector2(0.55, -0.6) * s, c + Vector2(0.5, 0.1) * s, c + Vector2(0, 0.7) * s, c + Vector2(-0.5, 0.1) * s], col)
			_poly(ci, [c + Vector2(-0.3, -0.4) * s, c + Vector2(0.3, -0.4) * s, c + Vector2(0.28, 0.05) * s, c + Vector2(0, 0.4) * s, c + Vector2(-0.28, 0.05) * s], Color(0.4, 0.9, 1.0))
		"eye":
			var pts := []
			for i in 24:
				var a := i * TAU / 24
				pts.append(c + Vector2(cos(a) * 0.75, sin(a) * 0.38 * (1.0 if sin(a) > 0 else 1.0)) * s)
			_poly(ci, pts, col)
			ci.draw_circle(c, s * 0.3, Color(0.3, 0.9, 1.0))
			ci.draw_circle(c, s * 0.14, INK)
			ci.draw_circle(c + Vector2(-0.08, -0.08) * s, s * 0.06, Color.WHITE)
		"arrows":
			for k in [-1, 0, 1]:
				var o := Vector2(k * 0.28, 0) * s
				ci.draw_line(c + o + Vector2(-0.35, 0.6) * s, c + o + Vector2(0.15, -0.5) * s, col, w)
				_poly(ci, [c + o + Vector2(0.15, -0.7) * s, c + o + Vector2(0.3, -0.38) * s, c + o + Vector2(0.0, -0.42) * s], Color(0.5, 1, 1))
		"horn":
			_poly(ci, [c + Vector2(-0.7, -0.1) * s, c + Vector2(0.3, -0.5) * s, c + Vector2(0.6, -0.65) * s, c + Vector2(0.6, 0.25) * s, c + Vector2(0.3, 0.15) * s, c + Vector2(-0.7, 0.15) * s], col)
			for i in 3:
				ci.draw_arc(c + Vector2(0.6, -0.2) * s, s * (0.25 + i * 0.15), -0.8, 0.8, 8, Color(1, 0.9, 0.5, 0.8), w * 0.6)
		"wing":
			for i in 4:
				_poly(ci, [c + Vector2(-0.6, 0.4) * s, c + Vector2(-0.2 + i * 0.25, -0.6 + i * 0.15) * s, c + Vector2(0.0 + i * 0.2, -0.2 + i * 0.2) * s], col.lightened(i * 0.08))
		"blink":
			ci.draw_line(c + Vector2(-0.7, 0.5) * s, c + Vector2(0.6, -0.5) * s, Color(0.5, 1, 1, 0.5), w * 2.5)
			for i in 3:
				ci.draw_circle(c + Vector2(-0.5 + i * 0.5, 0.35 - i * 0.4) * s, s * (0.12 + i * 0.05), Color(0.6, 1, 1))
		"burst", "sun":
			var n := 12 if name == "burst" else 16
			for i in n:
				var a := i * TAU / n
				var l := 0.85 if i % 2 == 0 else 0.55
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * s * l, col, w)
			ci.draw_circle(c, s * 0.32, Color(1, 0.95, 0.6) if name == "sun" else Color(0.6, 1, 1))
		"leaf":
			var pts := []
			for i in 21:
				var t := i / 20.0
				pts.append(c + Vector2(-0.55 + t * 1.1, -0.55 + t * 1.1) * s + Vector2(1, -1).normalized() * sin(t * PI) * s * 0.42)
			for i in 21:
				var t := 1.0 - i / 20.0
				pts.append(c + Vector2(-0.55 + t * 1.1, -0.55 + t * 1.1) * s - Vector2(1, -1).normalized() * sin(t * PI) * s * 0.42)
			_poly(ci, pts, Color(0.45, 0.85, 0.4))
			ci.draw_line(c + Vector2(-0.75, -0.75) * s, c + Vector2(0.45, 0.45) * s, Color(0.2, 0.45, 0.2), w * 0.7)
			for k in 3:
				var b := c + Vector2(-0.3 + k * 0.25, -0.3 + k * 0.25) * s
				ci.draw_line(b, b + Vector2(0.22, -0.05) * s, Color(0.2, 0.45, 0.2), w * 0.45)
				ci.draw_line(b, b + Vector2(-0.05, 0.22) * s, Color(0.2, 0.45, 0.2), w * 0.45)
		"lance":
			ci.draw_line(c + Vector2(-0.75, 0.75) * s, c + Vector2(0.75, -0.75) * s, Color(0.5, 1, 1), w * 2.2)
			ci.draw_line(c + Vector2(-0.75, 0.75) * s, c + Vector2(0.75, -0.75) * s, Color.WHITE, w * 0.8)
		"snow":
			for i in 6:
				var a := i * TAU / 6
				var e := c + Vector2(cos(a), sin(a)) * s * 0.75
				ci.draw_line(c, e, Color(0.8, 0.95, 1.0), w)
				ci.draw_line(e.lerp(c, 0.4), e.lerp(c, 0.4) + Vector2(cos(a + 0.8), sin(a + 0.8)) * s * 0.2, Color(0.8, 0.95, 1.0), w * 0.7)
		"drop", "heart":
			var pts := []
			for i in 24:
				var a := i * TAU / 24
				var rr := 0.5
				pts.append(c + Vector2(cos(a) * rr, sin(a) * rr + 0.1) * s)
			pts[18] = c + Vector2(0, -0.75) * s
			_poly(ci, pts, Color(0.95, 0.2, 0.3) if name == "drop" else Color(0.85, 0.5, 1.0))
		"crescent":
			ci.draw_arc(c, s * 0.62, -2.4, 0.8, 18, col, w * 2.6)
			ci.draw_arc(c, s * 0.62, -2.4, 0.8, 18, Color.WHITE, w * 0.8)
		"rune":
			_poly(ci, [c + Vector2(0, -0.75) * s, c + Vector2(0.6, 0) * s, c + Vector2(0, 0.75) * s, c + Vector2(-0.6, 0) * s], Color(0.25, 0.3, 0.45))
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.2, -0.4) * s, c + Vector2(0.2, -0.1) * s, c + Vector2(-0.2, 0.15) * s, c + Vector2(0.2, 0.4) * s]), Color(0.5, 1, 1), w)
		"crown":
			_poly(ci, [c + Vector2(-0.65, 0.45) * s, c + Vector2(-0.65, -0.35) * s, c + Vector2(-0.3, 0.0) * s, c + Vector2(0, -0.6) * s, c + Vector2(0.3, 0.0) * s, c + Vector2(0.65, -0.35) * s, c + Vector2(0.65, 0.45) * s], col)
			ci.draw_circle(c + Vector2(0, 0.2) * s, s * 0.12, Color(0.5, 1, 1))
		"scroll":
			ci.draw_rect(Rect2(c - Vector2(0.5, 0.55) * s, Vector2(1.0, 1.1) * s), Color(0.95, 0.88, 0.7))
			for i in 4:
				ci.draw_line(c + Vector2(-0.35, -0.35 + i * 0.22) * s, c + Vector2(0.35, -0.35 + i * 0.22) * s, Color(0.4, 0.3, 0.2), w * 0.5)
			ci.draw_circle(c + Vector2(0.3, 0.4) * s, s * 0.15, Color(0.9, 0.2, 0.3))
		"flower":
			for i in 5:
				var a := i * TAU / 5
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.35, s * 0.28, Color(1, 0.7, 0.85))
			ci.draw_circle(c, s * 0.2, Color(1, 0.9, 0.4))
		"potion":
			ci.draw_circle(c + Vector2(0, 0.2) * s, s * 0.5, Color(0.4, 1.0, 0.6))
			ci.draw_rect(Rect2(c + Vector2(-0.15, -0.7) * s, Vector2(0.3, 0.45) * s), Color(0.7, 0.85, 0.9))
			ci.draw_circle(c + Vector2(-0.15, 0.05) * s, s * 0.12, Color(1, 1, 1, 0.8))
		"gold":
			ci.draw_circle(c, s * 0.62, Color(0.55, 0.4, 0.1))
			ci.draw_circle(c, s * 0.52, Color(1.0, 0.8, 0.3))
			ci.draw_circle(c + Vector2(-0.15, -0.15) * s, s * 0.15, Color(1, 1, 0.8))
		"timber":
			ci.draw_rect(Rect2(c - Vector2(0.7, 0.25) * s, Vector2(1.4, 0.5) * s), Color(0.6, 0.4, 0.25))
			ci.draw_circle(c + Vector2(0.7, 0) * s, s * 0.25, Color(0.85, 0.7, 0.45))
			ci.draw_arc(c + Vector2(0.7, 0) * s, s * 0.12, 0, TAU, 10, Color(0.5, 0.35, 0.2), 1.5)
		"stone":
			_poly(ci, [c + Vector2(-0.6, 0.4) * s, c + Vector2(-0.4, -0.4) * s, c + Vector2(0.2, -0.55) * s, c + Vector2(0.65, 0.0) * s, c + Vector2(0.45, 0.45) * s], Color(0.72, 0.72, 0.78))
		"aether":
			_poly(ci, [c + Vector2(0, -0.75) * s, c + Vector2(0.42, 0) * s, c + Vector2(0, 0.75) * s, c + Vector2(-0.42, 0) * s], Color(0.4, 0.95, 1.0))
			_poly(ci, [c + Vector2(0, -0.5) * s, c + Vector2(0.18, -0.05) * s, c + Vector2(0, 0.1) * s], Color.WHITE)
		"supply":
			ci.draw_circle(c + Vector2(0, -0.1) * s, s * 0.45, Color(0.85, 0.85, 0.95))
			ci.draw_rect(Rect2(c + Vector2(-0.55, 0.05) * s, Vector2(1.1, 0.25) * s), Color(0.85, 0.85, 0.95))
			ci.draw_rect(Rect2(c + Vector2(-0.05, -0.55) * s, Vector2(0.1, 0.5) * s), INK)
		_:
			ci.draw_circle(c, s * 0.5, col)


static func _poly(ci: CanvasItem, pts: Array, col: Color) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_colored_polygon(p, col)
	p.append(pts[0])
	ci.draw_polyline(p, INK, 2.0, true)
