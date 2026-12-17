extends RefCounted
## Fase 9: festival panen satu per desa per tahun game.
## Dibuka hari pertama musim gugur sesudah panen dagang dan cek
## pangan, diselesaikan pukul 18.00 lewat tick normal termasuk
## tidur dan catch-up. Satu aturan penyelesaian, satu hasil per
## desa di kronik lengkap dengan alasan dan sisa stok.

const Geo = preload("res://scripts/geo.gd")
const FestivalRecord = preload("res://scripts/sim/festival_record.gd")

## Ambang dan biaya per desa skala populasi: A 16 warga ambang
## 86 biaya 50, B 8 warga ambang 72 biaya 36. Sisa minimal 36
## di kedua desa tetap menjaga cadangan di atas ambang krisis
## 22. Inflow lumbung diturunkan di sim_engine (panen 0,45 per
## kapita, hasil petani 0,5, makan dari lumbung 0,36) supaya
## stok alami penutupan tidak lagi mentok cap 118 sampai 120.
## Probe alami dua seed sesudah fix: tutup hari 15 seed
## 20261216 A 85,6 B 75,3 dan seed 777 A 82,8 B 47,7. Jadi
## pesta tidak selalu jadi, dan di A seed pertama urunan 1
## porsi persis menentukan 85,6 ke ambang 86.
const FESTIVAL_COST = {"A": 50.0, "B": 36.0}
const FESTIVAL_THRESHOLD = {"A": 86.0, "B": 72.0}
const RESOLVE_MINUTE = 1080.0
const GATHER_END_MINUTE = 1200.0

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state
	ensure_records()


func ensure_records() -> void:
	for v in ["A", "B"]:
		if not state.festival_by_village.has(v):
			var record = FestivalRecord.new()
			record.village = v
			state.festival_by_village[v] = record


func record_for(village: String) -> RefCounted:
	ensure_records()
	return state.festival_by_village[village]


