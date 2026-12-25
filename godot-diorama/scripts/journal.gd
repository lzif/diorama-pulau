extends RefCounted
## Susun satu halaman saat buku dibuka. Nama dan catatan save selalu teks biasa.
const Market = preload("res://scripts/sim/sim_market.gd")
const FACTIONS := {"kuil": "Kuil", "bengkel": "Bengkel",
	"keluarga-kepala-desa": "Keluarga kepala desa", "warga": "Warga"}
const AXES := ["Takut", "Hormat", "Sayang", "Utang"]
const HINTS := {
	"Tangan Berkah": "Sembuhkan warga di depan saksi.",
	"Pembakar Pompa": "Semburan uap menakuti bengkel.",
	"Penolong Lumbung": "Beri pangan kepada keluarga kepala desa.",
	"Tetangga Baik": "Bagikan pangan kepada warga.",
	"Teror Desa": "Semburan uap menakuti warga.",
}
const STEPS := {
	"bicara": "Pilih Bicara ke warga.",
	"bantu": "Bantu warga untuk mendapat upah.",
	"makan": "Makan dari tas atau lumbung.",
	"dunia": "Bangun sesuatu atau nyalakan pompa.",
	"sosial": "Berbagi pangan atau ajak warga ikut.",
	"sejarah": "Ambil jatah atau urunan untuk pesta.",
}


static func page(engine, tab: String, social_tab := "Denganmu", show_titles := false) -> String:
	var s = engine.state
	match tab:
		"Kronik": return _chronicle(engine, show_titles)
		"Kisah": return _story(engine)
		"Gelar": return _titles(s)
		"Faksi":
			match social_tab:
				"Reputasi": return _factions(s)
				"Antarwarga": return _neighbors(s)
			return _personal(engine)
	return ""


static func _plain(value: String) -> String:
	return value.replace("[", "[lb]")


static func _heading(value: String, color := "16564e") -> String:
	return "[color=#%s][font_size=31][b]%s[/b][/font_size][/color]" % [color, _plain(value)]


static func _clock(s) -> String:
	var minute := int(s.minute_of_day) % 1440
	return _heading("Hari %d  ·  %s  ·  %02d:%02d" % [
		s.day, s.season().capitalize(), minute / 60, minute % 60])


static func _talked(s, p) -> bool:
	return p.talk_actor == s.player_person_id and p.talk_day == s.day


static func _stall(s, village: String):
	var best = null
	var pos: Vector2 = s.player().pos
	for b in s.world.buildings:
		if b.kind == "pasar" and b.condition > 0 and b.village == village:
			if best == null or pos.distance_squared_to(b.pos) < pos.distance_squared_to(best.pos):
				best = b
	return best


static func _supply(s, include_sale := false) -> String:
	var me = s.player()
	var closest = null
	for v in ["A", "B"]:
		var stall = _stall(s, v)
		if stall == null or not Market.quote(s, v, true).ok:
			continue
		if closest == null or me.pos.distance_squared_to(stall.pos) < me.pos.distance_squared_to(closest.pos):
			closest = stall
	if closest == null:
		return "Tak ada lapak yang menjual pangan. Cek upah Bantu Kerja."
	var deal := Market.quote(s, closest.village, true)
	var offer := "Pasar %s · %s m · %d kayu untuk %d pangan" % [closest.village,
		_short(me.pos.distance_to(closest.pos)), -deal.wood_delta, deal.food_delta]
	if me.wood < -deal.wood_delta:
		offer += "\nCari kayu dulu atau cek upah kerja."
	if include_sale:
		var sale := Market.quote(s, closest.village, false)
		offer += "\nJual %d pangan untuk %d kayu." % [-sale.food_delta, sale.wood_delta] if sale.ok else "\nJual ditutup · " + sale.reason
	return offer


# Potong dua desimal agar 21,999 belum terlihat mencapai ambang 22.
static func _stock(food: float) -> float:
	return floorf(food * 100.0 + 0.000001) / 100.0


