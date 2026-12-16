extends RefCounted
## Navigasi grid A star di atas data dunia, footprint bangunan jadi solid.

const CELL = 2.0
const EXTENT = 56.0

var _astar = AStarGrid2D.new()


func build(world) -> void:
	_astar.region = Rect2i(0, 0, 57, 57)
	_astar.cell_size = Vector2(CELL, CELL)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for b in world.buildings:
		if b.kind == "ladang" or b.kind == "lampu":
			continue
		var r = int(ceil(b.radius / CELL))
		var c = _to_cell(b.pos)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cell = c + Vector2i(dx, dy)
				if _astar.region.has_point(cell):
					var center = _to_world(cell)
					if center.distance_to(b.pos) < b.radius + 0.4:
						_astar.set_point_solid(cell, true)


func _to_cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(round((p.x + EXTENT) / CELL)), 0, 56),
		clampi(int(round((p.y + EXTENT) / CELL)), 0, 56))


func _to_world(c: Vector2i) -> Vector2:
	return Vector2(-EXTENT + float(c.x) * CELL, -EXTENT + float(c.y) * CELL)


func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var a = _nearest_free(_to_cell(from))
	var b = _nearest_free(_to_cell(to))
	var cells = _astar.get_id_path(a, b)
	var out: Array[Vector2] = []
	for c in cells:
		out.append(_to_world(c))
	if out.is_empty():
		out.append(to)
	else:
		out[out.size() - 1] = to
	return out


func _nearest_free(cell: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(cell):
		return cell
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c = cell + Vector2i(dx, dy)
				if _astar.region.has_point(c) and not _astar.is_point_solid(c):
					return c
	return cell
