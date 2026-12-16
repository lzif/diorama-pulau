extends CanvasLayer
## HUD minimal: judul, petunjuk, tombol kamera dan waktu, joystick
## sentuh floating. Basis joystick pindah ke titik tap pertama di area
## kiri bawah, knob mengikuti jari dari titik itu, lepas jari kembali
## ke posisi istirahat. Sentuhan lain tetap untuk orbit/cubit kamera.

signal camera_preset(mode: String)
signal time_preset(name: String)
signal game_action(action: String)
signal debug_action(action: String)

var joystick_vector := Vector2.ZERO
var _joy_base: Panel
var _joy_knob: Panel
var _joy_touch := -1
var _joy_origin := Vector2.ZERO
var _joy_rest := Vector2.ZERO
var _status: Label
var _message: Label
var _context: Label
var _fps: Label
var _debug_panel: PanelContainer
var _debug_text: Label
var _debug_btn: Button
var _item := "makanan"
var _item_btn: Button
var _build_kind := "pagar"
var _build_btn: Button

const JOY_RADIUS := 62.0
const JOY_DEADZONE := 0.12
const JOY_BASE_SIZE := 150.0
const JOY_KNOB_SIZE := 62.0
const MOUSE_TOUCH_ID := 999


## Vektor analog dari titik asal floating ke posisi jari sekarang.
## Bawah layar = y positif = mundur, atas = y negatif = maju.
static func joystick_vector_from(origin: Vector2, pos: Vector2) -> Vector2:
	var offset := pos - origin
	if offset.length() > JOY_RADIUS:
		offset = offset.normalized() * JOY_RADIUS
	var v := offset / JOY_RADIUS
	if v.length() < JOY_DEADZONE:
		return Vector2.ZERO
	return v


## Area layar yang memulai joystick: kiri bawah. Di luar itu sentuhan
## milik kamera (orbit/cubit) dan tombol HUD di kanan bawah.
static func is_joystick_zone(pos: Vector2, viewport_size: Vector2,
		excluded: Array = []) -> bool:
	for rect in excluded:
		if (rect as Rect2).has_point(pos):
			return false
	return pos.x < viewport_size.x * 0.42 and pos.y > viewport_size.y * 0.35


func _ready() -> void:
	var title := Label.new()
	title.text = "Diorama Pulau"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1, 1, 1))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.position = Vector2(22, 14)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	var hint := Label.new()
	hint.text = "Joystick / WASD jalan  •  seret orbit  •  cubit atau scroll zoom"
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	hint.add_theme_constant_override("shadow_offset_x", 1)
	hint.add_theme_constant_override("shadow_offset_y", 1)
	hint.position = Vector2(22, 52)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	row.offset_left = -560
	row.offset_top = -74
	row.offset_right = -18
	row.offset_bottom = -18
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_add_button(row, "Dewa", func() -> void: camera_preset.emit("dewa"))
	_add_button(row, "Karakter", func() -> void: camera_preset.emit("karakter"))
	# Tombol Pagi Senja Malam bukan mesin waktu gratis di build main.
	# Mereka hanya ada di debug panel.

	_build_game_ui()
	_build_joystick()
	get_tree().root.size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()


func _add_button(parent: Container, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(96, 52)
	button.add_theme_font_size_override("font_size", 19)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.20, 0.24, 0.78)
	normal.corner_radius_top_left = 14
	normal.corner_radius_top_right = 14
	normal.corner_radius_bottom_left = 14
	normal.corner_radius_bottom_right = 14
	normal.border_color = Color(1, 1, 1, 0.35)
	normal.set_border_width_all(1)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.20, 0.48, 0.46, 0.92)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", pressed)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_joystick() -> void:
	_joy_base = Panel.new()
	_joy_base.size = Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE)
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(1, 1, 1, 0.13)
	base_style.set_corner_radius_all(75)
	base_style.border_color = Color(1, 1, 1, 0.4)
	base_style.set_border_width_all(2)
	_joy_base.add_theme_stylebox_override("panel", base_style)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE)
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(1, 1, 1, 0.55)
	knob_style.set_corner_radius_all(31)
	_joy_knob.add_theme_stylebox_override("panel", knob_style)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_knob)