static func _crisis(engine) -> String:
	var s = engine.state
	var v: String = s.tension_village
	var target: float = engine.economy.THIN_STOCK
	var missing := snappedf(target - _stock(s.field_by_village[v]), 0.01)
	var rows: Array[String] = [_heading("Krisis desa %s  ·  sejak H%d" % [v, s.tension_started_day], "87411b")]
	rows.append("[b]Kurang %s pangan[/b] untuk pulih (%d)." % [_number(missing), target])
	var field = s.world.find_kind("ladang", v)
	if field != null and field.condition > 0:
		var plan: Dictionary = engine.actions.help_plan(s.player(), null, field)
		rows.append("[b]Bantu Kerja[/b] · ladang %s (%s m)" % [_plain(v),
			_short(s.player().pos.distance_to(field.pos))])
		var wait: int = engine._cooldown_remaining("bantu", str(field.building_id))
		if s.player().fatigue >= 92.0:
			rows.append("Tidur dulu, kamu terlalu lelah.")
		elif wait > 0:
			rows.append("Kembali mulai " + engine.promises.deadline_text(wait))
		else:
			var result := "cukup untuk pulih" if plan.field_after >= target else "belum cukup"
			rows.append("Hasil +%s pangan · %s." % [_number(plan.production), result])
	else:
		rows.append("Bantu Kerja dengan warga desa " + _plain(v) + " jauh dari bengkel dan kuil.")
	var deal := Market.quote(s, v, false)
	var stall = _stall(s, v)
	if stall != null and deal.ok:
		rows.append("Jual %d pangan di pasar %s · tasmu %d." % [-deal.food_delta, v, s.player().food])
		if s.player().food < -deal.food_delta:
			rows.append("Bekal kurang · " + _supply(s))
	elif stall != null:
		rows.append("Jual ditutup · " + deal.reason)
	var next: int = s.day + 3 - (s.day - s.tension_started_day) % 3
	rows.append("Jika belum pulih pada H%d, warga makin lapar dan kepercayaan turun." % next)
	rows.append("Bantuan %d kali · Ambil Pangan %d kali" % [s.tension_help, s.tension_exploit])
	return "\n".join(rows)


static func title_counts(s) -> Dictionary:
	var counts := {}
	for event in s.chronicle:
		if event.get("kind") == "gelar":
			var day := int(event.day)
			counts[day] = counts.get(day, 0) + 1
	return counts


static func _chronicle(engine, show_titles: bool) -> String:
	var s = engine.state
	var lines: Array[String] = [_clock(s)]
	for village in ["A", "B"]:
		var alive := 0
		var hungry := 0
		for p in s.persons:
			if p.alive and p.village == village and p.person_id != s.player_person_id:
				alive += 1
				if p.hunger >= 55 and p.food == 0:
					hungry += 1
		lines.append("[b]Desa %s  ·  %d warga[/b]  ·  %d butuh bekal" % [village, alive, hungry])
		lines.append("%s pangan  ·  %s kayu  ·  %s percaya" % [
			_number(_stock(s.field_by_village[village])), _short(s.wood_by_village[village]),
			_short(s.trust_by_village[village])])
	if s.tension_food:
		lines.append("\n" + _crisis(engine))
	var status: String = engine.promises.status_text()
	if status != "":
		lines.append(_plain(status))
	if s.chronicle.is_empty():
		lines.append("\n" + _heading("Belum ada catatan", "87411b"))
		lines.append("Lihat syarat janji di Kisah.")
		lines.append(_supply(s, true))
	var titles := title_counts(s)
	var summarized := {}
	var day := -1
	for i in range(s.chronicle.size() - 1, -1, -1):
		var entry: Dictionary = s.chronicle[i]
		var kind: String = entry.get("kind", "kabar")
		if kind == "ringkasan":
			lines.append("\n" + _plain(entry.text))
			continue
		if day != int(entry.day):
			day = int(entry.day)
			lines.append(("\n" if not lines.is_empty() else "") + _heading("Hari %d" % day))
		if kind == "gelar" and not show_titles and titles[day] > 1:
			if not summarized.has(day):
				lines.append("[color=#87411b][b]%d gelar[/b][/color]  ·  Ketuk Rincian" % titles[day])
				summarized[day] = true
			continue
		var time := ""
		if entry.has("minute"):
			var minute := int(entry.minute)
			time = "%02d:%02d  ·  " % [minute / 60, minute % 60]
		lines.append("[b][color=#87411b]%s%s[/color][/b]\n%s" % [
			time, _plain(kind.capitalize()), _plain(entry.text)])
	lines.append("\n" + _heading("Keadaan pulau"))
	for v in ["A", "B"]:
		lines.append("[b]Desa %s[/b]  ·  Bengkel %s  ·  Bara %s" % [v,
			"aktif" if s.workshop_by_village[v] else "berhenti", _short(s.coal_by_village[v])])
		lines.append("Pompa %s  ·  Keyakinan %s" % [
			"aktif" if s.pump_by_village[v] else "mati", _short(s.belief_by_village[v])])
		if s.chronicle.size() <= 2:
			var keepers: Array[String] = []
			for p in s.persons:
				if p.alive and p.village == v and p.job == "penjaga lumbung" and p != s.player():
					keepers.append(_plain(p.display_name))
			if keepers:
				lines.append("Penjaga lumbung  ·  " + ", ".join(keepers))
		var lunch: Dictionary = s.lunch_by_village.get(v, {})
		if int(lunch.get("day", -1)) == s.day:
			var first = s.person_by_id(int(lunch.get("recipient_id", -1)))
			if first != null:
				lines.append("Mangkuk pertama untuk " + _plain(first.display_name))
	lines.append("\n" + _heading("Agenda desa", "87411b"))
	lines.append(_agenda(s))
	return "\n".join(lines)


