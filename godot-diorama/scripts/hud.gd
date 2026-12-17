extends CanvasLayer
## HUD kontekstual port demo demo-ui-kontekstual-diorama-pulau.
## Layar bersih: status ringkas kiri atas, jam tengah atas,
## Kronik/Gelar kanan atas, joystick floating kiri bawah, kluster
## aksi kanan bawah. Satu tombol aksi utama berubah per konteks,
## sheet Lainnya dan kategori Bangun/Kuasa/Dunia menampung semua
## kata kerja. Tidak ada grid tombol permanen.
signal camera_preset(mode: String)
signal time_preset(name: String)
signal game_action(action: String)
signal debug_action(action: String)
signal sheet_changed(which: String)
signal guide_dismissed
const DialogueSheet = preload("res://scripts/dialogue_sheet.gd")
var joystick_vector := Vector2.ZERO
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
const VERBS := {
	"bicara": ["Bicara", "Sapa dan dengar kabarnya", "5 mnt", false],
	"beri-makanan": ["Beri Pangan", "Kasih 1 pangan dari tasmu", "1 pangan", false],
	"ambil-makanan": ["Ambil Pangan", "Minta atau ambil pangan", "3 mnt", false],
	"beri-kayu": ["Beri Kayu", "Kasih 1 kayu dari tasmu", "1 kayu", false],
	"ambil-kayu": ["Ambil Kayu", "Minta atau ambil kayu", "3 mnt", false],
	"bantu": ["Bantu Kerja", "Ikut kerja di tempat ini", "45 mnt", false],
	"luruskan": ["Luruskan Rumor", "Bantah cerita tentangmu", "10 mnt", false],
	"mengaku": ["Mengaku Identitas", "Klaim wajah lamamu", "15 mnt", false],
	"pukul": ["Pukul", "Saksi akan mengingat", "2 mnt", true],
	"bohong": ["Bohong", "Sangkal tuduhan pengambilan", "5 mnt", false],
	"rayu": ["Rayu", "Tawarkan 1 pangan dari tasmu", "1 pangan", false],
	"ancam": ["Ancam", "Dia takut dan menjaga jarak", "5 mnt", true],
	"urunan-pesta": ["Urunan Pesta", "Kasih 1 pangan ke lumbung pesta", "1 pangan", false],
	"ambil-jatah": ["Ambil Jatah Dulu", "Ambil 1 pangan dari lumbung pesta", "5 mnt", true],
	"abaikan-pesta": ["Abaikan Pesta", "Biarkan warga memutuskan", "gratis", false],
	"minta-rawat": ["Minta Dirawat", "Dia sudah belajar Sembuh", "30 mnt", false],
	"ajak-ikut": ["Ajak Ikut", "Minta dia jadi pengikutmu", "5 mnt", false],
	"minta-bekal": ["Minta Bekal", "Seporsi dari pengikutmu", "5 mnt", false],
	"titip-penerus": ["Titip Penerus", "Dia memimpin pengikutmu nanti", "10 mnt", false],
	"makan": ["Makan", "Isi perut dari tas", "1 pangan", false],
	"tidur": ["Tidur", "Jam bangun dan bayaran di tombol utama", "lihat preview", false],
	"kuasa": ["Ubah Cuaca", "Kuasa kecil, badan ikut kena", "15 mnt", true],
	"ritual": ["Ritual", "Sesaji buat kuil, hasil tidak pasti", "1 pangan · 60 mnt", false],
	"sembuh": ["Rawat Warga Sakit", "Kamu penyembuh: badanmu -3, pasien pulih 25", "30 mnt", false],
	"ramal": ["Ramal", "Tanya tanda musim", "20 mnt", false],
	"uap": ["Senjata Uap", "Tembak uap bertekanan", "5 mnt", true],
	"sembah": ["Sembah Makhluk", "Berlutut di hadapannya", "30 mnt", false],
	"beri-makhluk": ["Beri Makan Makhluk", "Kasih pangan ke makhluk", "2 pangan · 15 mnt", false],
	"buru": ["Buru", "Berburu makhluk kuno", "45 mnt", true],
	"pompa": ["Pompa", "Nyalakan atau matikan pompa", "5 mnt", false],
	"hancurkan": ["Hancurkan", "Robohkan struktur terdekat", "15 mnt", true],
	"tanah-naik": ["Tanah Naik", "Angkat tanah di kakimu", "45 mnt", false],
	"tanah-turun": ["Tanah Turun", "Turunkan tanah di kakimu", "45 mnt", false],
	"bangun-pagar": ["Bangun Pagar", "Pagar kayu sederhana", "2 kayu · 30 mnt", false],
	"bangun-peti": ["Pasang Peti", "Peti penyimpanan", "2 kayu · 30 mnt", false],
	"bangun-pohon": ["Tanam Pohon", "Bibit pohon baru", "1 kayu · 20 mnt", false],
	"bangun-rumah": ["Bangun Rumah", "Rumahmu sendiri", "12 kayu · 120 mnt", false],
	"bangun-alat": ["Buat Alat", "Alat kerja bengkel", "6 kayu · 60 mnt", false],
	"bangun-gudang": ["Bangun Gudang", "Simpan hasil desa", "10 kayu · 90 mnt", false],
	"bangun-menara": ["Bangun Menara", "Menara pandang", "10 kayu · 90 mnt", false],
	"bangun-tembok": ["Bangun Tembok", "Tembok batu", "2 kayu · 45 mnt", false],
	"bangun-mesin": ["Bangun Mesin", "Mesin uap produksi", "14 kayu · 120 mnt", false],
	"bangun-tambang": ["Buka Tambang", "Gali batu bara", "14 kayu · 120 mnt", false],
}
const CONTEXTS := {
	"warga": ["bicara", "Bicara",
		["bantu", "makan", "beri-makanan", "ambil-makanan",
		"beri-kayu", "ambil-kayu", "luruskan", "mengaku", "pukul"]],
	"kuil": ["ritual", "Ritual",
		["sembuh", "ramal", "bantu", "tidur"]],
	"bengkel": ["bantu", "Kerja Uap",
		["uap", "pompa", "bangun-alat", "bangun-mesin"]],
	"makhluk": ["beri-makhluk", "Beri Makan",
		["sembah", "buru"]],
	"rumah": ["tidur", "Tidur",
		["makan", "bantu", "hancurkan"]],
	"kerja": ["bantu", "Bantu Kerja",
		["makan", "pompa", "hancurkan"]],
	"lahan": ["bangun-pohon", "Tanam Pohon",
		["bangun-pagar", "bangun-peti", "tanah-naik", "tanah-turun", "tidur"]],
}
const CATEGORIES := {
	"Bangun": ["bangun-pagar", "bangun-peti", "bangun-pohon", "bangun-rumah",
		"bangun-alat", "bangun-gudang", "bangun-menara", "bangun-tembok",
		"bangun-mesin", "bangun-tambang", "pompa", "hancurkan"],
	"Kuasa": ["kuasa", "ritual", "sembuh", "ramal", "sembah",
		"beri-makhluk", "buru", "uap"],
	"Dunia": ["makan", "tidur", "bicara", "beri-makanan", "ambil-makanan",
		"beri-kayu", "ambil-kayu", "bantu", "pukul", "luruskan", "mengaku",
		"tanah-naik", "tanah-turun"],
}
static func all_reachable_actions() -> Array:
	var out: Array = []
	for ctx in CONTEXTS.values():
		if not out.has(ctx[0]):
			out.append(ctx[0])
		for a in ctx[2]:
			if not out.has(a):
				out.append(a)
	for cat in CATEGORIES.values():
		for a in cat:
			if not out.has(a):
				out.append(a)
	for a in ["urunan-pesta", "ambil-jatah", "abaikan-pesta",
			"minta-rawat", "ajak-ikut", "minta-bekal",
			"titip-penerus"]:
		if not out.has(a):
			out.append(a)
	for a in DialogueSheet.ACTIONS:
		if not out.has(a):
			out.append(a)
	return out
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
var _sheet: PanelContainer
var _sheet_title: Label
var _sheet_list: VBoxContainer
var _sheet_open := ""
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_tab := "Kronik"
var _tab_btns: Dictionary = {}
var _panel_texts := {"Kronik": "", "Gelar": "", "Faksi": ""}
var _name_label: Label
var _title_label: Label
var _bars: Dictionary = {}
var _bar_vals: Dictionary = {}
var _inv_labels: Dictionary = {}
var _clock_label: Label
var _clock_pill: PanelContainer
var _status_card: PanelContainer
var _top_row: HBoxContainer
var _toast: Label
var _toast_until := 0.0
var _fps: Label
var _debug_panel: PanelContainer
var _debug_text: Label
var _debug_btn: Button
var _cat_btns: Dictionary = {}
var _dialogue_origin := ""
var _festival_active := false
var _healer_near := false
var _follower_state := ""
var _previews: Dictionary = {}
var _primary_override := ""
var _cluster: VBoxContainer
var _toast_queue: Array[String] = []
var _toast_bg: Panel
var _guide: PanelContainer
var _guide_label: Label
var _inv_captions: Dictionary = {}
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
	add_child(_toast_bg)
	_toast = _label("", 23)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.visible = false
	add_child(_toast)
	_build_guide()
	_fps = _label("", 18, GOLD_DIM)
	_fps.visible = false
	add_child(_fps)
	get_tree().root.size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_apply_context()
