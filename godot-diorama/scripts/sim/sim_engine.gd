extends RefCounted
## Aturan simulasi Fase 1a. Fixed tick dalam menit game, terpisah render.

const NavGrid = preload("res://scripts/sim/nav_grid.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")
const Geo = preload("res://scripts/geo.gd")

var state: RefCounted
var nav = NavGrid.new()
var _stagger = 0


func _init(state_v: RefCounted) -> void:
	state = state_v
	nav.build(state.world)


## Satu tick = 1 menit game. Hari game 720 tick di kecepatan main
## normal diatur pemanggil, simulasi cepat memanggil tick beruntun.
func tick() -> void:
	state.tick_count += 1
	state.minute_of_day += 1.0
	if state.minute_of_day >= 1440.0:
		state.minute_of_day -= 1440.0
		state.day += 1
		_new_day()
	_stagger = (_stagger + 1) % 6
	for i in state.persons.size():
		var p = state.persons[i]
		if p.person_id == state.player_person_id or not p.alive:
			continue
		_move_person(p)
		# Kebutuhan dihitung staggered round-robin, warga jauh kasar.
		var stride = 6 if not p.coarse else 30
		if (state.tick_count + i) % stride == 0:
			_update_needs(p, float(stride))
	_player_needs()
	var me_now = state.player()
	if me_now != null and me_now.alive and me_now.health <= 0.0:
		die_and_respawn("badan tidak kuat lagi")
	_hourly_rules()


func _new_day() -> void:
	# Musim menggeser panen dan kebutuhan kayu bakar.
	var season_factor = {"semi": 1.15, "panas": 1.0,
		"gugur": 1.3, "dingin": 0.45}[state.season()]
	for v in ["A", "B"]:
		state.field_by_village[v] = clampf(
			float(state.field_by_village[v]) + 20.0 * season_factor,
			0.0, 120.0)
		state.wood_by_village[v] = clampf(
			float(state.wood_by_village[v]) + 2.0
			- (3.0 if state.season() == "dingin" else 0.0), 0.0, 80.0)
		state.trust_by_village[v] = clampf(
			float(state.trust_by_village[v])
			+ (2.0 if float(state.field_by_village[v]) > 35.0 else -4.0),
			0.0, 100.0)
	# Gerobak batu bara dari tambang tepi pulau datang tiap pagi ke
	# kedua desa. Ini aliran masuknya, konsumsi per jam di bawah.
	for v in ["A", "B"]:
		state.coal_by_village[v] = clampf(
			float(state.coal_by_village[v]) + 3.0, 0.0, 40.0)
	_steam_daily()
	_magic_daily()
	_trade_between_villages()
	_tension_daily()
	_ambition_daily()
	_corpse_and_house_daily()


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


func _hourly_rules() -> void:
	var m = int(state.minute_of_day)
	if m % 60 != 0:
		return
	for v in ["A", "B"]:
		var shop_rec = state.world.find_kind("bengkel", v)
		if shop_rec != null and shop_rec.condition <= 0.0:
			state.workshop_by_village[v] = false
			continue
		var stock = float(state.coal_by_village[v])
		if stock > 0.0:
			state.coal_by_village[v] = maxf(0.0, stock - 0.35)
			if not bool(state.workshop_by_village[v]):
				state.workshop_by_village[v] = true
				state.emit("workshop",
					"Bengkel desa %s jalan lagi, batu bara tersedia." % v)
		elif bool(state.workshop_by_village[v]):
			state.workshop_by_village[v] = false
			state.emit("workshop",
				"Bengkel desa %s berhenti, batu bara habis." % v)
	# Pompa menyala: bakar batu bara ekstra, ladang terairi.
	for v in ["A", "B"]:
		if bool(state.pump_by_village.get(v, false)):
			if float(state.coal_by_village[v]) > 0.1:
				state.coal_by_village[v] = float(state.coal_by_village[v]) - 0.1
				state.field_by_village[v] = clampf(float(state.field_by_village[v]) + 0.25, 0.0, 120.0)
			else:
				state.pump_by_village[v] = false
				state.emit("pump", "Pompa desa %s mati, batu bara habis." % v)
	# Makhluk kuno lewat terjadwal pagi hari, dampak nyata ke ladang.
	if m == 540 and state.creature_last_day != state.day:
		state.creature_last_day = state.day
		var damage = state.rng.randf_range(2.0, 6.0)
		var fences = 0
		for b in state.world.buildings:
			if b.kind in ["pagar", "tembok"] and b.condition > 0.0:
				fences += 1
		if fences >= 2:
			damage *= 0.5
		if state.creature_mood > 30.0:
			damage *= 0.4
		elif state.creature_mood < -30.0:
			damage *= 1.6
		state.field_food = maxf(0.0, state.field_food - damage)
		state.temple_trust = clampf(state.temple_trust - 2.0, 0.0, 100.0)
		for p in state.persons:
			if p.village == "A" and p.person_id != state.player_person_id:
				p.fatigue = clampf(p.fatigue + p.fearfulness * 3.0, 0.0, 100.0)
		state.emit("creature",
			"Makhluk kuno lewat menginjak tepi ladang, ternak ketakutan.")


