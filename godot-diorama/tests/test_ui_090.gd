extends SceneTree
## Regresi interaksi 0.9.0 dengan event layar melalui Viewport.
## Gunakan direktori data kosong untuk pengujian yang memuat dunia.

const Hud = preload("res://scripts/hud.gd")
const Ui = preload("res://tests/ui_tools.gd")
const RISKS := ["pukul", "ancam", "hancurkan", "kuasa", "buru", "ambil-jatah",
	"uap", "bohong", "mengaku", "ambil-makanan", "ambil-kayu", "janji-pangan"]
var _passed := 0
var _failed := 0
var _sent: Array = []


func _check(label: String, passed: bool) -> void:
	if passed:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		print("FAIL: ", label)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var hud = Hud.new()
	root.add_child(hud)
	hud.game_action.connect(func(a: String, pid: int, bid: int, village: String):
		_sent.append([a, pid, bid, village]))
	await process_frame
	await _test_primary(hud)
	await _test_holds(hud)
	await _test_placement(hud)
	hud.queue_free()
	await process_frame
	await _test_pause()
	print("UI 0.9.0   %d PASS   %d FAIL" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(point: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = point
	root.push_input(drag, true)


func _test_primary(hud) -> void:
	hud.set_context_kind("warga", "Sari · Petani")
	hud.set_action_previews({"bicara": {"person_id": 7, "label": "Bicara ke Sari",
		"ok": true, "village": "A"}})
	await process_frame
	await process_frame
	var button: Button = hud._primary_btn
	var pt := button.get_global_rect().get_center()
	Ui.touch(root, pt, true)
	hud.set_context_kind("warga", "Ratri · Tukang kayu")
	hud.set_action_previews({"bicara": {"person_id": 8, "label": "Bicara ke Ratri",
		"ok": true, "village": "B"}})
	_check("nama dan tombol terkunci saat turun", hud.action_held()
		and hud._near_label.text.contains("Sari"))
	Ui.touch(root, pt, false)
	_check("lepas mengirim ID dan desa awal sekali", _sent == [["bicara", 7, -1, "A"]])
	await process_frame
	_check("pratinjau baru berlaku sesudah lepas",
		hud._near_label.text.contains("Ratri") and not hud.action_held())
	_mouse(pt, true)
	_mouse(pt, false)
	_check("mouse memilih sasaran baru", _sent.size() == 2
		and _sent.back() == ["bicara", 8, -1, "B"])
	hud.set_action_previews({"bicara": {"ok": false, "label": "Bicara ke Ratri",
		"reason": "Ratri terlalu jauh."}})
	await process_frame
	await process_frame
	button = hud._primary_btn
	Ui.tap(button)
	button.pressed.emit()
	button = hud._primary_btn
	_check("primer terkunci disertai alasan langsung",
		button.disabled and Ui.text(button).contains("jauh") and _sent.size() == 2)
	hud.set_message("Warga sedang bicara")
	hud.set_work_progress("Menebang", 0.2)
	await process_frame
	_check("pesan dan kemajuan tidak mencegat sentuhan",
		hud._toast_bg.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and not hud.excluded_rects().has(hud._toast_bg.get_global_rect())
		and not hud.excluded_rects().has(hud._work_panel.get_global_rect()))
	var joy := Vector2(400, 580)
	Ui.touch(root, joy, true)
	_drag(joy + Vector2(62, 0))
	_check("analog aktif saat muncul pesan", hud.joystick_vector == Vector2.RIGHT)
	Ui.touch(root, joy, false)
	hud.set_work_progress("", 0.0)
	hud.set_guide("Kamu bertudung teal. Ketuk nama warga untuk memilih aksi.")
	hud._set_button_size(true)
	hud._show_next_toast()
	var story := "Sari mengajakmu ke pesta desa, di sana kamu bisa membantu warga. ".repeat(8).strip_edges()
	hud.set_message(story, 2)
	hud.set_message(story, 2)
	var read: Array[String] = []
	var fits := true
	while hud._toast.visible:
		await process_frame
		await process_frame
		read.append(hud._toast.text)
		if hud._toast.get_line_count() != hud._toast.get_visible_line_count() \
				or hud._toast_bg.get_global_rect().intersects(hud._target_btn.get_global_rect()):
			fits = false
		hud._show_next_toast()
	_check("pesan panjang utuh sekali dan tidak menutupi nama", fits and " ".join(read) == story)
	hud._set_button_size(false)
	hud.set_guide("")


func _test_holds(hud) -> void:
	var data := {}
	for action in RISKS:
		data[action] = {"label": Hud.VERBS[action][0], "ok": true,
			"person_id": 8, "building_id": 4, "village": "B"}
	hud.set_action_previews(data)
	hud.set_dialogue_origin("langsung")
	hud.set_festival_active(true)
	for action in RISKS:
		_sent.clear()
		var kind := "struktur" if action == "hancurkan" else "warga"
		hud.set_context_kind(kind, "Sasaran uji")
		if action in ["kuasa", "buru"]:
			hud._toggle_sheet("Kuasa")
		else:
			hud.open_target()
		var b := Ui.cell(hud, action)
		if b == null:
			_check("tombol %s tersedia" % action, false)
			hud._close_sheet()
			continue
		await process_frame
		await process_frame
		var point := b.get_global_rect().get_center()
		Ui.tap(b)
		b.pressed.emit()
		_mouse(point, true)
		_mouse(point, false)
		_check("%s tidak lolos lewat tap, mouse atau sinyal" % action,
			_sent.is_empty() and hud._sheet.visible and Ui.text(b).contains("Tahan"))
		Ui.touch(root, point, true)
		hud._press.started_ms -= 900
		hud._press.update()
		_check("%s siap dilepas sesudah 0,8 detik" % action, b.mark.text == "Lepas")
		_drag(Vector2(70, 90))
		Ui.touch(root, point, false)
		Ui.touch(root, point, true)
		hud._press.started_ms -= 900
		Ui.touch(root, point, false, 4, true)
		_check("%s batal saat seret keluar atau sentuhan putus" % action,
			_sent.is_empty() and not hud.action_held() and b.mark.text.contains("Tahan"))
		var before: int = hud._actions.page
		Ui.touch(root, point, true)
		if hud._actions.next_btn.is_visible_in_tree():
			var next: Vector2 = hud._actions.next_btn.get_global_rect().get_center()
			Ui.touch(root, next, true, 6)
			Ui.touch(root, next, false, 6)
		hud._refresh_open_sheet()
		_check("%s stabil saat ada jari kedua" % action, hud.action_held()
			and hud._actions.page == before and Ui.cell(hud, action) == b
			and b.get_global_rect().get_center() == point)
		hud._press.started_ms -= 850
		Ui.touch(root, point, false)
		Ui.touch(root, point, false)
		_check("%s tepat sekali setelah tahan dan lepas" % action,
			_sent == [[action, 8, 4, "B"]] and not hud._sheet.visible)
		if hud._sheet.visible:
			hud._close_sheet()
	hud.set_festival_active(false)


func _test_placement(hud) -> void:
	_sent.clear()
	var ghosts: Array = []
	hud.build_kind_hover.connect(func(kind: String): ghosts.append(kind))
	hud.set_action_previews({"bangun-pagar": {"ok": true, "label": "Bangun Pagar"}})
	Ui.tap(hud._pause_btn)
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Semua fitur"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Bangun"])
	await process_frame
	await process_frame
	var fence := Ui.cell(hud, "bangun-pagar")
	_check("masuk Bangun dari Jeda", fence != null and not hud._panel.visible)
	if fence == null:
		return
	Ui.tap(fence)
	await process_frame
	await process_frame
	_check("pilihan pagar hanya menghidupkan bayangan", ghosts.has("pagar")
		and _sent.is_empty() and hud._actions.confirm_btn.is_visible_in_tree())
	Ui.tap(hud._actions.cancel_btn)
	await process_frame
	await process_frame
	_check("batal menghapus bayangan tanpa memasang", ghosts.back() == ""
		and _sent.is_empty() and fence.is_visible_in_tree())
	Ui.tap(fence)
	await process_frame
	await process_frame
	Ui.tap(hud._actions.confirm_btn)
	_check("konfirmasi memasang tepat sekali", _sent == [["bangun-pagar", -1, -1, ""]]
		and not hud._sheet.visible)


