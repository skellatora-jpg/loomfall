class_name MissionDirector
extends Node
## Runs a campaign mission on top of a normal match: scripted setup, objectives, triggers,
## dialogue and the win / lose rules. Missions are plain data (see Missions).
##
## Locations are [x, z] arrays or names: spawn0..3, center, cage, boss, home (player HQ), enemy (team 2 HQ).
## Tagged entities carry meta "tag"; "hero" always means the player's hero.

var game: Game
var m: Dictionary
var objectives: Array = []     # {id, text, type, ..., done, failed, t0, prog}
var triggers: Array = []       # {when..., do: [...], fired}
var dialogue: DialogueBox
var panel: VBoxContainer
var _tick := 0.0
var _won := false
var _kills0 := 0
var _hold := {}
var _flags := {}


func setup(p_game: Game, mission: Dictionary) -> void:
	game = p_game
	m = mission
	game.config.scripted_victory = true
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	dialogue = DialogueBox.new()
	layer.add_child(dialogue)
	var box := PanelContainer.new()
	box.theme_type_variation = "DarkPanel"
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -330
	box.offset_right = -14
	box.offset_top = 64
	box.custom_minimum_size = Vector2(300, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(box)
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 3)
	box.add_child(panel)
	for op in m.get("setup", []):
		_do(op)
	for o in m.get("objectives", []):
		_add_objective(o)
	for t in m.get("triggers", []):
		var tt: Dictionary = t.duplicate(true)
		tt.fired = false
		tt.next = float(tt.get("t", 0.0))
		triggers.append(tt)
	_kills0 = game.teams[Defs.TEAM_PLAYER].stats.kills
	if m.has("intro"):
		dialogue.say(m.intro)
	_refresh_panel()


# ---------------------------------------------------------------- locations & tags
func loc(v) -> Vector2:
	if v is Vector2:
		return v
	if v is Array:
		return Vector2(float(v[0]), float(v[1]))
	match str(v):
		"spawn0", "spawn1", "spawn2", "spawn3":
			return [Vector2(34, 158), Vector2(158, 34), Vector2(34, 34), Vector2(158, 158)][int(str(v).substr(5))]
		"center":
			return game.map.shrine_pos
		"cage":
			return game.map.cage_pos
		"boss":
			return game.map.boss_pos
		"home":
			var h := game.hq_of(Defs.TEAM_PLAYER)
			return h.p2() if h else game.map.spawns[0]
		"enemy":
			var e := game.hq_of(Defs.TEAM_AI)
			return e.p2() if e else game.map.spawns[1]
		"hero":
			var hu = _hero()
			return hu.p2() if hu else game.map.spawns[0]
	return Vector2(96, 96)


func _hero() -> Unit:
	var h = game.teams[Defs.TEAM_PLAYER].get("hero")
	return h if h and is_instance_valid(h) and h.alive else null


func tagged(tag: String) -> Array:
	var out := []
	if tag == "hero":
		var h := _hero()
		return [h] if h else []
	for u in game.units:
		if is_instance_valid(u) and u.alive and u.get_meta("tag", "") == tag:
			out.append(u)
	for b in game.buildings:
		if is_instance_valid(b) and b.alive and b.get_meta("tag", "") == tag:
			out.append(b)
	return out


func _any_tagged_ever(tag: String) -> bool:
	return _flags.has("spawned_" + tag)


# ---------------------------------------------------------------- objectives
func _add_objective(o: Dictionary) -> void:
	var ob := o.duplicate(true)
	ob.done = false
	ob.failed = false
	ob.t0 = game.time
	ob.prog = ""
	objectives.append(ob)
	if not ob.get("hidden", false) and game.time > 1.0:
		game.notify("New objective: " + ob.text, Color(1.0, 0.9, 0.5))
		Audio.play("complete", Vector3.INF, -8.0)
	_refresh_panel()