# Bedakan pemilik dari saksi meski keduanya menunggu percakapan.
# Damai dengan pemilik juga membuka jalan bagi saksi yang absen.
static func _repair_group(engine, p, actor: int, direct: Dictionary, others: Dictionary) -> void:
	var hint: String = engine.dialogue.repair_hint(p, actor)
	if hint.is_empty():
		return
	var paid: Dictionary = engine.dialogue.pending(p, actor)
	if paid.has("loss"):
		hint += " dengan pemilik"
		direct.get_or_add(hint, []).append(p)
	elif paid.get("kind") == "janji" or not engine.dialogue.outstanding(p, actor).is_empty():
		direct.get_or_add(hint, []).append(p)
	else:
		others.get_or_add(hint, []).append(p)


static func _story(engine) -> String:
	var s = engine.state
	var me = s.player()
	var rec = s.food_promise
	var lines: Array[String] = [_clock(s), "[b]%s[/b]  ·  %d pangan  ·  %d kayu\n" % [
		_plain(me.display_name), me.food, me.wood]]
	var wait: int = engine._cooldown_remaining("janji-pangan", str(me.person_id))
	var status: String = engine.promises.status_text()
	if status != "":
		var near = s.person_by_id(rec.recipient_id)
		lines.append(_heading("Janji Seporsi  ·  Aktif"))
		var left: int = rec.due_tick - s.tick_count
		lines.append("[b]%s · Desa %s · %s m[/b]" % [
			_plain(near.display_name), _plain(rec.village), _short(me.pos.distance_to(near.pos))])
		lines.append("Sebelum %s · %d jam %02d mnt lagi" % [
			engine.promises.deadline_text(left), left / 60, left % 60])
		if me.food == 0:
			lines.append(_supply(s))
		var delay: int = engine._cooldown_remaining("beri-makanan", str(near.person_id))
		if delay >= left:
			lines.append("[b]Tukar barang masih terkunci sampai tenggat.[/b]")
		elif delay > 0:
			lines.append("[b]Beri Pangan[/b] mulai " + engine.promises.deadline_text(delay))
		else:
			lines.append("[b]Beri Pangan[/b] · serahkan 1 porsi.")
		if not engine.dialogue.outstanding(near, me.person_id, "makanan").is_empty():
			lines.append("Porsi pertama untuk janji ini. Ganti tunggakan setelahnya.")
		lines.append("Faksi %s" % _plain(FACTIONS.get(near.faction, near.faction)))
		lines.append("Jika tepat waktu, ia mengingat bantuanmu lebih lama.")
		lines.append("Ingkar · hormat −2 dan sayang −2.")
	else:
		lines.append(_heading("Janji Seporsi"))
		if wait > 0:
			lines.append("[b]Janji berikutnya mulai %s[/b]" % engine.promises.deadline_text(wait))
		else:
			lines.append("[b]Belum ada janji aktif[/b]")
		if me.food > 0:
			lines.append("Ada pangan di tas. Pilih Beri Pangan untuk membantu langsung.")
		elif wait == 0:
			lines.append("Tahan Janji Seporsi di dekat warga lapar. Antar 1 pangan dalam 6 jam.")
			lines.append(_supply(s))
		for i in range(s.chronicle.size() - 1, -1, -1):
			var entry: Dictionary = s.chronicle[i]
			if entry.get("kind") == "janji":
				lines.append("\n" + _heading("Kabar terakhir  ·  Hari %d" % int(entry.day), "87411b"))
				lines.append(_plain(entry.text))
				break
	if s.tension_food:
		lines.append("\n" + _crisis(engine))
	var repairs := {}
	var conversations := {}
	var ready: Array[String] = []
	for p in s.persons:
		if not p.alive or p == me:
			continue
		if p.follows_id < 0 and engine.followers.can_follow(p, me):
			ready.append("%s · %s m" % [_plain(p.display_name), _short(me.pos.distance_to(p.pos))])
		_repair_group(engine, p, me.person_id, repairs, conversations)
	repairs.merge(conversations)
	if repairs:
		lines.append("\n" + _heading("Perbaiki hubungan", "87411b"))
		for hint in repairs:
			var people: Array = repairs[hint]
			people.sort_custom(func(a, b):
				return me.pos.distance_squared_to(a.pos) < me.pos.distance_squared_to(b.pos))
			var nearest = people.front()
			var more := " dan %d lainnya" % (people.size() - 1) if people.size() > 1 else ""
			lines.append("[b]%s[/b]  ·  %s m%s\n%s" % [_plain(nearest.display_name),
				_short(me.pos.distance_to(nearest.pos)), more, _plain(hint)])
	if ready:
		lines.append("\n" + _heading("Bisa diajak ikut"))
		lines.append("\n".join(ready))
	if s.onboarding_stage != 99:
		var remaining := STEPS.keys().filter(func(key): return not s.onboarding_done.has(key))
		lines.append("\n" + _heading("Jejak di pulau  ·  %d/%d" % [
			STEPS.size() - remaining.size(), STEPS.size()]))
		if remaining.is_empty():
			lines.append("[b]Selesai[/b] · Semua langkah tercatat.")
		else:
			lines.append("[b]Selanjutnya[/b] · " + STEPS[remaining[0]])
			var done: Array[String] = []
			for key in STEPS:
				if s.onboarding_done.has(key):
					done.append(key.capitalize())
			if not done.is_empty():
				lines.append("Sudah tercatat · " + ", ".join(done))
	var names: Array[String] = []
	var needy: Array[String] = []
	for p in s.persons:
		if p.person_id == me.person_id:
			continue
		if _talked(s, p):
			names.append(_plain(p.display_name))
		if p.alive and p.hunger >= 55 and p.food == 0:
			needy.append("%s (%s · %s m)" % [_plain(p.display_name), _plain(p.village), _short(me.pos.distance_to(p.pos))])
	if names:
		lines.append("\n" + _heading("Bicara hari ini  ·  %d" % names.size()))
		lines.append(", ".join(names))
	if status == "":
		lines.append("\n" + _heading("Butuh bekal  ·  %d" % needy.size(), "87411b"))
		lines.append(", ".join(needy) if needy else "Belum ada warga lapar tanpa bekal.")
	lines.append("\n" + _heading("Belum disapa hari ini"))
	lines.append(_nearby(s, 3 if status != "" else 2, true))
	lines.append("\n" + _heading("Agenda desa", "87411b"))
	lines.append(_agenda(s))
	return "\n".join(lines)


