extends CanvasLayer
## Kendali jelajah, lembar sasaran dan jeda berbagi satu jalur input.
signal camera_preset(mode: String)
signal time_preset(name: String)
signal game_action(action: String, person_id: int, building_id: int, village: String)
signal debug_action(action: String)
signal sheet_changed(which: String)
signal panel_changed(open: bool)
signal panel_requested(tab: String)
signal guide_dismissed
signal mute_changed(muted: bool)
signal sensitivity_changed(value: float)
signal build_kind_hover(kind: String)
signal stick_candidate(pos: Vector2)
signal stick_tapped(pos: Vector2)
signal multitouch_started

const HudData = preload("res://scripts/hud_data.gd")
const HudChrome = preload("res://scripts/hud_chrome.gd")
const HudPress = preload("res://scripts/hud_press.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
const ActionSheet = preload("res://scripts/action_sheet.gd")
const ActionGrid = preload("res://scripts/action_grid.gd")
const HudModes = preload("res://scripts/hud_modes.gd")
const VERBS = HudData.VERBS
const CONTEXTS = HudData.CONTEXTS
const CATEGORIES = HudData.CATEGORIES
const CREAM := Color("fff0cf")
const TEAL := Color("75ebce")
const UI_PREFS := "user://diorama-ui.cfg"
const JOY_RADIUS := 62.0
const JOY_DEADZONE := 0.10
const JOY_BASE_SIZE := 200.0
const JOY_KNOB_SIZE := 88.0
const MOUSE_TOUCH_ID := 999

var _safe := Vector4.ZERO
var _chrome := HudChrome.new()
var _modes := HudModes.new()
var _actions := ActionSheet.new()
var _menu := PauseMenu.new()
var _press := HudPress.new()
var _ignored: Dictionary = {}
var _pending: Dictionary = {}
var _opening := false
var _dewa := false
var _large := false
var _muted := false
var ui_scale_idx := 1
var cam_sens_idx := 1
var show_fps := false
var _fps_label: Label
const UI_SCALES := [0.85, 1.0, 1.15]
const UI_NAMES := ["Kecil", "Sedang", "Besar"]
const SENS := [0.6, 1.0, 1.5]
const SENS_NAMES := ["Pelan", "Biasa", "Cepat"]

var joystick_vector := Vector2.ZERO
var joystick_pos := Vector2.ZERO
var _joy_base: Panel
var _joy_knob: Panel
var _joy_touch := -1
var _joy_origin := Vector2.ZERO
var _joy_rest := Vector2.ZERO
var _stick_started := -1
var _pointers: Dictionary = {}

var _context_kind := "lahan"
var _context_label := "Lahan Kosong"
var _primary_override := ""
var _dialogue_origin := ""
var _festival_active := false
var _healer_near := false
var _follower_state := ""
var _previews: Dictionary = {}
var market_stock := ""

var _sheet: PanelContainer
var _sheet_list: GridContainer
var _sheet_open := ""
var _panel: PanelContainer
var _panel_tab := "Jeda"
var _panel_body: Label
var _panel_scroll: ScrollContainer
var _tab_btns: Dictionary
var _panel_texts := {"Kronik": "", "Gelar": "", "Faksi": ""}
var _debug_btn: Button
var _debug_panel: VBoxContainer
var _clock_label: Label
var _fps := ""

var _cluster: VBoxContainer
var _primary_btn: Button
var _primary_icon: Control
var _near_pill: PanelContainer
var _near_label: Label
var _target_btn: Button
var _top_row: HBoxContainer
var _pause_btn: Button
var _return_btn: Button
var _status_card: PanelContainer
var _urgent: Label
var _work_panel: PanelContainer
var _guide: PanelContainer
var _guide_label: Label
var _toast: Label
var _toast_bg: Panel
var _toast_queue: Array = []
var _toast_source := ""
var _toast_until := 0.0


static func all_reachable_actions() -> Array:
	return HudData.all_reachable_actions()


func _card_style(radius: int = 18) -> StyleBoxFlat:
	return HudChrome.card_style(radius)


func _label(text: String, size: int, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func wood_button(text: String, width: float = 120.0, height: float = 64.0,
		accent: String = "") -> Button:
	return HudChrome.wood_button(text, width, height, accent)


func _ready() -> void:
	_update_safe_area()
	_build_joystick()
	_build_cluster()
	_build_status()
	_build_messages()
	_modes.build(self)
	_actions.build(self)
	_sheet = _actions.panel
	_sheet_list = _actions.list
	_menu.build(self)
	_panel = _menu.panel
	_panel_body = _menu.body
	_panel_scroll = _menu.scroll
	_tab_btns = _menu.tabs
	_debug_btn = _tab_btns["Debug"]
	_debug_panel = _menu.debug_panel
	_clock_label = _menu.clock
	_fps_label = _label("", 16, TEAL)
	_fps_label.position = Vector2(20, 118)
	_fps_label.hide()
	add_child(_fps_label)
	_load_settings()
	set_muted_label(_muted)
	_set_button_size(_large)
	_apply_settings(false)
	get_tree().root.size_changed.connect(_on_viewport_resized)
	_set_chrome_visible(true)


func _build_cluster() -> void:
	_top_row = HBoxContainer.new()
	_top_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_top_row.alignment = BoxContainer.ALIGNMENT_END
	_top_row.add_theme_constant_override("separation", 12)
	add_child(_top_row)
	_return_btn = wood_button("Ke Karakter", 164, 64, "teal")
	_return_btn.pressed.connect(_choose_menu.bind("Karakter"))
	_top_row.add_child(_return_btn)
	_pause_btn = wood_button("     Jeda", 118)
	_pause_btn.add_child(HudChrome.Carving.new("pause"))
	_pause_btn.pressed.connect(_open_panel.bind("Jeda"))
	_top_row.add_child(_pause_btn)
	_cluster = VBoxContainer.new()
	_cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_cluster.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cluster.alignment = BoxContainer.ALIGNMENT_END
	_cluster.add_theme_constant_override("separation", 12)
	add_child(_cluster)
	_near_pill = PanelContainer.new()
	var target_style := _card_style(15)
	target_style.bg_color = Color("21170f")
	_near_pill.add_theme_stylebox_override("panel", target_style)
	_cluster.add_child(_near_pill)
	_target_btn = Button.new()
	_target_btn.flat = true
	_target_btn.pressed.connect(open_target)
	_target_btn.add_child(HudChrome.Carving.new("target"))
	_near_pill.add_child(_target_btn)
	_near_label = _label("", 20)
	_near_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_near_label.offset_left = 34
	_near_label.offset_right = -34
	_near_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_near_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_near_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_target_btn.add_child(_near_label)
	_primary_btn = wood_button("", 0, 104, "teal")
	_primary_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := _primary_btn.get_theme_stylebox(state) as StyleBoxFlat
		style.content_margin_left = 61
		style.content_margin_right = 18
		style.content_margin_top = 10
		style.content_margin_bottom = 13
	_primary_icon = ActionGrid.IconBadge.new("talk", TEAL)
	_primary_icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_primary_icon.offset_left = 10
	_primary_icon.offset_top = -29
	_primary_icon.offset_right = 66
	_primary_icon.offset_bottom = 29
	_primary_btn.add_child(_primary_icon)
	_primary_btn.add_child(HudChrome.Carving.new("grain"))
	bind_action(_primary_btn, _commit_primary, false)
	_cluster.add_child(_primary_btn)


func _build_status() -> void:
	_status_card = PanelContainer.new()
	var style := _card_style()
	style.bg_color = Color("632e1d")
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_status_card.add_theme_stylebox_override("panel", style)
	_status_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_urgent = _label("", 21)
	_status_card.add_child(_urgent)
	add_child(_status_card)


func set_player(name_text: String, title_text: String, hunger: float,
		fatigue: float, health: float, wood: int, food: int,
		coal: float, trust: float, village: String = "A", stock: float = 0.0) -> void:
	_menu.set_player(name_text, title_text, hunger, fatigue, health, wood, food, coal, trust, village, stock)
	_actions.bara = coal
	_actions.percaya = trust
	_actions.village = village
	_actions.wood = wood
	set_condition(hunger, fatigue, health)


func set_build_stock(wood: int) -> void:
	_actions.wood = wood


func set_condition(hunger: float, fatigue: float, health: float) -> void:
	if _modes.explore != null:
		_modes.set_condition(hunger, fatigue, health)
	var warnings: Array[String] = []
	if hunger >= 80:
		warnings.append("Lapar · makan")
	if fatigue >= 85:
		warnings.append("Lelah · tidur")
	if health < 60:
		warnings.append("Terluka · cari perawat")
	if _urgent.text == "\n".join(warnings):
		return
	_urgent.text = "\n".join(warnings)
	_status_card.reset_size()
	_status_card.visible = false


func set_clock(text: String) -> void:
	_clock_label.text = text
	if _modes.clock_label != null:
		_modes.set_clock(text)


func set_guide(text: String) -> void:
	if _guide_label.text == text:
		return
	_guide_label.text = text
	_guide.visible = not _modal() and not _dewa and text != ""
	_position_toast()


func set_work_progress(label_text: String, frac: float) -> void:
	_chrome.set_work(label_text, frac)


func _build_messages() -> void:
	_chrome.build_guide(self, _safe, _card_style(), func() -> void: guide_dismissed.emit())
	_guide = _chrome.guide
	_guide_label = _chrome.guide_label
	_guide.resized.connect(_position_toast)
	_work_panel = _chrome.build_work(self, _safe, _card_style())
	_toast_bg = Panel.new()
	_toast_bg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_bg.add_theme_stylebox_override("panel", _card_style(14))
	_toast_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_bg.visible = false
	_toast_bg.name = "ToastBg"
	add_child(_toast_bg)
	_toast = _label("", 21)
	_toast.add_theme_constant_override("line_spacing", 0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.visible = false
	add_child(_toast)


## Antrian pesan berprioritas: hasil aksi lokal dan luka
## prioritas 2 tidak pernah dibuang demi event dunia. Yang
## dibuang saat penuh adalah pesan prioritas terendah tertua.
func set_message(text: String, priority: int = 0) -> void:
	if text == "" or _toast == null:
		return
	if _toast_source == text:
		return
	for entry in _toast_queue:
		if String(entry["text"]) == text:
			entry["priority"] = maxi(int(entry["priority"]), priority)
			return
	_toast_queue.append({"text": text, "priority": priority})
	while _toast_queue.size() > 12:
		var drop := -1
		var drop_priority := 99
		for i in _toast_queue.size():
			var pr = int(_toast_queue[i]["priority"])
			if pr <= drop_priority:
				drop_priority = pr
				drop = i
		if drop < 0:
			break
		_toast_queue.remove_at(drop)
	if _toast.text == "" and not _modal():
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_source = ""
		_toast.text = ""
		_toast.visible = false
		_toast_bg.visible = false
		return
	var best := 0
	for i in _toast_queue.size():
		if int(_toast_queue[i]["priority"]) \
				> int(_toast_queue[best]["priority"]):
			best = i
	_toast_source = _toast_queue[best]["text"]
	var text := String(_toast_queue[best].get("rest", _toast_source))
	# Percakapan panjang dibaca per bagian supaya papan tidak
	# menutupi nama sasaran, juga ketika tombol besar dipakai.
	const LIMIT := 160
	if text.length() > LIMIT:
		var end := text.rfind(". ", LIMIT - 1) + 1
		if end < 60:
			end = text.rfind(" ", LIMIT)
		if end <= 0:
			end = LIMIT
		_toast_queue[best]["rest"] = text.substr(end).strip_edges()
		text = text.left(end)
	else:
		_toast_queue.remove_at(best)
	_toast.text = text
	_position_toast()
	_toast.visible = true
	_toast_bg.visible = true
	_toast_until = Time.get_ticks_msec() / 1000.0 \
		+ clampf(3.2 + float(text.length()) / 34.0, 3.6, 9.0)


func _position_toast() -> void:
	if _toast.text == "":
		return
	var text := _toast.text
	var vp := get_viewport().get_visible_rect().size
	var right_margin := 366.0 if _dewa else maxf(300.0, _modes.interact.size.x + 32)
	var width := minf(640, vp.x - _safe.x - _safe.z - 300 - right_margin)
	var left := clampf(-width * 0.5, _safe.x + 300 - vp.x * 0.5,
		vp.x * 0.5 - _safe.z - right_margin - width)
	var font := _toast.get_theme_font("font")
	var lines := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER,
		width - 24, _toast.get_theme_font_size("font_size"))
	var top: float = _guide.offset_bottom + 12 if _guide.visible else _guide.offset_top
	for ctrl in [_toast, _toast_bg]:
		var inset := 12 if ctrl == _toast else 0
		ctrl.offset_left = left + inset
		ctrl.offset_right = left + width - inset
		ctrl.offset_top = top
		ctrl.offset_bottom = top + 22 + lines.y


func _update_safe_area() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x > 0 and safe.size.x > 0:
		var vp := get_viewport().get_visible_rect().size
		var sx := vp.x / float(win.x)
		var sy := vp.y / float(win.y)
		_safe = Vector4(safe.position.x * sx, safe.position.y * sy,
			(win.x - safe.position.x - safe.size.x) * sx,
			(win.y - safe.position.y - safe.size.y) * sy)
		_safe = Vector4(clampf(_safe.x, 0, 80), clampf(_safe.y, 0, 80),
			clampf(_safe.z, 0, 80), clampf(_safe.w, 0, 80))


func _set_button_size(large: bool) -> void:
	_large = large
	_target_btn.custom_minimum_size.y = 80 if large else 64
	_primary_btn.custom_minimum_size.y = 130 if large else 104
	_pause_btn.custom_minimum_size = Vector2(148, 80) if large else Vector2(120, 64)
	_near_label.add_theme_font_size_override("font_size", 23 if large else 20)
	_on_viewport_resized()
	_apply_context()


func _on_viewport_resized() -> void:
	_stick_started = -1
	if action_held():
		_cancel_pointer()
	_update_safe_area()
	var vp := get_viewport().get_visible_rect().size
	_joy_rest = Vector2(140.0 + _safe.x, vp.y - 140.0 - _safe.w
		- (260.0 if _sheet_open == "Bangun" else 0.0))
	if _joy_touch == -1:
		_joy_origin = _joy_rest
		_place_joystick(_joy_rest)
	_cluster.offset_right = -26 - _safe.z
	_cluster.offset_left = _cluster.offset_right - (368 if _large else 310)
	_cluster.offset_bottom = -30 - _safe.w
	_cluster.offset_top = _cluster.offset_bottom - (232 if _large else 186)
	_top_row.offset_top = 20 + _safe.y
	_top_row.offset_bottom = _top_row.offset_top + (80 if _large else 64)
	_top_row.offset_right = -24 - _safe.z
	_top_row.offset_left = _top_row.offset_right - _pause_btn.custom_minimum_size.x \
		- (176 if _dewa else 0)
	_status_card.position = Vector2(20 + _safe.x, 20 + _safe.y)
	_modes.layout(vp, _safe)
	# Sisakan ruang untuk jam dan panel kanan, juga pada ukuran UI besar.
	var margin := maxf(300.0, _modes.interact.size.x + 32)
	var guide_w := minf(660, vp.x - _safe.x - _safe.z - 2 * margin)
	_guide.offset_left = (_safe.x - _safe.z - guide_w) * 0.5
	_guide.offset_right = _guide.offset_left + guide_w
	_guide.offset_top = _modes.clock_pill.get_rect().end.y + 12
	_guide.offset_bottom = _guide.offset_top + 80
	_position_toast()
	_work_panel.offset_right = minf(270, vp.x * 0.5 + _cluster.offset_left - 16)
	_work_panel.offset_left = _work_panel.offset_right - 540
	_actions.resize(vp, _safe)
	_menu.resize(vp, _safe)


func _modal() -> bool:
	# Bangun bukan modal: pemain tetap jalan, kamera tetap geser,
	# ghost digeser ketuk/seret dunia sambil katalog terbuka.
	return (_sheet_open != "" and _sheet_open != "Bangun") or _panel.visible


func _set_chrome_visible(v: bool) -> void:
	_cluster.visible = v and not _dewa
	_joy_base.visible = v and not _dewa
	_joy_knob.visible = v and not _dewa
	_top_row.visible = v
	_return_btn.visible = v and _dewa
	_status_card.visible = false
	_modes.set_visible_explore(v)
	_modes.refresh_interact(_context_kind, _context_label, _previews, not v, _dewa)
	# Aksi utama selalu kanan bawah jempol, panel sasaran kanan
	# atas tidak pernah menggantikannya.
	_cluster.visible = v and not _dewa
	_primary_btn.visible = true
	_near_pill.visible = not _modes.interact.visible
	_guide.visible = v and not _dewa and _guide_label.text != ""
	if v and _toast.text == "":
		_show_next_toast()
	else:
		_toast.visible = v
		_toast_bg.visible = v
		_position_toast()
	if not v and joystick_active():
		end_joystick(_joy_touch)


func dewa_active() -> bool:
	return _dewa


func set_dewa(active: bool) -> void:
	_dewa = active
	if active and joystick_active():
		end_joystick(_joy_touch)
	_set_chrome_visible(not _modal())
	_on_viewport_resized()


func set_muted_label(value: bool) -> void:
	_muted = value
	if _menu and not _menu.setting_btns.is_empty():
		_menu.setting_btns["suara"].text = "Suara: " + ("Mati" if _muted else "Nyala")


func _load_settings() -> void:
	var prefs := ConfigFile.new()
	if prefs.load(UI_PREFS) == OK:
		_large = prefs.get_value("ui", "besar", false)
		ui_scale_idx = clampi(int(prefs.get_value("ui", "skala", 1)), 0, 2)
		cam_sens_idx = clampi(int(prefs.get_value("ui", "kamera", 1)), 0, 2)
		show_fps = bool(prefs.get_value("ui", "fps", false))
		_muted = bool(prefs.get_value("ui", "suara_mati", _muted))


func _save_settings() -> void:
	var prefs := ConfigFile.new()
	prefs.load(UI_PREFS)
	prefs.set_value("ui", "besar", _large)
	prefs.set_value("ui", "skala", ui_scale_idx)
	prefs.set_value("ui", "kamera", cam_sens_idx)
	prefs.set_value("ui", "fps", show_fps)
	prefs.set_value("ui", "suara_mati", _muted)
	if prefs.save(UI_PREFS) != OK:
		set_message("Pengaturan hanya berlaku sampai keluar.", 1)


func _apply_settings(save: bool = true) -> void:
	_modes.ui_scale = UI_SCALES[ui_scale_idx]
	_modes._signature = ""
	_fps_label.visible = show_fps
	sensitivity_changed.emit(SENS[cam_sens_idx])
	var b: Dictionary = _menu.setting_btns
	if not b.is_empty():
		b["ui"].text = "Ukuran UI: " + UI_NAMES[ui_scale_idx]
		b["suara"].text = "Suara: " + ("Mati" if _muted else "Nyala")
		b["kamera"].text = "Sensitivitas kamera: " + SENS_NAMES[cam_sens_idx]
		b["fps"].text = "Tampilkan FPS: " + ("Ya" if show_fps else "Tidak")
	if save:
		_save_settings()
	_on_viewport_resized()


func cycle_setting(key: String) -> void:
	match key:
		"ui": ui_scale_idx = (ui_scale_idx + 1) % 3
		"kamera": cam_sens_idx = (cam_sens_idx + 1) % 3
		"fps": show_fps = not show_fps
		"suara":
			set_muted_label(not _muted)
			mute_changed.emit(_muted)
	_apply_settings()


func _choose_menu(which: String) -> void:
	if action_held():
		return
	match which:
		"Suara":
			set_muted_label(not _muted)
			mute_changed.emit(_muted)
		"Ukuran":
			_set_button_size(not _large)
			var prefs := ConfigFile.new()
			prefs.set_value("ui", "besar", _large)
			if prefs.save(UI_PREFS) != OK:
				set_message("Ukuran hanya berlaku sampai keluar.", 1)
		"Karakter", "Dewa":
			_close_panel()
			set_dewa(which == "Dewa")
			camera_preset.emit(which.to_lower())
		"Bangun", "Kuasa", "Diri":
			_toggle_sheet(which)
		_:
			_open_panel(which)


func _open_panel(tab: String = "Jeda") -> void:
	if action_held() or _sheet_open != "":
		return
	var opening := not _panel.visible
	_panel_tab = tab
	_chrome.reset_drag()
	_menu.show_tab(tab)
	if tab == "Jeda":
		_menu.update_camera(_dewa)
	_set_chrome_visible(false)
	if opening:
		panel_changed.emit(true)
	if tab != "Jeda":
		panel_requested.emit(tab)
	_panel_body.text = _panel_texts.get(tab, "")


func _close_panel() -> void:
	if action_held() or not _panel.visible:
		return
	_chrome.reset_drag()
	_panel.hide()
	panel_changed.emit(false)
	_set_chrome_visible(true)


func set_panel_texts(kronik: String, gelar: String, faksi: String) -> void:
	_panel_texts = {"Kronik": kronik, "Gelar": gelar, "Faksi": faksi}
	if _panel.visible:
		_panel_body.text = _panel_texts.get(_panel_tab, "")


func set_fps(value: float) -> void:
	_fps = "FPS %.0f" % value
	if _fps_label:
		_fps_label.text = _fps


func set_debug_note(text: String) -> void:
	_menu.debug_note.text = text


func set_debug_text(text: String) -> void:
	_menu.debug_text.text = text + "\n" + _fps


func open_target() -> void:
	_toggle_sheet("Lainnya")


func _toggle_sheet(which: String) -> void:
	if action_held():
		return
	if _sheet_open == which:
		_close_sheet()
		return
	_close_panel()
	if _sheet_open != "":
		_actions.close()
	_sheet_open = which
	_set_chrome_visible(which == "Bangun")
	_on_viewport_resized()
	_opening = true
	sheet_changed.emit(which)
	_opening = false
	_actions.open(which)


func _close_sheet() -> void:
	if action_held() or _sheet_open == "":
		return
	_sheet_open = ""
	_actions.close()
	_set_chrome_visible(true)
	_on_viewport_resized()
	sheet_changed.emit("")


func _sheet_actions() -> Array:
	return _actions.actions()


func _refresh_open_sheet() -> void:
	if not _opening and _sheet_open != "" and not action_held():
		_actions.refresh()


## Penulis konteks dari siklus simulasi, panduan, dan sentuhan dunia
## tidak boleh mengganti isi tombol selama pointer masih di atasnya.
func _set_context(key: String, value: Variant) -> void:
	if action_held():
		_pending[key] = value
		return
	if key != "_previews" and get(key) == value:
		return
	set(key, value)
	_apply_context()
	_refresh_open_sheet()


func set_dialogue_origin(origin: String) -> void:
	_set_context("_dialogue_origin", origin)


func set_festival_active(active: bool) -> void:
	_set_context("_festival_active", active)


func set_healer_near(active: bool) -> void:
	_set_context("_healer_near", active)


func set_follower_state(state_text: String) -> void:
	_set_context("_follower_state", state_text)


func set_action_previews(previews: Dictionary) -> void:
	_set_context("_previews", previews)


func set_primary_override(action: String) -> void:
	_set_context("_primary_override", action)


func set_context_kind(kind: String, label_text: String) -> void:
	_set_context("_context_kind", kind if CONTEXTS.has(kind) else "lahan")
	_set_context("_context_label", label_text)


func _primary_action() -> String:
	return _primary_override if _primary_override != "" \
		else String(CONTEXTS[_context_kind][0])


func _apply_context() -> void:
	if _primary_btn == null:
		return
	_near_label.text = _context_label
	var action := _primary_action()
	var prev: Dictionary = _previews.get(action, {})
	var available := action == "" or bool(prev.get("ok", false))
	var label := String(CONTEXTS[_context_kind][1])
	var detail := ""
	var danger := false
	if action != "":
		label = String(prev.get("label", VERBS[action][0]))
		detail = String(prev.get("cost", VERBS[action][2]))
		danger = bool(prev.get("danger", false)) or HudData.requires_hold(action)
		if action == "bantu" and String(prev.get("wage_short", "")) != "":
			label = "Bantu Kerja · " + String(prev["wage_short"])
			detail = "45 mnt"
		elif action == "tidur" and String(prev.get("desc", "")) != "":
			# Bayaran atau utang dan jam bangun terlihat sebelum ketuk.
			detail = String(prev["desc"]).trim_prefix("Tidur siang di ").trim_prefix("Tidur malam di ")
		elif action == "pompa" and String(prev.get("desc_short", "")) != "":
			detail = String(prev["desc_short"]) + " · " + detail
		if not available:
			detail = String(prev.get("reason", ""))
			if detail.contains("terlalu jauh"):
				detail = "Terlalu jauh, dekati lagi"
			if detail == "":
				detail = "Belum siap"
		elif danger:
			label = "Tahan · " + label
	_primary_btn.disabled = not available
	_primary_btn.set_meta("action", action)
	_primary_btn.set_meta("preview", prev)
	_primary_btn.set_meta("hud_danger", danger)
	if detail.length() > 56:
		detail = detail.left(53) + "..."
	_primary_btn.clip_text = true
	_primary_btn.text = label + ("\n" + detail if detail != "" else "")
	var count := _primary_btn.text.length()
	var font := 18 if count > 48 else 21 if count > 24 else 24
	_primary_btn.add_theme_font_size_override("font_size", font + (3 if _large else 0))
	_primary_icon.kind = ActionGrid.ICONS.get(action, "tree" if _context_kind == "lahan" else "house")
	_primary_icon.accent = TEAL if available else Color("b2a692")
	_primary_icon.queue_redraw()
	if _modes.interact != null:
		_modes.refresh_interact(_context_kind, _context_label, _previews,
			_modal() or _sheet_open in ["Bangun", "Kuasa"], _dewa)
		_cluster.visible = not _modal() and not _dewa
		_primary_btn.visible = true
		_near_pill.visible = not _modes.interact.visible


func _commit_primary() -> void:
	var action := String(_primary_btn.get_meta("action"))
	if action == "":
		open_target()
		return
	var prev: Dictionary = _primary_btn.get_meta("preview")
	if not bool(prev.get("ok", false)):
		return
	game_action.emit(action, int(prev.get("person_id", -1)),
		int(prev.get("building_id", -1)), String(prev.get("village", "")))


static func joystick_vector_from(origin: Vector2, pos: Vector2) -> Vector2:
	var offset := pos - origin
	if offset.length() > JOY_RADIUS:
		offset = offset.normalized() * JOY_RADIUS
	var v := offset / JOY_RADIUS
	if v.length() < JOY_DEADZONE:
		return Vector2.ZERO
	return v


static func is_joystick_zone(pos: Vector2, viewport_size: Vector2,
		excluded: Array = []) -> bool:
	for rect in excluded:
		if (rect as Rect2).has_point(pos):
			return false
	return pos.x < viewport_size.x * 0.46 and pos.y > viewport_size.y * 0.38


func _build_joystick() -> void:
	_joy_base = Panel.new()
	_joy_base.size = Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE)
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.20, 0.15, 0.10, 0.35)
	base_style.set_corner_radius_all(int(JOY_BASE_SIZE / 2.0))
	base_style.border_color = Color(0.953, 0.898, 0.765, 0.4)
	base_style.set_border_width_all(3)
	_joy_base.add_theme_stylebox_override("panel", base_style)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.modulate.a = 0.55
	add_child(_joy_base)
	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE)
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.784, 0.639, 0.361, 0.92)
	knob_style.set_corner_radius_all(int(JOY_KNOB_SIZE / 2.0))
	knob_style.border_color = Color(0.235, 0.165, 0.071, 0.8)
	knob_style.set_border_width_all(3)
	_joy_knob.add_theme_stylebox_override("panel", knob_style)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_knob)


