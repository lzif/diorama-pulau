extends SceneTree
## Uji fase 10: warga belajar Sembuh, gelar atas nama sendiri,
## Nabi Lumbung per pelaku, Sim30 skenario jadwal alami.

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


func find_job(state, job: String, village: String):
	for p in state.persons:
		if p.job == job and p.village == village and p.alive:
			return p
	return null


## Dunia terisolasi pukul 18.59, kuil A siap, semua jauh kecuali
## yang ditempatkan tes sendiri.
func make_state(seed_v: int) -> Array:
	var state = SimState.create(occupied(), seed_v)
	var engine = SimEngine.new(state)
	state.minute_of_day = 1139.0
	state.belief_by_village["A"] = 60.0
	state.belief_by_village["B"] = 60.0
	for p in state.persons:
		if p.person_id != state.player_person_id:
			p.pos = Vector2(0, -45)
			p.path.clear()
			p.health = 100.0
			p.fatigue = 20.0
	state.player().pos = Geo.VILLAGE_A
	return [state, engine]


func at_temple(state, person, village: String = "A") -> void:
	var temple = state.world.find_kind("kuil", village)
	person.pos = temple.pos + Vector2(temple.radius + 2.0, 0)


func _init() -> void:
	_test_learning()
	_test_serving()
	_test_request()
	_test_nabi()
	_test_migration()
	_test_sim30_scenario()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_learning() -> void:
	var pair = make_state(101001)
	var state = pair[0]
	var engine = pair[1]
	var priest = find_job(state, "pendeta", "A")
	var student = state.persons[1]
	student.loyalty = 0.9
	at_temple(state, priest)
	at_temple(state, student)
	engine.tick()
	check(student.heal_progress == 1, "pelajaran pertama di kuil pukul 19.00")
	state.minute_of_day = 1139.0
	engine.tick()
	check(student.heal_progress == 1,
		"hari yang sama tidak belajar dua kali")
	state.day += 1
	state.minute_of_day = 1139.0
	at_temple(state, priest)
	at_temple(state, student)
	engine.tick()
	check(student.heal_progress == 2, "dua hari belajar membuat mahir")
	var chronicled = false
	for entry in state.chronicle:
		if String(entry.get("text", "")).contains(student.display_name) \
				and String(entry.get("text", "")).contains("belajar Sembuh"):
			chronicled = true
	check(chronicled, "kelulusan murid masuk kronik bernama")
	# Syarat gagal: kuil hancur, guru mati, murid absen, belief rendah.
	for mode in ["kuil-hancur", "guru-mati", "murid-absen", "belief-rendah"]:
		pair = make_state(101002)
		state = pair[0]
		engine = pair[1]
		priest = find_job(state, "pendeta", "A")
		student = state.persons[1]
		at_temple(state, priest)
		at_temple(state, student)
		if mode == "kuil-hancur":
			state.world.find_kind("kuil", "A").condition = 0.0
		elif mode == "guru-mati":
			priest.alive = false
		elif mode == "murid-absen":
			student.pos = Vector2(0, -45)
		else:
			state.belief_by_village["A"] = 30.0
		engine.tick()
		check(student.heal_progress == 0,
			"tidak belajar saat " + mode)
	# Prioritas: yang sudah mulai didahulukan dari loyalitas.
	pair = make_state(101003)
	state = pair[0]
	engine = pair[1]
	priest = find_job(state, "pendeta", "A")
	var started = state.persons[1]
	var loyal = state.persons[2]
	started.heal_progress = 1
	started.loyalty = 0.1
	loyal.loyalty = 0.99
	at_temple(state, priest)
	at_temple(state, started)
	at_temple(state, loyal)
	engine.tick()
	check(started.heal_progress == 2 and loyal.heal_progress == 0,
		"murid yang sudah mulai diprioritaskan")


