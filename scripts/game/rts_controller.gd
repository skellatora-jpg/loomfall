class_name RTSController
extends Node
## High-angle RTS command: camera (pan/edge/zoom/rotate), selection (click/box/double-click),
## control groups, context orders (move/attack/gather/build-assist/rally), attack-move, queued
## waypoints (Shift), formations, building placement ghost, and the command card model.

var game: Game
var focus := Vector3(40, 0, 150)
var dist := 46.0
var yaw := deg_to_rad(-38.0)
var pitch := deg_to_rad(54.0)
var selection: Array = []
var groups := {}
var mode := ""             # "", "attack", "build"
var build_id := ""
var ghost: Node3D
var ghost_mat: StandardMaterial3D
var ghost_ok := false
var drag_start := Vector2.INF
var dragging := false
var mid_drag := false
var last_click_t := 0.0
var last_click_ent: Entity = null
var last_group_t := {}
var cinematic := false
var cin_t := 0.0
var enabled := true
var hover_ent: Entity = null
var _markers: Array = []
var mouse_seen := false   # edge-pan only after the pointer really moved inside the window


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		mouse_seen = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mp: Vector2 = (event as InputEventMouseMotion).position
		if mp.x > 8 and mp.y > 8:
			mouse_seen = true


func setup(g: Game) -> void:
	game = g
	cinematic = g.showcase
	var sp: Vector2 = g.map.spawns[0]
	focus = Vector3(sp.x + 6, 0, sp.y - 6)
	if cinematic:
		dist = 70.0


func _process(delta: float) -> void:
	var rd := delta / maxf(Engine.time_scale, 0.05)   # real delta (ignore hitstop)
	if cinematic:
		cin_t += rd
		var c := Vector2(96, 96)
		var a := cin_t * 0.05
		focus = Vector3(c.x + cos(a) * 30.0, 0, c.y + sin(a) * 30.0)
		yaw = -a - PI * 0.5
		dist = 62.0
		pitch = deg_to_rad(40.0)
		_apply_camera()
		return
	if game.possession.active or game.possession.transitioning:
		return
	if enabled and not game.game_over:
		_pan(rd)
	_apply_camera()
	_update_ghost()
	_update_hover()


func _pan(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT): move.x -= 1
	if Input.is_key_pressed(KEY_RIGHT): move.x += 1
	if Input.is_key_pressed(KEY_UP): move.y -= 1
	if Input.is_key_pressed(KEY_DOWN): move.y += 1
	var vp := get_viewport()
	var mp := vp.get_mouse_position()
	var sz := vp.get_visible_rect().size
	if mouse_seen and game.hud and game.hud.edge_pan_enabled and DisplayServer.window_is_focused() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		if mp.x <= 3: move.x -= 1
		if mp.x >= sz.x - 4: move.x += 1
		if mp.y <= 3: move.y -= 1
		if mp.y >= sz.y - 4: move.y += 1
	if Input.is_key_pressed(KEY_Q) and Input.is_key_pressed(KEY_CTRL):
		pass
	if move != Vector2.ZERO:
		var spd := dist * 1.1
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var right := Vector2(cos(yaw), -sin(yaw))
		var d := (right * move.x + fwd * -move.y).normalized() * spd * delta
		focus.x = clampf(focus.x + d.x, 10, MapGen.SIZE - 10)
		focus.z = clampf(focus.z + d.y, 10, MapGen.SIZE - 10)


func _apply_camera() -> void:
	focus.y = lerpf(focus.y, game.ground_height(Vector2(focus.x, focus.z)), 0.1)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	var cam := game.camera
	cam.global_position = focus + off + game.shake_offset()
	cam.look_at(focus, Vector3.UP)


func camera_transform_for(f: Vector3) -> Transform3D:
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	return Transform3D.IDENTITY.translated(f + off).looking_at(f, Vector3.UP)


func center_on(p: Vector3) -> void:
	focus = Vector3(p.x, p.y, p.z)


