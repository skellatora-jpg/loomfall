class_name Unit
extends Entity
## A unit: RTS orders (move/attack/attack-move/gather/build/hold/interact), crowd steering,
## melee & ranged combat with block/parry, creep leashing, wildlife fleeing, hero levelling,
## and hooks for 3rd-person possession.

const CARRY := {"gold": 10, "timber": 10, "stone": 8}
const GATHER_RATE := {"gold": 2.6, "timber": 2.2, "stone": 1.8}
const XP_LEVELS := [0, 200, 500, 900, 1400, 2000, 2700, 3500, 4400, 5400]

var rig: UnitRig
var role := "melee"
var speed := 4.5
var dmg := 10.0
var atk_range := 1.4
var atk_cd := 1.2
var proj := ""
var splash := 0.0
var has_shield := false
var abilities: Array = []
var ability_cd := {}

var orders: Array = []
var order: Dictionary = {}
var path := PackedVector2Array()
var path_i := 0
var path_goal := Vector2.INF
var path_timer := 0.0
var vel := Vector2.ZERO
var knock := Vector2.ZERO
var move_speed_now := 0.0

var target: Entity = null
var atk_timer := 0.0
var swing_t := -1.0
var swing_dur := 0.6
var swing_hit_done := false
var swing_target: Entity = null
var scan_timer := 0.0
var anim_lock := 0.0
var lock_anim := ""

# economy
var carry_type := ""
var carry := 0.0
var res_target: ResNode = null
var gather_phase := ""
var build_target = null

# status
var stun := 0.0
var slow_t := 0.0
var slow_amt := 0.0
var dmg_buff := 1.0
var dmg_buff_t := 0.0
var haste := 1.0
var haste_t := 0.0
var blocking := false
var parry_window := 0.0
var stagger_t := 0.0
var dash_vel := Vector2.ZERO
var dash_t := 0.0
var blind_t := 0.0
var speed_boost_t := 0.0
var is_summon := false
var summon_t := 0.0
var burn_dps := 0.0
var burn_t := 0.0
var burn_tick := 0.0
var armor_shred := 0.0
var shred_t := 0.0

# creeps & wildlife
var home := Vector2.ZERO
var leash := 0.0
var returning := false
var passive := false
var flee_t := 0.0
var wander_t := 0.0

# heroes
var is_hero := false
var level := 1
var xp := 0
var mana := 0.0
var max_mana := 0.0
var inventory: Array = []
var bonus_dmg := 0.0
var bonus_armor := 0.0

# possession / physics
var possessed := false
var y_vel := 0.0
var airborne := false
var ground_y := 0.0
var death_t := 0.0
var stuck_t := 0.0
var last_pos := Vector2.ZERO
var idle_t := 0.0
var step_t := 0.0
var combo := 0
var _last_hit := 0.0
var visible_t := 0.0


func setup(p_game: Game, id: String, p_team: int, pos: Vector2) -> void:
	game = p_game
	def_id = id
	def = Defs.unit(id)
	team = p_team
	role = def.get("role", "melee")
	max_hp = def.get("hp", 100)
	hp = max_hp
	armor = def.get("armor", 0)
	speed = def.get("speed", 4.5)
	dmg = def.get("dmg", 10)
	atk_range = def.get("range", 1.4)
	atk_cd = def.get("cd", 1.2)
	proj = def.get("proj", "")
	splash = def.get("splash", 0.0)
	sight = def.get("sight", 12)
	radius = def.get("radius", 0.5)
	has_shield = def.get("shield", false)
	abilities = def.get("abilities", []).duplicate()
	passive = def.get("passive", false)
	is_hero = role == "hero"
	if is_hero:
		max_mana = def.get("mana", 200)
		mana = max_mana * 0.6
	rig = ModelFactory.build_unit(def.get("model", "human_knight"), Defs.TEAM_COLORS.get(team, Color.WHITE))
	add_child(rig)
	if def.has("scale"):
		scale = Vector3.ONE * float(def.scale)
	if def.get("flying", false):
		rig.position.y = 1.7
	position = Vector3(pos.x, game.ground_height(pos), pos.y)
	home = pos
	last_pos = pos
	scan_timer = randf() * 0.5
	rotation.y = randf() * TAU


