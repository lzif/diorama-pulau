extends SceneTree
## Rencana bersambung diuji tanpa HUD atau animasi kerja.

const State = preload("res://scripts/sim/sim_state.gd")
const EngineSim = preload("res://scripts/sim/sim_engine.gd")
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
	var engine := EngineSim.new(sim)
	var sb = engine.sandbox
	var me = sim.player()
	me.wood = 12
	me.fatigue = 0
	me.pos = Vector2(0, 13.4)
	var a := Vector2(-2, 10.9)
	var b := Vector2(-0.25, 9.45)
	var c := Vector2(1.55, 10)
	var d := Vector2(2, 11.6)
	var count: int = sim.world.buildings.size()
	sb.reset_fence(true)
	sb.place_point(a)
	sb.place_point(b)
	sb.extend_fence()
	_check(sb.anchor.is_equal_approx(b) and sb.sections() == 2 and sb.run_count() == 1,
		"belokan mengunci ujung tanpa menagih ruas kosong")
	sb.place_point(a)
	_check("bertabrakan" in engine.resolver.resolve("bangun-pagar").reason,
		"tidak boleh melipat ke ruas rencana")
	sb.undo_fence()
	sb.place_point(c)
	sb.extend_fence()
	sb.place_point(Vector2(-1.6, 10.1))
	_check("ruas 1" in engine.resolver.resolve("bangun-pagar").reason,
		"persilangan dengan ruas pertama ditolak")
	sb.undo_fence()
	sb.undo_fence()
	_check(sb.anchor.is_equal_approx(b) and sb.run_count() == 1 and sb.sections() == 2,
		"urung ruas aktif lalu belokan terakhir")
	sb.place_point(c)
	sb.extend_fence()
	sb.place_point(d)
	sb.extend_fence()
	me.wood = 14
	sb.place_point(a + Vector2(0.1, 0))
	sb.extend_fence()
	_check(sb.run_count() == 4 and sb.run_points()[-1].is_equal_approx(a)
		and engine.resolver.resolve("bangun-pagar").ok, "tutup ke tiang awal, batas empat ruas")
	sb.undo_fence()
	me.wood = 12
	var plan = engine.resolver.resolve("bangun-pagar")
	_check(plan.ok and plan.cost_resources.kayu == 8 and plan.cost_minutes == 120
		and sim.world.buildings.size() == count and me.wood == 12,
		"biaya dibulatkan per ruas, pratinjau gratis")
	me.wood = 7
	engine.do_action("bangun-pagar")
	_check(not engine.last_result.ok and me.wood == 7, "stok kurang menolak semua")
	me.wood = 12
	me.fatigue = 76
	engine.do_action("bangun-pagar")
	_check(not engine.last_result.ok and me.fatigue == 76, "tenaga harus cukup sampai ruas terakhir")
	me.fatigue = 0
	var p = sim.persons[1]
	var old: Vector2 = p.pos
	p.pos = (a + b) * 0.5
	engine.do_action("bangun-pagar")
	_check(not engine.last_result.ok and "ruas 1" in engine.last_result.reason
		and sim.world.buildings.size() == count and me.wood == 12 and sim.tick_count == 0,
		"penghalang baru di ruas pertama membatalkan semuanya")
	p.pos = old
	engine.do_action("bangun-pagar")
	_check(engine.last_result.ok and me.wood == 4 and sim.tick_count == 120
		and sim.world.buildings.size() == count + 3, "tiga ruas dibayar sekaligus")
	var restored = State.restore(sim.to_dict(0), [])
	for i in 3:
		var rec = sim.world.buildings[count + i]
		var saved = restored.building_by_id(rec.building_id)
		_check(saved != null and saved.span().is_equal_approx(sb.stakes[i + 1] - sb.stakes[i])
			and engine.nav.is_solid_at(saved.pos), "save dan navigasi ruas %d" % (i + 1))
	print("FENCE RUN: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
