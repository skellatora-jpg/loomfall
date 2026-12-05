class_name Menu
extends CanvasLayer
## Main menu over a live AI-vs-AI showcase battle: Skirmish lobby, Campaign, Factions, How to Play, Credits.

var root: Control
var content: PanelContainer
var content_box: VBoxContainer
var footer: VBoxContainer
var opts := {}


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build()
	add_child(root)
	# vignette for legibility
	var vg := ColorRect.new()
	vg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ float l = smoothstep(0.15, 0.75, UV.x); float d = distance(UV, vec2(0.6,0.5)); COLOR = vec4(0.02,0.02,0.06, (1.0 - l) * 0.78 + smoothstep(0.4, 0.9, d) * 0.4); }"
	sm.shader = sh
	vg.material = sm
	root.add_child(vg)
	# title
	var title_box := VBoxContainer.new()
	title_box.position = Vector2(60, 40)
	title_box.add_theme_constant_override("separation", -6)
	root.add_child(title_box)
	var t := Label.new()
	t.theme_type_variation = "Title"
	t.text = "LOOMFALL"
	title_box.add_child(t)
	var div := TextureRect.new()
	div.texture = load("res://assets/ui/divider.png")
	div.custom_minimum_size = Vector2(460, 26)
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_box.add_child(div)
	# nav buttons
	var nav := VBoxContainer.new()
	nav.position = Vector2(70, 240)
	nav.custom_minimum_size = Vector2(320, 0)
	nav.add_theme_constant_override("separation", 12)
	root.add_child(nav)
	for item in [["Skirmish", _show_skirmish], ["Campaign", _show_campaign], ["Factions", _show_factions], ["How to Play", _show_help], ["Credits", _show_credits]]:
		var b := Button.new()
		b.text = item[0]
		b.theme_type_variation = "BigButton"
		b.custom_minimum_size = Vector2(320, 58)
		b.pressed.connect(func():
			Audio.play("click")
			item[1].call())
		b.mouse_entered.connect(func(): Audio.play("hover", Vector3.INF, -12.0))
		nav.add_child(b)
	if not OS.has_feature("web"):
		var q := Button.new()
		q.text = "Quit"
		q.theme_type_variation = "BigButton"
		q.custom_minimum_size = Vector2(320, 58)
		q.pressed.connect(func(): get_tree().quit())
		nav.add_child(q)
	var ver := Label.new()
	ver.theme_type_variation = "Small"
	ver.text = "Milestone 1 · Vertical Slice  —  Built with Godot 4 · All art, audio & music generated procedurally"
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 24
	ver.offset_top = -34
	root.add_child(ver)
	# content panel
	content = PanelContainer.new()
	content.anchor_left = 1.0
	content.anchor_right = 1.0
	content.anchor_top = 0.5
	content.anchor_bottom = 0.5
	content.offset_left = -700
	content.offset_right = -50
	content.offset_top = -360
	content.offset_bottom = 350
	root.add_child(content)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	content.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	footer = VBoxContainer.new()
	outer.add_child(footer)
	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 9)
	scroll.add_child(content_box)
	_show_skirmish()
	Audio.music("music_menu")


func _clear(title: String) -> void:
	for c in content_box.get_children():
		c.queue_free()
	for c in footer.get_children():
		c.queue_free()
	var h := Label.new()
	h.theme_type_variation = "Header"
	h.text = title
	h.add_theme_font_size_override("font_size", 32)
	content_box.add_child(h)
	var div := TextureRect.new()
	div.texture = load("res://assets/ui/divider.png")
	div.custom_minimum_size = Vector2(0, 22)
	div.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	content_box.add_child(div)


func _row(label: String, ctrl: Control) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(200, 0)
	l.theme_type_variation = "Value"
	hb.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ctrl)
	content_box.add_child(hb)


func _option(key: String, items: Array, default_idx := 0, disabled: Array = []) -> OptionButton:
	var o := OptionButton.new()
	o.clip_text = true
	o.custom_minimum_size = Vector2(120, 0)
	for i in items.size():
		o.add_item(items[i][0], i)
		o.set_item_metadata(i, items[i][1])
		if i in disabled:
			o.set_item_disabled(i, true)
	o.select(default_idx)
	opts[key] = o
	return o


