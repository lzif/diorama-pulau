extends RefCounted
## Lembar milik sasaran atau mode. Kartu dipakai ulang berdasarkan ID.
## HUD membekukan pembaruan selama sentuhan dan memanggil refresh saat
## lepas atau batal. Penempatan punya satu langkah tambahan di depan ghost.

const HudData = preload("res://scripts/hud_data.gd")
const ActionGrid = preload("res://scripts/action_grid.gd")
const HudChrome = preload("res://scripts/hud_chrome.gd")
const GAP := 6
const EDGE := 10
const NAV_HEIGHT := 48
const TEAL := Color("#92e8d3")
const ORANGE := Color("#ffb770")

const PORTRAIT_SCALE := 1.8
const PORTRAIT_CATALOG := 504.0

var panel: PanelContainer
var list: GridContainer
var title: Label
var _market_stock: Label
var page := 0
var wood := 0
var bara := 0.0
var percaya := 0.0
var village := "A"
var prev_btn: Button
var next_btn: Button
var confirm_btn: Button
var cancel_btn: Button
var rotate_btn: Button
var points_btn: Button
var confirming := ""
var fence_progress := -1
var placed := 0
var finish_run := false
var receipt := false
var history_text := ""
var undo_btn: Button
var redo_btn: Button
var copy_btn: Button
var templates := preload("res://scripts/template_panel.gd").new()
var select_btn: Button
var area_btn: Button
var library_btn: Button
var save_btn: Button

var _hud
var _which := ""
var _page_size := 6
var _safe := Vector4.ZERO
var _vp := Vector2(1280, 720)
var _catalog: VBoxContainer
var _close_btn: Button
var _land_btn: Button
var _navigation: HBoxContainer
var _page_label: Label
var _storage: Control
var _cards: Dictionary = {}
var _displayed: Array = []
var _placement: VBoxContainer
var _build_title: Label
var _build_detail: Label
var _build_cost: Label


