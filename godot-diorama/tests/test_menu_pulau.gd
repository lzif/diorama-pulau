extends "res://tests/test_diagonal.gd"
## Jalankan dengan XDG_DATA_HOME kosong. Kembali dari Pulau menyimpan dunia.
const Save = preload("res://scripts/sim/save_manager.gd")


func _run() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH) or FileAccess.file_exists(Save.BACKUP_PATH) \
			or FileAccess.file_exists(Save.TMP_PATH):
		push_error("Gunakan direktori data kosong untuk tes Pulau")
		quit(1)
		return
	root.size = Vector2i(390, 844)
	var menu = load("res://naia/tes.tscn").instantiate()
	root.add_child(menu)
	await _settle()
	var choices = menu.get_node("Menu/Center/Choices")
	Ui.tap(choices.get_child(3))
	await _settle()
	Ui.tap(menu.active.hud.buttons.pose3)
	Ui.tap(menu.active.hud.buttons.exit)
	await _settle()
	Ui.tap(choices.get_child(6))
	await _settle()
	var game = menu.active
	var rig = game._camera_rig
	_check(game.avatar.visible and rig._camera.current, "slot 001 sesudah Sangga")
	game.set_process(false)
	var me = game._sim.player()
	me.wood = 12
	me.fatigue = 0
	me.pos = Vector2(0, 13.4)
	game._player.global_position = Vector3(0, game._world_data.height_at(0, 13.4), 13.4)
	game._player._facing = PI
	var hud = game._hud
	var sheet = hud._actions
	hud._toggle_sheet("Bangun")
	game._player.set_physics_process(false)
	rig.set_process(false)
	await _settle()
	Ui.tap(Ui.cell(hud, "bangun-pagar"))
	await _settle()
	Ui.tap(sheet.points_btn)
	await _settle()
	var a := Vector2(-1.65, 9.9)
	var b := Vector2(1.65, 11.7)
	var c := b + Vector2(0.5, -1.6)
	for point in [a, b, c]:
		var pos := _screen(game, point)
		Ui.touch(root, pos, true)
		Ui.touch(root, pos, false)
		if point == b:
			Ui.tap(sheet.points_btn)
			await _settle()
	_check(game._engine.sandbox.run_count() == 2 and not sheet.confirm_btn.disabled,
		"dua ruas siap dipasang di slot 001")
	var count: int = game._sim.world.buildings.size()
	Ui.tap(sheet.confirm_btn)
	game._update_work(4)
	_check(game._sim.world.buildings.size() == count + 2 and me.wood == 6, "dua ruas jadi")
	Ui.tap(sheet.cancel_btn)
	_check(rig._camera.v_offset == 0.0 and not rig.ghost_drag, "kamera lepas dari Bangun")
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle()
	Ui.tap(choices.get_child(3))
	await _settle()
	_check(menu.active.camera.current and menu.active.hud.touches.is_empty(),
		"kamera adegan aktif tanpa sisa sentuhan")
	Ui.tap(menu.active.hud.buttons.exit)
	await _settle()
	Ui.tap(choices.get_child(5))
	await _settle()
	var island = menu.active
	var buildings = island._sim.world.buildings
	_check(buildings.size() == count + 2, "Pulau biasa memuat pagar dari mode slot 001")
	if buildings.size() == count + 2:
		for i in 2:
			var rec = buildings[count + i]
			_check(rec.span().distance_to([b - a, c - b][i]) < 0.03
				and island._engine.nav.is_solid_at(rec.pos), "arah dan navigasi ruas %d" % (i + 1))
	await Ui.release_scene(menu)
	print("TES PULAU: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
