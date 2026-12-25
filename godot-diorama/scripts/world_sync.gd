extends RefCounted
## Sinkronisasi view dunia ke state sim tiap frame: roda gigi
## dan asap mengikuti keadaan bengkel serta pompa per desa,
## isi lapak mengikuti kelas stok lumbung desanya.

const DynamicView = preload("res://scripts/dynamic_view.gd")
const Decor = preload("res://scripts/world_decor.gd")
const SimEconomy = preload("res://scripts/sim/sim_economy.gd")
const SimMarket = preload("res://scripts/sim/sim_market.gd")


## Kelas isi lapak dari stok mentah: kosong, tipis satu baki,
## cukup dua baki, melimpah tiga baki. Ambang 1, 22, dan 70.
## Ambang tipis memakai konstanta yang sama dengan pilih kasih.
static func stock_trays(stock: float) -> int:
	if stock <= 1.0:
		return 0
	if stock < SimEconomy.THIN_STOCK:
		return 1
	if stock <= 70.0:
		return 2
	return 3


## Penawaran bisa berubah tanpa mengubah jumlah baki. Ganti mesh
## hanya saat status masing-masing berubah, termasuk saat muat ulang.
static func sync_stalls(world: Dictionary, sim: RefCounted) -> void:
	var offer_a := SimMarket.pays_double(sim, "A")
	var offer_b := SimMarket.pays_double(sim, "B")
	for entry in world.get("stalls", []):
		var root := entry.root as Node3D
		var premium := root.visible and (offer_a if entry.village == "A" else offer_b)
		var canopy := entry.canopy as MeshInstance3D
		var target := (entry.with_flag if premium else entry.plain) as Mesh
		if canopy.mesh != target:
			canopy.mesh = target
			# Pertahankan dasar kotak fade 0,1 di bawah tanah.
			var roof: Dictionary = entry.roof
			var bottom: float = roof.center.y - roof.half.y
			roof.half.y = (target.get_aabb().end.y + 0.15) * 0.5 if premium else 1.66
			roof.center.y = bottom + roof.half.y
		var want = stock_trays(float(
			sim.field_by_village.get(entry["village"], 0.0)))
		if int(entry.get("trays", -1)) == want:
			continue
		entry["trays"] = want
		var node = entry["node"] as MeshInstance3D
		if node != null and is_instance_valid(node):
			node.mesh = Decor.stall_fruit_mesh(want)
			node.visible = want > 0 and root.visible


static func sync_machines(world: Dictionary, sim: RefCounted,
		delta: float) -> void:
	for entry in world.get("gears", []):
		var active := bool(sim.workshop_by_village.get(entry["village"], false))
		entry["fire"].visible = active
		entry["light"].visible = active
		if active:
			(entry["node"] as Node3D).rotation.z += delta * 0.85
	for entry in world.get("smokes", []):
		# Asap rumah milik sync_homes. Di sini hanya bengkel dan pompa.
		if entry["kind"] == "rumah":
			continue
		var emitting := true
		if entry["kind"] == "bengkel":
			emitting = bool(sim.workshop_by_village.get(
				entry["village"], false))
		elif entry["kind"] == "pompa":
			var well = sim.world.find_kind("sumur", entry["village"])
			emitting = bool(sim.pump_by_village.get(
				entry["village"], false)) \
				and well != null and well.condition > 0.0
		var node = entry["node"] as CPUParticles3D
		if node != null and is_instance_valid(node) \
				and node.emitting != emitting:
			node.emitting = emitting
	# Riak air mengikuti sakelar pompa desa yang sama. Uniform
	# hanya ditulis saat status berubah, bukan tiap frame.
	for entry in world.get("wells", []):
		var well = sim.world.find_kind("sumur", entry["village"])
		var active: bool = bool(sim.pump_by_village.get(entry["village"], false)) \
			and well != null and well.condition > 0.0
		if bool(entry.get("pump_on", false)) == active \
				and entry.has("pump_on"):
			continue
		entry["pump_on"] = active
		var shimmer = entry.get("shimmer") as ShaderMaterial
		if shimmer != null:
			shimmer.set_shader_parameter("pump_on", 1.0 if active else 0.0)


