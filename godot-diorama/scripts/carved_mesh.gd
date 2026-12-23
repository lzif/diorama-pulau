extends RefCounted
## Pahat profil cincin, manik dan tatahan. Seluruh warna dan indeks
## disimpan di satu surface. Setiap vertex mengikuti satu sendi kaku
## seperti boneka kayu, tanpa sambungan lunak yang melar saat bergerak.

static var _paint: StandardMaterial3D
var joint := 0
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _bones := PackedInt32Array()


func _add(v: Vector3, n: Vector3, paint: Color) -> void:
	_vertices.append(v)
	_normals.append(n)
	_colors.append(paint)
	_bones.append(joint)
	_bones.append(0)
	_bones.append(0)
	_bones.append(0)


## Baris dari bawah ke atas [y, radius X, radius Z, geser Z, geser X].
## Dua angka terakhir opsional, untuk ujung tudung dan sepatu melengkung.
func profile(p: Vector3, rows: Array, paint: Color, sides: int = 10,
		rotation: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(rotation)
	var start := _vertices.size()
	for j in rows.size():
		var row: Array = rows[j]
		var prev: Array = rows[maxi(0, j - 1)]
		var next: Array = rows[mini(rows.size() - 1, j + 1)]
		var dx: float = next[1] - prev[1]
		var dy: float = next[0] - prev[0]
		var dz: float = next[2] - prev[2]
		var offset_z: float = row[3] if row.size() > 3 else 0.0
		var offset_x: float = row[4] if row.size() > 4 else 0.0
		var tint := paint.darkened(0.12 * (1.0 - float(j) / (rows.size() - 1)))
		for i in sides:
			var a := TAU * float(i) / sides
			var x := sin(a)
			var z := cos(a)
			var normal := Vector3(x * dy / maxf(row[1], 0.001),
				-dx * x * x / maxf(row[1], 0.001) - dz * z * z / maxf(row[2], 0.001),
				z * dy / maxf(row[2], 0.001)).normalized()
			_add(p + basis * Vector3(row[1] * x + offset_x, row[0], row[2] * z + offset_z),
				basis * normal, tint)
			if j == 0:
				continue
			var a0 := start + (j - 1) * sides + i
			var b0 := start + (j - 1) * sides + (i + 1) % sides
			_indices.append_array(PackedInt32Array([
				a0, a0 + sides, b0, b0, a0 + sides, b0 + sides]))
	for j in [0, rows.size() - 1]:
		var cap: Array = rows[j]
		var first: int = start + j * sides
		for i in range(1, sides - 1):
			if j == 0:
				_indices.append_array(PackedInt32Array([first, first + i, first + i + 1]))
			else:
				_indices.append_array(PackedInt32Array([first, first + i + 1, first + i]))


func bead(p: Vector3, radii: Vector3, paint: Color,
		rotation: Vector3 = Vector3.ZERO, sides: int = 7) -> void:
	var x := radii.x
	var y := radii.y
	var z := radii.z
	profile(p, [[-y, x * 0.26, z * 0.26], [-y * 0.56, x * 0.83, z * 0.83],
		[0, x, z], [y * 0.64, x * 0.76, z * 0.76], [y, x * 0.24, z * 0.24]],
		paint, sides, rotation)


func band(p: Vector3, radii: Vector3, paint: Color,
		rotation: Vector3 = Vector3.ZERO, sides: int = 10) -> void:
	profile(p, [[-radii.y, radii.x, radii.z], [radii.y, radii.x, radii.z]],
		paint, sides, rotation)


func rod(a: Vector3, b: Vector3, radius: float, paint: Color, tip: float = -1.0,
		sides: int = 6) -> void:
	var end := radius if tip < 0.0 else tip
	var rot := Quaternion(Vector3.UP, (b - a).normalized()).get_euler()
	profile(a, [[0, radius, radius], [a.distance_to(b), end, end]], paint, sides, rot)


## Tatahan cembung. Kontur berlawanan arah jarum jam dilihat dari +Z.
func inlay(p: Vector3, contour: Array, depth: float, paint: Color,
		rotation: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(rotation)
	var start := _vertices.size()
	var size := contour.size()
	for side in [1, -1]:
		for point in contour:
			_add(p + basis * Vector3(point.x, point.y, side * depth * 0.5),
				basis.z * side, paint)
	for i in range(1, size - 1):
		_indices.append_array(PackedInt32Array([start, start + i + 1, start + i,
			start + size, start + size + i, start + size + i + 1]))
	for i in size:
		var a := start + i
		var b := start + (i + 1) % size
		var n := (_vertices[b] - _vertices[a]).cross(basis.z).normalized()
		var side := _vertices.size()
		for k in [a, b, a + size, b + size]:
			_add(_vertices[k], n, paint.darkened(0.18))
		_indices.append_array(PackedInt32Array([
			side, side + 1, side + 2, side + 2, side + 1, side + 3]))


func build_mesh(skinned: bool) -> ArrayMesh:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.83
		_paint.metallic_specular = 0.24
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	if skinned:
		var weights := PackedFloat32Array()
		weights.resize(_bones.size())
		for i in range(0, weights.size(), 4):
			weights[i] = 1.0
		arrays[Mesh.ARRAY_BONES] = _bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _paint)
	return mesh


func mount(parent: Node3D, skin: Skin = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = build_mesh(skin != null)
	if skin != null:
		instance.skin = skin
		instance.skeleton = NodePath("..")
		instance.custom_aabb = AABB(Vector3(-1, -0.25, -1), Vector3(2, 2.9, 2))
	parent.add_child(instance)
	return instance