# ------------------------------------------------------------------ orders
func issue(o: Dictionary, queue := false) -> void:
	if not alive:
		return
	if not queue:
		orders.clear()
		order = {}
		_clear_order_state()
	orders.append(o)
	if order.is_empty():
		_next_order()


func _clear_order_state() -> void:
	target = null
	path = PackedVector2Array()
	path_goal = Vector2.INF
	if res_target:
		res_target.workers = max(0, res_target.workers - 1)
	res_target = null
	gather_phase = ""
	build_target = null
	returning = false


func _next_order() -> void:
	if orders.is_empty():
		order = {}
		return
	order = orders.pop_front()
	match order.type:
		"attack":
			target = order.target
		"gather":
			res_target = order.target
			if res_target:
				res_target.workers += 1
			gather_phase = "to_res"
			if carry > 0 and carry_type != res_target.type:
				gather_phase = "to_drop"
		"build":
			build_target = order.target


func _finish_order() -> void:
	_clear_order_state()
	_next_order()


func stop() -> void:
	orders.clear()
	order = {}
	_clear_order_state()


# ------------------------------------------------------------------ update
func update(delta: float) -> void:
	if not alive:
		_update_dead(delta)
		return
	_tick_status(delta)
	if not alive:
		return
	if possessed:
		_update_anim(delta)
		return
	if stun > 0.0:
		rig.set_anim("dazed")
		_update_anim(delta)
		_apply_knock(delta)
		return
	if dash_t > 0.0:
		dash_t -= delta
		_try_move(p2() + dash_vel * delta)
		_update_anim(delta)
		return
	_think(delta)
	_apply_knock(delta)
	_update_anim(delta)


func _tick_status(delta: float) -> void:
	atk_timer -= delta * haste
	stun = maxf(0.0, stun - delta)
	if burn_t > 0.0:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.5
			take_damage(burn_dps * 0.5, null)
			Vfx.sparks(position + Vector3(0, 1.0 * scale.y, 0), Color(1.0, 0.5, 0.15), 2)
	blind_t = maxf(0.0, blind_t - delta)
	speed_boost_t = maxf(0.0, speed_boost_t - delta)
	if is_summon:
		summon_t -= delta
		if summon_t <= 0.0:
			Vfx.sparks(position + Vector3(0, 1.2, 0), Color(0.8, 0.75, 1.0), 14)
			take_damage(hp + 999.0, null)
			return
	if shred_t > 0.0:
		shred_t -= delta
		if shred_t <= 0.0:
			armor_shred = 0.0
	parry_window = maxf(0.0, parry_window - delta)
	flash = maxf(0.0, flash - delta)
	if slow_t > 0.0:
		slow_t -= delta
		if slow_t <= 0.0:
			slow_amt = 0.0
	if dmg_buff_t > 0.0:
		dmg_buff_t -= delta
		if dmg_buff_t <= 0.0:
			dmg_buff = 1.0
	if haste_t > 0.0:
		haste_t -= delta
		if haste_t <= 0.0:
			haste = 1.0
	if shield_time > 0.0:
		shield_time -= delta
		if shield_time <= 0.0:
			shield_hp = 0.0
	for k in ability_cd.keys():
		ability_cd[k] = maxf(0.0, ability_cd[k] - delta)
	if is_hero:
		mana = minf(max_mana, mana + delta * 1.6)
		if hp < max_hp:
			hp = minf(max_hp, hp + delta * 1.5)
	if anim_lock > 0.0:
		anim_lock -= delta
	# swing in progress
	if swing_t >= 0.0:
		swing_t += delta * haste / swing_dur
		rig.anim_t = swing_t
		var hit_at := 0.52 if proj == "" else 0.6
		if not swing_hit_done and swing_t >= hit_at:
			swing_hit_done = true
			_swing_impact()
		if swing_t >= 1.0:
			swing_t = -1.0


