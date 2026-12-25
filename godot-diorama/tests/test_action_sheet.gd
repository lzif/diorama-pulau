extends SceneTree
## Semua jalur lembar, teks aktual dan langkah penempatan.
## godot --headless --path . --script res://tests/test_action_sheet.gd

const Hud = preload("res://scripts/hud.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const Ui = preload("res://tests/ui_tools.gd")
const RISK := ["pukul", "ancam", "hancurkan", "kuasa", "buru", "ambil-jatah",
	"uap", "bohong", "mengaku", "ambil-makanan", "ambil-kayu", "janji-pangan"]

var failures := 0
var passes := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
		passes += 1
	else:
		print("FAIL: ", label)
		failures += 1


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var hud := Hud.new()
	root.add_child(hud)
	await process_frame
	hud.set_context_kind("warga", "Bambang · Penjaga lumbung")
	hud.open_target()
	var empty := Ui.cell(hud, "bicara")
	_check(empty != null and empty.disabled and Ui.text(empty).contains("Menunggu"),
		"tanpa pratinjau tombol menunggu dan nonaktif")
	hud._close_sheet()

	# Tanda risiko tetap benar jika pratinjau belum menyebutkannya.
	var previews := {}
	for action in SimPreview.ACTIONS:
		previews[action] = {"ok": true, "village": "A"}
	previews["pompa"]["building_id"] = 31
	previews["hancurkan"] = {"ok": true, "building_id": 31,
		"label": "Hancurkan Sumur Pompa",
		"desc_short": "Irigasi A putus permanen\n+1 kayu · lelah +6"}
	previews["uap"]["label"] = "Senjata Uap ke Bambang"
	previews["tidur"]["desc"] = "Tidur siang di Rumah desa A, bangun 12:00, lelah -35, badan +6. Tanpa pangan jadi utang ke pemilik"
	hud.set_action_previews(previews)
	hud.set_dialogue_origin("langsung")
	hud.set_follower_state("pengikut")
	hud.set_healer_near(true)
	hud.set_festival_active(true)

	for size in [Vector2i(390, 844), Vector2i(1280, 720)]:
		root.size = size
		await process_frame
		if size.x == 390:
			await _test_portrait_hud(hud)
		for safe in [Vector4.ZERO, Vector4(80, 80, 80, 80)]:
			await _test_pages(hud, safe)
	hud._actions.resize(Vector2(1280, 720), Vector4.ZERO)
	hud.set_festival_active(false)
	await _test_build(hud)
	hud.queue_free()
	await process_frame
	print("ACTION SHEET: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)


func _test_portrait_hud(hud) -> void:
	hud.set_clock("Hari 127, 18:12, Senja, kemarau")
	hud._modes.set_promise("Janji kepada Bambang · 3 jam lagi")
	hud.set_guide("Ketuk warga, ladang atau pasar. Cek upah lalu pilih Bantu Kerja.")
	hud.set_message("Bawa 2 pangan ke lapak A. Sekarang laku 2 kayu!", 2)
	hud.set_condition(95, 90, 50)
	for dewa in [true, false]:
		hud.set_dewa(dewa)
		for i in 4:
			await process_frame
		var controls := [hud._modes.explore, hud._modes.clock_pill, hud._pause_btn,
			hud._status_card, hud._toast_bg]
		if dewa:
			controls.append(hud._return_btn)
		else:
			controls.append_array([hud._guide, hud._modes.interact, hud._primary_btn])
		var errors := []
		for c in controls:
			var rect: Rect2 = c.get_global_rect()
			if not root.get_visible_rect().encloses(rect):
				errors.append(c.name)
			for other in controls:
				if other != c and rect.intersects(other.get_global_rect()):
					errors.append([c.name, other.name])
		_check(errors.is_empty(), "HUD portrait terpisah, Dewa %s · %s" % [dewa, errors])
		_check(hud._pause_btn.get_global_rect().size.y >= 140, "tinggi Jeda minimal 42 px")
	Ui.tap(hud._pause_btn)
	_check(hud._panel.visible, "sentuh Jeda di sudut kanan membuka panel")
	hud._close_panel()
	hud.set_guide("")
	hud.set_condition(0, 0, 100)


func _test_pages(hud, safe: Vector4) -> void:
	var vp := root.get_visible_rect().size
	var sheet = hud._actions
	sheet.resize(vp, safe)
	var bounds := Rect2(safe.x, safe.y, vp.x - safe.x - safe.z, vp.y - safe.y - safe.w)
	var visited := {}
	var holds := {}
	var errors: Array = []
	for route in ["warga", "sumur", "makhluk", "rumah", "kuil", "struktur", "pasar",
			"Diri", "Bangun", "Kuasa", "warga-bebas"]:
		var mode: String = route
		if mode == "warga-bebas":
			mode = "warga"
		if mode == "warga":
			hud.set_follower_state("pengikut" if route == "warga" else "bisa-diajak")
		if Hud.CONTEXTS.has(mode):
			hud.set_context_kind(mode, "Bambang" if mode == "warga" else mode.capitalize())
			mode = "Lainnya"
		hud._toggle_sheet(mode)
		sheet.resize(vp, safe)
		var nav := Rect2()
		var heading := Rect2()
		for i in sheet.actions().size():
			await process_frame
			await process_frame
			if not bounds.encloses(sheet.panel.get_global_rect()):
				errors.append(route + " di luar layar")
			var font: Font = sheet.title.get_theme_font("font")
			var title_width := font.get_string_size(sheet.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				sheet.title.get_theme_font_size("font_size")).x
			if title_width > sheet.title.size.x:
				errors.append(route + " judul terpotong")
			if mode == "Kuasa" and sheet.list.get_child_count() not in [3, 4]:
				errors.append("jumlah kartu Kuasa salah")
			if i == 0:
				nav = sheet.next_btn.get_global_rect()
				heading = sheet.title.get_global_rect()
			elif nav != sheet.next_btn.get_global_rect() or heading != sheet.title.get_global_rect():
				errors.append(route + " navigasi berpindah")
			for card in sheet.list.get_children():
				var action: String = card.get_meta("action")
				visited[action] = true
				if card.get_meta("hud_danger"):
					holds[action] = true
				if not _fits(card):
					errors.append(action + " terpotong")
				if RISK.has(action) and not card.mark.text.contains("Tahan"):
					errors.append(action + " tanpa tanda tahan")
				if action == "hancurkan" and not card.detail.text.contains("putus permanen"):
					errors.append("risiko irigasi hilang")
				if action == "uap" and not card.heading.text.contains("Bambang"):
					errors.append("sasaran uap hilang")
			if sheet.next_btn.disabled:
				break
			Ui.tap(sheet.next_btn)
		hud._close_sheet()
	var missing := SimPreview.ACTIONS.filter(func(id): return not visited.has(id))
	_check(missing.is_empty() and visited.size() == 42, "42 aksi tersedia · hilang %s" % [missing])
	_check(holds.size() == RISK.size() and holds.has_all(RISK), "dua belas aksi perlu tahan")
	_check(errors.is_empty(), "teks utuh dan navigasi tetap, inset %s · %s" % [safe, errors])


func _fits(card) -> bool:
	for lab in [card.heading, card.price, card.mark, card.detail]:
		if lab.text == "":
			continue
		if not card.get_global_rect().encloses(lab.get_global_rect()):
			return false
		if lab.get_visible_line_count() < lab.get_line_count():
			return false
		if lab != card.detail:
			var font: Font = lab.get_theme_font("font")
			var width := font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				lab.get_theme_font_size("font_size")).x
			if width + (44 if lab == card.heading else 0) > lab.size.x:
				return false
	return true


func _test_build(hud) -> void:
	var ghosts: Array = []
	var done: Array = []
	hud.build_kind_hover.connect(func(kind): ghosts.append(kind))
	hud.game_action.connect(func(action, _p, _b, _v): done.append(action))
	hud.set_build_stock(20)
	hud.set_context_kind("lahan", "Lahan")
	hud.open_target()
	await process_frame
	await process_frame
	var sheet = hud._actions
	Ui.tap(sheet._land_btn)
	await process_frame
	await process_frame
	_check(hud._sheet_open == "Bangun", "pintasan lahan membuka mode Bangun")
	Ui.tap(Ui.cell(hud, "bangun-rumah"))
	await process_frame
	await process_frame
	_check(ghosts == ["rumah"] and done.is_empty() and sheet.confirm_btn.is_visible_in_tree(),
		"pilih rancangan hanya menampilkan bayangan dan konfirmasi")
	Ui.tap(sheet.cancel_btn)
	await process_frame
	await process_frame
	_check(ghosts == ["rumah", ""] and done.is_empty() and sheet.list.is_visible_in_tree(),
		"batal memulihkan pilihan tanpa aksi")
	var ground := Ui.cell(hud, "tanah-turun")
	await process_frame
	await process_frame
	Ui.tap(ground)
	await process_frame
	await process_frame
	Ui.tap(sheet.confirm_btn)
	_check(ghosts == ["rumah", "", "tanah-turun", ""] and done == ["tanah-turun"]
		and not sheet.panel.visible, "konfirmasi tanah meneruskan satu aksi dan memadamkan bayangan")
