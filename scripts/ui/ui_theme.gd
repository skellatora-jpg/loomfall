class_name UITheme
## Builds the game-wide Theme from the generated ornate skin (gold filigree, carved slate, ley-gems).

const CREAM := Color(0.97, 0.93, 0.82)
const GOLD := Color(1.0, 0.84, 0.45)
const CYAN := Color(0.55, 0.95, 1.0)
const DIM := Color(0.72, 0.74, 0.82)
const INK := Color(0.05, 0.04, 0.08)

static var theme: Theme
static var font_body: Font
static var font_bold: Font
static var font_head: Font
static var font_title: Font


static func tex_box(path: String, margin: int, content := -1) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(path)
	s.texture_margin_left = margin
	s.texture_margin_right = margin
	s.texture_margin_top = margin
	s.texture_margin_bottom = margin
	var c := content if content >= 0 else margin * 0.6
	s.content_margin_left = c
	s.content_margin_right = c
	s.content_margin_top = c * 0.7
	s.content_margin_bottom = c * 0.7
	return s


static func build() -> Theme:
	if theme:
		return theme
	font_body = load("res://assets/fonts/Philosopher-Regular.ttf")
	font_bold = load("res://assets/fonts/Philosopher-Bold.ttf")
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Cinzel.ttf")
	fv.variation_opentype = {"wght": 700}
	font_head = fv
	font_title = load("res://assets/fonts/CinzelDecorative-Bold.ttf")
	var t := Theme.new()
	t.default_font = font_body
	t.default_font_size = 17
	# panels
	t.set_stylebox("panel", "PanelContainer", tex_box("res://assets/ui/panel.png", 40, 26))
	t.set_stylebox("panel", "Panel", tex_box("res://assets/ui/panel.png", 40, 26))
	t.set_type_variation("DarkPanel", "PanelContainer")
	t.set_stylebox("panel", "DarkPanel", tex_box("res://assets/ui/panel_dark.png", 40, 22))
	t.set_type_variation("RosePanel", "PanelContainer")
	t.set_stylebox("panel", "RosePanel", tex_box("res://assets/ui/panel_rose.png", 40, 26))
	t.set_type_variation("Parchment", "PanelContainer")
	t.set_stylebox("panel", "Parchment", tex_box("res://assets/ui/parchment.png", 40, 20))
	# buttons
	for st in ["normal", "hover", "pressed", "disabled"]:
		var b := tex_box("res://assets/ui/button_%s.png" % st, 16, 18)
		b.content_margin_top = 8
		b.content_margin_bottom = 8
		t.set_stylebox(st, "Button", b)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("hover_pressed", "Button", tex_box("res://assets/ui/button_pressed.png", 16, 18))
	t.set_font("font", "Button", font_head)
	t.set_font_size("font_size", "Button", 17)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.55, 0.6))
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 4)
	t.set_type_variation("BigButton", "Button")
	t.set_font_size("font_size", "BigButton", 22)
	# option buttons & popups
	for st in ["normal", "hover", "pressed", "disabled"]:
		var b := tex_box("res://assets/ui/button_%s.png" % st, 16, 18)
		b.content_margin_top = 6
		b.content_margin_bottom = 6
		b.content_margin_right = 34
		t.set_stylebox(st, "OptionButton", b)
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_font("font", "OptionButton", font_bold)
	t.set_color("font_color", "OptionButton", CREAM)
	t.set_color("font_hover_color", "OptionButton", Color(1, 1, 1))
	var pop := tex_box("res://assets/ui/panel_dark.png", 40, 14)
	t.set_stylebox("panel", "PopupMenu", pop)
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(0.3, 0.55, 0.8, 0.45)
	hov.border_color = GOLD
	hov.border_width_bottom = 1
	hov.border_width_top = 1
	hov.corner_radius_top_left = 3
	hov.corner_radius_bottom_right = 3
	t.set_stylebox("hover", "PopupMenu", hov)
	t.set_font("font", "PopupMenu", font_bold)
	t.set_color("font_color", "PopupMenu", CREAM)
	t.set_color("font_hover_color", "PopupMenu", Color(1, 1, 1))
	t.set_color("font_disabled_color", "PopupMenu", Color(0.5, 0.5, 0.55))
	t.set_font_size("font_size", "PopupMenu", 17)
	# labels
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 4)
	t.set_type_variation("Header", "Label")
	t.set_font("font", "Header", font_head)
	t.set_font_size("font_size", "Header", 24)
	t.set_color("font_color", "Header", GOLD)
	t.set_constant("outline_size", "Header", 6)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", font_title)
	t.set_font_size("font_size", "Title", 96)
	t.set_color("font_color", "Title", GOLD)
	t.set_constant("outline_size", "Title", 14)
	t.set_color("font_outline_color", "Title", Color(0.12, 0.06, 0.1))
	t.set_type_variation("Small", "Label")
	t.set_font_size("font_size", "Small", 14)
	t.set_color("font_color", "Small", DIM)
	t.set_type_variation("Value", "Label")
	t.set_font("font", "Value", font_bold)
	t.set_font_size("font_size", "Value", 19)
	# rich text (tooltips)
	t.set_font("normal_font", "RichTextLabel", font_body)
	t.set_font("bold_font", "RichTextLabel", font_head)
	t.set_font_size("normal_font_size", "RichTextLabel", 16)
	t.set_font_size("bold_font_size", "RichTextLabel", 18)
	t.set_color("default_color", "RichTextLabel", CREAM)
	t.set_color("font_outline_color", "RichTextLabel", INK)
	t.set_constant("outline_size", "RichTextLabel", 3)
	# spinbox / line edit
	var le := tex_box("res://assets/ui/slot_normal.png", 10, 8)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", tex_box("res://assets/ui/slot_hover.png", 10, 8))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_font("font", "LineEdit", font_bold)
	# check box
	t.set_color("font_color", "CheckBox", CREAM)
	t.set_font("font", "CheckBox", font_bold)
	t.set_stylebox("normal", "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("pressed", "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("focus", "CheckBox", StyleBoxEmpty.new())
	# progress bar
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.9)
	bg.border_color = Color(0.75, 0.6, 0.3)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.3, 0.85, 0.45)
	fg.set_corner_radius_all(5)
	t.set_stylebox("background", "ProgressBar", bg)
	t.set_stylebox("fill", "ProgressBar", fg)
	t.set_font("font", "ProgressBar", font_bold)
	t.set_font_size("font_size", "ProgressBar", 13)
	t.set_color("font_color", "ProgressBar", Color.WHITE)
	t.set_color("font_outline_color", "ProgressBar", INK)
	t.set_constant("outline_size", "ProgressBar", 3)
	# tooltip
	t.set_stylebox("panel", "TooltipPanel", tex_box("res://assets/ui/parchment.png", 40, 14))
	t.set_color("font_color", "TooltipLabel", Color(0.15, 0.1, 0.08))
	# scrollbars
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color(0.85, 0.68, 0.32)
	gr.set_corner_radius_all(4)
	t.set_stylebox("grabber", "VScrollBar", gr)
	t.set_stylebox("grabber_highlight", "VScrollBar", gr)
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(0.05, 0.05, 0.1, 0.6)
	sc.set_corner_radius_all(4)
	t.set_stylebox("scroll", "VScrollBar", sc)
	theme = t
	return t


static func fill_style(c: Color) -> StyleBoxFlat:
	var fg := StyleBoxFlat.new()
	fg.bg_color = c
	fg.set_corner_radius_all(5)
	return fg


static func bar(c: Color, h := 16) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, h)
	b.show_percentage = false
	b.add_theme_stylebox_override("fill", fill_style(c))
	return b