func _check(o: Dictionary) -> bool:
	var pt := Defs.TEAM_PLAYER
	match o.type:
		"destroy_team":
			var t: int = o.team
			if game.teams[t].eliminated:
				return true
			for b in game.buildings:
				if b.alive and b.team == t and not b.def.get("object", false):
					return false
			if o.get("units_too", false):
				for u in game.units:
					if u.alive and u.team == t:
						return false
			return true
		"destroy", "kill":
			var n := tagged(o.tag).size()
			o.prog = "%d left" % n if n > 1 else ""
			return n == 0 and _any_tagged_ever(o.tag)
		"survive":
			var left: float = o.time - (game.time - o.t0)
			o.prog = "%d:%02d" % [int(left) / 60, int(left) % 60]
			return left <= 0.0
		"reach":
			var p := loc(o.at)
			for u in tagged(o.get("who", "hero")):
				if u.p2().distance_to(p) < o.get("r", 6.0):
					return true
			return false
		"escort":
			var p := loc(o.at)
			var list := tagged(o.tag)
			if list.is_empty():
				return false
			var inside := 0
			for u in list:
				if u.p2().distance_to(p) < o.get("r", 8.0):
					inside += 1
			o.prog = "%d/%d" % [inside, list.size()]
			return inside >= list.size()
		"liberate":
			var freed: int = _flags.get("freed", 0)
			o.prog = "%d/%d" % [freed, o.count]
			return freed >= o.count
		"gather":
			var have: float = game.teams[pt].res.get(o.res, 0.0)
			o.prog = "%d/%d" % [int(have), int(o.amount)]
			return have >= o.amount
		"build", "own":
			var c := 0
			if o.type == "build":
				for b in game.buildings:
					if b.alive and b.team == pt and b.complete and b.def_id == o.id:
						c += 1
			else:
				for u in game.units:
					if u.alive and u.team == pt and u.def_id == o.id:
						c += 1
			o.prog = "%d/%d" % [mini(c, o.get("count", 1)), o.get("count", 1)]
			return c >= o.get("count", 1)
		"kills":
			var k: int = game.teams[pt].stats.kills - _kills0
			o.prog = "%d/%d" % [mini(k, o.count), o.count]
			return k >= o.count
		"hold":
			var p := loc(o.at)
			var r: float = o.get("r", 10.0)
			var mine := 0
			var foes := 0
			for u in game.query_units(p, r):
				if not u.alive:
					continue
				if game.allied(u.team, pt):
					mine += 1
				elif game.hostile(u.team, pt) and u.team != Defs.TEAM_WILD:
					foes += 1
			var held: float = _hold.get(o.id, 0.0)
			if mine > 0 and foes == 0:
				held += 0.25
			_hold[o.id] = held
			o.prog = "%d/%ds" % [int(held), int(o.time)]
			return held >= o.time
		"level":
			var h := _hero()
			return h != null and h.level >= o.level
		"flag":
			return _flags.get(o.flag, false)
	return false


