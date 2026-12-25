extends SceneTree
## Profil kosong. Beri direktori setelah -- untuk merekam halaman di Vulkan.
const Save = preload("res://scripts/sim/save_manager.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const Ui = preload("res://tests/ui_tools.gd")
const Fixture = preload("res://tests/promise_ui_fixture.gd")
const Journal = preload("res://scripts/journal.gd")
var failed := 0
var hud
var game


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func capture(label: String) -> void:
	for i in 5:
		await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size():
		await RenderingServer.frame_post_draw
		var path := args[0].path_join(label + ".png")
		check(root.get_texture().get_image().save_png(path) == OK, path)


func read(tab: String, label: String) -> String:
	if tab != hud._panel_tab:
		Ui.tap(hud._menu._pages.get_child(hud._menu.PAGES.find(tab)))
	await capture(label)
	check(hud._panel_tab == tab and hud._panel_scroll.scroll_vertical == 0, label)
	check(root.get_visible_rect().encloses(hud._panel.get_global_rect()), "Batas " + label)
	check(hud._panel_body.get_content_height() <= hud._panel_body.size.y + 1, "Teks " + label)
	return hud._panel_body.get_parsed_text()


func social(index: int, label: String) -> String:
	Ui.tap(hud._menu._social.get_child(index))
	return await read("Faksi", label)


func _run() -> void:
	if OS.get_cmdline_user_args().is_empty():
		root.size = Vector2i(360, 640)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	hud = game._hud
	var near = Fixture.prepare(game)
	var s = game._sim
	var me = s.player()
	var engine = game._engine
	s.onboarding_stage = 0
	s.onboarding_done.clear()
	await Fixture.refresh(game, near)
	Ui.tap(hud._pause_btn)
	await capture("jeda")
	Ui.tap(hud._tab_btns.Kisah)
	var text := await read("Kisah", "awal")
	check("0/6" in text and "Belum ada janji" in text, "Kisah awal")
	check("Belum ada catatan" in await read("Kronik", "kosong"), "Kronik kosong")
	check("0/6" in await read("Gelar", "terkunci"), "Belum bergelar")
	check("Belum ada jejak" in await read("Faksi", "kosong-relasi"), "Belum ada ingatan")
	check("Satu keluarga" in await social(1, "keluarga"), "Keluarga terbaca sejak awal")
	check("Hormat dan bekal" in await social(2, "reputasi-awal"), "Reputasi baru")
	check("Warga terdekat" in await social(0, "kembali"), "Ada tetangga meski belum berinteraksi")
	s.onboarding_stage = 99
	check("Agenda desa" in await read("Kisah", "tanpa-panduan"), "Kisah tanpa panduan")
	s.onboarding_stage = 0
	Ui.tap(hud._menu._resume)
	engine.do_action("bicara", near.person_id)
	check(engine.last_result.ok and Journal._talked(s, near), "Bicara tercatat")
	s.day += 1
	check(not Journal._talked(s, near), "Berganti hari")
	s.day -= 1
	s.onboarding_done = {"bicara": true, "bantu": true}
	engine.promises.make(me, near)
	s.add_reputation("kuil", me.person_id, 0, 14.6, 0, 0)
	s.add_reputation("warga", near.person_id, 0, 0, 15, 0)
	hud._open_panel("Kisah")
	text = await read("Kisah", "aktif")
	check("2/6" in text and near.display_name in text and engine.promises.deadline_text() in text,
		"Janji menampilkan penerima dan tenggat")
	text = await read("Gelar", "progres")
	check("0/6" in text and "14,6 / 15" in text, "Pecahan tepat dan gelar warga terpisah")
	check("Bicara hari ini" in await read("Faksi", "faksi"), "Pertemuan")
	check("Hormat 14,6" in await social(2, "reputasi"), "Angka faksi sesudah bicara")
	check("Bicara dengan " + near.display_name in hud._panel_body.get_parsed_text(), "Sebab reputasi")
	await social(0, "percakapan")
	check("1 pangan sebelum" in await read("Kronik", "kronik-aktif"), "Janji dalam kronik")
	const PATH := "user://journal-test.json"
	check(Save.save(s, PATH) == OK, "Simpan kisah aktif")
	var restored = SimEngine.new(SimState.restore(Save.load_dict(PATH), game._world.occupied))
	for tab in hud._menu.PAGES:
		check(Journal.page(engine, tab) == Journal.page(restored, tab), "Muat ulang " + tab)
	hud._close_panel()
	s.events.clear()
	hud._toast_queue.clear()
	hud._show_next_toast()
	s.add_reputation("kuil", me.person_id, 0, 0.4, 0, 0)
	game._tick_sim(0)
	await capture("terbuka")
	check(hud._toast.visible and "Tangan Berkah" in hud._toast.text and
		hud._toast.mouse_filter == Control.MOUSE_FILTER_IGNORE and not game._modal_open(), "Gelar sesaat")
	hud._show_next_toast()
	hud.set_message("Kabar biasa")
	check(not hud._toast_award and hud._toast.get_theme_font_size("font_size") == 32, "Gaya pesan kembali normal")
	s.add_reputation("kuil", me.person_id, 0, -10, 0, 0)
	me.food = 1
	var observer = s.person_by_id(101)
	observer.pos = me.pos + Vector2(3, 0)
	observer.busy_until_tick = s.tick_count + 500
	near.loyalty = 1
	engine.do_action("beri-makanan", near.person_id)
	check(s.memory_score(observer, me.person_id) == 0.8 and
		not engine.followers.can_follow(observer, me), "Melihat pemberian bukan menerimanya")
	check(s.memory_score(near, me.person_id) == 5 and engine.followers.can_follow(near, me),
		"Penerima dihitung sekali dan bisa diajak ikut")
	check("Bonus janji" in Journal.page(engine, "Faksi", "Reputasi"), "Bonus tercatat")
	check(engine.last_result.ok and s.food_promise == null, "Serah terima lewat aksi")
	for key in Journal.STEPS:
		s.onboarding_done[key] = true
	hud._open_panel("Kisah")
	text = await read("Kisah", "selesai")
	check("menepati" in text and "Selesai" in text and "6/6" in text, "Janji selesai")
	text = await read("Kronik", "kronik")
	check(text.find("menepati") < text.find("berjanji"), "Terbaru di atas")
	text = await read("Gelar", "gelar")
	hud._panel_scroll.scroll_vertical = 9999
	await capture("syarat")
	check("Ketergantungan" in text and hud._panel_scroll.scroll_vertical <
		hud._panel_scroll.size.y * 0.5, "Gelar muat atau cukup gulir pendek")
	if root.size == Vector2i(390, 844):
		check(hud._panel_scroll.scroll_vertical == 0, "Enam gelar muat di 390")
	check("1/6" in text and text.count("Tangan Berkah") == 1, "Gelar tetap setelah hormat turun")
	s.dependence = 75
	me.miracle_contrib = 76
	engine.powers._check_nabi(me)
	check("1/6" in Journal.page(engine, "Gelar"), "Batas ketat Nabi Lumbung")
	s.dependence = 76
	engine.powers._check_nabi(me)
	for rule in s.TITLE_RULES:
		s.add_reputation(rule.faction, me.person_id, 50, 50, 50, 0)
	hud._open_panel("Gelar")
	text = await read("Gelar", "lengkap")
	check("6/6" in text and not "Berikutnya" in text, "Gelar lengkap")
	text = await read("Faksi", "janji")
	check("Baik 5" in text and "menepati" in text, "Kesan dari pemberian dan janji")
	# Seorang murid merawat warga di luar jangkauan saksi lainnya.
	var healer = s.person_by_id(201)
	var patient = s.person_by_id(202)
	healer.hunger = 75
	patient.food = 2
	healer.pos = Vector2(80, 80)
	patient.pos = healer.pos
	patient.health = 50
	patient.loyalty = 1
	engine.powers.apply_heal(healer, patient)
	s.minute_of_day = 1020
	engine.followers.gather_check()
	text = await social(1, "antarwarga")
	check(patient.display_name + "  →  " + healer.display_name in text and
		"Mengikuti" in text and "menyembuhkanku" in text, "Perawatan menghasilkan panutan")
	check("membagikan bekal" in text and "Hormat Kuil" in text,
		"Panutan ingat bantuan balik dan perawatan mengubah hormat")
	engine.do_action("ambil-makanan", near.person_id)
	check(engine.last_result.ok and s.memory_score(near, me.person_id) == 2.5,
		"Mengambil bekal mengurangi kesan")
	text = await social(0, "ambil")
	check("Baik 2,5" in text and "Buruk" in text, "Kesan berubah, saksi ingat")
	check(text.count("mengambil makanan") == 1 and text.find("Baik") < text.find("Buruk"),
		"Saksi dikelompokkan sesudah lawan bicara")
	check("Jawab tuduhan" in text and "Buruk -1,7" in text, "Saksi ingat pemberian dan pengambilan")
	check("menolak ikut" in text and not engine.followers.can_follow(near, me),
		"Ingatan pengambilan memblokir ajakan meskipun kesan baik")
	text = await social(2, "reputasi-ambil")
	check("Ambil makanan dari " + near.display_name in text and "Hormat -1" in text,
		"Penyebab dan perubahan reputasi")
	check(Save.save(s, PATH) == OK, "Simpan ingatan")
	restored = SimEngine.new(SimState.restore(Save.load_dict(PATH), game._world.occupied))
	for key in ["Antarwarga", "Denganmu", "Reputasi"]:
		check(Journal.page(engine, "Faksi", key) == Journal.page(restored, "Faksi", key), "Muat " + key)
	restored.economy._rumor_daily()
	check("Rumor" in Journal.page(restored, "Faksi"), "Rumor dibedakan dari saksi")
	var old: Dictionary = Save.load_dict(PATH)
	old.erase("reputation_changes")
	check(Save._semantically_valid(old) and SimState.restore(old, game._world.occupied).reputation_changes.is_empty(),
		"Save tanpa riwayat reputasi")
	old.reputation_changes = {"kuil:1": {"day": 1, "cause": "x", "delta": [0]}}
	check(not Save._semantically_valid(old), "Perubahan reputasi rusak ditolak")
	restored.state.add_reputation("kuil", me.person_id, 0, 100, 0, 0, "Uji batas")
	check(restored.state.reputation_changes["kuil:1"].delta[1] == 45, "Delta dibatasi nilai maksimum")
	healer.alive = false
	check(not "menyembuhkanku" in Journal.page(engine, "Faksi", "Antarwarga"), "Saring yang wafat")
	s.add_chronicle("janji", "[b]catatan[/b]")
	hud._open_panel("Kronik")
	check("[b]catatan[/b]" in hud._panel_body.get_parsed_text(), "Teks save literal")
	# Biarkan driver Dummy menuntaskan pelepasan tiga loop suara.
	for player in game._ambient.get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await create_timer(0.25, true, false, true).timeout
	game.queue_free()
	await process_frame
	print("TES JURNAL: %d FAIL" % failed)
	quit(int(failed > 0))