func _update_needs(p, minutes: float) -> void:
	var hour = state.minute_of_day / 60.0
	var sleeping = hour >= 21.5 or hour < 5.5
	if sleeping:
		p.activity = "tidur"
		p.fatigue = clampf(p.fatigue - minutes * 0.28, 0.0, 100.0)
		p.hunger = clampf(p.hunger + minutes * 0.045, 0.0, 100.0)
	else:
		p.hunger = clampf(p.hunger + minutes * 0.075, 0.0, 100.0)
		p.fatigue = clampf(p.fatigue + minutes * 0.075, 0.0, 100.0)
	if p.hunger > 72.0:
		if p.food > 0:
			p.food -= 1
			p.hunger = clampf(p.hunger - 48.0, 0.0, 100.0)
			p.activity = "makan"
		elif float(state.field_by_village[p.village]) > 1.0:
			state.field_by_village[p.village] = float(state.field_by_village[p.village]) - 0.3
			p.hunger = clampf(p.hunger - 42.0, 0.0, 100.0)
			p.activity = "makan"
		elif float(state.trust_by_village[p.village]) >= 60.0:
			# Kepercayaan kuil tinggi berakibat perilaku: dapur kuil
			# memberi makan warga lapar, kepercayaan terkikis pelan.
			state.trust_by_village[p.village] = clampf(
				float(state.trust_by_village[p.village]) - 0.5, 0.0, 100.0)
			p.hunger = clampf(p.hunger - 38.0, 0.0, 100.0)
			p.activity = "makan di kuil"
	if p.hunger > 96.0:
		p.health = clampf(p.health - minutes * 0.05, 35.0, 100.0)
	elif p.health < 100.0 and p.hunger < 70.0:
		p.health = clampf(p.health + minutes * 0.04, 0.0, 100.0)
	# Hasil kerja masuk ekonomi kecil desa.
	if p.activity == "kerja" and state.rng.randf() < 0.06:
		if p.job == "petani":
			state.field_food = clampf(state.field_food + 1.6, 0.0, 120.0)
		elif p.job == "tukang bengkel" and bool(state.workshop_by_village.get(p.village, false)):
			p.wood += 1
		elif p.job == "tukang kayu":
			p.wood += 1


## Offset deterministik per person supaya warga sepekerjaan dan
## serumah tidak menumpuk di satu titik persis.
func _person_offset(p, dist: float) -> Vector2:
	var ang = float(p.person_id) * 2.39996
	return Vector2(cos(ang), sin(ang)) * (dist + float(p.person_id % 3) * 0.7)


func _schedule_target(p) -> Vector2:
	var hour = state.minute_of_day / 60.0
	var center = Geo.VILLAGE_A if p.village == "A" else Geo.VILLAGE_B
	if hour >= 21.5 or hour < 5.5:
		p.activity = "tidur"
		var home = state.building_by_id(p.home_building_id)
		# Tidur di dekat rumahnya sendiri, sisi berbeda per orang.
		return home.pos + _person_offset(p, home.radius + 0.9) \
			if home != null else center + _person_offset(p, 3.0)
	if hour < 7.0:
		p.activity = "sarapan"
		return center + Vector2(3.0, 1.0) + _person_offset(p, 1.2)
	if hour < 12.0 or (hour >= 13.0 and hour < 17.0):
		p.activity = "kerja"
		var kind = "ladang" if p.job == "petani" or p.job == "penggembala" else \
			"kuil" if p.job == "pendeta" else \
			"bengkel" if p.job == "tukang bengkel" else \
			"pasar" if p.job == "pedagang" else "sumur"
		var b = state.world.nearest(center, [kind], 80.0)
		if b != null:
			return b.pos + _person_offset(p, b.radius + 1.6)
		return center + _person_offset(p, 3.0)
	if hour < 13.0:
		p.activity = "makan siang"
		return center + Vector2(-3.0, -1.0) + _person_offset(p, 1.2)
	p.activity = "kumpul"
	# Kepercayaan kuil tinggi menarik warga loyal berkumpul di kuil
	# sore hari, bukan cuma angka di HUD.
	if state.temple_trust >= 70.0 and p.loyalty > 0.55:
		var temple = state.world.nearest(center, ["kuil"], 80.0)
		if temple != null:
			p.activity = "kumpul di kuil"
			return temple.pos + _person_offset(p, temple.radius + 1.8)
	return center + _person_offset(p, 3.2)


func _move_person(p) -> void:
	# Reaksi sifat dan ingatan: warga yang mengingat perbuatan buruk
	# pemain menjaga jarak saat pemain mendekat.
	var me = state.player()
	if me != null and p.pos.distance_to(me.pos) < 3.2 \
			and state.memory_score(p, me.person_id) < -2.0:
		var away = (p.pos - me.pos)
		if away.length() > 0.01:
			p.pos += away.normalized() * 0.7
			p.activity = "menghindar"
			return
	# Target jadwal diperbarui berkala, bukan tiap tick.
	if (state.tick_count + p.person_id) % 45 == 0 or p.path.is_empty():
		var dest = _schedule_target(p)
		if dest.distance_to(p.target) > 2.5 or p.path.is_empty():
			p.target = dest
			p.path = nav.find_path(p.pos, dest)
	if p.path.is_empty():
		return
	var next: Vector2 = p.path[0]
	var to = next - p.pos
	var speed = (0.78 + float(p.person_id % 5) * 0.055) \
		if not p.coarse else 0.62
	if to.length() < 0.25:
		p.path.pop_front()
	else:
		p.pos += to.normalized() * minf(speed, to.length())


func _player_needs() -> void:
	var p = state.player()
	if p == null or not p.alive or state.catchup_mode:
		return
	if state.player_sleeping:
		p.hunger = clampf(p.hunger + 0.03, 0.0, 100.0)
		p.fatigue = clampf(p.fatigue - 0.22, 0.0, 100.0)
		return
	p.hunger = clampf(p.hunger + 0.10, 0.0, 100.0)
	p.fatigue = clampf(p.fatigue + 0.07, 0.0, 100.0)
	if p.hunger > 96.0 or p.fatigue > 98.0:
		p.health = clampf(p.health - 0.05, 0.0, 100.0)
	# Bahaya dasar: air dalam menenggelamkan badan lemah.
	if state.world.height_at(p.pos.x, p.pos.y) < -0.6:
		p.health = clampf(p.health - 0.35, 0.0, 100.0)
		if state.tick_count % 30 == 0:
			state.emit("hazard", "Air dalam, badanmu tenggelam pelan.")


func nearest_person(pos: Vector2, max_dist: float) -> RefCounted:
	var best: RefCounted = null
	var best_d = max_dist
	for p in state.persons:
		if p.person_id == state.player_person_id or not p.alive:
			continue
		var d = pos.distance_to(p.pos)
		if d < best_d:
			best_d = d
			best = p
	return best


