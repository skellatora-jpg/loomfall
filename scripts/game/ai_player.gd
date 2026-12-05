class_name AIPlayer
extends RefCounted
## Skirmish AI state machine: ECONOMY -> MASS_ARMY -> ATTACK, with DEFEND interrupts,
## supply management, build order, tech, hero autocast and creep hunting.

enum State { ECONOMY, MASS_ARMY, ATTACK, DEFEND }

var game: Game
var team := 2
var faction := "abyss"
var diff := {}
var state := State.ECONOMY
var think_t := 2.0
var wave := 0
var attack_target := Vector2.INF
var build_order: Array = []
var creep_t := 90.0
var state_name := "Economy"
var fails := 0


func setup(g: Game, p_team: int, p_faction: String, difficulty: String) -> void:
	game = g
	team = p_team
	faction = p_faction
	diff = Defs.DIFFICULTY[difficulty]
	var f: Dictionary = Defs.FACTIONS[faction]
	var b: Array = f.builds
	# build order: supply, barracks, siphon, supply, tower, barracks2, tier2, T2 building, supply...
	build_order = [b[0], b[1], b[2], b[0], b[3], b[1], "tier2", b[4], b[0], b[0], b[3], b[0], b[0]]


func update(delta: float) -> void:
	think_t -= delta
	if think_t > 0.0:
		return
	think_t = diff.think
	if game.teams.has(team) and game.teams[team].get("eliminated", false):
		return
	var hq := game.hq_of(team)
	if hq == null:
		return
	_economy(hq)
	_build(hq)
	_train()
	_military(hq)


func _units() -> Array:
	return game.units_of(team)


func _army() -> Array:
	var out := []
	for u in _units():
		if u.role != "worker" and not u.possessed:
			out.append(u)
	return out


func _economy(hq: Building) -> void:
	var workers := []
	for u in _units():
		if u.role == "worker":
			workers.append(u)
	if workers.size() < int(diff.workers) and hq.queue.size() < 2:
		hq.enqueue("unit", Defs.FACTIONS[faction].worker)
	# assign idle workers. ratio gold 50% / timber 35% / stone 15%
	var counts := {"gold": 0, "timber": 0, "stone": 0}
	for w in workers:
		if w.order.get("type", "") == "gather" and w.res_target:
			counts[w.res_target.type] += 1
	for w in workers:
		if w.order.is_empty():
			var total: int = maxi(1, workers.size())
			var want := "gold"
			if counts.timber < total * 0.35:
				want = "timber"
			if counts.gold < total * 0.45:
				want = "gold"
			elif counts.stone < total * 0.15:
				want = "stone"
			var r := game.find_resource(hq.p2(), want, 60.0, w)
			if r == null:
				r = game.find_resource(hq.p2(), "gold", 80.0, w)
			if r:
				w.issue({"type": "gather", "target": r})
				counts[r.type] += 1


func _build(hq: Building) -> void:
	var f: Dictionary = Defs.FACTIONS[faction]
	# emergency supply
	if game.supply_cap(team) - game.supply_used(team) < 5 and game.supply_cap(team) < 150 and not _building_in_progress(f.builds[0]):
		_try_build(hq, f.builds[0])
		return
	if build_order.is_empty():
		return
	var next: String = build_order[0]
	if next == "tier2":
		if game.has_research(team, "tier2"):
			build_order.pop_front()
			return
		if hq.queue.is_empty() and game.can_afford(team, Defs.RESEARCH.tier2.cost):
			hq.enqueue("research", "tier2")
			build_order.pop_front()
		return
	if Defs.building(next).get("tier", 1) > 1 and not game.has_research(team, "tier2"):
		return
	if game.can_afford(team, Defs.building(next).cost):
		if _try_build(hq, next):
			build_order.pop_front()
			fails = 0
		else:
			fails += 1
			if fails > 4:
				build_order.pop_front()
				fails = 0


func _building_in_progress(id: String) -> bool:
	for b in game.buildings:
		if b.team == team and b.def_id == id and not b.complete:
			return true
	return false


