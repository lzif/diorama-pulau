extends SceneTree
## Uji logika joystick floating, empat arah gerak termasuk mundur,
## dan validasi footprint layout desa. Jalankan:
## godot --headless --path . --script res://tests/test_input.gd

const HudScript = preload("res://scripts/hud.gd")
const PlayerScript = preload("res://scripts/player.gd")
const WorldBuilder = preload("res://scripts/world_builder.gd")
const NpcScript = preload("res://scripts/npc.gd")
const MainScript = preload("res://scripts/main.gd")

var _failures := 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("PASS: ", label, " ", detail)
	else:
		_failures += 1
		print("FAIL: ", label, " ", detail)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	_test_joystick_vectors()
	_test_movement_directions()
	_test_anim_sync_and_tick_rate()
	await _test_floating_origin()
	await _test_contextual_ui()
	_test_layout()
	if _failures == 0:
		print("ALL TESTS PASS")
	else:
		print("TESTS FAILED: ", _failures)
	quit(1 if _failures > 0 else 0)


func _test_joystick_vectors() -> void:
	var origin := Vector2(200, 500)
	var up := HudScript.joystick_vector_from(origin, origin + Vector2(0, -62))
	var down := HudScript.joystick_vector_from(origin, origin + Vector2(0, 62))
	var left := HudScript.joystick_vector_from(origin, origin + Vector2(-62, 0))
	var right := HudScript.joystick_vector_from(origin, origin + Vector2(62, 0))
	_check("analog atas", up.is_equal_approx(Vector2(0, -1)), str(up))
	_check("analog bawah mundur", down.is_equal_approx(Vector2(0, 1)), str(down))
	_check("analog kiri", left.is_equal_approx(Vector2(-1, 0)), str(left))
	_check("analog kanan", right.is_equal_approx(Vector2(1, 0)), str(right))
	var far_down := HudScript.joystick_vector_from(origin, origin + Vector2(0, 400))
	_check("analog bawah jauh ter-clamp", far_down.is_equal_approx(Vector2(0, 1)),
		str(far_down))
	var dead := HudScript.joystick_vector_from(origin, origin + Vector2(3, 3))
	_check("deadzone", dead == Vector2.ZERO, str(dead))


func _test_movement_directions() -> void:
	# Yaw 0: kamera di selatan target, maju = -Z, mundur = +Z.
	var fwd := PlayerScript.input_to_wish(Vector2(0, -1), 0.0)
	var back := PlayerScript.input_to_wish(Vector2(0, 1), 0.0)
	var left := PlayerScript.input_to_wish(Vector2(-1, 0), 0.0)
	var right := PlayerScript.input_to_wish(Vector2(1, 0), 0.0)
	_check("gerak maju", fwd.is_equal_approx(Vector3(0, 0, -1)), str(fwd))
	_check("gerak mundur", back.is_equal_approx(Vector3(0, 0, 1)), str(back))
	_check("gerak kiri", left.is_equal_approx(Vector3(-1, 0, 0)), str(left))
	_check("gerak kanan", right.is_equal_approx(Vector3(1, 0, 0)), str(right))
	# Yaw lain: mundur selalu berlawanan persis dengan maju.
	for yaw in [0.75, 2.65, -1.4, 3.1]:
		var f := PlayerScript.input_to_wish(Vector2(0, -1), yaw)
		var b := PlayerScript.input_to_wish(Vector2(0, 1), yaw)
		_check("mundur berlawanan maju yaw " + str(yaw),
			(f + b).length() < 0.001 and b.length() > 0.99, str(b))