func _apply_knock(delta: float) -> void:
	if knock.length_squared() > 0.01:
		_try_move(p2() + knock * delta)
		knock = knock.move_toward(Vector2.ZERO, delta * 20.0)


func _update_anim(delta: float) -> void:
	# ground snap (possession handles its own vertical motion)
	if not possessed:
		position.y = lerpf(position.y, game.ground_height(p2()), clampf(delta * 12.0, 0, 1))
	if swing_t >= 0.0:
		pass
	elif anim_lock > 0.0:
		rig.set_anim(lock_anim, rig.anim_t + delta / maxf(anim_lock + delta, 0.05) * (1.0 - rig.anim_t))
	elif blocking:
		rig.set_anim("block")
	elif airborne:
		rig.set_anim("jump")
	elif move_speed_now > 0.4:
		rig.set_anim("walk")
	elif gather_phase == "work" or (order.get("type", "") == "build" and _near_build()):
		rig.set_anim("work")
	else:
		rig.set_anim("idle")
	# only animate when likely visible
	visible_t -= delta
	if visible_t <= 0.0:
		visible_t = 0.25
		rig.visible = visible and game.is_on_screen(position)
	if rig.visible or possessed:
		rig.animate(delta, move_speed_now)


func _near_build() -> bool:
	return build_target != null and is_instance_valid(build_target) and dist_to(build_target) < 1.2


func _think(delta: float) -> void:
	var ot: String = order.get("type", "")
	move_speed_now = 0.0
	# wildlife
	if team == Defs.TEAM_WILD:
		_wildlife(delta)
		return
	# creep leash
	if team == Defs.TEAM_CREEP and leash > 0.0:
		if returning:
			hp = minf(max_hp, hp + max_hp * 0.2 * delta)
			if _move_to(home, delta, 1.5):
				returning = false
				target = null
			return
		if p2().distance_to(home) > leash:
			returning = true
			target = null
			orders.clear()
			order = {}
			return
	match ot:
		"", "hold":
			_auto_engage(delta, ot == "hold")
			if target == null and team == Defs.TEAM_CREEP and p2().distance_to(home) > 2.0:
				_move_to(home, delta, 1.5)
		"move":
			if _move_to(order.pos, delta, order.get("arrive", 0.6)):
				_finish_order()
		"attack_move":
			_auto_engage(delta, false, true)
			if target == null:
				if _move_to(order.pos, delta, 1.5):
					_finish_order()
		"attack":
			if target == null or not is_instance_valid(target) or not target.alive:
				_finish_order()
			else:
				_engage(target, delta)
		"gather":
			_gather(delta)
		"build":
			_build(delta)
		"interact":
			var tgt = order.get("target")
			if tgt == null or not is_instance_valid(tgt):
				_finish_order()
			elif _move_to(order.pos, delta, 1.8):
				_finish_order()
	# stuck detection
	if move_speed_now > 0.3:
		stuck_t += delta
		if stuck_t > 1.2:
			if p2().distance_to(last_pos) < 0.5:
				path = PackedVector2Array()
				path_goal = Vector2.INF
				knock += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.0
			last_pos = p2()
			stuck_t = 0.0


# ------------------------------------------------------------------ combat
func _auto_engage(delta: float, hold := false, attack_move := false) -> void:
	if role == "worker" and not attack_move:
		if last_attacker and is_instance_valid(last_attacker) and last_attacker.alive and dist_to(last_attacker) < 3.0 and order.is_empty():
			target = last_attacker
		else:
			return
	if target and (not is_instance_valid(target) or not target.alive or game.allied(target.team, team)):
		target = null
	scan_timer -= delta
	if scan_timer <= 0.0:
		scan_timer = 0.35 + randf() * 0.2
		var range_acq := sight * (0.75 if team == Defs.TEAM_CREEP else 1.0)
		if team == Defs.TEAM_CREEP:
			range_acq = 8.0
		var best := game.find_enemy(self, range_acq)
		if best and (target == null or (target.is_building and not best.is_building) or dist_to(best) + 2.0 < dist_to(target)):
			target = best
			if team == Defs.TEAM_CREEP:
				game.alert_camp(self, best)
		if target == null and last_attacker and is_instance_valid(last_attacker) and last_attacker.alive and dist_to(last_attacker) < range_acq * 1.5:
			target = last_attacker
	if target:
		if hold and dist_to(target) > atk_range + 0.5:
			_face(target.p2(), delta)
			return
		_engage(target, delta)


