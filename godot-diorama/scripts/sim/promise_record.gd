extends RefCounted
## Satu janji seporsi yang masih aktif, terikat wajah dan penerima.
## Hasil selesai masuk kronik; record aktif tidak tumbuh menjadi daftar tugas.

var actor_id: int = -1
var recipient_id: int = -1
var village: String = "A"
var started_tick: int = 0
var due_tick: int = 0


func to_dict() -> Dictionary:
	return {"actor_id": actor_id, "recipient_id": recipient_id,
		"village": village, "started_tick": started_tick, "due_tick": due_tick}


static func from_dict(d: Dictionary) -> RefCounted:
	var r = load("res://scripts/sim/promise_record.gd").new()
	r.actor_id = int(d.get("actor_id", -1))
	r.recipient_id = int(d.get("recipient_id", -1))
	r.village = String(d.get("village", "A"))
	r.started_tick = int(d.get("started_tick", 0))
	r.due_tick = int(d.get("due_tick", 0))
	return r