func _test_serving() -> void:
	var pair = make_state(101011)
	var state = pair[0]
	var engine = pair[1]
	var master = state.persons[1]
	var patient = state.persons[2]
	master.heal_progress = 2
	at_temple(state, master)
	patient.pos = master.pos + Vector2(2.0, 0)
	patient.health = 50.0
	var tick_before = state.tick_count
	engine.tick()
	check(patient.health >= 74.0, "murid mahir merawat pasien terdekat")
	check(master.health == 97.0 and master.fatigue >= 32.0,
		"penyembuh membayar kesehatan dan lelah")
	check(master.busy_until_tick == state.tick_count + 30,
		"penyembuh sibuk 30 menit tanpa tick bersarang")
	check(state.tick_count - tick_before == 1,
		"perawatan mandiri nol pemanggilan tick bersarang")
	var rep: Array = state.reputation.get(
		"kuil:" + str(master.person_id), [0, 0, 0, 0])
	check(float(rep[1]) == 3.0,
		"hormat kuil naik 3 untuk penyembuh bersaksi")
	# Satu layanan per desa per hari.
	var patient2 = state.persons[3]
	patient2.pos = master.pos + Vector2(1.0, 0)
	patient2.health = 40.0
	state.minute_of_day = 1139.0
	master.busy_until_tick = 0
	engine.tick()
	check(patient2.health <= 41.0,
		"layanan kedua hari yang sama tidak jalan")
	# Pasien sudah pulih: nol perawatan, layanan tidak hangus.
	pair = make_state(101012)
	state = pair[0]
	engine = pair[1]
	master = state.persons[1]
	master.heal_progress = 2
	at_temple(state, master)
	patient = state.persons[2]
	patient.pos = master.pos + Vector2(2.0, 0)
	patient.health = 90.0
	engine.tick()
	check(int(state.heal_service_day["A"]) != state.day,
		"tanpa pasien nol perawatan layanan tidak hangus")
	# Baru lulus malam ini belum melayani malam ini.
	pair = make_state(101013)
	state = pair[0]
	engine = pair[1]
	priest_setup(state)
	var student = state.persons[1]
	student.heal_progress = 1
	student.loyalty = 0.9
	at_temple(state, student)
	patient = state.persons[2]
	patient.pos = student.pos + Vector2(2.0, 0)
	patient.health = 50.0
	engine.tick()
	check(student.heal_progress == 2 and patient.health <= 51.0,
		"baru lulus belum melayani di cek yang sama")
	# Dua desa pada tick yang sama.
	pair = make_state(101014)
	state = pair[0]
	engine = pair[1]
	var master_a = state.persons[1]
	var patient_a = state.persons[2]
	var master_b = null
	var patient_b = null
	for p in state.persons:
		if p.village == "B" and master_b == null:
			master_b = p
		elif p.village == "B" and patient_b == null:
			patient_b = p
	master_a.heal_progress = 2
	master_b.heal_progress = 2
	at_temple(state, master_a, "A")
	at_temple(state, master_b, "B")
	patient_a.pos = master_a.pos + Vector2(2.0, 0)
	patient_a.health = 50.0
	patient_b.pos = master_b.pos + Vector2(2.0, 0)
	patient_b.health = 50.0
	engine.tick()
	check(patient_a.health >= 74.0 and patient_b.health >= 74.0,
		"dua desa melayani pada tick yang sama")
	# Catch-up tidak merawat badan pemain otomatis.
	pair = make_state(101015)
	state = pair[0]
	engine = pair[1]
	master = state.persons[1]
	master.heal_progress = 2
	at_temple(state, master)
	state.player().pos = master.pos + Vector2(2.0, 0)
	state.player().health = 50.0
	state.catchup_mode = true
	engine.tick()
	check(state.player().health <= 51.0,
		"badan pemain tidak dirawat otomatis saat catch-up")


func priest_setup(state) -> void:
	var priest = find_job(state, "pendeta", "A")
	at_temple(state, priest)


