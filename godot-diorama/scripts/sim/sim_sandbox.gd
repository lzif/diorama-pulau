extends RefCounted
## Sandbox bangun, hancurkan, pompa, ubah terrain.
## Modul aturan yang dipanggil SimEngine. State dibagi, bukan disalin.

const Geo = preload("res://scripts/geo.gd")
const BuildingRecord = preload("res://scripts/sim/building_record.gd")
const Person = preload("res://scripts/sim/person.gd")

const BuildArea = preload("res://scripts/sim/build_area.gd")
const MAX_RUN := 4
const FENCE_SIZE := Vector2(BuildingRecord.LENGTH, BuildingRecord.WIDTH)
const DESTROY_KINDS = ["jalan", "jembatan", "lentera", "pagar", "peti", "pohon-tanam", "pohon",
	"rumah", "rumah-pemain", "kuil", "bengkel", "pasar", "sumur",
	"ladang", "gudang", "menara", "tembok", "alat", "mesin", "tambang"]

var e: RefCounted
var state: RefCounted
## Titik ghost yang digeser pemain ketuk/seret di dunia mode Bangun.
var spot_override := Vector2.ZERO
var has_spot_override := false
var turns := 0
var fence_vertical := false
var two_points := false
var copying := false
var area: BuildArea
# Titik pertama dan belokan yang sudah dikunci. Ruas aktif masih bisa diseret.
var stakes := PackedVector2Array()
var anchor: Vector2:
	get:
		return stakes[-1] if not stakes.is_empty() else Vector2.INF
var fence_span := Vector2.ZERO


func fence_plan() -> Dictionary:
	return {"fence_vertical": fence_vertical, "fence_span": fence_span,
		"two_points": two_points, "copying": copying, "stakes": stakes.duplicate()}


func load_plan(plan: Dictionary) -> void:
	fence_vertical = plan.fence_vertical
	fence_span = plan.fence_span
	two_points = plan.two_points
	copying = plan.get("copying", false)
	stakes = plan.stakes.duplicate()


func reset_fence(points := false) -> void:
	area = null
	fence_vertical = false
	two_points = points
	copying = false
	stakes.clear()
	fence_span = Vector2.ZERO


## Salinan mempertahankan setiap vektor ruas. Ketuk memindahkan tiang
## pertama, putar memakai sumbu yang sama tanpa membulatkan sudut.
func copy_build(plan: Dictionary) -> void:
	reset_fence()
	if plan.action == "bangun-pagar":
		load_plan(plan)
	turns = plan.get("turns", 0)
	copying = true
	if two_points:
		place_point(anchor + fence_span)
	else:
		var offset := Vector2.RIGHT * (2.0 if plan.action == "bangun-jalan" else 3.8)
		if plan.action == "bangun-pagar":
			offset = span().normalized() * 1.91
		place_point(plan.at + offset)


func rotate_copy() -> void:
	var pivot := stakes[0]
	for i in range(1, stakes.size()):
		stakes[i] = pivot + (stakes[i] - pivot).orthogonal()
	fence_span = fence_span.orthogonal()


func place_point(point: Vector2) -> void:
	if area != null:
		if area.operation != "Hapus":
			area.destination = point
		return
	if not two_points:
		spot_override = point
		has_spot_override = true
		return
	if copying:
		var shift := point - stakes[0]
		for i in stakes.size():
			stakes[i] += shift
		return
	var best := 0.45
	var snapped := point
	for b in state.world.buildings:
		if b.kind != "pagar" or b.condition <= 0.0:
			continue
		for side in [-0.5, 0.5]:
			var tip: Vector2 = b.pos + b.span() * side
			var dist := point.distance_to(tip)
			if dist < best:
				best = dist
				snapped = tip
	for tip in stakes:
		var dist := point.distance_to(tip)
		if dist < best:
			best = dist
			snapped = tip
	if stakes.is_empty():
		stakes.append(snapped)
	fence_span = snapped - anchor


func extend_fence() -> void:
	if two_points and not stakes.is_empty() and stakes.size() < MAX_RUN and fence_span != Vector2.ZERO:
		stakes.append(anchor + fence_span)
		fence_span = Vector2.ZERO