func _test_floating_origin() -> void:
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	var tap := Vector2(240, 520)
	_check("tap pertama diambil joystick", hud.begin_joystick(0, tap))
	_check("basis pindah ke tap pertama", hud._joy_origin == tap,
		str(hud._joy_origin))
	_check("basis visual di tap pertama",
		(hud._joy_base.position + Vector2(100, 100)).is_equal_approx(tap),
		str(hud._joy_base.position))
	hud.drag_joystick(0, tap + Vector2(0, 62))
	_check("seret ke bawah dari tap = mundur",
		hud.joystick_vector.is_equal_approx(Vector2(0, 1)),
		str(hud.joystick_vector))
	# Sentuhan kedua tidak boleh merebut joystick aktif.
	_check("sentuhan kedua tidak merebut", not hud.begin_joystick(1, Vector2(900, 300)))
	_check("seret sentuhan lain diabaikan",
		not hud.drag_joystick(1, Vector2(900, 500)))
	_check("vektor tetap mundur setelah sentuhan kedua",
		hud.joystick_vector.is_equal_approx(Vector2(0, 1)),
		str(hud.joystick_vector))
	hud.end_joystick(0)
	_check("lepas jari vektor nol", hud.joystick_vector == Vector2.ZERO)
	_check("lepas jari basis kembali istirahat",
		hud._joy_origin == hud._joy_rest, str(hud._joy_origin))
	# Zona joystick hanya kiri bawah, tombol kanan bawah tidak kena.
	var size := Vector2(1280, 720)
	_check("zona kiri bawah", HudScript.is_joystick_zone(Vector2(200, 600), size))
	_check("zona tombol bukan joystick",
		not HudScript.is_joystick_zone(Vector2(1100, 660), size))
	_check("zona orbit kanan bukan joystick",
		not HudScript.is_joystick_zone(Vector2(1000, 300), size))
	# Debug tetap terlihat di kiri bawah kartu status, areanya
	# dikecualikan dari joystick dan tap badan.
	var excluded = [Rect2(20, 420, 340, 280)]
	_check("area panel dikecualikan dari zona joystick",
		not HudScript.is_joystick_zone(Vector2(100, 520), size, excluded))
	_check("tombol debug terlihat di bawah kartu status",
		hud._debug_btn.visible
		and hud._debug_btn.get_global_rect().position.x < 80.0
		and hud._debug_btn.get_global_rect().position.y >= \
			hud._status_card.get_global_rect().end.y - 4.0
		and not hud._debug_btn.get_global_rect().intersects(
			hud._status_card.get_global_rect()),
		str(hud._debug_btn.get_global_rect()))
	# Tombol waktu hanya di dalam debug panel, bukan build main.
	var time_buttons := 0
	var time_in_debug := 0
	var stack: Array = [hud]
	while not stack.is_empty():
		var node = stack.pop_back()
		if node is Button and String(node.text).begins_with("Pagi"):
			time_buttons += 1
			var anc = node.get_parent()
			while anc != null:
				if anc == hud._debug_panel:
					time_in_debug += 1
					break
				anc = anc.get_parent()
		for child in node.get_children():
			stack.append(child)
	_check("tombol Pagi hanya di debug panel",
		time_buttons == 1 and time_in_debug == 1,
		str(time_buttons) + "/" + str(time_in_debug))
	hud.queue_free()


func _test_anim_sync_and_tick_rate() -> void:
	_check("animasi kaki sebanding kecepatan",
		NpcScript.walk_phase_rate(2.0) > NpcScript.walk_phase_rate(1.0)
		and NpcScript.walk_amplitude(2.0) > NpcScript.walk_amplitude(0.5)
		and NpcScript.walk_amplitude(0.0) == 0.0)
	_check("hari game 12 menit nyata",
		absf(1440.0 * MainScript.SIM_TICK_SECONDS - 720.0) < 0.001,
		str(MainScript.SIM_TICK_SECONDS))


