extends RefCounted
## Keadaan simulasi Fase 1a. Semua reputasi dan relasi keyed person_id.

const Person = preload("res://scripts/sim/person.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")
const SimEvent = preload("res://scripts/sim/sim_event.gd")
const Geo = preload("res://scripts/geo.gd")

const PromiseRecord = preload("res://scripts/sim/promise_record.gd")

const SCHEMA_VERSION = 10
const GIFT_RADIUS := 10.0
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
var temple_trust: float:
	get: return float(trust_by_village.get("A", 0.0))
	set(v): trust_by_village["A"] = v
## Batu bara dan status bengkel per desa. coal dan workshop_running
## di bawah adalah alias desa A untuk HUD dan uji lama.
var coal_by_village: Dictionary = {"A": 18.0, "B": 12.0}
var workshop_by_village: Dictionary = {"A": true, "B": true}
var coal: float:
	get: return float(coal_by_village.get("A", 0.0))
	set(v): coal_by_village["A"] = v
var workshop_running: bool:
	get: return bool(workshop_by_village.get("A", false))
	set(v): workshop_by_village["A"] = v
## Ekonomi empat aliran per desa: pangan, kayu, batu bara,
## kepercayaan. field_food dan temple_trust alias desa A.
## Stok awal A lebih besar dari B sesuai ukuran desa. Dengan
## inflow fix round 0.3.1 stok penutupan festival alami ada di
## sekitar ambang, bukan mentok cap.
var field_by_village: Dictionary = {"A": 68.0, "B": 40.0}
var wood_by_village: Dictionary = {"A": 24.0, "B": 18.0}
var trust_by_village: Dictionary = {"A": 55.0, "B": 48.0}
var field_food: float:
	get: return float(field_by_village.get("A", 0.0))
	set(v): field_by_village["A"] = v
var tension_food: bool = false
var tension_village: String = "A"
var tension_started_day: int = 0
var tension_help: int = 0
var tension_exploit: int = 0
var tension_resolution: String = ""
var creature_last_day: int = 0
var reputation: Dictionary = {}
# Satu perubahan terakhir per faksi dan pelaku, setelah pembatasan nilai.
var reputation_changes: Dictionary = {}
var relations: Dictionary = {}
var events: Array = []
var tick_count: int = 0
## Cooldown kata kerja per target: kunci aksi:target ke tick_count
## saat aksi boleh diulang. Mencegah spam menghasilkan sumber daya.
var action_cooldowns: Dictionary = {}
## Selama catch-up badan pemain tidak dihukum kebutuhan.
var catchup_mode: bool = false
## Selama tidur pemain, lapar naik lebih lambat dan lelah turun.
var player_sleeping: bool = false
## Rumor sederhana Fase 1b, distorsi penuh Fase 2.
var rumors: Array = []
## Fase 8: ID sumber rumor berikutnya. Sumber dan salinan ingatan
## membawa rumor_id serta origin_kind langsung atau rumor, supaya
## jawaban tuduhan menyasar tepat satu kejadian.
var next_rumor_id: int = 1
## Pompa uap per desa, kata kerja sandbox irisan pertama.
var pump_by_village: Dictionary = {"A": false, "B": false}
var next_building_id: int = 10000
## Gelar dari ambang reputasi faksi dan kronik pulau.
var titles: Array = []
var chronicle: Array = []
var next_person_id: int = 1000
var deaths: int = 0
## Person lama yang klaim identitasnya sudah diterima sekali.
## Penerimaan berikutnya hanya mengukuhkan, tanpa reputasi baru.
var claimed_old_person_ids: Array = []
## Satu wajah baru hanya boleh menerima satu klaim identitas total,
## kunci person_id pengaku ke person_id tokoh lama. Tanpa ini wajah
## baru bisa mengaku sebagai banyak tokoh mati dan menumpuk reputasi.
var claimed_identity_by: Dictionary = {}
## Fase 6a: kepercayaan sebagai mata uang magic.
var belief_by_village: Dictionary = {"A": 40.0, "B": 35.0}
var dependence: float = 0.0
var last_ritual_day: int = -10
## Fase 6c: makhluk kuno sebagai cuaca hidup.
## True kalau save yang ada tidak boleh ditimpa autosave, misalnya
## versi skema lebih baru dari aplikasi ini. Runtime saja, tidak
## ikut tersimpan. Diisi main dari status load SaveManager.
var save_blocked: bool = false
## Fase 9: record festival panen per desa, kunci A dan B.
var festival_by_village: Dictionary = {}
## Fase 10: hari layanan Sembuh murid terakhir per desa.
var heal_service_day: Dictionary = {"A": -1, "B": -1}
var creature_health: float = 300.0
var creature_mood: float = 0.0
var creature_alive: bool = true
## Sorotan 0 gerak, 1 upah, 2 pasar, 3 dunia, 4 sosial, 5 sejarah,
## 99 selesai atau diabaikan. Save lama tanpa field ini dianggap
## selesai supaya tutorial tidak berulang saat resume.
var onboarding_stage: int = 99
## Warga penyapa onboarding dan milestone yang sudah selesai.
## Urutan bebas: bantu dulu atau makan dulu tetap tercatat,
## panduan menunjuk milestone pertama yang belum selesai.
var greeter_person_id: int = -1
var onboarding_done: Dictionary = {}
## Hasil pembagian mangkuk pertama 12.45 terakhir per desa:
## {A: {day, keeper_id, recipient_id, skipped_id, favor}}.
## Field opsional skema v9, save lama tanpa field tetap terbaca.
var lunch_by_village: Dictionary = {}
## Satu janji aktif; hasil disimpan di kronik, terikat wajah lama.
var food_promise: PromiseRecord = null


