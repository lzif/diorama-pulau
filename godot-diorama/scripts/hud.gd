extends CanvasLayer
## HUD kontekstual: status ringkas, jam, joystick, kluster aksi,
## sheet Lainnya dan kategori. Tanpa grid tombol permanen.
signal camera_preset(mode: String)
signal time_preset(name: String)
signal game_action(action: String, person_id: int, building_id: int, village: String)
signal debug_action(action: String)
signal sheet_changed(which: String)
signal panel_changed(open: bool)
signal guide_dismissed
signal mute_changed(muted: bool)
signal build_kind_hover(kind: String)
const DialogueSheet = preload("res://scripts/dialogue_sheet.gd")
var joystick_vector := Vector2.ZERO
var joystick_pos := Vector2.ZERO
var _muted := false
var _mute_btn: Button = null


func set_muted_label(value: bool) -> void:
	_muted = value
	if _mute_btn != null:
		_mute_btn.text = "✕" if _muted else "♪"
const JOY_RADIUS := 62.0
const JOY_DEADZONE := 0.10
const JOY_BASE_SIZE := 200.0
const JOY_KNOB_SIZE := 88.0
const MOUSE_TOUCH_ID := 999
const CREAM := Color(0.953, 0.898, 0.765)
const GOLD := Color(0.851, 0.753, 0.541)
const GOLD_DIM := Color(0.804, 0.733, 0.573)
const TEAL := Color(0.341, 0.851, 0.773)
const TEAL_LIGHT := Color(0.561, 0.910, 0.847)
const CARD_BG := Color(0.145, 0.114, 0.086, 0.92)
const CARD_BORDER := Color(0.788, 0.639, 0.361, 0.55)
const DANGER := Color(1.0, 0.702, 0.639)
const HudData = preload("res://scripts/hud_data.gd")
const ActionGrid = preload("res://scripts/action_grid.gd")
const HudChrome = preload("res://scripts/hud_chrome.gd")
const VERBS = HudData.VERBS
const CONTEXTS = HudData.CONTEXTS
const CATEGORIES = HudData.CATEGORIES
static func all_reachable_actions() -> Array:
	return HudData.all_reachable_actions()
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
var _joy_base: Panel
var _joy_knob: Panel
var _joy_touch := -1
var _joy_origin := Vector2.ZERO
var _joy_rest := Vector2.ZERO
var _safe := Vector4.ZERO  # left, top, right, bottom
var _context_kind := "lahan"
var _context_label := "Lahan Kosong"
var _primary_btn: Button
var _near_label: Label
var _near_pill: PanelContainer
var _sheet: PanelContainer
var _sheet_title: Label
var _sheet_list: GridContainer
var _sheet_open := ""
var _sheet_signature := ""
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_scroll: ScrollContainer
var _chrome = HudChrome.new()
var _work_panel: PanelContainer
var _panel_tab := "Kronik"
var _tab_btns: Dictionary = {}
var _panel_texts := {"Kronik": "", "Gelar": "", "Faksi": ""}
var _name_label: Label
var _title_label: Label
var _bars: Dictionary = {}
var _bar_vals: Dictionary = {}
var _inv_labels: Dictionary = {}
var _inv_captions: Dictionary = {}
var _clock_label: Label
var _clock_pill: PanelContainer
var _status_card: PanelContainer
var _top_row: HBoxContainer
var _cluster: VBoxContainer
var _toast: Label
var _toast_bg: Panel
var _toast_queue: Array = []
var _toast_until := 0.0
var _fps: Label
var _debug_panel: PanelContainer
var _debug_text: Label
var _debug_btn: Button
var _dialogue_origin := ""
var _festival_active := false
var _healer_near := false
var _follower_state := ""
var _previews: Dictionary = {}
var _primary_override := ""
var _guide: PanelContainer
var _guide_label: Label
func _card_style(radius: int = 26) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = CARD_BG
	s.border_color = CARD_BORDER
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s
func _label(text: String, size: int, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
func _round_button(text: String, diameter: float, font_size: int,
		primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(diameter, diameter)
	b.size = Vector2(diameter, diameter)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color",
		Color(0.918, 1.0, 0.973) if primary else CREAM)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.165, 0.427, 0.365, 0.96) if primary else CARD_BG
	normal.border_color = Color(0.910, 0.812, 0.588) if primary else CARD_BORDER
	normal.set_border_width_all(3 if primary else 2)
	normal.set_corner_radius_all(int(diameter / 2.0))
	normal.shadow_color = Color(0, 0, 0, 0.45)
	normal.shadow_size = 10
	normal.shadow_offset = Vector2(0, 4)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.247, 0.490, 0.431, 0.98) if primary \
		else Color(0.20, 0.16, 0.11, 0.96)
	pressed.border_color = TEAL
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", pressed)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b
func _ready() -> void:
	_update_safe_area()
	_build_status_card()
	_build_clock()
	_build_top_buttons()
	_build_cluster()
	_build_debug()
	_build_sheet()
	_build_panel()
	_build_joystick()
	_toast_bg = Panel.new()
	_toast_bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_bg.add_theme_stylebox_override("panel", _card_style(22))
	_toast_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_bg.visible = false
	_toast_bg.name = "ToastBg"
	_toast_bg.z_index = 60
	add_child(_toast_bg)
	_toast = _label("", 23)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.visible = false
	_toast.z_index = 61
	add_child(_toast)
	_build_guide()
	_build_work_progress()
	_fps = _label("", 18, GOLD_DIM)
	_fps.visible = false
	add_child(_fps)
	get_tree().root.size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_apply_context()
	_layout_debug.call_deferred()
