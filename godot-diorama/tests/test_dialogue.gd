extends SceneTree
## Uji fase 8: menjawab tuduhan pengambilan.
## Saksi lawan pembawa kabar, tiga jawaban, cooldown bersama,
## Luruskan tepat satu sumber, migrasi v4 ke v6, Sim30 skenario.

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


## Dunia uji terisolasi: hanya aktor yang disebut berada dekat,
## warga lain jauh supaya saksi dan target pasti.
func make_state(seed_v: int) -> Array:
	var state = SimState.create(occupied(), seed_v)
	var engine = SimEngine.new(state)
	state.minute_of_day = 600.0
	for p in state.persons:
		if p.person_id != state.player_person_id:
			p.pos = Vector2(0, -45)
			p.path.clear()
	state.player().pos = Geo.VILLAGE_A + Vector2(0, 8)
	state.player().food = 0
	state.player().fatigue = 0.0
	return [state, engine]


func memory_of(person, kind: String, actor_id: int) -> Dictionary:
	for m in person.memories:
		if String(m.get("kind", "")) == kind \
				and int(m.get("actor", -1)) == actor_id:
			return m
	return {}


func _init() -> void:
	_test_direct_witness()
	_test_rumor_holder()
	_test_two_sources_clarify()
	_test_rayu()
	_test_ancam()
	_test_guards()
	_test_answer_distance()
	_test_migration()
	_test_sim30_scenario()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_direct_witness() -> void:
	var pair = make_state(81001)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var victim = state.persons[1]
	var witness = state.persons[2]
	var bystander = state.persons[3]
	victim.pos = me.pos + Vector2(1.2, 0)
	victim.food = 3
	witness.pos = me.pos + Vector2(2.5, 0)
	engine.do_action("ambil-makanan")
	check(me.food == 1 and victim.food == 2, "ambil pangan berpindah")
	var acc = engine.dialogue.accusation_for(witness, me.person_id)
	check(not acc.is_empty()
		and String(acc["origin_kind"]) == "langsung",
		"saksi punya tuduhan aku lihat")
	check(engine.dialogue.accusation_for(bystander, me.person_id).is_empty(),
		"tanpa saksi atau kabar tidak muncul tuduhan")
	check(state.rumors.size() == 1
		and int(state.rumors[0]["rumor_id"]) >= 1
		and String(state.rumors[0]["kind"]) == "ambil",
		"sumber rumor membawa rumor_id dan jenis kejadian")
	# Bicara menyebut petunjuk, biaya 5 menit, tanpa bonus sapaan ganda.
	me.pos = witness.pos + Vector2(1.0, 0)
	var tick_before = state.tick_count
	var msg = engine.do_action("bicara")
	check(msg.contains("aku lihat sendiri"),
		"bicara menyebut aku lihat sendiri: " + msg)
	check(state.tick_count - tick_before == 5, "bicara tetap 5 menit")
	# Bohong ke saksi: ingatan bohong, hormat turun, bukti tetap.
	var rep_before: Array = state.reputation.get(
		witness.faction + ":" + str(me.person_id), [0, 0, 0, 0]).duplicate()
	var evidence_before = float(acc["memory"]["strength"])
	tick_before = state.tick_count
	me.pos = witness.pos + Vector2(1.0, 0)
	msg = engine.do_action("bohong")
	check(msg.contains("melihatnya sendiri"),
		"bohong ke saksi dijawab sebagai bohong")
	check(state.tick_count - tick_before == 5,
		"jawaban menambah 5 menit sekali")
	check(not memory_of(witness, "bohong", me.person_id).is_empty(),
		"saksi mengingat kebohongan")
	var rep_after: Array = state.reputation[
		witness.faction + ":" + str(me.person_id)]
	check(float(rep_after[1]) < float(rep_before[1]),
		"hormat faksi saksi turun sesudah bohong")
	check(absf(float(acc["memory"]["strength"]) - evidence_before) < 0.001,
		"bukti pengambilan saksi tidak melemah oleh bohong")
	# Cooldown bersama: rayu sesudah bohong tertahan, pangan tidak pindah.
	witness.hunger = 90.0
	me.food = 2
	me.pos = witness.pos + Vector2(1.0, 0)
	var food_before = witness.food
	msg = engine.do_action("rayu")
	check(msg.contains("baru saja") and me.food == 2
		and witness.food == food_before,
		"cooldown jawaban bersama 240 menit menahan rayu")


