extends SceneTree
## Uji fase 7: kelanjutan simulasi saat save dimuat.
## Jalur aplikasi asli dengan world_data bersama dan footprint
## world_builder, status load eksplisit, migrasi v1 sampai v3,
## ekuivalensi jalan terus lawan save lalu load, Sim30 dua seed.

const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")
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
	out.append({"pos": Vector2(-33, 12), "radius": 6.6, "name": "ladang"})
	out.append({"pos": Vector2(21, 31.5), "radius": 6.6, "name": "ladangB"})
	out.append({"pos": Vector2(-5, -25), "radius": 0.9, "name": "pohon0"})
	out.append({"pos": Vector2(8, -28), "radius": 0.9, "name": "batu0"})
	return out


## Bentuk kanonik keadaan untuk perbandingan keputusan: urutan kunci
## dinormalisasi, float disnap sesuai presisi save, waktu Unix dan
## node visual diabaikan. RNG state dibandingkan persis.
func canon(value) -> String:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		var parts: Array[String] = []
		for k in keys:
			if String(k) == "saved_unix":
				continue
			parts.append(str(k) + "=" + canon(value[k]))
		return "{" + ",".join(parts) + "}"
	if value is Array:
		var parts: Array[String] = []
		for item in value:
			parts.append(canon(item))
		return "[" + ",".join(parts) + "]"
	if value is int or value is float:
		# Angka JSON kembali sebagai float, int kontrol harus
		# dinormalisasi ke bentuk yang sama.
		return "%.4f" % snappedf(float(value), 0.0001)
	return str(value)


func state_canon(state) -> String:
	var d: Dictionary = state.to_dict(0)
	# Bangunan dan person dibandingkan per ID, bukan urutan daftar.
	var buildings: Dictionary = {}
	for b in d["buildings"]:
		buildings[str(int(b["id"]))] = b
	d["buildings"] = buildings
	var persons: Dictionary = {}
	for p in d["persons"]:
		persons[str(int(p["id"]))] = p
	d["persons"] = persons
	return canon(d)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await _test_app_path_resume()
	_test_load_statuses()
	_test_semantic_corruption()
	_test_migrations()
	_test_creature_dead_and_repath()
	_test_old_home_and_pump_restore()
	_test_resume_equivalence()
	_test_catchup_equivalence()
	_test_sim30()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


## Jalur aplikasi asli: world_data bersama view, footprint builder.
func _test_app_path_resume() -> void:
	var world_data = WorldData.new()
	var builder = WorldBuilder.new()
	builder.world_data = world_data
	root.add_child(builder)
	var world = builder.build()
	var state = SimState.create(world["occupied"], 777001, world_data)
	var engine = SimEngine.new(state)
	var me = state.player()
	me.wood = 20
	me.fatigue = 0.0
	me.pos = Geo.VILLAGE_A + Vector2(0.0, 16.0)
	engine.do_action("bangun-tembok")
	check(state.world.find_kind("tembok") != null,
		"tembok terbangun di sesi pertama")
	var house = state.world.find_kind("rumah", "A")
	var owner_before = house.owner_person_id
	house.condition = 0.0
	var walker = state.persons[1]
	walker.target = Geo.VILLAGE_A + Vector2(9.0, 9.0)
	var wp: Array[Vector2] = [walker.pos + Vector2(1.0, 0.0), walker.target]
	walker.path = wp
	walker.activity = "kerja"
	state.world.mutate_height(0.0, 0.0, 1.25)
	var height_before = state.world.height_at(0.0, 0.0)
	var path_save = "user://test-resume-app.json"
	check(SaveManager.save(state, path_save) == OK, "save sesi pertama")
	builder.queue_free()
	await process_frame
	# Aplikasi dibuka lagi: world_data baru bersama view baru.
	var saved = SaveManager.load_dict(path_save)
	var world_data2 = WorldData.new()
	world_data2.apply_height_deltas(saved.get("height_deltas", {}))
	var builder2 = WorldBuilder.new()
	builder2.world_data = world_data2
	root.add_child(builder2)
	var world2 = builder2.build()
	var restored = SimState.restore(saved, world2["occupied"], world_data2)
	var tembok2 = restored.world.find_kind("tembok")
	check(tembok2 != null, "tembok dinamis tetap ada sesudah load jalur aplikasi")
	if tembok2 != null:
		check(tembok2.owner_person_id == me.person_id
			and tembok2.condition > 0.0, "pemilik dan kondisi tembok utuh")
	var house2 = restored.world.find_kind("rumah", "A")
	check(house2 != null and house2.owner_person_id == owner_before,
		"pemilik rumah statis utuh sesudah load")
	check(house2 != null and house2.condition <= 0.0,
		"rumah hancur tetap hancur sesudah load")
	var walker2 = restored.person_by_id(walker.person_id)
	check(walker2.target.distance_to(walker.target) < 0.01
		and walker2.path.size() == 2 and walker2.activity == "kerja",
		"target jalur aktivitas warga pulih")
	check(walker2.home_building_id == -1,
		"alamat rumah roboh dicabut sesudah load rute kerja utuh")
	check(restored.world == world_data2,
		"referensi dunia view dipertahankan")
	check(absf(restored.world.height_at(0.0, 0.0) - height_before) < 0.05,
		"ketinggian terrain mutasi utuh sesudah load")
	# Muat dua kali dari file yang sama hasilnya sama.
	var again = SimState.restore(SaveManager.load_dict(path_save),
		world2["occupied"], WorldData.new())
	check(state_canon(again) == state_canon(restored),
		"muat dua kali hasil identik")
	builder2.queue_free()
	await process_frame