func _layout_debug() -> void:
	if _debug_btn == null or _status_card == null:
		return
	var top = maxf(228.0 + _safe.y,
		_status_card.get_global_rect().end.y + 10.0)
	_debug_btn.offset_top = top
	_debug_btn.offset_bottom = top + 48.0
func _build_work_progress() -> void:
	_work_panel = _chrome.build_work(self, _safe, _card_style(20))


func set_work_progress(label_text: String, frac: float) -> void:
	_chrome.set_work(label_text, frac)


func _build_guide() -> void:
	_chrome.build_guide(self, _safe, _card_style(24),
		func() -> void: guide_dismissed.emit())
	_guide = _chrome.guide
	_guide_label = _chrome.guide_label


func set_guide(text: String) -> void:
	if _guide == null:
		return
	_guide_label.text = text
	_guide.visible = text != "" and _sheet_open == "" \
		and not _panel.visible
## Antrian pesan berprioritas: hasil aksi lokal dan luka
## prioritas 2 tidak pernah dibuang demi event dunia. Yang
## dibuang saat penuh adalah pesan prioritas terendah tertua.
func set_message(text: String, priority: int = 0) -> void:
	if text == "" or _toast == null:
		return
	if _toast.visible and _toast.text == text:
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
			if pr < 2 and pr < drop_priority:
				drop_priority = pr
				drop = i
		if drop < 0:
			break
		_toast_queue.remove_at(drop)
	if not _toast.visible:
		_show_next_toast()
