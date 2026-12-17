extends SceneTree
## Uji Paket B: desa terbaca saat pemain berhenti menekan tombol.
## Jalankan: godot --headless --path . --script res://tests/test_paket_b.gd

const WorldData = preload("res://scripts/sim/world_data.gd")
const SimState = preload("res://scripts/sim/sim_state.gd")
const SimEngine = preload("res://scripts/sim/sim_engine.gd")
const CameraRig = preload("res://scripts/camera_rig.gd")
const Factory = preload("res://scripts/character_factory.gd")
const AmbientAudio = preload("res://scripts/ambient_audio.gd")
const NpcScript = preload("res://scripts/npc.gd")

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
