class_name UnitRig
extends Node3D
## Procedurally animated skeleton for bipeds and quadrupeds.
##
## Bipeds: pelvis -> spine -> neck, shoulders -> elbows, hips -> knees -> ankles.
## Quadrupeds: body -> head/tail, four two-segment legs.
##
## Layers, evaluated every frame:
##   1. locomotion/stance (idle breathing + weight shift, walk/run gait from real ground speed)
##   2. action clip (key-posed: anticipation -> strike -> follow-through -> recover), per weapon & combo
##   3. physics-ish secondary motion: momentum lean, cape & tail springs, hit flinch impulses
##   4. death: gravity topple toward the killing blow, bounce on impact, limbs go limp
##
## Anim names set by Unit: idle, walk, attack, shoot, cast, block, work, death, roll, jump,
## stagger, slam, dazed.  Convention (local space, model faces -Z):
##   arm/leg x+ = swing forward; elbow/knee bend values are positive and applied with the right sign.

const SPINE_Y := 0.22
const NECK_Y := 0.66
const ELBOW := 0.3
const THIGH := 0.44
const SHIN := 0.42

# pose channels ------------------------------------------------------------------------
enum { PY, PRX, PRY, PRZ, SPX, SPY, SPZ, HDX, HDY, HDZ, ALX, ALY, ALZ, ARX, ARY, ARZ, EL, ER,
	LLX, LLZ, LRX, LRZ, KL, KR, FL, FR, CP, RF, UL, UR, GND, N_CH }
const CH_NAMES := {"py": [PY], "pr": [PRX, PRY, PRZ], "sp": [SPX, SPY, SPZ], "hd": [HDX, HDY, HDZ],
	"al": [ALX, ALY, ALZ], "ar": [ARX, ARY, ARZ], "el": [EL], "er": [ER], "ll": [LLX, LLZ], "lr": [LRX, LRZ],
	"kl": [KL], "kr": [KR], "fl": [FL], "fr": [FR], "cp": [CP], "rf": [RF], "ul": [UL], "ur": [UR], "gnd": [GND]}

var kind := "biped"
var model := ""
var weapon := "sword"
var offhand := "none"
var hips: Node3D
var spine: Node3D
var neck: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var foot_l: Node3D
var foot_r: Node3D
var cape: Node3D
var cape_mat: ShaderMaterial
var head: Node3D        # quadruped head pivot
var legs: Array = []    # quadruped legs [fl, fr, bl, br]
var knees: Array = []
var tail: Node3D
var weapon_tip: Node3D
var hips_base := 0.95
var leg_len := 0.8
var anim := "idle"
var anim_t := 0.0       # 0..1 progress for one-shot anims
var time := 0.0
var walk_phase := 0.0
var meshes: Array[MeshInstance3D] = []
var heavy := false      # big units (slower, weightier)
var combo_hint := 0     # 1..3 from possession combos, 0 = pick a variant
var portrait := false   # HUD portrait: no world velocity

var _variant := ""
var _root_yaw := 0.0
var _cur := PackedFloat32Array()
var _seed := 0.0
var _tempo := 1.0
var _base_scale := -1.0
var _last_pos := Vector3.INF
var _last_yaw := 0.0
var _vel := Vector3.ZERO        # smoothed local velocity (rig units)
var _acc := Vector3.ZERO
var _yaw_rate := 0.0
var _speed := 0.0
var _combat_t := 0.0
var _glance := 0.0
var _glance_t := 2.0
var _glance_tgt := 0.0
var _graze_t := 0.0
# springs: [value, velocity]
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _flinch := Vector2.ZERO
var _flinch_v := Vector2.ZERO
var _cape := Vector2(0.12, 0.0)
var _cape_v := Vector2.ZERO
var _tail := Vector2.ZERO
var _tail_v := Vector2.ZERO
var _land := 0.0
var _land_v := 0.0
var _was_air := false
# death physics
var _dead := false
var _fall_axis := Vector3.RIGHT
var _fall_ang := 0.0
var _fall_vel := 0.0
var _fall_max := 1.45
var _fall_dir := Vector3.BACK
var _slide := Vector3.ZERO
var _slide_v := Vector3.ZERO
var _spin := 0.0
var _crumple := 0.0
var _death_t := 0.0
var _bounces := 0
var _limp := PackedFloat32Array()
var _limp_v := PackedFloat32Array()

static var _clips := {}


func _ready() -> void:
	_seed = randf() * 100.0
	_tempo = randf_range(0.88, 1.12)
	_cur.resize(N_CH)
	_glance_t = randf_range(1.0, 5.0)
	_graze_t = randf_range(2.0, 8.0)
	if _clips.is_empty():
		_build_clips()


func set_anim(a: String, t := 0.0) -> void:
	if t == 0.0 and (a == "attack" or a == "slam" or a == "shoot" or a == "cast"):
		_variant = _pick_variant(a)
		_combat_t = 6.0
	anim = a
	anim_t = t


## Directional flinch. `from_dir` is a world-space XZ direction pointing from the attacker to us.
func hit(from_dir: Vector2, strength: float) -> void:
	if _dead:
		return
	_combat_t = 6.0
	var l := _to_local_dir(from_dir)
	var k := (2.5 + clampf(strength, 0.0, 1.0) * 9.0) * (0.45 if heavy else 1.0)
	_flinch_v += Vector2(l.z, -l.x) * k
	if kind == "quad":
		_flinch_v.x += k * 0.3


## Starts the ragdoll-ish fall. `from_dir` points from the killer to us (the push direction).
func begin_death(from_dir: Vector2, strength: float) -> void:
	_dead = true
	_death_t = 0.0
	_bounces = 0
	var push := _to_local_dir(from_dir)
	if push.length() < 0.1:
		push = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	push = push.normalized()
	if kind == "quad":
		# creatures keel over onto a flank
		var side := signf(push.x) if absf(push.x) > 0.2 else (1.0 if randf() < 0.5 else -1.0)
		_fall_dir = Vector3(side, 0, 0)
		_fall_vel = 0.8 + strength * 1.5
		_fall_max = 1.35 if model != "tortoise" else 0.5
		_crumple = 0.0
	else:
		var r := randf()
		if strength < 0.5 and r < 0.35:
			# knees buckle first, then pitch forward
			_crumple = 1.0
			_fall_dir = Vector3(randf_range(-0.3, 0.3), 0, -1).normalized()
			_fall_vel = 0.2
		else:
			_crumple = 0.0
			_fall_dir = push
			_fall_vel = 1.2 + strength * 3.0
			_slide_v = push * (0.3 + strength * 1.4) / maxf(_bs(), 0.5)
		_spin = randf_range(-0.6, 0.6)
		_fall_max = 1.48
	_fall_axis = Vector3.UP.cross(_fall_dir).normalized()
	_fall_ang = 0.02
	_limp = _cur.duplicate()
	_limp_v = PackedFloat32Array()
	_limp_v.resize(N_CH)


func animate(delta: float, speed: float) -> void:
	if delta <= 0.0:
		return
	if _cur.size() != N_CH:
		_ready()
	time += delta * _tempo
	_combat_t = maxf(0.0, _combat_t - delta)
	_track_motion(delta, speed)
	if kind == "biped":
		if _dead:
			_biped_death(delta)
		else:
			_biped(delta)
	else:
		_quad(delta)


# ===================================================================== shared helpers
func _bs() -> float:
	if _base_scale < 0.0:
		_base_scale = scale.x
		_root_yaw = rotation.y
		if get_parent() == null or not get_parent().has_method("take_damage"):
			portrait = true
	return _base_scale


func _to_local_dir(d: Vector2) -> Vector3:
	var yaw := global_rotation.y if is_inside_tree() else 0.0
	var v := Vector3(d.x, 0, d.y).rotated(Vector3.UP, -yaw)
	return v


