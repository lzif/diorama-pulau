extends RefCounted
## Gabung mesh statis code-drawn jadi sedikit ArrayMesh vertex-color.
## Dunia lama 1138 MeshInstance3D dan 4123 draw call per frame.
## Yang tidak digabung: material emissive atau transparan (lampu,
## rune, jendela, laut), node ber-meta no_batch (terrain, kristal,
## roda gigi), dan MultiMesh. Bangunan fadeable digabung per root
## supaya fade kamera dan sembunyi bangunan hancur tetap jalan.

static var _batch_mat: StandardMaterial3D


static func _material() -> StandardMaterial3D:
	if _batch_mat == null:
		_batch_mat = StandardMaterial3D.new()
		_batch_mat.vertex_color_use_as_albedo = true
		_batch_mat.vertex_color_is_srgb = true
		_batch_mat.roughness = 0.82
		_batch_mat.metallic = 0.0
		_batch_mat.metallic_specular = 0.18
	return _batch_mat


static func _mesh_material(mi: MeshInstance3D) -> Material:
	if mi.material_override != null:
		return mi.material_override
	if mi.mesh != null and mi.mesh.get_surface_count() > 0:
		return mi.mesh.surface_get_material(0)
	return null


static func _batchable(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.mesh.get_surface_count() != 1:
		return false
	if mi.has_meta("no_batch"):
		return false
	var mat = _mesh_material(mi)
	if mat is ShaderMaterial:
		return false
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		if sm.emission_enabled:
			return false
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
		if sm.albedo_texture != null:
			return false
		if sm.cull_mode == BaseMaterial3D.CULL_DISABLED:
			return false
	return true


## Kumpulkan mesh di bawah root, berhenti di node no_batch.
static func _collect(node: Node, out: Array) -> void:
	if node is Node3D and (node as Node3D).has_meta("no_batch") \
			and node != out_root:
		return
	if node is MeshInstance3D and _batchable(node):
		out.append(node)
	for child in node.get_children():
		_collect(child, out)


static var out_root: Node


## Transform dunia dari rantai parent, jalan juga di luar tree
## saat badan chibi baru dibuat dan belum ditambah ke scene.
static func _world_transform(node: Node3D) -> Transform3D:
	var xf := node.transform
	var p := node.get_parent()
	while p is Node3D:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


## Gabung daftar mesh jadi satu MeshInstance3D di bawah parent.
## Warna material dibakar ke vertex color. Return null kalau kosong.
static func _merge(parent: Node3D, meshes: Array,
		cast_shadow: bool) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var parent_inv := _world_transform(parent).affine_inverse()
	for mi in meshes:
		var inst := mi as MeshInstance3D
		var arrays := inst.mesh.surface_get_arrays(0)
		var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var src_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var src_colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] \
			if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] \
			if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var mat = _mesh_material(inst)
		var base := Color.WHITE
		if mat is StandardMaterial3D:
			base = (mat as StandardMaterial3D).albedo_color
		var xf := parent_inv * _world_transform(inst)
		var normal_basis := xf.basis.inverse().transposed()
		# Pertahankan indeks, terutama potongan kayu berbidang empat.
		var start := verts.size()
		for vi in src_verts.size():
			verts.append(xf * src_verts[vi])
			normals.append((normal_basis * src_normals[vi]).normalized()
				if vi < src_normals.size() else Vector3.UP)
			colors.append(src_colors[vi] * base if vi < src_colors.size() else base)
		if index.is_empty():
			for vi in src_verts.size():
				indices.append(start + vi)
		else:
			for vi in index:
				indices.append(start + vi)
	if verts.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material())
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
		if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


## Gabung per kelompok cast_shadow, bebaskan mesh lama.
## Return daftar MeshInstance3D hasil gabungan.
static func _merge_group(parent: Node3D, meshes: Array) -> Array:
	var shadowed: Array = []
	var unshadowed: Array = []
	for mi in meshes:
		if (mi as MeshInstance3D).cast_shadow \
				== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			unshadowed.append(mi)
		else:
			shadowed.append(mi)
	var out: Array = []
	for pair in [[shadowed, true], [unshadowed, false]]:
		if not (pair[0] as Array).is_empty():
			var merged := _merge(parent, pair[0], pair[1])
			if merged != null:
				out.append(merged)
	for mi in meshes:
		# Bebas langsung, bukan queue_free, supaya daftar node
		# fadeable tidak menyimpan referensi objek mati.
		(mi as MeshInstance3D).free()
	return out


## Titik masuk: batch seluruh dunia statis di bawah builder.
## roofs adalah daftar fadeable {root, nodes, ...} dari builder,
## nodes diperbarui ke hasil gabungan plus sisa emissive.
static func batch_world(builder: Node3D, roofs: Array) -> void:
	var fade_roots: Array = []
	for entry in roofs:
		fade_roots.append(entry["root"])
	# Bangunan fadeable: gabung di dalam root-nya sendiri.
	for entry in roofs:
		var root := entry["root"] as Node3D
		out_root = root
		var meshes: Array = []
		_collect(root, meshes)
		# Timber sudah menghasilkan satu mesh berindeks per rumah.
		if meshes.size() > 1:
			_merge_group(root, meshes)
		var nodes: Array = []
		_collect_all(root, nodes)
		entry["nodes"] = nodes
	# Sisanya: gabung per sel grid 4x4 supaya culling dan
	# assignment omni light tetap waras.
	var rest: Array = []
	out_root = builder
	_collect_rest(builder, fade_roots, rest)
	var quadrants := {}
	for mi in rest:
		var p := (mi as MeshInstance3D).global_position
		var key := "%d,%d" % [clampi(int((p.x + 60.0) / 30.0), 0, 3),
			clampi(int((p.z + 60.0) / 30.0), 0, 3)]
		if not quadrants.has(key):
			quadrants[key] = []
		quadrants[key].append(mi)
	for key in quadrants:
		_merge_group(builder, quadrants[key])


## Gabung mesh anak langsung sebuah pivot animasi, misalnya kaki,
## tangan, badan, kepala chibi. Pivot tetap bisa berayun.
static func batch_direct(parent: Node3D) -> void:
	var meshes: Array = []
	for child in parent.get_children():
		if child is MeshInstance3D and _batchable(child):
			meshes.append(child)
	if meshes.size() > 1:
		_merge_group(parent, meshes)


static func _collect_all(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_all(child, out)


static func _collect_rest(node: Node, skip_roots: Array, out: Array) -> void:
	if node in skip_roots:
		return
	if node is Node3D and (node as Node3D).has_meta("no_batch"):
		return
	if node is MeshInstance3D and _batchable(node):
		out.append(node)
	for child in node.get_children():
		_collect_rest(child, skip_roots, out)
