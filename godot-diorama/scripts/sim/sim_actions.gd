extends RefCounted
## Kata kerja pemain: beri ambil, barter, bantu, tidur, luruskan, mengaku.
## Modul aturan yang dipanggil SimEngine. State dibagi, bukan disalin.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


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
	if e._cooldown_blocked(action, str(near.person_id), 60):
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
		var promise_result: String = e.promises.delivered(me, near) if item == "makanan" else ""
		return "Kamu memberi %s ke %s." % [item, near.display_name] + promise_result
	state.add_reputation(near.faction, me.person_id, 1.5, -1.0, -1.5, 2.0)
	if state.tension_food and item == "makanan" \
			and near.village == state.tension_village:
		state.tension_exploit += 1
		if state.tension_exploit >= 3:
			e._resolve_tension("manfaatkan")
	state.witness(me.pos, "ambil", me.person_id, -2.5,
		"Pendatang mengambil %s dari %s." % [item, near.display_name])
	return "Kamu mengambil %s dari %s. Dia melihatnya." % [item, near.display_name]


## Terapkan penawaran yang baru lolos resolver, sebelum waktu maju.
## Stok desa berubah tepat berkebalikan dengan tas. Bonus penuntasan
## krisis masuk sesudah pangan diserahkan supaya barter selalu utuh.
func _barter(me, village: String, plan: Dictionary) -> String:
	me.food += plan.food_delta
	me.wood += plan.wood_delta
	state.field_by_village[village] -= plan.food_delta
	state.wood_by_village[village] -= plan.wood_delta
	var msg := "Pasar %s · %+d pangan · %+d kayu" % [
		village, plan.food_delta, plan.wood_delta]
	if plan.market_help > 0:
		state.tension_help = plan.market_help
		if plan.market_help >= 3:
			e._resolve_tension("bantu")
			msg += " · Krisis selesai"
		else:
			msg += " · Bantuan %d/3" % plan.market_help
	return msg


## Satu rencana bantu murni untuk preview dan eksekusi.
## Menghitung desa, kemajuan bantuan krisis, bonus penyelesaian,
## produksi, jenis upah, dan kepastiannya tanpa mengubah state
## dan tanpa mengundi RNG. Bonus krisis masuk sebelum produksi
## dan upah, persis urutan eksekusi, jadi tombol tidak pernah
## menjanjikan hasil yang berbeda dari yang diterima.
func help_plan(me, near, locked_place = null) -> Dictionary:
	var b = locked_place if locked_place != null else state.world.nearest(
		me.pos, ["ladang", "bengkel", "kuil", "pasar", "sumur"], 7.0)
	var plan := {"building": b, "person": near, "village": "",
		"branch": "none", "wage_kind": "tanpa", "wage_text": "",
		"wage_short": "tanpa upah", "certain": false,
		"production": 0.0, "bonus": 0.0, "help_progress": state.tension_help,
		"completes_tension": false, "field_before": 0.0,
		"field_after": 0.0, "has_tool": false}
	if b == null and near == null:
		plan["wage_text"] = "dekati tempat kerja atau warga"
		return plan
	var village = b.village if b != null else near.village
	plan["village"] = village
	plan["field_before"] = float(state.field_by_village[village])
	plan["field_after"] = plan["field_before"]
	if b != null and b.kind == "bengkel":
		plan["branch"] = "bengkel"
		if not bool(state.workshop_by_village.get(b.village, false)):
			plan["wage_kind"] = "bara"
			plan["wage_short"] = "angkut bara"
			plan["wage_text"] = "angkut bara, bengkel desa %s jalan lagi" % b.village
		elif float(state.coal_by_village[b.village]) < 0.5:
			plan["wage_text"] = "bengkel kehabisan bara, belum ada hasil"
		else:
			plan["wage_kind"] = "kayu"
			plan["wage_short"] = "upah 1 kayu"
			plan["certain"] = true
			plan["wage_text"] = "upah 1 kayu, bara desa %s -0,5" % b.village
		return plan
	# Kemajuan krisis hanya dari tempat lokal desa krisis, bukan
	# bantu warga langsung dan bukan bengkel. Bonus penyelesaian
	# 18 pangan masuk lumbung sebelum produksi dan upah dihitung.
	var helps_tension = state.tension_food and b != null \
		and b.village == state.tension_village
	if helps_tension:
		plan["help_progress"] = state.tension_help + 1
		plan["completes_tension"] = plan["help_progress"] >= 3
	if plan["completes_tension"]:
		plan["bonus"] = clampf(120.0 - plan["field_before"], 0.0, 18.0)
		plan["field_after"] = plan["field_before"] + plan["bonus"]
	if b != null and b.kind == "kuil":
		plan["branch"] = "kuil"
		if plan["field_after"] > 40.0:
			plan["wage_kind"] = "surplus-mungkin"
			plan["wage_short"] = "pangan mungkin"
			plan["wage_text"] = "percaya desa %s naik, pangan mungkin dari surplus" % village
		else:
			plan["wage_short"] = "percaya naik"
			plan["wage_text"] = "percaya desa %s naik, tanpa upah pangan" % village
		return plan
	plan["branch"] = "pangan"
	for rec_b in state.world.buildings:
		if rec_b.kind == "alat" and rec_b.condition > 0.0 \
				and rec_b.owner_person_id == me.person_id:
			plan["has_tool"] = true
			break
	if plan["field_after"] < 90.0:
		plan["production"] = minf(
			4.0 if plan["has_tool"] else 2.5,
			90.0 - plan["field_after"])
	plan["field_after"] = plan["field_after"] + plan["production"]
	if plan["field_after"] > 25.0:
		plan["wage_kind"] = "pangan"
		plan["wage_short"] = "upah 1 pangan"
		plan["certain"] = true
		plan["wage_text"] = "upah 1 pangan dari lumbung desa %s" % village
	elif plan["field_after"] >= 22.0:
		# Ambang pilih kasih 22 dan ambang upah di atas 25 beda.
		# Hasil sudah mengangkat stok keluar kelas tipis, jadi
		# teksnya tidak lagi bilang lumbung tipis.
		plan["wage_text"] = "Tanpa upah · pangan untuk desa"
	else:
		plan["wage_text"] = "lumbung desa %s tipis, tanpa upah pangan" % village
	return plan