## Biaya waktu kata kerja dalam menit game. Aksi memajukan waktu,
## jadi spam klik tidak gratis dan dunia ikut bergerak.
const ACTION_MINUTES = {
	"bicara": 5, "beri-makanan": 3, "ambil-makanan": 3,
	"beri-kayu": 3, "ambil-kayu": 3, "bantu": 45, "makan": 10,
	"pukul": 2, "kuasa": 15, "bangun-pagar": 30, "bangun-peti": 30,
	"bangun-pohon": 20, "hancurkan": 15, "pompa": 5,
	"bangun-rumah": 120, "bangun-alat": 60, "luruskan": 10, "mengaku": 15, "tanah-naik": 45, "tanah-turun": 45,
	"bangun-gudang": 90, "ritual": 60, "bangun-mesin": 120, "bangun-tambang": 120,
	"uap": 5, "buru": 45, "sembah": 30, "beri-makhluk": 15, "sembuh": 30, "ramal": 20, "bangun-menara": 90, "bangun-tembok": 45,
}


func _advance(minutes: int) -> void:
	for i in minutes:
		tick()


## True kalau aksi ke target ini masih cooldown. Sekalian memasang
## cooldown baru kalau boleh jalan.
func _cooldown_blocked(action: String, target_key: String,
		cooldown_minutes: int) -> bool:
	var key = action + ":" + target_key
	var ready_at = int(state.action_cooldowns.get(key, -1))
	if state.tick_count < ready_at:
		return true
	state.action_cooldowns[key] = state.tick_count + cooldown_minutes
	return false


## Kata kerja pemain. Mengembalikan pesan hasil untuk HUD.
func do_action(action: String) -> String:
	var me = state.player()
	if me == null:
		return ""
	if not me.alive:
		return "Badanmu tumbang. Pakai debug untuk bangunkan."
	var near = nearest_person(me.pos, 4.2)
	var msg = ""
	match action:
		"bicara":
			if near == null:
				return "Tidak ada warga cukup dekat untuk diajak bicara."
			var mood = "lapar" if near.hunger > 70.0 else \
				"lelah" if near.fatigue > 70.0 else "baik-baik saja"
			var extra = ""
			if state.tension_food:
				extra = " Lumbung lagi tipis, orang mulai cemas."
			elif not bool(state.workshop_by_village.get(near.village, false)):
				extra = " Bengkel desa ini berhenti, batu bara habis."
			if not _cooldown_blocked(action, str(near.person_id), 30):
				state.add_reputation(near.faction, me.person_id, 0, 0.4, 0.6, 0)
			var mem = state.strongest_memory(near, me.person_id)
			if not mem.is_empty():
				extra += " Dia ingat: " + String(mem["text"])
			msg = "%s (%s) lagi %s, sekarang %s.%s" % [
				near.display_name, near.job, near.activity, mood, extra]
		"beri-makanan", "ambil-makanan", "beri-kayu", "ambil-kayu":
			msg = _give_take(action, me, near)
			if msg.begins_with("Dekati") or msg.contains("tidak membawa") \
					or msg.contains("kamu kosong") or msg.contains("baru saja"):
				return msg
		"bantu":
			msg = _help_work(me, near)
			if msg.begins_with("Dekati") or msg.contains("terlalu lelah") \
					or msg.contains("sudah cukup dibantu"):
				return msg
		"makan":
			if me.food <= 0:
				return "Tidak ada makanan. Bantu kerja atau minta ke warga."
			me.food -= 1
			me.hunger = clampf(me.hunger - 55.0, 0.0, 100.0)
			msg = "Kamu makan. Perut jauh lebih tenang."
		"tidur":
			return _sleep(me)
		"pukul":
			if near == null:
				return "Tidak ada orang cukup dekat."
			if _cooldown_blocked(action, str(near.person_id), 10):
				return "%s baru saja kena pukul, warga menahanmu." % near.display_name
			near.health = clampf(near.health - 12.0, 20.0, 100.0)
			near.fatigue = clampf(near.fatigue + 8.0, 0.0, 100.0)
			near.pos += (near.pos - me.pos).normalized() * 1.2
			near.path.clear()
			state.add_reputation(near.faction, me.person_id,
				4.0 + near.fearfulness * 3.0, -3.0, -4.0, 0)
			state.witness(me.pos, "pukul", me.person_id, -4.0,
				"Pendatang memukul %s." % near.display_name)
			state.emit("hit", "Kamu memukul %s di depan warga." % near.display_name,
				near.person_id, near.pos)
			msg = "Kamu memukul %s. Warga yang melihat mengingat wajahmu." % near.display_name
		"bangun-pagar", "bangun-peti", "bangun-pohon", "bangun-rumah", "bangun-alat", "bangun-gudang", "bangun-menara", "bangun-tembok", "bangun-mesin", "bangun-tambang":
			msg = _build_structure(action, me)
			if msg.begins_with("Butuh") or msg.begins_with("Terlalu") \
					or msg.begins_with("Tanah"):
				return msg
		"hancurkan":
			msg = _destroy_structure(me)
			if msg.begins_with("Tidak ada"):
				return msg
		"buru", "sembah", "beri-makhluk":
			msg = _creature_action(action, me)
			if msg.begins_with("Makhluk terlalu jauh") \
					or msg.begins_with("Butuh") \
					or msg.begins_with("Makhluk kuno sudah mati"):
				return msg
		"uap":
			msg = _steam_weapon(me, near)
			if msg.begins_with("Dekati") or msg.begins_with("Batu bara"):
				return msg
		"ritual", "sembuh", "ramal":
			msg = _magic_action(action, me, near)
			if msg.begins_with("Dekati") or msg.begins_with("Butuh") \
					or msg.begins_with("Tidak ada yang sakit"):
				return msg
		"tanah-naik", "tanah-turun":
			msg = _mutate_terrain(action, me)
			if msg.begins_with("Terlalu"):
				return msg
		"mengaku":
			msg = _claim_identity(me, near)
			if msg.begins_with("Dekati"):
				return msg
		"luruskan":
			msg = _clarify_rumor(me, near)
			if msg.begins_with("Dekati") or msg.begins_with("Tidak ada rumor"):
				return msg
		"pompa":
			msg = _toggle_pump(me)
			if msg.begins_with("Dekati"):
				return msg
		"kuasa":
			if me.fatigue >= 95.0:
				return "Badanmu terlalu lelah untuk memanggil kuasa."
			if _cooldown_blocked(action, "langit", 180):
				return "Langit baru saja menjawab, tunggu beberapa jam."
			msg = _weather_power(me)
		_:
			return ""
	_advance(int(ACTION_MINUTES.get(action, 0)))
	return msg


