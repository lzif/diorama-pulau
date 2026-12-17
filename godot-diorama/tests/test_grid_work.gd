extends SceneTree
## Uji grid ikon satu layar tanpa scroll, drag kronik, dan
## aksi fisik berdurasi selesai serta batal tanpa biaya.
## Jalankan: godot --headless --path . --script res://tests/test_grid_work.gd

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
	print("GRID WORK: %d PASS %d FAIL" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _test_categories() -> void:
	var contexts := ["warga", "kuil", "bengkel", "makhluk",
		"rumah", "kerja", "lahan"]
	var all_ok := true
	for cat in ["Bangun", "Kuasa", "Dunia"]:
		for ctx in contexts:
			var acts: Array = HudData.category_actions(cat, ctx)
			if acts.size() > 12 or acts.is_empty():
				all_ok = false
	_check("kategori semua konteks maksimal 12 sel", all_ok)
	_check("Bangun 10 pilihan bangun tanpa pompa hancurkan",
		HudData.category_actions("Bangun", "lahan").size() == 10
		and not HudData.category_actions("Bangun", "lahan").has("pompa")
		and not HudData.category_actions("Bangun", "lahan").has("hancurkan"))
	_check("Kuasa makhluk relevan, lahan terpangkas",
		HudData.category_actions("Kuasa", "makhluk").size() == 7
		and HudData.category_actions("Kuasa", "lahan").size() == 4)
	_check("Dunia warga sosial, lahan fisik",
		HudData.category_actions("Dunia", "warga").has("beri-kayu")
		and HudData.category_actions("Dunia", "lahan").has("hancurkan")
		and not HudData.category_actions("Dunia", "lahan").has("bicara"))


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
	for sheet in ["Lainnya", "Bangun", "Kuasa", "Dunia"]:
		hud._toggle_sheet(sheet)
		await process_frame
		await process_frame
		var cells: Array = hud._sheet_list.get_children()
		var sheet_rect: Rect2 = hud._sheet.get_global_rect()
		var inside := true
		var big := true
		for cell in cells:
			var r: Rect2 = (cell as Button).get_global_rect()
			if not sheet_rect.encloses(r):
				inside = false
			if r.size.x < 64.0 or r.size.y < 64.0:
				big = false
		_check("grid %s muat satu layar" % sheet,
			cells.size() <= 12 and inside and big
			and not _sheet_has_scroll(hud),
			"%d sel dalam %s" % [cells.size(), str(sheet_rect.size)])
		hud._close_sheet()
	# Sel tidak ok: tap alasan, nol aksi, sheet tetap terbuka.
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
	var ritual_cell: Button = null
	for cell in hud._sheet_list.get_children():
		if cell is Button:
			for node in cell.get_children():
				if node is VBoxContainer:
					for sub in node.get_children():
						if sub is Label and String(sub.text) == "Ritual":
							ritual_cell = cell
	_check("sel ritual pendek ditemukan", ritual_cell != null)
	if ritual_cell != null:
		ritual_cell.pressed.emit()
	_check("tap sel tidak ok alasan tampil nol aksi",
		picked.is_empty() and hud._sheet.visible
		and hud._toast.text.contains("Butuh 1"))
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
	# Tombol tab di luar area scroll tetap bekerja.
	(hud._tab_btns["Gelar"] as Button).pressed.emit()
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
	main.queue_free()
	await process_frame
