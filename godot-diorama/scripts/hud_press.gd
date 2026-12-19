extends RefCounted
## Satu pemilik sentuhan HUD. Emulasi mouse dimatikan di proyek,
## jadi jalur sentuh dan mouse memeriksa syarat komit yang sama.

const HudMeter = preload("res://scripts/hud_meter.gd")
const HOLD_MS := 800
var pointer := -1
var started_ms := 0
var button: Button
var _action := ""
var _preview: Dictionary = {}
var _danger := false
var _enabled := false
var _fill: HudMeter
var _ready_to_release := false


func bind(b: Button, callback: Callable, danger: bool) -> void:
	b.set_meta("hud_callback", callback)
	b.set_meta("hud_danger", danger)
	# Jalur akses tombol biasa. Sinyal pressed saja tidak pernah
	# menjadi bukti bahwa pengguna sudah menahan aksi berbahaya.
	b.pressed.connect(func() -> void:
		if pointer == -1 and not b.disabled and b.is_visible_in_tree() \
				and not b.get_meta("hud_danger", false):
			callback.call())


func find_button(parent: Node, pos: Vector2) -> Button:
	if parent is Control and not parent.visible:
		return null
	if parent is Button:
		return parent if parent.get_global_rect().has_point(pos) else null
	for i in range(parent.get_child_count() - 1, -1, -1):
		var found := find_button(parent.get_child(i), pos)
		if found != null:
			return found
	return null


func begin(id: int, b: Button) -> void:
	button = b
	pointer = id
	started_ms = Time.get_ticks_msec()
	_enabled = not b.disabled
	_danger = b.get_meta("hud_danger", false)
	_action = b.get_meta("action", "")
	_preview = b.get_meta("preview", {}).duplicate(true)
	if not _enabled:
		return
	b.self_modulate = Color(1.22, 1.22, 1.22)
	if _danger:
		_fill = HudMeter.new(Color("391b13"), Color("ffbd55"), 5, HOLD_MS)
		_fill.z_index = 80
		b.add_child(_fill)
		_fill.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_fill.offset_top = -13
		_fill.offset_bottom = -4
		_fill.offset_left = 12
		_fill.offset_right = -12


func update() -> void:
	if is_instance_valid(_fill):
		_fill.value = Time.get_ticks_msec() - started_ms
		if _fill.value >= HOLD_MS and not _ready_to_release:
			_ready_to_release = true
			if button.has_method("show_release"):
				button.show_release(true)
			_fill.modulate = Color(0.7, 1.45, 1.5)


func inside(pos: Vector2) -> bool:
	return is_instance_valid(button) and button.is_visible_in_tree() \
		and button.get_global_rect().has_point(pos)


func finish(commit: bool) -> void:
	var b := button
	pointer = -1
	button = null
	if is_instance_valid(_fill):
		_fill.hide()
		_fill.queue_free()
	_fill = null
	if not is_instance_valid(b):
		return
	if _ready_to_release:
		_ready_to_release = false
		if b.has_method("show_release"):
			b.show_release(false)
	if _enabled:
		b.self_modulate = Color.WHITE
	if not commit or not _enabled or b.disabled or not b.is_visible_in_tree():
		return
	# Cek kembali pengikatan tombol. Main memvalidasi tawaran di dunia
	# saat lepas, termasuk perubahan harga atau risiko terhadap pesta.
	var now: Dictionary = b.get_meta("preview", {})
	if b.get_meta("action", "") != _action \
			or b.get_meta("hud_danger", false) != _danger \
			or now.get("village", "") != _preview.get("village", "") \
			or now.get("cost", "") != _preview.get("cost", "") \
			or int(now.get("person_id", -1)) != int(_preview.get("person_id", -1)) \
			or int(now.get("building_id", -1)) != int(_preview.get("building_id", -1)):
		return
	if _danger:
		if Time.get_ticks_msec() - started_ms >= HOLD_MS:
			var callback: Callable = b.get_meta("hud_callback")
			callback.call()
	else:
		b.pressed.emit()
