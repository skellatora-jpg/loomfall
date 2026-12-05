class_name MapGen
extends RefCounted
## Generates a point-symmetric 1v1 skirmish map: heights, roads, splat paint, and placements
## for bases, resources, creep camps, the captive cage, side-boss ruins, wayshrine, caches, hazards.

const SIZE := 192
const RES := 2          # splat pixels per metre

var seed_val := 1
var biome := {}
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var heights := PackedFloat32Array()   # (SIZE+1)^2, 1 m spacing
var splat: Image
var roads: Array = []                 # Array of PackedVector2Array polylines
var spawns := [Vector2(34, 158), Vector2(158, 34)]
var ridges: Array = []                # [a, b, height, width]
var flats: Array = []                 # [center, radius, height_blend]

# placements (filled by generate)
var trees: Array = []        # [Vector2 pos, kind, variant, scale]
var gold: Array = []         # Vector2
var stone: Array = []
var crystals: Array = []
var rocks: Array = []        # [pos, scale]
var camps: Array = []        # {pos, units:[ids]}
var wildlife: Array = []     # {pos, id, count}
var cage_pos := Vector2(160, 160)
var boss_pos := Vector2(30, 30)
var shrine_pos := Vector2(96, 96)
var caches: Array = []       # {pos, platforms:[[pos, h]]}
var unstable: Array = []
var decor: Array = []        # {kind, pos, rot, scale}
var ruins: Array = []        # {kind, pos, rot}
var players := 2             # 2 = point-symmetric duel map, 4 = four corners


func _mirror(p: Vector2) -> Vector2:
	return Vector2(SIZE, SIZE) - p


func generate(p_seed: int, p_biome: Dictionary, density: String, p_players := 2) -> void:
	seed_val = p_seed
	players = p_players
	if players >= 3:
		spawns = [Vector2(34, 158), Vector2(158, 34), Vector2(34, 34), Vector2(158, 158)]
		boss_pos = Vector2(96, 22)
		cage_pos = Vector2(96, 170)
	biome = p_biome
	rng.seed = p_seed
	noise.seed = p_seed
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	_layout()
	_heights()
	_paint()
	_place_resources(density)


func _reflect(p: Vector2) -> Vector2:
	return Vector2(p.x, SIZE - p.y)


## Adds p with the map's symmetry: point mirror (duel) or four-fold (four corners).
func _sym_add(arr: Array, p: Vector2) -> void:
	arr.append(p)
	arr.append(_mirror(p))
	if players >= 3:
		arr.append(_reflect(p))
		arr.append(_mirror(_reflect(p)))


func _near_spawn(p: Vector2) -> float:
	var d := INF
	for s in spawns:
		d = minf(d, p.distance_to(s))
	return d


func _layout() -> void:
	# roads (one side then mirrored)
	var main := PackedVector2Array([Vector2(34, 158), Vector2(52, 146), Vector2(66, 128), Vector2(82, 110), Vector2(96, 96)])
	var exp_road := PackedVector2Array([Vector2(44, 150), Vector2(40, 128), Vector2(40, 104)])
	var boss_road := PackedVector2Array([Vector2(40, 104), Vector2(34, 78), Vector2(36, 54), Vector2(32, 36)])
	var side := PackedVector2Array([Vector2(66, 128), Vector2(86, 140), Vector2(100, 150)])
	var cache_road := PackedVector2Array([Vector2(82, 110), Vector2(70, 100), Vector2(60, 98)])
	var base_roads := [main, exp_road, boss_road, side, cache_road]
	if players >= 3:
		base_roads = [main, exp_road, side, cache_road]
	for r in base_roads:
		_add_road(r)
	if players >= 3:
		for r in base_roads:
			var rr := PackedVector2Array()
			for q in r:
				rr.append(_reflect(q))
			_add_road(rr)
		_add_road(PackedVector2Array([Vector2(96, 96), Vector2(98, 62), Vector2(96, 34)]))
	# ridges creating lanes & chokepoints
	var rd := [
		[Vector2(58, 84), Vector2(76, 68), 7.0, 4.0],
		[Vector2(110, 150), Vector2(124, 134), 6.0, 3.5],
		[Vector2(14, 120), Vector2(26, 112), 6.0, 4.0],
		[Vector2(56, 22), Vector2(70, 40), 7.0, 3.5],
	]
	if players >= 3:
		rd = [[Vector2(60, 88), Vector2(72, 76), 6.0, 3.5], [Vector2(8, 96), Vector2(22, 96), 6.0, 4.0]]
	for r in rd:
		ridges.append(r)
		ridges.append([_mirror(r[0]), _mirror(r[1]), r[2], r[3]])
		if players >= 3:
			ridges.append([_reflect(r[0]), _reflect(r[1]), r[2], r[3]])
			ridges.append([_mirror(_reflect(r[0])), _mirror(_reflect(r[1])), r[2], r[3]])
	# flattened areas: bases, shrine, cage, boss
	for s in spawns:
		flats.append([s, 20.0])
	flats.append([shrine_pos, 10.0])
	flats.append([cage_pos, 9.0])
	flats.append([boss_pos, 12.0])


