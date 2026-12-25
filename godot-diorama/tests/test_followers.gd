extends SceneTree
## Uji fase 11: orang yang memilih ikut.
## Ingatan langsung lawan kabar, batas tiga, penolakan bekal,
## pemilihan NPC mandiri, kematian dan klaim tanpa ikatan yatim.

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


func make_state(seed_v: int) -> Array:
	var state = SimState.create(occupied(), seed_v)
	var engine = SimEngine.new(state)
	state.minute_of_day = 600.0
	for p in state.persons:
		if p.person_id != state.player_person_id:
			p.pos = Vector2(0, -45)
			p.path.clear()
			p.loyalty = 0.9
	state.player().pos = Geo.VILLAGE_A
	state.player().food = 3
	return [state, engine]


func give_memory(state, person, actor_id: int, strength: float = 2.0) -> void:
	state.remember(person, "beri", actor_id, strength,
		"Pendatang memberi makanan.")


func _init() -> void:
	_test_invite_rules()
	_test_theft_rayu_invite()
	_test_natural_bekal()
	_test_aid()
	_test_election_and_break()
	_test_death_claim_load()
	_test_migration()
	_test_sim30_scenario()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_invite_rules() -> void:
	var pair = make_state(111001)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var villager = state.persons[1]
	villager.pos = me.pos + Vector2(2.0, 0)
	# Kabar kekuatan sama tidak cukup.
	state.remember(villager, "rumor", me.person_id, 2.0,
		"Kata orang, pendatang memberi makanan.", 99, "rumor", "beri")
	var msg = engine.do_action("ajak-ikut")
	check(msg.contains("belum punya ingatan")
		and villager.follows_id < 0,
		"rumor pemberian tidak cukup untuk diajak ikut")
	# Ingatan langsung cukup, loyalitas cukup.
	give_memory(state, villager, me.person_id)
	villager.pos = me.pos + Vector2(2.0, 0)
	var tick_before = state.tick_count
	msg = engine.do_action("ajak-ikut")
	check(msg.contains("memilih mengikutimu")
		and villager.follows_id == me.person_id,
		"ingatan langsung kuat membuat warga ikut")
	check(state.tick_count - tick_before == 5, "ajak ikut 5 menit")
	# Loyalitas rendah menolak.
	var shy = state.persons[2]
	shy.loyalty = 0.3
	give_memory(state, shy, me.person_id)
	shy.pos = me.pos + Vector2(2.0, 0)
	msg = engine.do_action("ajak-ikut")
	check(msg.contains("belum cukup setia") and shy.follows_id < 0,
		"loyalitas di bawah 0,55 menolak ikut")
	# Orang keempat ditolak.
	for i in range(2, 5):
		var extra = state.persons[i]
		extra.loyalty = 0.9
		give_memory(state, extra, me.person_id)
		extra.pos = me.pos + Vector2(2.0, 0)
		engine.do_action("ajak-ikut")
	check(engine.followers.followers_of(me.person_id).size() == 3,
		"tiga pengikut diterima")
	var fourth = state.persons[5]
	give_memory(state, fourth, me.person_id)
	fourth.pos = me.pos + Vector2(2.0, 0)
	msg = engine.do_action("ajak-ikut")
	check(msg.contains("sudah tiga orang") and fourth.follows_id < 0,
		"orang keempat ditolak batas tiga")
	# Rival kuil dan bengkel: faksi tidak menghalangi pilihan,
	# pekerjaan rumah faksi tetap.
	pair = make_state(111002)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var priest = null
	var smith = null
	for p in state.persons:
		if p.job == "pendeta" and p.village == "A":
			priest = p
		if p.job == "tukang bengkel" and p.village == "A":
			smith = p
	for rival in [priest, smith]:
		give_memory(state, rival, me.person_id)
		rival.pos = me.pos + Vector2(2.0, 0)
		engine.do_action("ajak-ikut")
	check(priest.follows_id == me.person_id
		and smith.follows_id == me.person_id
		and priest.faction == "kuil" and smith.faction == "bengkel",
		"rival kuil bengkel bisa ikut faksi tetap")
	# Lingkaran: panutan yang mengikuti orang lain tidak bisa
	# diikuti, rantai dicegah can_follow.
	var a = state.persons[3]
	var b = state.persons[4]
	a.follows_id = b.person_id
	give_memory(state, b, a.person_id)
	check(not engine.followers.can_follow(b, a),
		"lingkaran dan rantai pengikut dicegah")


