extends RefCounted
## Tapak lokal dan arah depan untuk A*, ambang dan penanda pilihan.
## Dihitung sekali saat membangun grid, termasuk saat memuat save lama.

const Geo = preload("res://scripts/geo.gd")
const Building = preload("res://scripts/sim/building_record.gd")

var center: Vector2
var front := Vector2.DOWN
var right: Vector2
var half: Vector2
var door: Vector2
var kind: String
var offset := 0.0


func _init(b) -> void:
	kind = b.kind
	center = b.pos
	var plaza := Geo.VILLAGE_A if b.village == "A" else Geo.VILLAGE_B
	# Ukuran dan urutan rumah mengikuti world_builder dan architecture.
	match kind:
		"rumah":
			front = center.direction_to(plaza)
			var index := posmod(roundi((rad_to_deg((center - plaza).angle()) - 20) / 45), 8)
			var scale: float = b.radius / 2.9
			half = Vector2(1.95, 1.65) * scale
			offset = (0.74 if index % 3 == 0 else -0.74) * scale
		"bengkel":
			front = center.direction_to(plaza)
			half = Vector2(3.8, 2.5) * (b.radius / 4.7)
			offset = 1.15 * b.radius / 4.7
		"kuil":
			half = Vector2(3.95, 3.45) * (b.radius / 4.3)
		"pasar":
			front = Vector2.DOWN.rotated(-0.8 if center.x < plaza.x else 2.4)
			half = Vector2(1.4, 0.9)
		"sumur":
			center += Vector2(0.4, 0.2)
			half = Vector2(1.7, 1.2)
		_:
			half = Building.half_size(kind, 0)
			front = Vector2.DOWN.rotated(-b.turns * PI / 2)
			if kind == "rumah-pemain":
				offset = -0.7
	if front == Vector2.ZERO:
		front = Vector2.DOWN
	right = front.orthogonal()
	door = center + front * (half.y + 0.88) + right * offset


func arrival(person_id: int) -> Vector2:
	# Dua penghuni berbagi ambang. Petugas sumur mengisi sisi depan dan samping.
	if kind in ["rumah", "rumah-pemain"]:
		return door + right * (0.38 if person_id % 2 else -0.38)
	if kind == "sumur":
		var side := person_id % 8
		if side >= 4:
			return center + right * (half.x + 0.88) * (1 if side < 6 else -1) \
				+ front * (0.55 if side % 2 else -0.55)
		return door + right * (side - 1.5) * 0.85
	return door + right * (person_id % 3 - 1) * 0.77


func local(point: Vector2) -> Vector2:
	var rel := point - center
	return Vector2(rel.dot(right), rel.dot(front))


func contains(point: Vector2, margin: float) -> bool:
	var d := local(point).abs() - half
	return maxf(d.x, d.y) < margin


# Uji segmen utuh pada dua sumbu kotak dan normal segmen.
func blocks(start: Vector2, end: Vector2, margin: float) -> bool:
	var a := local(start)
	var z := local(end)
	var extent := half + Vector2.ONE * margin
	if a.min(z).x >= extent.x or a.max(z).x <= -extent.x \
			or a.min(z).y >= extent.y or a.max(z).y <= -extent.y:
		return false
	# Warga dari save lama boleh keluar di sisi terdekat, tanpa menyeberang.
	var gap := a.abs() - extent
	if maxf(gap.x, gap.y) < 0.0:
		var axis := gap.max_axis_index()
		return absf(z[axis]) <= absf(a[axis]) or z[axis] * a[axis] < 0
	var normal := (z - a).orthogonal()
	return absf(normal.dot(a)) < extent.dot(normal.abs())
