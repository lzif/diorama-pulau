extends RefCounted
## Chrome HUD pendukung: progress aksi fisik, guide onboarding,
## dan drag panel kronik. Dipisah dari hud.gd supaya file utama
## tetap di bawah batas baris dan drag sentuh bisa diuji sendiri.

const MOUSE_TOUCH_ID := 999
const CREAM := Color(0.953, 0.898, 0.765)
const TEAL := Color(0.341, 0.851, 0.773)

var work_panel: PanelContainer
var _work_label: Label
var _work_bar: ProgressBar
var guide: PanelContainer
var guide_label: Label
var drag_id := -2
var _drag_last_y := 0.0
var _drag_velocity := 0.0


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", CREAM)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Progress aksi fisik berdurasi di tengah bawah.
func build_work(parent: Node, safe: Vector4,
		card_style: StyleBoxFlat) -> PanelContainer:
	work_panel = PanelContainer.new()
	work_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	work_panel.offset_left = -270
	work_panel.offset_right = 270
	work_panel.offset_top = -168 - safe.w
	work_panel.offset_bottom = -104 - safe.w
	work_panel.add_theme_stylebox_override("panel", card_style)
	work_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	work_panel.visible = false
	work_panel.z_index = 55
	parent.add_child(work_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	work_panel.add_child(box)
	_work_label = _label("", 21)
	_work_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_work_label)
	_work_bar = ProgressBar.new()
	_work_bar.min_value = 0
	_work_bar.max_value = 100
	_work_bar.value = 0
	_work_bar.show_percentage = false
	_work_bar.custom_minimum_size = Vector2(0, 16)
	_work_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.55)
	track.set_corner_radius_all(8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = TEAL
	fill.set_corner_radius_all(8)
	_work_bar.add_theme_stylebox_override("background", track)
	_work_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_work_bar)
	return work_panel


func set_work(label_text: String, frac: float) -> void:
	if work_panel == null:
		return
	if label_text == "":
		work_panel.visible = false
		return
	_work_label.text = label_text
	_work_bar.value = clampf(frac, 0.0, 1.0) * 100.0
	work_panel.visible = true


func build_guide(parent: Node, safe: Vector4,
		card_style: StyleBoxFlat,
		on_dismiss: Callable) -> void:
	guide = PanelContainer.new()
	guide.set_anchors_preset(Control.PRESET_CENTER_TOP)
	guide.offset_left = -330
	guide.offset_right = 330
	guide.offset_top = 82 + safe.y
	guide.offset_bottom = 158 + safe.y
	guide.add_theme_stylebox_override("panel", card_style)
	guide.visible = false
	parent.add_child(guide)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	guide.add_child(row)
	guide_label = _label("", 21)
	guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(guide_label)
	var dismiss := Button.new()
	dismiss.text = "Abaikan"
	dismiss.custom_minimum_size = Vector2(112, 52)
	dismiss.add_theme_font_size_override("font_size", 19)
	dismiss.pressed.connect(func() -> void:
		guide.visible = false
		on_dismiss.call())
	row.add_child(dismiss)


## Drag panel kronik manual: ScrollContainer bawaan susah
## diseret sentuh karena emulate mouse mati dan tombol di
## panel merebut event. Drag hanya mulai di area scroll,
## tombol tab dan tutup di luar area itu tetap normal.
func panel_drag(event: InputEvent, panel: PanelContainer,
		scroll: ScrollContainer) -> bool:
	if panel == null or not panel.visible or scroll == null:
		return false
	var rect := scroll.get_global_rect()
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and rect.has_point(st.position):
			drag_id = st.index
			_drag_last_y = st.position.y
			_drag_velocity = 0.0
			return true
		if not st.pressed and st.index == drag_id:
			drag_id = -2
			return true
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == drag_id:
			var dy := sd.position.y - _drag_last_y
			_drag_last_y = sd.position.y
			scroll.scroll_vertical = maxi(0,
				scroll.scroll_vertical - int(dy))
			_drag_velocity = lerpf(_drag_velocity,
				sd.velocity.y, 0.45)
			return true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP \
				and rect.has_point(mb.position):
			scroll.scroll_vertical = maxi(0,
				scroll.scroll_vertical - 72)
			return true
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN \
				and rect.has_point(mb.position):
			scroll.scroll_vertical += 72
			return true
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and rect.has_point(mb.position):
				drag_id = MOUSE_TOUCH_ID
				_drag_last_y = mb.position.y
				_drag_velocity = 0.0
				return true
			if not mb.pressed and drag_id == MOUSE_TOUCH_ID:
				drag_id = -2
				return true
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if drag_id == MOUSE_TOUCH_ID:
			var dy2 := mm.position.y - _drag_last_y
			_drag_last_y = mm.position.y
			scroll.scroll_vertical = maxi(0,
				scroll.scroll_vertical - int(dy2))
			_drag_velocity = lerpf(_drag_velocity,
				mm.velocity.y, 0.45)
			return true
	return false


func process_inertia(delta: float, panel: PanelContainer,
		scroll: ScrollContainer) -> void:
	if scroll == null or panel == null or not panel.visible:
		return
	if drag_id != -2 or absf(_drag_velocity) <= 12.0:
		return
	scroll.scroll_vertical = maxi(0, scroll.scroll_vertical
		- int(_drag_velocity * delta))
	_drag_velocity = lerpf(_drag_velocity, 0.0,
		clampf(delta * 5.0, 0.0, 1.0))


const CARD_BG := Color(0.145, 0.114, 0.086, 0.92)
const CARD_BORDER := Color(0.788, 0.639, 0.361, 0.55)


func round_button(text: String, diameter: float, font_size: int,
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
