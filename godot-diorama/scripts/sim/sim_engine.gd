extends RefCounted
## Aturan simulasi Fase 1a. Fixed tick dalam menit game, terpisah render.

const NavGrid = preload("res://scripts/sim/nav_grid.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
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
	_trade_between_villages()
	_tension_daily()
	_ambition_daily()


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


func _hourly_rules() -> void:
	var m = int(state.minute_of_day)
	if m % 60 != 0:
		return
	for v in ["A", "B"]:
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
			if b.kind == "pagar" and b.condition > 0.0:
				fences += 1
		if fences >= 2:
			damage *= 0.5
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
		p.health = clampf(p.health - 0.05, 20.0, 100.0)
	# Bahaya dasar: air dalam menenggelamkan badan lemah.
	if state.world.height_at(p.pos.x, p.pos.y) < -0.6:
		p.health = clampf(p.health - 0.35, 5.0, 100.0)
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
	"bangun-rumah": 120, "bangun-alat": 60, "luruskan": 10,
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
		"bangun-pagar", "bangun-peti", "bangun-pohon", "bangun-rumah", "bangun-alat":
			msg = _build_structure(action, me)
			if msg.begins_with("Butuh") or msg.begins_with("Terlalu") \
					or msg.begins_with("Tanah"):
				return msg
		"hancurkan":
			msg = _destroy_structure(me)
			if msg.begins_with("Tidak ada"):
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
	rec.radius = 2.2 if kind == "rumah" else 0.9
	rec.owner_person_id = me.person_id
	rec.condition = 25.0 if kind == "pohon" else 100.0
	state.world.buildings.append(rec)
	nav.build(state.world)
	state.witness(spot, "bangun", me.person_id, 1.8,
		"Pendatang membangun %s." % kind)
	state.emit("build", "Kamu membangun %s." % kind, me.person_id, spot)
	if kind == "rumah":
		state.add_chronicle("rumah", "Pendatang membangun rumah sendiri.")
	return "Kamu membangun %s. Warga yang melihat mengingatnya." % kind


func _destroy_structure(me) -> String:
	var best = null
	var best_d = 4.5
	for b in state.world.buildings:
		if b.kind not in ["pagar", "peti", "pohon-tanam", "pohon"]:
			continue
		if b.condition <= 0.0:
			continue
		var d = me.pos.distance_to(b.pos)
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		return "Tidak ada pagar, peti, atau pohon cukup dekat untuk dihancurkan."
	best.condition = 0.0
	me.wood += 1
	me.fatigue = clampf(me.fatigue + 6.0, 0.0, 100.0)
	nav.build(state.world)
	var own = best.owner_person_id == me.person_id
	state.witness(best.pos, "hancurkan", me.person_id,
		-0.5 if own else -3.0,
		"Pendatang menghancurkan %s." % best.kind)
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


func _weather_power(me) -> String:
	# Kuasa cuaca kecil, tidak presisi, berbahaya bagi badan sendiri.
	var offset = Vector2(state.rng.randf_range(-7, 7),
		state.rng.randf_range(-7, 7))
	var strike: Vector2 = me.pos + offset
	var dist = offset.length()
	me.fatigue = clampf(me.fatigue + 16.0, 0.0, 100.0)
	var hurt = ""
	if dist < 3.0:
		me.health = clampf(me.health - 18.0, 5.0, 100.0)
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
	me.health = clampf(me.health - damage, 5.0, 100.0)
	return "Kamu jatuh keras, badan sakit."


## Debug saja. Kematian dan bangkit penuh itu Fase 4.
func debug_kill_player() -> String:
	var me = state.player()
	me.alive = false
	me.health = 0.0
	state.emit("debug", "Debug: pemain tumbang.", me.person_id, me.pos)
	return "Debug: badan pemain tumbang. Bangkit penuh itu Fase 4."


func debug_revive_player() -> String:
	var me = state.player()
	me.alive = true
	me.health = 60.0
	me.hunger = clampf(me.hunger + 10.0, 0.0, 100.0)
	return "Debug: pemain dibangunkan."


func debug_force_tension() -> String:
	state.field_food = 10.0
	state.tension_food = true
	state.emit("tension", "Debug: lumbung dipaksa menipis.")
	return "Debug: ketegangan pangan dipaksa."