func _engage(t: Entity, delta: float) -> void:
	var d := dist_to(t)
	if d > atk_range:
		if swing_t < 0.0:
			_move_to(t.p2(), delta, atk_range + t.radius + radius - 0.1, true)
	else:
		_face(t.p2(), delta)
		if atk_timer <= 0.0 and swing_t < 0.0:
			start_attack(t)
	_autocast(t)


func start_attack(t: Entity) -> void:
	atk_timer = atk_cd / game.team_attack_speed(team)
	swing_t = 0.0
	swing_hit_done = false
	swing_target = t
	swing_dur = clampf(atk_cd * 0.65, 0.4, 0.9)
	rig.combo_hint = combo if possessed else 0
	if rig.heavy:
		swing_dur = clampf(atk_cd * 0.75, 0.6, 1.2)
	match role:
		"ranged":
			rig.set_anim("shoot", 0.0)
		"caster":
			rig.set_anim("cast", 0.0)
		_:
			rig.set_anim("attack" if def_id != "guardian" else "slam", 0.0)
			Audio.play("swing_heavy" if rig.heavy else "swing", position, -8.0)


func current_damage() -> float:
	var d := dmg + bonus_dmg + game.team_damage_bonus(team, role)
	d *= dmg_buff * game.team_damage_mult(team)
	d *= game.presence_mult(self)
	return d


func _swing_impact() -> void:
	var t := swing_target
	if possessed:
		game.possession.on_swing_impact(self)
		return
	if t == null or not is_instance_valid(t) or not t.alive:
		return
	if blind_t > 0.0 and randf() < 0.5:
		game.float_text(t.position + Vector3(0, 2.2, 0), "miss", Color(0.8, 0.8, 1.0))
		return
	if proj != "":
		var mf: float = def.get("misfire", 0.0)
		if mf > 0.0 and randf() < mf:
			_misfire()
			return
		Projectile.fire(game, self, t, proj, current_damage(), splash)
		return
	if dist_to(t) > atk_range + 1.2:
		return
	deal_melee(t, current_damage(), false)


## Hexbomber flask goes off in hand: hurts everyone nearby (friend and foe alike), and itself.
func _misfire() -> void:
	var p := position + Vector3(0, 1.2, 0)
	Vfx.explosion(p, 1.6, Projectile.color_of(proj))
	Audio.play("explosion", position, -10.0)
	for e in game.query_units(p2(), maxf(splash, 1.5)):
		if e.alive and e.team != Defs.TEAM_WILD:
			e.take_damage(current_damage() * (0.35 if e == self else 0.5), self if e != self else null)
	if team == Defs.TEAM_PLAYER and randf() < 0.3:
		game.float_text(position + Vector3(0, 2.6, 0), "Oops!", Color(0.7, 1.0, 0.4))


func apply_burn(dps: float, dur: float) -> void:
	burn_dps = maxf(burn_dps if burn_t > 0.0 else 0.0, dps)
	burn_t = maxf(burn_t, dur)


func armor_total() -> float:
	return maxf(0.0, super.armor_total() - armor_shred)


