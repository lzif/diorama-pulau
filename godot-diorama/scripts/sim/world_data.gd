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
