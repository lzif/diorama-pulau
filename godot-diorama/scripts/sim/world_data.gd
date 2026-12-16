extends RefCounted
## Dunia sebagai data: heightfield yang bisa dimutasi dan record bangunan.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")

const EXTENT = 56.0
const STEP = 2.0
const GRID = 57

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
		b.village = "B" if label.ends_with("B") or label.contains("B1") \
			or label.contains("B2") else "A"
		for kind in ["rumah", "kuil", "bengkel", "pasar", "sumur",
				"ladang", "dermaga", "perahu", "lampu"]:
			if label.begins_with(kind):
				b.kind = kind
				break
		buildings.append(b)


func find_kind(kind: String, village: String = "") -> RefCounted:
	for b in buildings:
		if b.kind == kind and (village == "" or b.village == village):
			return b
	return null


func nearest(pos: Vector2, kinds: Array, max_dist: float) -> RefCounted:
	var best: RefCounted = null
	var best_d = max_dist
	for b in buildings:
		if not kinds.has(b.kind):
			continue
		var d = pos.distance_to(b.pos) - b.radius
		if d < best_d:
			best_d = d
			best = b
	return best
