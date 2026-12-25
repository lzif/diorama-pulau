extends RefCounted
## Resolver satu pintu untuk preview tombol dan eksekusi do_action.
## Preview memakai konteks terkunci, eksekusi memakai sasaran
## eksplisit dari baris preview. Keduanya melewati validasi jenis,
## jarak, biaya, dan cooldown yang sama di sini, jadi tombol tidak
## menjanjikan aksi yang eksekusinya batal diam-diam.

const Geo = preload("res://scripts/geo.gd")
const SimSandbox = preload("res://scripts/sim/sim_sandbox.gd")
const SimFestival = preload("res://scripts/sim/sim_festival.gd")
const SimMarket = preload("res://scripts/sim/sim_market.gd")

const PERSON_DIST := 5.2
const TEMPLE_EDGE := 7.0
const WELL_EDGE := 6.5
const BED_EDGE := 6.5
const WORK_EDGE := 7.0
const DESTROY_EDGE := 4.5
const CREATURE_DIST := 16.0

const KIND_NAMES = {
	"rumah": "Rumah", "rumah-pemain": "Rumahmu", "kuil": "Kuil",
	"bengkel": "Bengkel", "pasar": "Lapak Pasar", "sumur": "Sumur Pompa",
	"ladang": "Ladang", "pagar": "Pagar", "peti": "Peti",
	"pohon-tanam": "Pohon Tanam", "pohon": "Pohon", "alat": "Alat",
	"gudang": "Gudang", "menara": "Menara", "tembok": "Tembok",
	"mesin": "Mesin Uap", "tambang": "Tambang", "lampu": "Lampu",
	"jalan": "Jalan Setapak", "jembatan": "Jembatan", "lentera": "Lentera",
	"batu": "Batu", "dermaga": "Dermaga", "perahu": "Perahu",
}
const WORK_KINDS = ["ladang", "bengkel", "kuil", "pasar", "sumur"]
const BED_KINDS = ["rumah", "rumah-pemain", "kuil"]
const DESTROY_KINDS = SimSandbox.DESTROY_KINDS
const PERSON_ACTIONS = ["janji-pangan", "bicara", "beri-makanan", "ambil-makanan",
	"beri-kayu", "ambil-kayu", "pukul", "mengaku",
	"bohong", "rayu", "ancam", "minta-rawat", "ajak-ikut",
	"minta-bekal", "uap"]

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


static func kind_name(kind: String) -> String:
	return String(KIND_NAMES.get(kind, kind.capitalize()))


## Rumah buatan pemain tetap milik badan lama setelah berganti penerus.
func building_name(b) -> String:
	if b.kind == "rumah-pemain" and b.owner_person_id != state.player_person_id:
		return "Rumah"
	return kind_name(b.kind)


static func fmt_minutes(minutes: int) -> String:
	if minutes >= 120 and minutes % 60 == 0:
		return "%d jam" % (minutes / 60)
	if minutes >= 90:
		return "%d jam %d mnt" % [minutes / 60, minutes % 60]
	return "%d mnt" % minutes


func _base(action: String) -> Dictionary:
	var minutes = int(e.ACTION_MINUTES.get(action, 0))
	return {"action": action, "ok": true, "reason": "",
		"label": action, "desc": "", "desc_short": "",
		"danger": false,
		"cost_text": fmt_minutes(minutes) if minutes > 0 else "gratis",
		"cost_minutes": minutes, "cost_resources": {},
		"person": null, "building": null, "person_id": -1,
		"building_id": -1, "at": state.player().pos,
		"village": "", "spot": Vector2.ZERO, "plan": {}}


func _fail(r: Dictionary, reason: String) -> Dictionary:
	r["ok"] = false
	r["reason"] = reason
	r["desc"] = reason
	return r


func _cost(r: Dictionary, text: String, resources: Dictionary = {}) -> void:
	r["cost_text"] = text
	r["cost_resources"] = resources


func _set_person(r: Dictionary, p) -> void:
	r["person"] = p
	r["person_id"] = p.person_id if p != null else -1
	if p != null:
		r["at"] = p.pos
		r["village"] = p.village


func _set_building(r: Dictionary, b) -> void:
	r["building"] = b
	r["building_id"] = b.building_id if b != null else -1
	if b != null:
		r["at"] = b.pos
		r["village"] = b.village


func _nearest_building(me, kinds: Array, edge_limit: float):
	var best = null
	var best_d = edge_limit
	for b in state.world.buildings:
		if b.kind not in kinds or b.condition <= 0.0:
			continue
		var d = b.edge_distance(me.pos)
		if d <= edge_limit and (best == null or d < best_d):
			best_d = d
			best = b
	return best


## Orang sasaran: ID terkunci tidak pernah diganti orang lewat.
## Tanpa ID, warga terdekat dalam jarak aksi yang sama.
func _resolve_person(r: Dictionary, me, person_id: int,
		no_target: String) -> bool:
	if person_id > 0:
		var p = state.person_by_id(person_id)
		if p == null or not p.alive or p.person_id == me.person_id:
			_fail(r, "Batal: sasaranmu sudah pergi atau berubah. Tidak ada biaya.")
			return false
		_set_person(r, p)
		if me.pos.distance_to(p.pos) > PERSON_DIST:
			_fail(r, "Batal: %s terlalu jauh sekarang. Dekati lagi, tidak ada biaya." % p.display_name)
			return false
		return true
	var near = e.nearest_person(me.pos, PERSON_DIST + 0.001)
	if near == null:
		_fail(r, no_target)
		return false
	_set_person(r, near)
	return true