func _test_rumor_holder() -> void:
	var pair = make_state(81002)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var victim = state.persons[1]
	victim.pos = me.pos + Vector2(1.2, 0)
	victim.food = 3
	engine.do_action("ambil-makanan")
	# Sebar alami lewat hari-hari berikutnya.
	for i in 2 * 1440:
		engine.tick()
	var holder = null
	for p in state.persons:
		if p.person_id in [me.person_id, victim.person_id]:
			continue
		var m = memory_of(p, "rumor", me.person_id)
		if not m.is_empty() and String(m.get("event_kind", "")) == "ambil":
			holder = p
			break
	check(holder != null, "kabar pengambilan menyebar ke pembawa kabar")
	if holder == null:
		return
	var acc = engine.dialogue.accusation_for(holder, me.person_id)
	check(String(acc["origin_kind"]) == "rumor",
		"pembawa kabar tuduhannya aku dengar")
	me.pos = holder.pos + Vector2(1.0, 0)
	var msg = engine.do_action("bicara")
	check(msg.contains("aku dengar dari orang"),
		"bicara menyebut aku dengar dari orang")
	var memory_before = float(acc["memory"]["strength"])
	var source_before = 0.0
	for rumor in state.rumors:
		if int(rumor.get("rumor_id", -2)) == int(acc["rumor_id"]):
			source_before = float(rumor["strength"])
	me.pos = holder.pos + Vector2(1.0, 0)
	msg = engine.do_action("bohong")
	check(msg.contains("ragu"), "bohong ke pembawa kabar membuatnya ragu")
	check(absf(float(acc["memory"]["strength"])
		- memory_before * 0.5) < 0.01,
		"ingatan rumor tinggal separuh sesudah bohong")
	var source_after = 0.0
	for rumor in state.rumors:
		if int(rumor.get("rumor_id", -2)) == int(acc["rumor_id"]):
			source_after = float(rumor["strength"])
			check(holder.person_id in rumor.get("clarified_by", []),
				"pembawa kabar tidak kena sebar ulang sumber itu")
	check(absf(source_after - source_before * 0.5) < 0.01,
		"sumber rumor tinggal separuh sesudah bohong")


func _test_two_sources_clarify() -> void:
	var pair = make_state(81003)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var holder = state.persons[1]
	# Dua sumber subjek sama, Luruskan hanya menyasar satu.
	state.rumors = [
		{"rumor_id": 41, "kind": "ambil", "subject": me.person_id,
			"text": "Pendatang mengambil makanan.", "strength": -2.0,
			"day": state.day, "village": "A", "heard_by": [holder.person_id],
			"clarified_by": []},
		{"rumor_id": 42, "kind": "pukul", "subject": me.person_id,
			"text": "Pendatang memukul warga.", "strength": -3.0,
			"day": state.day, "village": "A", "heard_by": [],
			"clarified_by": []},
	]
	state.next_rumor_id = 43
	state.remember(holder, "rumor", me.person_id, -1.6,
		"Kata orang, pendatang mengambil makanan.", 41, "rumor", "ambil")
	holder.pos = me.pos + Vector2(1.0, 0)
	var msg = engine.do_action("luruskan")
	check(msg.contains("meluruskan"), "luruskan berhasil ke pemegang rumor")
	check(absf(float(state.rumors[0]["strength"]) - -1.4) < 0.01,
		"sumber yang diluruskan mengecil")
	check(float(state.rumors[1]["strength"]) == -3.0
		and state.rumors[1]["clarified_by"].is_empty(),
		"sumber kedua subjek sama tidak disentuh luruskan")
	# Ingatan lama tanpa rumor_id: klarifikasi lokal saja.
	var pair2 = make_state(81004)
	var state2 = pair2[0]
	var engine2 = pair2[1]
	var me2 = state2.player()
	var holder2 = state2.persons[1]
	state2.rumors = [
		{"rumor_id": 7, "kind": "ambil", "subject": me2.person_id,
			"text": "Pendatang mengambil makanan.", "strength": -2.0,
			"day": state2.day, "village": "A", "heard_by": [],
			"clarified_by": []},
	]
	holder2.memories.append({"kind": "rumor", "actor": me2.person_id,
		"strength": -1.6, "day": state2.day,
		"text": "Kata orang, pendatang mengambil makanan."})
	holder2.pos = me2.pos + Vector2(1.0, 0)
	engine2.do_action("luruskan")
	check(float(state2.rumors[0]["strength"]) == -2.0,
		"ingatan lama tanpa ID hanya klarifikasi lokal")


