extends SceneTree
## Uji logika joystick floating, empat arah gerak termasuk mundur,
## dan validasi footprint layout desa. Jalankan:
## godot --headless --path . --script res://tests/test_input.gd

const HudScript = preload("res://scripts/hud.gd")
const PlayerScript = preload("res://scripts/player.gd")
const WorldBuilder = preload("res://scripts/world_builder.gd")

var _failures := 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("PASS: ", label, " ", detail)
	else:
		_failures += 1
		print("FAIL: ", label, " ", detail)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_test_joystick_vectors()
	_test_movement_directions()
	await _test_floating_origin()
	_test_layout()
	if _failures == 0:
		print("ALL TESTS PASS")
	else:
		print("TESTS FAILED: ", _failures)
	quit(1 if _failures > 0 else 0)


func _test_joystick_vectors() -> void:
	var origin := Vector2(200, 500)
	var up := HudScript.joystick_vector_from(origin, origin + Vector2(0, -62))
	var down := HudScript.joystick_vector_from(origin, origin + Vector2(0, 62))
	var left := HudScript.joystick_vector_from(origin, origin + Vector2(-62, 0))
	var right := HudScript.joystick_vector_from(origin, origin + Vector2(62, 0))
	_check("analog atas", up.is_equal_approx(Vector2(0, -1)), str(up))
	_check("analog bawah mundur", down.is_equal_approx(Vector2(0, 1)), str(down))
	_check("analog kiri", left.is_equal_approx(Vector2(-1, 0)), str(left))
	_check("analog kanan", right.is_equal_approx(Vector2(1, 0)), str(right))
	var far_down := HudScript.joystick_vector_from(origin, origin + Vector2(0, 400))
	_check("analog bawah jauh ter-clamp", far_down.is_equal_approx(Vector2(0, 1)),
		str(far_down))
	var dead := HudScript.joystick_vector_from(origin, origin + Vector2(3, 3))
	_check("deadzone", dead == Vector2.ZERO, str(dead))


func _test_movement_directions() -> void:
	# Yaw 0: kamera di selatan target, maju = -Z, mundur = +Z.
	var fwd := PlayerScript.input_to_wish(Vector2(0, -1), 0.0)
	var back := PlayerScript.input_to_wish(Vector2(0, 1), 0.0)
	var left := PlayerScript.input_to_wish(Vector2(-1, 0), 0.0)
	var right := PlayerScript.input_to_wish(Vector2(1, 0), 0.0)
	_check("gerak maju", fwd.is_equal_approx(Vector3(0, 0, -1)), str(fwd))
	_check("gerak mundur", back.is_equal_approx(Vector3(0, 0, 1)), str(back))
	_check("gerak kiri", left.is_equal_approx(Vector3(-1, 0, 0)), str(left))
	_check("gerak kanan", right.is_equal_approx(Vector3(1, 0, 0)), str(right))
	# Yaw lain: mundur selalu berlawanan persis dengan maju.
	for yaw in [0.75, 2.65, -1.4, 3.1]:
		var f := PlayerScript.input_to_wish(Vector2(0, -1), yaw)
		var b := PlayerScript.input_to_wish(Vector2(0, 1), yaw)
		_check("mundur berlawanan maju yaw " + str(yaw),
			(f + b).length() < 0.001 and b.length() > 0.99, str(b))


func _test_floating_origin() -> void:
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	var tap := Vector2(240, 520)
	_check("tap pertama diambil joystick", hud.begin_joystick(0, tap))
	_check("basis pindah ke tap pertama", hud._joy_origin == tap,
		str(hud._joy_origin))
	_check("basis visual di tap pertama",
		(hud._joy_base.position + Vector2(75, 75)).is_equal_approx(tap),
		str(hud._joy_base.position))
	hud.drag_joystick(0, tap + Vector2(0, 62))
	_check("seret ke bawah dari tap = mundur",
		hud.joystick_vector.is_equal_approx(Vector2(0, 1)),
		str(hud.joystick_vector))
	# Sentuhan kedua tidak boleh merebut joystick aktif.
	_check("sentuhan kedua tidak merebut", not hud.begin_joystick(1, Vector2(900, 300)))
	_check("seret sentuhan lain diabaikan",
		not hud.drag_joystick(1, Vector2(900, 500)))
	_check("vektor tetap mundur setelah sentuhan kedua",
		hud.joystick_vector.is_equal_approx(Vector2(0, 1)),
		str(hud.joystick_vector))
	hud.end_joystick(0)
	_check("lepas jari vektor nol", hud.joystick_vector == Vector2.ZERO)
	_check("lepas jari basis kembali istirahat",
		hud._joy_origin == hud._joy_rest, str(hud._joy_origin))
	# Zona joystick hanya kiri bawah, tombol kanan bawah tidak kena.
	var size := Vector2(1280, 720)
	_check("zona kiri bawah", HudScript.is_joystick_zone(Vector2(200, 600), size))
	_check("zona tombol bukan joystick",
		not HudScript.is_joystick_zone(Vector2(1100, 660), size))
	_check("zona orbit kanan bukan joystick",
		not HudScript.is_joystick_zone(Vector2(1000, 300), size))
	hud.queue_free()


func _test_layout() -> void:
	var builder = WorldBuilder.new()
	root.add_child(builder)
	builder.build()
	var overlaps := 0
	for i in builder.occupied.size():
		for j in range(i + 1, builder.occupied.size()):
			var a: Dictionary = builder.occupied[i]
			var b: Dictionary = builder.occupied[j]
			var d: float = (a["pos"] as Vector2).distance_to(b["pos"])
			if d < float(a["radius"]) + float(b["radius"]):
				overlaps += 1
				print("  overlap: ", a["name"], " <-> ", b["name"],
					" jarak ", snappedf(d, 0.1))
	_check("layout footprint tanpa overlap", overlaps == 0,
		str(builder.occupied.size()) + " footprint, " + str(overlaps) + " overlap")
	builder.queue_free()
