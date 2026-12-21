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
	check("panel interaksi maks 22 persen lebar", hud._modes.interact.size.x <= 1280 * 0.22 + 1)
	hud.cycle_setting("ui")
	check("ukuran UI naik ke Besar", hud.ui_scale_idx == 2 and hud._modes.ui_scale > 1.0)
	hud.cycle_setting("ui")
	check("ukuran UI putar ke Kecil", hud.ui_scale_idx == 0)
	hud.cycle_setting("ui")
	check("ukuran UI kembali Sedang", hud.ui_scale_idx == 1)
	var sens0: int = hud.cam_sens_idx
	hud.cycle_setting("kamera")
	check("sensitivitas kamera berubah", hud.cam_sens_idx != sens0)
	hud.cycle_setting("fps")
	check("fps tampil", hud.show_fps == hud._fps_label.visible)
	hud.cycle_setting("fps")
	var prefs := ConfigFile.new()
	check("pengaturan tersimpan", prefs.load(hud.UI_PREFS) == OK and int(prefs.get_value("ui", "skala", -1)) == 1)
	hud._open_panel("Pengaturan")
	await process_frame
	check("halaman pengaturan tampil", hud._menu.settings_panel.visible)
	check("tombol pengaturan lengkap", hud._menu.setting_btns.size() == 4)
	check("debug tersembunyi", not hud._tab_btns.has("Debug"))
	print("SETTINGS %d PASS %d FAIL" % [passed, failed])
	quit(1 if failed else 0)
