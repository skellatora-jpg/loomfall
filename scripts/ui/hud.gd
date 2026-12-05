class_name Hud
extends CanvasLayer
## In-match HUD in the Loomfall skin: resource bar, minimap/selection/command-card console,
## tooltips, notifications, world health bars, possession HUD, pause & end screens.

var game: Game
var root: Control
var overlay: Control
var top_bar: PanelContainer
var res_labels := {}
var clock_label: Label
var ai_label: Label
var minimap: Minimap
var info_panel: PanelContainer
var info_box: HBoxContainer
var card_panel: PanelContainer
var slots: Array = []
var tooltip: PanelContainer
var tooltip_text: RichTextLabel
var notes: VBoxContainer
var console: Control
var poss_root: Control
var poss_slots: Array = []
var poss_name: Label
var poss_hp: ProgressBar
var poss_mana: ProgressBar
var pause_panel: Control
var end_panel: Control
var paused := false
var edge_pan_enabled := true
var cursor_mode := ""
var baker: IconBaker
var portrait_vp: SubViewport
var portrait_holder: Node3D
var portrait_cam: Camera3D
var portrait_rig: Node3D
var portrait_key := ""
var info_name: Label
var info_sub: Label
var info_hp: ProgressBar
var info_mp: ProgressBar
var info_stats: Label
var info_extra: Control
var _sel_dirty := true
var _card_t := 0.0
var _ui_rects: Array = []


func setup(g: Game) -> void:
	game = g
	layer = 5
	baker = IconBaker.new()
	add_child(baker)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build()
	add_child(root)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	root.add_child(overlay)
	_build_top()
	_build_console()
	_build_tooltip()
	_build_notes()
	_build_possession()
	_build_pause()
	set_cursor_mode("")
	for id in Defs.UNITS.keys():
		request_icon("u:" + id)
	for id in Defs.BUILDINGS.keys():
		request_icon("b:" + id)


func request_icon(key: String) -> void:
	baker.request(key)


# ---------------------------------------------------------------------- construction
func _build_top() -> void:
	top_bar = PanelContainer.new()
	top_bar.theme_type_variation = "DarkPanel"
	top_bar.anchor_left = 0.5
	top_bar.anchor_right = 0.5
	top_bar.offset_left = -430
	top_bar.offset_right = 430
	top_bar.offset_top = -6
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(top_bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 22)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(hb)
	for k in [["g", "gold"], ["t", "timber"], ["s", "stone"], ["a", "aether"], ["sup", "supply"]]:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		var ic := Control.new()
		ic.custom_minimum_size = Vector2(26, 26)
		var glyph: String = k[1]
		ic.draw.connect(func(): Glyphs.draw(ic, glyph, Rect2(Vector2.ZERO, ic.size), Color.WHITE))
		box.add_child(ic)
		var l := Label.new()
		l.theme_type_variation = "Value"
		l.custom_minimum_size = Vector2(70, 0)
		box.add_child(l)
		box.tooltip_text = {"g": "Gold — mined from ley-gold veins", "t": "Timber — felled from trees", "s": "Stone — quarried", "a": "Aether — siphoned from Ley-Crystals by Obelisks", "sup": "Supply used / cap"}[k[0]]
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		hb.add_child(box)
		res_labels[k[0]] = l
	clock_label = Label.new()
	clock_label.theme_type_variation = "Header"
	clock_label.add_theme_font_size_override("font_size", 20)
	hb.add_child(clock_label)
	# left: possess random + menu
	var left := HBoxContainer.new()
	left.position = Vector2(12, 8)
	left.add_theme_constant_override("separation", 8)
	root.add_child(left)
	var pr := Button.new()
	pr.text = "Possess Random Soldier  [P]"
	pr.pressed.connect(func(): game.rts.possess_random())
	pr.tooltip_text = "Jump straight into the boots of a frontline soldier."
	left.add_child(pr)
	var right := HBoxContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -330
	right.offset_top = 8
	right.add_theme_constant_override("separation", 8)
	root.add_child(right)
	var hero_b := Button.new()
	hero_b.text = "Hero [F1]"
	hero_b.pressed.connect(func(): game.rts.select_hero())
	right.add_child(hero_b)
	var menu_b := Button.new()
	menu_b.text = "Menu [Esc]"
	menu_b.pressed.connect(toggle_pause)
	right.add_child(menu_b)
	ai_label = Label.new()
	ai_label.theme_type_variation = "Small"
	ai_label.position = Vector2(16, 58)
	root.add_child(ai_label)