func _write_file(path: String, text: String) -> void:
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _test_load_statuses() -> void:
	var state = SimState.create(occupied(), 70707)
	# Belum ada save.
	var fresh_path = "user://test-resume-belum-ada.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fresh_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(
		fresh_path.get_basename() + ".bak.json"))
	var r = SaveManager.load_with_status(fresh_path)
	check(r["status"] == "belum-ada" and not r["blocked"],
		"status belum-ada saat file tidak ada")
	# Ok lalu dari-backup.
	var path_save = "user://test-resume-status.json"
	SaveManager.save(state, path_save)
	SaveManager.save(state, path_save)
	r = SaveManager.load_with_status(path_save)
	check(r["status"] == "ok", "status ok untuk save sehat")
	check(not FileAccess.file_exists(
		path_save.get_basename() + ".tmp.json"),
		"tidak ada file tmp tertinggal sesudah save atomik")
	_write_file(path_save, "{rusak")
	r = SaveManager.load_with_status(path_save)
	check(r["status"] == "dari-backup"
		and int(r["dict"].get("seed", 0)) == 70707,
		"utama rusak pulih dari backup")
	# Rusak semantik: pemain menunjuk person yang tidak ada.
	var semantic = state.to_dict(0)
	semantic["player_person_id"] = 999999
	_write_file(path_save, JSON.stringify(semantic))
	r = SaveManager.load_with_status(path_save)
	check(r["status"] == "dari-backup",
		"rusak semantik jatuh ke backup, bukan dunia baru")
	# Dua-duanya rusak: karantina, bukan hapus, bukan timpa diam.
	_write_file(path_save, "{rusak")
	_write_file(path_save.get_basename() + ".bak.json", "{rusak juga")
	r = SaveManager.load_with_status(path_save)
	check(r["status"] == "rusak" and not r["blocked"],
		"dua-duanya rusak status rusak")
	check(not FileAccess.file_exists(path_save),
		"file rusak dikarantina dari jalur utama")
	var quarantined = false
	var dir = DirAccess.open("user://")
	for name in dir.get_files():
		if name.begins_with("test-resume-status.rusak-"):
			quarantined = true
	check(quarantined, "file karantina ada dengan akhiran waktu")
	check(SaveManager.save(state, path_save) == OK,
		"dunia baru bisa disimpan sesudah karantina")
	# Versi masa depan: berhenti aman, autosave tidak menimpa.
	var future_path = "user://test-resume-future.json"
	var future = state.to_dict(0)
	future["schema_version"] = 99
	_write_file(future_path, JSON.stringify(future))
	SaveManager.save(state, future_path.get_basename() + ".bak.json")
	var future_text = FileAccess.get_file_as_string(future_path)
	r = SaveManager.load_with_status(future_path)
	check(r["status"] == "versi-masa-depan" and r["blocked"]
		and r["dict"].is_empty(),
		"save versi masa depan berhenti aman walau backup sehat")
	check(SaveManager.save(state, future_path) == ERR_UNAVAILABLE
		and FileAccess.get_file_as_string(future_path) == future_text,
		"autosave tidak menimpa save versi masa depan")
	state.save_blocked = true
	check(SaveManager.save(state, fresh_path) == ERR_UNAVAILABLE,
		"state terblokir menolak save ke jalur mana pun")
	state.save_blocked = false