func undo_fence() -> void:
	if fence_span != Vector2.ZERO:
		fence_span = Vector2.ZERO
	elif not stakes.is_empty():
		stakes.resize(stakes.size() - 1)


func run_points() -> PackedVector2Array:
	var points := stakes.duplicate()
	if not points.is_empty() and fence_span != Vector2.ZERO:
		points.append(anchor + fence_span)
	return points


func run_count() -> int:
	return maxi(1, stakes.size() - (1 if fence_span == Vector2.ZERO else 0))


func sections() -> int:
	var total := 0
	for i in range(1, stakes.size()):
		total += ceili((stakes[i].distance_to(stakes[i - 1]) - 0.0001) / FENCE_SIZE.x)
	return maxi(1, total + ceili((fence_span.length() - 0.0001) / FENCE_SIZE.x))


func too_tired(me, kind: String) -> bool:
	# Setiap ruas harus bisa dimulai seperti pemasangan terpisah.
	var count := run_count() if kind == "pagar" else 1
	return me.fatigue + (count - 1) * 8.0 >= 92.0


func span() -> Vector2:
	if fence_span != Vector2.ZERO:
		return fence_span
	return (Vector2.DOWN if fence_vertical else Vector2.RIGHT) * FENCE_SIZE.x


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


static func record_name(kind: String) -> String:
	return "pohon-tanam" if kind == "pohon" else "rumah-pemain" if kind == "rumah" else kind


static func rotatable(kind: String) -> bool:
	return BuildingRecord.SIZES.has(record_name(kind))


## Biaya pembangunan dari tas pemain.
static func build_cost(kind: String) -> int:
	match kind:
		"jalan": return 1
		"jembatan": return 8
		"lentera": return 3
	return 1 if kind == "pohon" else 12 if kind == "rumah" \
		else 14 if kind in ["mesin", "tambang"] \
		else 10 if kind in ["gudang", "menara"] \
		else 6 if kind == "alat" else 2


static func build_radius(kind: String) -> float:
	if kind == "jembatan": return 3.0
	if kind == "lentera": return 0.35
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
	if kind == "pagar" and two_points and anchor != Vector2.INF:
		return anchor + fence_span * 0.5
	if has_spot_override:
		return snap_spot(kind, spot_override)
	if kind.begins_with("tanah-"):
		return me.pos + (facing.normalized() if facing.length() > 0.01 else Vector2.DOWN) * 3.0
	return snap_spot(kind, build_spot(me, facing))


func snap_spot(kind: String, spot: Vector2) -> Vector2:
	if kind in BuildingRecord.SURFACES:
		return spot.snapped(Vector2(2, 2))
	if kind not in ["pagar", "tembok"]:
		return spot
	var step := FENCE_SIZE.x + 0.01 if kind == "pagar" else 2.61
	var best := spot
	var best_d := 1.3
	for b in state.world.buildings:
		if b.kind != kind or b.condition <= 0.0 or b.fence_span != Vector2.ZERO:
			continue
		# Tidak ada slot di luar jangkauan satu segmen dan radius snap.
		if spot.distance_squared_to(b.pos) > (step + best_d) * (step + best_d):
			continue
		var axis := Vector2.DOWN if b.fence_vertical else Vector2.RIGHT
		if kind == "tembok":
			if turns % 2 != b.turns % 2:
				continue
			axis = Vector2.DOWN if turns % 2 else Vector2.RIGHT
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


# Uji empat sumbu pemisah kedua kotak. Sambungan tepat pada ujung
# boleh berbagi ujung rel, kecuali jika melipat balik ke rel lama.
static func _overlap(pos: Vector2, delta: Vector2, other: Vector2, old: Vector2) -> bool:
	var u := delta.normalized()
	var v := old.normalized()
	for s in [-0.5, 0.5]:
		for t in [-0.5, 0.5]:
			if (pos + delta * s).distance_squared_to(other + old * t) < 0.000001:
				return u.dot(v) * s * t * 4.0 > 0.86
	for axis: Vector2 in [u, u.orthogonal(), v, v.orthogonal()]:
		var projection := absf(delta.dot(axis)) + absf(old.dot(axis))
		projection += FENCE_SIZE.y * (absf(u.cross(axis)) + absf(v.cross(axis)))
		if absf((pos - other).dot(axis)) * 2.0 >= projection - 0.00001:
			return false
	return true