## Jendela dan asap pagi rumah statis. Koordinator memanggil ini
## sekali sesudah tick yang berubah, sesudah load, dan sesudah
## mutasi bangunan. Daylight mengalikan faktor per material ini
## dengan terang jendela preset waktu tiap frame.
##
## Rumah berpenghuni menghangat pada jam tidur hanya bila sedikitnya
## satu penghuni hidup sudah dekat rumahnya. Rumah kosong tetap
## redup, rumah roboh mati. Asap pagi pukul 05.30 sampai 08.00
## bergiliran di antara rumah berpenghuni yang punya cerobong,
## dan gilirannya mencakup pukul 07.00.
static func sync_homes(world: Dictionary, sim: RefCounted) -> void:
	var homes: Array = world.get("homes", [])
	if homes.is_empty():
		return
	var buildings := {}
	for building in sim.world.buildings:
		buildings[int(building.building_id)] = building
	var residents := {}
	for person in sim.persons:
		if not person.alive:
			continue
		if int(person.person_id) == int(sim.player_person_id):
			continue
		var home_id := int(person.home_building_id)
		if home_id <= 0:
			continue
		if not residents.has(home_id):
			residents[home_id] = []
		residents[home_id].append(person)
	var minute := float(sim.minute_of_day)
	var sleep_time := minute >= 1290.0 or minute < 330.0
	var morning := minute >= 330.0 and minute < 480.0
	# Urutan giliran asap menurut ID rumah berpenghuni bercerobong.
	var chimney_homes: Array = []
	for home in homes:
		var bid := int(home["building_id"])
		var building = buildings.get(bid)
		if building != null and building.condition > 0.0 \
				and residents.has(bid) and home.get("smoke") != null:
			chimney_homes.append(home)
	chimney_homes.sort_custom(func(a, b):
		return int(a["building_id"]) < int(b["building_id"]))
	var smoke_rank := {}
	for i in chimney_homes.size():
		smoke_rank[int(chimney_homes[i]["building_id"])] = i
	for home in homes:
		var bid := int(home["building_id"])
		var building = buildings.get(bid)
		var standing: bool = building != null and building.condition > 0.0
		var people: Array = residents.get(bid, [])
		var occupied: bool = standing and not people.is_empty()
		var warm := false
		if occupied and sleep_time:
			var home_pos: Vector2 = building.pos
			var near := float(building.radius) + 3.3
			for person in people:
				if person.pos.distance_to(home_pos) <= near:
					warm = true
					break
		home["occupied"] = occupied
		home["warm"] = warm
		var factor := 0.0
		if warm:
			factor = 1.0
		elif occupied:
			factor = 0.10
		elif standing:
			factor = 0.035
		home["window_factor"] = factor
		var mat = home.get("window_mat") as StandardMaterial3D
		if mat != null:
			mat.set_meta("home_factor", factor)
		var smoke = home.get("smoke") as CPUParticles3D
		if smoke != null and is_instance_valid(smoke):
			var emitting := false
			if occupied and morning and smoke_rank.has(bid):
				# Giliran membagi jendela 05.30 sampai 08.00 menurut
				# urutan ID. Durasi tumpang tindih ringan, jadi selalu
				# ada cerobong berpenghuni yang mengepul pukul 07.00
				# tanpa semua rumah menyala bersamaan.
				var slot := 150.0 / float(maxi(chimney_homes.size(), 1))
				var duration := clampf(slot * 2.2, 24.0, 150.0)
				var start := float(smoke_rank[bid]) * slot
				var rel := fmod(minute - 330.0 - start + 150.0, 150.0)
				emitting = rel < duration
			if smoke.emitting != emitting:
				smoke.emitting = emitting
			home["smoke_on"] = emitting


## Hapus node NPC yang record-nya sudah dibersihkan dari sim.
## Koordinator memanggil sesudah sinkron identitas dan tick bila
## hari atau identitas berubah, termasuk sesudah aksi panjang
## dan debug. Mayat yang masih ada di sim tetap dipertahankan.
## Mengembalikan ID yang dibuang supaya koordinator bisa memutus
## referensi efek dan lock lama untuk ID tersebut.
static func prune_npcs(sim: RefCounted,
		npc_nodes: Dictionary) -> PackedInt32Array:
	var alive_ids := {}
	for person in sim.persons:
		alive_ids[int(person.person_id)] = true
	var removed := PackedInt32Array()
	for person_id in npc_nodes.keys():
		if alive_ids.has(int(person_id)):
			continue
		var node = npc_nodes[person_id]
		npc_nodes.erase(person_id)
		removed.append(int(person_id))
		if node != null and is_instance_valid(node) and node is Node:
			(node as Node).queue_free()
	return removed