func _test_rayu() -> void:
	var pair = make_state(81005)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var victim = state.persons[1]
	victim.pos = me.pos + Vector2(1.2, 0)
	victim.food = 3
	engine.do_action("ambil-makanan")
	# Tas kosong: ditolak tanpa memakan cooldown.
	me.food = 0
	me.pos = victim.pos + Vector2(1.0, 0)
	var msg = engine.do_action("rayu")
	check(msg.contains("Tasmu kosong") and victim.food == 2,
		"rayu tas kosong ditolak pangan tidak berpindah")
	# Lapar di atas 70 menerima, bukti tetap ada.
	me.food = 1
	victim.hunger = 85.0
	me.pos = victim.pos + Vector2(1.0, 0)
	msg = engine.do_action("rayu")
	check(me.food == 0 and victim.food == 3,
		"rayu diterima warga lapar pangan berpindah")
	check(not memory_of(victim, "rayu", me.person_id).is_empty()
			and memory_of(victim, "beri", me.person_id).is_empty(),
		"penerima rayu mengingat kind rayu sendiri, bukan beri")
	check(not engine.dialogue.accusation_for(victim, me.person_id).is_empty(),
		"bukti pengambilan tetap ada sesudah rayu")
	# Tidak cukup lapar menolak, pangan tetap di tas.
	var pair2 = make_state(81006)
	var state2 = pair2[0]
	var engine2 = pair2[1]
	var me2 = state2.player()
	var victim2 = state2.persons[1]
	victim2.pos = me2.pos + Vector2(1.2, 0)
	victim2.food = 3
	engine2.do_action("ambil-makanan")
	me2.food = 2
	victim2.hunger = 40.0
	me2.pos = victim2.pos + Vector2(1.0, 0)
	msg = engine2.do_action("rayu")
	check(msg.contains("menolak") and me2.food == 2 and victim2.food == 2,
		"rayu ditolak warga kenyang pangan tetap di tas")


func _test_ancam() -> void:
	var pair = make_state(81007)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var victim = state.persons[1]
	victim.pos = me.pos + Vector2(1.2, 0)
	victim.food = 3
	engine.do_action("ambil-makanan")
	var rep_before: Array = state.reputation.get(
		victim.faction + ":" + str(me.person_id), [0, 0, 0, 0]).duplicate()
	me.pos = victim.pos + Vector2(1.0, 0)
	var msg = engine.do_action("ancam")
	check(msg.contains("ketakutan"), "ancam membuat pendengar takut")
	var threat = memory_of(victim, "ancam", me.person_id)
	check(not threat.is_empty() and float(threat["strength"]) == -3.0,
		"ingatan ancam bernilai -3")
	var rep_after: Array = state.reputation[
		victim.faction + ":" + str(me.person_id)]
	check(float(rep_after[0]) > float(rep_before[0])
		and float(rep_after[2]) < float(rep_before[2]),
		"takut naik sayang turun sesudah ancam")
	check(not engine.dialogue.accusation_for(victim, me.person_id).is_empty(),
		"tuduhan tetap hidup sesudah ancam")
	# Ingatan -3 ikut perilaku menjaga jarak.
	victim.pos = me.pos + Vector2(2.0, 0)
	var before_pos = victim.pos
	engine._move_person(victim)
	check(victim.pos.distance_to(me.pos) > before_pos.distance_to(me.pos),
		"warga terancam menjaga jarak dari pemain")


