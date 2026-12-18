extends SceneTree
## Uji jatah 0.6.0: mangkuk pertama 12.45 per desa, pilih
## kasih keluarga saat stok tipis, dialog tiga pihak, save,
## catch-up, tidur, Beri dan Ambil sebelum giliran.
## Jalankan: godot --headless --path . --script res://tests/test_jatah.gd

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
		out.append({"pos": center + Vector2(-5, -5), "radius": 1.8,
			"name": "pasar" + tag + "2"})
	out.append({"pos": Vector2(-33, 12), "radius": 6.6, "name": "ladang"})
	out.append({"pos": Vector2(21, 31.5), "radius": 6.6, "name": "ladangB"})
	return out


func by_name(state, name_text: String):
	for p in state.persons:
		if p.display_name == name_text:
			return p
	return null


## Panggung terkontrol: semua warga lain sibuk dan kenyang,
## Danu berjaga, Ratri keluarga lapar 56, Bimo lapar 68.
func stage(stock: float, seed_v: int = 6060) -> Array:
	var state = SimState.create(occupied(), seed_v)
	var engine = SimEngine.new(state)
	for p in state.persons:
		p.food = 5
		p.hunger = 10.0
		p.busy_until_tick = state.tick_count + 100000
		p.path.clear()
	var keeper = by_name(state, "Danu")
	var family = by_name(state, "Ratri")
	var hungry = by_name(state, "Bimo")
	for p in [keeper, family, hungry]:
		p.busy_until_tick = 0
		p.food = 0
	keeper.pos = Geo.VILLAGE_A
	family.pos = Geo.VILLAGE_A + Vector2(1.5, 0)
	hungry.pos = Geo.VILLAGE_A + Vector2(-1.5, 0)
	family.hunger = 56.0
	hungry.hunger = 68.0
	keeper.hunger = 20.0
	for p in [keeper, family, hungry]:
		p.target = p.pos
	state.field_by_village["A"] = stock
	state.field_by_village["B"] = 80.0
	state.minute_of_day = 765.0
	state.player().pos = Geo.VILLAGE_A + Vector2(4.0, 4.0)
	return [state, engine, keeper, family, hungry]