func deal_melee(t: Entity, amount: float, crit: bool) -> void:
	var dir := (t.p2() - p2()).normalized()
	# shields block frontal blows (AI-side chance; possessed defenders use manual block)
	if t is Unit:
		var u := t as Unit
		if u.alive and not u.possessed and u.has_shield and randf() < 0.22 and u.swing_t < 0.0:
			var face := Vector2(-sin(u.rotation.y), -cos(u.rotation.y))
			if face.dot(-dir) > 0.3:
				u.anim_lock = 0.35
				u.lock_anim = "block"
				amount *= 0.25
				Vfx.sparks(u.position + Vector3(0, 1.2, 0) + Vector3(-dir.x, 0, -dir.y) * 0.4, Color(1.0, 0.85, 0.5), 8)
				Audio.play("block", u.position, -6.0)
	t.take_damage(amount, self, crit)
	if splash > 0.0:
		for e in game.query_units(t.p2(), splash):
			if e != t and e.alive and is_enemy(e):
				e.take_damage(amount * 0.5, self)
	Vfx.sparks(t.position + Vector3(0, 1.1 * t.scale.y, 0), Color(1.0, 0.9, 0.6) if not crit else Color(0.5, 1.0, 1.0), 6 if not crit else 14)
	Audio.play("hit", t.position, -6.0 if not crit else 0.0)


func _autocast(t: Entity) -> void:
	if abilities.is_empty() or (team == Defs.TEAM_PLAYER and is_hero):
		return
	if randf() > 0.04:
		return
	for ab in abilities:
		if ability_ready(ab) and Abilities.should_autocast(self, ab, t):
			Abilities.cast(self, ab, (t.p2() - p2()).normalized())
			break


func ability_ready(ab: String) -> bool:
	var info: Dictionary = Defs.ABILITIES.get(ab, {})
	if ability_cd.get(ab, 0.0) > 0.0:
		return false
	if is_hero:
		if level < info.get("level", 1):
			return false
		if mana < info.get("mana", 0):
			return false
	return true


func _face(p: Vector2, delta: float) -> void:
	var dir := p - p2()
	if dir.length_squared() < 0.0001:
		return
	var want := atan2(-dir.x, -dir.y)
	rotation.y = lerp_angle(rotation.y, want, clampf(delta * 10.0, 0, 1))


func take_damage(amount: float, src: Entity, crit := false) -> float:
	if possessed and alive:
		var m := game.possession.block_result(self, src)
		if m <= 0.0:
			return 0.0
		amount *= m * 0.75   # Commander's Presence toughness
	return super.take_damage(amount, src, crit)


func _on_damaged(amount: float, src: Entity, crit: bool) -> void:
	if src and is_instance_valid(src) and src is Unit and src.team != team:
		var bn := game.team_burn(src.team)
		if bn > 0.0:
			apply_burn(bn / 3.0, 3.0)
	_last_hit = amount / maxf(max_hp, 1.0) + (0.5 if crit else 0.0)
	if rig and src and is_instance_valid(src):
		rig.hit(p2() - src.p2(), _last_hit)
	if team == Defs.TEAM_WILD:
		flee_t = 4.0
	if team == Defs.TEAM_CREEP and src and not returning:
		game.alert_camp(self, src)
	if possessed:
		game.possession.on_owner_damaged(amount)
	if crit or amount > 60:
		game.float_text(position + Vector3(0, 2.4 * scale.y, 0), str(int(amount)), Color(0.6, 1.0, 1.0) if crit else Color(1.0, 0.8, 0.4))


func die(killer: Entity) -> void:
	super.die(killer)
	swing_t = -1.0
	rig.set_anim("death", 0.0)
	var push := Vector2.ZERO
	if killer and is_instance_valid(killer):
		push = (p2() - killer.p2()).normalized()
	rig.begin_death(push, clampf(_last_hit * 1.5 + knock.length() * 0.08, 0.0, 1.0))
	death_t = 0.0
	Audio.play("death" if not rig.heavy else "roar", position, -4.0)
	_clear_order_state()
	game.on_unit_died(self, killer)


func _update_dead(delta: float) -> void:
	death_t += delta
	rig.anim_t = minf(1.0, death_t / 0.9)
	rig.animate(delta, 0.0)
	if death_t > 6.0:
		position.y -= delta * 0.6
	if death_t > 9.0:
		queue_free()