## Bangunan sasaran. Di preview, konteks jenis lain berarti cari
## bangunan sah terdekat dan namai di label. Di eksekusi, ID
## eksplisit jenis salah batal, tidak pernah dipakai sebagai
## jenis lain dan tidak diganti bangunan sebelah.
func _resolve_building(r: Dictionary, me, building_id: int,
		kinds: Array, edge_limit: float, explicit: bool,
		only_text: String, no_target: String) -> bool:
	if building_id > 0:
		var b = state.building_by_id(building_id)
		if b == null or b.condition <= 0.0:
			_fail(r, "Batal: tempat sasaran sudah berubah. Tidak ada biaya.")
			return false
		if b.kind not in kinds:
			if explicit:
				_set_building(r, b)
				_fail(r, "Batal: sasaran terkunci %s, aksi ini hanya di %s. Tidak ada biaya." % [
					building_name(b), only_text])
				return false
			b = _nearest_building(me, kinds, edge_limit)
			if b == null:
				_fail(r, no_target)
				return false
			_set_building(r, b)
			return true
		_set_building(r, b)
		if b.edge_distance(me.pos) > edge_limit:
			_fail(r, "Batal: %s terlalu jauh sekarang. Dekati lagi, tidak ada biaya." % building_name(b))
			return false
		return true
	var near = _nearest_building(me, kinds, edge_limit)
	if near == null:
		_fail(r, no_target)
		return false
	_set_building(r, near)
	return true


func _cooldown_fail(r: Dictionary, action: String, key: String,
		message: String) -> bool:
	var left = e._cooldown_remaining(action, key)
	if left <= 0:
		return false
	_fail(r, "%s Jeda sisa %s, tidak ada biaya." % [
		message, fmt_minutes(left)])
	return true


func resolve(action: String, person_id: int = -1,
		building_id: int = -1, facing: Vector2 = Vector2(0, 1),
		explicit: bool = false, target_key: String = "", approved_spot := Vector2.INF) -> Dictionary:
	var me = state.player()
	var r = _base(action)
	if me == null or not me.alive:
		return _fail(r, "Badanmu tumbang.")
	r["at"] = me.pos
	if action in PERSON_ACTIONS:
		return _resolve_person_action(r, me, action, person_id)
	match action:
		"bangun-area":
			if e.sandbox.area == null or (approved_spot != Vector2.INF and approved_spot != e.sandbox.area.destination):
				return _fail(r, "Area berubah. Pilih ulang.")
			return e.sandbox.area.resolve(e.sandbox, r, me)
		"beli-pangan", "jual-pangan":
			return _resolve_market(r, me, person_id, building_id, target_key)
		"bantu":
			return _resolve_help(r, me, person_id, building_id, explicit)
		"sembuh":
			return _resolve_heal(r, me, person_id)
		"makan-lumbung":
			r.label = "Makan di Lumbung"
			var v := "A" if me.pos.distance_to(Geo.VILLAGE_A) <= 10.0 else "B"
			var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
			r.village = v
			r.desc = "Lumbung %s −0,36 pangan. Lapar −42, tas tetap utuh." % v
			if me.hunger <= 82.0:
				return _fail(r, "Untuk Lapar di atas 82.")
			if me.pos.distance_to(center) > 10.0:
				return _fail(r, "Dekati alun-alun desa.")
			if state.field_by_village[v] <= 1.0:
				return _fail(r, "Pangan lumbung tidak cukup.")
			return r
		"makan":
			r["label"] = "Makan"
			_cost(r, "1 pangan · 10 mnt", {"pangan": 1})
			r["desc"] = "1 pangan dari tas (punya %d), lapar -55" % me.food
			if me.food <= 0:
				return _fail(r, "Tidak ada makanan. Bantu kerja atau minta ke warga.")
			return r
		"tidur":
			return _resolve_sleep(r, me, building_id, explicit)
		"ritual":
			return _resolve_temple(r, me, action, building_id, explicit)
		"pompa":
			return _resolve_pump(r, me, building_id, explicit)
		"hancurkan":
			return _resolve_destroy(r, me, building_id, explicit)
		"kuasa":
			r["label"] = "Ubah Cuaca"
			r["danger"] = true
			r["desc"] = "Lelah +16. Petir bisa mengurangi pangan dan percaya 3. Sambaran dekat badanmu -18, bisa fatal. Saksi mengingat."
			if me.fatigue >= 95.0:
				return _fail(r, "Badanmu terlalu lelah untuk memanggil kuasa.")
			if _cooldown_fail(r, "kuasa", "langit",
					"Langit baru saja menjawab."):
				return r
			return r
		"beri-makhluk", "sembah", "buru":
			return _resolve_creature(r, me, action)
		"urunan-pesta", "ambil-jatah":
			return _resolve_festival(r, me, action, target_key)
		"tanah-naik", "tanah-turun":
			var spot = approved_spot if approved_spot != Vector2.INF else e.sandbox.effective_spot(action, me, facing)
			r["spot"] = spot
			r["at"] = spot
			r["label"] = "Tanah Naik" if action == "tanah-naik" else "Tanah Turun"
			r["desc"] = "%s tanah di titik pilihan, lelah +10. Saksi mengingat." % (
				"Angkat" if action == "tanah-naik" else "Turunkan")
			if me.fatigue >= 92.0:
				return _fail(r, "Terlalu lelah menggali tanah, tidur dulu.")
			if me.pos.distance_to(spot) > 7.0:
				return _fail(r, "Titik terlalu jauh, mendekatlah.")
			# Mutasi beradius 4 m memengaruhi pula sudut sel yang
			# menginterpolasi tinggi tepat di bawah tapak.
			for b in state.world.buildings:
				if b.condition <= 0 or b.kind not in SimSandbox.BuildingRecord.SURFACES:
					continue
				var half := SimSandbox.BuildingRecord.half_size(b.kind, b.turns) + Vector2.ONE
				if SimSandbox.BuildingRecord.box_distance(spot - b.pos, half) < 4.0:
					return _fail(r, "Bongkar %s dulu sebelum mengubah tanah di dekatnya." % b.kind)
			if state.world.height_at(spot.x, spot.y) < 0.2:
				return _fail(r, "Tanah di depanmu air atau pantai, hadap ke darat dulu.")
			return r
		_:
			if action.begins_with("bangun-") and e.ACTION_MINUTES.has(action):
				return _resolve_build(r, me, action, facing, approved_spot)
			r["label"] = "Aksi tidak dikenal"
			return _fail(r, "Aksi tidak dikenal, tidak ada biaya.")


