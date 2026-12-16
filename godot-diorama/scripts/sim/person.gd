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


func to_dict() -> Dictionary:
	return {
		"id": person_id, "name": display_name, "village": village,
		"family": family_id, "home": home_building_id, "job": job,
		"faction": faction, "x": pos.x, "z": pos.y,
		"hunger": hunger, "fatigue": fatigue, "health": health,
		"ambition": ambition, "loyalty": loyalty, "fear": fearfulness,
		"food": food, "wood": wood, "alive": alive, "coarse": coarse,
		"memories": memories, "death_day": death_day,
	}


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
	p.target = p.pos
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
	return p
