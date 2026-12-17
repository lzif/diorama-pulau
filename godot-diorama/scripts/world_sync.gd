extends RefCounted
## Sinkronisasi view dunia ke state sim tiap frame: roda gigi
## dan asap mengikuti keadaan bengkel serta pompa per desa.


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
			emitting = bool(sim.pump_by_village.get(
				entry["village"], false))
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
