class_name NavGrid
extends RefCounted
## 1 m navigation grid backed by AStarGrid2D. Obstacles: steep terrain, trees, rocks, buildings, props.
## Provides path finding with line-of-sight smoothing and nearest-free-cell queries.

var size := 192
var astar := AStarGrid2D.new()
var solid := PackedByteArray()   # 0 free, 1 static obstacle, 2 building
var building_count := PackedByteArray()


func setup(map: MapGen) -> void:
	size = MapGen.SIZE
	astar.region = Rect2i(0, 0, size, size)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	solid.resize(size * size)
	solid.fill(0)
	for z in size:
		for x in size:
			if map.slope_at(x, z) > 0.62 or x < 3 or z < 3 or x > size - 4 or z > size - 4:
				set_cell(x, z, 1)


func set_cell(x: int, z: int, v: int) -> void:
	if x < 0 or z < 0 or x >= size or z >= size:
		return
	solid[z * size + x] = v
	astar.set_point_solid(Vector2i(x, z), v != 0)


func block_circle(p: Vector2, r: float, v := 1) -> void:
	for z in range(int(p.y - r), int(p.y + r) + 1):
		for x in range(int(p.x - r), int(p.x + r) + 1):
			if Vector2(x + 0.5, z + 0.5).distance_to(p) <= r:
				set_cell(x, z, v)


func block_rect(center: Vector2, half: float, v := 2) -> void:
	for z in range(int(floor(center.y - half)), int(ceil(center.y + half))):
		for x in range(int(floor(center.x - half)), int(ceil(center.x + half))):
			set_cell(x, z, v)


func clear_circle(p: Vector2, r: float) -> void:
	block_circle(p, r, 0)


func is_blocked(p: Vector2) -> bool:
	var x := int(p.x)
	var z := int(p.y)
	if x < 0 or z < 0 or x >= size or z >= size:
		return true
	return solid[z * size + x] != 0


func is_area_free(center: Vector2, half: float) -> bool:
	for z in range(int(floor(center.y - half)), int(ceil(center.y + half))):
		for x in range(int(floor(center.x - half)), int(ceil(center.x + half))):
			if x < 0 or z < 0 or x >= size or z >= size or solid[z * size + x] != 0:
				return false
	return true


func nearest_free(p: Vector2, max_r := 12) -> Vector2:
	if not is_blocked(p):
		return p
	for r in range(1, max_r):
		var best := Vector2.INF
		var bd := INF
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dz) != r:
					continue
				var q := Vector2(int(p.x) + dx + 0.5, int(p.y) + dz + 0.5)
				if not is_blocked(q):
					var d := q.distance_squared_to(p)
					if d < bd:
						bd = d
						best = q
		if best != Vector2.INF:
			return best
	return p


func line_clear(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var steps := int(d / 0.45) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		if is_blocked(p):
			return false
		# check slight thickness to avoid corner clipping
		var side := (b - a).normalized().orthogonal() * 0.35
		if is_blocked(p + side) or is_blocked(p - side):
			return false
	return true


## Returns world-space waypoints (Vector2 xz). Empty if no path.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var s := nearest_free(from, 6)
	var e := nearest_free(to, 16)
	if line_clear(s, e):
		out.append(e)
		return out
	var si := Vector2i(clampi(int(s.x), 0, size - 1), clampi(int(s.y), 0, size - 1))
	var ei := Vector2i(clampi(int(e.x), 0, size - 1), clampi(int(e.y), 0, size - 1))
	if astar.is_point_solid(si) or astar.is_point_solid(ei):
		out.append(e)
		return out
	var pts := astar.get_id_path(si, ei)
	if pts.is_empty():
		return out
	# string-pulling smoothing
	var raw := PackedVector2Array()
	for c in pts:
		raw.append(Vector2(c.x + 0.5, c.y + 0.5))
	raw[raw.size() - 1] = e
	var cur := s
	var i := 0
	while i < raw.size():
		var j := raw.size() - 1
		var found := false
		# look ahead at most 40 nodes for performance
		j = mini(raw.size() - 1, i + 40)
		while j > i:
			if line_clear(cur, raw[j]):
				found = true
				break
			j -= 1
		if not found:
			j = i
		out.append(raw[j])
		cur = raw[j]
		i = j + 1
	return out
