class_name DialogueBox
extends Control
## Story dialogue in the visual-novel style: painted anime busts stand on the left and right of the
## screen behind a parchment text box. The speaker is lit and leans in; the listener is dimmed.
## Each portrait is a bust (base.png) plus a face patch per expression and an open-mouth patch that
## flaps while the line types out. Lines queue; click / Space / Enter skips.
## Lines: {who: portrait id or "", expr: "neutral".., text: String, name: optional override}

signal finished

const DIR := "res://assets/portraits/"
const INK := Color(0.24, 0.15, 0.1)
const PARCH := Color(0.97, 0.91, 0.79)
const GOLD := Color(0.78, 0.6, 0.3)
const REF_H := 720.0       # portrait pixel scale reference (tools/portraits/make.py)

var queue: Array = []
var line: Dictionary = {}
var shown := 0.0
var hold := 0.0
var mouth_t := 0.0
var talking := false
var shake := 0.0
var shade: TextureRect
var box: PanelContainer
var plate: PanelContainer
var name_l: Label
var title_l: Label
var text_l: RichTextLabel
var arrow: Label
var _tex_cache := {}
var _index := {}
var actors := {}          # side ("l"/"r") -> {id, root, base, face, mouth, flip, expr}
var speaker_side := ""
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if FileAccess.file_exists(DIR + "index.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
		if d is Dictionary:
			_index = d.get("characters", {})
	# soft dark gradient at the bottom so the busts and box read over any scene
	shade = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.02, 0.01, 0.04, 0.62))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.anchor_left = 0
	shade.anchor_right = 1
	shade.anchor_top = 0.45
	shade.anchor_bottom = 1
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# parchment text box
	box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCH
	sb.border_color = GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 26
	sb.content_margin_bottom = 18
	box.add_theme_stylebox_override("panel", sb)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -440
	box.offset_right = 440
	box.offset_top = -170
	box.offset_bottom = -18
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_on_input)
	box.z_index = 2
	add_child(box)
	var inner := Control.new()           # thin inner rule like an illuminated page
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.draw.connect(_draw_rule.bind(inner))
	box.add_child(inner)
	text_l = RichTextLabel.new()
	text_l.bbcode_enabled = true
	text_l.scroll_active = false
	text_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_l.add_theme_color_override("default_color", INK)
	text_l.add_theme_font_size_override("normal_font_size", 23)
	text_l.add_theme_font_size_override("italics_font_size", 22)
	text_l.add_theme_constant_override("line_separation", 4)
	text_l.custom_minimum_size = Vector2(800, 100)
	box.add_child(text_l)
	arrow = Label.new()
	arrow.text = "▼"
	arrow.add_theme_color_override("font_color", Color(0.55, 0.22, 0.42))
	arrow.add_theme_font_size_override("font_size", 18)
	arrow.size_flags_horizontal = Control.SIZE_SHRINK_END
	arrow.size_flags_vertical = Control.SIZE_SHRINK_END
	box.add_child(arrow)
	# name plate: dark lacquer tab with a gold rim, overlapping the box's top edge
	plate = PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.2, 0.13, 0.1)
	ps.border_color = GOLD
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(6)
	ps.content_margin_left = 22
	ps.content_margin_right = 22
	ps.content_margin_top = 4
	ps.content_margin_bottom = 4
	plate.add_theme_stylebox_override("panel", ps)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = 2
	add_child(plate)
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 10)
	plate.add_child(nh)
	name_l = Label.new()
	name_l.theme_type_variation = "Header"
	name_l.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	name_l.add_theme_font_size_override("font_size", 22)
	nh.add_child(name_l)
	title_l = Label.new()
	title_l.theme_type_variation = "Small"
	title_l.add_theme_color_override("font_color", Color(0.86, 0.72, 0.5))
	title_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nh.add_child(title_l)
	_set_visible(false)


func _draw_rule(c: Control) -> void:
	var r := Rect2(Vector2(-22, -16), c.size + Vector2(44, 30))
	c.draw_rect(r, Color(GOLD, 0.55), false, 1.0)


