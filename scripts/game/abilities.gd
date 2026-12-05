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
		"shield_bash", "radiant_slash", "cleave", "dirty_trick", "gale_slash":
			return d < 3.0
		"whirling_thorns", "tremor", "phalanx", "smoke_bomb":
			return u.game.count_enemies_near(u, 4.0) >= 2 or (id == "smoke_bomb" and u.hp < u.max_hp * 0.35 and d < 3.0)
		"wind_arrow", "acid_flask", "chain_lightning", "fissure", "volatile_brew", "entangle", "spore_cloud", "mist_veil":
			return d < 11.0
		"tongue_grab":
			return d > 3.5 and d < 10.0
		"regrowth", "fungal_mend":
			return u.hp < u.max_hp * 0.6 or _hurt_allies(u, 9.0) >= 2
		"mirror_image", "wind_road":
			return d < 9.0
		"stone_skin":
			return u.hp < u.max_hp * 0.7 and d < 6.0
		"thicket_wall", "earth_wall":
			return d > 4.0 and d < 9.0
		"tempest", "big_bang", "earthshaker":
			return u.game.count_enemies_near(u, 6.0) >= 3
	return false


static func _hurt_allies(u: Unit, r: float) -> int:
	var n := 0
	for a in u.game.query_units(u.p2(), r):
		if a.alive and u.game.allied(a.team, u.team) and a.hp < a.max_hp * 0.6:
			n += 1
	return n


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
		# ------------------------------------------------------------ Verdant Choir
		"whirling_thorns", "tempest":
			var r := 3.5 if id == "whirling_thorns" else 8.0
			_anim(u, "attack", 0.5)
			var c := Color(0.6, 1.0, 0.6) if id == "whirling_thorns" else Color(0.7, 1.0, 0.9)
			for e in _enemies(u, r):
				e.take_damage((55 + dmg * 0.6) if id == "whirling_thorns" else 280.0, u)
				if e is Unit and id == "tempest":
					(e as Unit).knock += (e.p2() - p).normalized() * 9.0
					(e as Unit).slow_amt = 0.4
					(e as Unit).slow_t = 3.0
			for k in (3 if id == "whirling_thorns" else 6):
				Vfx.slash(p3 + Vector3(0, 0.8 + k * 0.25, 0), u.rotation.y + k * TAU / 3.0, c, r * 0.8, 0.1)
			Vfx.ring(p3, r, c, 0.5)
			if id == "tempest":
				Vfx.pillar(p3, c, 1.4, 8.0, 26.0)
				g.shake(0.8, p3)
				Audio.play("explosion", p3, -4.0)
			Audio.play("swing_heavy", p3)
		"wind_arrow":
			_anim(u, "shoot", 0.4)
			var t := g.nearest_enemy_in_cone(u, aim, 14.0, 0.4)
			if t == null:
				u.ability_cd[id] = 1.0
				return false
			Vfx.beam(p3 + Vector3(0, 1.4, 0), t.position + Vector3(0, 1.0, 0), Color(0.7, 1.0, 0.9), 0.4, 0.3)
			t.take_damage(60 + dmg, u)
			if t is Unit:
				(t as Unit).knock += (t.p2() - p).normalized() * 12.0
			Audio.play("arrow_hit", t.position)
		"entangle":
			_anim(u, "cast", 0.5)
			var t := g.nearest_enemy_in_cone(u, aim, 12.0, 0.2)
			var c2 := t.p2() if t else p + aim * 6.0
			for e in g.query_units(c2, 3.5):
				if e.alive and g.hostile(e.team, u.team) and e.team != Defs.TEAM_WILD:
					e.stun = maxf(e.stun, 2.5)
					e.take_damage(30, u)
					Vfx.sparks(e.position + Vector3(0, 0.4, 0), Color(0.4, 0.8, 0.3), 8)
			Vfx.ring(Vector3(c2.x, g.ground_height(c2), c2.y), 3.5, Color(0.4, 0.9, 0.3), 0.7)
			Audio.play("cast", p3)
		"regrowth":
			_anim(u, "cast", 0.5)
			Zones.add(g, "regrow", p, 6.0, 6.0, u, 30.0)
			Vfx.ring(p3, 6.0, Color(0.5, 1.0, 0.6), 0.6)
			Audio.play("bless", p3)
		"mirror_image":
			_anim(u, "cast", 0.5)
			for k in 2:
				var off := aim.orthogonal() * (1.8 if k == 0 else -1.8)
				var spot := g.nav.nearest_free(p + off, 4)
				var d := g.spawn_unit(u.def_id, u.team, spot)
				d.is_summon = true
				d.summon_t = 12.0
				d.max_hp *= 0.4
				d.hp = d.max_hp
				d.dmg *= 0.35
				d.abilities = []
				if u.order.get("type", "") != "":
					d.issue(u.order.duplicate())
				Vfx.sparks(d.position + Vector3(0, 1.2, 0), Color(0.8, 0.75, 1.0), 14)
			Audio.play("possess", p3, -8.0)
		"mist_veil", "spore_cloud":
			_anim(u, "cast", 0.5)
			var t := g.nearest_enemy_in_cone(u, aim, 12.0, 0.2)
			var c2 := t.p2() if t else p + aim * 5.0
			if id == "mist_veil":
				Zones.add(g, "mist", c2, 5.0, 7.0, u, 0.0)
			else:
				Zones.add(g, "spore", c2, 4.0, 6.0, u, 22.0)
			Audio.play("cast", p3, -4.0)
		"gale_slash":
			_anim(u, "attack", 0.5)
			for e in _cone(u, aim, 6.0, 0.3):
				e.take_damage(100 + dmg * 0.8, u)
				if e is Unit:
					(e as Unit).knock += aim * 10.0
			Vfx.slash(p3 + Vector3(0, 1.2, 0), u.rotation.y, Color(0.7, 1.0, 0.9), 4.5)
			Audio.play("swing_heavy", p3)
		"wind_road":
			_anim(u, "cast", 0.5)
			for a in g.query_units(p, 12.0):
				if g.allied(a.team, u.team) and a.alive:
					a.haste = maxf(a.haste, 1.15)
					a.haste_t = 8.0
					a.speed_boost_t = 8.0
			Vfx.ring(p3, 12.0, Color(0.7, 1.0, 0.9), 0.7)
			Audio.play("bless", p3)
		"thicket_wall", "earth_wall":
			_anim(u, "cast", 0.5)
			var dist := 5.0
			var t := g.nearest_enemy_in_cone(u, aim, 10.0, 0.3)
			if t:
				dist = clampf(u.dist_to(t) * 0.6, 3.0, 7.0)
			Zones.wall(g, "thicket" if id == "thicket_wall" else "earth", p + aim * dist, aim, 6, 12.0)
			g.shake(0.3, p3)
			Audio.play("build", p3)
		# ------------------------------------------------------------ Mirefang Clans
		"dirty_trick":
			var t := g.nearest_enemy_in_cone(u, aim, 3.5, 0.3)
			if t == null or not (t is Unit):
				u.ability_cd[id] = 1.0
				return false
			_anim(u, "attack", 0.35)
			(t as Unit).stun = maxf((t as Unit).stun, 1.5)
			t.take_damage(20 + dmg * 0.5, u)
			Vfx.sparks(t.position + Vector3(0, 1.6, 0), Color(0.95, 0.85, 0.55), 12)
			Audio.play("hit", t.position)
		"acid_flask", "volatile_brew":
			_anim(u, "shoot", 0.4)
			var t := g.nearest_enemy_in_cone(u, aim, 12.0, 0.2)
			var c2 := t.p2() if t else p + aim * 7.0
			if id == "volatile_brew":
				Zones.add(g, "fuse", c2, 5.0, 1.0, u, 240.0)
				Vfx.beam(p3 + Vector3(0, 1.4, 0), Vector3(c2.x, g.ground_height(c2) + 0.4, c2.y), Color(1.0, 0.5, 0.9), 0.3, 0.3)
			else:
				for e in g.query_units(c2, 3.0):
					if e.alive and g.hostile(e.team, u.team) and e.team != Defs.TEAM_WILD:
						e.armor_shred = 3.0
						e.shred_t = 6.0
						e.apply_burn(8.0, 6.0)
						e.take_damage(25, u)
				Vfx.explosion(Vector3(c2.x, g.ground_height(c2) + 0.4, c2.y), 1.4, Color(0.6, 1.0, 0.3))
			Audio.play("explosion", p3, -12.0)
		"tongue_grab":
			var t := g.nearest_enemy_in_cone(u, aim, 10.0, 0.4)
			if t == null or not (t is Unit) or t.def.get("role", "") == "siege":
				u.ability_cd[id] = 1.0
				return false
			_anim(u, "attack", 0.4)
			var tu := t as Unit
			Vfx.beam(p3 + Vector3(0, 1.6, 0), t.position + Vector3(0, 1.0, 0), Color(0.95, 0.5, 0.6), 0.25, 0.35)
			var dest := g.nav.nearest_free(p + (t.p2() - p).normalized() * (u.radius + t.radius + 0.6), 3)
			tu.position = Vector3(dest.x, g.ground_height(dest), dest.y)
			tu.stun = maxf(tu.stun, 0.8)
			t.take_damage(30, u)
			Audio.play("hit", p3)
		"fungal_mend":
			_anim(u, "cast", 0.5)
			for a in g.query_units(p, 9.0):
				if g.allied(a.team, u.team) and a.alive:
					a.heal(160)
					Vfx.sparks(a.position + Vector3(0, 1.2, 0), Color(0.6, 1.0, 0.5), 5)
			Vfx.ring(p3, 9.0, Color(0.6, 1.0, 0.5), 0.6)
			Audio.play("bless", p3)
		"smoke_bomb":
			_anim(u, "roll", 0.45)
			for e in _enemies(u, 4.5):
				if e is Unit:
					(e as Unit).slow_amt = 0.5
					(e as Unit).slow_t = 3.0
					(e as Unit).blind_t = 3.0
			Vfx.explosion(p3 + Vector3(0, 0.6, 0), 2.5, Color(0.6, 0.6, 0.6))
			u.dash_vel = -aim * 14.0
			u.dash_t = 0.45
			Audio.play("dodge", p3)
		"big_bang", "earthshaker":
			_anim(u, "slam" if id == "earthshaker" else "cast", 1.0)
			var c := Color(1.0, 0.5, 0.9) if id == "big_bang" else Color(1.0, 0.6, 0.25)
			var r := 9.0
			for e in _enemies(u, r):
				e.take_damage(320 if id == "big_bang" else 260, u)
				if e is Unit:
					(e as Unit).knock += (e.p2() - p).normalized() * (12.0 if id == "big_bang" else 4.0)
					if id == "earthshaker":
						(e as Unit).stun = maxf((e as Unit).stun, 2.0)
			if id == "big_bang":
				for k in 6:
					var a := k * TAU / 6.0
					Vfx.explosion(p3 + Vector3(cos(a) * 4.0, 0.6, sin(a) * 4.0), 2.6, c)
				u.take_damage(u.max_hp * 0.1, null)
			else:
				for k in 8:
					var a := k * TAU / 8.0
					var q := p + Vector2(cos(a), sin(a)) * 5.0
					Vfx.pillar(Vector3(q.x, g.ground_height(q), q.y), c, 0.8, 1.0, 5.0)
			Vfx.ring(p3, r, c, 0.8)
			g.shake(1.0, p3)
			g.hitstop(0.08)
			Audio.play("explosion", p3)
		# ------------------------------------------------------------ Runeforged Holds
		"phalanx":
			_anim(u, "block", 0.5)
			for a in g.query_units(p, 5.0):
				if g.allied(a.team, u.team) and a.alive and a.def.get("role", "") != "worker":
					a.shield_hp = maxf(a.shield_hp, 90.0)
					a.shield_time = 6.0
					a.slow_amt = 0.3
					a.slow_t = 6.0
			Vfx.ring(p3, 5.0, Color(1.0, 0.75, 0.4), 0.6)
			Audio.play("block", p3)
		"chain_lightning":
			_anim(u, "cast", 0.4)
			var t := g.nearest_enemy_in_cone(u, aim, 12.0, 0.2)
			if t == null:
				u.ability_cd[id] = 1.0
				return false
			var hit := {}
			var from := p3 + Vector3(0, 1.6, 0)
			var amount := 70.0 + dmg * 0.6
			for k in 5:
				if t == null:
					break
				hit[t] = true
				var to := t.position + Vector3(0, 1.0 * t.scale.y, 0)
				Vfx.beam(from, to, Color(0.6, 0.85, 1.0), 0.35, 0.3)
				t.take_damage(amount, u)
				amount *= 0.8
				from = to
				var nxt: Entity = null
				var best := 7.0
				for e in g.query_units(t.p2(), 7.0):
					if e.alive and not hit.has(e) and g.hostile(e.team, u.team) and e.team != Defs.TEAM_WILD:
						var dd: float = e.p2().distance_to(t.p2())
						if dd < best:
							best = dd
							nxt = e
				t = nxt
			Audio.play("magic_hit", p3)
		"stone_skin":
			_anim(u, "cast", 0.4)
			u.shield_hp = 220.0
			u.shield_time = 10.0
			Vfx.ring(p3, 1.6, Color(0.8, 0.7, 0.55), 0.5)
			Vfx.sparks(p3 + Vector3(0, 1.2, 0), Color(0.8, 0.7, 0.55), 14)
			Audio.play("block", p3)
		"fissure":
			_anim(u, "slam", 0.5)
			var L := 12.0
			for e in _enemies(u, L + 1.0):
				var rel = e.p2() - p
				var along = rel.dot(aim)
				if along > 0 and along < L and absf(rel.cross(aim)) < 1.6 + e.radius:
					e.take_damage(90 + dmg * 0.5, u)
					if e is Unit:
						(e as Unit).stun = maxf((e as Unit).stun, 1.2)
			for k in 6:
				var q := p + aim * (1.5 + k * 2.0)
				Vfx.explosion(Vector3(q.x, g.ground_height(q) + 0.2, q.y), 0.9, Color(1.0, 0.55, 0.2))
			g.shake(0.4, p3)
			Audio.play("explosion", p3, -6.0)
		"tremor":
			_anim(u, "slam", 0.5)
			for e in _enemies(u, 5.0):
				e.take_damage(60 + dmg * 0.4, u)
				if e is Unit:
					(e as Unit).slow_amt = 0.4
					(e as Unit).slow_t = 3.0
			Vfx.ring(p3, 5.0, Color(1.0, 0.6, 0.3), 0.5)
			g.shake(0.3, p3)
			Audio.play("magic_hit", p3)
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