func _add_road(r: PackedVector2Array) -> void:
	roads.append(r)
	var m := PackedVector2Array()
	for p in r:
		m.append(_mirror(p))
	roads.append(m)


static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _heights() -> void:
	var n := SIZE + 1
	heights.resize(n * n)
	for z in n:
		for x in n:
			var p := Vector2(x, z)
			var h := noise.get_noise_2d(x, z) * 3.0 + 1.5
			# map border hills
			var edge := minf(minf(x, z), minf(SIZE - x, SIZE - z))
			h += clampf((8.0 - edge) / 8.0, 0.0, 1.0) * 7.0
			for r in ridges:
				var d := seg_dist(p, r[0], r[1])
				h += r[2] * clampf(1.0 - pow(d / r[3], 2.0), 0.0, 1.0)
			for f in flats:
				var d: float = p.distance_to(f[0])
				var k := clampf((d - f[1]) / 8.0, 0.0, 1.0)
				h = lerpf(1.0, h, k * k * (3.0 - 2.0 * k))
			# roads slightly sunk & smoothed
			var rd := _road_dist(p)
			if rd < 4.0:
				var k := rd / 4.0
				h = lerpf(minf(h, 1.6), h, k)
			heights[z * n + x] = h


func _road_dist(p: Vector2) -> float:
	var best := 999.0
	for r in roads:
		for i in r.size() - 1:
			best = minf(best, seg_dist(p, r[i], r[i + 1]))
	return best


func height_at(x: float, z: float) -> float:
	var n := SIZE + 1
	x = clampf(x, 0.0, SIZE - 0.001)
	z = clampf(z, 0.0, SIZE - 0.001)
	var ix := int(x)
	var iz := int(z)
	var fx := x - ix
	var fz := z - iz
	var h00 := heights[iz * n + ix]
	var h10 := heights[iz * n + ix + 1]
	var h01 := heights[(iz + 1) * n + ix]
	var h11 := heights[(iz + 1) * n + ix + 1]
	return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)


func slope_at(x: int, z: int) -> float:
	var n := SIZE + 1
	x = clampi(x, 1, SIZE - 1)
	z = clampi(z, 1, SIZE - 1)
	var dx := heights[z * n + x + 1] - heights[z * n + x - 1]
	var dz := heights[(z + 1) * n + x] - heights[(z - 1) * n + x]
	return Vector2(dx, dz).length() * 0.5


func _paint() -> void:
	var w := SIZE * RES
	var data := PackedByteArray()
	data.resize(w * w * 4)
	data.fill(0)
	# roads
	for r in roads:
		for i in r.size() - 1:
			var a: Vector2 = r[i]
			var b: Vector2 = r[i + 1]
			var steps := int(a.distance_to(b) / 0.5) + 1
			for s in steps + 1:
				var p := a.lerp(b, float(s) / steps)
				_stamp(data, w, p, 2.6, 0, 255)
				_stamp(data, w, p, 4.2, 1, 140)
	# dirt around bases & features
	for s in spawns:
		_stamp(data, w, s, 15.0, 1, 110)
	for f in [shrine_pos, cage_pos, boss_pos]:
		_stamp(data, w, f, 8.0, 1, 170)
		_stamp(data, w, f, 4.0, 0, 200)
	# rock on steep
	for z in w:
		for x in w:
			var sl := slope_at(int(x / RES), int(z / RES))
			if sl > 0.5:
				var i := (z * w + x) * 4 + 2
				data[i] = int(clampf((sl - 0.5) * 300.0, 0, 255))
	splat = Image.create_from_data(w, w, false, Image.FORMAT_RGBA8, data)