static func create(occupied: Array, seed_v: int = 16122026,
		world_v: RefCounted = null) -> RefCounted:
	var s = load("res://scripts/sim/sim_state.gd").new()
	s.seed_value = seed_v
	s.rng.seed = seed_v
	if world_v != null:
		s.world = world_v
	s.world.load_footprints(occupied)
	s._create_people()
	s.onboarding_stage = 0
	return s


## Pulihkan keadaan dari save. Record bangunan dicocokkan ke footprint
## view berdasarkan id DAN jenis, bukan jumlah. Save v1 yang belum
## punya person dibuatkan person dari footprint, lalu seed, hari,
## menit, posisi pemain, dan kuasa lama ditimpakan.
static func restore(saved: Dictionary, occupied: Array,
		world_v: RefCounted = null) -> RefCounted:
	if saved.is_empty() or saved.get("persons", []).is_empty():
		var seed_v = int(saved.get("seed", 16122026))
		var s = create(occupied, seed_v, world_v)
		if not saved.is_empty():
			s.day = int(saved.get("day", 1))
			s.minute_of_day = float(saved.get("minute", 420.0))
			s.temple_trust = float(saved.get("temple_trust", 55.0))
			s.coal = float(saved.get("coal", 18.0))
			s.reputation = saved.get("reputation", s.reputation)
			s.relations = saved.get("relations", {})
			s.tick_count = int(saved.get("tick_count", 0))
			if saved.has("player_x") and saved.has("player_z"):
				var me = s.player()
				me.pos = Vector2(float(saved["player_x"]),
					float(saved["player_z"]))
				me.target = me.pos
			s.world.apply_height_deltas(
				saved.get("height_deltas", {}))
		return s
	var s = from_dict(saved, world_v)
	# Record lama dipisahkan dari pembangunan footprint. Dulu objek
	# dunia bersama view dipakai lagi sebagai fresh_world, lalu
	# load_footprints mengosongkan buildings yang sama dengan record
	# save, jadi struktur dinamis hilang dan pemilik serta kondisi
	# bangunan statis ke-reset tiap aplikasi dibuka lagi.
	var saved_records: Array = s.world.buildings.duplicate()
	var fresh_world = WorldData.new()
	fresh_world.load_footprints(occupied)
	var saved_by_id: Dictionary = {}
	for b in saved_records:
		saved_by_id[b.building_id] = b
	for fb in fresh_world.buildings:
		var sb = saved_by_id.get(fb.building_id, null)
		if sb != null and sb.kind == fb.kind:
			fb.owner_person_id = sb.owner_person_id
			fb.condition = sb.condition
	# Struktur sandbox dinamis tidak ada di footprint view awal,
	# mereka dibawa dari save apa adanya.
	var fresh_ids: Dictionary = {}
	for fb in fresh_world.buildings:
		fresh_ids[fb.building_id] = true
	for sb in saved_records:
		if not fresh_ids.has(sb.building_id) and sb.kind in \
				["jalan", "jembatan", "lentera", "pagar", "peti", "pohon-tanam", "rumah-pemain", "alat", "gudang", "menara", "tembok", "mesin", "tambang"]:
			fresh_world.buildings.append(sb)
	s.world.buildings = fresh_world.buildings
	s.world.apply_height_deltas(saved.get("height_deltas", {}))
	# Alamat v9 lama dicek sesudah pencocokan bangunan: warga
	# hidup hanya boleh menunjuk rumah utuh sedesa. Alamat ke
	# puing, bangunan lain, desa lain, atau ID hilang dicabut.
	# Referensi historis tokoh mati dan pemain tidak disentuh.
	for person in s.persons:
		if not person.alive \
				or person.person_id == s.player_person_id \
				or person.home_building_id < 0:
			continue
		var home = s.building_by_id(person.home_building_id)
		if home == null or home.condition <= 0.0 \
				or home.kind not in ["rumah", "rumah-pemain"] \
				or home.village != person.village:
			person.home_building_id = -1
	# Kombinasi lama pompa hidup dengan sumur atau ladang roboh
	# dipadamkan saat load, tanpa penagihan balik.
	for v in ["A", "B"]:
		if bool(s.pump_by_village.get(v, false)) \
				and not s.world.irrigation_ready(v):
			s.pump_by_village[v] = false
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
	_add_villagers(NAMES_B, "B", Geo.VILLAGE_B, houses_b, false, 200)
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
		if i == 0:
			p.job = "kepala desa"
		p.faction = "kuil" if p.job == "pendeta" else \
			"bengkel" if p.job == "tukang bengkel" else \
			"keluarga-kepala-desa" if p.job == "kepala desa" else "warga"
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
		at: Vector2 = Vector2.ZERO, variant: String = "") -> void:
	events.append(SimEvent.make(kind, message, pid, at, variant))
	if events.size() > 60:
		events.pop_front()