func _test_guards() -> void:
	var pair = make_state(81008)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var victim = state.persons[1]
	var bystander = state.persons[2]
	victim.pos = me.pos + Vector2(1.2, 0)
	victim.food = 3
	engine.do_action("ambil-makanan")
	# Target berpindah jauh, warga lain dekat: nol efek ke pengganti
	# dan tuduhan asli tidak berubah.
	var evidence = float(engine.dialogue.accusation_for(
		victim, me.person_id)["memory"]["strength"])
	victim.pos = Vector2(0, -45)
	bystander.pos = me.pos + Vector2(1.0, 0)
	var msg = engine.do_action("bohong")
	check(msg.contains("Tidak ada tuduhan"),
		"jawaban ke target pengganti tanpa tuduhan ditolak")
	check(absf(float(engine.dialogue.accusation_for(
		victim, me.person_id)["memory"]["strength"]) - evidence) < 0.001,
		"tuduhan asli tidak berubah oleh tap ke orang lain")
	# Dua tap beruntun: efek tepat sekali.
	me.food = 2
	victim.hunger = 90.0
	victim.pos = me.pos + Vector2(1.0, 0)
	bystander.pos = Vector2(0, -45)
	engine.do_action("rayu")
	me.pos = victim.pos + Vector2(1.0, 0)
	engine.do_action("rayu")
	check(me.food == 1, "dua tap rayu hanya satu pangan berpindah")
	# Pendengar mati saat sheet terbuka: tidak ada efek.
	var pair2 = make_state(81009)
	var state2 = pair2[0]
	var engine2 = pair2[1]
	var me2 = state2.player()
	var victim2 = state2.persons[1]
	victim2.pos = me2.pos + Vector2(1.2, 0)
	victim2.food = 3
	engine2.do_action("ambil-makanan")
	engine2.kill_npc(victim2, "uji")
	me2.pos = victim2.pos + Vector2(1.0, 0)
	msg = engine2.do_action("ancam")
	check(msg.begins_with("Dekati"),
		"pendengar mati tidak bisa diancam")


## Satu batas jarak resolver dan dialog, 5,2 unit. Di 4,7
## jawaban dulu ditolak dialog tapi tetap ditagih waktu dan
## Rayu memicu transfer. Sekarang sah, di 5,3 batal nol biaya.
func _test_answer_distance() -> void:
	for dist in [4.2, 4.7, 5.2, 5.3]:
		for action in ["bohong", "rayu", "ancam"]:
			var pair = make_state(82000 + int(dist * 10))
			var state = pair[0]
			var engine = pair[1]
			var me = state.player()
			var victim = state.persons[1]
			victim.pos = me.pos + Vector2(dist, 0)
			victim.hunger = 71.0
			victim.food = 0
			me.food = 1
			state.remember(victim, "ambil", me.person_id, -2.5,
				"Pendatang mengambil makanan.", 1, "langsung", "ambil")
			var tick_before = state.tick_count
			engine.do_action(action, victim.person_id)
			var ok = bool(engine.last_result["ok"])
			if dist <= 5.2:
				check(ok and state.tick_count - tick_before == 5,
					"%s sah di jarak %s" % [action, str(dist)])
				if action == "rayu":
					check(me.food == 0 and victim.food == 1,
						"rayu jarak %s tepat satu pangan pindah" % str(dist))
			else:
				check(not ok and state.tick_count == tick_before
					and me.food == 1 and victim.food == 0
					and engine._cooldown_remaining("jawab",
						str(victim.person_id)) == 0,
					"%s di 5,3 batal nol menit nol transfer" % action)
	# Tanpa ID di luar jangkauan juga batal nol biaya.
	var pair2 = make_state(82099)
	var me2 = pair2[0].player()
	var victim2 = pair2[0].persons[1]
	victim2.pos = me2.pos + Vector2(5.3, 0)
	pair2[0].remember(victim2, "ambil", me2.person_id, -2.5,
		"Pendatang mengambil makanan.", 1, "langsung", "ambil")
	var tick2 = pair2[0].tick_count
	pair2[1].do_action("rayu")
	check(not bool(pair2[1].last_result["ok"])
		and pair2[0].tick_count == tick2,
		"jawaban tanpa ID di 5,3 batal nol biaya")


