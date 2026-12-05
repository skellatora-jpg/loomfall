class_name Zones
## Lingering ability effects: ground clouds that tick (spore cloud, mist veil, regrowth, tremor
## fields), delayed blasts (volatile brew) and temporary walls (thicket / earth wall) that block
## the nav grid and are restored afterwards. Updated by Game._process.

## kind: "spore" (dmg + slow to enemies), "mist" (slow + blind enemies), "regrow" (heal allies),
## "fuse" (detonates once when t runs out)
static func add(g: Game, kind: String, pos: Vector2, r: float, dur: float, src: Unit, power: float) -> void:
	var z := {"kind": kind, "pos": pos, "r": r, "t": dur, "tick": 0.0, "team": src.team if src else 0,
		"src": src, "power": power, "node": null}
	var col := _col(kind)
	var root := Vfx.root()
	if root:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.05
		cm.radial_segments = 32
		cm.rings = 1
		m.mesh = cm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = Vfx.mat(Color(col.r, col.g, col.b) * 0.35, 1.0)
		root.add_child(m)
		m.global_position = Vector3(pos.x, g.ground_height(pos) + 0.12, pos.y)
		m.scale = Vector3(r, 1.0, r) if kind != "fuse" else Vector3(0.6, 1, 0.6)
		z.node = m
	g.zones.append(z)


static func _col(kind: String) -> Color:
	match kind:
		"spore": return Color(0.6, 1.0, 0.35)
		"mist": return Color(0.75, 0.7, 1.0)
		"regrow": return Color(0.5, 1.0, 0.6)
		"fuse": return Color(1.0, 0.5, 0.9)
	return Color.WHITE


## Raise a temporary wall of `n` posts along a line centred at `c`, perpendicular to `aim`.
static func wall(g: Game, kind: String, c: Vector2, aim: Vector2, n: int, dur: float) -> void:
	var side := aim.orthogonal()
	var cells := {}
	var node := Node3D.new()
	var root := Vfx.root()
	if root == null:
		return
	root.add_child(node)
	var mesh := ModelFactory.prop_mesh("bramble" if kind == "thicket" else "earthwall", 0)
	for i in n:
		var q := c + side * (i - (n - 1) * 0.5) * 1.6
		if g.nav.is_blocked(q):
			continue
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cx := int(q.x) + dx
				var cz := int(q.y) + dz
				if Vector2(cx + 0.5, cz + 0.5).distance_to(q) > 1.0:
					continue
				var key := Vector2i(cx, cz)
				if cx < 0 or cz < 0 or cx >= g.nav.size or cz >= g.nav.size:
					continue
				var old: int = g.nav.solid[cz * g.nav.size + cx]
				if old == 0 and not cells.has(key):
					cells[key] = true
					g.nav.set_cell(cx, cz, 1)
		var m := ModelFactory.mi(mesh)
		node.add_child(m)
		m.position = Vector3(q.x, g.ground_height(q) - 2.2, q.y)
		m.rotation.y = randf() * TAU
		m.scale = Vector3.ONE * randf_range(0.85, 1.15)
		var tw := m.create_tween()
		tw.tween_property(m, "position:y", g.ground_height(q), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Vfx.dust(Vector3(q.x, g.ground_height(q) + 0.2, q.y))
		# shove units out of the posts
		for u in g.query_units(q, 1.3):
			if u.alive:
				var push: Vector2 = u.p2() - q
				if push.length_squared() < 0.01:
					push = aim
				u.knock += push.normalized() * 8.0
	g.zones.append({"kind": "wall", "t": dur, "cells": cells.keys(), "node": node, "pos": c, "r": 0.0, "tick": 0.0, "team": 0, "src": null, "power": 0.0})


static func update(g: Game, delta: float) -> void:
	var i := 0
	while i < g.zones.size():
		var z: Dictionary = g.zones[i]
		z.t -= delta
		z.tick -= delta
		if z.kind != "wall" and z.kind != "fuse" and z.tick <= 0.0:
			z.tick = 0.5
			_tick(g, z)
		if z.t <= 0.0:
			_end(g, z)
			g.zones.remove_at(i)
		else:
			i += 1


static func _tick(g: Game, z: Dictionary) -> void:
	var p3 := Vector3(z.pos.x, g.ground_height(z.pos) + 0.6, z.pos.y)
	var col := _col(z.kind)
	Vfx.sparks(p3 + Vector3(randf_range(-z.r, z.r) * 0.6, 0, randf_range(-z.r, z.r) * 0.6), col, 4)
	var src: Unit = z.src if is_instance_valid(z.src) else null
	for u in g.query_units(z.pos, z.r):
		if not u.alive or u.team == Defs.TEAM_WILD:
			continue
		var friend := g.allied(u.team, z.team)
		match z.kind:
			"spore":
				if not friend:
					u.take_damage(z.power * 0.5, src)
					u.slow_amt = maxf(u.slow_amt, 0.3)
					u.slow_t = maxf(u.slow_t, 0.8)
			"mist":
				if not friend:
					u.slow_amt = maxf(u.slow_amt, 0.35)
					u.slow_t = maxf(u.slow_t, 0.8)
					u.blind_t = maxf(u.blind_t, 0.8)
			"regrow":
				if friend:
					u.heal(z.power * 0.5)


static func _end(g: Game, z: Dictionary) -> void:
	if z.kind == "wall":
		for key in z.cells:
			var k: Vector2i = key
			if g.nav.solid[k.y * g.nav.size + k.x] == 1:
				g.nav.set_cell(k.x, k.y, 0)
		var node: Node3D = z.node
		if is_instance_valid(node):
			for c in node.get_children():
				Vfx.dust(c.global_position + Vector3(0, 0.3, 0))
			var tw := node.create_tween()
			tw.tween_property(node, "position:y", -3.0, 0.6)
			tw.tween_callback(node.queue_free)
		return
	if z.kind == "fuse":
		var src: Unit = z.src if is_instance_valid(z.src) else null
		var p3 := Vector3(z.pos.x, g.ground_height(z.pos) + 0.5, z.pos.y)
		Vfx.explosion(p3, z.r * 0.6, Color(1.0, 0.5, 0.9))
		Vfx.ring(p3, z.r, Color(0.8, 1.0, 0.4), 0.5)
		Audio.play("explosion", p3)
		g.shake(0.6, p3)
		for e in g.query_entities(z.pos, z.r):
			if e.alive and g.hostile(e.team, z.team) and e.team != Defs.TEAM_WILD and not e.def.get("object", false):
				e.take_damage(z.power, src)
				if e is Unit:
					(e as Unit).knock += (e.p2() - z.pos).normalized() * 10.0
	var n: Node3D = z.node
	if is_instance_valid(n):
		var tw := n.create_tween()
		tw.tween_property(n, "scale", n.scale * 1.15, 0.3)
		tw.tween_callback(n.queue_free)
