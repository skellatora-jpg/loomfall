class_name Building
extends Entity
## Structures: construction, training & research queues, rally points, towers, aether siphons,
## plus neutral world objects (captive cages, unstable mana-crystals).

var size := 4.0
var complete := false
var progress := 0.0
var build_time := 30.0
var queue: Array = []        # {kind:"unit"/"research", id, t, total}
var rally := Vector2.INF
var model: Node3D
var height := 5.0
var atk_timer := 0.0
var fuse := -1.0
var collapse_t := -1.0
var dust_t := 0.0


func setup(p_game: Game, id: String, p_team: int, pos: Vector2, done := true) -> void:
	game = p_game
	def_id = id
	def = Defs.building(id)
	team = p_team
	is_building = true
	size = def.get("size", 4)
	radius = size * 0.5
	max_hp = def.get("hp", 500)
	armor = def.get("armor", 0)
	sight = def.get("sight", 10)
	build_time = def.get("time", 30.0)
	model = ModelFactory.build_building(def.get("model", id), Defs.TEAM_COLORS.get(team, Color.WHITE))
	add_child(model)
	height = {"sanctum": 9.0, "riftkeep": 10.0, "spire": 9.0, "blightspire": 9.0, "obelisk": 6.0,
		"heartwood": 11.0, "thornspire": 8.5, "burrow": 5.5, "sporetower": 7.0, "monolith": 11.0,
		"runetower": 8.0, "songhall": 6.0, "warhall": 6.5, "golemforge": 6.0}.get(id, 5.0)
	position = Vector3(pos.x, game.ground_height(pos), pos.y)
	rotation.y = 0.0
	complete = done
	if done:
		hp = max_hp
		progress = 1.0
	else:
		hp = max_hp * 0.1
		progress = 0.0
		model.position.y = -height * 0.9
	if def_id != "unstable":
		game.nav.block_rect(pos, size * 0.5 - 0.15)
	else:
		game.nav.block_circle(pos, 1.0)


func display_name() -> String:
	return def.get("name", def_id)


func construct(delta: float) -> void:
	if complete:
		return
	var step := delta / build_time
	progress = minf(1.0, progress + step)
	hp = minf(max_hp, hp + max_hp * 0.9 * step)
	model.position.y = -height * 0.9 * (1.0 - progress)
	dust_t -= delta
	if dust_t <= 0.0:
		dust_t = 0.5
		Vfx.dust(position + Vector3(randf_range(-radius, radius), 0.3, randf_range(-radius, radius)))
	if progress >= 1.0:
		complete = true
		model.position.y = 0.0
		Audio.play("complete", position)
		game.on_building_complete(self)


func update(delta: float) -> void:
	flash = maxf(0.0, flash - delta)
	if collapse_t >= 0.0:
		collapse_t += delta
		model.position.y -= delta * 1.5
		model.rotation.z = sin(collapse_t * 20.0) * 0.02
		if collapse_t > 4.0:
			queue_free()
		return
	if fuse >= 0.0:
		fuse += delta
		model.scale = Vector3.ONE * (1.0 + sin(fuse * 30.0) * 0.06 + fuse * 0.15)
		if fuse >= 1.2:
			_detonate()
		return
	if not alive:
		return
	if not complete:
		# Verdant groves grow on their own once seeded (tenders only speed them up)
		if alive and game.faction_of(team) == "verdant":
			construct(delta * 0.6)
		return
	# moonwell: soothing aura for allied units
	var aura: float = def.get("heal_aura", 0.0)
	if aura > 0.0:
		atk_timer -= delta
		if atk_timer <= 0.0:
			atk_timer = 1.0
			for u in game.query_units(p2(), 10.0):
				if u.alive and game.allied(u.team, team) and u.hp < u.max_hp:
					u.heal(aura)
					if randf() < 0.3:
						Vfx.sparks(u.position + Vector3(0, 1.4, 0), Color(0.6, 1.0, 0.8), 3)
	# aether siphon
	var rate: float = def.get("aether", 0.0)
	if rate > 0.0:
		var n := game.crystals_near(p2(), 12.0)
		game.add_res(team, "a", rate * minf(n, 2) * delta * 0.5 * game.income_mult(team))
	# tower attack
	if def.has("attack"):
		atk_timer -= delta
		if atk_timer <= 0.0:
			var a: Dictionary = def.attack
			var t := game.find_enemy(self, a.range)
			if t:
				atk_timer = a.cd
				var dummy_from := position + Vector3(0, height, 0)
				Projectile.fire_from(game, self, dummy_from, t, a.proj, a.dmg * game.team_damage_mult(team), 0.0)
	# training / research
	if not queue.is_empty():
		var q: Dictionary = queue[0]
		if q.kind == "unit" and not q.get("started", false):
			var sup: int = Defs.unit(q.id).get("supply", 1)
			if game.supply_used(team) + sup > game.supply_cap(team):
				if team == Defs.TEAM_PLAYER and not q.get("warned", false):
					q.warned = true
					game.notify("Not enough supply — build more %s." % Defs.building(Defs.FACTIONS[game.faction_of(team)].builds[0]).name, Color(1, 0.5, 0.4))
					Audio.play("error")
				return
			q.started = true
			game.reserve_supply(team, sup)
		var spd := 1.0
		if game.crystals_near(p2(), 14.0) > 0 and game.faction_of(team) == "sun":
			spd = 1.25   # Sun-Crest ley attunement
		q.t += delta * spd * game.build_speed_mult(team)
		if q.t >= q.total:
			queue.pop_front()
			if q.kind == "unit":
				game.reserve_supply(team, -Defs.unit(q.id).get("supply", 1))
				_spawn_unit(q.id)
			else:
				game.complete_research(team, q.id)


