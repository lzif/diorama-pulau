extends SceneTree
## Area campuran lewat sentuhan, kerja, riwayat dan simpanan.
const Ui = preload("res://tests/ui_tools.gd")
const State = preload("res://scripts/sim/sim_state.gd")
var failures := 0
var passes := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func _initialize() -> void:
	_run.call_deferred()


func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func _screen(game, p: Vector2) -> Vector2:
	return game._camera_rig._camera.unproject_position(
		Vector3(p.x, game._world_data.height_at(p.x, p.y), p.y))


func _tap_at(game, pos: Vector2) -> void:
	var point := _screen(game, pos)
	Ui.touch(root, point, true)
	Ui.touch(root, point, false)


func _draw_area(game, a: Vector2, b: Vector2) -> void:
	Ui.touch(root, _screen(game, a), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = _screen(game, b)
	root.push_input(drag, true)
	Ui.touch(root, drag.position, false)


func _shot(game, key: String) -> void:
	game._update_marker_and_ghost()
	await _settle()
	if OS.get_cmdline_user_args().is_empty() or (OS.get_cmdline_user_args().has("pindah") and key != "07-pindah"):
		return
	await RenderingServer.frame_post_draw
	var path := OS.get_cmdline_user_args()[0].path_join(key + ".png")
	print(key, " ", game._hud._actions.panel.get_global_rect(), " ", root.get_texture().get_image().save_png(path))


func _run() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game._process(0.0)
	game._player.set_physics_process(false)
	var sim = game._sim
	var sb = game._engine.sandbox
	var hud = game._hud
	var sheet = hud._actions
	var panel = sheet.templates
	var me = sim.player()
	me.wood = 30
	me.fatigue = 0
	me.pos = Vector2(0, 13.4)
	game._player.global_position = Vector3(0, sim.world.height_at(0, 13.4), 13.4)
	var rig = game._camera_rig
	rig.set_process(false)
	rig.set_preset("karakter")
	hud._toggle_sheet("Bangun")
	rig.yaw = 0.0
	rig.pitch_extra = 0.35
	rig._process(1)
	var initial := Vector2(-1.55, 10.4)
	var bench = sb._add_structure("alat", "alat", me, initial, Vector2.ZERO)
	var fence = sb._add_structure("pagar", "pagar", me, Vector2(0.1, 10), Vector2(1.4, 0))
	sb._add_structure("pagar", "pagar", me, Vector2(1.3, 10.45), Vector2(1, 0.9))
	var count: int = sim.world.buildings.size()
	game._engine.nav.build(sim.world)
	game._sync_dynamic_structures()
	game._refresh_lock_context(me)
	await _shot(game, "01-katalog")
	Ui.tap(sheet.area_btn)
	await _shot(game, "02-area")
	var a := Vector2(-2.5, 9.1)
	var b := Vector2(2.2, 11.6)
	_tap_at(game, a)
	_check(panel.area.last == Vector2.INF and panel.area_buttons.Salin.disabled, "titik awal menunggu sudut kedua")
	_tap_at(game, b)
	_check(panel.area.items.size() == 3 and panel.area.rails == 2, "dua ketuk memilih alat dan dua ruas")
	_draw_area(game, b, a)
	await _shot(game, "03-pilihan")
	_check(panel.area.items.size() == 3 and not panel.area_buttons.Pindah.disabled, "seret terbalik memilih kelompok sama")
	Ui.tap(panel.area_buttons.Pindah)
	await _settle()
	Ui.tap(sheet.cancel_btn)
	await _settle()
	_check(sb.area == null and panel.area.items.size() == 3 and not game._fx._area._models.size(),
		"Batal kembali ke seleksi tanpa model lama")
	Ui.tap(panel.area_buttons.Salin)
	await _shot(game, "04-terhalang")
	_check(sheet.confirm_btn.disabled and "asal" in sheet._build_detail.text, "sumber menghalangi salinan")
	_tap_at(game, Vector2(1.55, 10.0))
	_check(sheet.confirm_btn.disabled and "bertabrakan" in sheet._build_detail.text, "tapak lain ikut diperiksa")
	sb.place_point(sb.area.origin)
	game._refresh_lock_context(me)
	var original = sb.area.plan()
	for i in 4:
		Ui.tap(sheet.rotate_btn)
	_check(sb.area.plan() == original, "empat putaran memulihkan rencana")
	Ui.tap(sheet.rotate_btn)
	_tap_at(game, Vector2(2.55, 12.5))
	await _shot(game, "05-salin")
	_check(not sheet.confirm_btn.disabled and sheet._build_cost.text == "10 kayu · 120 mnt · lelah +24", "total salin campuran")
	if sheet.confirm_btn.disabled:
		quit(1)
		return
	var prev = game._last_previews["bangun-area"]
	var target = sb.area.transform_item(sb.area.items[2])
	var old = me.wood
	fence.condition = 0
	_check("berubah" in game._engine.resolver.resolve("bangun-area").reason, "sumber hilang membatalkan kelompok")
	fence.condition = 100
	sb.place_point(Vector2(0, 2))
	_check("7 m" in game._engine.resolver.resolve("bangun-area").reason, "jarak tujuan diperiksa")
	sb.place_point(prev.at)
	me.wood = 0
	_check("Kurang" in game._engine.resolver.resolve("bangun-area").reason, "kayu tidak cukup")
	me.wood = old
	me.fatigue = 90
	_check("lelah" in game._engine.resolver.resolve("bangun-area").reason, "lelah kumulatif")
	me.fatigue = 0
	var person = sim.persons[1]
	var pos = person.pos
	person.pos = target.pos
	Ui.tap(sheet.confirm_btn)
	_check(not game._work.active and me.wood == old, "halangan sesudah preview menggagalkan Pasang")
	person.pos = pos
	game._refresh_lock_context(me)
	Ui.tap(sheet.confirm_btn)
	_check(game._work.active and game._work.cfg.plan == prev.plan, "rencana terkunci selama kerja")
	person.pos = target.pos
	game._update_work(5)
	_check(not game._engine.last_result.ok and sim.world.buildings.size() == count and me.wood == old
		and sim.tick_count == 0 and me.fatigue == 0, "ruas terakhir terhalang saat kerja, nol debit")
	person.pos = pos
	game._refresh_lock_context(me)
	Ui.tap(sheet.confirm_btn)
	game._update_work(5)
	await _shot(game, "06-hasil")
	_check(sheet.receipt and sim.world.buildings.size() == count + 3 and sim.tick_count == 120
		and me.wood == 20 and sim.world.buildings[count].turns == 1
		and sim.world.buildings[count + 1].span() == fence.span().orthogonal(), "salin dan putar seluruh isi")
	Ui.tap(sheet.undo_btn)
	_check(sim.world.buildings.size() == count and me.wood == old and sim.tick_count == 0, "urungkan salin")
	Ui.tap(sheet.redo_btn)
	_check(sim.world.buildings.size() == count + 3 and me.wood == 20, "ulangi salin")
	Ui.tap(sheet.undo_btn)
	game._fx._process(5)
	Ui.tap(sheet.cancel_btn)
	hud._toggle_sheet("Bangun")
	rig.yaw = 0.0
	rig.pitch_extra = 0.35
	rig._process(1)
	await _settle()
	Ui.tap(sheet.area_btn)
	await _settle()
	_draw_area(game, a, b)
	await _settle()
	Ui.tap(panel.area_buttons.Pindah)
	await _settle()
	_check(sheet.confirm_btn.disabled, "pindah tanpa perubahan ditolak")
	_tap_at(game, Vector2(0, 10.9))
	await _shot(game, "07-pindah")
	_check(not sheet.confirm_btn.disabled, "tujuan boleh menimpa tapak sendiri")
	_check(not game._dynamic_nodes[bench.building_id].visible and not game._dynamic_nodes[fence.building_id].visible,
		"asal disembunyikan walau tujuan hanya bergeser sedikit")
	var moved = sb.area.transform_item(sb.area.items[0]).pos
	var bid = bench.building_id
	Ui.tap(sheet.confirm_btn)
	game._update_work(5)
	await _settle()
	_check(bench.pos == moved and game._dynamic_nodes[bid].visible and bench.building_id == bid and sim.world.buildings.size() == count and
		me.wood == old and sim.tick_count == 45 and game._dynamic_nodes[bid].position.x == moved.x,
		"pindah mempertahankan ID dan memperbarui view")
	var saved = State.restore(sim.to_dict(0), [])
	_check(saved.building_by_id(bid).pos.is_equal_approx(moved) and
		saved.building_by_id(fence.building_id).span().is_equal_approx(fence.span()), "muat ulang hasil pindah")
	Ui.tap(sheet.undo_btn)
	_check(bench.pos == initial and game._dynamic_nodes[bid].position.x == initial.x, "urungkan pindah dan collider")
	Ui.tap(sheet.redo_btn)
	_check(bench.pos == moved and game._dynamic_nodes[bid].position.x == moved.x, "ulangi pindah")
	game._fx._process(5)
	Ui.tap(sheet.cancel_btn)
	hud._toggle_sheet("Bangun")
	rig.yaw = 0.0
	rig.pitch_extra = 0.35
	rig._process(1)
	await _settle()
	Ui.tap(sheet.area_btn)
	await _settle()
	_draw_area(game, a, b)
	await _settle()
	Ui.tap(panel.area_buttons.Hapus)
	await _shot(game, "08-hapus")
	Ui.tap(sheet.confirm_btn)
	_check(not game._work.active and bench.condition > 0, "ketuk singkat tidak membongkar")
	fence.owner_person_id = -1
	_check("milikmu" in game._engine.resolver.resolve("bangun-area").reason, "lindungi properti orang lain")
	fence.owner_person_id = me.person_id
	var point: Vector2 = sheet.confirm_btn.get_global_rect().get_center()
	Ui.touch(root, point, true)
	hud._press.started_ms -= 900
	Ui.touch(root, point, false)
	game._update_work(5)
	await _settle()
	_check(bench.condition == 0 and fence.condition == 0 and not game._dynamic_nodes.has(bid)
		and me.wood == old + 3 and sim.tick_count == 90, "tahan hapus tiga objek, kembalikan tiga kayu")
	Ui.tap(sheet.undo_btn)
	_check(bench.condition > 0 and fence.condition > 0 and me.wood == old and sim.tick_count == 45,
		"urungkan hapus utuh")
	Ui.tap(sheet.redo_btn)
	_check(bench.condition == 0 and me.wood == old + 3, "ulangi hapus")
	await Ui.release_scene(game)
	print("AREA: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
