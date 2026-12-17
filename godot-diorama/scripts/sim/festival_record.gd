extends RefCounted
## Record festival panen satu desa, fase 9.
## status: kosong, berlangsung, berhasil, batal.
## choice terikat acara, bukan wajah pemain.

var village: String = "A"
var event_day: int = 0
var status: String = ""
var choice: String = ""


func to_dict() -> Dictionary:
	return {"village": village, "event_day": event_day,
		"status": status, "choice": choice}


static func from_dict(d: Dictionary) -> RefCounted:
	var r = load("res://scripts/sim/festival_record.gd").new()
	r.village = String(d.get("village", "A"))
	r.event_day = int(d.get("event_day", 0))
	r.status = String(d.get("status", ""))
	r.choice = String(d.get("choice", ""))
	return r
