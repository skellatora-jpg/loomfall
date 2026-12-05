class_name Possession
extends Node
## Seamless RTS <-> 3rd-person soldier possession.
## States: idle (RTS) -> transition down -> active (over-the-shoulder) -> transition up -> idle.
## While possessed: WASD, mouse-look, Space jump, Shift dodge-roll, LMB attack (combo / aimed shots),
## RMB block (tap = parry), 1-4 abilities. Commander's Presence aura buffs nearby allies.

const TRANSITION := 0.8
const GRAVITY := 22.0
const JUMP_V := 8.6

var game: Game
var active := false
var transitioning := false
var unit: Unit = null
var cam_yaw := 0.0
var cam_pitch := -0.18
var trans_t := 0.0
var trans_from := Transform3D()
var going_down := true
var roll_cd := 0.0
var roll_t := 0.0
var invuln := 0.0
var combo_t := 0.0
var lmb_held := false
var started_at := 0.0
var death_release_t := -1.0
var aura: MeshInstance3D
var aim_point := Vector3.ZERO
var aim_enemy: Entity = null
var hurt_flash := 0.0
var sens := 0.0032


func setup(g: Game) -> void:
	game = g


func unit_pos() -> Vector3:
	return unit.position if unit and is_instance_valid(unit) else game.rts.focus


# ---------------------------------------------------------------------- enter / exit
func possess(u: Unit) -> void:
	if u == null or not is_instance_valid(u) or not u.alive or u.team != Defs.TEAM_PLAYER or game.game_over:
		return
	if active and unit == u:
		release()
		return
	if active and unit:
		_unbind()
	unit = u
	u.stop()
	u.possessed = true
	u.y_vel = 0.0
	u.airborne = false
	cam_yaw = u.rotation.y
	cam_pitch = -0.16
	active = true
	transitioning = true
	going_down = true
	trans_t = 0.0
	trans_from = game.camera.global_transform
	started_at = Time.get_ticks_msec() / 1000.0
	death_release_t = -1.0
	game.rts.cancel_mode()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_make_aura()
	Audio.play("possess")
	game.notify("Possessing %s — Commander's Presence empowers nearby allies." % u.display_name(), Color(0.6, 1.0, 1.0))
	if game.hud:
		game.hud.set_possession(true)


func _unbind() -> void:
	if unit and is_instance_valid(unit):
		unit.possessed = false
		unit.blocking = false
		unit.airborne = false
		unit.y_vel = 0.0
		# snap back onto navigable ground
		var p := game.nav.nearest_free(unit.p2(), 8)
		unit.position = Vector3(p.x, game.ground_height(p), p.y)
	if aura:
		aura.queue_free()
		aura = null


func release() -> void:
	if not active:
		return
	var at := unit.position if unit and is_instance_valid(unit) else game.rts.focus
	_unbind()
	active = false
	transitioning = true
	going_down = false
	trans_t = 0.0
	trans_from = game.camera.global_transform
	game.rts.center_on(at)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.play("release")
	if game.hud:
		game.hud.set_possession(false)
	unit = null


func on_unit_died() -> void:
	# let the death play out briefly, then swoop back up
	death_release_t = 0.9
	game.notify("%s has fallen. Returning to command..." % unit.display_name(), Color(1.0, 0.6, 0.5))


func _make_aura() -> void:
	aura = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(24, 24)
	q.orientation = PlaneMesh.FACE_Y
	aura.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ring.gdshader")
	m.set_shader_parameter("tex", load("res://assets/ui/ring.png"))
	m.set_shader_parameter("color", Color(0.4, 0.95, 1.0, 0.35))
	aura.material_override = m
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.fx_root.add_child(aura)