func _build_console() -> void:
	console = Control.new()
	console.anchor_top = 1.0
	console.anchor_bottom = 1.0
	console.anchor_right = 1.0
	console.offset_top = -258
	console.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(console)
	# minimap
	var mp := PanelContainer.new()
	mp.position = Vector2(4, 0)
	mp.size = Vector2(262, 258)
	mp.mouse_filter = Control.MOUSE_FILTER_STOP
	console.add_child(mp)
	var shop := ShopPanel.new()
	root.add_child(shop)
	shop.setup(game)
	minimap = Minimap.new()
	mp.add_child(minimap)
	minimap.setup(game)
	# command card
	card_panel = PanelContainer.new()
	card_panel.anchor_left = 1.0
	card_panel.anchor_right = 1.0
	card_panel.offset_left = -330
	card_panel.offset_right = -4
	card_panel.offset_bottom = 258
	card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	console.add_child(card_panel)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	card_panel.add_child(grid)
	for i in 12:
		var s := CommandSlot.new()
		s.hud = self
		grid.add_child(s)
		slots.append(s)
	# info panel
	info_panel = PanelContainer.new()
	info_panel.anchor_left = 0.5
	info_panel.anchor_right = 0.5
	info_panel.offset_left = -360
	info_panel.offset_right = 330
	info_panel.offset_top = 22
	info_panel.offset_bottom = 258
	info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	console.add_child(info_panel)
	info_box = HBoxContainer.new()
	info_box.add_theme_constant_override("separation", 14)
	info_panel.add_child(info_box)
	# portrait
	var pf := Control.new()
	pf.custom_minimum_size = Vector2(150, 150)
	info_box.add_child(pf)
	portrait_vp = SubViewport.new()
	portrait_vp.size = Vector2i(256, 256)
	portrait_vp.own_world_3d = true
	portrait_vp.transparent_bg = false
	pf.add_child(portrait_vp)
	var penv := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.14, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.9)
	e.ambient_light_energy = 0.6
	penv.environment = e
	portrait_vp.add_child(penv)
	var pl := DirectionalLight3D.new()
	pl.rotation_degrees = Vector3(-35, -40, 0)
	pl.light_energy = 1.5
	portrait_vp.add_child(pl)
	portrait_cam = Camera3D.new()
	portrait_cam.fov = 28
	portrait_vp.add_child(portrait_cam)
	portrait_holder = Node3D.new()
	portrait_vp.add_child(portrait_holder)
	var ptex := TextureRect.new()
	ptex.texture = portrait_vp.get_texture()
	ptex.position = Vector2(14, 14)
	ptex.size = Vector2(122, 122)
	ptex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ptex.stretch_mode = TextureRect.STRETCH_SCALE
	var circ := ShaderMaterial.new()
	var cs := Shader.new()
	cs.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float d = distance(UV, vec2(0.5)); COLOR = vec4(c.rgb, c.a * smoothstep(0.5, 0.47, d)); }"
	circ.shader = cs
	ptex.material = circ
	pf.add_child(ptex)
	var frame := TextureRect.new()
	frame.texture = load("res://assets/ui/portrait_frame.png")
	frame.size = Vector2(150, 150)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pf.add_child(frame)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	info_box.add_child(col)
	info_name = Label.new()
	info_name.theme_type_variation = "Header"
	col.add_child(info_name)
	info_sub = Label.new()
	info_sub.theme_type_variation = "Small"
	col.add_child(info_sub)
	info_hp = UITheme.bar(Color(0.3, 0.85, 0.4), 18)
	info_hp.show_percentage = false
	col.add_child(info_hp)
	info_mp = UITheme.bar(Color(0.3, 0.6, 1.0), 12)
	col.add_child(info_mp)
	info_stats = Label.new()
	info_stats.theme_type_variation = "Small"
	info_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info_stats)
	info_extra = Control.new()
	info_extra.custom_minimum_size = Vector2(0, 76)
	info_extra.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_extra.mouse_filter = Control.MOUSE_FILTER_STOP
	info_extra.draw.connect(_draw_extra)
	info_extra.gui_input.connect(_extra_input)
	col.add_child(info_extra)


func _build_tooltip() -> void:
	tooltip = PanelContainer.new()
	tooltip.theme_type_variation = "DarkPanel"
	tooltip.visible = false
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.custom_minimum_size = Vector2(340, 0)
	root.add_child(tooltip)
	tooltip_text = RichTextLabel.new()
	tooltip_text.bbcode_enabled = true
	tooltip_text.fit_content = true
	tooltip_text.custom_minimum_size = Vector2(320, 0)
	tooltip_text.scroll_active = false
	tooltip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.add_child(tooltip_text)


