extends SceneTree
## Kontrak antara gambar struktur buatan pemain, collider, dan simulasi.
const View = preload("res://scripts/dynamic_view.gd")
const Fx = preload("res://scripts/fx_layer.gd")
const Daylight = preload("res://scripts/daylight.gd")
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