# ---------------------------------------------------------------------- picking
func ground_point(screen: Vector2) -> Vector3:
	var cam := game.camera
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := 0.0
	var prev := o
	for i in 400:
		t += 0.5 + t * 0.01
		var p := o + d * t
		if p.y <= game.ground_height(Vector2(p.x, p.z)):
			# refine
			var lo := prev
			var hi := p
			for k in 8:
				var mid := (lo + hi) * 0.5
				if mid.y <= game.ground_height(Vector2(mid.x, mid.z)):
					hi = mid
				else:
					lo = mid
			return hi
		prev = p
	return Vector3(focus.x, 0, focus.z)


func pick_entity(screen: Vector2) -> Entity:
	var cam := game.camera
	var best: Entity = null
	var bd := INF
	for u in game.units:
		if not u.alive or not u.visible:
			continue
		var c: Vector3 = u.position + Vector3(0, 1.0 * u.rig.scale.y, 0)
		if not cam.is_position_in_frustum(c):
			continue
		var sp := cam.unproject_position(c)
		var depth := cam.global_position.distance_to(c)
		var r := clampf(900.0 / depth * u.radius * 1.6, 14.0, 80.0)
		var d := sp.distance_to(screen)
		if d < r and d < bd:
			bd = d
			best = u
	if best:
		return best
	var gp := ground_point(screen)
	for b in game.buildings:
		if not b.alive or not b.visible:
			continue
		var bp = b.p2()
		if absf(gp.x - bp.x) <= b.radius + 0.3 and absf(gp.z - bp.y) <= b.radius + 0.3:
			return b
		var sp := cam.unproject_position(b.position + Vector3(0, b.height * 0.5, 0))
		if sp.distance_to(screen) < 40.0:
			return b
	return null


func pick_resource(screen: Vector2) -> ResNode:
	var gp := ground_point(screen)
	var g2 := Vector2(gp.x, gp.z)
	var best: ResNode = null
	var bd := INF
	for r in game.resources:
		if not r.alive:
			continue
		var d = r.pos.distance_to(g2)
		if d < r.radius + 1.2 and d < bd:
			bd = d
			best = r
	return best


func _update_hover() -> void:
	if game.hud == null or game.hud.mouse_over_ui():
		hover_ent = null
		return
	hover_ent = pick_entity(get_viewport().get_mouse_position())


# ---------------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if cinematic or not enabled or game.game_over:
		return
	if game.possession.active or game.possession.transitioning:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					dist = clampf(dist * 0.9, 16.0, 85.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					dist = clampf(dist * 1.1, 16.0, 85.0)
			MOUSE_BUTTON_MIDDLE:
				mid_drag = mb.pressed
			MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if mode == "build":
						_place_building(mb.shift_pressed)
					elif mode == "attack":
						_attack_move_click(mb.position, mb.shift_pressed)
					else:
						drag_start = mb.position
						dragging = false
				else:
					if drag_start != Vector2.INF:
						if dragging:
							_box_select(drag_start, mb.position, mb.shift_pressed)
						else:
							_click_select(mb.position, mb.shift_pressed, mb.double_click)
					drag_start = Vector2.INF
					dragging = false
			MOUSE_BUTTON_RIGHT:
				if mb.pressed:
					if mode != "":
						cancel_mode()
					else:
						_right_click(mb.position, mb.shift_pressed)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if drag_start != Vector2.INF and mm.position.distance_to(drag_start) > 8.0:
			dragging = true
		if mid_drag:
			yaw -= mm.relative.x * 0.006
			pitch = clampf(pitch + mm.relative.y * 0.004, deg_to_rad(30), deg_to_rad(75))
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event as InputEventKey)