func _track_motion(delta: float, speed: float) -> void:
	var bs := _bs()
	if portrait or not is_inside_tree():
		_vel = Vector3(0, 0, -speed / bs)
		_speed = speed / bs
		return
	var gp: Vector3 = get_parent().global_position if get_parent() is Node3D else global_position
	var yaw: float = get_parent().global_rotation.y if get_parent() is Node3D else 0.0
	if _last_pos == Vector3.INF:
		_last_pos = gp
		_last_yaw = yaw
	var v: Vector3 = (gp - _last_pos) / delta
	if v.length() > 40.0:     # teleport / blink
		v = Vector3.ZERO
	var lv: Vector3 = v.rotated(Vector3.UP, -yaw) / bs
	var prev := _vel
	_vel = _vel.lerp(lv, clampf(delta * 10.0, 0.0, 1.0))
	_acc = _acc.lerp((_vel - prev) / delta, clampf(delta * 8.0, 0.0, 1.0))
	_yaw_rate = lerpf(_yaw_rate, wrapf(yaw - _last_yaw, -PI, PI) / delta, clampf(delta * 8.0, 0.0, 1.0))
	_last_pos = gp
	_last_yaw = yaw
	_speed = Vector2(_vel.x, _vel.z).length()


static func _spring(x: float, v: float, target: float, w: float, z: float, dt: float) -> Vector2:
	# semi-implicit damped spring; returns (x, v)
	v += (-2.0 * z * w * v - w * w * (x - target)) * dt
	x += v * dt
	return Vector2(x, v)