func _build_guide() -> void:
	_guide = PanelContainer.new()
	_guide.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_guide.offset_left = -330
	_guide.offset_right = 330
	_guide.offset_top = 82 + _safe.y
	_guide.offset_bottom = 158 + _safe.y
	_guide.add_theme_stylebox_override("panel", _card_style(24))
	_guide.visible = false
	add_child(_guide)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_guide.add_child(row)
	_guide_label = _label("", 21)
	_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_guide_label)
	var dismiss := Button.new()
	dismiss.text = "Abaikan"
	dismiss.custom_minimum_size = Vector2(112, 52)
	dismiss.add_theme_font_size_override("font_size", 19)
	dismiss.pressed.connect(func() -> void:
		_guide.visible = false
		guide_dismissed.emit())
	row.add_child(dismiss)
func set_guide(text: String) -> void:
	if _guide == null:
		return
	_guide_label.text = text
	_guide.visible = text != ""
func set_message(text: String) -> void:
	if text == "" or _toast == null:
		return
	if _toast.visible and _toast.text == text:
		return
	if not _toast_queue.is_empty() and _toast_queue[-1] == text:
		return
	_toast_queue.append(text)
	while _toast_queue.size() > 6:
		_toast_queue.pop_front()
	if not _toast.visible:
		_show_next_toast()
