extends RefCounted
## Aturan simulasi Fase 1a. Fixed tick dalam menit game, terpisah render.

const NavGrid = preload("res://scripts/sim/nav_grid.gd")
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
	state.field_food = clampf(state.field_food + 20.0, 0.0, 120.0)
	state.coal = clampf(state.coal + 3.0, 0.0, 40.0)
	state.temple_trust = clampf(state.temple_trust +
		(2.0 if state.field_food > 35.0 else -4.0), 0.0, 100.0)
	if state.field_food < 22.0 and not state.tension_food:
		state.tension_food = true
		state.emit("tension", "Lumbung menipis, desa mulai gelisah soal pangan.")
	elif state.field_food >= 35.0:
		state.tension_food = false


func _hourly_rules() -> void:
	var m = int(state.minute_of_day)
	if m % 60 != 0:
		return
	if state.coal > 0.0:
		state.coal = maxf(0.0, state.coal - 0.35)
		if not state.workshop_running:
			state.workshop_running = true
			state.emit("workshop", "Bengkel jalan lagi, batu bara tersedia.")
	elif state.workshop_running:
		state.workshop_running = false
		state.emit("workshop", "Bengkel berhenti, batu bara habis.")
	# Makhluk kuno lewat terjadwal pagi hari, dampak nyata ke ladang.
	if m == 540 and state.creature_last_day != state.day:
		state.creature_last_day = state.day
		var damage = state.rng.randf_range(2.0, 6.0)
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
		elif state.field_food > 1.0:
			state.field_food -= 0.3
			p.hunger = clampf(p.hunger - 42.0, 0.0, 100.0)
			p.activity = "makan"
	if p.hunger > 96.0:
		p.health = clampf(p.health - minutes * 0.05, 35.0, 100.0)
	elif p.health < 100.0 and p.hunger < 70.0:
		p.health = clampf(p.health + minutes * 0.04, 0.0, 100.0)
	# Hasil kerja masuk ekonomi kecil desa.
	if p.activity == "kerja" and state.rng.randf() < 0.06:
		if p.job == "petani":
			state.field_food = clampf(state.field_food + 1.6, 0.0, 120.0)
		elif p.job == "tukang bengkel" and state.workshop_running:
			p.wood += 1
		elif p.job == "tukang kayu":
			p.wood += 1


func _schedule_target(p) -> Vector2:
	var hour = state.minute_of_day / 60.0
	var center = Geo.VILLAGE_A if p.village == "A" else Geo.VILLAGE_B
	if hour >= 21.5 or hour < 5.5:
		p.activity = "tidur"
		var home = state.building_by_id(p.home_building_id)
		return home.pos + Vector2(3.6, 0.0) if home != null else center
	if hour < 7.0:
		p.activity = "sarapan"
		return center + Vector2(3.0, 1.0)
	if hour < 12.0 or (hour >= 13.0 and hour < 17.0):
		p.activity = "kerja"
		var kind = "ladang" if p.job == "petani" or p.job == "penggembala" else \
			"kuil" if p.job == "pendeta" else \
			"bengkel" if p.job == "tukang bengkel" else \
			"pasar" if p.job == "pedagang" else "sumur"
		var b = state.world.nearest(center, [kind], 80.0)
		if b != null:
			return b.pos + Vector2(b.radius + 1.6, 0.0)
		return center
	if hour < 13.0:
		p.activity = "makan siang"
		return center + Vector2(-3.0, -1.0)
	p.activity = "kumpul"
	return center + Vector2(state.rng.randf_range(-4, 4),
		state.rng.randf_range(-3, 3))


func _move_person(p) -> void:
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
	var speed = 0.055 if not p.coarse else 0.04
	if to.length() < 0.25:
		p.path.pop_front()
	else:
		p.pos += to.normalized() * minf(speed, to.length())


func _player_needs() -> void:
	var p = state.player()
	if p == null or not p.alive:
		return
	p.hunger = clampf(p.hunger + 0.10, 0.0, 100.0)
	p.fatigue = clampf(p.fatigue + 0.07, 0.0, 100.0)
	if p.hunger > 96.0 or p.fatigue > 98.0:
		p.health = clampf(p.health - 0.05, 20.0, 100.0)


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


