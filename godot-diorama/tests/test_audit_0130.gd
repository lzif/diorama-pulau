extends SceneTree
## Jalankan dengan XDG_DATA_HOME kosong. Ujung ke ujung memakai sentuhan HUD.
const Ui = preload("res://tests/ui_tools.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
const HudData = preload("res://scripts/hud_data.gd")
const Geo = preload("res://scripts/geo.gd")
var passed := 0
var failed := 0
var game
var hud
var sim
var me


func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("PASS: ", message)
	else:
		failed += 1
		print("FAIL: ", message)


func _initialize() -> void:
	run.call_deferred()


func settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func refresh() -> void:
	game._hud_acc = 1.0
	game._tick_sim(0.0)
	await settle()


func run() -> void:
	root.size = Vector2i(1280, 720)
	test_legacy()
	test_crisis()
	test_meals()
	check(ProjectSettings.get_setting("application/boot_splash/image") == "res://splash.png"
		and ResourceLoader.exists("res://splash.png"), "T9 identitas muat tersedia")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game._process(0.0) # Sinkronkan identitas pemain sebelum gestur pertama.
	game._player.set_physics_process(false)
	hud = game._hud
	sim = game._sim
	me = sim.player()
	await refresh()
	await test_panel()
	await test_welcome()
	await test_work()
	await test_guide()
	await test_placement()
	await test_fence_rotation()
	await Ui.release_scene(game)
	print("AUDIT 0130   %d PASS   %d FAIL" % [passed, failed])
	quit(1 if failed else 0)


func test_legacy() -> void:
	var state = SimState.create([], 121)
	var data = state.to_dict(0)
	data.persons[0].preferred_heir_id = 103
	data.buildings.append({"kind": "peti", "id": 901, "village": "A",
		"x": state.player().pos.x + 2, "z": state.player().pos.y, "condition": 100.0})
	data.action_cooldowns["ramal:A"] = 1440
	data.onboarding_stage = 2
	data.erase("onboarding_done")
	var path := "user://legacy-audit.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var loaded = SaveManager.load_with_status(path)
	check(loaded.status == "ok", "T7 berkas lama lolos validasi")
	var s = SimState.restore(loaded.dict, [])
	var e = SimEngine.new(s)
	check(s.onboarding_done.has_all(["bicara", "bantu"]), "T8 kemajuan lama dipulihkan")
	var before = s.tick_count
	s.player().wood = 20
	for action in ["titip-penerus", "luruskan", "bangun-peti", "ramal", "abaikan-pesta"]:
		e.do_action(action)
		check(not e.last_result.ok and s.tick_count == before and s.player().wood == 20
			and not e.ACTION_MINUTES.has(action) and not SimPreview.ACTIONS.has(action)
			and not HudData.all_reachable_actions().has(action) and not HudData.VERBS.has(action),
			"T7 tanpa katalog atau efek " + action)
	check(s.building_by_id(901).kind == "peti", "T7 peti lama utuh")
	e.do_action("hancurkan", -1, 901)
	check(e.last_result.ok and s.building_by_id(901).condition == 0, "T7 peti lama tetap bisa dibongkar")


func test_crisis() -> void:
	var s = SimState.create([], 122)
	var e = SimEngine.new(s)
	s.field_by_village = {"A": 18.0, "B": 80.0}
	e._tension_daily()
	s.tension_help = 3
	s.tension_exploit = 3
	e._tension_daily()
	check(s.tension_food and s.field_by_village.A == 18.0, "T10 hitungan lama tidak menciptakan stok")
	e._trade_between_villages()
	check(not s.tension_food and s.field_by_village.A == 26.0 and s.tension_resolution == "pulih",
		"T10 kiriman 8 memulihkan stok aktif 18")
	s.field_by_village.A = 12.0
	s.field_by_village.B = 90.0
	e._tension_daily()
	s.chronicle.clear()
	e._trade_between_villages()
	check(s.tension_food and s.field_by_village.A == 20 and s.chronicle.is_empty(),
		"T10 kiriman kurang tidak diumumkan aman")
	s.field_by_village.A = 22.0
	var restored = SimState.restore(s.to_dict(0), [])
	var engine = SimEngine.new(restored)
	check(not engine.state.tension_food, "T10 muat pada ambang langsung pulih")


func test_meals() -> void:
	var s = SimState.create([], 123)
	var e = SimEngine.new(s)
	var player = s.player()
	player.hunger = 95
	player.food = 1
	var stock = s.field_by_village.A
	e._player_needs()
	check(player.food == 1 and player.hunger > 95, "T4 lapar tinggi tidak mengambil bekal")
	player.food = 0
	e._player_needs()
	check(s.field_by_village.A == stock, "T4 lumbung tidak didebit diam-diam")
	e.do_action("makan-lumbung")
	check(e.last_result.ok and player.hunger < 60 and is_equal_approx(s.field_by_village.A, stock - 0.36),
		"T4 satu persetujuan satu mangkuk")
	player.hunger = 90
	player.pos = Vector2.ZERO
	e.do_action("makan-lumbung")
	check(not e.last_result.ok, "T4 jatah hanya di alun-alun")


func test_panel() -> void:
	# Abaikan dan kembali ke sapaan. Tombol yang baru dibuat belum
	# mendapat lebar final pada bingkai pertama.
	sim.onboarding_stage = 99
	await refresh()
	var panel = hud._modes.interact
	check(panel.visible and not panel.get_global_rect().intersects(hud._primary_btn.get_global_rect())
		and panel.size.y < 265, "T1 panel menyusut mengikuti isi setelah perkenalan")
	var greeter = sim.person_by_id(sim.greeter_person_id)
	var food = greeter.food
	greeter.food = 2
	await refresh()
	var quick = hud._modes._buttons[0]
	check(quick.text.contains("Lihat upah"), "T2 pintasan warga menuju penawaran")
	Ui.tap(quick)
	await settle()
	check(not game._work.active and Ui.cell(hud, "bantu").detail.text.contains("Upah 1 pangan"),
		"T2 pintasan upah tanpa potongan")
	hud._close_sheet()
	hud.open_target("ambil-makanan")
	await settle()
	var card = Ui.cell(hud, "ambil-makanan")
	check(card.detail.text.contains("saksi") and card.detail.text.contains("utang +2")
		and card.detail.get_visible_line_count() == card.detail.get_line_count(), "T2 saksi dan utang sebelum Ambil")
	hud._close_sheet()
	greeter.food = food
	sim.onboarding_stage = 0
	await refresh()


func test_welcome() -> void:
	check(hud._primary_action() == "bicara" and hud._modes._buttons.is_empty()
		and hud._guide_label.text.contains("Bicara"), "T1 T3 satu aksi saat menyapa")
	game._tap_select(Vector2(540, 320), {"person_id": sim.greeter_person_id})
	await settle()
	check(hud._sheet_actions() == ["bicara"], "T1 ketuk langsung ke penyapa juga ramping")
	hud._close_sheet()
	Ui.tap(hud._pause_btn)
	await settle()
	check(not hud._tab_btns.Bangun.is_visible_in_tree() and not hud._tab_btns.Kuasa.is_visible_in_tree()
		and not hud._tab_btns.Kronik.is_visible_in_tree() and not hud._tab_btns.has("Debug"),
		"T5 T6 tidak ada pintasan dini atau Debug")
	Ui.tap(hud._tab_btns["Semua fitur"])
	await settle()
	for key in ["Bangun", "Kuasa", "Diri", "Dewa", "Gelar", "Faksi", "Kronik", "Sasaran"]:
		check(hud._tab_btns[key].is_visible_in_tree(), "T8 akses sejak awal " + key)
	Ui.tap(hud._tab_btns.Sasaran)
	await settle()
	check(["bantu", "janji-pangan", "ambil-makanan", "beri-makanan"].all(
		func(id): return hud._sheet_actions().has(id)),
		"T1 T8 sasaran lengkap dari Semua fitur")
	hud._close_sheet()
	await refresh()


func test_work() -> void:
	Ui.tap(hud._primary_btn)
	await refresh()
	check(hud._primary_btn.text.contains("Lihat upah") and hud._guide_label.text.contains("Lihat upah"),
		"T2 T3 tombol dan panduan sepakat")
	me.hunger = 90
	var before = sim.tick_count
	Ui.tap(hud._primary_btn)
	await settle()
	var card = Ui.cell(hud, "bantu")
	check(not game._work.active and sim.tick_count == before and game._modal_open()
		and card.detail.text.contains("Upah 1 pangan") and card.detail.text.contains("Lelah +9")
		and card.price.text.contains("45"), "T2 lihat upah tidak memulai kerja")
	Ui.tap(card)
	check(game._work.active, "T2 Bantu baru mulai setelah setuju")
	game._update_work(3.0)
	await refresh()
	check(me.food == 1 and me.hunger > 82 and hud._primary_action() == "makan"
		and hud._guide_label.text.contains("Makan"), "T3 T4 upah utuh saat lapar tinggi")
	check(hud._urgent.text.begins_with("Lapar ") and not hud._urgent.text.contains("Jeda"),
		"T3 peringatan lapar tidak mengarahkan ke menu lain")
	Ui.tap(hud._primary_btn)
	await refresh()
	check(me.food == 0 and me.hunger < 55 and sim.onboarding_stage == 2,
		"T4 T8 makan manual menuju barter")
	var bed = sim.world.find_kind("rumah", "A")
	check(bed.owner_person_id > 0 and bed.owner_person_id != me.person_id, "T2 rumah milik warga")
	me.pos = bed.pos + Vector2(bed.radius + 0.4, 0)
	game._player.global_position = Vector3(me.pos.x, game._world_data.height_at(me.pos.x, me.pos.y), me.pos.y)
	game._lock_building(bed)
	game._update_hud_context(me)
	for food in [0, 1]:
		me.food = food
		game._refresh_lock_context(me)
		hud._set_button_size(true)
		hud.set_primary_override("tidur")
		await settle()
		var cost := "utang" if food == 0 else "1 pangan"
		check(hud._primary_btn.text.contains(cost), "T2 primer besar " + cost)
		Ui.tap(hud._primary_btn)
		await settle()
		card = Ui.cell(hud, "tidur")
		check(card.detail.text.contains(cost) and card.detail.text.contains("bangun")
			and card.detail.get_line_count() == card.detail.get_visible_line_count(), "T2 tidur " + cost)
		hud._close_sheet()
		check(me.food == food, "T2 batal tidur tanpa biaya")
	hud._set_button_size(false)


func test_guide() -> void:
	me.wood = 1
	await refresh()
	check(sim.onboarding_stage == 3 and hud._menu._promoted.has("Bangun"), "T5 T8 kayu pertama")
	sim.add_chronicle("uji", "Kabar pertama")
	sim.tension_food = true
	game._advance_onboarding("pompa")
	await refresh()
	check(sim.onboarding_stage == 4 and "Kronik" in hud._menu._promoted and "Kuasa" in hud._menu._promoted,
		"T5 T8 kebutuhan dan riwayat")
	sim.day = 15
	await refresh()
	check(sim.onboarding_stage == 5 and hud._guide.visible, "T8 tahap sejarah")
	hud.guide_dismissed.emit()
	await refresh()
	check(not hud._guide.visible and sim.onboarding_stage == 99
		and SimState.from_dict(sim.to_dict(0)).onboarding_stage == 99, "T8 abaikan bertahan di save")


func test_placement() -> void:
	var sandbox = game._engine.sandbox
	var site := Vector2.INF
	for x in range(-18, 18):
		var p := Vector2(x, 10)
		if sandbox.build_blocker("pagar", p) == "" and sandbox.build_blocker("pagar", p + Vector2(1.91, 0)) == "":
			site = p
			break
	check(site != Vector2.INF, "T11 tanah lapang tersedia")
	if site == Vector2.INF:
		return
	me.wood = 12
	me.fatigue = 0.0
	me.pos = site + Vector2(0, 4)
	game._player.global_position = Vector3(me.pos.x, game._world_data.height_at(me.pos.x, me.pos.y), me.pos.y)
	sandbox._build_structure("bangun-pagar", me, Vector2.UP, site)
	game._player._facing = PI
	hud._toggle_sheet("Bangun")
	game._refresh_lock_context(me)
	await settle()
	Ui.tap(Ui.cell(hud, "bangun-pagar"))
	await settle()
	var target := site + Vector2(1.68, 0.2)
	var rig = game._camera_rig
	var aim: Vector2 = rig._camera.unproject_position(Vector3(target.x,
		game._world_data.height_at(target.x, target.y), target.y))
	var start := aim + Vector2(90, 35)
	var yaw: float = rig.yaw
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = start
	root.push_input(down, true)
	var motion := InputEventMouseMotion.new()
	motion.position = aim
	motion.relative = aim - start
	root.push_input(motion, true)
	down.pressed = false
	down.position = aim
	root.push_input(down, true)
	check(is_equal_approx(rig.yaw, yaw) and sandbox.has_spot_override
		and sandbox.spot_override.distance_to(target) < 0.8, "T11 seret mouse tanpa memutar kamera")
	sandbox.has_spot_override = false
	Ui.touch(root, start, true)
	game._tap_time -= 1000
	game._process(0)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = aim
	drag.relative = aim - start
	root.push_input(drag, true)
	Ui.touch(root, aim, false)
	check(sandbox.has_spot_override and sandbox.spot_override.distance_to(target) < 0.8,
		"T11 seret jari lebih dari satu detik")
	game._update_marker_and_ghost()
	var approved := site + Vector2(1.91, 0)
	var ghost: Vector3 = game._fx._ghost.position
	check(Vector2(ghost.x, ghost.z).is_equal_approx(approved), "T11 bayangan menempel sambungan")
	Ui.tap(hud._pause_btn)
	await settle()
	check(game._modal_open() and hud._panel.visible and not hud._sheet.visible, "T11 jeda saat pasang")
	hud._close_panel()
	await settle()
	Ui.tap(hud._actions.confirm_btn)
	check(game._work.active and game._work.cfg.at.is_equal_approx(approved), "T11 Pasang membawa titik utuh")
	game._update_work(4.0)
	check(sim.world.buildings.back().pos.is_equal_approx(approved) and me.wood == 8,
		"T11 hasil akhir tepat pada bayangan")
	await settle()
	Ui.tap(hud._actions.cancel_btn)
	check(hud._sheet_open == "" and game._history.states.is_empty() and me.wood == 8,
		"T11 Selesai mengunci hasil pagar satu sumbu")


func test_fence_rotation() -> void:
	root.size = Vector2i(390, 844)
	await settle()
	var sb = game._engine.sandbox
	var site := Vector2(-0.6, 12.4)
	me.pos = Vector2(0, 10)
	game._player.global_position = Vector3(0, game._world_data.height_at(0, 10), 10)
	me.fatigue = 0
	me.wood = 6
	var count: int = sim.world.buildings.size()
	hud._toggle_sheet("Bangun")
	sb.has_spot_override = true
	sb.spot_override = me.pos + Vector2(0, 9)
	game._refresh_lock_context(me)
	await settle()
	Ui.tap(Ui.cell(hud, "bangun-pagar"))
	await settle()
	var sheet = hud._actions
	check(sheet.rotate_btn.is_visible_in_tree() and sheet.confirm_btn.disabled,
		"Pagar tetap bisa digeser dari titik terlalu jauh")
	var vp := root.get_visible_rect()
	var turn: Rect2 = sheet.rotate_btn.get_global_rect()
	check(vp.encloses(turn) and vp.encloses(sheet.confirm_btn.get_global_rect())
		and not turn.intersects(sheet.confirm_btn.get_global_rect())
		and not turn.intersects(sheet.cancel_btn.get_global_rect()), "Kontrol pagar muat di portrait")
	Ui.tap(sheet.rotate_btn)
	Ui.tap(sheet.confirm_btn)
	check(sb.fence_vertical and not game._work.active and me.wood == 6,
		"Putar di titik ilegal tanpa biaya")
	Ui.tap(sheet.cancel_btn)
	check(not hud._previews["bangun-pagar"].fence_vertical, "Katalog langsung kembali ke 0°")
	await settle()
	check(not sb.fence_vertical and me.wood == 6 and sim.world.buildings.size() == count,
		"Batal mereset orientasi tanpa membangun")
	sb.spot_override = site
	game._refresh_lock_context(me)
	Ui.tap(Ui.cell(hud, "bangun-pagar"))
	await settle()
	Ui.touch(root, turn.get_center(), true)
	game._refresh_lock_context(me)
	Ui.touch(root, turn.get_center(), false)
	check(sheet.confirm_btn.get_meta("preview").fence_vertical, "Putar mengalahkan pembaruan saat tahan")
	check(is_equal_approx(game._fx._ghost_fence.rotation.y, PI / 2)
		and not sheet.confirm_btn.disabled, "Bayangan pagar berputar sebelum dipasang")
	Ui.tap(sheet.confirm_btn)
	check(game._work.active and me.wood == 6, "Pasang menunggu akhir kerja")
	game._update_work(4.0)
	var rec = sim.world.buildings.back()
	check(rec.pos.is_equal_approx(site) and rec.fence_vertical and me.wood == 4
		and is_equal_approx(game._dynamic_nodes[rec.building_id].rotation.y, PI / 2),
		"Pagar dan collider mengikuti bayangan, dua kayu sekali")
	var restored = SimState.restore(sim.to_dict(0), game._world.occupied)
	check(restored.building_by_id(rec.building_id).fence_vertical, "Orientasi bertahan setelah muat")
	sb.fence_vertical = true
	check(sb.snap_spot("pagar", site + Vector2(0, 2)).is_equal_approx(site + Vector2(0, 1.91)),
		"Sambungan lurus mengikuti sumbu Z")
	sb.fence_vertical = false
	check(sb.build_blocker("pagar", site + Vector2(0.9, 0.9)) != "",
		"Persilangan dua tapak ditolak")
	var corner := site + Vector2(1.135, -0.775)
	check(sb.snap_spot("pagar", site + Vector2(1.2, -0.8)).is_equal_approx(corner),
		"Siku menempel tepi luar pagar")
