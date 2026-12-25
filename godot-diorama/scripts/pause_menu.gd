extends RefCounted
## Semua angka lengkap, catatan dan alat uji hanya tampil saat jeda.
const HudChrome = preload("res://scripts/hud_chrome.gd")
const PAPER := Color("f4dfae")
const INK := Color("432d20")
var panel: PanelContainer
var title: Label
var tabs: Dictionary = {}
var clock: Label
var debug_panel: VBoxContainer
var debug_text: Label
var debug_note: Label
var scroll: ScrollContainer
var body: RichTextLabel
var _heading := HBoxContainer.new()
var _pages := HBoxContainer.new()
var _social := HBoxContainer.new()
var social_tab := "Denganmu"
var title_detail: Button
var show_titles := false
var _controls := HBoxContainer.new()
var _resume: Button
const PAGES := ["Kronik", "Kisah", "Gelar", "Faksi"]
var _hud
var _home: VBoxContainer
var _stats: Label
var _promoted: Array = []
var _paper: PanelContainer
var _back: Button
var settings_panel: VBoxContainer
var setting_btns: Dictionary = {}


func build(hud) -> void:
	_hud = hud
	panel = PanelContainer.new()
	panel.name = "Jeda"
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.add_theme_stylebox_override("panel", hud._card_style())
	panel.hide()
	hud.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)
	_heading.add_theme_constant_override("separation", 10)
	box.add_child(_heading)
	var pennant := HudChrome.Carving.new("panji")
	pennant.custom_minimum_size = Vector2(44, 60)
	_heading.add_child(pennant)
	title = hud._label("Jeda", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.add_child(title)
	title_detail = hud.wood_button("Rincian", 140, 70)
	title_detail.hide()
	title_detail.pressed.connect(func() -> void:
		show_titles = not show_titles
		title_detail.text = "Ringkas" if show_titles else "Rincian"
		scroll.scroll_vertical = 0
		_hud.panel_requested.emit("Kronik"))
	_heading.add_child(title_detail)
	_back = hud.wood_button("Kembali", 124)
	tabs["Jeda"] = _back
	_back.pressed.connect(func() -> void: hud._open_panel("Jeda"))
	_heading.add_child(_back)
	_resume = hud.wood_button("Lanjut", 120, 64, "teal")
	_resume.pressed.connect(hud._close_panel)
	_heading.add_child(_resume)
	_build_home(box)
	_build_notebook(box)
	_build_settings(box)
	_build_debug(box)
	_pages.hide()
	_controls.hide()
	_paper.hide()
	settings_panel.hide()
	debug_panel.hide()
	_back.hide()


func _build_home(box: VBoxContainer) -> void:
	_home = VBoxContainer.new()
	_home.add_theme_constant_override("separation", 12)
	box.add_child(_home)
	clock = _hud._label("", 22, Color("ffcf80"))
	_home.add_child(clock)
	_stats = _hud._label("", 20)
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_home.add_child(_stats)
	for keys in [["Diri", "Pengaturan"], ["Kisah", "Semua fitur"], ["Sasaran", "Bangun", "Kuasa"],
			["Kronik", "Gelar", "Faksi"], ["Dewa", "Karakter"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_home.add_child(row)
		for key in keys:
			var accent := "orange" if key == "Bangun" else "teal" if key == "Kuasa" else ""
			var b: Button = _hud.wood_button("Kamera " + key if key in ["Dewa", "Karakter"] else key,
				0, 56, accent)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_hud._choose_menu.bind(key))
			tabs[key] = b
			row.add_child(b)


func set_player(name_text: String, title_text: String, hunger: float,
		fatigue: float, health: float, wood: int, food: int,
		coal: float, trust: float, village: String, stock: float) -> void:
	_stats.text = "%s\nBadan %.0f    Lapar %.0f    Lelah %.0f\nTas    %d kayu · %d pangan\nDesa %s    %.0f pangan · %.0f bara · %.0f percaya" % [
		name_text + (" · " + title_text.get_slice(", ", 0) if title_text != "" else ""),
		health, hunger, fatigue, wood, food, village, stock, coal, trust]


func update_camera(dewa: bool) -> void:
	for key in ["Dewa", "Karakter"]:
		var active: bool = dewa == (key == "Dewa")
		tabs[key].text = "Kamera " + key + (" · aktif" if active else "")


func _build_notebook(box: VBoxContainer) -> void:
	_social.add_theme_constant_override("separation", 10)
	box.add_child(_social)
	_social.hide()
	for key in ["Denganmu", "Antarwarga", "Reputasi"]:
		var button: Button = _hud.wood_button(key, 0, 72)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_mark_current(button)
		button.add_theme_font_size_override("font_size", 23)
		button.pressed.connect(_select_social.bind(key))
		_social.add_child(button)
	_paper = PanelContainer.new()
	_paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = Color("b88955")
	style.border_width_left = 8
	style.border_width_bottom = 5
	style.set_corner_radius_all(8)
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	style.content_margin_left = 24
	style.content_margin_right = 12
	_paper.add_theme_stylebox_override("panel", style)
	box.add_child(_paper)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_paper.add_child(scroll)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_color_override("default_color", INK)
	body.add_theme_font_size_override("normal_font_size", 26)
	body.add_theme_font_size_override("bold_font_size", 26)
	body.add_theme_constant_override("line_separation", 5)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	for row in [_pages, _controls]:
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
	for key in PAGES:
		var b: Button = _hud.wood_button(key, 0, 78)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_mark_current(b)
		b.pressed.connect(_hud._open_panel.bind(key))
		_pages.add_child(b)


func _mark_current(button: Button) -> void:
	var style: StyleBoxFlat = button.get_theme_stylebox("disabled")
	style.bg_color = Color("16564e")
	style.border_color = Color("92e1c9")
	button.add_theme_color_override("font_disabled_color", Color("fff5dc"))


func _build_debug(box: VBoxContainer) -> void:
	debug_panel = VBoxContainer.new()
	debug_panel.add_theme_constant_override("separation", 12)
	box.add_child(debug_panel)
	debug_text = _hud._label("", 19)
	debug_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_panel.add_child(debug_text)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	debug_panel.add_child(grid)
	for pair in [["Pagi (debug)", "pagi"], ["Senja (debug)", "senja"],
			["Malam (debug)", "malam"], ["Loncat 1 jam", "loncat"],
			["Paksa ketegangan", "tension"], ["Tahan · Bunuh pemain", "kill"],
			["Bangunkan", "revive"], ["Simpan sekarang", "save"]]:
		var key := String(pair[1])
		var b: Button = _hud.wood_button(pair[0], 0, 64, "danger" if key == "kill" else "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		_hud.bind_action(b, _debug.bind(key), key == "kill")
	debug_note = _hud._label("", 18, Color("ffcf80"))
	debug_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_panel.add_child(debug_note)


func _debug(key: String) -> void:
	if key in ["pagi", "senja", "malam"]:
		_hud.time_preset.emit(key)
		debug_note.text = clock.text
	else:
		_hud.debug_action.emit(key)
	_hud.panel_requested.emit("Debug")


func _build_settings(box: VBoxContainer) -> void:
	settings_panel = VBoxContainer.new()
	settings_panel.add_theme_constant_override("separation", 10)
	box.add_child(settings_panel)
	for row in [["ui", "Ukuran UI"], ["suara", "Suara"], ["kamera", "Sensitivitas kamera"], ["fps", "Tampilkan FPS"]]:
		var b: Button = _hud.wood_button(row[1], 0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_hud.cycle_setting.bind(row[0]))
		settings_panel.add_child(b)
		setting_btns[row[0]] = b
	var note: Label = _hud._label("Tersimpan otomatis, langsung berlaku.", 16, Color("ffcf80"))
	settings_panel.add_child(note)


func promote(keys: Array) -> void:
	_promoted = keys


func _select_social(key: String) -> void:
	social_tab = key
	for button in _social.get_children():
		button.disabled = button.text == key
	scroll.scroll_vertical = 0
	_hud.panel_requested.emit("Faksi")


func show_tab(tab: String) -> void:
	title.text = {"Kronik": "Kronik Pulau", "Kisah": "Kisahmu", "Gelar": "Gelar pribadi", "Faksi": "Faksi dan relasi"}.get(tab, tab)
	title_detail.hide()
	if tab != "Kronik":
		show_titles = false
		title_detail.text = "Rincian"
	_back.visible = tab != "Jeda"
	_home.visible = tab in ["Jeda", "Semua fitur"]
	if _home.visible:
		var full := tab == "Semua fitur"
		for key in tabs:
			if key != "Jeda":
				tabs[key].visible = (key != "Semua fitur") if full else (
					key in ["Semua fitur", "Diri", "Pengaturan"] or key == "Kisah" or key in _promoted)
		for row in _home.get_children():
			if row is HBoxContainer:
				row.visible = row.get_children().any(func(b): return b.visible)
		clock.visible = not full
		_stats.visible = not full
	_paper.visible = tab in PAGES
	_pages.visible = _paper.visible
	_social.visible = tab == "Faksi"
	for button in _social.get_children():
		button.disabled = button.text == social_tab
	for b in _pages.get_children():
		b.disabled = b.text == tab
	settings_panel.visible = tab == "Pengaturan"
	debug_panel.visible = tab == "Debug"
	debug_note.text = ""
	scroll.scroll_vertical = 0
	panel.show()
	resize(_hud.get_viewport().get_visible_rect().size, _hud._safe)


func resize(vp: Vector2, safe: Vector4) -> void:
	var portrait := vp.y >= vp.x * 1.6
	var reading := portrait and _paper.visible
	_controls.visible = reading
	var row := _controls if reading else _heading
	for button in [_back, _resume]:
		if button.get_parent() != row:
			button.reparent(row, false)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if reading else Control.SIZE_FILL
		button.custom_minimum_size.y = 78 if reading else 64
		button.add_theme_font_size_override("font_size", 24 if reading else 21)
	for button in _pages.get_children():
		button.add_theme_font_size_override("font_size", 24 if reading else 21)
	if portrait:
		# Tempatkan buku di atas kepala pemain saat layar tegak.
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel.scale = Vector2.ONE * (2.12 if reading else 1.8)
		panel.position = Vector2(safe.x + 18, safe.y + 16)
		var height := (vp.y - safe.y - safe.w - 36) / panel.scale.y if reading else 530.0
		panel.size = Vector2((vp.x - safe.x - safe.z - 36) / panel.scale.x, height)
		if not reading:
			panel.set_deferred("size", panel.size.min(Vector2(INF, height)))
		return
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.scale = Vector2.ONE
	panel.offset_left = -minf(680, vp.x * 0.53) - safe.z
	panel.offset_right = -18 - safe.z
	var compact := vp.y - safe.y - safe.w < 640
	_home.add_theme_constant_override("separation", 4 if compact else 12)
	_stats.add_theme_font_size_override("font_size", 18 if compact else 20)
	debug_text.add_theme_font_size_override("font_size", 17 if compact else 19)
	panel.offset_top = safe.y + (6 if compact else 16)
	panel.offset_bottom = -safe.w - (8 if compact else 18)
