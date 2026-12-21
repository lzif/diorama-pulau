extends SceneTree
## Uji fase 9: festival panen bergantung isi lumbung.
## Ambang A 86 biaya 50, B 72 biaya 36, sisa minimal 36.
## Inflow diturunkan fix round 0.3.1 supaya stok alami
## penutupan tidak mentok cap dan urunan 1 bisa menentukan.

const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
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
	out.append({"pos": Vector2(-33, 12), "radius": 6.6, "name": "ladang"})
	out.append({"pos": Vector2(21, 31.5), "radius": 6.6, "name": "ladangB"})
	out.append({"pos": Vector2(-5, -25), "radius": 0.9, "name": "pohon0"})
	out.append({"pos": Vector2(8, -28), "radius": 0.9, "name": "batu0"})
	return out


## Keadaan tepat sebelum penutupan festival hari 15.
func make_state(seed_v: int, stock_a: float, stock_b: float) -> Array:
	var state = SimState.create(occupied(), seed_v)
	var engine = SimEngine.new(state)
	state.day = 15
	state.minute_of_day = 1079.0
	for v in ["A", "B"]:
		var record = engine.festival.record_for(v)
		record.event_day = 15
		record.status = "berlangsung"
		record.choice = ""
	state.field_by_village["A"] = stock_a
	state.field_by_village["B"] = stock_b
	state.player().pos = Geo.VILLAGE_A
	state.player().food = 1
	state.player().fatigue = 0.0
	return [state, engine]


func chronicle_has(state, needle: String) -> bool:
	for entry in state.chronicle:
		if String(entry.get("text", "")).contains(needle):
			return true
	return false


func _init() -> void:
	_test_opening()
	_test_threshold_choices()
	_test_tension_and_limits()
	_test_witness_and_death()
	_test_load_and_catchup()
	_test_migration()
	_test_sim30()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_opening() -> void:
	var state = SimState.create(occupied(), 91001)
	var engine = SimEngine.new(state)
	state.day = 14
	state.minute_of_day = 1439.0
	engine.tick()
	check(state.day == 15 and state.season() == "gugur",
		"hari 15 adalah hari pertama gugur")
	check(engine.festival.record_for("A").status == "berlangsung"
		and engine.festival.record_for("B").status == "berlangsung",
		"festival dibuka dua desa hari pertama gugur")
	# Undangan lewat Bicara.
	var near = state.persons[1]
	near.pos = state.player().pos + Vector2(1.0, 0)
	for p in state.persons:
		if p.person_id not in [near.person_id, state.player_person_id]:
			p.pos = Vector2(0, -45)
	var msg = engine.do_action("bicara")
	check(msg.contains("pesta panen"),
		"warga mengundang lewat bicara: " + msg)


func _test_threshold_choices() -> void:
	# 85 + 1 urunan menjadi 86 lalu pesta memakai 50 sisa 36.
	var pair = make_state(91002, 85.0, 90.0)
	var state = pair[0]
	var engine = pair[1]
	var trust_before = float(state.trust_by_village["A"])
	var msg = engine.do_action("urunan-pesta")
	check(msg.contains("urunan"), "urunan diterima di alun-alun")
	check(engine.festival.record_for("A").status == "berhasil",
		"85 tambah 1 mencapai ambang pesta berhasil")
	check(absf(float(state.field_by_village["A"]) - 36.0) < 0.01,
		"stok sesudah pesta sisa 36 cadangan aman")
	check(float(state.trust_by_village["A"]) >= trust_before + 3.0 - 0.01,
		"kepercayaan desa naik 3 sesudah pesta")
	check(chronicle_has(state, "Pesta panen desa A berhasil"),
		"hasil pesta masuk kronik dengan sisa stok")
	# Kumpul di alun-alun sampai 20.00.
	state.minute_of_day = 1140.0
	var villager = state.persons[1]
	var dest = engine._schedule_target(villager)
	check(villager.activity == "pesta panen"
		and dest.distance_to(Geo.VILLAGE_A) < 8.0,
		"warga kumpul di alun-alun sesudah pesta berhasil")
	# 86 dikurangi 1 ambil jatah menjadi 85 lalu pesta batal.
	pair = make_state(91003, 86.0, 90.0)
	state = pair[0]
	engine = pair[1]
	msg = engine.do_action("ambil-jatah")
	check(msg.contains("ambil jatah"), "ambil jatah diterima")
	check(engine.festival.record_for("A").status == "batal"
		and absf(float(state.field_by_village["A"]) - 85.0) < 0.01,
		"86 kurang 1 di bawah ambang pesta batal stok disimpan")
	check(chronicle_has(state, "Pesta panen desa A batal"),
		"alasan batal masuk kronik")
	# 86 dibiarkan jadi 36, B 72 jadi 36, B 71 batal.
	pair = make_state(91004, 86.0, 72.0)
	state = pair[0]
	engine = pair[1]
	engine.do_action("abaikan-pesta")
	check(not engine.last_result.ok and engine.festival.record_for("A").choice == "",
		"tidak memilih tetap membiarkan keputusan terbuka")
	for i in 2:
		engine.tick()
	check(engine.festival.record_for("A").status == "berhasil"
		and absf(float(state.field_by_village["A"]) - 36.0) < 0.01,
		"86 dibiarkan pesta berhasil sisa 36")
	check(engine.festival.record_for("B").status == "berhasil"
			and absf(float(state.field_by_village["B"]) - 36.0) < 0.01,
		"ambang B 72 pesta berhasil sisa 36 di atas krisis 22")
	pair = make_state(91014, 10.0, 71.0)
	state = pair[0]
	engine = pair[1]
	for i in 2:
		engine.tick()
	check(engine.festival.record_for("B").status == "batal"
			and absf(float(state.field_by_village["B"]) - 71.0) < 0.01,
		"stok B 71 di bawah ambang 72 batal stok disimpan")