## Stok satu desimal koma Indonesia: 85,6 tidak tampil sebagai 86.
static func fmt_stock(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


## Porsi utuh yang masih kurang menuju ambang, dari nilai asli.
func stock_gap_text(village: String) -> String:
	var stock = float(state.field_by_village[village])
	var threshold = float(FESTIVAL_THRESHOLD[village])
	if state.tension_food and state.tension_village == village:
		return "lumbung genting, pesta bisa batal walau stok cukup"
	if stock >= threshold:
		return "ambang tercapai"
	return "kurang %d porsi utuh" % int(ceil(threshold - stock))


## Hari pertama musim gugur: hari 15, 43, 71, dan seterusnya.
static func is_festival_day(day: int) -> bool:
	return (day - 1) % 28 == 14


## Dipanggil _new_day sesudah dagang dan cek pangan. Save lama
## yang sudah melewati pembukaan hari itu menunggu gugur
## berikutnya, tidak ada potongan surut.
func _new_day() -> void:
	if not is_festival_day(state.day):
		return
	for v in ["A", "B"]:
		var record = record_for(v)
		record.event_day = state.day
		record.status = "berlangsung"
		record.choice = ""
		state.emit("festival",
			"Pesta panen desa %s dibuka sampai pukul 18.00, stok %s dari ambang %s, %s." % [
				v, fmt_stock(float(state.field_by_village[v])),
				fmt_stock(float(FESTIVAL_THRESHOLD[v])), stock_gap_text(v)])


## Penyelesaian lewat tick normal. Tidur dan catch-up yang
## melintasi pukul 18.00 tetap menghasilkan satu hasil.
func tick_check() -> void:
	for v in ["A", "B"]:
		var record = record_for(v)
		if record.status != "berlangsung":
			continue
		if state.day > record.event_day \
				or state.minute_of_day >= RESOLVE_MINUTE:
			_resolve(v, record)


func _resolve(village: String, record) -> void:
	var stock = float(state.field_by_village[village])
	var tension_here = state.tension_food \
		and state.tension_village == village
	if stock >= float(FESTIVAL_THRESHOLD[village]) and not tension_here:
		state.field_by_village[village] = stock - float(FESTIVAL_COST[village])
		state.trust_by_village[village] = clampf(
			float(state.trust_by_village[village]) + 3.0, 0.0, 100.0)
		record.status = "berhasil"
		state.add_chronicle("pesta",
			"Pesta panen desa %s berhasil, %.0f pangan dipakai, sisa %.0f." % [
				village, float(FESTIVAL_COST[village]),
				float(state.field_by_village[village])])
		state.emit("festival",
			"Pesta panen desa %s jadi, warga kumpul di alun-alun sampai pukul 20.00." % village)
		return
	record.status = "batal"
	var reason = "lumbung sedang genting" if tension_here \
		else "stok %s di bawah ambang %s, %s" % [fmt_stock(stock),
			fmt_stock(float(FESTIVAL_THRESHOLD[village])),
			stock_gap_text(village)]
	state.add_chronicle("pesta",
		"Pesta panen desa %s batal, %s, sisa stok %.0f." % [
			village, reason, stock])
	state.emit("festival",
		"Pesta panen desa %s batal, %s. Warga menyimpan stok." % [
			village, reason])


## Warga desa ini sedang kumpul pesta di alun-alun.
func is_gathering(village: String) -> bool:
	var record = record_for(village)
	return record.status == "berhasil" \
		and record.event_day == state.day \
		and state.minute_of_day < GATHER_END_MINUTE


func active_near(pos: Vector2) -> bool:
	for v in ["A", "B"]:
		var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
		if pos.distance_to(center) <= 10.0 \
				and record_for(v).status == "berlangsung":
			return true
	return false


func invite_text(village: String) -> String:
	var record = record_for(village)
	if record.status != "berlangsung":
		return ""
	return " Warga mengundangmu ke pesta panen sampai pukul 18.00, stok %s dari ambang %s, %s." % [
		fmt_stock(float(state.field_by_village[village])),
		fmt_stock(float(FESTIVAL_THRESHOLD[village])),
		stock_gap_text(village)]


## Pilihan pemain di alun-alun: urunan, ambil jatah dulu, abaikan.
## Satu pilihan per desa per acara, terikat acara supaya ganti
## wajah tidak menggandakan jatah. Hanya saksi memberi nama.
func choose(action: String, me, target_village: String = "") -> String:
	var village = target_village
	var best_d = 10.0
	for v in (["A", "B"] if village == "" else []):
		var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
		var d = me.pos.distance_to(center)
		if d <= best_d and record_for(v).status == "berlangsung":
			best_d = d
			village = v
	if village == "":
		return "Tidak ada pesta panen berlangsung di alun-alun ini."
	var record = record_for(village)
	if record.choice != "":
		return "Kamu sudah memilih untuk pesta desa %s, satu pilihan per acara." % village
	var stock = float(state.field_by_village[village])
	match action:
		"urunan-pesta":
			if me.food < 1:
				return "Tasmu kosong, tidak ada pangan untuk urunan pesta."
			if stock >= 120.0:
				return "Lumbung desa %s penuh, urunanmu tidak muat." % village
			me.food -= 1
			state.field_by_village[village] = minf(120.0, stock + 1.0)
			record.choice = "urunan"
			if state.witness(me.pos, "pesta", me.person_id, 1.5,
					"Pendatang urunan pangan untuk pesta panen.") > 0:
				state.add_reputation("warga", me.person_id, 0, 1.0, 1.0, 0)
			return "Kamu urunan 1 pangan untuk pesta desa %s, stok jadi %s dari ambang %s, %s." % [
			village, fmt_stock(float(state.field_by_village[village])),
			fmt_stock(float(FESTIVAL_THRESHOLD[village])),
			stock_gap_text(village)]
		"ambil-jatah":
			if stock < 1.0:
				return "Lumbung desa %s kosong, tidak ada jatah untuk diambil." % village
			state.field_by_village[village] = stock - 1.0
			me.food += 1
			record.choice = "ambil"
			if state.witness(me.pos, "pesta", me.person_id, -1.5,
					"Pendatang mengambil jatah pesta lebih dulu.") > 0:
				state.add_reputation("warga", me.person_id, 0, -1.0, -1.0, 0)
			return "Kamu ambil jatah dulu dari lumbung desa %s, stok jadi %s dari ambang %s, %s." % [
			village, fmt_stock(float(state.field_by_village[village])),
			fmt_stock(float(FESTIVAL_THRESHOLD[village])),
			stock_gap_text(village)]
		"abaikan-pesta":
			record.choice = "abaikan"
			return "Kamu mengabaikan pesta desa %s. Warga memutuskan sendiri pukul 18.00." % village
	return ""
