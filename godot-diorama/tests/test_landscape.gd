extends SceneTree
## Verifikasi hubungan antara model, footprint v0.6.1 dan kerja pemain.
## Dapat dijalankan dengan --headless. Pemeriksaan warna memakai capture_views.

const Builder = preload("res://scripts/world_builder.gd")
const Flora = preload("res://scripts/flora.gd")
const Geo = preload("res://scripts/geo.gd")
const Daylight = preload("res://scripts/daylight.gd")

var _passes := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		_passes += 1
		print("PASS ", label)
	else:
		_failures += 1
		print("FAIL ", label)


func _run() -> void:
	var builder := Builder.new()
	root.add_child(builder)
	builder.build()
	_placement(builder)
	_trees(builder)
	_terrain(builder)
	_palette(builder)
	builder.free()
	print("LANDSCAPE %d PASS %d FAIL" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _placement(b: Builder) -> void:
	# Beri toleransi untuk pembulatan float antarplatform.
	var expected := {
		"pohon0": Vector2(-11.97384, -26.11471),
		"pohon109": Vector2(37.74198, 10.22816),
		"batu0": Vector2(23.94703, -36.47314),
		"batu54": Vector2(-24.03872, 17.14304),
	}
	for entry in b.occupied:
		if entry.name in expected and entry.pos.distance_to(expected[entry.name]) < 0.001:
			expected.erase(entry.name)
	_check(expected.is_empty() and b.occupied.size() == 204, "urutan RNG pohon dan batu lama")


func _trees(b: Builder) -> void:
	var total := 0
	var valid := true
	var parent := Node3D.new()
	root.add_child(parent)
	parent.rotation.y = -0.7
	for set_of_trees in b._tree_multimeshes:
		var mm: MultiMesh = set_of_trees.mm
		total += mm.instance_count
		valid = valid and mm.mesh.get_surface_count() == 1 and mm.mesh.surface_get_material(0) is ShaderMaterial
		for i in mm.instance_count:
			var p: Vector3 = set_of_trees.spots[i]
			var at := Vector2(p.x, p.z)
			var pivot := Node3D.new()
			parent.add_child(pivot)
			var original := mm.get_instance_transform(i)
			b.hide_tree_at(at)
			b.hide_tree_at(at)
			Flora.attach_falling_tree(pivot, b, at, "pohon", null)
			var proxy := pivot.get_child(0) as MeshInstance3D
			valid = valid and b._hidden_trees.size() == 1 and proxy.mesh == mm.mesh
			valid = valid and proxy.global_basis.is_equal_approx(original.basis)
			b.restore_tree_at(at)
			valid = valid and mm.get_instance_transform(i).is_equal_approx(original)
			pivot.free()
	parent.free()
	_check(total == b._tree_spots.size() and total > 0 and b._tree_multimeshes.size() == 2,
		"dua MultiMesh pohon utuh")
	_check(valid and b._hidden_trees.is_empty(), "proksi mengikuti pohon, batal memulihkan transform")


func _terrain(b: Builder) -> void:
	var old_paths := b.path_points.duplicate()
	var old_count := b._ground_meshes.size()
	var old_mesh := b._terrain_mi
	var old_plaza := b._ground_meshes[0] as MeshInstance3D
	var old_y := old_plaza.mesh.get_aabb().end.y
	b.world_data.mutate_area(Geo.VILLAGE_A, 6.0, 1.2)
	b.refresh_terrain()
	var new_plaza := b._ground_meshes[0] as MeshInstance3D
	_check(old_mesh.is_queued_for_deletion() and old_plaza.is_queued_for_deletion()
		and new_plaza.mesh.get_aabb().end.y > old_y + 0.8,
		"tinggi plaza mengikuti perubahan medan")
	_check(old_paths == b.path_points and old_count == b._ground_meshes.size(),
		"jalan tidak berlipat setelah mutasi medan")
	var arrays := b._terrain_mi.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var valid := true
	for i in range(0, indices.size(), 3):
		var p := vertices[indices[i]]
		var q := vertices[indices[i + 1]]
		var r := vertices[indices[i + 2]]
		valid = valid and (q - p).cross(r - p).y < 0.0
	_check(valid and not indices.is_empty(), "medan berindeks dengan sisi atas solid")


func _palette(b: Builder) -> void:
	# Rumput daratan didominasi hijau, preset pagi hangat kehijauan,
	# dan daun flora tetap hijau. Posisi dan RNG tidak berubah,
	# itu dijaga _placement di atas.
	var arrays := b._terrain_mi.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var sum := Vector3.ZERO
	var count := 0
	for i in vertices.size():
		if vertices[i].y > 1.6:
			sum += Vector3(colors[i].r, colors[i].g, colors[i].b)
			count += 1
	var avg := sum / float(maxi(count,1))
	var pagi: Dictionary = Daylight.PRESETS["pagi"]
	var ambient: Color = pagi["ambient"]
	var fog: Color = pagi["fog"]
	var sun: Color = pagi["sun_color"]
	_check(count > 0 and avg.y > avg.x and avg.y > avg.z
		and ambient.g > ambient.r and ambient.g > ambient.b
		and fog.g > fog.r and sun.r > sun.g and sun.g > sun.b,
		"Palet pagi lebih hijau hangat")
	var leaf_ok := false
	for pine in [true,false]:
		var tree_arrays := Flora.tree(pine).surface_get_arrays(0)
		var tree_colors: PackedColorArray = tree_arrays[Mesh.ARRAY_COLOR]
		for c in tree_colors:
			if c.g > c.r + 0.12 and c.g > c.b + 0.12:
				leaf_ok = true
	_check(leaf_ok, "Daun flora hijau hangat")
