extends RefCounted
## Fase 10: warga belajar Sembuh dan merawat atas namanya sendiri.
## Satu pemeriksaan pukul 19.00 per desa: belajar di kuil utuh
## bersama pendeta hidup, lalu satu perawatan oleh murid yang
## sudah mahir sebelum cek dimulai. Tanpa tick bersarang, murid
## dijadwalkan sibuk 30 menit. Perawatan kuil harian lama tetap
## anonim tanpa kredit belajar atau gelar.

const CHECK_MINUTE = 1140.0
const TEMPLE_EDGE_DIST = 5.0
const PATIENT_DIST = 5.0

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


func tick_check() -> void:
	if int(state.minute_of_day) != int(CHECK_MINUTE):
		return
	# Penyembuh yang boleh melayani adalah yang sudah mahir
	# sebelum cek dimulai, bukan yang baru lulus malam ini.
	var masters_before: Dictionary = {}
	for v in ["A", "B"]:
		var ids: Array = []
		for p in state.persons:
			if p.alive and p.village == v and p.heal_progress >= 2 \
					and p.person_id != state.player_person_id:
				ids.append(p.person_id)
		masters_before[v] = ids
	for v in ["A", "B"]:
		_learn(v)
	for v in ["A", "B"]:
		_serve(v, masters_before[v])


func _edge_dist(person, building) -> float:
	return person.pos.distance_to(building.pos) - building.radius


func _learn(village: String) -> void:
	var temple = state.world.find_kind("kuil", village)
	if temple == null or temple.condition <= 0.0:
		return
	if float(state.belief_by_village[village]) < 45.0:
		return
	var priest = null
	for p in state.persons:
		if p.alive and p.village == village and p.job == "pendeta" \
				and _edge_dist(p, temple) <= TEMPLE_EDGE_DIST:
			priest = p
			break
	if priest == null:
		return
	var candidates: Array = []
	for p in state.persons:
		if not p.alive or p.village != village \
				or p.person_id == state.player_person_id \
				or p.job == "pendeta" or p.heal_progress >= 2 \
				or p.heal_last_learn_day == state.day:
			continue
		if _edge_dist(p, temple) <= TEMPLE_EDGE_DIST:
			candidates.append(p)
	if candidates.is_empty():
		return
	# Murid yang sudah mulai didahulukan, lalu loyalitas
	# tertinggi, lalu ID terkecil.
	candidates.sort_custom(func(a, b):
		if a.heal_progress != b.heal_progress:
			return a.heal_progress > b.heal_progress
		if absf(a.loyalty - b.loyalty) > 0.0001:
			return a.loyalty > b.loyalty
		return a.person_id < b.person_id)
	var student = candidates[0]
	student.heal_progress += 1
	student.heal_last_learn_day = state.day
	student.activity = "belajar sembuh"
	if student.heal_progress >= 2:
		state.add_chronicle("belajar",
			"%s desa %s belajar Sembuh dari pendeta." % [
				student.display_name, village])
		state.emit("learn",
			"%s sekarang bisa menyembuhkan warga." % student.display_name,
			student.person_id, student.pos)
	else:
		state.emit("learn",
			"%s mulai belajar Sembuh di kuil desa %s." % [
				student.display_name, village],
			student.person_id, student.pos)


func _best_patient(healer):
	var best = null
	for p in state.persons:
		if not p.alive or p.person_id == healer.person_id:
			continue
		if state.catchup_mode \
				and p.person_id == state.player_person_id:
			# Badan pemain tidak dirawat otomatis saat catch-up.
			continue
		if p.health >= 85.0:
			continue
		if p.pos.distance_to(healer.pos) > PATIENT_DIST:
			continue
		if state.tick_count < int(state.action_cooldowns.get(
				"sembuh:" + str(p.person_id), -1)):
			continue
		if best == null or p.health < best.health - 0.0001 \
				or (absf(p.health - best.health) <= 0.0001
					and p.person_id < best.person_id):
			best = p
	return best


func _serve(village: String, master_ids: Array) -> void:
	if int(state.heal_service_day.get(village, -1)) == state.day:
		return
	var healers: Array = []
	for pid in master_ids:
		var p = state.person_by_id(int(pid))
		if p != null and p.alive and p.health > 3.0 \
				and p.fatigue < 92.0 \
				and state.tick_count >= p.busy_until_tick:
			healers.append(p)
	healers.sort_custom(func(a, b): return a.person_id < b.person_id)
	for healer in healers:
		var patient = _best_patient(healer)
		if patient == null:
			continue
		e.powers.apply_heal(healer, patient)
		healer.busy_until_tick = state.tick_count + 30
		healer.activity = "merawat warga"
		state.heal_service_day[village] = state.day
		state.emit("heal", "%s menyembuhkan %s." % [
			healer.display_name, patient.display_name],
			healer.person_id, healer.pos)
		return


## Pemain minta dirawat langsung. Syarat badan dan jarak sama
## dengan giliran mandiri, termasuk satu layanan per desa per
## hari. Jawaban menyebut nama pelaku dan alasan penolakan.
func request_heal(me, near) -> String:
	if near == null:
		return "Dekati warga yang sudah belajar Sembuh."
	if near.heal_progress < 2:
		return "%s belum belajar Sembuh." % near.display_name
	if me.health >= 85.0:
		return "%s melihat badanmu masih cukup sehat." % near.display_name
	if near.health <= 3.0:
		return "%s terlalu lemah untuk merawatmu." % near.display_name
	if near.fatigue >= 92.0:
		return "%s terlalu lelah untuk merawatmu sekarang." \
			% near.display_name
	if state.tick_count < near.busy_until_tick:
		return "%s baru bekerja merawat orang, tunggu dia selesai." \
			% near.display_name
	if int(state.heal_service_day.get(near.village, -1)) == state.day:
		return "Penyembuh desa %s sudah merawat hari ini, kembali besok." \
			% near.village
	if state.tick_count < int(state.action_cooldowns.get(
			"sembuh:" + str(me.person_id), -1)):
		return "Badanmu baru dirawat, tunggu beberapa jam."
	e.powers.apply_heal(near, me)
	near.busy_until_tick = state.tick_count + 30
	near.activity = "merawat warga"
	state.heal_service_day[near.village] = state.day
	return "%s merawatmu, badanmu pulih. Dia ikut lelah." \
		% near.display_name