## Angka hasil produksi dengan koma desimal, tanpa nol ekor.
static func _fmt_amount(value: float) -> String:
	var text = "%.2f" % value
	while text.ends_with("0"):
		text = text.left(text.length() - 1)
	if text.ends_with("."):
		text = text.left(text.length() - 1)
	return text.replace(".", ",")


## Upah bantu yang akan diterima, dari rencana yang sama
## dengan eksekusi supaya tombol tidak menjanjikan yang lain.
func help_wage(me, near, locked_place = null) -> String:
	return String(help_plan(me, near, locked_place)["wage_text"])


func _help_work(me, near, locked_place = null) -> String:
	var plan = help_plan(me, near, locked_place)
	var b = plan["building"]
	if b == null and near == null:
		return "Dekati ladang, bengkel, kuil, pasar, atau warga untuk bantu kerja."
	if me.fatigue >= 92.0:
		return "Badanmu terlalu lelah untuk kerja, tidur dulu."
	if b != null and b.kind == "bengkel" \
			and bool(state.workshop_by_village.get(b.village, false)) \
			and float(state.coal_by_village[b.village]) < 0.5:
		return "Bengkel kehabisan batu bara, kerja belum menghasilkan apa-apa. Tidak ada biaya."
	var target_key = str(b.building_id) if b != null else "warga" + str(near.person_id)
	if e._cooldown_blocked("bantu", target_key, 240):
		return "Tempat ini sudah cukup dibantu untuk sekarang, kembali nanti."
	me.fatigue = clampf(me.fatigue + 9.0, 0.0, 100.0)
	me.hunger = clampf(me.hunger + 5.0, 0.0, 100.0)
	var village = String(plan["village"])
	if plan["branch"] == "bengkel":
		if plan["wage_kind"] == "bara":
			state.coal_by_village[b.village] = clampf(
				float(state.coal_by_village[b.village]) + 2.0, 0.0, 40.0)
			return "Kamu mengangkut batu bara, bengkel desa %s bisa jalan lagi." % b.village
		state.coal_by_village[b.village] = float(state.coal_by_village[b.village]) - 0.5
		me.wood += 1
		return "Kamu bantu di bengkel, dapat 1 kayu hasil olahan."
	# Bonus penyelesaian diterapkan tepat sekali lewat jalur
	# krisis yang sama, sebelum produksi dan upah rencana.
	if state.tension_food and b != null \
			and b.village == state.tension_village:
		state.tension_help = int(plan["help_progress"])
		if plan["completes_tension"]:
			e._resolve_tension("bantu")
	if plan["branch"] == "kuil":
		state.trust_by_village[village] = clampf(
			float(state.trust_by_village[village]) + 2.0, 0.0, 100.0)
		if state.witness(b.pos, "bantu-kuil", me.person_id, 1.2,
				"Pendatang membantu kuil.") > 0:
			state.add_reputation("kuil", me.person_id, 0, 1.5, 1.0, 0)
		# Makanan dari kuil hanya kalau lumbung surplus sesudah
		# bonus, dan tidak selalu. Undian hanya saat selesai,
		# tidak pernah di preview.
		if float(state.field_by_village[village]) > 40.0 \
				and state.rng.randf() < 0.5:
			state.field_by_village[village] = float(state.field_by_village[village]) - 1.0
			me.food += 1
			return "Kamu bantu bersih-bersih kuil, diberi makanan dari surplus."
		return "Kamu bantu bersih-bersih kuil. Kepercayaan warga naik, perut tetap urusanmu."
	# Ladang, pasar, sumur, atau bantu warga langsung. Produksi
	# dan upah persis rencana: hasil sebelum upah di atas 25
	# membayar 1 pangan, di bawahnya lumbung tipis tanpa upah.
	state.field_by_village[village] = float(plan["field_after"])
	if near != null:
		state.remember(near, "bantu", me.person_id, 1.5,
			"Pendatang membantu kerja.")
		state.add_reputation(near.faction, me.person_id, 0, 1.0, 1.0, -0.5)
	if plan["wage_kind"] == "pangan":
		state.field_by_village[village] = float(state.field_by_village[village]) - 1.0
		me.food += 1
		return "Kamu bantu kerja, desa dapat pangan, kamu dapat makanan."
	if float(plan["field_after"]) >= 22.0:
		return "Kamu bantu kerja, desa dapat %s pangan. Tanpa upah · pangan untuk desa." \
			% _fmt_amount(float(plan["production"]))
	return "Kamu bantu kerja, desa dapat pangan. Lumbung tipis, tidak ada upah makanan."


