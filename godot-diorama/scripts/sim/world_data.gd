extends RefCounted
## Dunia sebagai data: heightfield yang bisa dimutasi dan record bangunan.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")

const EXTENT = 76.0
const STEP = 2.0
const GRID = 77

var heights: PackedFloat32Array = PackedFloat32Array()
var buildings: Array = []


func _init() -> void:
	heights.resize(GRID * GRID)
	for iz in GRID:
		for ix in GRID:
			var x = -EXTENT + float(ix) * STEP
			var z = -EXTENT + float(iz) * STEP
			heights[iz * GRID + ix] = Geo.height_at(x, z)


func height_at(x: float, z: float) -> float:
	var fx = clampf((x + EXTENT) / STEP, 0.0, float(GRID - 1))
	var fz = clampf((z + EXTENT) / STEP, 0.0, float(GRID - 1))
	var ix = mini(int(fx), GRID - 2)
	var iz = mini(int(fz), GRID - 2)
	var tx = fx - float(ix)
	var tz = fz - float(iz)
	var a = heights[iz * GRID + ix]
	var b = heights[iz * GRID + ix + 1]
	var c = heights[(iz + 1) * GRID + ix]
	var d = heights[(iz + 1) * GRID + ix + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)


func mutate_height(x: float, z: float, delta: float) -> void:
	var ix = clampi(int(round((x + EXTENT) / STEP)), 0, GRID - 1)
	var iz = clampi(int(round((z + EXTENT) / STEP)), 0, GRID - 1)
	heights[iz * GRID + ix] += delta


## Selisih heightfield terhadap terrain dasar analitik, sparse.
## Ini yang disimpan di save supaya mutasi terrain awet tanpa
## menyimpan seluruh grid.
func height_deltas() -> Dictionary:
	var out: Dictionary = {}
	for iz in GRID:
		for ix in GRID:
			var x = -EXTENT + float(ix) * STEP
			var z = -EXTENT + float(iz) * STEP
			var d = heights[iz * GRID + ix] - Geo.height_at(x, z)
			if absf(d) > 0.001:
				out[str(iz * GRID + ix)] = snappedf(d, 0.001)
	return out


## Ubah terrain skala kecil, delta tersimpan lewat height_deltas.
func mutate_area(center: Vector2, radius: float, amount: float) -> int:
	var changed = 0
	for iz in GRID:
		for ix in GRID:
			var wx = -EXTENT + ix * STEP
			var wz = -EXTENT + iz * STEP
			var d = center.distance_to(Vector2(wx, wz))
			if d <= radius:
				var falloff = 1.0 - d / radius
				heights[iz * GRID + ix] += amount * falloff
				changed += 1
	return changed


func apply_height_deltas(deltas: Dictionary) -> void:
	for key in deltas.keys():
		var idx = int(key)
		if idx < 0 or idx >= heights.size():
			continue
		var ix = idx % GRID
		var iz = idx / GRID
		var x = -EXTENT + float(ix) * STEP
		var z = -EXTENT + float(iz) * STEP
		heights[idx] = Geo.height_at(x, z) + float(deltas[key])


## Bangun record dari footprint view yang sudah terdaftar, supaya data
## dan gambar selalu satu sumber kebenaran posisi.
func load_footprints(occupied: Array) -> void:
	buildings.clear()
	var next_id = 1
	for entry in occupied:
		var label = String(entry.get("name", "prop"))
		var b = BuildingRecord.new()
		b.building_id = next_id
		next_id += 1
		b.pos = entry["pos"]
		b.radius = float(entry["radius"])
		for kind in ["rumah", "kuil", "bengkel", "pasar", "sumur",
				"ladang", "dermaga", "perahu", "lampu", "pohon", "batu"]:
			if label.begins_with(kind):
				b.kind = kind
				# Desa dari huruf persis sesudah nama jenis:
				# rumahB3 desa B, rumahA3 desa A. Label tanpa
				# huruf desa (dermaga, pohon12) dianggap A.
				var rest := label.substr(kind.length(), 1)
				b.village = "B" if rest == "B" else "A"
				break
		buildings.append(b)


func find_kind(kind: String, village: String = "") -> RefCounted:
	for b in buildings:
		if b.kind == kind and (village == "" or b.village == village):
			return b
	return null