func _test_layout() -> void:
	var builder = WorldBuilder.new()
	root.add_child(builder)
	builder.build()
	var overlaps := 0
	for i in builder.occupied.size():
		for j in range(i + 1, builder.occupied.size()):
			var a: Dictionary = builder.occupied[i]
			var b: Dictionary = builder.occupied[j]
			var d: float = (a["pos"] as Vector2).distance_to(b["pos"])
			if d < float(a["radius"]) + float(b["radius"]):
				overlaps += 1
				print("  overlap: ", a["name"], " <-> ", b["name"],
					" jarak ", snappedf(d, 0.1))
	_check("layout footprint tanpa overlap", overlaps == 0,
		str(builder.occupied.size()) + " footprint, " + str(overlaps) + " overlap")
	var labels := ""
	for entry in builder.occupied:
		labels += String(entry["name"]) + " "
	_check("pohon dan batu terdaftar footprint",
		labels.contains("pohon") and labels.contains("batu"),
		str(builder.occupied.size()) + " footprint")
	var ground_before = builder._ground_y(0.0, 0.0)
	builder.world_data.mutate_height(0.0, 0.0, 1.75)
	_check("view membaca heightfield data dunia",
		builder._ground_y(0.0, 0.0) > ground_before + 1.0,
		str(builder._ground_y(0.0, 0.0)))
	builder.refresh_terrain()
	_check("terrain digambar ulang dari heightfield",
		builder._terrain_mi != null)
	# Struktur dinamis besar punya collider, termasuk mesin tambang.
	_check("collider struktur dinamis mesin dan tambang",
		not MainScript.dynamic_collider_spec("mesin").is_empty()
		and not MainScript.dynamic_collider_spec("tambang").is_empty()
		and not MainScript.dynamic_collider_spec("rumah-pemain").is_empty())
	# SEMUA bangunan statis hancur tidak menyisakan dinding tak terlihat.
	# Uji lama hanya memeriksa roofs[0] yang kebetulan sumur, satu-satunya
	# collider di bawah root, jadi lulus palsu untuk rumah kuil bengkel lapak.
	for entry in builder.roofs:
		var c: Vector3 = entry["center"]
		builder.hide_structure_at(Vector2(c.x, c.z))
	var shapes_disabled = true
	var shape_count = 0
	var hidden_count = 0
	for entry in builder.roofs:
		if not (entry["root"] as Node3D).visible:
			hidden_count += 1
		var stack: Array = [entry["root"]]
		if entry.get("collider") != null:
			stack.append(entry["collider"])
		while not stack.is_empty():
			var node = stack.pop_back()
			if node is CollisionShape3D:
				shape_count += 1
				if not (node as CollisionShape3D).disabled:
					shapes_disabled = false
			for child in node.get_children():
				stack.append(child)
	_check("semua bangunan statis hancur collision mati",
		hidden_count == builder.roofs.size() and shape_count >= builder.roofs.size()
			and shapes_disabled,
		str(hidden_count) + " struktur, " + str(shape_count) + " shape, 0 enabled")
	builder.queue_free()


func _row_title(row: Node) -> String:
	for node in row.get_children():
		if node is Label:
			return String(node.text)
		var found = _row_title(node)
		if found != "":
			return found
	return ""


