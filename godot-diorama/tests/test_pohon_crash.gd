extends SceneTree
## Regresi crash 0.9.0: sampai di pohon, kartu Pohon tampil,
## buka lembar sasaran, tahan Hancurkan sampai selesai.
## Jalankan dengan XDG_DATA_HOME kosong.

const Ui = preload("res://tests/ui_tools.gd")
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
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var me = game._sim.player()
	var tree = null
	for b in game._sim.world.buildings:
		if b.kind == "pohon" and b.condition > 0.0:
			tree = b
			break
	_check("pohon ada di dunia", tree != null)
	if tree == null:
		quit(1)
		return
	# Jauhkan warga supaya auto-lock jatuh ke pohon.
	for p in game._sim.persons:
		if p.person_id != me.person_id:
			p.pos = tree.pos + Vector2(60.0, 60.0)
			p.target = p.pos
	me.pos = tree.pos + Vector2(tree.radius + 1.0, 0.0)
	game._player.global_position = Vector3(me.pos.x, game._player.global_position.y, me.pos.y)
	for i in 30:
		game._tick_sim(0.1)
		await process_frame
	_check("kartu sasaran Pohon", game._lock_kind == "struktur"
		and game._lock_label == "Pohon")
	_check("primer pohon kanan bawah panel sembunyi", not game._hud._modes.interact.visible and game._hud._primary_btn.visible)
	Ui.tap(game._hud._primary_btn)
	await process_frame
	await process_frame
	var cell = Ui.cell(game._hud, "hancurkan")
	_check("lihat risiko belum memulai kerja", not game._work.active and tree.condition > 0)
	_check("lembar pohon terbuka ada Hancurkan", cell != null
		and cell.is_visible_in_tree() and cell.detail.text.contains("saksi"))
	_check("kamera tetap perspective saat lembar terbuka",
		game._camera_rig._camera.projection == Camera3D.PROJECTION_PERSPECTIVE)
	if cell != null:
		# Tahan aksi berbahaya sampai lepas, lalu kerja fisik jalan.
		var pt: Vector2 = cell.get_global_rect().get_center()
		Ui.touch(root, pt, true)
		await create_timer(1.0).timeout
		Ui.touch(root, pt, false)
		await process_frame
		_check("tahan Hancurkan memulai kerja tanpa crash",
			game._work.active or tree.condition <= 0.0)
		# Selesaikan kerja fisik lewat jalur advance yang sama.
		for i in 40:
			game._update_work(0.25)
			await process_frame
		_check("kerja Hancurkan selesai tanpa crash",
			not game._work.active and tree.condition <= 0.0)
	print("POHON CRASH   %d PASS   %d FAIL" % [_passed, _failed])
	await Ui.release_scene(game)
	quit(0 if _failed == 0 else 1)
