extends SceneTree
## Barter pemain di dua desa, termasuk syarat stok, krisis dan pesta.

const Geo = preload("res://scripts/geo.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const SimPreview = preload("res://scripts/sim/sim_preview.gd")
const SimMarket = preload("res://scripts/sim/sim_market.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")

const BUY := "beli-pangan"
const SELL := "jual-pangan"
const FOOTPRINTS := [
	{"name": "pasarA1", "pos": Geo.VILLAGE_A + Vector2(4, 0), "radius": 2.0},
	{"name": "pasarA2", "pos": Geo.VILLAGE_A - Vector2(4, 0), "radius": 2.0},
	{"name": "pasarB1", "pos": Geo.VILLAGE_B + Vector2(4, 0), "radius": 2.0},
	{"name": "sumurA", "pos": Geo.VILLAGE_A, "radius": 2.0},
]

var passes := 0
var failures := 0


func _init() -> void:
	_test_exchange()
	_test_rejections()
	_test_thresholds()
	_test_crisis()
	_test_festival()
	print("MARKET: %d PASS, %d FAIL" % [passes, failures])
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
	# Tahan produksi dan konsumsi warga selama mengukur mutasi barter.
	for p in s.persons:
		p.busy_until_tick = 1000
		p.hunger = 10.0
	s.player().pos = Geo.VILLAGE_A
	s.player().wood = 1
	s.player().food = 2
	return SimEngine.new(s)


func _test_exchange() -> void:
	var e = _setup()
	var s = e.state
	var me = s.player()
	for v in ["A", "B"]:
		var stall = s.world.find_kind("pasar", v)
		var id = stall.building_id
		me.pos = stall.pos + Vector2(stall.radius + 7.0, 0)
		var stock = s.field_by_village[v]
		var wood = s.wood_by_village[v]
		var start = s.tick_count
		var before: Dictionary = s.to_dict(0).duplicate(true)
		var previews := SimPreview.all(e, -1, id, Vector2.DOWN)
		var buy: Dictionary = previews[BUY]
		var sell: Dictionary = previews[SELL]
		check(s.to_dict(0) == before and buy.ok and sell.ok and buy.building_id == id
			and buy.village == v and sell.village == v and sell.building_id == id,
			"pratinjau di batas jarak mengunci lapak %s tanpa mutasi" % v)
		check(buy.label == "Beli Pangan" and buy.cost == "−1 kayu · +2 pangan"
			and buy.cost_resources == {"kayu": 1} and buy.cost_minutes == 10
			and buy.desc_short.contains("10 mnt") and buy.market_wood == 1
			and sell.label == "Jual Pangan" and sell.cost == "−2 pangan · +1 kayu"
			and sell.cost_resources == {"pangan": 2} and sell.cost_minutes == 10
			and sell.desc_short.contains("10 mnt") and sell.market_wood == 1,
			"harga dan waktu dua arah di %s" % v)
		e.do_action(BUY, -1, id, Vector2.DOWN, v)
		check(e.last_result.ok and e.last_result.cost == buy.cost
			and e.last_result.food_delta == 2 and e.last_result.wood_delta == -1
			and e.last_result.at == stall.pos and e.last_result.village == v
			and me.food == 4 and me.wood == 0 and s.tick_count == start + 10
			and s.field_by_village[v] == stock - 2 and s.wood_by_village[v] == wood + 1,
			"tas dan stok sesudah beli di %s" % v)
		e.do_action(SELL, -1, id)
		check(e.last_result.ok and e.last_result.cost == sell.cost
			and me.food == 2 and me.wood == 1 and s.tick_count == start + 20
			and s.field_by_village[v] == stock and s.wood_by_village[v] == wood,
			"jual balik harga normal di %s tidak mencetak barang" % v)


func _reject(e, action: String, id: int, label: String, village := "", person_id := -1) -> void:
	var before: Dictionary = e.state.to_dict(0).duplicate(true)
	var preview = e.resolver.resolve(action, person_id, id, Vector2.DOWN, false, village)
	e.do_action(action, person_id, id, Vector2.DOWN, village)
	check(not preview.ok and not e.last_result.ok and preview.reason != ""
		and preview.reason == e.last_result.reason and e.state.to_dict(0) == before,
		"%s ditolak tanpa biaya" % label)


func _test_rejections() -> void:
	var e = _setup()
	var s = e.state
	var stall = s.building_by_id(1)
	for action in [BUY, SELL]:
		_reject(e, action, -1, "tanpa ID " + action)
		_reject(e, action, 99, "ID hilang " + action)
		_reject(e, action, 4, "sumur " + action)
		_reject(e, action, 1, "desa keliru " + action, "B")
		_reject(e, action, 1, "warga terkunci " + action, "A", 100)
		s.player().pos = stall.pos + Vector2(stall.radius + 7.01, 0)
		var far: Dictionary = SimPreview.all(e, -1, 1, Vector2.DOWN)[action]
		check(not far.ok and far.reason == "Dekati lapak dulu"
			and far.market_wood == 1 and far.cost.contains("kayu") and far.cost.contains("pangan"),
			"harga lapak jauh masih terbaca untuk " + action)
		_reject(e, action, 1, "jarak 7,01 " + action)
		s.player().pos = Geo.VILLAGE_A
		stall.condition = 0.0
		_reject(e, action, 1, "lapak roboh meski tetangga utuh " + action)
		stall.condition = 100.0
	s.player().food = 1
	s.player().wood = 0
	_reject(e, SELL, 1, "kurang pangan")
	_reject(e, BUY, 1, "kurang kayu")


func _test_thresholds() -> void:
	var e = _setup()
	var s = e.state
	s.field_by_village.A = 36.99
	_reject(e, BUY, 1, "stok tak cukup menyisakan 35")
	s.field_by_village.A = 37.0
	s.wood_by_village.A = 79.01
	_reject(e, BUY, 1, "gudang tak muat satu kayu")
	s.wood_by_village.A = 79.0
	e.do_action(BUY, -1, 1)
	check(e.last_result.ok and s.field_by_village.A == 35.0
		and s.wood_by_village.A == 80.0 and not SimMarket.pays_double(s, "A"),
		"beli tepat batas stok dan gudang, harga jual tetap biasa")
	s.wood_by_village.A = 4.99
	_reject(e, SELL, 1, "kayu kurang untuk harga biasa")
	s.wood_by_village.A = 5.0
	s.field_by_village.A = 118.01
	_reject(e, SELL, 1, "lumbung tidak muat dua pangan")
	s.field_by_village.A = 118.0
	e.do_action(SELL, -1, 1)
	check(e.last_result.ok and s.field_by_village.A == 120.0 and s.wood_by_village.A == 4.0,
		"jual tepat batas lumbung dan cadangan kayu")
	s.field_by_village.A = 34.99
	s.wood_by_village.A = 5.99
	_reject(e, SELL, 1, "kayu kurang untuk harga ganda")
	check(not SimMarket.pays_double(s, "A"), "panji padam jika kayu kurang")
	s.wood_by_village.A = 6.0
	var offer: Dictionary = SimPreview.all(e, -1, 2, Vector2.DOWN)[SELL]
	check(offer.ok and offer.market_wood == 2 and offer.cost == "−2 pangan · +2 kayu"
		and offer.market_help == 0 and SimMarket.pays_double(s, "A"),
		"lapak kedua menawarkan dua kayu saat stok 34,99")
	e.do_action(SELL, -1, 2)
	check(e.last_result.ok and e.last_result.wood_delta == 2 and s.player().wood == 3
		and is_equal_approx(s.field_by_village.A, 36.99) and s.wood_by_village.A == 4.0
		and not SimMarket.pays_double(s, "A"), "harga ganda berhenti sesudah stok pulih")


func _test_crisis() -> void:
	var e = _setup()
	var s = e.state
	s.player().food = 8
	e.economy._start_tension("B")
	e.do_action(SELL, -1, 1)
	check(e.last_result.ok and e.last_result.wood_delta == 1 and s.tension_help == 0
		and s.field_by_village.B == 40.0 and s.wood_by_village.B == 18.0,
		"krisis B tidak memengaruhi harga atau bantuan di A")
	s.player().pos = Geo.VILLAGE_B
	_reject(e, BUY, 3, "krisis lokal meski stok di atas 37")
	check(SimMarket.pays_double(s, "B"), "krisis lokal mempertahankan harga ganda")
	e.do_action("bantu", -1, 3)
	check(e.last_result.ok and s.tension_help == 1, "kerja ikut hitungan bantuan")
	e.do_action(SELL, -1, 3)
	check(e.last_result.ok and s.tension_help == 2 and s.tension_food
		and s.wood_by_village.B == 16.0 and e.last_result.text.contains("2/3"),
		"barter kedua meneruskan bantuan kerja")
	var path := "user://test-market.json"
	check(SaveManager.save(s, path) == OK, "simpan sesudah barter")
	var loaded = SimState.restore(SaveManager.load_dict(path), FOOTPRINTS)
	var restored = SimEngine.new(loaded)
	var offer: Dictionary = SimPreview.all(restored, -1, 3, Vector2.DOWN)[SELL]
	check(offer.ok and offer.market_help == 3 and offer.desc_short.contains("3/3")
		and loaded.field_by_village.B == s.field_by_village.B
		and loaded.wood_by_village.B == s.wood_by_village.B
		and loaded.player().food == s.player().food and loaded.player().wood == s.player().wood,
		"muat ulang stok, tas, harga dan kemajuan bantuan")
	restored.do_action(SELL, -1, 3)
	check(restored.last_result.ok and not loaded.tension_food and loaded.tension_resolution == "bantu"
		and loaded.field_by_village.B == s.field_by_village.B + 2 + 18
		and loaded.wood_by_village.B == 14.0 and not SimMarket.pays_double(loaded, "B"),
		"bantuan ketiga memberi bonus 18 sekali dan harga kembali normal")
	restored.do_action(SELL, -1, 3)
	check(restored.last_result.ok and restored.last_result.wood_delta == 1
		and loaded.field_by_village.B == s.field_by_village.B + 22
		and loaded.reputation["keluarga-kepala-desa:1"][1] == 6.0,
		"jual sesudah krisis tidak mengulang bonus atau reputasi")


func _test_festival() -> void:
	for v in ["A", "B"]:
		var e = _setup()
		var s = e.state
		var stall = s.world.find_kind("pasar", v)
		s.player().pos = stall.pos
		var threshold := 86.0 if v == "A" else 72.0
		s.field_by_village[v] = threshold
		check(not e.resolver.resolve(BUY, -1, stall.building_id).danger,
			"di luar pesta desa %s, beli cukup ketuk" % v)
		s.day = 15
		e.festival._new_day()
		for offset in [-0.01, 0.0, 1.99, 2.0]:
			s.field_by_village[v] = threshold + offset
			var prev := SimPreview.all(e, -1, stall.building_id, Vector2.DOWN)
			var risk: bool = offset >= 0.0 and offset < 2.0
			check(prev[BUY].ok and prev[BUY].danger == risk and not prev[SELL].danger
				and prev[BUY].desc_short.contains("Pesta bisa batal") == risk
				and prev[BUY].desc_short.contains("10 mnt"),
				"risiko beli untuk pesta %s, stok %s" % [v, s.field_by_village[v]])
	for action in [BUY, SELL]:
		var e = _setup()
		var s = e.state
		s.day = 15
		s.minute_of_day = 1070.0
		s.field_by_village.A = 86.0 if action == BUY else 84.0
		e.festival._new_day()
		e.do_action(action, -1, 1)
		var rec = e.festival.record_for("A")
		check(e.last_result.ok and s.minute_of_day == 1080.0 and rec.choice == ""
			and rec.status == ("batal" if action == BUY else "berhasil")
			and s.field_by_village.A == (84.0 if action == BUY else 36.0),
			"%s menggeser hasil pesta pukul 18.00 tanpa mengisi pilihan pesta" % action)
