extends RefCounted
## Fase 8: menjawab satu tuduhan pengambilan barang.
## Saksi langsung dan pembawa kabar dibedakan lewat origin_kind.
## Respons pribadi hanya diketahui pendengar, tidak menyebar otomatis.

const SimMarket = preload("res://scripts/sim/sim_market.gd")

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


## Tuduhan terkuat pendengar tentang pengambilan oleh pembicara.
## Kosong kalau tidak ada ingatan negatif soal Ambil oleh wajah ini.
func accusation_for(listener, speaker_id: int) -> Dictionary:
	if listener == null or not listener.alive:
		return {}
	var best: Dictionary = {}
	for m in listener.memories:
		if int(m.get("actor", -1)) != speaker_id:
			continue
		if float(m.get("strength", 0.0)) >= 0.0:
			continue
		var kind = String(m.get("kind", ""))
		var origin = String(m.get("origin_kind", "langsung"))
		var event_kind = String(m.get("event_kind", ""))
		var is_accusation = (kind == "ambil" and origin == "langsung") \
			or (kind == "rumor" and event_kind == "ambil")
		if not is_accusation:
			continue
		if best.is_empty() or absf(float(m["strength"])) \
				> absf(float(best["strength"])):
			best = m
	if best.is_empty():
		return {}
	return {"memory": best,
		"origin_kind": String(best.get("origin_kind", "langsung")),
		"rumor_id": int(best.get("rumor_id", -1))}


## Satu kalimat jatah hari ini dari mulut yang terlibat.
## Sebelum 12.45 penjaga mengumumkan aturannya, sesudahnya
## penerima, yang disalip, dan penjaga mengingat keputusannya
## saat itu, bukan menghitung ulang dari stok sekarang.
## Bicara tetap pendek, tidak menuduh pemain, tidak menambah
## rumor. Nama yang sudah hilang membuat kalimatnya dilewati.
func lunch_text(person) -> String:
	if person == null or not person.alive:
		return ""
	var rec: Dictionary = state.lunch_by_village.get(person.village, {})
	if int(rec.get("day", -1)) != state.day \
			or int(rec.get("recipient_id", -1)) < 0:
		if person.job == "penjaga lumbung" \
				and state.minute_of_day < 765.0:
			return "Jam 12.45 di alun-alun. Kalau tipis, keluarga dulu."
		return ""
	var keeper = state.person_by_id(int(rec.get("keeper_id", -1)))
	var recipient = state.person_by_id(int(rec.get("recipient_id", -1)))
	var skipped = state.person_by_id(int(rec.get("skipped_id", -1)))
	if keeper == null:
		return ""
	if person.person_id == keeper.person_id:
		if bool(rec.get("favor", false)):
			if recipient == null or skipped == null:
				return ""
			return "Tadi kudahulukan orang rumah. Waktu itu %s masih antre." \
				% skipped.display_name
		if recipient == null:
			return ""
		return "Mangkuk pertama tadi buat %s. Waktu itu dia paling lapar." \
			% recipient.display_name
	if recipient != null and person.person_id == recipient.person_id:
		if bool(rec.get("favor", false)):
			return "Tadi %s mendahulukanku. Stok waktu itu lagi tipis." \
				% keeper.display_name
		return "Tadi %s memanggilku duluan buat mangkuk pertama." \
			% keeper.display_name
	if skipped != null and person.person_id == skipped.person_id:
		if recipient == null:
			return ""
		return "Tadi aku masih antre waktu %s memanggil %s." % [
			keeper.display_name, recipient.display_name]
	return ""


## Satu kabar dari penawaran saat disapa. Utamakan rute untung,
## lalu harga biasa di desa si pedagang. Satu lapak utuh cukup.
func market_text(person) -> String:
	if person == null or not person.alive or person.job != "pedagang":
		return ""
	var stalls := {}
	for b in state.world.buildings:
		if b.kind == "pasar" and b.condition > 0.0:
			stalls[b.village] = true
	if stalls.is_empty():
		return "Semua lapak sudah roboh. Di mana lagi kami bisa berdagang?"
	var local := String(person.village)
	var news := ""
	for village in [local, "B" if local == "A" else "A"]:
		if not stalls.has(village):
			continue
		var sale := SimMarket.quote(state, village, false)
		if sale.ok and sale.market_wood == 2:
			var source := "B" if village == "A" else "A"
			var supply := SimMarket.quote(state, source, true)
			if stalls.has(source) and supply.ok:
				return "Di lapak %s, %d kayu dapat %d pangan. Bawa ke %s, laku %d kayu. Cari panji gandum!" % [
					source, supply.market_wood, SimMarket.FOOD_LOT, village, sale.market_wood]
			return "Bawa %d pangan ke lapak %s. Cari panji gandum, sekarang laku %d kayu!" % [
				SimMarket.FOOD_LOT, village, sale.market_wood]
		if news != "":
			continue
		var purchase := SimMarket.quote(state, village, true)
		if purchase.ok:
			news = "Punya kayu? Di lapak %s, %d kayu dapat %d pangan." % [
				village, purchase.market_wood, SimMarket.FOOD_LOT]
		elif sale.ok:
			news = "Di lapak %s, %d pangan laku %d kayu." % [
				village, SimMarket.FOOD_LOT, sale.market_wood]
	return news if news != "" else "Lapak masih berdiri, tapi tak ada yang bisa ditukar."


