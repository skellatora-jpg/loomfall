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
	if "--campaigntest" in OS.get_cmdline_user_args():
		_campaign_test()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot(a.substr(7))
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
	var mode := "1v1"
	var biome := "sanctuary"
	var pf := "sun"
	var af := "abyss"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--biome="):
			biome = a.substr(8)
		elif a.begins_with("--pf="):
			pf = a.substr(5)
		elif a.begins_with("--af="):
			af = a.substr(5)
	game.start({"seed": 4242, "biome": biome, "density": "normal", "player_faction": pf, "ai_faction": af, "difficulty": "warlord", "start_res": "high", "mode": mode})
	# give the player an AI too so both sides play
	var ai := AIPlayer.new()
	ai.setup(game, Defs.TEAM_PLAYER, pf, "warlord")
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


## Headless: start every campaign mission (or --only=id), run it for a while with an AI playing
## the player side, and report objective state. Catches script errors in mission data.
func _campaign_test() -> void:
	fade.color.a = 0.0
	loading.visible = false
	var only := ""
	var secs := 90.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
	Engine.time_scale = 4.0
	for m in Missions.all():
		if only != "" and m.id != only:
			continue
		game = Game.new()
		add_child(game)
		game.start(Campaign.build_config(m.id))
		if not m.get("no_base", []).has(Defs.TEAM_PLAYER):
			var ai := AIPlayer.new()
			ai.setup(game, Defs.TEAM_PLAYER, m.slots[0][1], "warlord")
			game.ais.append(ai)
		while game.time < secs and not game.game_over:
			await get_tree().process_frame
			if game.director and game.director.dialogue.busy():
				game.director.dialogue.advance()
		var st := []
		for o in game.director.objectives:
			st.append("%s:%s%s" % [o.id, "done" if o.done else ("FAIL" if o.failed else "open"), (" " + o.prog) if o.prog != "" else ""])
		print("[campaign] %s %-34s t=%.0f units=%d over=%s %s" % [m.id, m.title, game.time, game.units.size(), str(game.game_over), ", ".join(st)])
		game.queue_free()
		game = null
		await get_tree().process_frame
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("[campaign] done")
	get_tree().quit()


# ------------------------------------------------------------------ campaign flow
func mission_finished(mission_id: String, win: bool, advance: bool) -> void:
	if win:
		Campaign.mark_complete(mission_id)
	if advance and not win:
		start_mission(mission_id)
		return
	if advance and win and Campaign.next_of(mission_id) != "" and not Missions.get_mission(mission_id).get("secret", false):
		start_mission(Campaign.next_of(mission_id))
		return
	goto_campaign()


func start_mission(mission_id: String) -> void:
	var cfg := Campaign.build_config(mission_id)
	await start_skirmish(cfg)


func goto_campaign() -> void:
	await goto_menu()
	if menu:
		menu.open_campaign()


# ------------------------------------------------------------------ screenshot hook (dev)
## Dev review: line up one of every unit (or every building) of faction `pf` on open ground.
func _shot_lineup(pf: String, blds: bool) -> void:
	var hq := game.hq_of(Defs.TEAM_PLAYER)
	var c := hq.p2() + (Vector2(96, 96) - hq.p2()).normalized() * 26.0 if hq else Vector2(96, 96)
	var i := 0
	if blds:
		for id in Defs.BUILDINGS:
			if Defs.BUILDINGS[id].get("faction", "") != pf:
				continue
			var p := c + Vector2((i % 3) * 13.0 - 13.0, int(i / 3) * 13.0 - 6.0)
			game.place_building(id, Defs.TEAM_PLAYER, p, true)
			i += 1
		game.rts.dist = 58.0
	else:
		var ids: Array = []
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--units="):     # explicit list; alternates player / enemy team colours
				ids = Array(a.substr(8).split(","))
		var explicit := not ids.is_empty()
		if not explicit:
			for id in Defs.UNITS:
				if Defs.UNITS[id].get("faction", "") == pf:
					ids.append(id)
		var centroid := Vector2.ZERO
		for id in ids:
			var p := c + Vector2((i % 4) * 3.2 - 4.8, int(i / 4) * 3.4 - 3.4)
			var t := Defs.TEAM_PLAYER if not explicit or i % 2 == 0 else Defs.TEAM_AI
			var u := game.spawn_unit(id, t, game.nav.nearest_free(p, 6))
			u.issue({"type": "hold"})
			u.rotation.y = game.rts.yaw + PI
			centroid += u.p2() / ids.size()
			i += 1
		game.rts.dist = 13.0 if explicit else 20.0
		if explicit:
			c = centroid
	game.rts.focus = Vector3(c.x, game.ground_height(c) + 1.5, c.y)
	game.fog.reveal_all()



## --shot=<out.png> [--biome=x] [--pf=x] [--af=x] [--possess] [--cam=x,z,zoom]: start a skirmish, wait, save a frame.
func _shot(out: String) -> void:
	var biome := "sanctuary"
	var pf := "sun"
	var af := "abyss"
	var possess := false
	var wait := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--biome="):
			biome = a.substr(8)
		elif a.begins_with("--pf="):
			pf = a.substr(5)
		elif a.begins_with("--af="):
			af = a.substr(5)
		elif a == "--possess":
			possess = true
		elif a.begins_with("--wait="):
			wait = float(a.substr(7))
	var lineup := OS.get_cmdline_user_args().has("--lineup")
	var blds := OS.get_cmdline_user_args().has("--buildings")
	var mission := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			mission = a.substr(10)
	if mission != "":
		await start_skirmish(Campaign.build_config(mission))
	else:
		await start_skirmish({"seed": 777, "biome": biome, "density": "normal", "player_faction": pf, "ai_faction": af, "difficulty": "knight"})
	await get_tree().create_timer(1.0).timeout
	if possess:
		game.rts.possess_random()
	if lineup or blds:
		_shot_lineup(pf, blds)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cam="):
			var v := a.substr(6).split(",")
			game.rts.focus = Vector3(float(v[0]), 0.0, float(v[1]))
			game.rts.dist = float(v[2])
			game.fog.reveal_all()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--line=") and game.director and game.director.dialogue:
			for i in int(a.substr(7)):       # skip ahead N dialogue lines (portrait review)
				game.director.dialogue.advance()
				game.director.dialogue.advance()
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
