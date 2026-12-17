extends RefCounted
## Preview jujur semua tombol: label, deskripsi, biaya, bahaya,
## dan syarat gagal, dihitung dari aturan yang sama dengan
## eksekusi. HUD menampilkan ini, bukan tebakan statis.

const Geo = preload("res://scripts/geo.gd")
const SimSandbox = preload("res://scripts/sim/sim_sandbox.gd")
const SimFestival = preload("res://scripts/sim/sim_festival.gd")

const KIND_NAMES = {
	"rumah": "Rumah", "rumah-pemain": "Rumahmu", "kuil": "Kuil",
	"bengkel": "Bengkel", "pasar": "Lapak Pasar", "sumur": "Sumur Pompa",
	"ladang": "Ladang", "pagar": "Pagar", "peti": "Peti",
	"pohon-tanam": "Pohon Tanam", "pohon": "Pohon", "alat": "Alat",
	"gudang": "Gudang", "menara": "Menara", "tembok": "Tembok",
	"mesin": "Mesin Uap", "tambang": "Tambang",
}


static func kind_name(kind: String) -> String:
	return String(KIND_NAMES.get(kind, kind.capitalize()))


static func _row(label: String, desc: String, cost: String,
		danger: bool = false, ok: bool = true) -> Dictionary:
	return {"label": label, "desc": desc, "cost": cost,
		"danger": danger, "ok": ok}


static func _clock(minute: int) -> String:
	return "%02d:%02d" % [minute / 60, minute % 60]