func _build_notes() -> void:
	notes = VBoxContainer.new()
	notes.anchor_left = 0.5
	notes.anchor_right = 0.5
	notes.offset_left = -420
	notes.offset_right = 420
	notes.offset_top = 70
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes.add_theme_constant_override("separation", 2)
	root.add_child(notes)


func _build_possession() -> void:
	poss_root = Control.new()
	poss_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	poss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poss_root.visible = false
	root.add_child(poss_root)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "DarkPanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -250
	panel.offset_right = 250
	panel.offset_top = -170
	panel.offset_bottom = -8
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poss_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	poss_name = Label.new()
	poss_name.theme_type_variation = "Header"
	poss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	poss_name.add_theme_font_size_override("font_size", 20)
	v.add_child(poss_name)
	poss_hp = UITheme.bar(Color(0.3, 0.85, 0.4), 16)
	v.add_child(poss_hp)
	poss_mana = UITheme.bar(Color(0.3, 0.6, 1.0), 10)
	v.add_child(poss_mana)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	v.add_child(hb)
	for i in 4:
		var s := CommandSlot.new()
		s.hud = self
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(s)
		poss_slots.append(s)
	var hint := Label.new()
	hint.theme_type_variation = "Small"
	hint.text = "WASD move · Mouse aim · LMB attack (3-hit combo / aimed shots crit) · RMB block (tap to parry) · Space jump · Shift roll · 1-4 abilities · Tab: another soldier · F / Esc: return to command"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -700
	hint.offset_right = 700
	hint.offset_top = -200
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	poss_root.add_child(hint)
	var badge := Label.new()
	badge.theme_type_variation = "Header"
	badge.text = "Commander's Presence"
	badge.add_theme_color_override("font_color", Color(0.6, 1.0, 1.0))
	badge.add_theme_font_size_override("font_size", 18)
	badge.anchor_left = 0.5
	badge.anchor_right = 0.5
	badge.offset_left = -200
	badge.offset_right = 200
	badge.offset_top = 60
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	poss_root.add_child(badge)
	var sub := Label.new()
	sub.theme_type_variation = "Small"
	sub.text = "Allies within 12 m deal +20% damage"
	sub.anchor_left = 0.5
	sub.anchor_right = 0.5
	sub.offset_left = -200
	sub.offset_right = 200
	sub.offset_top = 86
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	poss_root.add_child(sub)


func _menu_panel(title: String) -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false
	root.add_child(dim)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(460, 0)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	dim.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := Label.new()
	t.theme_type_variation = "Header"
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 34)
	v.add_child(t)
	var div := TextureRect.new()
	div.texture = load("res://assets/ui/divider.png")
	div.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	div.custom_minimum_size = Vector2(400, 20)
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.add_child(div)
	return [dim, v]


func _build_pause() -> void:
	var r := _menu_panel("Paused")
	pause_panel = r[0]
	var v: VBoxContainer = r[1]
	var help := RichTextLabel.new()
	help.bbcode_enabled = true
	help.fit_content = true
	help.custom_minimum_size = Vector2(560, 0)
	help.text = "[b]Command[/b]  Left-click / drag: select · Right-click: move, attack, gather, assist, rally · A: attack-move · S stop · D hold · Shift: queue · Ctrl+1-9: groups · Arrows / screen edge / middle-drag: camera · Wheel: zoom · Space: centre · F1: hero · . : idle worker\n[b]Possession[/b]  F (selected) or P (random) · WASD · mouse · LMB attack · RMB block, tap to parry · Space jump · Shift roll · 1-4 abilities · Tab: next soldier · F/Esc: return\n[b]World[/b]  Free caged captives · slay the hidden Shrine Guardian · stand on the Wayshrine · jump onto stone pillars for hidden caches · strike unstable crystals to detonate them."
	v.add_child(help)
	for item in [["Resume", func(): toggle_pause()], ["Toggle Edge Pan", _toggle_edge], ["Quit to Main Menu", func(): _quit_to_menu()]]:
		var b := Button.new()
		b.text = item[0]
		b.theme_type_variation = "BigButton"
		b.pressed.connect(item[1])
		v.add_child(b)


func _toggle_edge() -> void:
	edge_pan_enabled = not edge_pan_enabled
	notify("Edge panning %s" % ("on" if edge_pan_enabled else "off"))


func toggle_pause() -> void:
	paused = not paused
	pause_panel.visible = paused
	game.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	process_mode = Node.PROCESS_MODE_ALWAYS
	if paused and game.possession.active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not paused and game.possession.active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Audio.play("click")


