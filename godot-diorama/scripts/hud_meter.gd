extends Panel
## Lebar isi mengikuti nilai, termasuk di Android tempat ProgressBar
## pernah tergambar penuh meski nilai dan durasi kerjanya benar.

var _fill := Panel.new()
var _limit: float
var value := 0.0:
	set(next):
		value = clampf(next, 0.0, _limit)
		_fill.visible = value > 0.0
		_fill.set_anchor(SIDE_RIGHT, value / _limit, true)


func _init(track: Color, ink: Color, radius: int, limit: float = 100.0) -> void:
	_limit = limit
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _style(track, radius))
	_fill.add_theme_stylebox_override("panel", _style(ink, radius))
	add_child(_fill)
	_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value = 0.0


static func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style
