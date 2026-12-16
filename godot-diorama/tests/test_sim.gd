extends SceneTree
## Uji headless Fase 1a: aturan sim, kata kerja, kuasa, save, 30 hari.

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
	out.append({"pos": Vector2(21, 31.5), "radius": 6.6, "name": "ladang"})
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
	msg = engine.do_action("beri-ambil")
	check(me.food == 0 and near.food >= 1, "beri makanan berpindah tangan")
	msg = engine.do_action("beri-ambil")
	check(me.food == 1, "ambil makanan kembali")
	var field = state.world.find_kind("ladang")
	me.pos = field.pos + Vector2(field.radius + 1.0, 0)
	var food_before = me.food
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
	check(int(migrated["schema_version"]) == 2, "migrasi schema v1 ke v2")
	check(SaveManager.catchup_minutes(1000, 1000 + 86400 * 30) == 720,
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
		if p.pos.distance_to(start_pos[p.person_id]) > 1.0:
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
	check(alive == s30.persons.size(), "desa tidak kolaps, semua hidup")
	check(starving <= 3, "kebutuhan berputar, tidak semua kelaparan")

	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)
