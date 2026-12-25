extends VBoxContainer
## Sublembar Bangun. Daftar dan penamaan tidak mengubah draf penempatan.
const Templates = preload("res://scripts/sim/build_templates.gd")
const Area = preload("res://scripts/sim/build_area.gd")
const PAGE := 5
var area: Area
var area_buttons := {}
signal naming(active: bool)
var library := Templates.new()
var mode := ""
var source
var select_btn: Button
var draft := {}
var page := 0
var _sheet
var _hud
var _message: Label
var _name: LineEdit


func setup(sheet, hud) -> void:
	_sheet = sheet
	_hud = hud
	minimum_size_changed.connect(func():
		if visible:
			_sheet._layout.call_deferred())
	hide()
	add_theme_constant_override("separation", 6)


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	add_child(row)
	return row


func _button(row, title: String, callback: Callable, accent := "") -> Button:
	var btn: Button = _hud.wood_button(title, 108, 82, accent)
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 24)
	btn.pressed.connect(callback)
	row.add_child(btn)
	return btn


func _label(title: String, heading := false) -> Label:
	var label: Label = _hud._label(title, 28 if heading else 24,
		_sheet.ORANGE if heading else _hud.CREAM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


func _open(next: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	mode = next
	_sheet._placement.hide()
	_sheet._catalog.hide()
	show()
	_sheet._layout.call_deferred()


func close() -> void:
	if mode == "name":
		naming.emit(false)
	mode = ""
	source = null
	area = null
	area_buttons.clear()
	library.clear_pick()
	hide()


func back() -> void:
	if mode == "delete":
		_list()
		return
	close()
	_sheet._placement.visible = _sheet.confirming != ""
	_sheet._catalog.visible = not _sheet._placement.visible
	_sheet.refresh()
	_sheet._layout.call_deferred()


func select_area(selection = null) -> void:
	close()
	_open("area")
	area = selection if selection != null else Area.new()
	area.operation = ""
	area.turns = 0
	area.destination = area.origin
	_label("Pilih area", true)
	_message = _label("")
	var row := _row()
	_button(row, "Batal", back)
	for action in ["Salin", "Pindah", "Hapus"]:
		area_buttons[action] = _button(row, action, _choose_area.bind(action),
			"orange" if action == "Hapus" else "teal")
	refresh_area()


func refresh_area() -> void:
	var empty := area.items.is_empty()
	for button in area_buttons.values():
		button.disabled = empty
	if area.first == Vector2.INF:
		_message.text = "Seret kotak atau ketuk dua sudut. Sertakan titik tengah bangunan dan ruas pagar."
	elif area.last == Vector2.INF:
		_message.text = "Ketuk sudut di seberangnya."
	elif empty:
		_message.text = "Area kosong. Tandai ulang di sekitar bangunan atau pagar."
	else:
		_message.text = area.summary() + "  ·  Seret lagi untuk memilih ulang."


func _choose_area(action: String) -> void:
	if area == null or area.items.is_empty():
		return
	area.operation = action
	_hud.build_command.emit("area")


func select_map() -> void:
	close()
	_open("pick")
	_label("Salin dari peta", true)
	_message = _label("Ketuk pagar atau bangunan di pulau.\nPilih hingga empat ruas yang tersambung.")
	var row := _row()
	_button(row, "Batal", back)
	_button(row, "Ulang", select_map, "teal")
	select_btn = _button(row, "Salin", _use_selection, "orange")
	select_btn.disabled = true


func pick(building) -> void:
	var reason := library.pick(building)
	if reason != "":
		_message.text = reason
		return
	source = building
	_message.text = _summary(library.selected) + " dipilih.\n"
	if library.selected.kind == "pagar" and library.points.size() <= Templates.Sandbox.MAX_RUN:
		_message.text += "Ketuk ruas berikutnya atau pilih Salin."
	else:
		_message.text += "Pilih Salin untuk mengatur letak."
	select_btn.disabled = false


func _use_selection() -> void:
	_use(library.selected.duplicate(true))


func _use(shape: Dictionary) -> void:
	draft = shape
	close()
	_sheet.confirming = "bangun-" + shape.kind
	_sheet._placement.show()
	_hud.build_kind_hover.emit(shape.kind)
	_hud.build_command.emit("template")
	_sheet.refresh()
	_sheet._layout.call_deferred()


static func _summary(shape: Dictionary) -> String:
	if shape.kind == "pagar":
		return "Pagar · %d ruas" % shape.spans.size()
	return "%s · %d°" % [shape.kind.capitalize(), int(shape.turns) * 90]


func name_draft(shape: Dictionary) -> void:
	library.reload()
	draft = shape
	_open("name")
	_label("Simpan template", true)
	_name = LineEdit.new()
	_name.placeholder_text = "Nama template"
	_name.max_length = Templates.NAME_LIMIT
	_name.custom_minimum_size.y = 82
	_name.add_theme_font_size_override("font_size", 26)
	_name.text_submitted.connect(func(_value): _save())
	add_child(_name)
	_message = _label(_summary(shape) + "  ·  Maks. 24 karakter")
	var row := _row()
	_button(row, "Batal", back)
	_button(row, "Simpan", _save, "orange")
	naming.emit(true)
	_name.grab_focus()


func _save() -> void:
	if mode != "name":
		return
	var error := library.add(_name.text, draft)
	if error != "":
		_message.text = error
		return
	back()
	_hud.set_message("Template tersimpan di Pustaka.")


func browse() -> void:
	library.reload()
	page = 0
	_list()


func _list() -> void:
	_open("list")
	var count := library.entries.size()
	var per_page := PAGE if _sheet._portrait() else 4
	var pages := maxi(1, ceili(float(count) / per_page))
	page = clampi(page, 0, pages - 1)
	var heading := "Pustaka  ·  %d/%d" % [count, Templates.LIMIT]
	if pages > 1:
		heading += "     Halaman %d/%d" % [page + 1, pages]
	_label(heading, true)
	if library.warning != "":
		_label(library.warning)
	if count == 0:
		_label("Belum ada template. Pilih Simpan saat mengatur pagar atau bangunan.")
	for i in range(page * per_page, mini(count, (page + 1) * per_page)):
		var item: Dictionary = library.entries[i]
		var row := _row()
		var use := _button(row, "", _use.bind(item), "teal")
		var name_label: Label = _hud._label(item.name, 26)
		var summary: Label = _hud._label(_summary(item), 22, _sheet.TEAL)
		for label in [name_label, summary]:
			use.add_child(label)
			label.clip_text = true
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			label.set_anchors_preset(Control.PRESET_TOP_WIDE)
			label.offset_left = 16
			label.offset_right = -94
			label.position.y = 4 if label == name_label else 43
		var apply: Label = _hud._label("Pakai", 24)
		use.add_child(apply)
		apply.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		apply.offset_top = 0
		apply.offset_bottom = 0
		apply.offset_left = -84
		apply.offset_right = -8
		apply.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_button(row, "Hapus", _confirm.bind(i)).size_flags_horizontal = SIZE_FILL
	var nav := _row()
	_button(nav, "Kembali", back)
	if pages > 1:
		_button(nav, "Sebelum", _page.bind(-1), "teal").disabled = page == 0
		_button(nav, "Lanjut", _page.bind(1), "teal").disabled = page == pages - 1


func _page(step: int) -> void:
	page += step
	_list()


func _confirm(index: int) -> void:
	_open("delete")
	_label("Hapus template?", true)
	_message = _label(library.entries[index].name + "\nBangunan di pulau tetap ada.")
	var row := _row()
	_button(row, "Batal", back)
	_button(row, "Hapus", func():
		var error := library.remove(index)
		if error == "":
			_list()
		else:
			_message.text = error, "orange")