# ---------------------------------------------------------------------- camera
func _cam_target() -> Transform3D:
	var s := unit.rig.scale.y if unit and is_instance_valid(unit) else 1.0
	var base := unit.position if unit and is_instance_valid(unit) else game.rts.focus
	var head := base + Vector3(0, 1.75 * s, 0)
	var fwd := Vector3(-sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dist := 3.4 + (s - 1.0) * 2.2
	var pos := head - fwd * dist + right * 0.75 * s + Vector3(0, 0.25, 0)
	var gh := game.ground_height(Vector2(pos.x, pos.z)) + 0.5
	pos.y = maxf(pos.y, gh)
	return Transform3D.IDENTITY.translated(pos).looking_at(head + right * 0.75 * s + fwd * 6.0, Vector3.UP)


func _process(delta: float) -> void:
	var rd := delta / maxf(Engine.time_scale, 0.05)
	hurt_flash = maxf(0.0, hurt_flash - rd * 2.0)
	if transitioning:
		trans_t += rd / TRANSITION
		var k := clampf(trans_t, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0) if going_down else k * k * (3.0 - 2.0 * k)
		var target := _cam_target() if going_down else game.rts.camera_transform_for(game.rts.focus)
		var from_q := trans_from.basis.get_rotation_quaternion()
		var to_q := target.basis.get_rotation_quaternion()
		var pos := trans_from.origin.lerp(target.origin, k)
		# arc upward a little so the swoop feels cinematic
		pos.y += sin(k * PI) * (4.0 if going_down else 6.0)
		game.camera.global_transform = Transform3D(Basis(from_q.slerp(to_q, k)), pos)
		game.camera.fov = lerpf(45.0, 62.0, k) if going_down else lerpf(62.0, 45.0, k)
		if trans_t >= 1.0:
			transitioning = false
	if not active:
		return
	if unit == null or not is_instance_valid(unit):
		release()
		return
	if death_release_t >= 0.0:
		death_release_t -= rd
		if death_release_t <= 0.0:
			release()
			return
	# browser may drop pointer lock (Esc) -> treat as release
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and Time.get_ticks_msec() / 1000.0 - started_at > 0.6 and not game.hud.paused:
		if OS.has_feature("web"):
			release()
			return
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if unit.alive:
		_control(delta)
	if aura:
		aura.position = unit.position + Vector3(0, 0.15, 0)
		aura.rotation.y += delta * 0.4
	if not transitioning:
		var t := _cam_target()
		t.origin += game.shake_offset()
		game.camera.global_transform = t
	_update_aim()


func _control(delta: float) -> void:
	var u := unit
	roll_cd = maxf(0.0, roll_cd - delta)
	invuln = maxf(0.0, invuln - delta)
	combo_t -= delta
	if combo_t <= 0.0:
		u.combo = 0
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): input.y -= 1
	if Input.is_key_pressed(KEY_S): input.y += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	input = input.normalized()
	var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
	var right := Vector2(cos(cam_yaw), -sin(cam_yaw))
	var wish := (right * input.x + fwd * -input.y)
	u.blocking = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and roll_t <= 0.0 and u.stun <= 0.0
	var spd := u.speed * 1.15 * (1.0 - u.slow_amt) * game.team_speed_mult(u.team)
	if u.blocking:
		spd *= 0.45
	if u.swing_t >= 0.0 and u.proj == "":
		spd *= 0.35
	var vel := wish * spd
	if roll_t > 0.0:
		roll_t -= delta
		vel = u.dash_vel
	elif u.stun > 0.0:
		vel = Vector2.ZERO
	if u.dash_t > 0.0 and roll_t <= 0.0:
		u.dash_t -= delta
		vel = u.dash_vel
	vel += u.knock
	u.knock = u.knock.move_toward(Vector2.ZERO, delta * 20.0)
	# horizontal move with platform-aware collision
	var p := u.p2()
	var np := p + vel * delta
	if _blocked(np, u.position.y):
		var a := Vector2(np.x, p.y)
		var b := Vector2(p.x, np.y)
		if not _blocked(a, u.position.y):
			np = a
		elif not _blocked(b, u.position.y):
			np = b
		else:
			np = p
	u.position.x = np.x
	u.position.z = np.y
	u.move_speed_now = vel.length() if roll_t <= 0.0 else 0.0
	# vertical
	u.y_vel -= GRAVITY * delta
	u.position.y += u.y_vel * delta
	var gh := game.ground_height_ext(np, u.position.y)
	if u.position.y <= gh:
		if u.airborne and u.y_vel < -6.0:
			Vfx.dust(u.position)
		u.position.y = gh
		u.y_vel = 0.0
		u.airborne = false
	elif u.position.y > gh + 0.25:
		u.airborne = true
	# facing: toward camera when fighting/aiming, else movement
	var want_face := u.rotation.y
	if u.blocking or u.swing_t >= 0.0 or lmb_held or u.proj != "":
		want_face = cam_yaw
	elif vel.length() > 0.3:
		want_face = atan2(-vel.x, -vel.y)
	if roll_t <= 0.0:
		u.rotation.y = lerp_angle(u.rotation.y, want_face, clampf(delta * 14.0, 0, 1))
	# continuous attack while holding LMB
	if lmb_held and u.swing_t < 0.0 and u.atk_timer <= 0.0 and roll_t <= 0.0 and not u.blocking:
		_attack()
	# footsteps
	if u.move_speed_now > 1.0 and not u.airborne:
		u.step_t -= delta * u.move_speed_now
		if u.step_t <= 0.0:
			u.step_t = 2.2
			Audio.play("step", u.position, -14.0)


