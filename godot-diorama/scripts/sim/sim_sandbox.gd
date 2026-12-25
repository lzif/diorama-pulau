extends RefCounted
## Sandbox bangun, hancurkan, pompa, ubah terrain.
## Modul aturan yang dipanggil SimEngine. State dibagi, bukan disalin.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")

const FENCE_SIZE := Vector2(1.9, 0.35)
const FENCE_TURNED := Vector2(FENCE_SIZE.y, FENCE_SIZE.x)
const DESTROY_KINDS = ["pagar", "peti", "pohon-tanam", "pohon",
	"rumah", "rumah-pemain", "kuil", "bengkel", "pasar", "sumur",
	"ladang", "gudang", "menara", "tembok", "alat", "mesin", "tambang"]

var e: RefCounted
var state: RefCounted
## Titik ghost yang digeser pemain ketuk/seret di dunia mode Bangun.
var spot_override := Vector2.ZERO
var has_spot_override := false
var fence_vertical := false


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


## Biaya pembangunan dari tas pemain.
static func build_cost(kind: String) -> int:
	return 1 if kind == "pohon" else 12 if kind == "rumah" \
		else 14 if kind in ["mesin", "tambang"] \
		else 10 if kind in ["gudang", "menara"] \
		else 6 if kind == "alat" else 2


static func build_radius(kind: String) -> float:
	return 2.2 if kind in ["rumah", "gudang", "menara"] else 0.9


## Titik bangun di depan badan sesuai arah hadap. Preview ghost
## dan eksekusi memakai fungsi ini, jadi orbit tidak menggesernya.
static func build_spot(me, facing: Vector2) -> Vector2:
	var dir = facing.normalized() if facing.length() > 0.01 \
		else Vector2(0.0, 1.0)
	return me.pos + dir * 2.4


## Titik bangun efektif: override ghost pemain bila dekat badan,
## selain itu depan badan. Pagar/tembok menempel slot sambungan
## segmen lama terdekat supaya bisa menyambung bersebelahan.
func effective_spot(kind: String, me, facing: Vector2) -> Vector2:
	if has_spot_override:
		return snap_spot(kind, spot_override)
	if kind.begins_with("tanah-"):
		return me.pos + (facing.normalized() if facing.length() > 0.01 else Vector2.DOWN) * 3.0
	return snap_spot(kind, build_spot(me, facing))


func snap_spot(kind: String, spot: Vector2) -> Vector2:
	if kind not in ["pagar", "tembok"]:
		return spot
	var step := FENCE_SIZE.x + 0.01 if kind == "pagar" else 2.61
	var best := spot
	var best_d := 1.3
	for b in state.world.buildings:
		if b.kind != kind or b.condition <= 0.0:
			continue
		# Tidak ada slot di luar jangkauan satu segmen dan radius snap.
		if spot.distance_squared_to(b.pos) > (step + best_d) * (step + best_d):
			continue
		var axis := Vector2.DOWN if b.fence_vertical else Vector2.RIGHT
		var slots: Array[Vector2] = []
		for side in [-1.0, 1.0]:
			if kind == "pagar" and b.fence_vertical != fence_vertical:
				# Ratakan sisi luar siku. Sisakan celah 0,01 seperti sambungan lurus.
				var end: Vector2 = b.pos + axis * side * (FENCE_SIZE.x - FENCE_SIZE.y) * 0.5
				var turn := axis.orthogonal() * ((FENCE_SIZE.x + FENCE_SIZE.y) * 0.5 + 0.01)
				slots.append(end + turn)
				slots.append(end - turn)
			else:
				slots.append(b.pos + axis * side * step)
		for slot in slots:
			var d := spot.distance_to(slot)
			if d < best_d and build_blocker(kind, slot) == "":
				best_d = d
				best = slot
	return best


## Alasan titik bangun tidak sah, kosong bila sah.
func build_blocker(kind: String, spot: Vector2) -> String:
	if state.world.height_at(spot.x, spot.y) < 0.35:
		return "tanah di sini air atau pantai"
	for b in state.world.buildings:
		if b.condition <= 0.0:
			continue
		# Segmen sejenis pakai AABB visualnya: sambung ujung dan
		# sejajar bersebelahan sah, overlap segmen tetap ditolak.
		if kind in ["pagar", "tembok"] and b.kind == kind:
			var d: Vector2 = spot - b.pos
			var limit := Vector2(2.6, 0.6)
			if kind == "pagar":
				var current := FENCE_TURNED if fence_vertical else FENCE_SIZE
				var existing := FENCE_TURNED if b.fence_vertical else FENCE_SIZE
				limit = (current + existing) * 0.5
			if absf(d.x) < limit.x and absf(d.y) < limit.y:
				return "terlalu dekat %s" % b.kind
			continue
		if spot.distance_to(b.pos) < b.radius + build_radius(kind):
			return "terlalu dekat %s" % b.kind
	return ""


