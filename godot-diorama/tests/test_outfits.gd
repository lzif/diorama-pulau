extends SceneTree
## Verifikasi pada rig bergerak. Semua peralihan terjadi pada instance yang sama.

const Factory = preload("res://scripts/character_factory.gd")
const Player = preload("res://scripts/player.gd")
const Npc = preload("res://scripts/npc.gd")
const Person = preload("res://scripts/sim/person.gd")
const Outfit = Factory.Outfit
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


func _cycle(actor, label: String) -> void:
	var parts: Dictionary = actor._parts
	var figure: MeshInstance3D = parts.figure
	var skeleton: Skeleton3D = parts.root
	var skin := figure.skin
	var pose := _pose(parts)
	var original := figure.mesh.surface_get_arrays(0)
	var face := _face(original)
	var variants := {}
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
		_check(mesh.get_surface_count() == 1 and arrays[Mesh.ARRAY_INDEX].size() < 15000
			and _face(arrays) == face, key + "satu surface, <5000 segitiga, wajah sama")
		_check(actor.set_outfit(state) and figure.mesh == mesh, key + "idempoten")
		if actor is Player:
			_check(parts.lamp.visible == (state in [Outfit.FULL, Outfit.LIFTED])
				and actor._tools.kapak.visible and actor._tools.kapak.get_parent() == parts.arm_r,
				key + "lampu dan kapak")
	_check(variants.size() == 4 and figure.mesh.surface_get_arrays(0) == original,
		label + " empat mesh dan kembali persis")
	var last := figure.mesh
	_check(not actor.set_outfit(-1) and not actor.set_outfit(4)
		and parts.outfit == Outfit.FULL and last == figure.mesh, label + " indeks invalid")


func _run() -> void:
	var player := Player.new()
	root.add_child(player)
	if not Factory.ADULT:
		_check(not player.set_outfit(Outfit.NUDE), "chibi tetap berpakaian")
	else:
		player.start_work("kapak", Vector2(0, 2))
		player._animate_work(0.403)
		Factory.update_skin(player._parts)
		_cycle(player, "pemain")
		for job in ["petani", "pendeta", "penggembala", "tukang kayu", "penjaga lumbung",
				"pedagang", "tukang bengkel", "kepala desa"]:
			var person := Person.new()
			person.person_id = 103
			person.job = job
			var npc := Npc.new()
			root.add_child(npc)
			npc.bind_person(person, 1234)
			Factory.animate_walk(npc._parts, 0.72, 0.8)
			Factory.update_skin(npc._parts)
			var rng_state: int = npc._rng.state
			_cycle(npc, job)
			_check(npc._rng.state == rng_state, job + " RNG")
			npc.set_outfit(Outfit.WRAP)
			_check(player._parts.outfit == Outfit.FULL, job + " independen")
			person.job = "petani" if job != "petani" else "pendeta"
			npc._process(0.016)
			_check(npc._parts.outfit == Outfit.WRAP, job + " pindah profesi")
			npc.free()
	player.free()
	print("OUTFITS %d PASS %d FAIL" % [passed, failed])
	quit(1 if failed else 0)