## Dunia hasil pulih dari backup harus bisa dimainkan:
## bicara memicu add_reputation, update kebutuhan membaca
## stok desa warga. Script error apa pun muncul di output
## headless dan menggagalkan harness di luar tes ini.
func _check_recovered_playable(restored, label: String) -> void:
	var engine = SimEngine.new(restored)
	var me = restored.player()
	var near = restored.persons[1]
	me.pos = near.pos + Vector2(1.5, 0)
	var msg = engine.do_action("bicara")
	check(msg != "" and not msg.begins_with("Tidak ada warga"),
		label + " bicara sesudah pulih")
	check(restored.reputation_text(me.person_id) != "",
		label + " teks reputasi sesudah pulih")
	near.hunger = 80.0
	near.food = 0
	engine._update_needs(near, 1.0)
	check(near.village in ["A", "B"] and near.hunger < 80.0,
		label + " update kebutuhan sesudah pulih")


## Regresi M4: save rusak semantik di field bersarang yang
## dibaca from_dict harus jatuh ke backup, bukan lolos lalu
## crash restore. Autosave sesudah pulih tidak menimpa
## backup bagus dengan file utama yang rusak.
func _test_semantic_corruption() -> void:
	var state = SimState.create(occupied(), 70708)
	var path_save = "user://test-resume-semantik.json"
	var backup_path = path_save.get_basename() + ".bak.json"
	SaveManager.save(state, path_save)
	SaveManager.save(state, path_save)
	var good_backup = FileAccess.get_file_as_string(backup_path)
	var corruptions = [
		["field_by_village string", "field_by_village", "penuh"],
		["trust_by_village nilai string", "trust_by_village",
			{"A": "tinggi", "B": 40.0}],
		["reputation string", "reputation", "baik"],
		["festival string", "festival", "pesta"],
		["rumors dictionary", "rumors", {"a": 1}],
		["claimed_identity_by array", "claimed_identity_by", [1, 2]],
		["height_deltas string", "height_deltas", "naik"],
		["workshop_by_village nilai string", "workshop_by_village",
			{"A": "jalan", "B": true}],
		["schema_version string", "schema_version", "sembilan"],
	]
	for case in corruptions:
		var bad = state.to_dict(0)
		bad[case[1]] = case[2]
		_write_file(path_save, JSON.stringify(bad))
		var r = SaveManager.load_with_status(path_save)
		check(r["status"] == "dari-backup",
			"rusak semantik " + case[0] + " jatuh ke backup")
		var restored = SimState.restore(r["dict"], occupied())
		check(restored != null and restored.persons.size() == 25
				and restored.player() != null,
			"restore sesudah " + case[0] + " nol crash")
	# Field bersarang di dalam person dan building.
	var nested = [
		["memories string", "persons", "memories", "ingat"],
		["path string", "persons", "path", "jalan"],
		["hunger string", "persons", "hunger", "lapar"],
		["alive string", "persons", "alive", "hidup"],
	]
	for case in nested:
		var bad = state.to_dict(0)
		bad[case[1]][1][case[2]] = case[3]
		_write_file(path_save, JSON.stringify(bad))
		var r = SaveManager.load_with_status(path_save)
		check(r["status"] == "dari-backup",
			"rusak semantik " + case[0] + " jatuh ke backup")
	var bad_b = state.to_dict(0)
	bad_b["buildings"][0]["x"] = "timur"
	_write_file(path_save, JSON.stringify(bad_b))
	var rb = SaveManager.load_with_status(path_save)
	check(rb["status"] == "dari-backup",
		"rusak semantik buildings x string jatuh ke backup")
	# M4 sisa: reputation array pendek lolos validator lama,
	# lalu add_reputation dan reputation_text membaca indeks
	# 1 sampai 3 yang tidak ada saat bicara. Harus jatuh ke
	# backup, dan dunia pulih bisa bicara serta update
	# kebutuhan tanpa script error.
	var bad_rep = state.to_dict(0)
	bad_rep["reputation"] = {"warga:1": [0.0]}
	_write_file(path_save, JSON.stringify(bad_rep))
	var r_rep = SaveManager.load_with_status(path_save)
	check(r_rep["status"] == "dari-backup",
		"rusak semantik reputation array pendek jatuh ke backup")
	_check_recovered_playable(
		SimState.restore(r_rep["dict"], occupied()),
		"reputation array pendek")
	# M4 sisa: village di luar A dan B lolos cek tipe string,
	# lalu update kebutuhan membaca field_by_village kunci X
	# berulang. Person, building, tension_village, dan record
	# festival semuanya harus ditolak ke backup.
	var village_cases = [
		["person village X", "persons"],
		["building village X", "buildings"],
		["tension_village X", "tension_village"],
		["festival village X", "festival"],
	]
	for case in village_cases:
		var bad_v = state.to_dict(0)
		match case[1]:
			"persons":
				bad_v["persons"][1]["village"] = "X"
			"buildings":
				bad_v["buildings"][0]["village"] = "X"
			"tension_village":
				bad_v["tension_village"] = "X"
			"festival":
				bad_v["festival"] = {"A": {"village": "X",
					"event_day": 7, "status": "kosong",
					"choice": ""}}
		_write_file(path_save, JSON.stringify(bad_v))
		var r_v = SaveManager.load_with_status(path_save)
		check(r_v["status"] == "dari-backup",
			"rusak semantik " + case[0] + " jatuh ke backup")
		_check_recovered_playable(
			SimState.restore(r_v["dict"], occupied()), case[0])
	# Autosave sesudah pulih: utama sehat lagi, backup bagus
	# tidak tertimpa file utama yang rusak.
	var restored2 = SimState.restore(rb["dict"], occupied())
	check(SaveManager.save(restored2, path_save) == OK,
		"autosave sesudah pulih dari backup berhasil")
	check(FileAccess.get_file_as_string(backup_path) == good_backup,
		"autosave tidak menimpa backup bagus dengan save rusak")
	check(SaveManager.load_with_status(path_save)["status"] == "ok",
		"file utama sehat lagi sesudah autosave pulih")