## Catat ingatan ke seorang warga, dibatasi 8 terkuat.
## origin_kind membedakan melihat sendiri dan dengar kabar.
## event_kind mencatat jenis kejadian asal salinan rumor.
func remember(person, kind: String, actor_id: int, strength: float,
		text: String, rumor_id: int = -1,
		origin_kind: String = "langsung", event_kind: String = "") -> Dictionary:
	var memory := {"kind": kind, "actor": actor_id,
		"strength": strength, "day": day, "text": text,
		"rumor_id": rumor_id, "origin_kind": origin_kind,
		"event_kind": event_kind}
	person.memories.append(memory)
	person.memories.sort_custom(func(a, b):
		return absf(float(a["strength"])) > absf(float(b["strength"])))
	while person.memories.size() > 8:
		person.memories.pop_back()
	return memory


## Skor ingatan warga tentang aktor, positif baik negatif buruk.
func memory_score(person, actor_id: int) -> float:
	var total = 0.0
	for m in person.memories:
		if int(m.get("actor", -1)) == actor_id:
			total += float(m.get("strength", 0.0))
	return total


func strongest_memory(person, actor_id: int) -> Dictionary:
	var best: Dictionary = {}
	for m in person.memories:
		if int(m.get("actor", -1)) == actor_id and (best.is_empty()
				or absf(float(m["strength"])) > absf(float(best["strength"]))):
			best = m
	return best


## Saksi di sekitar titik mengingat perbuatan, dan rumor lahir.
func witness(pos: Vector2, kind: String, actor_id: int,
		strength: float, text: String, radius: float = 14.0,
		exclude_id: int = -1, owner_id: int = -1, item := "") -> int:
	# Bangun dan hancurkan berulang tidak membanjiri ingatan saksi.
	if kind in ["bangun", "hancurkan"]:
		var key = "witness:" + kind + ":" + str(actor_id)
		if tick_count < int(action_cooldowns.get(key, -1)):
			return 0
		action_cooldowns[key] = tick_count + 180
	var village = "A" if pos.distance_to(Geo.VILLAGE_A) \
		<= pos.distance_to(Geo.VILLAGE_B) else "B"
	var rumor_id = next_rumor_id
	next_rumor_id += 1
	var count = 0
	var heard_by: Array = []
	for person in persons:
		if person.person_id in [actor_id, exclude_id] or not person.alive:
			continue
		if person.pos.distance_to(pos) <= radius:
			var memory := remember(person, kind, actor_id, strength, text,
				rumor_id, "langsung", kind)
			if person.person_id == owner_id and kind == "ambil":
				memory.loss = item
			heard_by.append(person.person_id)
			count += 1
	if count > 0 and absf(strength) >= 1.5:
		# heard_by dan clarified_by membuat rumor tidak menyebar ulang
		# ke warga yang ingatannya sudah decay atau sudah diluruskan.
		rumors.append({"rumor_id": rumor_id, "kind": kind,
			"subject": actor_id, "text": text,
			"strength": strength, "day": day, "village": village,
			"heard_by": heard_by, "clarified_by": []})
		while rumors.size() > 24:
			rumors.pop_front()
	return count


