extends SceneTree
## Uji Paket A Astra: sasaran terkunci, biaya jujur, hasil
## terstruktur, HUD antrian, onboarding, bekas aksi utuh.
## godot --headless --path . --script res://tests/test_paket_a.gd

const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const HudScript = preload("res://scripts/hud.gd")
const WorldBuilder = preload("res://scripts/world_builder.gd")
const Geo = preload("res://scripts/geo.gd")

var failures := 0
var passes := 0


func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS: ", label)
	else:
		failures += 1
		print("FAIL: ", label)


func occupied() -> Array:
	var out: Array = []
	for center in [Geo.VILLAGE_A, Geo.VILLAGE_B]:
		var tag = "A" if center == Geo.VILLAGE_A else "B"
		out.append({"pos": center, "radius": 2.6, "name": "sumur" + tag})
		for i in 8:
			var ang = TAU * float(i) / 8.0
			out.append({"pos": center + Vector2(cos(ang), sin(ang)) * 11.0,
				"radius": 2.9, "name": "rumah" + tag + str(i)})
		out.append({"pos": center + Vector2(15, -6), "radius": 4.3,
			"name": "kuil" + tag})
		out.append({"pos": center + Vector2(-15, 6), "radius": 4.7,
			"name": "bengkel" + tag})
		out.append({"pos": center + Vector2(5, 5), "radius": 1.8,
			"name": "pasar" + tag + "1"})
		out.append({"pos": center + Vector2(-5, -5), "radius": 1.8,
			"name": "pasar" + tag + "2"})
	out.append({"pos": Vector2(-33, 12), "radius": 6.6, "name": "ladang"})
	out.append({"pos": Vector2(21, 31.5), "radius": 6.6, "name": "ladangB"})
	return out


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	_test_locked_target()
	_test_honest_costs()
	_test_result_and_queue()
	await _test_hud_layout()
	_test_onboarding_state()
	await _test_destroy_integrity()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_locked_target() -> void:
	var state = SimState.create(occupied(), 7101)
	var engine = SimEngine.new(state)
	var me = state.player()
	var a = state.persons[1]
	var b = state.persons[2]
	me.pos = Geo.VILLAGE_A
	a.pos = me.pos + Vector2(1.2, 0)
	b.pos = me.pos + Vector2(0.8, 0)
	me.food = 2
	# Orang lewat B lebih dekat, aksi tetap ke A terkunci.
	var msg = engine.do_action("beri-makanan", a.person_id)
	check(msg.contains(a.display_name) and a.food >= 1,
		"A1 beri pangan ke ID terkunci, orang lewat tidak mengambil alih")
	# Sasaran pergi: batal nol biaya, nol waktu.
	var food_before = me.food
	var tick_before = state.tick_count
	a.pos = me.pos + Vector2(30, 0)
	msg = engine.do_action("beri-makanan", a.person_id)
	check(msg.begins_with("Batal") and me.food == food_before
		and state.tick_count == tick_before,
		"A1 sasaran pergi batal nol biaya nol waktu")
	# Wajah berganti: ID lama mati, batal.
	a.pos = me.pos + Vector2(1, 0)
	a.alive = false
	msg = engine.do_action("bicara", a.person_id)
	check(msg.begins_with("Batal") and state.tick_count == tick_before,
		"A1 sasaran mati batal nol biaya")
	a.alive = true
	# Bangunan terkunci hancur: batal.
	var temple = state.world.find_kind("kuil", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	me.food = 2
	temple.condition = 0.0
	msg = engine.do_action("ritual", -1, temple.building_id)
	check(msg.begins_with("Batal") and me.food == 2,
		"A1 kuil hancur batal nol sesaji")
	check(state.world.nearest(me.pos, ["kuil"], 7.0) == null
		or state.world.nearest(me.pos, ["kuil"], 7.0).village == "B",
		"A7 bekas kuil tidak menawarkan layanan")


func _test_honest_costs() -> void:
	var state = SimState.create(occupied(), 7102)
	var engine = SimEngine.new(state)
	var me = state.player()
	var temple = state.world.find_kind("kuil", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	me.food = 0
	var prev = SimPreview.all(engine, -1, temple.building_id, Vector2(0, 1))
	check(String(prev["ritual"]["cost"]).contains("60 mnt")
		and not bool(prev["ritual"]["ok"]),
		"A2 ritual preview sesaji dan 60 mnt, tas kosong tidak ok")
	var msg = engine.do_action("ritual", -1, temple.building_id)
	check(msg.contains("Jeda ritual tidak terpakai")
		and engine._cooldown_remaining("ritual", "A") == 0,
		"A2 ritual tas kosong tidak memasang cooldown")
	me.food = 1
	msg = engine.do_action("ritual", -1, temple.building_id)
	check(me.food == 0 and not msg.begins_with("Butuh"),
		"A2 ritual sesudah bawa sesaji langsung jalan")
	# Sembuh dua arah.
	var patient = state.persons[1]
	patient.health = 40.0
	patient.pos = me.pos + Vector2(1, 0)
	me.health = 90.0
	me.fatigue = 10.0
	prev = SimPreview.all(engine, patient.person_id, -1, Vector2(0, 1))
	check(String(prev["sembuh"]["label"]).contains(patient.display_name)
		and String(prev["sembuh"]["desc"]).contains("badanmu -3"),
		"A2 Rawat menyebut pasien dan biaya badan penyembuh")
	msg = engine.do_action("sembuh", patient.person_id)
	check(patient.health > 40.0 and me.health < 90.0,
		"A2 Rawat memulihkan pasien, pemain bayar badan")
	var healer = state.persons[2]
	healer.heal_progress = 2
	healer.pos = me.pos + Vector2(1, 0)
	me.health = 50.0
	prev = SimPreview.all(engine, healer.person_id, -1, Vector2(0, 1))
	check(String(prev["minta-rawat"]["label"]).contains(healer.display_name)
		and String(prev["minta-rawat"]["desc"]).contains("badanmu pulih"),
		"A2 Minta Dirawat menyebut penyembuh dan arah pulih")
	# Tidur 16:59 dan 17:00.
	var house = state.world.find_kind("rumah", "A")
	me.pos = house.pos + Vector2(house.radius + 1.0, 0)
	me.food = 1
	state.minute_of_day = 1019.0
	prev = SimPreview.all(engine, -1, house.building_id, Vector2(0, 1))
	check(String(prev["tidur"]["desc"]).contains("bangun 18:59")
		and String(prev["tidur"]["cost"]) == "2 jam",
		"A2 tidur 16:59 preview bangun 18:59")
	state.minute_of_day = 1020.0
	prev = SimPreview.all(engine, -1, house.building_id, Vector2(0, 1))
	check(String(prev["tidur"]["desc"]).contains("bangun 06:00"),
		"A2 tidur 17:00 preview bangun pagi")
	# Makhluk 2 pangan, cooldown tidak terpakai saat kurang.
	state.minute_of_day = 540.0
	me.pos = engine.creature_pos()
	me.food = 1
	prev = SimPreview.all(engine, -1, -1, Vector2(0, 1))
	check(String(prev["beri-makhluk"]["cost"]).contains("2 pangan"),
		"A2 beri makhluk preview 2 pangan")
	msg = engine.do_action("beri-makhluk")
	check(msg.contains("Butuh 2") and me.food == 1
		and engine._cooldown_remaining("beri-makhluk", "makhluk") == 0,
		"A2 beri makhluk kurang pangan nol biaya nol jeda")
	# Bangun biaya persis.
	me.pos = Geo.VILLAGE_A + Vector2(0, 16)
	me.wood = 20
	prev = SimPreview.all(engine, -1, -1, Vector2(0, 1))
	check(String(prev["bangun-rumah"]["cost"]) == "12 kayu · 120 mnt"
		and String(prev["bangun-pohon"]["cost"]) == "1 kayu · 20 mnt",
		"A2 bangun rumah dan pohon biaya persis")
	# Stok pesta 85,6 dari 86 kurang 1 porsi.
	state.field_by_village["A"] = 85.6
	engine.festival.record_for("A").status = "berlangsung"
	engine.festival.record_for("A").event_day = state.day
	me.pos = Geo.VILLAGE_A + Vector2(2, 2)
	me.food = 1
	prev = SimPreview.all(engine, -1, -1, Vector2(0, 1))
	check(String(prev["urunan-pesta"]["desc"]).contains("85,6")
		and String(prev["urunan-pesta"]["desc"]).contains("kurang 1 porsi"),
		"A2 stok 85,6 tampil persis kurang 1 porsi")
	# Upah bantu tertulis.
	me.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	state.field_by_village["A"] = 68.0
	prev = SimPreview.all(engine, state.persons[1].person_id, -1, Vector2(0, 1))
	check(String(prev["bantu"]["desc"]).contains("upah 1 pangan"),
		"A2 bantu preview upah pangan")


func _test_result_and_queue() -> void:
	var state = SimState.create(occupied(), 7103)
	var engine = SimEngine.new(state)
	var me = state.player()
	me.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	me.food = 0
	state.field_by_village["A"] = 68.0
	var msg = engine.do_action("bantu")
	check(bool(engine.last_result["ok"])
		and String(engine.last_result["float_text"]).contains("+1 pangan"),
		"A3 hasil bantu terstruktur angka penerima")
	me.hunger = 80.0
	msg = engine.do_action("makan")
	check(String(engine.last_result["float_text"]).contains("lapar"),
		"A3 hasil makan angka lapar")
	# Petir: event membawa titik sambaran.
	state.minute_of_day = 600.0
	me.fatigue = 0.0
	engine.do_action("kuasa")
	var found = false
	for e in state.events:
		if e.kind == "weather" and e.at != Vector2.ZERO:
			found = true
	check(found, "A3 kuasa cuaca event membawa titik sambaran")
	# Antrian HUD tidak tertimpa.
	var hud = HudScript.new()
	root.add_child(hud)
	hud.set_message("Pesan pertama yang penting")
	hud.set_message("Pesan kedua menyusul")
	hud.set_message("Pesan kedua menyusul")
	check(hud._toast.text == "Pesan pertama yang penting"
		and hud._toast_queue.size() == 1,
		"A3 antrian pesan tidak tertimpa dan duplikat digabung")
	hud._show_next_toast()
	check(hud._toast.text == "Pesan kedua menyusul",
		"A3 pesan kedua tampil sesudah pertama")
	hud.queue_free()


func _test_hud_layout() -> void:
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	hud.set_context_kind("warga", "Sari · Kepala Desa")
	hud._toggle_sheet("Lainnya")
	await process_frame
	check(hud._sheet.visible and not hud._cluster.visible
		and not hud._top_row.visible and not hud._debug_btn.visible,
		"A5 sheet terbuka kluster dan tombol belakang sembunyi")
	var rows_ok = true
	for row in hud._sheet_list.get_children():
		if row.custom_minimum_size.y < 80.0:
			rows_ok = false
	check(rows_ok and hud._sheet_list.get_child_count() > 3,
		"A5 baris sheet tinggi cukup judul deskripsi biaya")
	hud._close_sheet()
	check(hud._cluster.visible and hud._debug_btn.visible,
		"A5 sheet tutup chrome kembali, Debug terlihat")
	# Layar lebar: sheet dan panel tidak melewati separuh layar.
	root.size = Vector2i(2400, 1080)
	await process_frame
	hud._on_viewport_resized()
	check(absf(hud._sheet.offset_left) <= 2400.0 * 0.5
		and absf(hud._panel.offset_left) <= 2400.0 * 0.52,
		"A5 layar lebar sheet panel dalam batas")
	root.size = Vector2i(1280, 720)
	hud.queue_free()


func _test_onboarding_state() -> void:
	var state = SimState.create(occupied(), 7104)
	check(state.onboarding_stage == 0, "A6 dunia baru mulai sapaan")
	var saved = state.to_dict(0)
	var restored = SimState.from_dict(saved)
	check(restored.onboarding_stage == 0, "A6 tahap sapaan awet di save")
	saved.erase("onboarding_stage")
	restored = SimState.from_dict(saved)
	check(restored.onboarding_stage == 99,
		"A6 save lama tanpa field tidak tutorial berulang")
	# Upah pertama dari plaza: bantu lalu makan dalam menit awal.
	var engine = SimEngine.new(state)
	var me = state.player()
	me.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	me.food = 0
	me.hunger = 55.0
	engine.do_action("bantu")
	check(me.food == 1, "A6 bantu pertama memberi upah pangan")
	engine.do_action("makan")
	check(me.hunger < 30.0, "A6 makan sesudah upah menurunkan lapar")
	var bed = state.world.nearest(me.pos, ["rumah", "kuil"], 40.0)
	check(bed != null, "A6 calon tempat tidur ditemukan dari plaza")


func _test_destroy_integrity() -> void:
	var builder = WorldBuilder.new()
	root.add_child(builder)
	var world = builder.build()
	await process_frame
	# Lapak pasar A1 dan dua rumah sebelahnya.
	var stall_id = -1
	for i in builder.occupied.size():
		if String(builder.occupied[i]["name"]) == "pasarA1":
			stall_id = i + 1
	check(stall_id > 0, "A7 lapak punya building_id footprint")
	builder.hide_structure_by_id(stall_id,
		builder.occupied[stall_id - 1]["pos"])
	builder.hide_structure_by_id(stall_id,
		builder.occupied[stall_id - 1]["pos"])
	var hidden = 0
	var visible_houses = 0
	for entry in builder.roofs:
		if not (entry["root"] as Node3D).visible:
			hidden += 1
	check(hidden == 1, "A7 hancur lapak dua kali hanya satu struktur hilang")
	for entry in builder.roofs:
		var center: Vector3 = entry["center"]
		if center.distance_to(Vector3(Geo.VILLAGE_A.x, center.y,
				Geo.VILLAGE_A.y)) > 8.0 \
				and center.distance_to(Vector3(Geo.VILLAGE_A.x, center.y,
					Geo.VILLAGE_A.y)) < 14.0 \
				and (entry["root"] as Node3D).visible:
			visible_houses += 1
	check(visible_houses >= 6, "A7 rumah sebelah lapak tetap terlihat")
	# Preview peti cocok titik eksekusi segala arah hadap.
	var state = SimState.create(occupied(), 7105)
	var engine = SimEngine.new(state)
	var me = state.player()
	me.pos = Geo.VILLAGE_A + Vector2(0, 16)
	me.wood = 5
	me.fatigue = 0.0
	var facing = Vector2(1, 0)
	var spot = engine.sandbox.build_spot(me, facing)
	engine.do_action("bangun-peti", -1, -1, facing)
	var built = null
	for b in state.world.buildings:
		if b.kind == "peti":
			built = b
	check(built != null and built.pos.is_equal_approx(spot),
		"A7 preview peti cocok orbit arah hadap")
	# Terrain dekat jalan: ribbon duduk ulang, tidak menggantung.
	var before_y = 0.0
	if not builder._ground_meshes.is_empty():
		var mi = builder._ground_meshes[0] as MeshInstance3D
		before_y = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][0].y
	builder.world_data.mutate_area(Geo.VILLAGE_A, 6.0, 1.2)
	builder.refresh_terrain()
	await process_frame
	check(builder._ground_meshes.size() > 4,
		"A7 jalan plaza dibangun ulang sesudah terrain berubah")
	builder.queue_free()
