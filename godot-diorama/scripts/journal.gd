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


static func page(engine, tab: String) -> String:
	var s = engine.state
	match tab:
		"Kronik": return _chronicle(s)
		"Kisah": return _story(engine)
		"Gelar": return _titles(s)
		"Faksi": return _factions(s)
	return ""


static func _plain(value: String) -> String:
	return value.replace("[", "[lb]")


static func _heading(value: String, color := "16564e") -> String:
	return "[color=#%s][font_size=31][b]%s[/b][/font_size][/color]" % [color, _plain(value)]


static func _chronicle(s) -> String:
	if s.chronicle.is_empty():
		return _heading("Halaman pertama") + "\nBelum ada catatan.\n\nBuka Kisah untuk memulai Janji Seporsi. Namamu dan nama penerima akan tertulis di sini."
	var lines: Array[String] = []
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
	var lines: Array[String] = []
	var wait: int = engine._cooldown_remaining("janji-pangan", str(me.person_id))
	var status: String = engine.promises.status_text()
	if status != "":
		var near = s.person_by_id(rec.recipient_id)
		lines.append(_heading("Janji Seporsi  ·  Aktif"))
		lines.append("[b]%s · Desa %s[/b]\nSebelum %s  ·  Tas %d pangan" % [
			_plain(near.display_name), _plain(rec.village),
			engine.promises.deadline_text(rec.due_tick - s.tick_count), me.food])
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
	return "\n".join(lines)


static func _number(value: float) -> String:
	return str(int(value)) if value == int(value) else str(value).replace(".", ",")


static func _titles(s) -> String:
	var me = s.player()
	var won: Array[String] = []
	for t in s.titles:
		if int(t.get("person_id", -1)) == me.person_id:
			var day := "  ·  Hari %d" % int(t.day) if t.has("day") else ""
			var source: String = FACTIONS.get(t.faction, t.faction)
			won.push_front("[b]%s[/b]\n%s%s" % [_plain(t.title), _plain(source), day])
	var goals: Array = []
	for rule in s.TITLE_RULES:
		if s.has_title(rule.faction, rule.title, me.person_id):
			continue
		var v: Array = s.reputation.get(rule.faction + ":" + str(me.person_id), [0, 0, 0, 0])
		var score := float(v[rule.axis])
		goals.append({"ratio": score / rule.goal, "text": _heading(rule.title, "87411b") +
			"\n[b]%s  %s / %d[/b]  ·  %s\n%s" % [AXES[rule.axis], _number(score),
			rule.goal, FACTIONS[rule.faction], HINTS[rule.title]]})
	if not s.has_title("kuil", "Nabi Lumbung", me.person_id):
		goals.append({"ratio": minf(s.dependence, me.miracle_contrib) / s.MIRACLE_THRESHOLD,
			"text": _heading("Nabi Lumbung", "87411b") +
			"\nJasa mukjizat %s · Ketergantungan %s\nKeduanya harus di atas %d saat kamu melakukan mukjizat." % [
				_number(me.miracle_contrib), _number(s.dependence), s.MIRACLE_THRESHOLD]})
	goals.sort_custom(func(a, b): return a.ratio > b.ratio)
	var lines: Array[String] = [_heading("%d/%d gelar terbuka" % [won.size(), s.TITLE_RULES.size() + 1])]
	lines.append_array(won)
	if not goals.is_empty():
		lines.append("\n[b]Berikutnya[/b]")
		for goal in goals:
			lines.append(goal.text + "\n")
	return "\n".join(lines)


static func _factions(s) -> String:
	var lines: Array[String] = []
	for faction in FACTIONS:
		var v: Array = s.reputation.get(faction + ":" + str(s.player_person_id), [0, 0, 0, 0])
		lines.append(_heading(FACTIONS[faction]) + "\nHormat %s   ·   Sayang %s\nTakut %s   ·   Utang %s" % [
			_number(v[1]), _number(v[2]), _number(v[0]), _number(v[3])])
	return "\n\n".join(lines)