func _show_skirmish() -> void:
	_clear("Skirmish")
	var fac := []
	var dis := []
	var i := 0
	for k in ["sun", "abyss", "verdant", "mire", "rune"]:
		var f: Dictionary = Defs.FACTIONS[k]
		fac.append(["%s (%s)%s" % [f.name, f.short, "" if f.playable else " — Milestone 2"], k])
		if not f.playable:
			dis.append(i)
		i += 1
	var fac_r := [["Random", "random"]] + fac
	var dis_r := []
	for d in dis:
		dis_r.append(d + 1)
	_row("Your faction", _option("pf", fac, 0, dis))
	_row("Opponent faction", _option("af", fac_r, 2, dis_r))
	var ts := _option("teams", [["1 v 1", "1v1"], ["2 v 2 (you + AI ally)", "2v2"], ["Free-for-all (4 players)", "ffa"]], 0)
	_row("Team setup", ts)
	_row("Ally / third faction", _option("f3", fac_r, 0, dis_r))
	_row("Fourth faction", _option("f4", fac_r, 0, dis_r))
	ts.item_selected.connect(_on_teams_changed)
	_on_teams_changed(0)
	_row("AI difficulty", _option("diff", [["Squire (Easy)", "squire"], ["Knight (Normal)", "knight"], ["Warlord (Hard)", "warlord"]], 1))
	_row("Neutral world density", _option("dens", [["Sparse", "sparse"], ["Normal", "normal"], ["Wild", "wild"]], 1))
	var biomes := []
	for k in Defs.BIOMES:
		biomes.append([Defs.BIOMES[k].name, k])
	_row("Map / biome", _option("biome", biomes, 0))
	_row("Starting resources", _option("res", [["Standard", "standard"], ["High", "high"]], 0))
	_row("Shadows", _option("shadows", [["On", true], ["Off (faster)", false]], 0))
	var seed_box := HBoxContainer.new()
	var se := SpinBox.new()
	se.min_value = 1
	se.max_value = 99999
	se.value = randi() % 9999 + 1
	se.custom_minimum_size = Vector2(160, 0)
	opts["seed"] = se
	seed_box.add_child(se)
	var rb := Button.new()
	rb.text = "Random"
	rb.pressed.connect(func(): se.value = randi() % 9999 + 1)
	seed_box.add_child(rb)
	_row("Map seed", seed_box)
	var desc := RichTextLabel.new()
	desc.bbcode_enabled = true
	desc.fit_content = true
	desc.text = "[color=#c8d0e0]Each map hides a [color=#e0a0ff]secret side-boss[/color], a guarded [color=#ffd27a]captive camp[/color], a [color=#ffb0d8]Wayshrine[/color], hidden [color=#ffd27a]treasure caches[/color] reachable only by jumping in 3rd-person, unstable mana-crystals, wild creatures and creep-guarded expansions.[/color]"
	content_box.add_child(desc)
	var start := Button.new()
	start.text = "Begin Battle"
	start.theme_type_variation = "BigButton"
	start.custom_minimum_size = Vector2(0, 64)
	start.pressed.connect(_start)
	footer.add_child(start)


func _on_teams_changed(_i: int) -> void:
	var four: bool = _val("teams") != "1v1"
	(opts.f3 as OptionButton).get_parent().visible = four
	(opts.f4 as OptionButton).get_parent().visible = four


func _fac(key: String) -> String:
	var v: String = _val(key)
	if v != "random":
		return v
	var ks := []
	for k in Defs.FACTIONS:
		if Defs.FACTIONS[k].get("playable", false):
			ks.append(k)
	return ks[randi() % ks.size()]


func _val(key: String):
	var o: OptionButton = opts[key]
	return o.get_item_metadata(o.selected)


func _start() -> void:
	Audio.play("horn")
	var cfg := {"player_faction": _val("pf"), "ai_faction": _fac("af"), "difficulty": _val("diff"), "density": _val("dens"),
		"biome": _val("biome"), "start_res": _val("res"), "seed": int(opts.seed.value), "shadows": _val("shadows"),
		"mode": _val("teams"), "extra_factions": [_fac("f3"), _fac("f4")]}
	Main.I.start_skirmish(cfg)


func _text(bb: String) -> void:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.text = bb
	content_box.add_child(r)


