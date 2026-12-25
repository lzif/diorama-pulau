extends SceneTree
## Tapak bangunan melalui sentuhan HUD, animasi, collider dan simpanan.
const Ui = preload("res://tests/ui_tools.gd")
const State = preload("res://scripts/sim/sim_state.gd")
const Building = preload("res://scripts/sim/building_record.gd")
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


func _run() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	# Lepaskan loop audio sebelum uji headless berakhir di tengah pemutaran.
	for sound in game._ambient.get_children():
		if sound is AudioStreamPlayer:
			sound.stop()
	game.set_process(false)
	game._process(0.0)
	game._player.set_physics_process(false)
	var sim = game._sim
	var sb = game._engine.sandbox
	var hud = game._hud
	var sheet = hud._actions
	var me = sim.player()
	me.wood = 12
	me.fatigue = 0
	me.pos = Vector2(-4, 14.4)
	game._player.global_position = Vector3(-4, sim.world.height_at(-4, 14.4), 14.4)
	var rig = game._camera_rig
	rig.set_process(false)
	rig.set_preset("karakter")
	hud._toggle_sheet("Bangun")
	rig.yaw = 0.0
	rig.pitch_extra = 0.35
	rig._process(1)
	await _settle()
	var count: int = sim.world.buildings.size()
	var site := Vector2(-4, 10)
	var tick: int = sim.tick_count
	me.wood = 0
	hud.set_build_stock(0)
	game._refresh_lock_context(me)
	Ui.tap(Ui.cell(hud, "bangun-rumah"))
	await _settle()
	_check(is_zero_approx(rig._camera.v_offset), "panel pendek menyisakan ruang untuk atap")
	_check(sheet.rotate_btn.is_visible_in_tree() and sheet.confirm_btn.disabled
		and "Kurang 12" in sheet._build_detail.text, "boleh merencanakan tanpa kayu")
	me.wood = 12
	hud.set_build_stock(12)
	var start := _screen(game, Vector2(0, 10))
	var end := _screen(game, site)
	Ui.touch(root, start, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = start
	root.push_input(drag, true)
	_check(sheet.confirm_btn.disabled and "miring" in sheet._build_detail.text,
		"seret ke lereng menolak Pasang")
	Ui.touch(root, end, false)
	_check(sb.spot_override.distance_to(site) < 0.02 and not sheet.confirm_btn.disabled,
		"lepas di tanah datar memperbarui tapak")
	for i in 4:
		Ui.tap(sheet.rotate_btn)
		_check(sb.turns == (i + 1) % 4 and game._fx._model.basis.z.is_equal_approx(
			Vector3.BACK.rotated(Vector3.UP, sb.turns * PI / 2))
			and game._fx._model.find_children("*", "StaticBody3D", true, false).is_empty(),
			"putar model tanpa collider %d" % i)
	Ui.tap(sheet.rotate_btn)
	Ui.tap(sheet.cancel_btn)
	await _settle()
	_check(rig._camera.v_offset < 0.0, "batal mengembalikan bingkai katalog")
	_check(sb.turns == 0 and me.wood == 12 and tick == sim.tick_count
		and sim.world.buildings.size() == count, "batal gratis dan arah pulih")
	Ui.tap(Ui.cell(hud, "bangun-rumah"))
	await _settle()
	for pos in [me.pos, Vector2(-4, 6), Vector2(-4, -55)]:
		sb.place_point(pos)
		game._refresh_lock_context(me)
		Ui.tap(sheet.confirm_btn)
		_check(sheet.confirm_btn.disabled and not game._work.active and me.wood == 12
			and tick == sim.tick_count, "tolak tapak %s" % pos)
	sb.place_point(site)
	game._refresh_lock_context(me)
	Ui.tap(sheet.rotate_btn)
	var resident = sim.persons[1]
	var old: Vector2 = resident.pos
	resident.pos = site
	Ui.tap(sheet.confirm_btn)
	_check(not game._work.active and me.wood == 12 and tick == sim.tick_count,
		"cek ulang saat Pasang sesudah warga masuk")
	resident.pos = old
	for blocked in [true, false]:
		hud._toggle_sheet("Bangun")
		sb.place_point(site)
		game._refresh_lock_context(me)
		await _settle()
		Ui.tap(Ui.cell(hud, "bangun-rumah"))
		await _settle()
		Ui.tap(sheet.rotate_btn)
		Ui.tap(sheet.confirm_btn)
		_check(game._work.active and game._work._proxy.basis.z.is_equal_approx(Vector3.RIGHT),
			"arah disetujui tetap saat lembar tertutup")
		if blocked:
			resident.pos = site
		game._update_work(5)
		if blocked:
			resident.pos = old
			_check(not game._engine.last_result.ok and tick == sim.tick_count and me.wood == 12
				and me.fatigue == 0 and sim.world.buildings.size() == count,
				"warga masuk saat kerja, nol debit dan waktu")
	_check(sim.world.buildings.size() == count + 1 and me.wood == 0 and sim.tick_count == tick + 120,
		"satu rumah, satu debit")
	if sim.world.buildings.size() == count + 1:
		var b = sim.world.buildings.back()
		var node = game._dynamic_nodes[b.building_id]
		var body = node.find_children("*", "StaticBody3D", true, false).front()
		_check(b.turns == 1 and body.global_basis.z.is_equal_approx(Vector3.RIGHT),
			"model dan collider hasil mengikuti rotasi")
		var restored = State.restore(sim.to_dict(0), game._world.occupied)
		_check(restored.building_by_id(b.building_id).turns == 1
			and Building.from_dict({"kind": "rumah-pemain"}).turns == 0, "save lama dan baru")
		await _settle()
		Ui.tap(sheet.undo_btn)
		await _settle()
		_check(me.wood == 12 and me.fatigue == 0 and sim.tick_count == tick
			and not game._dynamic_nodes.has(b.building_id), "urungkan memulihkan tas dan melepas model")
		Ui.tap(sheet.redo_btn)
		await _settle()
		Ui.tap(sheet.copy_btn)
		await _settle()
		_check(sb.copying and sb.turns == 1 and sheet.confirm_btn.disabled
			and "Kurang 12 kayu" in sheet._build_detail.text and "120 mnt" in sheet._build_cost.text,
			"Salin rumah mempertahankan orientasi dan menjelaskan kekurangan")
		Ui.tap(sheet.cancel_btn)
		await _settle()
		game._player.global_position.x += 0.25
		game._tick_sim(0)
		_check(hud._sheet_open == "" and game._history.states.is_empty() and me.wood == 0,
			"berjalan menutup riwayat tanpa mengubah hasil")
		hud._toggle_sheet("Bangun")
		rig.yaw = 0.0
		rig.pitch_extra = 0.35
		rig._process(1)
		await _settle()
		Ui.tap(sheet.select_btn)
		await _settle()
		var point = rig._camera.unproject_position(game._dynamic_nodes[b.building_id].global_position + Vector3.UP)
		Ui.touch(root, point, true)
		Ui.touch(root, point, false)
		await _settle()
		Ui.tap(sheet.templates.select_btn)
		await _settle()
		_check(sb.copying and sb.turns == 1 and sheet.confirming == "bangun-rumah"
			and sheet.confirm_btn.disabled and "Kurang 12 kayu" in sheet._build_detail.text,
			"pilih rumah di pulau setelah riwayat berakhir")
		Ui.tap(sheet.rotate_btn)
		_check(sb.turns == 2 and b.turns == 1, "putar salinan tanpa memutar sumber")
		hud._close_sheet()
		me.pos = site + Vector2(0, 4)
		_check("rumah" in sb.build_blocker("alat", site), "tolak tumpang tindih")
		var beside := site + Vector2(2.1, 0)
		_check(sb.build_blocker("tembok", beside) != "", "ujung tembok menyentuh rumah")
		sb.turns = 1
		_check(sb.build_blocker("tembok", beside) == "", "putar tembok membebaskan tapak")
		_check("luar pulau" in sb.build_blocker("rumah", Vector2(0, -75)), "tepi tapak di luar peta")
		sim.world.heights.fill(1.0)
		sim.world.mutate_height(-2, 10, -1)
		_check("pantai" in sb.build_blocker("rumah", Vector2(-3, 10)),
			"pusat kering, tepi tapak masuk air")
	await _trees_and_demolition(game)
	await Ui.release_scene(game)
	print("PENEMPATAN: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)


func _trees_and_demolition(game) -> void:
	var sim = game._sim
	var me = sim.player()
	var hud = game._hud
	var sheet = hud._actions
	var engine = game._engine
	me.wood = 5
	me.fatigue = 0
	me.pos = Vector2(0, 13.4)
	game._player.global_position = Vector3(0, sim.world.height_at(0, 13.4), 13.4)
	hud._toggle_sheet("Bangun")
	engine.sandbox.place_point(Vector2(0, 10))
	game._refresh_lock_context(me)
	await _settle()
	Ui.tap(Ui.cell(hud, "bangun-pohon"))
	await _settle()
	var before: Dictionary = game._history.capture(engine)
	Ui.tap(sheet.confirm_btn)
	game._update_work(0.5)
	_check(sheet.confirm_btn.disabled and "Menanam" in sheet._build_detail.text,
		"tanam satu kali selama animasi")
	game._update_work(4)
	await _settle()
	var tree = sim.world.buildings.back()
	var planted: Dictionary = game._history.capture(engine)
	_check(sheet.receipt and not sheet.copy_btn.visible and tree.kind == "pohon-tanam"
		and me.wood == 4 and game._dynamic_nodes.has(tree.building_id), "tanam mendebit satu kayu")
	Ui.tap(sheet.undo_btn)
	await _settle()
	_check(game._history.capture(engine) == before and not game._dynamic_nodes.has(tree.building_id),
		"urung tanam memulihkan seluruh dunia")
	Ui.tap(sheet.redo_btn)
	await _settle()
	_check(game._history.capture(engine) == planted and game._dynamic_nodes.has(tree.building_id),
		"ulangi tanam memulihkan pohon tanpa debit ganda")
	Ui.tap(sheet.cancel_btn)
	game._on_game_action("hancurkan", -1, tree.building_id)
	game._update_work(4)
	await _settle()
	var felled: Dictionary = game._history.capture(engine)
	game._build_command("copy")
	_check(sheet.receipt and not sheet.copy_btn.visible and not engine.sandbox.copying
		and me.wood == 5 and not game._dynamic_nodes.has(tree.building_id), "tebang tanpa Salin")
	Ui.tap(sheet.undo_btn)
	await _settle()
	_check(game._history.capture(engine) == planted and game._dynamic_nodes.has(tree.building_id),
		"urung tebang mengembalikan pohon dan menarik kayu")
	Ui.tap(sheet.redo_btn)
	await _settle()
	_check(game._history.capture(engine) == felled and not game._dynamic_nodes.has(tree.building_id),
		"ulangi tebang persis")
	Ui.tap(sheet.cancel_btn)
	for entry in game._builder.roofs:
		var home = sim.building_by_id(entry.get("building_id", -1))
		if home == null or home.kind != "rumah" or entry.collider == null:
			continue
		var body: StaticBody3D = entry.collider
		var layer := body.collision_layer
		var mask := body.collision_mask
		me.pos = home.pos + Vector2(0, 3.5)
		game._player.global_position = Vector3(me.pos.x, sim.world.height_at(me.pos.x, me.pos.y), me.pos.y)
		before = game._history.capture(engine)
		game._on_game_action("hancurkan", -1, home.building_id)
		game._update_work(4)
		await _settle()
		var demolished: Dictionary = game._history.capture(engine)
		_check(sheet.receipt and not entry.root.visible and body.collision_layer == 0,
			"bongkar rumah mematikan collider")
		Ui.tap(sheet.undo_btn)
		await _settle()
		_check(game._history.capture(engine) == before and entry.root.visible
			and body.collision_layer == layer and body.collision_mask == mask,
			"urung bongkar memulihkan penghuni, saksi, rumah dan collider")
		Ui.tap(sheet.redo_btn)
		await _settle()
		_check(game._history.capture(engine) == demolished and not entry.root.visible
			and body.collision_layer == 0, "ulangi bongkar memulihkan hasil tanpa kayu tambahan")
		return
	_check(false, "rumah desa untuk uji bongkar")
