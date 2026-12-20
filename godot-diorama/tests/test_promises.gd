extends SceneTree
## Janji seporsi: kebutuhan nyata, kata terikat wajah, waktu dan pemberian.

const Geo = preload("res://scripts/geo.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
const PromiseRecord = preload("res://scripts/sim/promise_record.gd")
const FOOTPRINTS := [
	{"name": "sumurA", "pos": Geo.VILLAGE_A, "radius": 2.0},
	{"name": "pasarA1", "pos": Geo.VILLAGE_A + Vector2(5, 0), "radius": 2.0},
	{"name": "kuilA", "pos": Geo.VILLAGE_A + Vector2(12, 0), "radius": 3.0},
	{"name": "rumahA0", "pos": Geo.VILLAGE_A + Vector2(0, 12), "radius": 3.0},
	{"name": "sumurB", "pos": Geo.VILLAGE_B, "radius": 2.0},
	{"name": "pasarB1", "pos": Geo.VILLAGE_B + Vector2(5, 0), "radius": 2.0},
	{"name": "rumahB0", "pos": Geo.VILLAGE_B + Vector2(0, 12), "radius": 3.0},
]

var passes := 0
var failures := 0


func _init() -> void:
	_test_offer_and_delivery()
	_test_refusals()
	_test_unrelated_transfers()
	_test_deadline()
	_test_identity_and_death()
	_test_sleep_catchup()
	_test_save()
	print("PROMISES: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
		print("PASS: ", label)
	else:
		failures += 1
		print("FAIL: ", label)


func _setup():
	var s = SimState.create(FOOTPRINTS, 20261216)
	for p in s.persons:
		p.hunger = 10.0
		p.food = 0
		p.fatigue = 10.0
		p.busy_until_tick = 100000
		p.pos = Geo.VILLAGE_B
		p.target = p.pos
	s.player().pos = Geo.VILLAGE_A
	s.person_by_id(100).pos = Geo.VILLAGE_A + Vector2(1, 0)
	s.person_by_id(100).hunger = 55.0
	return SimEngine.new(s)


func _count_chronicle(s, needle: String) -> int:
	var count := 0
	for entry in s.chronicle:
		if entry.kind == "janji" and String(entry.text).contains(needle):
			count += 1
	return count


func _promise_memory(person) -> Dictionary:
	for memory in person.memories:
		if memory.kind == "janji":
			return memory
	return {}


func _test_offer_and_delivery() -> void:
	var e = _setup()
	var s = e.state
	var me = s.player()
	var recipient = s.person_by_id(100)
	var before: Dictionary = s.to_dict(0).duplicate(true)
	var quote: Dictionary = SimPreview.all(e, 100, -1, Vector2.DOWN)["janji-pangan"]
	check(quote.ok and quote.danger and quote.cost_minutes == 5
		and quote.cost_resources.is_empty() and quote.person_id == 100
		and quote.desc.contains("H1 13:00") and quote.desc.contains("hormat −2")
		and s.to_dict(0) == before, "preview jujur tenggat biaya risiko tanpa mutasi")
	check(e.promises.person_text(recipient).contains("Bekalku habis")
		and e.promises.status_text() == "", "kebutuhan warga mengundang bantuan tanpa tugas aktif")
	e.do_action("janji-pangan", 100)
	check(e.last_result.ok and s.tick_count == 5 and s.food_promise is PromiseRecord
		and s.food_promise.actor_id == me.person_id and s.food_promise.recipient_id == 100
		and s.food_promise.started_tick == 0 and s.food_promise.due_tick == 360,
		"janji lima menit, tenggat enam jam sejak komit")
	check(s.reputation == before.reputation and recipient.memories.is_empty()
		and me.food == 0 and s.rng.state == int(before.rng_state),
		"berjanji tidak memberi reputasi barang ingatan atau undian")
	check(e._cooldown_remaining("janji-pangan", str(me.person_id)) == 1435
		and _count_chronicle(s, "berjanji") == 1,
		"satu cooldown 24 jam per wajah dan satu catatan janji")
	check(e.promises.active_for(recipient)
		and e.promises.status_text() == "Janji: Sari · desa A\n1 pangan sebelum H1 13:00"
		and e.promises.person_text(recipient).contains("Beri Pangan"),
		"status dua baris menyebut penerima desa tenggat dan cara memenuhi")
	me.food = 1
	recipient.hunger = 20.0
	var give: Dictionary = SimPreview.all(e, 100, -1, Vector2.DOWN)["beri-makanan"]
	check(give.ok and give.desc_short.contains("Tepati janji"),
		"warga yang sudah makan tetap menerima bekal, kartu beri menandai janji")
	e.do_action("beri-makanan", 100)
	check(e.last_result.ok and me.food == 0 and recipient.food == 1
		and e.last_result.food_delta == -1 and s.food_promise == null
		and e.last_result.text.contains("Janji ditepati"),
		"pangan fisik berpindah sekali dan janji selesai")
	check(s.reputation[recipient.faction + ":1"] == [0.0, 2.0, 2.0, -1.0]
		and _promise_memory(recipient).strength == 3.0
		and _promise_memory(recipient).actor == 1
		and _promise_memory(recipient).origin_kind == "langsung"
		and s.rumors.is_empty(), "lunas tambah hormat satu di atas beri biasa tanpa saksi karangan")
	check(_count_chronicle(s, "menepati") == 1 and e.promises.status_text() == ""
		and e.promises.delivered(me, recipient) == "", "pelunasan idempoten dan status menghilang")
	recipient.memories = [_promise_memory(recipient)]
	check(e.followers.direct_good_memory(recipient, 1) == 0.0,
		"ingatan janji sendiri tidak membuka pengikut")


func _reject(e, id: int, label: String) -> void:
	var before: Dictionary = e.state.to_dict(0).duplicate(true)
	var preview = e.resolver.resolve("janji-pangan", id)
	e.do_action("janji-pangan", id)
	check(not preview.ok and not e.last_result.ok and preview.reason == e.last_result.reason
		and e.state.to_dict(0) == before, label + " ditolak tanpa biaya atau perubahan")


func _test_refusals() -> void:
	var e = _setup()
	var s = e.state
	var recipient = s.person_by_id(100)
	s.player().food = 1
	_reject(e, 100, "tas sudah punya pangan")
	s.player().food = 0
	recipient.hunger = 54.99
	_reject(e, 100, "lapar belum 55")
	recipient.hunger = 55.0
	recipient.food = 1
	_reject(e, 100, "warga sudah punya bekal")
	recipient.food = 0
	recipient.pos = s.player().pos + Vector2(5.21, 0)
	_reject(e, 100, "warga terlalu jauh")
	recipient.pos = s.player().pos + Vector2(5.2, 0)
	check(e.resolver.resolve("janji-pangan", 100).ok, "jarak tepat 5,2 diterima")
	recipient.alive = false
	_reject(e, 100, "warga mati")
	recipient.alive = true
	_reject(e, 1, "janji kepada diri sendiri")
	_reject(e, 99999, "sasaran hilang tidak diganti tetangga")
	e.do_action("janji-pangan", 100)
	_reject(e, 100, "janji sama masih aktif")
	var other = s.person_by_id(101)
	other.pos = s.player().pos + Vector2(1, 0)
	other.hunger = 55.0
	_reject(e, 101, "janji orang lain masih aktif")
	s.player().food = 1
	e.do_action("beri-makanan", 100)
	_reject(e, 101, "lunas belum melewati cooldown global wajah")
	s.tick_count = 1440
	check(e.promises.refusal(s.player(), other) == "", "janji baru tersedia tepat sesudah 24 jam")


func _test_unrelated_transfers() -> void:
	var e = _setup()
	var s = e.state
	var me = s.player()
	var target = s.person_by_id(100)
	e.do_action("janji-pangan", 100)
	var other = s.person_by_id(101)
	other.pos = me.pos + Vector2(2, 0)
	me.food = 1
	e.do_action("beri-makanan", 101)
	check(e.last_result.ok and s.food_promise != null and target.food == 0,
		"beri orang lain tidak memenuhi janji")
	me.wood = 1
	e.do_action("beri-kayu", 100)
	check(e.last_result.ok and s.food_promise != null, "beri kayu bukan seporsi bekal")
	s.remember(target, "ambil", me.person_id, -2.0, "Aku melihat pengambilan.")
	target.hunger = 80.0
	me.food = 1
	e.do_action("rayu", 100)
	check(e.last_result.ok and s.food_promise != null
		and _promise_memory(target).is_empty(), "pangan untuk rayu tuduhan bukan pelunasan")
	me.food = 2
	me.pos = s.world.find_kind("pasar", "A").pos
	e.do_action("jual-pangan", -1, s.world.find_kind("pasar", "A").building_id)
	check(e.last_result.ok and s.food_promise != null, "jual pangan ke desa bukan pemberian penerima")
	me.food = 0
	me.pos = target.pos
	e.do_action("beri-makanan", 100)
	check(not e.last_result.ok and s.food_promise != null, "beri gagal tidak menghapus janji")
	me.food = 1
	e.do_action("beri-makanan", 100)
	check(e.last_result.ok and s.food_promise == null, "beri asli sesudah transaksi lain melunasi")


func _test_deadline() -> void:
	var e = _setup()
	var s = e.state
	var recipient = s.person_by_id(100)
	e.do_action("janji-pangan", 100)
	e._advance(354)
	check(s.tick_count == 359 and s.food_promise != null,
		"janji masih aktif satu menit sebelum tenggat")
	e.tick()
	check(s.tick_count == 360 and s.food_promise == null
		and _promise_memory(recipient).strength == -3.0
		and s.reputation[recipient.faction + ":1"] == [0.0, -2.0, -2.0, 0.0],
		"tepat tenggat ingkar sekali dengan dampak tertulis")
	check(_count_chronicle(s, "mengingkari") == 1 and s.rumors.is_empty()
		and e.followers.has_bad_direct_memory(recipient, 1),
		"ingkar menjadi sejarah dan penolakan personal pengikut")
	var rep: Dictionary = s.reputation.duplicate(true)
	e._advance(30)
	check(s.reputation == rep and _count_chronicle(s, "mengingkari") == 1,
		"tick lanjutan tidak mengulang denda")
	s.player().food = 1
	e.do_action("beri-makanan", 100)
	check(e.last_result.ok and not e.last_result.text.contains("Janji ditepati")
		and _promise_memory(recipient).strength == -3.0,
		"pemberian terlambat tetap baik tetapi sejarah ingkar tidak dihapus")
	var before_deadline = _setup()
	before_deadline.do_action("janji-pangan", 100)
	before_deadline._advance(354)
	before_deadline.state.player().food = 1
	before_deadline.do_action("beri-makanan", 100)
	check(before_deadline.last_result.ok and before_deadline.state.tick_count == 362
		and _count_chronicle(before_deadline.state, "menepati") == 1
		and _count_chronicle(before_deadline.state, "mengingkari") == 0,
		"serah tepat sebelum tenggat dihitung sebelum tiga menit aksi maju")
	var ordinary = _setup()
	var hungry = ordinary.state.person_by_id(100)
	hungry.hunger = 72.0
	ordinary.do_action("janji-pangan", 100)
	ordinary._advance(30)
	check(hungry.hunger < 55.0 and ordinary.state.food_promise != null,
		"warga makan sendiri dari lumbung selama menunggu, janji tetap bekal")


func _test_identity_and_death() -> void:
	var e = _setup()
	var s = e.state
	e.do_action("janji-pangan", 100)
	var old = s.player()
	e.death.die_and_respawn("uji janji")
	check(s.food_promise == null and s.player_person_id != old.person_id
		and not e.promises.active_for(s.person_by_id(100))
		and _count_chronicle(s, "gugur") == 1, "mati menutup janji wajah lama tanpa diwariskan")
	var new_id = s.player_person_id
	e._advance(360)
	check(s.reputation["warga:" + str(new_id)] == [0.0, 0.0, 0.0, 0.0]
		and _count_chronicle(s, "mengingkari") == 0, "wajah baru tidak ditagih janji lama")
	var dead_recipient = _setup()
	dead_recipient.do_action("janji-pangan", 100)
	var prior: Dictionary = dead_recipient.state.reputation.duplicate(true)
	dead_recipient.death.kill_npc(dead_recipient.state.person_by_id(100), "uji janji")
	check(dead_recipient.state.food_promise == null
		and dead_recipient.state.reputation == prior
		and _count_chronicle(dead_recipient.state, "gugur") == 1,
		"penerima mati menggugurkan janji tanpa denda")
	var simultaneous = _setup()
	simultaneous.do_action("janji-pangan", 100)
	simultaneous._advance(354)
	simultaneous.state.person_by_id(100).health = 0.0
	simultaneous.state.person_by_id(100).hunger = 80.0
	simultaneous.tick()
	check(simultaneous.state.food_promise == null
		and _count_chronicle(simultaneous.state, "gugur") == 1
		and _count_chronicle(simultaneous.state, "mengingkari") == 0,
		"kematian di tick tenggat diproses sebelum denda janji")


func _test_sleep_catchup() -> void:
	var e = _setup()
	e.state.minute_of_day = 1080.0
	e.do_action("janji-pangan", 100)
	var temple = e.state.world.find_kind("kuil", "A")
	e.state.player().pos = temple.pos
	e.do_action("tidur", -1, temple.building_id)
	check(e.last_result.ok and e.state.food_promise == null
		and _count_chronicle(e.state, "mengingkari") == 1,
		"tidur melewati tenggat tetap memproses satu ingkar")
	var caught = _setup()
	caught.do_action("janji-pangan", 100)
	var amount = SaveManager.apply_catchup(caught.state, caught,
		100000, 121600, "user://promise-catchup.json")
	check(amount == 360 and caught.state.food_promise == null
		and _count_chronicle(caught.state, "mengingkari") == 1,
		"catch-up melewati tenggat sama dengan jam dunia")
	var restored = SimState.restore(SaveManager.load_dict("user://promise-catchup.json"), FOOTPRINTS)
	var again = SimEngine.new(restored)
	again._advance(10)
	check(_count_chronicle(restored, "mengingkari") == 1,
		"reload sesudah catch-up tidak mengulang denda")


func _write(path: String, data: Dictionary) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


## JSON membulatkan desimal tubuh yang sudah ada. Identitas, waktu,
## kronik dan state RNG tetap persis; angka pecahan toleransi 1e-9.
func _same(a, b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 0.000000001
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key in a:
			if not b.has(key) or not _same(a[key], b[key]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for index in a.size():
			if not _same(a[index], b[index]):
				return false
		return true
	return a == b


func _test_save() -> void:
	var e = _setup()
	e.do_action("janji-pangan", 100)
	e._advance(173)
	var s = e.state
	check(SaveManager.save(s, "user://promise-roundtrip.json") == OK,
		"save janji aktif berhasil")
	var saved = SaveManager.load_dict("user://promise-roundtrip.json")
	var restored = SimState.restore(saved, FOOTPRINTS)
	var again = SimEngine.new(restored)
	check(restored.food_promise.to_dict() == s.food_promise.to_dict()
		and again.promises.status_text() == e.promises.status_text()
		and int(saved.schema_version) == 10, "schema10 memulihkan identitas tenggat dan tampilan")
	e._advance(190)
	again._advance(190)
	var continued: Dictionary = s.to_dict(0)
	var resumed: Dictionary = restored.to_dict(0)
	check(_same(continued, resumed),
		"lanjut sesudah reload menghasilkan keadaan dan RNG sama melewati tenggat")
	var old: Dictionary = saved.duplicate(true)
	old.schema_version = 9
	old.erase("food_promise")
	var migrated = SaveManager.migrate(old)
	var old_state = SimState.restore(migrated, FOOTPRINTS)
	check(int(migrated.schema_version) == 10 and old_state.food_promise == null
		and old_state.persons.size() == 25, "save9 termigrasi tanpa mengarang janji")
	var source = _setup()
	source.do_action("janji-pangan", 100)
	var good: Dictionary = source.state.to_dict(0).duplicate(true)
	var path := "user://promise-corrupt.json"
	_write(path.get_basename() + ".bak.json", good)
	var cases: Array = ["string", {"actor_id": 1}]
	for key_value in [["actor_id", "1"], ["recipient_id", 100.5],
			["recipient_id", 99999], ["recipient_id", 1], ["actor_id", 101],
			["started_tick", -1], ["started_tick", 10], ["due_tick", 361],
			["due_tick", []], ["village", "X"], ["village", "B"]]:
		var bad: Dictionary = good.food_promise.duplicate(true)
		bad[key_value[0]] = key_value[1]
		cases.append(bad)
	for index in cases.size():
		var corrupt: Dictionary = good.duplicate(true)
		corrupt.food_promise = cases[index]
		_write(path, corrupt)
		var result = SaveManager.load_with_status(path)
		check(result.status == "dari-backup"
			and PromiseRecord.from_dict(result.dict.food_promise).to_dict() == good.food_promise,
			"record janji rusak %d jatuh ke backup utuh" % index)
	var dead: Dictionary = good.duplicate(true)
	for person in dead.persons:
		if int(person.id) == 100:
			person.alive = false
	_write(path, dead)
	check(SaveManager.load_with_status(path).status == "dari-backup",
		"record janji menunjuk penerima mati ditolak sebelum restore")
