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
	for tab in ["Jeda", "Pengaturan", "Kronik", "Debug"]:
		game._hud._open_panel(tab)
		await _capture(out, tab.to_lower(), rig._camera)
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
	await _market_views(game, out, rig._camera)
	await Ui.release_scene(game)
	quit()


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
