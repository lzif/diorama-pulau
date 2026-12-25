extends SceneTree
## Uji pagar di antara sel grid, pembongkaran dan jalur warga yang sudah berjalan.

const Building = preload("res://scripts/sim/building_record.gd")
const World = preload("res://scripts/sim/world_data.gd")
const Nav = preload("res://scripts/sim/nav_grid.gd")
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


func _fence(world, pos: Vector2, vertical: bool) -> void:
	var b := Building.new()
	b.kind = "pagar"
	b.pos = pos
	b.radius = 0.9
	b.fence_vertical = vertical
	world.buildings.append(b)


func _init() -> void:
	var nav := Nav.new()
	var world := World.new()
	_fence(world, Vector2(0.8, 0), false)
	nav.build(world)
	_check(nav.is_solid_at(Vector2(2, 0)), "ujung sepanjang X tertutup")
	world.buildings.front().fence_vertical = true
	nav.build(world)
	_check(not nav.is_solid_at(Vector2(2, 0)), "sisi pendek bebas setelah putar")
	for vertical in [false, true]:
		world = World.new()
		var along := Vector2.DOWN if vertical else Vector2.RIGHT
		var across := Vector2.RIGHT if vertical else Vector2.DOWN
		for i in 3:
			_fence(world, Vector2.ONE + along * 1.91 * i, vertical)
		nav.build(world)
		var start := along * 2 - across * 4
		var end := along * 2 + across * 6
		var path := nav.find_path(start, end)
		_check(path.back() == end and path.any(func(p): return p.dot(along) < 0 or p.dot(along) > 6),
			"memutar di ujung pagar antar sel, tegak %s" % vertical)
		for b in world.buildings:
			b.condition = 0
		nav.build(world)
		path = nav.find_path(start, end)
		_check(path.all(func(p): return p.dot(along) == 2), "rute lurus terbuka lagi")
	world = World.new()
	for side in [-2, 2]:
		for i in [-2, 0, 2]:
			_fence(world, Vector2(i, side), false)
			_fence(world, Vector2(side, i), true)
	nav.build(world)
	_check(nav.find_path(Vector2.ZERO, Vector2(6, 0)) == [Vector2.ZERO],
		"tujuan mustahil tidak membuat warga menembus pagar")
	var sim = State.create([])
	var engine := EngineSim.new(sim)
	var me = sim.player()
	me.wood = 4
	me.pos = Vector2(0, 3)
	var near = sim.persons[1]
	near.pos = Vector2(-2, -2)
	near.path.append(Vector2(2, 2))
	var far = sim.persons[2]
	far.pos = Vector2(-2, 6)
	far.path.append(Vector2(2, 6))
	engine.sandbox._build_structure("bangun-pagar", me, Vector2.UP, Vector2.ZERO)
	_check(near.path.is_empty() and not far.path.is_empty(), "hanya rute yang terpotong dihitung ulang")
	_test_gaps(engine, near)
	_test_diagonals()
	print("FENCE NAV: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)


func _test_gaps(engine, p) -> void:
	var world := World.new()
	for x in [-4.12, -2.21, -0.30, 2.80, 4.71, 6.62]:
		_fence(world, Vector2(x, 0), false)
	var nav = engine.nav
	nav.build(world)
	# Ujung di x=0,65 dan 1,85. Tidak ada sel 0,5 di tengah x=1,25.
	var start := Vector2(1.25, -3)
	var goal := Vector2(1.25, 3)
	_check(nav.find_path(start, goal) == [goal], "lolos lurus lewat celah 1,20 di antara kolom grid")
	p.pos = Vector2(0.6, -3)
	p.target = Vector2(0.6, 3)
	p.path = nav.find_path(p.pos, p.target)
	engine.state.tick_count = 90002 - p.person_id
	var inside := false
	for i in 20:
		if p.path.is_empty():
			break
		var prev: Vector2 = p.pos
		engine._move_person(p)
		if prev.y < 0 and p.pos.y >= 0:
			inside = absf(p.pos.x - 1.25) < 0.02
	_check(inside and p.pos == p.target, "warga membelok masuk celah lalu sampai ke tujuan")
	world.buildings[3].pos.x -= 0.25
	nav.build(world)
	var route: Array = nav.find_path(start, goal)
	_check(route.back() == goal and route.any(func(q): return absf(q.x - 1.25) > 5),
		"celah di bawah lebar aman tetap memaksa memutar")


func _test_diagonals() -> void:
	var world := World.new()
	var nav := Nav.new()
	var pos := Vector2(0.13, 0.12)
	_fence(world, pos, false)
	var b = world.buildings[0]
	var bad := 0
	for angle in 180:
		var delta := Vector2.RIGHT.rotated(deg_to_rad(angle)) * 4.7
		b.fence_span = delta
		nav.build(world)
		for j in 10:
			var offset := delta.orthogonal() + delta * (j - 5) * 0.12
			var prev := pos - offset
			var dest := pos + offset
			var path := nav.find_path(prev, dest)
			if path.back() != dest:
				bad += 1
			for point in path:
				var pair := Geometry2D.get_closest_points_between_segments(prev, point,
					pos - delta * 0.5, pos + delta * 0.5)
				if pair[0].distance_to(pair[1]) < 0.5749:
					bad += 1
				prev = point
	_check(bad == 0, "1.800 rute mencapai tujuan tanpa menyentuh tiang atau rel, gagal %d" % bad)
	b.pos = Vector2(-1, 1)
	b.fence_span = Vector2(2, -2)
	_fence(world, Vector2(1, 1), false)
	world.buildings[1].fence_span = Vector2(2, 2)
	nav.build(world)
	var prev := Vector2(0, 1.4)
	var dest := Vector2(0, -3)
	var path := nav.find_path(prev, dest)
	var clear := true
	for point in path:
		clear = clear and not nav.crosses_fence(prev, point)
		prev = point
	_check(clear and path.back() == dest and path.any(func(q): return absf(q.x) > 2),
		"keluar dari sudut dua pagar diagonal lewat ujung luar")
