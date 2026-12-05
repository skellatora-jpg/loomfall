class_name Abilities
## Ability implementations shared by RTS (command card / autocast) and possession (keys 1-4).

static func should_autocast(u: Unit, id: String, t: Entity) -> bool:
	var d := u.dist_to(t)
	match id:
		"war_cry", "blood_frenzy", "hellfire_roar", "dawn_aegis":
			return d < 6.0
		"volley", "hex_volley", "ley_lance":
			return d < 12.0
		"evade":
			return u.hp < u.max_hp * 0.4 and d < 2.5
		"blink_strike", "lightbound_charge", "rift_leap":
			return d > 3.0 and d < 10.0
		"frost_nova", "resonant_burst", "ground_slam", "boss_slam", "sunfall", "cataclysm", "boss_roar":
			return u.game.count_enemies_near(u, 5.0) >= 2
		"shield_bash", "radiant_slash", "cleave":
			return d < 3.0
	return false


static func cast(u: Unit, id: String, aim: Vector2) -> bool:
	if not u.alive or not u.ability_ready(id):
		return false
	var info: Dictionary = Defs.ABILITIES[id]
	var g := u.game
	if aim.length_squared() < 0.01:
		aim = Vector2(-sin(u.rotation.y), -cos(u.rotation.y))
	aim = aim.normalized()
	u.rotation.y = atan2(-aim.x, -aim.y)
	u.ability_cd[id] = info.cd
	if u.is_hero:
		u.mana -= info.get("mana", 0)
	var p := u.p2()
	var p3 := u.position
	var dmg := u.current_damage()
	match id:
		"shield_bash":
			_anim(u, "block", 0.35)
			for e in _cone(u, aim, 3.0, 0.5):
				e.take_damage(30 + dmg * 0.6, u)
				if e is Unit:
					(e as Unit).stun = 1.2
					(e as Unit).knock += aim * 6.0
			Vfx.ring(p3 + Vector3(aim.x, 0.5, aim.y) * 1.5, 1.6, Color(1, 0.9, 0.6))
			Audio.play("block", p3)
		"war_cry", "hellfire_roar":
			_anim(u, "cast", 0.5)
			var c := Color(1.0, 0.8, 0.3) if id == "war_cry" else Color(1.0, 0.3, 0.2)
			for a in g.query_units(p, 10.0):
				if g.allied(a.team, u.team) and a.alive:
					a.dmg_buff = 1.25 if id == "war_cry" else 1.3
					a.dmg_buff_t = 8.0
			if id == "hellfire_roar":
				for e in _enemies(u, 10.0):
					if e is Unit:
						(e as Unit).slow_amt = 0.4
						(e as Unit).slow_t = 4.0
			Vfx.ring(p3, 10.0, c, 0.6)
			Audio.play("horn", p3, -4.0)
		"volley", "hex_volley":
			_anim(u, "shoot", 0.4)
			var n := 5 if id == "volley" else 3
			var kind := "arrow" if id == "volley" else "hellbolt"
			for i in n:
				var ang := (i - (n - 1) * 0.5) * 0.14
				var d2 := aim.rotated(ang)
				var pr := Projectile.fire_dir(g, u, p3 + Vector3(0, 1.5 * u.scale.y, 0), Vector3(d2.x, 0.02, d2.y), kind, dmg, 0.0)
				if id == "hex_volley":
					pr.slow = 0.4
		"evade":
			_anim(u, "roll", 0.45)
			u.dash_vel = -aim * 14.0
			u.dash_t = 0.4
			Audio.play("dodge", p3)
		"blink_strike":
			var t := g.nearest_enemy_in_cone(u, aim, 10.0, 0.5)
			if t:
				Vfx.sparks(p3 + Vector3(0, 1, 0), Color(0.5, 1, 1), 16)
				var dest := t.p2() - (t.p2() - p).normalized() * (t.radius + u.radius + 0.3)
				dest = g.nav.nearest_free(dest, 3)
				u.position = Vector3(dest.x, g.ground_height(dest), dest.y)
				u.rotation.y = atan2(-(t.p2() - dest).x, -(t.p2() - dest).y)
				t.take_damage(dmg * 2.0, u, true)
				Vfx.slash(t.position + Vector3(0, 1.2, 0), u.rotation.y, Color(0.5, 1.0, 1.0), 2.2, 0.5)
				_anim(u, "attack", 0.4)
				Audio.play("parry", p3, -4.0)
			else:
				u.ability_cd[id] = 1.0
				return false
		"resonant_burst", "ground_slam", "boss_slam":
			var r = {"resonant_burst": 4.5, "ground_slam": 5.0, "boss_slam": 7.0}[id]
			var dd = {"resonant_burst": 70.0, "ground_slam": 75.0, "boss_slam": 150.0}[id]
			_anim(u, "slam" if id != "resonant_burst" else "attack", 0.6)
			for e in _enemies(u, r):
				e.take_damage(dd + dmg * 0.4, u)
				if e is Unit:
					(e as Unit).knock += (e.p2() - p).normalized() * (10.0 if id == "boss_slam" else 7.0)
			var c := Color(0.5, 1.0, 1.0) if id == "resonant_burst" else (Color(0.85, 0.4, 1.0) if id == "boss_slam" else Color(1.0, 0.4, 0.2))
			Vfx.ring(p3, r, c, 0.5)
			Vfx.explosion(p3 + Vector3(0, 0.5, 0), r * 0.4, c)
			g.shake(0.4 if id != "boss_slam" else 0.8, p3)
			Audio.play("explosion" if id == "boss_slam" else "magic_hit", p3)
		"ley_lance":
			_anim(u, "cast", 0.4)
			var a3 := p3 + Vector3(0, 1.4, 0)
			var b3 := a3 + Vector3(aim.x, 0, aim.y) * 15.0
			Vfx.beam(a3, b3, Color(0.5, 0.95, 1.0), 0.7, 0.4)
			for e in _enemies(u, 16.0):
				var rel = e.p2() - p
				var along = rel.dot(aim)
				if along > 0 and along < 15.0 and absf(rel.cross(aim)) < 1.4 + e.radius:
					e.take_damage(85 + dmg, u)
			Audio.play("cast", p3)
		"frost_nova":
			_anim(u, "cast", 0.4)
			for e in _enemies(u, 6.0):
				e.take_damage(45, u)
				if e is Unit:
					(e as Unit).slow_amt = 0.5
					(e as Unit).slow_t = 4.0
			Vfx.ring(p3, 6.0, Color(0.7, 0.9, 1.0), 0.6)
			Vfx.sparks(p3 + Vector3(0, 1, 0), Color(0.8, 0.95, 1.0), 20)
			Audio.play("cast", p3)
		"blood_frenzy":
			u.haste = 1.4
			u.haste_t = 7.0
			Vfx.ring(p3, 2.0, Color(1, 0.2, 0.2))
			Audio.play("roar", p3, -10.0)
		"radiant_slash", "cleave":
			_anim(u, "attack", 0.5)
			var c := Color(1.0, 0.9, 0.5) if id == "radiant_slash" else Color(1.0, 0.3, 0.25)
			for e in _cone(u, aim, 6.0, 0.25):
				e.take_damage(110 + dmg * 0.8, u)
				if e is Unit:
					(e as Unit).knock += aim * 4.0
			Vfx.slash(p3 + Vector3(0, 1.2, 0), u.rotation.y, c, 4.5)
			Vfx.slash(p3 + Vector3(0, 1.0, 0), u.rotation.y, c * 0.7, 3.2)
			Audio.play("swing_heavy", p3)
			g.shake(0.25, p3)
		"dawn_aegis":
			_anim(u, "cast", 0.5)
			for a in g.query_units(p, 10.0):
				if g.allied(a.team, u.team) and a.alive:
					a.shield_hp = 150.0
					a.shield_time = 10.0
					Vfx.ring(a.position, 1.2, Color(1.0, 0.95, 0.6), 0.4)
			Vfx.ring(p3, 10.0, Color(1.0, 0.9, 0.5), 0.7)
			Audio.play("bless", p3)
		"lightbound_charge", "rift_leap":
			var c := Color(1.0, 0.9, 0.5) if id == "lightbound_charge" else Color(1.0, 0.25, 0.3)
			var dest := p
			for i in 24:
				var q := p + aim * (i + 1) * 0.5
				if g.nav.is_blocked(q):
					break
				dest = q
			Vfx.beam(p3 + Vector3(0, 1, 0), Vector3(dest.x, g.ground_height(dest) + 1, dest.y), c, 1.2, 0.4)
			for e in _enemies(u, 14.0):
				var rel = e.p2() - p
				var along = rel.dot(aim)
				if along > 0 and along < p.distance_to(dest) + 1.5 and absf(rel.cross(aim)) < 2.0:
					e.take_damage(80 + dmg * 0.5, u)
					if e is Unit:
						(e as Unit).knock += aim.orthogonal() * signf(rel.cross(aim) + 0.01) * -8.0
			u.position = Vector3(dest.x, g.ground_height(dest), dest.y)
			if id == "rift_leap":
				for e in _enemies(u, 3.5):
					e.take_damage(60, u)
				Vfx.explosion(u.position, 3.5, c)
			_anim(u, "attack", 0.4)
			Audio.play("possess", p3, -6.0)
		"sunfall", "cataclysm":
			_anim(u, "cast", 1.0)
			var c := Color(1.0, 0.85, 0.4) if id == "sunfall" else Color(1.0, 0.25, 0.2)
			Vfx.pillar(p3, c, 1.4, 9.0, 30.0)
			for e in _enemies(u, 9.0):
				e.take_damage(300, u)
				if e is Unit:
					(e as Unit).knock += (e.p2() - p).normalized() * 8.0
			if id == "sunfall":
				for a in g.query_units(p, 9.0):
					if g.allied(a.team, u.team):
						a.heal(300)
			g.shake(1.0, p3)
			g.hitstop(0.08)
			Audio.play("explosion", p3)
			Audio.play("bless", p3)
		"boss_roar":
			_anim(u, "cast", 0.8)
			for e in _enemies(u, 12.0):
				if e is Unit:
					(e as Unit).stun = 1.0
					(e as Unit).slow_amt = 0.4
					(e as Unit).slow_t = 4.0
			Vfx.ring(p3, 12.0, Color(0.7, 0.3, 1.0), 0.8)
			Audio.play("roar", p3)
			g.shake(0.5, p3)
	return true


