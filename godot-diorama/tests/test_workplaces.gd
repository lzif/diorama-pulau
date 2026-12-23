extends SceneTree
## Pencarian jadwal kerja boleh dibagi hanya selama satu giliran gerak.
const State = preload("res://scripts/sim/sim_state.gd")
const Simulation = preload("res://scripts/sim/sim_engine.gd")
const Geo = preload("res://scripts/geo.gd")

class World extends "res://scripts/sim/world_data.gd":
	var calls := 0
	func nearest(pos: Vector2, kinds: Array, max_dist: float) -> RefCounted:
		calls += 1
		return super.nearest(pos, kinds, max_dist)


func _init() -> void:
	var world := World.new()
	var state = State.create([
		{"name": "sumurA", "pos": Geo.VILLAGE_A + Vector2.RIGHT * 6, "radius": 1.2},
		{"name": "sumurB", "pos": Geo.VILLAGE_B + Vector2.LEFT * 6, "radius": 1.2},
	], 123, world)
	var engine = Simulation.new(state)
	var passed := 0
	for condition in [100.0, 0.0, 100.0]:
		world.buildings[0].condition = condition
		# Paksa setiap warga meminta tujuan baru, termasuk pekerjaan
		# tanpa gedung. Dua desa masing-masing meminta lima jenis.
		for p in state.persons:
			p.target = Vector2(500, 500)
			p.path.clear()
		world.calls = 0
		engine.tick()
		if world.calls != 10:
			printerr("FAIL pencarian per tick: ", world.calls)
			quit(1)
			return
		passed += 1
		for p in state.persons:
			if p.person_id == state.player_person_id:
				continue
			# Di luar tick, hitung lagi tanpa berbagi hasil antarwarga.
			var previous := world.calls
			if p.target != engine._schedule_target(p) or world.calls != previous + 1:
				printerr("FAIL tujuan warga ", p.person_id)
				quit(1)
				return
			passed += 1
	print("WORKPLACES %d PASS 0 FAIL" % passed)
	quit()
