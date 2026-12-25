extends RefCounted
## Autosave satu slot: schema_version, migrasi, tulis atomik, satu backup.
## Fase 7: status load eksplisit. Save versi masa depan tidak pernah
## ditimpa autosave. Save rusak jatuh ke backup, dan kalau dua-duanya
## rusak file dikarantina, bukan dihapus atau ditimpa diam-diam.

const SimState = preload("res://scripts/sim/sim_state.gd")

const SAVE_PATH = "user://diorama-pulau-save.json"
const BACKUP_PATH = "user://diorama-pulau-save.bak.json"
const TMP_PATH = "user://diorama-pulau-save.tmp.json"
## Catch-up maksimal satu hari game penuh, sesuai plan terkunci.
const CATCHUP_CAP_MINUTES = 1440
const CURRENT_SCHEMA = 10


static func migrate(d: Dictionary) -> Dictionary:
	var version = int(d.get("schema_version", 1))
	if version > CURRENT_SCHEMA:
		# Versi masa depan dikembalikan apa adanya. Pemanggil wajib
		# berhenti aman, bukan menurunkannya jadi skema lama.
		return d
	if version < 10:
		# Janji tidak dikarang dari perbuatan atau ingatan save lama.
		d["food_promise"] = {}
	if version < 9:
		# v9: preferred_heir_id per person, default -1. Hasil
		# suksesi disimpan lewat follows_id, tanpa antrean waris.
		pass
	if version < 8:
		# v8: follows_id dan last_aid_day per person, default -1.
		# Tidak diisi dari gelar kultus lama.
		pass
	if version < 7:
		# v7: progres belajar Sembuh dan kontribusi mukjizat per
		# person, default nol. Pemilik kontribusi masa lalu tidak
		# ditebak, gelar lama tetap utuh.
		d["heal_service_day"] = d.get("heal_service_day",
			{"A": -1, "B": -1})
	if version < 6:
		# v6: record festival per desa, default kosong. Save yang
		# sudah melewati pembukaan gugur menunggu gugur berikutnya.
		d["festival"] = d.get("festival", {})
	if version < 5:
		# v5: sumber rumor lama diberi ID menurut urutan tersimpan.
		# Pasangan ingatan lama tidak ditebak, ingatan tanpa ID hanya
		# bisa diluruskan lokal.
		var rumors: Array = d.get("rumors", [])
		var next_id = int(d.get("next_rumor_id", 1))
		for rumor in rumors:
			if rumor is Dictionary and not rumor.has("rumor_id"):
				rumor["rumor_id"] = next_id
				next_id += 1
			elif rumor is Dictionary:
				next_id = maxi(next_id, int(rumor["rumor_id"]) + 1)
		d["rumors"] = rumors
		d["next_rumor_id"] = next_id
	if version < 4:
		# v4: aktivitas, target, dan sisa rute warga. Save lama tidak
		# punya field itu, person.from_dict memberi default posisi
		# tersimpan dengan jalur kosong. Tidak mengarang sejarah.
		pass
	if version < 3:
		# v3: penanda klaim identitas yang sudah diterima sekali.
		d["claimed_old_person_ids"] = d.get("claimed_old_person_ids", [])
		d["claimed_identity_by"] = d.get("claimed_identity_by", {})
	if version < 2:
		# v1 prototipe: hanya seed, hari, menit, posisi pemain.
		# Field lama dipertahankan, yang kurang diberi default, dan
		# penanda migrasi membuat restore tahu person harus dibuat
		# dari footprint view lalu keadaan lama ditimpakan.
		d["migrated_from_v1"] = true
		d["temple_trust"] = float(d.get("temple_trust", 55.0))
		d["coal"] = float(d.get("coal", 18.0))
		d["reputation"] = d.get("reputation", {})
		d["relations"] = d.get("relations", {})
		d["persons"] = d.get("persons", [])
		d["buildings"] = d.get("buildings", [])
	d["schema_version"] = CURRENT_SCHEMA
	return d


