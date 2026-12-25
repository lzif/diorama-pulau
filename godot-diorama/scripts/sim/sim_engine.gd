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
const SimPromises = preload("res://scripts/sim/sim_promises.gd")
const SimResolve = preload("res://scripts/sim/sim_resolve.gd")

var state: RefCounted
var nav = NavGrid.new()
var _stagger = 0
var _workplaces := {}
var _destination_site: NavGrid.Access
var economy: RefCounted
var death: RefCounted
var actions: RefCounted
var sandbox: RefCounted
var powers: RefCounted
var dialogue: RefCounted
var festival: RefCounted
var apprentice: RefCounted
var followers: RefCounted
var resolver: RefCounted
var promises: RefCounted
## Hasil aksi terakhir terstruktur untuk HUD dan efek dunia:
## ok, text, at (koordinat penerima atau lokasi), float_text
## (perubahan tas pemain), target_float_text (perubahan di
## sasaran beri/ambil, kosong untuk aksi lain).
var last_result: Dictionary = {}
## ID sementara sasaran Bantu selama animasi kerja koordinator.
## Runtime saja, tidak masuk save, dan hanya dibaca _move_person
## supaya langkahnya tertahan tanpa dianggap sibuk oleh jatah,
## penyembuh, atau aturan lain. -1 berarti tidak ada tahanan.
var _held_person_id: int = -1


func _init(state_v: RefCounted) -> void:
	state = state_v
	nav.build(state.world)
	nav.recheck_paths(state.persons)
	economy = SimEconomy.new(self)
	death = SimDeath.new(self)
	actions = SimActions.new(self)
	sandbox = SimSandbox.new(self)
	powers = SimPowers.new(self)
	dialogue = SimDialogue.new(self)
	festival = SimFestival.new(self)
	apprentice = SimApprentice.new(self)
	followers = SimFollowers.new(self)
	resolver = SimResolve.new(self)
	promises = SimPromises.new(self)
	economy.check_recovery()
	# Save lama bisa membawa kombinasi sumur atau ladang roboh
	# tapi pompa hidup. Normalkan saat mesin dibuat, hasil lama
	# tidak ditagih balik.
	for v in ["A", "B"]:
		if bool(state.pump_by_village.get(v, false)) \
				and not state.world.irrigation_ready(v):
			state.pump_by_village[v] = false


## Tahan langkah satu warga selama animasi Bantu. Koordinator
## memanggil ini saat kerja dimulai, menggantikan penulisan
## busy_until_tick untuk Bantu. ID tidak sah melepas tahanan.
func hold_person_for_help(person_id: int) -> void:
	_held_person_id = person_id if person_id > 0 else -1


## Lepas tahanan Bantu. Tanpa argumen melepas apa pun yang
## tertahan, dengan ID hanya melepas kalau ID itu yang tertahan
## supaya pembatalan lama tidak melepas tahanan kerja baru.
## Koordinator wajib memanggil ini di jalur batal dan begitu
## animasi selesai, sebelum pemeriksaan upah dan commit.
func release_person_hold(person_id: int = -1) -> void:
	if person_id < 0 or person_id == _held_person_id:
		_held_person_id = -1


## ID warga yang langkahnya sedang tertahan, -1 kalau tidak ada.
func held_person_id() -> int:
	return _held_person_id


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
	# Selama giliran gerak, daftar dan kondisi bangunan tetap sama.
	# Buang hasil sebelum aturan lain bisa mengubah dunia.
	_workplaces = {Geo.VILLAGE_A: {}, Geo.VILLAGE_B: {}}
	for i in state.persons.size():
		var p = state.persons[i]
		if p.person_id == state.player_person_id or not p.alive:
			continue
		_move_person(p)
		# Kebutuhan dihitung staggered round-robin, warga jauh kasar.
		var stride = 6 if not p.coarse else 30
		if (state.tick_count + i) % stride == 0:
			_update_needs(p, float(stride))
	_workplaces.clear()
	_player_needs()
	for person in state.persons:
		if person.alive and person.person_id != state.player_person_id \
				and person.health <= 0.0:
			death.kill_npc(person, "badan tidak kuat lagi")
	var me_now = state.player()
	if me_now != null and me_now.alive and me_now.health <= 0.0:
		death.die_and_respawn("badan tidak kuat lagi")
	promises.tick_check()
	economy.lunch_check()
	_hourly_rules()
	economy.check_recovery()
	festival.tick_check()
	apprentice.tick_check()
	followers.gather_check()


