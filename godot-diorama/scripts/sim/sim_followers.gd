extends RefCounted
## Fase 11: orang yang memilih ikut.
## Satu warga hidup satu panutan hidup, maksimal tiga pengikut
## per panutan, tanpa rantai atau lingkaran. Syaratnya ingatan
## langsung kuat tentang pemberian atau penyembuhan, bukan
## rumor gelar atau klaim wajah. Bantuan bekal bisa ditolak
## demi lapar sendiri, krisis desa, atau hormat faksi negatif.

const MAX_FOLLOWERS = 3
const MIN_LOYALTY = 0.55
const MIN_MEMORY = 2.0
const AID_DIST = 4.2
## Bekal lahir dari lumbung desa pengikut sendiri, bukan dari
## udara: tas diisi sampai dua porsi, tiap porsi memotong stok
## desa 1. Lantai stok 30 menjaga cadangan di atas ambang
## krisis 22, desa krisis tidak mengisi tas. Aid tetap sekali
## sehari, jadi ini bukan loop farming tak terbatas.
const RESTOCK_FOOD_CAP = 2
const RESTOCK_STOCK_FLOOR = 30.0

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


## Ingatan langsung terkuat tentang pemberian atau penyembuhan
## oleh calon panutan. Rumor dengan kekuatan sama tidak cukup.
func direct_good_memory(person, leader_id: int) -> float:
	var best = 0.0
	for m in person.memories:
		if int(m.get("actor", -1)) != leader_id:
			continue
		if String(m.get("origin_kind", "langsung")) != "langsung":
			continue
		if String(m.get("kind", "")) not in ["beri", "sembuh"]:
			continue
		best = maxf(best, float(m.get("strength", 0.0)))
	return best


## Ingatan langsung pengambilan yang masih hidup memblokir
## ajakan, walau kekuatannya belum -3. Tanpa ini korban curi
## bisa dirayu pakai pangan curiannya lalu diajak ikut.
func has_live_theft_memory(person, leader_id: int) -> bool:
	for m in person.memories:
		if int(m.get("actor", -1)) == leader_id \
				and String(m.get("origin_kind", "langsung")) == "langsung" \
				and String(m.get("kind", "")) == "ambil" \
				and float(m.get("strength", 0.0)) < 0.0:
			return true
	return false


func has_bad_direct_memory(person, leader_id: int) -> bool:
	for m in person.memories:
		if int(m.get("actor", -1)) == leader_id \
				and String(m.get("origin_kind", "langsung")) == "langsung" \
				and float(m.get("strength", 0.0)) <= -3.0:
			return true
	return false


func followers_of(leader_id: int) -> Array:
	var out: Array = []
	for p in state.persons:
		if p.alive and p.follows_id == leader_id:
			out.append(p)
	return out


## Syarat memilih panutan, dipakai ajakan pemain, pemilihan
## mandiri saat kumpul, dan suksesi fase 12S.
func can_follow(person, leader) -> bool:
	if person == null or leader == null:
		return false
	if not person.alive or not leader.alive:
		return false
	if person.person_id == leader.person_id:
		return false
	if person.loyalty < MIN_LOYALTY:
		return false
	if direct_good_memory(person, leader.person_id) < MIN_MEMORY:
		return false
	if has_bad_direct_memory(person, leader.person_id):
		return false
	if has_live_theft_memory(person, leader.person_id):
		return false
	# Tanpa rantai atau lingkaran: panutan tidak mengikuti siapa
	# pun, dan calon pengikut tidak sedang diikuti calon panutan.
	if leader.follows_id >= 0:
		return false
	if followers_of(leader.person_id).size() >= MAX_FOLLOWERS:
		return false
	return true


func invite(me, near) -> String:
	if near == null:
		return "Dekati warga yang pernah kamu tolong untuk diajak ikut."
	if near.follows_id == me.person_id:
		return "%s sudah mengikutimu." % near.display_name
	if near.follows_id >= 0:
		var leader = state.person_by_id(near.follows_id)
		return "%s sudah mengikuti %s." % [near.display_name,
			leader.display_name if leader != null else "orang lain"]
	if me.follows_id >= 0:
		return "Kamu sedang mengikuti orang lain, tidak bisa memimpin pengikut."
	if near.loyalty < MIN_LOYALTY:
		return "%s belum cukup setia untuk ikut siapa pun." \
			% near.display_name
	if has_bad_direct_memory(near, me.person_id) \
			or has_live_theft_memory(near, me.person_id):
		return "%s masih mengingat perbuatan burukmu, dia menolak ikut." \
			% near.display_name
	if direct_good_memory(near, me.person_id) < MIN_MEMORY:
		return "%s belum punya ingatan langsung kuat tentang bantuanmu." \
			% near.display_name
	if followers_of(me.person_id).size() >= MAX_FOLLOWERS:
		return "Pengikutmu sudah tiga orang, %s tidak bisa ikut." \
			% near.display_name
	near.follows_id = me.person_id
	state.emit("follower", "%s sekarang mengikutimu." % near.display_name,
		near.person_id, near.pos)
	return "%s memilih mengikutimu. Pekerjaan rumah dan faksinya tetap." \
		% near.display_name