func add_chronicle(kind: String, text: String) -> void:
	chronicle.append({"day": day, "minute": minute_of_day,
		"kind": kind, "text": text})
	# Ringkas per bab: simpan 80 entri terakhir, yang lama jadi
	# satu baris ringkasan supaya save tidak membengkak.
	if chronicle.size() > 80:
		var dropped = chronicle.size() - 79
		chronicle = chronicle.slice(dropped)
		chronicle.push_front({"day": day, "minute": minute_of_day,
			"kind": "ringkasan",
			"text": "Bab lama diringkas, %d peristiwa lewat." % dropped})


func has_title(faction: String, title: String, pid: int = -1) -> bool:
	for t in titles:
		if String(t.get("faction", "")) == faction \
				and String(t.get("title", "")) == title \
				and (pid < 0 or int(t.get("person_id", -1)) == pid):
			return true
	return false


## Syarat yang sama dipakai oleh simulasi dan halaman Gelar.
const TITLE_RULES := [
	{"title": "Tangan Berkah", "faction": "kuil", "axis": 1, "goal": 15},
	{"title": "Pembakar Pompa", "faction": "bengkel", "axis": 0, "goal": 15},
	{"title": "Penolong Lumbung", "faction": "keluarga-kepala-desa", "axis": 1, "goal": 15},
	{"title": "Tetangga Baik", "faction": "warga", "axis": 2, "goal": 15},
	{"title": "Teror Desa", "faction": "warga", "axis": 0, "goal": 20},
]
const MIRACLE_THRESHOLD := 75


func _check_titles(faction: String, pid: int, v: Array) -> void:
	for rule in TITLE_RULES:
		if faction != rule.faction or float(v[rule.axis]) < rule.goal:
			continue
		var title: String = rule.title
		if not has_title(faction, title, pid):
			titles.append({"faction": faction, "title": title,
				"person_id": pid, "day": day})
			var holder = person_by_id(pid)
			add_chronicle("gelar", "%s memanggil %s %s." % [faction,
				holder.display_name if holder != null else "pendatang",
				title])
			emit("title", "Gelar baru dari %s: %s" % [faction, title], pid, Vector2.ZERO, title)


func add_reputation(faction: String, pid: int, fear: float, respect: float,
		love: float, debt: float, cause: String = "") -> void:
	var key = faction + ":" + str(pid)
	var v: Array = reputation.get(key, [0.0, 0.0, 0.0, 0.0])
	var delta := [fear, respect, love, debt]
	for i in 4:
		var before := float(v[i])
		v[i] = clampf(before + delta[i], -100.0, 100.0)
		delta[i] = v[i] - before
	if delta.any(func(n): return n != 0):
		if cause.is_empty():
			reputation_changes.erase(key)
		else:
			reputation_changes[key] = {"day": day, "cause": cause, "delta": delta}
	reputation[key] = v
	_check_titles(faction, pid, v)


func reputation_text(pid: int) -> String:
	var lines: Array[String] = []
	for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
		var v: Array = reputation.get(faction + ":" + str(pid), [0, 0, 0, 0])
		lines.append("%s takut %.0f hormat %.0f sayang %.0f utang %.0f" % [
			faction, v[0], v[1], v[2], v[3]])
	for t in titles:
		if int(t.get("person_id", -1)) == pid:
			lines.append("Gelar %s: %s" % [t["faction"], t["title"]])
	return "\n".join(lines)


func season() -> String:
	return ["semi", "panas", "gugur", "dingin"][((day - 1) / 7) % 4]


func clock_text() -> String:
	var m = int(minute_of_day) % 1440
	return "Hari %d %s %02d:%02d" % [day, season(), m / 60, m % 60]


