extends RefCounted
## Kematian NPC dan pemain, bangkit wajah baru.
## Modul aturan yang dipanggil SimEngine. State dibagi, bukan disalin.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


## NPC benar-benar mati: mayat tertinggal dan bisa dijarah, rumah
## diwarisi keluarga, kronik mencatat. Tidak ada zombie health 0.
func kill_npc(person, cause: String) -> void:
	if person == null or not person.alive:
		return
	person.alive = false
	person.health = 0.0
	person.death_day = state.day
	person.activity = "mati"
	e.followers.on_death(person)
	e.promises.on_death(person)
	person.path.clear()
	state.add_chronicle("kematian", "%s (%s desa %s) mati, %s." % [
		person.display_name, person.job, person.village, cause])
	state.emit("death", "%s mati. Desa %s berduka." % [
		person.display_name, person.village], person.person_id, person.pos)
	# Rumah diwarisi keluarga yang masih hidup, kalau tidak ada
	# kepala desa yang mengambil alih.
	var home = state.building_by_id(person.home_building_id)
	if home != null and home.owner_person_id == person.person_id:
		var heir = null
		for other in state.persons:
			if other.alive and other.person_id != person.person_id \
					and other.family_id == person.family_id:
				heir = other
				break
		if heir == null:
			for other in state.persons:
				if other.alive and other.job == "kepala desa" \
						and other.village == person.village:
					heir = other
					break
		if heir != null:
			home.owner_person_id = heir.person_id
			heir.home_building_id = home.building_id
			state.add_chronicle("rumah", "Rumah %s diwarisi %s." % [
				person.display_name, heir.display_name])


## Mati dan bangkit wajah baru. Reputasi, relasi, gelar, rumah,
## dan barang tertinggal di person lama. Jiwa pindah person baru
## yang lemah, saksi kemunculannya curiga.
func die_and_respawn(cause: String) -> String:
	var old = state.player()
	if old == null or not old.alive:
		return ""
	old.alive = false
	old.health = 0.0
	old.death_day = state.day
	e.followers.on_death(old)
	e.promises.on_death(old)
	state.deaths += 1
	var old_rep = state.reputation.get("warga:" + str(old.person_id),
		[0, 0, 0, 0])
	state.add_chronicle("kematian",
		"%s mati, %s. Barang tertinggal di mayatnya." % [
			old.display_name, cause])
	# Reaksi sosial dasar dari reputasi tokoh lama.
	if float(old_rep[2]) > 8.0:
		state.trust_by_village[old.village] = clampf(
			float(state.trust_by_village[old.village]) - 5.0, 0.0, 100.0)
		state.emit("death", "Warga berduka atas kematian %s." % old.display_name)
	elif float(old_rep[0]) > 8.0:
		state.emit("death", "Sebagian warga lega %s mati." % old.display_name)
	else:
		state.emit("death", "%s mati. Desa membicarakannya." % old.display_name)
	var fresh = Person.new()
	fresh.person_id = state.next_person_id
	state.next_person_id += 1
	fresh.display_name = "Orang Asing"
	fresh.village = old.village
	fresh.job = "pendatang"
	# Jarak aman minimum dari bahaya, ke arah pusat desa, tanpa
	# jadi teleport kabur jauh.
	var center = Geo.VILLAGE_A if old.village == "A" else Geo.VILLAGE_B
	var dir = (center - old.pos)
	dir = dir.normalized() if dir.length() > 0.01 else Vector2(1, 0)
	fresh.pos = old.pos + dir * 6.0
	# Cari tanah aman terdekat ke arah desa, maksimal 24 unit.
	var step = 6.0
	while state.world.height_at(fresh.pos.x, fresh.pos.y) < 0.35 \
			and step < 24.0:
		step += 2.0
		fresh.pos = old.pos + dir * step
	fresh.target = fresh.pos
	fresh.health = 45.0
	fresh.hunger = 60.0
	fresh.fatigue = 70.0
	fresh.food = 0
	fresh.wood = 0
	state.persons.append(fresh)
	state.player_person_id = fresh.person_id
	for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
		state.reputation[faction + ":" + str(fresh.person_id)] = \
			[0.0, 0.0, 0.0, 0.0]
	state.witness(fresh.pos, "curiga", fresh.person_id, -1.5,
		"Orang asing muncul persis sesudah kematian %s." % old.display_name)
	return "Kamu mati. Bangkit wajah baru, lemah, tidak dikenal siapa pun."
