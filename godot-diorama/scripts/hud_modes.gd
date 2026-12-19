extends RefCounted
## Empat mode HUD: Eksplorasi, Interaksi, Bangun, Kuasa.
## Struktur mockup Astra, isi hanya fitur yang sudah ada.

const HudData = preload("res://scripts/hud_data.gd")
const TEAL := Color("75ebce")
const ORANGE := Color("ffb770")
const RED := Color("ff8a7a")

var explore: PanelContainer
var clock_pill: PanelContainer
var clock_label: Label
var shortcuts: VBoxContainer
var interact: PanelContainer
var interact_title: Label
var interact_box: VBoxContainer
var _hud
var _bars: Dictionary = {}
var _buttons: Array = []
var _signature := ""
var ui_scale := 1.0


func build(hud) -> void:
	_hud = hud
	_build_explore()
	_build_clock()
	_build_shortcuts()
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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	for key in ["Badan", "Lapar", "Lelah"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lab: Label = _hud._label(key, 16)
		lab.custom_minimum_size.x = 52
		row.add_child(lab)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = 50
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(118, 14)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("0d2420")
		bg.set_corner_radius_all(7)
		bar.add_theme_stylebox_override("background", bg)
		var fill := StyleBoxFlat.new()
		fill.bg_color = TEAL if key == "Badan" else ORANGE if key == "Lapar" else Color("9fd48a")
		fill.set_corner_radius_all(7)
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
		_bars[key] = bar
		box.add_child(row)
	_hud.add_child(card)
	explore = card


func _build_clock() -> void:
	clock_pill = _panel()
	clock_pill.name = "ExploreClock"
	clock_label = _hud._label("", 19)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_pill.add_child(clock_label)
	_hud.add_child(clock_pill)


func _build_shortcuts() -> void:
	shortcuts = VBoxContainer.new()
	shortcuts.name = "ModeShortcuts"
	shortcuts.add_theme_constant_override("separation", 8)
	for item in [["Bangun", "orange"], ["Kuasa", "teal"], ["Kronik", ""]]:
		var b: Button = _hud.wood_button(item[0], 132, 52, item[1])
		b.pressed.connect(_hud._choose_menu.bind(item[0]))
		shortcuts.add_child(b)
	_hud.add_child(shortcuts)


func _build_interact() -> void:
	interact = _panel()
	interact.name = "InteractOverlay"
	interact.set_anchors_preset(Control.PRESET_TOP_LEFT)
	interact.visible = false
	interact_box = VBoxContainer.new()
	interact_box.add_theme_constant_override("separation", 6)
	interact.add_child(interact_box)
	interact_title = _hud._label("", 19, TEAL)
	interact_title.custom_minimum_size.y = 26
	interact_title.clip_text = false
	interact_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interact_box.add_child(interact_title)
	_hud.add_child(interact)


func set_condition(hunger: float, fatigue: float, health: float) -> void:
	_bars["Badan"].value = health
	_bars["Lapar"].value = hunger
	_bars["Lelah"].value = fatigue


func set_clock(text: String) -> void:
	clock_label.text = text


func layout(vp: Vector2, safe: Vector4) -> void:
	explore.position = Vector2(20 + safe.x, 20 + safe.y)
	explore.size = Vector2(214, 86)
	clock_pill.size = Vector2(330, 48)
	clock_pill.position = Vector2((vp.x - 330) * 0.5, 20 + safe.y)
	shortcuts.position = Vector2(vp.x - safe.z - 158, 104 + safe.y)
	shortcuts.size = Vector2(132, 172)
	var w := minf(vp.x * 0.22, 300.0) * ui_scale
	interact.custom_minimum_size = Vector2(w, 0)
	interact.size = Vector2(w, 400)
	interact.position = Vector2(vp.x - safe.z - w - 16, 88 + safe.y)
	interact.offset_bottom = interact.offset_top + 400


func set_visible_explore(v: bool) -> void:
	explore.visible = v
	clock_pill.visible = v
	shortcuts.visible = v and not interact.visible


## Interaksi: empat aksi pertama konteks, Lainnya ke lembar penuh.
func refresh_interact(kind: String, label_text: String, previews: Dictionary, modal: bool, dewa: bool) -> void:
	var show := not modal and not dewa and kind != "lahan"
	interact.visible = show
	shortcuts.visible = not modal and not dewa and not show
	if not show:
		_signature = ""
		return
	var ids: Array = ["bicara", "bantu", "beri-makanan", "ambil-makanan"] if kind == "warga" else HudData.CONTEXTS[kind][2].slice(0, 4)
	var sig := kind + label_text + str(ids)
	for id in ids:
		var p: Dictionary = previews.get(id, {})
		sig += id + str(p)
	if sig == _signature:
		return
	_signature = sig
	interact_title.text = label_text
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	for id in ids:
		var info: Array = HudData.VERBS[id]
		var prev: Dictionary = previews.get(id, {})
		var ok := bool(prev.get("ok", false))
		var danger := HudData.requires_hold(id) or bool(prev.get("danger", false))
		var text := String(prev.get("label", info[0])) + "\n" + String(prev.get("cost", info[2]))
		if danger:
			text = "Tahan · " + text
		if not ok:
			text += "\n" + String(prev.get("reason", "Belum siap"))
		var b: Button = _hud.wood_button(text, 0, 64 if not ok else 52, "red" if danger else "teal" if id == ids[0] else "")
		b.disabled = not ok
		b.clip_text = false
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 64 if not ok else 52)
		b.add_theme_font_size_override("font_size", int(14 * ui_scale))
		b.set_meta("action", id)
		b.set_meta("preview", prev)
		b.set_meta("hud_danger", danger)
		_hud.bind_action(b, _commit.bind(b), danger)
		interact_box.add_child(b)
		_buttons.append(b)
	if HudData.CONTEXTS[kind][2].size() <= ids.size() and kind != "warga":
		return
	var more: Button = _hud.wood_button("Lainnya", 0, 48)
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more.custom_minimum_size = Vector2(0, 48)
	more.pressed.connect(_hud.open_target)
	interact_box.add_child(more)
	_buttons.append(more)


func _commit(b: Button) -> void:
	if b.disabled:
		return
	var prev: Dictionary = b.get_meta("preview")
	if not bool(prev.get("ok", false)):
		return
	_hud.game_action.emit(String(b.get_meta("action")), int(prev.get("person_id", -1)),
		int(prev.get("building_id", -1)), String(prev.get("village", "")))
