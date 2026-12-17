extends RefCounted
## Event antrean dari simulasi ke view dan HUD.

var kind: String = ""
var message: String = ""
var person_id: int = -1
var at: Vector2 = Vector2.ZERO
var variant: String = ""


static func make(kind_v: String, message_v: String, person_id_v: int = -1,
		at_v: Vector2 = Vector2.ZERO, variant_v: String = "") -> RefCounted:
	var e = load("res://scripts/sim/sim_event.gd").new()
	e.kind = kind_v
	e.message = message_v
	e.person_id = person_id_v
	e.at = at_v
	e.variant = variant_v
	return e
