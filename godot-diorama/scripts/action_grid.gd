extends RefCounted
## Kartu aksi dengan lencana digambar dari bentuk dasar, tanpa emoji.
## Isi diperbarui pada kartu yang sama, termasuk saat syarat berubah.

const HudPress = preload("res://scripts/hud_press.gd")

const CREAM := Color(0.953, 0.898, 0.765)
const GOLD_DIM := Color(0.804, 0.733, 0.573)
const TEAL_LIGHT := Color(0.561, 0.910, 0.847)
const DANGER := Color(1.0, 0.702, 0.639)

const ICONS := {
	"janji-pangan": "promise",
	"bicara": "talk", "beri-makanan": "give", "ambil-makanan": "take",
	"beri-kayu": "give", "ambil-kayu": "take", "bantu": "work",
	"beli-pangan": "buy", "jual-pangan": "sell",
	"luruskan": "rumor", "mengaku": "identity", "pukul": "hit",
	"bohong": "lie", "rayu": "charm", "ancam": "threat",
	"urunan-pesta": "party", "ambil-jatah": "food",
	"abaikan-pesta": "ignore", "minta-rawat": "heal",
	"ajak-ikut": "follow", "minta-bekal": "food",
	"titip-penerus": "heir", "makan": "eat", "tidur": "sleep",
	"kuasa": "weather", "ritual": "ritual", "sembuh": "heal",
	"ramal": "fortune", "uap": "steam", "sembah": "worship",
	"beri-makhluk": "creature", "buru": "hunt", "pompa": "pump",
	"hancurkan": "destroy", "tanah-naik": "earth_up",
	"tanah-turun": "earth_down", "bangun-pagar": "fence",
	"bangun-peti": "chest", "bangun-pohon": "tree",
	"bangun-rumah": "house", "bangun-alat": "tool",
	"bangun-gudang": "warehouse", "bangun-menara": "tower",
	"bangun-tembok": "wall", "bangun-mesin": "machine",
	"bangun-tambang": "mine",
}

## Label pendek sel. Nama sasaran lengkap ada di judul sheet
## dan deskripsi, sel cukup kata kerjanya.
const SHORT := {
	"janji-pangan": "Janji Seporsi",
	"bantu": "Bantu Kerja", "ritual": "Ritual", "ramal": "Ramal",
	"sembuh": "Rawat Sakit", "pompa": "Pompa", "tidur": "Tidur",
	"beri-makanan": "Beri Pangan", "ambil-makanan": "Ambil Pangan",
	"beri-kayu": "Beri Kayu", "ambil-kayu": "Ambil Kayu",
	"luruskan": "Luruskan Rumor", "mengaku": "Mengaku",
	"minta-rawat": "Minta Dirawat", "ajak-ikut": "Ajak Ikut",
	"minta-bekal": "Minta Bekal", "titip-penerus": "Titip Penerus",
	"beri-makhluk": "Beri Makan", "sembah": "Sembah",
	"buru": "Buru", "uap": "Senjata Uap", "kuasa": "Ubah Cuaca",
	"bangun-pagar": "Pagar", "bangun-peti": "Peti",
	"bangun-pohon": "Tanam Pohon", "bangun-rumah": "Rumah",
	"bangun-alat": "Alat", "bangun-gudang": "Gudang",
	"bangun-menara": "Menara", "bangun-tembok": "Tembok",
	"bangun-mesin": "Mesin Uap", "bangun-tambang": "Tambang",
	"pukul": "Pukul", "bicara": "Bicara", "makan": "Makan",
	"bohong": "Bohong", "rayu": "Rayu", "ancam": "Ancam",
	"urunan-pesta": "Urunan Pesta", "ambil-jatah": "Ambil Jatah",
	"abaikan-pesta": "Abaikan Pesta",
	"tanah-naik": "Tanah Naik", "tanah-turun": "Tanah Turun",
}