func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast.visible = false
		_toast_bg.visible = false
		return
	var best := 0
	for i in _toast_queue.size():
		if int(_toast_queue[i]["priority"]) \
				> int(_toast_queue[best]["priority"]):
			best = i
	var text: String = String(_toast_queue[best]["text"])
	_toast_queue.remove_at(best)
	_toast.text = text
	var vp := get_viewport().get_visible_rect().size
	var width = clampf(vp.x - 640.0, 400.0, 640.0)
	var lines = clampi(int(ceil(float(text.length()) / 48.0)), 1, 4)
	var height = 44.0 + float(lines) * 30.0
	for ctrl in [_toast, _toast_bg]:
		ctrl.offset_left = -width * 0.5
		ctrl.offset_right = width * 0.5
		ctrl.offset_top = -height - 96.0
		ctrl.offset_bottom = -96.0
	_toast.visible = true
	_toast_bg.visible = true
	_toast_until = Time.get_ticks_msec() / 1000.0 \
		+ clampf(3.2 + float(text.length()) / 34.0, 3.6, 9.0)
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
func _build_status_card() -> void:
	var card := PanelContainer.new()
	_status_card = card
	card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	card.offset_left = 18 + _safe.x
	card.offset_top = 16 + _safe.y
	card.offset_right = 300 + _safe.x
	card.offset_bottom = 218 + _safe.y
	card.add_theme_stylebox_override("panel", _card_style(26))
	add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	margin.add_child(box)
	_name_label = _label("Pengembara", 24)
	box.add_child(_name_label)
	_title_label = _label("pendatang", 16, GOLD)
	box.add_child(_title_label)
	var bar_colors := {"Lapar": Color(0.910, 0.639, 0.306),
		"Lelah": Color(0.604, 0.541, 0.878),
		"Badan": Color(0.878, 0.424, 0.478)}
	for key in ["Lapar", "Lelah", "Badan"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lab := _label(key, 16)
		lab.custom_minimum_size = Vector2(52, 0)
		row.add_child(lab)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = 50
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(118, 11)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0, 0, 0, 0.55)
		track.set_corner_radius_all(7)
		var fill := StyleBoxFlat.new()
		fill.bg_color = bar_colors[key]
		fill.set_corner_radius_all(7)
		bar.add_theme_stylebox_override("background", track)
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
		var val := _label("50", 16)
		val.custom_minimum_size = Vector2(40, 0)
		row.add_child(val)
		box.add_child(row)
		_bars[key] = bar
		_bar_vals[key] = val
	var sep := HSeparator.new()
	box.add_child(sep)
	var inv := HBoxContainer.new()
	inv.add_theme_constant_override("separation", 10)
	for key in ["Kayu", "Pangan", "Bara", "Percaya"]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var num := _label("0", 20, Color(1.0, 0.875, 0.624))
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(num)
		var lab2 := _label(key, 13, GOLD_DIM)
		lab2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(lab2)
		inv.add_child(cell)
		_inv_labels[key] = num
		_inv_captions[key] = lab2
	box.add_child(inv)
func _build_clock() -> void:
	var pill := PanelContainer.new()
	_clock_pill = pill
	pill.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pill.offset_left = -200
	pill.offset_right = 200
	pill.offset_top = 16 + _safe.y
	pill.offset_bottom = 70 + _safe.y
	var style := _card_style(27)
	pill.add_theme_stylebox_override("panel", style)
	add_child(pill)
	_clock_label = _label("Hari 1, 08:00, Pagi, semi", 21)
	_clock_label.clip_text = true
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(_clock_label)
func _build_top_buttons() -> void:
	var row := HBoxContainer.new()
	_top_row = row
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.offset_left = -470 - _safe.z
	row.offset_right = -20 - _safe.z
	row.offset_top = 16 + _safe.y
	row.offset_bottom = 128 + _safe.y
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for pair in [["Kronik", "Kronik", "▤"], ["Gelar", "Gelar", "★"],
			["Suara", "suara", "♪"],
			["Dewa", "", "◎"], ["Karakter", "", "◉"]]:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(76, 0)
		col.add_theme_constant_override("separation", 2)
		var b := _round_button(pair[2], 68, 30)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var tab := String(pair[1])
		var mode := String(pair[0]).to_lower()
		if tab == "suara":
			_mute_btn = b
			b.text = "✕" if _muted else "♪"
			b.pressed.connect(func() -> void:
				_muted = not _muted
				b.text = "✕" if _muted else "♪"
				mute_changed.emit(_muted))
		elif tab != "":
			b.pressed.connect(func() -> void: _open_panel(tab))
		else:
			b.pressed.connect(func() -> void: camera_preset.emit(mode))
		col.add_child(b)
		var lab := _label(pair[0], 16)
		var pill := StyleBoxFlat.new()
		pill.bg_color = CARD_BG
		pill.set_corner_radius_all(10)
		lab.add_theme_stylebox_override("normal", pill)
		lab.clip_text = true
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(lab)
		row.add_child(col)
