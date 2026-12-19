extends SceneTree
## Ketuk dan tahan melalui Viewport. Jalankan dengan data pengguna kosong.

const Ui = preload("res://tests/ui_tools.gd")
const BUY = "beli-pangan"
const SELL = "jual-pangan"
var game
var sim
var me
var hud
var stall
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


func _refresh() -> void:
	game._player.set_physics_process(false)
	game._lock_building(stall)
	game._update_hud_context(me)
	game._refresh_lock_context(me)
	await process_frame
	await process_frame


func _button(id: String) -> Button:
	for b in hud._modes._buttons:
		if b.get_meta("action", "") == id:
			return b
	return null


func _run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.set_process(false)
	hud = game._hud
	sim = game._sim
	me = sim.player()
	stall = sim.world.find_kind("pasar", "A")
	me.pos = stall.pos + Vector2(stall.radius + 1.0, 0)
	game._player.global_position = Vector3(me.pos.x,
		game._world_data.height_at(me.pos.x, me.pos.y) + 0.1, me.pos.y)
	me.food = 2
	me.wood = 1
	sim.field_by_village.A = 34.99
	sim.wood_by_village.A = 10
	await _refresh()
	check(hud._context_kind == "pasar" and _button(BUY).disabled and not _button(SELL).disabled
		and _button(SELL).text.contains("+2 kayu") and hud._primary_btn.get_meta("action", "") == "bantu"
		and _button("hancurkan").get_meta("hud_danger"), "beli jual hancurkan di panel, bantu primer, harga ganda")
	check(hud._modes._stock.text.contains("34 pangan") and hud._modes._stock.text.contains("2 pangan"),
		"stok utuh dan isi tas terlihat")
	await _layout_and_notices()
	# Perubahan saat ditekan tak boleh memberi harga biasa secara diam-diam.
	var point: Vector2 = _button(SELL).get_global_rect().get_center()
	Ui.touch(root, point, true)
	var before = sim.tick_count
	sim.field_by_village.A = 35.0
	Ui.touch(root, point, false)
	check(me.food == 2 and me.wood == 1 and sim.tick_count == before and sim.wood_by_village.A == 10,
		"harga berubah saat ditekan, batal tanpa waktu atau barang")
	sim.field_by_village.A = 34.0
	await _refresh()
	Ui.tap(_button(SELL))
	check(sim.tick_count == before + 10 and me.food == 0 and me.wood == 3 and sim.wood_by_village.A == 8,
		"sekali ketuk menjual tepat satu paket")
	var transfers = game._fx._effects.filter(func(f): return f.kind == "transfer")
	check(transfers.size() == 2 and transfers[0].item == "pangan"
		and transfers[1].item == "kayu" and transfers[0].to == stall.pos
		and transfers[1].to == me.pos and transfers[0].side == -transfers[1].side,
		"dagangan dan pembayaran menempuh dua lintasan")
	sim.field_by_village.A = 40
	await _refresh()
	hud.open_target()
	await process_frame
	await process_frame
	check(hud._actions._market_stock.is_visible_in_tree() and hud._actions._market_stock.text.contains("40 pangan")
		and not Ui.cell(hud, BUY).disabled and Ui.cell(hud, SELL).disabled,
		"lembar memperbarui stok dan menonaktifkan jual saat tas kosong")
	Ui.tap(Ui.cell(hud, BUY))
	check(not hud._sheet.visible and me.food == 2 and me.wood == 2 and sim.tick_count == before + 20,
		"pembelian biasa lewat lembar cukup satu ketuk")
	await _festival()
	await Ui.release_scene(game)
	print("MARKET UI   %d PASS   %d FAIL" % [passed, failed])
	quit(1 if failed else 0)


func _layout_and_notices() -> void:
	hud.set_guide("Ketuk warga, ladang atau pasar. Cek upah lalu pilih Bantu Kerja.")
	hud.set_message("Bawa 2 pangan ke lapak A. Sekarang laku 2 kayu!", 2)
	for idx in [0, 2, 1]:
		hud.ui_scale_idx = idx
		hud._apply_settings(false)
		await _refresh()
		var clock: Rect2 = hud._modes.clock_pill.get_global_rect()
		var guide: Rect2 = hud._guide.get_global_rect()
		var notice: Rect2 = hud._toast_bg.get_global_rect()
		var panel: Rect2 = hud._modes.interact.get_global_rect()
		check(not clock.intersects(guide) and not guide.intersects(notice)
			and not panel.intersects(guide) and not panel.intersects(notice)
			and not panel.intersects(hud._pause_btn.get_global_rect())
			and root.get_visible_rect().encloses(panel), "jam, panduan, pesan dan lapak terpisah · %d" % idx)
	hud.set_guide("")
	check(not hud._toast_bg.get_global_rect().intersects(hud._modes.clock_pill.get_global_rect()),
		"jam tidak menutupi hasil barter saat panduan ditutup")


func _festival() -> void:
	sim.day = 15
	game._engine.festival._new_day()
	sim.field_by_village.A = 88
	await _refresh()
	var point: Vector2 = _button(BUY).get_global_rect().get_center()
	var before = sim.tick_count
	Ui.touch(root, point, true)
	sim.field_by_village.A = 86
	Ui.touch(root, point, false)
	check(sim.tick_count == before and me.wood == 2, "pembelian berubah berisiko saat ditekan, transaksi batal")
	await _refresh()
	Ui.tap(_button(BUY))
	check(sim.tick_count == before and _button(BUY).text.contains("Pesta bisa batal")
		and _button(BUY).text.begins_with("Tahan"), "risiko pesta di panel cepat memerlukan tahan")
	hud.open_target()
	hud._actions.resize(Vector2(1280, 720), Vector4(80, 80, 80, 80))
	await process_frame
	await process_frame
	var card = Ui.cell(hud, BUY)
	Ui.tap(card)
	check(sim.tick_count == before and hud._sheet.visible and card.mark.text.contains("Tahan")
		and card.detail.text.contains("Pesta bisa batal"), "ketuk singkat pada kartu risiko batal")
	for lab in [card.heading, card.detail, card.price, card.mark]:
		var full: bool = lab.get_visible_line_count() == lab.get_line_count()
		var font = lab.get_theme_font("font")
		if lab != card.detail:
			full = full and font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				lab.get_theme_font_size("font_size")).x + (44 if lab == card.heading else 0) <= lab.size.x
		check(full and card.get_global_rect().encloses(lab.get_global_rect()), "teks utuh · " + lab.text)
	check(Rect2(80, 80, 1120, 560).encloses(hud._sheet.get_global_rect()),
		"lapak saat pesta muat di area aman")
	point = card.get_global_rect().get_center()
	Ui.touch(root, point, true)
	hud._press.started_ms = Time.get_ticks_msec() - 400
	hud._press.update()
	var meter = hud._press._fill
	check(meter.size.x > 0 and absf(meter._fill.size.x - meter.size.x * 0.5) <= 3,
		"setengah waktu tahan mengisi separuh bar")
	hud._press.started_ms = Time.get_ticks_msec() - 850
	hud._press.update()
	check(card.mark.text == "Lepas", "tanda lepas setelah tahan")
	Ui.touch(root, point, false)
	check(sim.tick_count == before + 10 and me.wood == 1 and me.food == 4 and not hud._sheet.visible,
		"tahan dan lepas menjalankan pembelian berisiko sekali")
	sim.field_by_village.A = 90
	await _refresh()
	hud.open_target()
	card = Ui.cell(hud, BUY)
	check(not card.get_meta("hud_danger") and card.mark.text == "", "kartu yang dipakai ulang kembali aman")