func _test_migrations() -> void:
	# v1, v2, v3 dimuat berurutan sampai skema tujuan v4.
	var v1_path = "user://test-resume-v1.json"
	_write_file(v1_path, JSON.stringify({"schema_version": 1, "seed": 99,
		"day": 7, "minute": 800.0, "player_x": -18.0, "player_z": -3.0,
		"saved_unix": 12345}))
	var r = SaveManager.load_with_status(v1_path)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v1 termigrasi ke v10")
	var v2_path = "user://test-resume-v2.json"
	_write_file(v2_path, JSON.stringify({"schema_version": 2, "seed": 55,
		"persons": [], "saved_unix": 999}))
	r = SaveManager.load_with_status(v2_path)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10
		and r["dict"].has("claimed_old_person_ids"),
		"save v2 termigrasi ke v10")
	# v3: person tanpa aktivitas target rute, default posisi tersimpan.
	var state = SimState.create(occupied(), 60606)
	var v3 = state.to_dict(0)
	v3["schema_version"] = 3
	for p in v3["persons"]:
		p.erase("activity")
		p.erase("target_x")
		p.erase("target_z")
		p.erase("path")
	var v3_path = "user://test-resume-v3.json"
	_write_file(v3_path, JSON.stringify(v3))
	r = SaveManager.load_with_status(v3_path)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v3 termigrasi ke v10")
	var restored = SimState.restore(r["dict"], occupied())
	var person = restored.persons[1]
	check(person.target == person.pos and person.path.is_empty(),
		"save lama mulai dari posisi tersimpan jalur kosong")
	check(restored.persons.size() == 25, "person v3 utuh sesudah migrasi")


func _test_creature_dead_and_repath() -> void:
	var state = SimState.create(occupied(), 50505)
	var engine = SimEngine.new(state)
	state.creature_alive = false
	state.field_by_village["A"] = 50.0
	state.trust_by_village["A"] = 50.0
	state.minute_of_day = 539.0
	engine.tick()
	check(float(state.field_by_village["A"]) == 50.0
		and float(state.trust_by_village["A"]) == 50.0,
		"makhluk mati tidak menginjak ladang")
	state.creature_alive = true
	state.creature_last_day = 0
	state.minute_of_day = 539.0
	engine.tick()
	check(float(state.field_by_village["A"]) < 50.0,
		"makhluk hidup tetap menginjak ladang jam 09.00")
	# Warga yang sudah tiba tidak menghitung ulang A star tiap tick.
	var walker = state.persons[1]
	state.minute_of_day = 600.0
	state.player().pos = Vector2(0, -45)
	var dest = engine._schedule_target(walker)
	walker.pos = dest
	walker.target = dest
	walker.path.clear()
	for i in 10:
		engine._move_person(walker)
	check(walker.path.is_empty(),
		"warga sudah tiba tidak repath A star berulang")