func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast.visible = false
		_toast_bg.visible = false
		return
	var text: String = _toast_queue.pop_front()
	_toast.text = text
	var vp := get_viewport().get_visible_rect().size
	var width = minf(760.0, vp.x - 520.0)
	width = maxf(width, 420.0)
	var lines = clampi(int(ceil(float(text.length()) / 52.0)), 1, 4)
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
	card.offset_right = 338 + _safe.x
	card.offset_bottom = 286 + _safe.y
	card.add_theme_stylebox_override("panel", _card_style(26))
	add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	_name_label = _label("Pengembara", 28)
	box.add_child(_name_label)
	_title_label = _label("pendatang", 19, GOLD)
	box.add_child(_title_label)
	var bar_colors := {"Lapar": Color(0.910, 0.639, 0.306),
		"Lelah": Color(0.604, 0.541, 0.878),
		"Badan": Color(0.878, 0.424, 0.478)}
	for key in ["Lapar", "Lelah", "Badan"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lab := _label(key, 19)
		lab.custom_minimum_size = Vector2(62, 0)
		row.add_child(lab)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = 50
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(140, 14)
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
		var val := _label("50", 19)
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
		var num := _label("0", 23, Color(1.0, 0.875, 0.624))
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(num)
		var lab2 := _label(key, 15, GOLD_DIM)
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
	row.offset_left = -384 - _safe.z
	row.offset_right = -20 - _safe.z
	row.offset_top = 16 + _safe.y
	row.offset_bottom = 128 + _safe.y
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for pair in [["Kronik", "Kronik", "▤"], ["Gelar", "Gelar", "★"],
			["Dewa", "", "◎"], ["Karakter", "", "◉"]]:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(76, 0)
		col.add_theme_constant_override("separation", 2)
		var b := _round_button(pair[2], 68, 30)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var tab := String(pair[1])
		var mode := String(pair[0]).to_lower()
		if tab != "":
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
	_near_label = _label("Dekat Lahan Kosong", 21)
	_near_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var near_pill := StyleBoxFlat.new()
	near_pill.bg_color = Color(0.10, 0.08, 0.06, 0.78)
	near_pill.corner_radius_top_left = 12
	near_pill.corner_radius_top_right = 12
	near_pill.corner_radius_bottom_left = 12
	near_pill.corner_radius_bottom_right = 12
	near_pill.content_margin_left = 14
	near_pill.content_margin_right = 14
	near_pill.content_margin_top = 5
	near_pill.content_margin_bottom = 5
	_near_label.add_theme_stylebox_override("normal", near_pill)
	cluster.add_child(_near_label)
	var cats := HBoxContainer.new()
	cats.alignment = BoxContainer.ALIGNMENT_END
	cats.add_theme_constant_override("separation", 14)
	for cat in ["Bangun", "Kuasa", "Dunia"]:
		var b := _round_button(cat, 96, 20)
		b.pressed.connect(func(c: String = cat) -> void: _toggle_sheet(c))
		cats.add_child(b)
		_cat_btns[cat] = b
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
		game_action.emit(_primary_action()))
	bottom.add_child(_primary_btn)
	cluster.add_child(bottom)
