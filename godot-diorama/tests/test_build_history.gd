extends SceneTree

const State = preload("res://scripts/sim/sim_state.gd")
const EngineSim = preload("res://scripts/sim/sim_engine.gd")
const History = preload("res://scripts/sim/build_history.gd")
var passes := 0
var failures := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func _init() -> void:
	var sim = State.create([])
	var engine = EngineSim.new(sim)
	var history := History.new()
	var sb = engine.sandbox
	var me = sim.player()
	me.wood = 24
	me.fatigue = 0.123
	me.pos = Vector2(-4, 14.4)
	sb.turns = 1
	var site := Vector2(-4, 10)
	sb.place_point(site)
	var initial := history.capture(engine)
	engine.do_action("bangun-rumah")
	_check(engine.last_result.ok and me.wood == 12, "rumah dipasang")
	history.record_build(engine, initial, {"action": "bangun-rumah"})
	var built := history.capture(engine)
	var saved = State.restore(sim.to_dict(0), [])
	_check(saved.world.buildings.back().turns == 1 and saved.player().wood == 12,
		"save hanya memuat hasil")
	_check(history.step(engine, -1) and history.capture(engine) == initial and me.wood == 24
		and me.fatigue == 0.123 and sim.tick_count == 0 and not engine.nav.is_solid_at(site),
		"urung persis termasuk waktu, ingatan, biaya dan navigasi")
	_check(not history.step(engine, -1), "batas awal")
	_check(history.step(engine, 1) and history.capture(engine) == built and engine.nav.is_solid_at(site)
		and sim.player() == me and sim.world.buildings.back().turns == 1,
		"ulangi satu kali tanpa menagih ulang atau mengganti referensi")
	_check(not history.step(engine, 1), "batas akhir")
	history.step(engine, -1)
	sim.persons[1].pos = site
	_check(not history.step(engine, 1) and history.states.is_empty() and me.wood == 24
		and sim.world.buildings.is_empty(), "perubahan lokasi warga mengunci ulangi")
	sim = State.restore({"schema_version": 1, "day": 4, "minute": 485}, [])
	_check(sim.day == 4 and sim.player() != null, "save lama tanpa riwayat")
	_check_run()
	print("RIWAYAT: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)


func _check_run() -> void:
	var sim = State.create([])
	var engine = EngineSim.new(sim)
	var history := History.new()
	var sb = engine.sandbox
	var me = sim.player()
	me.pos = Vector2(0, 13.4)
	me.wood = 12
	me.fatigue = 0
	sb.reset_fence(true)
	sb.place_point(Vector2(-2, 10.9))
	sb.place_point(Vector2(-0.25, 9.45))
	sb.extend_fence()
	sb.place_point(Vector2(1.55, 10))
	var plan: Dictionary = sb.fence_plan()
	plan.action = "bangun-pagar"
	var initial := history.capture(engine)
	engine.do_action(plan.action)
	history.record_build(engine, initial, plan)
	sb.copy_build(plan)
	sb.place_point(Vector2(-2, 12.3))
	var preview = engine.resolver.resolve(plan.action)
	_check(preview.ok and preview.cost_resources.kayu == 6 and preview.cost_minutes == 90
		and sb.run_count() == 2 and me.wood == 6, "salinan dua ruas gratis hingga dipasang")
	var first := history.capture(engine)
	engine.do_action(plan.action)
	history.record_build(engine, first, plan)
	_check(engine.last_result.ok and history.cursor == 2 and me.wood == 0
		and sim.world.buildings.size() == 4 and sim.tick_count == 180, "dua pemasangan terpisah")
	var second := history.capture(engine)
	engine.do_action(plan.action)
	_check(not engine.last_result.ok and history.capture(engine) == second, "stok kurang nol debit")
	_check(history.step(engine, -1) and history.step(engine, -1) and history.capture(engine) == initial
		and history.step(engine, 1) and history.capture(engine) == first,
		"urung dua kali lalu ulangi pertama")
	sb.place_point(Vector2(-2, 12.5))
	engine.do_action(plan.action)
	history.record_build(engine, first, plan)
	_check(engine.last_result.ok and not history.step(engine, 1) and history.cursor == 2,
		"pemasangan baru membuang cabang ulangi")