func _test_migration() -> void:
	var pair = make_state(81010)
	var state = pair[0]
	var v4 = state.to_dict(0)
	v4["schema_version"] = 4
	v4.erase("next_rumor_id")
	v4["rumors"] = [
		{"subject": 1, "text": "satu", "strength": -2.0, "day": 1,
			"village": "A", "heard_by": [], "clarified_by": []},
		{"subject": 1, "text": "dua", "strength": -3.0, "day": 1,
			"village": "A", "heard_by": [], "clarified_by": []},
	]
	var path_save = "user://test-dialogue-v4.json"
	var f = FileAccess.open(path_save, FileAccess.WRITE)
	f.store_string(JSON.stringify(v4))
	f.close()
	var r = SaveManager.load_with_status(path_save)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v4 termigrasi ke v10")
	check(int(r["dict"]["rumors"][0]["rumor_id"]) == 1
		and int(r["dict"]["rumors"][1]["rumor_id"]) == 2
		and int(r["dict"]["next_rumor_id"]) == 3,
		"sumber lama diberi ID menurut urutan tersimpan")


func _test_sim30_scenario() -> void:
	# Skenario pemicu: ambil, kabar menyebar, diluruskan, hari ke-14
	# tidak ada sebar ulang atau sumber lama. Rumor kedua menua normal.
	var state = SimState.create(occupied(), 777)
	var engine = SimEngine.new(state)
	state.minute_of_day = 600.0
	var me = state.player()
	var victim = state.persons[1]
	victim.pos = me.pos + Vector2(1.2, 0)
	victim.food = 5
	engine.do_action("ambil-makanan")
	for i in 2 * 1440:
		engine.tick()
	var holder = null
	for p in state.persons:
		if p.person_id in [me.person_id, victim.person_id]:
			continue
		if not memory_of(p, "rumor", me.person_id).is_empty():
			holder = p
			break
	check(holder != null, "skenario Sim30 kabar menyebar sebelum diluruskan")
	if holder != null:
		me.pos = holder.pos + Vector2(1.0, 0)
		engine.do_action("luruskan")
	# Rumor kedua lahir hari ke-3 dari kejadian lain.
	var victim2 = state.persons[2]
	me.pos = victim2.pos + Vector2(1.0, 0)
	victim2.food = 5
	state.action_cooldowns.clear()
	engine.do_action("pukul")
	for i in 11 * 1440:
		engine.tick()
	var old_sources = 0
	for rumor in state.rumors:
		if String(rumor.get("kind", "")) == "ambil" \
				and int(rumor.get("subject", -1)) == me.person_id:
			old_sources += 1
	check(old_sources == 0,
		"hari ke-14 sumber rumor pertama sudah mati")
	if holder != null:
		var respread = false
		for m in holder.memories:
			if String(m.get("kind", "")) == "rumor" \
					and String(m.get("event_kind", "")) == "ambil":
				respread = true
		check(not respread,
			"yang sudah diluruskan tidak kena sebar ulang")
	for i in 17 * 1440:
		engine.tick()
	var alive = 0
	for p in state.persons:
		if p.alive:
			alive += 1
	print("SIM30-DIALOGUE day=%d alive=%d rumors=%d" % [
		state.day, alive, state.rumors.size()])
	check(alive == 25 and state.deaths == 0,
		"Sim30 skenario dialog desa tidak kolaps")
	# Kontrol seed kedua tanpa input.
	var control = SimState.create(occupied(), 20261216)
	var control_engine = SimEngine.new(control)
	for i in 30 * 1440:
		control_engine.tick()
	var alive_c = 0
	var starving = 0
	for p in control.persons:
		if p.alive:
			alive_c += 1
		if p.hunger > 95.0:
			starving += 1
	check(alive_c == 25 and control.deaths == 0 and starving <= 3,
		"Sim30 kontrol seed 20261216 bersih fase 8")
