extends Node3D
## Membangun seluruh pulau dari kode: terrain, laut, hutan, dua desa
## campur medieval + magic + steampunk, ladang, jalan, dermaga.
const Geo = preload("res://scripts/geo.gd")
const WorldNature = preload("res://scripts/world_nature.gd")
const StaticBatcher = preload("res://scripts/static_batcher.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")
const Decor = preload("res://scripts/world_decor.gd")
const Landscape = preload("res://scripts/landscape.gd")
var landscape := Landscape.new()
var rng := RandomNumberGenerator.new()
var lamp_lights: Array[OmniLight3D] = []
var lamp_mats: Array[StandardMaterial3D] = []
var rune_mats: Array[StandardMaterial3D] = []
var window_mats: Array[StandardMaterial3D] = []
var sea_mats: Array[ShaderMaterial] = []
var roofs: Array[Dictionary] = []  # {node, center, half} untuk fade kamera
var crystals: Array[Node3D] = []
var gears: Array[Dictionary] = []
var stalls: Array[Dictionary] = []  # {node, root, village, trays, canopy, plain, with_flag, roof}
var smokes: Array[Dictionary] = []  # {node, root, kind, village, building_id}
var wells: Array[Dictionary] = []  # {node, root, village, shimmer, pump_on}
var homes: Array[Dictionary] = []  # {building_id, root, village, pos, radius, window_mat, smoke}
var emissive_nodes: Array[MeshInstance3D] = []
var world_data: RefCounted = null
var _terrain_mi: MeshInstance3D
var _terrain_body: StaticBody3D
var _tree_spots: Array[Vector3] = []
var _tree_multimeshes: Array = []  # {mm, spots, offset}
var _hidden_trees: Dictionary = {}  # kunci posisi -> transform asli
var waypoints_a: Array[Vector3] = []
var waypoints_b: Array[Vector3] = []
var occupied: Array[Dictionary] = []
var path_points: Array[Vector2] = []
var _hidden_ids: Dictionary = {}
var _ground_specs: Array = []
var _ground_meshes: Array = []
const Architecture = preload("res://scripts/architecture.gd")
var architecture := Architecture.new()


func build() -> Dictionary:
	landscape.b = self
	architecture.b = self
	rng.seed = 20261216
	if world_data == null:
		world_data = WorldData.new()
	landscape._build_terrain()
	landscape._build_sea()
	_build_village(Geo.VILLAGE_A, true)
	_build_village(Geo.VILLAGE_B, false)
	var nature = WorldNature.new()
	nature.b = self
	nature.build_fields(Vector2(-33, 12), 0.4, "A")
	nature.build_fields(Vector2(21, 31.5), -0.5, "B")
	nature.build_dock()
	landscape._build_paths()
	landscape._build_forest()
	nature.build_rocks_and_flowers()
	StaticBatcher.batch_world(self, roofs)
	_assign_structure_ids()
	_collect_emissive_nodes(self)
	_validate_layout()
	return {
		"player_spawn": Vector3(Geo.VILLAGE_A.x + 2.6, 0, Geo.VILLAGE_A.y + 3.4),
		"waypoints_a": waypoints_a,
		"waypoints_b": waypoints_b,
		"lamp_lights": lamp_lights,
		"lamp_mats": lamp_mats,
		"rune_mats": rune_mats,
		"window_mats": window_mats,
		"sea_mats": sea_mats,
		"roofs": roofs,
		"crystals": crystals,
		"gears": gears,
		"stalls": stalls,
		"smokes": smokes,
		"wells": wells,
		"homes": homes,
		"emissive_nodes": emissive_nodes,
		"occupied": occupied,
	}


func _ground_y(x: float, z: float) -> float:
	if world_data != null:
		return world_data.height_at(x, z)
	return Geo.height_at(x, z)


