class_name FogOfWar
extends RefCounted
## Per-team visibility on a 2 m grid. Player fog is uploaded to a texture sampled by the terrain shader.

const CELL := 2.0
var n := 96
var visible := PackedByteArray()
var explored := PackedByteArray()
var display := PackedByteArray()   # RG8 smoothed for the texture
var image: Image
var texture: ImageTexture
var _circles := {}


func setup(map_size: int) -> void:
	n = int(map_size / CELL)
	visible.resize(n * n)
	explored.resize(n * n)
	display.resize(n * n * 2)
	visible.fill(0)
	explored.fill(0)
	display.fill(0)
	image = Image.create_from_data(n, n, false, Image.FORMAT_RG8, display)
	texture = ImageTexture.create_from_image(image)


func _circle(r: int) -> PackedInt32Array:
	if _circles.has(r):
		return _circles[r]
	var out := PackedInt32Array()
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dz * dz <= r * r:
				out.append(dx)
				out.append(dz)
	_circles[r] = out
	return out


func update(entities: Array) -> void:
	visible.fill(0)
	for e in entities:
		var cx := int(e.position.x / CELL)
		var cz := int(e.position.z / CELL)
		var r := int(e.sight / CELL)
		var c := _circle(r)
		for i in range(0, c.size(), 2):
			var x := cx + c[i]
			var z := cz + c[i + 1]
			if x < 0 or z < 0 or x >= n or z >= n:
				continue
			var idx := z * n + x
			visible[idx] = 1
			explored[idx] = 1
	for i in n * n:
		var tv := 255 if visible[i] else 0
		var te := 255 if explored[i] else 0
		var cv := display[i * 2]
		display[i * 2] = int(lerpf(cv, tv, 0.6))
		display[i * 2 + 1] = te
	image.set_data(n, n, false, Image.FORMAT_RG8, display)
	texture.update(image)


func is_visible(p: Vector2) -> bool:
	var x := int(p.x / CELL)
	var z := int(p.y / CELL)
	if x < 0 or z < 0 or x >= n or z >= n:
		return false
	return visible[z * n + x] == 1


func is_explored(p: Vector2) -> bool:
	var x := int(p.x / CELL)
	var z := int(p.y / CELL)
	if x < 0 or z < 0 or x >= n or z >= n:
		return false
	return explored[z * n + x] == 1


func reveal_all() -> void:
	explored.fill(1)
	visible.fill(1)


## Mark an area explored (campaign reveals).
func reveal_circle(p: Vector2, r: float) -> void:
	var c := _circle(int(r / CELL))
	var cx := int(p.x / CELL)
	var cz := int(p.y / CELL)
	for i in range(0, c.size(), 2):
		var x := cx + c[i]
		var z := cz + c[i + 1]
		if x >= 0 and z >= 0 and x < n and z < n:
			explored[z * n + x] = 1
