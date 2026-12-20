extends SceneTree
## Uji fase 12S: suksesi pengikut.
## Lanjut pecah bubar, titipan, calon mati duluan, pemimpin NPC,
## pemain mati dua kali, klaim diterima ditolak, Sim30 reload.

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
	return [state, engine]


## Kelompok tiga pengikut pemain dengan ingatan langsung ke
## pemain, dan ingatan antar pengikut sesuai parameter.
func make_group(seed_v: int, cross_memory: bool) -> Array:
	var pair = make_state(seed_v)
	var state = pair[0]
	var engine = pair[1]
	var me = state.player()
	var group: Array = []
	for i in range(1, 4):
		var follower = state.persons[i]
		state.remember(follower, "beri", me.person_id, 2.0,
			"Pendatang memberi makanan.")
		follower.pos = me.pos + Vector2(2.0, 0)
		engine.do_action("ajak-ikut")
		group.append(follower)
	if cross_memory:
		# Dua pengikut mengingat kebaikan calon pertama.
		for follower in [group[1], group[2]]:
			state.remember(follower, "sembuh", group[0].person_id, 3.5,
				"%s menyembuhkanku." % group[0].display_name)
	return [state, engine, group]


func succession_entries(state) -> int:
	var count = 0
	for entry in state.chronicle:
		if String(entry.get("kind", "")) == "suksesi":
			count += 1
	return count


func _init() -> void:
	_test_continue_split_dissolve()
	_test_designated_and_dead_heir()
	_test_npc_leader_and_double_death()
	_test_claim_after_succession()
	_test_migration()
	_test_sim30()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_continue_split_dissolve() -> void:
	# Lanjut: dua pengikut memilih calon titipan.
	var trio = make_group(121001, true)
	var state = trio[0]
	var engine = trio[1]
	var group: Array = trio[2]
	var me = state.player()
	group[0].pos = me.pos + Vector2(2.0, 0)
	var tick_before = state.tick_count
	var msg = engine.do_action("titip-penerus")
	check(msg.contains("menitipkan penerus")
		and me.preferred_heir_id == group[0].person_id,
		"titip penerus ke pengikut tercatat")
	check(state.tick_count - tick_before == 10,
		"titip penerus 10 menit")
	engine.debug_kill_player()
	check(group[1].follows_id == group[0].person_id
		and group[2].follows_id == group[0].person_id,
		"suksesi lanjut dua pengikut memilih penerus")
	check(succession_entries(state) == 1,
		"satu entri kronik suksesi bernama")
	check(engine.followers.followers_of(
		state.player_person_id).is_empty(),
		"wajah baru tidak mewarisi pengikut")
	# Pecah: satu ikut calon, satu menolak karena faksi memusuhi.
	trio = make_group(121002, true)
	state = trio[0]
	engine = trio[1]
	group = trio[2]
	me = state.player()
	group[0].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("titip-penerus")
	# Faksi berbeda supaya permusuhan hanya mengenai penolak.
	group[1].faction = "kuil"
	group[2].faction = "bengkel"
	state.add_reputation(group[2].faction, group[0].person_id,
		0, -5.0, 0, 0)
	engine.debug_kill_player()
	check(group[1].follows_id == group[0].person_id
		and group[2].follows_id < 0,
		"suksesi pecah faksi memusuhi menolak calon")
	# Bubar: tidak ada ingatan langsung ke calon mana pun.
	trio = make_group(121003, false)
	state = trio[0]
	engine = trio[1]
	group = trio[2]
	engine.debug_kill_player()
	var any_link = false
	for follower in group:
		if follower.follows_id >= 0:
			any_link = true
	check(not any_link, "tanpa ingatan ke calon kelompok bubar")
	check(succession_entries(state) == 1,
		"bubar tetap satu entri kronik")
	# Nol dan satu pengikut.
	var pair = make_state(121004)
	state = pair[0]
	engine = pair[1]
	engine.debug_kill_player()
	check(succession_entries(state) == 0,
		"nol pengikut tidak ada suksesi")
	pair = make_state(121005)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var solo = state.persons[1]
	state.remember(solo, "beri", me.person_id, 2.0,
		"Pendatang memberi makanan.")
	solo.pos = me.pos + Vector2(2.0, 0)
	engine.do_action("ajak-ikut")
	engine.debug_kill_player()
	check(solo.follows_id < 0 and succession_entries(state) == 1,
		"satu pengikut kelompok bubar diputus sekali")