func _on_viewport_resized() -> void:
	var size := get_viewport().get_visible_rect().size
	_joy_rest = Vector2(101.0, size.y - 101.0)
	if _joy_touch == -1:
		_joy_origin = _joy_rest
		_place_joystick(_joy_rest)


func _place_joystick(origin: Vector2) -> void:
	_joy_base.position = origin - Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE) * 0.5
	_joy_knob.position = origin - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5


## Mulai joystick di titik tap pertama. Mengembalikan true kalau
## sentuhan ini diambil joystick.
func begin_joystick(touch_id: int, pos: Vector2) -> bool:
	if _joy_touch != -1:
		return false
	_joy_touch = touch_id
	_joy_origin = pos
	joystick_vector = Vector2.ZERO
	_place_joystick(pos)
	return true


func drag_joystick(touch_id: int, pos: Vector2) -> bool:
	if touch_id != _joy_touch:
		return false
	joystick_vector = joystick_vector_from(_joy_origin, pos)
	var knob_offset := joystick_vector * JOY_RADIUS
	# Knob tetap mengikuti jari walau di dalam deadzone.
	var raw_offset := pos - _joy_origin
	if raw_offset.length() > JOY_RADIUS:
		raw_offset = raw_offset.normalized() * JOY_RADIUS
	knob_offset = raw_offset
	_joy_knob.position = _joy_origin + knob_offset \
		- Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5
	return true


func end_joystick(touch_id: int) -> bool:
	if touch_id != _joy_touch:
		return false
	_joy_touch = -1
	joystick_vector = Vector2.ZERO
	_joy_origin = _joy_rest
	_place_joystick(_joy_rest)
	return true


func _input(event: InputEvent) -> void:
	# _input jalan sebelum GUI dan _unhandled_input kamera. Sentuhan yang
	# diambil joystick ditandai handled supaya kamera tidak ikut orbit,
	# sentuhan lain dibiarkan lewat untuk tombol dan kamera.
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


## Area tombol dan panel debug dikecualikan dari zona joystick,
## supaya sentuhan di sana tidak dicuri analog.
func _excluded_rects() -> Array:
	var out: Array = []
	if _debug_btn != null:
		out.append(_debug_btn.get_global_rect())
	if _debug_panel != null and _debug_panel.visible:
		out.append(_debug_panel.get_global_rect())
	return out