func _build_cluster() -> void:
	var cluster := VBoxContainer.new()
	_cluster = cluster
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -470 - _safe.z
	cluster.offset_right = -24 - _safe.z
	cluster.offset_top = -400 - _safe.w
	cluster.offset_bottom = -24 - _safe.w
	cluster.alignment = BoxContainer.ALIGNMENT_END
	cluster.add_theme_constant_override("separation", 14)
	add_child(cluster)
	_near_pill = PanelContainer.new()
	_near_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	var near_style := StyleBoxFlat.new()
	near_style.bg_color = Color(0.07, 0.055, 0.04, 0.94)
	near_style.border_color = Color(0.910, 0.812, 0.588, 0.85)
	near_style.set_border_width_all(2)
	near_style.set_corner_radius_all(14)
	near_style.content_margin_left = 16
	near_style.content_margin_right = 16
	near_style.content_margin_top = 7
	near_style.content_margin_bottom = 7
	near_style.shadow_color = Color(0, 0, 0, 0.55)
	near_style.shadow_size = 8
	near_style.shadow_offset = Vector2(0, 3)
	_near_pill.add_theme_stylebox_override("panel", near_style)
	_near_label = _label("Dekat Lahan Kosong", 21, Color(1.0, 0.96, 0.86))
	_near_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_near_pill.add_child(_near_label)
	cluster.add_child(_near_pill)
	var cats := HBoxContainer.new()
	cats.alignment = BoxContainer.ALIGNMENT_END
	cats.add_theme_constant_override("separation", 14)
	for cat in ["Bangun", "Kuasa", "Dunia"]:
		var b := _round_button(cat, 96, 20)
		b.pressed.connect(func(c: String = cat) -> void: _toggle_sheet(c))
		cats.add_child(b)
	cluster.add_child(cats)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 18)
	var lainnya := _round_button("Lainnya", 100, 20)
	lainnya.size_flags_vertical = Control.SIZE_SHRINK_END
	lainnya.pressed.connect(func() -> void: _toggle_sheet("Lainnya"))
	bottom.add_child(lainnya)
	_primary_btn = _round_button("Tanam Pohon", 150, 26, true)
	_primary_btn.pressed.connect(func() -> void:
		var action = _primary_action()
		var prev: Dictionary = _previews.get(action, {})
		game_action.emit(action, int(prev.get("person_id", -1)),
			int(prev.get("building_id", -1)),
			String(prev.get("village", ""))))
	bottom.add_child(_primary_btn)
	cluster.add_child(bottom)
func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	_sheet.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sheet.offset_left = -688 - _safe.z
	_sheet.offset_right = -18 - _safe.z
	_sheet.offset_top = -692 - _safe.w
	_sheet.offset_bottom = -14 - _safe.w
	_sheet.add_theme_stylebox_override("panel", _card_style(32))
	_sheet.visible = false
	add_child(_sheet)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	_sheet.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var head := HBoxContainer.new()
	_sheet_title = _label("Lainnya", 30)
	_sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_sheet_title)
	var close := _round_button("×", 64, 32)
	close.pressed.connect(func() -> void: _close_sheet())
	head.add_child(close)
	box.add_child(head)
	# Grid ikon padat satu layar, tanpa scroll: maksimal 12 sel
	# 4 kolom x 3 baris, target sentuh jauh di atas 64px.
	_sheet_list = GridContainer.new()
	_sheet_list.columns = 4
	_sheet_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet_list.add_theme_constant_override("h_separation", 10)
	_sheet_list.add_theme_constant_override("v_separation", 10)
	box.add_child(_sheet_list)
func _sheet_actions() -> Array:
	var actions: Array = []
	var seen: Dictionary = {}
	if _sheet_open == "Lainnya" and _festival_active:
		for a in ["urunan-pesta", "ambil-jatah", "abaikan-pesta"]:
			seen[a] = true
			actions.append(a)
	if _sheet_open == "Lainnya" and _context_kind == "warga":
		if _follower_state == "bisa-diajak":
			seen["ajak-ikut"] = true
			actions.append("ajak-ikut")
		if _follower_state == "pengikut":
			for a in ["minta-bekal", "titip-penerus"]:
				seen[a] = true
				actions.append(a)
		if _healer_near:
			seen["minta-rawat"] = true
			actions.append("minta-rawat")
		if _dialogue_origin != "":
			for row in DialogueSheet.rows_for(_dialogue_origin):
				var a = String(row["action"])
				if not seen.has(a):
					seen[a] = true
					actions.append(a)
	var base: Array = CONTEXTS[_context_kind][2] \
		if _sheet_open == "Lainnya" \
		else HudData.category_actions(_sheet_open, _context_kind)
	for a in base:
		if not seen.has(String(a)):
			seen[String(a)] = true
			actions.append(String(a))
	# Cap 12 sel supaya grid selalu muat satu layar landscape.
	# Urutan khusus di depan, konteks mengisi sisanya. Kata kerja
	# yang terpangkas saat acara khusus tetap ada di kategori.
	if actions.size() > 12:
		actions.resize(12)
	return actions
