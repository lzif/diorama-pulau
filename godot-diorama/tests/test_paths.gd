extends SceneTree
## Godot --headless -s tests/test_paths.gd. Untuk bukti visual, gunakan
## Vulkan Mobile 390×844 --fixed-fps 30 dan -- /direktori/hasil.
const State = preload("res://scripts/sim/sim_state.gd")
const EngineSim = preload("res://scripts/sim/sim_engine.gd")
const Ui = preload("res://tests/ui_tools.gd")
const Sync = preload("res://scripts/world_sync.gd")
const CROSS := Vector2(-10, 46)
const WEST := CROSS + Vector2.LEFT * 5
const EAST := CROSS + Vector2.RIGHT * 5
var failures := 0
var passes := 0
var g
var sheet
var me
var world
var engine


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func shot(key: String) -> void:
	g._update_marker_and_ghost()
	await settle()
	if OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	var path := OS.get_cmdline_user_args()[0].path_join(key + ".png")
	check(root.get_texture().get_image().save_png(path) == OK, key)
	await process_frame


func stand(pos: Vector2, yaw := 0.0) -> void:
	me.pos = pos
	g._player._facing = yaw + PI
	g._player._parts.root.rotation.y = yaw + PI
	g._player.position = Vector3(pos.x, world.walk_height(pos), pos.y)
	var rig = g._camera_rig
	rig.set_preset("karakter")
	rig.yaw = yaw
	rig.pitch_extra = 0.35
	rig._process(1)
	g._refresh_lock_context(me)


func choose(kind: String, pos: Vector2) -> void:
	g._hud._toggle_sheet("Bangun")
	var button := Ui.cell(g._hud, "bangun-" + kind)
	await settle()
	if kind == "jalan":
		await shot("00-katalog")
	Ui.tap(button)
	g._camera_rig.pitch_extra = 0.39
	g._camera_rig._process(1)
	await settle()
	var at := Vector3(pos.x, maxf(0, world.height_at(pos.x, pos.y)), pos.y)
	var point: Vector2 = g._camera_rig._camera.unproject_position(at)
	Ui.touch(root, point, true)
	Ui.touch(root, point, false)
	await settle()
	check(sheet.confirming == "bangun-" + kind and not sheet.confirm_btn.disabled
		and g._last_previews[sheet.confirming].at.distance_to(pos) < 0.04,
		"sentuhan " + kind + " " + sheet._build_detail.text)


func install() -> void:
	Ui.tap(sheet.confirm_btn)
	check(g._work.active, "Pasang memulai kerja")
	g._update_work(5)
	await settle()
	check(sheet.receipt, "pemasangan tercatat")