static func _agenda(s) -> String:
	var events := []
	for minute in [765, 1020]:
		var when := "Besok" if s.minute_of_day >= minute else "Hari ini"
		events.append(when + (" 12.45  ·  Mangkuk pertama" if minute == 765 else
			" 17.00  ·  Pemilihan panutan"))
	return "\n".join(events)


static func _nearby(s, limit: int, untalked := false) -> String:
	var me = s.player()
	var people := []
	var greeted := false
	for p in s.persons:
		if not p.alive or p == me:
			continue
		if untalked and _talked(s, p):
			greeted = true
			continue
		people.append(p)
	people.sort_custom(func(a, b):
		return me.pos.distance_squared_to(a.pos) < me.pos.distance_squared_to(b.pos))
	var rows: Array[String] = []
	for p in people.slice(0, limit):
		rows.append("[b]%s[/b]  ·  %s  ·  %s m" % [_plain(p.display_name),
			_plain(p.job), _short(me.pos.distance_to(p.pos))])
	if rows.is_empty():
		return "Semua warga sudah disapa." if greeted else "Tidak ada warga lain."
	return "\n".join(rows)


static func _short(value: float) -> String:
	return _number(snappedf(value, 0.1))


static func _number(value: float) -> String:
	return str(int(value)) if value == int(value) else str(value).replace(".", ",")