func refresh_terrain() -> void:
	if _terrain_mi != null:
		_terrain_mi.queue_free()
		_terrain_mi = null
	if _terrain_body != null:
		_terrain_body.queue_free()
		_terrain_body = null
	landscape._build_terrain()
	for mi in _ground_meshes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).queue_free()
	_ground_meshes.clear()
	var specs = _ground_specs.duplicate()
	_ground_specs.clear()
	path_points.clear()
	for spec in specs:
		if spec["type"] == "ribbon":
			landscape._ribbon(spec["points"], spec["width"], spec["color"],
				spec["parent"])
		else:
			landscape._plaza(spec["parent"], spec["center"], spec["radius"])


func _register_occupied(pos: Vector2, radius: float, label: String) -> void:
	occupied.append({"pos": pos, "radius": radius, "name": label})


func _is_clear(pos: Vector2, radius: float) -> bool:
	for entry in occupied:
		var d: float = pos.distance_to(entry["pos"])
		if d < radius + float(entry["radius"]):
			return false
	for p in path_points:
		if pos.distance_to(p) < radius + 2.0:
			return false
	return true


func _validate_layout() -> void:
	var overlaps := 0
	for i in occupied.size():
		for j in range(i + 1, occupied.size()):
			var a: Dictionary = occupied[i]
			var b: Dictionary = occupied[j]
			var d: float = (a["pos"] as Vector2).distance_to(b["pos"])
			var need: float = float(a["radius"]) + float(b["radius"])
			if d < need:
				overlaps += 1
				print("LAYOUT OVERLAP: ", a["name"], " <-> ", b["name"],
					" jarak ", snappedf(d, 0.1), " perlu ", snappedf(need, 0.1))
	print("LAYOUT CHECK: ", occupied.size(), " footprint, ",
		overlaps, " overlap")


func _register_fadeable(root: Node3D, center: Vector3, half: Vector3,
		collider: StaticBody3D = null) -> void:
	var nodes: Array = []
	_collect_meshes(root, nodes)
	roofs.append({"nodes": nodes, "center": center, "half": half,
		"root": root, "collider": collider})


func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)


func _assign_structure_ids() -> void:
	for entry in roofs:
		var center: Vector3 = entry["center"]
		var best_id = -1
		var best_d = 2.5
		for i in occupied.size():
			var d = Vector2(center.x, center.z).distance_to(
				occupied[i]["pos"])
			if d < best_d:
				best_d = d
				best_id = i + 1
		entry["building_id"] = best_id
	# Kaitkan asap ke bangunan pemilik root-nya. Asap rumah tidak
	# punya tag desa saat dibuat, parent root adalah sumbernya.
	for smoke in smokes:
		for entry in roofs:
			if entry["root"] != smoke.get("root"):
				continue
			var bid := int(entry.get("building_id", -1))
			smoke["building_id"] = bid
			if bid > 0 and bid <= occupied.size():
				var label := String(occupied[bid - 1]["name"])
				for kind in ["rumah", "kuil", "bengkel", "pasar", "sumur"]:
					if label.begins_with(kind):
						smoke["village"] = "B" if label.substr(
							kind.length(),1) == "B" else "A"
						break
			break
	# Daftar rumah statis untuk sync_homes. Material jendela dan
	# emitter cerobong dititipkan architecture pada root rumah.
	homes.clear()
	for entry in roofs:
		var bid := int(entry.get("building_id", -1))
		if bid <= 0 or bid > occupied.size():
			continue
		var footprint: Dictionary = occupied[bid - 1]
		var label := String(footprint["name"])
		if not label.begins_with("rumah"):
			continue
		var root := entry["root"] as Node3D
		var smoke_node = root.get_meta("smoke_node") if root.has_meta("smoke_node") else null
		if smoke_node == null:
			for smoke in smokes:
				if smoke.get("root") == root and smoke["kind"] == "rumah":
					smoke_node = smoke["node"]
					break
		homes.append({
			"building_id": bid,
			"root": root,
			"village": "B" if label.substr(5,1) == "B" else "A",
			"pos": footprint["pos"],
			"radius": float(footprint["radius"]),
			"window_mat": root.get_meta("window_mat", null),
			"smoke": smoke_node,
			"occupied": false,
			"warm": false,
		})
	homes.sort_custom(func(a, b):
		return int(a["building_id"]) < int(b["building_id"]))
	# Sumur juga dikaitkan ke ID supaya view bisa cek kondisi record.
	for well in wells:
		for entry in roofs:
			if entry["root"] == well["root"]:
				well["building_id"] = int(entry.get("building_id", -1))
				break