func _fence_blocker(spot: Vector2) -> String:
	if not two_points:
		return _segment_blocker(spot, span(), fence_span != Vector2.ZERO)
	var points := run_points()
	if points.is_empty():
		return "ketuk awal atau seret dari awal ke akhir"
	if points.size() == 1:
		return "pilih ujung kedua, minimal 0,6 m"
	for i in range(1, points.size()):
		var mid := (points[i - 1] + points[i]) * 0.5
		var delta := points[i] - points[i - 1]
		var reason := _segment_blocker(mid, delta, true)
		if reason != "":
			return "ruas %d · %s" % [i, reason] if points.size() > 2 else reason
		for j in range(1, i):
			if _overlap(mid, delta, (points[j - 1] + points[j]) * 0.5, points[j] - points[j - 1]):
				return "ruas %d bertabrakan dengan ruas %d" % [i, j]
	return ""


func _segment_blocker(spot: Vector2, delta: Vector2, drawn: bool, obstacles = null) -> String:
	if delta.length() < 0.6:
		return "pilih ujung kedua, minimal 0,6 m"
	if delta.length() > BuildingRecord.MAX_LENGTH + 0.0001:
		return "maksimal 5,7 m per pagar"
	var start := spot - delta * 0.5
	var end := spot + delta * 0.5
	if drawn:
		var me = state.player()
		if maxf(me.pos.distance_to(start), me.pos.distance_to(end)) > 7.0:
			return "ujung lebih dari 7 m darimu"
		var low: float = state.world.height_at(start.x, start.y)
		var high: float = state.world.height_at(end.x, end.y)
		if absf(high - low) > delta.length() * 0.55:
			return "tanah terlalu terjal"
		var steps := ceili(delta.length() / 0.35)
		for i in steps + 1:
			var p := start.lerp(end, float(i) / steps)
			var h: float = state.world.height_at(p.x, p.y)
			if h < 0.35:
				return "pagar melintasi air atau pantai"
			if absf(h - lerpf(low, high, float(i) / steps)) > 0.24:
				return "tanah terlalu terjal"
	if state.world.height_at(spot.x, spot.y) < 0.35:
		return "tanah di sini air atau pantai"
	# Batasi geometri presisi ke tetangga saat jari bergerak.
	var reach := delta.length() * 0.5 + FENCE_SIZE.y
	for b in state.world.buildings if obstacles == null else obstacles:
		if b.condition <= 0.0:
			continue
		if BuildingRecord.SIZES.has(b.kind):
			if _hits_rail(b.pos - spot, BuildingRecord.half_size(b.kind, b.turns), delta):
				return "terlalu dekat %s" % b.kind
			continue
		var limit: float = reach + (BuildingRecord.MAX_LENGTH * 0.5 if b.kind == "pagar" else b.radius)
		if spot.distance_squared_to(b.pos) > limit * limit:
			continue
		if b.kind == "pagar":
			if _overlap(spot, delta, b.pos, b.span()):
				return "terlalu dekat pagar"
		elif Geometry2D.get_closest_point_to_segment(
				b.pos, start, end).distance_to(b.pos) < b.radius + FENCE_SIZE.y * 0.5:
			return "terlalu dekat %s" % b.kind
	for p in state.persons:
		if p.alive and Geometry2D.get_closest_point_to_segment(
				p.pos, start, end).distance_to(p.pos) < 0.58:
			return "ada orang di jalur pagar"
	return ""


# Sumbu X, Z, sepanjang dan tegak lurus rel. Sama untuk kedua urutan pemasangan.
static func _hits_rail(offset: Vector2, half: Vector2, delta: Vector2) -> bool:
	var u := delta.normalized()
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, u, u.orthogonal()]:
		var extent := half.dot(axis.abs()) + 0.5 * (absf(delta.dot(axis)) + FENCE_SIZE.y * absf(u.cross(axis)))
		if absf(offset.dot(axis)) >= extent:
			return false
	return true