func _sheet_signature_now() -> String:
	var parts: Array[String] = [_sheet_open, _context_kind,
		_context_label, _dialogue_origin, _follower_state,
		str(_festival_active), str(_healer_near)]
	for a in _sheet_actions():
		var prev: Dictionary = _previews.get(a, {})
		parts.append("%s|%s|%s|%s|%s|%d|%d|%s" % [a,
			String(prev.get("label", "")), String(prev.get("desc", "")),
			String(prev.get("cost", "")), str(prev.get("ok", true)) + String(prev.get("reason", "")),
			int(prev.get("person_id", -1)),
			int(prev.get("building_id", -1)),
			String(prev.get("village", ""))])
	return "\n".join(parts)
## Bangun ulang grid sheet saat preview berubah. Sim dibekukan
## main selama sheet terbuka, jadi sasaran tidak jalan pergi
## saat dibaca. Grid tidak pernah scroll.
func _build_sheet_rows() -> void:
	if _sheet_open == "":
		return
	_sheet_title.text = _context_label if _sheet_open == "Lainnya" \
		else _sheet_open
	for child in _sheet_list.get_children():
		_sheet_list.remove_child(child)
		child.queue_free()
	var actions := _sheet_actions()
	_sheet_list.columns = 4 if actions.size() > 8 \
		else 3 if actions.size() > 4 else 2
	for a in actions:
		_sheet_list.add_child(_verb_row(String(a)))
	_sheet_signature = _sheet_signature_now()
func _toggle_sheet(which: String) -> void:
	if _sheet_open == which:
		_close_sheet()
		return
	_sheet_open = which
	_sheet.visible = true
	_set_chrome_visible(false)
	sheet_changed.emit(which)
	_build_sheet_rows()
## Alasan pendek buat sel grid, alasan lengkap tetap tampil
## di toast saat sel ditap.
static func _short_reason(reason: String) -> String:
	var text := reason
	if text.contains(": "):
		text = text.split(": ", false, 1)[1]
	text = text.split(". ")[0].strip_edges()
	if text.length() > 46:
		text = text.left(43).strip_edges() + "…"
	return text[0].to_upper() + text.substr(1) if text != "" else reason


func _verb_row(action: String) -> Button:
	var info: Array = VERBS[action]
	var prev: Dictionary = _previews.get(action, {})
	var title = ActionGrid.short_label(action,
		String(prev.get("label", "")), String(info[0]))
	var desc = String(prev.get("desc", info[1]))
	var reason = String(prev.get("reason", ""))
	var ok = bool(prev.get("ok", true))
	if not ok and reason != "":
		desc = _short_reason(reason)
	elif action in DialogueSheet.ACTIONS and ok:
		var hint = "Dia melihatnya sendiri" \
			if _dialogue_origin == "langsung" else "Dia cuma dengar kabar"
		if not desc.contains(hint):
			desc += ". " + hint
	var cost_text = String(prev.get("cost", info[2]))
	var danger = bool(prev.get("danger", info[3]))
	var b := ActionGrid.make_cell(action, title, desc,
		cost_text, danger, ok)
	if action.begins_with("bangun-"):
		var hover_kind = action.trim_prefix("bangun-")
		b.mouse_entered.connect(func() -> void:
			build_kind_hover.emit(hover_kind))
		b.focus_entered.connect(func() -> void:
			build_kind_hover.emit(hover_kind))
	var person_id: int = int(prev.get("person_id", -1))
	var building_id: int = int(prev.get("building_id", -1))
	var village: String = String(prev.get("village", ""))
	b.pressed.connect(func(a := action, pid := person_id,
			bid := building_id, v := village,
			is_ok: bool = ok, why: String = reason) -> void:
		if not is_ok:
			# Sel redup bisa ditap: alasan lengkap terbaca,
			# sheet tetap terbuka, nol aksi terkirim.
			set_message(why if why != "" else "Belum bisa sekarang.", 2)
			return
		_close_sheet()
		game_action.emit(a, pid, bid, v))
	return b
func _close_sheet() -> void:
	_sheet_open = ""
	_sheet_signature = ""
	if _sheet != null:
		_sheet.visible = false
	_set_chrome_visible(true)
	sheet_changed.emit("")
