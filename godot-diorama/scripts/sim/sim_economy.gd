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


## Ambang stok tipis yang sama untuk ketegangan, pilih kasih
## jatah, dan kelas isi lapak. Satu angka, tiga pembaca.
const THIN_STOCK := 22.0
const LUNCH_MINUTE := 765
const MARKET_LOW := 35.0
const MARKET_WOOD_CAP := 80.0
const SHIPMENT_FOOD := 8.0
const SHIPMENT_WOOD := 4.0


## Satu transaksi makan dari lumbung: stok lokal turun 0,36,
## lapar turun 42, tas tidak berubah. Dipakai kebutuhan warga,
## badan pemain, dan mangkuk pertama supaya debitnya identik.
func eat_from_granary(person, village: String = "") -> bool:
	var v = village if village != "" else person.village
	if float(state.field_by_village[v]) <= 1.0:
		return false
	state.field_by_village[v] = float(state.field_by_village[v]) - 0.36
	person.hunger = clampf(person.hunger - 42.0, 0.0, 100.0)
	person.activity = "makan"
	return true


## Mangkuk pertama jam 12.45 per desa. Penjaga lumbung yang
## hadir memilih satu penerima: stok tipis mendahulukan keluarga,
## stok cukup memilih yang paling lapar. Tanpa undian, tanpa
## reputasi, tanpa ingatan beri. Hari ditandai juga saat kosong
## supaya jam debug yang dimundurkan tidak mengulang keputusan.
func lunch_check() -> void:
	if int(state.minute_of_day) != LUNCH_MINUTE:
		return
	for v in ["A", "B"]:
		var existing: Dictionary = state.lunch_by_village.get(v, {})
		if int(existing.get("day", -1)) == state.day:
			continue
		state.lunch_by_village[v] = {"day": state.day,
			"keeper_id": -1, "recipient_id": -1,
			"skipped_id": -1, "favor": false}
		var stock = float(state.field_by_village[v])
		if stock <= 1.0:
			continue
		var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
		var keeper = null
		for person in state.persons:
			if not person.alive \
					or person.person_id == state.player_person_id \
					or person.village != v \
					or person.job != "penjaga lumbung" \
					or state.tick_count < person.busy_until_tick \
					or person.pos.distance_to(center) > 7.0:
				continue
			if keeper == null or person.person_id < keeper.person_id:
				keeper = person
		if keeper == null:
			continue
		var candidates: Array = []
		for person in state.persons:
			if not person.alive \
					or person.person_id == state.player_person_id \
					or person.person_id == keeper.person_id \
					or person.village != v \
					or state.tick_count < person.busy_until_tick \
					or person.food > 0 or person.hunger < 55.0 \
					or person.pos.distance_to(center) > 7.0 \
					or person.pos.distance_to(keeper.pos) > 5.2:
				continue
			candidates.append(person)
		if candidates.is_empty():
			continue
		candidates.sort_custom(func(a, b):
			if a.hunger != b.hunger:
				return a.hunger > b.hunger
			return a.person_id < b.person_id)
		var recipient = candidates[0]
		if stock < THIN_STOCK and keeper.family_id > 0:
			for person in candidates:
				if person.family_id == keeper.family_id:
					recipient = person
					break
		var skipped = candidates[0] if candidates[0] != recipient \
			and candidates[0].hunger > recipient.hunger else null
		# Pilih kasih hanya kalau benar ada yang disalip. Keluarga yang
		# memang paling lapar bukan nepotisme, dialog tidak boleh ngarang.
		var favor := skipped != null
		if not eat_from_granary(recipient):
			continue
		state.lunch_by_village[v] = {"day": state.day,
			"keeper_id": keeper.person_id,
			"recipient_id": recipient.person_id,
			"skipped_id": skipped.person_id if skipped != null else -1,
			"favor": favor}
		if favor and skipped != null:
			state.add_chronicle("jatah",
				"Di desa %s, %s mendahulukan %s saat stok tipis, %s masih antre." % [
					v, keeper.display_name, recipient.display_name,
					skipped.display_name])
		if not state.player_sleeping and not state.catchup_mode:
			state.emit("jatah",
				"%s menyodorkan mangkuk pertama ke %s." % [
					keeper.display_name, recipient.display_name],
				recipient.person_id, recipient.pos, v)


## Sekali tiap pergantian hari, sebelum pemeriksaan krisis.
## Desa yang kekurangan boleh memakai kayu terakhir untuk makan.
func _trade_between_villages() -> void:
	var a := float(state.field_by_village["A"])
	var b := float(state.field_by_village["B"])
	var seller := "A" if a > b else "B"
	var buyer := "B" if seller == "A" else "A"
	var surplus := maxf(a, b)
	var stock := minf(a, b)
	if surplus <= 70.0 or stock >= MARKET_LOW:
		return
	var unpaid := float(state.wood_by_village[buyer]) < SHIPMENT_WOOD
	var full := float(state.wood_by_village[seller]) + SHIPMENT_WOOD > MARKET_WOOD_CAP
	if unpaid or full:
		if unpaid and surplus > 85.0 and stock < 25.0:
			state.trust_by_village[buyer] = maxf(0.0,
				float(state.trust_by_village[buyer]) - 3.0)
			state.emit("envy",
				"Desa %s tak mampu bayar. Warga iri melihat lumbung %s." % [buyer, seller])
		if stock < THIN_STOCK:
			var reason := "kayu desa %s kurang" % buyer if unpaid \
				else "gudang kayu desa %s sesak" % seller
			_note_trade("Pangan untuk desa %s tertahan, %s." % [buyer, reason])
		return
	state.field_by_village[seller] -= SHIPMENT_FOOD
	state.field_by_village[buyer] += SHIPMENT_FOOD
	state.wood_by_village[buyer] -= SHIPMENT_WOOD
	state.wood_by_village[seller] += SHIPMENT_WOOD
	var message := "Desa %s mengirim %d pangan ke %s, dibayar %d kayu." % [
		seller, SHIPMENT_FOOD, buyer, SHIPMENT_WOOD]
	state.emit("trade", message)
	if stock < THIN_STOCK and stock + SHIPMENT_FOOD >= THIN_STOCK:
		_note_trade(message + " Stok %s kembali aman." % buyer)


## Cukup satu kabar yang sama selama tiga hari masa krisis.
func _note_trade(message: String) -> void:
	for entry in state.chronicle:
		if entry.get("kind") == "dagang" and entry.get("text") == message \
				and state.day - int(entry.get("day", -3)) < 3:
			return
	state.add_chronicle("dagang", message)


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
			if float(state.field_by_village[v]) < THIN_STOCK:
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
