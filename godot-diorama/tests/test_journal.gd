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


func recovery(near, observer) -> void:
	var s = game._sim
	var me = s.player()
	var e = game._engine
	var id: int = near.person_id
	var actor: int = me.person_id
	var dialogue = e.dialogue
	var witness = s.person_by_id(102)
	hud._close_panel()
	s.onboarding_stage = 99
	e._advance(60)
	near.pos = me.pos + Vector2(1.8, 0)
	observer.pos = me.pos + Vector2(3, 0)
	witness.pos = me.pos + Vector2(35, 0)
	check("Beri Pangan" in dialogue.repair_hint(near, actor), "Ganti pada pemilik barang")
	check(dialogue.repair_hint(observer, actor) == "", "Saksi tidak meminta barang milik tetangga")
	me.wood = 1
	e.do_action("beri-kayu", id)
	check(e.last_result.ok and dialogue.pending(near, actor).is_empty(), "Kayu bukan ganti pangan")
	s.events.clear()
	hud._toast_queue.clear()
	hud._show_next_toast()
	await Fixture.refresh(game, near)
	hud.open_target()
	await capture("kartu-ganti")
	hud._close_sheet()
	check("Ganti 1 pangan" in e.resolver.resolve("beri-makanan", id).desc_short, "Pratinjau ganti")
	var msg: String = e.do_action("beri-makanan", id)
	check("Barang diganti" in msg and "besok" in dialogue.repair_hint(near, actor), "Ganti barang berhasil")
	check(not dialogue.pending(observer, actor).is_empty() and dialogue.pending(witness, actor).is_empty(),
		"Hanya saksi dua kejadian menerima kabar")
	check("besok" in e.do_action("bicara", id) and not e.followers.can_follow(near, me),
		"Sapaan sesudah mengganti tidak membuka ajakan seketika")
	hud._open_panel("Faksi")
	check("besok" in await social(0, "menunggu"), "Nanti dalam buku")
	const PATH := "user://recovery.json"
	check(Save.save(s, PATH) == OK, "Simpan status ganti")
	var restored = SimEngine.new(SimState.restore(Save.load_dict(PATH), game._world.occupied))
	var legacy = restored.state.person_by_id(id)
	for memory in legacy.memories:
		if memory.kind == "ambil":
			memory.erase("loss")
			memory.erase("repaid_day")
	check(restored.dialogue.repair_hint(legacy, actor).is_empty() and
		restored.followers.has_live_theft_memory(legacy, actor), "Data lama tidak ditebak dari teks")
	restored = SimEngine.new(SimState.restore(Save.load_dict(PATH), game._world.occupied))
	check("besok" in restored.dialogue.repair_hint(restored.state.person_by_id(id), actor),
		"Ingatan penggantian tersimpan")
	s.minute_of_day = 1439
	e.tick()
	near.pos = me.pos + Vector2(1.8, 0)
	var peace := await read("Kisah", "damai")
	check("Bicara untuk berdamai dengan pemilik" in peace and
		peace.find(near.display_name, peace.find("Perbaiki hubungan")) < peace.find("dengan pemilik"),
		"Pemilik terpisah dari saksi saat berdamai")
	hud._close_panel()
	await Fixture.refresh(game, near)
	hud.open_target()
	await capture("kartu-damai")
	hud._close_sheet()
	msg = e.do_action("bicara", id)
	check("Kita berdamai" in msg and not e.followers.has_live_theft_memory(near, actor)
		and e.followers.has_live_theft_memory(observer, actor), "Damai hanya pada lawan bicara")
	hud._toast_queue.clear()
	hud._show_next_toast()
	hud.set_message(msg, 2)
	await capture("sapaan")
	check(not "Kita berdamai" in e.do_action("bicara", id), "Damai tidak berulang")
	hud._open_panel("Kronik")
	check("berdamai" in await read("Kronik", "berdamai"), "Damai masuk kronik")
	check(not dialogue.confirmation(witness, actor).is_empty(), "Saksi absen bisa bertanya sesudah pemilik berdamai")
	check(Save.save(s, PATH) == OK, "Simpan konfirmasi pemilik")
	restored = SimEngine.new(SimState.restore(Save.load_dict(PATH), game._world.occupied))
	var absent = restored.state.person_by_id(witness.person_id)
	var proof: Dictionary = restored.dialogue.confirmation(absent, actor)
	check(not proof.is_empty() and proof.owner.person_id == id, "Konfirmasi bertahan saat dimuat")
	if not proof.is_empty():
		var event: int = proof.memory.rumor_id
		check(restored.dialogue._source_by_id(event).is_empty(), "Kabar lama berhenti menyebar")
		proof.memory.rumor_id = event + 1000
		check(restored.dialogue.confirmation(absent, actor).is_empty(), "Kejadian lain tidak dicabut")
		proof.memory.rumor_id = event
		proof.memory.actor = actor + 1000
		check(restored.dialogue.confirmation(absent, actor + 1000).is_empty(), "Pelaku lain tidak menerima konfirmasi")
		proof.memory.actor = actor
		proof.memory.kind = "rumor"
		proof.memory.origin_kind = "rumor"
		check("Tuduhanku kucabut" in restored.dialogue.greeting(absent, restored.state.player()),
			"Rumor dapat diluruskan tanpa memberi barang")
	witness.pos = me.pos + Vector2(1.5, 0)
	witness.loyalty = 1
	witness.follows_id = -1
	witness.busy_until_tick = s.tick_count + 300
	check("kabar damai" in await read("Kisah", "kabar"), "Kisah menunjukkan saksi")
	await read("Faksi", "kabar-relasi")
	hud._close_panel()
	me.wood = 1
	e.do_action("beri-kayu", witness.person_id)
	check(not e.followers.can_follow(witness, me), "Hadiah tidak mencabut tuduhan saksi")
	s.events.clear()
	hud._toast_queue.clear()
	hud._show_next_toast()
	await Fixture.refresh(game, witness)
	hud.open_target()
	await capture("kartu-kabar")
	hud._close_sheet()
	msg = e.do_action("bicara", witness.person_id)
	check("mau ikut" in msg and e.followers.can_follow(witness, me), "Kabar damai membuka ajakan yang tertahan")
	check(dialogue.accusation_for(witness, actor).is_empty() and not dialogue.pending(observer, actor).is_empty(),
		"Hanya saksi yang diajak bicara mencabut tuduhan")
	hud.set_message(msg, 2)
	await capture("saksi")
	check(not "Kau sudah berdamai" in e.do_action("bicara", witness.person_id), "Konfirmasi hanya sekali")
	hud._open_panel("Kronik")
	check("Klarifikasi" in await read("Kronik", "klarifikasi"), "Klarifikasi dicatat")

	# Persiapan krisis dan pemulihan lewat transaksi satu lot pangan.
	var stall = s.world.find_kind("pasar", "A")
	s.field_by_village.A = 20.25
	s.wood_by_village.A = 16
	e.economy._tension_daily()
	me.food = 2
	me.pos = stall.pos + Vector2(stall.radius + 1, 0)
	check(Journal._stock(21.999) < 22 and Journal._stock(20.25) == 20.25, "Stok di bawah ambang tidak dibulatkan ke atas")
	check("Kurang 1,75" in await read("Kisah", "krisis"), "Selisih dari ambang krisis")
	var crisis := await read("Kronik", "stok")
	check("Jual 2 pangan" in crisis and "cukup untuk pulih" in crisis and "H%d" % (s.day + 3) in crisis,
		"Penawaran desa, proyeksi dan risiko krisis")
	s.wood_by_village.A = 0
	me.fatigue = 95
	hud._open_panel("Kronik")
	crisis = await read("Kronik", "lelah")
	check("Tidur dulu" in crisis and "Jual ditutup" in crisis, "Syarat bantuan yang belum terpenuhi")
	s.wood_by_village.A = 16
	me.fatigue = 20
	var key := "bantu:" + str(s.world.find_kind("ladang", "A").building_id)
	s.action_cooldowns[key] = s.tick_count + 40
	me.food = 0
	hud._open_panel("Kronik")
	crisis = await read("Kronik", "jeda-ladang")
	check("Kembali mulai " + e.promises.deadline_text(40) in crisis and "Bekal kurang" in crisis,
		"Jeda dan kekurangan bekal terbaca")
	s.action_cooldowns.erase(key)
	me.food = 2
	e.do_action("jual-pangan", -1, stall.building_id)
	check(e.last_result.ok and not s.tension_food and s.tension_help == 1,
		"Jual memulihkan lumbung")
	hud._open_panel("Kronik")
	check("Krisis desa A selesai" in await read("Kronik", "pulih"), "Pemulihan tercatat")
	# Lewat tenggat, lalu bantu sungguhan. Jangan mengubah sejarah ingkar.
	e._advance(e._cooldown_remaining("janji-pangan", str(actor)))
	near = Fixture.prepare(game)
	near.loyalty = 1
	near.follows_id = -1
	s.add_reputation(near.faction, actor, 0, -2 - s.reputation[near.faction + ":" + str(actor)][1], 0, 0)
	e.do_action("janji-pangan", id)
	check(e.last_result.ok, "Janji baru " + e.last_result.text)
	e._advance(360)
	near.pos = me.pos + Vector2(1.8, 0)
	check("Janji lewat" in await read("Kisah", "ingkar"), "Petunjuk ingkar")
	await read("Faksi", "ingkar-relasi")
	check("pulihkan hormat" in await social(2, "ingkar-faksi"), "Pulihkan hormat")
	me.food = 1
	msg = e.do_action("beri-makanan", id)
	check("Bekal terlambat" in msg and not e.followers.can_follow(near, me), "Bekal lewat bukan bonus")
	s.minute_of_day = 1439
	e.tick()
	near.pos = me.pos + Vector2(1.8, 0)
	check("berdamai" in e.do_action("bicara", id) and "mengingkari" in Journal.page(e, "Kronik"),
		"Damai tidak menghapus riwayat ingkar")
	me.wood = 1
	e.do_action("beri-kayu", id)
	check("mau ikut" in e.do_action("bicara", id), "Sapaan sesuai kesediaan ikut")
	e.do_action("ajak-ikut", id)
	check(e.last_result.ok and near.follows_id == actor, "Ajakan setelah damai dan bantuan baru")
	near.hunger = 30
	near.food = 2
	var followers := await social(0, "pengikut")
	check("Bekal tertahan" in followers, "Batas bantuan pengikut")
	check(not "Baik 0  ·" in followers and not "Buruk 0  ·" in followers, "Kesan kecil dibedakan dari nol")
	check("Bekal tertahan" in await social(2, "tertahan"), "Pengikut terdampak dalam reputasi")
	hud._panel_scroll.scroll_vertical = 9999
	await capture("tertahan-bawah")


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
	var key_give := "beri-makanan:" + str(near.person_id)
	s.action_cooldowns[key_give] = s.tick_count + 20
	hud._open_panel("Kisah")
	check("mulai " + engine.promises.deadline_text(20) in await read("Kisah", "jeda-beri"), "Jeda pemberian")
	s.action_cooldowns.erase(key_give)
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
	var rep := Journal.page(engine, "Faksi", "Reputasi")
	check("Bonus janji" in rep and "Hormat +2" in rep and "Sayang +2" in rep, "Bonus dan pemberian tergabung")
	check(Save.save(s, PATH) == OK, "Simpan janji tepat waktu")
	restored = SimEngine.new(SimState.restore(Save.load_dict(PATH), game._world.occupied))
	var recipient = restored.state.person_by_id(near.person_id)
	for day in 3:
		restored.economy._memory_decay_daily()
		check(restored.followers.can_follow(recipient, restored.state.player()) == (day < 2),
			"Ingatan serah terima dan janji bersama bertahan dua hari")

	check(engine.last_result.ok and s.food_promise == null, "Serah terima lewat aksi")
	for key in Journal.STEPS:
		s.onboarding_done[key] = true
	hud._open_panel("Kisah")
	text = await read("Kisah", "selesai")
	check("menepati" in text and "Selesai" in text and "6/6" in text, "Janji selesai")
	text = await read("Kronik", "kronik")
	check(text.find("menepati") < text.find("berjanji"), "Terbaru di atas")
	check("2 gelar" in text and not "Tangan Berkah" in text, "Ringkas gelar per hari")
	Ui.tap(hud._menu.title_detail)
	text = await read("Kronik", "rincian")
	check("Tangan Berkah" in text and "Tetangga Baik" in text, "Rincian mengembalikan catatan asli")
	Ui.tap(hud._menu.title_detail)
	check("2 gelar" in await read("Kronik", "ringkas"), "Ringkas kembali")
	await read("Faksi", "bonus-relasi")
	await social(2, "bonus")
	await social(0, "bonus-kembali")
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
	await recovery(near, observer)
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