func build(hud) -> void:
	_hud = hud
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var style: StyleBoxFlat = hud._card_style(18)
	style.set_content_margin_all(EDGE)
	panel.add_theme_stylebox_override("panel", style)
	panel.visible = false
	hud.add_child(panel)
	_storage = Control.new()
	_storage.visible = false
	panel.add_child(_storage)

	_catalog = VBoxContainer.new()
	_catalog.add_theme_constant_override("separation", GAP)
	panel.add_child(_catalog)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", GAP)
	_catalog.add_child(head)
	title = hud._label("", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	head.add_child(title)
	_land_btn = hud.wood_button("Bangun", 124, NAV_HEIGHT, "orange")
	_land_btn.pressed.connect(func() -> void:
		if not hud.action_held():
			hud._toggle_sheet("Bangun"))
	head.add_child(_land_btn)
	select_btn = hud.wood_button("Salin peta", 144, NAV_HEIGHT, "teal")
	select_btn.pressed.connect(templates.select_map)
	head.add_child(select_btn)
	area_btn = hud.wood_button("Area", 88, NAV_HEIGHT, "teal")
	area_btn.pressed.connect(templates.select_area)
	head.add_child(area_btn)
	library_btn = hud.wood_button("Pustaka", 124, NAV_HEIGHT, "orange")
	library_btn.pressed.connect(templates.browse)
	head.add_child(library_btn)
	panel.add_child(templates)
	templates.setup(self, hud)
	_close_btn = hud.wood_button("Tutup", 108, NAV_HEIGHT)
	_close_btn.add_child(HudChrome.Carving.new("grain"))
	_close_btn.pressed.connect(func() -> void:
		if not hud.action_held():
			hud._close_sheet())
	head.add_child(_close_btn)
	_market_stock = hud._label("", 18)
	_market_stock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_market_stock.custom_minimum_size.y = 28
	_market_stock.hide()
	_catalog.add_child(_market_stock)
	list = GridContainer.new()
	list.columns = 2
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", GAP)
	list.add_theme_constant_override("v_separation", GAP)
	_catalog.add_child(list)

	_navigation = HBoxContainer.new()
	_catalog.add_child(_navigation)
	prev_btn = hud.wood_button("Sebelumnya", 190, NAV_HEIGHT)
	prev_btn.pressed.connect(change_page.bind(-1))
	_navigation.add_child(prev_btn)
	_page_label = hud._label("", 22)
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_navigation.add_child(_page_label)
	next_btn = hud.wood_button("Berikutnya", 190, NAV_HEIGHT)
	next_btn.pressed.connect(change_page.bind(1))
	_navigation.add_child(next_btn)
	_build_confirmation()


func _build_confirmation() -> void:
	_placement = VBoxContainer.new()
	_placement.add_theme_constant_override("separation", GAP)
	_placement.visible = false
	panel.add_child(_placement)
	_build_title = _hud._label("", 26, ORANGE)
	_placement.add_child(_build_title)
	_build_detail = _hud._label("", 19)
	_build_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_placement.add_child(_build_detail)
	_build_detail.minimum_size_changed.connect(func():
		if _which == "Bangun" and confirming != "" and not templates.visible:
			_layout.call_deferred())
	_build_cost = _hud._label("", 20, ORANGE)
	_placement.add_child(_build_cost)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.add_theme_constant_override("separation", GAP)
	_placement.add_child(controls)
	cancel_btn = _hud.wood_button("Batal", 108, 68)
	cancel_btn.pressed.connect(func() -> void:
		if fence_progress >= 0:
			_hud.build_command.emit("cancel")
			reset_confirmation()
		elif finish_run or receipt:
			_hud._close_sheet()
		elif confirming == "bangun-area":
			_hud.build_command.emit("reselect")
		elif history_text != "":
			_hud.build_command.emit("back")
		else:
			reset_confirmation())
	controls.add_child(cancel_btn)
	rotate_btn = _hud.wood_button("Putar 90°", 136, 68, "teal")
	rotate_btn.pressed.connect(func() -> void:
		if receipt:
			_hud.build_command.emit("new")
		elif rotate_btn.visible and not _hud.action_held():
			_hud.rotate_fence.emit())
	controls.add_child(rotate_btn)
	points_btn = _hud.wood_button("2 titik", 108, 68, "teal")
	points_btn.pressed.connect(func() -> void:
		if confirming == "bangun-pagar" and not _hud.action_held():
			_hud.draw_fence.emit())
	controls.add_child(points_btn)
	save_btn = _hud.wood_button("Simpan", 108, 68, "teal")
	save_btn.pressed.connect(_hud.build_command.emit.bind("save"))
	controls.add_child(save_btn)
	confirm_btn = _hud.wood_button("Pasang", 130, 68, "orange")
	_hud.bind_action(confirm_btn, _apply.bind(confirm_btn), false)
	controls.add_child(confirm_btn)
	undo_btn = _hud.wood_button("Urungkan", 122, 68)
	redo_btn = _hud.wood_button("Ulangi", 104, 68, "teal")
	copy_btn = _hud.wood_button("Salin", 104, 68, "orange")
	for pair in [[undo_btn, "undo"], [redo_btn, "redo"], [copy_btn, "copy"]]:
		var btn: Button = pair[0]
		controls.add_child(btn)
		btn.hide()
		btn.pressed.connect(_hud.build_command.emit.bind(pair[1]))
	if DisplayServer.is_touchscreen_available():
		return
	undo_btn.tooltip_text = "Urungkan (Ctrl+Z)"
	redo_btn.tooltip_text = "Ulangi (Ctrl+Shift+Z)"
	copy_btn.tooltip_text = "Salin pemasangan terakhir (Ctrl+C)"


func open(which: String) -> void:
	_clear_confirmation()
	_which = which
	_page_size = _cards_per_page()
	page = 0
	panel.visible = true
	refresh()


func close() -> void:
	_which = ""
	panel.visible = false
	_clear_confirmation()


func actions() -> Array:
	var context: String = _hud._context_kind
	if _which == "Lainnya" and not _hud.full_target:
		if _hud.focus_action != "":
			return [_hud.focus_action]
		if context == "warga":
			if _hud.first_greeting:
				return ["bicara"]
			if _hud.finding_wage:
				return ["bantu", "bicara"]
	var ids := HudData.category_actions(_which, context)
	if _which == "Lainnya" and context == "warga":
		if _hud._dialogue_origin != "":
			ids.append_array(HudData.DialogueSheet.ACTIONS)
		if _hud._healer_near:
			ids.append("minta-rawat")
		match _hud._follower_state:
			"bisa-diajak":
				ids.append("ajak-ikut")
			"pengikut":
				ids.append_array(HudData.FOLLOWER)
		# Penyapa bisa berdiri tepat di depan sumur.
		if _has_building("pompa"):
			ids.append("pompa")
	if _which == "Lainnya" and context == "lahan" and _has_building("hancurkan"):
		ids.append("hancurkan")
	if _which in ["Lainnya", "Diri"] and _hud._festival_active:
		ids.append_array(HudData.FESTIVAL)
	return ids


func _has_building(action: String) -> bool:
	return int(_hud._previews.get(action, {}).get("building_id", -1)) > 0


func change_page(delta: int) -> void:
	if _which == "" or confirming != "" or _hud.action_held():
		return
	page += delta
	refresh()


func refresh() -> void:
	if templates.visible or _which == "" or _hud.action_held():
		return
	if confirming != "":
		_refresh_confirmation()
		return
	title.text = _hud._context_label if _which == "Lainnya" else _which
	_market_stock.visible = _which == "Lainnya" and _hud._context_kind == "pasar" \
		and _hud.market_stock != ""
	if _which == "Lainnya" and _hud._context_kind == "warga" and _hud.person_note != "":
		_market_stock.visible = true
	if _market_stock.visible:
		_market_stock.text = _hud.market_stock.replace("\n", "       •       ") \
			if _hud._context_kind == "pasar" else _hud.person_note
	var title_size := 24 if _which == "Bangun" and wood == 0 else 28
	if _which == "Kuasa":
		title.text = "Kuasa  ·  desa %s  ·  %.0f bara  ·  %.0f percaya" % [village, bara, percaya]
	select_btn.visible = _which == "Bangun"
	area_btn.visible = select_btn.visible
	library_btn.visible = select_btn.visible
	if select_btn.visible:
		title.text = "Bangun · %d kayu" % wood
		if not _portrait():
			title.text += "  ·  Waktu berjalan" if wood else "  ·  Ketuk pohon untuk kayu"
	title.add_theme_color_override("font_color", ORANGE if _which == "Bangun" else TEAL)
	_land_btn.visible = _which == "Lainnya" and _hud._context_kind == "lahan" and wood > 0
	if _hud.focus_action != "" and _which == "Lainnya":
		title.text = _hud._previews.get(_hud.focus_action, {}).get("label", title.text)
		_market_stock.hide()

	if _portrait():
		var room := (_vp.x - _safe.x - _safe.z - 2 * EDGE) / PORTRAIT_SCALE
		room -= 2 * EDGE + GAP + _close_btn.custom_minimum_size.x
		if select_btn.visible:
			room -= 3 * GAP + 356
			if room < 205:
				title.text = "%d kayu" % wood
		if _land_btn.visible:
			room -= GAP + _land_btn.custom_minimum_size.x
		var font := title.get_theme_font("font")
		while title_size > 16 and font.get_string_size(title.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > room:
			title_size -= 1
	title.add_theme_font_size_override("font_size", title_size)

	var ids := actions()
	var pages := maxi(1, ceili(float(ids.size()) / _page_size))
	page = clampi(page, 0, pages - 1)
	_navigation.visible = pages > 1
	_page_label.text = "%d / %d" % [page + 1, pages]
	prev_btn.disabled = page == 0
	next_btn.disabled = page == pages - 1
	var visible_ids := ids.slice(page * _page_size, (page + 1) * _page_size)
	if visible_ids != _displayed:
		_show_cards(visible_ids)
	for action in visible_ids:
		_update_card(action, _cards[action])
	_layout()
	if _which in ["Bangun", "Kuasa"]:
		for action in visible_ids:
			_update_card(action, _cards[action])


func _show_cards(ids: Array) -> void:
	for action in _displayed:
		if not ids.has(action):
			_cards[action].reparent(_storage, false)
	for i in ids.size():
		var action: String = ids[i]
		var card: Button
		if not _cards.has(action):
			var danger := HudData.requires_hold(action)
			card = ActionGrid.make_cell(action, danger)
			card.custom_minimum_size = Vector2(0, 112 if _which in ["Bangun", "Kuasa"] else 120)
			_cards[action] = card
			list.add_child(card)
			_hud.bind_action(card, _choose.bind(card), danger)
		else:
			card = _cards[action]
			card.custom_minimum_size = Vector2(0, 112 if _which in ["Bangun", "Kuasa"] else 120)
			if card.get_parent() != list:
				card.reparent(list, false)
		if card.get_index() != i:
			list.move_child(card, i)
	_displayed = ids


func _update_card(action: String, card: Button) -> void:
	var prev: Dictionary = _hud._previews.get(action, {})
	var info: Array = HudData.VERBS[action]
	var ok := bool(prev.get("ok", false))
	var label := ActionGrid.short_label(action, String(prev.get("label", "")), info[0])
	if _which == "Kuasa" and action in ["beri-makhluk", "buru", "sembah"]:
		label = String(prev.get("label", info[0]))
	var desc := _description(action, prev) if ok else _reason(prev)
	if action == "bantu" and _displayed.size() > 1:
		label = String(prev.get("label", label))
	if action.begins_with("bangun-"):
		var cost_wood := int(prev.get("cost_resources", {}).get("kayu", 0))
		if not ok and cost_wood > wood:
			desc = "Kurang %d kayu" % (cost_wood - wood)
		elif ok:
			desc = "Lihat bayangan · lelah +8"
	if action in ["bangun-jalan", "bangun-jembatan", "bangun-lentera"] and prev.get("can_position", false):
		desc = info[1]
		ok = true
	if not ok and prev.get("can_position", false):
		ok = true
		if not prev.has("turns"):
			desc = "Geser ke lahan kosong"
		elif wood >= prev.cost_resources.kayu:
			desc = "Lihat bayangan"
	var cost := String(prev.get("cost", info[2]))
	var danger := HudData.requires_hold(action) or bool(prev.get("danger", false))
	var accent := ActionGrid.accent_for(action, danger, ok)
	card.set_meta("hud_danger", danger)
	card.set_meta("preview", prev)
	card.display(label, desc, cost, ok, accent, danger)


static func _reason(prev: Dictionary) -> String:
	var why := String(prev.get("reason", ""))
	if why == "":
		return "Menunggu pratinjau."
	if why.begins_with("Tidak bisa bangun di titik depanmu: "):
		why = why.trim_prefix("Tidak bisa bangun di titik depanmu: ")
		why = why.left(1).to_upper() + why.substr(1)
	return why.trim_prefix("Batal: ").trim_suffix(" Tidak ada biaya.").replace(
		", tidak ada biaya.", ".").trim_suffix(" Jeda tidak terpakai.")


func _description(action: String, prev: Dictionary) -> String:
	var short := String(prev.get("desc_short", ""))
	if short != "" and action != "hancurkan":
		# Hancurkan selalu memakai uraian lengkap, termasuk dampak pada irigasi.
		return short
	var text := String(prev.get("desc", short if short != "" else HudData.VERBS[action][1]))
	if action in HudData.DialogueSheet.ACTIONS:
		var hint := "Saksi langsung" if _hud._dialogue_origin == "langsung" else "Dengar kabar"
		return hint + " · " + text
	if action in ["ritual"] and _which == "Kuasa":
		return "Kuil %s · %s" % [prev.get("village", ""), text]
	if action in HudData.FESTIVAL:
		return "Desa %s · %s" % [prev.get("village", ""), text]
	if action == "tidur":
		# Biaya tidur bisa berupa utang. Pertahankan jam bangun dan bayaran.
		return text.trim_prefix("Tidur siang di ").trim_prefix("Tidur malam di ")
	return text


func _choose(card: Button) -> void:
	if card.disabled or not card.is_visible_in_tree():
		return
	if _which == "Bangun":
		confirming = card.get_meta("action")
		_catalog.visible = false
		_placement.visible = true
		_hud.build_kind_hover.emit(confirming.trim_prefix("bangun-"))
		_refresh_confirmation()
		_layout()
		# Tunggu ukuran minimum katalog lama dilepas oleh Container.
		_layout.call_deferred()
		return
	_apply(card)


func _apply(card: Button) -> void:
	if card.disabled or not card.is_visible_in_tree():
		return
	var action: String = card.get_meta("action")
	var prev: Dictionary = card.get_meta("preview")
	if not bool(prev.get("ok", false)):
		return
	# Ambil titik yang disetujui sebelum penutupan mereset bayangan.
	_hud.game_action.emit(action, int(prev.get("person_id", -1)),
		int(prev.get("building_id", -1)), String(prev.get("village", "")))
	if action != "bangun-area" and fence_progress < 0 and not prev.get("two_points", false) and history_text == "":
		_hud._close_sheet()


## Bongkar dimulai di luar katalog Bangun, tanpa tahap pratinjau.
func open_demolition_receipt() -> void:
	confirming = "hancurkan"
	receipt = true
	_catalog.hide()
	_placement.show()
	_layout.call_deferred()


func _refresh_confirmation() -> void:
	var prev: Dictionary = _hud._previews.get(confirming, {})
	var ok := bool(prev.get("ok", false))
	var changed := undo_btn.visible != receipt
	for btn in [undo_btn, redo_btn, copy_btn]:
		btn.visible = receipt
	confirm_btn.visible = not receipt
	confirm_btn.set_meta("hud_danger", false)
	# Pertahankan posisi + Ruas ketika ujung pertama selesai digeser.
	save_btn.visible = not receipt and (prev.has("turns") or confirming == "bangun-pagar")
	save_btn.disabled = fence_progress >= 0 or (prev.get("two_points", false)
		and prev.fence_span == Vector2.ZERO and prev.stakes.size() < 2)
	if changed:
		_layout()
		_layout.call_deferred()
	if receipt:
		copy_btn.visible = confirming not in ["hancurkan", "bangun-pohon", "bangun-area"]
		rotate_btn.hide()
		points_btn.hide()
		cancel_btn.text = "Selesai"
		_build_title.text = "%s  ·  Tas %d kayu" % [history_text, wood]
		_build_detail.text = "Waktu dijeda. Gerak mengakhiri riwayat."
		if confirming == "hancurkan" and not undo_btn.disabled:
			_build_detail.text = "+1 kayu. Saksi mengingat.\nWaktu dijeda. Gerak mengakhiri riwayat."
		if not copy_btn.disabled and prev.get("two_points", false):
			rotate_btn.text = "Awal baru"
			rotate_btn.disabled = false
			rotate_btn.show()
			_build_detail.text = "Waktu dijeda. Ketuk tanah untuk menyambung.\nGerak mengakhiri riwayat."
		_build_detail.add_theme_color_override("font_color", TEAL)
		_build_cost.text = "Ctrl+Z  Urungkan    Ctrl+Shift+Z  Ulangi"
		# Tombol baru mulai di (0,0). Susun sebelum input berikutnya
		# agar ketukan Selesai pada frame yang sama tidak memilih Salin.
		if changed:
			cancel_btn.get_parent().notification(Container.NOTIFICATION_SORT_CHILDREN)
		return
	if confirming == "bangun-area":
		_refresh_area(prev, ok)
		return
	var info: Array = HudData.VERBS[confirming]
	_build_title.text = prev.get("label", info[0])
	_build_detail.text = _description(confirming, prev) if ok else _reason(prev)
	_build_cost.text = prev.get("cost", info[2])
	_build_cost.add_theme_font_size_override("font_size", 24 if _portrait() else 20)
	finish_run = false
	cancel_btn.text = "Batal"
	points_btn.visible = confirming == "bangun-pagar"
	rotate_btn.visible = points_btn.visible or (prev.has("turns") and confirming != "bangun-jalan")
	confirm_btn.custom_minimum_size.x = 130 if rotate_btn.visible else 240
	_build_detail.add_theme_font_size_override("font_size", 24 if _portrait() else 19)
	_build_detail.add_theme_color_override("font_color", _hud.CREAM if ok else Color("ffab91"))
	confirm_btn.text = "Terapkan" if confirming.begins_with("tanah-") else "Pasang"
	confirm_btn.set_meta("action", confirming)
	confirm_btn.set_meta("preview", prev)
	confirm_btn.disabled = not ok
	if points_btn.visible:
		_refresh_fence(prev, ok)
	elif prev.has("turns"):
		rotate_btn.text = "Putar 90°"
		rotate_btn.disabled = false
		_build_title.text = "%s  ·  %d°  ·  Tas %d kayu" % [
			String(prev.label).trim_prefix("Bangun "), prev.turns * 90, wood]
		_build_cost.text += "  ·  lelah +8"
		if ok:
			_build_detail.text = "Siap. Ketuk atau seret untuk menggeser."
			_build_detail.add_theme_color_override("font_color", TEAL)
	if confirming == "bangun-jalan":
		_build_title.text = "Jalan Setapak  ·  Tas %d kayu" % wood
		if ok:
			_build_detail.text = "Langkahmu dan warga 50% lebih cepat."
	if ok and confirming == "bangun-jembatan":
		_build_detail.text = "Kedua tepi terhubung. Warga bisa lewat."
	if ok and confirming == "bangun-lentera":
		_build_detail.text = "Malam hari, lelah bertambah 50% lebih lambat dalam 4 m."
	if confirming == "bangun-pohon":
		confirm_btn.text = "Tanam"
		if fence_progress >= 0:
			confirm_btn.disabled = true
			_build_detail.text = "Menanam %d%%. Gerak atau Batal untuk berhenti." % fence_progress
	if (points_btn.visible or prev.has("turns")) and prev.has("cost_resources"):
		if not prev.get("two_points", false):
			_build_cost.text = "Total  ·  " + _build_cost.text
		if wood < prev.cost_resources.get("kayu", 0):
			_build_detail.text = "Kurang %d kayu. Tebang pohon dulu." % (prev.cost_resources.kayu - wood)
		if prev.get("copying", false):
			_build_title.text = "Salinan  ·  " + _build_title.text.trim_prefix("Pagar  ·  ")
			if prev.get("two_points", false):
				_build_title.text = "Salinan pagar  ·  %d ruas  ·  Tas %d kayu" % [
					prev.stakes.size() - (1 if prev.fence_span == Vector2.ZERO else 0), wood]
				points_btn.hide()
				rotate_btn.text = "Putar 90°"
			if ok:
				_build_detail.text = "Siap. Geser salinan atau ketuk lokasi baru."
		if fence_progress >= 0:
			rotate_btn.disabled = true
			points_btn.disabled = true
			confirm_btn.disabled = true
			_build_detail.text = "Memasang %d%%. Gerak atau Batal untuk berhenti." % fence_progress


func _refresh_area(prev: Dictionary, ok: bool) -> void:
	var plan: Dictionary = prev.get("plan", {})
	var deleting: bool = plan.get("operation", "") == "Hapus"
	var working := fence_progress >= 0
	finish_run = false
	cancel_btn.text = "Batal"
	points_btn.hide()
	rotate_btn.visible = not deleting
	rotate_btn.disabled = working
	rotate_btn.text = "Putar 90°"
	confirm_btn.custom_minimum_size.x = 180
	confirm_btn.text = "Tahan · Hapus" if deleting else "Pasang"
	confirm_btn.set_meta("hud_danger", deleting)
	confirm_btn.set_meta("action", confirming)
	confirm_btn.set_meta("preview", prev)
	confirm_btn.disabled = not ok or working
	_build_title.text = prev.get("label", "Area")
	if not deleting:
		_build_title.text += " · %d°" % (plan.get("turns", 0) * 90)
	_build_title.text += " · Tas %d kayu" % wood
	_build_detail.text = "Objek bertanda merah akan dibongkar." if deleting else "Siap. Geser atau ketuk tujuan."
	if working:
		_build_detail.text = "Bekerja %d%% · Gerak atau Batal untuk berhenti." % fence_progress
	elif ok and plan.get("operation", "") == "Pindah":
		_build_detail.text = "Emas = asal · Biru = tujuan. Geser untuk mengatur."
	elif not ok:
		_build_detail.text = _reason(prev)
	_build_detail.add_theme_color_override("font_color", TEAL if ok and not deleting else Color("ffab91"))
	_build_cost.text = prev.get("cost", "")
	for label in [_build_detail, _build_cost]:
		label.add_theme_font_size_override("font_size", 24 if _portrait() else 20)


func _refresh_fence(prev: Dictionary, ok: bool) -> void:
	var drawing := bool(prev.get("two_points", false))
	var delta: Vector2 = prev.get("fence_span", Vector2.ZERO)
	var stakes: PackedVector2Array = prev.get("stakes", PackedVector2Array())
	var active := delta != Vector2.ZERO
	var count := maxi(0, stakes.size() - 1) + (1 if active else 0)
	var working := fence_progress >= 0
	var full := count >= int(prev.get("max_run", 4))
	points_btn.text = "+ Ruas" if drawing else "2 titik"
	points_btn.disabled = drawing and (working or not active or not ok or full)
	rotate_btn.text = "Putar 90°" if not drawing else ("Sumbu" if stakes.is_empty() else "Urung")
	rotate_btn.disabled = working
	var angle := 90 if prev.get("fence_vertical", false) else 0
	if drawing:
		angle = posmod(roundi(rad_to_deg(delta.angle())), 180)
	var meters := ("%.2f" % (delta.length() if drawing else 1.9)).replace(".", ",")
	_build_title.text = "Pagar  ·  %s m  ·  %d°  ·  Tas %d kayu" % [meters, angle, wood]
	_build_cost.text += "  ·  lelah +8"
	if ok:
		_build_detail.text = "Siap. Seret atau pilih 2 titik untuk arah bebas."
		_build_detail.add_theme_color_override("font_color", TEAL)
	if not drawing:
		return
	if count == 0:
		_build_title.text = "Pagar  ·  2 titik  ·  Tas %d kayu" % wood
		_build_cost.text = "2 kayu · 30 mnt per 1,9 m · lelah +8 per ruas"
		if stakes.is_empty():
			placed = 0
		if placed > 0:
			finish_run = true
			cancel_btn.text = "Selesai"
			rotate_btn.text = "Awal baru"
			_build_title.text = "%d ruas terpasang  ·  Tas %d kayu" % [placed, wood]
		if prev.get("can_position", false):
			_build_detail.text = "Ketuk awal atau seret untuk membuat ruas." if stakes.is_empty() \
				else "Ketuk atau seret ke ujung berikutnya."
			_build_detail.add_theme_color_override("font_color", _hud.CREAM)
		return
	var heading := "Pagar  ·  %d ruas" % count
	if active:
		heading += "  ·  %s m  ·  %d°" % [meters, angle]
	_build_title.text = heading + "  ·  Tas %d kayu" % wood
	_build_cost.text = "Total  ·  %s  ·  lelah +%d" % [prev.cost, count * 8]
	if ok:
		_build_detail.text = "Seret ujung atau pilih + Ruas untuk menyambung."
		if not active:
			_build_detail.text = "Seret ke ujung berikutnya atau pasang sekarang."
		elif full:
			_build_detail.text = "Pasang %d ruas dulu, lalu lanjut dari ujungnya." % count


func _clear_confirmation() -> void:
	templates.close()
	receipt = false
	history_text = ""
	placed = 0
	fence_progress = -1
	if confirming != "":
		confirming = ""
		_hud.build_kind_hover.emit("")
	_placement.visible = false
	_catalog.visible = true


func reset_confirmation() -> void:
	if _hud.action_held():
		return
	_clear_confirmation()
	refresh()


func _cards_per_page() -> int:
	# Ruang tetap untuk biaya, akibat dan petunjuk tahan.
	return 4


func resize(vp: Vector2, safe: Vector4) -> void:
	_vp = vp
	_safe = safe
	# Sisakan tiga baris teks tiap kartu, termasuk di balik inset layar.
	var first := page * _page_size
	_page_size = _cards_per_page()
	page = floori(float(first) / _page_size)
	if _which != "":
		refresh()
	_layout()


func _portrait() -> bool:
	return _vp.y >= _vp.x * 1.6


static func build_clearance(vp: Vector2) -> float:
	# Katalog dan navigasi harus bebas dari joystick.
	return PORTRAIT_CATALOG * PORTRAIT_SCALE if vp.y >= vp.x * 1.6 else 278.0


func _layout() -> void:
	var catalog_mode := _which in ["Bangun", "Kuasa"]
	var portrait := _portrait()
	var zoom := PORTRAIT_SCALE if portrait else 1.0
	panel.scale = Vector2.ONE * zoom
	var nav_height := 76 if portrait else NAV_HEIGHT
	for button in [_close_btn, _land_btn, select_btn, area_btn, library_btn, prev_btn, next_btn]:
		button.custom_minimum_size.y = nav_height
		button.add_theme_font_size_override("font_size", 24 if portrait else 21)
	var right := _vp.x - EDGE - _safe.z
	var bottom := _vp.y - EDGE - _safe.w
	var available := (right - EDGE - _safe.x) / zoom
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if templates.visible:
		var width := minf(available, 680)
		templates.size.x = width - EDGE * 2
		var height := templates.get_combined_minimum_size().y + EDGE * 2
		var top := bottom - height * zoom
		if templates.mode == "name":
			top = _safe.y + EDGE + (_vp.y * 0.12 if portrait else 0.0)
		panel.position = Vector2((right + EDGE + _safe.x - width * zoom) * 0.5, top)
		panel.size = Vector2(width, height)
		return
	if catalog_mode:
		_build_cost.visible = not receipt or not (portrait or DisplayServer.is_touchscreen_available())
		var controls := cancel_btn.get_parent() as HBoxContainer
		controls.add_theme_constant_override("separation", 16 if receipt else GAP)
		var height := (202.0 if receipt else 228.0) if portrait else 200.0
		for button in [cancel_btn, rotate_btn, points_btn, save_btn, confirm_btn, undo_btn, redo_btn, copy_btn]:
			button.custom_minimum_size.y = (96 if receipt else 82) if portrait else 68
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL
		if confirming != "" and _which == "Bangun":
			_placement.size.x = available - 2 * EDGE
			height = maxf(height, _placement.get_combined_minimum_size().y + EDGE * 2)
		if confirming == "":
			height = (PORTRAIT_CATALOG if _which == "Bangun" else 642.0) if portrait else 278.0
			list.columns = 2 if portrait else maxi(1, _displayed.size())
			for action in _displayed:
				_cards[action].custom_minimum_size = Vector2(0, (149 if _which == "Bangun" else 218) if portrait else 150)
		panel.position = Vector2(EDGE + _safe.x, bottom - height * zoom)
		panel.size = Vector2(available, height)
		return
	var width := minf(704.0, available)
	var height := 256.0
	if confirming != "":
		width = minf(width, 426.0)
	else:
		var single := _displayed.size() == 1 and not _navigation.visible
		if single:
			width = minf(width, 536.0)
		list.columns = 1 if single else 2
		var count := _page_size if _navigation.visible else _displayed.size()
		var rows := maxi(1, ceili(float(count) / list.columns))
		var fixed := EDGE * 2 + nav_height + GAP * rows
		if _market_stock.visible:
			fixed += int(_market_stock.custom_minimum_size.y) + GAP
		if _navigation.visible:
			fixed += nav_height + GAP
		var space := _vp.y - _safe.y - _safe.w - EDGE * 2 - fixed
		var row_height := clampf(floorf(space / (rows * zoom)), 120.0, 212.0 if portrait else 162.0)
		for action in _displayed:
			_cards[action].custom_minimum_size = Vector2(0, row_height)
		height = fixed + row_height * rows
	panel.position = Vector2(right - width * zoom, bottom - height * zoom)
	panel.size = Vector2(width, height)