func _spawn_unit(id: String) -> void:
	var front := p2() + Vector2(0, radius + 1.5)
	var spot := game.nav.nearest_free(front, 10)
	var u := game.spawn_unit(id, team, spot)
	if rally != Vector2.INF:
		u.issue({"type": "move", "pos": rally})
	elif u.role == "worker" and team == Defs.TEAM_PLAYER:
		var r := game.find_resource(p2(), "gold", 30.0, u)
		if r:
			u.issue({"type": "gather", "target": r})


func can_queue() -> bool:
	return complete and queue.size() < 5


func enqueue(kind: String, id: String) -> bool:
	if not can_queue():
		return false
	var d: Dictionary = Defs.unit(id) if kind == "unit" else Defs.RESEARCH[id]
	var cost: Dictionary = d.get("cost", {})
	if not game.can_afford(team, cost):
		return false
	game.spend(team, cost)
	queue.append({"kind": kind, "id": id, "t": 0.0, "total": d.get("time", 15.0)})
	return true


func cancel_last() -> void:
	if queue.is_empty():
		return
	var q: Dictionary = queue.pop_back()
	var d: Dictionary = Defs.unit(q.id) if q.kind == "unit" else Defs.RESEARCH[q.id]
	game.refund(team, d.get("cost", {}))
	if q.kind == "unit" and q.get("started", false):
		game.reserve_supply(team, -Defs.unit(q.id).get("supply", 1))


func _on_damaged(_dmg: float, src: Entity, _crit: bool) -> void:
	if def_id == "unstable" and fuse < 0.0:
		fuse = 0.0
		hp = max_hp
		alive = true
		if src:
			last_attacker = src
		Audio.play("cast", position, -4.0)
	if team == Defs.TEAM_PLAYER and src:
		game.alert_under_attack(self)


func take_damage(amount: float, src: Entity, crit := false) -> float:
	if def_id == "merchant":
		return 0.0
	if src and is_instance_valid(src) and src is Unit:
		amount *= float(src.def.get("siege", 1.0))
	if def_id == "unstable":
		if fuse < 0.0:
			_on_damaged(amount, src, crit)
		return 0.0
	return super.take_damage(amount, src, crit)


func _detonate() -> void:
	fuse = -1.0
	alive = false
	var r := 7.0
	Vfx.explosion(position + Vector3(0, 1, 0), r, Color(1.0, 0.45, 0.9))
	Audio.play("explosion", position)
	game.shake(0.6, position)
	for e in game.query_units(p2(), r):
		if e.alive:
			e.take_damage(220.0 * (1.0 - e.p2().distance_to(p2()) / (r + 1.0)) + 60.0, null)
			e.knock += (e.p2() - p2()).normalized() * 12.0
	for b in game.buildings.duplicate():
		if b != self and b.alive and b.p2().distance_to(p2()) < r + b.radius:
			b.take_damage(200.0, null)
	game.nav.clear_circle(p2(), 1.0)
	game.remove_building(self)
	queue_free()


func die(killer: Entity) -> void:
	super.die(killer)
	queue.clear()
	collapse_t = 0.0
	Vfx.explosion(position + Vector3(0, 2, 0), radius + 1.0, Color(1.0, 0.7, 0.4))
	Audio.play("explosion", position, -2.0)
	game.nav.block_rect(p2(), size * 0.5 - 0.15, 0)
	game.on_building_destroyed(self, killer)