func _foundation_blocker(spot: Vector2, half: Vector2, obstacles = null, kind := "") -> String:
	# Ekstrem interpolasi bilinear ada di sudut tiap sel yang terpotong tapak.
	var lo := spot - half
	var hi := spot + half
	var world = state.world
	if not spot.is_finite() or lo.x < -world.EXTENT or lo.y < -world.EXTENT \
			or hi.x > world.EXTENT or hi.y > world.EXTENT:
		return "di luar pulau"
	if kind == "jembatan":
		var reason := _bridge_blocker(spot)
		if reason != "":
			return reason
	var low := INF
	var high := -INF
	var z := lo.y
	while true:
		var x := lo.x
		while true:
			var h: float = world.height_at(x, z)
			if kind != "jembatan" and h < 0.35:
				return "tapak masuk air atau pantai"
			low = minf(low, h)
			high = maxf(high, h)
			if x >= hi.x:
				break
			x = minf(hi.x, (floorf(x / world.STEP) + 1.0) * world.STEP)
		if z >= hi.y:
			break
		z = minf(hi.y, (floorf(z / world.STEP) + 1.0) * world.STEP)
	if kind != "jembatan" and high - low > 0.6:
		return "tanah terlalu miring, cari lahan datar"
	for b in world.buildings if obstacles == null else obstacles:
		if b.condition <= 0.0:
			continue
		var offset: Vector2 = b.pos - spot
		if offset.length_squared() > 64.0 and b.radius < 5.0:
			continue
		if b.kind == "pagar":
			if not _hits_rail(offset, half, b.span()):
				continue
		elif BuildingRecord.SIZES.has(b.kind):
			var gap := offset.abs() - half - BuildingRecord.half_size(b.kind, b.turns)
			if maxf(gap.x, gap.y) >= -0.0001:
				continue
		elif BuildingRecord.box_distance(offset, half) >= b.radius:
			continue
		return "bertabrakan dengan " + String(b.kind).replace("-pemain", "").replace("-tanam", "")
	if kind == "jalan":
		return ""
	for p in state.persons:
		if p.alive and BuildingRecord.box_distance(p.pos - spot, half) < 0.4:
			return "ada orang di tapak, geser sedikit"
	return ""


## Alasan titik bangun tidak sah, kosong bila sah.
func build_blocker(kind: String, spot: Vector2) -> String:
	if kind == "pagar":
		return _fence_blocker(spot)
	if rotatable(kind):
		if kind in BuildingRecord.SURFACES and snap_spot(kind, spot) != spot:
			return "pilih pusat ruas"
		return _foundation_blocker(spot, BuildingRecord.half_size(record_name(kind), turns), null, kind)
	if state.world.height_at(spot.x, spot.y) < 0.35:
		return "tanah di sini air atau pantai"
	for b in state.world.buildings:
		if b.condition <= 0.0:
			continue
		if b.edge_distance(spot) < build_radius(kind):
			return "terlalu dekat %s" % b.kind
	return ""


func _build_structure(action: String, me, facing: Vector2 = Vector2.DOWN, spot := Vector2.INF) -> String:
	var kind = action.trim_prefix("bangun-")
	var record_kind = record_name(kind)
	var cost = build_cost(kind) * (sections() if kind == "pagar" else 1)
	if me.wood < cost:
		return "Butuh %d kayu untuk bangun %s." % [cost, kind]
	if too_tired(me, kind):
		return "Terlalu lelah untuk membangun, tidur dulu."
	if spot == Vector2.INF:
		spot = effective_spot(kind, me, facing)
	if me.pos.distance_to(spot) > 7.0:
		return "Titik terlalu jauh."
	var blocker = build_blocker(kind, spot)
	if blocker != "":
		return "Tidak bisa membangun di sini: %s." % blocker

	# Semua ruas lolos sebelum debit pertama. Perbarui grid sekali per Pasang.
	var count := run_count() if kind == "pagar" else 1
	me.wood -= cost
	me.fatigue = clampf(me.fatigue + 8.0 * count, 0.0, 100.0)
	var rec
	if kind == "pagar" and two_points:
		var points := run_points()
		for i in range(1, points.size()):
			_add_structure(kind, record_kind, me, (points[i - 1] + points[i]) * 0.5,
				points[i] - points[i - 1])
	else:
		rec = _add_structure(kind, record_kind, me, spot, fence_span, turns)
	e.nav.build(state.world)
	if kind in BuildingRecord.SURFACES:
		for person in state.persons:
			person.path.clear()
	elif kind == "pagar" or rotatable(kind):
		e.nav.recheck_paths(state.persons)
	var label: String = "%d ruas pagar" % count if count > 1 else kind
	state.witness(spot, "bangun", me.person_id, 1.8, "Pendatang membangun %s." % label)
	state.emit("build", "Kamu membangun %s." % label, me.person_id, spot)
	_build_effects(kind, rec)
	return "Kamu membangun %s. Warga yang melihat mengingatnya." % label