static func _backup_path(path: String) -> String:
	return BACKUP_PATH if path == SAVE_PATH \
		else path.get_basename() + ".bak.json"


static func _tmp_path(path: String) -> String:
	return TMP_PATH if path == SAVE_PATH \
		else path.get_basename() + ".tmp.json"


static func _write_atomic(path: String, payload: String) -> int:
	var tmp = _tmp_path(path)
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(payload)
	f.close()
	return DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(path))


static func save(state, path: String = SAVE_PATH) -> int:
	# Save yang diblokir, misalnya versi masa depan, tidak boleh
	# ditimpa autosave dari dunia sementara yang sedang dimainkan.
	if bool(state.get("save_blocked")):
		return ERR_UNAVAILABLE
	if FileAccess.file_exists(path):
		var existing = _parse_file(path)
		if existing.get("status", "") == "versi-masa-depan":
			return ERR_UNAVAILABLE
	var backup = _backup_path(path)
	# File lama hanya jadi backup kalau lolos parse dan validasi.
	# File utama yang rusak tidak boleh menimpa backup yang bagus.
	# Backup ditulis atomik tmp lalu rename, sama seperti utama.
	if FileAccess.file_exists(path) and not _read(path).is_empty():
		var old = FileAccess.get_file_as_string(path)
		_write_atomic(backup, old)
	var payload = JSON.stringify(state.to_dict(
		int(Time.get_unix_time_from_system())))
	return _write_atomic(path, payload)


## Parse satu file tanpa migrasi. Status: ok, tidak-ada, rusak,
## versi-masa-depan. Rusak mencakup JSON tidak terbaca dan isi yang
## lolos parse tapi tidak masuk akal secara semantik.
static func _parse_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": "tidak-ada", "dict": {}}
	var json = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"status": "rusak", "dict": {}}
	var parsed = json.data
	if not (parsed is Dictionary) or parsed.is_empty():
		return {"status": "rusak", "dict": {}}
	if parsed.has("schema_version") \
			and not _is_num(parsed["schema_version"]):
		return {"status": "rusak", "dict": {}}
	if int(parsed.get("schema_version", 1)) > CURRENT_SCHEMA:
		return {"status": "versi-masa-depan", "dict": parsed}
	if not _semantically_valid(parsed):
		return {"status": "rusak", "dict": {}}
	return {"status": "ok", "dict": migrate(parsed)}


## Validasi tipe dalam: semua field bersarang yang dibaca
## from_dict person building festival dan sim_state dicek
## tipenya di sini. Save rusak semantik, misalnya
## field_by_village berupa string, ditolak sebelum restore
## sempat crash, lalu load jatuh ke backup. Field yang hilang
## tetap diberi default saat restore, bukan alasan membuang.
static func _is_num(v) -> bool:
	return v is int or v is float


## Hanya dua desa yang ada. Village lain, misalnya X, membuat
## update kebutuhan membaca field_by_village kunci yang tidak
## ada berulang kali. Field village yang hilang tetap diberi
## default A saat restore, yang ada wajib A atau B.
static func _village_ok(v) -> bool:
	return v == "A" or v == "B"


static func _fields_ok(d: Dictionary, nums: Array, strs: Array,
		bools: Array) -> bool:
	for k in nums:
		if d.has(k) and not _is_num(d[k]):
			return false
	for k in strs:
		if d.has(k) and not (d[k] is String):
			return false
	for k in bools:
		if d.has(k) and not (d[k] is bool):
			return false
	return true


static func _num_dict_ok(d: Dictionary, key: String) -> bool:
	if not d.has(key):
		return true
	if not (d[key] is Dictionary):
		return false
	for v in d[key].values():
		if not _is_num(v):
			return false
	return true