## Kata kerja pemain. Mengembalikan pesan hasil untuk HUD.
func do_action(action: String) -> String:
	var me = state.player()
	if me == null:
		return ""
	if not me.alive:
		return "Badanmu tumbang. Pakai debug untuk bangunkan."
	var near = nearest_person(me.pos, 4.2)
	match action:
		"bicara":
			if near == null:
				return "Tidak ada warga cukup dekat untuk diajak bicara."
			var mood = "lapar" if near.hunger > 70.0 else \
				"lelah" if near.fatigue > 70.0 else "baik-baik saja"
			var extra = ""
			if state.tension_food:
				extra = " Lumbung lagi tipis, orang mulai cemas."
			elif not state.workshop_running:
				extra = " Bengkel berhenti, batu bara habis."
			state.add_reputation(near.faction, me.person_id, 0, 0.4, 0.6, 0)
			return "%s (%s) lagi %s, sekarang %s.%s" % [
				near.display_name, near.job, near.activity, mood, extra]
		"beri-ambil":
			if near == null:
				return "Dekati warga dulu untuk beri atau ambil barang."
			if me.food > 0:
				me.food -= 1
				near.food += 1
				near.hunger = clampf(near.hunger - 18.0, 0.0, 100.0)
				state.add_reputation(near.faction, me.person_id, 0, 1.0, 2.0, -1.0)
				return "Kamu memberi makanan ke %s." % near.display_name
			if near.food > 0:
				near.food -= 1
				me.food += 1
				state.add_reputation(near.faction, me.person_id, 1.5, -1.0, -1.5, 2.0)
				return "Kamu mengambil makanan dari %s. Dia melihatnya." % near.display_name
			return "%s tidak membawa makanan, kamu juga kosong." % near.display_name
		"bantu":
			var b = state.world.nearest(me.pos,
				["ladang", "bengkel", "kuil", "pasar", "sumur"], 7.0)
			if b == null and near == null:
				return "Dekati ladang, bengkel, kuil, pasar, atau warga untuk bantu kerja."
			me.fatigue = clampf(me.fatigue + 9.0, 0.0, 100.0)
			me.hunger = clampf(me.hunger + 5.0, 0.0, 100.0)
			if b != null and b.kind == "bengkel":
				if not state.workshop_running:
					state.coal += 2.0
					return "Kamu mengangkut batu bara, bengkel bisa jalan lagi."
				me.wood += 1
				return "Kamu bantu di bengkel, dapat kayu dan upah terima kasih."
			if b != null and b.kind == "kuil":
				state.temple_trust = clampf(state.temple_trust + 2.0, 0.0, 100.0)
				state.add_reputation("kuil", me.person_id, 0, 1.5, 1.0, 0)
				me.food += 1
				return "Kamu bantu bersih-bersih kuil, diberi makanan."
			state.field_food = clampf(state.field_food + 2.5, 0.0, 120.0)
			me.food += 1
			if near != null:
				state.add_reputation(near.faction, me.person_id, 0, 1.0, 1.0, -0.5)
			return "Kamu bantu kerja, desa dapat pangan, kamu dapat makanan."
		"makan":
			if me.food <= 0:
				return "Tidak ada makanan. Bantu kerja atau minta ke warga."
			me.food -= 1
			me.hunger = clampf(me.hunger - 55.0, 0.0, 100.0)
			return "Kamu makan. Perut jauh lebih tenang."
		"tidur":
			var bed = state.world.nearest(me.pos, ["rumah", "kuil"], 6.5)
			if bed == null:
				return "Cari rumah atau kuil untuk tidur aman malam ini."
			var before = state.minute_of_day
			var target_minute = 360.0
			var advance = int(target_minute - before)
			if advance <= 0:
				advance += 1440
			for i in advance:
				tick()
			me.fatigue = clampf(me.fatigue - 75.0, 0.0, 100.0)
			me.health = clampf(me.health + 18.0, 0.0, 100.0)
			return "Kamu tidur sampai pagi. Desa sudah bergerak tanpamu."
		"pukul":
			if near == null:
				return "Tidak ada orang cukup dekat."
			near.health = clampf(near.health - 12.0, 20.0, 100.0)
			near.fatigue = clampf(near.fatigue + 8.0, 0.0, 100.0)
			near.pos += (near.pos - me.pos).normalized() * 1.2
			near.path.clear()
			state.add_reputation(near.faction, me.person_id,
				4.0 + near.fearfulness * 3.0, -3.0, -4.0, 0)
			state.emit("hit", "Kamu memukul %s di depan warga." % near.display_name,
				near.person_id, near.pos)
			return "Kamu memukul %s. Warga yang melihat mengingat wajahmu." % near.display_name
		"kuasa":
			return _weather_power(me)
	return ""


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
		state.add_reputation("kuil", me.person_id, 2.0, 3.0, 1.0, 0)
		state.emit("weather", "Hujan singkat turun tidak merata.", me.person_id, strike)
		return "Langit menjawab miring, hujan turun di ladang. %d warga melihat.%s" % [
			witnesses, hurt]
	state.field_food = maxf(0.0, state.field_food - 3.0)
	state.temple_trust = clampf(state.temple_trust - 3.0, 0.0, 100.0)
	state.add_reputation("kuil", me.person_id, 5.0, -2.0, -2.0, 0)
	state.emit("weather", "Petir menyambar dekat desa.", me.person_id, strike)
	return "Petir menyambar meleset dan merusak tepi ladang. %d warga melihat.%s" % [
		witnesses, hurt]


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
