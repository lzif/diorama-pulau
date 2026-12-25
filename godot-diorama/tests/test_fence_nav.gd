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
	print("FENCE NAV: %d PASS %d FAIL" % [passes, failures])
	quit(1 if failures else 0)
