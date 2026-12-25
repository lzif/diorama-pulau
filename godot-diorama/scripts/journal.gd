extends RefCounted
## Susun satu halaman saat buku dibuka. Nama dan catatan save selalu teks biasa.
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
	"bicara": "Dekati warga dan pilih Bicara.",
	"bantu": "Bantu warga untuk mendapat upah.",
	"makan": "Makan dari tas atau lumbung.",
	"dunia": "Bangun sesuatu atau nyalakan pompa.",
	"sosial": "Berbagi pangan atau ajak warga ikut.",
	"sejarah": "Ambil jatah atau urunan untuk pesta.",
}


static func page(engine, tab: String, social_tab := "Denganmu") -> String:
	var s = engine.state
	match tab:
		"Kronik": return _chronicle(engine)
		"Kisah": return _story(engine)
		"Gelar": return _titles(s)
		"Faksi":
			match social_tab:
				"Reputasi": return _factions(s)
				"Antarwarga": return _neighbors(s)
			return _personal(s)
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


static func _chronicle(engine) -> String:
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
			_short(s.field_by_village[village]), _short(s.wood_by_village[village]),
			_short(s.trust_by_village[village])])
	if s.tension_food:
		lines.append("[b]Krisis pangan di desa %s[/b]" % _plain(s.tension_village))
	var status: String = engine.promises.status_text()
	if status != "":
		lines.append(_plain(status))
	if s.chronicle.is_empty():
		lines.append("\n" + _heading("Belum ada catatan", "87411b"))
		lines.append("Janji, gelar dan perubahan desa akan tercatat di sini. Buka Kisah untuk memulai Janji Seporsi.")
		lines.append("\n" + _heading("Keadaan pulau"))
		for v in ["A", "B"]:
			lines.append("[b]Desa %s[/b]  ·  Bengkel %s\nBara %s  ·  Pompa %s" % [v,
				"aktif" if s.workshop_by_village[v] else "berhenti", _short(s.coal_by_village[v]),
				"aktif" if s.pump_by_village[v] else "mati"])
		return "\n".join(lines)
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
		var time := ""
		if entry.has("minute"):
			var minute := int(entry.minute)
			time = "%02d:%02d  ·  " % [minute / 60, minute % 60]
		lines.append("[b][color=#87411b]%s%s[/color][/b]\n%s" % [
			time, _plain(kind.capitalize()), _plain(entry.text)])
	return "\n".join(lines)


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
		lines.append("[b]%s · Desa %s[/b]\nSebelum %s" % [
			_plain(near.display_name), _plain(rec.village),
			engine.promises.deadline_text(rec.due_tick - s.tick_count)])
		lines.append("Pilih Beri Pangan pada penerima." if me.food > 0 else
			"Cari 1 pangan, lalu pilih Beri Pangan pada penerima.")
		lines.append("Ingkar mengurangi hormat dan sayang masing-masing 2 poin.")
	else:
		lines.append(_heading("Janji Seporsi"))
		if wait > 0:
			lines.append("[b]Janji berikutnya mulai %s[/b]" % engine.promises.deadline_text(wait))
		else:
			lines.append("[b]Belum ada janji aktif[/b]")
		lines.append("Saat panganmu habis, dekati warga lapar yang kehabisan bekal. Tahan Janji Seporsi, lalu antar 1 pangan dalam 6 jam.")
		for i in range(s.chronicle.size() - 1, -1, -1):
			var entry: Dictionary = s.chronicle[i]
			if entry.get("kind") == "janji":
				lines.append("\n" + _heading("Kabar terakhir  ·  Hari %d" % int(entry.day), "87411b"))
				lines.append(_plain(entry.text))
				break
	if s.onboarding_stage != 99:
		var remaining := STEPS.keys().filter(func(key): return not s.onboarding_done.has(key))
		lines.append("\n" + _heading("Jejak di pulau  ·  %d/%d" % [
			STEPS.size() - remaining.size(), STEPS.size()]))
		if remaining.is_empty():
			lines.append("[b]Selesai[/b] · Enam langkah pertamamu sudah lengkap.")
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
			needy.append("%s (%s)" % [_plain(p.display_name), _plain(p.village)])
	lines.append("\n" + _heading("Bicara hari ini  ·  %d" % names.size()))
	lines.append(", ".join(names) if names else "Belum ada percakapan tercatat.")
	if status == "":
		lines.append("\n" + _heading("Butuh bekal  ·  %d" % needy.size(), "87411b"))
		lines.append(", ".join(needy) if needy else "Belum ada warga lapar tanpa bekal.")
	return "\n".join(lines)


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