func _place_joystick(origin: Vector2) -> void:
	_joy_base.position = origin - Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE) * 0.5
	_joy_knob.position = origin - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5


func joystick_active() -> bool:
	return _joy_touch != -1


func begin_joystick(touch_id: int, pos: Vector2) -> bool:
	if _joy_touch != -1:
		return false
	_joy_touch = touch_id
	_stick_started = -1
	_joy_origin = pos
	joystick_pos = pos
	joystick_vector = Vector2.ZERO
	_place_joystick(pos)
	_joy_base.modulate.a = 1.0
	# Di luar lingkaran istirahat, sentuhan singkat juga dapat
	# memilih orang atau benda. Gerak analog tidak ditunda.
	if pos.distance_to(_joy_rest) > JOY_BASE_SIZE * 0.5 \
			and _pointers.size() <= 1 and not _modal() and not _dewa:
		_stick_started = Time.get_ticks_msec()
		stick_candidate.emit(pos)
	return true


func drag_joystick(touch_id: int, pos: Vector2) -> bool:
	if touch_id != _joy_touch:
		return false
	joystick_pos = pos
	if pos.distance_to(_joy_origin) > 10.0:
		_stick_started = -1
	joystick_vector = joystick_vector_from(_joy_origin, pos)
	var raw_offset := pos - _joy_origin
	if raw_offset.length() > JOY_RADIUS:
		raw_offset = raw_offset.normalized() * JOY_RADIUS
	_joy_knob.position = _joy_origin + raw_offset \
		- Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5
	return true