static func _titles(s) -> String:
	var me = s.player()
	var won: Array[String] = []
	for t in s.titles:
		if int(t.get("person_id", -1)) == me.person_id:
			var day := "  ·  Hari %d" % int(t.day) if t.has("day") else ""
			var source: String = FACTIONS.get(t.faction, t.faction)
			won.push_front("[b]%s[/b]  ·  %s%s" % [_plain(t.title), _plain(source), day])
	var goals: Array = []
	for rule in s.TITLE_RULES:
		if s.has_title(rule.faction, rule.title, me.person_id):
			continue
		var v: Array = s.reputation.get(rule.faction + ":" + str(me.person_id), [0, 0, 0, 0])
		var score := float(v[rule.axis])
		goals.append({"ratio": score / rule.goal, "hint": HINTS[rule.title],
			"text": "[b]%s[/b]  ·  %s %s / %d\n%s" % [rule.title, AXES[rule.axis],
				_number(score), rule.goal, FACTIONS[rule.faction]]})
	if not s.has_title("kuil", "Nabi Lumbung", me.person_id):
		goals.append({"ratio": minf(s.dependence, me.miracle_contrib) / s.MIRACLE_THRESHOLD,
			"hint": "Lakukan mukjizat saat keduanya di atas %d." % s.MIRACLE_THRESHOLD,
			"text": "[b]Nabi Lumbung[/b]  ·  Keduanya > %d\nJasa %s  ·  Ketergantungan %s" % [
				s.MIRACLE_THRESHOLD, _number(me.miracle_contrib), _number(s.dependence)]})
	goals.sort_custom(func(a, b): return a.ratio > b.ratio)
	var lines: Array[String] = [_heading("%d/%d gelar terbuka" % [won.size(), s.TITLE_RULES.size() + 1])]
	lines.append_array(won)
	if not goals.is_empty():
		lines.append("\n" + _heading("Berikutnya", "87411b"))
		lines.append(goals[0].text)
		lines.append(goals[0].hint)
		if goals.size() > 1:
			lines.append("\n" + _heading("Gelar lain"))
			for i in range(1, goals.size()):
				lines.append(goals[i].text)
	return "\n".join(lines)


static func _score(s, person, actor) -> String:
	var score: float = s.memory_score(person, actor.person_id)
	var label := "Baik" if score > 0 else ("Buruk" if score < 0 else "Netral")
	var value := _short(score)
	if score != 0 and snappedf(score, 0.1) == 0:
		value = "< 0,05" if score > 0 else "> −0,05"
	return "[b][color=#%s]%s %s[/color][/b]" % [
		"87411b" if score < 0 else "16564e", label, value]


static func _memory(s, memory: Dictionary) -> String:
	var source := "Langsung"
	if memory.get("kind") == "klarifikasi":
		source = "Klarifikasi"
	elif memory.get("origin_kind") == "rumor" or memory.get("kind") == "rumor":
		source = "Rumor"
	elif int(memory.get("rumor_id", -1)) >= 0:
		source = "Saksi"
	return "%s  ·  Hari %d\n%s" % [
		source, int(memory.get("day", s.day)), _plain(memory.get("text", ""))]


static func _impression(s, person, actor, memory: Dictionary) -> String:
	return _score(s, person, actor) + "  ·  " + _memory(s, memory)


static func _identity(p) -> String:
	return "[b]%s  ·  %s[/b]" % [_plain(p.display_name), _plain(FACTIONS.get(p.faction, p.faction))]