func _give_take(action: String, me, near) -> String:
	if near == null:
		return "Dekati warga dulu untuk beri atau ambil barang."
	var item = "makanan" if action.ends_with("makanan") else "kayu"
	var giving = action.begins_with("beri")
	if giving and ((item == "makanan" and me.food <= 0)
			or (item == "kayu" and me.wood <= 0)):
		return "Kamu kosong, tidak ada %s untuk diberi." % item
	if not giving and ((item == "makanan" and near.food <= 0)
			or (item == "kayu" and near.wood <= 0)):
		return "%s tidak membawa %s." % [near.display_name, item]
	if _cooldown_blocked(action, str(near.person_id), 60):
		return "%s baru saja bertukar barang denganmu, tunggu sejam." % near.display_name
	if item == "makanan":
		if giving:
			me.food -= 1
			near.food += 1
			near.hunger = clampf(near.hunger - 18.0, 0.0, 100.0)
		else:
			near.food -= 1
			me.food += 1
	else:
		if giving:
			me.wood -= 1
			near.wood += 1
		else:
			near.wood -= 1
			me.wood += 1
	if giving:
		state.add_reputation(near.faction, me.person_id, 0, 1.0, 2.0, -1.0)
		state.remember(near, "beri", me.person_id, 2.0,
			"Pendatang memberi %s." % item)
		return "Kamu memberi %s ke %s." % [item, near.display_name]
	state.add_reputation(near.faction, me.person_id, 1.5, -1.0, -1.5, 2.0)
	if state.tension_food and item == "makanan" \
			and near.village == state.tension_village:
		state.tension_exploit += 1
		if state.tension_exploit >= 3:
			_resolve_tension("manfaatkan")
	state.witness(me.pos, "ambil", me.person_id, -2.5,
		"Pendatang mengambil %s dari %s." % [item, near.display_name])
	return "Kamu mengambil %s dari %s. Dia melihatnya." % [item, near.display_name]


func _help_work(me, near) -> String:
	var b = state.world.nearest(me.pos,
		["ladang", "bengkel", "kuil", "pasar", "sumur"], 7.0)
	if b == null and near == null:
		return "Dekati ladang, bengkel, kuil, pasar, atau warga untuk bantu kerja."
	if me.fatigue >= 92.0:
		return "Badanmu terlalu lelah untuk kerja, tidur dulu."
	var target_key = str(b.building_id) if b != null else "warga" + str(near.person_id)
	if _cooldown_blocked("bantu", target_key, 240):
		return "Tempat ini sudah cukup dibantu untuk sekarang, kembali nanti."
	me.fatigue = clampf(me.fatigue + 9.0, 0.0, 100.0)
	me.hunger = clampf(me.hunger + 5.0, 0.0, 100.0)
	if b != null and b.kind == "bengkel":
		if not bool(state.workshop_by_village.get(b.village, false)):
			state.coal_by_village[b.village] = clampf(
				float(state.coal_by_village[b.village]) + 2.0, 0.0, 40.0)
			return "Kamu mengangkut batu bara, bengkel desa %s bisa jalan lagi." % b.village
		if float(state.coal_by_village[b.village]) < 0.5:
			return "Bengkel kehabisan batu bara, kerja tidak menghasilkan apa-apa."
		state.coal_by_village[b.village] = float(state.coal_by_village[b.village]) - 0.5
		me.wood += 1
		return "Kamu bantu di bengkel, dapat kayu hasil olahan."
	if state.tension_food and b != null \
			and b.village == state.tension_village:
		state.tension_help += 1
		if state.tension_help >= 3:
			_resolve_tension("bantu")
	if b != null and b.kind == "kuil":
		state.temple_trust = clampf(state.temple_trust + 2.0, 0.0, 100.0)
		if state.witness(b.pos, "bantu-kuil", me.person_id, 1.2,
				"Pendatang membantu kuil.") > 0:
			state.add_reputation("kuil", me.person_id, 0, 1.5, 1.0, 0)
		# Makanan dari kuil hanya kalau lumbung surplus, dan tidak
		# selalu. Bantu kuil bukan mesin makanan.
		if state.field_food > 40.0 and state.rng.randf() < 0.5:
			state.field_food -= 1.0
			me.food += 1
			return "Kamu bantu bersih-bersih kuil, diberi makanan dari surplus."
		return "Kamu bantu bersih-bersih kuil. Kepercayaan warga naik, perut tetap urusanmu."
	# Ladang, pasar, sumur, atau bantu warga langsung. Hasil dibatasi
	# kebutuhan desa: lumbung penuh tidak butuh panen tambahan, dan
	# upah makanan hanya dari surplus.
	var gained = 0.0
	var has_tool = false
	for rec_b in state.world.buildings:
		if rec_b.kind == "alat" and rec_b.condition > 0.0 \
				and rec_b.owner_person_id == me.person_id:
			has_tool = true
	if state.field_food < 90.0:
		gained = minf(4.0 if has_tool else 2.5, 90.0 - state.field_food)
		state.field_food += gained
	if near != null:
		state.remember(near, "bantu", me.person_id, 1.5,
			"Pendatang membantu kerja.")
		state.add_reputation(near.faction, me.person_id, 0, 1.0, 1.0, -0.5)
	if state.field_food > 25.0:
		state.field_food -= 1.0
		me.food += 1
		return "Kamu bantu kerja, desa dapat pangan, kamu dapat makanan."
	return "Kamu bantu kerja, desa dapat pangan. Lumbung tipis, tidak ada upah makanan."


