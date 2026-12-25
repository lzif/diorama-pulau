extends RefCounted
## Empat mode HUD: Eksplorasi, Interaksi, Bangun, Kuasa.

const HudData = preload("res://scripts/hud_data.gd")
const HudMeter = preload("res://scripts/hud_meter.gd")
const TEAL := Color("75ebce")
const ORANGE := Color("ffb770")
const RED := Color("ff8a7a")

var explore: PanelContainer
var clock_pill: PanelContainer
var clock_label: Label
var promise_label: Label
var interact: PanelContainer
var interact_title: Label
var _stock: Label
var interact_box: VBoxContainer
var _hud
var _bars: Dictionary = {}
var _condition_labels: Array[Label] = []
var _buttons: Array = []
var _signature := ""
var ui_scale := 1.0


func build(hud) -> void:
	_hud = hud
	_build_explore()
	_build_clock()
	_build_interact()


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var s: StyleBoxFlat = _hud._card_style(16)
	s.bg_color = Color("173b35e8")
	s.border_color = Color("c9a45c")
	s.set_border_width_all(2)
	s.set_content_margin_all(9)
	p.add_theme_stylebox_override("panel", s)
	return p


func _build_explore() -> void:
	var card := _panel()
	card.name = "ExploreStatus"
	card.minimum_size_changed.connect(card.reset_size, CONNECT_DEFERRED)
	var style := card.get_theme_stylebox("panel")
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	card.add_child(box)
	for key in ["Badan", "Lapar", "Lelah"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var lab: Label = _hud._label(key, 22)
		_condition_labels.append(lab)
		row.add_child(lab)
		var ink := TEAL if key == "Badan" else ORANGE if key == "Lapar" else Color("9fd48a")
		var bar := HudMeter.new(Color("0d2420"), ink, 7)
		bar.value = 50
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		_bars[key] = bar
	_hud.add_child(card)
	explore = card


func _build_clock() -> void:
	clock_pill = _panel()
	clock_pill.name = "ExploreClock"
	clock_pill.minimum_size_changed.connect(clock_pill.reset_size, CONNECT_DEFERRED)
	clock_label = _hud._label("", 19)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	clock_pill.add_child(box)
	box.add_child(clock_label)
	promise_label = _hud._label("", 16, ORANGE)
	promise_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	promise_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	promise_label.hide()
	box.add_child(promise_label)
	_hud.add_child(clock_pill)


func _build_interact() -> void:
	interact = _panel()
	interact.name = "InteractOverlay"
	interact.set_anchors_preset(Control.PRESET_TOP_LEFT)
	interact.visible = false
	# Tinggi awal tombol yang belum mendapat lebar dari VBox bisa
	# sebesar satu baris per huruf. Susutkan lagi setelah tata letak.
	interact.minimum_size_changed.connect(interact.reset_size, CONNECT_DEFERRED)
	interact_box = VBoxContainer.new()
	interact_box.add_theme_constant_override("separation", 6)
	interact.add_child(interact_box)
	interact_title = _hud._label("", 19, TEAL)
	interact_title.custom_minimum_size.y = 26
	interact_title.clip_text = false
	interact_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interact_box.add_child(interact_title)
	_stock = _hud._label("", 16)
	_stock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stock.hide()
	interact_box.add_child(_stock)
	_hud.add_child(interact)


func set_condition(hunger: float, fatigue: float, health: float) -> void:
	_bars["Badan"].value = health
	_bars["Lapar"].value = hunger
	_bars["Lelah"].value = fatigue


func set_clock(text: String) -> void:
	clock_label.text = text


func set_promise(text: String) -> void:
	if promise_label.text == text:
		return
	promise_label.text = text
	promise_label.visible = text != ""


func layout(vp: Vector2, safe: Vector4, zoom: float) -> void:
	var portrait := zoom > 1.0
	# Render glyphs at their final size, without scaling the text texture.
	for label in _condition_labels:
		label.add_theme_font_size_override("font_size", 40 if portrait else 22)
		label.custom_minimum_size.x = 124 if portrait else 68
	for bar in _bars.values():
		bar.custom_minimum_size.y = 22 if portrait else 12
	explore.position = Vector2(20 + safe.x, 20 + safe.y)
	explore.custom_minimum_size.x = 214 * zoom
	explore.reset_size()
	clock_label.add_theme_font_size_override("font_size", 34 if portrait else 19)
	clock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	promise_label.add_theme_font_size_override("font_size", 28 if portrait else 16)
	var left := (vp.x - 330) * 0.5
	var width := 330.0
	if portrait:
		left = explore.get_global_rect().end.x + 16
		width = vp.x - safe.z - 24 - 164 * zoom - 16 - left
	clock_pill.custom_minimum_size = Vector2(width, 48)
	clock_pill.size = Vector2(width, 48)
	clock_pill.position = Vector2(left, 20 + safe.y)
	if interact.scale.x != zoom:
		interact.scale = Vector2.ONE * zoom
		for button in _buttons:
			var base := 64 if button.disabled else 52
			button.custom_minimum_size.y = _button_height(base if button.has_meta("action") else 48)
	var w := minf(vp.x * 0.22, 300.0 * ui_scale)
	interact.custom_minimum_size = Vector2(w, 0)
	interact.size = Vector2(w, 0)
	interact.position = Vector2(vp.x - safe.z - w * zoom - 16, _hud._top_row.get_global_rect().end.y + 12)


func _button_height(base: int) -> int:
	return 76 if interact.scale.x > 1.0 else base


func set_visible_explore(v: bool) -> void:
	explore.visible = v
	clock_pill.visible = v


## Saat berkenalan cukup tampilkan nama dan pekerjaan. Pilihan lengkap
## tetap ada lewat Jeda → Semua fitur → Sasaran.
func refresh_interact(kind: String, label_text: String, previews: Dictionary, modal: bool, dewa: bool) -> void:
	interact.visible = not modal and not dewa and not _hud._work_panel.visible and kind not in ["lahan", "struktur"]
	if not interact.visible:
		_signature = ""
		return
	var primary_id: String = _hud._primary_action()
	var brief: bool = kind == "warga" and (_hud.first_greeting or _hud.finding_wage or primary_id == "makan")
	var ids: Array = []
	if kind == "warga":
		if not brief:
			for id in ["janji-pangan", "beri-makanan", "bantu", "ambil-makanan"]:
				if id != primary_id and previews.get(id, {}).get("ok", false):
					ids.append(id)
					break
	else:
		ids = HudData.CONTEXTS[kind][2].filter(func(id): return id != primary_id).slice(0, 3)
	# Hanya bangun ulang jika susunan atau warna tombol berubah.
	# Posisi warga, isi tas dan jeda berubah selama panel terbuka.
	var sig := kind + str(ids) + str(brief) + primary_id
	_stock.visible = (kind == "pasar" and _hud.market_stock != "") \
		or (kind == "warga" and _hud.person_note != "")
	if _stock.visible:
		_stock.text = _hud.market_stock if kind == "pasar" else _hud.person_note
		_stock.add_theme_font_size_override("font_size", int(16 * ui_scale))
	for id in ids:
		var p: Dictionary = previews.get(id, {})
		sig += str(p.get("danger", false)) + str(p.get("market_wood", 0))
	var rebuild := sig != _signature
	_signature = sig
	interact_title.text = label_text
	if rebuild:
		for b in _buttons:
			b.hide()
			b.queue_free()
		_buttons.clear()
	for i in ids.size():
		var id: String = ids[i]
		var info: Array = HudData.VERBS[id]
		var prev: Dictionary = previews.get(id, {})
		var ok := bool(prev.get("ok", false))
		var danger := HudData.requires_hold(id) or bool(prev.get("danger", false))
		var text := String(prev.get("label", info[0])) + "\n" + String(prev.get("cost", info[2]))
		if kind == "pasar":
			text = _market_action(id, prev, ok, danger)
		elif id == "janji-pangan":
			text = "Janji Seporsi · 5 mnt\n" + String(prev.get("desc_short", "1 pangan dalam 6 jam · ingkar diingat"))
		if id in ["bantu", "tidur", "hancurkan", "ambil-makanan", "buru", "ritual", "pompa", "beri-makhluk", "sembah"]:
			danger = false
			text = "Lihat upah" if id == "bantu" else "Lihat " + String(info[0])
			if ok and id == "bantu":
				text += " · " + String(prev.get("wage_short", "")).trim_prefix("upah ")
		elif danger:
			text = "Tahan · " + text
		if not ok and kind != "pasar":
			var reason := String(prev.get("reason", "Belum siap"))
			if reason.contains("terlalu jauh sekarang"):
				reason = "Terlalu jauh, dekati lagi"
			text += "\n" + reason
		var height := _button_height(64 if not ok else 52)
		if not rebuild:
			var existing: Button = _buttons[i]
			existing.set_meta("preview", prev)
			if existing.text != text or existing.disabled == ok:
				existing.text = text
				existing.disabled = not ok
				existing.custom_minimum_size.y = height
			continue
		var tone := "danger" if danger else "teal" if id == ids[0] else ""
		if id == "jual-pangan" and prev.get("market_wood", 0) == 2:
			tone = "orange"
		var b: Button = _hud.wood_button(text, 0, height, tone)
		b.size.x = maxf(1, interact.size.x - 18)
		b.disabled = not ok
		b.clip_text = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", maxi(13, roundi(15 * ui_scale)))
		b.set_meta("action", id)
		b.set_meta("preview", prev)
		b.set_meta("hud_danger", danger)
		_hud.bind_action(b, _commit.bind(b), danger)
		interact_box.add_child(b)
		_buttons.append(b)
	if not rebuild:
		return
	if brief or (kind != "warga" and primary_id in HudData.CONTEXTS[kind][2] and ids.size() + 1 == HudData.CONTEXTS[kind][2].size()):
		return
	var more: Button = _hud.wood_button("Lainnya", 0, 48)
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more.custom_minimum_size = Vector2(0, _button_height(48))
	more.pressed.connect(_hud.open_target)
	interact_box.add_child(more)
	_buttons.append(more)


func _market_action(id: String, prev: Dictionary, ok: bool, danger: bool) -> String:
	var title: String = HudData.VERBS[id][0]
	var cost: String = prev.get("cost", "")
	if id in ["beli-pangan", "jual-pangan"]:
		if not ok:
			return "%s\n%s\n%s" % [title, cost, prev.get("reason", "Belum siap")]
		if danger or prev.get("market_help", 0) > 0 or prev.get("market_wood", 0) == 2:
			return "%s\n%s\n%s" % [title, cost, prev.desc_short]
		return "%s · %d mnt\n%s" % [title, prev.get("cost_minutes", 10), cost]
	if not ok:
		var reason: String = prev.get("reason", "Belum siap")
		if reason.contains("terlalu jauh"):
			reason = "Dekati lapak dulu"
		return title + "\n" + reason
	if id == "bantu":
		return title + " · " + cost + "\n" + String(prev.get("wage_short", ""))
	return "Hancurkan lapak\n" + cost


func _commit(b: Button) -> void:
	if b.disabled:
		return
	var prev: Dictionary = b.get_meta("preview")
	if not bool(prev.get("ok", false)):
		return
	var id: String = b.get_meta("action")
	if id not in ["bicara", "makan", "beri-makanan", "janji-pangan", "beli-pangan", "jual-pangan"]:
		_hud.open_target(id)
		return
	_hud.game_action.emit(id, int(prev.get("person_id", -1)),
		int(prev.get("building_id", -1)), String(prev.get("village", "")))