func _new_day() -> void:
	# Musim menggeser panen dan kebutuhan kayu bakar.
	var season_factor = {"semi": 1.15, "panas": 1.0,
		"gugur": 1.3, "dingin": 0.45}[state.season()]
	# Panen pagi per kapita warga desa, bukan 20 rata: inflow
	# lama bikin lumbung mentok cap dan festival selalu jadi.
	# 0,39 per warga kali faktor musim, ditambah hasil petani
	# kecil di _update_needs, membuat stok bisa tipis alami.
	for v in ["A", "B"]:
		var pop = 0
		for person in state.persons:
			if person.alive and person.village == v \
					and person.person_id != state.player_person_id:
				pop += 1
		state.field_by_village[v] = clampf(
			float(state.field_by_village[v])
			+ 0.39 * float(pop) * season_factor,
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
	# Bengkel di atas sudah memakai baranya lebih dulu. Irigasi
	# butuh sumur dan ladang utuh, dan tambahan pangan hanya
	# mengisi ruang ke 120 tanpa membuang surplus di atasnya.
	# Mesin aktif tetap membakar bara di batas produksi.
	for v in ["A", "B"]:
		if bool(state.pump_by_village.get(v, false)):
			if not state.world.irrigation_ready(v):
				state.pump_by_village[v] = false
				continue
			if float(state.coal_by_village[v]) > 0.100001:
				state.coal_by_village[v] = float(state.coal_by_village[v]) - 0.1
				var stock = float(state.field_by_village[v])
				state.field_by_village[v] = stock \
					+ clampf(120.0 - stock, 0.0, 0.25)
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
		var rate := 0.0375 if state.world.sheltered(p.pos, state.minute_of_day) else 0.075
		p.fatigue = clampf(p.fatigue + minutes * rate, 0.0, 100.0)
	if p.hunger > 72.0:
		if p.food > 0:
			p.food -= 1
			p.hunger = clampf(p.hunger - 48.0, 0.0, 100.0)
			p.activity = "makan"
		elif economy.eat_from_granary(p):
			pass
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


func _arrival(p, building) -> Vector2:
	_destination_site = nav.sites.get(building)
	if _destination_site == null:
		return building.pos + _person_offset(p, building.radius + 1.6)
	return _destination_site.arrival(p.person_id)


func _schedule_target(p) -> Vector2:
	_destination_site = null
	var hour = state.minute_of_day / 60.0
	var center = Geo.VILLAGE_A if p.village == "A" else Geo.VILLAGE_B
	if hour >= 21.5 or hour < 5.5:
		p.activity = "tidur"
		var home = state.building_by_id(p.home_building_id)
		# Tidur di ambang rumahnya sendiri, bergeser per penghuni.
		# Alamat hilang, roboh, bukan rumah, atau beda desa jatuh
		# ke tujuan cadangan di pusat, bukan tidur di puing.
		if home != null and home.condition > 0.0 \
				and home.kind in ["rumah", "rumah-pemain"] \
				and home.village == p.village:
			return _arrival(p, home)
		return center + _person_offset(p, 3.0)
	if hour < 7.0:
		p.activity = "sarapan"
		return center + Vector2(3.0, 1.0) + _person_offset(p, 1.2)
	if hour < 12.0 or (hour >= 13.0 and hour < 17.0):
		p.activity = "kerja"
		var kind = "ladang" if p.job == "petani" or p.job == "penggembala" else \
			"kuil" if p.job == "pendeta" else \
			"bengkel" if p.job == "tukang bengkel" else \
			"pasar" if p.job == "pedagang" else "sumur"
		# Panggilan langsung di luar tick mendapat kamus lokal kosong.
		var by_kind: Dictionary = _workplaces.get(center, {})
		if not by_kind.has(kind):
			by_kind[kind] = state.world.nearest(center, [kind], 80.0)
		var b = by_kind[kind]
		if b != null:
			return _arrival(p, b)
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
			return _arrival(p, temple)
	return center + _person_offset(p, 3.2)


# Bila ambang tertutup, coba pelataran di depan, lalu tempat berkumpul.
# Simpan tujuan asli agar perubahan jadwal atau grid langsung membatalkan pengalihan.
func _route(p, dest: Vector2) -> void:
	p.target = dest
	nav.detours.erase(p.person_id)
	nav.retry_at.erase(p.person_id)
	p.path = nav.find_path(p.pos, dest)
	if not p.path.is_empty() and p.path.back() == dest:
		return
	if _destination_site != null:
		nav.detours[p.person_id] = true
		var site := _destination_site
		var side := 1.0 if p.person_id % 2 else -1.0
		for point in [site.door + site.front * 1.5 + site.right * side,
				site.door + site.front * 1.5 - site.right * side,
				(Geo.VILLAGE_A if p.village == "A" else Geo.VILLAGE_B) + _person_offset(p, 4.0)]:
			if nav.is_solid_at(point):
				continue
			if p.pos.is_equal_approx(point):
				p.path.clear()
				break
			var route := nav.find_path(p.pos, point)
			if route.back() == point:
				p.path = route
				break
	nav.retry_at[p.person_id] = state.tick_count + 45


func _move_person(p) -> void:
	# Tahanan Bantu hanya menahan langkah di sini. Jatah dan
	# aturan sibuk lain membaca busy_until_tick, bukan ID ini.
	if p.person_id == _held_person_id:
		return
	if state.tick_count < p.busy_until_tick:
		return
	# Reaksi sifat dan ingatan: warga yang mengingat perbuatan buruk
	# pemain menjaga jarak saat pemain mendekat.
	var me = state.player()
	if me != null and p.pos.distance_to(me.pos) < 3.2 \
			and state.memory_score(p, me.person_id) < -2.0:
		# Bila lurus membentur dinding, geser menyamping. Bahkan langkah
		# tangensial menambah jarak tanpa menembus tapak atau pagar.
		var away: Vector2 = me.pos.direction_to(p.pos) * 0.7
		for angle in [0.0, PI / 3, -PI / 3, PI / 2, -PI / 2]:
			var next: Vector2 = p.pos + away.rotated(angle)
			if next.distance_squared_to(me.pos) <= p.pos.distance_squared_to(me.pos) \
					or nav.blocked_step(p.pos, next) or state.world.walk_height(next) < 0.35:
				continue
			p.path.clear()
			p.pos = next
			p.activity = "menghindar"
			return
	# Selama berjalan cek jadwal berkala. Saat tiba cek tujuan tanpa
	# A* baru. Tunggu 45 tick untuk jalur buntu, kecuali grid berubah.
	if (state.tick_count + p.person_id) % 45 == 0 or p.path.is_empty():
		var dest = _schedule_target(p)
		var changed := not dest.is_equal_approx(p.target)
		var retry := int(nav.retry_at.get(p.person_id, 0))
		if changed or (p.path.is_empty() and state.tick_count >= retry \
				and not p.pos.is_equal_approx(dest)):
			_route(p, dest)
	if p.path.is_empty():
		return
	# Habiskan jatah langkah pada beberapa ruas pendek agar sel rapat
	# tidak memperlambat perjalanan. Interpolasi view juga harus bebas.
	var origin: Vector2 = p.pos
	var remaining := (0.78 + float(p.person_id % 5) * 0.055) \
		if not p.coarse else 0.62
	var replanned := false
	while remaining > 0.001 and not p.path.is_empty():
		var next: Vector2 = p.path[0]
		var speed: float = state.world.walk_speed(p.pos)
		var step: Vector2 = p.pos.move_toward(next, remaining * speed)
		if nav.blocked_step(origin, step):
			if origin == p.pos and not replanned:
				# Posisi lama dapat tersimpan di dalam tapak, misalnya sumur.
				# Cari sisi keluar terdekat sekali sebelum melepas sisa langkah.
				replanned = true
				_route(p, _schedule_target(p))
				continue
			if origin == p.pos:
				p.path.clear()
			break
		remaining -= p.pos.distance_to(step) / speed
		p.pos = step
		if step != next:
			break
		p.path.pop_front()


func _player_needs() -> void:
	var p = state.player()
	if p == null or not p.alive or state.catchup_mode:
		return
	# Pemain memilih sendiri kapan memakai bekal atau makan di alun-alun.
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
	var rate := 0.035 if state.world.sheltered(p.pos, state.minute_of_day) else 0.07
	p.fatigue = clampf(p.fatigue + rate, 0.0, 100.0)
	if p.health < 100.0 and p.hunger < 75.0 and p.fatigue < 85.0:
		p.health = clampf(p.health + 0.02, 0.0, 100.0)
	if p.hunger > 96.0 or p.fatigue > 98.0:
		# Lapar melemahkan badan. Selama ada pilihan makan, pemain
		# yang diam tetap bisa memutuskan nasib porsi terakhirnya.
		var can_eat = p.food > 0 or (p.pos.distance_to(Geo.VILLAGE_A) <= 10.0 and state.field_by_village.A > 1.0) \
			or (p.pos.distance_to(Geo.VILLAGE_B) <= 10.0 and state.field_by_village.B > 1.0)
		if not can_eat or p.health > 1.0:
			p.health = maxf(p.health - 0.05, 0.0)
	# Bahaya dasar: air dalam menenggelamkan badan lemah.
	if state.world.walk_height(p.pos) < -0.6:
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
	"janji-pangan": 5, "bicara": 5, "beri-makanan": 3, "ambil-makanan": 3,
	"beri-kayu": 3, "ambil-kayu": 3, "bantu": 45, "makan": 10, "makan-lumbung": 10,
	"pukul": 2, "kuasa": 15, "bangun-pagar": 30,
	"bangun-jalan": 10, "bangun-jembatan": 75, "bangun-lentera": 30,
	"bangun-pohon": 20, "hancurkan": 15, "pompa": 5,
	"bangun-rumah": 120, "bangun-alat": 60, "mengaku": 15, "tanah-naik": 45, "tanah-turun": 45,
	"bohong": 5, "rayu": 5, "ancam": 5,
	"urunan-pesta": 5, "ambil-jatah": 5,
	"minta-rawat": 30, "ajak-ikut": 5, "minta-bekal": 5,
	"beli-pangan": 10, "jual-pangan": 10,
	"bangun-gudang": 90, "ritual": 60, "bangun-mesin": 120, "bangun-tambang": 120,
	"uap": 5, "buru": 45, "sembah": 30, "beri-makhluk": 15, "sembuh": 30, "bangun-menara": 90, "bangun-tembok": 45,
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
		"near_hunger": near.hunger if near != null else -1.0,
		"near_food": near.food if near != null else -1,
		"near_wood": near.wood if near != null else -1,
		"near_name": near.display_name if near != null else "",
		"near_pos": near.pos if near != null else me.pos,
		"pos": me.pos}


