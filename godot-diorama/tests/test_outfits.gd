extends SceneTree
## Verifikasi pada rig bergerak. Semua peralihan terjadi pada instance yang sama.

const Factory = preload("res://scripts/character_factory.gd")
const Player = preload("res://scripts/player.gd")
const Npc = preload("res://scripts/npc.gd")
const Person = preload("res://scripts/sim/person.gd")
const Outfit = Factory.Outfit
const JOBS := ["petani", "pendeta", "penggembala", "tukang kayu", "penjaga lumbung",
	"pedagang", "tukang bengkel", "kepala desa"]
var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", label)


func _pose(parts: Dictionary) -> Array:
	var pose := [parts.root.transform]
	for i in range(1, Factory.JOINTS.size()):
		var pivot: Node3D = parts[Factory.JOINTS[i]]
		pose.append([pivot, pivot.transform, parts.root.get_bone_pose(i)])
	return pose


# Vertex kepala pertama selalu potret. Topi dan rambut tambahan mengikuti potret.
func _face(arrays: Array) -> Array:
	var face := []
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var bone: int = arrays[Mesh.ARRAY_BONES][4 * i]
		if (bone == 2 and face.size() < 128) or bone == 7:
			face.append([arrays[Mesh.ARRAY_VERTEX][i], arrays[Mesh.ARRAY_COLOR][i]])
	return face


# Ambil vertex pada bagian depan dada dan panggul dalam koordinat sendi badan.
# Bandingkan detail yang sama sebelum dan sesudah kain dipasang.
func _details(arrays: Array) -> Array:
	var chest := {}
	var hips := {}
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		if arrays[Mesh.ARRAY_BONES][4 * i] != 1:
			continue
		var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		if v.z > 0.15 and absf(v.x) < 0.10 and v.y < 0.54:
			hips[v] = true
		if v.z > 0.15 and absf(v.x) > 0.12 and v.y > 0.86 and v.y < 1.0:
			chest[v] = true
	return [chest.keys(), hips.keys()]


func _cycle(actor, label: String) -> void:
	var parts: Dictionary = actor._parts
	var figure: MeshInstance3D = parts.figure
	var skeleton: Skeleton3D = parts.root
	var skin := figure.skin
	var pose := _pose(parts)
	var original := figure.mesh.surface_get_arrays(0)
	var face := _face(original)
	var variants := {}
	var details := {}
	_check(parts.outfit == Outfit.FULL and face.size() > 128, label + " kondisi awal")
	for state in [Outfit.WRAP, Outfit.LIFTED, Outfit.NUDE, Outfit.FULL]:
		var key := "%s %d " % [label, state]
		_check(actor.set_outfit(state) and parts.outfit == state, key + "ganti")
		_check(actor._parts.root == skeleton and skeleton.get_bone_count() == 8
			and figure == parts.figure and figure.skin == skin and _pose(parts) == pose,
			key + "rig dan pose")
		var mesh := figure.mesh
		var arrays := mesh.surface_get_arrays(0)
		var signature := hash(arrays[Mesh.ARRAY_VERTEX])
		variants[signature] = true
		details[state] = _details(arrays)
		_check(mesh.get_surface_count() == 1 and arrays[Mesh.ARRAY_INDEX].size() < 15000
			and _face(arrays) == face, key + "satu surface, <5000 segitiga, wajah sama")
		_check(actor.set_outfit(state) and figure.mesh == mesh, key + "idempoten")
		if actor is Player:
			_check(parts.lamp.visible == (state in [Outfit.FULL, Outfit.LIFTED])
				and actor._tools.kapak.visible and actor._tools.kapak.get_parent() == parts.arm_r,
				key + "lampu dan kapak")
	_check(variants.size() == 4 and figure.mesh.surface_get_arrays(0) == original,
		label + " empat mesh dan kembali persis")
	var chest: Array = details[Outfit.NUDE][0]
	var hips: Array = details[Outfit.NUDE][1]
	_check(chest.size() > 50 and details[Outfit.LIFTED][0] == chest
		and details[Outfit.WRAP][0] == chest and details[Outfit.FULL][0] != chest,
		label + " detail dada pada tiga state terbuka")
	_check(hips.size() > 40 and details[Outfit.LIFTED][1] == hips
		and details[Outfit.WRAP][1] != hips and details[Outfit.FULL][1] != hips,
		label + " detail panggul pada dua state terbuka")
	var last := figure.mesh
	_check(not actor.set_outfit(-1) and not actor.set_outfit(4)
		and parts.outfit == Outfit.FULL and last == figure.mesh, label + " indeks invalid")


# Ukur kepala asli dari delapan cincin wajah, tanpa rambut dan tudung.
func _proportions(parts: Dictionary, label: String) -> void:
	var arrays: Array = parts.figure.mesh.surface_get_arrays(0)
	var face := _face(arrays)
	var head: Node3D = parts.head
	var chin: float = (head.transform * face[0][0]).y
	var crown: float = (head.transform * face[127][0]).y
	var sole := INF
	var pose: Transform3D = parts.leg_l.transform * parts.figure.skin.get_bind_pose(5)
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		if arrays[Mesh.ARRAY_BONES][4 * i] == 5:
			var vertex: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			sole = minf(sole, (pose * vertex).y)
	var ratio := (crown - sole) / (crown - chin)
	_check(ratio >= 5.5 and ratio <= 6.0, "%s %.2f kepala" % [label, ratio])


func _actors(player: Player, id: int, npc_id: int, female: bool, label: String) -> void:
	player.set_face_identity(id)
	_check(player._parts.female == female, label + " bentuk pemain")
	_proportions(player._parts, label)
	player.start_work("kapak", Vector2(0, 2))
	player._animate_work(0.403)
	Factory.update_skin(player._parts)
	_cycle(player, label)
	for job in JOBS:
		var person := Person.new()
		person.person_id = npc_id
		person.job = job
		var npc := Npc.new()
		root.add_child(npc)
		npc.bind_person(person, 1234)
		Factory.animate_walk(npc._parts, 0.72, 0.8)
		Factory.update_skin(npc._parts)
		var rng_state: int = npc._rng.state
		_cycle(npc, label + " " + job)
		_check(npc._rng.state == rng_state, job + " RNG")
		npc.set_outfit(Outfit.WRAP)
		_check(player._parts.outfit == Outfit.FULL, job + " independen")
		person.job = "petani" if job != "petani" else "pendeta"
		npc._process(0.016)
		_check(npc._parts.outfit == Outfit.WRAP and npc._parts.female == player._parts.female,
			label + " " + job + " pindah profesi")
		npc.free()
	player.stop_work()


# Semua gaya rambut, termasuk yang menambah ikal di bawah topi profesi.
func _mesh_budget() -> void:
	for female in [true, false]:
		for style in 6:
			for job in JOBS + [""]:
				for state in Outfit.values():
					var m := Factory._carve(state, Color.WHITE, Color.RED, Color.BLACK,
						style, job, job == "", 4 if female else 9, female)
					_check(m._indices.size() < 15000, "batas segitiga %s %d %s %d" %
						[str(female), style, job, state])


func _run() -> void:
	var player := Player.new()
	root.add_child(player)
	if not Factory.ADULT:
		_check(not player.set_outfit(Outfit.NUDE), "chibi tetap berpakaian")
	else:
		_mesh_budget()
		_actors(player, 1, 103, false, "pemain awal")
		_actors(player, 4, 104, true, "cewek")
		_actors(player, 9, 109, false, "cowok")
	player.free()
	print("OUTFITS %d PASS %d FAIL" % [passed, failed])
	quit(1 if failed else 0)
