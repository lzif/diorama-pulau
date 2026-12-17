extends RefCounted
## Tiga kuasa: magic, steampunk, makhluk kuno, kuasa cuaca.
## Modul aturan yang dipanggil SimEngine. State dibagi, bukan disalin.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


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
		for v in ["A", "B"]:
			state.trust_by_village[v] = clampf(
				float(state.trust_by_village[v]) - 2.0, 0.0, 100.0)
		state.emit("cult",
			"Desa menunggu mukjizat berikutnya, kerja ladang melambat.")
		for v in ["A", "B"]:
			state.field_by_village[v] = maxf(0.0,
				float(state.field_by_village[v]) - 1.0)
	# Nabi Lumbung tidak lagi diberikan dari ketergantungan global
	# ke wajah pemain saat itu. Haknya dicek per pelaku di
	# _check_nabi saat kontribusi mukjizatnya bertambah.


## Hak Nabi Lumbung: ketergantungan dunia dan kontribusi pribadi
## pelaku keduanya di atas 75. Gelar lama dipertahankan, wajah
## baru mulai dari nol dan tidak mewarisi gelar ini.
func _check_nabi(actor) -> void:
	if actor == null or state.dependence <= 75.0 \
			or actor.miracle_contrib <= 75.0:
		return
	if state.has_title("kuil", "Nabi Lumbung", actor.person_id):
		return
	state.titles.append({"faction": "kuil", "title": "Nabi Lumbung",
		"person_id": actor.person_id, "day": state.day})
	state.add_chronicle("gelar",
		"Pengikut menyebut %s Nabi Lumbung." % actor.display_name)
	state.emit("title", "Gelar baru dari kuil: Nabi Lumbung",
		actor.person_id)


## Satu fungsi efek Sembuh untuk pemain dan murid warga.
## Biaya 3 kesehatan dan 12 lelah, pemulihan sampai 25,
## cooldown pasien 360 menit. Pasien dan saksi mengenal
## penyembuh, hormat kuil naik untuk pelaku bila bersaksi.
func apply_heal(healer, patient) -> int:
	healer.fatigue = clampf(healer.fatigue + 12.0, 0.0, 100.0)
	healer.health = clampf(healer.health - 3.0, 0.0, 100.0)
	patient.health = clampf(patient.health + 25.0, 0.0, 100.0)
	state.action_cooldowns["sembuh:" + str(patient.person_id)] = \
		state.tick_count + 360
	state.remember(patient, "sembuh", healer.person_id, 3.5,
		"%s menyembuhkanku." % healer.display_name)
	var witnesses = state.witness(healer.pos, "sembuh",
		healer.person_id, 2.0,
		"%s menyembuhkan %s." % [healer.display_name,
			patient.display_name])
	state.belief_by_village[patient.village] = clampf(
		float(state.belief_by_village[patient.village]) + 4.0, 0.0, 100.0)
	state.dependence = clampf(state.dependence + 3.0, 0.0, 100.0)
	healer.miracle_contrib += 3.0
	if witnesses > 0:
		state.add_reputation("kuil", healer.person_id, 0, 3.0, 0, 0)
	_check_nabi(healer)
	return witnesses


## Pasien Sembuh yang sah untuk pemain: warga terkunci bila ada,
## selain itu warga sakit terdekat dalam radius. Null bila tidak ada.
func heal_patient(me, locked = null):
	if locked != null:
		return locked if locked.alive and locked.health < 85.0 \
			and locked.pos.distance_to(me.pos) <= 5.2 else null
	var best = null
	var best_d = 5.2
	for person in state.persons:
		if person.alive and person.person_id != me.person_id \
				and person.health < 85.0:
			var d = person.pos.distance_to(me.pos)
			if d <= best_d:
				best_d = d
				best = person
	return best


