extends RefCounted
## Sinkronisasi view dunia ke state sim tiap frame: roda gigi
## dan asap mengikuti keadaan bengkel serta pompa per desa,
## isi lapak mengikuti kelas stok lumbung desanya.

const Decor = preload("res://scripts/world_decor.gd")


## Kelas isi lapak dari stok: kosong, tipis satu baki, cukup
## dua baki, melimpah tiga baki. Ambang tipis 22 sama dengan
## pilih kasih jatah dan ketegangan.
static func stock_trays(stock: float) -> int:
	if stock <= 1.0:
		return 0
	if stock < 22.0:
		return 1
	if stock <= 70.0:
		return 2
	return 3


## Ganti mesh buah hanya saat kelas stok berubah. Root lapak
## yang roboh tetap sembunyi walau stok naik lagi.
static func sync_stalls(world: Dictionary, sim: RefCounted) -> void:
	for entry in world.get("stalls", []):
		var want = stock_trays(float(
			sim.field_by_village.get(entry["village"], 0.0)))
		if int(entry.get("trays", -1)) == want:
			continue
		entry["trays"] = want
		var node = entry["node"] as MeshInstance3D
		if node != null and is_instance_valid(node):
			node.mesh = Decor.stall_fruit_mesh(want)
			node.visible = want > 0


static func sync_machines(world: Dictionary, sim: RefCounted,
		delta: float) -> void:
	for entry in world.get("gears", []):
		if bool(sim.workshop_by_village.get(entry["village"], false)):
			(entry["node"] as Node3D).rotation.z += delta * 0.85
	for entry in world.get("smokes", []):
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
		if node.emitting != emitting:
			node.emitting = emitting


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
		world_data.height_at(fresh.pos.x, fresh.pos.y) + 0.2,
		fresh.pos.y)
	return sim.player_person_id