func _resolve_person_action(r: Dictionary, me, action: String,
		person_id: int) -> Dictionary:
	var no_target = "Tidak ada warga cukup dekat. Dekati warga dulu."
	# Jawaban tuduhan tanpa lock menunjuk pendengar tertuduh
	# terdekat, bukan warga lewat. Pendengar mati tidak diganti.
	if action in ["bohong", "rayu", "ancam"] and person_id <= 0:
		var best = null
		var best_d = PERSON_DIST
		for p in state.persons:
			if not p.alive or p.person_id == me.person_id:
				continue
			if e.dialogue.accusation_for(p, me.person_id).is_empty():
				continue
			var d = me.pos.distance_to(p.pos)
			if d <= PERSON_DIST and (best == null or d < best_d):
				best = p
				best_d = d
		if best == null:
			r["label"] = {"bohong": "Bohong", "rayu": "Rayu",
				"ancam": "Ancam"}[action]
			return _fail(r,
				"Dekati pendengar yang menuduhmu dulu. Tidak ada tuduhan yang bisa dijawab di dekatmu, tidak ada biaya.")
		person_id = best.person_id
	if not _resolve_person(r, me, person_id, no_target):
		# Label tetap menyebut aksi supaya baris sheet terbaca.
		r["label"] = {
			"janji-pangan": "Janji Seporsi", "bicara": "Bicara", "beri-makanan": "Beri Pangan",
			"ambil-makanan": "Ambil Pangan", "beri-kayu": "Beri Kayu",
			"ambil-kayu": "Ambil Kayu", "pukul": "Pukul",
			"mengaku": "Mengaku Identitas",
			"bohong": "Bohong", "rayu": "Rayu", "ancam": "Ancam",
			"minta-rawat": "Minta Dirawat", "ajak-ikut": "Ajak Ikut",
			"minta-bekal": "Minta Bekal",
			"uap": "Senjata Uap"}.get(action, action)
		return r
	var near = r["person"]
	var nm = near.display_name
	match action:
		"janji-pangan":
			r["label"] = "Janji Seporsi"
			r["danger"] = true
			r["desc"] = "Bawa 1 pangan untuk %s sebelum %s. Ingkar: hormat −2, sayang −2." % [
				nm, e.promises.deadline_text()]
			r["desc_short"] = "1 pangan sebelum %s · ingkar −2 hormat/sayang" % e.promises.deadline_text()
			var refusal: String = e.promises.refusal(me, near)
			if refusal != "":
				return _fail(r, refusal)
		"bicara":
			r["label"] = "Bicara ke " + nm
			r["desc"] = "%s, %s, lagi %s" % [nm, near.job, near.activity]
			var hint: String = e.dialogue.repair_hint(near, me.person_id)
			if hint != "":
				if e.dialogue.pending(near, me.person_id).is_empty() and not e.dialogue.outstanding(near, me.person_id).is_empty():
					hint = "Dengar permintaan " + nm
				r["desc_short"] = hint
				r["desc"] = hint
		"beri-makanan", "ambil-makanan", "beri-kayu", "ambil-kayu":
			var item = "pangan" if action.ends_with("makanan") else "kayu"
			var giving = action.begins_with("beri")
			r["label"] = "%s %s %s %s" % [
				"Beri" if giving else "Ambil", item.capitalize(),
				"ke" if giving else "dari", nm]
			r["danger"] = not giving
			_cost(r, "1 %s · 3 mnt" % item if giving else "3 mnt",
				{item: 1} if giving else {})
			if giving:
				var have = me.food if item == "pangan" else me.wood
				r["desc"] = "1 %s dari tasmu (punya %d) pindah ke %s" % [
					item, have, nm]
				if have <= 0:
					return _fail(r, "Kamu kosong, tidak ada %s untuk diberi." % item)
				if action == "beri-makanan" and e.promises.active_for(near):
					r["desc"] = "Tepati janji kepada %s: beri 1 pangan sebelum %s." % [
						nm, e.promises.deadline_text(state.food_promise.due_tick - state.tick_count)]
					r["desc_short"] = "Tepati janji · sebelum %s" % \
						e.promises.deadline_text(state.food_promise.due_tick - state.tick_count)
				elif not e.dialogue.outstanding(near, me.person_id, "makanan" if item == "pangan" else item).is_empty():
					r["desc"] = "Ganti 1 %s. Bicara besok untuk berdamai." % item
					r["desc_short"] = r["desc"]
			else:
				var have2 = near.food if item == "pangan" else near.wood
				r["desc"] = "%s membawa %d %s, saksi mengingat. Hormat −1, sayang −1,5, utang +2" % [
					nm, have2, item]
				if have2 <= 0:
					return _fail(r, "%s tidak membawa %s." % [nm, item])
			if _cooldown_fail(r, action, str(near.person_id),
					"%s baru saja bertukar barang denganmu." % nm):
				return r
		"pukul":
			r["label"] = "Pukul " + nm
			r["danger"] = true
			r["desc"] = "Badan %s -12, saksi mengingat wajahmu" % nm
			if _cooldown_fail(r, "pukul", str(near.person_id),
					"%s baru saja kena pukul, warga menahanmu." % nm):
				return r
		"mengaku":
			r["label"] = "Mengaku Identitas ke " + nm
			r["danger"] = true
			r["desc"] = "Ingatan %s menguji klaim. Risiko curiga atau mewarisi utang." % nm
			var best_old = -1
			var best_strength = 0.0
			for m in near.memories:
				var actor = int(m.get("actor", -1))
				if actor != me.person_id and actor > 0 and m.get("kind") != "janji":
					var dead = state.person_by_id(actor)
					if dead != null and not dead.alive \
							and absf(float(m["strength"])) > best_strength:
						best_strength = absf(float(m["strength"]))
						best_old = actor
			if best_old < 0:
				return _fail(r, "%s menolak menguji klaimmu, dia tidak punya ingatan tokoh lama." % nm)
			if state.claimed_identity_by.has(str(me.person_id)) \
					and int(state.claimed_identity_by[str(me.person_id)]) != best_old:
				return _fail(r, "%s menolak, satu wajah tidak bisa jadi banyak tokoh mati." % nm)
			if best_old in state.claimed_old_person_ids:
				return _fail(r, "%s sudah mengakui tokoh lama itu sebelumnya. Nama terukuhkan, tidak bertambah lagi." % nm)
			if _cooldown_fail(r, "mengaku", str(near.person_id),
					"%s sudah mendengar pengakuanmu." % nm):
				return r
		"bohong", "rayu", "ancam":
			r["label"] = "%s %s" % [action.capitalize(),
				("ke " if action != "rayu" else "") + nm]
			r["danger"] = action != "rayu"
			if action == "rayu":
				_cost(r, "1 pangan · 5 mnt", {"pangan": 1})
				r["desc"] = "Tawarkan 1 pangan dari tasmu (punya %d), dia lapar" % me.food
			elif action == "bohong":
				r["desc"] = "Sangkal tuduhan %s. Saksi langsung makin curiga." % nm
			else:
				r["desc"] = "Dia takut dan menjaga jarak, tuduhan tetap hidup"
			if e.dialogue.accusation_for(near, me.person_id).is_empty():
				return _fail(r, "Tidak ada tuduhan pengambilan dari %s untuk dijawab." % nm)
			if action == "rayu" and me.food <= 0:
				return _fail(r, "Tasmu kosong, tidak ada pangan untuk merayu %s." % nm)
			if action == "rayu" and near.hunger <= 70.0:
				return _fail(r, "%s menolak panganmu, perutnya tidak cukup lapar untuk melunak." % nm)
			if _cooldown_fail(r, "jawab", str(near.person_id),
					"%s baru saja mendengar jawabanmu." % nm):
				return r
		"minta-rawat":
			r["label"] = "Minta Dirawat " + nm
			r["desc"] = "%s penyembuh: dia lelah +12, badan −3. Jatah desa terpakai, badanmu pulih 25 (badan %.0f)" % [
				nm, me.health]
			if near.heal_progress < 2:
				return _fail(r, "%s belum belajar Sembuh." % nm)
			if me.health >= 85.0:
				return _fail(r, "%s melihat badanmu masih cukup sehat." % nm)
			if near.health <= 3.0:
				return _fail(r, "%s terlalu lemah untuk merawatmu." % nm)
			if near.fatigue >= 92.0:
				return _fail(r, "%s terlalu lelah untuk merawatmu sekarang." % nm)
			if state.tick_count < near.busy_until_tick:
				return _fail(r, "%s baru bekerja merawat orang, tunggu dia selesai." % nm)
			if int(state.heal_service_day.get(near.village, -1)) == state.day:
				return _fail(r, "Penyembuh desa %s sudah merawat hari ini, kembali besok." % near.village)
			if _cooldown_fail(r, "sembuh", str(me.person_id),
					"Badanmu baru dirawat."):
				return r
		"ajak-ikut":
			r["label"] = "Ajak " + nm + " Ikut"
			r["desc"] = "Minta dia jadi pengikutmu, pekerjaan dan faksinya tetap"
			var refusal: String = e.followers.invite_refusal(me, near)
			if refusal != "":
				return _fail(r, refusal)
		"minta-bekal":
			r["label"] = "Minta Bekal dari " + nm
			r["desc"] = "Seporsi dari pengikutmu, tasnya diisi dari lumbung desanya"
			if near.follows_id != me.person_id:
				return _fail(r, "%s bukan pengikutmu." % nm)
			if me.hunger <= 70.0:
				return _fail(r, "Perutmu belum cukup lapar untuk minta bekal %s." % nm)
			match e.followers.aid_refusal_after_restock(near, me):
				"hari ini":
					return _fail(r, "%s sudah memberimu bekal hari ini." % nm)
				"bekal":
					return _fail(r, "%s cuma punya bekal untuk dirinya sendiri." % nm)
				"lapar":
					return _fail(r, "%s juga lapar, dia menolak demi perutnya sendiri." % nm)
				"krisis":
					return _fail(r, "Desa %s lagi krisis pangan, %s menolak memberi bekal." % [
						near.village, nm])
				"faksi":
					return _fail(r, "Faksi %s memusuhimu, %s menolak membantumu." % [
						near.faction, nm])
		"uap":
			r["label"] = "Senjata Uap ke " + nm
			r["danger"] = true
			_cost(r, "1 bara · 5 mnt", {"bara": 1})
			r["desc"] = "Bara desa %s -1 (stok %s), badan %s -16" % [
				near.village,
				SimFestival.fmt_stock(float(state.coal_by_village[near.village])),
				nm]
			r.desc += ". Bisa membunuh. Saksi mengingat."
			if float(state.coal_by_village[near.village]) < 1.0:
				return _fail(r, "Batu bara desa %s habis, senjata uap dingin." % near.village)
			if _cooldown_fail(r, "uap", str(near.person_id),
					"Ketel uap masih panas."):
				return r
	return r