static func _personal(engine) -> String:
	var s = engine.state
	var me = s.player()
	var rows: Array[String] = []
	var groups := {}
	var count := 0
	var good := 0
	var bad := 0
	var accusations := 0
	var ready: Array[String] = []
	var repairs := {}
	var conversations := {}
	for p in s.persons:
		if not p.alive or p == me:
			continue
		var memory: Dictionary = s.strongest_memory(p, me.person_id)
		var notes: Array[String] = []
		_repair_group(engine, p, me.person_id, repairs, conversations)
		if p.follows_id == me.person_id:
			notes.append("Mengikutimu")
			var reason: String = engine.followers.aid_refusal_after_restock(p, me)
			var limits := {"hari ini": "sudah berbagi hari ini", "lapar": "sedang lapar", "krisis": "krisis desa",
				"faksi": "hormat faksi negatif", "bekal": "persediaan kurang"}
			if reason != "":
				notes.append("Bekal tertahan · " + limits[reason])
			elif me.hunger > 70.0:
				notes.append("Bisa dimintai bekal")
		if _talked(s, p):
			notes.append("Bicara hari ini")
		if engine.promises.active_for(p):
			notes.append("Menunggu bekal · " + engine.promises.deadline_text(
				s.food_promise.due_tick - s.tick_count))
		if not engine.dialogue.accusation_for(p, me.person_id).is_empty() and engine.dialogue.confirmation(p, me.person_id).is_empty():
			accusations += 1
		if p.follows_id < 0:
			if engine.followers.can_follow(p, me):
				ready.append(_plain(p.display_name))
			elif not engine.dialogue.outstanding(p, me.person_id).is_empty():
				notes.append("Urusan belum selesai · menolak ikut")
			elif memory.get("kind") != "ambil" and engine.followers.has_live_theft_memory(p, me.person_id):
				notes.append("Ingat barang yang diambil · menolak ikut")
		var score: float = s.memory_score(p, me.person_id)
		if score > 0:
			good += 1
		elif score < 0:
			bad += 1
		if notes.is_empty() and memory.is_empty():
			continue
		count += 1
		if notes.is_empty():
			# Satu kejadian bisa menghasilkan kesan berbeda bagi tiap saksi.
			var scores: Dictionary = groups.get_or_add(_memory(s, memory), {})
			scores.get_or_add(_score(s, p, me), []).append(_plain(p.display_name))
			continue
		if not memory.is_empty():
			notes.append(_impression(s, p, me, memory))
		rows.append(_identity(p) + "\n" + "\n".join(notes))
	for event in groups:
		var group: Array[String] = [event]
		for score in groups[event]:
			group.append(score + "  ·  " + ", ".join(groups[event][score]))
		rows.append("\n".join(group))
	var lines: Array[String] = [_heading("Relasi denganmu  ·  %d" % count)]
	lines.append("%d baik  ·  %d buruk  ·  %d mengikutimu" % [
		good, bad, engine.followers.followers_of(me.person_id).size()])
	if accusations:
		lines.append("[b]Jawab tuduhan[/b]  ·  %d warga" % accusations)
	repairs.merge(conversations)
	for hint in repairs:
		var affected: Array = repairs[hint].map(func(p): return _plain(p.display_name))
		lines.append("[b]%s[/b]  ·  %s" % [_plain(hint), ", ".join(affected)])
	if ready:
		lines.append("[b]Bisa diajak ikut[/b]  ·  " + ", ".join(ready))
	if rows:
		lines.append("\n" + "\n\n".join(rows))
		if good + bad > 0:
			lines.append("Kesan menjumlahkan ingatan yang masih bertahan.")
	else:
		lines.append("Belum ada jejak. Coba Bicara atau Beri Pangan kepada warga.")
	if s.tension_food:
		lines.append("\n[b]Krisis desa %s[/b]  ·  Pengikut menahan bekal. Cek stok di Kronik." % _plain(s.tension_village))
	lines.append("\n" + _heading("Warga terdekat"))
	lines.append(_nearby(s, 3))
	if count <= 1:
		lines.append("\n" + _heading("Di kedua desa"))
		for v in ["A", "B"]:
			var followers := 0
			var hungry := 0
			for p in s.persons:
				if p.alive and p != me and p.village == v:
					if p.follows_id >= 0:
						followers += 1
					if p.hunger >= 55 and p.food == 0:
						hungry += 1
			lines.append("[b]Desa %s[/b]  ·  %d pengikut  ·  %d butuh bekal" % [v, followers, hungry])
	lines.append("\n" + _heading("Ajakan ikut", "87411b"))
	lines.append("Warga setia bisa ikut setelah diberi bekal atau dirawat. Ingkar dan pengambilan bisa menghalangi ajakan. Cek lagi setelah berdamai.")
	return "\n".join(lines)