func _quit_to_menu() -> void:
	game.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.time_scale = 1.0
	Main.I.goto_menu()


func show_end(win: bool, reason := "") -> void:
	var r := _menu_panel("VICTORY" if win else "DEFEAT")
	end_panel = r[0]
	var v: VBoxContainer = r[1]
	var sub := Label.new()
	sub.text = "The dawn holds over %s." % game.biome.name if win else "The ley-lines of %s fall silent." % game.biome.name
	if reason != "":
		sub.text = reason
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(520, 0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var st: Dictionary = game.teams[Defs.TEAM_PLAYER].stats
	var es := {"trained": 0, "lost": 0, "kills": 0, "gathered": 0}
	for t in game.player_teams:
		if game.hostile(t, Defs.TEAM_PLAYER):
			for k in es:
				es[k] += game.teams[t].stats[k]
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	v.add_child(grid)
	for row in [["", "You", "Enemy"], ["Units trained", st.trained, es.trained], ["Units lost", st.lost, es.lost], ["Kills", st.kills, es.kills], ["Resources gathered", st.gathered, es.gathered], ["Match time", _fmt_time(game.time), ""]]:
		for c in row:
			var l := Label.new()
			l.text = str(c)
			l.theme_type_variation = "Value" if row[0] != "" else "Header"
			grid.add_child(l)
	if game.config.has("mission"):
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		v.add_child(hb)
		var b1 := Button.new()
		b1.text = "Continue" if win else "Retry Mission"
		b1.theme_type_variation = "BigButton"
		b1.pressed.connect(_mission_next.bind(win))
		hb.add_child(b1)
		var b2 := Button.new()
		b2.text = "Campaign Map"
		b2.theme_type_variation = "BigButton"
		b2.pressed.connect(_quit_to_campaign.bind(win))
		hb.add_child(b2)
	else:
		var b := Button.new()
		b.text = "Return to Main Menu"
		b.theme_type_variation = "BigButton"
		b.pressed.connect(_quit_to_menu)
		v.add_child(b)
	end_panel.visible = true


func _mission_next(win: bool) -> void:
	Audio.play("click")
	Main.I.mission_finished(game.config.mission, win, true)


func _quit_to_campaign(win: bool) -> void:
	Audio.play("click")
	Main.I.mission_finished(game.config.mission, win, false)


# ---------------------------------------------------------------------- per frame
func _process(delta: float) -> void:
	if game == null:
		return
	var td: Dictionary = game.teams[Defs.TEAM_PLAYER]
	res_labels.g.text = str(int(td.res.g))
	res_labels.t.text = str(int(td.res.t))
	res_labels.s.text = str(int(td.res.s))
	res_labels.a.text = str(int(td.res.a))
	var used := game.supply_used(Defs.TEAM_PLAYER)
	var cap := game.supply_cap(Defs.TEAM_PLAYER)
	res_labels.sup.text = "%d/%d" % [used, cap]
	res_labels.sup.add_theme_color_override("font_color", Color(1, 0.45, 0.4) if used >= cap else UITheme.CREAM)
	var bl: String = td.get("blessing", "")
	clock_label.text = _fmt_time(game.time) + ("   Blessed %ds" % int(td.blessing_t) if bl != "" else "")
	ai_label.text = _opponents_text()
	var poss := game.possession.active or game.possession.transitioning
	console.visible = not poss
	top_bar.visible = true
	poss_root.visible = game.possession.active
	if game.possession.active:
		_update_possession_hud()
	else:
		_card_t -= delta
		if _card_t <= 0.0 or _sel_dirty:
			_card_t = 0.15
			_refresh_card()
		_refresh_info()
	_update_notes(delta)
	overlay.queue_redraw()
	_update_cursor()
	if portrait_rig and is_instance_valid(portrait_rig) and portrait_rig is UnitRig:
		(portrait_rig as UnitRig).animate(delta, 0.0)


func _opponents_text() -> String:
	if game.config.has("mission"):
		return game.config.get("mission_title", "")
	var foes := []
	var friends := []
	for t in game.player_teams:
		if t == Defs.TEAM_PLAYER:
			continue
		if game.teams[t].eliminated:
			continue
		var n: String = Defs.FACTIONS[game.faction_of(t)].short
		if game.hostile(t, Defs.TEAM_PLAYER):
			foes.append(n)
		else:
			friends.append(n)
	var txt := "Enemy: %s — %s" % [", ".join(foes), Defs.DIFFICULTY[game.config.get("difficulty", "knight")].name]
	if not friends.is_empty():
		txt += "   Ally: " + ", ".join(friends)
	return txt


func _fmt_time(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]


func on_selection_changed() -> void:
	_sel_dirty = true


func _refresh_card() -> void:
	var cmds: Array = game.rts.command_card()
	var by_slot := {}
	for c in cmds:
		by_slot[c.slot] = c
	for i in 12:
		slots[i].set_cmd(by_slot.get(i, {}))
	if _sel_dirty:
		_sel_dirty = false
		_set_portrait(game.rts.primary())


func _set_portrait(e: Entity) -> void:
	var key := ""
	if e:
		key = ("b:" if e.is_building else "u:") + e.def_id + str(e.team)
	if key == portrait_key:
		return
	portrait_key = key
	for c in portrait_holder.get_children():
		c.queue_free()
	portrait_rig = null
	if e == null:
		return
	if e.is_building:
		var n := ModelFactory.build_building(e.def.get("model", e.def_id), Defs.TEAM_COLORS.get(e.team, Color.WHITE))
		portrait_holder.add_child(n)
		n.rotation.y = 0.6
		var s: float = e.def.get("size", 4)
		portrait_cam.position = Vector3(0, s * 0.8, s * 1.7)
		portrait_cam.look_at(Vector3(0, s * 0.35, 0))
		portrait_rig = n
	else:
		var r := ModelFactory.build_unit(e.def.get("model", "human_knight"), Defs.TEAM_COLORS.get(e.team, Color.WHITE))
		portrait_holder.add_child(r)
		r.rotation.y = 0.35
		var h := 1.9 * r.scale.y
		if r.kind == "quad":
			h = 1.5
			portrait_cam.position = Vector3(-1.2, h * 0.9, -2.6)
			portrait_cam.look_at(Vector3(0, h * 0.7, -0.6))
		else:
			portrait_cam.position = Vector3(0, h * 0.86, h * 0.75)
			portrait_cam.look_at(Vector3(0, h * 0.8, 0))
		portrait_rig = r


func _refresh_info() -> void:
	var sel: Array = game.rts.selection.filter(func(e): return is_instance_valid(e) and e.alive)
	info_panel.visible = not sel.is_empty()
	if sel.is_empty():
		return
	var p: Entity = game.rts.primary()
	if p == null:
		return
	info_name.text = p.display_name()
	var sub := ""
	if p is Unit:
		var u := p as Unit
		if u.is_hero:
			sub = "%s · Level %d · XP %d/%d" % [u.def.get("title", ""), u.level, u.xp, Unit.XP_LEVELS[mini(u.level, 9)]]
		else:
			sub = {"worker": "Worker", "melee": "Infantry", "ranged": "Ranged", "caster": "Caster", "creature": "Wild Creature", "boss": "SIDE-BOSS", "hero": "Hero"}.get(u.role, "")
			if u.team == Defs.TEAM_CREEP:
				sub += " · Hostile"
			elif u.team == Defs.TEAM_WILD:
				sub += " · Wildlife"
		info_stats.text = "Damage %d   Armour %d   Range %s   Speed %.1f" % [int(u.current_damage()), int(u.armor_total()), "melee" if u.proj == "" else str(int(u.atk_range)), u.speed]
		if u.carry > 0:
			info_stats.text += "\nCarrying %d %s" % [int(u.carry), u.carry_type]
		info_mp.visible = u.is_hero
		if u.is_hero:
			info_mp.max_value = u.max_mana
			info_mp.value = u.mana
	else:
		var b := p as Building
		sub = "Structure" + ("" if b.complete else " · Under construction %d%%" % int(b.progress * 100))
		info_stats.text = "Armour %d" % int(b.armor_total())
		if b.def.has("supply"):
			info_stats.text += "   Provides %d supply" % b.def.supply
		if b.def.has("aether"):
			info_stats.text += "   Aether +%.1f/s" % (b.def.aether * minf(game.crystals_near(b.p2(), 12.0), 2) * 0.5)
		info_mp.visible = false
	if sel.size() > 1:
		sub += "   (%d selected)" % sel.size()
	info_sub.text = sub
	info_hp.max_value = p.max_hp
	info_hp.value = p.hp
	var frac := p.hp / maxf(1.0, p.max_hp)
	info_hp.add_theme_stylebox_override("fill", UITheme.fill_style(Color(0.3, 0.85, 0.4) if frac > 0.5 else (Color(0.95, 0.8, 0.3) if frac > 0.25 else Color(0.95, 0.3, 0.3))))
	info_extra.queue_redraw()


func _draw_extra() -> void:
	var sel: Array = game.rts.selection.filter(func(e): return is_instance_valid(e) and e.alive)
	if sel.is_empty():
		return
	var p: Entity = game.rts.primary()
	var x := 0.0
	var s := 44.0
	if sel.size() > 1:
		for e in sel.slice(0, 22):
			var r := Rect2(Vector2(x, 0) + Vector2(0, 0) if x < info_extra.size.x - s else Vector2(x - info_extra.size.x, s + 4), Vector2(s, s))
			if x >= (info_extra.size.x - s) * 2:
				break
			_draw_icon(info_extra, r, ("b:" if e.is_building else "u:") + e.def_id, e.hp / e.max_hp)
			x += s + 4
	elif p is Building:
		var b := p as Building
		for i in b.queue.size():
			var q: Dictionary = b.queue[i]
			var r := Rect2(Vector2(i * (s + 6), 0), Vector2(s, s))
			if q.kind == "unit":
				_draw_icon(info_extra, r, "u:" + q.id, 1.0)
			else:
				info_extra.draw_texture_rect(preload("res://assets/ui/slot_normal.png"), r, false)
				Glyphs.draw(info_extra, "rune", r.grow(-8), Color.WHITE)
			if i == 0:
				info_extra.draw_rect(Rect2(r.position + Vector2(0, s + 3), Vector2(s * q.t / q.total, 5)), Color(0.4, 0.95, 1.0))
		if b.queue.is_empty() and b.complete:
			info_extra.draw_string(UITheme.font_body, Vector2(0, 20), b.def.get("desc", ""), HORIZONTAL_ALIGNMENT_LEFT, info_extra.size.x, 15, UITheme.DIM)
	elif p is Unit:
		var u := p as Unit
		if u.is_hero:
			for i in 6:
				var r := Rect2(Vector2(i * (s + 6), 0), Vector2(s, s))
				info_extra.draw_texture_rect(preload("res://assets/ui/slot_normal.png"), r, false)
				if i < u.inventory.size():
					Glyphs.draw(info_extra, Defs.ITEMS[u.inventory[i]].glyph, r.grow(-8), Color.WHITE)
			info_extra.draw_string(UITheme.font_body, Vector2(0, s + 20), "Inventory — click a consumable to use it.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.DIM)
		else:
			info_extra.draw_string(UITheme.font_body, Vector2(0, 18), u.def.get("desc", ""), HORIZONTAL_ALIGNMENT_LEFT, info_extra.size.x, 15, UITheme.DIM)


func _extra_input(event: InputEvent) -> void:
	var p: Entity = game.rts.primary()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var sel: Array = game.rts.selection.filter(func(e): return is_instance_valid(e) and e.alive)
		if p is Unit and (p as Unit).is_hero and sel.size() == 1:
			var i := int(event.position.x / 50.0)
			if event.position.y < 44 and p.team == Defs.TEAM_PLAYER:
				(p as Unit).use_item(i)
		elif sel.size() > 1:
			var i := int(event.position.x / 48.0)
			if i < sel.size():
				game.rts._set_selection([sel[i]])
	elif event is InputEventMouseMotion and p is Unit and (p as Unit).is_hero:
		var i := int(event.position.x / 50.0)
		var u := p as Unit
		if i < u.inventory.size() and event.position.y < 44:
			var it: Dictionary = Defs.ITEMS[u.inventory[i]]
			show_tooltip("[b]%s[/b]\n%s" % [it.name, it.desc], info_extra)
		else:
			hide_tooltip()


func _draw_icon(ci: Control, r: Rect2, key: String, hpf: float) -> void:
	ci.draw_texture_rect(preload("res://assets/ui/slot_normal.png"), r, false)
	if IconBaker.icons.has(key):
		ci.draw_texture_rect(IconBaker.icons[key], r.grow(-4), false)
	ci.draw_rect(Rect2(r.position + Vector2(4, r.size.y - 7), Vector2((r.size.x - 8) * hpf, 4)), Color(0.3, 0.9, 0.4) if hpf > 0.5 else Color(0.95, 0.4, 0.3))


func _update_possession_hud() -> void:
	var u: Unit = game.possession.unit
	if u == null or not is_instance_valid(u):
		return
	poss_name.text = "%s%s" % [u.display_name(), ("  ·  Lv %d" % u.level) if u.is_hero else ""]
	poss_hp.max_value = u.max_hp
	poss_hp.value = u.hp
	poss_mana.visible = u.is_hero
	if u.is_hero:
		poss_mana.max_value = u.max_mana
		poss_mana.value = u.mana
	for i in 4:
		if i < u.abilities.size():
			var ab: String = u.abilities[i]
			var info: Dictionary = Defs.ABILITIES[ab]
			var locked = u.is_hero and u.level < info.get("level", 1)
			poss_slots[i].set_cmd({"slot": i, "label": info.name, "hotkey": str(i + 1), "icon": "", "glyph": info.glyph, "tooltip": "", "enabled": u.ability_ready(ab) and not locked, "action": func(): pass, "cd": clampf(u.ability_cd.get(ab, 0.0) / info.cd, 0, 1), "locked": locked})
		else:
			poss_slots[i].set_cmd({})


# ---------------------------------------------------------------------- tooltip / notes
func show_tooltip(text: String, anchor: Control) -> void:
	if text == "":
		return
	tooltip_text.text = text
	tooltip.visible = true
	tooltip.reset_size()
	var vp := root.size
	var r := anchor.get_global_rect()
	tooltip.position = Vector2(clampf(r.position.x - 120, 8, vp.x - 380), r.position.y - tooltip.size.y - 10)
	if tooltip.position.y < 8:
		tooltip.position.y = r.end.y + 8


func hide_tooltip() -> void:
	tooltip.visible = false


func notify(text: String, c := Color.WHITE) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_override("font", UITheme.font_bold)
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_constant_override("outline_size", 6)
	l.set_meta("t", 6.0)
	notes.add_child(l)
	while notes.get_child_count() > 6:
		notes.get_child(0).free()


func _update_notes(delta: float) -> void:
	for l in notes.get_children():
		var t: float = l.get_meta("t") - delta
		l.set_meta("t", t)
		l.modulate.a = clampf(t, 0.0, 1.0)
		if t <= 0.0:
			l.queue_free()


func set_possession(on: bool) -> void:
	hide_tooltip()


func mouse_over_ui() -> bool:
	var mp := root.get_viewport().get_mouse_position()
	for c in [top_bar, info_panel, card_panel, minimap.get_parent()]:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(mp):
			return true
	return false


func set_cursor_mode(m: String) -> void:
	cursor_mode = m


var _cursor_cur := ""
func _update_cursor() -> void:
	var want := "default"
	if cursor_mode == "attack":
		want = "attack"
	elif not game.possession.active and game.rts.hover_ent and game.rts.hover_ent.team != Defs.TEAM_PLAYER and not game.rts.own_units().is_empty():
		want = "attack"
	if want == _cursor_cur:
		return
	_cursor_cur = want
	var tex: Texture2D = load("res://assets/ui/cursor_attack.png" if want == "attack" else "res://assets/ui/cursor.png")
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(2, 2))


# ---------------------------------------------------------------------- world overlay
func _draw_overlay() -> void:
	var cam := game.camera
	if cam == null:
		return
	var poss := game.possession.active
	var show_all := Input.is_key_pressed(KEY_ALT)
	if not poss or true:
		for u in game.units:
			if not u.alive or not u.visible or u.possessed:
				continue
			var hpf: float = u.hp / u.max_hp
			if not (u.selected or show_all or hpf < 0.999 or u == game.rts.hover_ent or u.def_id == "guardian"):
				continue
			var top: Vector3 = u.position + Vector3(0, 2.35 * u.rig.scale.y, 0)
			if not cam.is_position_in_frustum(top):
				continue
			var d := cam.global_position.distance_to(top)
			if d > 90.0:
				continue
			var sp := cam.unproject_position(top)
			var w := clampf(1400.0 / d, 22.0, 70.0) * (1.6 if u.def_id == "guardian" else (1.2 if u.is_hero else 1.0))
			var col := Color(0.3, 0.9, 0.4) if u.team == Defs.TEAM_PLAYER else (Color(0.35, 0.75, 1.0) if game.is_player_side(u.team) else (Color(0.95, 0.3, 0.3) if u.team in game.player_teams else Color(0.95, 0.8, 0.3)))
			overlay.draw_rect(Rect2(sp - Vector2(w * 0.5 + 1, 1), Vector2(w + 2, 6)), Color(0.03, 0.03, 0.06, 0.85))
			overlay.draw_rect(Rect2(sp - Vector2(w * 0.5, 0), Vector2(w * hpf, 4)), col)
			if u.shield_hp > 0:
				overlay.draw_rect(Rect2(sp - Vector2(w * 0.5, 2), Vector2(w * clampf(u.shield_hp / 150.0, 0, 1), 2)), Color(1, 0.95, 0.6))
			if u.is_hero:
				overlay.draw_rect(Rect2(sp + Vector2(-w * 0.5, 5), Vector2(w * u.mana / maxf(1, u.max_mana), 3)), Color(0.35, 0.6, 1.0))
				overlay.draw_string(UITheme.font_bold, sp + Vector2(-w * 0.5 - 18, 6), str(u.level), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.85, 0.4))
			if u.def_id == "guardian":
				overlay.draw_string(UITheme.font_head, sp + Vector2(-w * 0.5, -6), "Corrupted Shrine Guardian", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.6, 1.0))
		for b in game.buildings:
			if not b.alive or not b.visible:
				continue
			var hpf: float = b.hp / b.max_hp
			if not (b.selected or show_all or hpf < 0.999 or not b.complete or b == game.rts.hover_ent):
				continue
			if b.def.get("object", false) and not b.selected:
				continue
			var top: Vector3 = b.position + Vector3(0, b.height + 0.8, 0)
			if not cam.is_position_in_frustum(top):
				continue
			var d := cam.global_position.distance_to(top)
			var sp := cam.unproject_position(top)
			var w := clampf(3000.0 / d, 40.0, 140.0)
			var col := Color(0.3, 0.9, 0.4) if b.team == Defs.TEAM_PLAYER else (Color(0.35, 0.75, 1.0) if game.is_player_side(b.team) else (Color(0.95, 0.3, 0.3) if b.team in game.player_teams else Color(0.95, 0.8, 0.3)))
			overlay.draw_rect(Rect2(sp - Vector2(w * 0.5 + 1, 1), Vector2(w + 2, 7)), Color(0.03, 0.03, 0.06, 0.85))
			overlay.draw_rect(Rect2(sp - Vector2(w * 0.5, 0), Vector2(w * hpf, 5)), col)
			if not b.complete:
				overlay.draw_rect(Rect2(sp + Vector2(-w * 0.5, 7), Vector2(w * b.progress, 3)), Color(0.4, 0.95, 1.0))
			elif not b.queue.is_empty():
				var q: Dictionary = b.queue[0]
				overlay.draw_rect(Rect2(sp + Vector2(-w * 0.5, 7), Vector2(w * q.t / q.total, 3)), Color(1.0, 0.85, 0.4))
	# selection box
	var rts := game.rts
	if rts.dragging and rts.drag_start != Vector2.INF:
		var mp := overlay.get_viewport().get_mouse_position()
		var r := Rect2(rts.drag_start, Vector2.ZERO).expand(mp)
		overlay.draw_rect(r, Color(0.4, 1.0, 0.6, 0.12))
		overlay.draw_rect(r, Color(0.5, 1.0, 0.7, 0.9), false, 1.5)
	if rts.mode == "build":
		var mp := overlay.get_viewport().get_mouse_position()
		overlay.draw_string(UITheme.font_bold, mp + Vector2(20, 30), "Place %s  (Right-click to cancel, Shift: all selected workers)" % Defs.building(rts.build_id).name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.95, 0.8))
	elif rts.mode == "attack":
		var mp := overlay.get_viewport().get_mouse_position()
		overlay.draw_string(UITheme.font_bold, mp + Vector2(20, 30), "Attack-move: click a target or ground", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.7, 0.6))
	# possession crosshair & hurt vignette
	if poss:
		var c := overlay.size * 0.5
		var pos := game.possession
		var col := Color(1.0, 0.4, 0.35) if pos.aim_enemy else Color(1, 1, 1, 0.85)
		var u: Unit = pos.unit
		var ranged := u != null and is_instance_valid(u) and u.proj != ""
		var g := 10.0 if ranged else 6.0
		for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			overlay.draw_line(c + dir * g, c + dir * (g + 10.0), Color(0, 0, 0, 0.7), 4.0)
			overlay.draw_line(c + dir * g, c + dir * (g + 10.0), col, 2.0)
		overlay.draw_circle(c, 2.0, col)
		if pos.aim_enemy and ranged:
			overlay.draw_string(UITheme.font_bold, c + Vector2(18, -14), "CRIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 1, 1))
		if pos.hurt_flash > 0.0:
			var a := pos.hurt_flash * 0.45
			var sz := overlay.size
			for i in 6:
				var t := i * 14.0
				overlay.draw_rect(Rect2(Vector2(t, t), sz - Vector2(t, t) * 2), Color(0.8, 0.05, 0.1, a * (1.0 - i / 6.0) * 0.5), false, 14.0)
