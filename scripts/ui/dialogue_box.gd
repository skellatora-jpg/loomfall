class_name DialogueBox
extends Control
## Story dialogue: painted anime portrait (expression per line) with a talking mouth that flaps while
## the line types out, speaker name plate, typewriter text. Lines queue; click / Space / Enter skips.
## Lines: {who: portrait id or "", expr: "neutral".., text: String, name: optional override}

signal finished

const DIR := "res://assets/portraits/"
const MOUTH_BOX := Rect2(156, 216, 72, 55)   # in the 384 px portrait (from index.json)
const SRC := 384.0
const PSIZE := 148.0
const NAMES := {
	"seraphine": ["Seraphine Valcrest", "Dawnblade Paladin"], "oren": ["Archmagister Oren Hale", "Solar Astronomer"],
	"tamsin": ["Tamsin Rook", "Spellblade Vanguard"], "ilyrael": ["Ilyrael Thornsong", "Wind-Weaver"],
	"neve": ["Neve of the Mists", "Illusionist"], "barkhollow": ["Old Barkhollow", "Elder Treant"],
	"vharok": ["Vharok the Unbound", "Obsidian Warlord"], "sallow": ["Mother Sallow", "Soul-Midwife"],
	"kezrith": ["Kezrith", "Rift-Herald"], "grizzleguts": ["Grizzleguts Pox", "Hex-Bomb Chemist"],
	"morra": ["Queen Morra Toadcrown", "Beast Queen"], "skint": ["Skint", "Scavenger-Scout"],
	"brunhild": ["Thane Brunhild Ashanvil", "Geomancer-Thane"], "dorrik": ["Dorrik Saltbeard", "Rune-Shield Captain"],
	"grandfather_stone": ["Grandfather Stone", "Bound Ancestor"],
}

var queue: Array = []
var line: Dictionary = {}
var shown := 0.0
var hold := 0.0
var mouth_t := 0.0
var mouth_frame := 0
var shake := 0.0
var panel: PanelContainer
var portrait: TextureRect
var mouth: TextureRect
var pframe: Control
var name_l: Label
var title_l: Label
var text_l: RichTextLabel
var hint_l: Label
var _tex_cache := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	panel.theme_type_variation = "DarkPanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -470
	panel.offset_right = 470
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -(PSIZE + 22) - 16
	panel.offset_bottom = -16
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_input)
	add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	panel.add_child(hb)
	pframe = Control.new()
	pframe.custom_minimum_size = Vector2(PSIZE, PSIZE)
	pframe.clip_contents = true
	hb.add_child(pframe)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.size = Vector2(PSIZE, PSIZE)
	pframe.add_child(portrait)
	mouth = TextureRect.new()
	mouth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouth.stretch_mode = TextureRect.STRETCH_SCALE
	var k := PSIZE / SRC
	mouth.position = MOUTH_BOX.position * k
	mouth.size = MOUTH_BOX.size * k
	portrait.add_child(mouth)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	hb.add_child(v)
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 12)
	v.add_child(nh)
	name_l = Label.new()
	name_l.theme_type_variation = "Header"
	nh.add_child(name_l)
	title_l = Label.new()
	title_l.theme_type_variation = "Small"
	title_l.size_flags_vertical = Control.SIZE_SHRINK_END
	title_l.modulate = Color(0.75, 0.8, 0.95)
	nh.add_child(title_l)
	text_l = RichTextLabel.new()
	text_l.bbcode_enabled = true
	text_l.fit_content = true
	text_l.scroll_active = false
	text_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_l.add_theme_font_size_override("normal_font_size", 19)
	text_l.add_theme_font_size_override("italics_font_size", 19)
	text_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_l.custom_minimum_size = Vector2(700, 96)
	v.add_child(text_l)
	hint_l = Label.new()
	hint_l.theme_type_variation = "Small"
	hint_l.text = "Click / Space to continue"
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_l.modulate.a = 0.6
	v.add_child(hint_l)
	panel.visible = false


func say(lines: Array) -> void:
	queue.append_array(lines)
	if line.is_empty():
		_next()


func busy() -> bool:
	return not line.is_empty()


func clear() -> void:
	queue.clear()
	line = {}
	panel.visible = false


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


func _next() -> void:
	if queue.is_empty():
		line = {}
		var tw := create_tween()
		tw.tween_property(panel, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func(): panel.visible = false)
		finished.emit()
		return
	var prev_who: String = line.get("who", "")
	line = queue.pop_front()
	var who: String = line.get("who", "")
	var expr: String = line.get("expr", "neutral")
	shown = 0.0
	hold = 0.0
	panel.visible = true
	panel.modulate.a = 1.0
	var has_p := who != "" and _tex(DIR + who + "/neutral.png") != null
	pframe.visible = has_p
	if has_p:
		portrait.texture = _tex("%s%s/%s.png" % [DIR, who, expr])
		mouth.visible = false
		if who != prev_who:
			pframe.modulate.a = 0.0
			create_tween().tween_property(pframe, "modulate:a", 1.0, 0.2)
	if expr in ["angry", "shocked", "scared"]:
		shake = 0.35
	var nm: Array = NAMES.get(who, [line.get("name", ""), ""])
	name_l.text = line.get("name", nm[0])
	title_l.text = nm[1]
	text_l.text = ("[i]%s[/i]" % line.text) if not has_p else line.text
	text_l.visible_characters = 0
	Audio.play("hover", Vector3.INF, -16.0)


func _process(delta: float) -> void:
	if line.is_empty():
		return
	var n: int = line.text.length()
	if shown < n:
		shown += delta * 52.0
		text_l.visible_characters = int(shown)
		# mouth: alternate open frames, closed on punctuation pauses
		mouth_t -= delta
		if mouth_t <= 0.0:
			mouth_t = randf_range(0.07, 0.12)
			var ch: String = line.text.substr(clampi(int(shown), 0, n - 1), 1)
			mouth_frame = 0 if ch in [",", ".", "!", "?", " "] and randf() < 0.5 else (1 + (mouth_frame % 2))
			_set_mouth()
	else:
		text_l.visible_characters = -1
		if mouth_frame != 0:
			mouth_frame = 0
			_set_mouth()
		hold += delta
		if hold > 2.4 + n * 0.035:
			_next()
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		portrait.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 10.0
	else:
		portrait.position = Vector2.ZERO


func _set_mouth() -> void:
	var who: String = line.get("who", "")
	if mouth_frame == 0 or who == "":
		mouth.visible = false
		return
	var t := _tex("%s%s/%s_m%d.png" % [DIR, who, line.get("expr", "neutral"), mouth_frame])
	mouth.texture = t
	mouth.visible = t != null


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