func _build_structure(action: String, me, facing: Vector2 = Vector2.DOWN, spot := Vector2.INF) -> String:
	var kind = action.trim_prefix("bangun-")
	var record_kind = "pohon-tanam" if kind == "pohon" else \
		"rumah-pemain" if kind == "rumah" else kind
	var cost = build_cost(kind)
	if me.wood < cost:
		return "Butuh %d kayu untuk bangun %s." % [cost, kind]
	if me.fatigue >= 92.0:
		return "Terlalu lelah untuk membangun, tidur dulu."
	if spot == Vector2.INF:
		spot = effective_spot(kind, me, facing)
	if me.pos.distance_to(spot) > 7.0:
		return "Titik terlalu jauh."
	var blocker = build_blocker(kind, spot)
	if blocker != "":
		return "Terlalu dekat atau tanah tidak sah: %s. Cari tempat lapang." % blocker \
			if blocker.begins_with("terlalu") else \
			"Tanah di depanmu air atau pantai, tidak bisa dibangun."

	me.wood -= cost
	me.fatigue = clampf(me.fatigue + 8.0, 0.0, 100.0)
	var rec = BuildingRecord.new()
	rec.building_id = state.next_building_id
	state.next_building_id += 1
	rec.kind = record_kind
	rec.fence_vertical = kind == "pagar" and fence_vertical
	rec.village = "A" if spot.distance_to(Geo.VILLAGE_A) \
		< spot.distance_to(Geo.VILLAGE_B) else "B"
	rec.pos = spot
	rec.radius = build_radius(kind)
	rec.owner_person_id = me.person_id
	rec.condition = 25.0 if kind == "pohon" else 100.0
	state.world.buildings.append(rec)
	e.nav.build(state.world)
	if kind == "pagar":
		e.nav.recheck_fence_paths(state.persons)
	state.witness(spot, "bangun", me.person_id, 1.8,
		"Pendatang membangun %s." % kind)
	state.emit("build", "Kamu membangun %s." % kind, me.person_id, spot)
	if kind == "rumah":
		state.add_chronicle("rumah", "Pendatang membangun rumah sendiri.")
	if kind == "gudang":
		state.field_by_village[rec.village] = clampf(
			float(state.field_by_village[rec.village]) + 10.0, 0.0, 150.0)
	if kind == "menara":
		state.trust_by_village[rec.village] = clampf(
			float(state.trust_by_village[rec.village]) + 3.0, 0.0, 100.0)
	return "Kamu membangun %s. Warga yang melihat mengingatnya." % kind


## Struktur yang akan dihancurkan: terkunci bila ada, selain itu
## tepi terdekat dengan prioritas milik pemain.
func destroy_target(me, locked = null):
	if locked != null:
		return locked if locked.condition > 0.0 \
			and locked.kind in DESTROY_KINDS \
			and me.pos.distance_to(locked.pos) - locked.radius <= 4.5 \
			else null
	var best = null
	var best_d = 99.0
	for b in state.world.buildings:
		if b.kind not in DESTROY_KINDS:
			continue
		if b.condition <= 0.0:
			continue
		var d = me.pos.distance_to(b.pos) - b.radius
		# Utamakan struktur milik pemain, lalu jarak tepi terdekat.
		var score = d - (2.5 if b.owner_person_id == me.person_id else 0.0)
		if d <= 4.5 and score < best_d:
			best_d = score
			best = b
	return best