func _source_by_id(rumor_id: int) -> Dictionary:
	for rumor in state.rumors:
		if int(rumor.get("rumor_id", -2)) == rumor_id:
			return rumor
	return {}


## Satu putaran jawaban: bohong, rayu, atau ancam.
## Pilihan terikat ID pembicara, pendengar, dan kejadian lewat
## ingatan tuduhan yang dicek ulang di sini saat tap.
func answer(action: String, speaker, listener) -> String:
	if listener == null or not listener.alive:
		return "Dekati warga yang menuduhmu dulu."
	# Satu batas jarak yang sama dengan resolver, 5,2 unit.
	if speaker.pos.distance_to(listener.pos) > 5.2:
		return "Dekati %s dulu untuk menjawab tuduhannya." \
			% listener.display_name
	var accusation = accusation_for(listener, speaker.person_id)
	if accusation.is_empty():
		return "Tidak ada tuduhan pengambilan dari %s untuk dijawab." \
			% listener.display_name
	if action == "rayu" and speaker.food <= 0:
		return "Tasmu kosong, tidak ada pangan untuk merayu %s." \
			% listener.display_name
	if action == "rayu" and listener.hunger <= 70.0:
		return "%s menolak panganmu, perutnya tidak cukup lapar untuk melunak." \
			% listener.display_name
	if e._cooldown_blocked("jawab", str(listener.person_id), 240):
		return "%s baru saja mendengar jawabanmu, beri dia waktu." \
			% listener.display_name
	var memory: Dictionary = accusation["memory"]
	var origin = String(accusation["origin_kind"])
	match action:
		"bohong":
			if origin == "rumor":
				# Pembawa kabar bisa ragu, ingatan dan sumbernya
				# tinggal separuh, dan dia tidak kena sebar ulang.
				memory["strength"] = float(memory["strength"]) * 0.5
				var source = _source_by_id(int(accusation["rumor_id"]))
				if not source.is_empty():
					source["strength"] = float(source.get(
						"strength", 0.0)) * 0.5
					var clarified: Array = source.get("clarified_by", [])
					if listener.person_id not in clarified:
						clarified.append(listener.person_id)
					source["clarified_by"] = clarified
					var heard: Array = source.get("heard_by", [])
					if listener.person_id not in heard:
						heard.append(listener.person_id)
					source["heard_by"] = heard
				return "%s ragu. Kabar yang dia dengar mengecil, bantahanmu masuk akal baginya." \
					% listener.display_name
			# Saksi langsung mengingat kebohongan itu sendiri.
			state.remember(listener, "bohong", speaker.person_id, -2.0,
				"Pendatang menyangkal pengambilan yang kulihat sendiri.")
			state.add_reputation(listener.faction, speaker.person_id,
				0, -2.0, -1.0, 0, "Bohong pada " + listener.display_name)
			return "%s melihatnya sendiri. Bantahanmu dia ingat sebagai bohong." \
				% listener.display_name
		"rayu":
			if listener.hunger > 70.0:
				speaker.food -= 1
				listener.food += 1
				listener.hunger = clampf(listener.hunger - 18.0,
					0.0, 100.0)
				# Kind rayu sendiri, bukan beri: pangan penenang
				# tuduhan tidak membuka pintu pengikut fase 11.
				state.remember(listener, "rayu", speaker.person_id, 2.0,
					"Pendatang memberi makanan saat aku lapar.")
				return "%s menerima panganmu dan mengingat kebaikan itu. Bukti pengambilan tetap ada." \
					% listener.display_name
			return "%s menolak panganmu, perutnya tidak cukup lapar untuk melunak." \
				% listener.display_name
		"ancam":
			state.remember(listener, "ancam", speaker.person_id, -3.0,
				"Pendatang mengancamku soal tuduhan pengambilan.")
			state.add_reputation(listener.faction, speaker.person_id,
				3.0, -1.0, -2.0, 0, "Ancam " + listener.display_name)
			return "%s mundur ketakutan. Tuduhannya tetap hidup, dia akan menjaga jarak." \
				% listener.display_name
	return ""
