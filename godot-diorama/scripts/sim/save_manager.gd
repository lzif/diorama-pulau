extends RefCounted
## Autosave satu slot: schema_version, migrasi, tulis atomik, satu backup.

const SimState = preload("res://scripts/sim/sim_state.gd")

const SAVE_PATH = "user://diorama-pulau-save.json"
const BACKUP_PATH = "user://diorama-pulau-save.bak.json"
const TMP_PATH = "user://diorama-pulau-save.tmp.json"
## Catch-up maksimal satu hari game penuh, sesuai plan terkunci.
const CATCHUP_CAP_MINUTES = 1440


static func migrate(d: Dictionary) -> Dictionary:
	var version = int(d.get("schema_version", 1))
	if version < 3:
		# v3: penanda klaim identitas yang sudah diterima sekali.
		d["claimed_old_person_ids"] = d.get("claimed_old_person_ids", [])
		d["claimed_identity_by"] = d.get("claimed_identity_by", {})
	if version < 2:
		# v1 prototipe: hanya seed, hari, menit, posisi pemain.
		# Field lama dipertahankan, yang kurang diberi default, dan
		# penanda migrasi membuat restore tahu person harus dibuat
		# dari footprint view lalu keadaan lama ditimpakan.
		d["schema_version"] = 3
		d["migrated_from_v1"] = true
		d["temple_trust"] = float(d.get("temple_trust", 55.0))
		d["coal"] = float(d.get("coal", 18.0))
		d["reputation"] = d.get("reputation", {})
		d["relations"] = d.get("relations", {})
		d["persons"] = d.get("persons", [])
		d["buildings"] = d.get("buildings", [])
	d["schema_version"] = 3
	return d


static func _backup_path(path: String) -> String:
	return BACKUP_PATH if path == SAVE_PATH \
		else path.get_basename() + ".bak.json"


static func _tmp_path(path: String) -> String:
	return TMP_PATH if path == SAVE_PATH \
		else path.get_basename() + ".tmp.json"


static func save(state, path: String = SAVE_PATH) -> int:
	var backup = _backup_path(path)
	var tmp = _tmp_path(path)
	# File lama hanya jadi backup kalau lolos parse dan migrasi.
	# File utama yang rusak tidak boleh menimpa backup yang bagus.
	if FileAccess.file_exists(path) and not _read(path).is_empty():
		var old = FileAccess.get_file_as_string(path)
		var bf = FileAccess.open(backup, FileAccess.WRITE)
		if bf != null:
			bf.store_string(old)
			bf.close()
	var payload = JSON.stringify(state.to_dict(
		int(Time.get_unix_time_from_system())))
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(payload)
	f.close()
	var err = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(path))
	return err


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	# Terima dictionary valid apa pun lalu migrasikan. Save v1 tidak
	# punya kunci persons, menolaknya di sini membuat migrasi tidak
	# pernah jalan.
	if parsed is Dictionary:
		return migrate(parsed)
	return {}


## Muat save, jatuh ke backup kalau file utama rusak. Mengembalikan
## Dictionary kosong kalau belum ada save yang bisa dibaca.
static func load_dict(path: String = SAVE_PATH) -> Dictionary:
	var d = _read(path)
	if not d.is_empty():
		return d
	return _read(_backup_path(path))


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