## Save v9 lama: alamat ke puing, desa lain, dan bangunan bukan
## rumah dicabut saat restore, alamat sah tetap. Pompa hidup
## dengan ladang roboh dipadamkan, pompa desa utuh tetap.
func _test_old_home_and_pump_restore() -> void:
	var state = SimState.create(occupied(), 8088)
	var house_a = state.world.find_kind("rumah", "A")
	var occupants: Array = []
	for person in state.persons:
		if person.home_building_id == house_a.building_id:
			occupants.append(person)
	house_a.condition = 0.0
	var stray = state.persons[3]
	stray.home_building_id = state.world.find_kind(
		"rumah", "B").building_id
	var well_home = state.persons[4]
	well_home.home_building_id = state.world.find_kind(
		"sumur", "A").building_id
	var missing_home = state.persons[5]
	missing_home.home_building_id = 987654
	var valid_home = state.persons[6]
	var valid_house_id = valid_home.home_building_id
	state.world.find_kind("ladang", "A").condition = 0.0
	state.pump_by_village["A"] = true
	state.pump_by_village["B"] = true
	var restored = SimState.restore(state.to_dict(0), occupied())
	var restored_occupants_ok = occupants.size() == 2
	for person in occupants:
		var restored_person = restored.person_by_id(person.person_id)
		restored_occupants_ok = restored_occupants_ok \
			and restored_person.home_building_id == -1
	check(restored_occupants_ok,
		"restore alamat dua penghuni rumah roboh dicabut")
	check(restored.person_by_id(stray.person_id).home_building_id == -1
		and restored.person_by_id(well_home.person_id).home_building_id == -1
		and restored.person_by_id(missing_home.person_id).home_building_id == -1,
		"restore alamat desa lain bukan rumah dan hilang dicabut")
	check(restored.person_by_id(valid_home.person_id).home_building_id
			== valid_house_id,
		"restore alamat rumah utuh sedesa tetap")
	check(not bool(restored.pump_by_village["A"])
		and bool(restored.pump_by_village["B"]),
		"restore pompa hidup ladang roboh mati B tetap")


## Jalan terus lawan save lalu load di tengah dan sesaat sebelum
## pergantian hari: nol selisih keputusan.
func _test_resume_equivalence() -> void:
	var control = SimState.create(occupied(), 777)
	var control_engine = SimEngine.new(control)
	for i in 15 * 1440:
		control_engine.tick()
	var path_save = "user://test-resume-equiv.json"
	SaveManager.save(control, path_save)
	var resumed = SimState.restore(SaveManager.load_dict(path_save),
		occupied())
	var resumed_engine = SimEngine.new(resumed)
	for i in 15 * 1440:
		control_engine.tick()
		resumed_engine.tick()
	check(state_canon(control) == state_canon(resumed),
		"save load hari 15 lalu 15 hari nol selisih keputusan")
	# Sesaat sebelum pergantian hari.
	var a = SimState.create(occupied(), 4242)
	var ea = SimEngine.new(a)
	for i in 1439:
		ea.tick()
	SaveManager.save(a, path_save)
	var b = SimState.restore(SaveManager.load_dict(path_save), occupied())
	var eb = SimEngine.new(b)
	for i in 2 * 1440:
		ea.tick()
		eb.tick()
	check(state_canon(a) == state_canon(b),
		"save load sesaat sebelum ganti hari nol selisih keputusan")


