extends SceneTree
## Jalankan hanya dengan XDG_DATA_HOME sementara (lihat laporan).
const State = preload("res://scripts/sim/sim_state.gd")
const Simulation = preload("res://scripts/sim/sim_engine.gd")
const Save = preload("res://scripts/sim/save_manager.gd")
const Builder = preload("res://scripts/world_builder.gd")
const Building = preload("res://scripts/sim/building_record.gd")
const TICKS := 120
const RUNS := 9

# Probe terpisah supaya timer tambahan tidak masuk sampel utama.
class ProbeWorld extends "res://scripts/sim/world_data.gd":
	var calls := 0
	var micros := 0
	func nearest(pos: Vector2, kinds: Array, max_dist: float) -> RefCounted:
		var start := Time.get_ticks_usec()
		var result = super.nearest(pos, kinds, max_dist)
		micros += Time.get_ticks_usec() - start
		calls += 1
		return result

class ProbeEngine extends "res://scripts/sim/sim_engine.gd":
	var movement := 0
	var schedule := 0
	func _move_person(p) -> void:
		var start := Time.get_ticks_usec()
		super._move_person(p)
		movement += Time.get_ticks_usec() - start

	func _schedule_target(p) -> Vector2:
		var start := Time.get_ticks_usec()
		var dest = super._schedule_target(p)
		schedule += Time.get_ticks_usec() - start
		return dest


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not OS.get_data_dir().ends_with("/lane-e-temp"):
		printerr("Perlu XDG_DATA_HOME sementara berakhiran /lane-e-temp dan dua argumen.")
		quit(1)
		return
	if args[0] == "sim":
		_fixtures()
		for size in ["fresh", "ramai"]:
			for period in ["pagi", "malam"]:
				var data = Save.load_dict("user://%s-%s.json" % [size, period])
				assert(not data.is_empty())
				_ticks(data, size + "-" + period)
	else:
		await _render(args[0], args[1])
	quit()


func _fixtures() -> void:
	assert(not FileAccess.file_exists(Save.SAVE_PATH))
	var builder = Builder.new()
	root.add_child(builder)
	var state = State.create(builder.build().occupied)
	builder.free()
	var engine = Simulation.new(state)
	var me = state.player()
	var greeter = engine.nearest_person(me.pos, 30.0)
	state.greeter_person_id = greeter.person_id
	greeter.pos = me.pos + Vector2(1.9, 0.7)
	greeter.target = greeter.pos
	for size in ["fresh", "ramai"]:
		if size == "ramai":
			_populate(state, engine)
		for period in ["pagi", "malam"]:
			state.minute_of_day = 480 if period == "pagi" else 1260
			var file := FileAccess.open("user://%s-%s.json" % [size, period], FileAccess.WRITE)
			file.store_string(JSON.stringify(state.to_dict(0)))
			file.close()
		print("FIXTURE ", size, " npc=", state.persons.size()-1, " records=", state.world.buildings.size())


func _populate(state, engine) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for village in ["A", "B"]:
		var center = engine.Geo.VILLAGE_A if village == "A" else engine.Geo.VILLAGE_B
		var houses := []
		for attempt in 5000:
			var spot = center + Vector2(rng.randf_range(-18,18), rng.randf_range(-18,18))
			if spot.distance_to(state.player().pos) < 5 or engine.sandbox.build_blocker("rumah", spot) != "":
				continue
			var home = Building.new()
			home.building_id = state.next_building_id
			state.next_building_id += 1
			home.kind = "rumah-pemain"
			home.village = village
			home.radius = 2.2
			home.pos = spot
			state.world.buildings.append(home)
			houses.append(home)
			if houses.size() == 12:
				break
		assert(houses.size() == 12)
		var names := []
		for i in 24:
			names.append("Warga %s%d" % [village, i])
		state._add_villagers(names, village, center, houses, false, state.next_person_id)
		state.next_person_id += names.size()


func _ticks(data: Dictionary, label: String) -> void:
	for run in range(-1, RUNS + 1):
		var probe := run == RUNS
		var state = State.from_dict(data.duplicate(true), ProbeWorld.new() if probe else null)
		var engine = ProbeEngine.new(state) if probe else Simulation.new(state)
		var samples := []
		var total := 0
		for i in TICKS:
			var start := Time.get_ticks_usec()
			engine.tick()
			var cost := Time.get_ticks_usec() - start
			total += cost
			samples.append(cost)
		if probe:
			print("PROBE ", label, " total/move/schedule/nearest/calls ",
				[total, engine.movement, engine.schedule, state.world.micros, state.world.calls])
		elif run >= 0:
			samples.sort()
			print("TICK %s %d %.3f %d %s" % [label, run, float(total)/TICKS,
				samples[ceili(0.95*TICKS)-1], JSON.stringify(state.to_dict(0)).sha256_text()])


func _render(size: String, out: String) -> void:
	for period in ["pagi", "malam"]:
		var src := "user://%s-%s.json" % [size, period]
		var err := DirAccess.copy_absolute(src, Save.SAVE_PATH)
		assert(err == OK)
		seed(123)
		var game = load("res://main.tscn").instantiate()
		root.add_child(game)
		assert(game._load_status == "ok")
		# Gaya diam untuk waktu dinding yang dipakai animasi wajah dan tangan.
		game._player.set_physics_process(false)
		for npc in game._npc_nodes.values():
			npc.set_process(false)
		game._player.position.y -= 0.4
		for view in ["dewa", "karakter"]:
			var label = "%s-%s-%s" % [size, period, view]
			game._camera_rig.set_preset(view)
			game._camera_rig._process(1.0)
			var samples := []
			for i in 12:
				await RenderingServer.frame_post_draw
				if i >= 4:
					samples.append([int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
						get_node_count(), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
			print("RENDER ", label, " ", samples)
			var img = root.get_texture().get_image()
			err = img.save_png(out.path_join(label + ".png"))
			assert(err == OK)
		game.queue_free()
		await process_frame