## Isi tas pengikut dari lumbung desanya sendiri sampai dua
## porsi. Dipanggil saat kumpul sore dan saat bekal diminta
## tapi tas kurang. Krisis dan lantai stok menahan isi ulang.
func restock_from_lumbung(follower) -> bool:
	var moved = false
	while follower.food < RESTOCK_FOOD_CAP:
		if state.tension_food \
				and state.tension_village == follower.village:
			break
		var stock = float(state.field_by_village[follower.village])
		if stock <= RESTOCK_STOCK_FLOOR:
			break
		state.field_by_village[follower.village] = stock - 1.0
		follower.food += 1
		moved = true
	return moved


## Alasan penolakan bekal, kosong kalau boleh memberi. Urutan:
## sudah memberi, lapar sendiri, krisis, faksi, baru bekal,
## supaya isi ulang lumbung tidak jalan sebelum penolakan
## yang lebih mendasar diputuskan.
func aid_refusal(follower, leader) -> String:
	if follower.last_aid_day == state.day:
		return "hari ini"
	if follower.hunger > 70.0:
		return "lapar"
	if state.tension_food and state.tension_village == follower.village:
		return "krisis"
	var rep: Array = state.reputation.get(
		follower.faction + ":" + str(leader.person_id), [0, 0, 0, 0])
	if float(rep[1]) < 0.0:
		return "faksi"
	if follower.food < 2:
		return "bekal"
	return ""


## Penolakan bekal sesudah isi ulang yang benar-benar bisa
## mencapai dua porsi. Resolver preview memakai ini, eksekusi
## tidak mengisi tas sebagian lalu menolak.
func aid_refusal_after_restock(follower, leader) -> String:
	var refusal = aid_refusal(follower, leader)
	if refusal != "bekal":
		return refusal
	var needed = RESTOCK_FOOD_CAP - follower.food
	var stock = float(state.field_by_village[follower.village])
	if stock > RESTOCK_STOCK_FLOOR + float(needed - 1):
		return ""
	return "bekal"


func _give_aid(follower, leader) -> void:
	follower.food -= 1
	leader.food += 1
	follower.last_aid_day = state.day
	# Bantuan tidak menambah reputasi lagi.


func request_aid(me, near) -> String:
	if near == null:
		return "Dekati pengikutmu untuk minta bekal."
	if near.follows_id != me.person_id:
		return "%s bukan pengikutmu." % near.display_name
	if me.hunger <= 70.0:
		return "Perutmu belum cukup lapar untuk minta bekal %s." \
			% near.display_name
	if aid_refusal_after_restock(near, me) == "" \
			and aid_refusal(near, me) == "bekal":
		restock_from_lumbung(near)
	match aid_refusal(near, me):
		"hari ini":
			return "%s sudah memberimu bekal hari ini." % near.display_name
		"bekal":
			return "%s cuma punya bekal untuk dirinya sendiri." \
				% near.display_name
		"lapar":
			return "%s juga lapar, dia menolak demi perutnya sendiri." \
				% near.display_name
		"krisis":
			return "Desa %s lagi krisis pangan, %s menolak memberi bekal." % [
				near.village, near.display_name]
		"faksi":
			return "Faksi %s memusuhimu, %s menolak membantumu." % [
				near.faction, near.display_name]
	_give_aid(near, me)
	return "%s memberimu seporsi bekal dari tasnya, diisi dari lumbung desanya." % near.display_name


