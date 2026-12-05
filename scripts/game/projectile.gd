class_name Projectile
extends Node3D
## Glowing projectiles with trails: arrows, ley-orbs, hellbolts. Homing (RTS) or free-flight (aimed).

var game: Game
var src: Entity
var target: Entity
var dir := Vector3.ZERO
var spd := 32.0
var dmg := 10.0
var splash := 0.0
var kind := "arrow"
var life := 3.0
var crit := false
var slow := 0.0
var team := 0
var arc := 0.0
var start := Vector3.ZERO
var dist_total := 1.0
var _spinner: Node3D

static var _mats := {}


static func _mat(c: Color) -> Material:
	var key := c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fx_add.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("intensity", 2.2)
	_mats[key] = m
	return m


static func color_of(k: String) -> Color:
	match k:
		"arrow": return Color(0.55, 1.0, 1.0)
		"orb": return Color(0.45, 0.85, 1.0)
		"hellbolt": return Color(1.0, 0.35, 0.2)
		"star": return Color(1.0, 0.9, 0.5)
		"wisp": return Color(0.7, 1.0, 0.8)
		"bomb": return Color(0.9, 0.4, 1.0)
		"spore": return Color(0.6, 1.0, 0.3)
		"axe": return Color(0.6, 0.85, 1.0)
		"boulder": return Color(1.0, 0.6, 0.25)
	return Color.WHITE


## Physical (non-glowing) projectiles get a toon mesh and a lob.
static func is_physical(k: String) -> bool:
	return k in ["bomb", "axe", "boulder"]


static func _speed(k: String, aimed: bool) -> float:
	match k:
		"arrow": return 46.0 if aimed else 34.0
		"bomb": return 20.0 if aimed else 16.0
		"boulder": return 22.0 if aimed else 17.0
		"axe": return 30.0 if aimed else 24.0
	return 30.0 if aimed else 22.0


static func _arc(k: String) -> float:
	match k:
		"arrow": return 2.0
		"bomb": return 9.0
		"boulder": return 7.0
		"axe": return 2.5
	return 0.6


static func fire(g: Game, s: Unit, t: Entity, k: String, d: float, spl: float) -> Projectile:
	var from := s.position + Vector3(0, 1.5 * s.rig.scale.y, 0)
	if s.rig.weapon_tip:
		from = s.rig.weapon_tip.global_position
	return fire_from(g, s, from, t, k, d, spl)


static func fire_from(g: Game, s: Entity, from: Vector3, t: Entity, k: String, d: float, spl: float) -> Projectile:
	var p := Projectile.new()
	p.game = g
	p.src = s
	p.team = s.team if s else 0
	p.target = t
	p.kind = k
	p.dmg = d
	p.splash = spl
	p.spd = _speed(k, false)
	p.arc = _arc(k)
	g.fx_root.add_child(p)
	p.position = from
	p.start = from
	p.dist_total = maxf(1.0, from.distance_to(t.position))
	p._build()
	g.projectiles.append(p)
	Audio.play("bow" if k in ["arrow", "axe"] else ("swing" if is_physical(k) else "cast"), from, -10.0)
	return p


static func fire_dir(g: Game, s: Entity, from: Vector3, direction: Vector3, k: String, d: float, spl: float, is_crit := false) -> Projectile:
	var p := Projectile.new()
	p.game = g
	p.src = s
	p.team = s.team
	p.dir = direction.normalized()
	p.kind = k
	p.dmg = d
	p.splash = spl
	p.crit = is_crit
	p.spd = _speed(k, true)
	g.fx_root.add_child(p)
	p.position = from
	p._build()
	g.projectiles.append(p)
	Audio.play("bow" if k == "arrow" else "cast", from, -6.0)
	return p