## Regresi M1: curi pangan warga lapar, rayu pakai pangan
## yang sama, ajak ikut harus gagal. Beri biasa sesudahnya
## juga gagal selama ingatan ambil masih hidup.
func _test_theft_rayu_invite() -> void:
	var pair = make_state(111031)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var victim = state.persons[1]
	victim.loyalty = 0.95
	victim.food = 1
	victim.hunger = 85.0
	me.food = 0
	victim.pos = me.pos + Vector2(1.5, 0)
	var msg = engine.do_action("ambil-makanan")
	check(me.food == 1 and victim.food == 0,
		"rangkaian curi: pangan korban berpindah ke pencuri")
	victim.pos = me.pos + Vector2(1.5, 0)
	msg = engine.do_action("rayu")
	check(msg.contains("menerima") and me.food == 0
			and victim.food == 1,
		"rangkaian curi: rayu pangan curian diterima korban lapar")
	check(engine.followers.direct_good_memory(
			victim, me.person_id) < 2.0,
		"ingatan rayu tidak dihitung syarat pengikut")
	victim.pos = me.pos + Vector2(1.5, 0)
	msg = engine.do_action("ajak-ikut")
	check(victim.follows_id < 0 and msg.contains("menolak ikut"),
		"curi lalu rayu tidak membuka pintu pengikut: " + msg)
	# Beri biasa pun tertahan ingatan ambil yang masih hidup.
	me.food = 1
	victim.pos = me.pos + Vector2(1.5, 0)
	engine.do_action("beri-makanan")
	check(engine.followers.direct_good_memory(
			victim, me.person_id) >= 2.0,
		"beri biasa tercatat ingatan beri")
	victim.pos = me.pos + Vector2(1.5, 0)
	msg = engine.do_action("ajak-ikut")
	check(victim.follows_id < 0 and msg.contains("menolak ikut"),
		"ingatan ambil hidup memblokir ajakan walau sudah diberi")
	# Ingatan ambil memudar hilang, ajakan sah jalan lagi.
	var kept: Array = []
	for m in victim.memories:
		if String(m.get("kind", "")) != "ambil":
			kept.append(m)
	victim.memories = kept
	victim.pos = me.pos + Vector2(1.5, 0)
	msg = engine.do_action("ajak-ikut")
	check(victim.follows_id == me.person_id,
		"sesudah ingatan ambil hilang ajakan sah berhasil")