## Mayat wajah lama jadi satu node warga mati, ciri badan
## pemain pindah ke ID wajah baru. Mengembalikan ID baru.
static func sync_identity(main: Node, sim: RefCounted,
		known_id: int, npc_nodes: Dictionary, player,
		world_data: RefCounted, npc_script: GDScript) -> int:
	if known_id > 0 and not npc_nodes.has(known_id):
		var corpse_person = sim.person_by_id(known_id)
		if corpse_person != null:
			var corpse = npc_script.new()
			corpse.world_data = world_data
			main.add_child(corpse)
			corpse.bind_person(corpse_person,
				1000 + corpse_person.person_id * 37)
			npc_nodes[corpse_person.person_id] = corpse
	var fresh = sim.player()
	player.set_face_identity(fresh.person_id)
	player.global_position = Vector3(fresh.pos.x,
		world_data.walk_height(fresh.pos) + 0.2,
		fresh.pos.y)
	return sim.player_person_id


## Sinkron view struktur dari record. Sembunyi statis terikat
## building_id dan idempoten: tetangga tidak ikut hilang.
static func structures(main: Node3D, _sim, _builder, _dynamic_nodes: Dictionary,
		_world_data) -> void:
	var seen: Dictionary = {}
	_builder.landscape.sync_shrubs(_world_data)
	for b in _sim.world.buildings:
		if b.kind == "pohon" and b.condition <= 0.0:
			_builder.hide_tree_at(b.pos)
			continue
		if b.condition <= 0.0 and b.kind in ["rumah", "kuil", "bengkel",
				"pasar", "sumur", "ladang"]:
			_builder.hide_structure_by_id(b.building_id, b.pos)
			continue
		if b.kind not in ["jalan", "jembatan", "lentera", "pagar", "peti", "pohon-tanam",
				"rumah-pemain", "alat", "gudang", "menara", "tembok",
				"mesin", "tambang"]:
			continue
		seen[b.building_id] = true
		if b.condition <= 0.0:
			if _dynamic_nodes.has(b.building_id):
				(_dynamic_nodes[b.building_id] as Node3D).queue_free()
				_dynamic_nodes.erase(b.building_id)
			continue
		var placement := [b.pos, b.turns, b.fence_vertical, b.fence_span]
		if b.kind == "jalan":
			placement.append(_world_data.roads[b.pos])
		if _dynamic_nodes.has(b.building_id):
			var node = _dynamic_nodes[b.building_id] as Node3D
			if node.get_meta("placement", []) == placement:
				if b.kind == "jembatan":
					continue
				if b.fence_span != Vector2.ZERO:
					DynamicView.fit_fence(node, _world_data, b.pos, b.fence_span)
				else:
					node.position.y = _world_data.height_at(b.pos.x, b.pos.y)
				continue
			# Pindah dan Urungkan mempertahankan ID, termasuk pagar lama
			# yang beralih dari arah sumbu ke vektor dua ujung.
			node.queue_free()
		var node = DynamicView.build_node(b.kind, b.condition, b.fence_span, false, _world_data, b.pos)
		node.set_meta("placement", placement)
		if b.fence_vertical:
			node.rotation.y = PI / 2
		elif b.turns:
			node.rotation.y = b.turns * PI / 2
		node.position = Vector3(b.pos.x,
			_world_data.height_at(b.pos.x, b.pos.y), b.pos.y)
		if b.fence_span != Vector2.ZERO:
			DynamicView.fit_fence(node, _world_data, b.pos, b.fence_span)
		if b.kind == "jembatan":
			DynamicView.Paths.fit_bridge(node, _world_data, b.pos, b.turns)
		if b.kind == "lentera":
			DynamicView.Paths.illuminate(node, _sim.minute_of_day)
		main.add_child(node)
		if b.kind == "mesin":
			node.set_meta("village", b.village)
		_dynamic_nodes[b.building_id] = node
	for bid in _dynamic_nodes.keys():
		if not seen.has(bid):
			(_dynamic_nodes[bid] as Node3D).queue_free()
			_dynamic_nodes.erase(bid)


static func drive_engines(nodes: Dictionary, sim, delta: float) -> void:
	for id in nodes:
		var node: Node3D = nodes[id]
		if node.has_meta("light"):
			DynamicView.Paths.illuminate(node, sim.minute_of_day)
		elif node.has_meta("village"):
			DynamicView.drive(node, sim.coal_by_village[node.get_meta("village")], delta)