func _test_pause() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var hud = game._hud
	var pages: Array = []
	hud.panel_requested.connect(func(page: String): pages.append(page))
	game._camera_rig.zoom_t = 1.0
	game._maybe_sapa()
	_check("sapaan tidak diulang setiap frame", game._sapa_done)
	game._sim.chronicle.append({"day": 4, "text": "Catatan uji"})
	game._sim.chronicle.append({"day": 4, "text": "Hari yang sama"})
	game._tick_sim(0.3)
	_check("jelajah tidak menyusun Kronik",
		pages.is_empty() and not hud._panel_body.text.contains("Catatan uji")
		and not str(hud._panel_texts).contains("Catatan uji"))
	Ui.tap(hud._pause_btn)
	await process_frame
	await process_frame
	var tick: int = game._sim.tick_count
	game._tick_sim(2.0)
	_check("jeda menghentikan waktu dan gerak",
		game._sim.tick_count == tick and not game._player.is_physics_processing()
		and not game._camera_rig.is_processing_unhandled_input())
	Ui.tap(hud._tab_btns["Semua fitur"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Kronik"])
	await process_frame
	game._tick_sim(1.5)
	_check("Kronik tersusun sekali saat diminta",
		pages.count("Kronik") == 1 and hud._panel_body.text.contains("Catatan uji")
		and hud._panel_body.text.count("Hari 4") == 1)
	Ui.tap(hud._tab_btns["Jeda"])
	await process_frame
	Ui.tap(hud._tab_btns["Pengaturan"])
	await process_frame
	_check("halaman Pengaturan terbuka dari Jeda",
		hud._menu.settings_panel.is_visible_in_tree()
		and hud._menu.setting_btns.has("ui") and hud._menu.setting_btns.has("suara"))
	var old_scale: float = hud._modes.ui_scale
	Ui.tap(hud._menu.setting_btns["ui"])
	_check("Ukuran UI di Pengaturan benar berubah", hud._modes.ui_scale != old_scale)
	var muted: bool = game._ambient.muted
	Ui.tap(hud._menu.setting_btns["suara"])
	_check("Suara di Pengaturan mengontrol audio", game._ambient.muted != muted)
	Ui.tap(hud._menu.setting_btns["suara"])
	Ui.tap(hud._tab_btns["Jeda"])
	await process_frame
	Ui.tap(hud._tab_btns["Semua fitur"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Dewa"])
	await process_frame
	await process_frame
	_check("mode Dewa keluar dari Jeda", hud.dewa_active()
		and not hud._panel.visible and game._camera_rig._zoom_goal == 0.0)
	Ui.tap(hud._return_btn)
	game._tick_sim(0.6)
	_check("kembali ke Karakter dan sim lanjut", not hud.dewa_active()
		and game._camera_rig._zoom_goal == 1.0 and game._sim.tick_count > tick)
	hud._open_panel("Debug")
	game._on_debug_action("tension")
	_check("hasil debug ada di halaman yang meminta", hud._menu.debug_note.text != "")
	hud._close_panel()
	game._tick_sim(0.3)
	_check("hasil debug tidak ikut ke jelajah", not hud._toast.text.contains("Debug: ")
		and not str(hud._toast_queue).contains("Debug: "))
	hud._open_panel()
	Ui.tap(hud._tab_btns["Semua fitur"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Dewa"])
	game._camera_rig._process(1.0)
	hud._open_panel()
	Ui.tap(hud._tab_btns["Semua fitur"])
	await process_frame
	await process_frame
	Ui.tap(hud._tab_btns["Bangun"])
	_check("Bangun dari Dewa memakai pandangan dekat", not hud.dewa_active()
		and hud._sheet_open == "Bangun" and game._camera_rig.zoom_t == 1.0)
	hud._close_sheet()
	_check("analog kembali untuk membatalkan kerja", hud._joy_base.visible)
	await Ui.release_scene(game)
