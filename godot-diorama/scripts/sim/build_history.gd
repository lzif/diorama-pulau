extends RefCounted
## Satu Pasang mencakup seluruh lompatan waktu. Simpan nilai di memori
## agar posisi dan rute tidak dibulatkan seperti pada serialisasi save.
## Objek tetap sama karena warga di layar terikat langsung ke Person.

const LIMIT := 8
var states: Array[Dictionary] = []
var plans: Array[Dictionary] = []
var cursor := 0
var _fields := {}


func clear() -> void:
	states.clear()
	plans.clear()
	cursor = 0


func _read(record: RefCounted) -> Dictionary:
	var script = record.get_script()
	if not _fields.has(script):
		var names := []
		for field in record.get_property_list():
			if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and field.name not in [
					"world", "rng", "events", "temple_trust", "coal", "field_food", "workshop_running"]:
				names.append(field.name)
		_fields[script] = names
	var data := {}
	for key in _fields[script]:
		data[key] = record.get(key)
	return data


func capture(engine) -> Dictionary:
	var sim = engine.state
	var records := {}
	for person in sim.persons:
		records[person] = _read(person)
	for building in sim.world.buildings:
		records[building] = _read(building)
	for festival in sim.festival_by_village.values():
		records[festival] = _read(festival)
	if sim.food_promise != null:
		records[sim.food_promise] = _read(sim.food_promise)
	return {"sim": _read(sim), "records": records, "buildings": sim.world.buildings,
		"heights": sim.world.heights, "rng": sim.rng.state, "stagger": engine._stagger,
		"retry": engine.nav.retry_at, "detours": engine.nav.detours}.duplicate(true)


func record_build(engine, before: Dictionary, plan: Dictionary) -> void:
	var after := capture(engine)
	# Kematian dan pergantian tokoh juga mengubah ikatan node di dunia.
	if before.sim.player_person_id != after.sim.player_person_id or before.sim.deaths != after.sim.deaths \
			or before.sim.persons != after.sim.persons or before.sim.day != after.sim.day:
		clear()
		return
	if states.is_empty() or states[cursor] != before:
		clear()
		states.append(before)
	states.resize(cursor + 1)
	plans.resize(cursor)
	states.append(after)
	plans.append(plan.duplicate(true))
	if plans.size() > LIMIT:
		states.pop_front()
		plans.pop_front()
	cursor = plans.size()


func step(engine, direction: int) -> bool:
	var dest := cursor + direction
	if abs(direction) != 1 or dest < 0 or dest >= states.size():
		return false
	# Bandingkan juga stok, tapak, posisi warga dan medan tepat saat klik.
	# Redo hanya berlaku pada dunia persis sebelum transaksi tersebut.
	if capture(engine) != states[cursor]:
		clear()
		return false
	cursor = dest
	var snapshot := states[cursor].duplicate(true)
	var sim = engine.state
	for key in snapshot.sim:
		sim.set(key, snapshot.sim[key])
	for record in snapshot.records:
		for key in snapshot.records[record]:
			record.set(key, snapshot.records[record][key])
	sim.world.buildings = snapshot.buildings
	sim.rng.state = snapshot.rng
	sim.events.clear()
	engine._stagger = snapshot.stagger
	engine.nav.build(sim.world)
	engine.nav.retry_at = snapshot.retry
	engine.nav.detours = snapshot.detours
	engine.last_result = {}
	return true