func _key(k: InputEventKey) -> void:
	var code := k.keycode
	if code >= KEY_1 and code <= KEY_9:
		var n := code - KEY_0
		if k.ctrl_pressed:
			groups[n] = selection.duplicate()
			game.notify("Control group %d set." % n, Color(0.8, 0.9, 1.0))
		else:
			if groups.has(n):
				var g: Array = groups[n].filter(func(e): return is_instance_valid(e) and e.alive)
				if k.shift_pressed:
					for e in g:
						if not selection.has(e):
							selection.append(e)
					_set_selection(selection)
				else:
					_set_selection(g)
				var now := Time.get_ticks_msec() / 1000.0
				if now - last_group_t.get(n, -9.0) < 0.4 and not g.is_empty():
					center_on(g[0].position)
				last_group_t[n] = now
		return
	match code:
		KEY_ESCAPE:
			if mode != "":
				cancel_mode()
			else:
				game.hud.toggle_pause()
			return
		KEY_SPACE, KEY_HOME:
			if not selection.is_empty():
				center_on(selection[0].position)
			else:
				var h: Unit = game.teams[Defs.TEAM_PLAYER].hero
				if h and is_instance_valid(h) and h.alive:
					center_on(h.position)
			return
		KEY_P:
			possess_random()
			return
		KEY_F1:
			select_hero()
			return
		KEY_PERIOD:
			select_idle_worker()
			return
		KEY_PAGEUP:
			yaw += 0.2
			return
		KEY_PAGEDOWN:
			yaw -= 0.2
			return
	# command card grid hotkeys
	var grid := {KEY_Q: 0, KEY_W: 1, KEY_E: 2, KEY_R: 3, KEY_A: 4, KEY_S: 5, KEY_D: 6, KEY_F: 7, KEY_Z: 8, KEY_X: 9, KEY_C: 10, KEY_V: 11}
	if grid.has(code):
		var slot: int = grid[code]
		for c in command_card():
			if c.slot == slot:
				if c.enabled:
					c.action.call()
					Audio.play("click", Vector3.INF, -6.0)
				else:
					Audio.play("error", Vector3.INF, -10.0)
				return


# ---------------------------------------------------------------------- selection
func _set_selection(list: Array) -> void:
	for e in selection:
		if is_instance_valid(e):
			e.set_selected(false)
	selection = []
	for e in list:
		if is_instance_valid(e) and e.alive:
			selection.append(e)
			e.set_selected(true)
	if game.hud:
		game.hud.on_selection_changed()


func on_unit_removed(e: Entity) -> void:
	if selection.has(e):
		selection.erase(e)
		if game.hud:
			game.hud.on_selection_changed()


func _click_select(p: Vector2, shift: bool, dbl: bool) -> void:
	var e := pick_entity(p)
	if e == null:
		if not shift:
			_set_selection([])
		return
	var now := Time.get_ticks_msec() / 1000.0
	if (dbl or (now - last_click_t < 0.35 and last_click_ent == e)) and e.team == Defs.TEAM_PLAYER and not e.is_building:
		var same := []
		for u in game.units:
			if u.alive and u.team == Defs.TEAM_PLAYER and u.def_id == e.def_id and game.is_on_screen(u.position):
				same.append(u)
		_set_selection(same)
	elif shift and e.team == Defs.TEAM_PLAYER:
		var s := selection.duplicate()
		if s.has(e):
			s.erase(e)
			e.set_selected(false)
		else:
			s.append(e)
		_set_selection(s)
	else:
		_set_selection([e])
	last_click_t = now
	last_click_ent = e
	if e.team == Defs.TEAM_PLAYER and not e.is_building:
		Audio.play("click", Vector3.INF, -8.0)


func _box_select(a: Vector2, b: Vector2, shift: bool) -> void:
	var r := Rect2(a, Vector2.ZERO).expand(b)
	var picked := []
	for u in game.units:
		if u.alive and u.team == Defs.TEAM_PLAYER:
			var c: Vector3 = u.position + Vector3(0, 1.0, 0)
			if game.camera.is_position_in_frustum(c) and r.has_point(game.camera.unproject_position(c)):
				picked.append(u)
	# prefer army over workers (BFME-style)
	var army := picked.filter(func(u): return u.role != "worker")
	if not army.is_empty():
		picked = army
	if shift:
		for e in selection:
			if not picked.has(e):
				picked.append(e)
	if picked.is_empty() and not shift:
		_set_selection([])
		return
	_set_selection(picked)


func select_hero() -> void:
	var h: Unit = game.teams[Defs.TEAM_PLAYER].hero
	if h and is_instance_valid(h) and h.alive:
		_set_selection([h])
		center_on(h.position)


func select_idle_worker() -> void:
	for u in game.units:
		if u.alive and u.team == Defs.TEAM_PLAYER and u.role == "worker" and u.order.is_empty():
			_set_selection([u])
			center_on(u.position)
			return
	game.notify("No idle workers.", Color(0.8, 0.8, 0.8))


