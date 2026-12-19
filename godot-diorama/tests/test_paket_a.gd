extends SceneTree
## Uji Paket A Astra: sasaran terkunci, biaya jujur, hasil
## terstruktur, HUD antrian, onboarding, bekas aksi utuh.
## godot --headless --path . --script res://tests/test_paket_a.gd

const Ui = preload("res://tests/ui_tools.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const HudScript = preload("res://scripts/hud.gd")
const WorldBuilder = preload("res://scripts/world_builder.gd")
const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")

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
	out.append({"pos": Geo.VILLAGE_A + Vector2(-5.2, 0), "radius": 0.55,
		"name": "lampuA"})
	out.append({"pos": Geo.VILLAGE_A + Vector2(6.0, 6.0), "radius": 0.8,
		"name": "batuA"})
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
	_test_kind_lock_and_failures()
	_test_help_patient_float_weather()
	await _test_sheet_refresh_pill_queue()
	_test_greeter_free_order()
	_test_help_plan()
	await _test_pump_cell_warga()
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
	check(String(prev["bantu"]["desc"]).contains("Upah 1 pangan"),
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
		and not hud._top_row.visible and not hud._debug_btn.is_visible_in_tree(),
		"A5 sheet terbuka kluster dan Debug tersembunyi")
	var rows_ok = true
	for row in hud._sheet_list.get_children():
		if row.custom_minimum_size.y < 80.0:
			rows_ok = false
	check(rows_ok and hud._sheet_list.get_child_count() > 3,
		"A5 baris sheet tinggi cukup judul deskripsi biaya")
	hud._close_sheet()
	check(hud._modes.interact.visible and not hud._cluster.visible and not hud._debug_btn.is_visible_in_tree(),
		"A5 sheet tutup kendali kembali, Debug tetap di Jeda")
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
	# Ladang hancur view hilang, kebun anak root rumah, air sumur ada.
	var field_id = -1
	for i in builder.occupied.size():
		if String(builder.occupied[i]["name"]).begins_with("ladang"):
			field_id = i + 1
			break
	builder.hide_structure_by_id(field_id,
		builder.occupied[field_id - 1]["pos"])
	var field_hidden = false
	var garden_in_house = false
	var well_water = false
	for entry in builder.roofs:
		var root_node = entry["root"] as Node3D
		if int(entry.get("building_id", -1)) == field_id \
				and not root_node.visible:
			field_hidden = true
		var stack: Array = [root_node]
		while not stack.is_empty():
			var node = stack.pop_back()
			if node is MeshInstance3D:
				var mi = node as MeshInstance3D
				if mi.position.x > 2.8 and mi.position.x < 3.9:
					garden_in_house = true
				if mi.mesh is CylinderMesh:
					var cm = mi.mesh as CylinderMesh
					if absf(cm.top_radius - 0.88) < 0.01 \
							and cm.material is StandardMaterial3D \
							and (cm.material as StandardMaterial3D).emission_enabled:
						well_water = true
			for child in node.get_children():
				stack.append(child)
	check(field_hidden, "R8 ladang hancur root view hilang")
	check(garden_in_house, "R8 kebun jemuran anak root rumah")
	check(well_water, "R8 sumur air terlihat bukan cakram padat")
	builder.queue_free()


func _fresh(seed_v: int) -> Array:
	var state = SimState.create(occupied(), seed_v)
	return [state, SimEngine.new(state)]


func _test_kind_lock_and_failures() -> void:
	# Ritual lock rumah eksplisit batal, preview konteks rumah
	# tetap menunjuk kuil sah terdekat.
	var pair = _fresh(7201)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var temple = state.world.find_kind("kuil", "A")
	var house = state.world.find_kind("rumah", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	me.food = 2
	var prev = SimPreview.all(engine, -1, house.building_id, Vector2(0, 1))
	check(int(prev["ritual"]["building_id"]) == temple.building_id,
		"R1 preview ritual konteks rumah menunjuk kuil sah")
	var tick0 = state.tick_count
	var msg = engine.do_action("ritual", -1, house.building_id)
	check(not bool(engine.last_result["ok"]) and me.food == 2
		and state.tick_count == tick0
		and engine._cooldown_remaining("ritual", "A") == 0
		and String(engine.last_result["cost"]).contains("60"),
		"R1 ritual lock rumah gagal nol efek nol waktu biaya terbaca")
	# Ramal hanya kuil, pompa hanya sumur, tidur rumah atau kuil.
	var well = state.world.find_kind("sumur", "A")
	me.pos = well.pos + Vector2(well.radius + 1.0, 0)
	engine.do_action("ramal", -1, well.building_id)
	check(not bool(engine.last_result["ok"])
		and state.tick_count == tick0,
		"R1 ramal lock sumur gagal nol waktu")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	engine.do_action("pompa", -1, temple.building_id)
	check(not bool(engine.last_result["ok"])
		and state.tick_count == tick0,
		"R1 pompa lock kuil gagal nol waktu")
	var shop = state.world.find_kind("bengkel", "A")
	me.pos = shop.pos + Vector2(shop.radius + 1.0, 0)
	engine.do_action("tidur", -1, shop.building_id)
	check(not bool(engine.last_result["ok"])
		and state.tick_count == tick0,
		"R1 tidur lock bengkel gagal nol waktu")
	# Bantu lock rumah eksplisit gagal, bantu lock orang dan
	# lock tempat mengikuti sasaran itu.
	me.pos = house.pos + Vector2(house.radius + 1.0, 0)
	engine.do_action("bantu", -1, house.building_id)
	check(not bool(engine.last_result["ok"])
		and state.tick_count == tick0,
		"R1 bantu lock rumah gagal nol waktu")
	var field = state.world.find_kind("ladang", "A")
	me.pos = field.pos + Vector2(field.radius + 1.0, 0)
	me.food = 0
	state.field_by_village["A"] = 68.0
	prev = SimPreview.all(engine, -1, field.building_id, Vector2(0, 1))
	engine.do_action("bantu", int(prev["bantu"]["person_id"]),
		int(prev["bantu"]["building_id"]))
	check(bool(engine.last_result["ok"])
		and int(engine.last_result["building_id"]) == field.building_id,
		"R3 bantu mengikuti lock tempat ladang")
	# Hancurkan lampu dan batu batal, ladang boleh.
	var lamp = state.world.find_kind("lampu", "A")
	me.pos = lamp.pos + Vector2(1, 0)
	tick0 = state.tick_count
	engine.do_action("hancurkan", -1, lamp.building_id)
	check(not bool(engine.last_result["ok"]) and lamp.condition > 0.0
		and state.tick_count == tick0,
		"R1 hancurkan lampu gagal struktur tetap utuh")
	me.pos = field.pos + Vector2(field.radius + 1.0, 0)
	engine.do_action("hancurkan", -1, field.building_id)
	check(bool(engine.last_result["ok"]) and field.condition <= 0.0,
		"R8 hancurkan ladang berhasil record roboh")
	house.kind = "rumah-pemain"
	house.owner_person_id = state.persons[1].person_id
	me.pos = house.pos + Vector2(0, house.radius + 1.0)
	prev = SimPreview.all(engine, -1, house.building_id, Vector2(0, 1))
	check(prev.hancurkan.label == "Hancurkan Rumah" and prev.hancurkan.desc.contains("bukan milikmu")
		and prev.tidur.desc.contains("di Rumah desa"), "R1 rumah wajah lama memakai nama netral")
	me.pos = Vector2(50, 50)
	prev = SimPreview.all(engine, -1, house.building_id, Vector2(0, 1))
	check(prev.tidur.reason.contains("Rumah terlalu jauh")
		and prev.hancurkan.reason.contains("Rumah terlalu jauh"), "R1 alasan jarak menjaga pemilik")
	# Ramal kedua: gagal terstruktur nol waktu.
	pair = _fresh(7202)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	temple = state.world.find_kind("kuil", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	engine.do_action("ramal", -1, temple.building_id)
	check(bool(engine.last_result["ok"]), "R2 ramal pertama jalan")
	tick0 = state.tick_count
	msg = engine.do_action("ramal", -1, temple.building_id)
	check(not bool(engine.last_result["ok"])
		and msg.contains("diramal")
		and String(engine.last_result["cost"]).contains("20")
		and state.tick_count == tick0,
		"R2 ramal kedua gagal alasan biaya nol waktu")
	prev = SimPreview.all(engine, -1, temple.building_id, Vector2(0, 1))
	check(not bool(prev["ramal"]["ok"])
		and String(prev["ramal"]["reason"]).contains("diramal"),
		"R2 preview ramal cooldown tidak ok alasan terbaca")
	# Bantu cooldown dan uap cooldown gagal nol efek.
	pair = _fresh(7203)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	me.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	me.food = 0
	state.field_by_village["A"] = 68.0
	engine.do_action("bantu")
	var food_after = me.food
	tick0 = state.tick_count
	engine.do_action("bantu")
	check(not bool(engine.last_result["ok"]) and me.food == food_after
		and state.tick_count == tick0,
		"R2 bantu cooldown gagal nol upah nol waktu")
	prev = SimPreview.all(engine, -1, -1, Vector2(0, 1))
	check(not bool(prev["bantu"]["ok"]),
		"R2 preview bantu cooldown tidak ok")
	var steam_target = state.persons[1]
	steam_target.pos = me.pos + Vector2(1.4, 0)
	steam_target.health = 100.0
	me.fatigue = 0.0
	state.coal_by_village["A"] = 5.0
	engine.do_action("uap", steam_target.person_id)
	check(bool(engine.last_result["ok"]), "R2 uap pertama jalan")
	var coal_after = float(state.coal_by_village["A"])
	tick0 = state.tick_count
	engine.do_action("uap", steam_target.person_id)
	check(not bool(engine.last_result["ok"])
		and float(state.coal_by_village["A"]) == coal_after
		and state.tick_count == tick0,
		"R2 uap cooldown gagal nol bara nol waktu")
	prev = SimPreview.all(engine, steam_target.person_id, -1, Vector2(0, 1))
	check(not bool(prev["uap"]["ok"])
		and String(prev["uap"]["reason"]).contains("panas"),
		"R2 preview uap cooldown tidak ok alasan terbaca")


func _test_help_patient_float_weather() -> void:
	# Bantu lock orang mengikuti orang itu walau tempat lain dekat.
	var pair = _fresh(7211)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var worker = state.persons[1]
	me.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	worker.pos = me.pos + Vector2(1.2, 0)
	worker.job = "Petani"
	state.field_by_village["A"] = 68.0
	var prev = SimPreview.all(engine, worker.person_id, -1, Vector2(0, 1))
	check(int(prev["bantu"]["person_id"]) == worker.person_id,
		"R3 preview bantu membawa lock orang")
	engine.do_action("bantu", int(prev["bantu"]["person_id"]),
		int(prev["bantu"]["building_id"]))
	check(bool(engine.last_result["ok"])
		and int(engine.last_result["person_id"]) == worker.person_id,
		"R3 bantu eksekusi orang yang sama")
	# Pasien Rawat dikunci sejak preview sheet.
	pair = _fresh(7212)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	me.pos = Geo.VILLAGE_A
	me.health = 90.0
	var patient = state.persons[1]
	var nearer = state.persons[2]
	patient.health = 40.0
	patient.pos = me.pos + Vector2(2.0, 0)
	nearer.health = 30.0
	nearer.pos = me.pos + Vector2(3.0, 0)
	prev = SimPreview.all(engine, patient.person_id, -1, Vector2(0, 1))
	check(int(prev["sembuh"]["person_id"]) == patient.person_id,
		"R3 preview Rawat mengunci pasien")
	nearer.pos = me.pos + Vector2(0.7, 0)
	engine.do_action("sembuh", int(prev["sembuh"]["person_id"]))
	check(patient.health > 55.0 and nearer.health < 40.0,
		"R3 Rawat pasien sheet tidak diganti yang lebih dekat")
	# Float memakai posisi saat aksi, sebelum knockback pukul.
	var target = state.persons[3]
	target.pos = me.pos + Vector2(1.4, 0)
	var at_before = target.pos
	engine.do_action("pukul", target.person_id)
	check((engine.last_result["at"] as Vector2).is_equal_approx(at_before),
		"R6 float pukul di posisi saat aksi")
	# Hujan dan petir beda variant.
	state.minute_of_day = 600.0
	me.fatigue = 0.0
	engine.do_action("kuasa")
	var variants: Array = []
	for e in state.events:
		if e.kind == "weather":
			variants.append(e.variant)
	check(variants.size() == 1 and variants[0] in ["hujan", "petir"],
		"R6 cuaca membawa variant hujan atau petir")
	# Tanah mengikuti arah hadap preview dan eksekusi.
	pair = _fresh(7213)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	me.pos = Geo.VILLAGE_A + Vector2(0, 16)
	me.fatigue = 0.0
	prev = SimPreview.all(engine, -1, -1, Vector2(1, 0))
	var spot: Vector2 = prev["tanah-naik"]["at"]
	check(spot.x > me.pos.x + 2.0,
		"R8 preview tanah naik di depan arah hadap timur")
	var h_before = state.world.height_at(spot.x, spot.y)
	engine.do_action("tanah-naik", -1, -1, Vector2(1, 0))
	check(bool(engine.last_result["ok"])
		and state.world.height_at(spot.x, spot.y) > h_before + 0.2,
		"R8 tanah naik eksekusi di titik preview timur")


func _test_sheet_refresh_pill_queue() -> void:
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	# Nama sasaran beralas kontras dan tidak menjanjikan jarak.
	var style = hud._near_pill.get_theme_stylebox("panel") as StyleBoxFlat
	check(style != null and style.bg_color.a > 0.9
		and style.bg_color.get_luminance() < 0.12
		and not hud._near_label.text.begins_with("Dekat"),
		"R4 nama sasaran jujur di atas panel kontras")
	# Biaya baru memperbarui sel pada tempatnya.
	var pair = _fresh(7221)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var temple = state.world.find_kind("kuil", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	me.food = 1
	hud.set_context_kind("kuil", "Kuil Kepercayaan desa A")
	hud.set_action_previews(SimPreview.all(engine, -1,
		temple.building_id, Vector2(0, 1)))
	hud._toggle_sheet("Kuasa")
	await process_frame
	var ritual_row = null
	for row in hud._sheet_list.get_children():
		if row is Button and _row_text(row).contains("Ritual"):
			ritual_row = row
	check(ritual_row != null and not (ritual_row as Button).disabled,
		"R5 baris ritual sheet Kuasa aktif saat sesaji ada")
	var old_ritual = ritual_row
	me.food = 0
	hud.set_action_previews(SimPreview.all(engine, -1,
		temple.building_id, Vector2(0, 1)))
	await process_frame
	ritual_row = null
	for row in hud._sheet_list.get_children():
		if row is Button and _row_text(row).contains("Ritual"):
			ritual_row = row
	var picked: Array = []
	hud.game_action.connect(func(a: String, _pid: int, _bid: int,
			_v: String) -> void: picked.append(a))
	if ritual_row != null:
		(ritual_row as Button).pressed.emit()
	check(ritual_row != null and ritual_row == old_ritual
		and (ritual_row as Button).disabled
		and _row_text(ritual_row).contains("Butuh 1")
		and picked.is_empty() and hud._sheet.visible,
		"R5 sel tetap di tempat, nonaktif, alasan langsung terbaca, nol aksi")
	check(not hud._debug_btn.is_visible_in_tree(),
		"R9 Debug hanya di Jeda")
	hud._close_sheet()
	# Antrian prioritas: hasil lokal dan luka tidak dibuang event dunia.
	hud._toast_until = 0.0
	hud._toast_queue.clear()
	hud.set_message("Hasil aksi lokal", 2)
	for i in 14:
		hud.set_message("Event dunia %d" % i, 0)
	hud.set_message("Luka jatuh", 2)
	var texts: Array = [hud._toast.text]
	for entry in hud._toast_queue:
		texts.append(entry["text"])
	check(texts.has("Hasil aksi lokal") and texts.has("Luka jatuh"),
		"R6 antrian prioritas hasil lokal dan luka tidak dibuang")
	hud.queue_free()


func _test_greeter_free_order() -> void:
	var pair = _fresh(7231)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var greeter = state.persons[1]
	state.greeter_person_id = greeter.person_id
	state.onboarding_done = {"bantu": true}
	var saved = state.to_dict(0)
	var restored = SimState.from_dict(saved)
	check(restored.greeter_person_id == greeter.person_id
		and bool(restored.onboarding_done.get("bantu", false)),
		"R7 greeter dan milestone awet di save")
	# Urutan bebas: makan dulu tercatat, bicara sesudah bantu jalan.
	me.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	me.food = 1
	me.hunger = 80.0
	engine.do_action("makan")
	check(bool(engine.last_result["ok"]),
		"R7 makan sebelum bicara tetap jalan")
	greeter.pos = me.pos + Vector2(1.2, 0)
	engine.do_action("bicara", greeter.person_id)
	check(bool(engine.last_result["ok"]),
		"R7 bicara sesudah aksi lain tidak kena jeda onboarding")


func _row_text(row: Node) -> String:
	var out = ""
	for node in row.get_children():
		if node is Label:
			out += String(node.text) + " "
		out += _row_text(node)
	return out


## help_plan satu sumber: preview dan eksekusi angka sama,
## termasuk bonus penyelesaian krisis sebelum produksi.
func _test_help_plan() -> void:
	# Bantuan ketiga stok 10: 10 + 18 bonus + 2,5 produksi
	# - 1 upah = 29,5 dan pemain menerima satu pangan.
	var pair = _fresh(7301)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var pasar = state.world.find_kind("pasar", "A")
	me.pos = pasar.pos + Vector2(pasar.radius + 1.0, 0)
	me.food = 0
	me.fatigue = 0.0
	state.field_by_village["A"] = 10.0
	state.tension_food = true
	state.tension_village = "A"
	state.tension_help = 2
	var rng_before = state.rng.state
	var prev = SimPreview.all(engine, -1, pasar.building_id, Vector2(0, 1))
	check(String(prev["bantu"]["wage_kind"]) == "pangan"
		and String(prev["bantu"]["desc"]).contains("Upah 1 pangan"),
		"preview bantuan ketiga menjanjikan upah pangan")
	check(state.rng.state == rng_before
		and float(state.field_by_village["A"]) == 10.0
		and state.tension_help == 2,
		"preview bantu murni nol RNG nol mutasi")
	var plan = engine.actions.help_plan(me, null, pasar)
	check(float(plan["bonus"]) == 18.0
		and float(plan["production"]) == 2.5
		and float(plan["field_after"]) == 30.5
		and bool(plan["completes_tension"]),
		"rencana bonus produksi hasil sebelum upah persis")
	engine.actions._help_work(me, null, pasar)
	check(me.food == 1
		and absf(float(state.field_by_village["A"]) - 29.5) < 0.001
		and not state.tension_food,
		"eksekusi bantuan ketiga stok 29,5 upah masuk")
	# Bantuan kedua: belum bonus, tanpa upah.
	pair = _fresh(7302)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	pasar = state.world.find_kind("pasar", "A")
	me.pos = pasar.pos + Vector2(pasar.radius + 1.0, 0)
	me.food = 0
	me.fatigue = 0.0
	state.field_by_village["A"] = 10.0
	state.tension_food = true
	state.tension_village = "A"
	state.tension_help = 1
	plan = engine.actions.help_plan(me, null, pasar)
	check(String(plan["wage_kind"]) == "tanpa"
		and int(plan["help_progress"]) == 2
		and float(plan["bonus"]) == 0.0,
		"bantuan kedua tanpa bonus tanpa upah")
	engine.actions._help_work(me, null, pasar)
	check(me.food == 0 and state.tension_help == 2
		and absf(float(state.field_by_village["A"]) - 12.5) < 0.001,
		"eksekusi bantuan kedua persis rencana")
	# Ambang pilih kasih 22 beda dari ambang upah di atas 25.
	# Stok 21,9 dan 22,5 hasil 2,5 tanpa upah tapi keluar kelas
	# tipis, stok 22,51 upah 1. Eksekusi langsung tanpa tick
	# kebutuhan supaya angka hasil dan upah persis rencana.
	for stock in [21.9, 22.5, 22.51]:
		pair = _fresh(7303)
		state = pair[0]
		engine = pair[1]
		me = state.player()
		pasar = state.world.find_kind("pasar", "A")
		me.pos = pasar.pos + Vector2(pasar.radius + 1.0, 0)
		me.food = 0
		me.fatigue = 0.0
		state.field_by_village["A"] = stock
		plan = engine.actions.help_plan(me, null, pasar)
		var wage_expected = 1 if stock > 22.5 else 0
		check(String(plan["wage_kind"]) == ("pangan" if wage_expected else "tanpa")
			and float(plan["production"]) == 2.5,
			"batas upah stok %s" % str(stock))
		var help_prev = SimPreview.all(engine, -1,
			pasar.building_id, Vector2(0, 1))
		if wage_expected:
			check(String(help_prev["bantu"]["desc"]).contains("Upah 1 pangan"),
				"preview bantu stok 22,51 upah pangan")
		else:
			check(String(help_prev["bantu"]["desc"]).contains(
					"Tanpa upah · pangan untuk desa")
				and not String(help_prev["bantu"]["desc"]).contains("tipis"),
				"preview bantu stok %s tanpa upah bukan tipis" % str(stock))
		var help_msg = engine.actions._help_work(me, null, pasar)
		check(me.food == wage_expected
			and float(state.field_by_village["A"]) >= 22.0
			and (wage_expected == 1 or (
				help_msg.contains("2,5 pangan")
				and help_msg.contains("Tanpa upah · pangan untuk desa"))),
			"hasil bantu stok %s upah %d stok keluar tipis" % [
				str(stock), wage_expected])
	# Alat wajah lama tidak dihitung, alat sendiri produksi 4.
	pair = _fresh(7304)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	pasar = state.world.find_kind("pasar", "A")
	me.pos = pasar.pos + Vector2(pasar.radius + 1.0, 0)
	state.field_by_village["A"] = 20.0
	var tool = BuildingRecord.new()
	tool.building_id = 99901
	tool.kind = "alat"
	tool.village = "A"
	tool.pos = me.pos
	tool.owner_person_id = 999
	tool.condition = 100.0
	state.world.buildings.append(tool)
	check(float(engine.actions.help_plan(me, null, pasar)["production"]) == 2.5,
		"alat wajah lama tidak menaikkan produksi")
	tool.owner_person_id = me.person_id
	check(float(engine.actions.help_plan(me, null, pasar)["production"]) == 4.0,
		"alat sendiri produksi 4")
	# Bengkel berhenti: angkut bara, krisis tidak maju.
	pair = _fresh(7305)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var shop = state.world.find_kind("bengkel", "A")
	me.pos = shop.pos + Vector2(shop.radius + 1.0, 0)
	me.food = 0
	me.wood = 0
	me.fatigue = 0.0
	state.workshop_by_village["A"] = false
	state.coal_by_village["A"] = 1.0
	state.tension_food = true
	state.tension_village = "A"
	state.tension_help = 2
	plan = engine.actions.help_plan(me, null, shop)
	check(String(plan["wage_kind"]) == "bara"
		and not bool(plan["completes_tension"]),
		"bengkel berhenti rencana angkut bara")
	engine.actions._help_work(me, null, shop)
	check(float(state.coal_by_village["A"]) == 3.0
		and me.food == 0 and me.wood == 0
		and state.tension_help == 2,
		"bengkel berhenti bara naik krisis tetap")
	# Kuil surplus mungkin, bukan pasti, preview tidak mengundi.
	pair = _fresh(7306)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var temple = state.world.find_kind("kuil", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	state.field_by_village["A"] = 50.0
	plan = engine.actions.help_plan(me, null, temple)
	check(String(plan["wage_kind"]) == "surplus-mungkin"
		and not bool(plan["certain"]),
		"kuil surplus upah mungkin bukan pasti")
	state.field_by_village["A"] = 30.0
	plan = engine.actions.help_plan(me, null, temple)
	check(String(plan["wage_kind"]) == "tanpa",
		"kuil tanpa surplus tanpa upah pangan")
	# Bantuan desa B saat A krisis tidak menyelesaikan A.
	pair = _fresh(7307)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var pasar_b = state.world.find_kind("pasar", "B")
	me.pos = pasar_b.pos + Vector2(pasar_b.radius + 1.0, 0)
	me.food = 0
	me.fatigue = 0.0
	state.field_by_village["B"] = 30.0
	state.tension_food = true
	state.tension_village = "A"
	state.tension_help = 2
	plan = engine.actions.help_plan(me, null, pasar_b)
	check(String(plan["village"]) == "B"
		and float(plan["bonus"]) == 0.0
		and String(plan["wage_kind"]) == "pangan",
		"bantuan B rencana desa B tanpa bonus A")
	engine.actions._help_work(me, null, pasar_b)
	check(state.tension_food and state.tension_help == 2
		and me.food == 1,
		"bantuan B tidak menyelesaikan krisis A")


## Pompa tetap bisa dipilih dari warga dekat sumur, desc_short
## dua baris, sasaran persis sumur, redup cooldown tidak kirim.
func _test_pump_cell_warga() -> void:
	var pair = _fresh(7401)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var greeter = state.persons[1]
	var well = state.world.find_kind("sumur", "A")
	me.pos = well.pos + Vector2(well.radius + 0.5, 0)
	greeter.pos = me.pos + Vector2(1.0, 0)
	var prev = SimPreview.all(engine, greeter.person_id, -1,
		Vector2(0, 1))
	check(int(prev["pompa"]["building_id"]) == well.building_id
		and int(prev["pompa"]["person_id"]) == -1
		and String(prev["pompa"]["desc_short"])
			== "A · pakai 0,1 bara\n≤0,25 pangan/jam",
		"preview pompa dekat penyapa membawa sumur dan desc_short")
	var hud = HudScript.new()
	root.add_child(hud)
	await process_frame
	hud.set_context_kind("warga", greeter.display_name)
	hud.set_action_previews(prev)
	hud.open_target()
	await process_frame
	var actions = hud._sheet_actions()
	check(actions.count("pompa") == 1, "lembar warga dekat sumur punya satu pompa")
	var pump_row := Ui.cell(hud, "pompa")
	await process_frame
	check(pump_row != null
		and _row_text(pump_row).contains("Nyalakan Pompa")
		and _row_text(pump_row).contains("A · pakai 0,1 bara")
		and _row_text(pump_row).contains("≤0,25 pangan/jam")
		and _row_text(pump_row).contains("5 mnt")
		and pump_row.size.x >= 64.0
		and pump_row.custom_minimum_size.y >= 64.0,
		"sel pompa label desc dua baris biaya area sentuh")
	var picked: Array = []
	hud.game_action.connect(func(a: String, pid: int, bid: int,
			v: String) -> void: picked.append([a, pid, bid, v]))
	if pump_row != null:
		pump_row.pressed.emit()
	check(picked.size() == 1
		and String(picked[0][0]) == "pompa"
		and int(picked[0][1]) == -1
		and int(picked[0][2]) == well.building_id
		and String(picked[0][3]) == "A"
		and not hud._sheet.visible,
		"tap pompa kirim sasaran sumur persis bukan warga")
	# Cooldown menampilkan alasan langsung dan benar-benar mematikan tombol.
	engine.do_action("pompa", -1, well.building_id)
	prev = SimPreview.all(engine, greeter.person_id, -1,
		Vector2(0, 1))
	hud.set_action_previews(prev)
	hud.open_target()
	await process_frame
	actions = hud._sheet_actions()
	pump_row = Ui.cell(hud, "pompa")
	await process_frame
	check(actions.has("pompa") and pump_row != null and pump_row.disabled
		and _row_text(pump_row).contains("Matikan Pompa")
		and _row_text(pump_row).contains("baru saja diubah")
		and not bool(prev["pompa"]["ok"]),
		"sel pompa cooldown tetap tampil nonaktif dengan alasan")
	if pump_row != null:
		Ui.tap(pump_row)
	check(picked.size() == 1 and hud._sheet.visible,
		"tap pompa cooldown nol aksi sheet tetap")
	hud._close_sheet()
	# Jauh dari sumur tidak ada tombol pompa yang keliru.
	me.pos = Vector2(0, -45)
	greeter.pos = me.pos + Vector2(1.0, 0)
	prev = SimPreview.all(engine, greeter.person_id, -1,
		Vector2(0, 1))
	hud.set_action_previews(prev)
	hud.open_target()
	await process_frame
	actions = hud._sheet_actions()
	check(int(prev["pompa"]["building_id"]) == -1
		and not actions.has("pompa"),
		"lembar warga jauh sumur tanpa pompa")
	hud.queue_free()
