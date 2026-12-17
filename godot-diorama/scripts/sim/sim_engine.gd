extends RefCounted
## Aturan simulasi Fase 1a. Fixed tick dalam menit game, terpisah render.

const NavGrid = preload("res://scripts/sim/nav_grid.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")
const Geo = preload("res://scripts/geo.gd")
const SimEconomy = preload("res://scripts/sim/sim_economy.gd")
const SimDeath = preload("res://scripts/sim/sim_death.gd")
const SimActions = preload("res://scripts/sim/sim_actions.gd")
const SimSandbox = preload("res://scripts/sim/sim_sandbox.gd")
const SimPowers = preload("res://scripts/sim/sim_powers.gd")
const SimDialogue = preload("res://scripts/sim/sim_dialogue.gd")
const SimFestival = preload("res://scripts/sim/sim_festival.gd")
const SimApprentice = preload("res://scripts/sim/sim_apprentice.gd")
const SimFollowers = preload("res://scripts/sim/sim_followers.gd")

var state: RefCounted
var nav = NavGrid.new()
var _stagger = 0
var economy: RefCounted
var death: RefCounted
var actions: RefCounted
var sandbox: RefCounted
var powers: RefCounted
var dialogue: RefCounted
var festival: RefCounted
var apprentice: RefCounted
var followers: RefCounted
## Hasil aksi terakhir terstruktur untuk HUD dan efek dunia:
## ok, text, at (koordinat penerima atau lokasi), float_text.
var last_result: Dictionary = {}


func _init(state_v: RefCounted) -> void:
	state = state_v
	nav.build(state.world)
	economy = SimEconomy.new(self)
	death = SimDeath.new(self)
	actions = SimActions.new(self)
	sandbox = SimSandbox.new(self)
	powers = SimPowers.new(self)
	dialogue = SimDialogue.new(self)
	festival = SimFestival.new(self)
	apprentice = SimApprentice.new(self)
	followers = SimFollowers.new(self)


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
	for person in state.persons:
		if person.alive and person.person_id != state.player_person_id \
				and person.health <= 0.0:
			death.kill_npc(person, "badan tidak kuat lagi")
	var me_now = state.player()
	if me_now != null and me_now.alive and me_now.health <= 0.0:
		death.die_and_respawn("badan tidak kuat lagi")
	_hourly_rules()
	festival.tick_check()
	apprentice.tick_check()
	followers.gather_check()