func end_joystick(touch_id: int) -> bool:
	if touch_id != _joy_touch:
		return false
	_joy_touch = -1
	_stick_started = -1
	joystick_vector = Vector2.ZERO
	_joy_origin = _joy_rest
	_place_joystick(_joy_rest)
	_joy_base.modulate.a = 0.55
	return true


func bind_action(b: Button, callback: Callable, danger: bool) -> void:
	_press.bind(b, callback, danger)


func action_held() -> bool:
	return _press.pointer != -1


func _finish_pointer(commit: bool) -> void:
	var old_sheet := _sheet_open
	_press.finish(commit)
	if not _pending.is_empty():
		# Membuka lembar mengambil pratinjau baru dari main. Jangan
		# menimpanya dengan pembaruan saat papan nama masih ditekan.
		if old_sheet == _sheet_open or _sheet_open == "":
			for key in _pending:
				set(key, _pending[key])
			_apply_context()
			_refresh_open_sheet()
		_pending.clear()


func _cancel_pointer() -> void:
	if action_held():
		_ignored[_press.pointer] = true
		_finish_pointer(false)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_pointer()
		_ignored.clear()
		_pointers.clear()
		_chrome.reset_drag()
		if joystick_active():
			end_joystick(_joy_touch)


func excluded_rects() -> Array:
	var out: Array = []
	for ctrl in [_top_row, _cluster, _guide, _sheet, _panel]:
		if ctrl != null and ctrl.visible:
			out.append(ctrl.get_global_rect())
	return out