func _build_effects(kind: String, rec) -> void:
	if kind == "rumah":
		state.add_chronicle("rumah", "Pendatang membangun rumah sendiri.")
	if kind == "gudang":
		state.field_by_village[rec.village] = clampf(
			float(state.field_by_village[rec.village]) + 10.0, 0.0, 150.0)
	if kind == "menara":
		state.trust_by_village[rec.village] = clampf(
			float(state.trust_by_village[rec.village]) + 3.0, 0.0, 100.0)


func _add_structure(kind: String, record_kind: String, me, spot: Vector2, delta: Vector2, rotation := 0):
	var rec = BuildingRecord.new()
	rec.building_id = state.next_building_id
	state.next_building_id += 1
	rec.kind = record_kind
	if rotatable(kind) and kind != "jalan":
		rec.turns = rotation
	rec.fence_vertical = kind == "pagar" and fence_vertical
	if kind == "pagar":
		rec.fence_span = delta
	rec.village = "A" if spot.distance_to(Geo.VILLAGE_A) \
		< spot.distance_to(Geo.VILLAGE_B) else "B"
	rec.pos = spot
	rec.radius = build_radius(kind)
	rec.owner_person_id = me.person_id
	rec.condition = 25.0 if kind == "pohon" else 100.0
	state.world.buildings.append(rec)
	return rec


## Struktur yang akan dihancurkan: terkunci bila ada, selain itu
## tepi terdekat dengan prioritas milik pemain.
func destroy_target(me, locked = null):
	if locked != null:
		return locked if locked.condition > 0.0 \
			and locked.kind in DESTROY_KINDS \
			and locked.edge_distance(me.pos) <= 4.5 \
			else null
	var best = null
	var best_d = 99.0
	for b in state.world.buildings:
		if b.kind not in DESTROY_KINDS:
			continue
		if b.condition <= 0.0:
			continue
		var d = b.edge_distance(me.pos)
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
	if best.kind == "jembatan":
		for person in state.persons:
			person.path.clear()
	var message := _demolish(me, best)
	e.nav.build(state.world)
	return message


func _demolish(me, best) -> String:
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


func _bridge_blocker(spot: Vector2) -> String:
	var world = state.world
	var axis: Vector2 = world.DIRECTIONS[posmod(-turns, 4)]
	var ends: Vector2 = world.deck_ends(spot, turns)
	if world.height_at(spot.x, spot.y) >= 0.35:
		return "geser tengah dek ke air di barat dermaga"
	if absf(ends.x - ends.y) > 1.5:
		return "tinggi kedua tepi terlalu berbeda"
	for i in range(-6, 7):
		for side in [-0.8, 0.0, 0.8]:
			var p: Vector2 = spot + axis * (i * 0.5) + axis.orthogonal() * side
			var h: float = world.height_at(p.x, p.y)
			if absi(i) == 6 and (h < 0.35 or p.length() > 53.5):
				return "kedua ujung harus di darat, coba putar"
			if h > lerpf(ends.x, ends.y, (i + 6.0) / 12.0) + 0.22:
				return "tanah menembus dek, geser jembatan"
	return ""
