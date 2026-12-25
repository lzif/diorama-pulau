extends RefCounted
## Grid untuk rute jauh, uji garis kontinu untuk celah di antara sel.

const Access = preload("res://scripts/sim/building_access.gd")
const Building = preload("res://scripts/sim/building_record.gd")
const CLEARANCE := 0.4
const MARGIN := Building.WIDTH * 0.5 + CLEARANCE
const BLOCK := 8.0
const CELL := 0.5
const EXTENT := 56.0
const LAST := int(EXTENT * 2 / CELL)
# Setengah langkah ke pusat sel terdekat di tikungan. Jaga agar
# sisi sel tidak memotong lingkaran di ujung meski kedua simpul bebas.
const GRID_MARGIN := sqrt(MARGIN * MARGIN + CELL * CELL * 0.25)

var _astar := AStarGrid2D.new()
var _fences: Array[RefCounted] = []
var _fence_bounds := Rect2()
var _gaps: Array[PackedVector2Array] = []
var sites := {}
var _blocks := {}
var detours := {}
var retry_at := {}
var _obstacles: Array[RefCounted] = []
var _world: RefCounted
var _heights := PackedFloat32Array()
var _water: Array[Rect2i] = []
var _unreachable := {}


func build(world) -> void:
	_world = world
	world.index_paths()
	_fences.clear()
	_gaps.clear()
	_obstacles.clear()
	sites.clear()
	_blocks.clear()
	detours.clear()
	retry_at.clear()
	_unreachable.clear()
	_astar.region = Rect2i(0, 0, LAST + 1, LAST + 1)
	_astar.cell_size = Vector2(CELL, CELL)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	_astar.fill_solid_region(_astar.region, false)
	# Bangun/bongkar tidak mengubah pantai. Simpan rentang air per baris.
	if _heights != world.heights:
		_heights = world.heights.duplicate()
		_water.clear()
		for y in LAST + 1:
			var first := -1
			for x in LAST + 2:
				var p := _to_world(Vector2i(x, y))
				if x <= LAST and world.height_at(p.x, p.y) < 0.35:
					if first < 0:
						first = x
				elif first >= 0:
					_water.append(Rect2i(first, y, x - first, 1))
					first = -1
	for strip in _water:
		_astar.fill_solid_region(strip, true)
	# Bobot minimum satu menjaga heuristik oktile tetap sah. Buka
	# air tepat di tengah dek sebelum menandai rintangan lain.
	_astar.fill_weight_scale_region(_astar.region, 1.0 if world.roads.is_empty() else world.ROAD_SPEED)
	for p in world.roads:
		var c := _to_cell(p)
		for x in range(c.x - 2, c.x + 3):
			for y in range(c.y - 2, c.y + 3):
				var cell := Vector2i(x, y)
				if _astar.region.has_point(cell) and world.walk_speed(_to_world(cell)) > 1:
					_astar.set_point_weight_scale(cell, 1.0)
	for bridge in world.bridges:
		var half := Building.half_size(bridge.kind, bridge.turns) - Vector2.ONE * CLEARANCE
		var lo := _to_cell(bridge.pos - half)
		var hi := _to_cell(bridge.pos + half)
		_astar.fill_solid_region(Rect2i(lo, hi - lo + Vector2i.ONE), false)
	for b in world.buildings:
		if b.condition <= 0.0 or b.kind in Building.SURFACES or b.kind in ["ladang", "lampu"]:
			continue
		var half: Vector2 = Vector2.ONE * (b.radius + CLEARANCE)
		var padding := 0.0
		var site: Access
		if Building.SIZES.has(b.kind) or b.kind in ["rumah", "bengkel", "kuil", "pasar", "sumur"]:
			site = Access.new(b)
			sites[b] = site
			# Dua simpul bebas bisa mengapit sudut kotak miring. Sisakan
			# proyeksi terburuk setengah langkah sepanjang sisi grid.
			if minf(absf(site.front.x), absf(site.front.y)) > 0.001:
				padding = CELL * 0.5 / sqrt(2.0)
			half = Vector2.ONE * (site.half.length() + 1.2)
			for row in range(floori((b.pos.y - half.y) / BLOCK), floori((b.pos.y + half.y) / BLOCK) + 1):
				for col in range(floori((b.pos.x - half.x) / BLOCK), floori((b.pos.x + half.x) / BLOCK) + 1):
					var key := Vector2i(col, row)
					if not _blocks.has(key):
						_blocks[key] = []
					_blocks[key].append(site)
		if b.kind == "pagar":
			padding = GRID_MARGIN - MARGIN
			_add_gaps(b)
			half = b.span().abs() * 0.5 + Vector2.ONE * GRID_MARGIN
			var area := Rect2(b.pos - half, half * 2.0)
			_fence_bounds = area if _fences.is_empty() else _fence_bounds.merge(area)
			_fences.append(b)
		elif not site:
			_obstacles.append(b)
		var lo := _to_cell(b.pos - half)
		var hi := _to_cell(b.pos + half)
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var cell := Vector2i(x, y)
				if site:
					if site.contains(_to_world(cell), CLEARANCE + padding):
						_astar.set_point_solid(cell, true)
				elif b.edge_distance(_to_world(cell)) < CLEARANCE + padding:
					_astar.set_point_solid(cell, true)


# Celah yang muat satu orang belum tentu punya pusat sel di dalamnya.
# Simpan pintu masuk dan keluar di tengah dua tiang terdekat.
func _add_gaps(b) -> void:
	var half: Vector2 = b.span() * 0.5
	for other in _fences:
		if b.pos.distance_squared_to(other.pos) > 64.0:
			continue
		var old: Vector2 = other.span() * 0.5
		var pair := Geometry2D.get_closest_points_between_segments(
			b.pos - half, b.pos + half, other.pos - old, other.pos + old)
		var width := pair[0].distance_to(pair[1])
		if width < 2.0 * MARGIN or width > 2.0 * GRID_MARGIN + CELL * 1.42:
			continue
		var center := (pair[0] + pair[1]) * 0.5
		var step := pair[0].direction_to(pair[1]).orthogonal() * GRID_MARGIN
		_gaps.append(PackedVector2Array([center - step, center + step]))


