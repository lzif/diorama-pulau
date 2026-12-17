extends RefCounted
## Ekonomi, ketegangan, ambisi, rumor, ingatan, mayat dan rumah.
## Modul aturan yang dipanggil SimEngine. State dibagi, bukan disalin.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


## Surplus dan defisit memaksa dagang atau iri antar desa.
func _trade_between_villages() -> void:
	var a = float(state.field_by_village["A"])
	var b = float(state.field_by_village["B"])
	if a > 70.0 and b < 35.0:
		state.field_by_village["A"] = a - 8.0
		state.field_by_village["B"] = b + 8.0
		state.wood_by_village["A"] = clampf(
			float(state.wood_by_village["A"]) + 4.0, 0.0, 80.0)
		state.emit("trade", "Desa A mengirim pangan ke B, dibayar kayu.")
	elif b > 70.0 and a < 35.0:
		state.field_by_village["B"] = b - 8.0
		state.field_by_village["A"] = a + 8.0
		state.wood_by_village["B"] = clampf(
			float(state.wood_by_village["B"]) + 4.0, 0.0, 80.0)
		state.emit("trade", "Desa B mengirim pangan ke A, dibayar kayu.")
	elif a > 85.0 and b < 25.0:
		state.trust_by_village["B"] = clampf(
			float(state.trust_by_village["B"]) - 3.0, 0.0, 100.0)
		state.emit("envy", "Desa B iri melihat lumbung A penuh.")


func _start_tension(village: String) -> void:
	state.tension_food = true
	state.tension_village = village
	state.tension_started_day = state.day
	state.tension_help = 0
	state.tension_exploit = 0
	state.tension_resolution = ""
	state.emit("tension",
		"Lumbung desa %s menipis, kepala desa mencari bantuan." % village)
	state.add_chronicle("ketegangan",
		"Kekurangan pangan mulai di desa %s." % village)


func _resolve_tension(how: String) -> void:
	var v = state.tension_village
	state.tension_food = false
	state.tension_resolution = how
	if how == "bantu":
		state.field_by_village[v] = clampf(
			float(state.field_by_village[v]) + 18.0, 0.0, 120.0)
		state.add_reputation("keluarga-kepala-desa",
			state.player_person_id, 0, 6.0, 4.0, -3.0)
		state.add_chronicle("ketegangan",
			"Kekurangan pangan desa %s selesai dibantu pendatang." % v)
		state.emit("tension", "Desa %s kenyang lagi berkat bantuanmu." % v)
	elif how == "manfaatkan":
		state.field_by_village[v] = maxf(0.0,
			float(state.field_by_village[v]) - 6.0)
		state.add_reputation("warga", state.player_person_id,
			5.0, -4.0, -4.0, 4.0)
		state.add_chronicle("ketegangan",
			"Pendatang memanfaatkan kekurangan pangan desa %s." % v)
		state.emit("tension",
			"Desa %s ingat siapa yang mengambil untung saat lapar." % v)
	else:
		state.trust_by_village[v] = clampf(
			float(state.trust_by_village[v]) - 8.0, 0.0, 100.0)
		for person in state.persons:
			if person.village == v and person.person_id != state.player_person_id:
				person.hunger = clampf(person.hunger + 18.0, 0.0, 100.0)
		state.add_chronicle("ketegangan",
			"Desa %s menyelesaikan kekurangan pangan sendiri, pahit." % v)
		state.emit("tension",
			"Desa %s bertahan sendiri tanpa bantuanmu." % v)


func _tension_daily() -> void:
	if not state.tension_food:
		for v in ["A", "B"]:
			if float(state.field_by_village[v]) < 22.0:
				_start_tension(v)
				break
		return
	if state.tension_help >= 3:
		_resolve_tension("bantu")
	elif state.tension_exploit >= 3:
		_resolve_tension("manfaatkan")
	elif state.day - state.tension_started_day >= 3:
		_resolve_tension("abaikan")


## Warga ambisius merebut posisi saat pemegangnya lemah.
func _ambition_daily() -> void:
	for person in state.persons:
		if person.person_id == state.player_person_id or not person.alive:
			continue
		if person.ambition < 0.78 or person.job in \
				["kepala desa", "pendeta", "tukang bengkel"]:
			continue
		var v = person.village
		var weak = (state.tension_food and state.tension_village == v) \
			or float(state.trust_by_village[v]) < 35.0 \
			or not bool(state.workshop_by_village[v])
		if not weak or state.rng.randf() > 0.22:
			continue
		var role = "kepala desa" if state.tension_food else \
			"pendeta" if float(state.trust_by_village[v]) < 35.0 \
			else "tukang bengkel"
		for other in state.persons:
			if other.village == v and other.job == role \
					and other.person_id != person.person_id:
				other.job = "petani"
				other.faction = "warga"
				state.remember(other, "ambisi", person.person_id, -3.0,
					"%s merebut posisi %s." % [person.display_name, role])
		person.job = role
		person.faction = "kuil" if role == "pendeta" else \
			"bengkel" if role == "tukang bengkel" \
			else "keluarga-kepala-desa"
		state.add_chronicle("ambisi",
			"%s merebut posisi %s desa %s." % [person.display_name, role, v])
		state.emit("ambition", "%s sekarang %s desa %s." % [
			person.display_name, role, v], person.person_id, person.pos)
		return