## Irigasi satu desa hanya jalan kalau sumur dan ladang lokal
## sama-sama masih utuh. Keduanya tidak bisa dibangun ulang,
## jadi salah satu roboh memutus irigasi desa itu permanen.
func irrigation_ready(village: String) -> bool:
	var well = find_kind("sumur", village)
	var field = find_kind("ladang", village)
	return well != null and well.condition > 0.0 \
		and field != null and field.condition > 0.0


func nearest(pos: Vector2, kinds: Array, max_dist: float) -> RefCounted:
	var best: RefCounted = null
	var best_d = max_dist
	for b in buildings:
		if not kinds.has(b.kind) or b.condition <= 0.0:
			continue
		var d = pos.distance_to(b.pos) - b.radius
		if d < best_d:
			best_d = d
			best = b
	return best


# Ceruk pasang di barat dermaga memakai delta biasa. Jangan menimpa
# tanah buatan, orang atau bangunan dari permainan sebelum ada ceruk.
func prepare_inlet(saved: Dictionary) -> void:
	var coast := Rect2(-16, 40, 12, 18)
	for records in [saved.get("persons", []), saved.get("buildings", [])]:
		for item in records:
			if item.get("kind", "") in ["pohon", "batu"]:
				continue
			if coast.has_point(Vector2(item.get("x", 0), item.get("z", 0))):
				return
	for key in saved.get("height_deltas", {}):
		var p := Vector2(int(key) % GRID, floori(float(key) / GRID)) * STEP - Vector2.ONE * EXTENT
		if coast.has_point(p):
			return
	for z in range(42, 57, 2):
		for x in [-12, -10, -8]:
			var target := -2.3 if x == -10 else 0.65
			mutate_height(x, z, minf(0, target - height_at(x, z)))


const ROAD_SPEED := 1.5
const DIRECTIONS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
var roads := {}
var bridges: Array[RefCounted] = []
var lanterns: Array[Vector2] = []


func index_paths() -> void:
	roads.clear()
	bridges.clear()
	lanterns.clear()
	for b in buildings:
		if b.condition <= 0:
			continue
		match b.kind:
			"jalan": roads[b.pos] = true
			"jembatan": bridges.append(b)
			"lentera": lanterns.append(b.pos)
	for p in roads:
		roads[p] = connections(p)


func connections(center: Vector2) -> int:
	var mask := 0
	for i in 4:
		var side: Vector2 = DIRECTIONS[i]
		if roads.has(center + side * 2):
			mask |= 1 << i
		for b in bridges:
			if b.turns % 2 == i % 2 and b.pos == center + side * 4:
				mask |= 1 << i
	return mask


func walk_speed(p: Vector2) -> float:
	if roads.is_empty():
		return 1.0
	var center := p.snapped(Vector2(2, 2))
	if not roads.has(center):
		return 1.0
	var d := p - center
	if d.length_squared() <= 0.49:
		return ROAD_SPEED
	var mask: int = roads[center]
	for i in 4:
		var dir: Vector2 = DIRECTIONS[i]
		if mask & (1 << i) and d.dot(dir) > 0 and absf(d.cross(dir)) <= 0.7:
			return ROAD_SPEED
	return 1.0


# Kemiringan dek sama untuk collider dan pijakan warga.
func deck_ends(center: Vector2, turns: int) -> Vector2:
	var delta: Vector2 = DIRECTIONS[posmod(-turns, 4)] * 3
	var a := center - delta
	var b := center + delta
	return Vector2(height_at(a.x, a.y), height_at(b.x, b.y)) + Vector2.ONE * 0.06


func walk_height(p: Vector2) -> float:
	for b in bridges:
		if b.edge_distance(p) <= 0:
			var h := deck_ends(b.pos, b.turns)
			var axis: Vector2 = DIRECTIONS[posmod(-b.turns, 4)]
			return lerpf(h.x, h.y, 0.5 + (p - b.pos).dot(axis) / 6.0)
	return height_at(p.x, p.y)


static func night(minute: float) -> bool:
	return minute >= 1080 or minute < 360


func sheltered(p: Vector2, minute: float) -> bool:
	if night(minute):
		for lamp in lanterns:
			if lamp.distance_squared_to(p) <= 16:
				return true
	return false
