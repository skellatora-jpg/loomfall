class_name CommandSlot
extends Control
## One ornate command-card button: baked model icon or vector glyph, hotkey rune, cooldown sweep.

var cmd: Dictionary = {}
var hud
var hovered := false
var tex_normal: Texture2D = preload("res://assets/ui/slot_normal.png")
var tex_hover: Texture2D = preload("res://assets/ui/slot_hover.png")
var tex_active: Texture2D = preload("res://assets/ui/slot_active.png")


func _ready() -> void:
	custom_minimum_size = Vector2(68, 68)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func():
		hovered = true
		if not cmd.is_empty():
			Audio.play("hover", Vector3.INF, -14.0)
			hud.show_tooltip(cmd.tooltip, self))
	mouse_exited.connect(func():
		hovered = false
		hud.hide_tooltip())


func set_cmd(c: Dictionary) -> void:
	cmd = c
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if cmd.is_empty():
			return
		if cmd.enabled:
			Audio.play("click", Vector3.INF, -6.0)
			cmd.action.call()
		else:
			Audio.play("error", Vector3.INF, -10.0)
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_texture_rect(tex_hover if hovered and not cmd.is_empty() else tex_normal, r, false)
	if cmd.is_empty():
		return
	var inner := r.grow(-7)
	var dim := Color(1, 1, 1) if cmd.enabled else Color(0.45, 0.45, 0.5)
	var icon_key: String = cmd.get("icon", "")
	if icon_key != "" and IconBaker.icons.has(icon_key):
		draw_texture_rect(IconBaker.icons[icon_key], inner, false, dim)
	elif icon_key != "":
		hud.request_icon(icon_key)
		var f := UITheme.font_head
		draw_string(f, inner.position + Vector2(4, inner.size.y * 0.6), cmd.label.substr(0, 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.85, 0.45) * dim)
	else:
		Glyphs.draw(self, cmd.glyph, inner.grow(-6), Color(0.85, 0.88, 0.95) * dim)
	if cmd.get("cd", 0.0) > 0.0:
		var h: float = inner.size.y * cmd.cd
		draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - h), Vector2(inner.size.x, h)), Color(0, 0, 0, 0.6))
	if cmd.get("locked", false):
		draw_rect(inner, Color(0, 0, 0, 0.55))
	# hotkey rune
	var hk: String = cmd.get("hotkey", "")
	if hk != "":
		var box := Rect2(Vector2(size.x - 22, 3), Vector2(19, 19))
		draw_rect(box, Color(0.05, 0.05, 0.1, 0.85))
		draw_rect(box, Color(0.85, 0.68, 0.32), false, 1.5)
		draw_string(UITheme.font_bold, box.position + Vector2(4, 15), hk, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.9, 0.6))
	if hovered and cmd.enabled:
		draw_rect(inner, Color(0.5, 0.95, 1.0, 0.12))