## Hanya lapak yang dipilih. Jangan beralih ke lapak kedua jika yang
## pertama roboh, sekalipun keduanya berbagi lumbung dan harga.
func _resolve_market(r: Dictionary, me, person_id: int,
		building_id: int, target_key: String) -> Dictionary:
	var buying: bool = r.action == "beli-pangan"
	r.label = "Beli Pangan" if buying else "Jual Pangan"
	var stall = state.building_by_id(building_id) if building_id > 0 else null
	if person_id > 0 or stall == null or stall.kind != "pasar":
		return _fail(r, "Ketuk lapak pasar")
	_set_building(r, stall)
	if stall.condition <= 0.0:
		return _fail(r, "Lapak sudah roboh")
	if stall.village not in ["A", "B"] or (target_key != "" and target_key != stall.village):
		return _fail(r, "Desa berubah, pilih lagi")
	# Harga tetap terbaca saat lapak diketuk dari jauh.
	var offer := SimMarket.quote(state, stall.village, buying)
	r.plan = offer
	r.market_wood = offer.market_wood
	r.market_help = offer.market_help
	var food := SimMarket.FOOD_LOT
	var wood := int(offer.market_wood)
	if buying:
		_cost(r, "−%d kayu · +%d pangan" % [wood, food], {"kayu": wood})
	else:
		_cost(r, "−%d pangan · +%d kayu" % [food, wood], {"pangan": food})
	if me.pos.distance_to(stall.pos) - stall.radius > WORK_EDGE:
		return _fail(r, "Dekati lapak dulu")
	if not offer.ok:
		return _fail(r, offer.reason)
	if buying and me.wood < wood:
		return _fail(r, "Tas perlu %d kayu" % wood)
	if not buying and me.food < food:
		return _fail(r, "Tas perlu %d pangan" % food)
	var minutes := fmt_minutes(r.cost_minutes)
	if buying:
		r.desc_short = minutes + " · Dari lumbung"
		# Selama persiapan pesta, minta tahan bila pembelian ini
		# membuat stok yang tadinya cukup jatuh di bawah ambang.
		var festival = e.festival.record_for(stall.village)
		var stock := float(state.field_by_village[stall.village])
		var threshold := float(SimFestival.FESTIVAL_THRESHOLD[stall.village])
		if festival.status == "berlangsung" and festival.event_day == state.day \
				and state.minute_of_day < SimFestival.RESOLVE_MINUTE \
				and stock >= threshold and stock - food < threshold:
			r.danger = true
			r.desc_short = "Pesta bisa batal · " + minutes
	elif offer.market_help > 0:
		r.desc_short = minutes + " · Bantu desa krisis"
	else:
		r.desc_short = minutes + (" · Harga ganda" if wood == 2 else " · Harga biasa")
	r.desc = "Desa %s · %s" % [stall.village, r.desc_short]
	return r


