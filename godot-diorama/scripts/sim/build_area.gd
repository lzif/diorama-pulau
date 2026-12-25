extends RefCounted
## Pilih pusat tapak, termasuk titik tengah setiap ruas. Simpan geometri
## sumber terpisah agar empat putaran tidak menggeser sambungan.
const Building = preload("res://scripts/sim/building_record.gd")
const Geo = preload("res://scripts/geo.gd")

var first := Vector2.INF
var last := Vector2.INF
var items: Array[Dictionary] = []
var rails := 0
var operation := ""
var origin := Vector2.ZERO
var destination := Vector2.ZERO
var turns := 0


func select(world, a: Vector2, b: Vector2) -> void:
	first = a
	last = b
	var box := Rect2(a, b - a).abs().grow(0.001)
	items.clear()
	rails = 0
	var bounds := Rect2()
	for rec in world.buildings:
		if rec.kind in Building.SURFACES or rec.condition <= 0 or not box.has_point(rec.pos):
			continue
		if rec.kind != "pagar" and not Building.SIZES.has(rec.kind) and rec.kind != "rumah":
			continue
		if rec.kind == "pagar":
			rails += 1
		bounds = Rect2(rec.pos, Vector2.ZERO) if items.is_empty() else bounds.expand(rec.pos)
		items.append({"source": rec, "kind": rec.kind, "pos": rec.pos, "turns": rec.turns,
			"span": rec.span() if rec.kind == "pagar" else Vector2.ZERO})
	origin = bounds.get_center()
	destination = origin


func summary() -> String:
	return "%d bangunan · %d ruas" % [items.size() - rails, rails]


func plan() -> Dictionary:
	return {"operation": operation, "items": items.duplicate(true), "destination": destination, "turns": turns}


func transform_item(item: Dictionary):
	var out := Building.new()
	out.kind = "rumah-pemain" if item.kind == "rumah" else item.kind
	out.pos = item.pos - origin
	out.fence_span = item.span
	for i in turns:
		out.pos = out.pos.orthogonal()
		out.fence_span = out.fence_span.orthogonal()
	out.pos += destination
	if out.kind != "pagar":
		out.turns = (item.turns + turns) % 4
	return out


func resolve(sb, r: Dictionary, me) -> Dictionary:
	r.at = destination
	r.spot = destination
	r.plan = plan()
	r.label = "%s · %d objek" % [operation, items.size()]
	var wood := 0
	var minutes := 0
	var effort := 8 if operation == "Salin" else 6
	for item in items:
		if operation == "Salin":
			var kind: String = item.kind.trim_suffix("-pemain")
			var units := maxi(1, ceili((item.span.length() - 0.0001) / Building.LENGTH))
			wood += sb.build_cost(kind) * units
			minutes += sb.e.ACTION_MINUTES["bangun-" + kind] * units
		else:
			minutes += sb.e.ACTION_MINUTES.hancurkan
			if operation == "Hapus":
				wood -= 1
	r.cost_minutes = minutes
	r.cost_resources = {"kayu": wood, "lelah": effort * items.size()}
	r.cost_text = ("%+d" % -wood if wood < 0 else str(wood)) + " kayu · %d mnt · lelah +%d" % [
		minutes, r.cost_resources.lelah]
	r.reason = _blocker(sb, me, wood, effort)
	r.ok = r.reason.is_empty()
	return r


func _blocker(sb, me, wood: int, effort: int) -> String:
	if items.is_empty() or operation not in ["Salin", "Pindah", "Hapus"]:
		return "Pilih bangunan atau pagar dulu."
	var obstacles: Array = sb.state.world.buildings.duplicate()
	for item in items:
		var b = item.source
		if not obstacles.has(b) or b.condition <= 0 or b.kind != item.kind or b.pos != item.pos \
				or b.turns != item.turns or (b.kind == "pagar" and b.span() != item.span):
			return "Isi area berubah. Pilih ulang."
		if operation != "Salin":
			if b.kind == "rumah" or b.owner_person_id != me.person_id:
				return "%s hanya untuk milikmu. Pilih area lain." % operation
			if b.edge_distance(me.pos) > (4.5 if operation == "Hapus" else 7.0):
				return "Dekati %s asal (maks. %s m)." % [b.kind.trim_suffix("-pemain"), "4,5" if operation == "Hapus" else "7"]
			obstacles.erase(b)
	if me.wood < wood:
		return "Kurang %d kayu. Tebang pohon dulu." % (wood - me.wood)
	if me.fatigue + effort * (items.size() - 1) >= 92.0:
		return "Terlalu lelah. Istirahat atau pilih lebih sedikit."
	if operation == "Hapus":
		return ""
	if turns == 0 and destination.is_equal_approx(origin):
		if operation == "Salin":
			return "Menimpa objek asal. Geser salinan ke lahan kosong."
		return "Geser pilihan atau putar untuk memindahkan."
	for item in items:
		var b = transform_item(item)
		var reason: String
		if not b.pos.is_finite() or b.pos.distance_to(me.pos) > 7.0:
			reason = "lebih dari 7 m darimu"
		elif b.kind == "pagar":
			reason = sb._segment_blocker(b.pos, b.fence_span, true, obstacles)
		else:
			reason = sb._foundation_blocker(b.pos, Building.half_size(b.kind, b.turns), obstacles)
		if reason != "":
			return "%s · %s." % [b.kind.trim_suffix("-pemain").capitalize(), reason]
		obstacles.append(b)
	return ""


## Hanya dipanggil setelah resolver meloloskan seluruh kelompok.
func apply(sb, r: Dictionary, me) -> String:
	var state = sb.state
	if operation != "Hapus":
		me.wood -= r.cost_resources.kayu
		me.fatigue = minf(100.0, me.fatigue + r.cost_resources.lelah)
	for item in items:
		if operation == "Hapus":
			sb._demolish(me, item.source)
			continue
		var target = transform_item(item)
		var kind: String = target.kind.trim_suffix("-pemain")
		if operation == "Salin":
			var rec = sb._add_structure(kind, target.kind, me, target.pos, target.fence_span, target.turns)
			sb._build_effects(kind, rec)
		else:
			var b = item.source
			b.pos = target.pos
			b.turns = target.turns
			b.fence_span = target.fence_span
			b.fence_vertical = false
			b.village = "A" if b.pos.distance_to(Geo.VILLAGE_A) < b.pos.distance_to(Geo.VILLAGE_B) else "B"
	sb.e.nav.build(state.world)
	sb.e.nav.recheck_paths(state.persons)
	var text := "%s selesai · %s." % [operation, summary()]
	if operation != "Hapus":
		state.witness(destination, "bangun", me.person_id, 1.8 if operation == "Salin" else 0.0, text)
		state.emit("build", text, me.person_id, destination)
	return text
