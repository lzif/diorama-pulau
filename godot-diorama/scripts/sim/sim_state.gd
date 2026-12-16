extends RefCounted
## Keadaan simulasi Fase 1a. Semua reputasi dan relasi keyed person_id.

const Person = preload("res://scripts/sim/person.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")
const SimEvent = preload("res://scripts/sim/sim_event.gd")
const Geo = preload("res://scripts/geo.gd")

const SCHEMA_VERSION = 2
const NAMES_A = ["Sari", "Bimo", "Ratri", "Danu", "Wulan", "Agus",
	"Intan", "Rudi", "Maya", "Eko", "Laras", "Joko", "Nia", "Bambang",
	"Dewi", "Tono"]
const NAMES_B = ["Putri", "Hadi", "Sinta", "Rian", "Ayu", "Dedi",
	"Rina", "Yusuf"]
const JOBS = ["petani", "petani", "tukang kayu", "penjaga lumbung",
	"pendeta", "tukang bengkel", "pedagang", "penggembala"]

var world = WorldData.new()
var persons: Array = []
var player_person_id: int = 1
var seed_value: int = 16122026
var rng = RandomNumberGenerator.new()
var day: int = 1
var minute_of_day: float = 420.0
var temple_trust: float = 55.0
var coal: float = 18.0
var workshop_running: bool = true
var field_food: float = 60.0
var tension_food: bool = false
var creature_last_day: int = 0
var reputation: Dictionary = {}
var relations: Dictionary = {}
var events: Array = []
var tick_count: int = 0


static func create(occupied: Array, seed_v: int = 16122026) -> RefCounted:
	var s = load("res://scripts/sim/sim_state.gd").new()
	s.seed_value = seed_v
	s.rng.seed = seed_v
	s.world.load_footprints(occupied)
	s._create_people()
	return s


func _create_people() -> void:
	var player = Person.new()
	player.person_id = 1
	player.display_name = "Pendatang"
	player.job = "pendatang"
	player.pos = Geo.VILLAGE_A + Vector2(2.6, 3.4)
	player.target = player.pos
	player.hunger = 55.0
	player.fatigue = 35.0
	player.food = 0
	persons.append(player)
	var houses_a: Array = []
	var houses_b: Array = []
	for b in world.buildings:
		if b.kind == "rumah":
			if b.village == "A":
				houses_a.append(b)
			else:
				houses_b.append(b)
	_add_villagers(NAMES_A, "A", Geo.VILLAGE_A, houses_a, false, 100)
	_add_villagers(NAMES_B, "B", Geo.VILLAGE_B, houses_b, true, 200)
	for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
		reputation[faction + ":" + str(player_person_id)] = [0.0, 0.0, 0.0, 0.0]


func _add_villagers(names: Array, village: String, center: Vector2,
		houses: Array, coarse: bool, id_base: int) -> void:
	for i in names.size():
		var p = Person.new()
		p.person_id = id_base + i
		p.display_name = names[i]
		p.village = village
		p.family_id = id_base + i / 2
		p.job = JOBS[i % JOBS.size()]
		p.faction = "kuil" if p.job == "pendeta" else \
			"bengkel" if p.job == "tukang bengkel" else "warga"
		p.coarse = coarse
		p.ambition = rng.randf()
		p.loyalty = rng.randf()
		p.fearfulness = rng.randf()
		p.hunger = rng.randf_range(15.0, 45.0)
		p.fatigue = rng.randf_range(10.0, 40.0)
		p.food = rng.randi_range(0, 2)
		if not houses.is_empty():
			var home = houses[(i / 2) % houses.size()]
			p.home_building_id = home.building_id
			if home.owner_person_id < 0:
				home.owner_person_id = p.person_id
			p.pos = home.pos + Vector2(sin(float(i)), cos(float(i))) * 4.2
		else:
			p.pos = center + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
		p.target = p.pos
		persons.append(p)


func person_by_id(pid: int) -> RefCounted:
	for p in persons:
		if p.person_id == pid:
			return p
	return null


func player() -> RefCounted:
	return person_by_id(player_person_id)


func building_by_id(bid: int) -> RefCounted:
	for b in world.buildings:
		if b.building_id == bid:
			return b
	return null


func emit(kind: String, message: String, pid: int = -1,
		at: Vector2 = Vector2.ZERO) -> void:
	events.append(SimEvent.make(kind, message, pid, at))
	if events.size() > 60:
		events.pop_front()


func add_reputation(faction: String, pid: int, fear: float, respect: float,
		love: float, debt: float) -> void:
	var key = faction + ":" + str(pid)
	var v: Array = reputation.get(key, [0.0, 0.0, 0.0, 0.0])
	v[0] = clampf(float(v[0]) + fear, -100.0, 100.0)
	v[1] = clampf(float(v[1]) + respect, -100.0, 100.0)
	v[2] = clampf(float(v[2]) + love, -100.0, 100.0)
	v[3] = clampf(float(v[3]) + debt, -100.0, 100.0)
	reputation[key] = v


func reputation_text(pid: int) -> String:
	var lines: Array[String] = []
	for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
		var v: Array = reputation.get(faction + ":" + str(pid), [0, 0, 0, 0])
		lines.append("%s takut %.0f hormat %.0f sayang %.0f utang %.0f" % [
			faction, v[0], v[1], v[2], v[3]])
	return "\n".join(lines)


func clock_text() -> String:
	var m = int(minute_of_day) % 1440
	return "Hari %d %02d:%02d" % [day, m / 60, m % 60]


func to_dict(saved_unix: int) -> Dictionary:
	var people: Array = []
	for p in persons:
		people.append(p.to_dict())
	var buildings: Array = []
	for b in world.buildings:
		buildings.append(b.to_dict())
	return {
		"schema_version": SCHEMA_VERSION, "seed": seed_value,
		"rng_state": rng.state, "day": day, "minute": minute_of_day,
		"player_person_id": player_person_id, "persons": people,
		"buildings": buildings, "temple_trust": temple_trust,
		"coal": coal, "workshop_running": workshop_running,
		"field_food": field_food, "tension_food": tension_food,
		"creature_last_day": creature_last_day,
		"reputation": reputation, "relations": relations,
		"tick_count": tick_count, "saved_unix": saved_unix,
	}


static func from_dict(d: Dictionary) -> RefCounted:
	var s = load("res://scripts/sim/sim_state.gd").new()
	s.seed_value = int(d.get("seed", 16122026))
	s.rng.seed = s.seed_value
	if d.has("rng_state"):
		s.rng.state = int(d["rng_state"])
	s.day = int(d.get("day", 1))
	s.minute_of_day = float(d.get("minute", 420.0))
	s.player_person_id = int(d.get("player_person_id", 1))
	s.temple_trust = float(d.get("temple_trust", 55.0))
	s.coal = float(d.get("coal", 18.0))
	s.workshop_running = bool(d.get("workshop_running", true))
	s.field_food = float(d.get("field_food", 60.0))
	s.tension_food = bool(d.get("tension_food", false))
	s.creature_last_day = int(d.get("creature_last_day", 0))
	s.reputation = d.get("reputation", {})
	s.relations = d.get("relations", {})
	s.tick_count = int(d.get("tick_count", 0))
	const BuildingRecord = preload("res://scripts/sim/building_record.gd")
	for bd in d.get("buildings", []):
		s.world.buildings.append(BuildingRecord.from_dict(bd))
	for pd in d.get("persons", []):
		s.persons.append(Person.from_dict(pd))
	return s