func own_units() -> Array:
	return selection.filter(func(e): return is_instance_valid(e) and e.alive and e.team == Defs.TEAM_PLAYER and not e.is_building)


func own_buildings() -> Array:
	return selection.filter(func(e): return is_instance_valid(e) and e.alive and e.team == Defs.TEAM_PLAYER and e.is_building)


func primary() -> Entity:
	if selection.is_empty():
		return null
	var best: Entity = selection[0]
	var pr := -1
	for e in selection:
		if not is_instance_valid(e):
			continue
		var p := 0
		if e is Unit:
			p = {"hero": 5, "caster": 3, "ranged": 3, "melee": 4, "worker": 1}.get(e.role, 2)
		else:
			p = 2
		if e.team != Defs.TEAM_PLAYER:
			p -= 10
		if p > pr:
			pr = p
			best = e
	return best


# ---------------------------------------------------------------------- orders
func _right_click(p: Vector2, shift: bool) -> void:
	var units := own_units()
	var gp := ground_point(p)
	var g2 := Vector2(gp.x, gp.z)
	if units.is_empty():
		for b in own_buildings():
			b.rally = g2
			_marker(gp, Color(0.4, 1.0, 0.5))
		return
	var e := pick_entity(p)
	if e and e.team != Defs.TEAM_PLAYER:
		for u in units:
			u.issue({"type": "attack", "target": e}, shift)
		_marker(e.position, Color(1.0, 0.3, 0.3))
		Audio.play("click", Vector3.INF, -8.0)
		return
	if e and e is Building and e.team == Defs.TEAM_PLAYER and not e.complete:
		for u in units:
			if u.role == "worker":
				u.issue({"type": "build", "target": e}, shift)
			else:
				u.issue({"type": "move", "pos": g2}, shift)
		_marker(e.position, Color(0.4, 1.0, 0.5))
		return
	var r := pick_resource(p)
	if r and r.type != "crystal":
		var any_worker := false
		for u in units:
			if u.role == "worker":
				var tgt := r
				if r.type == "timber" and r.workers >= 1:
					var alt := game.find_resource(r.pos, "timber", 8.0, u)
					if alt:
						tgt = alt
				u.issue({"type": "gather", "target": tgt}, shift)
				any_worker = true
		if any_worker:
			_marker(r.pos3(), Color(1.0, 0.85, 0.4))
			_move_group(units.filter(func(u): return u.role != "worker"), g2, shift)
			return
	elif r and r.type == "crystal":
		if units.any(func(u): return u.role == "worker"):
			game.notify("Ley-Crystals can't be mined directly — build a %s nearby to siphon Aether." % Defs.building(Defs.FACTIONS[game.faction_of(Defs.TEAM_PLAYER)].builds[2]).name, Color(0.6, 1.0, 1.0))
	_move_group(units, g2, shift)
	_marker(gp, Color(0.4, 1.0, 0.5))


func _move_group(units: Array, dest: Vector2, shift: bool, kind := "move") -> void:
	if units.is_empty():
		return
	if units.size() == 1:
		units[0].issue({"type": kind, "pos": game.nav.nearest_free(dest, 8)}, shift)
		return
	var centroid := Vector2.ZERO
	for u in units:
		centroid += u.p2()
	centroid /= units.size()
	var fwd := (dest - centroid)
	fwd = fwd.normalized() if fwd.length() > 0.5 else Vector2(0, -1)
	var right := Vector2(-fwd.y, fwd.x)
	# melee & heroes in front, ranged/casters behind, workers last
	var order := units.duplicate()
	order.sort_custom(_role_sort)
	var cols := clampi(int(ceil(sqrt(units.size() * 2.0))), 2, 14)
	var spacing := 1.7
	var slots := []
	for i in order.size():
		var row := i / cols
		var col := i % cols
		var in_row := mini(cols, order.size() - row * cols)
		var x := (col - (in_row - 1) * 0.5) * spacing
		slots.append(dest + right * x - fwd * row * spacing * 1.1)
	for i in order.size():
		var s: Vector2 = game.nav.nearest_free(slots[i], 6)
		order[i].issue({"type": kind, "pos": s, "arrive": 0.5}, shift)