func _through_gap(start: Vector2, end: Vector2) -> Array[Vector2]:
	var best: Array[Vector2] = []
	var limit := start.distance_to(end) + CELL * 4.0
	for pair in _gaps:
		var a := pair[0]
		var b := pair[1]
		if start.distance_squared_to(b) < start.distance_squared_to(a):
			a = pair[1]
			b = pair[0]
		var length := start.distance_to(a) + a.distance_to(b) + b.distance_to(end)
		if length < limit and _clear_line(start, a) and _clear_line(a, b) and _clear_line(b, end):
			limit = length
			best = [a, b, end]
	return best


func blocked_step(start: Vector2, end: Vector2) -> bool:
	if start == end:
		return false
	if crosses_fence(start, end):
		return true
	var lo := (start.min(end) / BLOCK).floor()
	var hi := (start.max(end) / BLOCK).floor()
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			var key := Vector2i(x, y)
			if _blocks.has(key):
				for site in _blocks[key]:
					if site.blocks(start, end, CLEARANCE):
						return true
	return false


func recheck_paths(persons: Array) -> void:
	for person in persons:
		var start: Vector2 = person.pos
		for point in person.path:
			if blocked_step(start, point):
				person.path.clear()
				break
			start = point


func _near_fences(start: Vector2, end: Vector2) -> bool:
	return not _fences.is_empty() and _fence_bounds.intersects(
		Rect2(start.min(end), (end - start).abs()).grow(CELL), true)


## Jarak antara seluruh langkah dan rel, termasuk kedua tiang ujung.
## Izinkan warga dari save lama keluar menjauhi rel di sisi yang sama.
func crosses_fence(start: Vector2, end: Vector2) -> bool:
	if start == end or not _near_fences(start, end):
		return false
	var bounds := Rect2(start.min(end), (start - end).abs()).grow(MARGIN)
	for b in _fences:
		var half: Vector2 = b.span() * 0.5
		var a: Vector2 = b.pos - half
		var z: Vector2 = b.pos + half
		if not bounds.intersects(Rect2(a.min(z), half.abs() * 2.0), true):
			continue
		var pair := Geometry2D.get_closest_points_between_segments(start, end, a, z)
		if pair[0].distance_squared_to(pair[1]) >= MARGIN * MARGIN:
			continue
		var offset := start - Geometry2D.get_closest_point_to_segment(start, a, z)
		if offset.length_squared() < MARGIN * MARGIN and offset.dot(end - start) >= 0.0 \
				and b.edge_distance(end) > offset.length() - Building.WIDTH * 0.5:
			continue
		return true
	return false


func _to_cell(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2.ONE * EXTENT) / CELL).round()).clampi(0, LAST)


func _to_world(c: Vector2i) -> Vector2:
	return Vector2(c) * CELL - Vector2.ONE * EXTENT


func _clear_line(start: Vector2, end: Vector2) -> bool:
	if blocked_step(start, end):
		return false
	for b in _obstacles:
		var closest := Geometry2D.get_closest_point_to_segment(b.pos, start, end)
		if b.edge_distance(closest) < CLEARANCE:
			return false
	var steps := maxi(1, ceili(start.distance_to(end) / CELL))
	for i in steps + 1:
		var p := start.lerp(end, float(i) / steps)
		if _world.walk_height(p) < 0.35:
			return false
	return true


func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	# Jangan membulatkan lintasan bebas ke sel sebelah celah.
	if _near_fences(from, to):
		if _clear_line(from, to):
			return [to]
		var route := _through_gap(from, to)
		if not route.is_empty():
			return route
	var a := _nearest_free(_to_cell(from), from)
	var b := _nearest_free(_to_cell(to), to)
	var key := Vector4i(a.x, a.y, b.x, b.y)
	if _unreachable.has(key):
		return [from]
	var cells := _astar.get_id_path(a, b)
	if cells.is_empty():
		_unreachable[key] = true
		return [from]
	# Hanya simpan belokan. Sel rapat tidak boleh memperlambat langkah
	# atau memperbesar simpanan setiap kali warga bepergian.
	var out: Array[Vector2] = []
	var prev := from
	for i in cells.size():
		if i > 0 and i + 1 < cells.size() and cells[i] - cells[i - 1] == cells[i + 1] - cells[i]:
			continue
		var point := _to_world(cells[i])
		if blocked_step(prev, point):
			return [from]
		out.append(point)
		prev = point
	if not is_solid_at(to) and not blocked_step(prev, to) and prev != to:
		out.append(to)
	return out


func is_solid_at(p: Vector2) -> bool:
	return _astar.is_point_solid(_to_cell(p))


func _nearest_free(cell: Vector2i, origin: Vector2) -> Vector2i:
	if not _astar.is_point_solid(cell) and not blocked_step(origin, _to_world(cell)):
		return cell
	for r in range(1, int(10 / CELL) + 1):
		var best := cell
		var dist := INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if abs(dx) != r and abs(dy) != r:
					continue
				var c := cell + Vector2i(dx, dy)
				if not _astar.region.has_point(c) or _astar.is_point_solid(c):
					continue
				var point := _to_world(c)
				if point.distance_squared_to(origin) < dist and not blocked_step(origin, point):
					best = c
					dist = point.distance_squared_to(origin)
		if best != cell:
			return best
	return cell
