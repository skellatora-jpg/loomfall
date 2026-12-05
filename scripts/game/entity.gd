class_name Entity
extends Node3D
## Shared base for units and buildings: team, health, armour, selection ring, damage & death.

var game: Game
var def: Dictionary = {}
var def_id := ""
var team := 0
var hp := 100.0
var max_hp := 100.0
var armor := 0.0
var radius := 0.5
var alive := true
var is_building := false
var sight := 12.0
var selected := false
var ring: MeshInstance3D
var shield_hp := 0.0
var shield_time := 0.0
var last_attacker: Entity = null
var seen_by_player := true
var flash := 0.0
var camp_id := -1


func p2() -> Vector2:
	return Vector2(position.x, position.z)


func display_name() -> String:
	return def.get("name", def_id)


func is_enemy(other: Entity) -> bool:
	if other == null or game.allied(other.team, team):
		return false
	if team == Defs.TEAM_WILD or other.team == Defs.TEAM_WILD:
		return true
	return true


func dist_to(other: Entity) -> float:
	return p2().distance_to(other.p2()) - other.radius - radius


func set_selected(v: bool) -> void:
	selected = v
	if v and ring == null:
		ring = MeshInstance3D.new()
		var q := QuadMesh.new()
		var s := radius * 2.8 + 0.6
		q.size = Vector2(s, s)
		q.orientation = PlaneMesh.FACE_Y
		ring.mesh = q
		ring.material_override = game.ring_material(team)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position.y = 0.12
		add_child(ring)
	if ring:
		ring.visible = v


func armor_total() -> float:
	return armor + game.team_armor_bonus(team)


func take_damage(amount: float, src: Entity, crit := false) -> float:
	if not alive:
		return 0.0
	var a := armor_total()
	var red := (a * 0.06) / (1.0 + a * 0.06) if a > 0 else 0.0
	var dmg := amount * (1.0 - red)
	if shield_hp > 0.0:
		var absorbed := minf(shield_hp, dmg)
		shield_hp -= absorbed
		dmg -= absorbed
	hp -= dmg
	flash = 0.12
	if src and src != self:
		last_attacker = src
	_on_damaged(dmg, src, crit)
	if hp <= 0.0:
		hp = 0.0
		die(src)
	return dmg


func heal(amount: float) -> void:
	if alive:
		hp = minf(max_hp, hp + amount)


func _on_damaged(_dmg: float, _src: Entity, _crit: bool) -> void:
	pass


func die(_killer: Entity) -> void:
	alive = false
	if ring:
		ring.visible = false
