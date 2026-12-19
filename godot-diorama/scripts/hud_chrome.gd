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
	guide.offset_top = 18 + safe.y
	guide.offset_bottom = 98 + safe.y
	card_style.content_margin_left = 16
	card_style.content_margin_right = 8
	card_style.content_margin_top = 8
	card_style.content_margin_bottom = 8
	guide.add_theme_stylebox_override("panel", card_style)
	guide.visible = false
	parent.add_child(guide)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	guide.add_child(row)
	guide_label = _label("", 19)
	guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(guide_label)
	var dismiss := wood_button("Abaikan", 110.0, 64.0)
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
	if panel == null or not panel.visible or scroll == null or not scroll.is_visible_in_tree():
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


const HONEY := Color("d29d59")
const TONES := {
	"": Color("583623"), "teal": Color("12685d"),
	"orange": Color("9b4923"), "danger": Color("863727")
}


static func card_style(radius: int = 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("322117")
	s.border_color = Color("b77e43")
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color("21130ecc")
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 4)
	return s


static func wood_button(text: String, width: float = 120.0, height: float = 64.0,
		accent: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, height)
	b.add_theme_font_size_override("font_size", 21)
	for state in ["normal", "pressed", "hover", "disabled"]:
		var style := card_style(14)
		style.bg_color = TONES.get(accent, TONES[""])
		style.border_color = HONEY if accent != "" else Color("96643b")
		match state:
			"hover": style.bg_color = style.bg_color.lightened(0.08)
			"pressed": style.bg_color = style.bg_color.darkened(0.10)
			"disabled":
				style.bg_color = Color("413832")
				style.border_color = Color("827262")
		style.border_width_bottom = 4
		style.content_margin_left = 10
		style.content_margin_right = 10
		b.add_theme_stylebox_override(state, style)
		var color := Color("ded2c2") if state == "disabled" else Color("fff1ce")
		b.add_theme_color_override("font_" + ("" if state == "normal" else state + "_")
			+ "color", color)
	return b


## Paku kuningan, gurat pahatan dan tanda arah digambar langsung.
## Tetap tajam dan tidak perlu font simbol saat ekspor Android.
class Carving:
	extends Control
	var kind: String
	func _init(shape: String) -> void:
		kind = shape
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var y := size.y * 0.5
		var x := size.x - 22
		if kind == "panji":
			draw_colored_polygon(PackedVector2Array([
				Vector2(4, 6), Vector2(40, 6), Vector2(40, 57),
				Vector2(22, 48), Vector2(4, 57)]), Color("178073"))
			draw_line(Vector2(1, 6), Vector2(43, 6), HONEY, 5)
			draw_polyline(PackedVector2Array([Vector2(22, 15), Vector2(33, 29),
				Vector2(22, 43), Vector2(11, 29), Vector2(22, 15)]), CREAM, 2.5, true)
			draw_circle(Vector2(22, 29), 5, Color("ffab54"))
		elif kind == "pause":
			for left in [21, 32]:
				draw_rect(Rect2(left, y - 11, 6, 20), CREAM)
		elif kind == "target":
			draw_circle(Vector2(20, y), 7, Color("56dbbc"))
			draw_circle(Vector2(20, y), 3, Color("1c493e"))
			draw_polyline(PackedVector2Array([
				Vector2(x - 5, y - 8), Vector2(x + 3, y), Vector2(x - 5, y + 8)
			]), HONEY, 3.0, true)
		else:
			for v in [13.0, size.y - 16]:
				draw_circle(Vector2(x + 8, v), 4, Color("392319"))
				draw_circle(Vector2(x + 8, v - 1), 3, HONEY)
			for v in [8.0, size.y - 11]:
				draw_line(Vector2(24, v), Vector2(96, v), Color("fffbe421"), 2)
				draw_line(Vector2(x - 58, v), Vector2(x - 17, v), Color("15150f42"), 2)


func reset_drag() -> void:
	drag_id = -2
	_drag_velocity = 0.0