func _sleep(me) -> String:
	var bed = state.world.nearest(me.pos, ["rumah", "kuil", "rumah-pemain"], 6.5)
	if bed == null:
		return "Cari rumah atau kuil untuk tidur aman malam ini."
	var minute = state.minute_of_day
	var advance: int
	var nap = false
	if minute >= 360.0 and minute < 1020.0:
		# Siang hari hanya tidur siang singkat, tidak bisa 23 jam.
		advance = 120
		nap = true
	else:
		advance = int(360.0 - minute)
		if advance <= 0:
			advance += 1440
		advance = mini(advance, 600)
	if bed.kind == "rumah-pemain" and bed.owner_person_id != me.person_id:
		# Utang menempel ke rumah, bukan wajah.
		state.add_reputation("keluarga-kepala-desa", me.person_id,
			0, 0, 0, 2.0)
		state.emit("debt", "Menempati rumah tokoh mati, tagihannya ikut ke kamu.")
	state.player_sleeping = true
	_advance(advance)
	state.player_sleeping = false
	me.fatigue = clampf(me.fatigue - (35.0 if nap else 75.0), 0.0, 100.0)
	me.health = clampf(me.health + (6.0 if nap else 18.0), 0.0, 100.0)
	return "Kamu tidur siang dua jam." if nap \
		else "Kamu tidur sampai pagi. Desa sudah bergerak tanpamu."


## Irisan sandbox Fase 1b: bangun skala kecil yang menyentuh
## kebutuhan warga. Pagar melindungi ladang, peti menyimpan makanan,
## pohon tanam tumbuh dan menyumbang pangan.
func _build_structure(action: String, me) -> String:
	var kind = action.trim_prefix("bangun-")
	var record_kind = "pohon-tanam" if kind == "pohon" else \
		"rumah-pemain" if kind == "rumah" else kind
	var cost = 1 if kind == "pohon" else 12 if kind == "rumah" \
		else 14 if kind in ["mesin", "tambang"] else 10 if kind in ["gudang", "menara"] \
		else 6 if kind == "alat" else 2
	if me.wood < cost:
		return "Butuh %d kayu untuk bangun %s." % [cost, kind]
	if me.fatigue >= 92.0:
		return "Terlalu lelah untuk membangun, tidur dulu."
	var spot = me.pos + Vector2(0.0, 2.4)
	if state.world.height_at(spot.x, spot.y) < 0.35:
		return "Tanah di depanmu air atau pantai, tidak bisa dibangun."
	for b in state.world.buildings:
		if b.condition > 0.0 and spot.distance_to(b.pos) < b.radius + 1.0:
			return "Terlalu dekat %s, cari tempat lapang." % b.kind
	me.wood -= cost
	me.fatigue = clampf(me.fatigue + 8.0, 0.0, 100.0)
	var rec = BuildingRecord.new()
	rec.building_id = state.next_building_id
	state.next_building_id += 1
	rec.kind = record_kind
	rec.village = "A" if spot.distance_to(Geo.VILLAGE_A) \
		< spot.distance_to(Geo.VILLAGE_B) else "B"
	rec.pos = spot
	rec.radius = 2.2 if kind in ["rumah", "gudang", "menara"] else 0.9
	rec.owner_person_id = me.person_id
	rec.condition = 25.0 if kind == "pohon" else 100.0
	state.world.buildings.append(rec)
	nav.build(state.world)
	state.witness(spot, "bangun", me.person_id, 1.8,
		"Pendatang membangun %s." % kind)
	state.emit("build", "Kamu membangun %s." % kind, me.person_id, spot)
	if kind == "rumah":
		state.add_chronicle("rumah", "Pendatang membangun rumah sendiri.")
	if kind == "gudang":
		state.field_by_village[rec.village] = clampf(
			float(state.field_by_village[rec.village]) + 10.0, 0.0, 150.0)
	if kind == "menara":
		state.trust_by_village[rec.village] = clampf(
			float(state.trust_by_village[rec.village]) + 3.0, 0.0, 100.0)
	return "Kamu membangun %s. Warga yang melihat mengingatnya." % kind


func _destroy_structure(me) -> String:
	var best = null
	var best_d = 4.0
	for b in state.world.buildings:
		if b.kind not in ["pagar", "peti", "pohon-tanam", "pohon",
				"rumah", "rumah-pemain", "kuil", "bengkel", "pasar",
				"sumur", "gudang", "menara", "tembok", "alat"]:
			continue
		if b.condition <= 0.0:
			continue
		var d = me.pos.distance_to(b.pos) - b.radius
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		return "Tidak ada struktur cukup dekat untuk dihancurkan."
	best.condition = 0.0
	me.wood += 1
	me.fatigue = clampf(me.fatigue + 6.0, 0.0, 100.0)
	nav.build(state.world)
	var own = best.owner_person_id == me.person_id
	var severity = -0.5 if own else -3.0
	if best.kind in ["kuil", "bengkel", "rumah", "sumur"]:
		severity = -6.0
		state.add_chronicle("hancur",
			"Pendatang menghancurkan %s desa %s." % [best.kind, best.village])
	if best.kind == "kuil":
		state.trust_by_village[best.village] = clampf(
			float(state.trust_by_village[best.village]) - 25.0, 0.0, 100.0)
		state.add_reputation("kuil", me.person_id, 8.0, -8.0, -6.0, 0)
	if best.kind == "bengkel":
		state.workshop_by_village[best.village] = false
		state.add_reputation("bengkel", me.person_id, 8.0, -6.0, -4.0, 0)
	if best.kind == "rumah" and best.owner_person_id > 0:
		var homeless = state.person_by_id(best.owner_person_id)
		if homeless != null:
			homeless.home_building_id = -1
			state.remember(homeless, "hancurkan", me.person_id, -6.0,
				"Pendatang menghancurkan rumahku.")
	state.witness(best.pos, "hancurkan", me.person_id, severity,
		"Pendatang menghancurkan %s." % best.kind, 22.0)
	state.emit("destroy", "Kamu menghancurkan %s." % best.kind,
		me.person_id, best.pos)
	return "Kamu menghancurkan %s, dapat 1 kayu.%s" % [best.kind,
		"" if own else " Itu bukan milikmu, warga melihat."]


