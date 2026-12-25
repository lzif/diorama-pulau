extends RefCounted
## Simpan bentuk saja, tanpa posisi, pemilik, harga atau ID dunia.
const Sandbox = preload("res://scripts/sim/sim_sandbox.gd")
const PATH := "user://build-templates-v1.json"
const LIMIT := 24
const NAME_LIMIT := 24

var entries := []
var warning := ""
var points := PackedVector2Array()
var selected := {}


func clear_pick() -> void:
	points.clear()
	selected.clear()


func pick(b) -> String:
	if b == null or b.condition <= 0.0:
		return "Ketuk pagar atau bangunan yang masih berdiri."
	var kind: String = b.kind.trim_suffix("-pemain")
	if kind != "pagar" and not Sandbox.rotatable(kind):
		return "Objek ini tidak ada di katalog Bangun."
	if kind != "pagar":
		points.clear()
		selected = {"kind": kind, "turns": b.turns, "spans": []}
		return ""
	var half: Vector2 = b.span() * 0.5
	var a: Vector2 = b.pos - half
	var z: Vector2 = b.pos + half
	var previous := points.duplicate()
	if points.is_empty():
		points = PackedVector2Array([a, z])
	else:
		if points.size() > Sandbox.MAX_RUN:
			return "Maksimal empat ruas. Pilih Salin atau Ulang."
		# Ujung pagar dari save bisa berbeda sedikit akibat pembulatan.
		if points[-1].distance_to(a) < 0.001:
			points.append(z)
		elif points[-1].distance_to(z) < 0.001:
			points.append(a)
		elif points[0].distance_to(a) < 0.001:
			points.insert(0, z)
		elif points[0].distance_to(z) < 0.001:
			points.insert(0, a)
		else:
			return "Pilih ruas yang menyambung di salah satu ujung."
	var shape := rails(points)
	if not valid(shape):
		points = previous
		return "Ruas bertumpuk. Pilih ruas lain."
	selected = shape
	return ""


static func rails(path: PackedVector2Array) -> Dictionary:
	var spans := []
	for i in range(1, path.size()):
		var delta := path[i] - path[i - 1]
		spans.append([delta.x, delta.y])
	return {"kind": "pagar", "turns": 0, "spans": spans}


static func vertices(shape: Dictionary, start: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([start])
	for pair in shape.spans:
		path.append(path[-1] + Vector2(pair[0], pair[1]))
	return path


static func capture(sb, kind: String) -> Dictionary:
	if kind != "pagar":
		return {"kind": kind, "turns": sb.turns, "spans": []}
	return rails(sb.run_points() if sb.two_points else PackedVector2Array([Vector2.ZERO, sb.span()]))


static func preview(sb, shape: Dictionary, start: Vector2) -> void:
	sb.reset_fence(shape.kind == "pagar")
	sb.turns = int(shape.turns)
	sb.copying = true
	if sb.two_points:
		var path := vertices(shape, start)
		sb.fence_span = path[-1] - path[-2]
		path.resize(path.size() - 1)
		sb.stakes = path
	else:
		sb.place_point(start)


static func valid(shape: Variant) -> bool:
	if not shape is Dictionary or not shape.get("kind") is String or not shape.get("spans") is Array:
		return false
	if typeof(shape.get("turns")) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(shape.turns) \
			or shape.turns < 0 or shape.turns > 3 or shape.turns != floorf(shape.turns):
		return false
	if shape.kind != "pagar":
		return shape.spans.is_empty() and shape.kind != "rumah-pemain" and Sandbox.rotatable(shape.kind)
	if shape.turns != 0 or shape.spans.is_empty() or shape.spans.size() > Sandbox.MAX_RUN:
		return false
	var base := Vector2.ZERO
	var rails_seen := []
	for pair in shape.spans:
		if not pair is Array or pair.size() != 2:
			return false
		for n in pair:
			if typeof(n) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(n):
				return false
		var delta := Vector2(pair[0], pair[1])
		if delta.length() < 0.59999 or delta.length() > Sandbox.BuildingRecord.MAX_LENGTH + 0.0001:
			return false
		var mid := base + delta * 0.5
		for old in rails_seen:
			if Sandbox._overlap(mid, delta, old[0], old[1]):
				return false
		rails_seen.append([mid, delta])
		base += delta
	return true


static func _named(value: Variant) -> bool:
	return value is String and value == value.strip_edges() and not value.is_empty() \
		and value.length() <= NAME_LIMIT and value == value.strip_escapes()


func reload() -> void:
	entries.clear()
	warning = ""
	if not FileAccess.file_exists(PATH):
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	var data: Variant = null
	if file and file.get_length() <= 65536:
		var json := JSON.new()
		if json.parse(file.get_as_text()) == OK:
			data = json.data
	if not data is Array or data.size() > LIMIT:
		warning = "Pustaka rusak atau tidak terbaca."
		return
	for item in data:
		if not valid(item) or not _named(item.get("name")) or _exists(item.name):
			warning = "Template rusak dilewati."
			continue
		entries.append({"name": item.name, "kind": item.kind, "turns": int(item.turns), "spans": item.spans})


func _exists(title: String) -> bool:
	return entries.any(func(item): return item.name.nocasecmp_to(title) == 0)


func add(title: String, shape: Dictionary) -> String:
	title = title.strip_edges()
	if not _named(title):
		return "Isi nama 1–24 karakter."
	if _exists(title):
		return "Nama sudah dipakai. Pilih nama lain."
	if entries.size() >= LIMIT:
		return "Pustaka penuh. Hapus satu template dulu."
	if not valid(shape):
		return "Bentuk belum lengkap atau ruas bertumpuk."
	var next := entries.duplicate()
	var item := shape.duplicate(true)
	item.name = title
	next.push_front(item)
	return _write(next)


func remove(index: int) -> String:
	if index < 0 or index >= entries.size():
		return "Template tidak ditemukan."
	var next := entries.duplicate()
	next.remove_at(index)
	return _write(next)


func _write(next: Array) -> String:
	var tmp := PATH + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return "Pustaka tidak bisa ditulis."
	var text := JSON.stringify(next, "", true, true)
	file.store_string(text)
	file.flush()
	var ok := file.get_error() == OK and file.get_length() == text.to_utf8_buffer().size()
	file.close()
	if not ok or DirAccess.rename_absolute(tmp, PATH) != OK:
		return "Gagal menyimpan. Periksa ruang kosong."
	entries = next
	warning = ""
	return ""