## Cek saat kumpul sore: putus ikatan buruk, pemilihan mandiri
## ke NPC, bantuan otomatis ke panutan NPC yang lapar.
func gather_check() -> void:
	if int(state.minute_of_day) != 1020:
		return
	# Ingatan langsung -3 atau lebih buruk memutus ikatan.
	for p in state.persons:
		if p.alive and p.follows_id >= 0:
			var leader = state.person_by_id(p.follows_id)
			if leader == null or not leader.alive \
					or has_bad_direct_memory(p, leader.person_id):
				p.follows_id = -1
	for p in state.persons:
		if p.preferred_heir_id >= 0:
			var heir = state.person_by_id(p.preferred_heir_id)
			if heir == null or not heir.alive \
					or heir.follows_id != p.person_id:
				p.preferred_heir_id = -1
	# Warga tanpa panutan memilih NPC dari ingatan langsung
	# terkuat, seri lewat ID panutan.
	for p in state.persons:
		if not p.alive or p.follows_id >= 0 \
				or p.person_id == state.player_person_id:
			continue
		if p.loyalty < MIN_LOYALTY:
			continue
		var best = null
		var best_strength = 0.0
		for candidate in state.persons:
			if candidate.person_id == state.player_person_id:
				continue
			if not can_follow(p, candidate):
				continue
			var strength = direct_good_memory(p, candidate.person_id)
			if strength > best_strength + 0.0001 or (best != null
					and absf(strength - best_strength) <= 0.0001
					and candidate.person_id < best.person_id):
				best = candidate
				best_strength = strength
		if best != null:
			p.follows_id = best.person_id
			state.emit("follower", "%s memilih mengikuti %s." % [
				p.display_name, best.display_name],
				p.person_id, p.pos)
	# Tas pengikut diisi dari lumbung desanya saat kumpul,
	# supaya bekal besok lahir dari ekonomi desa.
	for p in state.persons:
		if p.alive and p.follows_id >= 0:
			restock_from_lumbung(p)
	# Bantuan otomatis ke panutan NPC yang lapar dan dekat.
	for p in state.persons:
		if not p.alive or p.follows_id < 0:
			continue
		var leader = state.person_by_id(p.follows_id)
		if leader == null or not leader.alive \
				or leader.person_id == state.player_person_id:
			continue
		if leader.hunger <= 70.0:
			continue
		if p.pos.distance_to(leader.pos) >= AID_DIST:
			continue
		if aid_refusal(p, leader) == "bekal":
			restock_from_lumbung(p)
		if aid_refusal(p, leader) != "":
			continue
		_give_aid(p, leader)
		state.emit("follower", "%s memberi bekal ke %s." % [
			p.display_name, leader.display_name], p.person_id, p.pos)


## Titip penerus ke satu pengikut selama masih hidup.
func designate_heir(me, near) -> String:
	if near == null:
		return "Dekati pengikutmu untuk menitipkan penerus."
	if near.follows_id != me.person_id:
		return "%s bukan pengikutmu, titip penerus hanya ke pengikut." \
			% near.display_name
	me.preferred_heir_id = near.person_id
	return "Kamu menitipkan penerus ke %s. Pengikut lain boleh menolaknya nanti." \
		% near.display_name


func _faction_hostile(follower, candidate) -> bool:
	var rep: Array = state.reputation.get(
		follower.faction + ":" + str(candidate.person_id),
		[0, 0, 0, 0])
	return float(rep[1]) < 0.0


## Fase 12S suksesi: daftar pengikut hidup diambil sebelum
## pemutusan. Calon titipan yang masih sah didahulukan, tanpa
## titipan sah pengikut paling ambisius seri lewat ID. Pengikut
## lain hanya memilih calon itu bila syarat fase 11 terpenuhi
## dan faksinya tidak memusuhi calon. Sisanya pergi, kelompok
## bisa pecah atau bubar. Satu keputusan, satu entri kronik.
## Gelar reputasi jabatan rumah utang tidak berpindah.
func on_death(person) -> void:
	if person == null:
		return
	var group = followers_of(person.person_id)
	var heir_id = person.preferred_heir_id
	person.follows_id = -1
	person.preferred_heir_id = -1
	for p in state.persons:
		if p.preferred_heir_id == person.person_id:
			p.preferred_heir_id = -1
	for p in group:
		p.follows_id = -1
	if group.is_empty():
		return
	var candidate = null
	for p in group:
		if p.person_id == heir_id:
			candidate = p
	if candidate == null:
		var ranked = group.duplicate()
		ranked.sort_custom(func(a, b):
			if absf(a.ambition - b.ambition) > 0.0001:
				return a.ambition > b.ambition
			return a.person_id < b.person_id)
		candidate = ranked[0]
	var joined: Array[String] = []
	var left: Array[String] = []
	for p in group:
		if p.person_id == candidate.person_id:
			continue
		if can_follow(p, candidate) \
				and not _faction_hostile(p, candidate):
			p.follows_id = candidate.person_id
			joined.append(p.display_name)
		else:
			left.append(p.display_name)
	var text: String
	if joined.is_empty():
		text = "Sesudah %s mati, pengikutnya bubar. %s pergi sendiri%s." % [
			person.display_name, candidate.display_name,
			"" if left.is_empty() else ", " + ", ".join(left) + " ikut pergi"]
	else:
		text = "Sesudah %s mati, %s memimpin sisa pengikutnya: %s ikut%s." % [
			person.display_name, candidate.display_name,
			", ".join(joined),
			"" if left.is_empty() else ", " + ", ".join(left) + " pergi"]
	state.add_chronicle("suksesi", text)
	state.emit("succession", text, candidate.person_id, candidate.pos)