## Regresi M2: bekal lahir dari lumbung desa pengikut.
## follower.food tidak pernah disuntik di tes alami ini,
## tas terisi sendiri saat kumpul sore dari ekonomi desa.
func _test_natural_bekal() -> void:
	var pair = make_state(111041)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var follower = state.persons[1]
	give_memory(state, follower, me.person_id)
	follower.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ajak-ikut")
	check(follower.follows_id == me.person_id,
		"bekal alami: pengikut sah terdaftar")
	var food_awal = follower.food
	var filled_days = 0
	var cap_ok = true
	for day_i in 6:
		while int(state.minute_of_day) != 1021:
			engine.tick()
		if follower.food >= 2:
			filled_days += 1
		if follower.food > 2:
			cap_ok = false
		engine.tick()
	print("BEKAL-ALAMI food_awal=%d hari_tas_penuh=%d stok_A=%.1f" % [
		food_awal, filled_days, float(state.field_by_village["A"])])
	check(filled_days >= 3,
		"tas pengikut terisi alami dari lumbung saat kumpul")
	check(cap_ok, "isi ulang tas mentok dua porsi, bukan farming")
	# Minta bekal nyata tanpa menyuntik follower.food.
	follower.hunger = 30.0
	me.hunger = 85.0
	me.food = 0
	follower.pos = me.pos + Vector2(2.0, 0)
	# Setelah enam hari, warga lain bisa lewat lebih dekat ke sumur.
	# Kunci pengikut yang tasnya diuji, seperti saat namanya diketuk.
	var food_before = follower.food
	var msg = engine.do_action("minta-bekal", follower.person_id)
	check(engine.last_result.person_id == follower.person_id and msg.contains("memberimu")
			and follower.food == food_before - 1,
		"bekal alami bisa diminta nyata: " + msg)
	me.hunger = 85.0
	me.food = 0
	follower.pos = me.pos + Vector2(2.0, 0)
	msg = engine.do_action("minta-bekal", follower.person_id)
	check(msg.contains("sudah memberimu"),
		"bekal alami tetap sekali sehari")
	# Lantai stok dan krisis menahan isi ulang, cadangan aman.
	pair = make_state(111042)
	state = pair[0]
	engine = pair[1]
	follower = state.persons[1]
	follower.follows_id = state.player_person_id
	follower.food = 0
	state.field_by_village[follower.village] = 30.5
	engine.followers.restock_from_lumbung(follower)
	check(follower.food == 1
			and float(state.field_by_village[follower.village]) > 22.0,
		"isi ulang berhenti di lantai stok di atas krisis 22")
	follower.food = 0
	state.field_by_village[follower.village] = 90.0
	state.tension_food = true
	state.tension_village = follower.village
	check(not engine.followers.restock_from_lumbung(follower)
			and follower.food == 0,
		"desa krisis tidak mengisi tas pengikut")


func _test_aid() -> void:
	var pair = make_state(111011)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var follower = state.persons[1]
	give_memory(state, follower, me.person_id)
	follower.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ajak-ikut")
	follower.food = 3
	follower.hunger = 30.0
	me.hunger = 85.0
	me.food = 0
	var rep_before = state.reputation.duplicate(true)
	follower.pos = me.pos + Vector2(2.0, 0)
	var msg = engine.do_action("minta-bekal")
	check(msg.contains("memberimu") and follower.food == 2
		and me.food == 1 and me.hunger >= 85.0,
		"pengikut memberi seporsi saat panutan lapar")
	check(state.reputation == rep_before,
		"bantuan bekal tidak menambah reputasi")
	# Dua permintaan hari sama: kedua ditolak.
	me.hunger = 85.0
	me.food = 0
	follower.pos = me.pos + Vector2(2.0, 0)
	msg = engine.do_action("minta-bekal")
	check(msg.contains("sudah memberimu") and follower.food == 2,
		"bekal sekali sehari")
	# Penolakan beralasan: lapar sendiri, krisis, faksi negatif.
	for mode in ["lapar", "krisis", "faksi", "bekal"]:
		pair = make_state(111012)
		state = pair[0]
		engine = pair[1]
		me = state.player()
		follower = state.persons[1]
		give_memory(state, follower, me.person_id)
		follower.pos = me.pos + Vector2(2.0, 0)
		engine.do_action("ajak-ikut")
		follower.food = 3
		follower.hunger = 30.0
		me.hunger = 85.0
		me.food = 0
		if mode == "lapar":
			follower.hunger = 85.0
		elif mode == "krisis":
			state.tension_food = true
			state.tension_village = follower.village
		elif mode == "faksi":
			state.add_reputation(follower.faction, me.person_id,
				0, -5.0, 0, 0)
		else:
			follower.food = 1
			# Lumbung di lantai isi ulang, tas tidak bisa diisi.
			state.field_by_village[follower.village] = 25.0
		follower.pos = me.pos + Vector2(2.0, 0)
		msg = engine.do_action("minta-bekal")
		check(msg.contains("menolak") or msg.contains("cuma punya"),
			"bekal ditolak beralasan saat " + mode + ": " + msg)
		check(me.food == 0, "pangan tidak berpindah saat ditolak " + mode)
	# Belum lapar tidak bisa minta.
	pair = make_state(111013)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	follower = state.persons[1]
	give_memory(state, follower, me.person_id)
	follower.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ajak-ikut")
	me.hunger = 40.0
	follower.pos = me.pos + Vector2(2.0, 0)
	msg = engine.do_action("minta-bekal")
	check(msg.contains("belum cukup lapar"),
		"panutan kenyang tidak bisa minta bekal")