func _set_visible(v: bool) -> void:
	box.visible = v
	plate.visible = v
	shade.visible = v


func say(lines: Array) -> void:
	queue.append_array(lines)
	if line.is_empty():
		_next()


func busy() -> bool:
	return not line.is_empty()


func clear() -> void:
	queue.clear()
	line = {}
	for s in actors.keys():
		actors[s].root.queue_free()
	actors.clear()
	_set_visible(false)


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


# ------------------------------------------------------------------------------------------ actors
func _bust_k() -> float:
	return get_viewport_rect().size.y * 0.6 / REF_H


func _make_actor(id: String, side: String) -> Dictionary:
	var info: Dictionary = _index.get(id, {})
	var sz: Array = info.get("size", [585, 720])
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(sz[0], sz[1])
	root.pivot_offset = Vector2(sz[0] * 0.5, sz[1])
	add_child(root)
	move_child(root, shade.get_index() + 1)        # behind the box and plate
	# facing in the source: "right" looks toward the right edge -> belongs on the left side
	var flip: bool = (info.get("facing", "right") == "right") != (side == "l")
	var a := {"id": id, "root": root, "flip": flip, "expr": ""}
	a.base = _layer(root, _tex(DIR + id + "/base.png"), Rect2(0, 0, sz[0], sz[1]), flip, sz[0])
	var f: Array = info.get("face", [0, 0, 1, 1])
	var m: Array = info.get("mouth", [0, 0, 1, 1])
	a.face = _layer(root, null, Rect2(f[0], f[1], f[2] - f[0], f[3] - f[1]), flip, sz[0])
	a.mouth = _layer(root, null, Rect2(m[0], m[1], m[2] - m[0], m[3] - m[1]), flip, sz[0])
	a.mouth.visible = false
	actors[side] = a
	_place(a, side, true)
	return a


func _layer(parent: Control, t: Texture2D, r: Rect2, flip: bool, w: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.flip_h = flip
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = Vector2(w - r.position.x - r.size.x if flip else r.position.x, r.position.y)
	tr.size = r.size
	parent.add_child(tr)
	return tr


func _place(a: Dictionary, side: String, entering: bool) -> void:
	var vp := get_viewport_rect().size
	var root: Control = a.root
	var k := _bust_k()
	root.scale = Vector2(k, k)
	var cx := vp.x * (0.2 if side == "l" else 0.8)
	var target := Vector2(cx - root.size.x * 0.5, vp.y - root.size.y + 30.0)
	if entering:
		root.position = target + Vector2(-260.0 if side == "l" else 260.0, 0)
		root.modulate.a = 0.0
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "position", target, 0.32)
		tw.tween_property(root, "modulate:a", 1.0, 0.25)
	else:
		root.position = target


func _set_expr(a: Dictionary, expr: String) -> void:
	if a.expr == expr:
		return
	a.expr = expr
	var id: String = a.id
	a.face.texture = _tex("%s%s/%s.png" % [DIR, id, expr])
	if a.face.texture == null:
		a.face.texture = _tex("%s%s/neutral.png" % [DIR, id])
	a.mouth.texture = _tex("%s%s/talk.png" % [DIR, id])


func _focus(side: String) -> void:
	speaker_side = side
	for s in actors:
		var a: Dictionary = actors[s]
		var on: bool = s == side
		var tw := create_tween().set_parallel(true)
		tw.tween_property(a.root, "self_modulate", Color.WHITE, 0.15)
		tw.tween_property(a.base, "modulate", Color.WHITE if on else Color(0.5, 0.5, 0.58), 0.2)
		tw.tween_property(a.face, "modulate", Color.WHITE if on else Color(0.5, 0.5, 0.58), 0.2)
		var k := _bust_k() * (1.0 if on else 0.96)
		tw.tween_property(a.root, "scale", Vector2(k, k), 0.2)
		if on:
			move_child(a.root, shade.get_index() + 2)
		a.mouth.visible = false


