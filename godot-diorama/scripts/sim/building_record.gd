extends RefCounted
## Record bangunan dan prop besar. Node Godot hanya view dari record ini.

var building_id: int = 0
var kind: String = "rumah"
var village: String = "A"
var pos: Vector2 = Vector2.ZERO
var radius: float = 2.0
var owner_person_id: int = -1
var condition: float = 100.0


func to_dict() -> Dictionary:
	return {"id": building_id, "kind": kind, "village": village,
		"x": pos.x, "z": pos.y, "radius": radius,
		"owner": owner_person_id, "condition": condition}


static func from_dict(d: Dictionary) -> RefCounted:
	var b = load("res://scripts/sim/building_record.gd").new()
	b.building_id = int(d.get("id", 0))
	b.kind = String(d.get("kind", "rumah"))
	b.village = String(d.get("village", "A"))
	b.pos = Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0)))
	b.radius = float(d.get("radius", 2.0))
	b.owner_person_id = int(d.get("owner", -1))
	b.condition = float(d.get("condition", 100.0))
	return b