## Bungkus hasil aksi terstruktur: ok, alasan gagal, biaya,
## sasaran, lokasi saat aksi dimulai, dan angka perubahan
## penerima. Gagal selalu nol efek, nol waktu, nol onboarding
## karena resolver menolak sebelum modul efek dipanggil.
func _finish(resolved: Dictionary, me, ok: bool, msg: String,
		before: Dictionary, after: Dictionary) -> String:
	var action = String(resolved["action"])
	var near = resolved.get("person", null)
	var parts: Array[String] = []
	if ok:
		var dfood = int(after["food"]) - int(before["food"])
		var dwood = int(after["wood"]) - int(before["wood"])
		if dfood != 0:
			parts.append("%+d pangan" % dfood)
		if dwood != 0:
			parts.append("%+d kayu" % dwood)
		var dhunger = int(round(float(after["hunger"])
			- float(before["hunger"])))
		if action == "makan" and dhunger != 0:
			parts.append("lapar %+d" % dhunger)
		var dhealth = int(round(float(after["health"])
			- float(before["health"])))
		if dhealth != 0 and action in ["sembuh", "minta-rawat",
				"kuasa", "buru", "tidur"]:
			parts.append("badanmu %+d" % dhealth)
		if near != null and float(before["near_health"]) >= 0.0:
			var dn = int(round(float(after["near_health"])
				- float(before["near_health"])))
			if dn != 0:
				parts.append("%s badan %+d" % [near.display_name, dn])
	# Angka di atas sasaran beri/ambil membaca perubahan sasaran
	# sendiri dari snapshot sebelum waktu maju, bukan tas pemain.
	# Ambil tidak mengarang kenaikan lapar, kayu tidak mengubah
	# lapar, dan lapar hanya tampil sebesar penurunan nyatanya.
	var target_float_text = ""
	if ok and near != null and action in ["beri-makanan",
			"ambil-makanan", "beri-kayu", "ambil-kayu",
			"rayu", "minta-bekal"]:
		var item = "kayu" if action.ends_with("kayu") else "pangan"
		var d_item = int(after["near_food"]) - int(before["near_food"]) \
			if item == "pangan" \
			else int(after["near_wood"]) - int(before["near_wood"])
		if d_item != 0:
			target_float_text = "%s %+d %s" % [
				near.display_name, d_item, item]
			if action in ["beri-makanan", "rayu"]:
				var d_near_hunger = int(round(
					float(after["near_hunger"])
					- float(before["near_hunger"])))
				if d_near_hunger != 0:
					target_float_text += " · lapar %+d" % d_near_hunger
	last_result = {"ok": ok, "text": msg, "action": action,
		"reason": "" if ok else String(resolved["reason"]),
		"cost": String(resolved["cost_text"]),
		"cost_text": String(resolved["cost_text"]),
		"cost_minutes": int(resolved["cost_minutes"]),
		"cost_resources": resolved["cost_resources"],
		"at": resolved["at"], "from": before["pos"],
		"to": resolved["at"],
		"float_text": " · ".join(parts),
		"target_float_text": target_float_text,
		"person_id": int(resolved["person_id"]),
		"building_id": int(resolved["building_id"]),
		"village": String(resolved["village"]),
		"food_delta": int(after["food"]) - int(before["food"]),
		"wood_delta": int(after["wood"]) - int(before["wood"])}
	return msg