func _test_designated_and_dead_heir() -> void:
	# Tanpa titipan: paling ambisius jadi calon.
	var trio = make_group(121011, false)
	var state = trio[0]
	var engine = trio[1]
	var group: Array = trio[2]
	group[0].ambition = 0.2
	group[1].ambition = 0.95
	group[2].ambition = 0.5
	# Pengikut lain mengingat kebaikan si ambisius.
	for follower in [group[0], group[2]]:
		state.remember(follower, "beri", group[1].person_id, 2.0,
			"Dia memberi makanan.")
	engine.debug_kill_player()
	check(group[0].follows_id == group[1].person_id
		and group[2].follows_id == group[1].person_id,
		"tanpa titipan pengikut paling ambisius memimpin")
	# Calon titipan mati duluan: titipan gugur, ambisius dipilih.
	trio = make_group(121012, true)
	state = trio[0]
	engine = trio[1]
	group = trio[2]
	var me = state.player()
	group[0].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("titip-penerus")
	engine.kill_npc(group[0], "uji")
	check(me.preferred_heir_id < 0,
		"calon titipan mati titipan terhapus")
	group[1].ambition = 0.95
	group[2].ambition = 0.2
	state.remember(group[2], "beri", group[1].person_id, 2.0,
		"Dia memberi makanan.")
	engine.debug_kill_player()
	check(group[2].follows_id == group[1].person_id,
		"sesudah calon mati suksesi memilih yang tersisa")
	# Titip ke bukan pengikut ditolak.
	var pair = make_state(121013)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var stranger = state.persons[1]
	stranger.pos = me.pos + Vector2(2.0, 0)
	var msg = engine.do_action("titip-penerus")
	check(msg.contains("bukan pengikutmu")
		and me.preferred_heir_id < 0,
		"titip penerus hanya ke pengikut")


func _test_npc_leader_and_double_death() -> void:
	# Pemimpin NPC mati, pengikutnya bersuksesi sama.
	var pair = make_state(121021)
	var state = pair[0]
	var engine = pair[1]
	var leader = state.persons[1]
	var heir = state.persons[2]
	var other = state.persons[3]
	heir.follows_id = leader.person_id
	other.follows_id = leader.person_id
	leader.preferred_heir_id = heir.person_id
	state.remember(other, "sembuh", heir.person_id, 3.5,
		"%s menyembuhkanku." % heir.display_name)
	engine.kill_npc(leader, "uji")
	check(other.follows_id == heir.person_id,
		"pemimpin NPC mati suksesi berjalan")
	# Pemain mati dua kali: suksesi pertama tidak diulang,
	# kematian kedua tanpa pengikut tidak menambah entri.
	var trio = make_group(121022, true)
	state = trio[0]
	engine = trio[1]
	var group: Array = trio[2]
	var me = state.player()
	group[0].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("titip-penerus")
	engine.debug_kill_player()
	engine.debug_kill_player()
	check(succession_entries(state) == 1,
		"pemain mati dua kali suksesi diputus sekali")
	check(group[1].follows_id == group[0].person_id,
		"kelompok penerus utuh sesudah kematian kedua")
	# Gelar dan reputasi tidak berpindah ke penerus.
	trio = make_group(121023, true)
	state = trio[0]
	engine = trio[1]
	group = trio[2]
	me = state.player()
	state.titles.append({"faction": "warga", "title": "Tetangga Baik",
		"person_id": me.person_id, "day": 1})
	state.add_reputation("warga", me.person_id, 0, 10, 10, 0)
	group[0].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("titip-penerus")
	engine.debug_kill_player()
	check(not state.has_title("warga", "Tetangga Baik",
			group[0].person_id),
		"gelar tidak berpindah ke penerus")
	var heir_rep: Array = state.reputation.get(
		"warga:" + str(group[0].person_id), [0, 0, 0, 0])
	check(float(heir_rep[1]) == 0.0,
		"reputasi tidak berpindah ke penerus")