func _toggle_pump(me) -> String:
	var well = state.world.nearest(me.pos, ["sumur"], 6.5)
	if well == null:
		return "Dekati sumur pompa desa untuk menyalakan atau mematikan pompa."
	var v = well.village
	if _cooldown_blocked("pompa", v, 30):
		return "Pompa desa %s baru saja diubah, tunggu sebentar." % v
	state.pump_by_village[v] = not bool(state.pump_by_village[v])
	state.witness(well.pos, "pompa", me.person_id, 1.0,
		"Pendatang %s pompa desa %s." % [
			"menyalakan" if state.pump_by_village[v] else "mematikan", v])
	return "Pompa desa %s %s. %s" % [v,
		"menyala" if state.pump_by_village[v] else "mati",
		"Batu bara terbakar, ladang terairi." if state.pump_by_village[v]
		else "Batu bara hemat, ladang kering pelan."]


func _clarify_rumor(me, near) -> String:
	if near == null:
		return "Dekati warga yang memegang rumor tentangmu."
	var found: Dictionary = {}
	for m in near.memories:
		if String(m.get("kind", "")) == "rumor" \
				and int(m.get("actor", -1)) == me.person_id:
			found = m
			break
	if found.is_empty():
		return "Tidak ada rumor tentangmu di kepala %s." % near.display_name
	if _cooldown_blocked("luruskan", str(near.person_id), 240):
		return "%s sudah mendengar penjelasanmu hari ini." % near.display_name
	var before = float(found["strength"])
	found["strength"] = before * 0.35
	state.add_reputation(near.faction, me.person_id, 0, 0.8, 0.4, 0)
	return "Kamu meluruskan rumor ke %s, ceritanya mengecil." % near.display_name


## Mengaku sebagai tokoh lama adalah klaim yang diuji warga,
## bukan tombol. Bukti ingatan pribadi menentukan diterima atau tidak.
func _claim_identity(me, near) -> String:
	if near == null:
		return "Dekati warga yang mengenal tokoh lamamu."
	if _cooldown_blocked("mengaku", str(near.person_id), 720):
		return "%s sudah mendengar pengakuanmu, buktikan dengan perbuatan." % near.display_name
	var best_old = -1
	var best_strength = 0.0
	for m in near.memories:
		var actor = int(m.get("actor", -1))
		if actor != me.person_id and actor > 0:
			var dead = state.person_by_id(actor)
			if dead != null and not dead.alive \
					and absf(float(m["strength"])) > best_strength:
				best_strength = absf(float(m["strength"]))
				best_old = actor
	if best_old < 0:
		state.witness(me.pos, "curiga", me.person_id, -1.0,
			"Orang asing mengaku-ngaku tanpa bukti.")
		return "%s tidak punya ingatan tokoh lama untuk mengujimu. Dia curiga." % near.display_name
	if state.rng.randf() < clampf(0.25 + best_strength * 0.12, 0.0, 0.85):
		for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
			var old_v: Array = state.reputation.get(
				faction + ":" + str(best_old), [0, 0, 0, 0])
			state.add_reputation(faction, me.person_id,
				float(old_v[0]) * 0.4, float(old_v[1]) * 0.4,
				float(old_v[2]) * 0.4, float(old_v[3]) * 0.7)
		state.remember(near, "mengaku", me.person_id, 2.0,
			"Orang asing terbukti tokoh lama yang kembali.")
		state.add_chronicle("identitas",
			"Wajah baru diakui sebagian sebagai tokoh lama.")
		return "%s percaya, kamu tokoh lama yang kembali. Sebagian nama pulih, utang ikut pulih." % near.display_name
	state.witness(me.pos, "curiga", me.person_id, -2.0,
		"Orang asing gagal membuktikan pengakuannya.")
	return "%s menolak pengakuanmu. Kecurigaan menyebar." % near.display_name


## Ubah terrain skala kecil di depan pemain, fondasi heightfield
## sudah bersih dan delta-nya tersimpan di save.
func _mutate_terrain(action: String, me) -> String:
	if me.fatigue >= 92.0:
		return "Terlalu lelah menggali tanah, tidur dulu."
	var spot = me.pos + Vector2(0.0, 3.0)
	var amount = 0.55 if action == "tanah-naik" else -0.55
	var changed = state.world.mutate_area(spot, 4.0, amount)
	me.fatigue = clampf(me.fatigue + 10.0, 0.0, 100.0)
	nav.build(state.world)
	state.witness(spot, "tanah", me.person_id, 1.2,
		"Pendatang mengubah bentuk tanah.")
	state.emit("terrain", "Tanah %s." % (
		"ditinggikan" if amount > 0 else "direndahkan"),
		me.person_id, spot)
	return "Kamu %s tanah di depanmu, %d sel berubah. Warga melihat." % [
		"meninggikan" if amount > 0 else "merendahkan", changed]


## Fase 6a magic: kepercayaan adalah mata uangnya, badan bayarannya.
func _magic_daily() -> void:
	for v in ["A", "B"]:
		# Pendeta menyembuhkan warga sakit bila kepercayaan cukup.
		if float(state.belief_by_village[v]) >= 45.0:
			for person in state.persons:
				if person.village == v and person.alive \
						and person.health < 70.0 \
						and person.person_id != state.player_person_id:
					person.health = clampf(person.health + 12.0, 0.0, 100.0)
					person.activity = "disembuhkan pendeta"
					break
		state.belief_by_village[v] = clampf(
			float(state.belief_by_village[v])
			+ (1.0 if float(state.trust_by_village[v]) > 60.0 else -0.5),
			0.0, 100.0)
	# Ketergantungan: mukjizat berulang membuat desa menunggu.
	if state.dependence > 55.0 and state.day - state.last_ritual_day >= 2:
		state.trust_by_village["A"] = clampf(
			float(state.trust_by_village["A"]) - 4.0, 0.0, 100.0)
		state.emit("cult",
			"Desa menunggu mukjizat berikutnya, kerja ladang melambat.")
		state.field_by_village["A"] = maxf(0.0,
			float(state.field_by_village["A"]) - 2.0)
	if state.dependence > 75.0 and not state.has_title(
			"kuil", "Nabi Lumbung", state.player_person_id):
		state.titles.append({"faction": "kuil", "title": "Nabi Lumbung",
			"person_id": state.player_person_id, "day": state.day})
		state.add_chronicle("gelar", "Pengikut menyebut pendatang Nabi Lumbung.")


