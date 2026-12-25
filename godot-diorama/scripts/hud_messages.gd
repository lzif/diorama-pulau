extends RefCounted
## Antrean pesan dan penempatan toast. State tetap milik HUD,
## sehingga pembekuan modal dan penundaan pesan memakai satu sumber.

static func build_messages(owner) -> void:
	owner._chrome.build_guide(owner, owner._safe, owner._card_style(), func() -> void: owner.guide_dismissed.emit())
	owner._guide = owner._chrome.guide
	owner._guide_label = owner._chrome.guide_label
	owner._guide.resized.connect(owner._position_toast)
	owner._work_panel = owner._chrome.build_work(owner, owner._safe, owner._card_style())
	owner._toast_bg = Panel.new()
	owner._toast_bg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	owner._toast_bg.add_theme_stylebox_override("panel", owner._card_style(14))
	owner._toast_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner._toast_bg.visible = false
	owner._toast_bg.name = "ToastBg"
	owner.add_child(owner._toast_bg)
	owner._toast = owner._label("", 21)
	owner._toast.add_theme_constant_override("line_spacing", 0)
	owner._toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	owner._toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	owner._toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner._toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	owner._toast.visible = false
	owner.add_child(owner._toast)


static func set_message(owner, text: String, priority: int = 0, award := false) -> void:
	if text == "" or owner._toast == null:
		return
	if owner._toast_source == text:
		return
	for entry in owner._toast_queue:
		if String(entry["text"]) == text:
			entry["priority"] = maxi(int(entry["priority"]), priority)
			return
	owner._toast_queue.append({"text": text, "priority": priority, "award": award})
	while owner._toast_queue.size() > 12:
		var drop = -1
		var drop_priority = 99
		for i in owner._toast_queue.size():
			var pr = int(owner._toast_queue[i]["priority"])
			if pr <= drop_priority:
				drop_priority = pr
				drop = i
		if drop < 0:
			break
		owner._toast_queue.remove_at(drop)
	if owner._toast.text == "" and not owner._modal():
		owner._show_next_toast()


static func show_next_toast(owner) -> void:
	if owner._toast_queue.is_empty():
		owner._toast_source = ""
		owner._toast.text = ""
		owner._toast.visible = false
		owner._toast_bg.visible = false
		return
	var best = 0
	for i in owner._toast_queue.size():
		if int(owner._toast_queue[i]["priority"]) \
				> int(owner._toast_queue[best]["priority"]):
			best = i
	var award: bool = owner._toast_queue[best].get("award", false)
	var style: StyleBoxFlat = owner._card_style(14)
	if award:
		style.bg_color = Color("124c44")
		style.border_color = Color("ffdb83")
		style.set_border_width_all(4)
		owner._toast_bg.modulate.a = 0.25
		owner._toast_bg.create_tween().tween_property(owner._toast_bg, "modulate:a", 1.0, 0.32)
	owner._toast_bg.add_theme_stylebox_override("panel", style)
	owner._toast.add_theme_color_override("font_color", Color("ffe6a1") if award else owner.CREAM)
	owner._toast_award = award
	owner._toast_source = owner._toast_queue[best]["text"]
	var text = String(owner._toast_queue[best].get("rest", owner._toast_source))
	# Percakapan panjang dibaca per bagian supaya papan tidak
	# menutupi nama sasaran, juga ketika tombol besar dipakai.
	const LIMIT := 160
	if text.length() > LIMIT:
		var end = text.rfind(". ", LIMIT - 1) + 1
		if end < 60:
			end = text.rfind(" ", LIMIT)
		if end <= 0:
			end = LIMIT
		owner._toast_queue[best]["rest"] = text.substr(end).strip_edges()
		text = text.left(end)
	else:
		owner._toast_queue.remove_at(best)
	owner._toast.text = text
	owner._position_toast()
	owner._toast.visible = true
	owner._toast_bg.visible = true
	owner._toast_until = Time.get_ticks_msec() / 1000.0 \
		+ clampf(3.2 + float(text.length()) / 34.0, 3.6, 9.0)


static func position_toast(owner) -> void:
	if owner._toast.text == "":
		return
	var text = owner._toast.text
	var vp = owner.get_viewport().get_visible_rect().size
	var right_margin = 366.0 if owner._dewa else maxf(300.0, owner._modes.interact.size.x + 32)
	var width = minf(640, vp.x - owner._safe.x - owner._safe.z - 300 - right_margin)
	var left = clampf(-width * 0.5, owner._safe.x + 300 - vp.x * 0.5,
		vp.x * 0.5 - owner._safe.z - right_margin - width)
	if vp.y >= vp.x * 1.6:
		width = owner._guide.size.x
		left = owner._guide.offset_left
	var portrait: bool = vp.y >= vp.x * 1.6
	var size := 32 if portrait else 21
	if owner._toast_award:
		size = 48 if portrait else 28
	owner._toast.add_theme_font_size_override("font_size", size)
	var font = owner._toast.get_theme_font("font")
	var lines = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER,
		width - 24, owner._toast.get_theme_font_size("font_size"))
	var top: float = owner._guide.get_rect().end.y + 12 if owner._guide.visible else owner._guide.offset_top
	for ctrl in [owner._toast, owner._toast_bg]:
		var inset = 12 if ctrl == owner._toast else 0
		ctrl.offset_left = left + inset
		ctrl.offset_right = left + width - inset
		ctrl.offset_top = top
		ctrl.offset_bottom = top + 22 + lines.y


## Tinggi jam mengikuti isi sebenarnya, termasuk baris pengingat.
## Callback resize hanya menata pesan, tanpa mengulang layout jam.
static func position_guide(owner) -> void:
	var vp = owner.get_viewport().get_visible_rect().size
	var margin = maxf(300.0, owner._modes.interact.size.x + 32)
	var width = minf(660, vp.x - owner._safe.x - owner._safe.z - 2 * margin)
	var portrait: bool = vp.y >= vp.x * 1.6
	owner._guide_label.add_theme_font_size_override("font_size", 30 if portrait else 19)
	var top: float = owner._modes.clock_pill.get_rect().end.y + 12
	var left: float = (owner._safe.x - owner._safe.z - width) * 0.5
	if portrait:
		# Sisakan kolom terpisah untuk panel cepat di kanan.
		left = owner._safe.x + 20 - vp.x * 0.5
		width = owner._modes.interact.position.x - 16 - vp.x * 0.5 - left
		top = maxf(top, owner._fps_label.position.y + 26)
		if owner._status_card.visible:
			top = maxf(top, owner._status_card.get_rect().end.y + 12)
		owner._modes.interact.position.y = maxf(owner._modes.clock_pill.get_rect().end.y,
			owner._top_row.get_global_rect().end.y) + 12
	owner._guide.offset_left = left
	owner._guide.offset_right = left + width
	owner._guide.offset_top = top
	owner._guide.offset_bottom = owner._guide.offset_top + 80
	position_toast(owner)
