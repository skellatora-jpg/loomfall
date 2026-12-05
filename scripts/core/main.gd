class_name Main
extends Node
## Scene flow: main menu (with live AI-vs-AI showcase battle behind it) <-> skirmish match.

static var I: Main

var game: Game
var menu: Menu
var fade: ColorRect
var fade_layer: CanvasLayer
var loading: Control


func _ready() -> void:
	I = self
	get_tree().root.theme = UITheme.build()
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 50
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color(0.02, 0.02, 0.05, 1.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)
	loading = _make_loading()
	fade_layer.add_child(loading)
	Input.set_custom_mouse_cursor(load("res://assets/ui/cursor.png"), Input.CURSOR_ARROW, Vector2(2, 2))
	# automated smoke test hook: --autotest
	if "--autotest" in OS.get_cmdline_user_args():
		_autotest()
		return
	var hash := ""
	if OS.has_feature("web"):
		hash = str(JavaScriptBridge.eval("window.location.hash", true))
	if hash.begins_with("#skirmish") or hash.begins_with("#possess"):
		var biome := "sanctuary"
		for b in Defs.BIOMES:
			if hash.contains(b):
				biome = b
		await start_skirmish({"seed": 777, "biome": biome, "density": "normal", "player_faction": "sun", "ai_faction": "abyss", "difficulty": "knight"})
		if hash.begins_with("#possess"):
			await get_tree().create_timer(3.0).timeout
			game.rts.possess_random()
		return
	goto_menu()


func _make_loading() -> Control:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	var t := Label.new()
	t.theme_type_variation = "Title"
	t.add_theme_font_size_override("font_size", 64)
	t.text = "LOOMFALL"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := Label.new()
	l.theme_type_variation = "Header"
	l.text = "Mustering the banners..."
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return c


func _fade_to(a: float, dur := 0.5) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, dur)
	await tw.finished


func _clear() -> void:
	if game:
		game.queue_free()
		game = null
	if menu:
		menu.queue_free()
		menu = null
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func goto_menu() -> void:
	loading.visible = true
	await _fade_to(1.0, 0.3)
	_clear()
	await get_tree().process_frame
	await get_tree().process_frame
	game = Game.new()
	add_child(game)
	game.start({"showcase": true, "seed": randi() % 9999, "biome": ["sanctuary", "sanctuary", "tundra", "volcanic"][randi() % 4], "density": "normal", "player_faction": "sun", "ai_faction": "abyss"})
	menu = Menu.new()
	add_child(menu)
	loading.visible = false
	_fade_to(0.0, 1.2)


func start_skirmish(cfg: Dictionary) -> void:
	loading.visible = true
	await _fade_to(1.0, 0.4)
	_clear()
	await get_tree().process_frame
	await get_tree().process_frame
	game = Game.new()
	add_child(game)
	game.start(cfg)
	loading.visible = false
	_fade_to(0.0, 1.0)


# ------------------------------------------------------------------ headless smoke test
func _autotest() -> void:
	print("[autotest] starting skirmish")
	fade.color.a = 0.0
	loading.visible = false
	game = Game.new()
	add_child(game)
	game.start({"seed": 4242, "biome": "sanctuary", "density": "normal", "player_faction": "sun", "ai_faction": "abyss", "difficulty": "warlord", "start_res": "high"})
	# give the player an AI too so both sides play
	var ai := AIPlayer.new()
	ai.setup(game, Defs.TEAM_PLAYER, "sun", "warlord")
	game.ais.append(ai)
	print("[autotest] units=%d buildings=%d resources=%d" % [game.units.size(), game.buildings.size(), game.resources.size()])
	var t0 := Time.get_ticks_msec()
	var frames := 0
	Engine.time_scale = 4.0
	while game.time < 420.0 and not game.game_over:
		await get_tree().process_frame
		frames += 1
		if frames == 60:
			game.rts.possess_random()
			print("[autotest] possessed: ", game.possession.unit.display_name() if game.possession.unit else "none")
		if frames == 90 and game.possession.active:
			game.possession._attack()
		if frames == 140:
			game.possession.release()
		if frames % 600 == 0:
			print("[autotest] t=%.0f units=%d buildings=%d p_res=%s ai=%s" % [game.time, game.units.size(), game.buildings.size(), str(game.teams[1].res), game.ais[0].state_name])
	Engine.time_scale = 1.0
	print("[autotest] done t=%.1f frames=%d real=%.1fs units=%d buildings=%d over=%s" % [game.time, frames, (Time.get_ticks_msec() - t0) / 1000.0, game.units.size(), game.buildings.size(), str(game.game_over)])
	get_tree().quit()
