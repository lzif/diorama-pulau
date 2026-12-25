extends SceneTree
## Rute dari belakang ke ambang, pengalihan, lalu pemulihan setelah bongkar.
const State = preload("res://scripts/sim/sim_state.gd")
const Simulation = preload("res://scripts/sim/sim_engine.gd")
const Building = preload("res://scripts/sim/building_record.gd")
const Ui = preload("res://tests/ui_tools.gd")
var passes := 0
var failures := 0


func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
	print("PASS: " if ok else "FAIL: ", label)


func _initialize() -> void:
	_run.call_deferred()


func _walk(engine, person, count: int) -> bool:
	for i in count:
		var start: Vector2 = person.pos
		engine.state.tick_count += 1
		engine._move_person(person)
		if engine.nav.blocked_step(start, person.pos):
			return false
	return true


func _run() -> void:
	var sim = State.create([])
	var engine := Simulation.new(sim)
	var nav = engine.nav
	var p = sim.persons[1]
	sim.minute_of_day = 1320
	var home = engine.sandbox._add_structure("rumah", "rumah-pemain", sim.player(), Vector2.ZERO, Vector2.ZERO)
	p.home_building_id = home.building_id
	p.village = home.village
	for turns in 4:
		home.turns = turns
		nav.build(sim.world)
		var site = nav.sites[home]
		var expected := Vector2(-0.7, 2.38).rotated(-turns * PI / 2)
		var dest: Vector2 = engine._schedule_target(p)
		_check(expected.is_equal_approx(site.door) and dest.distance_to(expected) < 0.4,
			"ambang segaris pintu %d°" % (turns * 90))
		p.pos = -site.front * 5
		p.path.clear()
		p.target = p.pos
		_check(_walk(engine, p, 30) and p.pos.is_equal_approx(dest) and p.path.is_empty(),
			"mengitari rumah dari belakang hingga ambang %d°" % (turns * 90))
	home.turns = 0
	nav.build(sim.world)
	var door: Vector2 = nav.sites[home].door
	var dest: Vector2 = engine._schedule_target(p)
	p.pos = door + Vector2.DOWN * 5
	p.path = nav.find_path(p.pos, dest)
	var wall = engine.sandbox._add_structure("tembok", "tembok", sim.player(), door, Vector2.ZERO)
	nav.build(sim.world)
	nav.recheck_paths(sim.persons)
	_check(p.path.is_empty() and nav.is_solid_at(door), "tembok baru membatalkan jalur lama")
	var before: Vector2 = p.pos
	_check(_walk(engine, p, 16) and nav.detours.has(p.person_id)
		and p.pos.distance_to(before) > 2 and p.pos.distance_to(door) > 1.0
		and p.path.is_empty(), "akses tertutup, pindah ke pelataran yang terjangkau")
	var retry = nav.retry_at.get(p.person_id)
	_check(_walk(engine, p, 15) and retry == nav.retry_at.get(p.person_id),
		"tidak mencari ulang tiap tick")
	var waiting: Vector2 = p.pos
	sim.tick_count = retry
	_check(_walk(engine, p, 1) and p.pos == waiting and p.path.is_empty()
		and nav.retry_at[p.person_id] > retry, "coba lagi tanpa bolak-balik ke pusat sel")
	wall.condition = 0
	nav.build(sim.world)
	_check(_walk(engine, p, 10) and p.pos.is_equal_approx(dest)
		and not nav.detours.has(p.person_id), "bongkar membuka pintu tanpa menunggu jadwal baru")
	for turn in 4:
		var fence := Building.new()
		fence.kind = "pagar"
		fence.pos = door + Vector2.DOWN.rotated(turn * PI / 2) * 1.25
		fence.fence_span = Vector2.RIGHT.rotated(turn * PI / 2) * 2.7
		sim.world.buildings.append(fence)
	nav.build(sim.world)
	p.pos = door + Vector2.DOWN * 5
	before = p.pos
	_check(_walk(engine, p, 24) and nav.detours.has(p.person_id) and p.pos != before
		and p.pos.distance_to(door) > 1.8, "ambang kosong terkepung empat rel, tetap ada pengalihan")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	var real = game._engine
	for hour in [22, 9]:
		var failed := []
		real.state.minute_of_day = hour * 60
		for person in real.state.persons:
			if person == real.state.player():
				continue
			person.path.clear()
			var goal: Vector2 = real._schedule_target(person)
			if real._destination_site == null:
				continue
			if not _walk(real, person, 110) or not person.pos.is_equal_approx(goal):
				failed.append([person.person_id, real._destination_site.kind, person.pos, goal])
		_check(failed.is_empty(), "seluruh akses dua desa jam %d · %s" % [hour, failed])
	await Ui.release_scene(game)
	print("AKSES: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
