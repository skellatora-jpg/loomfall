class_name MeshBuilder
extends RefCounted
## Accumulates transformed primitive meshes with per-part vertex colours into one ArrayMesh.
## Two surfaces: 0 = toon (vertex-coloured), 1 = crystal (glowing).

static var _cache := {}

var _v := [PackedVector3Array(), PackedVector3Array()]
var _n := [PackedVector3Array(), PackedVector3Array()]
var _c := [PackedColorArray(), PackedColorArray()]
var _i := [PackedInt32Array(), PackedInt32Array()]
var origin := Vector3.ZERO   # pivot: parts are authored in parent space and shifted by -origin


static func _arrays(key: String) -> Array:
	if _cache.has(key):
		return _cache[key]
	var m: PrimitiveMesh
	var parts := key.split(":")
	match parts[0]:
		"box":
			m = BoxMesh.new()
		"sph":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = int(parts[1])
			s.rings = int(parts[2])
			m = s
		"hemi":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 0.5
			s.is_hemisphere = true
			s.radial_segments = int(parts[1])
			s.rings = int(parts[2])
			m = s
		"cyl":
			var c := CylinderMesh.new()
			c.top_radius = float(parts[1])
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = int(parts[2])
			c.rings = 1
			m = c
		"prism":
			var p := PrismMesh.new()
			p.left_to_right = float(parts[1])
			m = p
		"torus":
			var t := TorusMesh.new()
			t.inner_radius = float(parts[1])
			t.outer_radius = 0.5
			t.rings = int(parts[2])
			t.ring_segments = 6
			m = t
	var arr := m.get_mesh_arrays()
	_cache[key] = arr
	return arr


func _append(key: String, xf: Transform3D, col: Color, surf: int = 0) -> void:
	var arr := _arrays(key)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var base: int = _v[surf].size()
	xf.origin -= origin
	var nb := xf.basis.inverse().transposed()
	var vv: PackedVector3Array = _v[surf]
	var nn: PackedVector3Array = _n[surf]
	var cc: PackedColorArray = _c[surf]
	var ii: PackedInt32Array = _i[surf]
	for k in verts.size():
		vv.append(xf * verts[k])
		nn.append((nb * norms[k]).normalized())
		cc.append(col)
	for k in ind:
		ii.append(base + k)
	_v[surf] = vv
	_n[surf] = nn
	_c[surf] = cc
	_i[surf] = ii


static func xf(pos: Vector3, scl: Vector3, rot := Vector3.ZERO) -> Transform3D:
	var b := Basis.from_euler(rot) * Basis.from_scale(scl)
	return Transform3D(b, pos)


func box(size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, surf := 0) -> MeshBuilder:
	_append("box", xf(pos, size, rot), col, surf)
	return self


func sph(size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, segs := 10, rings := 6, surf := 0) -> MeshBuilder:
	_append("sph:%d:%d" % [segs, rings], xf(pos, size, rot), col, surf)
	return self


func hemi(size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, segs := 12, rings := 5, surf := 0) -> MeshBuilder:
	_append("hemi:%d:%d" % [segs, rings], xf(pos, size, rot), col, surf)
	return self


## Cylinder/cone. taper = top radius relative to bottom (0 = cone). size = (diameter_x, height, diameter_z)
func cyl(size: Vector3, pos: Vector3, col: Color, taper := 1.0, rot := Vector3.ZERO, segs := 10, surf := 0) -> MeshBuilder:
	_append("cyl:%s:%d" % [str(snappedf(taper * 0.5, 0.01)), segs], xf(pos, size, rot), col, surf)
	return self


func prism(size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, ltr := 0.5, surf := 0) -> MeshBuilder:
	_append("prism:%s" % str(ltr), xf(pos, size, rot), col, surf)
	return self


func torus(size: Vector3, pos: Vector3, col: Color, inner := 0.4, rot := Vector3.ZERO, segs := 12, surf := 0) -> MeshBuilder:
	_append("torus:%s:%d" % [str(inner), segs], xf(pos, size, rot), col, surf)
	return self


## Faceted crystal: elongated octahedron-ish (two cones).
func crystal(h: float, r: float, pos: Vector3, rot := Vector3.ZERO, surf := 1, col := Color(1, 1, 1)) -> MeshBuilder:
	var b := Basis.from_euler(rot)
	var up := b * Vector3.UP
	_append("cyl:0.0:6", Transform3D(b * Basis.from_scale(Vector3(r * 2, h * 0.75, r * 2)), pos + up * (h * 0.25 + h * 0.375)), col, surf)
	_append("cyl:0.0:6", Transform3D(b * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(r * 2, h * 0.25, r * 2)), pos + up * (h * 0.125)), col, surf)
	return self


func is_empty() -> bool:
	return _v[0].is_empty() and _v[1].is_empty()


func build(toon_mat: Material = null, crystal_mat: Material = null) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in 2:
		if _v[s].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v[s]
		arr[Mesh.ARRAY_NORMAL] = _n[s]
		arr[Mesh.ARRAY_COLOR] = _c[s]
		arr[Mesh.ARRAY_INDEX] = _i[s]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var idx := mesh.get_surface_count() - 1
		if s == 0 and toon_mat:
			mesh.surface_set_material(idx, toon_mat)
		elif s == 1 and crystal_mat:
			mesh.surface_set_material(idx, crystal_mat)
	return mesh