# ------------------------------------------------------------------ movement
func _move_to(goal: Vector2, delta: float, arrive := 0.6, chase := false) -> bool:
	var pos := p2()
	if pos.distance_to(goal) <= arrive:
		vel = Vector2.ZERO
		return true
	path_timer -= delta
	var need := path.is_empty() or path_goal.distance_to(goal) > (2.5 if chase else 0.5)
	if need and path_timer <= 0.0:
		path = game.nav.find_path(pos, goal)
		path_i = 0
		path_goal = goal
		path_timer = 0.4 + randf() * 0.3
	var wp := goal
	if not path.is_empty():
		while path_i < path.size() - 1 and pos.distance_to(path[path_i]) < 1.2:
			path_i += 1
		wp = path[mini(path_i, path.size() - 1)]
		if path_i == path.size() - 1 and chase:
			wp = goal
	var dir := (wp - pos)
	var dl := dir.length()
	if dl < 0.001:
		return true
	dir /= dl
	var spd := speed * (1.0 - slow_amt) * game.team_speed_mult(team) * (1.4 if speed_boost_t > 0.0 else 1.0)
	var desired := dir * spd
	# separation (crowd steering)
	var sep := Vector2.ZERO
	for o in game.query_units(pos, radius + 1.4):
		if o == self or not o.alive:
			continue
		var off: Vector2 = pos - o.p2()
		var d := off.length()
		var min_d: float = radius + o.radius + 0.15
		if d < min_d and d > 0.001:
			var push := (min_d - d) / min_d
			# moving units yield less to idle ones of same team (let groups flow)
			var w := 1.0 if o.team != team else (0.6 if o.move_speed_now > 0.3 else 1.4)
			sep += off / d * push * w
	vel = vel.lerp(desired + sep * spd * 1.6, clampf(delta * 8.0, 0, 1))
	_try_move(pos + vel * delta)
	move_speed_now = vel.length()
	if move_speed_now > 0.2:
		var want := atan2(-vel.x, -vel.y)
		rotation.y = lerp_angle(rotation.y, want, clampf(delta * 10.0, 0, 1))
	return false


func _try_move(np: Vector2) -> void:
	var nav := game.nav
	if not nav.is_blocked(np):
		position.x = np.x
		position.z = np.y
		return
	var pos := p2()
	var a := Vector2(np.x, pos.y)
	if not nav.is_blocked(a):
		position.x = a.x
		return
	var b := Vector2(pos.x, np.y)
	if not nav.is_blocked(b):
		position.z = b.y
		return
	if nav.is_blocked(pos):
		var f := nav.nearest_free(pos, 4)
		position.x = f.x
		position.z = f.y


# ------------------------------------------------------------------ economy
func _gather(delta: float) -> void:
	if res_target == null:
		_finish_order()
		return
	if not res_target.alive and gather_phase != "to_drop":
		var nr := game.find_resource(res_target.pos, res_target.type, 30.0, self)
		res_target.workers = max(0, res_target.workers - 1)
		res_target = nr
		if nr == null:
			if carry > 0:
				gather_phase = "to_drop"
			else:
				_finish_order()
			return
		nr.workers += 1
	match gather_phase:
		"to_res":
			var reach := res_target.radius + radius + 0.4
			if _move_to(res_target.pos, delta, reach):
				gather_phase = "work"
		"work":
			_face(res_target.pos, delta)
			var rt := res_target.type
			if carry_type != rt:
				carry = 0
				carry_type = rt
			var before := int(carry)
			var rate: float = GATHER_RATE[rt] * (float(def.get("stone_mult", 1.0)) if rt == "stone" else 1.0)
			carry += res_target.take(rate * delta)
			if int(carry) != before and int(carry) % 3 == 0:
				Audio.play("chop" if rt == "timber" else "pick", position, -14.0)
			if carry >= CARRY[rt] or not res_target.alive:
				carry = minf(carry, CARRY[rt])
				gather_phase = "to_drop"
		"to_drop":
			var drop: Building = game.find_dropoff(self)
			if drop == null:
				return
			if _move_to(drop.p2(), delta, drop.radius + radius + 0.6):
				game.deposit(team, carry_type, carry, position)
				carry = 0
				gather_phase = "to_res"
				if res_target == null or not res_target.alive:
					var t := carry_type if carry_type != "" else "gold"
					var nr := game.find_resource(p2(), t, 40.0, self)
					if nr == null:
						_finish_order()
						return
					res_target = nr
					nr.workers += 1