func _side_for(who: String) -> String:
	for s in actors:
		if actors[s].id == who:
			return s
	if not actors.has("l") and not actors.has("r"):
		var info: Dictionary = _index.get(who, {})
		return "l" if info.get("facing", "right") == "right" else "r"
	if not actors.has("l"):
		return "l"
	if not actors.has("r"):
		return "r"
	return "r" if speaker_side == "l" else "l"       # replace the one who is not speaking


# ------------------------------------------------------------------------------------------ flow
func _next() -> void:
	if queue.is_empty():
		line = {}
		var tw := create_tween().set_parallel(true)
		tw.tween_property(box, "modulate:a", 0.0, 0.25)
		tw.tween_property(plate, "modulate:a", 0.0, 0.25)
		tw.tween_property(shade, "modulate:a", 0.0, 0.25)
		for s in actors:
			tw.tween_property(actors[s].root, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(_finish_close)
		finished.emit()
		return
	line = queue.pop_front()
	var who: String = line.get("who", "")
	var expr: String = line.get("expr", "neutral")
	if expr == "":
		expr = "neutral"
	shown = 0.0
	hold = 0.0
	_set_visible(true)
	for c in [box, plate, shade]:
		c.modulate.a = 1.0
	var has_p := who != "" and _tex(DIR + who + "/base.png") != null
	if has_p:
		var side := _side_for(who)
		if actors.has(side) and actors[side].id != who:
			actors[side].root.queue_free()
			actors.erase(side)
		var a: Dictionary = actors[side] if actors.has(side) else _make_actor(who, side)
		_set_expr(a, expr)
		_focus(side)
	else:
		_focus("")
	if expr in ["angry", "shocked", "scared"]:
		shake = 0.35
	var info: Dictionary = _index.get(who, {})
	name_l.text = line.get("name", info.get("name", ""))
	title_l.text = info.get("title", "")
	plate.visible = name_l.text != ""
	text_l.text = ("[i]%s[/i]" % line.text) if not has_p else line.text
	text_l.visible_characters = 0
	_layout_plate()
	Audio.play("hover", Vector3.INF, -16.0)


func _finish_close() -> void:
	if not line.is_empty():
		return
	for s in actors.keys():
		actors[s].root.queue_free()
	actors.clear()
	_set_visible(false)


func _layout_plate() -> void:
	plate.reset_size()
	var bx := box.get_global_rect()
	var left := speaker_side != "r"
	var x := bx.position.x + 30.0 if left else bx.end.x - plate.size.x - 30.0
	plate.position = Vector2(x, bx.position.y - plate.size.y * 0.55)


func _process(delta: float) -> void:
	_t += delta
	if line.is_empty():
		return
	_layout_plate()
	var n: int = line.text.length()
	var a = actors.get(speaker_side)
	if shown < n:
		shown += delta * 48.0
		text_l.visible_characters = int(shown)
		arrow.modulate.a = 0.0
		mouth_t -= delta
		if mouth_t <= 0.0:
			mouth_t = randf_range(0.08, 0.13)
			var ch: String = line.text.substr(clampi(int(shown), 0, n - 1), 1)
			talking = not talking if not (ch in [",", ".", "!", "?"]) else false
			if a != null:
				a.mouth.visible = talking and a.mouth.texture != null
	else:
		text_l.visible_characters = -1
		arrow.modulate.a = 1.0
		arrow.position.y = sin(_t * 5.0) * 3.0
		if a != null:
			a.mouth.visible = false
		hold += delta
		if hold > 2.6 + n * 0.035:
			_next()
	if shake > 0.0 and a != null:
		shake = maxf(0.0, shake - delta)
		a.base.get_parent().position += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 4.0
		if shake == 0.0:
			_place(a, speaker_side, false)


func advance() -> void:
	if line.is_empty():
		return
	if shown < line.text.length():
		shown = line.text.length()
	else:
		_next()


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


func _unhandled_key_input(e: InputEvent) -> void:
	if line.is_empty():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER]:
		advance()
		get_viewport().set_input_as_handled()