func _test_request() -> void:
	var pair = make_state(101021)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var master = state.persons[1]
	master.heal_progress = 2
	master.pos = me.pos + Vector2(2.0, 0)
	me.health = 50.0
	var tick_before = state.tick_count
	var msg = engine.do_action("minta-rawat")
	check(msg.contains(master.display_name) and me.health >= 74.0,
		"minta dirawat menyebut nama penyembuh dan memulihkan")
	check(state.tick_count - tick_before == 30,
		"meminta dirawat membayar 30 menit")
	# Tabrakan permintaan dan giliran mandiri: layanan hangus.
	var patient = state.persons[2]
	patient.pos = master.pos + Vector2(1.0, 0)
	patient.health = 40.0
	state.minute_of_day = 1139.0
	master.busy_until_tick = 0
	engine.tick()
	check(patient.health <= 41.0,
		"permintaan pemain memakai jatah layanan hari itu")
	# Penolakan beralasan.
	pair = make_state(101022)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var novice = state.persons[1]
	novice.pos = me.pos + Vector2(2.0, 0)
	me.health = 50.0
	msg = engine.do_action("minta-rawat")
	check(msg.contains("belum belajar"),
		"warga belum mahir menolak dengan alasan")
	novice.heal_progress = 2
	novice.fatigue = 95.0
	msg = engine.do_action("minta-rawat")
	check(msg.contains("terlalu lelah"),
		"penyembuh lelah menolak dengan alasan")
	novice.fatigue = 20.0
	novice.busy_until_tick = state.tick_count + 30
	msg = engine.do_action("minta-rawat")
	check(msg.contains("baru bekerja"),
		"penyembuh sibuk menolak dengan alasan")


func _test_nabi() -> void:
	var pair = make_state(101031)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	# Ritual bersaksi mencatat kontribusi, tanpa saksi tidak.
	var temple = state.world.find_kind("kuil", "A")
	me.pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	me.food = 2
	state.persons[1].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ritual")
	check(me.miracle_contrib == 6.0,
		"ritual bersaksi mencatat kontribusi pelaku")
	state.action_cooldowns.clear()
	for p in state.persons:
		if p.person_id != me.person_id:
			p.pos = Vector2(0, -45)
	engine.do_action("ritual")
	check(me.miracle_contrib == 6.0 and state.dependence >= 12.0,
		"ritual tanpa saksi ketergantungan naik kontribusi tidak")
	# Ambang ganda.
	state.dependence = 80.0
	me.miracle_contrib = 75.0
	engine.powers._check_nabi(me)
	check(not state.has_title("kuil", "Nabi Lumbung", me.person_id),
		"kontribusi tepat 75 belum cukup Nabi Lumbung")
	me.miracle_contrib = 76.0
	engine.powers._check_nabi(me)
	check(state.has_title("kuil", "Nabi Lumbung", me.person_id),
		"dua ambang di atas 75 memberi Nabi Lumbung")
	var old_id = me.person_id
	engine.debug_kill_player()
	check(state.has_title("kuil", "Nabi Lumbung", old_id),
		"gelar Nabi Lumbung lama dipertahankan")
	check(state.player().miracle_contrib == 0.0
		and not state.has_title("kuil", "Nabi Lumbung",
			state.player_person_id),
		"wajah baru mulai nol tidak mewarisi Nabi Lumbung")


func _test_migration() -> void:
	var pair = make_state(101041)
	var state = pair[0]
	var v6 = state.to_dict(0)
	v6["schema_version"] = 6
	v6.erase("heal_service_day")
	for p in v6["persons"]:
		p.erase("heal_progress")
		p.erase("miracle_contrib")
	var path_save = "user://test-apprentice-v6.json"
	var f = FileAccess.open(path_save, FileAccess.WRITE)
	f.store_string(JSON.stringify(v6))
	f.close()
	var r = SaveManager.load_with_status(path_save)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v6 termigrasi ke v10")
	var restored = SimState.restore(r["dict"], occupied())
	check(restored.persons[1].heal_progress == 0
		and restored.persons[1].miracle_contrib == 0.0,
		"progres dan kontribusi lama default nol")