func _show_campaign() -> void:
	_clear("Campaign — The Unsung")
	_text("[color=#c8d0e0]Ysmaren is stitched together by ley-lines — rivers of living starlight. Four hundred years ago the great crystal [b]Loom[/b] that balanced them shattered in a single night, the Loomfall, and the five peoples have blamed each other ever since. But the Loom did not break. [i]It was opened from beneath.[/i][/color]")
	var acts := [
		["Prologue — Petals on Steel", "Seraphine escorts pilgrims to the Sakuramori shrine and first takes up her blade in person."],
		["Act I — The Dawn Wavers (Sun-Crested Orders)", "Rescue captured regiments · Defend the Sun-Dome · Infiltrate a fortress as a lone spellblade · The Last Bridge of Sakura · The Warlord at the Gate"],
		["Act II — The Choir Remembers (Verdant Choir)", "Grow a tree-fortress · Crystal tides · Bind Crystal Wyverns · A three-way war · Escort the walking Elder Treant"],
		["Act III — Blood Has a Price (Abyssal Host)", "Play Vharok the Unbound · Rift raids · Sabotage your own faction · Defend a caravan of freed souls"],
		["Act IV — Under the Ribs of Giants (Goblins & Dwarves)", "Scavenge a raging battle · Tunnel strikes · Possess the colossal war-toad Bogmaw · Relocate a monolith-fortress · Slay a fused Astral Dragon"],
		["Act V — The Unsung (Alliance)", "Unite the banners · The Mirror-Plains · The five-stage Unsung Throat"],
	]
	for a in acts:
		var p := PanelContainer.new()
		p.theme_type_variation = "DarkPanel"
		var v := VBoxContainer.new()
		p.add_child(v)
		var h := Label.new()
		h.theme_type_variation = "Header"
		h.add_theme_font_size_override("font_size", 20)
		h.text = a[0]
		v.add_child(h)
		var d := Label.new()
		d.theme_type_variation = "Small"
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.text = a[1]
		v.add_child(d)
		var lock := Label.new()
		lock.text = "Arrives in Milestone 3 — play Skirmish to explore the systems now."
		lock.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5))
		lock.add_theme_font_size_override("font_size", 14)
		v.add_child(lock)
		content_box.add_child(p)


func _show_factions() -> void:
	_clear("The Five Peoples")
	for k in ["sun", "abyss", "verdant", "mire", "rune"]:
		var f: Dictionary = Defs.FACTIONS[k]
		_text("[b]%s[/b] [color=#9fe8ff](%s)[/color]%s\n[color=#c8d0e0]%s[/color]" % [f.name, f.short, "" if f.playable else "  [color=#ffb080]— Milestone 2[/color]", f.desc])


func _show_help() -> void:
	_clear("How to Play")
	_text("[b]Command (RTS)[/b]\n[color=#c8d0e0]Left-click / drag-box to select (boxes prefer soldiers over workers). Right-click to move, attack, gather, help build or set rally points. [b]A[/b] attack-move, [b]S[/b] stop, [b]D[/b] hold. Hold [b]Shift[/b] to queue waypoints. [b]Ctrl+1–9[/b] assign control groups, [b]1–9[/b] recall (double-tap to jump). Camera: arrow keys, screen edges, middle-drag to rotate, wheel to zoom, [b]Space[/b] to centre. Command-card hotkeys follow the grid: Q W E R / A S D F / Z X C V. [b]F1[/b] selects your hero, [b].[/b] finds an idle worker. Hold [b]Alt[/b] to show all health bars.[/color]")
	_text("[b]Possession (3rd-person)[/b]\n[color=#c8d0e0]Press [b]F[/b] with a unit selected, or [b]P[/b] / the top-left button to jump into a random frontline soldier. [b]WASD[/b] move, mouse to aim, [b]LMB[/b] attack (melee: 3-hit combo, final blow crits; ranged: shots aimed directly at an enemy crit), [b]RMB[/b] hold to block, tap just before a hit to [b]parry[/b] and stagger the attacker. [b]Space[/b] jump, [b]Shift[/b] dodge-roll, [b]1–4[/b] abilities, [b]Tab[/b] hop to another soldier. Your [b]Commander's Presence[/b] gives nearby allies +20% damage. [b]F[/b] / [b]Esc[/b] returns to command — the battle never pauses.[/color]")
	_text("[b]Economy[/b]\n[color=#c8d0e0]Workers gather [color=#ffd27a]Gold[/color] (veins), [color=#d0a070]Timber[/color] (trees) and [color=#e0e0e8]Stone[/color] (quarries) and carry it to your HQ. Build an Obelisk / Soul-Well near [color=#9fe8ff]Ley-Crystals[/color] to siphon Aether. Supply buildings raise your army cap. Ascend to Tier II at your HQ.[/color]")
	_text("[b]The living world[/b]\n[color=#c8d0e0]Break the captive cage to recruit Sellswords. Hunt the hidden Shrine Guardian for an army-wide artifact. Hold the central Wayshrine for 3 seconds for a blessing. Jump across stone pillars (possession) to loot hidden caches. Strike unstable mana-crystals to detonate them on your foes.[/color]")


func _show_credits() -> void:
	_clear("Credits")
	_text("[color=#c8d0e0]Design, code, procedural models, shaders, UI skin, SFX and music: generated for this project.\nEngine: [b]Godot 4[/b] (MIT).\nFonts: [b]Cinzel[/b] & [b]Cinzel Decorative[/b] by Natanael Gama, [b]Philosopher[/b] by Jovanny Lemonad — SIL Open Font License 1.1.\nNo third-party art, sound or music assets are used: every mesh is built from code, every sound is synthesized.[/color]")


func open_campaign() -> void:
	_show_campaign()