func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	_sheet.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sheet.offset_left = -560 - _safe.z
	_sheet.offset_right = -22 - _safe.z
	_sheet.offset_top = -596 - _safe.w
	_sheet.offset_bottom = -22 - _safe.w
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
	var close := _round_button("×", 56, 30)
	close.pressed.connect(func() -> void: _close_sheet())
	head.add_child(close)
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_sheet_list = VBoxContainer.new()
	_sheet_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_sheet_list)
func _toggle_sheet(which: String) -> void:
	if _sheet_open == which:
		_close_sheet()
		return
	_sheet_open = which
	_sheet.visible = true
	_set_chrome_visible(false)
	sheet_changed.emit(which)
	_sheet_title.text = _context_label if which == "Lainnya" else which
	for child in _sheet_list.get_children():
		_sheet_list.remove_child(child)
		child.queue_free()
	var actions: Array = CONTEXTS[_context_kind][2] if which == "Lainnya" \
		else CATEGORIES[which]
	var contextual: Array = []
	if which == "Lainnya" and _festival_active:
		contextual.append_array(
			["urunan-pesta", "ambil-jatah", "abaikan-pesta"])
	if which == "Lainnya" and _context_kind == "warga":
		if _follower_state == "bisa-diajak":
			contextual.append("ajak-ikut")
		if _follower_state == "pengikut":
			contextual.append_array(["minta-bekal", "titip-penerus"])
		if _healer_near:
			contextual.append("minta-rawat")
	var seen: Dictionary = {}
	for a in contextual:
		seen[String(a)] = true
		_sheet_list.add_child(_verb_row(String(a)))
	if which == "Lainnya" and _context_kind == "warga":
		for row in DialogueSheet.rows_for(_dialogue_origin):
			_sheet_list.add_child(_dialogue_row(row))
	for a in actions:
		if seen.has(String(a)):
			continue
		seen[String(a)] = true
		_sheet_list.add_child(_verb_row(String(a)))
func _dialogue_row(row: Dictionary) -> Button:
	var action = String(row["action"])
	var saved = _previews.get(action, null)
	_previews[action] = {"label": row["label"], "desc": row["desc"],
		"cost": _previews.get(action, {}).get("cost", row["cost"]),
		"danger": row["danger"]}
	var b := _verb_row(action)
	if saved == null:
		_previews.erase(action)
	else:
		_previews[action] = saved
	return b