const ROLE_RANK := {"hero": 0, "melee": 1, "ranged": 2, "caster": 3, "worker": 4}


func _role_sort(a, b) -> bool:
	return ROLE_RANK.get(a.role, 2) < ROLE_RANK.get(b.role, 2)


func _attack_move_click(p: Vector2, shift: bool) -> void:
	var e := pick_entity(p)
	var units := own_units()
	if e and e.team != Defs.TEAM_PLAYER:
		for u in units:
			u.issue({"type": "attack", "target": e}, shift)
		_marker(e.position, Color(1.0, 0.3, 0.3))
	else:
		var gp := ground_point(p)
		_move_group(units, Vector2(gp.x, gp.z), shift, "attack_move")
		_marker(gp, Color(1.0, 0.3, 0.3))
	if not shift:
		cancel_mode()


func _marker(p: Vector3, c: Color) -> void:
	Vfx.ring(p, 1.4, c, 0.4)


func cancel_mode() -> void:
	mode = ""
	build_id = ""
	if ghost:
		ghost.queue_free()
		ghost = null
	if game.hud:
		game.hud.set_cursor_mode("")


# ---------------------------------------------------------------------- building
func start_build_mode(id: String) -> void:
	var d := Defs.building(id)
	if d.get("tier", 1) > 1 and not game.has_research(Defs.TEAM_PLAYER, "tier2"):
		game.notify("Requires Tier II.", Color(1, 0.5, 0.4))
		Audio.play("error")
		return
	if not game.can_afford(Defs.TEAM_PLAYER, d.cost):
		game.notify("Not enough resources for %s." % d.name, Color(1, 0.5, 0.4))
		Audio.play("error")
		return
	cancel_mode()
	mode = "build"
	build_id = id
	ghost = ModelFactory.build_building(d.model, Defs.TEAM_COLORS[Defs.TEAM_PLAYER])
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.albedo_color = Color(0.4, 1.0, 0.5, 0.45)
	for c in ghost.get_children():
		if c is GeometryInstance3D:
			c.material_override = ghost_mat
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(ghost)
	game.hud.set_cursor_mode("build")


func _update_ghost() -> void:
	if mode != "build" or ghost == null:
		return
	var gp := ground_point(get_viewport().get_mouse_position())
	var p := Vector2(round(gp.x), round(gp.z))
	ghost.position = Vector3(p.x, game.ground_height(p), p.y)
	ghost_ok = game.valid_placement(Defs.TEAM_PLAYER, build_id, p)
	ghost_mat.albedo_color = Color(0.4, 1.0, 0.5, 0.45) if ghost_ok else Color(1.0, 0.3, 0.3, 0.45)


func _place_building(shift: bool) -> void:
	if not ghost_ok:
		Audio.play("error")
		var d := Defs.building(build_id)
		if d.get("near_crystal", false):
			game.notify("Must be placed within 12 m of Ley-Crystals.", Color(1, 0.5, 0.4))
		else:
			game.notify("Can't build there.", Color(1, 0.5, 0.4))
		return
	var d := Defs.building(build_id)
	if not game.can_afford(Defs.TEAM_PLAYER, d.cost):
		game.notify("Not enough resources.", Color(1, 0.5, 0.4))
		Audio.play("error")
		cancel_mode()
		return
	var p := Vector2(ghost.position.x, ghost.position.z)
	var b := game.place_building(build_id, Defs.TEAM_PLAYER, p)
	var workers := own_units().filter(func(u): return u.role == "worker")
	if workers.is_empty():
		cancel_mode()
		return
	# nearest worker builds (all selected workers if shift)
	workers.sort_custom(func(a, c): return a.p2().distance_to(p) < c.p2().distance_to(p))
	if shift:
		for w in workers:
			w.issue({"type": "build", "target": b})
	else:
		workers[0].issue({"type": "build", "target": b})
	_marker(ghost.position, Color(0.4, 1.0, 0.5))
	cancel_mode()