static func starfall(u: Unit) -> void:
	var g := u.game
	for i in 8:
		var a := i * TAU / 8.0
		var q := u.p2() + Vector2(cos(a), sin(a)) * randf_range(2.0, 6.0)
		Vfx.pillar(Vector3(q.x, g.ground_height(q), q.y), Color(0.7, 0.9, 1.0), 0.8, 0.8, 20.0)
	for e in _enemies(u, 8.0):
		e.take_damage(300, u)
	Audio.play("explosion", u.position)
	g.shake(0.8, u.position)


static func _anim(u: Unit, a: String, dur: float) -> void:
	u.anim_lock = dur
	u.lock_anim = a
	u.rig.set_anim(a, 0.0)


static func _enemies(u: Unit, r: float) -> Array:
	var out := []
	for e in u.game.query_entities(u.p2(), r):
		if e.alive and u.game.hostile(e.team, u.team) and e.team != Defs.TEAM_WILD and not e.def.get("object", false):
			out.append(e)
	return out


static func _cone(u: Unit, aim: Vector2, r: float, min_dot: float) -> Array:
	var out := []
	for e in _enemies(u, r + 1.0):
		var rel: Vector2 = e.p2() - u.p2()
		if rel.length() < 0.8 or rel.normalized().dot(aim) > min_dot:
			out.append(e)
	return out
