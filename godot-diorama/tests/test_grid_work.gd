extends SceneTree
## Uji grid ikon satu layar tanpa scroll, drag kronik, dan
## aksi fisik berdurasi selesai serta batal tanpa biaya.
## Jalankan: godot --headless --path . --script res://tests/test_grid_work.gd

const Ui = preload("res://tests/ui_tools.gd")
const HudScript = preload("res://scripts/hud.gd")
const HudData = preload("res://scripts/hud_data.gd")
const WorkAction = preload("res://scripts/work_action.gd")

var _failures := 0
var _passes := 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		_passes += 1
		print("PASS: ", label, " ", detail)
	else:
		_failures += 1
		print("FAIL: ", label, " ", detail)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	_test_categories()
	await _test_grid_layout()
	await _test_kronik_drag()
	await _test_work_unit()
	await _test_main_integration()
	await _test_exact_person_and_ghost()
	print("GRID WORK: %d PASS %d FAIL" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _test_categories() -> void:
	var build: Array = HudData.category_actions("Bangun", "lahan")
	var powers: Array = HudData.category_actions("Kuasa", "warga")
	var citizen: Array = HudData.category_actions("Lainnya", "warga")
	_check("Bangun dua belas rancangan dan dua perubahan tanah",
		build.size() == 14 and build.has("tanah-naik") and build.has("tanah-turun")
		and not build.has("pompa") and not build.has("hancurkan"))
	_check("Kuasa menjangkau langit, warga, kuil dan makhluk",
		powers.has("kuasa") and powers.has("sembuh") and powers.has("uap")
		and powers.has("ritual") and powers.has("buru"))
	_check("lembar warga mempertahankan seluruh aksi sosial",
		not citizen.has("luruskan") and citizen.has("mengaku")
		and citizen.has("beri-kayu") and citizen.has("bicara"))
	_check("Diri selalu bisa dibuka dari semua sasaran",
		HudData.category_actions("Diri", "lahan") == ["makan", "tidur", "makan-lumbung"]
		and HudData.category_actions("Diri", "warga") == ["makan", "tidur", "makan-lumbung"])


func _sheet_has_scroll(hud) -> bool:
	var stack: Array = [hud._sheet]
	while not stack.is_empty():
		var node = stack.pop_back()
		if node is ScrollContainer:
			return true
		for child in node.get_children():
			stack.append(child)
	return false


func _test_grid_layout() -> void:
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	# Kasus terpadat: festival, pengikut, penyembuh, tuduhan.
	hud.set_context_kind("warga", "Sari · Petani")
	hud.set_festival_active(true)
	hud.set_follower_state("pengikut")
	hud.set_healer_near(true)
	hud.set_dialogue_origin("langsung")
	for sheet in ["Lainnya", "Bangun", "Kuasa", "Diri"]:
		hud._toggle_sheet(sheet)
		var expected: Array = hud._sheet_actions()
		var visited: Array = []
		var fits := true
		for page in ceili(float(expected.size()) / hud._actions._page_size):
			await process_frame
			await process_frame
			var bounds: Rect2 = hud._sheet.get_global_rect()
			var count := 0
			for cell in hud._sheet_list.get_children():
				if not cell.visible:
					continue
				var r: Rect2 = cell.get_global_rect()
				if not bounds.encloses(r) or r.size.x < 64 or r.size.y < 64:
					fits = false
				visited.append(cell.get_meta("action", ""))
				count += 1
			if count < 1 or count > 6 or not root.get_visible_rect().encloses(bounds):
				fits = false
			if visited.size() < expected.size():
				Ui.tap(hud._actions.next_btn)
		_check("seluruh halaman %s muat tanpa gulir atau aksi terpotong" % sheet,
			fits and not _sheet_has_scroll(hud) and visited == expected, str(visited))
		hud._close_sheet()
	# Sel nonaktif menampilkan alasan tanpa mengirim aksi.
	hud.set_festival_active(false)
	hud.set_follower_state("")
	hud.set_healer_near(false)
	hud.set_dialogue_origin("")
	hud.set_context_kind("kuil", "Kuil desa A")
	hud.set_action_previews({"ritual": {"ok": false,
		"label": "Ritual Kuil Desa A",
		"reason": "Butuh 1 makanan untuk sesaji ritual.",
		"desc": "Butuh 1 makanan untuk sesaji ritual.",
		"cost": "1 pangan · 60 mnt", "danger": false,
		"person_id": -1, "building_id": 1, "village": "A"}})
	var picked: Array = []
	hud.game_action.connect(func(a: String, _p: int, _b: int,
			_v: String) -> void: picked.append(a))
	hud._toggle_sheet("Kuasa")
	await process_frame
	var ritual_cell := Ui.cell(hud, "ritual")
	_check("sel ritual pendek ditemukan", ritual_cell != null)
	if ritual_cell != null:
		Ui.tap(ritual_cell)
	_check("sel nonaktif alasan tampil nol aksi",
		picked.is_empty() and hud._sheet.visible and ritual_cell != null
		and ritual_cell.disabled and Ui.text(ritual_cell).contains("Butuh 1"))
	hud._close_sheet()
	hud.queue_free()
	await process_frame


func _test_kronik_drag() -> void:
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	var lines: Array[String] = []
	for i in 80:
		lines.append("Hari %d    Warga mengingat perbuatanmu di desa." % i)
	hud.set_panel_texts("\n\n".join(lines), "Gelar uji", "Faksi uji")
	hud._open_panel("Kronik")
	await process_frame
	await process_frame
	var rect: Rect2 = hud._panel_scroll.get_global_rect()
	var start := rect.position + Vector2(rect.size.x * 0.5, 320)
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = start
	touch.pressed = true
	hud._input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = start + Vector2(0, -180)
	drag.relative = Vector2(0, -180)
	drag.velocity = Vector2(0, -600)
	hud._input(drag)
	var scrolled: int = hud._panel_scroll.scroll_vertical
	var release := InputEventScreenTouch.new()
	release.index = 3
	release.position = drag.position
	release.pressed = false
	hud._input(release)
	_check("drag sentuh kronik menggeser isi", scrolled >= 150,
		str(scrolled))
	_check("isi kronik tidak merebut drag",
		hud._panel_body.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	# Kembali ke Jeda dan buka buku lain melalui tombol yang terlihat.
	Ui.tap(hud._tab_btns["Jeda"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Semua fitur"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Gelar"])
	_check("tab kronik tetap bisa ditap", hud._panel_tab == "Gelar"
		and hud._panel_body.text == "Gelar uji")
	hud.queue_free()
	await process_frame


func _test_work_unit() -> void:
	_check("aksi fisik dikenali, sosial kuasa cepat",
		WorkAction.is_physical("hancurkan")
		and WorkAction.is_physical("bangun-rumah")
		and WorkAction.is_physical("tanah-naik")
		and WorkAction.is_physical("bantu")
		and not WorkAction.is_physical("bicara")
		and not WorkAction.is_physical("kuasa")
		and not WorkAction.is_physical("makan"))
	_check("durasi dan alat nebang",
		WorkAction.duration_for("hancurkan", "pohon") > 3.0
		and WorkAction.tool_for("hancurkan", "pohon") == "kapak"
		and WorkAction.label_for("hancurkan", "", "pohon")
			== "Nebang pohon")
	var work = WorkAction.new()
	root.add_child(work)
	var hits := [0]
	work.hit.connect(func(_at: Vector2) -> void: hits[0] += 1)
	work.begin({"action": "hancurkan", "person_id": -1,
		"building_id": 1, "village": "", "facing": Vector2(0, 1),
		"at": Vector2(0, 20), "target_kind": "pohon",
		"label": "Nebang pohon", "fall_dir": Vector2(0, 1)},
		null, null)
	_check("nebang mulai proxy pohon ada", work.active
		and work._proxy != null)
	var mid: String = work.advance(1.4)
	_check("tengah nebang belum selesai hantaman tercatat",
		mid == "" and work.active and hits[0] >= 2
		and work.progress() > 0.35 and work.progress() < 0.5,
		"hits %d progress %.2f" % [hits[0], work.progress()])
	work.cleanup(true)
	await process_frame
	_check("batal nebang proxy bersih", not work.active
		and work._proxy == null)
	work.begin({"action": "bangun-pagar", "person_id": -1,
		"building_id": -1, "village": "", "facing": Vector2(0, 1),
		"at": Vector2(0, 20), "target_kind": "pagar",
		"label": "Membangun pagar", "fall_dir": Vector2(0, 1)},
		null, null)
	var done: String = work.advance(3.0)
	var again: String = work.advance(1.0)
	_check("bangun selesai tepat sekali", done == "finished"
		and again == "" and not work.active)
	work.cleanup(false)
	work.queue_free()
	await process_frame


func _find_tree(sim, exclude_id: int = -1):
	for b in sim.world.buildings:
		if b.kind == "pohon" and b.condition > 0.0 \
				and b.building_id != exclude_id:
			return b
	return null


func _place_player(main, pos: Vector2, facing: Vector2) -> void:
	var me = main._sim.player()
	me.pos = pos
	main._player.global_position = Vector3(pos.x,
		main._world_data.height_at(pos.x, pos.y) + 0.4, pos.y)
	main._player._facing = atan2(facing.x, facing.y)


func _test_main_integration() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var sim = main._sim
	var me = sim.player()
	me.fatigue = 10.0
	# Nebang selesai: kayu hanya masuk sesudah animasi tuntas.
	var tree = _find_tree(sim)
	_check("pohon uji ada", tree != null)
	if tree == null:
		main.queue_free()
		return
	var wood_before: int = me.wood
	_place_player(main, tree.pos + Vector2(0, 2.3), Vector2(0, -1))
	main._on_game_action("hancurkan", -1, tree.building_id)
	_check("nebang mulai kayu belum masuk pohon masih berdiri",
		main._work.active and me.wood == wood_before
		and tree.condition > 0.0 and main._player.is_working()
		and main._hud._work_panel.visible)
	main._update_work(1.2)
	_check("tengah nebang hasil belum masuk",
		main._work.active and me.wood == wood_before
		and tree.condition > 0.0)
	main._update_work(3.0)
	_check("nebang selesai kayu masuk pohon tumbang",
		not main._work.active and me.wood == wood_before + 1
		and tree.condition <= 0.0
		and not main._player.is_working()
		and not main._hud._work_panel.visible,
		"kayu %d ke %d" % [wood_before, me.wood])
	var sheet = main._hud._actions
	main._build_command("undo")
	_check("urung tebang pohon liar dan mesh", tree.condition > 0.0 and me.wood == wood_before
		and main._builder._hidden_trees.is_empty())
	main._build_command("redo")
	_check("ulangi tebang tanpa kayu ganda", tree.condition <= 0.0 and me.wood == wood_before + 1
		and not main._builder._hidden_trees.is_empty())
	sheet.cancel_btn.pressed.emit()
	# Batal bergerak: nol hasil, nol biaya, pohon pulih.
	var tree2 = _find_tree(sim, tree.building_id)
	wood_before = me.wood
	var fatigue_before: float = me.fatigue
	_place_player(main, tree2.pos + Vector2(0, 2.3), Vector2(0, -1))
	main._on_game_action("hancurkan", -1, tree2.building_id)
	main._update_work(0.8)
	main._hud.joystick_vector = Vector2(0, -1)
	main._update_work(0.1)
	main._hud.joystick_vector = Vector2.ZERO
	_check("gerak membatalkan nebang nol hasil nol biaya",
		not main._work.active and me.wood == wood_before
		and tree2.condition > 0.0
		and absf(me.fatigue - fatigue_before) < 0.01
		and not main._player.is_working())
	# Bangun selesai: biaya kayu hanya dipotong di akhir.
	me.wood = 10
	me.fatigue = 10.0
	var spot := Vector2.ZERO
	var found := false
	for gx in range(-36, 37, 3):
		for gz in range(-36, 37, 3):
			var cand := Vector2(gx, gz)
			if main._engine.sandbox.build_blocker("pagar", cand) == "":
				spot = cand
				found = true
				break
		if found:
			break
	_check("titik bangun uji ada", found, str(spot))
	var buildings_before: int = sim.world.buildings.size()
	_place_player(main, spot - Vector2(0, 2.4), Vector2(0, 1))
	main._on_game_action("bangun-pagar", -1, -1)
	_check("bangun mulai biaya belum dipotong",
		main._work.active and me.wood == 10
		and sim.world.buildings.size() == buildings_before)
	main._update_work(3.0)
	_check("bangun selesai biaya dipotong struktur ada",
		not main._work.active and me.wood == 8
		and sim.world.buildings.size() == buildings_before + 1)
	# Aksi sosial tetap cepat tanpa durasi.
	me.food = 2
	me.hunger = 80.0
	main._on_game_action("makan", -1, -1)
	_check("makan tetap instan", not main._work.active
		and me.food == 1 and me.hunger < 40.0)
	await Ui.release_scene(main)


## Tap warga kedua lalu tekan tombol frame yang sama: nama,
## preview, marker, dan hasil harus orang kedua, bukan lama.
func _test_exact_person_and_ghost() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var sim = main._sim
	var me = sim.player()
	sim.onboarding_stage = 99
	var bimo = null
	var ratri = null
	for person in sim.persons:
		if person.display_name == "Bimo":
			bimo = person
		elif person.display_name == "Ratri":
			ratri = person
	var base = Vector2(-21, -7)
	_place_player(main, base + Vector2(0, 4.0), Vector2(0, -1))
	me.pos = base + Vector2(0, 4.0)
	bimo.pos = base + Vector2(-1.6, 1.8)
	ratri.pos = base + Vector2(1.6, 1.8)
	for person in [bimo, ratri]:
		person.target = person.pos
		person.path.clear()
		person.busy_until_tick = sim.tick_count + 100000
		var node = main._npc_nodes[person.person_id]
		node.global_position = Vector3(person.pos.x,
			main._world_data.height_at(person.pos.x, person.pos.y),
			person.pos.y)
		node._snap_from = person.pos
		node._snap_to = person.pos
		node._snap_t = 1.0
	main._camera_rig.yaw = 0.0
	main._camera_rig.zoom_t = 1.0
	main._camera_rig.set_preset("karakter")
	main._camera_rig._smooth_target = main._player.global_position \
		+ Vector3(0, 1.35, 0)
	main._camera_rig._smooth_dist = 9.5
	await process_frame
	await process_frame
	var cam = main._camera_rig._camera as Camera3D
	var ratri_node = main._npc_nodes[ratri.person_id]
	var screen = cam.unproject_position(
		ratri_node.global_position + Vector3(0, 1.1, 0))
	main._lock_person_id = bimo.person_id
	main._lock_kind = "warga"
	main._refresh_lock_context(me)
	main._tap_select(screen)
	_check("tap Ratri lock dan preview langsung pindah",
		main._lock_person_id == ratri.person_id
		and int(main._last_previews["bicara"]["person_id"])
			== ratri.person_id
		and main._hud._sheet.visible and main._hud._actions.title.text.contains("Ratri"),
		main._hud._primary_btn.text)
	var body: Vector3 = ratri_node.global_position + Vector3.UP * 1.1
	# Bingkai digeser h_offset, mode proyeksi tidak diganti:
	# set_frustum sinkron dicurigai force close Vulkan HP.
	_check("lembar menggeser bingkai tanpa frustum",
		cam.projection == Camera3D.PROJECTION_PERSPECTIVE
		and cam.h_offset != 0.0)
	main._hud._close_sheet()
	_check("bingkai pulih persis sesudah tutup",
		cam.h_offset == 0.0
		and cam.unproject_position(body).is_equal_approx(screen))
	# Sejak panel Interaksi, tombol primer lama tersembunyi. Pakai
	# tombol Bicara yang sudah terikat pada frame penutupan lembar.
	var talk: Button = main._hud._primary_btn
	_check("tombol cepat Bicara milik Ratri", talk.is_visible_in_tree()
		and talk.get_meta("action") == "bicara" and talk.text.contains("Ratri"))
	talk.pressed.emit()
	_check("Bicara frame sama hasil dari Ratri",
		int(main._engine.last_result.get("person_id", -1)) == ratri.person_id
		and String(main._engine.last_result["text"]).contains("Ratri"))
	await process_frame
	var marker_pos = main._fx._marker.global_position
	_check("marker mengikuti badan Ratri",
		Vector2(marker_pos.x, marker_pos.z).distance_to(ratri.pos) < 0.6,
		str(marker_pos))
	# Beri lewat nama sesudah tap ulang juga tepat orang.
	me.food = 1
	bimo.food = 0
	ratri.food = 0
	main._lock_person_id = bimo.person_id
	main._refresh_lock_context(me)
	main._tap_select(screen)
	await process_frame
	var beri_cell := Ui.cell(main._hud, "beri-makanan")
	_check("sel Beri Pangan di lembar warga ada", beri_cell != null)
	if beri_cell != null:
		beri_cell.pressed.emit()
	_check("Beri frame sama masuk tas Ratri bukan Bimo",
		ratri.food == 1 and bimo.food == 0 and me.food == 0)
	# Ghost Bangun mengikuti kind dan radius sebenarnya.
	main._sheet_open = "Bangun"
	main._ghost_build_kind = "rumah"
	main._update_marker_and_ghost()
	_check("ghost Bangun rumah radius 2,2 bukan peti",
		main._fx.ghost_kind == "rumah"
		and absf(main._fx.ghost_radius - 2.2) < 0.001
		and main._fx._model.visible and not main._fx._ghost_box.visible)
	main._ghost_build_kind = "tanah-naik"
	main._lock_kind = "lahan"
	main._update_marker_and_ghost()
	_check("ghost tanah mengikuti pilihan Bangun",
		main._fx.ghost_kind == ""
		and absf(main._fx.ghost_radius - 1.6) < 0.001)
	main._sheet_open = ""
	# Onboarding tidak mati lewat jam 12, snooze sesi saja.
	sim.onboarding_stage = 0
	sim.onboarding_done = {}
	sim.day = 2
	sim.minute_of_day = 800.0
	main._guide_snoozed = false
	main._update_onboarding(me)
	_check("panduan tetap hidup hari kedua lewat tengah hari",
		sim.onboarding_stage == 0
		and main._hud._guide_label.text != "")
	main._guide_snoozed = true
	main._update_onboarding(me)
	_check("abaikan hanya snooze sesi milestone tetap",
		sim.onboarding_stage == 0
		and main._hud._guide_label.text == "")
	main._guide_snoozed = false
	main._advance_onboarding("tidur")
	_check("tidur pertama tidak mematikan milestone lain",
		bool(sim.onboarding_done.get("tidur", false))
		and sim.onboarding_stage == 0)
	main._advance_onboarding("bicara")
	main._advance_onboarding("bantu")
	main._advance_onboarding("makan")
	_check("milestone dasar selesai lanjut ke pasar atau dunia",
		sim.onboarding_stage in [2, 3])
	# Upah pasti hilang tengah animasi: batal nol biaya.
	var pasar = sim.world.find_kind("pasar", "A")
	sim.field_by_village["A"] = 68.0
	me.food = 0
	me.fatigue = 0.0
	_place_player(main, pasar.pos + Vector2(pasar.radius + 1.0, 0),
		Vector2(0, 1))
	me.pos = pasar.pos + Vector2(pasar.radius + 1.0, 0)
	main._on_game_action("bantu", -1, pasar.building_id)
	_check("bantu mulai upah pangan disetujui",
		main._work.active
		and String(main._work.cfg.get("approved_wage", "")) == "pangan")
	sim.field_by_village["A"] = 10.0
	var fatigue_before: float = me.fatigue
	main._update_work(3.0)
	_check("upah hilang tengah animasi batal nol biaya",
		not main._work.active and me.food == 0
		and absf(me.fatigue - fatigue_before) < 0.01
		and String(main._engine.last_result["text"]).contains("upah pangan"),
		main._hud._toast.text + " food=" + str(me.food)
			+ " fatigue=" + str(me.fatigue))
	# Pinch sambil joystick: jangkar jari joystick.
	var rig = main._camera_rig
	rig._zoom_goal = 0.5
	rig.joystick_active = true
	rig._joystick_was_active = true
	rig.joystick_pos = Vector2(100, 600)
	rig._touches = {7: Vector2(300, 600)}
	rig._pinch_dist = 200.0
	rig._touches[7] = Vector2(350, 600)
	rig._process(0.016)
	var goal_after = rig._zoom_goal
	_check("pinch jari kedua zoom walau joystick dipegang",
		goal_after > 0.5, str(goal_after))
	rig.joystick_pos = Vector2(50, 600)
	rig._process(0.016)
	_check("pinch gerak jari joystick ikut zoom",
		rig._zoom_goal > goal_after, str(rig._zoom_goal))
	# Joystick lepas lalu dipegang lagi posisi lain: baseline lama
	# tidak boleh bikin zoom lompat di frame pertama.
	rig._zoom_goal = 0.5
	rig._pinch_dist = 600.0
	rig.joystick_active = false
	rig._process(0.016)
	rig.joystick_active = true
	rig.joystick_pos = Vector2(100, 600)
	rig._touches = {7: Vector2(400, 600)}
	rig._process(0.016)
	_check("pinch transisi joystick tidak lompat",
		absf(rig._zoom_goal - 0.5) < 0.001, str(rig._zoom_goal))
	rig._touches.clear()
	rig.joystick_active = false
	await Ui.release_scene(main)