## Rencana tidur yang sama untuk preview tombol dan eksekusi:
## tempat, menit maju, jam bangun, dan bayaran atau utang.
func sleep_timing() -> Dictionary:
	var minute = state.minute_of_day
	var advance: int
	var nap = false
	if minute >= 360.0 and minute < 1020.0:
		advance = 120
		nap = true
	else:
		advance = int(360.0 - minute)
		if advance <= 0:
			advance += 1440
		advance = mini(advance, 840)
	return {"advance": advance, "nap": nap,
		"wake": int(minute + advance) % 1440}


func sleep_plan(me, locked_bed = null) -> Dictionary:
	var bed = locked_bed if locked_bed != null else state.world.nearest(
		me.pos, ["rumah", "kuil", "rumah-pemain"], 6.5)
	if bed == null:
		return {}
	var timing = sleep_timing()
	var advance: int = timing["advance"]
	var nap: bool = timing["nap"]
	var pay = ""
	if bed.kind == "rumah" and bed.owner_person_id > 0 \
			and bed.owner_person_id != me.person_id:
		pay = "bayar 1 pangan ke pemilik" if me.food > 0 \
			else "tanpa pangan jadi utang ke pemilik"
	elif bed.kind == "rumah-pemain" and bed.owner_person_id != me.person_id:
		pay = "menempati rumah tokoh lama, tagihan ikut"
	return {"bed": bed, "advance": advance, "nap": nap,
		"wake": int(timing["wake"]), "pay": pay}


func _sleep(me, locked_bed = null) -> String:
	var plan = sleep_plan(me, locked_bed)
	if plan.is_empty():
		return "Cari rumah atau kuil untuk tidur aman malam ini."
	var bed = plan["bed"]
	var advance: int = plan["advance"]
	var nap: bool = plan["nap"]
	var sleep_note = ""
	if bed.kind == "rumah" and bed.owner_person_id > 0 \
			and bed.owner_person_id != me.person_id:
		# Tidur di rumah warga butuh izin yang dibayar makanan,
		# atau jadi utang yang diingat pemiliknya.
		var owner = state.person_by_id(bed.owner_person_id)
		if me.food > 0:
			me.food -= 1
			if owner != null:
				owner.food += 1
				state.remember(owner, "tidur", me.person_id, 1.2,
					"Pendatang membayar makanan untuk tidur di rumahku.")
			sleep_note = " Kamu membayar 1 makanan ke pemilik rumah."
		else:
			state.add_reputation("warga", me.person_id, 0, 0, 0, 2.0)
			if owner != null:
				state.remember(owner, "tidur", me.person_id, -1.5,
					"Pendatang tidur di rumahku tanpa membayar.")
			sleep_note = " Tanpa makanan, tidur ini jadi utang."
	if bed.kind == "rumah-pemain" and bed.owner_person_id != me.person_id:
		# Utang menempel ke rumah, bukan wajah.
		state.add_reputation("keluarga-kepala-desa", me.person_id,
			0, 0, 0, 2.0)
		state.emit("debt", "Menempati rumah tokoh mati, tagihannya ikut ke kamu.")
	state.player_sleeping = true
	e._advance(advance)
	state.player_sleeping = false
	me.fatigue = clampf(me.fatigue - (35.0 if nap else 75.0), 0.0, 100.0)
	me.health = clampf(me.health + (6.0 if nap else 18.0), 0.0, 100.0)
	return ("Kamu tidur siang dua jam." if nap \
		else "Kamu tidur sampai pagi. Desa sudah bergerak tanpamu.") + sleep_note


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
	if e._cooldown_blocked("luruskan", str(near.person_id), 240):
		return "%s sudah mendengar penjelasanmu hari ini." % near.display_name
	var before = float(found["strength"])
	found["strength"] = before * 0.35
	# Tepat satu sumber yang diluruskan ikut mengecil, sumber lain
	# tentang orang yang sama tidak disentuh. Ingatan lama tanpa
	# rumor_id hanya klarifikasi lokal, pasangannya tidak ditebak.
	var target_rumor_id = int(found.get("rumor_id", -1))
	if target_rumor_id >= 0:
		for rumor in state.rumors:
			if int(rumor.get("rumor_id", -2)) == target_rumor_id:
				var clarified: Array = rumor.get("clarified_by", [])
				if near.person_id not in clarified:
					clarified.append(near.person_id)
				rumor["clarified_by"] = clarified
				var heard: Array = rumor.get("heard_by", [])
				if near.person_id not in heard:
					heard.append(near.person_id)
				rumor["heard_by"] = heard
				rumor["strength"] = float(rumor.get("strength", 0.0)) * 0.7
				break
	state.add_reputation(near.faction, me.person_id, 0, 0.8, 0.4, 0)
	return "Kamu meluruskan rumor ke %s, ceritanya mengecil." % near.display_name