func _resolve_help(r: Dictionary, me, person_id: int,
		building_id: int, explicit: bool) -> Dictionary:
	r["label"] = "Bantu Kerja"
	var person = null
	var building = null
	if person_id > 0:
		if not _resolve_person(r, me, person_id, ""):
			return r
		person = r["person"]
	if building_id > 0:
		var b = state.building_by_id(building_id)
		if b == null or b.condition <= 0.0:
			return _fail(r, "Batal: tempat sasaran sudah berubah. Tidak ada biaya.")
		if b.kind in WORK_KINDS:
			if b.edge_distance(me.pos) > WORK_EDGE:
				_set_building(r, b)
				return _fail(r, "Batal: %s terlalu jauh sekarang. Dekati lagi, tidak ada biaya." % building_name(b))
			building = b
		elif explicit:
			_set_building(r, b)
			return _fail(r, "Batal: sasaran terkunci %s, bantu hanya di ladang, bengkel, kuil, pasar, sumur, atau warga. Tidak ada biaya." % building_name(b))
	if building == null:
		building = _nearest_building(me, WORK_KINDS, WORK_EDGE)
	if person == null and building == null:
		var near = e.nearest_person(me.pos, PERSON_DIST + 0.001)
		if near == null:
			return _fail(r, "Dekati ladang, bengkel, kuil, pasar, sumur, atau warga untuk bantu kerja.")
		person = near
	if person != null:
		_set_person(r, person)
	if building != null:
		_set_building(r, building)
		if person != null:
			r["at"] = building.pos
			r["label"] = "Bantu di %s desa %s" % [
				building_name(building), building.village]
		else:
			r["label"] = "Bantu di %s desa %s" % [
				building_name(building), building.village]
	else:
		r["label"] = "Bantu " + person.display_name
	var plan = e.actions.help_plan(me, person, building)
	r["plan"] = plan
	r["wage_text"] = String(plan["wage_text"])
	r["wage_short"] = String(plan["wage_short"])
	r["wage_kind"] = String(plan["wage_kind"])
	# Upah dan desa di depan: sel grid cuma dua baris deskripsi.
	var wage_sentence = String(plan["wage_text"])
	r["desc"] = "%s. Lelah +9, lapar +5" % (
		wage_sentence.substr(0, 1).to_upper() + wage_sentence.substr(1))
	if person != null and building != null:
		r["desc"] += ". %s ikut mengingat" % person.display_name
	if me.fatigue >= 92.0:
		return _fail(r, "Badanmu terlalu lelah untuk kerja, tidur dulu.")
	if building != null and building.kind == "bengkel" \
			and bool(state.workshop_by_village.get(building.village, false)) \
			and float(state.coal_by_village[building.village]) < 0.5:
		return _fail(r, "Bengkel kehabisan batu bara, kerja belum menghasilkan apa-apa. Tidak ada biaya.")
	var key = str(building.building_id) if building != null \
		else "warga" + str(person.person_id)
	if _cooldown_fail(r, "bantu", key,
			"Tempat ini sudah cukup dibantu untuk sekarang."):
		return r
	return r


