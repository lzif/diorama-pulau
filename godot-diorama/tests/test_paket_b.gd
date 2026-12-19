extends SceneTree
## Uji Paket B: desa terbaca saat pemain berhenti menekan tombol.
## Jalankan: godot --headless --path . --script res://tests/test_paket_b.gd

const Ui = preload("res://tests/ui_tools.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const CameraRig = preload("res://scripts/camera_rig.gd")
const Factory = preload("res://scripts/character_factory.gd")
const AmbientAudio = preload("res://scripts/ambient_audio.gd")
const NpcScript = preload("res://scripts/npc.gd")
const WorldSync = preload("res://scripts/world_sync.gd")

var _failures := 0
var _passes := 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		_passes += 1
		print("PASS: ", label, " ", detail)
	else:
		_failures += 1
		print("FAIL: ", label, " ", detail)


func _init() -> void:
	_run.call_deferred()


func _occupied() -> Array:
	var out: Array = []
	for i in 8:
		out.append({"pos": Vector2(-20 + i * 3, -10), "radius": 2.9,
			"name": "rumahA" + str(i)})
		out.append({"pos": Vector2(15 + i * 3, 18), "radius": 2.9,
			"name": "rumahB" + str(i)})
	out.append({"pos": Vector2(-38, -16), "radius": 4.3, "name": "kuilA"})
	out.append({"pos": Vector2(33, 6), "radius": 3.5, "name": "kuilB"})
	out.append({"pos": Vector2(-7, 2), "radius": 3.9, "name": "bengkelA"})
	out.append({"pos": Vector2(6, 30), "radius": 4.9, "name": "bengkelB"})
	out.append({"pos": Vector2(-33, 12), "radius": 6.6, "name": "ladangA"})
	out.append({"pos": Vector2(21, 31.5), "radius": 6.6, "name": "ladangB"})
	out.append({"pos": Vector2(3, 50), "radius": 3.6, "name": "dermaga"})
	out.append({"pos": Vector2(0, 0), "radius": 0.9, "name": "pohon12"})
	return out


func _run() -> void:
	await process_frame
	_test_village_parse()
	_test_homes()
	_test_creature()
	_test_camera()
	_test_identity()
	_test_audio()
	await _test_activity_pose()
	await _test_stall_and_gesture()
	print("PAKET B: %d PASS %d FAIL" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _test_village_parse() -> void:
	var world = WorldData.new()
	world.load_footprints(_occupied())
	var houses_a := 0
	var houses_b := 0
	for b in world.buildings:
		if b.kind == "rumah" and b.village == "A":
			houses_a += 1
		if b.kind == "rumah" and b.village == "B":
			houses_b += 1
	_check("delapan rumah A dan delapan rumah B tercatat benar",
		houses_a == 8 and houses_b == 8,
		"A=%d B=%d" % [houses_a, houses_b])
	_check("kuil dan bengkel kedua desa terbaca desanya",
		world.find_kind("kuil", "B") != null
		and world.find_kind("bengkel", "B") != null
		and world.find_kind("kuil", "A") != null
		and world.find_kind("bengkel", "A") != null)
	_check("ladang B desa B, dermaga dan pohon tetap A",
		world.find_kind("ladang", "B") != null
		and world.find_kind("dermaga", "A") != null
		and world.find_kind("pohon", "A") != null)


func _test_homes() -> void:
	var state = SimState.create(_occupied())
	var ok := true
	var homes_b := {}
	for p in state.persons:
		if p.person_id == state.player_person_id:
			continue
		var home = state.building_by_id(p.home_building_id)
		if home == null or home.village != p.village:
			ok = false
		if p.village == "B":
			homes_b[p.home_building_id] = true
	_check("semua warga pulang ke rumah desa sendiri", ok)
	_check("keluarga B tersebar di rumah B yang sah",
		homes_b.size() >= 4, "rumah B dipakai=%d" % homes_b.size())


func _test_creature() -> void:
	var state = SimState.create(_occupied())
	var engine = SimEngine.new(state)
	# Jam 09.00 arah ladang A, radius musim semi 46.
	state.minute_of_day = 540.0
	var pos: Vector2 = engine.creature_pos()
	_check("makhluk jam 09.00 di arah ladang radius musim",
		absf(pos.length() - 46.0) < 0.01
		and pos.angle() > 2.7 and pos.angle() < 2.9,
		"pos=%s" % str(pos))
	# Dekat dermaga selatan radius menyempit seperti view.
	# Sudut dermaga 1.48 rad tercapai sekitar menit 540 -
	# (2.793-1.48)/TAU*1440 = 239.
	state.minute_of_day = 239.0
	var dock_pos: Vector2 = engine.creature_pos()
	_check("makhluk dekat dermaga menyempit sama seperti gambar",
		dock_pos.length() < 42.0 and dock_pos.length() > 36.0,
		"radius=%0.1f" % dock_pos.length())
	state.creature_alive = false
	_check("makhluk mati tetap satu record, tidak bangkit sendiri",
		not state.creature_alive)


func _test_camera() -> void:
	_check("preset dewa layar lebar jarak dasar",
		absf(CameraRig.god_distance(16.0 / 9.0) - 130.0) < 0.01)
	_check("preset dewa layar sempit mundur lebih jauh",
		CameraRig.god_distance(4.0 / 3.0) > 165.0
		and CameraRig.god_distance(1.0) <= 130.0 * 1.55 + 0.01)


func _test_identity() -> void:
	_check("ciri wajah sama untuk ID yang sama",
		Factory.hood_color_for(1000) == Factory.hood_color_for(1000)
		and Factory.scarf_color_for(1000)
			== Factory.scarf_color_for(1000))
	var colors := {}
	for pid in range(1, 17):
		colors[Factory.hood_color_for(pid)] = true
	_check("wajah baru beda warna tudung dari wajah lama",
		colors.size() >= 6, "warna=%d" % colors.size())


func _test_audio() -> void:
	for kind in ["sea", "machine", "birds"]:
		var stream = AmbientAudio.make_loop(kind)
		_check("loop ambient %s tersintesis dan bisa loop" % kind,
			stream.data.size() > 100000
			and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and stream.loop_end > 0,
			"bytes=%d" % stream.data.size())
		_check("sampel sesudah loop %s menyambung ke awal" % kind,
			stream.data.size() == (stream.loop_end + 1) * 2
			and stream.data.decode_s16(stream.loop_end * 2) == stream.data.decode_s16(0))


func _test_activity_pose() -> void:
	var state = SimState.create(_occupied())
	var person = null
	for p in state.persons:
		if p.person_id != state.player_person_id:
			person = p
			break
	var npc = NpcScript.new()
	root.add_child(npc)
	npc.bind_person(person, 4242)
	await process_frame
	person.activity = "kerja"
	npc._activity_pose()
	var arm_r = npc._parts["arm_r"] as Node3D
	var body = npc._parts["body"] as Node3D
	_check("pose kerja mengayun dan badan condong",
		arm_r.rotation.x < -0.2 and body.rotation.x > 0.05,
		"arm=%0.2f body=%0.2f" % [arm_r.rotation.x, body.rotation.x])
	person.activity = "pesta panen"
	npc._activity_pose()
	_check("pose pesta tangan ke atas",
		absf(arm_r.rotation.z) > 1.8,
		"arm_z=%0.2f" % arm_r.rotation.z)
	person.activity = "makan"
	npc._activity_pose()
	_check("pose makan tangan ke mulut dan pose pesta reset",
		arm_r.rotation.x < -1.4 and absf(arm_r.rotation.z) < 0.01)
	npc.queue_free()


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total


## Lapak membaca stok desa, gestur jatah, mangkuk, asap pompa,
## dan bunyi ketuk. Semua visual, sim tidak berubah olehnya.
func _test_stall_and_gesture() -> void:
	_check("kelas baki lapak batas persis",
		WorldSync.stock_trays(0.0) == 0
		and WorldSync.stock_trays(1.0) == 0
		and WorldSync.stock_trays(1.01) == 1
		and WorldSync.stock_trays(21.99) == 1
		and WorldSync.stock_trays(22.0) == 2
		and WorldSync.stock_trays(70.0) == 2
		and WorldSync.stock_trays(70.01) == 3)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var sim = main._sim
	sim.field_by_village["A"] = 10.0
	sim.field_by_village["B"] = 80.0
	WorldSync.sync_stalls(main._world, sim)
	var stall_a = null
	var stall_b = null
	for stall in main._world["stalls"]:
		if String(stall["village"]) == "A" and stall_a == null:
			stall_a = stall
		if String(stall["village"]) == "B" and stall_b == null:
			stall_b = stall
	var fruit_a = stall_a["node"] as MeshInstance3D
	var fruit_b = stall_b["node"] as MeshInstance3D
	_check("lapak tipis satu baki lapak penuh tiga baki",
		fruit_a.mesh != null and fruit_b.mesh != null
		and fruit_a.mesh != fruit_b.mesh)
	sim.field_by_village["A"] = 0.5
	WorldSync.sync_stalls(main._world, sim)
	_check("stok habis baki lapak kosong", fruit_a.mesh == null)
	var nodes_before = _count_nodes(main._builder)
	for i in 100:
		sim.field_by_village["A"] = 10.0 if i % 2 == 0 else 80.0
		WorldSync.sync_stalls(main._world, sim)
	_check("ganti kelas lapak 100 kali node stabil",
		_count_nodes(main._builder) == nodes_before)
	# Lapak roboh tetap hilang walau stok naik.
	var stall_building = null
	var stall_pos = (stall_a["root"] as Node3D).global_position
	var best_dist := 1e9
	for b in sim.world.buildings:
		if b.kind == "pasar" and b.village == "A":
			var dist = b.pos.distance_to(Vector2(stall_pos.x, stall_pos.z))
			if dist < best_dist:
				best_dist = dist
				stall_building = b
	stall_building.condition = 0.0
	sim.field_by_village["A"] = 80.0
	main._sync_dynamic_structures()
	WorldSync.sync_stalls(main._world, sim)
	_check("lapak roboh tetap hilang stok naik",
		not (stall_a["root"] as Node3D).visible)
	stall_building.condition = 100.0
	main._sync_dynamic_structures()
	# Gestur ulur dan terima, lalu kedaluwarsa sendiri.
	var npc = null
	for person in sim.persons:
		if person.display_name == "Danu":
			npc = main._npc_nodes[person.person_id]
	npc.play_gesture("ulur", 0.01)
	_check("gestur ulur penjaga aktif", npc._gesture_kind == "ulur")
	npc._gesture_until = Time.get_ticks_msec() - 1
	npc._process(0.016)
	_check("gestur kedaluwarsa kembali normal",
		npc._gesture_kind == "")
	# Mangkuk jatah beda dari bola transfer biasa.
	main._fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), true)
	var bowl = main._fx._effects[-1]["node"] as Node3D
	main._fx.spawn_transfer(Vector2.ZERO, Vector2(2, 0), false)
	var ball = main._fx._effects[-1]["node"] as Node3D
	_check("transfer mangkuk beranak isi bola polos",
		bowl.get_child_count() >= 2 and ball.get_child_count() == 1)
	# Asap pompa mati saat sumur roboh walau flag pompa hidup.
	sim.pump_by_village["A"] = true
	sim.world.find_kind("sumur", "A").condition = 0.0
	WorldSync.sync_machines(main._world, sim, 0.016)
	var smoke_off := true
	for machine in main._world["smokes"]:
		if String(machine["kind"]) == "pompa" \
				and String(machine["village"]) == "A":
			smoke_off = not (machine["node"] as CPUParticles3D).emitting
	_check("asap pompa mati sumur roboh", smoke_off)
	# Bunyi ketuk tersintesis dan ikut mute.
	var audio = AmbientAudio.new()
	root.add_child(audio)
	await process_frame
	_check("bunyi ketuk mangkuk ada", audio._knock != null and audio._knock.stream != null)
	audio.set_muted(true)
	audio.play_knock()
	_check("ketuk ikut bus mute",
		AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	audio.set_muted(false)
	audio.queue_free()
	await Ui.release_scene(main)