func _make_label(text: String, size: int, pos: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.position = pos
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _build_game_ui() -> void:
	_status = _make_label("", 18, Vector2(28, 84))
	_context = _make_label("", 17, Vector2(28, 112))
	_message = _make_label("", 18, Vector2(28, 140))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size = Vector2(620, 64)
	_fps = _make_label("", 16, Vector2(28, 208))
	var actions_box := VBoxContainer.new()
	actions_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions_box.offset_left = -640
	actions_box.offset_top = -256
	actions_box.offset_right = -18
	actions_box.offset_bottom = -86
	actions_box.add_theme_constant_override("separation", 8)
	add_child(actions_box)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	actions_box.add_child(actions)
	var actions2 := HBoxContainer.new()
	actions2.alignment = BoxContainer.ALIGNMENT_END
	actions2.add_theme_constant_override("separation", 8)
	actions_box.add_child(actions2)
	_add_button(actions, "Bicara",
		func() -> void: game_action.emit("bicara"))
	# Arah dan barang dipilih pemain, bukan ditebak sistem.
	_item_btn = _add_button(actions, "Barang: Makanan", func() -> void:
		_item = "kayu" if _item == "makanan" else "makanan"
		_item_btn.text = "Barang: " + _item.capitalize())
	_add_button(actions, "Beri",
		func() -> void: game_action.emit("beri-" + _item))
	_add_button(actions, "Ambil",
		func() -> void: game_action.emit("ambil-" + _item))
	for pair in [["Bantu", "bantu"], ["Makan", "makan"], ["Tidur", "tidur"],
			["Pukul", "pukul"], ["Kuasa", "kuasa"]]:
		_add_button(actions2, pair[0],
			func(a := String(pair[1])) -> void: game_action.emit(a))
	var actions3 := HBoxContainer.new()
	actions3.alignment = BoxContainer.ALIGNMENT_END
	actions3.add_theme_constant_override("separation", 8)
	actions_box.add_child(actions3)
	_build_btn = _add_button(actions3, "Bangun: Pagar", func() -> void:
		var kinds = ["pagar", "peti", "pohon", "rumah", "alat", "gudang", "menara", "tembok", "mesin", "tambang"]
		_build_kind = kinds[(kinds.find(_build_kind) + 1) % kinds.size()]
		_build_btn.text = "Bangun: " + _build_kind.capitalize())
	_add_button(actions3, "Bangun",
		func() -> void: game_action.emit("bangun-" + _build_kind))
	_add_button(actions3, "Hancurkan",
		func() -> void: game_action.emit("hancurkan"))
	_add_button(actions3, "Pompa",
		func() -> void: game_action.emit("pompa"))
	_add_button(actions3, "Luruskan",
		func() -> void: game_action.emit("luruskan"))
	_add_button(actions3, "Mengaku",
		func() -> void: game_action.emit("mengaku"))
	_add_button(actions3, "Tanah Naik",
		func() -> void: game_action.emit("tanah-naik"))
	_add_button(actions3, "Tanah Turun",
		func() -> void: game_action.emit("tanah-turun"))
	_add_button(actions3, "Ritual",
		func() -> void: game_action.emit("ritual"))
	_add_button(actions3, "Sembuh",
		func() -> void: game_action.emit("sembuh"))
	_add_button(actions3, "Ramal",
		func() -> void: game_action.emit("ramal"))
	_add_button(actions3, "Uap",
		func() -> void: game_action.emit("uap"))
	_add_button(actions3, "Buru Makhluk",
		func() -> void: game_action.emit("buru"))
	_add_button(actions3, "Sembah",
		func() -> void: game_action.emit("sembah"))
	_add_button(actions3, "Beri Makhluk",
		func() -> void: game_action.emit("beri-makhluk"))
	# Debug di kanan atas, jauh dari zona joystick kiri bawah.
	_debug_btn = Button.new()
	_debug_btn.text = "Debug"
	_debug_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_btn.offset_left = -118
	_debug_btn.offset_top = 14
	_debug_btn.offset_right = -18
	_debug_btn.offset_bottom = 58
	_debug_btn.pressed.connect(func() -> void:
		_debug_panel.visible = not _debug_panel.visible)
	add_child(_debug_btn)
	_debug_panel = PanelContainer.new()
	_debug_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_panel.offset_left = -358
	_debug_panel.offset_top = 66
	_debug_panel.offset_right = -18
	_debug_panel.offset_bottom = 430
	_debug_panel.visible = false
	add_child(_debug_panel)
	var box := VBoxContainer.new()
	_debug_panel.add_child(box)
	_debug_text = Label.new()
	_debug_text.add_theme_font_size_override("font_size", 15)
	box.add_child(_debug_text)
	for pair in [["Pagi (debug)", "pagi"], ["Senja (debug)", "senja"],
			["Malam (debug)", "malam"]]:
		var tb := Button.new()
		tb.text = pair[0]
		tb.pressed.connect(func(a := String(pair[1])) -> void:
			time_preset.emit(a))
		box.add_child(tb)
	for pair in [["Loncat 1 jam", "loncat"], ["Paksa ketegangan", "tension"],
			["Bunuh pemain", "kill"], ["Bangunkan", "revive"],
			["Simpan sekarang", "save"]]:
		var b := Button.new()
		b.text = pair[0]
		b.pressed.connect(func(a := String(pair[1])) -> void:
			debug_action.emit(a))
		box.add_child(b)


func set_status(text: String) -> void:
	if _status != null:
		_status.text = text


func set_context(text: String) -> void:
	if _context != null:
		_context.text = text


func set_message(text: String) -> void:
	if _message != null:
		_message.text = text


func set_fps(value: float) -> void:
	if _fps != null:
		_fps.text = "FPS %.0f" % value


func set_debug_text(text: String) -> void:
	if _debug_text != null:
		_debug_text.text = text
