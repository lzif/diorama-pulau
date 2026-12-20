extends SceneTree
## Mobile Vulkan, --fixed-fps 30, data baru, -- /direktori/hasil.
## Fixture kebutuhan terkendali; janji/barter/pemberian/tenggat memakai sim asli.

const Ui = preload("res://tests/ui_tools.gd")
const Fixture = preload("res://tests/promise_ui_fixture.gd")


func _initialize() -> void:
	_run.call_deferred()


func _capture(out: String, name: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("VIEW ", name, " ", root.size, " ", error_string(err))
	if err != OK:
		quit(1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() \
			or not DirAccess.get_files_at(OS.get_user_data_dir()).is_empty():
		push_error("Pakai direktori data baru dan direktori hasil absolut.")
		quit(1)
		return
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 10:
		await process_frame
	var near = Fixture.prepare(game)
	var me = game._sim.player()
	var hud = game._hud
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	var rig = game._camera_rig
	rig.yaw = -0.72
	rig.zoom_t = 1.0
	rig.set_preset("karakter")
	rig._process(1.0)
	game._apply_time()
	var npc = game._npc_nodes[near.person_id]
	npc.global_position = Vector3(near.pos.x,
		game._world_data.height_at(near.pos.x, near.pos.y), near.pos.y)
	hud._toast.text = ""
	hud._toast_bg.hide()
	hud._toast.hide()
	await Fixture.refresh(game, near)
	for idx in [0, 1, 2]:
		hud.ui_scale_idx = idx
		hud._apply_settings(false)
		await Fixture.refresh(game, near)
		await _capture(out, "tawaran-" + hud.UI_NAMES[idx].to_lower())
	hud.ui_scale_idx = 1
	hud._apply_settings(false)
	hud.open_target()
	await _capture(out, "kartu-janji")
	hud._close_sheet()
	game._on_hud_action("janji-pangan", near.person_id, -1, near.village)
	await Fixture.refresh(game, near)
	for idx in [0, 1, 2]:
		hud.ui_scale_idx = idx
		hud._apply_settings(false)
		await Fixture.refresh(game, near)
		await _capture(out, "janji-aktif-" + hud.UI_NAMES[idx].to_lower())
	hud.set_guide("Bantu Kerja di ladang atau beli pangan di pasar. Makan lewat Jeda → Diri.")
	await _capture(out, "janji-dan-panduan")
	hud.set_guide("")
	hud.ui_scale_idx = 1
	hud._apply_settings(false)
	# Beli bekal dari stok nyata, lalu pulang ke penerima.
	var at: Vector2 = me.pos
	var stall = game._sim.world.find_kind("pasar", "A")
	me.pos = stall.pos + Vector2(stall.radius + 1, 0)
	game._engine.do_action("beli-pangan", -1, stall.building_id)
	me.pos = at
	await Fixture.refresh(game, near)
	hud.open_target()
	await _capture(out, "kartu-tepati")
	hud._close_sheet()
	hud._toast.text = ""
	hud._toast_queue.clear()
	game._on_hud_action("beri-makanan", near.person_id, -1, near.village)
	game._fx.hold_transfer_mid()
	game._fx._process(0)
	await Fixture.refresh(game, near)
	await _capture(out, "janji-ditepati")
	game._fx._hold_transfer = false
	game._fx._process(3)
	# Cabang ingkar sesudah jeda harian, tanpa tombol batal janji.
	game._engine._advance(1440)
	near = Fixture.prepare(game)
	await Fixture.refresh(game, near)
	game._engine.do_action("janji-pangan", near.person_id)
	game._engine._advance(360)
	await Fixture.refresh(game, near)
	game._on_panel_requested("Kronik")
	hud._open_panel("Kronik")
	await _capture(out, "kronik-janji")
	await Ui.release_scene(game)
	quit()
