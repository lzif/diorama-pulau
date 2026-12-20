extends SceneTree
## Uji headless Fase 1a: aturan sim, kata kerja, kuasa, save, 30 hari.

const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const CreatureScript = preload("res://scripts/creature.gd")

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


func _init() -> void:
	var state = SimState.create(occupied(), 424242)
	var engine = SimEngine.new(state)
	check(state.persons.size() == 25, "25 person termasuk pemain, di bawah budget 40")
	check(state.player().person_id == 1, "pemain adalah person_id 1")
	check(state.world.buildings.size() >= 24, "bangunan jadi record data")
	check(state.world.height_at(-21, -7) > 2.0, "heightfield terbaca")
	var h0 = state.world.height_at(0, 0)
	state.world.mutate_height(0, 0, 1.5)
	check(state.world.height_at(0, 0) > h0, "heightfield bisa dimutasi")
	var path = engine.nav.find_path(Geo.VILLAGE_A + Vector2(3, 3),
		Geo.VILLAGE_A + Vector2(8, 0))
	check(path.size() > 1, "grid A star menemukan jalan")

	# Jadwal dan kebutuhan bergerak.
	var villager = state.persons[1]
	var hunger0 = villager.hunger
	for i in 600:
		engine.tick()
	check(state.minute_of_day > 1000.0, "waktu sim maju fixed tick")
	check(villager.hunger != hunger0 or villager.activity != "",
		"kebutuhan dan aktivitas warga berubah")

	# Kata kerja pemain.
	var me = state.player()
	var near = state.persons[1]
	me.pos = near.pos + Vector2(1.5, 0)
	me.food = 1
	var talk_target = engine.nearest_person(me.pos, 4.2)
	var msg = engine.do_action("bicara")
	check(talk_target != null and msg.contains(talk_target.display_name),
		"bicara menyebut warga dan keadaan")
	msg = engine.do_action("beri-makanan")
	check(me.food == 0 and near.food >= 1, "beri makanan berpindah tangan")
	# Warga bergerak selama biaya waktu aksi, dekati lagi target sama.
	me.pos = near.pos + Vector2(1.0, 0)
	msg = engine.do_action("ambil-makanan")
	check(me.food == 1, "ambil makanan kembali")
	var field = state.world.find_kind("ladang")
	me.pos = field.pos + Vector2(field.radius + 1.0, 0)
	var food_before = me.food
	me.hunger = 30.0
	msg = engine.do_action("bantu")
	check(me.food == food_before + 1, "bantu kerja memberi makanan")
	me.hunger = 80.0
	msg = engine.do_action("makan")
	check(me.hunger < 40.0, "makan menurunkan lapar")
	var house = state.world.find_kind("rumah", "A")
	me.pos = house.pos + Vector2(house.radius + 1.0, 0)
	me.fatigue = 90.0
	var day_before = state.day
	msg = engine.do_action("tidur")
	check(me.fatigue < 40.0 and state.minute_of_day < 500.0,
		"tidur memajukan ke pagi dan memulihkan lelah")
	me.pos = near.pos + Vector2(1.5, 0)
	var hit_target = engine.nearest_person(me.pos, 4.2)
	hit_target.health = 100.0
	msg = engine.do_action("pukul")
	check(hit_target.health < 100.0, "tindakan kasar berakibat")
	var rep = state.reputation.get(hit_target.faction + ":1", [0, 0, 0, 0])
	check(float(rep[0]) > 0.0, "reputasi keyed person_id berubah karena saksi")
	var fatigue_before = me.fatigue
	msg = engine.do_action("kuasa")
	check(me.fatigue > fatigue_before and msg.length() > 10,
		"kuasa cuaca kecil melelahkan badan sendiri")

	# Tiga kuasa kecil.
	state.coal = 0.0
	state.minute_of_day = 600.0
	engine.tick()
	# tick berikutnya tepat jam berikutnya memicu aturan per jam
	state.minute_of_day = 659.0
	engine.tick()
	check(not state.workshop_running, "bengkel berhenti tanpa batu bara")
	state.coal = 5.0
	state.minute_of_day = 719.0
	engine.tick()
	check(state.workshop_running, "bengkel jalan lagi ada batu bara")

	# Save, migrasi, backup rusak.
	var path_save = "user://test-fase1a-save.json"
	check(SaveManager.save(state, path_save) == OK, "save atomik berhasil")
	var size = FileAccess.get_file_as_string(path_save).length()
	print("SAVE SIZE BYTES: ", size)
	check(size > 1000 and size < 200000, "ukuran save wajar")
	var loaded = SaveManager.load_dict(path_save)
	check(int(loaded.get("seed", 0)) == 424242, "seed tersimpan")
	var restored = SimState.from_dict(loaded)
	check(restored.persons.size() == state.persons.size()
		and restored.day == state.day, "keadaan dunia pulih dari save")
	# Simpan lagi supaya backup generasi sebelumnya ada, lalu rusak utama.
	SaveManager.save(state, path_save)
	var f = FileAccess.open(path_save, FileAccess.WRITE)
	f.store_string("{rusak")
	f.close()
	var fallback = SaveManager.load_dict(path_save)
	check(not fallback.is_empty() and int(fallback.get("seed", 0)) == 424242,
		"save rusak jatuh ke backup")
	var migrated = SaveManager.migrate({"schema_version": 1, "seed": 7})
	check(int(migrated["schema_version"]) == 10, "migrasi schema v1 ke v10")
	check(SaveManager.catchup_minutes(1000, 1000 + 86400 * 30) == 1440,
		"catch-up dibatasi satu hari game")

	# Determinisme seed sama.
	var a = SimState.create(occupied(), 777)
	var b = SimState.create(occupied(), 777)
	var ea = SimEngine.new(a)
	var eb = SimEngine.new(b)
	for i in 1440:
		ea.tick()
		eb.tick()
	check(a.field_food == b.field_food
		and a.persons[3].pos == b.persons[3].pos
		and a.temple_trust == b.temple_trust,
		"RNG seed sama hasil sama")

	# Simulasi cepat 30 hari game.
	var s30 = SimState.create(occupied(), 20261216)
	var e30 = SimEngine.new(s30)
	var start_pos = {}
	for p in s30.persons:
		start_pos[p.person_id] = p.pos
	for i in 30 * 1440:
		e30.tick()
	var moved = 0
	var starving = 0
	var alive = 0
	var hunger_sum = 0.0
	for p in s30.persons:
		if p.pos.distance_to(start_pos.get(p.person_id, p.pos)) > 1.0:
			moved += 1
		if p.hunger > 95.0:
			starving += 1
		if p.alive:
			alive += 1
		hunger_sum += p.hunger
	print("SIM30 day=%d field_food=%.1f trust=%.1f coal=%.1f moved=%d starving=%d alive=%d avg_hunger=%.1f" % [
		s30.day, s30.field_food, s30.temple_trust, s30.coal, moved,
		starving, alive, hunger_sum / s30.persons.size()])
	check(s30.day >= 31, "30 hari game terlewati")
	check(moved >= 20, "warga tidak macet permanen")
	check(alive >= 25 and s30.deaths == 0, "desa tidak kolaps, pemain tanpa pengawasan tidak mati")
	check(starving <= 3, "kebutuhan berputar, tidak semua kelaparan")

	# --- Regresi fix round Fase 1a ---
	# 1. Migrasi v1 lewat load dari file asli, bukan migrate langsung.
	var v1_path = "user://test-v1-save.json"
	var vf = FileAccess.open(v1_path, FileAccess.WRITE)
	vf.store_string(JSON.stringify({"schema_version": 1, "seed": 99,
		"day": 7, "minute": 800.0, "player_x": -18.0, "player_z": -3.0,
		"saved_unix": 12345}))
	vf.close()
	var v1_loaded = SaveManager.load_dict(v1_path)
	check(int(v1_loaded.get("schema_version", 0)) == 10
		and int(v1_loaded.get("seed", 0)) == 99,
		"save v1 termigrasi lewat load file")
	var v1_state = SimState.restore(v1_loaded, occupied())
	check(v1_state.persons.size() == 25 and v1_state.day == 7
		and absf(v1_state.minute_of_day - 800.0) < 0.1
		and v1_state.player().pos.distance_to(Vector2(-18, -3)) < 0.1,
		"restore v1 membuat person dan menimpa keadaan lama")
	# 1b. File utama rusak tidak menimpa backup bagus saat save.
	var bak_path = "user://test-backup-save.json"
	SaveManager.save(state, bak_path)
	SaveManager.save(state, bak_path)
	var cf = FileAccess.open(bak_path, FileAccess.WRITE)
	cf.store_string("{rusak total")
	cf.close()
	SaveManager.save(state, bak_path)
	var cf2 = FileAccess.open(bak_path, FileAccess.WRITE)
	cf2.store_string("{rusak lagi")
	cf2.close()
	var bak_loaded = SaveManager.load_dict(bak_path)
	check(int(bak_loaded.get("seed", 0)) == 424242,
		"backup bagus tidak tertimpa file utama rusak")
	# 2. RNG state string, urutan acak sesudah muat identik.
	var rng_state = SimState.create(occupied(), 31337)
	for i in 50:
		rng_state.rng.randi()
	var rng_path = "user://test-rng-save.json"
	SaveManager.save(rng_state, rng_path)
	var expected: Array = []
	for i in 20:
		expected.append(rng_state.rng.randi())
	var rng_restored = SimState.from_dict(SaveManager.load_dict(rng_path))
	var got: Array = []
	for i in 20:
		got.append(rng_restored.rng.randi())
	check(expected == got, "RNG state 64 bit utuh lewat JSON string")
	# 3. Spam bantu kuil tidak jadi mesin makanan.
	var spam = SimState.create(occupied(), 555)
	var spam_engine = SimEngine.new(spam)
	var temple = spam.world.find_kind("kuil", "A")
	spam.player().pos = temple.pos + Vector2(temple.radius + 1.0, 0)
	spam.player().food = 0
	spam.player().fatigue = 0.0
	var tick_before = spam.tick_count
	for i in 50:
		spam_engine.do_action("bantu")
	check(spam.player().food <= 1,
		"spam 50x bantu kuil makanan terbatas cooldown")
	check(spam.tick_count > tick_before, "kata kerja memajukan waktu sim")
	# 10. Beri dan ambil kayu, arah dipilih pemain.
	var trader = spam.persons[1]
	# Isolasi target: warga lain dijauhkan supaya nearest_person
	# pasti trader, bukan siapa pun yang kebetulan lewat.
	for other in spam.persons:
		if other.person_id != trader.person_id \
				and other.person_id != spam.player_person_id:
			other.pos = Vector2(0, -45)
	spam.player().pos = trader.pos + Vector2(1.0, 0)
	spam.player().wood = 2
	trader.wood = 0
	spam_engine.do_action("beri-kayu")
	check(spam.player().wood == 1 and trader.wood == 1, "beri kayu arah benar")
	spam.player().pos = trader.pos + Vector2(1.0, 0)
	spam_engine.do_action("ambil-kayu")
	check(spam.player().wood == 2 and trader.wood == 0, "ambil kayu arah benar")
	# 6. Kecepatan warga masuk akal per tick.
	var walker = SimState.create(occupied(), 606)
	var walker_engine = SimEngine.new(walker)
	walker.minute_of_day = 600.0
	var w = walker.persons[1]
	w.pos = Geo.VILLAGE_A
	w.path.clear()
	var w_start = w.pos
	for i in 10:
		walker_engine.tick()
	check(w.pos.distance_to(w_start) > 2.0,
		"warga bergerak lebih dari 2 unit per 10 tick")
	# Minor: target kerja sepekerjaan tidak menumpuk, tidur dekat rumah.
	var sched = SimState.create(occupied(), 707)
	var sched_engine = SimEngine.new(sched)
	sched.minute_of_day = 600.0
	var farmers: Array = []
	for person in sched.persons:
		if person.job == "petani" and person.village == "A":
			farmers.append(person)
	var t1 = sched_engine._schedule_target(farmers[0])
	var t2 = sched_engine._schedule_target(farmers[1])
	check(t1.distance_to(t2) > 0.5, "petani tidak menumpuk satu titik")
	sched.minute_of_day = 1380.0
	var sleeper = sched.persons[1]
	var sleep_target = sched_engine._schedule_target(sleeper)
	var home = sched.building_by_id(sleeper.home_building_id)
	check(home != null
		and sleep_target.distance_to(home.pos) < home.radius + 3.5,
		"warga tidur dekat rumahnya sendiri")
	# Minor: pathfinding menghindari air, titik akhir tidak solid.
	var nav_path = sched_engine.nav.find_path(Geo.VILLAGE_A,
		Vector2(0, 54))
	var path_dry = true
	for point in nav_path:
		if sched.world.height_at(point.x, point.y) < 0.35:
			path_dry = false
	check(path_dry and not sched_engine.nav.is_solid_at(nav_path[-1]),
		"path menghindari air dan berhenti di sel bebas")
	# 7. Mutasi heightfield tersimpan, record cocok id dan jenis.
	var world_state = SimState.create(occupied(), 808)
	world_state.world.mutate_height(0, 0, 2.25)
	var kinds: Array = []
	for rec_b in world_state.world.buildings:
		kinds.append(rec_b.kind)
	check(kinds.has("pohon") and kinds.has("batu"),
		"pohon dan batu besar jadi record")
	var world_path = "user://test-world-save.json"
	SaveManager.save(world_state, world_path)
	var world_loaded = SaveManager.load_dict(world_path)
	check(absf(SimState.from_dict(world_loaded).world.height_at(0, 0)
		- world_state.world.height_at(0, 0)) < 0.05,
		"mutasi heightfield awet di save")
	var tampered = world_loaded.duplicate(true)
	var recs: Array = tampered["buildings"]
	recs.reverse()
	for rec in recs:
		if String(rec["kind"]) == "rumah":
			rec["owner"] = 12345
			break
	for rec in recs:
		if String(rec["kind"]) == "kuil":
			rec["kind"] = "bengkel"
			rec["owner"] = 54321
			break
	var restored_world = SimState.restore(tampered, occupied())
	var owner_ok = false
	var tamper_rejected = true
	for rec_b in restored_world.world.buildings:
		if rec_b.owner_person_id == 12345:
			owner_ok = true
		if rec_b.owner_person_id == 54321:
			tamper_rejected = false
	check(owner_ok and tamper_rejected,
		"record save cocok berdasarkan id dan jenis, bukan jumlah")
	# 8. Catch-up tidak menghukum pemain, tersimpan, tidak berulang.
	var cu = SimState.create(occupied(), 909)
	var cu_engine = SimEngine.new(cu)
	cu.player().hunger = 40.0
	cu.player().fatigue = 30.0
	var cu_path = "user://test-catchup-save.json"
	var applied = SaveManager.apply_catchup(cu, cu_engine, 1000,
		1000 + 86400, cu_path)
	check(applied == 1440 and cu.player().hunger == 40.0
		and cu.player().fatigue == 30.0,
		"catch-up satu hari tanpa menghukum badan pemain")
	var cu_saved = SaveManager.load_dict(cu_path)
	check(SaveManager.catchup_minutes(int(cu_saved["saved_unix"]),
		int(Time.get_unix_time_from_system())) == 0,
		"catch-up tersimpan segera, tidak berulang")
	# 9. Kepercayaan kuil berakibat, bengkel per desa, makhluk sinkron.
	var powers = SimState.create(occupied(), 1111)
	var powers_engine = SimEngine.new(powers)
	powers.temple_trust = 90.0
	powers.field_food = 0.0
	var hungry = powers.persons[1]
	hungry.hunger = 90.0
	hungry.food = 0
	powers.minute_of_day = 600.0
	powers_engine._update_needs(hungry, 6.0)
	check(hungry.hunger < 90.0 and powers.temple_trust < 90.0,
		"dapur kuil memberi makan saat kepercayaan tinggi")
	powers.coal_by_village["A"] = 0.0
	powers.coal_by_village["B"] = 5.0
	powers.minute_of_day = 659.0
	powers_engine.tick()
	check(not bool(powers.workshop_by_village["A"])
		and bool(powers.workshop_by_village["B"]),
		"status bengkel per desa terpisah")
	var coal_b_before = float(powers.coal_by_village["B"])
	powers_engine._new_day()
	check(float(powers.coal_by_village["B"]) > coal_b_before,
		"aliran batu bara masuk tiap pagi")
	check(absf(CreatureScript.angle_at_minute(540.0)
		- CreatureScript.FIELD_ANGLE) < 0.001,
		"makhluk visual di arah ladang jam 09.00 sama dengan sim")
	# Minor: tidur siang tidak 23 jam, lapar lebih lambat saat tidur.
	var nap_state = SimState.create(occupied(), 1212)
	var nap_engine = SimEngine.new(nap_state)
	var nap_house = nap_state.world.find_kind("rumah", "A")
	nap_state.player().pos = nap_house.pos + Vector2(nap_house.radius + 1.0, 0)
	nap_state.minute_of_day = 420.0
	nap_state.player().hunger = 20.0
	var nap_tick = nap_state.tick_count
	nap_engine.do_action("tidur")
	check(nap_state.tick_count - nap_tick <= 180,
		"tidur siang dibatasi, tidak 23 jam")
	check(nap_state.player().hunger < 20.0 + 120.0 * 0.05,
		"lapar naik lebih lambat saat tidur")

	# --- Fase 1b: ingatan, rumor, irisan sandbox ---
	var f1b = SimState.create(occupied(), 20261)
	var e1b = SimEngine.new(f1b)
	var me1b = f1b.player()
	me1b.wood = 10
	me1b.fatigue = 0.0
	me1b.pos = Geo.VILLAGE_A + Vector2(0.0, 15.0)
	var witness_near = f1b.persons[1]
	witness_near.pos = me1b.pos + Vector2(2.0, 0)
	var msg1b = e1b.do_action("bangun-pagar")
	var fences = 0
	for rec_b in f1b.world.buildings:
		if rec_b.kind == "pagar" and rec_b.condition > 0.0:
			fences += 1
	check(fences == 1 and me1b.wood == 8, "bangun pagar mengurangi kayu: " + msg1b)
	check(f1b.memory_score(witness_near, me1b.person_id) > 0.0,
		"saksi mengingat pemain membangun")
	check(f1b.rumors.size() > 0, "perbuatan bersaksi melahirkan rumor")
	me1b.pos = Geo.VILLAGE_A + Vector2(3.0, 15.0)
	e1b.do_action("bangun-peti")
	me1b.pos = Geo.VILLAGE_A + Vector2(-3.0, 15.0)
	e1b.do_action("bangun-pohon")
	var kinds1b: Array = []
	for rec_b in f1b.world.buildings:
		kinds1b.append(rec_b.kind)
	check(kinds1b.has("peti") and kinds1b.has("pohon-tanam"),
		"bangun peti dan tanam pohon jadi record")
	# Struktur dinamis awet lewat save dan restore.
	var path1b = "user://test-fase1b-save.json"
	SaveManager.save(f1b, path1b)
	var restored1b = SimState.restore(SaveManager.load_dict(path1b), occupied())
	var restored_kinds: Array = []
	for rec_b in restored1b.world.buildings:
		restored_kinds.append(rec_b.kind)
	check(restored_kinds.has("pagar") and restored_kinds.has("peti"),
		"struktur sandbox awet di save")
	check(restored1b.persons[1].memories.size() > 0,
		"ingatan warga awet di save")
	# Hancurkan pohon orang lain berakibat ingatan buruk.
	var tree_rec = f1b.world.find_kind("pohon")
	me1b.pos = tree_rec.pos + Vector2(1.5, 0)
	witness_near.pos = me1b.pos + Vector2(2.0, 0)
	var wood_before = me1b.wood
	var score_before = f1b.memory_score(witness_near, me1b.person_id)
	e1b.do_action("hancurkan")
	check(tree_rec.condition <= 0.0 and me1b.wood == wood_before + 1,
		"hancurkan pohon memberi kayu")
	check(f1b.memory_score(witness_near, me1b.person_id) < score_before,
		"menghancurkan milik umum diingat buruk")
	# Pompa toggle menyentuh ekonomi.
	var well = f1b.world.find_kind("sumur", "A")
	me1b.pos = well.pos + Vector2(3.0, 0)
	e1b.do_action("pompa")
	check(bool(f1b.pump_by_village["A"]), "pompa bisa dinyalakan di sumur")
	var field_before = f1b.field_food
	var coal_before = float(f1b.coal_by_village["A"])
	f1b.minute_of_day = 659.0
	e1b.tick()
	check(float(f1b.coal_by_village["A"]) < coal_before,
		"pompa menyala membakar batu bara")
	# Ingatan dibatasi 8 dan decay.
	for i in 20:
		f1b.remember(witness_near, "uji", me1b.person_id, 1.0, "uji")
	check(witness_near.memories.size() <= 8, "ingatan warga dibatasi 8")
	# Simulasi 30 hari fase 1b tetap bersih.
	var s1b30 = SimState.create(occupied(), 777001)
	var e1b30 = SimEngine.new(s1b30)
	s1b30.pump_by_village["A"] = true
	for i in 30 * 1440:
		e1b30.tick()
	var alive1b = 0
	for person in s1b30.persons:
		if person.alive:
			alive1b += 1
	print("SIM30-1B day=%d field=%.1f alive=%d rumors=%d" % [
		s1b30.day, s1b30.field_food, alive1b, s1b30.rumors.size()])
	check(alive1b >= 25, "30 hari fase 1b desa tidak kolaps")

	# --- Fase 2: reputasi faksi, gelar, kronik, rumah, alat ---
	var f2 = SimState.create(occupied(), 20262)
	var e2 = SimEngine.new(f2)
	check(not f2.persons[17].coarse, "desa B penuh, bukan latar kasar")
	f2.add_reputation("kuil", 1, 0, 16, 0, 0)
	f2.add_reputation("bengkel", 1, 16, 0, 0, 0)
	check(f2.has_title("kuil", "Tangan Berkah")
		and f2.has_title("bengkel", "Pembakar Pompa"),
		"gelar bertentangan dalam satu desa")
	check(f2.chronicle.size() >= 2, "gelar masuk kronik")
	var me2 = f2.player()
	me2.wood = 30
	me2.fatigue = 0.0
	me2.pos = Geo.VILLAGE_A + Vector2(0.0, 16.0)
	e2.do_action("bangun-rumah")
	me2.pos = Geo.VILLAGE_A + Vector2(5.0, 16.0)
	e2.do_action("bangun-alat")
	var kinds2: Array = []
	for rec_b in f2.world.buildings:
		kinds2.append(rec_b.kind)
	check(kinds2.has("rumah-pemain") and kinds2.has("alat"),
		"rumah dan alat jadi progresi record")
	# Rumor bisa diluruskan.
	var holder = f2.persons[1]
	holder.pos = me2.pos + Vector2(1.0, 0)
	f2.remember(holder, "rumor", me2.person_id, -4.0,
		"Kata orang, pendatang membakar ladang.")
	var rumor_before = absf(f2.memory_score(holder, me2.person_id))
	e2.do_action("luruskan")
	check(absf(f2.memory_score(holder, me2.person_id)) < rumor_before,
		"rumor bisa diluruskan ke pemegangnya")
	# Reputasi hanya dari saksi: kuasa tanpa saksi tidak mengubah nama.
	var lonely = SimState.create(occupied(), 20263)
	var lonely_engine = SimEngine.new(lonely)
	lonely.player().pos = Vector2(0, -45)
	lonely.player().fatigue = 0.0
	var rep_before = lonely.reputation.duplicate(true)
	lonely_engine.do_action("kuasa")
	check(lonely.reputation == rep_before,
		"perbuatan tanpa saksi tidak mengubah reputasi")
	# Kronik dan gelar awet di save.
	var path2 = "user://test-fase2-save.json"
	SaveManager.save(f2, path2)
	var restored2 = SimState.restore(SaveManager.load_dict(path2), occupied())
	check(restored2.titles.size() == f2.titles.size()
		and restored2.chronicle.size() == f2.chronicle.size(),
		"gelar dan kronik awet di save")
	var s2_30 = SimState.create(occupied(), 20264)
	var e2_30 = SimEngine.new(s2_30)
	for i in 30 * 1440:
		e2_30.tick()
	var alive2 = 0
	for person in s2_30.persons:
		if person.alive:
			alive2 += 1
	print("SIM30-2 day=%d alive=%d chronicle=%d" % [
		s2_30.day, alive2, s2_30.chronicle.size()])
	check(alive2 >= 25, "30 hari fase 2 desa tidak kolaps")

	# --- Fase 3: ekonomi, musim, ketegangan, ambisi, bahaya ---
	var f3 = SimState.create(occupied(), 20271)
	var e3 = SimEngine.new(f3)
	check(f3.season() == "semi", "musim berjalan dari hari")
	f3.field_by_village["A"] = 90.0
	f3.field_by_village["B"] = 20.0
	e3._trade_between_villages()
	check(float(f3.field_by_village["B"]) > 20.0,
		"surplus defisit memaksa dagang antar desa")
	# Resolusi bantu.
	f3.field_by_village["A"] = 10.0
	e3._tension_daily()
	check(f3.tension_food and f3.tension_village == "A",
		"ketegangan pangan mulai saat lumbung tipis")
	var field3 = f3.world.find_kind("ladang", "A")
	f3.player().pos = field3.pos + Vector2(field3.radius + 1.0, 0)
	f3.player().fatigue = 0.0
	for i in 3:
		f3.player().fatigue = 0.0
		f3.action_cooldowns.clear()
		e3.do_action("bantu")
	check(not f3.tension_food and f3.tension_resolution == "bantu",
		"ketegangan selesai cara bantu")
	# Resolusi abaikan.
	var f3b = SimState.create(occupied(), 20272)
	var e3b = SimEngine.new(f3b)
	f3b.field_by_village["A"] = 10.0
	e3b._tension_daily()
	f3b.day += 3
	e3b._tension_daily()
	check(f3b.tension_resolution == "abaikan",
		"ketegangan selesai sendiri cara abaikan")
	# Resolusi manfaatkan.
	var f3c = SimState.create(occupied(), 20273)
	var e3c = SimEngine.new(f3c)
	f3c.field_by_village["A"] = 10.0
	e3c._tension_daily()
	var victim = f3c.persons[1]
	victim.food = 5
	f3c.player().pos = victim.pos + Vector2(1.0, 0)
	for i in 3:
		f3c.action_cooldowns.clear()
		victim.pos = f3c.player().pos + Vector2(1.0, 0)
		e3c.do_action("ambil-makanan")
	check(f3c.tension_resolution == "manfaatkan",
		"ketegangan selesai cara manfaatkan")
	# Ambisi merebut posisi saat lemah.
	var f3d = SimState.create(occupied(), 20274)
	var e3d = SimEngine.new(f3d)
	f3d.trust_by_village["A"] = 10.0
	var climber = f3d.persons[2]
	climber.ambition = 0.99
	climber.job = "petani"
	var seized = false
	for i in 60:
		e3d._ambition_daily()
		if climber.job in ["kepala desa", "pendeta", "tukang bengkel"]:
			seized = true
			break
	check(seized, "warga ambisius merebut posisi")
	# Bahaya jatuh dan tenggelam.
	var health_before = f3d.player().health
	e3d.hazard_fall(16.0)
	check(f3d.player().health < health_before, "jatuh keras melukai badan")
	f3d.player().pos = Vector2(0, 60)
	f3d.player().health = 100.0
	for i in 60:
		e3d.tick()
	check(f3d.player().health < 100.0, "air dalam menenggelamkan pelan")
	var s3_30 = SimState.create(occupied(), 20275)
	var e3_30 = SimEngine.new(s3_30)
	for i in 30 * 1440:
		e3_30.tick()
	var alive3 = 0
	for person in s3_30.persons:
		if person.alive:
			alive3 += 1
	print("SIM30-3 day=%d season=%s fieldA=%.1f fieldB=%.1f alive=%d" % [
		s3_30.day, s3_30.season(), float(s3_30.field_by_village["A"]),
		float(s3_30.field_by_village["B"]), alive3])
	check(alive3 >= 25, "30 hari fase 3 desa tidak kolaps")

	# --- Fase 4: mati dan bangkit wajah baru ---
	var f4 = SimState.create(occupied(), 20281)
	var e4 = SimEngine.new(f4)
	var old4 = f4.player()
	old4.food = 4
	old4.wood = 3
	f4.add_reputation("warga", old4.person_id, 0, 5, 10, 2)
	f4.titles.append({"faction": "warga", "title": "Tetangga Baik",
		"person_id": old4.person_id, "day": 1})
	var house4 = BuildingRecord.new()
	house4.building_id = 9100
	house4.kind = "rumah-pemain"
	house4.village = "A"
	house4.pos = Geo.VILLAGE_A + Vector2(0, 18)
	house4.owner_person_id = old4.person_id
	f4.world.buildings.append(house4)
	e4.die_and_respawn("uji")
	var new4 = f4.player()
	check(not old4.alive and new4.person_id != old4.person_id,
		"mati memindahkan jiwa ke person baru")
	check(new4.food == 0 and new4.wood == 0 and old4.food == 4,
		"barang tertinggal di mayat")
	check(float(f4.reputation["warga:" + str(new4.person_id)][2]) == 0.0,
		"reputasi tidak ikut wajah baru")
	check(new4.health <= 50.0 and new4.fatigue >= 60.0,
		"bangkit lemah, bukan kabur segar")
	check(new4.pos.distance_to(old4.pos) <= 7.0,
		"bangkit dekat tempat mati, bukan teleport kabur")
	check(house4.owner_person_id == old4.person_id,
		"rumah tidak otomatis milik wajah baru")
	# Tidur di rumah tokoh mati mewarisi utang.
	new4.pos = house4.pos + Vector2(2.0, 0)
	e4.do_action("tidur")
	check(float(f4.reputation["keluarga-kepala-desa:" + str(new4.person_id)][3]) > 0.0,
		"utang menempel ke rumah")
	# Pengakuan identitas diuji, bukan tombol.
	var knower = f4.persons[1]
	f4.remember(knower, "beri", old4.person_id, 4.0,
		"Pendatang lama memberi makanan.")
	knower.pos = new4.pos + Vector2(1.0, 0)
	var claim_msg = e4.do_action("mengaku")
	check(claim_msg != "", "pengakuan identitas dijawab warga")
	# Kematian dari bahaya sim.
	var f4b = SimState.create(occupied(), 20282)
	var e4b = SimEngine.new(f4b)
	var before_id = f4b.player_person_id
	f4b.player().pos = Vector2(0, 60)
	f4b.player().health = 2.0
	for i in 30:
		e4b.tick()
	check(f4b.player_person_id != before_id and f4b.deaths == 1,
		"tenggelam membunuh dan membangkitkan wajah baru")
	# Save sesudah kematian utuh.
	var path4 = "user://test-fase4-save.json"
	SaveManager.save(f4, path4)
	var restored4 = SimState.restore(SaveManager.load_dict(path4), occupied())
	check(restored4.player_person_id == f4.player_person_id
		and restored4.deaths == 1, "kematian dan wajah baru awet di save")
	var s4_30 = SimState.create(occupied(), 20283)
	var e4_30 = SimEngine.new(s4_30)
	for i in 30 * 1440:
		e4_30.tick()
	var alive4 = 0
	for person in s4_30.persons:
		if person.alive:
			alive4 += 1
	print("SIM30-4 day=%d alive=%d deaths=%d" % [s4_30.day, alive4, s4_30.deaths])
	check(alive4 >= 24, "30 hari fase 4 desa tidak kolaps")

	# --- Fase 5: sandbox diperluas dan terrain ---
	var f5 = SimState.create(occupied(), 20291)
	var e5 = SimEngine.new(f5)
	var me5 = f5.player()
	me5.wood = 40
	me5.fatigue = 0.0
	me5.pos = Geo.VILLAGE_A + Vector2(0.0, 16.0)
	var msg5 = e5.do_action("bangun-gudang")
	me5.pos = Geo.VILLAGE_A + Vector2(6.0, 16.0)
	me5.fatigue = 0.0
	e5.do_action("bangun-menara")
	me5.pos = Geo.VILLAGE_A + Vector2(-3.0, 20.0)
	me5.fatigue = 0.0
	e5.do_action("bangun-tembok")
	var kinds5: Array = []
	for rec_b in f5.world.buildings:
		kinds5.append(rec_b.kind)
	check(kinds5.has("gudang") and kinds5.has("menara")
		and kinds5.has("tembok"), "bangun struktur sederhana diperluas: " + msg5 + " " + str(kinds5))
	# Hancurkan bengkel berakibat ekonomi dan nama.
	var shop5 = f5.world.find_kind("bengkel", "A")
	me5.pos = shop5.pos
	e5.do_action("hancurkan")
	check(shop5.condition <= 0.0
		and not bool(f5.workshop_by_village["A"]),
		"menghancurkan bengkel menghentikan bengkel desa")
	check(float(f5.reputation["bengkel:" + str(me5.person_id)][0]) > 0.0,
		"menghancurkan bengkel ditakuti faksi bengkel")
	# Terrain skala kecil berubah dan awet di save.
	me5.pos = Geo.VILLAGE_A + Vector2(0.0, 20.0)
	me5.fatigue = 0.0
	var spot5 = me5.pos + Vector2(0, 3.0)
	var height_before = f5.world.height_at(spot5.x, spot5.y)
	e5.do_action("tanah-naik")
	check(f5.world.height_at(spot5.x, spot5.y) > height_before + 0.2,
		"tanah naik mengubah heightfield")
	var path5 = "user://test-fase5-save.json"
	SaveManager.save(f5, path5)
	var restored5 = SimState.restore(SaveManager.load_dict(path5), occupied())
	check(absf(restored5.world.height_at(spot5.x, spot5.y)
		- f5.world.height_at(spot5.x, spot5.y)) < 0.05,
		"mutasi terrain awet di save")
	var restored_kinds5: Array = []
	for rec_b in restored5.world.buildings:
		restored_kinds5.append(rec_b.kind)
	check(restored_kinds5.has("gudang"), "struktur fase 5 awet di save")
	var s5_30 = SimState.create(occupied(), 20292)
	var e5_30 = SimEngine.new(s5_30)
	for i in 30 * 1440:
		e5_30.tick()
	var alive5 = 0
	for person in s5_30.persons:
		if person.alive:
			alive5 += 1
	print("SIM30-5 day=%d alive=%d" % [s5_30.day, alive5])
	check(alive5 >= 25, "30 hari fase 5 desa tidak kolaps")

	# --- Fase 6a: magic dan kepercayaan ---
	var f6a = SimState.create(occupied(), 20301)
	var e6a = SimEngine.new(f6a)
	var me6a = f6a.player()
	me6a.food = 3
	var temple6 = f6a.world.find_kind("kuil", "A")
	me6a.pos = temple6.pos + Vector2(temple6.radius + 1.0, 0)
	var belief_before = float(f6a.belief_by_village["A"])
	e6a.do_action("ritual")
	check(float(f6a.belief_by_village["A"]) > belief_before
		and f6a.dependence > 0.0, "ritual menaikkan kepercayaan dan ketergantungan")
	var patient6 = f6a.persons[1]
	patient6.health = 40.0
	patient6.pos = me6a.pos + Vector2(1.0, 0)
	e6a.do_action("sembuh")
	check(patient6.health > 40.0, "sembuh memulihkan warga sakit")
	var forecast6 = e6a.do_action("ramal")
	check(forecast6.contains("Makhluk kuno"), "ramal memberi tahu jadwal makhluk")
	f6a.dependence = 80.0
	f6a.last_ritual_day = f6a.day - 5
	e6a._magic_daily()
	check(not f6a.has_title("kuil", "Nabi Lumbung", me6a.person_id),
		"ketergantungan global saja tidak memberi Nabi Lumbung")
	me6a.miracle_contrib = 80.0
	e6a.powers._check_nabi(me6a)
	check(f6a.has_title("kuil", "Nabi Lumbung", me6a.person_id),
		"kontribusi pribadi dan ketergantungan melahirkan Nabi Lumbung")
	e6a.debug_kill_player()
	e6a._magic_daily()
	check(not f6a.has_title("kuil", "Nabi Lumbung",
			f6a.player_person_id),
		"wajah baru tidak mewarisi Nabi Lumbung")
	var s6a30 = SimState.create(occupied(), 20302)
	var e6a30 = SimEngine.new(s6a30)
	for i in 30 * 1440:
		e6a30.tick()
	var alive6a = 0
	for person in s6a30.persons:
		if person.alive:
			alive6a += 1
	print("SIM30-6A day=%d alive=%d belief=%.0f" % [
		s6a30.day, alive6a, float(s6a30.belief_by_village["A"])])
	check(alive6a >= 25, "30 hari fase 6a desa tidak kolaps")

	# --- Fase 6b: steampunk ---
	var f6b = SimState.create(occupied(), 20311)
	var e6b = SimEngine.new(f6b)
	var me6b = f6b.player()
	me6b.wood = 40
	me6b.fatigue = 0.0
	me6b.pos = Geo.VILLAGE_A + Vector2(0.0, 16.0)
	e6b.do_action("bangun-mesin")
	me6b.pos = Geo.VILLAGE_A + Vector2(7.0, 16.0)
	me6b.fatigue = 0.0
	e6b.do_action("bangun-tambang")
	var kinds6b: Array = []
	for rec_b in f6b.world.buildings:
		kinds6b.append(rec_b.kind)
	check(kinds6b.has("mesin") and kinds6b.has("tambang"),
		"mesin dan tambang jadi record")
	var coal6_before = float(f6b.coal_by_village["A"])
	e6b._steam_daily()
	check(float(f6b.coal_by_village["A"]) != coal6_before
		or float(f6b.wood_by_village["A"]) > 24.0,
		"rantai batu bara dan mesin berproduksi")
	var target6 = f6b.persons[1]
	target6.pos = me6b.pos + Vector2(1.5, 0)
	var health6_before = target6.health
	e6b.do_action("uap")
	check(target6.health < health6_before, "senjata uap melukai dan mendorong")
	var s6b30 = SimState.create(occupied(), 20312)
	var e6b30 = SimEngine.new(s6b30)
	for i in 30 * 1440:
		e6b30.tick()
	var alive6b = 0
	for person in s6b30.persons:
		if person.alive:
			alive6b += 1
	print("SIM30-6B day=%d alive=%d coalA=%.1f" % [
		s6b30.day, alive6b, float(s6b30.coal_by_village["A"])])
	check(alive6b >= 25, "30 hari fase 6b desa tidak kolaps")

	# --- Fase 6c: makhluk kuno ---
	var f6c = SimState.create(occupied(), 20321)
	var e6c = SimEngine.new(f6c)
	f6c.minute_of_day = 540.0
	var cpos = e6c.creature_pos()
	check(cpos.distance_to(Vector2(-33, 12)) < 22.0,
		"posisi sim makhluk searah ladang jam 09.00")
	var me6c = f6c.player()
	me6c.pos = cpos
	me6c.food = 4
	e6c.do_action("beri-makhluk")
	check(f6c.creature_mood > 0.0, "memberi makan menenangkan makhluk")
	e6c.do_action("sembah")
	check(float(f6c.belief_by_village["A"]) > 40.0,
		"menyembah menaikkan kepercayaan")
	f6c.creature_health = 30.0
	me6c.health = 100.0
	me6c.pos = e6c.creature_pos()
	e6c.do_action("buru")
	check(not f6c.creature_alive, "makhluk bisa diburu sampai mati")
	check(me6c.food > 2, "bangkai makhluk jadi pangan")
	var s6c30 = SimState.create(occupied(), 20322)
	var e6c30 = SimEngine.new(s6c30)
	for i in 30 * 1440:
		e6c30.tick()
	var alive6c = 0
	for person in s6c30.persons:
		if person.alive:
			alive6c += 1
	print("SIM30-6C day=%d alive=%d creature=%.0f" % [
		s6c30.day, alive6c, s6c30.creature_health])
	check(alive6c >= 25, "30 hari fase 6c desa tidak kolaps")

	# --- Fix round v2.1 dari post-implement review v2.0 ---
	# 1. Mengaku identitas diterima sekali, reputasi tidak melebihi lama.
	var claim_state = SimState.create(occupied(), 21001)
	var claim_engine = SimEngine.new(claim_state)
	var claim_me = claim_state.player()
	claim_me.food = 12
	claim_me.hunger = 20.0
	var claim_targets: Array = []
	for i in range(1, 7):
		var villager_c = claim_state.persons[i]
		villager_c.pos = Geo.VILLAGE_A + Vector2(float(i) * 6.0, 18.0)
		claim_targets.append(villager_c)
		claim_me.pos = villager_c.pos + Vector2(1.0, 0)
		claim_engine.do_action("beri-makanan")
	var old_id = claim_me.person_id
	var old_rep: Array = claim_state.reputation["warga:" + str(old_id)].duplicate()
	claim_engine.debug_kill_player()
	var fresh_me = claim_state.player()
	var rep_after_first: Array = []
	for i in claim_targets.size():
		var villager_c = claim_targets[i]
		fresh_me.pos = villager_c.pos + Vector2(1.0, 0)
		claim_engine.do_action("mengaku")
		if rep_after_first.is_empty() \
				and claim_state.claimed_old_person_ids.size() == 1:
			rep_after_first = claim_state.reputation[
				"warga:" + str(fresh_me.person_id)].duplicate()
	var new_rep: Array = claim_state.reputation["warga:" + str(fresh_me.person_id)]
	check(claim_state.claimed_old_person_ids.size() == 1,
		"klaim identitas diterima maksimal sekali per person lama")
	check(new_rep == rep_after_first,
		"mengaku ke warga berikutnya tidak menambah reputasi lagi")
	check(float(new_rep[1]) <= float(old_rep[1])
		and float(new_rep[2]) <= float(old_rep[2]),
		"reputasi wajah baru tidak melebihi reputasi lama")
	var claim_path = "user://test-claim-save.json"
	SaveManager.save(claim_state, claim_path)
	check(SimState.from_dict(SaveManager.load_dict(claim_path)
		).claimed_old_person_ids.size() == 1,
		"penanda klaim identitas awet di save")
	# 2. Rumor menyebar alami dari saksi, lalu Luruskan berhasil.
	var rumor_state = SimState.create(occupied(), 21002)
	var rumor_engine = SimEngine.new(rumor_state)
	rumor_state.minute_of_day = 600.0
	var rumor_me = rumor_state.player()
	var hit_victim = rumor_state.persons[1]
	var first_witness = rumor_state.persons[2]
	rumor_me.pos = Geo.VILLAGE_A + Vector2(0, 8)
	hit_victim.pos = rumor_me.pos + Vector2(1.2, 0)
	first_witness.pos = rumor_me.pos + Vector2(2.5, 0)
	rumor_engine.do_action("pukul")
	check(rumor_state.rumors.size() > 0
		and String(rumor_state.rumors[-1]["village"]) == "A",
		"rumor lahir dengan desa yang benar")
	for i in 2 * 1440:
		rumor_engine.tick()
	var rumor_holder = null
	for person in rumor_state.persons:
		if person.person_id in [rumor_me.person_id, hit_victim.person_id,
				first_witness.person_id] or not person.alive:
			continue
		for m in person.memories:
			if String(m.get("kind", "")) == "rumor" \
					and int(m.get("actor", -1)) == rumor_me.person_id:
				rumor_holder = person
	check(rumor_holder != null, "rumor menyebar ke warga yang belum tahu")
	if rumor_holder != null:
		var rumor_strength_before = absf(
			rumor_state.memory_score(rumor_holder, rumor_me.person_id))
		rumor_me.pos = rumor_holder.pos + Vector2(1.0, 0)
		var clarify_msg = rumor_engine.do_action("luruskan")
		check(clarify_msg.contains("meluruskan")
			and absf(rumor_state.memory_score(rumor_holder,
				rumor_me.person_id)) < rumor_strength_before,
			"Luruskan berhasil ke pemegang rumor alami")
	# 4. Sembah dan Ramal tidak bisa di-spam.
	var spam2 = SimState.create(occupied(), 21003)
	var spam2_engine = SimEngine.new(spam2)
	spam2.minute_of_day = 540.0
	spam2.player().pos = spam2_engine.creature_pos()
	var belief_spam_before = float(spam2.belief_by_village["A"]) \
		+ float(spam2.belief_by_village["B"])
	for i in 10:
		spam2.player().pos = spam2_engine.creature_pos()
		spam2_engine.do_action("sembah")
	check(float(spam2.belief_by_village["A"])
		+ float(spam2.belief_by_village["B"]) - belief_spam_before <= 5.1,
		"spam Sembah mentok cooldown")
	var temple_spam = spam2.world.find_kind("kuil", "A")
	spam2.player().pos = temple_spam.pos + Vector2(temple_spam.radius + 1.0, 0)
	var trust_spam_before = float(spam2.trust_by_village["A"])
	for i in 10:
		spam2.player().pos = temple_spam.pos + Vector2(temple_spam.radius + 1.0, 0)
		spam2_engine.do_action("ramal")
	check(float(spam2.trust_by_village["A"]) - trust_spam_before <= 1.1,
		"spam Ramal mentok cooldown harian")
	# 5. Bantu kerja desa B mengkreditkan desa B, bukan A.
	var village_b = SimState.create(occupied(), 21004)
	var village_b_engine = SimEngine.new(village_b)
	village_b.minute_of_day = 600.0
	village_b.field_by_village["A"] = 50.0
	village_b.field_by_village["B"] = 10.0
	var field_b = village_b.world.find_kind("ladang", "B")
	village_b.player().pos = field_b.pos + Vector2(field_b.radius + 1.0, 0)
	village_b.player().hunger = 20.0
	village_b_engine.actions._help_work(village_b.player(), null)
	check(float(village_b.field_by_village["B"]) > 10.0
		and float(village_b.field_by_village["A"]) == 50.0,
		"bantu ladang desa B masuk lumbung B, A tidak berubah")
	# 6. Mesin bisa dihancurkan, rumah terdekat tidak ikut rusak.
	var machine_state = SimState.create(occupied(), 21005)
	var machine_engine = SimEngine.new(machine_state)
	var machine_me = machine_state.player()
	machine_me.wood = 30
	machine_me.fatigue = 0.0
	machine_me.pos = Geo.VILLAGE_A + Vector2(0.0, 16.0)
	machine_engine.do_action("bangun-mesin")
	var machine_rec = machine_state.world.find_kind("mesin")
	var nearest_house = machine_state.world.nearest(
		machine_rec.pos, ["rumah"], 60.0)
	machine_me.pos = machine_rec.pos + Vector2(1.0, 0)
	machine_engine.do_action("hancurkan")
	check(machine_rec.condition <= 0.0 and nearest_house.condition > 0.0,
		"hancurkan mengenai mesin milik pemain, bukan rumah")
	# 8. Ingatan kecil decay dan hilang seiring hari.
	var decay_state = SimState.create(occupied(), 21006)
	var decay_engine = SimEngine.new(decay_state)
	var decay_me = decay_state.player()
	decay_me.wood = 10
	decay_me.pos = Geo.VILLAGE_A + Vector2(0.0, 15.0)
	var decay_witness = decay_state.persons[1]
	decay_witness.pos = decay_me.pos + Vector2(2.0, 0)
	decay_engine.do_action("bangun-pagar")
	var saw_build = false
	for m in decay_witness.memories:
		if String(m.get("kind", "")) == "bangun":
			saw_build = true
	check(saw_build, "saksi mengingat bangun sebelum decay")
	for i in 10 * 1440:
		decay_engine.tick()
	var still_remembers = false
	for m in decay_witness.memories:
		if String(m.get("kind", "")) == "bangun":
			still_remembers = true
	check(not still_remembers and decay_witness.memories.size() <= 8,
		"ingatan kecil decay hilang, tetap maksimal 8")
	# 9. NPC bisa mati beneran lewat senjata uap berulang.
	var npc_death = SimState.create(occupied(), 21007)
	var npc_death_engine = SimEngine.new(npc_death)
	npc_death.minute_of_day = 600.0
	npc_death.coal_by_village["A"] = 30.0
	npc_death.coal_by_village["B"] = 30.0
	var doomed = npc_death.persons[1]
	doomed.food = 2
	var doomed_home = npc_death.building_by_id(doomed.home_building_id)
	for i in 12:
		if not doomed.alive:
			break
		npc_death.player().pos = doomed.pos + Vector2(1.2, 0)
		npc_death_engine.do_action("uap")
		for j in 31:
			npc_death_engine.tick()
	check(not doomed.alive and doomed.activity == "mati",
		"NPC health habis benar-benar mati, bukan zombie")
	var death_chronicled = false
	for entry in npc_death.chronicle:
		if String(entry.get("text", "")).contains(doomed.display_name) \
				and String(entry.get("text", "")).contains("mati"):
			death_chronicled = true
	check(death_chronicled, "kematian NPC masuk kronik")
	check(doomed_home == null
		or doomed_home.owner_person_id != doomed.person_id,
		"rumah NPC mati diwarisi, bukan milik mayat")
	# Minor: tidur di rumah warga membayar makanan.
	var sleep_pay = SimState.create(occupied(), 21008)
	var sleep_pay_engine = SimEngine.new(sleep_pay)
	var sleep_house = sleep_pay.world.find_kind("rumah", "A")
	var sleep_owner = sleep_pay.person_by_id(sleep_house.owner_person_id)
	sleep_pay.minute_of_day = 1200.0
	sleep_pay.player().pos = sleep_house.pos + Vector2(sleep_house.radius + 1.0, 0)
	sleep_pay.player().food = 2
	sleep_pay.player().hunger = 20.0
	var owner_food_before = sleep_owner.food if sleep_owner != null else 0
	var sleep_msg = sleep_pay_engine.do_action("tidur")
	check(sleep_msg.contains("membayar")
		and sleep_pay.player().food == 1
		and (sleep_owner == null or sleep_owner.food == owner_food_before + 1),
		"tidur di rumah warga membayar makanan ke pemilik")
	# Minor: saksi bangun berulang tidak banjir ingatan.
	var flood = SimState.create(occupied(), 21009)
	var flood_engine = SimEngine.new(flood)
	flood.player().wood = 20
	flood.player().pos = Geo.VILLAGE_A + Vector2(0.0, 15.0)
	var flood_witness = flood.persons[1]
	flood_witness.pos = flood.player().pos + Vector2(2.0, 0)
	flood_engine.do_action("bangun-pagar")
	flood.player().pos = Geo.VILLAGE_A + Vector2(3.0, 15.0)
	flood_witness.pos = flood.player().pos + Vector2(2.0, 0)
	flood_engine.do_action("bangun-peti")
	var build_memories = 0
	for m in flood_witness.memories:
		if String(m.get("kind", "")) == "bangun":
			build_memories += 1
	check(build_memories == 1,
		"bangun berulang dalam cooldown saksi tidak banjir ingatan")
	# Minor: skema save v2 naik ke v3 dengan migrasi tercatat.
	var v2_path = "user://test-v2-save.json"
	var v2f = FileAccess.open(v2_path, FileAccess.WRITE)
	v2f.store_string(JSON.stringify({"schema_version": 2, "seed": 55,
		"persons": [], "saved_unix": 999}))
	v2f.close()
	var v2_loaded = SaveManager.load_dict(v2_path)
	check(int(v2_loaded.get("schema_version", 0)) == 10
		and v2_loaded.has("claimed_old_person_ids"),
		"save v2 termigrasi ke v10")


	# --- Fix round v2.2 dari re-review v2.1 ---
	# 2. Farming identitas: tiga tokoh mati bereputasi besar, satu wajah
	# baru hanya boleh menerima satu klaim total.
	var farm = SimState.create(occupied(), 22001)
	var farm_engine = SimEngine.new(farm)
	var farm_me = farm.player()
	for i in 3:
		var dead_npc = farm.persons[1 + i * 2]
		var farm_witness = farm.persons[2 + i * 2]
		dead_npc.alive = false
		dead_npc.activity = "mati"
		for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
			farm.add_reputation(faction, dead_npc.person_id, 0, 40, 40, 0)
		farm_witness.pos = Geo.VILLAGE_A + Vector2(float(i) * 12.0, 24.0)
		farm_witness.memories.clear()
		farm.remember(farm_witness, "beri", dead_npc.person_id, 3.0,
			"Tokoh lama memberi makanan ke warga.")
		farm_me.pos = farm_witness.pos + Vector2(1.0, 0)
		farm_engine.do_action("mengaku")
	var farm_rep: Array = farm.reputation.get(
		"warga:" + str(farm_me.person_id), [0, 0, 0, 0])
	check(farm.claimed_old_person_ids.size() == 1
		and farm.claimed_identity_by.size() == 1,
		"satu wajah hanya menerima satu klaim identitas total")
	check(float(farm_rep[1]) <= 40.0 and float(farm_rep[2]) <= 40.0,
		"farming tiga tokoh mati tidak menumpuk reputasi melebihi lama")
	var farm_path = "user://test-farm-save.json"
	SaveManager.save(farm, farm_path)
	check(SimState.from_dict(SaveManager.load_dict(farm_path)
		).claimed_identity_by.size() == 1,
		"penanda satu klaim per wajah awet di save")
	# 3. Rumor mati: satu kejadian pukul menyebar, diluruskan, lalu
	# pemegangnya menyusut sampai hilang, tidak menyebar selamanya.
	var rdecay = SimState.create(occupied(), 22002)
	var rdecay_engine = SimEngine.new(rdecay)
	rdecay.minute_of_day = 600.0
	var rdecay_me = rdecay.player()
	var rdecay_victim = rdecay.persons[1]
	var rdecay_witness = rdecay.persons[2]
	rdecay_me.pos = Geo.VILLAGE_A + Vector2(0, 8)
	rdecay_victim.pos = rdecay_me.pos + Vector2(1.2, 0)
	rdecay_witness.pos = rdecay_me.pos + Vector2(2.5, 0)
	rdecay_engine.do_action("pukul")
	for i in 3 * 1440:
		rdecay_engine.tick()
	var holders_peak = 0
	var clarify_target = null
	for person in rdecay.persons:
		for m in person.memories:
			if String(m.get("kind", "")) == "rumor" \
					and int(m.get("actor", -1)) == rdecay_me.person_id:
				holders_peak += 1
				clarify_target = person
	check(holders_peak > 0, "rumor pukul menyebar sebelum decay")
	if clarify_target != null:
		rdecay_me.pos = clarify_target.pos + Vector2(1.0, 0)
		var rdecay_msg = rdecay_engine.do_action("luruskan")
		check(rdecay_msg.contains("meluruskan"),
			"Luruskan tetap bekerja sebelum rumor mati")
	for i in 14 * 1440:
		rdecay_engine.tick()
	var holders_late = 0
	for person in rdecay.persons:
		for m in person.memories:
			if String(m.get("kind", "")) == "rumor" \
					and int(m.get("actor", -1)) == rdecay_me.person_id:
				holders_late += 1
	var rumor_entries_left = 0
	for rumor in rdecay.rumors:
		if int(rumor.get("subject", -1)) == rdecay_me.person_id \
				and String(rumor.get("text", "")).contains("memukul"):
			rumor_entries_left += 1
	check(holders_late == 0 and rumor_entries_left == 0,
		"rumor pukul menyusut dan mati, tidak menyebar selamanya")

	# Sumur roboh mematikan pompa desa itu saja.
	var pump_state = SimState.create(occupied(), 6061)
	var pump_engine = SimEngine.new(pump_state)
	var pump_me = pump_state.player()
	var well_a = pump_state.world.find_kind("sumur", "A")
	pump_state.pump_by_village["A"] = true
	pump_state.pump_by_village["B"] = true
	pump_me.pos = well_a.pos + Vector2(well_a.radius + 1.0, 0)
	var pump_prev = pump_engine.resolver.resolve("pompa", -1,
		well_a.building_id, Vector2(0, 1), true)
	check(String(pump_prev["label"]).begins_with("Matikan")
		and String(pump_prev["desc"]).contains("+0,25 pangan/jam"),
		"preview pompa menulis mati dan hasil per jam")
	var destroy_prev = pump_engine.resolver.resolve("hancurkan", -1,
		well_a.building_id, Vector2(0, 1), true)
	check(String(destroy_prev["desc"]).contains("Pompa ikut mati"),
		"preview hancurkan sumur aktif menulis pompa ikut mati")
	pump_engine.do_action("hancurkan", -1, well_a.building_id)
	check(well_a.condition <= 0.0
		and not bool(pump_state.pump_by_village["A"])
		and bool(pump_state.pump_by_village["B"]),
		"sumur A roboh pompa A mati B tetap")
	# Mesin baru menormalkan save lama sumur rusak pompa hidup.
	pump_state.pump_by_village["A"] = true
	var pump_engine2 = SimEngine.new(pump_state)
	check(not bool(pump_state.pump_by_village["A"]),
		"load kombinasi lama pompa dinormalkan mati")
	# Per jam: bengkel 0,35, pompa utuh tambahan 0,1 dan +0,25.
	for coal_start in [0.45, 0.46, 5.0]:
		var hs = SimState.create(occupied(), 6062)
		var he = SimEngine.new(hs)
		hs.minute_of_day = 659.0
		hs.coal_by_village["A"] = coal_start
		hs.workshop_by_village["A"] = true
		hs.pump_by_village["A"] = true
		hs.field_by_village["A"] = 21.9
		he.tick()
		if coal_start == 0.45:
			check(not bool(hs.pump_by_village["A"])
				and absf(float(hs.field_by_village["A"]) - 21.9) < 0.001,
				"sisa bara tepat 0,1 pompa tidak mengairi")
		elif coal_start == 0.46:
			check(bool(hs.pump_by_village["A"])
				and absf(float(hs.field_by_village["A"]) - 22.15) < 0.001
				and absf(float(hs.coal_by_village["A"]) - 0.01) < 0.001,
				"sisa bara di atas 0,1 pompa mengairi 0,25")
		else:
			check(absf(float(hs.coal_by_village["A"]) - 4.55) < 0.001,
				"bengkel dan pompa bakar 0,35 tambah 0,1")
	# Pompa sumur rusak tidak membakar bara per jam.
	var rs = SimState.create(occupied(), 6063)
	var re = SimEngine.new(rs)
	rs.world.find_kind("sumur", "A").condition = 0.0
	rs.pump_by_village["A"] = true
	rs.minute_of_day = 659.0
	rs.coal_by_village["A"] = 5.0
	rs.field_by_village["A"] = 21.9
	re.tick()
	check(not bool(rs.pump_by_village["A"])
		and absf(float(rs.coal_by_village["A"]) - 4.65) < 0.001
		and absf(float(rs.field_by_village["A"]) - 21.9) < 0.001,
		"pompa sumur rusak mati tanpa bakar dan air")
	# Cap ladang 120.
	var cs = SimState.create(occupied(), 6064)
	var ce = SimEngine.new(cs)
	cs.minute_of_day = 659.0
	cs.coal_by_village["A"] = 5.0
	cs.pump_by_village["A"] = true
	cs.field_by_village["A"] = 119.9
	ce.tick()
	check(float(cs.field_by_village["A"]) == 120.0,
		"pompa berhenti di cap ladang 120")
	# Pompa mengubah giliran siang: 21,9 jadi 22,15 Bimo duluan,
	# sumur roboh stok tetap tipis Ratri duluan.
	for ruined in [false, true]:
		var js = SimState.create(occupied(), 6065)
		var je = SimEngine.new(js)
		for jp_person in js.persons:
			jp_person.food = 5
			jp_person.hunger = 10.0
			jp_person.busy_until_tick = js.tick_count + 100000
		var jp_keeper = null
		var jp_family = null
		var jp_hungry = null
		for jp_person in js.persons:
			if jp_person.display_name == "Danu":
				jp_keeper = jp_person
			elif jp_person.display_name == "Ratri":
				jp_family = jp_person
			elif jp_person.display_name == "Bimo":
				jp_hungry = jp_person
		for jp_person in [jp_keeper, jp_family, jp_hungry]:
			jp_person.busy_until_tick = 0
			jp_person.food = 0
		jp_keeper.pos = Geo.VILLAGE_A
		jp_family.pos = Geo.VILLAGE_A + Vector2(1.5, 0)
		jp_hungry.pos = Geo.VILLAGE_A + Vector2(-1.5, 0)
		jp_family.hunger = 56.0
		jp_hungry.hunger = 68.0
		js.field_by_village["A"] = 21.9
		js.coal_by_village["A"] = 5.0
		js.pump_by_village["A"] = true
		if ruined:
			js.world.find_kind("sumur", "A").condition = 0.0
		js.minute_of_day = 719.0
		je.tick()
		js.minute_of_day = 764.0
		for jp_person in [jp_keeper, jp_family, jp_hungry]:
			jp_person.busy_until_tick = js.tick_count + 1
		je.tick()
		check(int(js.lunch_by_village["A"]["recipient_id"])
			== (jp_family.person_id if ruined else jp_hungry.person_id),
			"pompa %s mengubah penerima jatah" % ("roboh" if ruined else "hidup"))

	# 0.8.0 P0.2: irigasi butuh sumur dan ladang utuh.
	var irr = SimState.create(occupied(), 8081)
	var irr_engine = SimEngine.new(irr)
	var irr_me = irr.player()
	var irr_well = irr.world.find_kind("sumur", "A")
	var irr_field = irr.world.find_kind("ladang", "A")
	check(irr.world.irrigation_ready("A")
		and irr.world.irrigation_ready("B"),
		"irigasi A dan B siap saat sumur ladang utuh")
	irr_me.pos = irr_well.pos + Vector2(irr_well.radius + 1.0, 0)
	var on_prev = irr_engine.resolver.resolve("pompa", -1,
		irr_well.building_id, Vector2(0, 1), true)
	check(String(on_prev["desc_short"]) == "A · pakai 0,1 bara\n≤0,25 pangan/jam"
		and String(on_prev["label"]).begins_with("Nyalakan")
		and int(on_prev["person_id"]) == -1
		and int(on_prev["building_id"]) == irr_well.building_id
		and String(on_prev["village"]) == "A",
		"preview pompa desc_short dua baris sasaran sumur persis")
	var pump_msg = irr_engine.do_action("pompa", -1,
		irr_well.building_id)
	check(bool(irr.pump_by_village["A"])
		and pump_msg.contains("diperiksa tiap pergantian jam, sesudah bengkel")
		and irr_engine._cooldown_remaining("pompa", "A") == 25,
		"pompa nyala menyebut pemeriksaan jam sesudah bengkel")
	var off_prev = irr_engine.resolver.resolve("pompa", -1,
		irr_well.building_id, Vector2(0, 1), true)
	check(String(off_prev["desc_short"]) == "A · air berhenti\nhemat 0,1 bara/jam"
		and String(off_prev["label"]).begins_with("Matikan")
		and not bool(off_prev["ok"]),
		"preview matikan pompa desc_short air berhenti redup cooldown")
	irr.tick_count += 30
	pump_msg = irr_engine.do_action("pompa", -1, irr_well.building_id)
	check(not bool(irr.pump_by_village["A"])
		and pump_msg.contains("Air berhenti")
		and pump_msg.contains("hemat 0,1"),
		"pompa mati menyebut air berhenti dan hemat bara")
	# Ladang roboh: peringatan di depan, pompa mati, nyalakan
	# ditolak nol cooldown nol waktu, desa B tidak disentuh.
	irr.pump_by_village["A"] = true
	irr.pump_by_village["B"] = true
	irr.action_cooldowns.clear()
	irr_me.pos = irr_field.pos + Vector2(irr_field.radius + 1.0, 0)
	var field_destroy_prev = irr_engine.resolver.resolve(
		"hancurkan", -1, irr_field.building_id, Vector2(0, 1), true)
	check(String(field_destroy_prev["desc"]).contains(
			"Pompa ikut mati. Irigasi A putus permanen."),
		"preview hancurkan ladang memperingatkan pompa dan irigasi")
	irr_engine.do_action("hancurkan", -1, irr_field.building_id)
	check(irr_field.condition <= 0.0
		and not bool(irr.pump_by_village["A"])
		and bool(irr.pump_by_village["B"])
		and not irr.world.irrigation_ready("A")
		and irr.world.irrigation_ready("B"),
		"ladang A roboh pompa A mati B tetap jalan")
	irr_me.pos = irr_well.pos + Vector2(irr_well.radius + 1.0, 0)
	var tick_before_pump = irr.tick_count
	var blocked_prev = irr_engine.resolver.resolve("pompa", -1,
		irr_well.building_id, Vector2(0, 1), true)
	pump_msg = irr_engine.do_action("pompa", -1, irr_well.building_id)
	check(not bool(blocked_prev["ok"])
		and String(blocked_prev["reason"]).contains("ladang desa A sudah roboh")
		and pump_msg.contains("Irigasi A putus permanen")
		and irr.tick_count == tick_before_pump
		and irr_engine._cooldown_remaining("pompa", "A") == 0
		and not bool(irr.pump_by_village["A"]),
		"nyalakan pompa ladang roboh ditolak nol biaya nol cooldown")
	# Peringatan tetap ada saat pompa sudah padam.
	var well_destroy_prev = irr_engine.resolver.resolve(
		"hancurkan", -1, irr_well.building_id, Vector2(0, 1), true)
	check(String(well_destroy_prev["desc"]).contains(
			"Pompa tidak bisa dinyalakan lagi. Irigasi A putus permanen."),
		"preview hancurkan sumur pompa padam tetap sebut permanen")
	# Load lama pompa hidup ladang roboh dipadamkan mesin baru.
	irr.pump_by_village["A"] = true
	var irr_engine2 = SimEngine.new(irr)
	check(not bool(irr.pump_by_village["A"])
		and bool(irr.pump_by_village["B"]),
		"load lama pompa hidup ladang roboh dipadamkan")
	# Surplus di atas 120 tidak dibuang pompa, bara tetap bakar.
	var surplus = SimState.create(occupied(), 8082)
	var surplus_engine = SimEngine.new(surplus)
	surplus.minute_of_day = 659.0
	surplus.coal_by_village["A"] = 5.0
	surplus.pump_by_village["A"] = true
	surplus.field_by_village["A"] = 129.0
	surplus_engine.tick()
	check(float(surplus.field_by_village["A"]) == 129.0
		and absf(float(surplus.coal_by_village["A"]) - 4.55) < 0.001
		and bool(surplus.pump_by_village["A"]),
		"pompa stok 129 tetap 129 bara tetap terbakar")
	# Pompa hidup ladang roboh per jam mati tanpa bakar bara pompa.
	var ruined_field = SimState.create(occupied(), 8083)
	var ruined_engine = SimEngine.new(ruined_field)
	ruined_field.world.find_kind("ladang", "A").condition = 0.0
	ruined_field.pump_by_village["A"] = true
	ruined_field.minute_of_day = 659.0
	ruined_field.coal_by_village["A"] = 5.0
	ruined_field.field_by_village["A"] = 21.9
	ruined_engine.tick()
	check(not bool(ruined_field.pump_by_village["A"])
		and absf(float(ruined_field.coal_by_village["A"]) - 4.65) < 0.001
		and absf(float(ruined_field.field_by_village["A"]) - 21.9) < 0.001,
		"pompa ladang rusak mati tanpa bakar dan air")

	# 0.8.0 P0.4: target_float_text membaca sasaran, bukan pemain.
	var give_state = SimState.create(occupied(), 8084)
	var give_engine = SimEngine.new(give_state)
	var give_me = give_state.player()
	var give_near = give_state.persons[1]
	give_me.pos = Geo.VILLAGE_A
	give_near.pos = give_me.pos + Vector2(1.0, 0)
	give_me.food = 2
	give_me.wood = 2
	give_near.food = 0
	give_near.wood = 0
	give_near.hunger = 68.0
	give_engine.do_action("beri-makanan", give_near.person_id)
	check(String(give_engine.last_result["target_float_text"])
			== "%s +1 pangan · lapar -18" % give_near.display_name
		and String(give_engine.last_result["float_text"]) == "-1 pangan"
		and give_engine._cooldown_remaining(
			"beri-makanan", str(give_near.person_id)) == 57,
		"beri pangan angka sasaran plus lapar pemain minus")
	give_me.pos = give_near.pos + Vector2(1.0, 0)
	give_engine.do_action("ambil-makanan", give_near.person_id)
	check(String(give_engine.last_result["target_float_text"])
			== "%s -1 pangan" % give_near.display_name
		and String(give_engine.last_result["float_text"]) == "+1 pangan",
		"ambil pangan angka sasaran minus tanpa lapar palsu")
	give_me.pos = give_near.pos + Vector2(1.0, 0)
	give_engine.do_action("beri-kayu", give_near.person_id)
	check(String(give_engine.last_result["target_float_text"])
			== "%s +1 kayu" % give_near.display_name,
		"beri kayu angka sasaran tanpa lapar")
	give_me.pos = give_near.pos + Vector2(1.0, 0)
	give_engine.do_action("ambil-kayu", give_near.person_id)
	check(String(give_engine.last_result["target_float_text"])
			== "%s -1 kayu" % give_near.display_name,
		"ambil kayu angka sasaran minus")
	give_state.action_cooldowns.clear()
	give_me.pos = give_near.pos + Vector2(1.0, 0)
	give_near.hunger = 6.0
	give_engine.do_action("beri-makanan", give_near.person_id)
	check(String(give_engine.last_result["target_float_text"])
			== "%s +1 pangan · lapar -6" % give_near.display_name,
		"beri pangan lapar enam hanya turun enam")

	# 0.8.0 P0.5: roboh rumah cabut semua alamat.
	var home_state = SimState.create(occupied(), 8085)
	var home_engine = SimEngine.new(home_state)
	var home_me = home_state.player()
	var doomed_house = home_state.world.find_kind("rumah", "A")
	var home_occupants: Array = []
	for person in home_state.persons:
		if person.home_building_id == doomed_house.building_id:
			home_occupants.append(person)
	check(home_occupants.size() == 2, "fixture rumah dihuni dua orang")
	if home_occupants.size() == 2:
		var home_sleeper = home_occupants[0]
		var home_worker = home_occupants[1]
		home_sleeper.activity = "tidur"
		home_sleeper.target = doomed_house.pos
		var sleep_path: Array[Vector2] = [doomed_house.pos]
		home_sleeper.path = sleep_path
		home_worker.activity = "kerja"
		home_worker.target = Geo.VILLAGE_A + Vector2(9.0, 9.0)
		var work_path: Array[Vector2] = [
			home_worker.pos + Vector2(1.0, 0), home_worker.target]
		home_worker.path = work_path
		home_me.pos = doomed_house.pos \
			+ Vector2(doomed_house.radius + 1.0, 0)
		home_engine.sandbox._destroy_structure(home_me, doomed_house)
		check(home_sleeper.home_building_id == -1
			and home_worker.home_building_id == -1
			and home_sleeper.path.is_empty()
			and home_sleeper.target == home_sleeper.pos
			and home_worker.path.size() == 2
			and home_worker.target == Geo.VILLAGE_A + Vector2(9.0, 9.0),
			"rumah roboh dua alamat cabut rute tidur kosong kerja utuh")
		home_state.minute_of_day = 22.0 * 60.0
		var home_fallback = home_engine._schedule_target(home_sleeper)
		check(home_sleeper.activity == "tidur"
			and home_fallback.distance_to(Geo.VILLAGE_A) < 6.0
			and home_fallback.distance_to(doomed_house.pos) > 3.0,
			"tidur tanpa rumah tujuan cadangan pusat bukan puing")
	# Alamat ke rumah desa lain juga jatuh ke pusat.
	var home_stray = home_state.persons[3]
	home_stray.home_building_id = home_state.world.find_kind(
		"rumah", "B").building_id
	home_state.minute_of_day = 22.0 * 60.0
	var home_stray_target = home_engine._schedule_target(home_stray)
	check(home_stray_target.distance_to(Geo.VILLAGE_A) < 6.0,
		"alamat rumah desa lain tujuan tidur cadangan pusat")

	# 0.8.0 G1: ID sementara Bantu hanya menahan langkah.
	var hold_state = SimState.create(occupied(), 8086)
	var hold_engine = SimEngine.new(hold_state)
	var hold_person = hold_state.persons[1]
	hold_state.minute_of_day = 600.0
	hold_state.player().pos = Vector2(0, -45)
	hold_person.pos = Geo.VILLAGE_A
	hold_person.target = Geo.VILLAGE_A + Vector2(9.0, 0)
	var hold_path: Array[Vector2] = [hold_person.target]
	hold_person.path = hold_path
	hold_person.busy_until_tick = 0
	hold_engine.hold_person_for_help(hold_person.person_id)
	for i in 5:
		hold_engine._move_person(hold_person)
	check(hold_person.pos == Geo.VILLAGE_A
		and hold_person.busy_until_tick == 0
		and hold_engine.held_person_id() == hold_person.person_id,
		"tahanan Bantu langkah berhenti busy_until tidak ditulis")
	hold_engine.release_person_hold(hold_person.person_id + 999)
	check(hold_engine.held_person_id() == hold_person.person_id,
		"lepas ID lain tidak melepas tahanan Bantu")
	hold_engine.release_person_hold(hold_person.person_id)
	hold_engine._move_person(hold_person)
	check(hold_engine.held_person_id() == -1
		and hold_person.pos != Geo.VILLAGE_A,
		"tahanan Bantu lepas warga jalan lagi")
	# Penjaga tertahan animasi Bantu tetap membagi jatah 12.45.
	var lunch_hold = SimState.create(occupied(), 8087)
	var lunch_engine = SimEngine.new(lunch_hold)
	for person in lunch_hold.persons:
		person.food = 5
		person.hunger = 10.0
		person.busy_until_tick = lunch_hold.tick_count + 100000
	var hold_keeper = null
	var hold_family = null
	var hold_hungry = null
	for person in lunch_hold.persons:
		if person.display_name == "Danu":
			hold_keeper = person
		elif person.display_name == "Ratri":
			hold_family = person
		elif person.display_name == "Bimo":
			hold_hungry = person
	for person in [hold_keeper, hold_family, hold_hungry]:
		person.busy_until_tick = 0
		person.food = 0
	hold_keeper.pos = Geo.VILLAGE_A
	hold_family.pos = Geo.VILLAGE_A + Vector2(1.5, 0)
	hold_hungry.pos = Geo.VILLAGE_A + Vector2(-1.5, 0)
	hold_family.hunger = 56.0
	hold_hungry.hunger = 68.0
	lunch_hold.field_by_village["A"] = 30.0
	lunch_hold.minute_of_day = 764.0
	lunch_engine.hold_person_for_help(hold_keeper.person_id)
	lunch_engine.tick()
	check(int(lunch_hold.lunch_by_village["A"]["keeper_id"])
			== hold_keeper.person_id
		and int(lunch_hold.lunch_by_village["A"]["recipient_id"])
			== hold_hungry.person_id
		and hold_keeper.busy_until_tick == 0,
		"penjaga tertahan Bantu tetap membagi jatah")
	lunch_engine.release_person_hold()

	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