func _verb_row(action: String) -> Button:
	var info: Array = VERBS[action]
	var prev: Dictionary = _previews.get(action, {})
	var title = String(prev.get("label", info[0]))
	var desc = String(prev.get("desc", info[1]))
	var cost_text = String(prev.get("cost", info[2]))
	var danger = bool(prev.get("danger", info[3]))
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 82 + int(ceil(float(desc.length()) / 40.0)) * 24)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.045)
	normal.border_color = CARD_BORDER
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(22)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.341, 0.851, 0.773, 0.16)
	pressed.border_color = TEAL
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", pressed)
	b.add_theme_stylebox_override("pressed", pressed)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -16
	row.offset_top = 10
	row.offset_bottom = -10
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	var title_lab := _label(title, 25, DANGER if danger else CREAM)
	title_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title_lab)
	var desc_lab := _label(desc, 19, GOLD_DIM)
	desc_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(desc_lab)
	var cost := _label(cost_text, 19, TEAL_LIGHT)
	cost.custom_minimum_size = Vector2(118, 0)
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(cost)
	b.pressed.connect(func(a := action) -> void:
		_close_sheet()
		game_action.emit(a))
	return b
func _close_sheet() -> void:
	_sheet_open = ""
	if _sheet != null:
		_sheet.visible = false
	_set_chrome_visible(true)
	sheet_changed.emit("")
func _set_chrome_visible(v: bool) -> void:
	if _cluster != null:
		_cluster.visible = v
	if _top_row != null:
		_top_row.visible = v
	if _debug_btn != null:
		_debug_btn.visible = v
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
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_panel_body = _label("", 23)
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_body)
func _open_panel(tab: String) -> void:
	_panel_tab = tab
	_panel.visible = true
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
	_debug_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_btn.offset_left = -150 - _safe.z
	_debug_btn.offset_right = -24 - _safe.z
	_debug_btn.offset_top = 150 + _safe.y
	_debug_btn.offset_bottom = 198 + _safe.y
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
		var clock_w = clampf(size.x - 760.0, 300.0, 430.0)
		_clock_pill.offset_left = -clock_w * 0.5
		_clock_pill.offset_right = clock_w * 0.5
	if _sheet != null:
		_sheet.offset_left = -minf(560.0, size.x * 0.46) - _safe.z
		_sheet.offset_top = -minf(596.0, size.y - 36.0) - _safe.w
	if _panel != null:
		_panel.offset_left = -minf(600.0, size.x * 0.48) - _safe.z
	if _guide != null:
		var guide_w = clampf(size.x - 760.0, 420.0, 660.0)
		_guide.offset_left = -guide_w * 0.5
		_guide.offset_right = guide_w * 0.5
func _place_joystick(origin: Vector2) -> void:
	_joy_base.position = origin - Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE) * 0.5
	_joy_knob.position = origin - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5
func begin_joystick(touch_id: int, pos: Vector2) -> bool:
	if _joy_touch != -1:
		return false
	_joy_touch = touch_id
	_joy_origin = pos
	joystick_vector = Vector2.ZERO
	_place_joystick(pos)
	_joy_base.modulate.a = 1.0
	return true
func drag_joystick(touch_id: int, pos: Vector2) -> bool:
	if touch_id != _joy_touch:
		return false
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
func _input(event: InputEvent) -> void:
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
func _excluded_rects() -> Array:
	var out: Array = []
	if _debug_btn != null:
		out.append(_debug_btn.get_global_rect())
	if _debug_panel != null and _debug_panel.visible:
		out.append(_debug_panel.get_global_rect())
	if _sheet != null and _sheet.visible:
		out.append(_sheet.get_global_rect())
	if _panel != null and _panel.visible:
		out.append(_panel.get_global_rect())
	return out
func _process(_delta: float) -> void:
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
func set_clock(text: String) -> void:
	_clock_label.text = text
func _refresh_open_sheet() -> void:
	if _sheet_open == "Lainnya":
		_sheet_open = ""
		_toggle_sheet("Lainnya")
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
	_primary_btn.text = label + "
" + cost
	_primary_btn.add_theme_font_size_override("font_size", 23)
	_near_label.text = "Dekat " + _context_label

func set_panel_texts(kronik: String, gelar: String, faksi: String) -> void:
	_panel_texts = {"Kronik": kronik, "Gelar": gelar, "Faksi": faksi}
	if _panel != null and _panel.visible:
		_panel_body.text = String(_panel_texts[_panel_tab])

func set_fps(value: float) -> void:
	if _fps != null:
		_fps.text = "FPS %.0f" % value

func set_debug_text(text: String) -> void:
	if _debug_text != null:
		_debug_text.text = text + "
" + (_fps.text if _fps != null else "")

func set_status(_text: String) -> void: pass
func set_context(_text: String) -> void: pass