# ---------------------------------------------------------------------- command card
## Returns an Array of {slot, label, hotkey, icon (model id or ""), glyph, tooltip, enabled, action, cost, cd, active}
func command_card() -> Array:
	var out := []
	var p := primary()
	if p == null or p.team != Defs.TEAM_PLAYER:
		return out
	var keys := ["Q", "W", "E", "R", "A", "S", "D", "F", "Z", "X", "C", "V"]
	if p is Unit:
		var u := p as Unit
		out.append(_cmd(4, "Attack", "A", "", "sword", "Attack-move: units engage any enemy on the way.", true, func(): set_attack_mode()))
		out.append(_cmd(5, "Stop", "S", "", "stop", "Halt all orders.", true, _cmd_stop))
		out.append(_cmd(6, "Hold", "D", "", "shield", "Hold position: attack only what comes in range.", true, _cmd_hold))
		out.append(_cmd(7, "Possess", "F", "", "eye", "Descend into this soldier's boots (3rd-person). WASD move, mouse aim, LMB attack, RMB block/parry, Space jump, Shift roll, 1-4 abilities. F / Esc to return.", true, func(): game.possession.possess(u)))
		if u.role == "worker":
			var f: Dictionary = Defs.FACTIONS[game.faction_of(Defs.TEAM_PLAYER)]
			var bslots := [0, 1, 2, 3, 8]
			for i in f.builds.size():
				var bid: String = f.builds[i]
				var bd := Defs.building(bid)
				var en = game.can_afford(Defs.TEAM_PLAYER, bd.cost) and (bd.get("tier", 1) == 1 or game.has_research(Defs.TEAM_PLAYER, "tier2"))
				var tip: String = "[b]%s[/b]\n%s\n[color=#ffd27a]%s[/color]" % [bd.name, bd.desc, Defs.cost_text(bd.cost)]
				if bd.get("tier", 1) > 1 and not game.has_research(Defs.TEAM_PLAYER, "tier2"):
					tip += "\n[color=#ff8070]Requires Tier II[/color]"
				var c := _cmd(bslots[i], bd.name, keys[bslots[i]], "b:" + bid, "", tip, en, func(): start_build_mode(bid))
				c.cost = bd.cost
				out.append(c)
		else:
			for i in mini(4, u.abilities.size()):
				var ab: String = u.abilities[i]
				var info: Dictionary = Defs.ABILITIES[ab]
				var lv: int = info.get("level", 1)
				var locked := u.is_hero and u.level < lv
				var tip: String = "[b]%s[/b]\n%s\n[color=#9fe8ff]Cooldown %ds%s[/color]" % [info.name, info.desc, int(info.cd), ("  ·  %d mana" % info.mana) if info.get("mana", 0) > 0 else ""]
				var c := _cmd(i, info.name, keys[i], "", info.glyph, tip, u.ability_ready(ab) and not locked, func(): cast_ability(ab))
				c.cd = clampf(u.ability_cd.get(ab, 0.0) / info.cd, 0.0, 1.0)
				c.locked = locked
				out.append(c)
	else:
		var b := p as Building
		if not b.complete:
			out.append(_cmd(11, "Cancel", "V", "", "stop", "Cancel construction (75% refund).", true, func(): _cancel_construction(b)))
			return out
		var trains: Array = b.def.get("trains", [])
		for i in mini(4, trains.size()):
			var id: String = trains[i]
			var ud := Defs.unit(id)
			var tier_ok: bool = ud.get("tier", 1) == 1 or game.has_research(Defs.TEAM_PLAYER, "tier2")
			var tip: String = "[b]%s[/b]\n%s\n[color=#ffd27a]%s[/color]  ·  Supply %d\n[color=#c8d0e0]HP %d · Dmg %d · Armour %d · Range %.0f[/color]" % [ud.name, ud.desc, Defs.cost_text(ud.cost), ud.supply, ud.hp, ud.dmg, ud.armor, ud.range]
			if not tier_ok:
				tip += "\n[color=#ff8070]Requires Tier II[/color]"
			var c := _cmd(i, ud.name, keys[i], "u:" + id, "", tip, tier_ok and b.can_queue() and game.can_afford(Defs.TEAM_PLAYER, ud.cost), func(): _train(b, id))
			c.cost = ud.cost
			out.append(c)
		var research: Array = b.def.get("research", [])
		for i in mini(3, research.size()):
			var rid: String = research[i]
			var rd: Dictionary = Defs.RESEARCH[rid]
			var done := game.has_research(Defs.TEAM_PLAYER, rid) or game.research_queued(Defs.TEAM_PLAYER, rid)
			var tip: String = "[b]%s[/b]\n%s\n[color=#ffd27a]%s[/color]" % [rd.name, rd.desc, Defs.cost_text(rd.cost)]
			if done:
				tip += "\n[color=#9fe8ff]Researched / in progress[/color]"
			var c := _cmd(8 + i, rd.name, keys[8 + i], "", "rune" if rid != "tier2" else "crown", tip, not done and b.can_queue() and game.can_afford(Defs.TEAM_PLAYER, rd.cost), func(): _research(b, rid))
			c.cost = rd.cost
			out.append(c)
		if not b.queue.is_empty():
			out.append(_cmd(11, "Cancel", "V", "", "stop", "Cancel the last item in the queue (full refund).", true, func(): b.cancel_last()))
	return out