## Node emissive kecil dan air sumur tidak ikut shadow pass.
## Daylight menjaga setting ini sesudah fade kamera tiap frame.
func _collect_emissive_nodes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mat: Material = mi.material_override
		if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mat = mi.mesh.surface_get_material(0)
		var no_shadow := mi.has_meta("no_shadow")
		if mat is StandardMaterial3D \
				and (mat as StandardMaterial3D).emission_enabled:
			no_shadow = true
		if mat is ShaderMaterial:
			var shader := (mat as ShaderMaterial).shader
			if shader != null and shader.resource_path in [
					"res://scripts/well_water.gdshader",
					"res://scripts/forge_flame.gdshader"]:
				no_shadow = true
		if no_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi not in emissive_nodes:
				emissive_nodes.append(mi)
	for child in node.get_children():
		_collect_emissive_nodes(child)

## Root view struktur statis untuk digoyang saat dihancurkan.


func structure_root(building_id: int) -> Node3D:
	for entry in roofs:
		if int(entry.get("building_id", -1)) == building_id:
			return entry["root"]
	return null


func hide_structure_by_id(building_id: int, pos: Vector2) -> void:
	if _hidden_ids.has(building_id):
		return
	var best: Node3D = null
	var best_entry: Dictionary = {}
	for entry in roofs:
		if int(entry.get("building_id", -1)) != building_id:
			continue
		best = entry["root"]
		best_entry = entry
		break
	if best == null:
		# tetap sekali per ID supaya tetangga aman.
		var best_d = 2.5
		for entry in roofs:
			if not (entry["root"] as Node3D).visible:
				continue
			var center: Vector3 = entry["center"]
			var d = pos.distance_to(Vector2(center.x, center.z))
			if d < best_d:
				best_d = d
				best = entry["root"]
				best_entry = entry
	if best != null:
		var saved := {"root": best, "visible": best.visible, "shapes": {}, "bodies": {}}
		_hidden_ids[building_id] = saved
		best.visible = false
		# Bangunan hancur tidak menyisakan dinding tak terlihat,
		# termasuk collider yang anak parent, bukan anak root.
		var stack: Array = [best]
		if best_entry.get("collider") != null:
			stack.append(best_entry["collider"])
		while not stack.is_empty():
			var node = stack.pop_back()
			if node is CollisionShape3D:
				if saved.shapes.has(node):
					continue
				saved.shapes[node] = node.disabled
				(node as CollisionShape3D).disabled = true
			if node is StaticBody3D:
				if saved.bodies.has(node):
					continue
				saved.bodies[node] = Vector2i(node.collision_layer, node.collision_mask)
				(node as StaticBody3D).collision_layer = 0
				(node as StaticBody3D).collision_mask = 0
			for child in node.get_children():
				stack.append(child)


## Collider desa bisa berada di luar root dan memakai lapisan berbeda.
func restore_structure_by_id(building_id: int) -> void:
	if not _hidden_ids.has(building_id):
		return
	var saved: Dictionary = _hidden_ids[building_id]
	saved.root.visible = saved.visible
	for shape in saved.shapes:
		shape.disabled = saved.shapes[shape]
	for body in saved.bodies:
		body.collision_layer = saved.bodies[body].x
		body.collision_mask = saved.bodies[body].y
	_hidden_ids.erase(building_id)