func _run() -> void:
	root.size = Vector2i(390, 844)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._process(0)
	g._player.set_physics_process(false)
	g._camera_rig.set_process(false)
	g._sim.onboarding_stage = 99
	g._hud.set_guide("")
	engine = g._engine
	world = g._world_data
	me = g._sim.player()
	sheet = g._hud._actions
	me.wood = 40
	me.fatigue = 0
	stand(WEST, -PI / 2)
	check(world.buildings.size() == 204 and world.buildings[149].pos.distance_to(Vector2(23.94703, -36.47314)) < 0.001,
		"ceruk mempertahankan ID dan letak batu pertama")
	var nav = engine.nav
	var sb = engine.sandbox
	check(nav.is_solid_at(CROSS) and not nav._clear_line(WEST, EAST), "air memutus lintasan")
	check("air" in sb.build_blocker("jalan", CROSS), "tolak jalan di air")
	check("air" in sb.build_blocker("jembatan", CROSS + Vector2.LEFT * 4), "tolak dek di tanah")
	await choose("jembatan", CROSS)
	await shot("01-dek")
	Ui.tap(sheet.rotate_btn)
	check(sheet.confirm_btn.disabled and "darat" in sheet._build_detail.text, "ujung di air ditolak")
	await shot("02-tolak")
	Ui.tap(sheet.rotate_btn)
	await install()
	if not sheet.receipt:
		quit(1)
		return
	var bridge = world.buildings.back()
	check(me.wood == 32 and g._sim.tick_count == 75 and me.fatigue >= 8, "biaya jembatan")
	check(not nav.is_solid_at(CROSS) and nav.is_solid_at(CROSS + Vector2.DOWN * 1.5)
		and nav._clear_line(WEST, EAST), "hanya dek membuka air")
	Ui.tap(sheet.undo_btn)
	check(nav.is_solid_at(CROSS) and me.wood == 40, "urung menutup air")
	Ui.tap(sheet.redo_btn)
	check(not nav.is_solid_at(CROSS) and me.wood == 32, "ulang membuka dek")
	Ui.tap(sheet.cancel_btn)
	g._fx._process(5)
	stand(WEST, -1.37)
	var npc = g._sim.persons[1]
	npc.pos = EAST
	engine._route(npc, WEST)
	var crossed := false
	for i in 18:
		if npc.pos == WEST:
			break
		engine._move_person(npc)
		if not crossed and npc.pos.distance_to(CROSS) < 0.65:
			crossed = true
			check(not engine.resolver.resolve("hancurkan", -1, bridge.building_id).ok, "lindungi penyeberang")
			g._npc_nodes[npc.person_id].position = Vector3(npc.pos.x, world.walk_height(npc.pos), npc.pos.y)
			await shot("03-menyeberang")
	check(crossed and npc.pos == WEST, "warga berjalan melintasi dek sampai tepi lain")
	if DisplayServer.get_name() == "headless":
		await _walk()
	npc.pos = Vector2(-21, -7)
	stand(Vector2(-4, 18))
	await choose("jalan", Vector2(-4, 14))
	await shot("04-jalan")
	await install()
	check(world.walk_speed(Vector2(-4, 14)) == 1.5 and me.wood == 31 and g._sim.tick_count == 85,
		"jalan menambah kecepatan, biaya 1 kayu 10 menit")
	Ui.tap(sheet.undo_btn)
	check(world.roads.is_empty() and me.wood == 32, "urung jalan")
	Ui.tap(sheet.redo_btn)
	check(world.roads.size() == 1 and me.wood == 31, "ulang jalan")
	if DisplayServer.get_name() == "headless":
		var player = g._player
		player.set_physics_process(false)
		player.position = Vector3(-4, world.height_at(-4, 14), 14)
		player.camera_yaw = 0
		player.joystick_vector = Vector2.RIGHT
		player._physics_process(1.0 / 60)
		check(player.velocity.x > player.SPEED * 1.4, "kecepatan pemain di jalan")
		player.joystick_vector = Vector2.ZERO
		player.velocity = Vector3.ZERO
		stand(me.pos)
	check("jalan" in sb.build_blocker("jalan", Vector2(-4, 14)), "tolak ruas ganda")
	check(not engine.resolver.resolve("tanah-turun", -1, -1, Vector2.UP).ok, "lindungi tanah di bawah jalan")
	Ui.tap(sheet.cancel_btn)
	for p in [Vector2(-6, 14), Vector2(-2, 14), Vector2(-4, 16), Vector2(-4, 12), Vector2(0, 14), Vector2(0, 16)]:
		sb.place_point(p)
		engine.do_action("bangun-jalan")
		check(engine.last_result.ok, "sambung %s %s" % [p, engine.last_result.text])
	g._sync_dynamic_structures()
	check(world.connections(Vector2(-4, 14)) == 15 and world.connections(Vector2(0, 14)) == 6,
		"simpang empat dan belokan")
	g._fx._process(5)
	stand(Vector2(-3, 19.2), -0.14)
	g._camera_rig._zoom_goal = 0.91
	g._camera_rig._process(1)
	await shot("05-simpang")
	await choose("lentera", Vector2(-2.4, 15.6))
	await shot("06-lentera")
	await install()
	Ui.tap(sheet.cancel_btn)
	g._fx._process(5)
	var lamp = world.buildings.back()
	var light = g._dynamic_nodes[lamp.building_id].get_meta("light")
	check(not light.visible and not world.sheltered(me.pos, 720), "padam siang")
	stand(Vector2(-4, 17.6))
	g._set_time_preset("malam")
	g._time_current = g._time_target.duplicate()
	g._apply_time()
	Sync.drive_engines(g._dynamic_nodes, g._sim, 0)
	var before: float = me.fatigue
	engine._player_needs()
	check(light.visible and not world.sheltered(me.pos + Vector2.DOWN * 5, 1260)
		and is_equal_approx(me.fatigue - before, 0.035), "nyala malam dan lelah separuh dalam 4 m")
	await shot("07-malam")
	npc.pos = me.pos
	var tired: float = npc.fatigue
	engine._update_needs(npc, 1)
	check(is_equal_approx(npc.fatigue - tired, 0.0375), "warga terjaga juga mendapat manfaat lentera")
	var restored = State.restore(g._sim.to_dict(0), g._world.occupied)
	var resumed := EngineSim.new(restored)
	check(resumed.nav._clear_line(WEST, EAST) and restored.world.sheltered(me.pos, 1260)
		and restored.world.roads.size() == world.roads.size(), "rute, lampu dan jalan kembali setelah muat")
	g._set_time_preset("pagi")
	g._time_current = g._time_target.duplicate()
	g._apply_time()
	Sync.drive_engines(g._dynamic_nodes, g._sim, 0)
	await _library()
	_routing()
	_cutoff()
	await Ui.release_scene(g)
	print("JALUR: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)


func _walk() -> void:
	var player = g._player
	player.camera_yaw = 0
	player.joystick_vector = Vector2.RIGHT
	var on_deck := false
	for i in 100:
		await physics_frame
		player._physics_process(1.0 / 60)
		if absf(player.position.x - CROSS.x) < 0.4 and player.is_on_floor() and player.position.y > 0.6:
			on_deck = true
		if player.position.x >= EAST.x:
			break
	check(on_deck and player.position.x >= EAST.x, "CharacterBody3D menapak dan tiba " + str(player.position))
	player.joystick_vector = Vector2.ZERO


func _library() -> void:
	var panel = sheet.templates
	g._hud._toggle_sheet("Bangun")
	for label in ["Lampu tikungan", "Menara utara", "Pagar tepi sungai", "Rumah petani"]:
		var kind: String = ["lentera", "menara", "pagar", "rumah"][panel.library.entries.size()]
		panel.name_draft({"kind": kind, "turns": 0, "spans": [[1.9, 0]] if kind == "pagar" else []})
		panel._name.text = label
		panel._save()
	g._camera_rig.yaw = -0.3
	g._camera_rig._process(1)
	panel.browse()
	await shot("08-pustaka")
	check(panel.library.entries.size() == 4 and sheet.panel.get_global_rect().size.y < root.get_visible_rect().size.y * 0.35, "simpan dan panel ringkas")
	Ui.tap(panel.get_child(-1).get_child(-1))
	await settle()
	check(panel.page == 1, "lanjut halaman")
	Ui.tap(panel.get_child(1).get_child(1))
	await settle()
	Ui.tap(panel.get_child(-1).get_child(-1))
	await settle()
	check(panel.library.entries.size() == 3 and panel.page == 0, "hapus dan kembali halaman")
	Ui.tap(panel.get_child(1).get_child(0))
	check(sheet.confirming == "bangun-rumah", "pakai template")


func _routing() -> void:
	var sim = State.create([])
	var e := EngineSim.new(sim)
	var p = sim.persons[1]
	for x in range(-6, 7, 2):
		e.sandbox._add_structure("jalan", "jalan", sim.player(), Vector2(x, 0), Vector2.ZERO)
	e.nav.build(sim.world)
	var route := e.nav.find_path(Vector2(-6, 1.5), Vector2(6, 1.5))
	check(route.any(func(point): return absf(point.y) <= 0.5), "A* memilih jalan sedikit memutar")
	p.pos = Vector2(-4, 0)
	e._route(p, Vector2(4, 0))
	e._move_person(p)
	check(p.pos.x > -2.9, "warga lebih cepat di jalan")


func _cutoff() -> void:
	var sim = State.create([])
	var w = sim.world
	w.heights.fill(1)
	for i in w.GRID:
		w.heights[i * w.GRID + floori(w.GRID / 2.0)] = -2
	var e := EngineSim.new(sim)
	var start := Vector2(-4, 0)
	var end := Vector2(4, 0)
	sim.player().pos = start
	sim.player().wood = 7
	e.sandbox.place_point(Vector2.ZERO)
	e.do_action("bangun-jembatan")
	check(not e.last_result.ok and sim.player().wood == 7 and sim.tick_count == 0, "kurang kayu tanpa debit")
	sim.player().wood = 8
	check(e.nav.find_path(start, end) == [start], "air penuh memutus dua daratan")
	e.do_action("bangun-jembatan")
	check(e.last_result.ok and e.nav.find_path(start, end).back() == end,
		"jembatan menyambung dua daratan yang terputus")
	e.do_action("hancurkan", -1, w.bridges[0].building_id)
	check(e.last_result.ok and e.nav.find_path(start, end) == [start], "bongkar menutup rute lagi")
	var old = State.WorldData.new()
	old.prepare_inlet({"buildings": [{"kind": "pagar", "x": -10, "z": 46}]})
	check(old.height_at(-10, 46) > 0.35, "tanah save lama yang sudah dibangun tetap utuh")