## Debug tetap terlihat keputusan pemilik, termasuk saat sheet
## atau panel terbuka. Tombolnya di kiri bawah kartu status
## supaya tidak menutup tombol tutup sheet di kanan.
func _set_chrome_visible(v: bool) -> void:
	if _cluster != null:
		_cluster.visible = v
	if _top_row != null:
		_top_row.visible = v
	if _clock_pill != null:
		_clock_pill.visible = v
	if _guide != null:
		_guide.visible = v and _guide_label.text != ""
	if _debug_btn != null:
		_debug_btn.visible = true
	if not v and _debug_panel != null:
		_debug_panel.visible = false
func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -600 - _safe.z
	_panel.offset_right = 0
	_panel.offset_top = 0
	_panel.offset_bottom = 0
	var style := _card_style(0)
	style.corner_radius_top_left = 34
	style.corner_radius_bottom_left = 34
	style.bg_color = Color(0.11, 0.085, 0.06, 0.97)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.visible = false
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28 + int(_safe.z))
	margin.add_theme_constant_override("margin_top", 22 + int(_safe.y))
	margin.add_theme_constant_override("margin_bottom", 22)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	var head := HBoxContainer.new()
	_panel_title = _label("Kronik Pulau", 36)
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_panel_title)
	var close := _round_button("×", 64, 32)
	close.pressed.connect(func() -> void:
		_panel.visible = false
		panel_changed.emit(false)
		_set_chrome_visible(true))
	head.add_child(close)
	box.add_child(head)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	for tab in ["Kronik", "Gelar", "Faksi"]:
		var b := Button.new()
		b.text = tab
		b.custom_minimum_size = Vector2(0, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 23)
		b.pressed.connect(func(t: String = tab) -> void: _open_panel(t))
		tabs.add_child(b)
		_tab_btns[tab] = b
	box.add_child(tabs)
	var scroll := ScrollContainer.new()
	_panel_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Isi tidak merebut drag: label IGNORE, drag ditangani HUD
	# di _input supaya sentuh mulus walau emulate mouse mati.
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(scroll)
	_panel_body = _label("", 23)
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(_panel_body)
func _open_panel(tab: String) -> void:
	_panel_tab = tab
	_panel.visible = true
	panel_changed.emit(true)
	_set_chrome_visible(false)
	_panel_title.text = {"Kronik": "Kronik Pulau", "Gelar": "Gelar",
		"Faksi": "Reputasi Faksi"}[tab]
	_panel_body.text = String(_panel_texts[tab])
	for key in _tab_btns:
		var b: Button = _tab_btns[key]
		var active: bool = key == tab
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.341, 0.851, 0.773, 0.16) if active \
			else Color(1, 1, 1, 0.04)
		s.border_color = TEAL if active else CARD_BORDER
		s.set_border_width_all(2 if active else 1)
		s.set_corner_radius_all(18)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_stylebox_override("pressed", s)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color",
			Color(0.851, 1.0, 0.965) if active else CREAM)
