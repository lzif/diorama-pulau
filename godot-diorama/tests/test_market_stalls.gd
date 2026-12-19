extends SceneTree
## Panji harga, baki persediaan dan sasaran sentuh di empat lapak asli.

const Decor = preload("res://scripts/world_decor.gd")
const WorldSync = preload("res://scripts/world_sync.gd")
const WorldPick = preload("res://scripts/world_pick.gd")
const Geo = preload("res://scripts/geo.gd")
const Ui = preload("res://tests/ui_tools.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
		print("PASS ", label)
	else:
		_failed += 1
		print("FAIL ", label)


func _run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	var sim = game._sim
	sim.onboarding_stage = 99
	game._update_onboarding(sim.player())
	for npc in game._npc_nodes.values():
		npc.hide()
	_check_offers(game._world, sim)
	_check_meshes(game._world, sim)
	await _check_touch(game)
	await Ui.release_scene(game)
	print("MARKET STALLS   %d PASS   %d FAIL" % [_passed, _failed])
	quit(1 if _failed else 0)


func _check_offers(world: Dictionary, sim) -> void:
	_check(world.stalls.size() == 4, "Dua lapak per desa")
	sim.player().food = 0
	for village in ["A", "B"]:
		sim.field_by_village = {"A":60.0, "B":60.0}
		sim.tension_village = village
		for row in [[34.99,6.0,false,true], [35.0,6.0,false,false],
				[35.0,6.0,true,true], [35.0,5.99,true,false],
				[118.0,6.0,true,true], [118.01,6.0,true,false],
				[0.0,6.0,false,true]]:
			sim.field_by_village[village] = row[0]
			sim.wood_by_village[village] = row[1]
			sim.tension_food = row[2]
			WorldSync.sync_stalls(world, sim)
			var ok := true
			for stall in world.stalls:
				var active: bool = stall.village == village and row[3]
				ok = ok and stall.canopy.mesh == (stall.with_flag if active else stall.plain)
				if stall.village == village and row[0] == 0.0:
					ok = ok and stall.node.mesh == null and not stall.node.visible
			_check(ok, "Desa %s pangan %.2f kayu %.2f krisis %s panji %s" % [
				village,row[0],row[1],row[2],row[3]])


func _check_meshes(world: Dictionary, sim) -> void:
	var stall = world.stalls.front()
	var canopy := stall.canopy as MeshInstance3D
	var premium := stall.with_flag as Mesh
	var fruit := Decor.stall_fruit_mesh(2)
	var stable := true
	var fade := true
	for i in 100:
		sim.field_by_village[stall.village] = 34.0 if i%2 else 35.0
		WorldSync.sync_stalls(world, sim)
		stable = stable and stall.canopy == canopy and stall.node.mesh == fruit \
			and canopy.mesh == (premium if i%2 else stall.plain)
		var roof: Dictionary = stall.roof
		var y: float = stall.root.global_position.y
		var top: float = roof.center.y + roof.half.y - y
		fade = fade and absf(roof.center.y - roof.half.y - y + 0.1) < 0.001 \
			and top > canopy.mesh.get_aabb().end.y and (i%2 == 1 or top < 3.23)
	_check(stable, "Seratus ganti harga memakai ulang mesh, dua baki tetap")
	_check(fade, "Kotak fade mengikuti puncak panji, dasar tetap")
	_check(stall.roof.nodes.size() == 3 and premium.get_surface_count() == 1 \
		and premium.surface_get_material(0) == stall.plain.surface_get_material(0),
		"Tiga mesh lapak, satu permukaan per tenda, material bersama")
	var arrays := premium.surface_get_arrays(0)
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var local := Decor.MARKET_FLAG.affine_inverse()
	var front := false
	var back := false
	for i in xyz.size():
		if xyz[i].y < 3.3 or not colors[i].is_equal_approx(Decor.CREAM):
			continue
		var p := local * xyz[i]
		front = front or p.z > 0.07
		back = back or p.z < -0.07
	_check(front and back, "Bulir krem timbul pada kedua muka panji")


func _pick(game, flag: Transform3D, at: Vector3, distance := 4.0) -> int:
	var cam := game._camera_rig._camera as Camera3D
	var point := flag * at
	cam.global_position = point + flag.basis.z * distance
	cam.look_at(point)
	return int(WorldPick.at(game, cam.unproject_position(point)).get("building_id",-1))


func _check_touch(game) -> void:
	var world: Dictionary = game._world
	var sim = game._sim
	var stall = world.stalls.front()
	var id: int = stall.roof.building_id
	var flag: Transform3D = stall.root.global_transform * Decor.MARKET_FLAG
	var village: String = stall.village
	sim.field_by_village[village] = 40.0
	WorldSync.sync_stalls(world, sim)
	_check(_pick(game,flag,Vector3.ZERO) != id, "Tanpa panji, ruang atas tenda bebas")
	sim.field_by_village[village] = 24.0
	WorldSync.sync_stalls(world, sim)
	_check(_pick(game,flag,Vector3.ZERO) == id and _pick(game,flag,Vector3.ZERO,-4.0) == id,
		"Ketuk kedua sisi panji memilih lapak yang sama")
	_check(_pick(game,flag,Vector3(0.61,-0.70,0)) != id,
		"Sudut kosong di samping ujung kain tidak mengambil ketukan")
	var point: Vector2 = game._camera_rig._camera.unproject_position(flag.origin)
	Ui.touch(root,point,true)
	Ui.touch(root,point,false)
	_check(game._lock_kind == "pasar" and game._lock_building_id == id
		and game._last_previews["jual-pangan"].building_id == id,
		"Sentuhan pada panji mengikat harga ke lapak itu")
	game._hud._close_sheet()
	var wall := Geo.collider_box(game,flag.origin + flag.basis.z*1.5,Vector3.ONE)
	await physics_frame
	await process_frame
	_check(_pick(game,flag,Vector3.ZERO) != id, "Panji di balik dinding tidak terpilih")
	wall.free()
	game._builder.hide_structure_by_id(id, sim.building_by_id(id).pos)
	WorldSync.sync_stalls(world, sim)
	_check(not stall.root.visible and stall.canopy.mesh == stall.plain \
		and world.stalls[1].canopy.mesh == world.stalls[1].with_flag,
		"Lapak roboh menurunkan panji tanpa memengaruhi tetangga")