func _magic_action(action: String, me, near, locked_temple = null) -> String:
	if action == "sembuh":
		var patient = heal_patient(me, near)
		if patient == null:
			return "Tidak ada yang sakit cukup dekat untuk disembuhkan. Badan di bawah 85 yang bisa dirawat."
		if e._cooldown_remaining("sembuh", str(patient.person_id)) > 0:
			return "%s baru dirawat, badannya butuh jeda sebelum Sembuh lagi." % patient.display_name
		apply_heal(me, patient)
		return "Kamu menyembuhkan %s, badanmu -3 dan lelah +12. Dia pulih 25." % patient.display_name
	var temple = locked_temple if locked_temple != null \
		else state.world.nearest(me.pos, ["kuil"], 7.0)
	if temple == null:
		return "Dekati kuil untuk %s." % action
	var v = temple.village
	if action == "ramal":
		if e._cooldown_blocked("ramal", v, 1440):
			return "Sudah diramal hari ini di kuil desa %s, langit tidak berubah secepat itu." % v
		var forecast = "Makhluk kuno lewat ladang jam 09.00"
		if state.tension_food:
			forecast += ", lumbung desa %s sedang genting" % state.tension_village
		forecast += ", musim %s." % state.season()
		state.trust_by_village[v] = clampf(
			float(state.trust_by_village[v]) + 1.0, 0.0, 100.0)
		return "Ramalan cuaca: " + forecast
	# Ritual panen: sesaji dicek sebelum cooldown dipasang, tap
	# dengan tas kosong tidak mengunci ritual seharian.
	if me.food < 1:
		return "Butuh 1 makanan untuk sesaji ritual. Jeda ritual tidak terpakai."
	if e._cooldown_blocked("ritual", v, 1440):
		return "Butuh jeda, ritual desa %s sudah dilakukan hari ini." % v
	me.food -= 1
	me.fatigue = clampf(me.fatigue + 10.0, 0.0, 100.0)
	state.last_ritual_day = state.day
	state.belief_by_village[v] = clampf(
		float(state.belief_by_village[v]) + 6.0, 0.0, 100.0)
	state.trust_by_village[v] = clampf(
		float(state.trust_by_village[v]) + 4.0, 0.0, 100.0)
	state.dependence = clampf(state.dependence + 6.0, 0.0, 100.0)
	if state.witness(temple.pos, "ritual", me.person_id, 2.5,
			"Pendatang memimpin ritual panen.") > 0:
		me.miracle_contrib += 6.0
		_check_nabi(me)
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
	if e._cooldown_blocked("uap", str(near.person_id), 30):
		return "Ketel uap masih panas, tunggu sebentar."
	state.coal_by_village[village] = float(state.coal_by_village[village]) - 1.0
	near.health = clampf(near.health - 16.0, 0.0, 100.0)
	near.pos += (near.pos - me.pos).normalized() * 2.2
	near.path.clear()
	state.witness(me.pos, "uap", me.person_id, -4.5,
		"Pendatang menyembur %s dengan uap." % near.display_name)
	state.add_reputation("bengkel", me.person_id, 4.0, 1.0, -2.0, 0)
	state.add_reputation("warga", me.person_id, 4.0, -2.0, -3.0, 0)
	if near.health <= 0.0:
		e.kill_npc(near, "semburan uap pendatang")
		return "Semburan uap membunuh %s. Desa melihatnya." % near.display_name
	return "Semburan uap menghantam %s. Bengkel terkesan, warga takut." % near.display_name


func _creature_action(action: String, me) -> String:
	if not state.creature_alive:
		return "Makhluk kuno sudah mati, bangkainya jadi cerita desa."
	var pos = e.creature_pos()
	if me.pos.distance_to(pos) > 16.0:
		return "Makhluk terlalu jauh, dekati jalur lewatnya. Ramal memberi tahu jadwalnya."
	if action == "beri-makhluk":
		if me.food < 2:
			return "Butuh 2 makanan untuk memberi makhluk kuno. Jeda tidak terpakai."
		if e._cooldown_blocked("beri-makhluk", "makhluk", 720):
			return "Baru saja diberi makan, makhluk kuno kenyang dan acuh."
		me.food -= 2
		state.creature_mood = clampf(state.creature_mood + 18.0, -100.0, 100.0)
		state.witness(me.pos, "makhluk", me.person_id, 2.0,
			"Pendatang memberi makan makhluk kuno.")
		return "Makhluk kuno makan pelan, jalurnya menjauhi ladang."
	if action == "sembah":
		if e._cooldown_blocked("sembah", "makhluk", 720):
			return "Baru saja disembah, makhluk kuno tidak peduli pengulangan. Warga juga bosan."
		me.fatigue = clampf(me.fatigue + 6.0, 0.0, 100.0)
		var sembah_village = "A" if me.pos.distance_to(Geo.VILLAGE_A) \
			<= me.pos.distance_to(Geo.VILLAGE_B) else "B"
		state.belief_by_village[sembah_village] = clampf(
			float(state.belief_by_village[sembah_village]) + 5.0, 0.0, 100.0)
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
			return e.die_and_respawn("ekor makhluk kuno")
		return "Makhluk kuno tumbang. Daging melimpah, kuil berduka, ladang aman."
	if me.health <= 0.0:
		return e.die_and_respawn("ekor makhluk kuno")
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
	var weather_village = "A" if me.pos.distance_to(Geo.VILLAGE_A) \
		<= me.pos.distance_to(Geo.VILLAGE_B) else "B"
	if state.rng.randf() < 0.55:
		state.field_by_village[weather_village] = clampf(
			float(state.field_by_village[weather_village]) + 4.0, 0.0, 120.0)
		state.trust_by_village[weather_village] = clampf(
			float(state.trust_by_village[weather_village]) + 3.0, 0.0, 100.0)
		if witnesses > 0:
			state.add_reputation("kuil", me.person_id, 2.0, 3.0, 1.0, 0)
			state.witness(me.pos, "kuasa", me.person_id, 2.5,
				"Pendatang memanggil hujan.")
		state.emit("weather", "Hujan singkat turun tidak merata.", me.person_id, strike, "hujan")
		return "Langit menjawab miring, hujan turun di ladang. %d warga melihat.%s" % [
			witnesses, hurt]
	state.field_by_village[weather_village] = maxf(0.0,
		float(state.field_by_village[weather_village]) - 3.0)
	state.trust_by_village[weather_village] = clampf(
		float(state.trust_by_village[weather_village]) - 3.0, 0.0, 100.0)
	if witnesses > 0:
		state.add_reputation("kuil", me.person_id, 5.0, -2.0, -2.0, 0)
		state.witness(me.pos, "kuasa", me.person_id, -3.0,
			"Pendatang memanggil petir merusak ladang.")
	state.emit("weather", "Petir menyambar dekat desa.", me.person_id, strike, "petir")
	return "Petir menyambar meleset dan merusak tepi ladang. %d warga melihat.%s" % [
		witnesses, hurt]