func to_dict(saved_unix: int) -> Dictionary:
	var people: Array = []
	for p in persons:
		people.append(p.to_dict())
	var buildings: Array = []
	for b in world.buildings:
		buildings.append(b.to_dict())
	return {
		"schema_version": SCHEMA_VERSION, "seed": seed_value,
		# RNG state 64 bit disimpan sebagai string, JSON number adalah
		# double dan merusak bit bawah state.
		"rng_state": str(rng.state), "day": day, "minute": minute_of_day,
		"player_person_id": player_person_id, "persons": people,
		"buildings": buildings, "temple_trust": temple_trust,
		"coal": coal, "workshop_running": workshop_running,
		"coal_by_village": coal_by_village,
		"workshop_by_village": workshop_by_village,
		"height_deltas": world.height_deltas(),
		"action_cooldowns": action_cooldowns, "rumors": rumors,
		"next_rumor_id": next_rumor_id,
		"festival": _festival_to_dict(),
		"heal_service_day": heal_service_day,
		"pump_by_village": pump_by_village,
		"next_building_id": next_building_id, "titles": titles, "next_person_id": next_person_id,
		"deaths": deaths,
		"claimed_old_person_ids": claimed_old_person_ids,
		"claimed_identity_by": claimed_identity_by, "belief_by_village": belief_by_village,
		"dependence": dependence, "last_ritual_day": last_ritual_day,
		"creature_health": creature_health,
		"creature_mood": creature_mood,
		"creature_alive": creature_alive,
		"onboarding_stage": onboarding_stage,
		"greeter_person_id": greeter_person_id,
		"onboarding_done": onboarding_done,
		"lunch_by_village": lunch_by_village,
		"food_promise": food_promise.to_dict() if food_promise != null else {},
		"chronicle": chronicle,
				"field_food": field_food, "tension_food": tension_food,
		"field_by_village": field_by_village,
		"wood_by_village": wood_by_village,
		"trust_by_village": trust_by_village,
		"tension_village": tension_village,
		"tension_started_day": tension_started_day,
		"tension_help": tension_help,
		"tension_exploit": tension_exploit,
		"tension_resolution": tension_resolution,
		"creature_last_day": creature_last_day,
		"reputation": reputation, "relations": relations,
		"reputation_changes": reputation_changes,
		"tick_count": tick_count, "saved_unix": saved_unix,
	}


func _festival_to_dict() -> Dictionary:
	var out: Dictionary = {}
	for v in festival_by_village.keys():
		out[v] = festival_by_village[v].to_dict()
	return out