static func _bool_dict_ok(d: Dictionary, key: String) -> bool:
	if not d.has(key):
		return true
	if not (d[key] is Dictionary):
		return false
	for v in d[key].values():
		if not (v is bool):
			return false
	return true


static func _memory_ok(m) -> bool:
	if not (m is Dictionary):
		return false
	return _fields_ok(m, ["actor", "strength", "day", "rumor_id", "repaid_day", "settled_event"],
		["kind", "text", "origin_kind", "event_kind", "loss"], [])


static func _person_ok(entry) -> bool:
	if not (entry is Dictionary) or not entry.has("id"):
		return false
	if not _fields_ok(entry,
			["id", "family", "home", "x", "z", "hunger", "fatigue",
			"health", "ambition", "loyalty", "fear", "food", "wood",
			"death_day", "target_x", "target_z", "heal_progress",
			"heal_last_learn_day", "busy_until_tick",
			"miracle_contrib", "follows_id", "last_aid_day",
			"preferred_heir_id", "talk_day", "talk_actor"],
			["name", "village", "job", "faction", "activity"],
			["alive", "coarse"]):
		return false
	if entry.has("village") and not _village_ok(entry["village"]):
		return false
	if entry.has("memories"):
		if not (entry["memories"] is Array):
			return false
		for m in entry["memories"]:
			if not _memory_ok(m):
				return false
	if entry.has("path"):
		if not (entry["path"] is Array):
			return false
		for point in entry["path"]:
			if not (point is Array) or point.size() < 2 \
					or not _is_num(point[0]) or not _is_num(point[1]):
				return false
	return true


static func _promise_ok(d: Dictionary, persons: Array) -> bool:
	if not d.has("food_promise"):
		return true
	var rec = d["food_promise"]
	if not (rec is Dictionary):
		return false
	if rec.is_empty():
		return true
	for key in ["actor_id", "recipient_id", "started_tick", "due_tick"]:
		if not rec.has(key) or not _is_num(rec[key]) \
				or not is_finite(float(rec[key])) \
				or float(rec[key]) != floor(float(rec[key])):
			return false
	if not rec.has("village") or not _village_ok(rec["village"]):
		return false
	if int(rec.actor_id) <= 0 or int(rec.recipient_id) <= 0 \
			or int(rec.actor_id) == int(rec.recipient_id) \
			or int(rec.actor_id) != int(d.get("player_person_id", 1)) \
			or int(rec.started_tick) < 0 \
			or int(rec.started_tick) > int(d.get("tick_count", 0)) \
			or int(rec.due_tick) <= int(d.get("tick_count", 0)) \
			or int(rec.due_tick) - int(rec.started_tick) != 360:
		return false
	var actor_found := false
	var recipient_found := false
	for person in persons:
		if int(person.id) == int(rec.actor_id):
			actor_found = bool(person.get("alive", true))
		if int(person.id) == int(rec.recipient_id):
			recipient_found = bool(person.get("alive", true)) \
				and String(person.get("village", "A")) == rec.village
	return actor_found and recipient_found