func _destroy_structure(me, locked = null) -> String:
	var best = destroy_target(me, locked)
	if best == null:
		return "Tidak ada struktur cukup dekat untuk dihancurkan."
	best.condition = 0.0
	if best.kind in ["sumur", "ladang"]:
		# Sumur atau ladang roboh mematikan pompa desa itu juga,
		# sebelum waktu aksi maju. Desa lain tidak disentuh.
		state.pump_by_village[best.village] = false
	if best.kind in ["rumah", "rumah-pemain"]:
		# Semua alamat ke rumah ini dicabut, termasuk penghuni
		# kedua dan rumah tanpa pemilik aktif. Hanya rute tidur
		# ke puing yang dikosongkan, rute kerja tetap utuh.
		for person in state.persons:
			if person.home_building_id == best.building_id:
				person.home_building_id = -1
				if person.activity == "tidur":
					person.path.clear()
					person.target = person.pos
	me.wood += 1
	me.fatigue = clampf(me.fatigue + 6.0, 0.0, 100.0)
	e.nav.build(state.world)
	var own = best.owner_person_id == me.person_id
	var severity = -0.5 if own else -3.0
	if best.kind in ["kuil", "bengkel", "rumah", "sumur"]:
		severity = -6.0
		state.add_chronicle("hancur",
			"Pendatang menghancurkan %s desa %s." % [best.kind, best.village])
	if best.kind == "kuil":
		state.trust_by_village[best.village] = clampf(
			float(state.trust_by_village[best.village]) - 25.0, 0.0, 100.0)
		state.add_reputation("kuil", me.person_id, 8.0, -8.0, -6.0, 0)
	if best.kind in ["mesin", "tambang"]:
		state.add_reputation("bengkel", me.person_id,
			3.0 if not own else 0.0, -2.0 if not own else 0.0, 0, 0)
		state.add_chronicle("hancur", "%s desa %s dihancurkan %s." % [
			best.kind, best.village,
			"pemiliknya sendiri" if own else "pendatang"])
	if best.kind == "bengkel":
		state.workshop_by_village[best.village] = false
		state.add_reputation("bengkel", me.person_id, 8.0, -6.0, -4.0, 0)
	if best.kind == "rumah" and best.owner_person_id > 0:
		var homeless = state.person_by_id(best.owner_person_id)
		if homeless != null:
			state.remember(homeless, "hancurkan", me.person_id, -6.0,
				"Pendatang menghancurkan rumahku.")
	state.witness(best.pos, "hancurkan", me.person_id, severity,
		"Pendatang menghancurkan %s." % best.kind, 22.0)
	state.emit("destroy", "Kamu menghancurkan %s." % best.kind,
		me.person_id, best.pos)
	return "Kamu menghancurkan %s, dapat 1 kayu.%s" % [best.kind,
		"" if own else " Itu bukan milikmu, warga melihat."]


func _toggle_pump(me, locked_well = null) -> String:
	var well = locked_well if locked_well != null \
		else state.world.nearest(me.pos, ["sumur"], 6.5)
	if well == null or well.condition <= 0.0:
		return "Dekati sumur pompa desa untuk menyalakan atau mematikan pompa."
	var v = well.village
	# Menyalakan butuh sumur dan ladang utuh, ditolak sebelum
	# cooldown dan biaya. Mematikan pompa yang sedang jalan
	# selalu boleh supaya sakelar tidak terkunci di posisi hidup.
	if not bool(state.pump_by_village.get(v, false)) \
			and not state.world.irrigation_ready(v):
		return "Pompa desa %s tidak bisa dinyalakan, ladang desa %s sudah roboh. Irigasi %s putus permanen." % [v, v, v]
	if e._cooldown_blocked("pompa", v, 30):
		return "Pompa desa %s baru saja diubah, tunggu sebentar." % v
	state.pump_by_village[v] = not bool(state.pump_by_village[v])
	state.witness(well.pos, "pompa", me.person_id, 1.0,
		"Pendatang %s pompa desa %s." % [
			"menyalakan" if state.pump_by_village[v] else "mematikan", v])
	if state.pump_by_village[v]:
		return "Pompa desa %s menyala. Bara dan air diperiksa tiap pergantian jam, sesudah bengkel, sampai +0,25 pangan/jam kalau sisa bara cukup." % v
	return "Pompa desa %s mati. Air berhenti, bara hemat 0,1 per jam." % v


## Ubah terrain skala kecil di depan pemain, fondasi heightfield
## sudah bersih dan delta-nya tersimpan di save.
func _mutate_terrain(action: String, me, spot: Vector2) -> String:
	if me.fatigue >= 92.0:
		return "Terlalu lelah menggali tanah, tidur dulu."
	var amount = 0.55 if action == "tanah-naik" else -0.55
	var changed = state.world.mutate_area(spot, 4.0, amount)
	me.fatigue = clampf(me.fatigue + 10.0, 0.0, 100.0)
	e.nav.build(state.world)
	state.witness(spot, "tanah", me.person_id, 1.2,
		"Pendatang mengubah bentuk tanah.")
	state.emit("terrain", "Tanah %s." % (
		"ditinggikan" if amount > 0 else "direndahkan"),
		me.person_id, spot)
	return "Kamu %s tanah, %d sel berubah. Warga melihat." % [
		"meninggikan" if amount > 0 else "merendahkan", changed]