func _test_contextual_ui() -> void:
	# Semua kata kerja lama terjangkau lewat konteks atau kategori.
	var engine_verbs = ["bicara", "beri-makanan", "ambil-makanan",
		"beri-kayu", "ambil-kayu", "bantu", "makan", "tidur", "pukul",
		"kuasa", "bangun-pagar", "bangun-peti", "bangun-pohon",
		"bangun-rumah", "bangun-alat", "bangun-gudang", "bangun-menara",
		"bangun-tembok", "bangun-mesin", "bangun-tambang", "hancurkan",
		"pompa", "luruskan", "mengaku", "tanah-naik", "tanah-turun",
		"ritual", "sembuh", "ramal", "uap", "buru", "sembah",
		"beri-makhluk", "bohong", "rayu", "ancam",
		"urunan-pesta", "ambil-jatah", "abaikan-pesta", "minta-rawat",
		"ajak-ikut", "minta-bekal", "titip-penerus"]
	var reachable = HudScript.all_reachable_actions()
	var missing: Array = []
	for v in engine_verbs:
		if not reachable.has(v):
			missing.append(v)
	_check("semua kata kerja terjangkau UI kontekstual", missing.is_empty(),
		"hilang: " + str(missing))
	# Aksi utama per konteks sesuai demo.
	_check("aksi utama konteks demo",
		HudScript.CONTEXTS["warga"][0] == "bicara"
		and HudScript.CONTEXTS["kuil"][0] == "ritual"
		and HudScript.CONTEXTS["bengkel"][1] == "Kerja Uap"
		and HudScript.CONTEXTS["makhluk"][0] == "beri-makhluk"
		and HudScript.CONTEXTS["lahan"][0] == "bangun-pohon")
	# Tidak ada grid tombol permanen: tombol terlihat saat HUD baru
	# hanya kluster kontekstual, bukan 25 tombol.
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	var grids := 0
	var visible_buttons := 0
	var stack: Array = [hud]
	while not stack.is_empty():
		var node = stack.pop_back()
		if node is GridContainer and (node as GridContainer).is_visible_in_tree():
			grids += 1
		if node is Button and (node as Button).is_visible_in_tree():
			visible_buttons += 1
		for child in node.get_children():
			stack.append(child)
	_check("tidak ada grid tombol permanen", grids == 0, str(grids) + " grid")
	_check("tombol permanen sedikit", visible_buttons <= 12,
		str(visible_buttons) + " tombol terlihat")
	# Semua tombol permanen utuh di dalam viewport dan safe area,
	# pill jam tidak tertimpa kartu status maupun baris kanan atas.
	var vp_rect := Rect2(Vector2(8, 8), Vector2(1280, 720) - Vector2(16, 16))
	var clipped: Array = []
	stack = [hud]
	while not stack.is_empty():
		var node2 = stack.pop_back()
		if node2 is Button and (node2 as Button).is_visible_in_tree():
			var r := (node2 as Button).get_global_rect()
			if not vp_rect.encloses(r):
				clipped.append("%s %s" % [(node2 as Button).text, r])
		for child2 in node2.get_children():
			stack.append(child2)
	_check("semua tombol permanen utuh di viewport", clipped.is_empty(),
		"kepotong: " + str(clipped))
	_check("pill jam tidak tertimpa kartu status",
		not hud._clock_pill.get_global_rect().intersects(
			hud._status_card.get_global_rect()),
		str(hud._clock_pill.get_global_rect()) + " vs "
		+ str(hud._status_card.get_global_rect()))
	_check("pill jam tidak tertimpa tombol kanan atas",
		not hud._clock_pill.get_global_rect().intersects(
			hud._top_row.get_global_rect()),
		str(hud._clock_pill.get_global_rect()) + " vs "
		+ str(hud._top_row.get_global_rect()))
	# Sheet Bicara: baris jawaban hanya saat ada tuduhan, target
	# berubah barisnya hilang, pilih baris mengirim aksi.
	hud.set_context_kind("warga", "Sari · Petani")
	hud.set_dialogue_origin("langsung")
	hud._toggle_sheet("Lainnya")
	var dialogue_rows := 0
	var bohong_btn: Button = null
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Bohong"):
			dialogue_rows += 1
			bohong_btn = child
		if child is Button and (_row_title(child).begins_with("Rayu")
				or _row_title(child).begins_with("Ancam")):
			dialogue_rows += 1
	_check("sheet Bicara menampilkan tiga jawaban saat dituduh",
		dialogue_rows == 3, str(dialogue_rows) + " baris jawaban")
	var picked: Array = []
	hud.game_action.connect(func(a: String, _pid: int, _bid: int, _v: String) -> void: picked.append(a))
	if bohong_btn != null:
		bohong_btn.pressed.emit()
	_check("pilih Bohong mengirim aksi dan sheet tertutup",
		picked == ["bohong"] and not hud._sheet.visible, str(picked))
	hud.set_dialogue_origin("")
	hud._toggle_sheet("Lainnya")
	var rows_after := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Bohong"):
			rows_after += 1
	_check("target tanpa tuduhan tidak ada baris jawaban",
		rows_after == 0, str(rows_after))
	hud._close_sheet()
	# Sheet festival: baris pilihan hanya saat pesta berlangsung.
	hud.set_festival_active(true)
	hud._toggle_sheet("Lainnya")
	var festival_rows := 0
	for child in hud._sheet_list.get_children():
		if child is Button and (_row_title(child).begins_with("Urunan")
				or _row_title(child).begins_with("Ambil Jatah")
				or _row_title(child).begins_with("Abaikan Pesta")):
			festival_rows += 1
	_check("sheet Lainnya menampilkan pilihan pesta saat berlangsung",
		festival_rows == 3, str(festival_rows) + " baris pesta")
	hud.set_festival_active(false)
	var festival_after := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Urunan"):
			festival_after += 1
	_check("pesta selesai baris pilihan hilang dari sheet terbuka",
		festival_after == 0, str(festival_after))
	hud._close_sheet()
	# Sheet warga: minta dirawat hanya dekat penyembuh mahir.
	hud.set_context_kind("warga", "Sari · Petani")
	hud.set_healer_near(true)
	hud._toggle_sheet("Lainnya")
	var healer_rows := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Minta Dirawat"):
			healer_rows += 1
	_check("sheet warga menampilkan minta dirawat dekat penyembuh",
		healer_rows == 1, str(healer_rows))
	hud.set_healer_near(false)
	var healer_after := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Minta Dirawat"):
			healer_after += 1
	_check("target berubah baris minta dirawat hilang",
		healer_after == 0, str(healer_after))
	hud._close_sheet()
	# Sheet warga: ajak ikut dan minta bekal bergantian per hubungan.
	hud.set_context_kind("warga", "Sari · Petani")
	hud.set_follower_state("bisa-diajak")
	hud._toggle_sheet("Lainnya")
	var invite_rows := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Ajak Ikut"):
			invite_rows += 1
	_check("sheet warga menampilkan ajak ikut", invite_rows == 1,
		str(invite_rows))
	hud.set_follower_state("pengikut")
	var aid_rows := 0
	var invite_after := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Minta Bekal"):
			aid_rows += 1
		if child is Button and _row_title(child).begins_with("Ajak Ikut"):
			invite_after += 1
	_check("pengikut menampilkan minta bekal bukan ajak ikut",
		aid_rows == 1 and invite_after == 0,
		str(aid_rows) + "/" + str(invite_after))
	var heir_rows := 0
	for child in hud._sheet_list.get_children():
		if child is Button and _row_title(child).begins_with("Titip Penerus"):
			heir_rows += 1
	_check("pengikut menampilkan titip penerus", heir_rows == 1,
		str(heir_rows))
	hud.set_follower_state("")
	hud._close_sheet()
	# Festival plus konteks warga pengikut: tidak ada baris
	# ganda, baris pengikut hanya dari konteks warga.
	hud.set_context_kind("warga", "Sari · Petani")
	hud.set_festival_active(true)
	hud.set_follower_state("pengikut")
	hud.set_healer_near(true)
	hud._toggle_sheet("Lainnya")
	var labels: Dictionary = {}
	var dupes := 0
	for child in hud._sheet_list.get_children():
		if child is Button:
			var first_line = _row_title(child)
			if labels.has(first_line):
				dupes += 1
			labels[first_line] = true
	_check("sheet festival warga nol baris ganda",
		dupes == 0 and labels.has("Urunan Pesta")
			and labels.has("Minta Bekal"),
		str(dupes) + " ganda")
	hud.set_festival_active(false)
	hud.set_follower_state("")
	hud.set_healer_near(false)
	hud._close_sheet()
	# Sheet kategori membuka kata kerja, debug di luar zona joystick.
	hud._toggle_sheet("Bangun")
	_check("sheet Bangun grid terbuka tanpa scroll", hud._sheet.visible
		and hud._sheet_list.get_child_count() == 10,
		str(hud._sheet_list.get_child_count()) + " sel")
	hud._close_sheet()
	var vp := Vector2(1280, 720)
	_check("debug di luar zona joystick",
		not HudScript.is_joystick_zone(Vector2(1150, 170), vp))
	hud.queue_free()