static func _semantically_valid(d: Dictionary) -> bool:
	if not _fields_ok(d,
			["schema_version", "seed", "day", "minute",
			"player_person_id", "temple_trust", "coal",
			"next_rumor_id", "next_building_id", "next_person_id",
			"deaths", "dependence", "last_ritual_day",
			"creature_health", "creature_mood",
			"tension_started_day", "tension_help",
			"tension_exploit", "creature_last_day", "tick_count",
			"saved_unix", "field_food", "player_x", "player_z",
			"onboarding_stage", "greeter_person_id"],
			["tension_village", "tension_resolution"],
			["workshop_running", "tension_food", "creature_alive",
			"migrated_from_v1"]):
		return false
	if d.has("day") and int(d["day"]) < 1:
		return false
	if d.has("minute") and (float(d["minute"]) < 0.0
			or float(d["minute"]) > 1440.0):
		return false
	if d.has("tension_village") \
			and not _village_ok(d["tension_village"]):
		return false
	if d.has("rng_state") and not (d["rng_state"] is String
			or _is_num(d["rng_state"])):
		return false
	for key in ["coal_by_village", "field_by_village",
			"wood_by_village", "trust_by_village",
			"belief_by_village", "heal_service_day",
			"action_cooldowns", "claimed_identity_by",
			"height_deltas"]:
		if not _num_dict_ok(d, key):
			return false
	for key in ["workshop_by_village", "pump_by_village",
			"onboarding_done"]:
		if not _bool_dict_ok(d, key):
			return false
	if d.has("lunch_by_village"):
		if not (d["lunch_by_village"] is Dictionary):
			return false
		for village_key in d["lunch_by_village"].keys():
			if not _village_ok(village_key):
				return false
			var lunch = d["lunch_by_village"][village_key]
			if not (lunch is Dictionary) or not _fields_ok(lunch,
					["day", "keeper_id", "recipient_id", "skipped_id"],
					[], ["favor"]):
				return false
			for id_key in ["day", "keeper_id", "recipient_id",
					"skipped_id"]:
				if lunch.has(id_key) and float(lunch[id_key]) \
						!= floor(float(lunch[id_key])):
					return false
	# Named limit: nilai relations tidak dibaca kode mana pun,
	# jadi hanya tipe dictionary yang dicek di sini.
	if d.has("relations") and not (d["relations"] is Dictionary):
		return false
	if d.has("reputation_changes"):
		if not (d.reputation_changes is Dictionary):
			return false
		for change in d.reputation_changes.values():
			if not (change is Dictionary) or not _is_num(change.get("day")) \
					or not (change.get("cause") is String) or not (change.get("delta") is Array) \
					or change.delta.size() != 4:
				return false
			for n in change.delta:
				if not _is_num(n):
					return false
	if d.has("reputation"):
		if not (d["reputation"] is Dictionary):
			return false
		for v in d["reputation"].values():
			# Empat sumbu takut hormat sayang utang dibaca
			# indeks 0 sampai 3. Array lebih pendek lolos
			# cek angka lama lalu script error saat bicara.
			if not (v is Array) or v.size() < 4:
				return false
			for n in v:
				if not _is_num(n):
					return false
	if d.has("festival"):
		if not (d["festival"] is Dictionary):
			return false
		for village_key in d["festival"].keys():
			if not _village_ok(village_key):
				return false
			var rec = d["festival"][village_key]
			if not (rec is Dictionary) or not _fields_ok(rec,
					["event_day"],
					["village", "status", "choice"], []):
				return false
			if rec.has("village") \
					and not _village_ok(rec["village"]):
				return false
	if d.has("rumors"):
		if not (d["rumors"] is Array):
			return false
		for rumor in d["rumors"]:
			if not (rumor is Dictionary) or not _fields_ok(rumor,
					["rumor_id", "subject", "strength", "day"],
					["kind", "text", "village"], []):
				return false
			for key in ["heard_by", "clarified_by"]:
				if rumor.has(key):
					if not (rumor[key] is Array):
						return false
					for n in rumor[key]:
						if not _is_num(n):
							return false
	for key in ["titles", "chronicle"]:
		if d.has(key):
			if not (d[key] is Array):
				return false
			for entry in d[key]:
				if not (entry is Dictionary) or not _fields_ok(entry,
						["day", "minute", "person_id"],
						["kind", "text", "faction", "title"], []):
					return false
	if d.has("claimed_old_person_ids"):
		if not (d["claimed_old_person_ids"] is Array):
			return false
		for n in d["claimed_old_person_ids"]:
			if not _is_num(n):
				return false
	if d.has("persons") and not (d["persons"] is Array):
		return false
	if d.has("buildings") and not (d["buildings"] is Array):
		return false
	var persons: Array = d.get("persons", [])
	var ids: Dictionary = {}
	for entry in persons:
		if not _person_ok(entry):
			return false
		var pid = int(entry["id"])
		if ids.has(pid):
			return false
		ids[pid] = true
	for entry in d.get("buildings", []):
		if not (entry is Dictionary) or not entry.has("id") \
				or not _fields_ok(entry,
					["id", "x", "z", "radius", "owner", "condition"],
					["kind", "village"], []):
			return false
		if entry.has("village") \
				and not _village_ok(entry["village"]):
			return false
	# Pemain harus menunjuk person yang ada. Save v1 dan v2 tanpa
	# person dibuatkan person saat restore, jadi dikecualikan.
	if not persons.is_empty() and d.has("player_person_id") \
			and not ids.has(int(d["player_person_id"])):
		return false
	return _promise_ok(d, persons)


