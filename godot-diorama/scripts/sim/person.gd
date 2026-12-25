extends RefCounted
## Satu tokoh di simulasi. Pemain juga person, jiwa menempati person_id.

var person_id: int = 0
var display_name: String = ""
var village: String = "A"
var family_id: int = 0
var home_building_id: int = -1
var job: String = "petani"
var faction: String = "warga"
var pos: Vector2 = Vector2.ZERO
var target: Vector2 = Vector2.ZERO
var path: Array[Vector2] = []
var activity: String = "jalan"
var hunger: float = 25.0
var fatigue: float = 20.0
var health: float = 100.0
var ambition: float = 0.5
var loyalty: float = 0.5
var fearfulness: float = 0.5
var food: int = 1
var wood: int = 0
var alive: bool = true
var coarse: bool = false
## Ingatan terbatas: maksimal 8 peristiwa terkuat, decay harian.
var memories: Array = []
var death_day: int = 0
## Fase 10: belajar Sembuh 0 sampai 2, hari belajar terakhir,
## tick selesai bekerja merawat, kontribusi mukjizat pribadi
## untuk hak Nabi Lumbung. Wajah baru mulai dari nol.
var heal_progress: int = 0
var heal_last_learn_day: int = -1
var busy_until_tick: int = 0
var miracle_contrib: float = 0.0
## Fase 11: panutan hidup yang dipilih warga ini dan hari
## terakhir dia memberi bekal. -1 berarti tidak ada.
var follows_id: int = -1
var last_aid_day: int = -1
## Hanya percakapan terakhir, dibedakan per wajah pemain.
var talk_day: int = -1
var talk_actor: int = -1


func to_dict() -> Dictionary:
	return {
		"id": person_id, "name": display_name, "village": village,
		"family": family_id, "home": home_building_id, "job": job,
		"faction": faction, "x": pos.x, "z": pos.y,
		"hunger": hunger, "fatigue": fatigue, "health": health,
		"ambition": ambition, "loyalty": loyalty, "fear": fearfulness,
		"food": food, "wood": wood, "alive": alive, "coarse": coarse,
		"memories": memories, "death_day": death_day,
		# Fase 7 skema v4: warga yang sedang berjalan lanjut dari
		# aktivitas, target, dan sisa rute yang sama sesudah load.
		"activity": activity, "target_x": target.x, "target_z": target.y,
		"path": _path_to_array(),
		"heal_progress": heal_progress,
		"heal_last_learn_day": heal_last_learn_day,
		"busy_until_tick": busy_until_tick,
		"miracle_contrib": miracle_contrib,
		"follows_id": follows_id, "last_aid_day": last_aid_day,
		"talk_day": talk_day, "talk_actor": talk_actor,
	}


func _path_to_array() -> Array:
	var out: Array = []
	for point in path:
		out.append([snappedf(point.x, 0.001), snappedf(point.y, 0.001)])
	return out


static func from_dict(d: Dictionary) -> RefCounted:
	var p = load("res://scripts/sim/person.gd").new()
	p.person_id = int(d.get("id", 0))
	p.display_name = String(d.get("name", "Warga"))
	p.village = String(d.get("village", "A"))
	p.family_id = int(d.get("family", 0))
	p.home_building_id = int(d.get("home", -1))
	p.job = String(d.get("job", "petani"))
	p.faction = String(d.get("faction", "warga"))
	p.pos = Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0)))
	# Save lama tanpa target dan rute: mulai dari posisi tersimpan,
	# jalur kosong, jadwal menghitung ulang seperti semula.
	p.target = Vector2(float(d.get("target_x", p.pos.x)),
		float(d.get("target_z", p.pos.y)))
	p.activity = String(d.get("activity", "jalan"))
	var saved_path: Array[Vector2] = []
	for point in d.get("path", []):
		if point is Array and point.size() >= 2:
			saved_path.append(Vector2(float(point[0]), float(point[1])))
	p.path = saved_path
	p.hunger = float(d.get("hunger", 25.0))
	p.fatigue = float(d.get("fatigue", 20.0))
	p.health = float(d.get("health", 100.0))
	p.ambition = float(d.get("ambition", 0.5))
	p.loyalty = float(d.get("loyalty", 0.5))
	p.fearfulness = float(d.get("fear", 0.5))
	p.food = int(d.get("food", 0))
	p.wood = int(d.get("wood", 0))
	p.alive = bool(d.get("alive", true))
	p.coarse = bool(d.get("coarse", false))
	p.memories = d.get("memories", [])
	p.death_day = int(d.get("death_day", 0))
	p.heal_progress = int(d.get("heal_progress", 0))
	p.heal_last_learn_day = int(d.get("heal_last_learn_day", -1))
	p.busy_until_tick = int(d.get("busy_until_tick", 0))
	p.miracle_contrib = float(d.get("miracle_contrib", 0.0))
	p.follows_id = int(d.get("follows_id", -1))
	p.last_aid_day = int(d.get("last_aid_day", -1))
	p.talk_day = int(d.get("talk_day", -1))
	p.talk_actor = int(d.get("talk_actor", -1))
	return p