static func _neighbors(s) -> String:
	var rows: Array[String] = []
	var families := {}
	for p in s.persons:
		if not p.alive or p.person_id == s.player_person_id:
			continue
		if p.family_id > 0:
			families.get_or_add(p.family_id, []).append(_plain(p.display_name))
		var seen := {}
		for id in [p.follows_id] + p.memories.map(func(m): return int(m.get("actor", -1))):
			if id < 0 or id == s.player_person_id or id == p.person_id or seen.has(id):
				continue
			seen[id] = true
			var other = s.person_by_id(id)
			if other == null or not other.alive:
				continue
			var row := "[b]%s  →  %s[/b]" % [_plain(p.display_name), _plain(other.display_name)]
			if p.follows_id == id:
				row += "  ·  Mengikuti"
			var memory: Dictionary = s.strongest_memory(p, id)
			if not memory.is_empty():
				row += "\n" + _impression(s, p, other, memory)
				if memory.get("kind") == "sembuh":
					var rep: Array = s.reputation.get("kuil:" + str(id), [0, 0, 0, 0])
					row += "\nHormat Kuil pada %s  ·  %s" % [_plain(other.display_name), _short(rep[1])]
			rows.append(row)
	var lines: Array[String] = [_heading("Kesan dan panutan")]
	lines.append("Belum ada ingatan atau panutan antarwarga." if not rows else
		"Panah menuju orang yang diingat atau diikuti.\n\n" + "\n\n".join(rows))
	lines.append("\n" + _heading("Kumpul pukul 17.00"))
	lines.append("Warga setia bisa mengikuti orang yang menolongnya. Pengikut yang cukup bekal bisa berbagi dengan panutan yang lapar.")
	lines.append("\n" + _heading("Satu keluarga", "87411b"))
	for names in families.values():
		if names.size() > 1:
			lines.append("  ·  ".join(names))
	return "\n".join(lines)


static func _factions(s) -> String:
	var lines: Array[String] = []
	var has_changes := false
	for faction in FACTIONS:
		var key: String = faction + ":" + str(s.player_person_id)
		var v: Array = s.reputation.get(key, [0, 0, 0, 0])
		var members := 0
		var nearest = null
		var blocked: Array[String] = []
		for p in s.persons:
			if p.alive and p.person_id != s.player_person_id and p.faction == faction:
				members += 1
				if nearest == null or s.player().pos.distance_squared_to(p.pos) < s.player().pos.distance_squared_to(nearest.pos):
					nearest = p
				if p.follows_id == s.player_person_id and v[1] < 0:
					blocked.append(_plain(p.display_name))
		var label: String = "Keluarga kades" if faction == "keluarga-kepala-desa" else FACTIONS[faction]
		var row := _heading("%s  ·  %d orang" % [label, members])
		row += "\nHormat %s   ·   Sayang %s\nTakut %s   ·   Utang %s" % [
			_number(v[1]), _number(v[2]), _number(v[0]), _number(v[3])]
		if s.reputation_changes.has(key):
			var last: Dictionary = s.reputation_changes[key]
			var changes: Array[String] = []
			for i in [1, 2, 0, 3]:
				var n := snappedf(last.delta[i], 0.01)
				if n != 0:
					changes.append(AXES[i] + (" +" if n > 0 else " ") + _number(n))
			if changes:
				has_changes = true
				row += "\n[b]H%d  ·  %s[/b]\n%s" % [last.day, _plain(last.cause), "  ·  ".join(changes)]
		if v[1] < 0:
			row += "\n[color=#87411b]Agar bisa minta bekal, pulihkan hormat ke 0.[/color]"
			if blocked:
				row += "\nBekal tertahan · " + ", ".join(blocked)
			if nearest != null:
				row += "\nBicara atau beri pangan · %s (%s m)" % [
					_plain(nearest.display_name), _short(s.player().pos.distance_to(nearest.pos))]
			else:
				row += "\nTak ada anggota hidup yang bisa ditemui."
			lines.push_front(row)
		else:
			lines.append(row)
	if not has_changes:
		lines.append(_heading("Hormat dan bekal", "87411b") +
			"\nBicara dan memberi pangan menambah hormat. Di bawah nol, pengikut menolak berbagi.")
	return "\n\n".join(lines)
