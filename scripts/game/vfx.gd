class_name Vfx
## Anime-style spell & impact VFX: sparks, slash crescents, expanding rings, light pillars, beams,
## explosions, dust. All additive, short-lived, tweened.

static var _mats := {}
static var _crescent: ArrayMesh
static var _spark_mesh: QuadMesh


static func root() -> Node3D:
	return Game.I.fx_root if Game.I else null


static func mat(c: Color, intensity := 2.0) -> ShaderMaterial:
	var key := c.to_html() + str(intensity)
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fx_add.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("intensity", intensity)
	_mats[key] = m
	return m


static func _fade(node: Node3D, m: ShaderMaterial, dur: float, grow := 1.0) -> void:
	var inst := m.duplicate() as ShaderMaterial
	for c in node.get_children():
		if c is GeometryInstance3D:
			c.material_override = inst
	if node is GeometryInstance3D:
		node.material_override = inst
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(v: float): inst.set_shader_parameter("alpha", v), 1.0, 0.0, dur)
	if grow != 1.0:
		tw.tween_property(node, "scale", node.scale * grow, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_callback(node.queue_free)


static func sparks(p: Vector3, c: Color, n := 8) -> void:
	var r := root()
	if r == null or Game.I.fx_count > 60:
		return
	var ps := CPUParticles3D.new()
	if _spark_mesh == null:
		_spark_mesh = QuadMesh.new()
		_spark_mesh.size = Vector2(0.12, 0.12)
	ps.mesh = _spark_mesh
	ps.material_override = mat(c, 2.5)
	ps.one_shot = true
	ps.explosiveness = 1.0
	ps.amount = n
	ps.lifetime = 0.35
	ps.direction = Vector3.UP
	ps.spread = 180.0
	ps.initial_velocity_min = 4.0
	ps.initial_velocity_max = 9.0
	ps.gravity = Vector3(0, -14, 0)
	ps.scale_amount_min = 0.6
	ps.scale_amount_max = 1.4
	ps.particle_flag_align_y = true
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(ps)
	ps.global_position = p
	ps.emitting = true
	Game.I.fx_count += 1
	ps.get_tree().create_timer(0.6).timeout.connect(Vfx._fx_done.bind(ps))


static func _crescent_mesh() -> ArrayMesh:
	if _crescent:
		return _crescent
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 16
	for i in seg:
		var a0 := lerpf(-1.2, 1.2, float(i) / seg)
		var a1 := lerpf(-1.2, 1.2, float(i + 1) / seg)
		var w0 := sin(PI * float(i) / seg) * 0.35
		var w1 := sin(PI * float(i + 1) / seg) * 0.35
		var o0 := Vector3(sin(a0), 0, -cos(a0))
		var o1 := Vector3(sin(a1), 0, -cos(a1))
		var p0 := o0 * 1.0
		var p1 := o1 * 1.0
		var q0 := o0 * (1.0 - w0)
		var q1 := o1 * (1.0 - w1)
		for v in [p0, q0, p1, p1, q0, q1]:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(0, 0.5))
			st.add_vertex(v)
	_crescent = st.commit()
	return _crescent


static func slash(p: Vector3, yaw: float, c: Color, size := 2.0, tilt := 0.0) -> void:
	var r := root()
	if r == null:
		return
	var m := MeshInstance3D.new()
	m.mesh = _crescent_mesh()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(m)
	m.global_position = p
	m.rotation = Vector3(0, yaw, tilt)
	m.scale = Vector3.ONE * size
	_fade(m, mat(c, 2.4), 0.22, 1.25)


static func ring(p: Vector3, radius: float, c: Color, dur := 0.45) -> void:
	var r := root()
	if r == null:
		return
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 4
	m.mesh = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(m)
	m.global_position = p + Vector3(0, 0.3, 0)
	m.scale = Vector3(radius * 0.3, 0.3, radius * 0.3)
	_fade(m, mat(c, 2.2), dur, 3.3)


static func pillar(p: Vector3, c: Color, dur := 1.0, radius := 1.2, h := 14.0) -> void:
	var r := root()
	if r == null:
		return
	var m := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = radius * 0.6
	cy.bottom_radius = radius
	cy.height = h
	cy.radial_segments = 12
	cy.cap_top = false
	cy.cap_bottom = false
	m.mesh = cy
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(m)
	m.global_position = p + Vector3(0, h * 0.5, 0)
	_fade(m, mat(c, 1.4), dur, 1.0)
	ring(p, radius * 2.0, c, dur * 0.6)


static func beam(a: Vector3, b: Vector3, c: Color, width := 0.5, dur := 0.35) -> void:
	var r := root()
	if r == null:
		return
	var m := MeshInstance3D.new()
	var bx := BoxMesh.new()
	var L := a.distance_to(b)
	bx.size = Vector3(width, width, L)
	m.mesh = bx
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(m)
	m.global_position = (a + b) * 0.5
	if L > 0.02:
		m.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
	_fade(m, mat(c, 2.6), dur, 1.0)


static func explosion(p: Vector3, radius: float, c: Color) -> void:
	var r := root()
	if r == null:
		return
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 12
	s.rings = 6
	m.mesh = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(m)
	m.global_position = p
	m.scale = Vector3.ONE * radius * 0.25
	_fade(m, mat(c, 2.0), 0.5, 4.0)
	ring(p, radius, c, 0.6)
	sparks(p, c, 24)


static func dust(p: Vector3) -> void:
	var r := root()
	if r == null or Game.I.fx_count > 60:
		return
	var ps := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	ps.mesh = q
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.85, 0.78, 0.65, 0.5)
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ps.material_override = dm
	ps.one_shot = true
	ps.explosiveness = 0.9
	ps.amount = 6
	ps.lifetime = 0.8
	ps.spread = 70.0
	ps.direction = Vector3.UP
	ps.initial_velocity_min = 1.0
	ps.initial_velocity_max = 2.5
	ps.gravity = Vector3(0, 0.5, 0)
	ps.scale_amount_min = 0.8
	ps.scale_amount_max = 1.8
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(ps)
	ps.global_position = p
	ps.emitting = true
	Game.I.fx_count += 1
	ps.get_tree().create_timer(1.0).timeout.connect(Vfx._fx_done.bind(ps))


static func _fx_done(ps) -> void:
	if Game.I and is_instance_valid(Game.I):
		Game.I.fx_count -= 1
	if is_instance_valid(ps):
		ps.queue_free()