func _test_election_and_break() -> void:
	var pair = make_state(111021)
	var state = pair[0]
	var engine = pair[1]
	var leader = state.persons[1]
	var follower = state.persons[2]
	give_memory(state, follower, leader.person_id, 3.5)
	state.minute_of_day = 1019.0
	engine.tick()
	check(follower.follows_id == leader.person_id,
		"warga memilih NPC sendiri saat kumpul tanpa pemain")
	# Bantuan otomatis ke panutan NPC lapar dekat.
	leader.hunger = 85.0
	leader.food = 0
	follower.food = 3
	follower.hunger = 30.0
	follower.pos = leader.pos + Vector2(2.0, 0)
	state.day += 1
	state.minute_of_day = 1019.0
	engine.tick()
	check(leader.food == 1 and follower.food == 2,
		"bantuan otomatis ke panutan NPC lapar")
	# Ingatan buruk -3 memutus dan mencegah ajakan ulang.
	state.remember(follower, "ancam", leader.person_id, -3.0,
		"Dia mengancamku.")
	state.day += 1
	state.minute_of_day = 1019.0
	engine.tick()
	check(follower.follows_id < 0,
		"ingatan langsung -3 memutus ikatan saat kumpul")
	check(not engine.followers.can_follow(follower, leader),
		"ingatan buruk mencegah ikut lagi selama masih kuat")


func _test_death_claim_load() -> void:
	var pair = make_state(111031)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var follower = state.persons[1]
	give_memory(state, follower, me.person_id)
	follower.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ajak-ikut")
	follower.food = 3
	me.hunger = 85.0
	me.food = 0
	follower.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("minta-bekal")
	# Load sesudah pemberian: ikatan dan hari bantuan utuh.
	var path_save = "user://test-followers-load.json"
	SaveManager.save(state, path_save)
	var restored = SimState.restore(SaveManager.load_dict(path_save),
		occupied())
	var restored_follower = restored.person_by_id(follower.person_id)
	check(restored_follower.follows_id == me.person_id
		and restored_follower.last_aid_day == state.day,
		"ikatan dan hari bantuan awet lewat load")
	# Kematian pemain: ikatan putus, wajah baru nol pengikut.
	engine.debug_kill_player()
	check(follower.follows_id < 0
		and engine.followers.followers_of(
			state.player_person_id).is_empty(),
		"kematian panutan memutus ikatan saat itu juga")
	# Mengaku tidak mengembalikan pengikut.
	follower.pos = state.player().pos + Vector2(1.0, 0)
	engine.do_action("mengaku")
	check(follower.follows_id < 0,
		"mengaku identitas tidak mengembalikan pengikut")
	# Kematian pengikut dan penghapusan mayat nol ikatan yatim.
	pair = make_state(111032)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	follower = state.persons[1]
	give_memory(state, follower, me.person_id)
	follower.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ajak-ikut")
	follower.food = 0
	follower.wood = 0
	engine.kill_npc(follower, "uji")
	check(engine.followers.followers_of(me.person_id).is_empty(),
		"kematian pengikut memutus ikatan")
	state.day += 3
	engine.economy._corpse_and_house_daily()
	var orphans = 0
	for p in state.persons:
		if p.follows_id >= 0:
			var leader = state.person_by_id(p.follows_id)
			if leader == null or not leader.alive:
				orphans += 1
	check(orphans == 0, "penghapusan mayat nol ikatan yatim")
	# Tautan tidak sah di save dibuang saat load.
	pair = make_state(111033)
	state = pair[0]
	var dict = state.to_dict(0)
	for p in dict["persons"]:
		if int(p["id"]) == state.persons[1].person_id:
			p["follows_id"] = 999999
		if int(p["id"]) == state.persons[2].person_id:
			p["follows_id"] = int(p["id"])
	restored = SimState.restore(dict, occupied())
	check(restored.persons[1].follows_id < 0
		and restored.persons[2].follows_id < 0,
		"tautan pengikut tidak sah dibuang saat load")


