class_name ShopPanel
extends PanelContainer
## Merchant shop: appears while the player's hero stands beside a Wandering Merchant.
## Lists every item with a price; click to buy for the hero.

var game: Game
var list: VBoxContainer
var title: Label
var hero: Unit
var _buttons := {}
var _t := 0.0


func setup(g: Game) -> void:
	game = g
	theme_type_variation = "DarkPanel"
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -360
	offset_right = -14
	offset_top = -210
	custom_minimum_size = Vector2(346, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	title = Label.new()
	title.theme_type_variation = "Header"
	title.text = "Wandering Merchant"
	v.add_child(title)
	var sub := Label.new()
	sub.theme_type_variation = "Small"
	sub.text = "\"Relics for heroes, coin for me.\""
	sub.modulate.a = 0.75
	v.add_child(sub)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	v.add_child(list)
	for id in Defs.ITEMS:
		var it: Dictionary = Defs.ITEMS[id]
		if not it.has("cost"):
			continue
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(330, 36)
		b.tooltip_text = it.desc
		b.text = "%s   %s" % [it.name, _price(it.cost)]
		b.pressed.connect(_buy.bind(id))
		list.add_child(b)
		_buttons[id] = b
	visible = false


func _price(c: Dictionary) -> String:
	var parts := []
	var names := {"g": "gold", "t": "timber", "s": "stone", "a": "aether"}
	for k in ["g", "t", "s", "a"]:
		if c.has(k):
			parts.append("%d %s" % [int(c[k]), names[k]])
	return " · ".join(parts)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	hero = null
	var h = game.teams[Defs.TEAM_PLAYER].get("hero")
	if h and is_instance_valid(h) and h.alive and game.merchant_near(h) != null:
		hero = h
	visible = hero != null
	if not visible:
		return
	var full := hero.inventory.size() >= 6
	for id in _buttons:
		var b: Button = _buttons[id]
		b.disabled = full or not game.can_afford(Defs.TEAM_PLAYER, Defs.ITEMS[id].cost)
	title.text = "Wandering Merchant" + ("  (pack full)" if full else "")


func _buy(id: String) -> void:
	if hero and game.buy_item(hero, id):
		game.notify("%s bought %s." % [hero.display_name(), Defs.ITEMS[id].name], Color(1.0, 0.85, 0.4))
		_t = 0.0
	else:
		Audio.play("error")
