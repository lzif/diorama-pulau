extends SceneTree
## Sentuhan nyata, sasaran stale, semua ukuran UI, dan pengingat aktif.

const Ui = preload("res://tests/ui_tools.gd")
const Fixture = preload("res://tests/promise_ui_fixture.gd")
var passed := 0
var failed := 0


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS: ", label)
	else:
		failed += 1
		print("FAIL: ", label)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var near = Fixture.prepare(game)
	var sim = game._sim
	var hud = game._hud
	var me = sim.player()
	await Fixture.refresh(game, near)
	var promise = Fixture.button(hud, "janji-pangan")
	check(promise != null and not promise.disabled and promise.text.contains("Tahan"),
		"tas kosong dan warga butuh memunculkan janji pada panel cepat")
	check(Fixture.button(hud, "ambil-makanan") == null and hud._modes._buttons.size() == 2,
		"janji mengganti satu pilihan cepat, primer Bicara plus satu sekunder dan Lainnya")
	check(hud._modes._stock.text == "Lapar · bekal kosong", "kebutuhan warga terbaca sebelum Bicara")
	var before = sim.tick_count
	Ui.tap(promise)
	check(sim.food_promise == null and sim.tick_count == before, "tap singkat tidak mengucapkan janji")
	# Sasaran menjauh selama tahan: resolver harus menolak tanpa pengganti.
	var pos: Vector2 = promise.get_global_rect().get_center()
	Ui.touch(root, pos, true)
	hud._press.started_ms = Time.get_ticks_msec() - 850
	var old_pos: Vector2 = near.pos
	near.pos += Vector2(20, 0)
	Ui.touch(root, pos, false)
	check(sim.food_promise == null and sim.tick_count == before, "warga menjauh saat tahan, nol biaya dan nol janji")
	near.pos = old_pos
	await Fixture.refresh(game, near)
	hud.open_target()
	await process_frame
	await process_frame
	var card = Ui.cell(hud, "janji-pangan")
	check(card != null and card.mark.text.contains("Tahan") and card.detail.text.contains("ingkar"),
		"kartu janji menyebut risiko sebelum persetujuan")
	pos = card.get_global_rect().get_center()
	Ui.touch(root, pos, true)
	hud._press.started_ms = Time.get_ticks_msec() - 850
	Ui.touch(root, pos, false)
	check(sim.food_promise != null and sim.tick_count == before + 5 and not hud._sheet.visible,
		"tahan kartu mengucapkan satu janji dan memakai lima menit")
	await Fixture.refresh(game, near)
	check(hud._modes.promise_label.text.contains(near.display_name)
		and hud._modes.promise_label.text.contains("sebelum"), "pengingat menyebut penerima dan jam tenggat")
	for viewport in [Vector2i(1280, 720), Vector2i(1080, 540)]:
		root.size = viewport
		for idx in [0, 1, 2]:
			hud.ui_scale_idx = idx
			hud._apply_settings(false)
			hud.set_guide("Bantu Kerja di ladang atau beli pangan di pasar. Makan lewat Jeda → Diri.")
			hud.set_message("Janji masih kamu pegang. Carilah bekal dan kembali sebelum tenggat.", 2)
			await Fixture.refresh(game, near)
			var panel: Rect2 = hud._modes.interact.get_global_rect()
			var bounds = root.get_visible_rect()
			check(panel.size.x <= bounds.size.x * 0.22 + 1 and bounds.encloses(panel),
				"Interaksi maksimal 22 persen dan muat · %s/%d" % [viewport, idx])
			var clock: Rect2 = hud._modes.clock_pill.get_global_rect()
			var guide: Rect2 = hud._guide.get_global_rect()
			var toast: Rect2 = hud._toast_bg.get_global_rect()
			check(not clock.intersects(guide) and not guide.intersects(toast)
				and not panel.intersects(clock) and not panel.intersects(toast),
				"jam janji, panduan, pesan dan aksi terpisah · %s/%d" % [viewport, idx])
			var lab: Label = hud._modes.promise_label
			check(lab.get_visible_line_count() == lab.get_line_count()
				and clock.encloses(lab.get_global_rect()), "teks janji utuh · %s/%d" % [viewport, idx])
	# Jalan yang sama dengan pemain: beli dari lapak, kembali, beri.
	var stall = sim.world.find_kind("pasar", "A")
	me.pos = stall.pos + Vector2(stall.radius + 1, 0)
	sim.field_by_village.A = 60.0
	game._engine.do_action("beli-pangan", -1, stall.building_id)
	check(game._engine.last_result.ok and me.food == 2, "bekal janji benar-benar diperoleh dari barter")
	me.pos = old_pos - Vector2(1.8, 0)
	game._player.global_position.x = me.pos.x
	game._player.global_position.z = me.pos.y
	await Fixture.refresh(game, near)
	check(hud._previews["beri-makanan"].desc_short.contains("Tepati janji"), "Beri Pangan lama menjelaskan pelunasan")
	Ui.tap(Fixture.button(hud, "beri-makanan"))
	await Fixture.refresh(game, near)
	check(sim.food_promise == null and me.food == 1 and near.food == 1,
		"sentuh Beri Pangan memindahkan seporsi dan menepati janji sekali")
	check(not hud._modes.promise_label.visible, "pengingat hilang sesudah janji selesai")
	await Ui.release_scene(game)
	print("PROMISE UI: %d PASS %d FAIL" % [passed, failed])
	quit(1 if failed else 0)
