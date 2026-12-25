extends RefCounted
## Preview jujur semua tombol dari resolver yang sama dengan
## eksekusi do_action. Baris membawa sasaran eksplisit hasil
## resolver, jadi sheet mengunci pasien, kuil, sumur, tempat
## kerja, dan struktur sejak baris tampil.

const SimResolve = preload("res://scripts/sim/sim_resolve.gd")

const ACTIONS = ["janji-pangan", "bicara", "beri-makanan", "ambil-makanan",
	"beri-kayu", "ambil-kayu", "bantu", "makan", "makan-lumbung", "tidur", "pukul",
	"mengaku", "bohong", "rayu", "ancam", "ajak-ikut",
	"minta-bekal", "sembuh", "minta-rawat",
	"ritual", "kuasa", "uap", "beri-makhluk", "sembah",
	"buru", "pompa", "hancurkan", "tanah-naik", "tanah-turun",
	"bangun-jalan", "bangun-jembatan", "bangun-lentera",
	"bangun-pagar", "bangun-pohon", "bangun-rumah",
	"bangun-alat", "bangun-gudang", "bangun-menara", "bangun-tembok",
	"bangun-mesin", "bangun-tambang", "urunan-pesta", "ambil-jatah",
	"beli-pangan", "jual-pangan"]


static func kind_name(kind: String) -> String:
	return SimResolve.kind_name(kind)


## Semua preview untuk konteks terkunci saat ini.
static func all(e, person_id: int, building_id: int,
		facing: Vector2) -> Dictionary:
	var out: Dictionary = {}
	for action in ACTIONS:
		out[action] = one(e, action, person_id, building_id, facing)
	if e.sandbox.area != null:
		out["bangun-area"] = one(e, "bangun-area", person_id, building_id, facing)
	return out


static func one(e, action: String, person_id: int, building_id: int, facing: Vector2) -> Dictionary:
	var r = e.resolver.resolve(action, person_id, building_id,
		facing, false)
	var preview := {"label": r["label"], "desc": r["desc"],
		"desc_short": String(r.get("desc_short", "")),
		"cost": r["cost_text"], "danger": r["danger"],
		"ok": r["ok"], "reason": r["reason"],
		"person_id": r["person_id"],
		"building_id": r["building_id"],
		"village": r["village"], "at": r["at"],
		"cost_minutes": r["cost_minutes"],
		"cost_resources": r["cost_resources"],
		"wage_text": String(r.get("wage_text", "")),
		"wage_short": String(r.get("wage_short", "")),
		"wage_kind": String(r.get("wage_kind", ""))}
	if action == "bangun-area":
		preview.plan = r.plan
	if r.has("turns"):
		preview["turns"] = r.turns
		preview["copying"] = e.sandbox.copying
		preview["can_position"] = true
	if action == "bangun-pagar":
		preview["can_position"] = r.get("can_position", false)
		preview.merge(e.sandbox.fence_plan())
		preview["max_run"] = e.sandbox.MAX_RUN
	if r.has("market_wood"):
		preview["market_wood"] = r.market_wood
		preview["market_help"] = r.market_help
	return preview