func _magic_action(action: String, me, near) -> String:
	if action == "sembuh":
		var patient = near
		if patient == null or patient.health >= 85.0:
			patient = null
			for person in state.persons:
				if person.alive and person.person_id != me.person_id \
						and person.health < 85.0 \
						and person.pos.distance_to(me.pos) < 5.0:
					patient = person
					break
		if patient == null:
			return "Tidak ada yang sakit cukup dekat untuk disembuhkan."
		me.fatigue = clampf(me.fatigue + 12.0, 0.0, 100.0)
		me.health = clampf(me.health - 3.0, 0.0, 100.0)
		patient.health = clampf(patient.health + 25.0, 0.0, 100.0)
		state.remember(patient, "sembuh", me.person_id, 3.5,
			"Pendatang menyembuhkanku.")
		state.witness(me.pos, "sembuh", me.person_id, 2.0,
			"Pendatang menyembuhkan %s." % patient.display_name)
		state.belief_by_village[patient.village] = clampf(
			float(state.belief_by_village[patient.village]) + 4.0, 0.0, 100.0)
		state.dependence = clampf(state.dependence + 3.0, 0.0, 100.0)
		return "Kamu menyembuhkan %s, badanmu ikut lelah." % patient.display_name
	var temple = state.world.nearest(me.pos, ["kuil"], 7.0)
	if temple == null:
		return "Dekati kuil untuk %s." % action
	var v = temple.village
	if action == "ramal":
		var forecast = "Makhluk kuno lewat ladang jam 09.00"
		if state.tension_food:
			forecast += ", lumbung desa %s sedang genting" % state.tension_village
		forecast += ", musim %s." % state.season()
		state.trust_by_village[v] = clampf(
			float(state.trust_by_village[v]) + 1.0, 0.0, 100.0)
		return "Ramalan cuaca: " + forecast
	# Ritual panen: sesaji makanan, kepercayaan naik, hasil tidak pasti.
	if me.food < 1:
		return "Butuh 1 makanan untuk sesaji ritual."
	me.food -= 1
	me.fatigue = clampf(me.fatigue + 10.0, 0.0, 100.0)
	state.last_ritual_day = state.day
	state.belief_by_village[v] = clampf(
		float(state.belief_by_village[v]) + 6.0, 0.0, 100.0)
	state.trust_by_village[v] = clampf(
		float(state.trust_by_village[v]) + 4.0, 0.0, 100.0)
	state.dependence = clampf(state.dependence + 6.0, 0.0, 100.0)
	state.witness(temple.pos, "ritual", me.person_id, 2.5,
		"Pendatang memimpin ritual panen.")
	if state.rng.randf() < 0.4 + float(state.belief_by_village[v]) / 250.0:
		state.field_by_village[v] = clampf(
			float(state.field_by_village[v]) + 6.0, 0.0, 120.0)
		return "Ritual diterima, hujan tipis turun ke ladang desa %s." % v
	return "Ritual selesai, langit diam. Kepercayaan tetap naik."


## Fase 6b steampunk: mesin mengurangi risiko, menciptakan kelas.
func _steam_daily() -> void:
	for b in state.world.buildings:
		if b.condition <= 0.0:
			continue
		if b.kind == "tambang":
			state.coal_by_village[b.village] = clampf(
				float(state.coal_by_village[b.village]) + 4.0, 0.0, 60.0)
		if b.kind == "mesin":
			if float(state.coal_by_village[b.village]) >= 2.0:
				state.coal_by_village[b.village] = float(
					state.coal_by_village[b.village]) - 2.0
				state.wood_by_village[b.village] = clampf(
					float(state.wood_by_village[b.village]) + 5.0, 0.0, 100.0)
				state.field_by_village[b.village] = clampf(
					float(state.field_by_village[b.village]) + 2.0, 0.0, 120.0)
				# Upah pekerja dari lumbung, pemilik dapat nama.
				state.field_by_village[b.village] = maxf(0.0,
					float(state.field_by_village[b.village]) - 1.0)
				if b.owner_person_id == state.player_person_id:
					state.add_reputation("bengkel", b.owner_person_id,
						0, 0.6, 0, 0)
					state.add_reputation("warga", b.owner_person_id,
						0.3, 0, -0.3, 0)
			else:
				state.emit("machine",
					"Mesin desa %s diam, batu bara kurang." % b.village)


func _steam_weapon(me, near) -> String:
	if near == null:
		return "Dekati sasaran untuk semburan uap."
	var village = near.village
	if float(state.coal_by_village[village]) < 1.0:
		return "Batu bara desa %s habis, senjata uap dingin." % village
	if _cooldown_blocked("uap", str(near.person_id), 30):
		return "Ketel uap masih panas, tunggu sebentar."
	state.coal_by_village[village] = float(state.coal_by_village[village]) - 1.0
	near.health = clampf(near.health - 16.0, 0.0, 100.0)
	near.pos += (near.pos - me.pos).normalized() * 2.2
	near.path.clear()
	state.witness(me.pos, "uap", me.person_id, -4.5,
		"Pendatang menyembur %s dengan uap." % near.display_name)
	state.add_reputation("bengkel", me.person_id, 4.0, 1.0, -2.0, 0)
	state.add_reputation("warga", me.person_id, 4.0, -2.0, -3.0, 0)
	return "Semburan uap menghantam %s. Bengkel terkesan, warga takut." % near.display_name


## Posisi sim makhluk, sama dengan jadwal visual: orbit sehari,
## arah ladang desa A jam 09.00, radius migrasi per musim.
func creature_pos() -> Vector2:
	var radius = 46.0
	match state.season():
		"dingin": radius = 38.0
		"panas": radius = 52.0
	var angle = 2.793 + TAU * (float(state.minute_of_day) - 540.0) / 1440.0
	return Vector2(cos(angle), sin(angle)) * radius