func _blocked(p: Vector2, y: float) -> bool:
	var nav := game.nav
	var x := int(p.x)
	var z := int(p.y)
	if x < 0 or z < 0 or x >= nav.size or z >= nav.size:
		return true
	var v := nav.solid[z * nav.size + x]
	if v == 0:
		return false
	if v == 3:
		return game.platform_wall(p, y)
	return true


# ---------------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if not active or unit == null or not is_instance_valid(unit) or game.hud.paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		cam_yaw -= mm.relative.x * sens
		cam_pitch = clampf(cam_pitch - mm.relative.y * sens, -1.0, 0.7)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and mb.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if mb.button_index == MOUSE_BUTTON_LEFT:
			lmb_held = mb.pressed
			if mb.pressed and unit.alive:
				_attack()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and unit.alive:
			unit.parry_window = 0.22
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		match k.keycode:
			KEY_F, KEY_ESCAPE:
				release()
			KEY_SPACE:
				if unit.alive and not unit.airborne and roll_t <= 0.0:
					unit.y_vel = JUMP_V
					unit.airborne = true
					Audio.play("dodge", unit.position, -12.0)
			KEY_SHIFT:
				_roll()
			KEY_1, KEY_2, KEY_3, KEY_4:
				var i := k.keycode - KEY_1
				if i < unit.abilities.size():
					var ab: String = unit.abilities[i]
					var aim := Vector2(-sin(cam_yaw), -cos(cam_yaw))
					if not Abilities.cast(unit, ab, aim):
						Audio.play("error", Vector3.INF, -10.0)
			KEY_TAB:
				game.rts.possess_random()
		get_viewport().set_input_as_handled()


func _roll() -> void:
	var u := unit
	if not u.alive or roll_cd > 0.0 or u.airborne:
		return
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): input.y -= 1
	if Input.is_key_pressed(KEY_S): input.y += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
	var right := Vector2(cos(cam_yaw), -sin(cam_yaw))
	var dir := (right * input.x + fwd * -input.y)
	if dir.length() < 0.1:
		dir = -fwd
	dir = dir.normalized()
	u.rotation.y = atan2(-dir.x, -dir.y)
	u.dash_vel = dir * 13.0
	roll_t = 0.38
	roll_cd = 0.75
	invuln = 0.4
	u.swing_t = -1.0
	u.anim_lock = 0.38
	u.lock_anim = "roll"
	u.rig.set_anim("roll", 0.0)
	Audio.play("dodge", u.position)


func _attack() -> void:
	var u := unit
	if u.swing_t >= 0.0 or u.atk_timer > 0.0 or roll_t > 0.0 or u.stun > 0.0:
		return
	u.rotation.y = cam_yaw
	u.combo = (u.combo % 3) + 1
	combo_t = 1.3
	u.start_attack(null)
	if u.proj == "":
		u.atk_timer = u.atk_cd * 0.7    # possessed melee swings a bit faster
		u.swing_dur = clampf(u.swing_dur * 0.85, 0.32, 0.9)
	else:
		u.atk_timer = u.atk_cd * 0.6


