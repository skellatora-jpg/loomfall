class_name UnitRig
extends Node3D
## Procedurally animated hierarchy for bipeds and quadrupeds.
## Anim names: idle, walk, attack, shoot, cast, block, work, death, roll, jump, stagger, slam

var kind := "biped"
var hips: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var cape: Node3D
var head: Node3D        # quadruped head pivot
var legs: Array = []    # quadruped legs [fl, fr, bl, br]
var tail: Node3D
var weapon_tip: Node3D
var hips_base := 0.95
var anim := "idle"
var anim_t := 0.0       # 0..1 progress for one-shot anims
var time := 0.0
var walk_phase := 0.0
var meshes: Array[MeshInstance3D] = []
var heavy := false      # big units (slower swings)


func set_anim(a: String, t := 0.0) -> void:
	anim = a
	anim_t = t


func animate(delta: float, speed: float) -> void:
	time += delta
	walk_phase += delta * speed * (2.6 if kind == "biped" else 2.0) / max(scale.x, 0.6)
	if kind == "biped":
		_biped(delta, speed)
	else:
		_quad(delta, speed)


static func _e(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _biped(delta: float, speed: float) -> void:
	var hy := hips_base
	var hr := Vector3.ZERO
	var al := Vector3(0.12, 0.0, 0.10)
	var ar := Vector3(0.18, 0.0, -0.10)
	var ll := 0.0
	var lr := 0.0
	var cp := 0.12
	var root_x := 0.0
	var root_y := 0.0
	var sharp := 14.0
	match anim:
		"idle":
			var b := sin(time * 2.0)
			hy += b * 0.012
			al.x += b * 0.03
			ar.x += b * 0.03
			cp += sin(time * 1.3) * 0.04
		"walk":
			var s := sin(walk_phase)
			ll = s * 0.75
			lr = -s * 0.75
			al.x = 0.12 - s * 0.45
			ar.x = 0.3 + s * 0.35
			hy += absf(cos(walk_phase)) * 0.05 - 0.02
			hr.y = s * 0.08
			cp = 0.3 + absf(s) * 0.15 + speed * 0.03
		"attack", "slam":
			var t := anim_t
			if t < 0.42:
				var k := _e(t / 0.42)
				ar = Vector3(lerpf(0.3, 2.75, k), 0.0, lerpf(-0.1, -0.45, k))
				hr.y = lerpf(0.0, 0.45, k)
				al.x = lerpf(0.12, 0.6, k)
				ll = -0.25 * k
				lr = 0.2 * k
			elif t < 0.6:
				var k := _e((t - 0.42) / 0.18)
				ar = Vector3(lerpf(2.75, -0.15, k), 0.0, lerpf(-0.45, 0.45, k))
				hr.y = lerpf(0.45, -0.55, k)
				hr.x = lerpf(0.0, 0.18, k)
				al.x = 0.6
				ll = lerpf(-0.25, 0.4, k)
				lr = lerpf(0.2, -0.3, k)
				sharp = 40.0
			else:
				var k := _e((t - 0.6) / 0.4)
				ar = Vector3(lerpf(-0.15, 0.25, k), 0.0, lerpf(0.45, -0.1, k))
				hr.y = lerpf(-0.55, 0.0, k)
				hr.x = lerpf(0.18, 0.0, k)
				al.x = lerpf(0.6, 0.12, k)
				ll = lerpf(0.4, 0.0, k)
				lr = lerpf(-0.3, 0.0, k)
			if anim == "slam":
				al = ar * Vector3(1, 1, -1)
		"shoot":
			var t := anim_t
			al = Vector3(1.55, 0.0, 0.0)
			ar = Vector3(1.5, 0.0, lerpf(0.0, 0.55, _e(t / 0.6)) if t < 0.62 else 0.0)
			hr.y = 0.35
		"cast":
			var k := sin(PI * clampf(anim_t, 0.0, 1.0))
			al = Vector3(lerpf(0.1, 2.3, k), 0.0, lerpf(0.1, 0.35, k))
			ar = Vector3(lerpf(0.2, 2.5, k), 0.0, lerpf(-0.1, -0.35, k))
			hy -= 0.05 * k
			cp = 0.25 + 0.3 * k
		"block":
			al = Vector3(1.15, 0.0, 0.55)
			ar = Vector3(0.6, 0.0, -0.3)
			hy -= 0.09
			ll = 0.35
			lr = -0.25
			hr.y = -0.15
		"work":
			var s := sin(time * 7.0)
			ar = Vector3(1.2 + s * 1.0, 0.0, -0.15)
			al = Vector3(1.0 + s * 0.8, 0.0, 0.15)
			hy -= 0.06
			hr.x = 0.15 + s * 0.1
		"death":
			var k := _e(anim_t)
			root_x = -1.45 * k
			root_y = -0.1 * k
			al = Vector3(2.4 * k, 0.0, 0.8 * k)
			ar = Vector3(2.2 * k, 0.0, -0.8 * k)
			ll = 0.3 * k
			sharp = 10.0
		"roll":
			root_x = -TAU * _e(anim_t)
			root_y = 0.25 * sin(PI * anim_t)
			hy -= 0.25
			ll = 1.2
			lr = 1.2
			al.x = 1.2
			ar.x = 1.2
			sharp = 60.0
		"jump":
			ll = 0.6
			lr = -0.2
			al = Vector3(-0.4, 0, 0.6)
			ar = Vector3(-0.3, 0, -0.6)
			cp = 0.6
		"stagger":
			var k := sin(PI * clampf(anim_t, 0.0, 1.0))
			hr.x = -0.35 * k
			al.z = 0.6 * k
			ar.z = -0.6 * k
			hy -= 0.05 * k
	var f := clampf(sharp * delta, 0.0, 1.0)
	if anim == "roll" or anim == "death":
		rotation.x = lerpf(rotation.x, root_x, f) if anim == "death" else root_x
	else:
		rotation.x = lerpf(rotation.x, 0.0, f)
	position.y = lerpf(position.y, root_y, f)
	hips.position.y = lerpf(hips.position.y, hy, f)
	hips.rotation = hips.rotation.lerp(hr, f)
	arm_l.rotation = arm_l.rotation.lerp(al, f)
	arm_r.rotation = arm_r.rotation.lerp(ar, f)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, ll, f)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, lr, f)
	leg_l.position.y = hips.position.y - 0.02
	leg_r.position.y = hips.position.y - 0.02
	if cape:
		cape.rotation.x = lerpf(cape.rotation.x, cp, clampf(6.0 * delta, 0.0, 1.0))