func _resolve_heal(r: Dictionary, me, person_id: int) -> Dictionary:
	r["label"] = "Rawat Warga Sakit"
	var patient = null
	if person_id > 0:
		if not _resolve_person(r, me, person_id, ""):
			r["label"] = "Rawat Warga Sakit"
			return r
		patient = r["person"]
	else:
		patient = e.powers.heal_patient(me, null)
		if patient == null:
			return _fail(r, "Tidak ada warga sakit cukup dekat.")
		_set_person(r, patient)
	r["label"] = "Rawat " + patient.display_name
	r["desc"] = "Kamu penyembuh: badanmu -3, lelah +12, %s pulih 25 (badan %.0f)" % [
		patient.display_name, patient.health]
	if patient.health >= 85.0:
		return _fail(r, "%s badan masih %.0f, Rawat hanya untuk badan di bawah 85." % [
			patient.display_name, patient.health])
	if _cooldown_fail(r, "sembuh", str(patient.person_id),
			"%s baru dirawat, badannya butuh jeda." % patient.display_name):
		return r
	return r


func _resolve_sleep(r: Dictionary, me, building_id: int,
		explicit: bool) -> Dictionary:
	r["label"] = "Tidur"
	var timing = e.actions.sleep_timing()
	r["cost_minutes"] = int(timing["advance"])
	_cost(r, "2 jam" if timing["nap"] else "sampai pagi")
	if not _resolve_building(r, me, building_id, BED_KINDS, BED_EDGE,
			explicit, "rumah atau kuil",
			"Cari rumah atau kuil dulu untuk tidur aman."):
		return r
	var bed = r["building"]
	var plan = e.actions.sleep_plan(me, bed)
	r["plan"] = plan
	r["cost_minutes"] = int(plan["advance"])
	_cost(r, "2 jam" if plan["nap"] else "sampai pagi",
		{"pangan": 1} if String(plan["pay"]).begins_with("bayar") else {})
	var wake = int(plan["wake"])
	r["desc"] = "%s di %s desa %s, bangun %02d:%02d, lelah -%d, badan +%d" % [
		"Tidur siang" if plan["nap"] else "Tidur malam",
		building_name(bed), bed.village, wake / 60, wake % 60,
		35 if plan["nap"] else 75, 6 if plan["nap"] else 18]
	if String(plan["pay"]) != "":
		r["desc"] += ". " + String(plan.pay).left(1).to_upper() + String(plan.pay).substr(1)
	return r