func _test_tension_and_limits() -> void:
	# Krisis di B saat A berpesta.
	var pair = make_state(91005, 90.0, 15.0)
	var state = pair[0]
	var engine = pair[1]
	state.tension_food = true
	state.tension_village = "B"
	state.tension_started_day = state.day
	for i in 2:
		engine.tick()
	check(engine.festival.record_for("A").status == "berhasil",
		"desa A berpesta saat B krisis")
	check(engine.festival.record_for("B").status == "batal"
		and chronicle_has(state, "lumbung sedang genting"),
		"desa B krisis batal dengan alasan genting")
	check(absf(float(state.field_by_village["B"]) - 15.0) < 0.01,
		"stok desa krisis tidak dipotong pesta")
	# Batas stok penuh kosong dan tas kosong dijelaskan, pilihan
	# tidak terkunci oleh penolakan.
	pair = make_state(91006, 120.0, 90.0)
	state = pair[0]
	engine = pair[1]
	var msg = engine.do_action("urunan-pesta")
	check(msg.contains("penuh")
		and engine.festival.record_for("A").choice == "",
		"lumbung penuh urunan ditolak pilihan belum terkunci")
	state.field_by_village["A"] = 0.0
	msg = engine.do_action("ambil-jatah")
	check(msg.contains("kosong")
		and engine.festival.record_for("A").choice == "",
		"lumbung kosong ambil jatah ditolak")
	state.player().food = 0
	state.field_by_village["A"] = 50.0
	msg = engine.do_action("urunan-pesta")
	check(msg.contains("Tasmu kosong"),
		"tas kosong urunan ditolak")
	# Di luar alun-alun tidak bisa memilih.
	state.player().pos = Vector2(0, -45)
	msg = engine.do_action("ambil-jatah")
	check(msg.contains("Tidak ada pesta"),
		"di luar alun-alun pilihan pesta ditolak")


func _test_witness_and_death() -> void:
	# Tanpa saksi tidak ada nama baik.
	var pair = make_state(91007, 85.0, 90.0)
	var state = pair[0]
	var engine = pair[1]
	for p in state.persons:
		if p.person_id != state.player_person_id:
			p.pos = Vector2(0, -45)
	var rep_before: Array = state.reputation.get(
		"warga:" + str(state.player_person_id), [0, 0, 0, 0]).duplicate()
	engine.do_action("urunan-pesta")
	var rep_after: Array = state.reputation.get(
		"warga:" + str(state.player_person_id), [0, 0, 0, 0])
	check(rep_after == rep_before,
		"urunan tanpa saksi tidak memberi nama baik")
	# Dengan saksi nama baik datang.
	pair = make_state(91008, 85.0, 90.0)
	state = pair[0]
	engine = pair[1]
	state.persons[1].pos = state.player().pos + Vector2(2.0, 0)
	engine.do_action("urunan-pesta")
	rep_after = state.reputation.get(
		"warga:" + str(state.player_person_id), [0, 0, 0, 0])
	check(float(rep_after[1]) > 0.0,
		"urunan bersaksi memberi nama baik")
	# Satu pilihan per acara, ganti wajah tidak menggandakan.
	# Pilihan kedua dicoba sebelum penyelesaian pukul 18.00.
	state.minute_of_day = 1000.0
	engine.festival.record_for("A").status = "berlangsung"
	engine.debug_kill_player()
	var fresh = state.player()
	fresh.pos = Geo.VILLAGE_A
	fresh.food = 1
	var msg = engine.do_action("ambil-jatah")
	check(msg.contains("sudah memilih"),
		"wajah baru tidak bisa memilih lagi acara yang sama")
	# Mati sesudah mengambil jatah, hasil tetap diputus sekali.
	pair = make_state(91009, 90.0, 90.0)
	state = pair[0]
	engine = pair[1]
	engine.do_action("ambil-jatah")
	engine.debug_kill_player()
	for i in 3:
		engine.tick()
	check(engine.festival.record_for("A").status == "berhasil",
		"mati sesudah ambil jatah pesta tetap diputus")