func _quad(delta: float, speed: float) -> void:
	var f := clampf(12.0 * delta, 0.0, 1.0)
	var head_x := 0.0
	var body_x := 0.0
	var body_y := 0.0
	var roll_z := 0.0
	var lr := [0.0, 0.0, 0.0, 0.0]
	match anim:
		"idle":
			head_x = 0.05 * sin(time * 1.5)
			if fmod(time, 9.0) > 6.5:
				head_x = 0.7  # graze
		"walk":
			var s := sin(walk_phase)
			lr = [s * 0.6, -s * 0.6, -s * 0.6, s * 0.6]
			body_y = absf(s) * 0.05
			head_x = -0.05
		"attack", "slam":
			var k := sin(PI * clampf(anim_t, 0.0, 1.0))
			head_x = 0.6 * k
			body_x = 0.12 * k
			lr = [-0.5 * k, -0.5 * k, 0.3 * k, 0.3 * k]
		"death":
			roll_z = 1.4 * _e(anim_t)
		"stagger":
			body_x = -0.2 * sin(PI * clampf(anim_t, 0.0, 1.0))
	if hips:
		hips.rotation.x = lerpf(hips.rotation.x, body_x, f)
		hips.position.y = lerpf(hips.position.y, hips_base + body_y, f)
	if head:
		head.rotation.x = lerpf(head.rotation.x, head_x, f)
	rotation.z = lerpf(rotation.z, roll_z, f)
	for i in legs.size():
		legs[i].rotation.x = lerpf(legs[i].rotation.x, lr[i], f)
	if tail:
		tail.rotation.y = sin(time * 3.0) * 0.3