static func _read(path: String) -> Dictionary:
	var result = _parse_file(path)
	return result["dict"] if result["status"] == "ok" else {}


## Muat save dengan status eksplisit untuk main:
## ok, dari-backup, belum-ada, versi-masa-depan, rusak.
## versi-masa-depan: dict kosong dan blocked true, file tidak disentuh.
## rusak: dua-duanya rusak, file dikarantina dengan akhiran waktu,
## dict kosong, blocked false supaya dunia baru bisa disimpan.
static func load_with_status(path: String = SAVE_PATH) -> Dictionary:
	var main_result = _parse_file(path)
	if main_result["status"] == "ok":
		return {"status": "ok", "dict": main_result["dict"],
			"blocked": false}
	if main_result["status"] == "versi-masa-depan":
		return {"status": "versi-masa-depan", "dict": {},
			"blocked": true}
	var backup_result = _parse_file(_backup_path(path))
	if backup_result["status"] == "ok":
		return {"status": "dari-backup", "dict": backup_result["dict"],
			"blocked": false}
	if backup_result["status"] == "versi-masa-depan":
		return {"status": "versi-masa-depan", "dict": {},
			"blocked": true}
	if main_result["status"] == "tidak-ada" \
			and backup_result["status"] == "tidak-ada":
		return {"status": "belum-ada", "dict": {}, "blocked": false}
	_quarantine(path)
	_quarantine(_backup_path(path))
	return {"status": "rusak", "dict": {}, "blocked": false}


static func _quarantine(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var stamp = str(int(Time.get_unix_time_from_system()))
	var target = path.get_basename() + ".rusak-" + stamp + ".json"
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path),
		ProjectSettings.globalize_path(target))


## Muat save, jatuh ke backup kalau file utama rusak. Mengembalikan
## Dictionary kosong kalau belum ada save yang bisa dibaca.
static func load_dict(path: String = SAVE_PATH) -> Dictionary:
	return load_with_status(path)["dict"]


## Menit catch-up saat aplikasi dibuka lagi, maksimal satu hari game.
static func catchup_minutes(saved_unix: int, now_unix: int) -> int:
	if saved_unix <= 0 or now_unix <= saved_unix:
		return 0
	var elapsed = now_unix - saved_unix
	return mini(int(elapsed / 60.0), CATCHUP_CAP_MINUTES)


## Terapkan catch-up lalu simpan segera, supaya membuka aplikasi lagi
## tidak menerapkan catch-up yang sama berulang. Badan pemain tidak
## dihukum selama catch-up, desa saja yang jalan.
static func apply_catchup(state, engine, saved_unix: int,
		now_unix: int, path: String = SAVE_PATH) -> int:
	if bool(state.get("save_blocked")):
		return 0
	var minutes = catchup_minutes(saved_unix, now_unix)
	if minutes <= 0:
		return 0
	state.catchup_mode = true
	for i in minutes:
		engine.tick()
	state.catchup_mode = false
	state.emit("catchup",
		"Desa jalan %d menit selama kamu pergi." % minutes)
	save(state, path)
	return minutes