func _test_catchup_equivalence() -> void:
	# Batas catch-up 0, 1, 1440 menit dan buka ulang tanpa tambahan.
	check(SaveManager.catchup_minutes(1000, 1000) == 0,
		"catch-up nol saat waktu sama")
	check(SaveManager.catchup_minutes(1000, 1060) == 1,
		"catch-up satu menit")
	check(SaveManager.catchup_minutes(1000, 1000 + 86400 * 30) == 1440,
		"catch-up dibatasi 1440 menit")
	var a = SimState.create(occupied(), 3131)
	var ea = SimEngine.new(a)
	for i in 600:
		ea.tick()
	var path_save = "user://test-resume-catchup.json"
	SaveManager.save(a, path_save)
	var b = SimState.restore(SaveManager.load_dict(path_save), occupied())
	var eb = SimEngine.new(b)
	a.catchup_mode = true
	for i in 1440:
		ea.tick()
	a.catchup_mode = false
	var applied = SaveManager.apply_catchup(b, eb, 1000, 1000 + 86400,
		path_save)
	check(applied == 1440, "catch-up menerapkan 1440 tick")
	check(state_canon(a) == state_canon(b),
		"catch-up sama dengan tick catchup_mode manual")
	check(absf(b.player().hunger - a.player().hunger) < 0.01,
		"badan pemain aman selama catch-up")
	var saved_again = SaveManager.load_dict(path_save)
	check(SaveManager.catchup_minutes(int(saved_again["saved_unix"]),
		int(Time.get_unix_time_from_system())) == 0,
		"buka ulang tanpa tambahan catch-up")


func _test_sim30() -> void:
	for seed_v in [20261216, 777]:
		var state = SimState.create(occupied(), seed_v)
		var engine = SimEngine.new(state)
		var start_pos = {}
		for p in state.persons:
			start_pos[p.person_id] = p.pos
		var sizes = {}
		sizes[0] = JSON.stringify(state.to_dict(0)).to_utf8_buffer().size()
		# Jarak tempuh per warga per hari: nol warga hidup yang
		# gagal maju ke tujuan berbeda selama sehari penuh.
		var prev_pos = {}
		var day_travel = {}
		var stuck_days = 0
		for p in state.persons:
			prev_pos[p.person_id] = p.pos
			day_travel[p.person_id] = 0.0
		for tick_i in 30 * 1440:
			engine.tick()
			for p in state.persons:
				day_travel[p.person_id] = float(day_travel[p.person_id]) \
					+ p.pos.distance_to(prev_pos[p.person_id])
				prev_pos[p.person_id] = p.pos
			if (tick_i + 1) % 1440 == 0:
				var day_done = (tick_i + 1) / 1440
				if day_done == 7 or day_done == 30:
					sizes[day_done] = JSON.stringify(
						state.to_dict(0)).to_utf8_buffer().size()
				for p in state.persons:
					if p.alive and p.person_id != state.player_person_id \
							and float(day_travel[p.person_id]) < 2.0:
						stuck_days += 1
					day_travel[p.person_id] = 0.0
		var moved = 0
		var starving = 0
		var alive = 0
		var ids: Dictionary = {}
		var dup = false
		var dead_links = 0
		var bad_home_links = 0
		for p in state.persons:
			if ids.has(p.person_id):
				dup = true
			ids[p.person_id] = true
			if p.alive and p.person_id != state.player_person_id \
					and p.home_building_id > 0:
				var home = state.building_by_id(p.home_building_id)
				if home == null or home.condition <= 0.0 \
						or home.kind not in ["rumah", "rumah-pemain"] \
						or home.village != p.village:
					bad_home_links += 1
			if p.pos.distance_to(start_pos.get(p.person_id, p.pos)) > 1.0:
				moved += 1
			if p.hunger > 95.0:
				starving += 1
			if p.alive:
				alive += 1
		for v in ["A", "B"]:
			check(float(state.field_by_village[v]) >= 0.0,
				"stok pangan tidak negatif seed %d desa %s" % [seed_v, v])
		print("SIM30-RESUME seed=%d day=%d alive=%d moved=%d starving=%d stuck_days=%d size0=%d size7=%d size30=%d" % [
			seed_v, state.day, alive, moved, starving, stuck_days,
			sizes[0], sizes[7], sizes[30]])
		check(alive == 25 and state.deaths == 0,
			"Sim30 seed %d 25 hidup kematian pemain nol" % seed_v)
		check(moved >= 20 and starving <= 3,
			"Sim30 seed %d warga bergerak lapar berat terbatas" % seed_v)
		check(stuck_days == 0,
			"Sim30 seed %d nol warga macet sehari penuh" % seed_v)
		check(not dup and dead_links == 0,
			"Sim30 seed %d nol ID ganda" % seed_v)
		check(bad_home_links == 0,
			"Sim30 seed %d alamat warga rumah utuh sedesa" % seed_v)
		check(sizes[30] < 200000,
			"ukuran save hari 30 di bawah 200000 byte seed %d" % seed_v)