func _back() -> void:
	if action_held():
		_cancel_pointer()
	elif _actions.confirming != "":
		_actions.reset_confirmation()
	elif _sheet_open != "":
		_close_sheet()
	elif _panel.visible:
		if _panel_tab == "Jeda":
			_close_panel()
		else:
			_open_panel()
	else:
		_open_panel()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
		return
	if not action_held() and _chrome.panel_drag(event, _panel, _panel_scroll):
		get_viewport().set_input_as_handled()
		return
	var handled := false
	if event is InputEventScreenTouch:
		handled = _pointer(event.index, event.position, event.pressed,
			not event.pressed or event.canceled, event.canceled)
	elif event is InputEventScreenDrag:
		handled = _pointer(event.index, event.position, false, false)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			handled = _pointer(MOUSE_TOUCH_ID, event.position, event.pressed,
				not event.pressed or event.canceled, event.canceled)
	elif event is InputEventMouseMotion:
		handled = _pointer(MOUSE_TOUCH_ID, event.position, false, false)
	else:
		return
	if handled or _modal():
		get_viewport().set_input_as_handled()


func _pointer(id: int, pos: Vector2, down: bool, up: bool, canceled: bool = false) -> bool:
	if up:
		_pointers.erase(id)
	elif down:
		_stick_started = -1
		_pointers[id] = true
		if _pointers.size() > 1:
			multitouch_started.emit()
		_ignored.erase(id)
	if _ignored.has(id):
		if up:
			_ignored.erase(id)
		return true
	if id == _joy_touch:
		if not up:
			return drag_joystick(id, pos)
		var origin := _joy_origin
		var tapped := _stick_started >= 0 and not canceled and not _modal() \
			and not _dewa and pos.distance_to(origin) <= 10.0 \
			and Time.get_ticks_msec() - _stick_started < 300
		end_joystick(id)
		if tapped:
			stick_tapped.emit(origin)
		return true
	if action_held():
		if id == _press.pointer:
			if up:
				_finish_pointer(not canceled and _press.inside(pos))
			elif not _press.inside(pos):
				_cancel_pointer()
			return true
		if down:
			_ignored[id] = true
			return true
		return false
	if not down or canceled:
		return false
	var button := _press.find_button(self, pos)
	if button != null:
		_press.begin(id, button)
		return true
	if not _dewa and not _modal() and is_joystick_zone(pos,
			get_viewport().get_visible_rect().size, excluded_rects()):
		return begin_joystick(id, pos)
	return false


func _process(delta: float) -> void:
	_press.update()
	_chrome.process_inertia(delta, _panel, _panel_scroll)
	if _modal() and _toast.visible:
		_toast_until += delta
	elif _toast.visible and Time.get_ticks_msec() / 1000.0 > _toast_until:
		_show_next_toast()
