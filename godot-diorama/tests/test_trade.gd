extends SceneTree
## Perdagangan saat ganti hari dan kabar dari lapak yang masih berdiri.

const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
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
	for v in ["A", "B"]:
		var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
		for i in 2:
			out.append({"name": "pasar" + v + str(i), "radius": 1.8,
				"pos": center + Vector2(5, 5 if i == 0 else -5)})
	return out


func _init() -> void:
	for seller in ["A", "B"]:
		_test_trade(seller)
		_test_news(seller)
	_test_daily()
	print("RESULT: %d PASS, %d FAIL" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _test_trade(seller: String) -> void:
	var buyer := "B" if seller == "A" else "A"
	var state = SimState.create(occupied(), 11001)
	var engine = SimEngine.new(state)
	var trust = state.trust_by_village[buyer]
	# Batas tepat dan pecahan. Pembayaran terakhir boleh habis,
	# penerima harus punya ruang untuk semua kayu.
	state.field_by_village[seller] = 90.5
	state.field_by_village[buyer] = 14.0
	state.wood_by_village[seller] = 76.0
	state.wood_by_village[buyer] = 4.0
	engine._trade_between_villages()
	check(state.field_by_village[seller] == 82.5 and state.field_by_village[buyer] == 22.0
		and state.wood_by_village[seller] == 80.0 and state.wood_by_village[buyer] == 0.0,
		"desa %s menerima 4 kayu dan mengirim 8 pangan" % seller)
	check(state.events.size() == 1 and state.events[0].kind == "trade"
		and state.trust_by_village[buyer] == trust,
		"desa %s tidak iri setelah kiriman sampai" % buyer)
	check(state.chronicle.size() == 1 and state.chronicle[0].kind == "dagang"
		and state.chronicle[0].text.contains("8 pangan ke " + buyer),
		"kiriman melewati ambang genting masuk kronik")
	engine._tension_daily()
	check(not state.tension_food, "stok 22 tepat mencegah krisis")
	state.chronicle.clear()
	state.events.clear()
	state.wood_by_village[seller] = 20.25
	state.wood_by_village[buyer] = 5.25
	for pair in [[70.0, 20.0], [90.0, 35.0]]:
		state.field_by_village[seller] = pair[0]
		state.field_by_village[buyer] = pair[1]
		engine._trade_between_villages()
		check(state.events.is_empty() and state.wood_by_village[buyer] == 5.25
			and state.field_by_village[buyer] == pair[1], "tanpa pengiriman %s" % str(pair))
	state.field_by_village[seller] = 70.25
	state.field_by_village[buyer] = 34.75
	engine._trade_between_villages()
	check(state.wood_by_village[seller] == 24.25 and state.wood_by_village[buyer] == 1.25
		and state.field_by_village[seller] == 62.25 and state.field_by_village[buyer] == 42.75
		and state.chronicle.is_empty(), "kiriman biasa seimbang dan tak membanjiri kronik")
	state.events.clear()
	state.wood_by_village[seller] = 76.25
	state.wood_by_village[buyer] = 4.0
	state.field_by_village[seller] = 86.0
	state.field_by_village[buyer] = 20.0
	engine._trade_between_villages()
	check(state.events.is_empty() and state.trust_by_village[buyer] == trust
		and state.wood_by_village[seller] == 76.25 and state.wood_by_village[buyer] == 4.0
		and state.field_by_village[buyer] == 20.0 and state.field_by_village[seller] == 86.0
		and state.chronicle.size() == 1 and state.chronicle[0].text.contains("gudang"),
		"gudang sesak menggagalkan seluruh kiriman tanpa iri")
	state.wood_by_village[seller] = 20.0
	state.wood_by_village[buyer] = 3.75
	state.chronicle.clear()
	for pair in [[85.0, 24.0], [86.0, 25.0]]:
		state.field_by_village[seller] = pair[0]
		state.field_by_village[buyer] = pair[1]
		engine._trade_between_villages()
		check(state.events.is_empty() and state.chronicle.is_empty()
			and state.trust_by_village[buyer] == trust, "batas iri %s" % str(pair))
	state.field_by_village[buyer] = 21.75
	engine._trade_between_villages()
	check(state.events.size() == 1 and state.events[0].kind == "envy"
		and state.trust_by_village[buyer] == trust - 3.0
		and state.wood_by_village[seller] == 20.0 and state.wood_by_village[buyer] == 3.75
		and state.field_by_village[seller] == 86.0 and state.field_by_village[buyer] == 21.75,
		"desa %s tak mampu bayar, iri tanpa barang berpindah" % buyer)
	var loaded = SimState.restore(JSON.parse_string(JSON.stringify(state.to_dict(0))), occupied())
	var restored = SimEngine.new(loaded)
	loaded.trust_by_village[buyer] = 1.0
	for i in 2:
		loaded.day += 1
		restored._trade_between_villages()
	check(loaded.trust_by_village[buyer] == 0.0 and loaded.chronicle.size() == 1
		and loaded.chronicle[0].text.contains("kayu desa " + buyer),
		"sesudah muat ulang, iri dibatasi dan kabar sama sekali selama tiga hari")


func _test_news(seller: String) -> void:
	var buyer := "B" if seller == "A" else "A"
	var state = SimState.create(occupied(), 11002)
	var engine = SimEngine.new(state)
	var trader = state.person_by_id(106 if seller == "A" else 206)
	var dialogue = engine.dialogue
	check(dialogue.market_text(null) == "" and dialogue.market_text(state.persons[1]) == "",
		"warga selain pedagang tidak mengumumkan harga")
	trader.alive = false
	check(dialogue.market_text(trader) == "", "pedagang mati tidak memberi kabar")
	trader.alive = true
	check(dialogue.market_text(trader).contains("lapak %s, 1 kayu dapat 2 pangan" % seller),
		"penawaran biasa desa pedagang lebih dulu")
	state.field_by_village[buyer] = 34.75
	state.wood_by_village[buyer] = 6.0
	state.player().pos = trader.pos + Vector2(1, 0)
	state.world.find_kind("pasar", seller).condition = 0.0
	var text = engine.do_action("bicara", trader.person_id)
	check(text.contains("panji gandum") and text.contains("lapak %s, 1 kayu dapat 2 pangan" % seller)
		and text.contains("ke %s, laku 2 kayu" % buyer),
		"Bicara menunjukkan rute dua desa meski lapak pertama roboh")
	state.field_by_village[buyer] = 35.0
	check(not dialogue.market_text(trader).contains("laku 2 kayu"), "harga biasa tepat 35")
	state.tension_food = true
	state.tension_village = buyer
	check(dialogue.market_text(trader).contains("ke %s, laku 2 kayu" % buyer),
		"krisis mengubah kabar harga walau stok 35")
	state.wood_by_village[seller] = 79.25
	check(dialogue.market_text(trader).contains("ke lapak " + buyer)
		and not dialogue.market_text(trader).contains("lapak " + seller),
		"tanpa ruang kayu, kabar hanya menyebut tempat menjual")
	state.wood_by_village[buyer] = 5.75
	check(dialogue.market_text(trader).contains("laku 1 kayu")
		and not dialogue.market_text(trader).contains("lapak " + buyer),
		"cadangan kayu membatalkan kabar harga tinggi")
	state.wood_by_village[buyer] = 6.0
	state.wood_by_village[seller] = 20.0
	for b in state.world.buildings:
		if b.village == buyer:
			b.condition = 0.0
	check(not dialogue.market_text(trader).contains("laku 2 kayu"),
		"tidak mengarahkan ke lapak roboh")
	state.field_by_village[seller] = 36.75
	state.wood_by_village[seller] = 4.75
	check(dialogue.market_text(trader).contains("tak ada yang bisa ditukar"),
		"tanpa cukup kayu dan pangan tidak ada janji")
	for b in state.world.buildings:
		b.condition = 0.0
	check(dialogue.market_text(trader).contains("roboh"), "kedua pasar tutup")


func _test_daily() -> void:
	var state = SimState.create(occupied(), 11003)
	var engine = SimEngine.new(state)
	state.minute_of_day = 1439.0
	state.field_by_village = {"A": 90.0, "B": 13.0}
	state.wood_by_village = {"A": 20.0, "B": 2.0}
	engine.tick()
	check(state.day == 2 and state.wood_by_village == {"A": 26.0, "B": 0.0}
		and state.field_by_village["B"] >= 22.0 and not state.tension_food,
		"hasil kayu pagi dapat langsung mencegah krisis sebelum keputusan harian")