func hide_structure_at(pos: Vector2) -> void:
	hide_structure_by_id(-int(pos.x * 100.0) - int(pos.y), pos)

## Sembunyikan satu pohon multimesh dan simpan transform
## aslinya, supaya batal nebang bisa memulihkannya persis.
## Idempoten: sembunyi kedua tidak menimpa transform asli.


func hide_tree_at(pos: Vector2) -> void:
	var best = -1
	var best_d = 2.0
	for i in _tree_spots.size():
		var d = pos.distance_to(Vector2(_tree_spots[i].x, _tree_spots[i].z))
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return
	var target = _tree_spots[best]
	var key = "%0.2f,%0.2f" % [target.x, target.z]
	if _hidden_trees.has(key):
		return
	var saved: Array = []
	for entry in _tree_multimeshes:
		var spots: Array = entry["spots"]
		var offset: Vector3 = entry.get("offset", Vector3.ZERO)
		for i in spots.size():
			if ((spots[i] as Vector3) - offset).distance_to(target) < 0.01:
				var mm := entry["mm"] as MultiMesh
				saved.append({"mm": mm, "index": i,
					"transform": mm.get_instance_transform(i)})
				mm.set_instance_transform(i,
					Transform3D(Basis().scaled(Vector3.ONE * 0.0001),
						Vector3(0, -50, 0)))
	_hidden_trees[key] = saved


## Pulihkan pohon yang disembunyikan hide_tree_at. Dipakai
## saat nebang dibatalkan sebelum sim berkomitmen.


func restore_tree_at(pos: Vector2) -> void:
	var best_key := ""
	var best_d := 2.0
	for key in _hidden_trees:
		var parts := String(key).split(",")
		var d = pos.distance_to(Vector2(float(parts[0]), float(parts[1])))
		if d < best_d:
			best_d = d
			best_key = key
	if best_key == "":
		return
	for entry in _hidden_trees[best_key]:
		(entry["mm"] as MultiMesh).set_instance_transform(
			int(entry["index"]), entry["transform"])
	_hidden_trees.erase(best_key)


func _fill_multimesh(mesh: Mesh, spots: Array[Vector3], y_off: float,
		s_min: float, s_max: float) -> MultiMesh:
	return landscape._fill_multimesh(mesh, spots, y_off, s_min, s_max)


# -------------------------------------------------------------------- desa