## Kata kerja pemain satu pintu. Resolver yang sama dengan
## preview memvalidasi jenis lock, jarak, biaya, dan cooldown.
## ID yang masuk adalah sasaran eksplisit dari baris preview
## atau pemanggil API: jenis salah, sasaran pergi, atau tempat
## hancur batal nol biaya dan tidak diganti sasaran sebelah.
func do_action(action: String, target_person_id: int = -1,
		target_building_id: int = -1,
		facing: Vector2 = Vector2(0, 1),
		target_key: String = "", approved_spot := Vector2.INF) -> String:
	var me = state.player()
	if me == null:
		last_result = {"ok": false, "text": "", "action": action,
			"reason": "Tidak ada badan pemain.", "cost": "",
			"cost_text": "", "cost_minutes": 0, "cost_resources": {},
			"at": Vector2.ZERO, "from": Vector2.ZERO,
			"to": Vector2.ZERO, "float_text": "",
			"target_float_text": "",
			"person_id": -1, "building_id": -1, "village": ""}
		return ""
	var resolved = resolver.resolve(action, target_person_id,
		target_building_id, facing, true, target_key, approved_spot)
	var near = resolved.get("person", null)
	var building = resolved.get("building", null)
	var before = _snapshot(me, near)
	if not bool(resolved["ok"]):
		return _finish(resolved, me, false,
			String(resolved["reason"]), before, before)
	var msg = ""
	match action:
		"bicara":
			near.talk_actor = me.person_id
			near.talk_day = state.day
			var mood = "lapar" if near.hunger > 70.0 else \
				"lelah" if near.fatigue > 70.0 else "baik-baik saja"
			var greeting: String = dialogue.greeting(near, me)
			var extra = ""
			var promise_text = promises.person_text(near)
			if promise_text != "":
				extra += " " + promise_text
			if near.job == "petani" and near.village == "A" and state.creature_alive:
				extra += " Makhluk kuno lewat ladang jam 09.00."
			var lunch = dialogue.lunch_text(near)
			if lunch != "":
				extra += " " + lunch
			var market_news = dialogue.market_text(near)
			if market_news != "":
				extra += " " + market_news
			if state.tension_food \
					and near.village == state.tension_village:
				extra += " Lumbung lagi tipis, orang mulai cemas."
			if not bool(state.workshop_by_village.get(near.village, false)):
				extra += " Bengkel desa ini berhenti, batu bara habis."
			if not _cooldown_blocked(action, str(near.person_id), 30):
				state.add_reputation(near.faction, me.person_id, 0, 0.4, 0.6, 0,
					"Bicara dengan " + near.display_name)
			extra += festival.invite_text(near.village)
			if near.follows_id == me.person_id:
				extra += " Dia pengikutmu. Ketuk namanya untuk minta bekal."
			elif near.follows_id >= 0:
				var leader = state.person_by_id(near.follows_id)
				if leader != null:
					extra += " Dia mengikuti %s." % leader.display_name
			if near.heal_progress >= 2:
				extra += " Dia sudah belajar Sembuh. Ketuk namanya untuk minta dirawat."
			elif near.heal_progress == 1:
				extra += " Dia sedang belajar Sembuh di kuil."
			var accusation = dialogue.accusation_for(near, me.person_id)
			if not accusation.is_empty():
				extra += " Dia menuduhmu mengambil barang, %s. Ketuk namanya untuk menjawab." % (
					"aku lihat sendiri"
					if String(accusation["origin_kind"]) == "langsung"
					else "aku dengar dari orang")
			if greeting != "":
				msg = "%s · %s%s" % [near.display_name, greeting, extra]
			else:
				msg = "%s (%s) lagi %s, sekarang %s.%s" % [
					near.display_name, near.job, near.activity, mood, extra]
		"janji-pangan":
			msg = promises.make(me, near)
		"bohong", "rayu", "ancam":
			msg = dialogue.answer(action, me, near)
		"urunan-pesta", "ambil-jatah":
			msg = festival.choose(action, me, String(resolved["village"]))
		"minta-rawat":
			msg = apprentice.request_heal(me, near)
		"ajak-ikut":
			msg = followers.invite(me, near)
		"minta-bekal":
			msg = followers.request_aid(me, near)
		"beri-makanan", "ambil-makanan", "beri-kayu", "ambil-kayu":
			msg = actions._give_take(action, me, near)
		"beli-pangan", "jual-pangan":
			msg = actions._barter(me, resolved.village, resolved.plan)
		"bantu":
			msg = actions._help_work(me, near, building)
		"makan-lumbung":
			economy.eat_from_granary(me, resolved.village)
			msg = "Kamu makan di desa %s. Lapar −42, tas tetap utuh." % resolved.village
		"makan":
			me.food -= 1
			me.hunger = clampf(me.hunger - 55.0, 0.0, 100.0)
			msg = "Kamu makan. Perut jauh lebih tenang."
		"tidur":
			msg = actions._sleep(me, building)
		"pukul":
			_cooldown_blocked(action, str(near.person_id), 10)
			near.health = clampf(near.health - 12.0, 20.0, 100.0)
			near.fatigue = clampf(near.fatigue + 8.0, 0.0, 100.0)
			var pushed: Vector2 = near.pos + (near.pos - me.pos).normalized() * 1.2
			if not nav.blocked_step(near.pos, pushed):
				near.pos = pushed
			near.path.clear()
			state.add_reputation(near.faction, me.person_id,
				4.0 + near.fearfulness * 3.0, -3.0, -4.0, 0, "Pukul " + near.display_name)
			state.witness(me.pos, "pukul", me.person_id, -4.0,
				"Pendatang memukul %s." % near.display_name)
			state.emit("hit", "Kamu memukul %s di depan warga." % near.display_name,
				near.person_id, before["near_pos"])
			msg = "Kamu memukul %s. Warga yang melihat mengingat wajahmu." % near.display_name
		"bangun-area":
			msg = sandbox.area.apply(sandbox, resolved, me)
		"bangun-jalan", "bangun-jembatan", "bangun-lentera", "bangun-pagar", "bangun-pohon", "bangun-rumah", "bangun-alat", "bangun-gudang", "bangun-menara", "bangun-tembok", "bangun-mesin", "bangun-tambang":
			msg = sandbox._build_structure(action, me, facing, resolved.spot)
		"hancurkan":
			msg = sandbox._destroy_structure(me, building)
		"buru", "sembah", "beri-makhluk":
			msg = powers._creature_action(action, me)
		"uap":
			msg = powers._steam_weapon(me, near)
		"ritual", "sembuh":
			msg = powers._magic_action(action, me, near, building)
		"tanah-naik", "tanah-turun":
			msg = sandbox._mutate_terrain(action, me, resolved.spot)
		"mengaku":
			msg = actions._claim_identity(me, near)
		"pompa":
			msg = sandbox._toggle_pump(me, building)
		"kuasa":
			_cooldown_blocked(action, "langit", 180)
			msg = powers._weather_power(me)
	# Angka penerima diambil sebelum waktu maju, supaya tick
	# kebutuhan dan gerak warga tidak mengotori hasil aksi.
	# Tidur sudah memajukan waktu di dalam _sleep.
	economy.check_recovery()
	var after = _snapshot(me, near)
	if action != "tidur":
		_advance(int(resolved["cost_minutes"]))
	return _finish(resolved, me, true, msg, before, after)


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
	# Radius menyempit dekat dermaga selatan persis seperti view,
	# supaya gambar dan titik interaksi tidak pernah beda tempat.
	var dock_diff := absf(wrapf(angle - 1.48, -PI, PI))
	radius -= 7.5 * exp(-(dock_diff * dock_diff) / 0.045)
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


func _magic_daily() -> void:
	powers._magic_daily()


func _steam_daily() -> void:
	powers._steam_daily()