func _test_claim_after_succession() -> void:
	# Klaim diterima: sebagian nama pulih, pengikut tidak kembali.
	var trio = make_group(121031, true)
	var state = trio[0]
	var engine = trio[1]
	var group: Array = trio[2]
	var me = state.player()
	var old_id = me.person_id
	group[0].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("titip-penerus")
	engine.debug_kill_player()
	var fresh = state.player()
	var knower = group[1]
	knower.pos = fresh.pos + Vector2(1.0, 0)
	var msg = engine.do_action("mengaku")
	check(msg.contains("percaya") or msg.contains("mengakui"),
		"klaim identitas bisa diterima sesudah suksesi: " + msg)
	check(knower.follows_id == group[0].person_id
		and engine.followers.followers_of(fresh.person_id).is_empty(),
		"klaim diterima tidak mengembalikan pengikut")
	check(old_id != fresh.person_id, "wajah baru ID berbeda")
	# Klaim ditolak: tidak ada ingatan tokoh lama, suksesi tetap.
	var pair = make_state(121032)
	state = pair[0]
	engine = pair[1]
	me = state.player()
	var follower = state.persons[1]
	follower.follows_id = me.person_id
	engine.debug_kill_player()
	fresh = state.player()
	var stranger = state.persons[2]
	stranger.memories.clear()
	stranger.pos = fresh.pos + Vector2(1.0, 0)
	msg = engine.do_action("mengaku")
	check(msg.contains("curiga") or msg.contains("menolak"),
		"klaim tanpa bukti ditolak")
	check(follower.follows_id < 0,
		"klaim ditolak suksesi tetap bubar")


func _test_migration() -> void:
	var pair = make_state(121041)
	var state = pair[0]
	var v8 = state.to_dict(0)
	v8["schema_version"] = 8
	for p in v8["persons"]:
		p.erase("preferred_heir_id")
	var path_save = "user://test-succession-v8.json"
	var f = FileAccess.open(path_save, FileAccess.WRITE)
	f.store_string(JSON.stringify(v8))
	f.close()
	var r = SaveManager.load_with_status(path_save)
	check(r["status"] == "ok"
		and int(r["dict"]["schema_version"]) == 10,
		"save v8 termigrasi ke v10")
	var restored = SimState.restore(r["dict"], occupied())
	check(restored.persons[1].preferred_heir_id == -1,
		"titipan lama default tidak ada")


func _test_sim30() -> void:
	# Reload tepat sesudah kematian, lewati hari penguburan.
	var trio = make_group(121051, true)
	var state = trio[0]
	var engine = trio[1]
	var group: Array = trio[2]
	var me = state.player()
	group[0].pos = me.pos + Vector2(2.0, 0)
	engine.do_action("titip-penerus")
	engine.debug_kill_player()
	var path_save = "user://test-succession-reload.json"
	SaveManager.save(state, path_save)
	var restored = SimState.restore(SaveManager.load_dict(path_save),
		occupied())
	var engine2 = SimEngine.new(restored)
	check(restored.person_by_id(group[1].person_id).follows_id
			== group[0].person_id,
		"hasil suksesi awet reload tepat sesudah kematian")
	while restored.day < 31:
		engine2.tick()
	var alive = 0
	var orphans = 0
	for p in restored.persons:
		if p.alive:
			alive += 1
		if p.follows_id >= 0:
			var leader = restored.person_by_id(p.follows_id)
			if leader == null or not leader.alive:
				orphans += 1
	print("SIM30-SUCCESSION day=%d alive=%d orphans=%d suksesi=%d" % [
		restored.day, alive, orphans, succession_entries(restored)])
	check(orphans == 0 and succession_entries(restored) == 1,
		"Sim30 reload penguburan suksesi sekali nol yatim")
	check(engine2.followers.followers_of(
		restored.player_person_id).is_empty(),
		"Sim30 nol warisan pengikut ke wajah baru")
	var control = SimState.create(occupied(), 20261216)
	var control_engine = SimEngine.new(control)
	for i in 30 * 1440:
		control_engine.tick()
	var alive_c = 0
	for p in control.persons:
		if p.alive:
			alive_c += 1
	check(alive_c == 25 and control.deaths == 0,
		"Sim30 kontrol seed 20261216 bersih fase 12S")