class IconBadge:
	extends Control
	var kind := "talk"
	var accent := Color(0.561, 0.910, 0.847)
	func _init(kind_v: String, accent_v: Color) -> void:
		kind = kind_v
		accent = accent_v
		custom_minimum_size = Vector2(0, 46)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		var r := minf(size.y * 0.46, 22.0)
		draw_circle(c, r, Color(0.10, 0.16, 0.15, 0.92))
		draw_arc(c, r, 0, TAU, 48, accent, 2.0, true)
		var s := r / 26.0
		var a := accent
		var cream := Color(0.953, 0.898, 0.765)
		var wood := Color(0.72, 0.52, 0.32)
		var green := Color(0.42, 0.78, 0.42)
		var red := Color(0.92, 0.45, 0.38)
		var gold := Color(0.95, 0.78, 0.38)
		match kind:
			"promise":
				# Bekal dengan simpul janji: mangkuk dan pita, bukan ikon quest.
				draw_arc(c + Vector2(0, 2) * s, 12 * s, 0, PI, 24, cream, 4 * s)
				draw_line(c + Vector2(-14, 2) * s, c + Vector2(14, 2) * s, cream, 3 * s)
				draw_line(c + Vector2(0, -16) * s, c + Vector2(0, 0) * s, gold, 3 * s)
				draw_polyline(PackedVector2Array([c + Vector2(-10, -16) * s,
					c + Vector2(0, -9) * s, c + Vector2(10, -16) * s,
					c + Vector2(0, -16) * s, c + Vector2(-10, -16) * s]), gold, 2 * s)
			"tree":
				draw_rect(Rect2(c + Vector2(-3, 2) * s, Vector2(6, 16) * s), wood)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -20) * s, c + Vector2(13, 4) * s,
					c + Vector2(-13, 4) * s]), green)
			"house", "warehouse":
				draw_rect(Rect2(c + Vector2(-12, -2) * s,
					Vector2(24, 16) * s), cream)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -17) * s, c + Vector2(15, -2) * s,
					c + Vector2(-15, -2) * s]), red)
				draw_rect(Rect2(c + Vector2(-4, 4) * s,
					Vector2(8, 10) * s), wood)
			"tower":
				draw_rect(Rect2(c + Vector2(-8, -6) * s,
					Vector2(16, 22) * s), cream)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -20) * s, c + Vector2(12, -6) * s,
					c + Vector2(-12, -6) * s]), a)
			"fence":
				for dx in [-13.0, -4.5, 4.5, 13.0]:
					draw_rect(Rect2(c + Vector2(dx - 2, -14) * s,
						Vector2(4, 28) * s), wood)
				draw_rect(Rect2(c + Vector2(-16, -8) * s,
					Vector2(32, 4) * s), wood.darkened(0.15))
				draw_rect(Rect2(c + Vector2(-16, 5) * s,
					Vector2(32, 4) * s), wood.darkened(0.15))
			"chest":
				draw_rect(Rect2(c + Vector2(-15, -6) * s,
					Vector2(30, 18) * s), wood)
				draw_rect(Rect2(c + Vector2(-16, -14) * s,
					Vector2(32, 9) * s), wood.darkened(0.2))
				draw_rect(Rect2(c + Vector2(-3, -5) * s,
					Vector2(6, 9) * s), gold)
			"wall":
				for row in 3:
					for col in 3:
						var off := Vector2(-16 + col * 11
							+ (5 if row % 2 else 0), -13 + row * 9)
						draw_rect(Rect2(c + off * s,
							Vector2(10, 8) * s), cream.darkened(0.12))
			"machine", "tool", "steam", "pump":
				for i in 8:
					var ang := float(i) * TAU / 8.0
					draw_line(c + Vector2(cos(ang), sin(ang)) * 10 * s,
						c + Vector2(cos(ang), sin(ang)) * 17 * s,
						gold, 5.0 * s)
				draw_circle(c, 10 * s, gold)
				draw_circle(c, 4.5 * s, Color(0.12, 0.10, 0.08))
			"mine":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -18) * s, c + Vector2(18, 14) * s,
					c + Vector2(-18, 14) * s]), cream.darkened(0.25))
				draw_circle(c + Vector2(0, 12) * s, 7 * s,
					Color(0.10, 0.08, 0.07))
				draw_rect(Rect2(c + Vector2(-7, 12) * s,
					Vector2(14, 4) * s), Color(0.10, 0.08, 0.07))
			"buy", "sell":
				# Pangan dan ikatan kayu berpindah berlawanan arah.
				var d := 1.0 if kind == "buy" else -1.0
				draw_circle(c + Vector2(10 * d, -8) * s, 6.5 * s, red)
				draw_line(c + Vector2(10 * d, -12) * s,
					c + Vector2(14 * d, -18) * s, green, 4 * s)
				draw_rect(Rect2(c + Vector2(-10 * d - 7, 5) * s,
					Vector2(14, 9) * s), wood)
				draw_line(c + Vector2(-10 * d, 4) * s,
					c + Vector2(-10 * d, 15) * s, gold, 3 * s)
				for side in [-1, 1]:
					var p: Vector2 = c + Vector2(14 * d, 9) * s * side
					draw_line(p, p - Vector2(14 * d, 0) * s * side, cream, 3 * s)
					draw_polyline(PackedVector2Array([
						p - Vector2(5 * d, -5) * s * side, p,
						p - Vector2(5 * d, 5) * s * side]), cream, 3 * s)
			"food", "eat":
				draw_circle(c + Vector2(0, 4) * s, 12 * s, red)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -8) * s, c + Vector2(11, -16) * s,
					c + Vector2(12, -5) * s]), green)
				draw_line(c + Vector2(0, -7) * s,
					c + Vector2(2, -14) * s, wood, 3.0 * s)
			"talk", "rumor", "lie":
				draw_rect(Rect2(c + Vector2(-15, -13) * s,
					Vector2(30, 20) * s), cream)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-6, 7) * s, c + Vector2(4, 7) * s,
					c + Vector2(-6, 16) * s]), cream)
				for dx in [-8.0, 0.0, 8.0]:
					draw_circle(c + Vector2(dx, -3) * s, 2.6 * s, a)
			"give", "take":
				var dir := 1.0 if kind == "give" else -1.0
				draw_line(c + Vector2(-13 * dir, 0) * s,
					c + Vector2(9 * dir, 0) * s, a, 5.0 * s)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(17 * dir, 0) * s,
					c + Vector2(7 * dir, -8) * s,
					c + Vector2(7 * dir, 8) * s]), a)
				draw_circle(c + Vector2(-14 * dir, -11) * s, 5 * s, gold)
			"work":
				draw_line(c + Vector2(-12, 14) * s,
					c + Vector2(6, -6) * s, wood, 6.0 * s)
				draw_rect(Rect2(c + Vector2(-2, -16) * s,
					Vector2(18, 9) * s), cream.darkened(0.1))
			"hit", "destroy":
				for ang in [0.0, PI / 2.0, PI / 4.0, -PI / 4.0]:
					var d := Vector2(cos(ang), sin(ang))
					draw_line(c - d * 15 * s, c + d * 15 * s,
						red if kind == "destroy" else gold, 4.5 * s)
				draw_circle(c, 5 * s, cream)
			"threat":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -17) * s, c + Vector2(16, 13) * s,
					c + Vector2(-16, 13) * s]), gold)
				draw_line(c + Vector2(0, -7) * s, c + Vector2(0, 4) * s,
					Color(0.15, 0.10, 0.05), 4.0 * s)
				draw_circle(c + Vector2(0, 9) * s, 2.4 * s,
					Color(0.15, 0.10, 0.05))
			"charm":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, 15) * s, c + Vector2(-15, -2) * s,
					c + Vector2(-8, -13) * s, c + Vector2(0, -6) * s,
					c + Vector2(8, -13) * s, c + Vector2(15, -2) * s]),
					Color(0.94, 0.50, 0.58))
			"party":
				draw_line(c + Vector2(-16, -12) * s,
					c + Vector2(16, -12) * s, cream, 2.5 * s)
				var cols := [red, gold, a, green]
				for i in 4:
					var x := -14.0 + float(i) * 8.0
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(x, -12) * s,
						c + Vector2(x + 7, -12) * s,
						c + Vector2(x + 3.5, 0) * s]), cols[i])
				draw_circle(c + Vector2(0, 10) * s, 6 * s, gold)
			"ignore":
				draw_arc(c, 14 * s, 0, TAU, 36, cream, 4.0 * s)
				draw_line(c + Vector2(-10, 10) * s,
					c + Vector2(10, -10) * s, red, 4.0 * s)
			"heal":
				draw_rect(Rect2(c + Vector2(-5, -16) * s,
					Vector2(10, 32) * s), a)
				draw_rect(Rect2(c + Vector2(-16, -5) * s,
					Vector2(32, 10) * s), a)
			"identity", "follow":
				draw_circle(c + Vector2(-6, -8) * s, 7 * s, cream)
				draw_circle(c + Vector2(-6, 10) * s, 10 * s, a)
				if kind == "follow":
					draw_circle(c + Vector2(10, -4) * s, 6 * s, gold)
					draw_circle(c + Vector2(10, 11) * s, 8 * s,
						gold.darkened(0.15))
			"heir":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-16, 10) * s, c + Vector2(-16, -8) * s,
					c + Vector2(-6, 2) * s, c + Vector2(0, -14) * s,
					c + Vector2(6, 2) * s, c + Vector2(16, -8) * s,
					c + Vector2(16, 10) * s]), gold)
			"sleep", "worship":
				draw_circle(c, 14 * s, gold)
				draw_circle(c + Vector2(7, -5) * s, 12 * s,
					Color(0.10, 0.16, 0.15, 1.0))
				draw_circle(c + Vector2(12, 8) * s, 2.6 * s, cream)
			"weather":
				draw_circle(c + Vector2(-6, -6) * s, 9 * s, gold)
				for i in 8:
					var ang := float(i) * TAU / 8.0
					var base := c + Vector2(-6, -6) * s
					draw_line(base + Vector2(cos(ang), sin(ang)) * 11 * s,
						base + Vector2(cos(ang), sin(ang)) * 15 * s,
						gold, 3.0 * s)
				draw_circle(c + Vector2(6, 8) * s, 9 * s, cream)
				draw_circle(c + Vector2(14, 10) * s, 7 * s, cream)
			"ritual":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -18) * s, c + Vector2(10, 2) * s,
					c + Vector2(6, 14) * s, c + Vector2(-6, 14) * s,
					c + Vector2(-10, 2) * s]), Color(0.95, 0.55, 0.25))
				draw_circle(c + Vector2(0, 7) * s, 5 * s, gold)
			"fortune":
				var pts := PackedVector2Array()
				for i in 10:
					var ang := -PI / 2.0 + float(i) * PI / 5.0
					var rr := (16.0 if i % 2 == 0 else 7.0) * s
					pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
				draw_colored_polygon(pts, gold)
			"creature":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-14, -8) * s, c + Vector2(-18, -18) * s,
					c + Vector2(-6, -13) * s]), cream)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(14, -8) * s, c + Vector2(18, -18) * s,
					c + Vector2(6, -13) * s]), cream)
				draw_circle(c, 14 * s, green.darkened(0.1))
				draw_circle(c, 7 * s, cream)
				draw_circle(c, 3.5 * s, Color(0.10, 0.10, 0.10))
			"hunt":
				draw_arc(c, 15 * s, 0, TAU, 36, red, 3.5 * s)
				draw_arc(c, 9 * s, 0, TAU, 32, cream, 3.0 * s)
				draw_circle(c, 3.5 * s, red)
			"earth_up", "earth_down":
				var dir := -1.0 if kind == "earth_up" else 1.0
				draw_rect(Rect2(c + Vector2(-16, 10) * s,
					Vector2(32, 6) * s), wood)
				draw_line(c + Vector2(0, -dir * 12) * s,
					c + Vector2(0, dir * 4) * s, a, 5.0 * s)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, dir * 12) * s,
					c + Vector2(-8, dir * 2) * s,
					c + Vector2(8, dir * 2) * s]), a)
			_:
				draw_circle(c, 9 * s, a)