func _refresh_panel() -> void:
	if panel == null:
		return
	for c in panel.get_children():
		c.queue_free()
	var h := Label.new()
	h.theme_type_variation = "Header"
	h.text = m.get("title", "Objectives")
	panel.add_child(h)
	for o in objectives:
		if o.get("hidden", false):
			continue
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.custom_minimum_size = Vector2(300, 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mark := "[color=#7dffa8]✔[/color]" if o.done else ("[color=#ff6a5a]✖[/color]" if o.failed else "[color=#ffd27a]◆[/color]")
		var col := "#9aa3b8" if o.done else ("#c8d0e0" if o.get("optional", false) else "#fff3d6")
		var txt: String = o.text
		if o.get("optional", false):
			txt = "(Optional) " + txt
		if o.prog != "" and not o.done:
			txt += "  [color=#9fe8ff]%s[/color]" % o.prog
		l.text = "%s [color=%s]%s[/color]" % [mark, col, txt]
		panel.add_child(l)


# ---------------------------------------------------------------- loop
func _process(delta: float) -> void:
	if game == null or game.game_over or _won:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	var changed := false
	for o in objectives.duplicate():
		if o.done or o.failed:
			continue
		var before: String = o.prog
		if _check(o):
			o.done = true
			changed = true
			if not o.get("hidden", false):
				game.notify("Objective complete: " + o.text, Color(0.6, 1.0, 0.7))
				Audio.play("complete")
			for a in o.get("then", []):
				_do(a)
		elif o.prog != before:
			changed = true
	for t in triggers:
		if t.fired:
			continue
		if _when(t):
			if t.has("every"):
				t.next = game.time + float(t.every)
				t.count = t.get("count", 0) + 1
				if t.has("times") and t.count >= int(t.times):
					t.fired = true
			else:
				t.fired = true
			for a in t.do:
				_do(a)
	if changed:
		_refresh_panel()
	_check_end()


func _when(t: Dictionary) -> bool:
	if t.has("after") and not _flags.get(t.after, false):
		return false
	if t.has("unless") and _flags.get(t.unless, false):
		return false
	if t.has("t") or t.has("every"):
		if game.time < t.next:
			return false
	if t.has("near"):
		var p := loc(t.at)
		var ok := false
		for u in tagged(t.near):
			if u.p2().distance_to(p) < t.get("r", 8.0):
				ok = true
		if t.near == "any":
			for u in game.query_units(p, t.get("r", 8.0)):
				if u.alive and u.team == Defs.TEAM_PLAYER:
					ok = true
		if not ok:
			return false
	if t.has("dead") and not (tagged(t.dead).is_empty() and _any_tagged_ever(t.dead)):
		return false
	if t.has("hp_below"):
		var l := tagged(t.hp_below)
		if l.is_empty() or l[0].hp > l[0].max_hp * float(t.get("pct", 0.5)):
			return false
	if t.has("enemy_near"):
		var p := loc(t.enemy_near)
		var found := false
		for u in game.query_units(p, t.get("r", 12.0)):
			if u.alive and game.hostile(u.team, Defs.TEAM_PLAYER) and u.team != Defs.TEAM_WILD and u.team != Defs.TEAM_CREEP:
				found = true
		if not found:
			return false
	return true


func _check_end() -> void:
	var pt := Defs.TEAM_PLAYER
	# protected units / buildings
	for o in objectives:
		if o.type == "protect" and not o.failed:
			if tagged(o.tag).is_empty() and _any_tagged_ever(o.tag):
				o.failed = true
				_refresh_panel()
				_lose(o.get("fail", "%s has fallen." % o.text))
				return
	if m.get("hero_must_live", false) and _flags.get("hero_seen", false) and _hero() == null and game.teams[pt].hero_revive < 0.0:
		pass
	if _hero() != null:
		_flags.hero_seen = true
	# wiped out
	var any := false
	for u in game.units:
		if u.alive and u.team == pt:
			any = true
			break
	if not any:
		for b in game.buildings:
			if b.alive and b.team == pt:
				any = true
				break
	if not any and game.time > 3.0:
		_lose("Your forces have been destroyed.")
		return
	# victory: every required, non-protect objective done
	var req := 0
	for o in objectives:
		if o.get("optional", false) or o.type == "protect":
			continue
		req += 1
		if not o.done:
			return
	if req > 0 and not dialogue.busy():
		_win()


func _win() -> void:
	_won = true
	for o in objectives:
		if o.type == "protect":
			o.done = true
	_refresh_panel()
	if m.has("outro"):
		dialogue.say(m.outro)
		await dialogue.finished
	game.end_match(true, m.get("win_text", ""))


func _lose(text: String) -> void:
	if game.game_over:
		return
	game.end_match(false, text)


# ---------------------------------------------------------------- actions
func _do(a: Dictionary) -> void:
	match a.do:
		"say":
			dialogue.say(a.lines)
		"notify":
			game.notify(a.text, Color(1.0, 0.9, 0.6))
		"objective":
			_add_objective(a.obj)
		"complete":
			for o in objectives:
				if o.id == a.id:
					o.done = true
			_refresh_panel()
		"flag":
			_flags[a.flag] = a.get("value", true)
		"spawn", "wave":
			_spawn(a)
		"building":
			var b := game.place_building(a.id, int(a.get("team", Defs.TEAM_AI)), game.nav.nearest_free(loc(a.at), 10), true)
			if a.has("tag"):
				b.set_meta("tag", a.tag)
				_flags["spawned_" + a.tag] = true
			if a.has("hp"):
				b.max_hp = float(a.hp)
				b.hp = b.max_hp
		"cage":
			var c := game.place_building("cage", Defs.TEAM_CREEP, game.nav.nearest_free(loc(a.at), 10), true)
			c.set_meta("captives", a.get("units", ["sellsword", "sellsword", "sellsword", "sellsword", "sellsword"]))
			c.set_meta("campaign_cage", true)
			if a.has("guards"):
				for id in a.guards:
					var g := game.spawn_unit(id, int(a.get("guard_team", Defs.TEAM_AI)), game.nav.nearest_free(c.p2() + Vector2(randf_range(-6, 6), randf_range(-6, 6)), 8))
					g.issue({"type": "hold"})
		"res":
			for k in a.res:
				game.add_res(int(a.get("team", Defs.TEAM_PLAYER)), k, float(a.res[k]))
		"reveal":
			game.fog.reveal_circle(loc(a.at), float(a.get("r", 20.0)))
		"camera":
			var p := loc(a.at)
			game.rts.focus = Vector3(p.x, game.ground_height(p), p.y)
		"switch":
			for e in tagged(a.tag):
				_switch_team(e, int(a.team))
		"wall":
			var aim := loc(a.get("aim", [1, 0])).normalized()
			Zones.wall(game, a.get("kind", "earth"), loc(a.at), aim, int(a.get("n", 6)), float(a.get("dur", 30.0)))
		"collapse":
			var p := loc(a.at)
			var r: float = a.get("r", 8.0)
			for k in 10:
				var q := p + Vector2(randf_range(-r, r), randf_range(-r, r)) * 0.7
				Vfx.explosion(Vector3(q.x, game.ground_height(q) + 0.3, q.y), 2.0, Color(0.85, 0.75, 0.6))
			for u in game.query_units(p, r):
				if u.alive and game.hostile(u.team, Defs.TEAM_PLAYER):
					u.take_damage(float(a.get("dmg", 500.0)), null)
			game.shake(1.2, Vector3(p.x, 0, p.y))
			Audio.play("explosion", Vector3(p.x, 0, p.y))
		"ai":
			var t: int = a.team
			var ai := AIPlayer.new()
			ai.setup(game, t, game.teams[t].faction, game.config.get("difficulty", "knight"))
			game.ais.append(ai)
		"hero_place":
			var h := _hero()
			if h:
				var p := game.nav.nearest_free(loc(a.at), 8)
				h.position = Vector3(p.x, game.ground_height(p), p.y)
		"remove":
			for e in tagged(a.tag):
				e.take_damage(99999.0, null)
		"possess":
			var l := tagged(a.get("tag", "hero"))
			if not l.is_empty() and l[0] is Unit:
				game.possession.possess(l[0])
		"order":
			for e in tagged(a.tag):
				if e is Unit:
					var u := e as Unit
					if a.get("type", "move") == "attack":
						u.issue({"type": "attack_move", "pos": loc(a.to)})
					else:
						u.issue({"type": "move", "pos": loc(a.to), "arrive": 2.0})
		"win":
			_win()
		"lose":
			_lose(a.get("text", "The mission has failed."))
		"tag_hq":
			var hb := game.hq_of(Defs.TEAM_PLAYER)
			if hb:
				hb.set_meta("tag", a.get("tag", "dome"))
				_flags["spawned_" + a.get("tag", "dome")] = true
		"hq":
			var b := game.place_building(Defs.FACTIONS[game.faction_of(Defs.TEAM_PLAYER)].hq, Defs.TEAM_PLAYER, game.nav.nearest_free(loc(a.at), 14), true)
			Vfx.pillar(b.position, Color(1.0, 0.8, 0.4), 1.4, 6.0, 30.0)


func _spawn(a: Dictionary) -> void:
	var t: int = int(a.get("team", Defs.TEAM_AI))
	var at := loc(a.at)
	var ids: Array = a.ids
	var n := 0
	for id in ids:
		var spot := game.nav.nearest_free(at + Vector2(cos(n * 2.4), sin(n * 2.4)) * (1.2 + n * 0.35), 10)
		var u := game.spawn_unit(id, t, spot)
		n += 1
		if a.has("tag"):
			u.set_meta("tag", a.tag)
			_flags["spawned_" + a.tag] = true
		if a.get("hero", false):
			game.teams[t].hero = u
			if t == Defs.TEAM_PLAYER:
				_flags["spawned_hero"] = true
		if a.has("level"):
			u.gain_xp(Unit.XP_LEVELS[clampi(int(a.level) - 1, 0, Unit.XP_LEVELS.size() - 1)])
		if a.has("speed"):
			u.speed *= float(a.speed)
		if a.has("scale"):
			u.scale = Vector3.ONE * float(a.scale)
			u.max_hp *= float(a.scale) * float(a.scale)
			u.hp = u.max_hp
			u.dmg *= float(a.scale)
			u.radius *= float(a.scale)
		match a.get("order", "attack" if a.do == "wave" else ""):
			"attack":
				var target := loc(a.get("to", "home"))
				u.issue({"type": "attack_move", "pos": target})
			"move":
				u.issue({"type": "move", "pos": loc(a.to), "arrive": 2.0})
			"hold":
				u.issue({"type": "hold"})
	if a.do == "wave" and a.get("warn", true):
		game.notify(a.get("text", "Enemy forces approach!"), Color(1.0, 0.5, 0.4))
		if game.hud:
			game.hud.minimap.ping(at)


func _switch_team(e: Entity, t: int) -> void:
	if e is Unit:
		game.convert_unit(e as Unit, t)
	elif e is Building:
		(e as Building).team = t


func on_bound(u: Unit) -> void:
	if u.team == Defs.TEAM_PLAYER:
		_flags["bound_" + u.def_id] = _flags.get("bound_" + u.def_id, 0) + 1


## Called by Game when a campaign cage breaks.
func on_cage_freed(by_team: int) -> void:
	if by_team == Defs.TEAM_PLAYER:
		_flags.freed = _flags.get("freed", 0) + 1
