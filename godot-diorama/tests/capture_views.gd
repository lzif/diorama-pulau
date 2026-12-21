extends SceneTree
## Jalankan dengan renderer Mobile, --fixed-fps 30 dan direktori data baru.
## --script tests/capture_views.gd -- /path/absolut/hasil
## Simpan juga keadaan HUD jelajah, jeda, lembar sasaran dan mode.

const Ui = preload("res://tests/ui_tools.gd")
const WorldSync = preload("res://scripts/world_sync.gd")
const Decor = preload("res://scripts/world_decor.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() \
			or DirAccess.dir_exists_absolute(OS.get_user_data_dir() + "/saves") \
			or not DirAccess.get_files_at(OS.get_user_data_dir()).is_empty():
		push_error("Pakai direktori data baru dan sertakan direktori output absolut.")
		quit(1)
		return
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game._sim.onboarding_stage = 99
	game._hud.set_guide("")
	print("LAYOUT SHA256 ", JSON.stringify(game._world.occupied).sha256_text())
	for i in 10:
		await process_frame
	# Bekukan pose, simulasi, dan interpolasi. Hanya langit dan kamera yang berganti.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game._hud._toast.text = ""
	game._hud._toast_bg.hide()
	game._hud._toast.hide()
	var rig = game._camera_rig
	if args.size() > 1 and args[1] == "risiko":
		game._sim.day = 15
		game._engine.festival._new_day()
		game._sim.field_by_village.A = 86.0
		game._sim.minute_of_day = 490.0
		game._hud.set_festival_active(true)
		await _risk_views(game, out, rig)
		await Ui.release_scene(game)
		quit()
		return
	if args.size() > 1 and args[1] == "matriks":
		await _matrix_views(game, out, rig)
		await Ui.release_scene(game)
		quit()
		return
	for preset in ["pagi", "senja", "malam"]:
		game._set_time_preset(preset)
		game._time_current = game._time_target.duplicate()
		game._apply_time()
		game._hud_acc = 1.0
		game._tick_sim(0.0)
		for view in ["karakter", "dewa"]:
			game._hud.set_dewa(view == "dewa")
			rig.yaw = -0.72 if view == "karakter" else -0.75
			rig.pitch_extra = 0.0
			rig.zoom_t = 1.0 if view == "karakter" else 0.0
			rig.set_preset(view)
			rig._process(1.0)
			game._apply_time()
			await _capture(out, view + "-" + preset, rig._camera)
	# Orang yang menyapa di dunia baru dan biaya tindakan asli.
	game._hud.set_dewa(false)
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	rig.yaw = -0.72
	rig.zoom_t = 1.0
	rig.set_preset("karakter")
	rig._process(1.0)
	game._apply_time()
	game._hud_acc = 1.0
	game._tick_sim(0)
	game._sim.onboarding_stage = 0
	game._update_onboarding(game._sim.player())
	await _capture(out, "panduan", rig._camera)
	game._sim.onboarding_stage = 99
	game._update_onboarding(game._sim.player())
	await _capture(out, "interaksi", rig._camera)
	game._hud.open_target()
	await _capture(out, "lembar-sasaran", rig._camera)
	game._hud._close_sheet()
	for tab in ["Jeda", "Semua fitur", "Pengaturan", "Kronik", "Faksi", "Gelar"]:
		game._hud._open_panel(tab)
		await _capture(out, tab.to_lower().replace(" ", "-"), rig._camera)
	game._hud._close_panel()
	for mode in ["Bangun", "Kuasa"]:
		game._hud._toggle_sheet(mode)
		game._update_marker_and_ghost()
		await _capture(out, mode.to_lower(), rig._camera)
		if mode == "Bangun":
			var ground := Ui.cell(game._hud, "tanah-naik")
			if ground != null and not ground.disabled:
				ground.pressed.emit()
				game._update_marker_and_ghost()
				await _capture(out, "konfirmasi-bangun", rig._camera)
		else:
			game._hud._actions.change_page(1)
			await _capture(out, "kuasa-lanjut", rig._camera)
		game._hud._close_sheet()
	game._set_time_preset("malam")
	game._time_current = game._time_target.duplicate()
	# Sudut tambahan tanpa HUD, menghadap fasad kedua kutub cahaya.
	game._hud.hide()
	rig.zoom_t = 1.0
	game._apply_time()
	for pair in [["kuil", Vector3(4, 5, 11)], ["bengkel", Vector3(-6, 4, -8)]]:
		var b = game._sim.world.find_kind(pair[0], "A")
		var at := Vector3(b.pos.x, game._world_data.height_at(b.pos.x, b.pos.y) + 2.0, b.pos.y)
		rig._camera.global_position = at + pair[1]
		rig._camera.look_at(at)
		await _capture(out, pair[0], rig._camera)
	await _matrix_views(game, out, rig)
	await _market_views(game, out, rig._camera)
	await _risk_views(game, out, rig)
	await Ui.release_scene(game)
	quit()


## Matriks wajib tiap APK: semua mode dan kondisi utama.
func _matrix_views(game, out: String, rig) -> void:
	var hud = game._hud
	var sim = game._sim
	var me = sim.player()
	hud.show()
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	rig.yaw = -0.72
	rig.zoom_t = 1.0
	rig.set_preset("karakter")
	rig._process(1.0)
	game._apply_time()
	game._lock_kind = "lahan"
	game._lock_person_id = -1
	game._lock_building_id = -1
	game._lock_label = "Lahan"
	hud.set_context_kind("lahan", "Lahan")
	game._refresh_lock_context(me)
	game._update_marker_and_ghost()
	await _capture(out, "matriks-eksplorasi", rig._camera)
	# Interaksi warga terdekat.
	var near = game._engine.nearest_person(me.pos, 30.0)
	if near != null:
		game._lock_person(near)
		hud.set_context_kind(game._lock_kind, game._lock_label)
		game._refresh_lock_context(me)
		game._update_marker_and_ghost()
		await _capture(out, "matriks-interaksi-warga", rig._camera)
	# Benda jauh lalu dekat: pohon.
	var tree = null
	for b in sim.world.buildings:
		if b.kind in ["pohon", "pohon-tanam"] and b.condition > 0:
			tree = b
			break
	if tree != null:
		game._lock_building(tree)
		hud.set_context_kind(game._lock_kind, game._lock_label)
		game._refresh_lock_context(me)
		game._update_marker_and_ghost()
		await _capture(out, "matriks-benda-jauh", rig._camera)
		rig.yaw = 0.22
		me.pos = tree.pos + Vector2(2.1, 0)
		game._player.global_position = Vector3(me.pos.x,
			game._world_data.height_at(me.pos.x, me.pos.y) + 0.1, me.pos.y)
		rig._process(1.0)
		game._refresh_lock_context(me)
		game._update_marker_and_ghost()
		await _capture(out, "matriks-benda-dekat", rig._camera)
		game._player.start_work("kapak", tree.pos)
		game._player.work_phase_hold = true
		game._player._work_phase = 0.62
		game._player._animate_work(0.0)
		await _capture(out, "matriks-tebang-kapak", rig._camera)
		game._player.work_phase_hold = false
		game._player.stop_work()
	# Bangun: ghost valid, tidak valid, bersebelahan pagar.
	me.wood = 20
	me.fatigue = 0
	var home: Vector2 = me.pos
	var best_d := 999.0
	for x in range(-24, 25, 2):
		for y in range(-24, 25, 2):
			var cand := Vector2(x, y)
			if cand.distance_to(home) < best_d \
					and game._engine.sandbox.build_blocker("pagar", cand + Vector2(-2.4, 0)) == "" \
					and game._engine.sandbox.build_blocker("pagar", cand + Vector2(-4.31, 0)) == "":
				best_d = cand.distance_to(home)
				me.pos = cand
	game._player.global_position = Vector3(me.pos.x,
		game._world_data.height_at(me.pos.x, me.pos.y) + 0.1, me.pos.y)
	rig._process(1.0)
	hud._toggle_sheet("Bangun")

	game._engine.sandbox.spot_override = me.pos + Vector2(-2.4, 0)
	game._engine.sandbox.has_spot_override = true
	game._update_marker_and_ghost()
	game._refresh_lock_context(me)
	hud._refresh_open_sheet()
	Ui.cell(hud, "bangun-pagar").pressed.emit()
	game._update_marker_and_ghost()
	await _capture(out, "matriks-bangun-valid", rig._camera)
	game._engine.sandbox.spot_override = tree.pos if tree != null else me.pos
	game._update_marker_and_ghost()
	game._refresh_lock_context(me)
	hud._refresh_open_sheet()
	await _capture(out, "matriks-bangun-tidak-valid", rig._camera)
	var before: int = sim.world.buildings.size()
	game._engine.sandbox.spot_override = me.pos + Vector2(-2.4, 0)
	game._engine.sandbox._build_structure("bangun-pagar", me, Vector2(-1, 0))
	game._sync_dynamic_structures()
	game._engine.sandbox.spot_override = me.pos + Vector2(-4.0, 0.2)
	game._update_marker_and_ghost()
	game._refresh_lock_context(me)
	hud._refresh_open_sheet()
	await _capture(out, "matriks-bangun-bersebelahan", rig._camera)
	print("MATRIX fence built=", sim.world.buildings.size() - before)
	hud._close_sheet()
	game._engine.sandbox.has_spot_override = false
	game._update_marker_and_ghost()
	game._update_hud_context(me)
	game._refresh_lock_context(me)
	game._update_onboarding(me)
	game._update_status(me)
	game._update_marker_and_ghost()
	hud._toggle_sheet("Kuasa")
	await _capture(out, "matriks-kuasa", rig._camera)
	hud._close_sheet()
	for tab in ["Jeda", "Pengaturan", "Kronik"]:
		hud._open_panel(tab)
		await _capture(out, "matriks-" + tab.to_lower().replace(" ", "-"), rig._camera)
	hud._close_panel()
	game._set_time_preset("malam")
	game._time_current = game._time_target.duplicate()
	game._apply_time()
	await _capture(out, "matriks-malam", rig._camera)
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	game._apply_time()
	hud.set_dewa(true)
	rig.zoom_t = 0.0
	rig.set_preset("dewa")
	rig._process(1.0)
	await _capture(out, "matriks-dewa", rig._camera)
	hud.set_dewa(false)
	rig.zoom_t = 1.0
	rig.set_preset("karakter")
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	game._apply_time()


func _market_views(game, out: String, cam: Camera3D) -> void:
	var hud = game._hud
	var sim = game._sim
	var me = sim.player()
	var stall = game._world.stalls.front()
	var place = sim.building_by_id(stall.roof.building_id)
	var flag: Transform3D = stall.root.global_transform * Decor.MARKET_FLAG
	var center: Vector3 = stall.root.to_global(Vector3(0, 2.4, 0))
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	game._apply_time()
	# Hadapkan kamera ke panji dan tempatkan badan di samping meja.
	cam.global_position = center + flag.basis.z * 7.5 + Vector3.UP * 1.8
	cam.look_at(center + flag.basis.x * 0.6)
	var pos: Vector3 = center + flag.basis.x * 2.4 + flag.basis.z
	me.pos = Vector2(pos.x, pos.z)
	pos.y = game._world_data.height_at(pos.x, pos.z) + 0.1
	game._player.global_position = pos
	me.food = 4
	me.wood = 2
	sim.field_by_village[place.village] = 24.0
	WorldSync.sync_stalls(game._world, sim)
	# Pisahkan kabar pagar dari hasil barter.
	sim.events.clear()
	hud._toast.text = ""
	hud._toast_queue.clear()
	hud._toast.hide()
	hud._toast_bg.hide()
	game._lock_building(place)
	game._update_marker_and_ghost()
	game._hud_acc = 1.0
	game._tick_sim(0)
	hud.show()
	await _capture(out, "pasar-panji", cam)
	for idx in [0, 2, 1]:
		hud.ui_scale_idx = idx
		hud._apply_settings(false)
		game._update_hud_context(me)
		game._refresh_lock_context(me)
		if idx != 1:
			await _capture(out, "pasar-" + hud.UI_NAMES[idx].to_lower(), cam)
	hud.open_target()
	await _capture(out, "pasar-tawaran", cam)
	hud._close_sheet()
	game._on_hud_action("jual-pangan", -1, place.building_id, place.village)
	game._tick_sim(0)
	game._fx.hold_transfer_mid()
	game._fx._process(0.0)
	await _capture(out, "pasar-barter", cam)
	game._fx._hold_transfer = false
	game._fx._process(2.5)
	sim.day = 15
	game._engine.festival._new_day()
	sim.field_by_village[place.village] = 86.0
	WorldSync.sync_stalls(game._world, sim)
	hud.open_target()
	await _capture(out, "pasar-pesta", cam)
	hud._close_sheet()


func _capture(out: String, key: String, camera: Camera3D) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(out.path_join(key + ".png"))
	print("VIEW ", key, " ", camera.global_position, " draws=",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if err != OK:
		push_error(error_string(err))
		quit(1)


func _risk_views(game, out: String, rig) -> void:
	var hud = game._hud
	var sim = game._sim
	var me = sim.player()
	hud.ui_scale_idx = 2
	hud._apply_settings(false)
	hud._toast.text = ""
	hud._toast_queue.clear()
	hud._toast.hide()
	hud._toast_bg.hide()
	rig.set_preset("karakter")
	for kind in ["rumah", "sumur", "warga"]:
		rig.yaw = 0.3 if kind == "rumah" else -0.75
		if kind == "warga":
			var near = sim.person_by_id(sim.greeter_person_id)
			near.food = 2
			me.pos = near.pos + Vector2(2, 0)
			game._lock_person(near)
		else:
			var place = sim.world.find_kind(kind, "A")
			me.pos = place.pos + Vector2(place.radius + 0.4, 0)
			game._lock_building(place)
		game._player.global_position = Vector3(me.pos.x, game._world_data.height_at(me.pos.x, me.pos.y), me.pos.y)
		rig._process(1.0)
		hud.set_context_kind(game._lock_kind, game._lock_label)
		game._update_marker_and_ghost()
		game._refresh_lock_context(me)
		if kind == "rumah":
			for amount in [0, 1]:
				me.food = amount
				game._refresh_lock_context(me)
				await _capture(out, "tidur-primer-%d" % amount, rig._camera)
				hud._commit_primary()
				await _capture(out, "tidur-biaya-%d" % amount, rig._camera)
				hud._close_sheet()
		else:
			hud.open_target("hancurkan" if kind == "sumur" else "ambil-makanan")
			await _capture(out, "risiko-" + kind, rig._camera)
			hud._close_sheet()
	me.hunger = 95
	me.food = 1
	game._refresh_lock_context(me)
	game._update_onboarding(me)
	game._update_status(me)
	await _capture(out, "lapar-bekal", rig._camera)
	hud._toggle_sheet("Diri")
	await _capture(out, "diri", rig._camera)
	hud._actions.change_page(1)
	await _capture(out, "diri-pesta", rig._camera)
	hud._close_sheet()
	me.food = 0
	game._refresh_lock_context(me)
	game._update_onboarding(me)
	hud._commit_primary()
	await _capture(out, "lapar-lumbung", rig._camera)
	hud._close_sheet()
