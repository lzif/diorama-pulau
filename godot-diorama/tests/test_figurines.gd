extends SceneTree
## Uji struktur mesh single-surface, sendi pose dan prop aksi tanpa
## membutuhkan GPU. Bukti warna dan framing tetap lewat capture_views.

const Factory = preload("res://scripts/character_factory.gd")
const Npc = preload("res://scripts/npc.gd")
const Player = preload("res://scripts/player.gd")
const Person = preload("res://scripts/sim/person.gd")
const Creature = preload("res://scripts/creature.gd")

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