func _build_village(center: Vector2, temple_heavy: bool) -> void:
	var village := Node3D.new()
	add_child(village)
	var base_y := _ground_y(center.x, center.y)
	var waypoints: Array[Vector3] = []
	var tag := "A" if temple_heavy else "B"
	# Alun-alun mengikuti terrain, sumur atau pompa uap di tengah.
	landscape._plaza(village, center, 4.8)
	architecture._build_well(village, Vector3(center.x, base_y, center.y), tag)
	_register_occupied(center, 2.6, "sumur" + tag)
	waypoints.append(Vector3(center.x + 3.6, base_y, center.y + 1.2))
	waypoints.append(Vector3(center.x - 3.4, base_y, center.y - 1.6))

	# Rumah di ring radius 11, jarak antar rumah sekitar 8,4 sehingga
	# atap tidak saling masuk. Menghadap alun-alun.
	for i in 8:
		var ang := deg_to_rad(20.0 + float(i) * 45.0)
		var p := center + Vector2(cos(ang), sin(ang)) * 11.0
		var rot := atan2(center.x - p.x, center.y - p.y)
		var s := rng.randf_range(0.92, 1.08)
		var house = architecture._build_house(village,
			Vector3(p.x, _ground_y(p.x, p.y), p.y), rot, s, i)
		Decor.garden(self, house, village, p, rot, i, center,
			_ground_y(p.x, p.y) - 0.08, s)
		_register_occupied(p, 2.9 * s, "rumah" + tag + str(i))
		var front := p + Vector2(sin(rot), cos(rot)) * 3.8
		waypoints.append(Vector3(front.x, _ground_y(front.x, front.y), front.y))

	# Kuil rune dan bengkel steampunk ada di kedua desa, beda ukuran,
	# ditaruh jauh dari ring rumah supaya footprint tidak tumpang tindih.
	var temple_off := Vector2(-18, -6) if temple_heavy else Vector2(13, -12)
	var shop_off := Vector2(13, 12) if temple_heavy else Vector2(-14, 12.5)
	var tp := center + temple_off
	var temple_s := 1.0 if temple_heavy else 0.82
	architecture._build_temple(village, Vector3(tp.x, _ground_y(tp.x, tp.y), tp.y), temple_s)
	_register_occupied(tp, 4.3 * temple_s, "kuil" + tag)
	waypoints.append(Vector3(tp.x, _ground_y(tp.x, tp.y), tp.y + 5.6))
	var sp := center + shop_off
	var shop_s := 0.82 if temple_heavy else 1.05
	var shop_rot := atan2(center.x - sp.x, center.y - sp.y)
	architecture._build_workshop(village, Vector3(sp.x, _ground_y(sp.x, sp.y), sp.y),
		shop_rot, shop_s, tag)
	_register_occupied(sp, 4.7 * shop_s, "bengkel" + tag)
	var shop_front := sp + Vector2(sin(shop_rot), cos(shop_rot)) * 5.6
	waypoints.append(Vector3(shop_front.x,
		_ground_y(shop_front.x, shop_front.y), shop_front.y))

	# Lampu jalan di tepi alun-alun dan pasar kecil di antara ring rumah.
	for off in [Vector2(-5.2, 0), Vector2(5.2, 0), Vector2(0, -5.2), Vector2(0, 5.2)]:
		var p: Vector2 = center + off
		_build_lamp(village, Vector3(p.x, _ground_y(p.x, p.y), p.y), true)
		_register_occupied(p, 0.55, "lampu" + tag)
	var stall_a := center + Vector2(-5.3, -4.9)
	var stall_b := center + Vector2(5.3, 4.9)
	architecture._build_market_stall(village,
		Vector3(stall_a.x, _ground_y(stall_a.x, stall_a.y), stall_a.y), 0.8, tag)
	_register_occupied(stall_a, 1.8, "pasar" + tag + "1")
	architecture._build_market_stall(village,
		Vector3(stall_b.x, _ground_y(stall_b.x, stall_b.y), stall_b.y), -2.4, tag)
	_register_occupied(stall_b, 1.8, "pasar" + tag + "2")
	waypoints.append(Vector3(stall_a.x + 1.6, base_y, stall_a.y + 1.8))
	waypoints.append(Vector3(stall_b.x - 1.6, base_y, stall_b.y - 1.8))

	# Jejak aus pendek plaza ke kuil, bengkel, dan lapak.
	for dest in [tp, sp, stall_a, stall_b]:
		var trail: Array[Vector2] = []
		for i in 13:
			var t = float(i) / 12.0
			var p = center.lerp(dest, 0.18 + t * 0.72)
			p += Vector2(sin(t * 9.0 + dest.x), cos(t * 7.0)) * 0.35
			trail.append(p)
		landscape._ribbon(trail, 1.15, Color(0.78, 0.66, 0.47), village)
	if temple_heavy:
		waypoints_a = waypoints
	else:
		waypoints_b = waypoints



func _build_lamp(parent: Node3D, pos: Vector3, lit: bool) -> void:
	architecture._build_lamp(parent, pos, lit)


func _foundation(parent: Node3D, size: Vector2, top_y: float = 0.32) -> void:
	Geo.box(parent, Vector3(0, top_y - 0.95, 0),
		Vector3(size.x, 1.9, size.y), Color("866f68"))