static func accent_for(action: String, danger: bool, ok: bool) -> Color:
	if not ok:
		return Color(0.62, 0.58, 0.50)
	if danger:
		return Color(1.0, 0.67, 0.55)
	if action.begins_with("bangun-") or action.begins_with("tanah-"):
		return Color(1.0, 0.71, 0.38)
	if action in ["kuasa", "ritual", "ramal", "sembah", "sembuh"]:
		return TEAL_LIGHT
	return Color(0.65, 0.85, 0.62)


static func short_label(action: String, preview_label: String,
		fallback: String) -> String:
	if action in ["hancurkan", "uap", "sembuh"] and preview_label != "":
		return preview_label
	if action == "pompa" and preview_label != "":
		return "Matikan Pompa" if preview_label.begins_with("Matikan") \
			else "Nyalakan Pompa"
	if SHORT.has(action):
		return String(SHORT[action])
	if preview_label != "" and preview_label.length() <= 18:
		return preview_label
	return fallback


## Bentuk dan ukuran tetap supaya biaya atau alasan yang berubah tidak
## memindahkan target sentuh. Hanya judul dan isi menyesuaikan huruf.
class ActionCell:
	extends Button
	var badge: IconBadge
	var heading: Label
	var detail: Label
	var price: Label
	var mark: Label
	var _danger: bool
	var _hold_text := ("Tahan %.1f dtk" % (HudPress.HOLD_MS / 1000.0)).replace(".", ",")

	func show_release(ready: bool) -> void:
		mark.text = "Lepas" if ready else _hold_text

	func _init(action: String, danger: bool) -> void:
		set_meta("action", action)
		_danger = danger
		custom_minimum_size = Vector2(0, 112)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_NONE
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_set_colors(action, danger)

		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 14
		box.offset_right = -14
		box.offset_top = 8
		box.offset_bottom = -12
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)

		heading = _line(box, 18)
		heading.custom_minimum_size.y = 28
		var indent := StyleBoxEmpty.new()
		indent.content_margin_left = 44
		heading.add_theme_stylebox_override("normal", indent)
		badge = IconBadge.new(String(ICONS[action]), TEAL_LIGHT)
		badge.custom_minimum_size = Vector2(36, 36)
		badge.size = Vector2(36, 36)
		badge.position = Vector2(12, 8)
		add_child(badge)

		detail = _line(box, 13)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var footer := HBoxContainer.new()
		footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(footer)
		price = _line(footer, 18)
		price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mark = _line(footer, 18)
		mark.clip_text = false
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		resized.connect(_fit_text)

	func _set_colors(action: String, danger: bool) -> void:
		var normal := StyleBoxFlat.new()
		var workshop := action.begins_with("bangun-") or action.begins_with("tanah-")
		normal.bg_color = Color("#66372c") if danger else (
			Color("#674025") if workshop else Color("#214c46"))
		normal.border_color = Color("#d38264") if danger else (
			Color("#d9914e") if workshop else Color("#6aa597"))
		normal.set_border_width_all(1)
		normal.border_width_bottom = 4
		normal.set_corner_radius_all(12)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = normal.bg_color.lightened(0.07)
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = normal.bg_color.lightened(0.13)
		pressed.border_color = CREAM
		var unavailable := normal.duplicate() as StyleBoxFlat
		unavailable.bg_color = Color("#342d27")
		unavailable.border_color = Color("#655448")
		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", pressed)
		add_theme_stylebox_override("disabled", unavailable)

	func _line(parent: Container, font_size: int) -> Label:
		var lab := Label.new()
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.add_theme_font_size_override("font_size", font_size)
		lab.add_theme_constant_override("line_spacing", 0)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.clip_text = true
		parent.add_child(lab)
		return lab

	func _fit_text() -> void:
		if not is_node_ready() or size.x < 120:
			return
		var font := heading.get_theme_font("font")
		var heading_size := 18
		while heading_size > 12 and font.get_string_size(heading.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, heading_size).x > size.x - 74:
			heading_size -= 1
		heading.add_theme_font_size_override("font_size", heading_size)
		# Harga barter dan tanda tahan harus terbaca bersamaan.
		var footer_size := 18
		while footer_size > 12 and font.get_string_size(price.text + "  " + mark.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, footer_size).x > size.x - 30:
			footer_size -= 1
		price.add_theme_font_size_override("font_size", footer_size)
		mark.add_theme_font_size_override("font_size", footer_size)
		var detail_size := 16 if size.y >= 140 else 13
		# Teks, lis, judul dan harga berbagi ruang vertikal yang tetap.
		var available := size.y - 68 - price.get_combined_minimum_size().y
		while detail_size > 11 and font.get_multiline_string_size(detail.text,
				HORIZONTAL_ALIGNMENT_LEFT, size.x - 30, detail_size).y > available:
			detail_size -= 1
		detail.add_theme_font_size_override("font_size", detail_size)

	func display(title: String, desc: String, cost: String, ok: bool,
			accent: Color, danger: bool) -> void:
		# Pembelian yang mengancam pesta berubah warna dan wajib ditahan.
		if _danger != danger:
			_danger = danger
			_set_colors(get_meta("action"), danger)
		disabled = not ok
		heading.text = title
		heading.add_theme_color_override("font_color",
			CREAM if ok else Color("#cbbda4"))
		detail.text = desc
		detail.add_theme_color_override("font_color",
			Color("#ffefd1") if ok else Color("#edd4b0"))
		price.text = cost
		price.add_theme_color_override("font_color", accent if ok else GOLD_DIM)
		mark.text = (_hold_text if danger else "") if ok else "Belum"
		mark.add_theme_color_override("font_color", DANGER if ok else GOLD_DIM)
		badge.accent = accent
		badge.modulate = Color.WHITE if ok else Color(0.68, 0.68, 0.68)
		badge.queue_redraw()
		_fit_text()


static func make_cell(action: String, danger: bool) -> ActionCell:
	return ActionCell.new(action, danger)