func _test_load_and_catchup() -> void:
	# Load pukul 17.59 lalu tick melintasi 18.00.
	var pair = make_state(91010, 90.0, 90.0)
	var state = pair[0]
	var path_save = "user://test-festival-load.json"
	SaveManager.save(state, path_save)
	var restored = SimState.restore(SaveManager.load_dict(path_save),
		occupied())
	var engine = SimEngine.new(restored)
	check(engine.festival.record_for("A").status == "berlangsung",
		"record festival awet lewat save load")
	engine.tick()
	engine.tick()
	check(engine.festival.record_for("A").status == "berhasil"
		and absf(float(restored.field_by_village["A"]) - 40.0) < 0.01,
		"load 17.59 penyelesaian 18.00 debit sekali")
	# Catch-up melintasi 18.00 tanpa debit ganda.
	pair = make_state(91011, 90.0, 90.0)
	state = pair[0]
	state.minute_of_day = 1020.0
	SaveManager.save(state, path_save)
	restored = SimState.restore(SaveManager.load_dict(path_save),
		occupied())
	engine = SimEngine.new(restored)
	var applied = SaveManager.apply_catchup(restored, engine, 1000,
		1000 + 7200, path_save)
	check(applied == 120
		and engine.festival.record_for("A").status == "berhasil"
		and absf(float(restored.field_by_village["A"]) - 40.0) < 0.01,
		"catch-up melintasi 18.00 debit tepat sekali")
	var again = SimState.restore(SaveManager.load_dict(path_save),
		occupied())
	var engine2 = SimEngine.new(again)
	for i in 60:
		engine2.tick()
	check(absf(float(again.field_by_village["A"]) - 40.0) < 0.01,
		"buka ulang tidak memotong stok lagi")


func _test_migration() -> void:
	var state = SimState.create(occupied(), 91012)
	var v5 = state.to_dict(0)
	v5["schema_version"] = 5
	v5.erase("festival")
	v5["day"] = 15
	v5["minute"] = 600.0
	var path_save = "user://test-festival-v5.json"
	var f = FileAccess.open(path_save, FileAccess.WRITE)
	f.store_string(JSON.stringify(v5))
	f.close()
	var r = SaveManager.load_with_status(path_save)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v5 termigrasi ke v10")
	var restored = SimState.restore(r["dict"], occupied())
	var engine = SimEngine.new(restored)
	for i in 600:
		engine.tick()
	check(not chronicle_has(restored, "Pesta panen"),
		"save lama melewati pembukaan tidak ada potongan surut")
	restored.day = 42
	restored.minute_of_day = 1439.0
	engine.tick()
	check(engine.festival.record_for("A").status == "berlangsung",
		"gugur berikutnya festival dibuka lagi")


func _test_sim30() -> void:
	for seed_v in [20261216, 777]:
		var state = SimState.create(occupied(), seed_v)
		var engine = SimEngine.new(state)
		var stock_at_close = {}
		# Skenario konsumsi sama dengan uji keseimbangan rilis sebelumnya.
		# Kini pemain memilih satu mangkuk saat lapar.
		while state.day <= 30:
			# Jaga agar langkah makan 10 menit tidak melompati sampel 17.59.
			var sampling = state.day == 15 and state.minute_of_day >= 1069 and state.minute_of_day <= 1079
			if state.player().hunger > 82 and not sampling:
				engine.do_action("makan-lumbung")
				if not engine.last_result.ok:
					engine.tick()
			else:
				engine.tick()
			if state.day == 15 and int(state.minute_of_day) == 1079:
				stock_at_close["A"] = float(state.field_by_village["A"])
				stock_at_close["B"] = float(state.field_by_village["B"])
		var results = 0
		for entry in state.chronicle:
			if String(entry.get("kind", "")) == "pesta":
				results += 1
		var alive = 0
		for p in state.persons:
			if p.alive:
				alive += 1
		print("SIM30-FESTIVAL seed=%d stok_tutup_A=%.1f B=%.1f hasil=%d alive=%d" % [
			seed_v, stock_at_close.get("A", -1.0),
			stock_at_close.get("B", -1.0), results, alive])
		check(results == 2,
			"Sim30 seed %d tepat satu hasil per desa" % seed_v)
		check(alive == 25 and state.deaths == 0,
			"Sim30 seed %d desa tidak kolaps sesudah festival" % seed_v)
		check(float(stock_at_close.get("A", 999.0)) < 100.0
				and float(stock_at_close.get("B", 999.0)) < 100.0,
			"Sim30 seed %d stok alami penutupan tidak mentok cap" % seed_v)
		# Besoknya kerja jalan lagi.
		state.minute_of_day = 600.0
		var worker = state.persons[1]
		engine._schedule_target(worker)
		check(worker.activity == "kerja",
			"seed %d kerja jalan lagi sesudah festival" % seed_v)