static func _e(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _ease(kind_: int, x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	match kind_:
		1:  # out (fast start: strikes)
			return 1.0 - pow(1.0 - x, 3.0)
		2:  # in (slow start: wind-up hang)
			return x * x * x
		3:
			return x
		4:  # overshoot
			var c := 1.9
			return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)
	return x * x * (3.0 - 2.0 * x)


# ===================================================================== clips
## clip = {"keys": [[t, ease, {channel: value}], ...]}; channels a key leaves out follow the base pose.
static func _build_clips() -> void:
	var C := {}
	# ---- one-handed forehand slash: right-to-left
	C["slash_f"] = [
		[0.0, 0, {}],
		[0.3, 0, {"ar": Vector3(1.35, -0.9, 0.95), "er": 1.6, "sp": Vector3(0.08, -0.6, -0.05), "pr": Vector3(0, -0.25, 0), "hd": Vector3(-0.05, 0.4, 0), "al": Vector3(0.8, 0.45, 0.15), "el": 1.1, "py": -0.07, "ll": Vector2(0.35, 0.05), "kl": 0.5, "lr": Vector2(-0.3, 0.05), "kr": 0.35}],
		[0.44, 2, {"ar": Vector3(1.5, -1.05, 1.05), "er": 1.75, "sp": Vector3(0.1, -0.7, -0.06), "pr": Vector3(0, -0.3, 0)}],
		[0.56, 1, {"ar": Vector3(1.35, 1.05, 0.25), "er": 0.2, "sp": Vector3(-0.18, 0.62, 0.05), "pr": Vector3(0, 0.3, 0), "hd": Vector3(0.1, -0.35, 0), "al": Vector3(0.35, 0.0, 0.35), "el": 0.6, "py": -0.14, "rf": 0.2, "ll": Vector2(0.6, 0.05), "kl": 0.75, "lr": Vector2(-0.35, 0.05), "kr": 0.45}],
		[0.7, 0, {"ar": Vector3(0.9, 1.35, 0.1), "er": 0.35, "sp": Vector3(-0.22, 0.8, 0.08), "pr": Vector3(0, 0.35, 0), "hd": Vector3(0.1, -0.45, 0), "al": Vector3(0.15, -0.3, 0.45), "py": -0.13, "rf": 0.22}],
		[1.0, 0, {}],
	]
	# ---- backhand slash: left-to-right
	C["slash_b"] = [
		[0.0, 0, {}],
		[0.3, 0, {"ar": Vector3(1.25, 1.25, 0.05), "er": 1.5, "sp": Vector3(0.06, 0.62, 0.05), "pr": Vector3(0, 0.25, 0), "hd": Vector3(-0.05, -0.4, 0), "al": Vector3(0.35, -0.3, 0.35), "el": 0.6, "py": -0.07, "lr": Vector2(0.3, 0.05), "kr": 0.45, "ll": Vector2(-0.25, 0.05), "kl": 0.3}],
		[0.44, 2, {"ar": Vector3(1.35, 1.4, 0.0), "er": 1.65, "sp": Vector3(0.08, 0.72, 0.05)}],
		[0.56, 1, {"ar": Vector3(1.3, -0.95, 1.1), "er": 0.2, "sp": Vector3(-0.14, -0.58, -0.05), "pr": Vector3(0, -0.3, 0), "hd": Vector3(0.08, 0.35, 0), "al": Vector3(0.7, 0.4, 0.15), "el": 1.0, "py": -0.13, "rf": 0.18, "lr": Vector2(0.55, 0.05), "kr": 0.7}],
		[0.72, 0, {"ar": Vector3(0.8, -1.25, 1.2), "er": 0.3, "sp": Vector3(-0.18, -0.72, -0.08), "pr": Vector3(0, -0.35, 0), "hd": Vector3(0.08, 0.42, 0), "py": -0.12, "rf": 0.2}],
		[1.0, 0, {}],
	]
	# ---- overhead chop (one hand, off hand guards)
	C["overhead"] = [
		[0.0, 0, {}],
		[0.32, 0, {"ar": Vector3(2.85, 0.15, 0.3), "er": 1.45, "sp": Vector3(0.3, -0.15, 0), "pr": Vector3(0.06, 0, 0), "hd": Vector3(-0.25, 0.1, 0), "al": Vector3(0.9, 0.35, 0.15), "el": 1.0, "py": 0.02, "ll": Vector2(0.2, 0.04), "kl": 0.25}],
		[0.45, 2, {"ar": Vector3(3.0, 0.15, 0.3), "er": 1.6, "sp": Vector3(0.36, -0.18, 0)}],
		[0.56, 1, {"ar": Vector3(0.5, 0.15, 0.15), "er": 0.1, "sp": Vector3(-0.55, 0.12, 0), "pr": Vector3(-0.1, 0, 0), "hd": Vector3(0.3, 0, 0), "al": Vector3(0.5, 0.1, 0.35), "el": 0.7, "py": -0.24, "rf": 0.3, "ll": Vector2(0.75, 0.04), "kl": 1.0, "lr": Vector2(-0.4, 0.05), "kr": 0.7}],
		[0.74, 0, {"ar": Vector3(0.3, 0.2, 0.15), "er": 0.15, "sp": Vector3(-0.6, 0.15, 0), "py": -0.26, "rf": 0.32}],
		[1.0, 0, {}],
	]
	# ---- spellblade lunge thrust
	C["thrust"] = [
		[0.0, 0, {}],
		[0.34, 0, {"ar": Vector3(0.45, -0.35, 0.5), "er": 2.1, "sp": Vector3(0.05, -0.65, 0), "pr": Vector3(0, -0.3, 0), "hd": Vector3(0, 0.55, 0), "al": Vector3(0.9, 0.3, 0.2), "el": 0.8, "py": -0.08, "lr": Vector2(-0.3, 0.05), "kr": 0.5, "ll": Vector2(0.25, 0.05), "kl": 0.45}],
		[0.46, 2, {"ar": Vector3(0.4, -0.4, 0.55), "er": 2.25, "sp": Vector3(0.08, -0.72, 0)}],
		[0.56, 1, {"ar": Vector3(1.55, 0.25, 0.0), "er": 0.0, "sp": Vector3(-0.22, 0.55, 0), "pr": Vector3(0, 0.3, 0), "hd": Vector3(0.12, -0.4, 0), "al": Vector3(0.25, -0.5, 0.75), "el": 0.25, "py": -0.24, "rf": 0.45, "ll": Vector2(0.9, 0.05), "kl": 1.05, "lr": Vector2(-0.55, 0.05), "kr": 0.3}],
		[0.74, 0, {"ar": Vector3(1.45, 0.25, 0.0), "er": 0.05, "sp": Vector3(-0.2, 0.5, 0), "py": -0.22, "rf": 0.45}],
		[1.0, 0, {}],
	]
	# ---- two-handed horizontal sweep (greatsword / club)
	C["heavy_sweep"] = [
		[0.0, 0, {}],
		[0.36, 0, {"ar": Vector3(1.45, -1.1, 1.0), "er": 1.0, "al": Vector3(1.35, 0.95, -0.1), "el": 1.15, "sp": Vector3(0.1, -0.75, -0.05), "pr": Vector3(0, -0.3, 0), "hd": Vector3(0, 0.55, 0), "py": -0.1, "ll": Vector2(0.4, 0.06), "kl": 0.6, "lr": Vector2(-0.3, 0.06), "kr": 0.45}],
		[0.47, 2, {"ar": Vector3(1.55, -1.25, 1.05), "sp": Vector3(0.12, -0.85, -0.06)}],
		[0.58, 1, {"ar": Vector3(1.35, 1.15, 0.2), "er": 0.25, "al": Vector3(1.3, -0.55, 0.7), "el": 0.35, "sp": Vector3(-0.2, 0.8, 0.06), "pr": Vector3(0, 0.35, 0), "hd": Vector3(0.1, -0.5, 0), "py": -0.18, "rf": 0.25}],
		[0.78, 0, {"ar": Vector3(0.95, 1.45, 0.1), "er": 0.35, "al": Vector3(1.0, -0.95, 0.85), "el": 0.4, "sp": Vector3(-0.25, 0.95, 0.1), "pr": Vector3(0, 0.4, 0), "py": -0.18, "rf": 0.27}],
		[1.0, 0, {}],
	]
	# ---- two-handed overhead cleave
	C["heavy_over"] = [
		[0.0, 0, {}],
		[0.36, 0, {"ar": Vector3(2.8, 0.25, 0.2), "er": 1.4, "al": Vector3(2.75, 0.45, 0.0), "el": 1.35, "sp": Vector3(0.35, -0.1, 0), "pr": Vector3(0.08, 0, 0), "hd": Vector3(-0.3, 0, 0), "py": 0.03, "ll": Vector2(0.25, 0.05), "kl": 0.3}],
		[0.48, 2, {"ar": Vector3(2.95, 0.25, 0.2), "al": Vector3(2.9, 0.45, 0.0), "sp": Vector3(0.42, -0.1, 0)}],
		[0.58, 1, {"ar": Vector3(0.45, 0.3, 0.1), "er": 0.1, "al": Vector3(0.5, 0.5, 0.0), "el": 0.2, "sp": Vector3(-0.65, 0.05, 0), "pr": Vector3(-0.12, 0, 0), "hd": Vector3(0.35, 0, 0), "py": -0.3, "rf": 0.3, "ll": Vector2(0.85, 0.06), "kl": 1.15, "lr": Vector2(-0.45, 0.06), "kr": 0.8}],
		[0.8, 0, {"ar": Vector3(0.3, 0.3, 0.1), "al": Vector3(0.35, 0.5, 0.0), "sp": Vector3(-0.68, 0.05, 0), "py": -0.32, "rf": 0.32}],
		[1.0, 0, {}],
	]
	# ---- ground slam (guardian, slam abilities)
	C["slam"] = [
		[0.0, 0, {}],
		[0.4, 0, {"ar": Vector3(3.0, 0.2, 0.35), "er": 1.0, "al": Vector3(3.0, 0.2, 0.35), "el": 1.0, "sp": Vector3(0.4, 0, 0), "pr": Vector3(0.1, 0, 0), "hd": Vector3(-0.35, 0, 0), "py": 0.04, "kl": 0.1, "kr": 0.1}],
		[0.5, 2, {"ar": Vector3(3.1, 0.2, 0.35), "al": Vector3(3.1, 0.2, 0.35), "sp": Vector3(0.45, 0, 0)}],
		[0.6, 1, {"ar": Vector3(0.15, 0.15, 0.45), "er": 0.0, "al": Vector3(0.15, 0.15, 0.45), "el": 0.0, "sp": Vector3(-0.8, 0, 0), "pr": Vector3(-0.15, 0, 0), "hd": Vector3(0.45, 0, 0), "py": -0.4, "rf": 0.15, "ll": Vector2(1.0, 0.2), "kl": 1.6, "lr": Vector2(1.0, 0.2), "kr": 1.6}],
		[0.82, 0, {"ar": Vector3(0.1, 0.15, 0.5), "al": Vector3(0.1, 0.15, 0.5), "sp": Vector3(-0.7, 0, 0), "py": -0.36}],
		[1.0, 0, {}],
	]
	# ---- bow: raise, nock, full draw, release snap, follow-through
	C["bow"] = [
		[0.0, 0, {}],
		[0.22, 0, {"al": Vector3(1.4, -0.85, 0.0), "el": 0.25, "ar": Vector3(1.0, 0.35, 0.5), "er": 1.7, "sp": Vector3(0, -0.45, 0), "pr": Vector3(0, -0.45, 0), "hd": Vector3(0, 0.85, 0), "ll": Vector2(0.15, 0.12), "lr": Vector2(-0.12, 0.1), "kl": 0.2, "kr": 0.15}],
		[0.55, 0, {"al": Vector3(1.55, -0.9, 0.05), "el": 0.05, "ar": Vector3(0.05, -0.15, 1.45), "er": 2.45, "sp": Vector3(-0.04, -0.48, 0), "pr": Vector3(0, -0.45, 0), "hd": Vector3(0, 0.9, 0)}],
		[0.63, 1, {"ar": Vector3(0.0, -0.65, 1.5), "er": 1.3, "al": Vector3(1.5, -0.95, 0.05), "sp": Vector3(0.02, -0.5, 0)}],
		[0.82, 0, {"al": Vector3(1.25, -0.8, 0.0), "el": 0.2, "ar": Vector3(0.1, -0.5, 1.2), "er": 1.0}],
		[1.0, 0, {}],
	]
	# ---- staff cast: gather, raise, thrust
	C["cast_staff"] = [
		[0.0, 0, {}],
		[0.34, 0, {"ar": Vector3(0.3, 0.35, 0.1), "er": 1.95, "al": Vector3(0.75, 0.55, 0.0), "el": 1.7, "sp": Vector3(0.18, -0.15, 0), "hd": Vector3(0.12, 0.1, 0), "py": -0.1, "cp": 0.15, "kl": 0.3, "kr": 0.3}],
		[0.5, 2, {"ar": Vector3(2.35, 0.1, 0.3), "er": 0.9, "al": Vector3(2.0, -0.2, 0.5), "el": 0.4, "sp": Vector3(0.28, 0, 0), "hd": Vector3(-0.3, 0, 0), "py": 0.03, "cp": 0.3}],
		[0.62, 1, {"ar": Vector3(1.5, 0.2, 0.1), "er": 0.6, "al": Vector3(1.45, -0.1, 0.4), "el": 0.05, "sp": Vector3(-0.32, 0.15, 0), "hd": Vector3(0.15, -0.1, 0), "py": -0.13, "rf": 0.15, "ll": Vector2(0.45, 0.05), "kl": 0.55, "lr": Vector2(-0.25, 0.05), "kr": 0.4}],
		[0.8, 0, {"ar": Vector3(1.3, 0.2, 0.1), "al": Vector3(1.2, -0.1, 0.4), "sp": Vector3(-0.25, 0.1, 0), "py": -0.1}],
		[1.0, 0, {}],
	]
	# ---- empty-handed / weapon-hand cast: gather to chest, fling up and out (war cries, auras)
	C["cast_hands"] = [
		[0.0, 0, {}],
		[0.3, 0, {"al": Vector3(1.0, 0.65, 0.0), "el": 1.9, "ar": Vector3(1.0, 0.65, 0.0), "er": 1.9, "sp": Vector3(0.2, 0, 0), "hd": Vector3(0.25, 0, 0), "py": -0.14, "kl": 0.45, "kr": 0.45}],
		[0.44, 2, {"al": Vector3(0.95, 0.7, 0.0), "ar": Vector3(0.95, 0.7, 0.0), "sp": Vector3(0.28, 0, 0), "py": -0.17}],
		[0.56, 1, {"al": Vector3(2.5, -0.45, 0.65), "el": 0.2, "ar": Vector3(2.5, -0.45, 0.65), "er": 0.2, "sp": Vector3(-0.3, 0, 0), "hd": Vector3(-0.4, 0, 0), "py": 0.03, "cp": 0.45}],
		[0.8, 0, {"al": Vector3(2.3, -0.45, 0.6), "ar": Vector3(2.3, -0.45, 0.6), "sp": Vector3(-0.25, 0, 0), "hd": Vector3(-0.3, 0, 0)}],
		[1.0, 0, {}],
	]
	# ---- recoil from a hit / parry
	C["stagger"] = [
		[0.0, 0, {}],
		[0.18, 1, {"sp": Vector3(0.4, 0.2, 0.1), "hd": Vector3(0.4, 0.15, 0), "pr": Vector3(0.1, 0, 0), "al": Vector3(0.6, -0.5, 0.85), "el": 0.6, "ar": Vector3(0.55, -0.4, 0.85), "er": 0.5, "py": -0.1, "lr": Vector2(-0.55, 0.05), "kr": 0.5, "ll": Vector2(0.1, 0.05), "kl": 0.5, "rf": -0.18}],
		[0.5, 0, {"sp": Vector3(0.15, 0.1, 0.05), "hd": Vector3(0.12, 0.05, 0), "py": -0.08, "rf": -0.2}],
		[1.0, 0, {}],
	]
	# ---- dodge roll (forward somersault, tucked)
	C["roll"] = [
		[0.0, 0, {}],
		[0.12, 0, {"gnd": 0.0, "py": -0.42, "ll": Vector2(1.7, 0.1), "lr": Vector2(1.6, 0.1), "kl": 2.3, "kr": 2.3, "sp": Vector3(-0.95, 0, 0), "hd": Vector3(-0.45, 0, 0), "al": Vector3(1.4, 0.5, 0), "el": 1.9, "ar": Vector3(1.4, 0.5, 0), "er": 1.9, "cp": 0.9}],
		[0.85, 0, {"gnd": 0.0, "py": -0.42, "ll": Vector2(1.7, 0.1), "lr": Vector2(1.6, 0.1), "kl": 2.3, "kr": 2.3, "sp": Vector3(-0.95, 0, 0), "hd": Vector3(-0.45, 0, 0)}],
		[1.0, 0, {"gnd": 1.0, "py": -0.15}],
	]
	# ---- mining / chopping / building loop: two-handed overhead strike
	C["work"] = [
		[0.0, 0, {"ar": Vector3(-0.05, 0.2, 0.1), "er": 0.15, "al": Vector3(0.15, 0.8, -0.05), "el": 0.5, "sp": Vector3(-0.5, 0.05, 0), "hd": Vector3(0.3, 0, 0), "py": -0.15, "ll": Vector2(0.35, 0.1), "lr": Vector2(-0.2, 0.1)}],
		[0.38, 0, {"ar": Vector3(2.65, 0.1, 0.2), "er": 1.25, "al": Vector3(2.4, 0.45, 0.0), "el": 1.0, "sp": Vector3(0.15, -0.1, 0), "hd": Vector3(-0.15, 0, 0), "py": -0.02, "ll": Vector2(0.25, 0.1), "lr": Vector2(-0.2, 0.1)}],
		[0.5, 2, {"ar": Vector3(2.75, 0.1, 0.2), "er": 1.25, "al": Vector3(2.4, 0.45, 0.0), "el": 1.0, "sp": Vector3(0.2, -0.1, 0), "hd": Vector3(-0.15, 0, 0), "py": -0.02, "ll": Vector2(0.25, 0.1), "lr": Vector2(-0.2, 0.1)}],
		[0.6, 1, {"ar": Vector3(-0.2, 0.2, 0.1), "er": 0.05, "al": Vector3(0.0, 0.8, -0.05), "el": 0.4, "sp": Vector3(-0.6, 0.05, 0), "hd": Vector3(0.35, 0, 0), "py": -0.18, "ll": Vector2(0.4, 0.1), "lr": Vector2(-0.2, 0.1)}],
		[0.72, 0, {"ar": Vector3(-0.2, 0.2, 0.1), "er": 0.05, "al": Vector3(0.0, 0.8, -0.05), "el": 0.4, "sp": Vector3(-0.6, 0.05, 0), "hd": Vector3(0.35, 0, 0), "py": -0.18, "ll": Vector2(0.4, 0.1), "lr": Vector2(-0.2, 0.1)}],
		[1.0, 0, {"ar": Vector3(-0.05, 0.2, 0.1), "er": 0.15, "al": Vector3(0.15, 0.8, -0.05), "el": 0.5, "sp": Vector3(-0.5, 0.05, 0), "hd": Vector3(0.3, 0, 0), "py": -0.15, "ll": Vector2(0.35, 0.1), "lr": Vector2(-0.2, 0.1)}],
	]
	for k in C:
		var keys := []
		for key in C[k]:
			var vals := PackedFloat32Array()
			vals.resize(N_CH)
			var mask := PackedByteArray()
			mask.resize(N_CH)
			var d: Dictionary = key[2]
			for name in d:
				var idx: Array = CH_NAMES[name]
				var v = d[name]
				if v is Vector3:
					vals[idx[0]] = v.x; vals[idx[1]] = v.y; vals[idx[2]] = v.z
				elif v is Vector2:
					vals[idx[0]] = v.x; vals[idx[1]] = v.y
				else:
					vals[idx[0]] = float(v)
				for i in idx:
					mask[i] = 1
			keys.append([float(key[0]), int(key[1]), vals, mask])
		_clips[k] = keys


func _pick_variant(a: String) -> String:
	match a:
		"slam":
			return "slam"
		"shoot":
			if offhand == "bow":
				return "bow"
			return "cast_staff" if weapon == "staff" else "overhead"
		"cast":
			return "cast_staff" if weapon == "staff" else "cast_hands"
	# melee
	var two_hand := weapon in ["greatsword", "club", "pillar", "hammer", "branch"]
	if weapon == "pillar":
		return "slam" if randf() < 0.4 else "heavy_over"
	if weapon == "staff":
		return "overhead"
	if two_hand:
		if combo_hint == 3:
			return "heavy_over"
		if combo_hint > 0:
			return "heavy_sweep"
		return "heavy_sweep" if randf() < 0.55 else "heavy_over"
	match combo_hint:
		1: return "slash_f"
		2: return "slash_b"
		3: return "overhead"
	var opts := ["slash_f", "slash_b", "overhead"]
	if weapon == "crystal_sword":
		opts.append("thrust")
	return opts[randi() % opts.size()]


func _apply_clip(p: PackedFloat32Array, clip: String, t: float, weight := 1.0) -> void:
	var keys: Array = _clips.get(clip, [])
	if keys.is_empty():
		return
	t = clampf(t, 0.0, 1.0)
	var i := 0
	while i < keys.size() - 2 and t > keys[i + 1][0]:
		i += 1
	var ka: Array = keys[i]
	var kb: Array = keys[i + 1]
	var span: float = maxf(kb[0] - ka[0], 0.0001)
	var u := _ease(kb[1], (t - ka[0]) / span)
	var va: PackedFloat32Array = ka[2]
	var ma: PackedByteArray = ka[3]
	var vb: PackedFloat32Array = kb[2]
	var mb: PackedByteArray = kb[3]
	for c in N_CH:
		if ma[c] == 0 and mb[c] == 0:
			continue
		var a: float = va[c] if ma[c] == 1 else p[c]
		var b: float = vb[c] if mb[c] == 1 else p[c]
		p[c] = lerpf(p[c], lerpf(a, b, u), weight)


# ===================================================================== biped
func _stance(p: PackedFloat32Array, alert: float) -> void:
	# relaxed hold for what's in each hand
	var ar := Vector3(0.08, 0.0, 0.12)
	var er := 0.35
	var al := Vector3(0.08, 0.0, 0.12)
	var el := 0.3
	match weapon:
		"sword", "crystal_sword", "axe":
			ar = Vector3(0.12, 0.05, 0.16); er = 0.45
		"greatsword", "club", "pick":
			ar = Vector3(0.35, 0.25, 0.2); er = 2.15      # resting on the shoulder
		"pillar":
			ar = Vector3(-0.25, 0.0, 0.3); er = 0.05      # dragged, tip on the ground
		"staff":
			ar = Vector3(0.12, 0.15, 0.15); er = 1.45     # planted upright
	match offhand:
		"shield", "tower_shield", "spiked_shield", "rune_shield":
			al = Vector3(0.18, 0.2, 0.14); el = 0.55
		"bow":
			al = Vector3(0.3, -0.1, 0.15); el = 0.55
	if weapon in ["greatsword", "club", "hammer", "branch"]:
		pass
	# combat-ready guard
	if alert > 0.0:
		var gar := ar
		var ger := er
		match weapon:
			"sword", "crystal_sword", "axe":
				gar = Vector3(0.75, -0.15, 0.35); ger = 1.25
			"greatsword", "club":
				gar = Vector3(0.95, 0.55, 0.15); ger = 1.0
			"staff":
				gar = Vector3(0.45, 0.25, 0.15); ger = 1.5
			"pick":
				gar = Vector3(0.6, 0.3, 0.15); ger = 1.3
		ar = ar.lerp(gar, alert)
		er = lerpf(er, ger, alert)
		var gal := al
		var gel := el
		match offhand:
			"shield", "tower_shield", "spiked_shield", "rune_shield":
				gal = Vector3(0.85, 0.45, 0.25); gel = 1.25
			"bow":
				gal = Vector3(0.75, -0.3, 0.15); gel = 0.5
			_:
				if weapon in ["greatsword", "club", "hammer", "branch"]:
					gal = Vector3(0.9, 0.85, -0.05); gel = 1.05   # second hand on the hilt
				else:
					gal = Vector3(0.45, 0.2, 0.3); gel = 1.0
		al = al.lerp(gal, alert)
		el = lerpf(el, gel, alert)
		p[PY] -= 0.08 * alert
		p[SPX] -= 0.08 * alert
		p[SPY] -= 0.18 * alert
		p[PRY] -= 0.1 * alert
		p[HDY] += 0.25 * alert
		p[LLX] += 0.22 * alert
		p[LRX] -= 0.16 * alert
		p[LLZ] += 0.05 * alert
		p[LRZ] += 0.05 * alert
	p[ARX] = ar.x; p[ARY] = ar.y; p[ARZ] = ar.z; p[ER] = er
	p[ALX] = al.x; p[ALY] = al.y; p[ALZ] = al.z; p[EL] = el
	p[LLZ] += 0.04
	p[LRZ] += 0.04
	p[GND] = 1.0


func _biped(delta: float) -> void:
	var p := PackedFloat32Array()
	p.resize(N_CH)
	var bs := _bs()
	var moving := anim == "walk" or (_speed > 0.6 and anim != "work" and anim != "block" and anim != "death" and anim != "roll")
	var alert := clampf(_combat_t / 1.5, 0.0, 1.0) if not moving else 0.0
	_stance(p, alert)
	var hv := 0.85 if heavy else 1.0

	# ---- idle life: breathing, weight shift, glances
	var calm := 1.0 - alert
	var br_rate := lerpf(1.35, 2.6, clampf(_combat_t / 6.0, 0.0, 1.0)) * hv
	var breath := sin(time * br_rate)
	p[SPX] += -0.025 * breath
	p[PY] += 0.006 * breath
	p[ALZ] += 0.02 * breath
	p[ARZ] += 0.02 * breath
	var shift := sin(time * 0.31 + _seed) + 0.5 * sin(time * 0.53 + _seed * 1.7)
	p[PRZ] += 0.035 * shift * calm
	p[SPZ] -= 0.025 * shift * calm
	p[PY] -= 0.012 * absf(shift) * calm
	if shift > 0.0:
		p[KL] += 0.12 * shift * calm
	else:
		p[KR] -= 0.12 * shift * calm
	_glance_t -= delta
	if _glance_t <= 0.0:
		_glance_t = randf_range(2.0, 6.0)
		_glance_tgt = 0.0 if randf() < 0.45 else randf_range(-0.7, 0.7)
	_glance = lerpf(_glance, _glance_tgt, clampf(delta * 5.0, 0.0, 1.0))
	p[HDY] += _glance * calm
	p[HDX] += 0.04 * sin(time * 0.7 + _seed) * calm

	# ---- locomotion (stride timed from real ground speed so feet don't skate)
	var v := _speed
	var gait_w := 0.0
	if moving:
		var vv := maxf(v, 1.2)
		var run := _e((vv - 3.0) / 1.6)
		var cyc := clampf((1.35 + 0.3 * vv) * (1.15 if heavy else 1.0), 1.4, 3.4)
		walk_phase = fmod(walk_phase + vv / cyc * delta, 1.0)
		gait_w = clampf(vv / 1.5, 0.3, 1.0)
		var ph := walk_phase * TAU
		var s := sin(ph)
		var c := cos(ph)
		var swing_amp := lerpf(0.5, 0.75, run) * gait_w
		# thighs: left forward at phase 0, right at 0.5
		p[LLX] = s * swing_amp + 0.08 * run
		p[LRX] = -s * swing_amp + 0.08 * run
		# feet lift through the swing; knees are solved from thigh angle + hip height + lift
		var swing_l := maxf(0.0, c)
		var swing_r := maxf(0.0, -c)
		var lift_h := lerpf(0.09, 0.26, run) * gait_w
		p[UL] = lift_h * swing_l * swing_l
		p[UR] = lift_h * swing_r * swing_r
		# ankles: toe-off at the back of the stride, heel strike in front
		p[FL] = (-0.35 * maxf(0.0, -s) + 0.2 * maxf(0.0, s)) * gait_w
		p[FR] = (-0.35 * maxf(0.0, s) + 0.2 * maxf(0.0, -s)) * gait_w
		# body: bob (high on passing leg, low at contact; inverted when running), sway, counter-twist
		var bob := cos(ph * 2.0)
		p[PY] += lerpf(0.035, -0.05, run) * bob * gait_w * hv - 0.06 * run - 0.02 * gait_w
		p[PRZ] += 0.05 * s * gait_w * (1.3 if heavy else 1.0)
		p[PRY] += -0.13 * c * gait_w
		p[SPY] += 0.2 * c * gait_w
		p[SPX] += -(0.04 + 0.16 * run) * gait_w
		p[SPZ] += -0.03 * s * gait_w
		# arms counter-swing; a held shield or shouldered weapon swings less
		var arm_amp := lerpf(0.42, 0.7, run) * gait_w
		var r_amp := arm_amp
		var l_amp := arm_amp
		if weapon in ["greatsword", "club", "pick", "pillar", "hammer", "branch"]:
			r_amp *= 0.15
		elif weapon == "staff":
			r_amp *= 0.5
		elif weapon in ["sword", "crystal_sword", "axe", "dagger", "sickle", "flask"]:
			r_amp *= 0.55
		if offhand in ["shield", "tower_shield", "spiked_shield", "rune_shield"]:
			l_amp *= 0.35
		p[ARX] += c * r_amp
		p[ALX] += -c * l_amp
		p[ER] += (0.05 + 0.12 * maxf(0.0, c)) * gait_w + 0.9 * run * (1.0 if r_amp > 0.3 else 0.0)
		p[EL] += (0.15 + 0.25 * maxf(0.0, -c)) * gait_w + 0.9 * run * (1.0 if l_amp > 0.3 else 0.0)
		p[CP] += 0.25 + 0.45 * run
		_glance_tgt *= 0.5
	else:
		walk_phase = fmod(walk_phase + delta * 0.2, 1.0) if absf(_yaw_rate) > 1.5 else walk_phase
		if absf(_yaw_rate) > 1.5:   # turning on the spot: little shuffle step
			var tp := sin(time * 9.0)
			p[LLX] += 0.12 * tp
			p[LRX] -= 0.12 * tp
			p[UL] += 0.07 * maxf(0.0, tp)
			p[UR] += 0.07 * maxf(0.0, -tp)

	# ---- action layer
	match anim:
		"attack", "slam", "shoot", "cast":
			var clip := _variant if _variant != "" else _pick_variant(anim)
			_variant = clip
			if moving:
				# upper body only, legs keep walking
				var legs_keep := [p[LLX], p[LLZ], p[LRX], p[LRZ], p[UL], p[UR], p[FL], p[FR], p[PY], p[RF]]
				_apply_clip(p, clip, anim_t)
				p[LLX] = legs_keep[0]; p[LLZ] = legs_keep[1]; p[LRX] = legs_keep[2]; p[LRZ] = legs_keep[3]
				p[UL] = legs_keep[4]; p[UR] = legs_keep[5]; p[FL] = legs_keep[6]; p[FR] = legs_keep[7]
				p[PY] = legs_keep[8]; p[RF] = legs_keep[9]
			else:
				_apply_clip(p, clip, anim_t)
		"stagger":
			_apply_clip(p, "stagger", anim_t)
		"roll":
			_apply_clip(p, "roll", anim_t)
		"work":
			var wt := fmod(time * (0.95 if not heavy else 0.75), 1.0)
			_apply_clip(p, "work", wt)
		"block":
			_block_pose(p)
		"jump":
			_jump_pose(p)
		"dazed":
			var d := time * 2.2
			p[SPX] = 0.12 + 0.06 * cos(d)
			p[SPZ] = 0.14 * sin(d)
			p[HDX] = 0.35 + 0.1 * sin(d * 1.3)
			p[HDZ] = 0.25 * sin(d + 1.0)
			p[ALX] = 0.05; p[ARX] = 0.05; p[EL] = 0.2; p[ER] = 0.2
			p[ALZ] = 0.2 + 0.1 * sin(d); p[ARZ] = 0.2 - 0.1 * sin(d)
			p[PY] -= 0.12
			p[PRZ] = 0.06 * sin(d)

	# ---- head keeps the gaze level against spine lean
	p[HDX] -= (p[SPX] + p[PRX]) * 0.45
	# ---- secondary physics
	# momentum: lean into acceleration and into turns, with a little overshoot when stopping
	var tgt := Vector2(clampf(_acc.z * 0.035, -0.25, 0.25), clampf(-_acc.x * 0.03 - _yaw_rate * _speed * 0.03, -0.25, 0.25))
	var sx := _spring(_lean.x, _lean_v.x, tgt.x, 9.0, 0.45, delta)
	var sy := _spring(_lean.y, _lean_v.y, tgt.y, 9.0, 0.45, delta)
	_lean = Vector2(sx.x, sy.x)
	_lean_v = Vector2(sx.y, sy.y)
	# hit flinch
	var fx := _spring(_flinch.x, _flinch_v.x, 0.0, 15.0, 0.42, delta)
	var fy := _spring(_flinch.y, _flinch_v.y, 0.0, 15.0, 0.42, delta)
	_flinch = Vector2(fx.x, fy.x)
	_flinch_v = Vector2(fx.y, fy.y)
	# landing squash
	var air := anim == "jump"
	if _was_air and not air:
		_land_v -= 2.2
	_was_air = air
	var lz := _spring(_land, _land_v, 0.0, 16.0, 0.5, delta)
	_land = lz.x
	_land_v = lz.y
	p[SPX] += _lean.x + _flinch.x * 0.8
	p[SPZ] += _lean.y * 0.6 + _flinch.y * 0.8
	p[PRZ] += _lean.y * 0.4
	p[HDX] += _flinch.x * 0.7
	p[HDZ] += _flinch.y * 0.7
	p[ALZ] += absf(_flinch.x) * 0.5
	p[ARZ] += absf(_flinch.x) * 0.5
	p[PY] += _land * 0.12

	_blend_and_apply(p, delta, bs)


func _block_pose(p: PackedFloat32Array) -> void:
	if offhand in ["shield", "tower_shield", "spiked_shield", "rune_shield"]:
		p[ALX] = 0.95; p[ALY] = 0.6; p[ALZ] = 0.3; p[EL] = 1.4
		p[ARX] = 0.65; p[ARY] = -0.3; p[ARZ] = 0.45; p[ER] = 1.45
	else:
		p[ARX] = 1.2; p[ARY] = 0.65; p[ARZ] = 0.15; p[ER] = 1.05
		p[ALX] = 1.1; p[ALY] = 0.75; p[ALZ] = 0.0; p[EL] = 1.1
	p[SPX] = -0.14; p[SPY] = -0.22
	p[PRY] = -0.12
	p[HDY] = 0.25
	p[PY] -= 0.14
	p[LLX] += 0.3; p[LRX] -= 0.22
	p[LLZ] += 0.08; p[LRZ] += 0.08


func _jump_pose(p: PackedFloat32Array) -> void:
	p[GND] = 0.0
	var rising := _vel.y > 0.0
	if rising:
		p[LLX] = 0.95; p[KL] = 1.4
		p[LRX] = 0.2; p[KR] = 0.8
		p[ALX] = -0.2; p[ALZ] = 0.75; p[EL] = 0.6
		p[ARX] = 0.35; p[ARZ] = 0.7; p[ER] = 0.7
		p[SPX] = -0.12
	else:
		p[LLX] = 0.4; p[KL] = 0.45
		p[LRX] = 0.1; p[KR] = 0.3
		p[ALX] = 0.3; p[ALZ] = 0.95; p[EL] = 0.4
		p[ARX] = 0.4; p[ARZ] = 0.9; p[ER] = 0.4
		p[SPX] = 0.05
	p[CP] += 0.7


func _blend_and_apply(p: PackedFloat32Array, delta: float, bs: float) -> void:
	var striking := (anim == "attack" or anim == "slam" or anim == "shoot" or anim == "cast" or anim == "roll") and anim_t > 0.4 and anim_t < 0.7
	var rate := (34.0 if striking else 16.0) * (0.75 if heavy else 1.0)
	var f := clampf(rate * delta, 0.0, 1.0)
	for c in N_CH:
		_cur[c] = lerpf(_cur[c], p[c], f)
	_apply_pose(_cur, delta, bs)


func _apply_pose(q: PackedFloat32Array, delta: float, bs: float) -> void:
	hips.position.y = hips_base + q[PY]
	hips.rotation = Vector3(q[PRX], q[PRY], q[PRZ])
	if spine:
		spine.rotation = Vector3(q[SPX], q[SPY], q[SPZ])
	if neck:
		neck.rotation = Vector3(q[HDX], q[HDY], q[HDZ])
	arm_l.rotation = Vector3(q[ALX], -q[ALY], -q[ALZ])
	arm_r.rotation = Vector3(q[ARX], q[ARY], q[ARZ])
	if elbow_l:
		elbow_l.rotation.x = q[EL]
		elbow_r.rotation.x = q[ER]
	leg_l.rotation = Vector3(q[LLX], 0.0, -q[LLZ])
	leg_r.rotation = Vector3(q[LRX], 0.0, q[LRZ])
	if knee_l:
		var g := clampf(q[GND], 0.0, 1.0)
		var hip_h := hips_base + q[PY] - 0.02 - 0.08
		var roll := 0.13 * sin(q[PRZ])
		var kl := q[KL]
		var kr := q[KR]
		if g > 0.0:
			kl = lerpf(kl, _solve_knee(q[LLX] + q[PRX], hip_h - roll - q[UL]), g)
			kr = lerpf(kr, _solve_knee(q[LRX] + q[PRX], hip_h + roll - q[UR]), g)
		q[KL] = kl
		q[KR] = kr
		knee_l.rotation.x = -kl
		knee_r.rotation.x = -kr
		# keep soles roughly level, plus toe-off / heel-strike
		foot_l.rotation.x = -(q[LLX] - q[KL] + q[PRX]) + q[FL]
		foot_r.rotation.x = -(q[LRX] - q[KR] + q[PRX]) + q[FR]
	# root: forward step offset (lunges), roll pivot
	var basis := Basis.from_scale(Vector3.ONE * bs)
	var origin := Vector3(0, 0, -q[RF] * bs)
	if anim == "roll" and not _dead:
		var a := -TAU * _e((anim_t - 0.08) / 0.84)
		var piv := Vector3(0, 0.45 * bs, 0)
		var rb := Basis(Vector3.RIGHT, a)
		basis = rb * basis
		origin += piv - rb * piv
	transform = Transform3D(Basis(Vector3.UP, _root_yaw) * basis, origin)
	# cape: damped pendulum, hangs plumb against lean, streams back with speed and falls
	if cape:
		var tgt := 0.1 + clampf(_speed * 0.13, 0.0, 0.85) + clampf(-_vel.y * 0.08, 0.0, 0.5) + q[CP] * 0.5 - (q[SPX] + q[PRX])
		tgt += 0.05 * sin(time * 5.5 + _seed) * clampf(_speed / 2.0, 0.0, 1.0)
		tgt = maxf(tgt, 0.06)
		var sx := _spring(_cape.x, _cape_v.x, tgt, 8.0, 0.32, delta)
		var sz := _spring(_cape.y, _cape_v.y, clampf(-_acc.x * 0.02 + _yaw_rate * 0.12, -0.5, 0.5), 7.0, 0.35, delta)
		_cape = Vector2(sx.x, sz.x)
		_cape_v = Vector2(sx.y, sz.y)
		_drive_cape(_cape.x, _cape.y, clampf(_speed / 6.0, 0.0, 1.0))


## Cape: the shoulder hinge takes a little of the swing; the cloth shader bends the rest progressively
## toward the hem so it curves and ripples instead of swinging like a board.
func _drive_cape(back: float, side: float, flutter: float) -> void:
	cape.rotation = Vector3(-back * 0.25, 0.0, side * 0.3)
	if cape_mat:
		var b := Vector2(minf(back * 0.9, 1.05), -side * 0.9)
		cape_mat.set_shader_parameter("bend", b)
		cape_mat.set_shader_parameter("flutter", flutter)
		var o := cape_mat.next_pass as ShaderMaterial
		o.set_shader_parameter("bend", b)
		o.set_shader_parameter("flutter", flutter)


## Knee bend that puts the ankle `h` below the hip for a thigh swung `th` radians forward.
static func _solve_knee(th: float, h: float) -> float:
	var x := clampf((h - THIGH * cos(th)) / SHIN, -1.0, 1.0)
	return maxf(th + acos(x), 0.04)


# ===================================================================== biped death (ragdoll-lite)
func _biped_death(delta: float) -> void:
	_death_t += delta
	var bs := _bs()
	# phase 1 (crumple only): knees give out before the topple
	var buckle := 0.0
	if _crumple > 0.0:
		buckle = _e(_death_t / 0.35)
	var can_fall := _crumple == 0.0 or _death_t > 0.3
	if can_fall:
		# inverted pendulum about the feet: gravity torque grows as it tips
		var g := 11.0 / (1.0 if not heavy else 1.4)
		_fall_vel += g * sin(maxf(_fall_ang, 0.03)) * delta
		_fall_ang += _fall_vel * delta
		if _fall_ang >= _fall_max:
			_fall_ang = _fall_max
			if _fall_vel > 1.2 and _bounces < 2:
				_fall_vel = -_fall_vel * 0.28    # thud and bounce
				_bounces += 1
				_kick_limbs(1.0 if _bounces == 1 else 0.5)
			else:
				_fall_vel = 0.0
	# skid along the ground from the killing blow
	_slide += _slide_v * delta
	_slide_v = _slide_v.move_toward(Vector3.ZERO, delta * (9.0 if _fall_ang >= _fall_max - 0.01 else 2.5))
	# limp target pose depends on which way we went down
	var fwd := -_fall_dir.z > 0.3   # fell onto the face
	var p := PackedFloat32Array()
	p.resize(N_CH)
	var k := _e(_fall_ang / _fall_max)
	if fwd:
		p[ALX] = 2.4 * k; p[ALZ] = 0.5; p[EL] = 0.6
		p[ARX] = 2.2 * k; p[ARZ] = 0.6; p[ER] = 0.5
		p[HDY] = 1.0 * k; p[HDX] = -0.2
		p[SPX] = -0.15
	else:
		p[ALX] = -0.3 * k + 0.4; p[ALZ] = 1.1 * k; p[EL] = 0.7
		p[ARX] = 0.2; p[ARZ] = 1.3 * k; p[ER] = 0.6
		p[HDX] = 0.45 * k; p[HDY] = 0.4 * k
		p[SPX] = 0.15 * k
	p[LLX] = 0.2 * k; p[LLZ] = 0.15; p[KL] = 0.35 * k
	p[LRX] = -0.05; p[LRZ] = 0.25; p[KR] = 0.15 + 0.4 * k
	if _crumple > 0.0:
		p[PY] = -0.42 * buckle
		p[LLX] = lerpf(p[LLX], 1.4, buckle * (1.0 - k)); p[KL] = lerpf(p[KL], 2.4, buckle * (1.0 - k))
		p[LRX] = lerpf(p[LRX], 1.3, buckle * (1.0 - k)); p[KR] = lerpf(p[KR], 2.4, buckle * (1.0 - k))
		p[SPX] = lerpf(p[SPX], -0.35, buckle)
	# limbs are springy and underdamped -> they flop and settle
	for c in N_CH:
		var s := _spring(_limp[c], _limp_v[c], p[c], 11.0, 0.32, delta)
		_limp[c] = s.x
		_limp_v[c] = s.y
	_apply_pose_dead(_limp, bs)


func _kick_limbs(power: float) -> void:
	for c in [ALX, ALZ, ARX, ARZ, HDX, LLX, LRX, KL, KR, SPX]:
		_limp_v[c] += randf_range(-4.0, 4.0) * power


func _apply_pose_dead(q: PackedFloat32Array, bs: float) -> void:
	hips.position.y = hips_base + q[PY]
	hips.rotation = Vector3.ZERO
	spine.rotation = Vector3(q[SPX], q[SPY], q[SPZ])
	neck.rotation = Vector3(q[HDX], q[HDY], q[HDZ])
	arm_l.rotation = Vector3(q[ALX], -q[ALY], -q[ALZ])
	arm_r.rotation = Vector3(q[ARX], q[ARY], q[ARZ])
	elbow_l.rotation.x = q[EL]
	elbow_r.rotation.x = q[ER]
	leg_l.rotation = Vector3(q[LLX], 0.0, -q[LLZ])
	leg_r.rotation = Vector3(q[LRX], 0.0, q[LRZ])
	knee_l.rotation.x = -q[KL]
	knee_r.rotation.x = -q[KR]
	foot_l.rotation.x = 0.5
	foot_r.rotation.x = 0.5
	if cape:
		_cape = _cape.lerp(Vector2(0.25, 0.0), 0.1)
		_drive_cape(_cape.x, _cape.y, 0.0)
	# pivot is the feet (or the knees when crumpling); body thickness keeps it out of the ground
	var piv_h := 0.42 * absf(q[PY]) if _crumple > 0.0 else 0.0
	var piv := Vector3(0, piv_h * bs, 0)
	var rb := Basis(Vector3.UP, _spin * _e(_fall_ang / _fall_max)) * Basis(_fall_axis, _fall_ang)
	var origin := piv - rb * piv + _slide * bs + Vector3(0, 0.2 * bs * sin(_fall_ang), 0)
	transform = Transform3D(Basis(Vector3.UP, _root_yaw) * rb * Basis.from_scale(Vector3.ONE * bs), origin)


# ===================================================================== quadrupeds
func _quad(delta: float) -> void:
	var bs := _bs()
	var v := _speed
	var stand := leg_len * 0.94
	var body_y := stand
	var body_x := 0.0
	var body_z := 0.0
	var head_x := 0.0
	var head_y := 0.0
	var root_z := 0.0
	var root_y := 0.0
	var up := [0.0, 0.0, 0.0, 0.0]     # upper leg swing
	var low := [0.0, 0.0, 0.0, 0.0]    # lower leg bend (positive = fold)
	var lift := [0.0, 0.0, 0.0, 0.0]
	var tort := model == "tortoise"
	var stalk := model == "stalker"
	var moving := (anim == "walk" or v > 0.5) and not _dead
	# idle life
	var breath := sin(time * (1.1 if not tort else 0.6))
	body_y += 0.012 * breath
	_glance_t -= delta
	if _glance_t <= 0.0:
		_glance_t = randf_range(2.0, 5.0)
		_glance_tgt = 0.0 if randf() < 0.4 else randf_range(-0.6, 0.6)
	_glance = lerpf(_glance, _glance_tgt, clampf(delta * (4.0 if not tort else 1.5), 0.0, 1.0))
	head_y = _glance
	if moving:
		# gait: walk (4-beat), trot (diagonal pairs), gallop (stag at speed)
		var rel := v / maxf(leg_len, 0.3)
		var offs := [0.25, 0.75, 0.0, 0.5]
		var duty := 0.7
		var amp := 0.38
		if not tort and rel > 2.6:
			offs = [0.0, 0.5, 0.5, 0.0]
			duty = 0.5
			amp = 0.5
		if model == "stag" and rel > 6.0:
			offs = [0.45, 0.55, 0.0, 0.1]
			duty = 0.38
			amp = 0.7
		var cyc := leg_len * (1.6 + 0.22 * rel) * (0.75 if tort else 1.0)
		walk_phase = fmod(walk_phase + v / cyc * delta, 1.0)
		for i in 4:
			var ph := fmod(walk_phase + offs[i], 1.0)
			var sw := 0.0
			var ang := 0.0
			if ph < duty:
				ang = lerpf(amp, -amp, ph / duty)
			else:
				sw = (ph - duty) / (1.0 - duty)
				ang = lerpf(-amp, amp, _e(sw))
			up[i] = ang
			lift[i] = sin(PI * sw) if sw > 0.0 else 0.0
			low[i] = lift[i] * (1.2 if not tort else 0.6)
		var bob := sin(walk_phase * TAU * 2.0)
		body_y += (0.025 if duty > 0.6 else 0.05) * bob
		if duty < 0.45:
			body_x = 0.08 * sin(walk_phase * TAU)
			body_y += 0.04
		body_z = (0.04 if not tort else 0.06) * sin(walk_phase * TAU)
		head_x = (0.07 * sin(walk_phase * TAU * 2.0) if model == "stag" else -body_x * 0.8)
		if stalk:
			body_y -= 0.06
			head_x += 0.15
	else:
		match model:
			"stag":
				# graze: drop the head to the grass, chew, then lift and look about
				_graze_t -= delta
				if _graze_t < -4.0:
					_graze_t = randf_range(4.0, 9.0)
				if _graze_t < 0.0 and _combat_t <= 0.0:
					var g := _e(minf(-_graze_t, 4.0 + _graze_t) / 0.6)
					head_x = lerpf(head_x, 1.25 + 0.05 * sin(time * 9.0), g)
					head_y *= 1.0 - g
					up[0] += 0.12 * g
					up[1] += 0.12 * g
					body_x -= 0.05 * g
			"stalker":
				body_y -= 0.1
				head_x = 0.2 + 0.05 * sin(time * 0.9)
			"tortoise":
				head_x = 0.1 * sin(time * 0.4)
	# alert stance
	if _combat_t > 0.0 and not moving:
		match model:
			"stag":
				head_x = 0.55
			"stalker":
				body_y -= 0.08
				head_x = 0.25
	# actions
	match anim:
		"attack", "slam":
			var t := anim_t
			match model:
				"stalker", "wartoad":   # crouch, pounce, bite, land
					if t < 0.42:
						var k := _e(t / 0.42)
						body_y -= 0.22 * k
						body_x -= 0.1 * k
						root_z = 0.2 * k
						head_x = lerpf(head_x, 0.35, k)
					elif t < 0.58:
						var k := _e((t - 0.42) / 0.16)
						body_y -= lerpf(0.22, -0.05, k)
						body_x = lerpf(-0.1, 0.18, k)
						root_z = lerpf(0.2, -0.85, k)
						root_y = 0.3 * sin(PI * k)
						up[0] = 0.9 * k; up[1] = 0.9 * k
						up[2] = -0.6 * k; up[3] = -0.6 * k
						head_x = lerpf(0.35, -0.25, k)
					else:
						var k := _e((t - 0.58) / 0.42)
						root_z = lerpf(-0.85, 0.0, k)
						body_x = lerpf(0.18, 0.0, k)
						head_x = lerpf(0.3, head_x, k)
				"tortoise":  # rear up, then stomp
					if t < 0.45:
						var k := _e(t / 0.45)
						body_x = 0.3 * k
						lift[0] = 0.9 * k; lift[1] = 0.9 * k
						low[0] = 0.8 * k; low[1] = 0.8 * k
						up[0] = 0.3 * k; up[1] = 0.3 * k
					else:
						var k := _ease(1, (t - 0.45) / 0.15) if t < 0.6 else 1.0
						var r := _e((t - 0.6) / 0.4) if t >= 0.6 else 0.0
						body_x = lerpf(0.3, -0.06, k) * (1.0 - r)
						head_x = -0.3 * k * (1.0 - r)
						root_z = 0.15 * k * (1.0 - r)
				_:           # stag: rear back, then drive the antlers forward
					if t < 0.42:
						var k := _e(t / 0.42)
						body_x = 0.18 * k
						head_x = -0.4 * k
						root_z = 0.25 * k
						up[2] = 0.2 * k; up[3] = 0.2 * k
					elif t < 0.58:
						var k := _ease(1, (t - 0.42) / 0.16)
						body_x = lerpf(0.18, -0.15, k)
						head_x = lerpf(-0.4, 0.75, k)
						root_z = lerpf(0.25, -0.45, k)
						up[0] = 0.35 * k; up[1] = 0.35 * k
					else:
						var k := _e((t - 0.58) / 0.42)
						body_x = lerpf(-0.15, 0.0, k)
						head_x = lerpf(0.75, head_x, k)
						root_z = lerpf(-0.45, 0.0, k)
		"stagger", "dazed":
			var k := sin(PI * clampf(anim_t, 0.0, 1.0)) if anim == "stagger" else 0.6 + 0.2 * sin(time * 3.0)
			body_x += 0.12 * k
			head_x -= 0.45 * k
			root_z += 0.15 * k
			body_z += 0.08 * sin(time * 4.0) * k
	# secondary: flinch + momentum
	var fx := _spring(_flinch.x, _flinch_v.x, 0.0, 13.0, 0.4, delta)
	_flinch.x = fx.x
	_flinch_v.x = fx.y
	var lx := _spring(_lean.x, _lean_v.x, clampf(_acc.z * 0.03, -0.2, 0.2), 8.0, 0.45, delta)
	var lzz := _spring(_lean.y, _lean_v.y, clampf(-_acc.x * 0.03 - _yaw_rate * v * 0.04, -0.3, 0.3), 8.0, 0.45, delta)
	_lean = Vector2(lx.x, lzz.x)
	_lean_v = Vector2(lx.y, lzz.y)
	body_x += _flinch.x * 0.5 - _lean.x
	body_z += _lean.y
	head_x -= _flinch.x * 0.6
	# death: lie down, then roll onto the flank (gravity pendulum about the feet line)
	var legs_limp := 0.0
	if _dead:
		_death_t += delta
		legs_limp = _e(_death_t / 0.4)
		body_y = lerpf(body_y, stand * 0.45, legs_limp)
		if _death_t > 0.25:
			_fall_vel += 7.0 * sin(maxf(_fall_ang, 0.05)) * delta
			_fall_ang += _fall_vel * delta
			if _fall_ang >= _fall_max:
				_fall_ang = _fall_max
				_fall_vel = -_fall_vel * 0.25 if absf(_fall_vel) > 1.0 else 0.0
		head_x = lerpf(head_x, 0.5, legs_limp)
		for i in 4:
			up[i] = lerpf(up[i], 0.25 if i < 2 else -0.25, legs_limp)
			low[i] = lerpf(low[i], 0.6, legs_limp)
	# apply
	var f := clampf(14.0 * delta, 0.0, 1.0)
	hips.position.y = lerpf(hips.position.y, body_y, f)
	hips.rotation.x = lerpf(hips.rotation.x, body_x, f)
	hips.rotation.z = lerpf(hips.rotation.z, body_z, f)
	if head:
		head.rotation.x = lerpf(head.rotation.x, head_x, clampf(9.0 * delta, 0.0, 1.0))
		head.rotation.y = lerpf(head.rotation.y, head_y, clampf(6.0 * delta, 0.0, 1.0))
	for i in legs.size():
		var front := i < 2
		var lp: Node3D = legs[i]
		# legs ride with the body (hip height follows pitch)
		var att: Vector3 = Vector3(lp.position.x, 0, (-1.0 if front else 1.0) * absf(lp.position.z))
		var hp := hips.transform * Vector3(att.x, -0.02, att.z)
		lp.position = Vector3(att.x, hp.y, att.z)
		var lift_a: float = lift[i] * 0.25
		lp.rotation.x = lerpf(lp.rotation.x, up[i] + (lift_a if front else -lift_a) - hips.rotation.x * 0.5, f)
		lp.rotation.z = hips.rotation.z * 0.5 * (1.0 if not tort else 2.0)
		if i < knees.size():
			# front knees fold back (shin up and behind), hind hocks fold the other way
			var b: float = low[i] * 0.9 + (0.12 if not tort else 0.35)
			knees[i].rotation.x = lerpf(knees[i].rotation.x, -b if front else b, f)
	if tail:
		var ty := _spring(_tail.x, _tail_v.x, -_yaw_rate * 0.25 + sin(time * (2.2 if stalk else 1.4)) * (0.35 if stalk else 0.1), 8.0, 0.25, delta)
		var tp := _spring(_tail.y, _tail_v.y, clampf(v * 0.06, 0.0, 0.5) - 0.3 - body_x, 8.0, 0.3, delta)
		_tail = Vector2(ty.x, tp.x)
		_tail_v = Vector2(ty.y, tp.y)
		tail.rotation = Vector3(_tail.y, _tail.x, 0.0)
	# root
	var basis := Basis.from_scale(Vector3.ONE * bs)
	var origin := Vector3(0, root_y * bs, root_z * bs)
	if _dead and _fall_ang > 0.0:
		var axis := Vector3(0, 0, -_fall_dir.x)
		var rb := Basis(axis.normalized() if axis.length() > 0.1 else Vector3.BACK, _fall_ang)
		basis = rb * basis
		origin += Vector3(0, 0.12 * bs * sin(_fall_ang), 0)
	transform = Transform3D(Basis(Vector3.UP, _root_yaw) * basis, origin)