func _build(delta: float) -> void:
	var b = build_target
	if b == null or not is_instance_valid(b) or not b.alive or b.complete:
		_finish_order()
		return
	if dist_to(b) > 1.0:
		_move_to(b.p2(), delta, b.radius + radius + 0.5)
	else:
		_face(b.p2(), delta)
		b.construct(delta)
		step_t -= delta
		if step_t <= 0:
			step_t = 0.6
			Audio.play("pick", position, -16.0)


# ------------------------------------------------------------------ wildlife
func _wildlife(delta: float) -> void:
	if flee_t > 0.0 or game.battle_near(p2(), 10.0):
		flee_t = maxf(flee_t - delta, 0.0)
		if flee_t <= 0.0:
			flee_t = 2.5
		var away := p2() - game.danger_point(p2())
		if away.length() < 0.1:
			away = Vector2(randf_range(-1, 1), randf_range(-1, 1))
		var goal := p2() + away.normalized() * 10.0
		var old := speed
		speed = old * 1.3
		_move_to(goal, delta, 1.0)
		speed = old
		return
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = randf_range(4.0, 9.0)
		order = {"type": "move", "pos": home + Vector2(randf_range(-8, 8), randf_range(-8, 8)), "arrive": 1.0}
	if order.get("type", "") == "move":
		var old := speed
		speed = old * 0.3
		if _move_to(order.pos, delta, 1.0):
			order = {}
		speed = old


# ------------------------------------------------------------------ heroes
func gain_xp(amount: int) -> void:
	if not is_hero or not alive:
		return
	xp += amount
	while level < XP_LEVELS.size() and xp >= XP_LEVELS[mini(level, XP_LEVELS.size() - 1)]:
		if level >= 10:
			break
		level += 1
		max_hp += 90
		hp = max_hp
		dmg += 4
		max_mana += 25
		mana = max_mana
		armor += 0.5
		Vfx.pillar(position, Color(1.0, 0.85, 0.4), 1.2)
		Audio.play("levelup", position)
		game.float_text(position + Vector3(0, 3.5, 0), "LEVEL %d" % level, Color(1.0, 0.85, 0.3))
		if team == Defs.TEAM_PLAYER:
			game.notify("%s reached level %d!" % [display_name(), level], Color(1.0, 0.85, 0.4))
			for ab in abilities:
				var lv: int = Defs.ABILITIES[ab].get("level", 1)
				if lv == level:
					game.notify("New ability unlocked: %s" % Defs.ABILITIES[ab].name, Color(0.6, 1.0, 1.0))


func add_item(id: String) -> bool:
	if inventory.size() >= 6:
		return false
	inventory.append(id)
	match id:
		"charm":
			bonus_dmg += 6
			bonus_armor += 2
			armor += 2
		"wardplate":
			bonus_armor += 5
			armor += 5
		"windstep":
			speed *= 1.2
		"rune_blade":
			bonus_dmg += 14
		"lifebloom":
			max_hp += 250
			hp += 250
		"moon_pearl":
			max_mana += 80
			mana += 80
	return true


func use_item(i: int) -> void:
	if i < 0 or i >= inventory.size():
		return
	var id: String = inventory[i]
	if not Defs.ITEMS[id].consumable:
		return
	inventory.remove_at(i)
	match id:
		"draught":
			heal(400)
			Vfx.ring(position, 3.0, Color(0.4, 1.0, 0.6))
			Audio.play("bless", position)
		"starfall_scroll":
			Abilities.starfall(self)