func _build() -> void:
	var c := color_of(kind)
	var head := MeshInstance3D.new()
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_physical(kind):
		head.mesh = ModelFactory.projectile_mesh(kind)
		add_child(head)
		_spinner = head
		if kind != "axe":
			var tr := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.22
			sm.height = 0.44
			sm.radial_segments = 6
			sm.rings = 3
			tr.mesh = sm
			tr.position.z = 0.5
			tr.scale = Vector3(1, 1, 2.2)
			tr.material_override = _mat(c * 0.5)
			add_child(tr)
		return
	if kind == "arrow":
		var b := BoxMesh.new()
		b.size = Vector3(0.06, 0.06, 0.9)
		head.mesh = b
		head.material_override = _mat(Color(1, 1, 1))
	else:
		var s := SphereMesh.new()
		s.radius = 0.28 if kind != "star" else 0.5
		s.height = s.radius * 2
		s.radial_segments = 8
		s.rings = 4
		head.mesh = s
		head.material_override = _mat(c)
	add_child(head)
	var trail := MeshInstance3D.new()
	var tb := BoxMesh.new()
	var w := 0.12 if kind == "arrow" else 0.3
	tb.size = Vector3(w, w, 2.4 if kind == "arrow" else 1.8)
	trail.mesh = tb
	trail.position.z = tb.size.z * 0.5 + 0.2
	trail.material_override = _mat(c * 0.6)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)


func update(delta: float) -> bool:
	life -= delta
	if life <= 0.0:
		return false
	if _spinner:
		_spinner.rotate_x(-delta * (18.0 if kind == "axe" else 6.0))
	if target != null:
		if not is_instance_valid(target) or not target.alive:
			target = null
			if dir == Vector3.ZERO:
				return false
		else:
			var aim := target.position + Vector3(0, 1.0 * target.scale.y if not target.is_building else 2.0, 0)
			var to := aim - position
			var dl := to.length()
			if dl < 0.6 + spd * delta:
				_hit(target)
				return false
			dir = to / dl
			# gentle arc
			var prog := 1.0 - clampf(position.distance_to(aim) / dist_total, 0.0, 1.0)
			var up := Vector3.UP * arc * cos(prog * PI) * (0.5 if arc < 3.0 else 0.9 * clampf(dist_total / 10.0, 0.4, 1.4))
			look_at(position + dir + up * 0.1, Vector3.UP)
			position += (dir * spd + up) * delta
			return true
	# free flight
	position += dir * spd * delta
	if dir.length_squared() > 0.0:
		look_at(position + dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	if position.y < game.ground_height(Vector2(position.x, position.z)) - 0.1:
		Vfx.sparks(position, color_of(kind), 5)
		if splash > 0.0:
			_splash_at(position, null)
		return false
	for e in game.query_entities(Vector2(position.x, position.z), 1.6):
		if e.alive and e.team != 0 and game.hostile(e.team, team):
			var hy: float = e.position.y + 1.0 * e.scale.y
			if absf(position.y - hy) < 1.4 * maxf(1.0, e.scale.y) + (e.radius if e.is_building else 0.0) * 2.0:
				_hit(e)
				return false
	return true


func _hit(e: Entity) -> void:
	var c := color_of(kind)
	var amount := dmg * (1.75 if crit else 1.0)
	e.take_damage(amount, src if is_instance_valid(src) else null, crit)
	if e is Unit and slow > 0.0:
		(e as Unit).slow_amt = slow
		(e as Unit).slow_t = 2.5
	Vfx.sparks(position, c, 10 if not crit else 18)
	Audio.play("arrow_hit" if kind in ["arrow", "axe"] else ("explosion" if kind == "bomb" else "magic_hit"), position, -8.0 if kind != "bomb" else -14.0)
	if kind == "bomb" or kind == "boulder":
		Vfx.explosion(position, maxf(splash, 1.2) * 0.5, c)
	if crit:
		game.hitstop(0.06)
	if splash > 0.0:
		_splash_at(position, e)


func _splash_at(p: Vector3, skip: Entity) -> void:
	Vfx.ring(p, splash, color_of(kind))
	for o in game.query_units(Vector2(p.x, p.z), splash):
		if o != skip and o.alive and game.hostile(o.team, team) and o.team != Defs.TEAM_WILD:
			o.take_damage(dmg * 0.5, src if is_instance_valid(src) else null)