func _creature_action(action: String, me) -> String:
	if not state.creature_alive:
		return "Makhluk kuno sudah mati, bangkainya jadi cerita desa."
	var pos = creature_pos()
	if me.pos.distance_to(pos) > 16.0:
		return "Makhluk terlalu jauh, dekati jalur lewatnya. Ramal memberi tahu jadwalnya."
	if action == "beri-makhluk":
		if me.food < 2:
			return "Butuh 2 makanan untuk memberi makhluk kuno."
		me.food -= 2
		state.creature_mood = clampf(state.creature_mood + 18.0, -100.0, 100.0)
		state.witness(me.pos, "makhluk", me.person_id, 2.0,
			"Pendatang memberi makan makhluk kuno.")
		return "Makhluk kuno makan pelan, jalurnya menjauhi ladang."
	if action == "sembah":
		state.belief_by_village["A"] = clampf(
			float(state.belief_by_village["A"]) + 5.0, 0.0, 100.0)
		state.creature_mood = clampf(state.creature_mood + 6.0, -100.0, 100.0)
		state.witness(me.pos, "sembah", me.person_id, 1.5,
			"Pendatang menyembah makhluk kuno.")
		state.add_reputation("kuil", me.person_id, 0, 2.0, 1.0, 0)
		return "Kamu menyembah makhluk kuno, warga kuil mengangguk."
	# Buru: berbahaya, badan lemah bisa mati oleh ekornya.
	state.creature_health -= 35.0
	state.creature_mood = clampf(state.creature_mood - 25.0, -100.0, 100.0)
	me.health = clampf(me.health - 22.0, 0.0, 100.0)
	me.fatigue = clampf(me.fatigue + 15.0, 0.0, 100.0)
	state.witness(me.pos, "buru", me.person_id, -2.0,
		"Pendatang memburu makhluk kuno.")
	state.add_reputation("warga", me.person_id, 3.0, 2.0, -2.0, 0)
	if state.creature_health <= 0.0:
		state.creature_alive = false
		me.food += 12
		state.field_by_village["A"] = clampf(
			float(state.field_by_village["A"]) + 10.0, 0.0, 120.0)
		state.trust_by_village["A"] = clampf(
			float(state.trust_by_village["A"]) - 18.0, 0.0, 100.0)
		state.add_chronicle("makhluk",
			"Makhluk kuno dibunuh pendatang, ladang aman, kuil berduka.")
		if me.health <= 0.0:
			return die_and_respawn("ekor makhluk kuno")
		return "Makhluk kuno tumbang. Daging melimpah, kuil berduka, ladang aman."
	if me.health <= 0.0:
		return die_and_respawn("ekor makhluk kuno")
	return "Kamu melukai makhluk kuno, ekornya menghantam badanmu."


func _weather_power(me) -> String:
	# Kuasa cuaca kecil, tidak presisi, berbahaya bagi badan sendiri.
	var offset = Vector2(state.rng.randf_range(-7, 7),
		state.rng.randf_range(-7, 7))
	var strike: Vector2 = me.pos + offset
	var dist = offset.length()
	me.fatigue = clampf(me.fatigue + 16.0, 0.0, 100.0)
	var hurt = ""
	if dist < 3.0:
		me.health = clampf(me.health - 18.0, 0.0, 100.0)
		hurt = " Sambaran terlalu dekat, badanmu ikut kena."
	var witnesses = 0
	for p in state.persons:
		if p.person_id != me.person_id and p.pos.distance_to(me.pos) < 16.0:
			witnesses += 1
			p.fatigue = clampf(p.fatigue + p.fearfulness * 6.0, 0.0, 100.0)
	if state.rng.randf() < 0.55:
		state.field_food = clampf(state.field_food + 4.0, 0.0, 120.0)
		state.temple_trust = clampf(state.temple_trust + 3.0, 0.0, 100.0)
		if witnesses > 0:
			state.add_reputation("kuil", me.person_id, 2.0, 3.0, 1.0, 0)
			state.witness(me.pos, "kuasa", me.person_id, 2.5,
				"Pendatang memanggil hujan.")
		state.emit("weather", "Hujan singkat turun tidak merata.", me.person_id, strike)
		return "Langit menjawab miring, hujan turun di ladang. %d warga melihat.%s" % [
			witnesses, hurt]
	state.field_food = maxf(0.0, state.field_food - 3.0)
	state.temple_trust = clampf(state.temple_trust - 3.0, 0.0, 100.0)
	if witnesses > 0:
		state.add_reputation("kuil", me.person_id, 5.0, -2.0, -2.0, 0)
		state.witness(me.pos, "kuasa", me.person_id, -3.0,
			"Pendatang memanggil petir merusak ladang.")
	state.emit("weather", "Petir menyambar dekat desa.", me.person_id, strike)
	return "Petir menyambar meleset dan merusak tepi ladang. %d warga melihat.%s" % [
		witnesses, hurt]


## Bahaya jatuh dari view fisika.
func hazard_fall(speed: float) -> String:
	var me = state.player()
	if speed < 9.0 or me == null or not me.alive:
		return ""
	var damage = (speed - 9.0) * 2.2
	me.health = clampf(me.health - damage, 0.0, 100.0)
	return "Kamu jatuh keras, badan sakit."


## Debug saja. Kematian dan bangkit penuh itu Fase 4.
func debug_kill_player() -> String:
	return "Debug: " + die_and_respawn("debug")


func debug_revive_player() -> String:
	var me = state.player()
	me.health = maxf(me.health, 60.0)
	me.hunger = clampf(me.hunger + 10.0, 0.0, 100.0)
	return "Debug: badan wajah baru dipulihkan."


func debug_force_tension() -> String:
	state.field_food = 10.0
	state.tension_food = true
	state.emit("tension", "Debug: lumbung dipaksa menipis.")
	return "Debug: ketegangan pangan dipaksa."