## Semua preview untuk konteks terkunci saat ini.
static func all(e, person_id: int, building_id: int,
		facing: Vector2) -> Dictionary:
	var state = e.state
	var me = state.player()
	var near = state.person_by_id(person_id) if person_id > 0 else null
	if near == null:
		near = e.nearest_person(me.pos, 4.2)
	var locked_b = state.building_by_id(building_id) \
		if building_id > 0 else null
	var out: Dictionary = {}
	var nm = near.display_name if near != null else "warga"
	var mins = e.ACTION_MINUTES
	out["bicara"] = _row("Bicara ke " + nm,
		"%s, %s, lagi %s" % [nm, near.job, near.activity] \
			if near != null else "Tidak ada warga cukup dekat",
		"%d mnt" % mins["bicara"], false, near != null)
	out["beri-makanan"] = _row("Beri Pangan ke " + nm,
		"1 pangan dari tasmu (punya %d) pindah ke %s" % [me.food, nm],
		"1 pangan · 3 mnt", false, near != null and me.food > 0)
	out["ambil-makanan"] = _row("Ambil Pangan dari " + nm,
		"%s membawa %d pangan, saksi mengingat" % [nm, near.food] \
			if near != null else "Tidak ada warga cukup dekat",
		"3 mnt", true, near != null and near.food > 0)
	out["beri-kayu"] = _row("Beri Kayu ke " + nm,
		"1 kayu dari tasmu (punya %d) pindah ke %s" % [me.wood, nm],
		"1 kayu · 3 mnt", false, near != null and me.wood > 0)
	out["ambil-kayu"] = _row("Ambil Kayu dari " + nm,
		"%s membawa %d kayu, saksi mengingat" % [nm, near.wood] \
			if near != null else "Tidak ada warga cukup dekat",
		"3 mnt", true, near != null and near.wood > 0)
	var wage = e.actions.help_wage(me, near, locked_b)
	out["bantu"] = _row("Bantu Kerja",
		"Lelah +9, lapar +5. Hasil: %s" % wage,
		"45 mnt", false, me.fatigue < 92.0)
	out["makan"] = _row("Makan",
		"1 pangan dari tas (punya %d), lapar -55" % me.food,
		"1 pangan · 10 mnt", false, me.food > 0)
	var plan = e.actions.sleep_plan(me, locked_b)
	if plan.is_empty():
		out["tidur"] = _row("Tidur",
			"Cari rumah atau kuil dulu untuk tidur aman",
			"belum bisa", false, false)
	else:
		var bed = plan["bed"]
		var desc = "%s di %s desa %s, bangun %s, lelah -%d, badan +%d" % [
			"Tidur siang" if plan["nap"] else "Tidur malam",
			kind_name(bed.kind), bed.village, _clock(plan["wake"]),
			35 if plan["nap"] else 75, 6 if plan["nap"] else 18]
		if String(plan["pay"]) != "":
			desc += ". " + String(plan["pay"]).capitalize()
		out["tidur"] = _row("Tidur", desc,
			"2 jam" if plan["nap"] else "sampai pagi")
	out["pukul"] = _row("Pukul " + nm,
		"Badan %s -12, saksi mengingat wajahmu" % nm,
		"2 mnt", true, near != null)
	out["luruskan"] = _row("Luruskan Rumor ke " + nm,
		"Bantah cerita tentangmu di kepala %s" % nm, "10 mnt",
		false, near != null)
	out["mengaku"] = _row("Mengaku Identitas ke " + nm,
		"Klaim wajah lamamu, diuji ingatan %s" % nm, "15 mnt",
		true, near != null)
	out["bohong"] = _row("Bohong ke " + nm,
		"Sangkal tuduhan pengambilan", "5 mnt", true, near != null)
	out["rayu"] = _row("Rayu " + nm,
		"Tawarkan 1 pangan dari tasmu (punya %d)" % me.food,
		"1 pangan · 5 mnt", false, near != null and me.food > 0)
	out["ancam"] = _row("Ancam " + nm,
		"Dia takut dan menjaga jarak", "5 mnt", true, near != null)
	out["ajak-ikut"] = _row("Ajak " + nm + " Ikut",
		"Minta dia jadi pengikutmu", "5 mnt", false, near != null)
	out["minta-bekal"] = _row("Minta Bekal dari " + nm,
		"Seporsi dari pengikutmu bila dia mampu", "5 mnt",
		false, near != null)
	out["titip-penerus"] = _row("Titip Penerus ke " + nm,
		"Dia memimpin pengikutmu nanti", "10 mnt", false, near != null)
	# Sembuh dua arah, tidak tertukar.
	var patient = e.powers.heal_patient(me, near)
	if patient != null:
		out["sembuh"] = _row("Rawat " + patient.display_name,
			"Kamu penyembuh: badanmu -3, lelah +12, %s pulih 25 (badan %.0f)" % [
				patient.display_name, patient.health],
			"30 mnt")
	else:
		out["sembuh"] = _row("Rawat Warga Sakit",
			"Tidak ada warga sakit (badan di bawah 85) cukup dekat. Badanmu tidak dipakai",
			"belum bisa", false, false)
	if near != null and near.heal_progress >= 2:
		out["minta-rawat"] = _row("Minta Dirawat " + nm,
			"%s penyembuh: dia lelah +12, badanmu pulih 25 (badan %.0f)" % [
				nm, me.health],
			"30 mnt", false, me.health < 85.0)
	else:
		out["minta-rawat"] = _row("Minta Dirawat",
			"%s belum belajar Sembuh" % nm, "belum bisa", false, false)
	var temple = locked_b if locked_b != null and locked_b.kind == "kuil" \
		else state.world.nearest(me.pos, ["kuil"], 7.0)
	var tv = temple.village if temple != null else "A"
	var ritual_cd = e._cooldown_remaining("ritual", tv)
	out["ritual"] = _row("Ritual Kuil Desa " + tv,
		"Sesaji 1 pangan (punya %d), lelah +10, percaya dan daya ritual naik, hasil ladang tidak pasti%s" % [
			me.food,
			". Sudah ritual hari ini" if ritual_cd > 0 else ""],
		"1 pangan · 60 mnt", false,
		temple != null and me.food >= 1 and ritual_cd == 0)
	out["ramal"] = _row("Ramal di Kuil Desa " + tv,
		"Tanda musim dan jadwal makhluk kuno", "20 mnt",
		false, temple != null)
	out["kuasa"] = _row("Ubah Cuaca",
		"Lelah +16. Hujan atau petir meleset, sambaran dekat badanmu -18",
		"15 mnt", true, me.fatigue < 95.0)
	var uv = near.village if near != null else tv
	out["uap"] = _row("Senjata Uap ke " + nm,
		"Bara desa %s -1 (stok %s), badan %s -16" % [uv,
			SimFestival.fmt_stock(float(state.coal_by_village[uv])), nm],
		"1 bara · 5 mnt", true,
		near != null and float(state.coal_by_village[uv]) >= 1.0)
	var creature_ok = state.creature_alive \
		and me.pos.distance_to(e.creature_pos()) <= 16.0
	out["beri-makhluk"] = _row("Beri Makan Makhluk",
		"2 pangan dari tasmu (punya %d), suasana hatinya membaik" % me.food,
		"2 pangan · 15 mnt", false, creature_ok and me.food >= 2)
	out["sembah"] = _row("Sembah Makhluk",
		"Berlutut di hadapannya, lelah +6, daya ritual naik",
		"30 mnt", false, creature_ok)
	out["buru"] = _row("Buru Makhluk Kuno",
		"Badanmu -22, lelah +15, makhluk terluka 35",
		"45 mnt", true, creature_ok)
	var well = locked_b if locked_b != null and locked_b.kind == "sumur" \
		else state.world.nearest(me.pos, ["sumur"], 6.5)
	if well != null:
		var on = bool(state.pump_by_village.get(well.village, false))
		out["pompa"] = _row("Matikan Pompa" if on else "Nyalakan Pompa",
			"Pompa desa %s %s, bara desa %s %s" % [well.village,
				"mati, ladang kering pelan" if on else "menyala, ladang terairi",
				well.village,
				SimFestival.fmt_stock(float(state.coal_by_village[well.village]))],
			"5 mnt")
	else:
		out["pompa"] = _row("Pompa", "Dekati sumur pompa desa",
			"belum bisa", false, false)
	var target = e.sandbox.destroy_target(me, locked_b)
	if target != null:
		var own = target.owner_person_id == me.person_id
		out["hancurkan"] = _row("Hancurkan " + kind_name(target.kind),
			"%s desa %s%s. Dapat 1 kayu, lelah +6%s" % [
				kind_name(target.kind), target.village,
				" milikmu" if own else " bukan milikmu",
				"" if own else ", warga melihat dan mengingat"],
			"15 mnt", true)
	else:
		out["hancurkan"] = _row("Hancurkan",
			"Tidak ada struktur cukup dekat", "belum bisa", false, false)
	out["tanah-naik"] = _row("Tanah Naik",
		"Angkat tanah di depanmu, lelah +10", "45 mnt")
	out["tanah-turun"] = _row("Tanah Turun",
		"Turunkan tanah di depanmu, lelah +10", "45 mnt")
	for action in ["bangun-pagar", "bangun-peti", "bangun-pohon",
			"bangun-rumah", "bangun-alat", "bangun-gudang",
			"bangun-menara", "bangun-tembok", "bangun-mesin",
			"bangun-tambang"]:
		var kind = action.trim_prefix("bangun-")
		var cost = SimSandbox.build_cost(kind)
		var spot = SimSandbox.build_spot(me, facing)
		var blocker = e.sandbox.build_blocker(kind, spot)
		var label = ("Tanam Pohon" if kind == "pohon" else
			"Pasang Peti" if kind == "peti" else
			"Bangun " + kind_name(kind))
		out[action] = _row(label,
			"Di titik bayangan depanmu%s. Kayu punya %d, lelah +8" % [
				"" if blocker == "" else ", tapi " + blocker, me.wood],
			"%d kayu · %d mnt" % [cost, mins[action]], false,
			me.wood >= cost and blocker == "" and me.fatigue < 92.0)
	# Pesta: stok persis dan porsi kurang.
	var fv = ""
	for v in ["A", "B"]:
		var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
		if me.pos.distance_to(center) <= 10.0 \
				and e.festival.record_for(v).status == "berlangsung":
			fv = v
	if fv != "":
		var stock = float(state.field_by_village[fv])
		var thr = float(SimFestival.FESTIVAL_THRESHOLD[fv])
		var gap = e.festival.stock_gap_text(fv)
		out["urunan-pesta"] = _row("Urunan Pesta Desa " + fv,
			"Stok %s dari ambang %s, %s. Tasmu %d pangan" % [
				SimFestival.fmt_stock(stock),
				SimFestival.fmt_stock(thr), gap, me.food],
			"1 pangan · 5 mnt", false, me.food >= 1)
		out["ambil-jatah"] = _row("Ambil Jatah Dulu",
			"Stok %s dari ambang %s, %s. Stok turun 1" % [
				SimFestival.fmt_stock(stock),
				SimFestival.fmt_stock(thr), gap],
			"5 mnt", true, stock >= 1.0)
		out["abaikan-pesta"] = _row("Abaikan Pesta Desa " + fv,
			"Biarkan warga memutuskan pukul 18.00, %s" % gap, "gratis")
	return out