func _test_migration() -> void:
	var pair = make_state(111041)
	var state = pair[0]
	var v7 = state.to_dict(0)
	v7["schema_version"] = 7
	for p in v7["persons"]:
		p.erase("follows_id")
		p.erase("last_aid_day")
	var path_save = "user://test-followers-v7.json"
	var f = FileAccess.open(path_save, FileAccess.WRITE)
	f.store_string(JSON.stringify(v7))
	f.close()
	var r = SaveManager.load_with_status(path_save)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v7 termigrasi ke v10")
	var restored = SimState.restore(r["dict"], occupied())
	check(restored.persons[1].follows_id == -1,
		"pengikut lama default tidak ada, bukan dari gelar kultus")


func _test_sim30_scenario() -> void:
	# Skenario: NPC memilih NPC, bantuan nyata, penolakan krisis.
	var state = SimState.create(occupied(), 777)
	var engine = SimEngine.new(state)
	var leader = state.persons[1]
	var follower = state.persons[2]
	follower.loyalty = 0.95
	state.remember(follower, "sembuh", leader.person_id, 3.5,
		"%s menyembuhkanku." % leader.display_name)
	state.minute_of_day = 1019.0
	engine.tick()
	check(follower.follows_id == leader.person_id,
		"Sim30 skenario warga memilih NPC tanpa bantuan pemain")
	leader.hunger = 85.0
	leader.food = 0
	follower.food = 3
	follower.hunger = 30.0
	follower.pos = leader.pos + Vector2(2.0, 0)
	state.day += 1
	state.minute_of_day = 1019.0
	engine.tick()
	check(leader.food == 1, "Sim30 skenario bantuan bekal nyata")
	state.tension_food = true
	state.tension_village = follower.village
	state.field_by_village[follower.village] = 16.0
	state.tension_started_day = state.day
	leader.hunger = 85.0
	leader.food = 0
	follower.food = 3
	follower.hunger = 30.0
	follower.pos = leader.pos + Vector2(2.0, 0)
	state.day += 1
	state.minute_of_day = 1019.0
	engine.tick()
	check(leader.food == 0,
		"Sim30 skenario penolakan krisis desa beralasan")
	state.tension_food = false
	while state.day < 31:
		engine.tick()
	var alive = 0
	var orphans = 0
	for p in state.persons:
		if p.alive:
			alive += 1
		if p.follows_id >= 0:
			var l = state.person_by_id(p.follows_id)
			if l == null or not l.alive:
				orphans += 1
	print("SIM30-FOLLOWERS day=%d alive=%d orphans=%d" % [
		state.day, alive, orphans])
	check(alive == 25 and state.deaths == 0 and orphans == 0,
		"Sim30 skenario pengikut desa tidak kolaps nol yatim")
	var control = SimState.create(occupied(), 20261216)
	var control_engine = SimEngine.new(control)
	for i in 30 * 1440:
		control_engine.tick()
	var alive_c = 0
	for p in control.persons:
		if p.alive:
			alive_c += 1
	check(alive_c == 25 and control.deaths == 0,
		"Sim30 kontrol seed 20261216 bersih fase 11")
