extends RefCounted
## Navigasi grid A star di atas data dunia, footprint bangunan jadi solid.

const Sandbox = preload("res://scripts/sim/sim_sandbox.gd")
const CLEARANCE := 0.4
const CELL = 2.0
const EXTENT = 56.0

var _astar = AStarGrid2D.new()
var _fences: Array[AABB] = []
var _unreachable := {}


func build(world) -> void:
	_fences.clear()
	_unreachable.clear()
	_astar.region = Rect2i(0, 0, 57, 57)
	_astar.cell_size = Vector2(CELL, CELL)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	# update() mempertahankan sel lama bila ukuran grid tidak berubah.
	_astar.fill_solid_region(_astar.region, false)
	# Air dan pantai rendah bukan jalan warga. Heightfield data dunia
	# adalah sumber kebenarannya, sama dengan yang digambar view.
	for cy in 57:
		for cx in 57:
			var center = _to_world(Vector2i(cx, cy))
			if world.height_at(center.x, center.y) < 0.35:
				_astar.set_point_solid(Vector2i(cx, cy), true)
	for b in world.buildings:
		if b.condition <= 0.0:
			continue
		if b.kind == "ladang" or b.kind == "lampu":
			continue
		if b.kind == "pagar":
			_block_fence(b)
			continue
		var r = int(ceil(b.radius / CELL))
		var c = _to_cell(b.pos)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cell = c + Vector2i(dx, dy)
				if _astar.region.has_point(cell):
					var center = _to_world(cell)
					if center.distance_to(b.pos) < b.radius + CLEARANCE:
						_astar.set_point_solid(cell, true)


## Pagar bisa tepat di antara baris grid. Tutup setidaknya baris
## terdekat pada sumbu tipis, sisakan ruang badan di kedua ujung.
func _block_fence(b) -> void:
	var size := Sandbox.FENCE_TURNED if b.fence_vertical else Sandbox.FENCE_SIZE
	_fences.append(AABB(Vector3(b.pos.x - size.x * 0.5, 0, b.pos.y - size.y * 0.5),
		Vector3(size.x, 1, size.y)))
	var half := (size * 0.5 + Vector2.ONE * CLEARANCE).max(Vector2.ONE * CELL * 0.5)
	var lo := Vector2i(((b.pos - half + Vector2.ONE * EXTENT) / CELL).ceil())
	var hi := Vector2i(((b.pos + half + Vector2.ONE * EXTENT) / CELL).floor())
	var cells := Rect2i(lo, hi - lo + Vector2i.ONE)
	_astar.fill_solid_region(cells.intersection(_astar.region), true)


## Jalur jadwal tersimpan sampai warga tiba. Setelah membangun,
## batalkan jalur yang memotong pagar, termasuk langkah diagonal.
func recheck_fence_paths(persons: Array) -> void:
	for person in persons:
		var start: Vector2 = person.pos
		for point in person.path:
			if _crosses_fence(start, point):
				person.path.clear()
				break
			start = point


func _crosses_fence(start: Vector2, end: Vector2) -> bool:
	if _fences.is_empty():
		return false
	var a := Vector3(start.x, 0.5, start.y)
	var b := Vector3(end.x, 0.5, end.y)
	for fence in _fences:
		if not fence.has_point(a) and fence.intersects_segment(a, b) != null:
			return true
	return false


func _to_cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(round((p.x + EXTENT) / CELL)), 0, 56),
		clampi(int(round((p.y + EXTENT) / CELL)), 0, 56))


func _to_world(c: Vector2i) -> Vector2:
	return Vector2(-EXTENT + float(c.x) * CELL, -EXTENT + float(c.y) * CELL)


func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var a = _nearest_free(_to_cell(from), from)
	var b = _nearest_free(_to_cell(to), to)
	# Jadwal mencoba lagi tiap tick. Jangan mengulang pencarian buntu
	# sampai susunan pagar atau tujuan berubah.
	var key := Vector4i(a.x, a.y, b.x, b.y)
	var cells: Array[Vector2i] = []
	if not _unreachable.has(key):
		cells = _astar.get_id_path(a, b)
		if cells.is_empty():
			_unreachable[key] = true
	var out: Array[Vector2] = []
	for c in cells:
		out.append(_to_world(c))
	if out.is_empty():
		# Pertahankan langkah cadangan lama kecuali bila memotong pagar.
		var fallback := _to_world(b)
		out.append(from if _crosses_fence(from, fallback) else fallback)
	else:
		# Titik akhir tidak dipaksa masuk footprint solid atau air.
		# Warga berhenti di sel bebas terdekat dari tujuan.
		var prev := out[-2] if out.size() > 1 else from
		if not is_solid_at(to) and not _crosses_fence(prev, to):
			out[-1] = to
	return out


func is_solid_at(p: Vector2) -> bool:
	return _astar.is_point_solid(_to_cell(p))


func _nearest_free(cell: Vector2i, origin: Vector2) -> Vector2i:
	if not _astar.is_point_solid(cell) and not _crosses_fence(origin, _to_world(cell)):
		return cell
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c = cell + Vector2i(dx, dy)
				if _astar.region.has_point(c) and not _astar.is_point_solid(c) \
						and not _crosses_fence(origin, _to_world(c)):
					return c
	return cell
