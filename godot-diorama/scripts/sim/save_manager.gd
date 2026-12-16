extends RefCounted
## Autosave satu slot: schema_version, migrasi, tulis atomik, satu backup.

const SimState = preload("res://scripts/sim/sim_state.gd")

const SAVE_PATH = "user://diorama-pulau-save.json"
const BACKUP_PATH = "user://diorama-pulau-save.bak.json"
const TMP_PATH = "user://diorama-pulau-save.tmp.json"


static func migrate(d: Dictionary) -> Dictionary:
	var version = int(d.get("schema_version", 1))
	if version < 2:
		# v1 prototipe: hanya seed, hari, menit, posisi pemain.
		d["schema_version"] = 2
		d["temple_trust"] = float(d.get("temple_trust", 55.0))
		d["coal"] = float(d.get("coal", 18.0))
		d["reputation"] = d.get("reputation", {})
		d["relations"] = d.get("relations", {})
	return d


static func save(state, path: String = SAVE_PATH) -> int:
	var backup = path.get_basename() + ".bak.json" \
		if path != SAVE_PATH else BACKUP_PATH
	var tmp = path.get_basename() + ".tmp.json" \
		if path != SAVE_PATH else TMP_PATH
	if FileAccess.file_exists(path):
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
	if parsed is Dictionary and parsed.has("persons"):
		return migrate(parsed)
	return {}


## Muat save, jatuh ke backup kalau file utama rusak. Mengembalikan
## Dictionary kosong kalau belum ada save yang bisa dibaca.
static func load_dict(path: String = SAVE_PATH) -> Dictionary:
	var d = _read(path)
	if not d.is_empty():
		return d
	var backup = path.get_basename() + ".bak.json" \
		if path != SAVE_PATH else BACKUP_PATH
	return _read(backup)


## Menit catch-up saat aplikasi dibuka lagi, maksimal satu hari game.
static func catchup_minutes(saved_unix: int, now_unix: int) -> int:
	if saved_unix <= 0 or now_unix <= saved_unix:
		return 0
	# Satu hari nyata dipetakan longgar, dibatasi 720 menit game.
	var elapsed = now_unix - saved_unix
	return mini(int(elapsed / 60.0), 720)