## Mayat dijarah warga, rumah tokoh mati jadi rebutan.
func _corpse_and_house_daily() -> void:
	# Mayat lama yang barangnya habis dikubur, person dibersihkan
	# supaya daftar tidak tumbuh tanpa batas.
	var kept: Array = []
	for person in state.persons:
		if not person.alive and person.food <= 0 and person.wood <= 0 \
				and state.day - person.death_day >= 2:
			continue
		kept.append(person)
	state.persons = kept
	for corpse in state.persons:
		if corpse.alive or (corpse.food <= 0 and corpse.wood <= 0):
			continue
		for person in state.persons:
			if person.alive and person.person_id != state.player_person_id \
					and person.pos.distance_to(corpse.pos) < 12.0 \
					and state.rng.randf() < 0.4:
				if corpse.food > 0:
					corpse.food -= 1
					person.food += 1
				elif corpse.wood > 0:
					corpse.wood -= 1
					person.wood += 1
				state.emit("loot", "%s mengambil barang dari mayat %s." % [
					person.display_name, corpse.display_name])
				break
	for b in state.world.buildings:
		if b.kind != "rumah-pemain" or b.owner_person_id < 0:
			continue
		var owner = state.person_by_id(b.owner_person_id)
		if owner != null and not owner.alive and state.rng.randf() < 0.3:
			for person in state.persons:
				if person.job == "kepala desa" and person.village == b.village:
					b.owner_person_id = person.person_id
					state.add_chronicle("rumah",
						"Rumah tokoh mati diambil alih kepala desa %s." % b.village)
					state.emit("house",
						"Kepala desa mengambil alih rumah tokoh mati.")
					break


## Ingatan memudar tiap hari. Yang kecil hilang, yang kuat bertahan
## lebih lama, tetap maksimal 8 terkuat per warga.
func _memory_decay_daily() -> void:
	for person in state.persons:
		var kept: Array = []
		for m in person.memories:
			m["strength"] = float(m["strength"]) * 0.82
			if absf(float(m["strength"])) >= 0.35:
				kept.append(m)
		kept.sort_custom(func(a, b):
			return absf(float(a["strength"])) > absf(float(b["strength"])))
		while kept.size() > 8:
			kept.pop_back()
		person.memories = kept


## Rumor menyebar dari saksi ke warga desa yang sama yang belum tahu,
## sebagai ingatan jenis rumor dengan distorsi. Inilah yang membuat
## Luruskan bisa dipakai alami, bukan hanya ingatan tanaman uji.
func _rumor_daily() -> void:
	# Rumor menua dan mati. Kekuatan sumber decay tiap hari dan entri
	# dibuang sesudah seminggu atau saat sudah terlalu lemah, supaya
	# satu kejadian tidak menyebar selamanya mengalahkan decay ingatan.
	var alive_rumors: Array = []
	for rumor in state.rumors:
		rumor["strength"] = float(rumor.get("strength", 0.0)) * 0.72
		if state.day - int(rumor.get("day", state.day)) < 7 \
				and absf(float(rumor["strength"])) >= 0.6:
			alive_rumors.append(rumor)
	state.rumors = alive_rumors
	for rumor in state.rumors:
		var subject = int(rumor.get("subject", -1))
		var village = String(rumor.get("village", "A"))
		var text = String(rumor.get("text", ""))
		var spread = 0
		for person in state.persons:
			if spread >= 2:
				break
			if not person.alive or person.person_id == subject \
					or person.person_id == state.player_person_id \
					or person.village != village:
				continue
			# Sudah pernah dengar atau sudah diluruskan: jangan sebar
			# ulang walau ingatan rumornya sudah decay hilang.
			if person.person_id in rumor.get("heard_by", []) \
					or person.person_id in rumor.get("clarified_by", []):
				continue
			var knows = false
			for m in person.memories:
				if int(m.get("rumor_id", -1)) >= 0 \
						and int(m.get("rumor_id", -1)) \
						== int(rumor.get("rumor_id", -2)):
					knows = true
					break
				if int(m.get("actor", -1)) == subject and (
						String(m.get("kind", "")) == "rumor"
						or String(m.get("text", "")) == text):
					knows = true
					break
			if knows:
				continue
			var distorted = text if text.begins_with("Kata orang") \
				else "Kata orang, " + text.substr(0, 1).to_lower() \
					+ text.substr(1)
			state.remember(person, "rumor", subject,
				float(rumor.get("strength", 0.0)) * 0.8, distorted,
				int(rumor.get("rumor_id", -1)), "rumor",
				String(rumor.get("kind", "")))
			var heard: Array = rumor.get("heard_by", [])
			heard.append(person.person_id)
			rumor["heard_by"] = heard
			spread += 1
