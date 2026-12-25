extends RefCounted
## Record bangunan dan prop besar. Node Godot hanya view dari record ini.

const LENGTH := 1.9
const WIDTH := 0.35
const MAX_LENGTH := LENGTH * 3

# Ukuran collider lokal. Arah depan +Z, satu putaran positif membawa +Z ke +X.
const SURFACES := ["jalan", "jembatan"]
const SIZES := {
	"jalan": Vector3(2, 0.08, 2), "jembatan": Vector3(6, 0.2, 2),
	"lentera": Vector3(0.56, 2.35, 0.56),
	"rumah-pemain": Vector3(3.4, 2.8, 3.0), "gudang": Vector3(3.6, 2.4, 3.0),
	"menara": Vector3(2.0, 4.4, 2.0), "tembok": Vector3(2.6, 1.6, 0.6),
	"mesin": Vector3(2.6, 2.2, 2.0), "tambang": Vector3(2.8, 1.8, 1.6),
	"alat": Vector3(1.3, 1.2, 0.9),
}

var turns := 0
var building_id: int = 0
var kind: String = "rumah"
var village: String = "A"
var pos: Vector2 = Vector2.ZERO
var fence_vertical := false
# Vektor ujung kedua dikurangi ujung pertama. Nol untuk pagar satu sumbu lama.
var fence_span := Vector2.ZERO
var radius: float = 2.0
var owner_person_id: int = -1
var condition: float = 100.0


static func half_size(record_kind: String, rotation_steps: int) -> Vector2:
	var size: Vector3 = SIZES.get(record_kind, Vector3.ZERO)
	return Vector2(size.x, size.z) * 0.5 if rotation_steps % 2 == 0 else Vector2(size.z, size.x) * 0.5


static func box_distance(offset: Vector2, half: Vector2) -> float:
	var d := offset.abs() - half
	return d.max(Vector2.ZERO).length() + minf(maxf(d.x, d.y), 0.0)


func span() -> Vector2:
	if fence_span != Vector2.ZERO:
		return fence_span
	return (Vector2.DOWN if fence_vertical else Vector2.RIGHT) * LENGTH


func edge_distance(point: Vector2) -> float:
	if SIZES.has(kind):
		return box_distance(point - pos, half_size(kind, turns))
	if kind != "pagar":
		return point.distance_to(pos) - radius
	var half := span() * 0.5
	return point.distance_to(Geometry2D.get_closest_point_to_segment(
		point, pos - half, pos + half)) - WIDTH * 0.5


func to_dict() -> Dictionary:
	var data := {"id": building_id, "kind": kind, "village": village,
		"x": pos.x, "z": pos.y, "radius": radius,
		"owner": owner_person_id, "condition": condition}
	if turns != 0:
		data["turns"] = turns
	if fence_vertical:
		data["fence_vertical"] = true
	if fence_span != Vector2.ZERO:
		data["fence_dx"] = fence_span.x
		data["fence_dz"] = fence_span.y
	return data


static func from_dict(d: Dictionary) -> RefCounted:
	var b = load("res://scripts/sim/building_record.gd").new()
	b.building_id = int(d.get("id", 0))
	b.kind = String(d.get("kind", "rumah"))
	if SIZES.has(b.kind):
		b.turns = posmod(int(d.get("turns", 0)), 4)
	b.village = String(d.get("village", "A"))
	b.pos = Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0)))
	b.fence_vertical = b.kind == "pagar" and bool(d.get("fence_vertical", false))
	if b.kind == "pagar" and d.has("fence_dx"):
		var delta := Vector2(float(d.fence_dx), float(d.get("fence_dz", 0)))
		if delta.length() >= 0.599 and delta.length() <= MAX_LENGTH + 0.001:
			b.fence_span = delta
	b.radius = float(d.get("radius", 2.0))
	b.owner_person_id = int(d.get("owner", -1))
	b.condition = float(d.get("condition", 100.0))
	return b