static func _impression(s, person, actor, memory: Dictionary) -> String:
	var score: float = s.memory_score(person, actor.person_id)
	var label := "Baik" if score > 0 else ("Buruk" if score < 0 else "Netral")
	var source := "Rumor" if memory.get("origin_kind") == "rumor" or memory.get("kind") == "rumor" else "Langsung"
	return "[b][color=#%s]%s %s[/color][/b]  ·  %s\n%s" % [
		"87411b" if score < 0 else "16564e", label, _short(score), source, _plain(memory.get("text", ""))]


static func _identity(p) -> String:
	return "[b]%s  ·  %s[/b]" % [_plain(p.display_name), _plain(FACTIONS.get(p.faction, p.faction))]


static func _personal(s) -> String:
	var me = s.player()
	var rows: Array[String] = []
	var groups := {}
	var count := 0
	for p in s.persons:
		if not p.alive or p == me:
			continue
		var memory: Dictionary = s.strongest_memory(p, me.person_id)
		var notes: Array[String] = []
		if p.follows_id == me.person_id:
			notes.append("Mengikutimu")
		if _talked(s, p):
			notes.append("Bicara hari ini")
		if notes.is_empty() and memory.is_empty():
			continue
		count += 1
		if notes.is_empty():
			# Banyak saksi bisa menyimpan kejadian dan kesan yang sama.
			var impression := _impression(s, p, me, memory)
			groups.get_or_add(impression, []).append(p)
			continue
		if not memory.is_empty():
			notes.append(_impression(s, p, me, memory))
		rows.append(_identity(p) + "\n" + "\n".join(notes))
	for impression in groups:
		var people: Array = groups[impression]
		var names := _identity(people[0]) if people.size() == 1 else (
			"[b]%s[/b]" % ", ".join(people.map(func(p): return _plain(p.display_name))))
		rows.append(names + "\n" + impression)
	var lines: Array[String] = [_heading("Kesan terhadapmu  ·  %d" % count)]
	if rows:
		lines.append("Nilai tiap warga menjumlahkan ingatannya. Yang terkuat ditampilkan.")
		lines.append("\n" + "\n\n".join(rows))
	else:
		lines.append("Belum ada jejak. Coba Bicara atau Beri Pangan kepada warga.")
		lines.append("\n" + _heading("Ingatan warga", "87411b"))
		lines.append("Bantuan dan perawatan meninggalkan kesan baik. Mengambil bekal orang lain bisa membuat saksi menjauh. Ingatan memudar tiap hari.")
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
			rows.append(row)
	var lines: Array[String] = [_heading("Kesan dan panutan")]
	lines.append("Belum ada ingatan atau panutan antarwarga." if not rows else
		"Panah menuju orang yang diingat atau diikuti.\n\n" + "\n\n".join(rows))
	lines.append("\n" + _heading("Satu keluarga", "87411b"))
	for names in families.values():
		if names.size() > 1:
			lines.append("  ·  ".join(names))
	return "\n".join(lines)


static func _factions(s) -> String:
	var lines: Array[String] = []
	for faction in FACTIONS:
		var v: Array = s.reputation.get(faction + ":" + str(s.player_person_id), [0, 0, 0, 0])
		lines.append(_heading(FACTIONS[faction]) + "\nHormat %s   ·   Sayang %s\nTakut %s   ·   Utang %s" % [
			_number(v[1]), _number(v[2]), _number(v[0]), _number(v[3])])
	return "\n\n".join(lines)