func _stamp(data: PackedByteArray, w: int, p: Vector2, radius: float, ch: int, val: int) -> void:
	var cx := p.x * RES
	var cz := p.y * RES
	var r := radius * RES
	for z in range(int(cz - r), int(cz + r) + 1):
		if z < 0 or z >= w:
			continue
		for x in range(int(cx - r), int(cx + r) + 1):
			if x < 0 or x >= w:
				continue
			var d := Vector2(x - cx, z - cz).length() / r
			if d > 1.0:
				continue
			var v := int(val * clampf((1.0 - d) * 2.2, 0.0, 1.0))
			var i := (z * w + x) * 4 + ch
			if v > data[i]:
				data[i] = v


func blossom(p: Vector2, radius: float) -> void:
	_stamp_img(p, radius)


func _stamp_img(p: Vector2, radius: float) -> void:
	var w := SIZE * RES
	var cx := int(p.x * RES)
	var cz := int(p.y * RES)
	var r := int(radius * RES)
	for z in range(cz - r, cz + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x < 0 or z < 0 or x >= w or z >= w:
				continue
			var d := Vector2(x - cx, z - cz).length() / r
			if d > 1.0:
				continue
			var c := splat.get_pixel(x, z)
			c.a = maxf(c.a, (1.0 - d) * 0.9)
			splat.set_pixel(x, z, c)


# ---------------------------------------------------------------------------
var _occupied: Array = []   # [pos, radius]

func _free(p: Vector2, r: float, road_clear := 4.0) -> bool:
	if p.x < 10 or p.y < 10 or p.x > SIZE - 10 or p.y > SIZE - 10:
		return false
	for o in _occupied:
		if p.distance_to(o[0]) < r + o[1]:
			return false
	if _road_dist(p) < road_clear:
		return false
	return slope_at(int(p.x), int(p.y)) < 0.45


func _occupy(p: Vector2, r: float) -> void:
	_occupied.append([p, r])


func _place_resources(density: String) -> void:
	var dens := {"sparse": 0.6, "normal": 1.0, "wild": 1.5}.get(density, 1.0)
	# reserve base areas
	for s in spawns:
		_occupy(s, 9.0)
	_occupy(shrine_pos, 7.0)
	_occupy(cage_pos, 6.0)
	_occupy(boss_pos, 9.0)
	# base resources (defined for P1, mirrored)
	var base_gold := Vector2(20, 168)
	var exp_gold := [Vector2(30, 98), Vector2(100, 162)]
	var base_stone := Vector2(50, 172)
	var base_crystal := [Vector2(22, 146), Vector2(25, 141)]
	for p in [base_gold] + exp_gold:
		_sym_add(gold, p)
	_sym_add(stone, base_stone)
	_sym_add(stone, Vector2(28, 124))
	for p in base_crystal:
		_sym_add(crystals, p)
	_sym_add(crystals, Vector2(46, 92))
	_sym_add(crystals, Vector2(108, 160))
	crystals.append(shrine_pos + Vector2(-8, 6))
	crystals.append(shrine_pos + Vector2(8, -6))
	for arr in [gold, stone, crystals]:
		for p in arr:
			_occupy(p, 3.5)
	# creep camps (guards)
	_sym_add_camp(Vector2(36, 104), ["stalker", "stalker", "stalker"])
	_sym_add_camp(Vector2(104, 156), ["tortoise", "stalker"])
	_sym_add_camp(Vector2(64, 104), ["stalker", "stalker"])
	camps.append({"pos": cage_pos + Vector2(-6, -4), "units": ["brigand", "brigand"]})
	camps.append({"pos": cage_pos + Vector2(-3, -7), "units": ["brigand", "brigand", "brigand"]})
	if dens > 1.2:
		_sym_add_camp(Vector2(82, 132), ["stalker", "stalker", "stalker"])
	# wildlife
	for i in int(4 * dens):
		var p := Vector2(rng.randf_range(30, 160), rng.randf_range(30, 160))
		if _free(p, 5.0, 2.0) and _near_spawn(p) > 30:
			wildlife.append({"pos": p, "id": "stag", "count": rng.randi_range(2, 4)})
	# wyvern eyries (sky) and lone tortoises elsewhere: beasts a hero can bind
	var beast := "wyvern" if biome.get("edge", "") == "clouds" else "tortoise"
	for p in [Vector2(30, 96), Vector2(112, 166)]:
		if _free(p, 3.0, 2.0):
			wildlife.append({"pos": p, "id": beast, "count": 1 if beast == "tortoise" else 2})
			wildlife.append({"pos": _mirror(p), "id": beast, "count": 1 if beast == "tortoise" else 2})
	# unstable crystals near the center roads
	for p in [Vector2(86, 102), Vector2(74, 118)]:
		_sym_add(unstable, p)
	for p in unstable:
		_occupy(p, 2.0)
	# treasure caches on jump-only platforms (stepping stones)
	for c in [Vector2(60, 112), _mirror(Vector2(60, 112))]:
		var toward: Vector2 = (shrine_pos - c).normalized()
		var plats := [[c, 4], [c + toward * 3.8, 2]]   # tall platform with cache, low stepping stone
		caches.append({"pos": c, "platforms": plats})
		_occupy(c, 4.5)
	# ruins decoration around boss
	for i in 9:
		var a := i * TAU / 9.0 + 0.3
		var p := boss_pos + Vector2(cos(a), sin(a)) * rng.randf_range(9.5, 12.0)
		ruins.append({"kind": "ruin_pillar" if i % 3 != 0 else "ruin_wall", "pos": p, "rot": a + PI / 2})
		_occupy(p, 2.0)
	# decor: torii & lanterns along roads
	var li := 0
	for r in roads:
		for i in r.size() - 1:
			var a: Vector2 = r[i]
			var b: Vector2 = r[i + 1]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x)
			var L := a.distance_to(b)
			var t := 6.0
			while t < L - 3.0:
				var p := a + dir * t
				li += 1
				if li % 3 == 0:
					var lp: Vector2 = p + side * 3.6 * (1 if li % 2 == 0 else -1)
					if _free(lp, 1.0, 2.5):
						decor.append({"kind": biome.get("road_decor", "lantern"), "pos": lp, "rot": 0.0, "scale": 1.0})
						_occupy(lp, 0.8)
				t += 7.0
	var torii := []
	for tp in [Vector2(46, 148), Vector2(37, 70) if players < 3 else Vector2(60, 98)]:
		_sym_add(torii, tp)
	for p in torii:
		if true:
			var dirv := Vector2(1, -1).normalized()
			decor.append({"kind": biome.get("gate", "torii"), "pos": p, "rot": atan2(dirv.x, dirv.y), "scale": 1.0})
	# biome landmarks: titan bones, sky crystals, stalagmites (blocking, mirrored)
	var marks: Array = biome.get("landmarks", [])
	if not marks.is_empty():
		var placed := 0
		var tries := 0
		while placed < 7 and tries < 400:
			tries += 1
			var p := Vector2(rng.randf_range(20, 172), rng.randf_range(20, 172))
			var big := 4.5
			if not _free(p, big, 6.0) or _near_spawn(p) < 34.0:
				continue
			var kind: String = marks[placed % marks.size()]
			var rot := rng.randf() * TAU
			ruins.append({"kind": kind, "pos": p, "rot": rot})
			ruins.append({"kind": kind, "pos": _mirror(p), "rot": rot + PI})
			_occupy(p, big)
			_occupy(_mirror(p), big)
			placed += 1
	# rocks (blocking)
	for i in int(40 * dens):
		var p := Vector2(rng.randf_range(12, 180), rng.randf_range(12, 180))
		if _free(p, 2.5):
			var sc := rng.randf_range(0.7, 1.4)
			rocks.append([p, sc])
			rocks.append([_mirror(p), sc])
			_occupy(p, 2.0 * sc)
			_occupy(_mirror(p), 2.0 * sc)
	# forests: noise-driven clusters + dense wood-lines behind bases
	var tree_kinds: Array = biome.get("trees", ["pine"])
	var fn := FastNoiseLite.new()
	fn.seed = seed_val + 17
	fn.frequency = 0.035
	var attempts := 0
	while trees.size() < 720 and attempts < 30000:
		attempts += 1
		var p := Vector2(rng.randf_range(10, 96), rng.randf_range(10, 182))
		var f := fn.get_noise_2d(p.x, p.y)
		var near_base := _near_spawn(p)
		var want := f > 0.12 and near_base > 26.0
		if not want:
			continue
		if not _free(p, 1.2, 4.5):
			continue
		var kind: String = tree_kinds[rng.randi() % tree_kinds.size()]
		var v := rng.randi() % 3
		var sc := rng.randf_range(0.85, 1.25)
		for q in [p, _mirror(p)]:
			trees.append([q, kind, v, sc])
			_occupy(q, 1.1)
	# blossom under cherry trees
	for t in trees:
		if t[1] == "cherry":
			_stamp_img(t[0], 3.5)


func _sym_add_camp(p: Vector2, units: Array) -> void:
	var ps := []
	_sym_add(ps, p)
	for q in ps:
		camps.append({"pos": q, "units": units})
		_occupy(q, 3.0)