func _resolve_temple(r: Dictionary, me, action: String,
		building_id: int, explicit: bool) -> Dictionary:
	r["label"] = "Ritual Kuil"
	_cost(r, "1 pangan · 60 mnt", {"pangan": 1})
	if not _resolve_building(r, me, building_id, ["kuil"], TEMPLE_EDGE,
			explicit, "kuil", "Dekati kuil untuk %s." % action):
		return r
	var temple = r["building"]
	var v = temple.village
	r["label"] = "Ritual Kuil Desa " + v
	r["desc"] = "Sesaji 1 pangan (punya %d), lelah +10, percaya dan daya ritual naik, hasil ladang tidak pasti. Ketergantungan +6" % me.food
	if me.food < 1:
		return _fail(r, "Butuh 1 makanan untuk sesaji ritual. Jeda ritual tidak terpakai.")
	if _cooldown_fail(r, "ritual", v,
			"Butuh jeda, ritual desa %s sudah dilakukan hari ini." % v):
		return r
	return r


func _resolve_pump(r: Dictionary, me, building_id: int,
		explicit: bool) -> Dictionary:
	r["label"] = "Pompa"
	if not _resolve_building(r, me, building_id, ["sumur"], WELL_EDGE,
			explicit, "sumur pompa", "Dekati sumur pompa desa."):
		return r
	var well = r["building"]
	var on = bool(state.pump_by_village.get(well.village, false))
	r["label"] = ("Matikan Pompa Desa " if on else "Nyalakan Pompa Desa ") \
		+ well.village
	r["desc"] = "Pompa desa %s %s, +0,25 pangan/jam jika bara cukup, bara desa %s %s" % [well.village,
		"menyala" if on else "mati",
		well.village,
		SimFestival.fmt_stock(float(state.coal_by_village[well.village]))]
	# Deskripsi sel dua baris persis: desa dan arah bara di
	# baris pertama, hasil atau penghematan di baris kedua.
	r["desc_short"] = "%s · air berhenti\nhemat 0,1 bara/jam" \
		% well.village if on else \
		"%s · pakai 0,1 bara/jam\n≤0,25 pangan/jam" % well.village
	# Menyalakan butuh ladang utuh juga, ditolak sebelum
	# cooldown. Mematikan yang sedang jalan tetap boleh.
	if not on and not state.world.irrigation_ready(well.village):
		return _fail(r, "Pompa desa %s tidak bisa dinyalakan, ladang desa %s sudah roboh. Irigasi %s putus permanen, tidak ada biaya." % [
			well.village, well.village, well.village])
	if _cooldown_fail(r, "pompa", well.village,
			"Pompa desa %s baru saja diubah." % well.village):
		return r
	return r


func _resolve_destroy(r: Dictionary, me, building_id: int,
		explicit: bool) -> Dictionary:
	r["label"] = "Hancurkan"
	r["danger"] = true
	if building_id > 0:
		if not _resolve_building(r, me, building_id, DESTROY_KINDS,
				DESTROY_EDGE, explicit,
				"struktur yang bisa roboh",
				"Tidak ada struktur cukup dekat untuk dihancurkan."):
			return r
	else:
		var target = e.sandbox.destroy_target(me, null)
		if target == null:
			return _fail(r, "Tidak ada struktur cukup dekat untuk dihancurkan.")
		_set_building(r, target)
	var target = r["building"]
	if target.kind == "jembatan":
		for person in state.persons:
			if person.alive and target.edge_distance(person.pos) < 0.4:
				return _fail(r, "Tunggu sampai semua turun dari jembatan.")
	var own = target.owner_person_id == me.person_id
	r["label"] = "Hancurkan " + building_name(target)
	# Sumur dan ladang sama-sama memutus irigasi permanen,
	# diperingatkan di depan sebelum kayu dan lelah disebut.
	# Pompa yang sudah padam tetap disebut tidak bisa hidup lagi.
	var irrigation_warning = ""
	if target.kind in ["sumur", "ladang"]:
		irrigation_warning = " Pompa ikut mati. Irigasi %s putus permanen." \
			% target.village \
			if bool(state.pump_by_village.get(target.village, false)) \
			else " Pompa tidak bisa dinyalakan lagi. Irigasi %s putus permanen." \
			% target.village
	if target.kind in ["sumur", "ladang"]:
		r["desc_short"] = "Irigasi %s putus permanen\n+1 kayu · lelah +6" % target.village
	r["desc"] = "%s desa %s%s.%s Dapat 1 kayu, lelah +6%s" % [
		building_name(target), target.village,
		" milikmu" if own else " bukan milikmu",
		irrigation_warning,
		". Saksi mengingat." if own else ", saksi mengingat."]
	match target.kind:
		"kuil": r.desc += " Kuil hilang permanen, percaya −25."
		"bengkel": r.desc += " Bengkel tutup permanen."
		"pasar": r.desc += " Lapak hilang permanen."
		"rumah", "rumah-pemain": r.desc += " Penghuni kehilangan rumah."
		"pohon", "peti": r.desc += " Hilang permanen."
	return r