func _try_build(hq: Building, id: String) -> bool:
	var d := Defs.building(id)
	if not game.can_afford(team, d.cost):
		return false
	var spot := game.find_build_spot(team, id, hq.p2())
	if spot == Vector2.INF:
		if OS.get_cmdline_user_args().has("--autotest"):
			print("[ai %d] no spot for %s" % [team, id])
		return false
	var worker: Unit = null
	var bd := INF
	for u in _units():
		if u.role == "worker" and u.order.get("type", "") != "build":
			var dd = u.p2().distance_to(spot)
			if dd < bd:
				bd = dd
				worker = u
	if worker == null:
		return false
	var b := game.place_building(id, team, spot)
	if b:
		worker.issue({"type": "build", "target": b})
		return true
	return false


func _train() -> void:
	var tier2 := game.has_research(team, "tier2")
	for b in game.buildings:
		if b.team != team or not b.complete or b.def.get("hq", false):
			continue
		var trains: Array = b.def.get("trains", [])
		if trains.is_empty():
			continue
		if b.queue.size() >= 2:
			continue
		# research upgrades once rich
		for r in b.def.get("research", []):
			if not game.has_research(team, r) and not game.research_queued(team, r) and game.can_afford(team, Defs.RESEARCH[r].cost) and game.res(team, "g") > 500:
				b.enqueue("research", r)
		var options := []
		for t in trains:
			if Defs.unit(t).get("tier", 1) > 1 and not tier2:
				continue
			options.append(t)
		if options.is_empty():
			continue
		var pick: String = options[randi() % options.size()]
		# keep a melee-heavy mix
		if randf() < 0.45:
			pick = options[0]
		if game.can_afford(team, Defs.unit(pick).cost):
			b.enqueue("unit", pick)
	# revive hero handled by game


func _military(hq: Building) -> void:
	var army := _army()
	var threat := game.enemy_near_base(team, 30.0)
	if threat != null:
		state = State.DEFEND
		state_name = "Defend"
		for u in army:
			if u.order.get("type", "") != "attack_move" or u.order.pos.distance_to(threat.p2()) > 8.0:
				u.issue({"type": "attack_move", "pos": threat.p2()})
		return
	match state:
		State.DEFEND:
			state = State.MASS_ARMY
			for u in army:
				u.issue({"type": "move", "pos": hq.p2() + Vector2(randf_range(-8, 8), randf_range(-8, 8)) + (Vector2(96, 96) - hq.p2()).normalized() * 14.0})
		State.ECONOMY, State.MASS_ARMY:
			state_name = "Massing army (%d/%d)" % [army.size(), _wave_size()]
			state = State.MASS_ARMY
			creep_t -= diff.think
			if army.size() >= _wave_size():
				state = State.ATTACK
				wave += 1
				var tgt := game.nearest_enemy_hq(team, hq.p2())
				attack_target = tgt.p2() if tgt else Vector2(96, 96)
				for u in army:
					u.issue({"type": "attack_move", "pos": attack_target})
				game.on_ai_attack(team)
			elif creep_t <= 0.0 and army.size() >= 5:
				creep_t = 120.0
				var camp := game.nearest_creep_camp(hq.p2())
				if camp != Vector2.INF:
					for u in army:
						u.issue({"type": "attack_move", "pos": camp})
			else:
				# rally idle army in front of base
				for u in army:
					if u.order.is_empty() and u.p2().distance_to(hq.p2()) > 30.0 and u.target == null:
						u.issue({"type": "move", "pos": hq.p2() + (Vector2(96, 96) - hq.p2()).normalized() * 14.0})
		State.ATTACK:
			state_name = "Attacking (wave %d)" % wave
			if army.size() < 3:
				state = State.MASS_ARMY
				return
			var tgt_b := game.nearest_enemy_building(team, army[0].p2())
			if tgt_b:
				attack_target = tgt_b.p2()
			for u in army:
				if u.order.is_empty():
					u.issue({"type": "attack_move", "pos": attack_target})


func _wave_size() -> int:
	return int(diff.wave) + wave * 2