func _cmd(slot: int, label: String, hotkey: String, icon: String, glyph: String, tip: String, en: bool, action: Callable) -> Dictionary:
	return {"slot": slot, "label": label, "hotkey": hotkey, "icon": icon, "glyph": glyph, "tooltip": tip, "enabled": en, "action": action, "cost": {}, "cd": 0.0, "locked": false}


func _cmd_stop() -> void:
	for x in own_units():
		x.stop()


func _cmd_hold() -> void:
	for x in own_units():
		x.issue({"type": "hold"})


func set_attack_mode() -> void:
	if own_units().is_empty():
		return
	mode = "attack"
	game.hud.set_cursor_mode("attack")


func _train(b: Building, id: String) -> void:
	var targets := own_buildings().filter(func(x): return x.def_id == b.def_id)
	targets.sort_custom(func(a, c): return a.queue.size() < c.queue.size())
	for t in targets:
		if t.enqueue("unit", id):
			Audio.play("click", Vector3.INF, -6.0)
			return
	game.notify("Can't train: check resources and queue.", Color(1, 0.5, 0.4))
	Audio.play("error")


func _research(b: Building, id: String) -> void:
	if not b.enqueue("research", id):
		game.notify("Not enough resources.", Color(1, 0.5, 0.4))
		Audio.play("error")


func _cancel_construction(b: Building) -> void:
	var d: Dictionary = b.def.cost
	for k in d:
		game.add_res(Defs.TEAM_PLAYER, k, d[k] * 0.75)
	b.alive = false
	game.nav.block_rect(b.p2(), b.size * 0.5 - 0.15, 0)
	game.buildings.erase(b)
	on_unit_removed(b)
	b.queue_free()


func cast_ability(ab: String) -> void:
	var gp := ground_point(get_viewport().get_mouse_position())
	var casted := false
	for u in own_units():
		if ab in u.abilities and u.ability_ready(ab):
			var aim = Vector2(gp.x, gp.z) - u.p2()
			if game.hud and game.hud.mouse_over_ui():
				var t := game.find_enemy(u, 14.0)
				aim = (t.p2() - u.p2()) if t else Vector2.ZERO
			if Abilities.cast(u, ab, aim):
				casted = true
			if u.is_hero:
				break
	if not casted:
		Audio.play("error", Vector3.INF, -8.0)


func possess_random() -> void:
	# prefer a frontline soldier: closest army unit to any enemy
	var best: Unit = null
	var bd := INF
	var cands := []
	for u in game.units:
		if u.alive and u.team == Defs.TEAM_PLAYER and u.role != "worker":
			cands.append(u)
	if cands.is_empty():
		for u in game.units:
			if u.alive and u.team == Defs.TEAM_PLAYER:
				cands.append(u)
	if cands.is_empty():
		return
	for u in cands:
		var e := game.find_enemy(u, 30.0)
		if e:
			var d: float = u.dist_to(e) + randf() * 4.0
			if d < bd:
				bd = d
				best = u
	if best == null:
		best = cands[randi() % cands.size()]
	game.possession.possess(best)