func _init() -> void:
	_test_branches()
	_test_guards()
	_test_dialogue()
	_test_tick_sleep_give_take()
	_test_save_catchup()
	print("JATAH: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_branches() -> void:
	# Stok tipis: keluarga duluan walau Bimo lebih lapar.
	var pair = stage(10.0)
	var state = pair[0]
	var engine = pair[1]
	var keeper = pair[2]
	var family = pair[3]
	var hungry = pair[4]
	check(keeper.job == "penjaga lumbung"
		and keeper.family_id == family.family_id
		and keeper.family_id > 0,
		"Danu penjaga dan Ratri satu keluarga")
	engine.economy.lunch_check()
	var rec: Dictionary = state.lunch_by_village["A"]
	check(int(rec["recipient_id"]) == family.person_id
		and int(rec["skipped_id"]) == hungry.person_id
		and bool(rec["favor"]),
		"stok 10 Ratri duluan Bimo disalip")
	check(absf(float(state.field_by_village["A"]) - 9.64) < 0.001
		and absf(family.hunger - 14.0) < 0.001
		and family.food == 0 and hungry.hunger == 68.0,
		"debit persis 0,36 lapar penerima turun 42 tas tetap")
	var chronicle_jatah := 0
	for entry in state.chronicle:
		if String(entry["kind"]) == "jatah":
			chronicle_jatah += 1
	check(chronicle_jatah == 1, "pilih kasih masuk kronik tepat sekali")
	var jatah_events := 0
	for e in state.events:
		if e.kind == "jatah" and e.person_id == family.person_id:
			jatah_events += 1
	check(jatah_events == 1, "event jatah satu penerima tepat")
	check(family.follows_id == -1
		and state.strongest_memory(family, state.player_person_id).is_empty(),
		"jatah tidak membuka pengikut atau ingatan beri")
	# Panggil lagi menit sama: tidak dobel.
	engine.economy.lunch_check()
	check(absf(float(state.field_by_village["A"]) - 9.64) < 0.001,
		"panggilan kedua hari sama nol debit lagi")

	# Stok cukup: paling lapar duluan, tanpa catatan pilih kasih.
	pair = stage(22.0)
	state = pair[0]
	engine = pair[1]
	family = pair[3]
	hungry = pair[4]
	engine.economy.lunch_check()
	rec = state.lunch_by_village["A"]
	check(int(rec["recipient_id"]) == hungry.person_id
		and int(rec["skipped_id"]) == -1
		and not bool(rec["favor"])
		and absf(float(state.field_by_village["A"]) - 21.64) < 0.001
		and absf(hungry.hunger - 26.0) < 0.001,
		"stok 22 Bimo paling lapar duluan")
	chronicle_jatah = 0
	for entry in state.chronicle:
		if String(entry["kind"]) == "jatah":
			chronicle_jatah += 1
	check(chronicle_jatah == 0, "tanpa pilih kasih kronik jatah kosong")

	# Batas stok.
	for stock in [1.0, 0.5]:
		pair = stage(stock)
		pair[1].economy.lunch_check()
		check(int(pair[0].lunch_by_village["A"]["recipient_id"]) == -1
			and float(pair[0].field_by_village["A"]) == stock,
			"stok %s tidak ada pembagian khusus" % str(stock))
	pair = stage(1.01)
	pair[1].economy.lunch_check()
	check(int(pair[0].lunch_by_village["A"]["recipient_id"])
		== pair[3].person_id, "stok 1,01 pembagian jalan")
	pair = stage(21.99)
	pair[1].economy.lunch_check()
	check(int(pair[0].lunch_by_village["A"]["recipient_id"])
		== pair[3].person_id, "stok 21,99 masih pilih kasih")

	# Seri lapar: ID terkecil menang di kelompoknya.
	pair = stage(30.0)
	pair[3].hunger = 68.0
	pair[1].economy.lunch_check()
	check(int(pair[0].lunch_by_village["A"]["recipient_id"])
		== min(pair[3].person_id, pair[4].person_id),
		"seri lapar ID terkecil penerima")

	# Keluarga ID 0 bukan keluarga.
	pair = stage(10.0)
	pair[2].family_id = 0
	pair[3].family_id = 0
	pair[1].economy.lunch_check()
	check(int(pair[0].lunch_by_village["A"]["recipient_id"])
		== pair[4].person_id, "family_id 0 tidak dihitung keluarga")

	# Transaksi langsung angka persis.
	pair = stage(10.0)
	check(pair[1].economy.eat_from_granary(pair[4])
		and absf(float(pair[0].field_by_village["A"]) - 9.64) < 0.001
		and absf(pair[4].hunger - 26.0) < 0.001,
		"transaksi lumbung langsung persis")

	# Desa B jalan sendiri dengan penjaga dan keluarganya.
	pair = stage(80.0)
	state = pair[0]
	engine = pair[1]
	var keeper_b = by_name(state, "Rian")
	var family_b = by_name(state, "Sinta")
	var hungry_b = by_name(state, "Hadi")
	for p in [keeper_b, family_b, hungry_b]:
		p.busy_until_tick = 0
		p.food = 0
	keeper_b.pos = Geo.VILLAGE_B
	family_b.pos = Geo.VILLAGE_B + Vector2(1.5, 0)
	hungry_b.pos = Geo.VILLAGE_B + Vector2(-1.5, 0)
	family_b.hunger = 56.0
	hungry_b.hunger = 68.0
	state.field_by_village["B"] = 10.0
	engine.economy.lunch_check()
	check(int(state.lunch_by_village["B"]["recipient_id"])
		== family_b.person_id
		and int(state.lunch_by_village["B"]["skipped_id"])
			== hungry_b.person_id
		and bool(state.lunch_by_village["B"]["favor"])
		and absf(float(state.field_by_village["B"]) - 9.64) < 0.001
		and absf(family_b.hunger - 14.0) < 0.001
		and hungry_b.hunger == 68.0,
		"desa B memilih penerima sendiri Sinta duluan Hadi disalip")
	check(engine.dialogue.lunch_text(keeper_b)
			== "Tadi kudahulukan orang rumah. Waktu itu Hadi masih antre."
		and engine.dialogue.lunch_text(family_b).contains("mendahulukanku")
		and engine.dialogue.lunch_text(hungry_b).contains("masih antre"),
		"dialog jatah desa B dari catatan desa B")


func _test_guards() -> void:
	# Penjaga mati, sibuk, jauh: lewati tanpa debit.
	for mode in ["mati", "sibuk", "jauh"]:
		var pair = stage(10.0)
		if mode == "mati":
			pair[2].alive = false
		elif mode == "sibuk":
			pair[2].busy_until_tick = pair[0].tick_count + 100
		else:
			pair[2].pos = Geo.VILLAGE_A + Vector2(20, 0)
		pair[1].economy.lunch_check()
		check(int(pair[0].lunch_by_village["A"]["recipient_id"]) == -1
			and float(pair[0].field_by_village["A"]) == 10.0,
			"penjaga %s giliran kosong" % mode)
	# Penjaga kedua yang hadir dipilih saat yang pertama sibuk.
	var pair = stage(10.0)
	var state = pair[0]
	var second = null
	for p in state.persons:
		if p.village == "A" and p.job == "penjaga lumbung" \
				and p.person_id != pair[2].person_id:
			second = p
	pair[2].busy_until_tick = state.tick_count + 100
	second.busy_until_tick = 0
	second.pos = Geo.VILLAGE_A + Vector2(0, 1.5)
	second.food = 5
	second.hunger = 10.0
	pair[1].economy.lunch_check()
	check(int(state.lunch_by_village["A"]["keeper_id"])
		== second.person_id, "penjaga hadir berikutnya yang memilih")
	# Calon tidak sah satu per satu.
	for mode in ["tas", "lapar", "sibuk", "jauh-penjaga", "jauh-pusat"]:
		pair = stage(10.0)
		match mode:
			"tas":
				pair[3].food = 1
				pair[4].food = 1
			"lapar":
				pair[3].hunger = 54.0
				pair[4].hunger = 54.0
			"sibuk":
				pair[3].busy_until_tick = pair[0].tick_count + 100
				pair[4].busy_until_tick = pair[0].tick_count + 100
			"jauh-penjaga":
				pair[3].pos = Geo.VILLAGE_A + Vector2(6.0, 0)
				pair[4].pos = Geo.VILLAGE_A + Vector2(-6.0, 0)
			"jauh-pusat":
				pair[2].pos = Geo.VILLAGE_A + Vector2(6.5, 0)
				pair[3].pos = Geo.VILLAGE_A + Vector2(8.0, 0)
				pair[4].pos = Geo.VILLAGE_A + Vector2(8.0, 1.0)
		pair[1].economy.lunch_check()
		check(int(pair[0].lunch_by_village["A"]["recipient_id"]) == -1,
			"calon %s tidak sah giliran kosong" % mode)


func _test_dialogue() -> void:
	var pair = stage(10.0)
	var state = pair[0]
	var engine = pair[1]
	state.minute_of_day = 600.0
	check(engine.dialogue.lunch_text(pair[2]).contains("12.45"),
		"penjaga mengumumkan aturan sebelum giliran")
	state.minute_of_day = 765.0
	engine.economy.lunch_check()
	check(engine.dialogue.lunch_text(pair[2])
			== "Tadi kudahulukan orang rumah. Waktu itu Bimo masih antre.",
		"penjaga mengingat pilih kasih sebagai ingatan")
	check(engine.dialogue.lunch_text(pair[3])
			== "Tadi Danu mendahulukanku. Stok waktu itu lagi tipis.",
		"penerima ingat didahulukan")
	check(engine.dialogue.lunch_text(pair[4])
			== "Tadi aku masih antre waktu Danu memanggil Ratri.",
		"yang disalip ingat antre")
	# Stok naik sesudahnya tidak mengubah ingatan keputusan.
	state.field_by_village["A"] = 80.0
	check(engine.dialogue.lunch_text(pair[2]).contains("kudahulukan"),
		"ingatan jatah tidak dihitung ulang dari stok sekarang")
	state.field_by_village["A"] = 9.64
	# Nama yang hilang: kalimat dilewati, bukan nama karangan.
	var rec_saved: Dictionary = state.lunch_by_village["A"].duplicate()
	state.lunch_by_village["A"]["skipped_id"] = 999999
	check(engine.dialogue.lunch_text(pair[2]) == "",
		"ID disalip hilang kalimat penjaga dilewati")
	state.lunch_by_village["A"] = rec_saved.duplicate()
	state.lunch_by_village["A"]["recipient_id"] = 999998
	check(engine.dialogue.lunch_text(pair[2]) == ""
		and engine.dialogue.lunch_text(pair[4]) == "",
		"ID penerima hilang kalimat dilewati")
	state.lunch_by_village["A"] = rec_saved.duplicate()
	var me = state.player()
	me.pos = pair[4].pos + Vector2(1.0, 0)
	var msg = engine.do_action("bicara", pair[4].person_id)
	check(msg.contains("masih antre"),
		"Bicara memuat kalimat jatah di depan rutin")
	# Bengkel berhenti tidak boleh menimpa kalimat jatah.
	state.tension_food = false
	state.workshop_by_village["A"] = false
	msg = engine.do_action("bicara", pair[4].person_id)
	check(msg.contains("masih antre")
		and msg.contains("Bengkel desa ini berhenti"),
		"Bicara jatah dan kabar bengkel tampil dua-duanya")
	# Keluarga memang paling lapar: bukan pilih kasih.
	pair = stage(10.0)
	pair[3].hunger = 80.0
	pair[4].hunger = 68.0
	pair[1].economy.lunch_check()
	var rec2: Dictionary = pair[0].lunch_by_village["A"]
	check(int(rec2["recipient_id"]) == pair[3].person_id
		and int(rec2["skipped_id"]) == -1
		and not bool(rec2["favor"]),
		"keluarga paling lapar bukan pilih kasih")
	check(pair[1].dialogue.lunch_text(pair[2])
			== "Mangkuk pertama tadi buat Ratri. Waktu itu dia paling lapar."
		and pair[1].dialogue.lunch_text(pair[3])
			== "Tadi Danu memanggilku duluan buat mangkuk pertama."
		and pair[1].dialogue.lunch_text(pair[4]) == "",
		"dialog adil tanpa yang disalip")
	# Krisis desa A tidak jadi kabar lokal di desa B.
	pair = stage(10.0)
	state = pair[0]
	engine = pair[1]
	state.tension_food = true
	state.tension_village = "A"
	var person_b = by_name(state, "Putri")
	person_b.busy_until_tick = 0
	me = state.player()
	me.pos = person_b.pos + Vector2(1.0, 0)
	msg = engine.do_action("bicara", person_b.person_id)
	check(not msg.contains("Lumbung lagi tipis"),
		"krisis A tidak dibicarakan sebagai kabar lokal B")
	me.pos = pair[4].pos + Vector2(1.0, 0)
	msg = engine.do_action("bicara", pair[4].person_id)
	check(msg.contains("Lumbung lagi tipis"),
		"krisis A tetap kabar lokal di A")


func _test_tick_sleep_give_take() -> void:
	# Lintasi 12.44 ke 12.46 lewat tick.
	var pair = stage(10.0)
	var state = pair[0]
	var engine = pair[1]
	state.minute_of_day = 764.0
	for p in [pair[2], pair[3], pair[4]]:
		p.busy_until_tick = state.tick_count + 1
	engine.tick()
	engine.tick()
	check(int(state.lunch_by_village["A"]["recipient_id"])
		== pair[3].person_id, "tick melintasi 12.45 membagi sekali")
	var stock_after = float(state.field_by_village["A"])
	# Mundurkan jam debug: hari sama tidak mengulang.
	state.minute_of_day = 764.0
	engine.tick()
	check(absf(float(state.field_by_village["A"]) - stock_after) < 0.001,
		"jam dimundurkan keputusan tidak diulang")
	# Tidur siang 11.45 sampai 13.45: jatah jalan, FX event tidak.
	pair = stage(10.0)
	state = pair[0]
	engine = pair[1]
	state.minute_of_day = 705.0
	for p in [pair[2], pair[3], pair[4]]:
		p.busy_until_tick = state.tick_count + 59
	var house = state.world.find_kind("rumah", "A")
	var me = state.player()
	me.pos = house.pos + Vector2(house.radius + 1.0, 0)
	me.food = 1
	engine.do_action("tidur", -1, house.building_id)
	check(int(state.lunch_by_village.get("A", {}).get(
		"recipient_id", -1)) == pair[3].person_id,
		"tidur siang melintasi jatah tetap membagi")
	var jatah_events := 0
	for e in state.events:
		if e.kind == "jatah":
			jatah_events += 1
	check(jatah_events == 0, "tidur tidak memutar FX jatah lama")
	# Beri tiga menit mulai 12.42 dan 12.43 mengubah penerima.
	for start_minute in [762.0, 763.0]:
		pair = stage(10.0)
		state = pair[0]
		engine = pair[1]
		state.minute_of_day = start_minute
		for p in [pair[2], pair[3], pair[4]]:
			p.busy_until_tick = state.tick_count + 2
		me = state.player()
		me.food = 1
		me.pos = pair[3].pos + Vector2(1.0, 0)
		engine.do_action("beri-makanan", pair[3].person_id)
		check(int(state.lunch_by_village["A"]["recipient_id"])
			== pair[4].person_id and pair[3].food == 1,
			"Beri ke Ratri mulai %d Bimo yang dapat" % int(start_minute))
	# Ambil bekal Ratri sebelum giliran mengembalikannya.
	pair = stage(10.0)
	state = pair[0]
	engine = pair[1]
	state.minute_of_day = 762.0
	for p in [pair[2], pair[3], pair[4]]:
		p.busy_until_tick = state.tick_count + 2
	pair[3].food = 1
	me = state.player()
	me.food = 0
	me.pos = pair[3].pos + Vector2(3.8, 0)
	engine.do_action("ambil-makanan", pair[3].person_id)
	check(int(state.lunch_by_village["A"]["recipient_id"])
		== pair[3].person_id and pair[3].food == 0,
		"Ambil bekal Ratri sebelum giliran Ratri dapat lagi")
	check(not state.strongest_memory(pair[2],
		me.person_id).is_empty()
		or not state.strongest_memory(pair[4],
		me.person_id).is_empty(),
		"saksi pengambilan mengingat wajah pemain")


func _test_save_catchup() -> void:
	# Save lama tanpa field tetap terbaca, tanpa pembagian surut.
	var pair = stage(10.0)
	var saved = pair[0].to_dict(0)
	saved.erase("lunch_by_village")
	var restored = SimState.from_dict(saved)
	check(restored.lunch_by_village.is_empty(),
		"save lama tanpa lunch_by_village terbaca")
	# Simpan muat sebelum dan sesudah 12.45 sama dengan jalan terus.
	pair = stage(10.0)
	var state = pair[0]
	var engine = pair[1]
	state.minute_of_day = 764.0
	var before = SimState.from_dict(state.to_dict(0))
	var engine_before = SimEngine.new(before)
	engine.tick()
	engine_before.tick()
	check(int(before.lunch_by_village["A"]["recipient_id"])
		== int(state.lunch_by_village["A"]["recipient_id"])
		and absf(float(before.field_by_village["A"])
		- float(state.field_by_village["A"])) < 0.001,
		"save muat sebelum 12.45 hasil sama")
	var after = SimState.from_dict(state.to_dict(0))
	var engine_after = SimEngine.new(after)
	after.minute_of_day = 764.0
	engine_after.tick()
	check(absf(float(after.field_by_village["A"])
		- float(state.field_by_village["A"])) < 0.001,
		"save muat sesudah 12.45 tidak membagi ulang")
	# Bentuk rusak ditolak validasi save.
	var bad = state.to_dict(0)
	bad["lunch_by_village"] = {"X": {"day": 1}}
	var path = "user://test-jatah-bad.json"
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(bad))
	f.close()
	check(SaveManager.load_dict(path).is_empty(),
		"lunch_by_village desa asing ditolak")
	bad = state.to_dict(0)
	bad["lunch_by_village"] = {"A": {"day": 1.5, "keeper_id": 1}}
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(bad))
	f.close()
	check(SaveManager.load_dict(path).is_empty(),
		"lunch_by_village ID pecahan ditolak")
	# Catch-up melintasi 12.45: membagi, tanpa event FX.
	pair = stage(10.0)
	state = pair[0]
	engine = pair[1]
	state.minute_of_day = 700.0
	for p in [pair[2], pair[3], pair[4]]:
		p.busy_until_tick = state.tick_count + 64
	var minutes = SaveManager.apply_catchup(state, engine,
		1000, 1000 + 120 * 60, "user://test-jatah-catchup.json")
	check(minutes == 120
		and int(state.lunch_by_village["A"]["recipient_id"])
		== pair[3].person_id, "catch-up melintasi jatah membagi")
	var jatah_events := 0
	for e in state.events:
		if e.kind == "jatah":
			jatah_events += 1
	check(jatah_events == 0, "catch-up tidak memutar FX jatah")
	# Determinisme dua jalan identik.
	var runs: Array = []
	for i in 2:
		pair = stage(10.0, 777)
		pair[0].minute_of_day = 764.0
		for j in 200:
			pair[1].tick()
		runs.append([float(pair[0].field_by_village["A"]),
			pair[3].hunger, pair[4].hunger,
			int(pair[0].lunch_by_village["A"]["recipient_id"])])
	check(runs[0] == runs[1], "jatah deterministik seed sama")