## Mengaku sebagai tokoh lama adalah klaim yang diuji warga,
## bukan tombol. Bukti ingatan pribadi menentukan diterima atau tidak.
func _claim_identity(me, near) -> String:
	if near == null:
		return "Dekati warga yang mengenal tokoh lamamu."
	var best_old = -1
	var best_strength = 0.0
	for m in near.memories:
		var actor = int(m.get("actor", -1))
		if actor != me.person_id and actor > 0 \
				and String(m.get("kind", "")) != "janji":
			var dead = state.person_by_id(actor)
			if dead != null and not dead.alive \
					and absf(float(m["strength"])) > best_strength:
				best_strength = absf(float(m["strength"]))
				best_old = actor
	if best_old < 0:
		state.witness(me.pos, "curiga", me.person_id, -1.0,
			"Orang asing mengaku-ngaku tanpa bukti.")
		return "%s tidak punya ingatan tokoh lama untuk mengujimu. Dia curiga." % near.display_name
	if state.claimed_identity_by.has(str(me.person_id)) \
			and int(state.claimed_identity_by[str(me.person_id)]) != best_old:
		# Satu wajah, satu identitas yang diakui. Mengaku sebagai tokoh
		# mati lain sesudah itu adalah farming reputasi, ditolak warga.
		state.witness(me.pos, "curiga", me.person_id, -2.0,
			"Orang asing mengaku sebagai tokoh mati yang berbeda-beda.")
		return "%s menolak, satu wajah tidak bisa jadi banyak tokoh mati." % near.display_name
	if best_old in state.claimed_old_person_ids:
		state.remember(near, "mengaku", me.person_id, 1.0,
			"Tokoh lama yang kembali mengukuhkan namanya.")
		return "%s sudah mengakui tokoh lama itu sebelumnya. Nama terukuhkan, tidak bertambah lagi." % near.display_name
	if e._cooldown_blocked("mengaku", str(near.person_id), 720):
		return "%s sudah mendengar pengakuanmu, buktikan dengan perbuatan." % near.display_name
	if best_strength >= 1.8 or state.rng.randf() < clampf(
			0.25 + best_strength * 0.12, 0.0, 0.85):
		state.claimed_old_person_ids.append(best_old)
		state.claimed_identity_by[str(me.person_id)] = best_old
		for faction in ["kuil", "bengkel", "keluarga-kepala-desa", "warga"]:
			var old_v: Array = state.reputation.get(
				faction + ":" + str(best_old), [0, 0, 0, 0])
			state.add_reputation(faction, me.person_id,
				float(old_v[0]) * 0.4, float(old_v[1]) * 0.4,
				float(old_v[2]) * 0.4, float(old_v[3]) * 0.7)
		state.remember(near, "mengaku", me.person_id, 2.0,
			"Orang asing terbukti tokoh lama yang kembali.")
		var old_person = state.person_by_id(best_old)
		state.add_chronicle("identitas",
			"Wajah baru diakui sebagian sebagai %s." % (
				old_person.display_name if old_person != null
				else "tokoh lama"))
		return "%s percaya, kamu tokoh lama yang kembali. Sebagian nama pulih, utang ikut pulih." % near.display_name
	state.witness(me.pos, "curiga", me.person_id, -2.0,
		"Orang asing gagal membuktikan pengakuannya.")
	return "%s menolak pengakuanmu. Kecurigaan menyebar." % near.display_name