func _new_day() -> void:
	# Musim menggeser panen dan kebutuhan kayu bakar.
	var season_factor = {"semi": 1.15, "panas": 1.0,
		"gugur": 1.3, "dingin": 0.45}[state.season()]
	# Panen pagi per kapita warga desa, bukan 20 rata: inflow
	# lama bikin lumbung mentok cap dan festival selalu jadi.
	# 0,45 per warga kali faktor musim, ditambah hasil petani
	# kecil di _update_needs, membuat stok bisa tipis alami.
	for v in ["A", "B"]:
		var pop = 0
		for person in state.persons:
			if person.alive and person.village == v \
					and person.person_id != state.player_person_id:
				pop += 1
		state.field_by_village[v] = clampf(
			float(state.field_by_village[v])
			+ 0.45 * float(pop) * season_factor,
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
	economy._memory_decay_daily()
	economy._rumor_daily()
	powers._steam_daily()
	powers._magic_daily()
	economy._trade_between_villages()
	economy._tension_daily()
	festival._new_day()
	economy._ambition_daily()
	economy._corpse_and_house_daily()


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
	# Makhluk yang sudah mati tidak lagi menginjak ladang besoknya.
	if m == 540 and state.creature_alive \
			and state.creature_last_day != state.day:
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
		state.field_by_village["A"] = maxf(0.0, float(state.field_by_village["A"]) - damage)
		state.trust_by_village["A"] = clampf(float(state.trust_by_village["A"]) - 2.0, 0.0, 100.0)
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
			state.field_by_village[p.village] = float(state.field_by_village[p.village]) - 0.36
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
		p.health = clampf(p.health - minutes * 0.05, 0.0, 100.0)
	elif p.health < 100.0 and p.hunger < 70.0:
		p.health = clampf(p.health + minutes * 0.04, 0.0, 100.0)
	# Hasil kerja masuk ekonomi kecil desa.
	if p.activity == "kerja" and state.rng.randf() < 0.06:
		if p.job == "petani":
			state.field_by_village[p.village] = clampf(float(state.field_by_village[p.village]) + 0.5, 0.0, 120.0)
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
	if festival.is_gathering(p.village):
		p.activity = "pesta panen"
		return center + _person_offset(p, 3.2)
	p.activity = "kumpul"
	# Kepercayaan kuil tinggi menarik warga loyal berkumpul di kuil
	# sore hari, bukan cuma angka di HUD.
	if float(state.trust_by_village[p.village]) >= 70.0 and p.loyalty > 0.55:
		var temple = state.world.nearest(center, ["kuil"], 80.0)
		if temple != null:
			p.activity = "kumpul di kuil"
			return temple.pos + _person_offset(p, temple.radius + 1.8)
	return center + _person_offset(p, 3.2)


func _move_person(p) -> void:
	if state.tick_count < p.busy_until_tick:
		return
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
	# Target jadwal diperbarui berkala, bukan tiap tick. Warga yang
	# sudah tiba tidak menghitung ulang A star tiap tick: repath
	# hanya kalau tujuan jadwal berubah jauh, atau jalur kosong
	# padahal badan masih jauh dari tujuan.
	if (state.tick_count + p.person_id) % 45 == 0 or p.path.is_empty():
		var dest = _schedule_target(p)
		if dest.distance_to(p.target) > 2.5 \
				or (p.path.is_empty() and p.pos.distance_to(dest) > 1.0):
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
	# Badan menjaga diri saat ditinggal: makan dari bekal atau
	# lumbung desa terdekat, istirahat saat lelah berat. Pemain
	# tanpa pengawasan tidak mati beruntun tanpa sebab jelas.
	if not state.player_sleeping and p.hunger > 82.0:
		if p.food > 0:
			p.food -= 1
			p.hunger = clampf(p.hunger - 52.0, 0.0, 100.0)
			p.activity = "makan"
		else:
			var v = "A" if p.pos.distance_to(Geo.VILLAGE_A) \
				<= p.pos.distance_to(Geo.VILLAGE_B) else "B"
			if float(state.field_by_village[v]) > 1.0:
				state.field_by_village[v] = float(state.field_by_village[v]) - 0.36
				p.hunger = clampf(p.hunger - 42.0, 0.0, 100.0)
				p.activity = "makan"
	if not state.player_sleeping and p.fatigue > 88.0:
		p.activity = "istirahat"
		p.fatigue = clampf(p.fatigue - 0.35, 0.0, 100.0)
		p.hunger = clampf(p.hunger + 0.04, 0.0, 100.0)
		if p.health < 100.0 and p.hunger < 80.0:
			p.health = clampf(p.health + 0.03, 0.0, 100.0)
		return
	if state.player_sleeping:
		p.hunger = clampf(p.hunger + 0.03, 0.0, 100.0)
		p.fatigue = clampf(p.fatigue - 0.22, 0.0, 100.0)
		return
	p.hunger = clampf(p.hunger + 0.10, 0.0, 100.0)
	p.fatigue = clampf(p.fatigue + 0.07, 0.0, 100.0)
	if p.health < 100.0 and p.hunger < 75.0 and p.fatigue < 85.0:
		p.health = clampf(p.health + 0.02, 0.0, 100.0)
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
	"bohong": 5, "rayu": 5, "ancam": 5,
	"urunan-pesta": 5, "ambil-jatah": 5, "abaikan-pesta": 0,
	"minta-rawat": 30, "ajak-ikut": 5, "minta-bekal": 5,
	"titip-penerus": 10,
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
	if _cooldown_remaining(action, target_key) > 0:
		return true
	state.action_cooldowns[action + ":" + target_key] = \
		state.tick_count + cooldown_minutes
	return false


## Sisa jeda tanpa memasang cooldown baru. Preview dan cek
## prasyarat memakai ini supaya tap kosong tidak menghukum.
func _cooldown_remaining(action: String, target_key: String) -> int:
	var ready_at = int(state.action_cooldowns.get(
		action + ":" + target_key, -1))
	return maxi(0, ready_at - state.tick_count)



func _snapshot(me, near) -> Dictionary:
	return {"food": me.food, "wood": me.wood, "health": me.health,
		"hunger": me.hunger, "fatigue": me.fatigue,
		"near_health": near.health if near != null else -1.0,
		"near_food": near.food if near != null else -1,
		"near_name": near.display_name if near != null else "",
		"near_pos": near.pos if near != null else me.pos}


## Bungkus hasil aksi: penerima, lokasi, dan perubahan angka
## terbaca HUD tanpa menebak dari teks pesan.
func _finish(action: String, me, near, msg: String,
		before: Dictionary = {}) -> String:
	var ok = msg != ""
	for prefix in FAIL_PREFIXES:
		if msg.begins_with(prefix):
			ok = false
	var parts: Array[String] = []
	if not before.is_empty() and ok:
		var dfood = me.food - int(before["food"])
		var dwood = me.wood - int(before["wood"])
		if dfood != 0:
			parts.append("%+d pangan" % dfood)
		if dwood != 0:
			parts.append("%+d kayu" % dwood)
		var dhunger = int(round(me.hunger - float(before["hunger"])))
		if action == "makan" and dhunger != 0:
			parts.append("lapar %+d" % dhunger)
		var dhealth = int(round(me.health - float(before["health"])))
		if dhealth != 0 and action in ["sembuh", "minta-rawat", "kuasa", "buru"]:
			parts.append("badanmu %+d" % dhealth)
		if near != null and float(before["near_health"]) >= 0.0:
			var dn = int(round(near.health - float(before["near_health"])))
			if dn != 0:
				parts.append("%s badan %+d" % [near.display_name, dn])
	var at = me.pos
	if near != null and action in PERSON_ACTIONS:
		at = near.pos
	elif action in ["beri-makhluk", "sembah", "buru"]:
		at = creature_pos()
	last_result = {"ok": ok, "text": msg, "at": at, "action": action,
		"float_text": " · ".join(parts),
		"person_id": near.person_id if near != null else -1}
	return msg

const PERSON_ACTIONS = ["bicara", "bohong", "rayu", "ancam",
	"minta-rawat", "ajak-ikut", "minta-bekal", "titip-penerus",
	"beri-makanan", "ambil-makanan", "beri-kayu", "ambil-kayu",
	"pukul", "luruskan", "mengaku", "uap", "sembuh"]
const BUILDING_ACTIONS = ["ritual", "ramal", "tidur", "pompa",
	"hancurkan", "bantu"]
const FAIL_PREFIXES = ["Batal", "Dekati", "Tidak ada", "Butuh",
	"Cari rumah", "Tasmu kosong", "Kamu kosong", "Terlalu",
	"Tanah di depanmu", "Makhluk terlalu", "Makhluk kuno sudah",
	"Batu bara", "Bengkel kehabisan", "Langit baru", "Badanmu terlalu",
	"Tidak ada pesta", "Kamu sudah memilih", "Lumbung desa"]


## Kata kerja pemain. Sasaran terkunci ID sejak konteks tampil:
## orang lewat tidak mengambil alih, sasaran yang pergi atau
## berubah membatalkan aksi tanpa biaya dan tanpa waktu maju.
func do_action(action: String, target_person_id: int = -1,
		target_building_id: int = -1,
		facing: Vector2 = Vector2(0, 1)) -> String:
	var me = state.player()
	if me == null:
		return ""
	if not me.alive:
		return "Badanmu tumbang. Pakai debug untuk bangunkan."
	var near = nearest_person(me.pos, 4.2)
	var locked_building = null
	if target_person_id > 0 and action in PERSON_ACTIONS:
		var locked = state.person_by_id(target_person_id)
		if locked == null or not locked.alive \
				or locked.person_id == me.person_id \
				or me.pos.distance_to(locked.pos) > 5.2:
			return _finish(action, me, null,
				"Batal: sasaranmu sudah pergi atau berubah. Tidak ada biaya.")
		near = locked
	if target_building_id > 0 and action in BUILDING_ACTIONS:
		locked_building = state.building_by_id(target_building_id)
		if locked_building == null or locked_building.condition <= 0.0 \
				or me.pos.distance_to(locked_building.pos) \
				- locked_building.radius > 9.0:
			return _finish(action, me, near,
				"Batal: tempat sasaran sudah berubah. Tidak ada biaya.")
	var before = _snapshot(me, near)
	var msg = ""
	match action:
		"bicara":
			if near == null:
				return _finish(action, me, near, "Tidak ada warga cukup dekat untuk diajak bicara.", before)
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
			extra += festival.invite_text(near.village)
			if near.follows_id == me.person_id:
				extra += " Dia pengikutmu, minta bekal lewat Lainnya."
				if me.preferred_heir_id == near.person_id:
					extra += " Dia penerus titipanmu."
			elif near.follows_id >= 0:
				var leader = state.person_by_id(near.follows_id)
				if leader != null:
					extra += " Dia mengikuti %s." % leader.display_name
			if near.heal_progress >= 2:
				extra += " Dia sudah belajar Sembuh, minta dirawat lewat Lainnya."
			elif near.heal_progress == 1:
				extra += " Dia sedang belajar Sembuh di kuil."
			var accusation = dialogue.accusation_for(near, me.person_id)
			if not accusation.is_empty():
				extra += " Dia menuduhmu mengambil barang, %s. Jawab lewat Lainnya." % (
					"aku lihat sendiri"
					if String(accusation["origin_kind"]) == "langsung"
					else "aku dengar dari orang")
			msg = "%s (%s) lagi %s, sekarang %s.%s" % [
				near.display_name, near.job, near.activity, mood, extra]
		"bohong", "rayu", "ancam":
			msg = dialogue.answer(action, me, near)
			if msg.begins_with("Dekati") \
					or msg.begins_with("Tidak ada tuduhan") \
					or msg.begins_with("Tasmu kosong") \
					or msg.contains("baru saja mendengar"):
				return _finish(action, me, near, msg, before)
		"urunan-pesta", "ambil-jatah", "abaikan-pesta":
			msg = festival.choose(action, me)
			if msg.begins_with("Tidak ada pesta") \
					or msg.begins_with("Kamu sudah memilih") \
					or msg.begins_with("Tasmu kosong") \
					or msg.begins_with("Lumbung desa"):
				return _finish(action, me, near, msg, before)
		"minta-rawat":
			msg = apprentice.request_heal(me, near)
			if msg.begins_with("Dekati") \
					or msg.contains("belum belajar") \
					or msg.contains("terlalu lelah") \
					or msg.contains("terlalu lemah") \
					or msg.contains("baru bekerja") \
					or msg.contains("sudah merawat hari ini") \
					or msg.contains("cukup sehat") \
					or msg.contains("baru dirawat"):
				return _finish(action, me, near, msg, before)
		"ajak-ikut":
			msg = followers.invite(me, near)
			if msg.begins_with("Dekati") or msg.contains("sudah mengikuti") \
					or msg.contains("sudah mengikutimu") \
					or msg.contains("belum cukup setia") \
					or msg.contains("menolak ikut") \
					or msg.contains("belum punya ingatan") \
					or msg.contains("sudah tiga orang"):
				return _finish(action, me, near, msg, before)
		"minta-bekal":
			msg = followers.request_aid(me, near)
			if msg.begins_with("Dekati") or msg.contains("bukan pengikutmu") \
					or msg.contains("belum cukup lapar") \
					or msg.contains("sudah memberimu") \
					or msg.contains("cuma punya bekal") \
					or msg.contains("menolak"):
				return _finish(action, me, near, msg, before)
		"titip-penerus":
			msg = followers.designate_heir(me, near)
			if msg.begins_with("Dekati") \
					or msg.contains("bukan pengikutmu"):
				return _finish(action, me, near, msg, before)
		"beri-makanan", "ambil-makanan", "beri-kayu", "ambil-kayu":
			msg = actions._give_take(action, me, near)
			if msg.begins_with("Dekati") or msg.contains("tidak membawa") \
					or msg.contains("kamu kosong") or msg.contains("baru saja"):
				return _finish(action, me, near, msg, before)
		"bantu":
			msg = actions._help_work(me, near, locked_building)
			if msg.begins_with("Dekati") or msg.contains("terlalu lelah") \
					or msg.contains("sudah cukup dibantu") \
					or msg.begins_with("Bengkel kehabisan"):
				return _finish(action, me, near, msg, before)
		"makan":
			if me.food <= 0:
				return _finish(action, me, near, "Tidak ada makanan. Bantu kerja atau minta ke warga.", before)
			me.food -= 1
			me.hunger = clampf(me.hunger - 55.0, 0.0, 100.0)
			msg = "Kamu makan. Perut jauh lebih tenang."
		"tidur":
			return _finish(action, me, near, actions._sleep(me, locked_building), before)
		"pukul":
			if near == null:
				return _finish(action, me, near, "Tidak ada orang cukup dekat.", before)
			if _cooldown_blocked(action, str(near.person_id), 10):
				return _finish(action, me, near, "%s baru saja kena pukul, warga menahanmu." % near.display_name, before)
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
			msg = sandbox._build_structure(action, me, facing)
			if msg.begins_with("Butuh") or msg.begins_with("Terlalu") \
					or msg.begins_with("Tanah"):
				return _finish(action, me, near, msg, before)
		"hancurkan":
			msg = sandbox._destroy_structure(me, locked_building)
			if msg.begins_with("Tidak ada"):
				return _finish(action, me, near, msg, before)
		"buru", "sembah", "beri-makhluk":
			msg = powers._creature_action(action, me)
			if msg.begins_with("Makhluk terlalu jauh") \
					or msg.begins_with("Butuh") \
					or msg.begins_with("Baru saja") \
					or msg.begins_with("Makhluk kuno sudah mati"):
				return _finish(action, me, near, msg, before)
		"uap":
			msg = powers._steam_weapon(me, near)
			if msg.begins_with("Dekati") or msg.begins_with("Batu bara"):
				return _finish(action, me, near, msg, before)
		"ritual", "sembuh", "ramal":
			msg = powers._magic_action(action, me, near, locked_building)
			if msg.begins_with("Dekati") or msg.begins_with("Butuh") \
					or msg.begins_with("Sudah diramal") \
					or msg.begins_with("Tidak ada yang sakit") \
					or msg.contains("baru dirawat"):
				return _finish(action, me, near, msg, before)
		"tanah-naik", "tanah-turun":
			msg = sandbox._mutate_terrain(action, me)
			if msg.begins_with("Terlalu"):
				return _finish(action, me, near, msg, before)
		"mengaku":
			msg = actions._claim_identity(me, near)
			if msg.begins_with("Dekati"):
				return _finish(action, me, near, msg, before)
		"luruskan":
			msg = actions._clarify_rumor(me, near)
			if msg.begins_with("Dekati") or msg.begins_with("Tidak ada rumor"):
				return _finish(action, me, near, msg, before)
		"pompa":
			msg = sandbox._toggle_pump(me, locked_building)
			if msg.begins_with("Dekati"):
				return _finish(action, me, near, msg, before)
		"kuasa":
			if me.fatigue >= 95.0:
				return _finish(action, me, near, "Badanmu terlalu lelah untuk memanggil kuasa.", before)
			if _cooldown_blocked(action, "langit", 180):
				return _finish(action, me, near, "Langit baru saja menjawab, tunggu beberapa jam.", before)
			msg = powers._weather_power(me)
		_:
			return ""
	_advance(int(ACTION_MINUTES.get(action, 0)))
	return _finish(action, me, near, msg, before)


## Posisi sim makhluk, sama dengan jadwal visual: orbit sehari,
## arah ladang desa A jam 09.00, radius migrasi per musim.
func creature_radius() -> float:
	match state.season():
		"dingin": return 38.0
		"panas": return 52.0
	return 46.0


func creature_pos() -> Vector2:
	var radius = creature_radius()
	var angle = 2.793 + TAU * (float(state.minute_of_day) - 540.0) / 1440.0
	return Vector2(cos(angle), sin(angle)) * radius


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
	return "Debug: " + death.die_and_respawn("debug")


func debug_revive_player() -> String:
	var me = state.player()
	me.health = maxf(me.health, 60.0)
	me.hunger = clampf(me.hunger + 10.0, 0.0, 100.0)
	return "Debug: badan wajah baru dipulihkan."


func debug_force_tension() -> String:
	state.field_by_village["A"] = 10.0
	state.tension_food = true
	state.emit("tension", "Debug: lumbung dipaksa menipis.")
	return "Debug: ketegangan pangan dipaksa."

## Delegasi modul, API lama tetap untuk uji dan pemanggil luar.
func die_and_respawn(cause: String) -> String:
	return death.die_and_respawn(cause)


func kill_npc(person, cause: String) -> void:
	death.kill_npc(person, cause)


func _trade_between_villages() -> void:
	economy._trade_between_villages()


func _tension_daily() -> void:
	economy._tension_daily()


func _ambition_daily() -> void:
	economy._ambition_daily()


func _resolve_tension(how: String) -> void:
	economy._resolve_tension(how)


func _magic_daily() -> void:
	powers._magic_daily()


func _steam_daily() -> void:
	powers._steam_daily()