static func from_dict(d: Dictionary,
		world_v: RefCounted = null) -> RefCounted:
	var s = load("res://scripts/sim/sim_state.gd").new()
	if world_v != null:
		s.world = world_v
	s.seed_value = int(d.get("seed", 16122026))
	s.rng.seed = s.seed_value
	if d.has("rng_state"):
		# String sejak v1.3, angka untuk save lama.
		s.rng.state = int(str(d["rng_state"]))
	s.day = int(d.get("day", 1))
	s.minute_of_day = float(d.get("minute", 420.0))
	s.player_person_id = int(d.get("player_person_id", 1))
	s.temple_trust = float(d.get("temple_trust", 55.0))
	s.coal = float(d.get("coal", 18.0))
	s.workshop_running = bool(d.get("workshop_running", true))
	if d.has("coal_by_village"):
		for v in ["A", "B"]:
			s.coal_by_village[v] = float(
				d["coal_by_village"].get(v, s.coal_by_village[v]))
	if d.has("workshop_by_village"):
		for v in ["A", "B"]:
			s.workshop_by_village[v] = bool(
				d["workshop_by_village"].get(v, true))
	s.action_cooldowns = d.get("action_cooldowns", {})
	s.rumors = d.get("rumors", [])
	s.next_rumor_id = int(d.get("next_rumor_id", 1))
	for rumor in s.rumors:
		s.next_rumor_id = maxi(s.next_rumor_id,
			int(rumor.get("rumor_id", 0)) + 1)
	s.titles = d.get("titles", [])
	s.next_person_id = int(d.get("next_person_id", 1000))
	s.deaths = int(d.get("deaths", 0))
	s.claimed_old_person_ids = d.get("claimed_old_person_ids", [])
	s.claimed_identity_by = d.get("claimed_identity_by", {})
	if s.claimed_identity_by.is_empty() \
			and not s.claimed_old_person_ids.is_empty():
		# Save v2.1 belum punya penanda per wajah. Wajah pemain saat ini
		# dianggap sudah memakai satu klaimnya, supaya farming identitas
		# tidak terbuka lagi lewat save lama.
		s.claimed_identity_by[str(s.player_person_id)] = \
			int(s.claimed_old_person_ids[0])
	if d.has("belief_by_village"):
		for v in ["A", "B"]:
			s.belief_by_village[v] = float(d["belief_by_village"].get(v, 40.0))
	s.dependence = float(d.get("dependence", 0.0))
	s.last_ritual_day = int(d.get("last_ritual_day", -10))
	s.creature_health = float(d.get("creature_health", 300.0))
	s.creature_mood = float(d.get("creature_mood", 0.0))
	s.creature_alive = bool(d.get("creature_alive", true))
	s.onboarding_stage = int(d.get("onboarding_stage", 99))
	s.greeter_person_id = int(d.get("greeter_person_id", -1))
	s.onboarding_done = d.get("onboarding_done", {}).duplicate()
	# Tahap lama tanpa daftar keberhasilan mengikuti urutan tetap.
	if s.onboarding_done.is_empty() and s.onboarding_stage in [1, 2, 3]:
		for i in s.onboarding_stage:
			s.onboarding_done[["bicara", "bantu", "makan"][i]] = true
	if d.get("lunch_by_village", null) is Dictionary:
		for v in ["A", "B"]:
			var rec = d["lunch_by_village"].get(v, null)
			if rec is Dictionary:
				s.lunch_by_village[v] = {
					"day": int(rec.get("day", -1)),
					"keeper_id": int(rec.get("keeper_id", -1)),
					"recipient_id": int(rec.get("recipient_id", -1)),
					"skipped_id": int(rec.get("skipped_id", -1)),
					"favor": bool(rec.get("favor", false))}
	if not d.get("food_promise", {}).is_empty():
		s.food_promise = PromiseRecord.from_dict(d["food_promise"])
	s.chronicle = d.get("chronicle", [])
	if d.has("heal_service_day"):
		for v in ["A", "B"]:
			s.heal_service_day[v] = int(
				d["heal_service_day"].get(v, -1))
	const FestivalRecord = preload("res://scripts/sim/festival_record.gd")
	for v in d.get("festival", {}).keys():
		s.festival_by_village[v] = FestivalRecord.from_dict(
			d["festival"][v])
	s.next_building_id = int(d.get("next_building_id", 10000))
	if d.has("pump_by_village"):
		for v in ["A", "B"]:
			s.pump_by_village[v] = bool(d["pump_by_village"].get(v, false))
	s.field_food = float(d.get("field_food", 60.0))
	s.tension_food = bool(d.get("tension_food", false))
	for key in ["field_by_village", "wood_by_village", "trust_by_village"]:
		if d.has(key):
			for v in ["A", "B"]:
				s.get(key)[v] = float(d[key].get(v, s.get(key)[v]))
	s.tension_village = String(d.get("tension_village", "A"))
	s.tension_started_day = int(d.get("tension_started_day", 0))
	s.tension_help = int(d.get("tension_help", 0))
	s.tension_exploit = int(d.get("tension_exploit", 0))
	s.tension_resolution = String(d.get("tension_resolution", ""))
	s.creature_last_day = int(d.get("creature_last_day", 0))
	s.reputation = d.get("reputation", {})
	s.reputation_changes = d.get("reputation_changes", {})
	s.relations = d.get("relations", {})
	s.tick_count = int(d.get("tick_count", 0))
	const BuildingRecord = preload("res://scripts/sim/building_record.gd")
	s.world.buildings.clear()
	for bd in d.get("buildings", []):
		s.world.buildings.append(BuildingRecord.from_dict(bd))
	for pd in d.get("persons", []):
		s.persons.append(Person.from_dict(pd))
	s.world.apply_height_deltas(d.get("height_deltas", {}))
	# Tautan pengikut tidak sah dibuang tanpa mengembalikan
	# barang: panutan hilang, mati, diri sendiri, rantai, atau
	# melebihi tiga pengikut per panutan.
	# Potret follows_id asli: rantai A ikut B ikut C ditolak
	# utuh, bukan dilipat jadi A ikut B sesudah B dibuang.
	var follows_snapshot: Dictionary = {}
	for person in s.persons:
		follows_snapshot[person.person_id] = person.follows_id
	var follower_counts: Dictionary = {}
	for person in s.persons:
		if person.follows_id < 0:
			continue
		var leader = s.person_by_id(person.follows_id)
		var valid = leader != null and leader.alive and person.alive \
			and leader.person_id != person.person_id \
			and int(follows_snapshot.get(leader.person_id, -1)) < 0
		if valid:
			var count = int(follower_counts.get(leader.person_id, 0))
			if count >= 3:
				valid = false
			else:
				follower_counts[leader.person_id] = count + 1
		if not valid:
			person.follows_id = -1
	return s
