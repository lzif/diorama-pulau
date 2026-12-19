extends SceneTree
## Ketuk dunia lewat Viewport agar jalur HUD, kamera, dan pemilihan
## sasaran diuji bersama. Pakai direktori data kosong.

const Ui = preload("res://tests/ui_tools.gd")
const Building = preload("res://scripts/sim/building_record.gd")

var _game
var _hud
var _sim
var _cam: Camera3D
var _passed := 0
var _failed := 0


func _check(label: String, ok: bool) -> void:
	if ok:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_game = load("res://main.tscn").instantiate()
	root.add_child(_game)
	await process_frame
	await process_frame
	_hud = _game._hud
	_sim = _game._sim
	_cam = _game._camera_rig._camera
	_sim.onboarding_stage = 99
	_game._update_onboarding(_sim.player())
	# Isolasi geometri untuk uji bangunan dan makhluk.
	for npc in _game._npc_nodes.values():
		npc.hide()
	var chest = Building.new()
	chest.kind = "peti"
	chest.building_id = _sim.next_building_id
	_sim.next_building_id += 1
	chest.pos = Vector2(-36, -36)
	_sim.world.buildings.append(chest)
	_game._sync_dynamic_structures()
	await physics_frame
	await process_frame
	_test_objects()
	_test_gestures()
	_test_left_zone()
	await _test_people()
	await _test_pump()
	await Ui.release_scene(_game)
	print("WORLD PICK   %d PASS   %d FAIL" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _point(pos: Vector2, h := 0.0) -> Vector3:
	return Vector3(pos.x, _game._world_data.height_at(pos.x, pos.y) + h, pos.y)


func _frame(subject: Vector3, offset := Vector3(0.0, 14.0, 1.0)) -> Vector2:
	_cam.global_position = subject + offset
	_cam.look_at(subject)
	return _cam.unproject_position(subject)


func _tap(pos: Vector2) -> void:
	Ui.touch(root, pos, true)
	Ui.touch(root, pos, false)


func _test_objects() -> void:
	_hud.set_context_kind("lahan", "Lahan")
	_tap(_frame(_game._creature.global_position + Vector3.UP * 4.0))
	_check("ketuk tempurung membuka lembar makhluk",
		_game._lock_kind == "makhluk" and (_hud._sheet.visible or _hud._modes.interact.visible))
	_hud._close_sheet()
	_sim.creature_alive = false
	var kinds = {"sumur": "sumur", "kuil": "kuil", "bengkel": "bengkel",
		"rumah": "rumah", "ladang": "kerja", "pasar": "pasar",
		"pohon": "struktur", "peti": "struktur"}
	for kind in kinds:
		var b = _sim.world.find_kind(kind, "B" if kind == "sumur" else "")
		_hud.set_context_kind("lahan", "Lahan")
		_tap(_frame(_point(b.pos)))
		if not _hud._sheet.visible and _hud._modes.interact.visible and kinds[kind] != "struktur":
			Ui.tap(_hud._modes._buttons[-1])
		_check("ketuk %s membuka ID dan jenis yang benar" % kind,
			(_hud._sheet.visible or _hud._modes.interact.visible) and _game._lock_kind == kinds[kind]
			and _game._lock_building_id == b.building_id
			and _game._lock_person_id == -1
			and _game._last_previews.hancurkan.building_id == b.building_id)
		if kind == "sumur":
			var pump := Ui.cell(_hud, "pompa")
			_check("sumur jauh tidak beralih ke sumur dekat",
				pump != null and pump.disabled and Ui.text(pump).contains("jauh")
				and _game._last_previews.pompa.building_id == b.building_id)
		_hud._close_sheet()


func _test_gestures() -> void:
	var point := _frame(_point(_sim.world.find_kind("rumah").pos))
	Ui.touch(root, point, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = point + Vector2(90, 0)
	root.push_input(drag, true)
	Ui.touch(root, point, false)
	_check("seret kembali ke titik awal tetap orbit", not _hud._sheet.visible)
	Ui.touch(root, point, true)
	Ui.touch(root, point + Vector2(40, 0), true, 6)
	Ui.touch(root, point, false)
	Ui.touch(root, point + Vector2(40, 0), false, 6)
	_check("dua jari tidak membuka lembar dan kamera bersih",
		not _hud._sheet.visible and _game._camera_rig._touches.is_empty())
	Ui.touch(root, point, true)
	Ui.touch(root, point, false, 4, true)
	_check("sentuhan putus tidak memilih rumah", not _hud._sheet.visible)
	Ui.touch(root, point, true)
	var analog := Vector2(400, 470)
	Ui.touch(root, analog, true, 6)
	Ui.touch(root, analog, false, 6)
	Ui.touch(root, point, false)
	_check("cubit cepat yang berakhir di analog tidak memilih rumah", not _hud._sheet.visible)
	Ui.touch(root, point, true)
	_game.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	Ui.touch(root, point, false)
	_check("masuk latar membatalkan ketukan dunia", not _hud._sheet.visible)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event, true)
	_check("klik mouse membuka lembar dan melepas orbit",
		_hud._sheet.visible and not _game._camera_rig._dragging)
	_hud._close_sheet()


func _test_left_zone() -> void:
	var well = _sim.world.find_kind("sumur", "A")
	var point := _point(well.pos, 1.0)
	_frame(point + Vector3(3.8, 0, 0))
	var pos := _cam.unproject_position(point)
	Ui.touch(root, pos, true)
	_check("analog kiri langsung aktif di atas sumur", _hud.joystick_active())
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = pos + Vector2(80, 0)
	root.push_input(drag, true)
	Ui.touch(root, pos, false)
	_check("seret analog kembali tidak memilih sumur", not _hud._sheet.visible)
	Ui.touch(root, pos, true)
	Ui.touch(root, pos + Vector2(300, 0), true, 6)
	Ui.touch(root, pos + Vector2(300, 0), false, 6)
	Ui.touch(root, pos, false)
	_check("cubit memakai analog tidak membuka lembar", not _hud._sheet.visible)
	_tap(pos)
	_check("ketuk singkat di kiri membuka sumur yang terlihat",
		_hud._sheet.visible and _game._lock_building_id == well.building_id
		and not _hud.joystick_active())
	_hud._close_sheet()


func _test_people() -> void:
	var npc = _sim.persons[1]
	var other = _sim.persons[2]
	var node = _game._npc_nodes[npc.person_id]
	var second = _game._npc_nodes[other.person_id]
	node.show()
	var home = _sim.world.find_kind("rumah")
	node.global_position = _point(home.pos + Vector2(0, -4))
	_tap(_frame(node.global_position + Vector3.UP * 1.1, Vector3(0, 0.8, 12)))
	_check("rumah menutupi warga di belakangnya",
		_hud._sheet.visible and _game._lock_building_id == home.building_id)
	_hud._close_sheet()

	second.show()
	var me = _sim.player()
	me.pos = Vector2(-21.0, -3.0)
	_game._player.global_position = _point(me.pos, 0.3)
	npc.pos = Vector2(-19.4, -5.2)
	other.pos = Vector2(-22.6, -5.2)
	node.global_position = _point(npc.pos)
	second.global_position = _point(other.pos)
	var pos := _frame(node.global_position + Vector3.UP * 1.1, Vector3(0, 7, 3))
	Ui.touch(root, pos, true)
	node.global_position = second.global_position
	second.global_position = _point(npc.pos)
	Ui.touch(root, pos, false)
	_check("badan lain melintas, ID tetap milik sentuhan awal",
		_hud._sheet.visible and _game._lock_person_id == npc.person_id
		and _game._last_previews.bicara.person_id == npc.person_id)
	_hud._close_sheet()
	Ui.touch(root, pos, true)
	other.alive = false
	Ui.touch(root, pos, false)
	_check("warga yang mati sebelum jari lepas tidak dipilih", not _hud._sheet.visible)
	other.alive = true
	await process_frame
	await process_frame
	npc.job = "penjaga"
	_game._update_hud_context(me)
	_check("warga tetap sama, pekerjaan segar", _hud._near_label.text.contains("penjaga"))
	var primary: Vector2 = _hud._modes._buttons[0].get_global_rect().get_center()
	Ui.touch(root, primary, true)
	npc.pos = Vector2(31, 22)
	_game._tick_sim(0.3)
	_check("saat primer ditekan auto-lock tidak mencuri sasaran",
		_hud.action_held() and _game._lock_person_id == npc.person_id)
	var before: int = _sim.tick_count
	Ui.touch(root, primary, false)
	_check("sasaran menjauh, lepas tidak mengeksekusi ke tetangga",
		_sim.tick_count == before and _game._engine.last_result.is_empty())


func _test_pump() -> void:
	_hud._close_sheet()
	await process_frame
	_game.set_process(false)
	_game._player.set_physics_process(false)
	var me = _sim.player()
	var well = _sim.world.find_kind("sumur", "A")
	me.pos = well.pos + Vector2(2, 0)
	_game._player.global_position = _point(me.pos, 0.3)
	_sim.pump_by_village["A"] = true
	_sim.coal_by_village["A"] = 0.1
	_sim.minute_of_day = 479.0
	_game._tick_acc = 0.0
	_game._lock_building(well)
	_game._update_hud_context(me)
	_game._refresh_lock_context(me)
	await process_frame
	await process_frame
	var pump_btn: Button = null
	for b in _hud._modes._buttons:
		if is_instance_valid(b) and b.get_meta("action", "") == "pompa":
			pump_btn = b
	_check("tombol Matikan pompa tampil di overlay sumur",
		pump_btn != null and pump_btn.is_visible_in_tree() and not pump_btn.disabled)
	if pump_btn == null:
		return
	var pos: Vector2 = pump_btn.get_global_rect().get_center()
	Ui.touch(root, pos, true)
	_game._tick_sim(0.5)
	var before: int = _sim.tick_count
	_check("pompa padam ketika tombol Matikan dipegang",
		_hud.action_held() and _game._last_previews.pompa.label.contains("Matikan")
		and not _sim.pump_by_village["A"])
	Ui.touch(root, pos, false)
	_check("lepas tidak menyalakan kembali atau membayar waktu",
		not _sim.pump_by_village["A"] and _sim.tick_count == before)
