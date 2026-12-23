extends SceneTree
## Orbit di sisi sumur Desa B, tanpa menggerakkan pemain.
const Builder = preload("res://scripts/world_builder.gd")
const Rig = preload("res://scripts/camera_rig.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool) -> void:
	if ok:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _run() -> void:
	var builder := Builder.new()
	root.add_child(builder)
	builder.build()
	var body := Node3D.new()
	builder.add_child(body)
	body.position = Vector3(20.77888, 2.97478, 12.78094)
	var rig := Rig.new()
	rig.target_node = body
	rig.world_data = builder.world_data
	builder.add_child(rig)
	rig.set_process(false)
	rig.set_preset("karakter")
	await physics_frame
	await process_frame

	var focus := body.position + Vector3.UP * 1.35
	var space := builder.get_world_3d().direct_space_state
	for angle in [Vector2(2.11564, 0.1784), Vector2(3.57996, 0.0776),
			Vector2(2.11564, 0.1784), Vector2(0.0, 0.0)]:
		rig.yaw = angle.x
		rig.pitch_extra = angle.y
		rig._process(1.0)
		var pos := rig._camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(focus, pos, 2)
		var label := "yaw %.4f " % angle.x
		_check(label + "jarak cukup untuk melihat badan", pos.distance_to(focus) >= 5.0)
		_check(label + "jalur bebas dan kamera di atas tanah",
			space.intersect_ray(ray).is_empty()
			and pos.y >= builder.world_data.height_at(pos.x, pos.z) + 1.15)
		_check(label + "tetap membidik pemain dan mempertahankan input",
			(-rig._camera.global_basis.z).is_equal_approx(pos.direction_to(focus))
			and rig.yaw == angle.x and rig.pitch_extra == angle.y)
	var expected := focus + Vector3(0, sin(0.5), cos(0.5)) * 9.5
	_check("orbit bebas langsung kembali ke sudut asli", rig._camera.position.is_equal_approx(expected))
	# Saat zoom, titik bidik bisa berada di bawah bukit tengah pulau.
	body.position = Vector3(-12.95, 3.41239, -4.065)
	rig.yaw = 1.22
	rig._zoom_goal = 0.56352
	rig._process(1.0)
	_check("cubit di Desa A tetap memberi pandangan luas", rig._smooth_dist > 45.0)
	rig.set_preset("dewa")
	for i in 16:
		rig.yaw = TAU * i / 16.0
		rig._process(1.0)
		_check("orbit Dewa %d tetap memuat pulau" % i, rig._smooth_dist >= 129.9)
	builder.free()
	print("CAMERA %d PASS %d FAIL" % [_passed, _failed])
	quit(1 if _failed else 0)