func _resolve_creature(r: Dictionary, me, action: String) -> Dictionary:
	r["at"] = e.creature_pos()
	r["label"] = {"beri-makhluk": "Beri Makan Makhluk",
		"sembah": "Sembah Makhluk", "buru": "Buru Makhluk Kuno"}[action]
	r["danger"] = action == "buru"
	if action == "beri-makhluk":
		_cost(r, "2 pangan · 15 mnt", {"pangan": 2})
		r["desc"] = "2 pangan dari tasmu (punya %d), suasana hatinya membaik" % me.food
	elif action == "sembah":
		r["desc"] = "Berlutut di hadapannya, lelah +6, daya ritual naik"
	else:
		r["desc"] = "Badanmu -22 (bisa fatal), lelah +15. Makhluk −35, bisa mati permanen. Saksi mengingat."
		if state.creature_health <= 35:
			r.desc += " Percaya A −18."
	if not state.creature_alive:
		return _fail(r, "Makhluk kuno sudah mati, bangkainya jadi cerita desa.")
	if me.pos.distance_to(e.creature_pos()) > CREATURE_DIST:
		return _fail(r, "Makhluk terlalu jauh, dekati jalur lewatnya.")
	if action == "beri-makhluk":
		if me.food < 2:
			return _fail(r, "Butuh 2 makanan untuk memberi makhluk kuno. Jeda tidak terpakai.")
		if _cooldown_fail(r, action, "makhluk",
				"Baru saja diberi makan, makhluk kuno kenyang."):
			return r
	if action == "sembah" and _cooldown_fail(r, action, "makhluk",
			"Baru saja disembah, makhluk kuno tidak peduli pengulangan."):
		return r
	return r


func _resolve_festival(r: Dictionary, me, action: String,
		target_key: String) -> Dictionary:
	var village = target_key
	if village == "":
		var best_d = 10.0
		for v in ["A", "B"]:
			var center = Geo.VILLAGE_A if v == "A" else Geo.VILLAGE_B
			var d = me.pos.distance_to(center)
			if d <= best_d \
					and e.festival.record_for(v).status == "berlangsung":
				best_d = d
				village = v
	r["label"] = {"urunan-pesta": "Urunan Pesta",
		"ambil-jatah": "Ambil Jatah Dulu"}[action]
	r["danger"] = action == "ambil-jatah"
	if action == "urunan-pesta":
		_cost(r, "1 pangan · 5 mnt", {"pangan": 1})
	if village not in ["A", "B"]:
		return _fail(r, "Tidak ada pesta panen berlangsung di alun-alun ini.")
	r["village"] = village
	r["at"] = Geo.VILLAGE_A if village == "A" else Geo.VILLAGE_B
	var record = e.festival.record_for(village)
	if record.status != "berlangsung" \
			or me.pos.distance_to(r["at"]) > 10.0:
		return _fail(r, "Tidak ada pesta panen berlangsung di alun-alun ini.")
	var stock = float(state.field_by_village[village])
	var thr = float(SimFestival.FESTIVAL_THRESHOLD[village])
	var gap = e.festival.stock_gap_text(village)
	if action == "urunan-pesta":
		r["label"] = "Urunan Pesta Desa " + village
		r["desc"] = "Stok %s dari ambang %s, %s. Tasmu %d pangan" % [
			SimFestival.fmt_stock(stock), SimFestival.fmt_stock(thr),
			gap, me.food]
	elif action == "ambil-jatah":
		r["desc"] = "Stok %s dari ambang %s, %s. Stok turun 1. Pesta bisa batal. Saksi mengurangi hormat dan sayang." % [
			SimFestival.fmt_stock(stock), SimFestival.fmt_stock(thr), gap]
	if record.choice != "":
		return _fail(r, "Kamu sudah memilih untuk pesta desa %s, satu pilihan per acara." % village)
	if action == "urunan-pesta" and me.food < 1:
		return _fail(r, "Tasmu kosong, tidak ada pangan untuk urunan pesta.")
	if action == "urunan-pesta" and stock >= 120.0:
		return _fail(r, "Lumbung desa %s penuh, urunanmu tidak muat." % village)
	if action == "ambil-jatah" and stock < 1.0:
		return _fail(r, "Lumbung desa %s kosong, tidak ada jatah untuk diambil." % village)
	return r


func _resolve_build(r: Dictionary, me, action: String,
		facing: Vector2, approved_spot: Vector2) -> Dictionary:
	var kind = action.trim_prefix("bangun-")
	var cost = SimSandbox.build_cost(kind)
	if kind == "pagar":
		cost *= e.sandbox.sections()
		r["cost_minutes"] *= e.sandbox.sections()
	var spot = approved_spot if approved_spot != Vector2.INF else e.sandbox.effective_spot(kind, me, facing)
	if SimSandbox.rotatable(kind):
		r["can_position"] = true
		r["turns"] = e.sandbox.turns
	r["spot"] = spot
	r["at"] = spot
	r["label"] = "Tanam Pohon" if kind == "pohon" else "Bangun " + kind_name(kind)
	_cost(r, "%d kayu · %d mnt" % [cost, r["cost_minutes"]],
		{"kayu": cost})
	r["desc"] = "Seret bayangan untuk pindah. Tas %d kayu, lelah +8. Saksi mengingat." % me.wood
	if me.wood < cost:
		return _fail(r, "Butuh %d kayu untuk bangun %s, tasmu %d kayu." % [
			cost, kind, me.wood])
	if e.sandbox.too_tired(me, kind):
		return _fail(r, "Terlalu lelah untuk membangun, tidur dulu.")
	if kind == "pagar":
		r["can_position"] = true
	if me.pos.distance_to(spot) > 7.0:
		return _fail(r, "Titik terlalu jauh, mendekatlah.")
	var blocker = e.sandbox.build_blocker(kind, spot)
	if blocker != "":
		return _fail(r, "Tidak bisa bangun di titik depanmu: %s." % blocker)
	return r
