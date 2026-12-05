class_name ResNode
extends RefCounted
## A harvestable resource: tree (timber), gold vein, stone quarry, or ley-crystal (aether via obelisks).

var type := "timber"        # timber / gold / stone / crystal
var pos := Vector2.ZERO
var y := 0.0
var amount := 0.0
var radius := 1.0
var mm: MultiMesh = null    # trees live in a MultiMesh
var mm_index := -1
var node: Node3D = null
var workers := 0
var alive := true


func pos3() -> Vector3:
	return Vector3(pos.x, y, pos.y)


func take(n: float) -> float:
	var got := minf(n, amount)
	amount -= got
	if amount <= 0.0 and alive:
		deplete()
	return got


func deplete() -> void:
	alive = false
	if mm and mm_index >= 0:
		mm.set_instance_transform(mm_index, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(pos.x, -50, pos.y)))
	if node:
		node.queue_free()
		node = null
	if Game.I:
		Game.I.on_resource_depleted(self)
