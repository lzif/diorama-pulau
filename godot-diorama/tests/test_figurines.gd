extends SceneTree
## Uji struktur mesh single-surface, sendi pose dan prop aksi tanpa
## membutuhkan GPU. Bukti warna dan framing tetap lewat capture_views.

const Factory = preload("res://scripts/character_factory.gd")
const Npc = preload("res://scripts/npc.gd")
const Player = preload("res://scripts/player.gd")
const Person = preload("res://scripts/sim/person.gd")
const Creature = preload("res://scripts/creature.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Carving = preload("res://scripts/carved_mesh.gd")

var _passes := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		_passes += 1
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)


func _run() -> void:
	_portraits()
	_pose()
	_work_and_meal()
	_gestures()
	_grain_mark()
	_tools()
	_beast()
	print("FIGURINES: %d PASS %d FAIL" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func _portraits() -> void:
	var single_batch := true
	var max_tris := 0
	var unique := {}
	for job in ["petani", "pendeta", "penggembala", "tukang kayu", "penjaga lumbung",
			"pedagang", "tukang bengkel", "kepala desa"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 154
		var parts := Factory.make_chibi(rng, false, Color.TRANSPARENT, job)
		var skel := parts.root as Skeleton3D
		var meshes := skel.find_children("*", "MeshInstance3D", true, false)
		var figure := meshes.front() as MeshInstance3D
		single_batch = single_batch and meshes.size() == 1 \
			and figure.mesh.get_surface_count() == 1 \
			and figure.skin != null and figure.skin.get_bind_count() == skel.get_bone_count()
		var arrays := figure.mesh.surface_get_arrays(0)
		max_tris = maxi(max_tris, arrays[Mesh.ARRAY_INDEX].size() / 3)
		unique[hash(arrays[Mesh.ARRAY_VERTEX])] = true
		skel.free()
	_check(single_batch, "satu surface bersendi per figur warga")
	_check(unique.size() == 8, "delapan profesi beda geometri dengan seed sama")
	_check(max_tris < 5000, "batas segitiga per figur, maks %d" % max_tris)


func _pose() -> void:
	var p := Person.new()
	p.person_id = 129
	p.job = "petani"
	p.pos = Vector2(2, 3)
	var npc := Npc.new()
	root.add_child(npc)
	npc.bind_person(p, 1234)
	p.pos += Vector2(1, 0)
	npc._process(0.25)
	_check(is_equal_approx(npc.position.x, 2.5), "interpolasi posisi tetap setengah tick")
	npc._process(0.25)
	var skel := npc._parts.root as Skeleton3D
	_check(is_equal_approx(npc.position.x, 3.0)
		and skel.get_bone_pose(skel.find_bone("leg_l")).is_equal_approx(npc._parts.leg_l.transform),
		"langkah mencapai target dan diteruskan ke sendi")
	p.activity = "makan"
	npc._process(0.016)
	_check(npc._bowl != null and npc._bowl.visible, "mangkuk ikut saat suap")
	npc.play_gesture("terima")
	npc._process(0.016)
	_check(not npc._bowl.visible, "gestur jatah mendahului pose makan")
	p.job = "kepala desa"
	npc._process(0.016)
	_check(npc._parts.root != skel and is_equal_approx(npc.position.x, 3.0),
		"jabatan berganti di tempat")
	npc.free()


## Pose kerja tiga profesi beda siluet di semua fase, dan label
## makan siang tidak mengarang mangkuk untuk tas kosong.
func _work_and_meal() -> void:
	var p := Person.new()
	p.person_id = 200
	p.pos = Vector2(2, 3)
	p.activity = "kerja"
	var npc := Npc.new()
	root.add_child(npc)
	npc.bind_person(p, 777)
	var stats := {}
	for job in ["petani", "penjaga lumbung", "pedagang"]:
		p.job = job
		var body_x_min := 9.0
		var body_x_max := -9.0
		var head_x_min := 9.0
		var arm_l_x_max := -9.0
		var arm_z_max := 0.0
		for i in 24:
			p.person_id = 200 + i * 3
			npc._process(0.016)
			body_x_min = minf(body_x_min, npc._parts.body.rotation.x)
			body_x_max = maxf(body_x_max, npc._parts.body.rotation.x)
			head_x_min = minf(head_x_min, npc._parts.head.rotation.x)
			arm_l_x_max = maxf(arm_l_x_max, npc._parts.arm_l.rotation.x)
			arm_z_max = maxf(arm_z_max,
				absf(npc._parts.arm_r.rotation.z))
		stats[job] = [body_x_min, body_x_max, head_x_min,
			arm_l_x_max, arm_z_max]
	_check(stats["petani"][0] > 0.2 and stats["petani"][2] > 0.3
		and stats["petani"][4] > 0.4,
		"petani menabur rendah menyamping badan membungkuk")
	_check(stats["penjaga lumbung"][3] < -1.0
		and stats["penjaga lumbung"][2] > 0.25,
		"penjaga menghitung di telapak kiri yang diam")
	_check(stats["pedagang"][4] > 0.9
		and stats["pedagang"][1] < stats["petani"][0],
		"pedagang membuka lengan tegak lalu jeda, beda dari petani")
	# Makan siang tas kosong lapar: menunggu, tangan kosong.
	p.job = "petani"
	p.person_id = 300
	p.activity = "makan siang"
	p.food = 0
	p.hunger = 68.0
	npc._process(0.016)
	_check((npc._bowl == null or not npc._bowl.visible)
		and npc._parts.arm_r.rotation.x > -1.0,
		"makan siang tas kosong lapar menunggu tanpa mangkuk")
	p.hunger = 30.0
	npc._process(0.016)
	_check(npc._parts.arm_r.rotation.x > -0.4
		and (npc._bowl == null or not npc._bowl.visible),
		"makan siang tas kosong kenyang tangan istirahat")
	p.food = 1
	p.hunger = 68.0
	npc._process(0.016)
	_check(npc._bowl != null and npc._bowl.visible,
		"makan siang bekal positif mangkuk terlihat")
	p.activity = "sarapan"
	p.food = 0
	npc._process(0.016)
	_check(not npc._bowl.visible, "sarapan tas kosong tanpa mangkuk")
	p.activity = "makan"
	npc._process(0.016)
	_check(npc._bowl.visible, "label makan tetap suap walau tas kosong")
	npc.free()


## Gestur sapa dan jatah lewat play_gesture, prioritas jatah,
## batal saat yang disalip sudah diberi bekal, mayat diam.
func _gestures() -> void:
	var p := Person.new()
	p.person_id = 400
	p.job = "penjaga lumbung"
	p.pos = Vector2(2, 3)
	p.activity = "istirahat"
	p.food = 0
	p.hunger = 68.0
	var npc := Npc.new()
	root.add_child(npc)
	npc.bind_person(p, 888)
	npc.play_gesture("sapa", 0.9)
	npc._gesture_start = Time.get_ticks_msec() - 450
	npc._process(0.016)
	_check(npc._parts.arm_r.rotation.z > 1.8,
		"sapa mengangkat telapak di samping kepala")
	npc.play_gesture("terima", 1.9)
	npc.play_gesture("sapa", 0.9)
	npc.play_gesture("raih", 0.6)
	_check(npc._gesture_kind == "terima",
		"gestur jatah tidak ditimpa sapa atau raih")
	npc._gesture_start = Time.get_ticks_msec() - 400
	npc._process(0.016)
	_check(npc._parts.arm_r.rotation.x < -1.0
		and npc._parts.arm_l.rotation.x < -1.0
		and (npc._bowl == null or not npc._bowl.visible),
		"terima menahan dua tangan mangkuk belum muncul")
	npc._gesture_start = Time.get_ticks_msec() - 1500
	npc._process(0.016)
	_check(npc._bowl != null and npc._bowl.visible
		and npc._parts.arm_r.rotation.x < -1.6,
		"terima menyuap di akhir gestur")
	npc.play_gesture("ulur", 1.1)
	npc._gesture_start = Time.get_ticks_msec() - 400
	npc._process(0.016)
	_check(npc._parts.arm_r.rotation.x < -1.2 and not npc._bowl.visible,
		"ulur mengulurkan lengan mangkuk disembunyikan")
	npc.play_gesture("disalip", 1.4)
	npc._gesture_start = Time.get_ticks_msec() - 200
	npc._process(0.016)
	var reach_x: float = npc._parts.arm_r.rotation.x
	npc._gesture_start = Time.get_ticks_msec() - 1200
	npc._process(0.016)
	_check(reach_x < -1.0 and npc._parts.arm_r.rotation.x > -0.6
		and npc._parts.head.rotation.x > 0.2,
		"disalip menggapai lalu menarik tangan kosong")
	npc.play_gesture("disalip", 1.4)
	p.food = 1
	npc._process(0.016)
	_check(npc._gesture_kind == "",
		"disalip batal begitu diberi bekal")
	p.food = 0
	npc.play_gesture("raih", 0.6)
	npc._gesture_start = Time.get_ticks_msec() - 300
	npc._process(0.016)
	_check(npc._parts.arm_r.rotation.x < -1.0
		and npc._parts.arm_l.rotation.x < -1.0,
		"raih meraih barang yang diberi")
	npc.play_gesture("dekap", 0.7)
	npc._gesture_start = Time.get_ticks_msec() - 350
	npc._process(0.016)
	_check(npc._parts.arm_r.rotation.y < -0.5
		and npc._parts.arm_l.rotation.y > 0.5,
		"dekap mendekap tas saat diambil")
	npc.cancel_gesture()
	p.alive = false
	npc.play_gesture("sapa", 0.9)
	_check(npc._gesture_kind == "", "mayat tidak bereaksi gestur")
	p.alive = true
	npc.play_gesture("sapa", 0.01)
	npc._gesture_until = Time.get_ticks_msec() - 1
	npc._process(0.016)
	_check(npc._gesture_kind == "", "gestur kedaluwarsa sendiri")
	npc.free()


## Tanda tiga bulir hanya di topi penjaga, bukan pedagang.
func _grain_mark() -> void:
	var counts := {}
	for job in ["penjaga lumbung", "pedagang"]:
		var m := Carving.new()
		Wardrobe.hat(m, job, Color("3e6899"), Color("482c2a"), 1)
		# Bulir krem di sisi topi, dihitung per lajur z supaya
		# tiga bulir terpisah dari satu daun pedagang.
		var bands := [0, 0, 0]
		var red := 0
		for i in m._vertices.size():
			var v: Vector3 = m._vertices[i]
			var c: Color = m._colors[i]
			var rgb := Vector3(c.r, c.g, c.b)
			if v.x > 0.45 and v.y > 0.42 and rgb.distance_to(
					Vector3(1.0, 0.89, 0.68)) < 0.3:
				bands[0 if v.z < -0.04 else 2 if v.z > 0.08 else 1] += 1
			if v.x > 0.33 and v.y > 0.15 and v.y < 0.42 \
					and v.z > -0.16 and v.z < 0.10 \
					and rgb.distance_to(
						Vector3(0.48, 0.18, 0.16)) < 0.2:
				red += 1
		counts[job] = [bands, red]
	var keeper_bands: Array = counts["penjaga lumbung"][0]
	var trader_bands: Array = counts["pedagang"][0]
	_check(keeper_bands[0] > 0 and keeper_bands[1] > 0
		and keeper_bands[2] > 0
		and (trader_bands[0] == 0 or trader_bands[1] == 0)
		and counts["penjaga lumbung"][1] > 0
		and counts["pedagang"][1] == 0,
		"tiga bulir krem dan noda merah hanya topi penjaga")


func _tools() -> void:
	var player := Player.new()
	root.add_child(player)
	player.play_meal()
	player._physics_process(0.1)
	_check(player._bowl.visible and not player.is_working(), "makan cepat tanpa kunci gerak")
	player.start_work("kapak", Vector2(0, 2))
	player._animate_work(0.403)
	var axe := player._tools.kapak as Node3D
	_check(axe.visible and not player._bowl.visible
		and axe.to_global(Vector3(0, -0.828, 0)).z > 1.1,
		"mata kapak di depan pemain saat kontak, mangkuk hilang")
	player.stop_work()
	_check(not axe.visible and not player.is_working(), "alat tersimpan saat kerja usai")
	player.free()


func _beast() -> void:
	var beast := Creature.new()
	root.add_child(beast)
	beast.sim_minute = 540.0
	beast._process(0.25)
	_check(is_equal_approx(beast._angle, Creature.FIELD_ANGLE),
		"siluet baru tetap mengikuti jadwal ladang")
	_check(beast._legs.size() == 4 and beast._legs[0].get("mesh") == beast._legs[3].get("mesh"),
		"keempat kaki berbagi satu mesh")
	beast.free()
