extends SceneTree
## Kontrak antara gambar struktur buatan pemain, collider, dan simulasi.
const View = preload("res://scripts/dynamic_view.gd")
const Fx = preload("res://scripts/fx_layer.gd")
const Daylight = preload("res://scripts/daylight.gd")
const HandProps = preload("res://scripts/hand_props.gd")
var errors := 0
var passes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		errors += 1
		print("FAIL ", label)


func _run() -> void:
	for kind in ["pagar","peti","pohon-tanam","rumah-pemain","alat","gudang",
			"menara","tembok","mesin","tambang"]:
		var model := View.build_node(kind, 100.0)
		root.add_child(model)
		var shapes := model.find_children("*", "CollisionShape3D", true, false)
		var geometry := model.find_children("*", "MeshInstance3D", true, false)
		var spec := View.collider_spec(kind)
		_check(shapes.size() == 1 and shapes[0].shape.size == spec[1]
			and shapes[0].global_position == spec[0] and shapes[0].get_parent().collision_layer == 2,
			"collider %s" % kind)
		var valid := geometry.size() > 0 and geometry.size() <= 3
		for part in geometry:
			var mesh: Mesh = part.mesh
			valid = valid and mesh.get_surface_count() == 1 and mesh.get_aabb().has_volume()
		_check(valid, "satu sampai tiga mesh solid %s" % kind)
		if kind == "mesin":
			View.drive(model, 1.99, 1.0)
			_check(not model.get_node("Bara").visible and model.get_node("Roda").rotation.z == 0,
				"bara dan poros mati saat stok kurang")
			View.drive(model, 2, 1.0)
			_check(model.get_node("Bara").visible and model.get_node("Roda").rotation.z > 0,
				"batas stok mesin")
		model.free()
	_test_light()
	_test_fx()
	await process_frame
	print("MODELS %d PASS %d FAIL" % [passes, errors])
	quit(1 if errors else 0)


func _test_light() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var lamp := Daylight.new()
	lamp.setup(stage)
	var warm := Daylight.PRESETS.senja
	var cool := Daylight.PRESETS.malam
	var middle := Daylight.blend(warm,cool,0.5)
	lamp.apply(middle,{},0.0,1.0)
	var far_density := lamp.env.fog_density
	var distance := lamp.sun.directional_shadow_max_distance
	lamp.apply(middle,{},1.0,1.0)
	_check(lamp.sun.shadow_enabled and lamp.sun.directional_shadow_max_distance < distance
		and lamp.env.fog_density > far_density, "detail bayangan dan kabut sesuai jarak")
	_check(middle.window > warm.window and middle.window < cool.window
		and middle.rune > warm.rune and middle.rune < cool.rune, "peralihan lampu saat senja")
	stage.free()


func _test_fx() -> void:
	var fx := Fx.new()
	root.add_child(fx)
	fx.impact(Vector2.ZERO,true)
	fx.spawn_rain(Vector2.ZERO)
	fx.spawn_ring(Vector2.ZERO,Color.WHITE)
	fx.spawn_lightning(Vector2.ONE)
	fx._process(0.17)
	var chips: MultiMesh = fx._effects[0].node.multimesh
	_check(chips.instance_count == 8 and Fx.shard_transform(2, 0.3).origin.y > 0.0
		and Fx.shard_transform(2, 0.9).origin.y < 0.0,
		"serpihan instanced terpental")
	fx._process(3.0)
	_check(fx._effects.is_empty(), "efek satu kali dibersihkan")
	fx.free()
	_test_transfer_kinds()


func _mesh_colors(mesh: Mesh) -> Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]


func _has_color(colors: Array, target: Color, tol: float) -> bool:
	for c in colors:
		if Vector3(c.r, c.g, c.b).distance_to(
				Vector3(target.r, target.g, target.b)) < tol:
			return true
	return false


## Pangan bungkusan segitiga, kayu bilah lebar rendah, mesh
## dipakai ulang, mangkuk terbang sewarna mangkuk tangan.
func _test_transfer_kinds() -> void:
	var fx := Fx.new()
	root.add_child(fx)
	fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), false, "pangan")
	var food_node = fx._effects[-1]["node"] as Node3D
	var food_mesh: Mesh = (food_node.get_child(0) as MeshInstance3D).mesh
	fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), false, "pangan")
	var food_node2 = fx._effects[-1]["node"] as Node3D
	fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), false, "kayu")
	var wood_node = fx._effects[-1]["node"] as Node3D
	var wood_mesh: Mesh = (wood_node.get_child(0) as MeshInstance3D).mesh
	fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0))
	var ball_node = fx._effects[-1]["node"] as Node3D
	var food_box := food_mesh.get_aabb()
	var wood_box := wood_mesh.get_aabb()
	_check(food_node.get_child_count() == 1
		and fx._effects[0]["item"] == "pangan"
		and food_box.size.y > wood_box.size.y * 1.4
		and wood_box.size.x > food_box.size.x,
		"bungkusan segitiga pangan beda siluet bilah kayu")
	_check((food_node2.get_child(0) as MeshInstance3D).mesh == food_mesh
		and wood_mesh != food_mesh
		and ball_node.get_child_count() == 1,
		"mesh pangan dan kayu dibuat sekali dipakai ulang")
	fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), true)
	var bowl_node = fx._effects[-1]["node"] as Node3D
	var bowl_colors := _mesh_colors(
		(bowl_node.get_child(0) as MeshInstance3D).mesh)
	var holder := Node3D.new()
	root.add_child(holder)
	var hand_bowl := HandProps.bowl(holder)
	var hand_colors := _mesh_colors(
		(hand_bowl as MeshInstance3D).mesh)
	_check(bowl_node.get_child_count() == 2
		and _has_color(bowl_colors, HandProps.BOWL_OUTER, 0.05)
		and _has_color(bowl_colors, HandProps.BOWL_RIM, 0.05)
		and _has_color(hand_colors, HandProps.BOWL_OUTER, 0.2)
		and _has_color(hand_colors, HandProps.BOWL_RIM, 0.2),
		"mangkuk terbang sewarna mangkuk di tangan")
	holder.free()
	fx._process(3.0)
	_check(fx._effects.is_empty(), "transfer jenis barang dibersihkan")
	# Ujung lintasan mengikuti node penerima yang bergerak,
	# dan efek berakhir bila node itu hilang.
	var target := Node3D.new()
	target.position = Vector3(2, 0, 0)
	root.add_child(target)
	fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), false, "pangan",
		target)
	target.position = Vector3(6, 0, 0)
	fx._process(0.45)
	var moving = fx._effects[-1]["node"] as Node3D
	_check(moving.position.x > 2.5,
		"ujung transfer mengikuti penerima bergerak")
	target.free()
	fx._process(0.1)
	_check(fx._effects.is_empty(),
		"penerima hilang efek transfer berakhir")
	fx.free()