func _build_debug() -> void:
	_debug_btn = Button.new()
	_debug_btn.text = "Debug"
	_debug_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_debug_btn.offset_left = 18 + _safe.x
	_debug_btn.offset_right = 144 + _safe.x
	_debug_btn.offset_top = 228 + _safe.y
	_debug_btn.offset_bottom = 276 + _safe.y
	_debug_btn.z_index = 50
	_debug_btn.add_theme_font_size_override("font_size", 19)
	var ds := _card_style(16)
	_debug_btn.add_theme_stylebox_override("normal", ds)
	_debug_btn.add_theme_stylebox_override("hover", ds)
	_debug_btn.add_theme_stylebox_override("pressed", ds)
	_debug_btn.add_theme_color_override("font_color", GOLD_DIM)
	_debug_btn.pressed.connect(func() -> void:
		_debug_panel.visible = not _debug_panel.visible)
	add_child(_debug_btn)
	_debug_panel = PanelContainer.new()
	_debug_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_panel.offset_left = -560 - _safe.z
	_debug_panel.offset_right = -24 - _safe.z
	_debug_panel.offset_top = 206 + _safe.y
	_debug_panel.offset_bottom = 640 + _safe.y
	_debug_panel.add_theme_stylebox_override("panel", _card_style(24))
	_debug_panel.visible = false
	_debug_panel.z_index = 49
	add_child(_debug_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_debug_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	_debug_text = _label("", 20)
	box.add_child(_debug_text)
	for pair in [["Pagi (debug)", "pagi"], ["Senja (debug)", "senja"],
			["Malam (debug)", "malam"]]:
		var tb := Button.new()
		tb.text = pair[0]
		tb.custom_minimum_size = Vector2(0, 52)
		tb.pressed.connect(func(a := String(pair[1])) -> void:
			time_preset.emit(a))
		box.add_child(tb)
	for pair in [["Loncat 1 jam", "loncat"], ["Paksa ketegangan", "tension"],
			["Bunuh pemain", "kill"], ["Bangunkan", "revive"],
			["Simpan sekarang", "save"]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(func(a := String(pair[1])) -> void:
			debug_action.emit(a))
		box.add_child(b)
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
func _on_viewport_resized() -> void:
	var size := get_viewport().get_visible_rect().size
	_joy_rest = Vector2(140.0 + _safe.x, size.y - 140.0 - _safe.w)
	if _joy_touch == -1:
		_joy_origin = _joy_rest
		_place_joystick(_joy_rest)
	if _clock_pill != null:
		var clock_w = clampf(size.x - 950.0, 280.0, 330.0)
		_clock_pill.offset_left = -clock_w * 0.5
		_clock_pill.offset_right = clock_w * 0.5
	if _sheet != null:
		_sheet.offset_left = -minf(688.0, size.x * 0.55) - _safe.z
		_sheet.offset_top = -minf(692.0, size.y - 28.0) - _safe.w
	if _panel != null:
		_panel.offset_left = -minf(600.0, size.x * 0.48) - _safe.z
	if _guide != null:
		var guide_w = clampf(size.x - 760.0, 420.0, 660.0)
		_guide.offset_left = -guide_w * 0.5
		_guide.offset_right = guide_w * 0.5
func _place_joystick(origin: Vector2) -> void:
	_joy_base.position = origin - Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE) * 0.5
	_joy_knob.position = origin - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5
func joystick_active() -> bool:
	return _joy_touch != -1


func begin_joystick(touch_id: int, pos: Vector2) -> bool:
	if _joy_touch != -1:
		return false
	_joy_touch = touch_id
	_joy_origin = pos
	joystick_pos = pos
	joystick_vector = Vector2.ZERO
	_place_joystick(pos)
	_joy_base.modulate.a = 1.0
	return true
func drag_joystick(touch_id: int, pos: Vector2) -> bool:
	if touch_id != _joy_touch:
		return false
	joystick_pos = pos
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
	joystick_vector = Vector2.ZERO
	_joy_origin = _joy_rest
	_place_joystick(_joy_rest)
	_joy_base.modulate.a = 0.55
	return true
func _panel_drag(event: InputEvent) -> bool:
	return _chrome.panel_drag(event, _panel, _panel_scroll)


func _input(event: InputEvent) -> void:
	if _panel_drag(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			var size := get_viewport().get_visible_rect().size
			if is_joystick_zone(st.position, size, _excluded_rects()) \
					and begin_joystick(st.index, st.position):
				get_viewport().set_input_as_handled()
		elif end_joystick(st.index):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if drag_joystick(sd.index, sd.position):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var size := get_viewport().get_visible_rect().size
				if is_joystick_zone(mb.position, size, _excluded_rects()) \
						and begin_joystick(MOUSE_TOUCH_ID, mb.position):
					get_viewport().set_input_as_handled()
			elif end_joystick(MOUSE_TOUCH_ID):
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if drag_joystick(MOUSE_TOUCH_ID, mm.position):
			get_viewport().set_input_as_handled()
func excluded_rects() -> Array:
	var out: Array = []
	for ctrl in [_debug_btn, _status_card, _clock_pill, _top_row,
			_cluster, _guide]:
		if ctrl != null and (ctrl as Control).visible:
			out.append((ctrl as Control).get_global_rect())
	if _debug_panel != null and _debug_panel.visible:
		out.append(_debug_panel.get_global_rect())
	if _sheet != null and _sheet.visible:
		out.append(_sheet.get_global_rect())
	if _panel != null and _panel.visible:
		out.append(_panel.get_global_rect())
	if _toast_bg != null and _toast_bg.visible:
		out.append(_toast_bg.get_global_rect())
	if _work_panel != null and _work_panel.visible:
		out.append(_work_panel.get_global_rect())
	return out
func _excluded_rects() -> Array:
	return excluded_rects()
func _process(delta: float) -> void:
	_chrome.process_inertia(delta, _panel, _panel_scroll)
	if _toast != null and _toast.visible \
			and Time.get_ticks_msec() / 1000.0 > _toast_until:
		_show_next_toast()
func set_player(name_text: String, title_text: String, hunger: float,
		fatigue: float, health: float, wood: int, food: int,
		coal: float, trust: float, village: String = "A") -> void:
	_name_label.text = name_text
	_title_label.text = title_text
	_title_label.visible = title_text != ""
	var vals := {"Lapar": hunger, "Lelah": fatigue, "Badan": health}
	for key in vals:
		(_bars[key] as ProgressBar).value = vals[key]
		(_bar_vals[key] as Label).text = "%.0f" % vals[key]
	(_inv_labels["Kayu"] as Label).text = str(wood)
	(_inv_labels["Pangan"] as Label).text = str(food)
	(_inv_labels["Bara"] as Label).text = "%.0f" % coal
	(_inv_labels["Percaya"] as Label).text = "%.0f" % trust
	(_inv_captions["Bara"] as Label).text = "Bara " + village
	(_inv_captions["Percaya"] as Label).text = "Percaya " + village
	(_inv_captions["Kayu"] as Label).text = "Kayu tas"
	(_inv_captions["Pangan"] as Label).text = "Pangan tas"
func set_clock(text: String) -> void: _clock_label.text = text
func _refresh_open_sheet() -> void:
	if _sheet_open != "":
		_build_sheet_rows()
func set_dialogue_origin(origin: String) -> void:
	if origin == _dialogue_origin:
		return
	_dialogue_origin = origin
	_refresh_open_sheet()
func set_festival_active(active: bool) -> void:
	if active == _festival_active:
		return
	_festival_active = active
	_refresh_open_sheet()
func set_healer_near(active: bool) -> void:
	if active == _healer_near:
		return
	_healer_near = active
	_refresh_open_sheet()
func set_follower_state(state_text: String) -> void:
	if state_text == _follower_state:
		return
	_follower_state = state_text
	_refresh_open_sheet()
func set_action_previews(previews: Dictionary) -> void:
	_previews = previews
	_apply_context()
	if _sheet_open != "" \
			and _sheet_signature_now() != _sheet_signature:
		_build_sheet_rows()
func set_primary_override(action: String) -> void:
	if action == _primary_override:
		return
	_primary_override = action
	_apply_context()
func _primary_action() -> String:
	return _primary_override if _primary_override != "" \
		else String(CONTEXTS[_context_kind][0])
func set_context_kind(kind: String, label_text: String) -> void:
	if kind == _context_kind and label_text == _context_label:
		return
	_context_kind = kind if CONTEXTS.has(kind) else "lahan"
	_context_label = label_text
	_apply_context()
func _apply_context() -> void:
	if _primary_btn == null:
		return
	var action = _primary_action()
	var prev: Dictionary = _previews.get(action, {})
	var label = String(prev.get("label",
		CONTEXTS[_context_kind][1] if _primary_override == ""
		else VERBS[action][0]))
	var cost = String(prev.get("cost", VERBS[action][2]))
	if action == "bantu" and String(prev.get("wage_short", "")) != "":
		label = "Bantu Kerja\n" + String(prev["wage_short"])
		cost = "45 mnt"
	_primary_btn.text = label + "
" + cost
	_primary_btn.modulate = Color(1, 1, 1, 1) \
		if bool(prev.get("ok", true)) else Color(0.68, 0.68, 0.66, 0.85)
	_primary_btn.add_theme_font_size_override("font_size",
		19 if label.length() > 24 else 21 if label.length() > 17 else 23)
	_near_label.text = "Dekat " + _context_label
func set_panel_texts(kronik: String, gelar: String, faksi: String) -> void:
	_panel_texts = {"Kronik": kronik, "Gelar": gelar, "Faksi": faksi}
	if _panel != null and _panel.visible:
		_panel_body.text = String(_panel_texts[_panel_tab])
func set_fps(value: float) -> void:
	if _fps != null: _fps.text = "FPS %.0f" % value
func set_debug_text(text: String) -> void:
	if _debug_text != null:
		_debug_text.text = text + "
" + (_fps.text if _fps != null else "")