## Called by Unit at the impact frame of a possessed swing.
func on_swing_impact(u: Unit) -> void:
	var face := Vector2(-sin(u.rotation.y), -cos(u.rotation.y))
	var heavy := u.combo == 3
	if u.proj != "":
		var from := u.rig.weapon_tip.global_position if u.rig.weapon_tip else u.position + Vector3(0, 1.5, 0)
		var dir := (aim_point - from).normalized()
		var crit := aim_enemy != null
		var p := Projectile.fire_dir(game, u, from, dir, u.proj, u.current_damage(), u.splash, crit)
		if crit:
			p.spd *= 1.2
		return
	var reach := u.atk_range + 1.3 * u.rig.scale.x
	var hit_any := false
	var c := Color(0.6, 1.0, 1.0) if game.faction_of(u.team) == "sun" else Color(1.0, 0.4, 0.3)
	Vfx.slash(u.position + Vector3(0, 1.15 * u.rig.scale.y, 0) + Vector3(face.x, 0, face.y) * 0.5, u.rotation.y, c, (1.9 if not heavy else 2.6) * u.rig.scale.x, (0.5 if u.combo == 1 else -0.5) if not heavy else 0.0)
	for e in game.query_entities(u.p2(), reach + 3.0):
		if not e.alive or game.allied(e.team, u.team):
			continue
		var rel: Vector2 = e.p2() - u.p2()
		var d: float = rel.length() - e.radius
		if d > reach:
			continue
		if rel.length() > 0.6 and rel.normalized().dot(face) < 0.2:
			continue
		var dmg := u.current_damage() * (1.5 if heavy else 1.0)
		u.deal_melee(e, dmg * (1.75 if heavy else 1.0), heavy)
		if e is Unit and heavy:
			(e as Unit).knock += face * 6.0
		hit_any = true
	if hit_any:
		game.hitstop(0.05 if not heavy else 0.085)
		game.shake(0.25 if not heavy else 0.45, u.position)


func block_result(defender: Unit, attacker: Entity) -> float:
	if invuln > 0.0:
		return 0.0
	if not defender.blocking or attacker == null or not is_instance_valid(attacker):
		return 1.0
	var face := Vector2(-sin(defender.rotation.y), -cos(defender.rotation.y))
	var to_att := (attacker.p2() - defender.p2()).normalized()
	if face.dot(to_att) < 0.15:
		return 1.0
	var spark_at := defender.position + Vector3(0, 1.2 * defender.rig.scale.y, 0) + Vector3(to_att.x, 0, to_att.y) * 0.6
	if defender.parry_window > 0.0:
		defender.parry_window = 0.0
		if attacker is Unit:
			var a := attacker as Unit
			a.stun = 0.9
			a.swing_t = -1.0
			a.knock += to_att * 5.0
		Vfx.sparks(spark_at, Color(0.7, 1.0, 1.0), 26)
		Vfx.ring(spark_at, 1.0, Color(0.7, 1.0, 1.0), 0.3)
		Audio.play("parry", defender.position)
		game.float_text(spark_at + Vector3(0, 0.6, 0), "PARRY!", Color(0.6, 1.0, 1.0))
		game.hitstop(0.1)
		return 0.0
	Vfx.sparks(spark_at, Color(1.0, 0.85, 0.5), 12)
	Audio.play("block", defender.position, -2.0)
	defender.anim_lock = 0.15
	defender.lock_anim = "block"
	return 0.22


func on_owner_damaged(amount: float) -> void:
	hurt_flash = clampf(hurt_flash + amount / 120.0, 0.0, 1.0)
	game.shake(clampf(amount / 80.0, 0.1, 0.5), unit.position if unit else Vector3.ZERO)


func _update_aim() -> void:
	var cam := game.camera
	var vp := get_viewport().get_visible_rect().size
	var center := vp * 0.5
	var o := cam.project_ray_origin(center)
	var d := cam.project_ray_normal(center)
	aim_enemy = null
	var best_t := 80.0
	for e in game.query_entities(Vector2(o.x, o.z) + Vector2(d.x, d.z).normalized() * 30.0, 45.0):
		if not e.alive or e.team == unit.team or e.team == Defs.TEAM_WILD:
			continue
		var c: Vector3 = e.position + Vector3(0, (1.1 * e.scale.y) if not e.is_building else 2.0, 0)
		var t := (c - o).dot(d)
		if t < 2.0 or t > best_t:
			continue
		var closest := o + d * t
		var tol: float = (0.75 * maxf(1.0, e.radius)) if not e.is_building else e.radius
		if closest.distance_to(c) < tol:
			best_t = t
			aim_enemy = e
	if aim_enemy:
		aim_point = aim_enemy.position + Vector3(0, 1.1 * aim_enemy.scale.y if not aim_enemy.is_building else 2.0, 0)
	else:
		var t := 1.0
		aim_point = o + d * 60.0
		while t < 60.0:
			var p := o + d * t
			if p.y < game.ground_height(Vector2(p.x, p.z)):
				aim_point = p
				break
			t += 0.75
