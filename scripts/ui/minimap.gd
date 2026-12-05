class_name Minimap
extends Control
## Interactive minimap: painted terrain, fog of war, units/buildings/resources, camera frustum, pings.
## Left-click/drag to move camera, right-click to order selection.

var game: Game
var base_tex: ImageTexture
var fog_rect: TextureRect
var pings: Array = []
var dragging := false


func setup(g: Game) -> void:
	game = g
	custom_minimum_size = Vector2(210, 210)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bake()
	var fr := TextureRect.new()
	fr.texture = game.fog.texture
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.stretch_mode = TextureRect.STRETCH_SCALE
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ vec4 f = texture(TEXTURE, UV); float a = mix(1.0, mix(0.55, 0.0, f.r), step(0.5, f.g)); COLOR = vec4(0.02, 0.02, 0.05, a); }"
	sm.shader = sh
	fr.material = sm
	fr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(fr)
	fog_rect = fr
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.draw.connect(_draw_overlay.bind(ov))
	add_child(ov)
	set_meta("overlay", ov)


func _bake() -> void:
	var n := MapGen.SIZE
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var b: Dictionary = game.biome
	for z in n:
		for x in n:
			var sp := game.map.splat.get_pixel(x * MapGen.RES, z * MapGen.RES)
			var h := game.map.heights[z * (n + 1) + x]
			var c: Color = b.grass_a.lerp(b.grass_b, 0.4)
			c = c.lerp(b.dirt, sp.g * 0.8)
			c = c.lerp(b.road.lightened(0.15), sp.r)
			c = c.lerp(b.rock, clampf(sp.b * 1.5, 0, 1))
			c = c.lerp(b.accent, sp.a * 0.35)
			c = c.lightened(clampf((h - 1.5) * 0.05, -0.2, 0.3))
			img.set_pixel(x, z, c)
	for t in game.map.trees:
		var p: Vector2 = t[0]
		img.set_pixel(int(p.x), int(p.y), b.grass_a.darkened(0.45) if t[1] != "cherry" else Color(0.85, 0.5, 0.65))
	base_tex = ImageTexture.create_from_image(img)


func ping(p: Vector2) -> void:
	pings.append({"p": p, "t": 0.0})


func _process(delta: float) -> void:
	for pg in pings:
		pg.t += delta
	pings = pings.filter(func(pg): return pg.t < 3.0)
	queue_redraw()
	get_meta("overlay").queue_redraw()


func _draw() -> void:
	draw_texture_rect(base_tex, Rect2(Vector2.ZERO, size), false)


func _w2m(p: Vector2) -> Vector2:
	return p / MapGen.SIZE * size


func _m2w(p: Vector2) -> Vector2:
	return p / size * MapGen.SIZE


func _draw_overlay(ov: Control) -> void:
	var s := size.x / MapGen.SIZE
	for r in game.res_by_type.gold:
		if r.alive and game.fog.is_explored(r.pos):
			ov.draw_rect(Rect2(_w2m(r.pos) - Vector2(3, 3), Vector2(6, 6)), Color(1.0, 0.85, 0.2))
	for r in game.res_by_type.crystal:
		if game.fog.is_explored(r.pos):
			ov.draw_rect(Rect2(_w2m(r.pos) - Vector2(2, 2), Vector2(4, 4)), Color(0.4, 1.0, 1.0))
	for r in game.res_by_type.stone:
		if r.alive and game.fog.is_explored(r.pos):
			ov.draw_rect(Rect2(_w2m(r.pos) - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.85, 0.85, 0.9))
	if game.shrine and game.fog.is_explored(game.shrine.pos):
		ov.draw_circle(_w2m(game.shrine.pos), 4, Color(1.0, 0.6, 0.85))
	for b in game.buildings:
		if not b.alive or not b.visible:
			continue
		var c := _team_col(b.team)
		var sz: float = maxf(4.0, b.size * s)
		ov.draw_rect(Rect2(_w2m(b.p2()) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), c)
		ov.draw_rect(Rect2(_w2m(b.p2()) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(0, 0, 0), false, 1.0)
	for u in game.units:
		if not u.alive or not u.visible:
			continue
		var c := _team_col(u.team)
		if u.selected:
			c = Color.WHITE
		var r := 2.5 if not u.is_hero else 4.0
		if u.def_id == "guardian":
			r = 5.0
		ov.draw_rect(Rect2(_w2m(u.p2()) - Vector2(r, r) * 0.5, Vector2(r, r)), c)
	# camera frustum
	var vp := get_viewport().get_visible_rect().size
	var corners := [Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y * 0.78), Vector2(0, vp.y * 0.78)]
	var pts := PackedVector2Array()
	for c in corners:
		var gp := game.rts.ground_point(c)
		pts.append(_w2m(Vector2(gp.x, gp.z)))
	pts.append(pts[0])
	ov.draw_polyline(pts, Color(1, 1, 1, 0.85), 1.5)
	for pg in pings:
		var a: float = 1.0 - pg.t / 3.0
		ov.draw_arc(_w2m(pg.p), 6.0 + fmod(pg.t, 1.0) * 18.0, 0, TAU, 20, Color(1, 0.3, 0.3, a), 2.0)


func _team_col(t: int) -> Color:
	if t == Defs.TEAM_PLAYER:
		return Color(0.3, 1.0, 0.4)
	if t == Defs.TEAM_CREEP:
		return Color(1.0, 0.85, 0.3)
	if t == Defs.TEAM_WILD:
		return Color(0.9, 0.9, 0.7)
	if game.is_player_side(t):
		return Color(0.35, 0.75, 1.0)
	return Defs.TEAM_COLORS.get(t, Color(1.0, 0.25, 0.25)).lerp(Color(1.0, 0.2, 0.2), 0.35) if t != Defs.TEAM_AI else Color(1.0, 0.25, 0.25)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			dragging = mb.pressed
			if mb.pressed:
				_move_cam(mb.position)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var w := _m2w(mb.position)
			var units := game.rts.own_units()
			if not units.is_empty():
				game.rts._move_group(units, w, mb.shift_pressed, "attack_move" if game.rts.mode == "attack" else "move")
				game.rts.cancel_mode()
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		_move_cam((event as InputEventMouseMotion).position)
		accept_event()


func _move_cam(local: Vector2) -> void:
	var w := _m2w(local)
	game.rts.focus = Vector3(clampf(w.x, 10, MapGen.SIZE - 10), game.rts.focus.y, clampf(w.y, 10, MapGen.SIZE - 10))
