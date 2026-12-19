extends SceneTree
const Hud = preload("res://scripts/hud.gd")
var passed := 0
var failed := 0

func check(label: String, ok: bool) -> void:
	if ok: passed += 1; print("PASS: ", label)
	else: failed += 1; print("FAIL: ", label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var hud = Hud.new()
	root.add_child(hud)
	await process_frame
	check("eksplorasi status tampil", hud._modes.explore.visible)
	check("eksplorasi jam tampil", hud._modes.clock_pill.visible)
	check("shortcut mode tampil", hud._modes.shortcuts.visible)
	hud.set_clock("Hari 1, 08:00, Pagi, Semi")
	check("jam terisi", hud._modes.clock_label.text.contains("Hari 1"))
	hud.set_condition(40, 30, 90)
	check("bar badan", hud._modes._bars["Badan"].value == 90)
	for key in ["Badan", "Lapar", "Lelah"]:
		var meter = hud._modes._bars[key]
		check("lebar sesuai nilai " + key, meter.size.x > 0
			and absf(meter._fill.size.x - meter.size.x * meter.value / 100.0) <= 1.0)
	hud.set_work_progress("Bantu", 0.25)
	await process_frame
	var work = hud._chrome._work_bar
	check("seperempat kerja", work.size.x > 0 and absf(work._fill.size.x - work.size.x * 0.25) <= 1.0)
	hud.set_work_progress("", 0)
	var prev := {}
	for id in ["bicara", "bantu", "beri-makanan", "ambil-makanan"]:
		prev[id] = {"ok": true, "person_id": 7, "building_id": -1, "village": "A"}
	hud.set_action_previews(prev)
	hud.set_context_kind("warga", "Danu · Penjaga lumbung")
	await process_frame
	check("interaksi overlay tampil", hud._modes.interact.visible)
	check("interaksi judul sasaran", hud._modes.interact_title.text.contains("Danu"))
	check("interaksi 4 aksi + lainnya", hud._modes._buttons.size() == 5)
	check("ambil tahan merah", String(hud._modes._buttons[3].text).begins_with("Tahan"))
	check("primer dobel disembunyikan", not hud._primary_btn.visible and not hud._near_pill.visible and not hud._cluster.visible)
	check("panel interaksi di dalam layar", hud._modes.interact.position.x + hud._modes.interact.size.x <= 1280)
	for b in hud._modes._buttons:
		check("tombol interaksi tidak mendorong panel", b.custom_minimum_size.x == 0)
	hud.set_context_kind("lahan", "Lahan Kosong")
	await process_frame
	check("menjauh kembali eksplorasi", not hud._modes.interact.visible and hud._modes.shortcuts.visible)
	hud._toggle_sheet("Bangun")
	await process_frame
	check("mode bangun katalog", hud._sheet_open == "Bangun" and hud._sheet.visible)
	check("katalog bangun di bawah lebar penuh", hud._sheet.offset_left <= 20 and hud._sheet.offset_top > 300)
	check("kartu bangun horizontal", hud._actions.list.columns == hud._actions._displayed.size())
	hud._close_sheet()
	hud._toggle_sheet("Kuasa")
	await process_frame
	check("mode kuasa grid", hud._sheet_open == "Kuasa" and hud._sheet.visible)
	check("katalog kuasa di bawah lebar penuh", hud._sheet.offset_left <= 20 and hud._sheet.offset_top > 300)
	print("MODES 0.10.0   %d PASS   %d FAIL" % [passed, failed])
	quit(1 if failed else 0)