## Skenario jadwal alami: kepercayaan tinggi menarik warga loyal
## kumpul di kuil sore. Belajar dua malam, lima perawatan
## bersaksi lima malam, gelar lahir tanpa menyetel skor.
func _test_sim30_scenario() -> void:
	var state = SimState.create(occupied(), 777)
	var engine = SimEngine.new(state)
	state.trust_by_village["A"] = 85.0
	state.belief_by_village["A"] = 60.0
	var priest = find_job(state, "pendeta", "A")
	priest.loyalty = 0.95
	var student = null
	var neighbors: Array = []
	for p in state.persons:
		if p.village == "A" and p.job != "pendeta" \
				and p.person_id != state.player_person_id:
			p.loyalty = 0.95
			if student == null:
				student = p
			else:
				neighbors.append(p)
	student.loyalty = 0.99
	state.minute_of_day = 1000.0
	var heals = 0
	var saved_between = false
	for day_i in 12:
		# Picu kebutuhan pertolongan menjelang cek 19.00: tetangga
		# terdekat penyembuh dibuat sakit.
		while int(state.minute_of_day) < 1130:
			engine.tick()
		if student.heal_progress >= 2 and heals < 5:
			var best = null
			var best_d = 999.0
			for n in neighbors:
				if n.alive and n.pos.distance_to(student.pos) < best_d:
					best_d = n.pos.distance_to(student.pos)
					best = n
			if best != null:
				best.health = 50.0
				print("  malam %d pasien %s jarak %.1f lelah murid %.0f" % [
					day_i, best.display_name, best_d, student.fatigue])
		var service_before = int(state.heal_service_day["A"])
		while int(state.minute_of_day) < 1200:
			engine.tick()
		if int(state.heal_service_day["A"]) != service_before:
			heals += 1
		print("  hari %d progres %d layanan %d hormat %.0f" % [
			state.day, student.heal_progress, heals,
			float(state.reputation.get(
				"kuil:" + str(student.person_id), [0, 0, 0, 0])[1])])
		if day_i == 0 and not saved_between:
			# Load di antara dua pelajaran, ID yang sama lanjut.
			var path_save = "user://test-apprentice-mid.json"
			SaveManager.save(state, path_save)
			var keep_id = student.person_id
			state = SimState.restore(SaveManager.load_dict(path_save),
				occupied())
			engine = SimEngine.new(state)
			student = state.person_by_id(keep_id)
			neighbors.clear()
			for p in state.persons:
				if p.village == "A" and p.job != "pendeta" \
						and p.person_id != state.player_person_id \
						and p.person_id != keep_id:
					neighbors.append(p)
			saved_between = true
			check(student != null and student.heal_progress == 1,
				"load di antara pelajaran ID sama progres utuh")
		while int(state.minute_of_day) != 1000:
			engine.tick()
		if heals >= 5:
			break
	check(student.heal_progress >= 2,
		"murid mahir lewat jadwal kumpul alami")
	check(heals >= 5, "lima perawatan mandiri terjadi")
	check(state.has_title("kuil", "Tangan Berkah", student.person_id),
		"NPC bergelar Tangan Berkah atas namanya sendiri")
	check(not state.has_title("kuil", "Tangan Berkah",
			state.player_person_id),
		"gelar penyembuh tidak masuk panel pemain")
	var chronicled = false
	for entry in state.chronicle:
		if String(entry.get("text", "")).contains(student.display_name) \
				and String(entry.get("text", "")).contains("Tangan Berkah"):
			chronicled = true
	check(chronicled, "kronik gelar menyebut nama penyembuh")
	# Lanjut sampai hari 31.
	while state.day < 31:
		engine.tick()
	var alive = 0
	for p in state.persons:
		if p.alive:
			alive += 1
	print("SIM30-APPRENTICE day=%d alive=%d heals=%d" % [
		state.day, alive, heals])
	check(alive == 25 and state.deaths == 0,
		"Sim30 skenario murid desa tidak kolaps")
	# Kontrol seed kedua.
	var control = SimState.create(occupied(), 20261216)
	var control_engine = SimEngine.new(control)
	for i in 30 * 1440:
		control_engine.tick()
	var alive_c = 0
	for p in control.persons:
		if p.alive:
			alive_c += 1
	check(alive_c == 25 and control.deaths == 0,
		"Sim30 kontrol seed 20261216 bersih fase 10")
