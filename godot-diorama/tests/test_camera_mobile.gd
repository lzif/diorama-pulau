extends SceneTree
## Plaza Desa B dengan collider asli dan proyeksi garis pantai ke layar HP.

const Ui = preload("res://tests/ui_tools.gd")
var failures := 0
var passes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func _run() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await process_frame
	var rig = game._camera_rig
	rig.set_process(false)
	game._player.set_physics_process(false)
	rig.set_preset("karakter")
	for point in [Vector2(21, 13.25), Vector2(28.42, 13.7)]:
		var angle := PI if point.x == 21 else 1.22
		var y: float = game._world_data.height_at(point.x, point.y)
		game._player.global_position = Vector3(point.x, y + 0.1, point.y)
		rig.yaw = angle
		rig.pitch_extra = 0.0
		rig.zoom_t = 1.0
		rig._smooth_target = game._player.global_position + Vector3.UP * 1.35
		var prior: float = rig._clearance_pitch
		var smooth := true
		for frame in 30:
			rig._process(1.0 / 60.0)
			if absf(rig._clearance_pitch - prior) > 0.0501:
				smooth = false
			prior = rig._clearance_pitch
		_check(smooth and prior > 0.1, "naik bertahap tanpa loncatan di %s" % point)
		rig._process(1.0)
		var view: Camera3D = rig._camera
		var target: Vector3 = game._player.global_position + Vector3.UP * 1.35
		var query := PhysicsRayQueryParameters3D.create(target, view.global_position, 2)
		_check(view.global_position.distance_to(target) > 5.0 and
			view.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),
			"pemain dan jalan terlihat tanpa menembus penghalang di %s" % point)
		_check(is_equal_approx(rig.yaw, angle) and rig.pitch_extra == 0.0,
			"orbit pilihan pemain tetap")
		rig.yaw = angle - PI
		rig._process(1.0 / 60)
		_check(-view.rotation.x > 0.55, "turun bertahap setelah berbalik")
		for i in 60:
			rig._process(1.0 / 60)
		_check(is_equal_approx(-view.rotation.x, 0.5), "kembali ke sudut biasa")
	rig.set_preset("dewa")
	for size in [Vector2i(390, 844), Vector2i(360, 800), Vector2i(360, 900)]:
		root.size = size
		await process_frame
		var bounds := root.get_visible_rect().grow(-12)
		var fits := true
		for step in 16:
			rig.yaw = TAU * step / 16
			rig._process(1.0)
			for i in 96:
				var point := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 96) * 56.0
				if not bounds.has_point(rig._camera.unproject_position(point)):
					fits = false
		_check(fits, "pantai utuh sepanjang orbit Dewa %s" % size)
	await Ui.release_scene(game)
	print("CAMERA MOBILE: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
