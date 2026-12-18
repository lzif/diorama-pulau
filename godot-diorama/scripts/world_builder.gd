extends Node3D
## Membangun seluruh pulau dari kode: terrain, laut, hutan, dua desa
## campur medieval + magic + steampunk, ladang, jalan, dermaga.
const Geo = preload("res://scripts/geo.gd")
const WorldNature = preload("res://scripts/world_nature.gd")
const StaticBatcher = preload("res://scripts/static_batcher.gd")
const WorldData = preload("res://scripts/sim/world_data.gd")
const Decor = preload("res://scripts/world_decor.gd")
var rng := RandomNumberGenerator.new()
var lamp_lights: Array[OmniLight3D] = []
var lamp_mats: Array[StandardMaterial3D] = []
var rune_mats: Array[StandardMaterial3D] = []
var window_mats: Array[StandardMaterial3D] = []
var roofs: Array[Dictionary] = []  # {node, center, half} untuk fade kamera
var crystals: Array[Node3D] = []
var gears: Array[Dictionary] = []
var stalls: Array[Dictionary] = []  # {node, root, village, trays}
var smokes: Array[Dictionary] = []  # {node, kind, village}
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
const WALL_COLORS: Array[Color] = [
	Color(0.97, 0.91, 0.78), Color(0.95, 0.85, 0.70), Color(0.92, 0.88, 0.80),
	Color(0.94, 0.80, 0.66),
]
const ROOF_COLORS: Array[Color] = [
	Color(0.72, 0.38, 0.26), Color(0.82, 0.58, 0.28), Color(0.42, 0.52, 0.54),
	Color(0.64, 0.40, 0.28),
]
const WOOD := Color(0.52, 0.38, 0.25)
const WOOD_DARK := Color(0.40, 0.29, 0.19)
const BRASS := Color(0.78, 0.58, 0.28)
const COPPER := Color(0.72, 0.45, 0.30)
const IRON := Color(0.38, 0.40, 0.44)
const STONE := Color(0.66, 0.65, 0.62)
func build() -> Dictionary:
	rng.seed = 20261216
	if world_data == null:
		world_data = WorldData.new()
	_build_terrain()
	_build_sea()
	_build_village(Geo.VILLAGE_A, true)
	_build_village(Geo.VILLAGE_B, false)
	var nature = WorldNature.new()
	nature.b = self
	nature.build_fields(Vector2(-33, 12), 0.4, "A")
	nature.build_fields(Vector2(21, 31.5), -0.5, "B")
	nature.build_dock()
	_build_paths()
	_build_forest()
	nature.build_rocks_and_flowers()
	StaticBatcher.batch_world(self, roofs)
	_assign_structure_ids()
	_validate_layout()
	return {
		"player_spawn": Vector3(Geo.VILLAGE_A.x + 2.6, 0, Geo.VILLAGE_A.y + 3.4),
		"waypoints_a": waypoints_a,
		"waypoints_b": waypoints_b,
		"lamp_lights": lamp_lights,
		"lamp_mats": lamp_mats,
		"rune_mats": rune_mats,
		"window_mats": window_mats,
		"roofs": roofs,
		"crystals": crystals,
		"gears": gears,
		"stalls": stalls,
		"smokes": smokes,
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
	_build_terrain()
	for mi in _ground_meshes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).queue_free()
	_ground_meshes.clear()
	var specs = _ground_specs.duplicate()
	_ground_specs.clear()
	for spec in specs:
		if spec["type"] == "ribbon":
			_ribbon(spec["points"], spec["width"], spec["color"],
				spec["parent"])
		else:
			_plaza(spec["parent"], spec["center"], spec["radius"])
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
func _foundation(parent: Node3D, size: Vector2, top_y: float = 0.32) -> void:
	Geo.box(parent, Vector3(0, top_y - 0.95, 0),
		Vector3(size.x, 1.9, size.y), STONE.darkened(0.10))
func _build_terrain() -> void:
	var size := 150.0
	var steps := 110
	var step := size / float(steps)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var heights: Array[float] = []
	for iz in steps + 1:
		for ix in steps + 1:
			var x := -size * 0.5 + ix * step
			var z := -size * 0.5 + iz * step
			heights.append(_ground_y(x, z))
	var idx := func(ix: int, iz: int) -> int: return iz * (steps + 1) + ix
	for iz in steps:
		for ix in steps:
			var corners := [
				Vector2i(ix, iz), Vector2i(ix + 1, iz),
				Vector2i(ix, iz + 1), Vector2i(ix + 1, iz + 1),
			]
			var pts: Array[Vector3] = []
			for c in corners:
				var x: float = -size * 0.5 + c.x * step
				var z: float = -size * 0.5 + c.y * step
				pts.append(Vector3(x, heights[idx.call(c.x, c.y)], z))
			for tri in [[0, 2, 1], [1, 2, 3]]:
				var p0: Vector3 = pts[tri[0]]
				var p1: Vector3 = pts[tri[1]]
				var p2: Vector3 = pts[tri[2]]
				var n := (p1 - p0).cross(p2 - p0).normalized()
				for p in [p0, p1, p2]:
					verts.append(p)
					normals.append(n)
					colors.append(_terrain_color(p, n))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.set_meta("no_batch", true)
	mi.mesh = mesh
	add_child(mi)
	_terrain_mi = mi
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var height_shape := HeightMapShape3D.new()
	height_shape.map_width = steps + 1
	height_shape.map_depth = steps + 1
	var data := PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = heights[i]
	height_shape.map_data = data
	shape.shape = height_shape
	shape.scale = Vector3(step, 1.0, step)
	body.add_child(shape)
	add_child(body)
	_terrain_body = body
func _terrain_color(p: Vector3, n: Vector3) -> Color:
	var h := p.y
	var noise_v := 0.5 + 0.5 * sin(p.x * 0.55 + p.z * 0.42) * sin(p.x * 0.21 - p.z * 0.63)
	if h < 0.05:
		return Color(0.84, 0.76, 0.56).lerp(Color(0.30, 0.62, 0.60), clampf(-h / 3.2, 0.0, 1.0))
	if h < 1.05:
		return Color(0.92, 0.80, 0.56).lerp(Color(0.80, 0.68, 0.48), noise_v * 0.5)
	if n.y < 0.72 or h > 7.2:
		return Color(0.50, 0.49, 0.47).lerp(Color(0.64, 0.61, 0.56), noise_v * 0.4)
	var grass := Color(0.38, 0.62, 0.34).lerp(Color(0.52, 0.74, 0.38), noise_v)
	if h > 5.6:
		grass = grass.lerp(Color(0.72, 0.78, 0.50), 0.55)
	return grass
func _build_sea() -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 430.0
	mesh.bottom_radius = 430.0
	mesh.height = 0.12
	mesh.radial_segments = 48
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.44, 0.64, 0.90)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.32
	m.metallic = 0.05
	mesh.material = m
	mi.mesh = mesh
	mi.position.y = 0.08
	add_child(mi)
	var shallow := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 63.0
	ring.bottom_radius = 63.0
	ring.height = 0.06
	ring.radial_segments = 64
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.30, 0.78, 0.76, 0.42)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.25
	ring.material = sm
	shallow.mesh = ring
	shallow.position.y = 0.13
	shallow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shallow)
	var foam_spots: Array[Vector3] = []
	for i in 160:
		var ang = float(i) / 160.0 * TAU
		for rad in [52.0, 54.5, 57.0]:
			var x = cos(ang) * rad
			var z = sin(ang) * rad
			if absf(_ground_y(x, z) - 0.10) < 0.28 and i % 2 == 0:
				foam_spots.append(Vector3(x, 0.16, z))
				break
	var foam_mesh := BoxMesh.new()
	foam_mesh.size = Vector3(1.5, 0.05, 0.34)
	foam_mesh.material = Geo.mat(Color(0.97, 0.99, 0.98))
	if not foam_spots.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = foam_mesh
		mm.instance_count = foam_spots.size()
		for i in foam_spots.size():
			var p = foam_spots[i]
			mm.set_instance_transform(i, Transform3D(
				Basis(Vector3.UP, atan2(p.x, p.z) + PI / 2.0), p))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
func _build_paths() -> void:
	var a := Geo.VILLAGE_A
	var b := Geo.VILLAGE_B
	var main_road: Array[Vector2] = []
	for i in 61:
		var t := float(i) / 60.0
		var p := a.lerp(b, t)
		p.y += sin(t * PI) * 6.0 - 2.0
		main_road.append(p)
	_ribbon(main_road, 2.7, Color(0.70, 0.56, 0.38))
	var dock_road: Array[Vector2] = []
	for i in 41:
		var t := float(i) / 40.0
		dock_road.append(Vector2(lerpf(-4.0, 3.0, t), lerpf(2.0, 46.0, t)))
	_ribbon(dock_road, 2.4, Color(0.68, 0.54, 0.37))
func _ribbon(points: Array[Vector2], width: float, color: Color,
		parent: Node3D = null) -> void:
	_ground_specs.append({"type": "ribbon", "points": points.duplicate(),
		"width": width, "color": color,
		"parent": parent if parent != null else self})
	for p in points:
		path_points.append(p)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in points.size():
		var p := points[i]
		var ahead: Vector2 = points[mini(i + 1, points.size() - 1)]
		var behind: Vector2 = points[maxi(i - 1, 0)]
		var dir := (ahead - behind).normalized()
		var side := Vector2(-dir.y, dir.x) * width * 0.5
		var l := p + side
		var r := p - side
		left.append(Vector3(l.x, _ground_y(l.x, l.y) + 0.09, l.y))
		right.append(Vector3(r.x, _ground_y(r.x, r.y) + 0.09, r.y))
	for i in points.size() - 1:
		for tri in [[left[i], right[i], left[i + 1]],
				[right[i], right[i + 1], left[i + 1]]]:
			var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
			if n.y < 0.0:
				tri = [tri[0], tri[2], tri[1]]
				n = -n
			for v in tri:
				verts.append(v)
				normals.append(n)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	(parent if parent != null else self).add_child(mi)
	_ground_meshes.append(mi)

func _build_forest() -> void:
	var spots: Array[Vector3] = []
	var tries := 0
	while spots.size() < 110 and tries < 900:
		tries += 1
		var ang := rng.randf() * TAU
		var rad := sqrt(rng.randf()) * 49.0
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		var h := _ground_y(x, z)
		if h < 0.9 or h > 7.6:
			continue
		if not _is_clear(Vector2(x, z), 2.3):
			continue
		var too_close := false
		for s in spots:
			if Vector2(x, z).distance_to(Vector2(s.x, s.z)) < 2.6:
				too_close = true
				break
		if too_close:
			continue
		spots.append(Vector3(x, h, z))
	_tree_spots = spots.duplicate()
	for i in spots.size():
		_register_occupied(Vector2(spots[i].x, spots[i].z), 0.9,
			"pohon" + str(i))
	_multimesh(CylinderMesh.new(), spots, func() -> Dictionary:
		return {"r": 0.16, "h": 1.1, "y": 0.55, "color": WOOD_DARK})
	var pine: Array[Vector3] = []
	var round_tree: Array[Vector3] = []
	for s in spots:
		if rng.randf() < 0.55:
			pine.append(s)
		else:
			round_tree.append(s)
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.03
	cone_mesh.bottom_radius = 1.05
	cone_mesh.height = 2.6
	cone_mesh.radial_segments = 9
	cone_mesh.material = Geo.mat(Color(0.22, 0.52, 0.30))
	var pine_mm = _fill_multimesh(cone_mesh, pine, 2.2, 0.8, 1.3)
	if pine_mm != null:
		_tree_multimeshes.append({"mm": pine_mm, "spots": pine.duplicate()})
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = 1.05
	ball_mesh.height = 2.1
	ball_mesh.radial_segments = 10
	ball_mesh.rings = 6
	ball_mesh.material = Geo.mat(Color(0.38, 0.68, 0.32))
	var ball_mm = _fill_multimesh(ball_mesh, round_tree, 2.1, 0.8, 1.3)
	if ball_mm != null:
		_tree_multimeshes.append({"mm": ball_mm, "spots": round_tree.duplicate()})
	var bush_spots: Array[Vector3] = []
	var bush_tries := 0
	while bush_spots.size() < 110 and bush_tries < 700:
		bush_tries += 1
		var ang := rng.randf() * TAU
		var rad := sqrt(rng.randf()) * 50.0
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		var h := _ground_y(x, z)
		if h > 0.7 and _is_clear(Vector2(x, z), 0.8):
			bush_spots.append(Vector3(x, h, z))
	var top_mesh := SphereMesh.new()
	top_mesh.radius = 0.62
	top_mesh.height = 1.24
	top_mesh.radial_segments = 9
	top_mesh.rings = 5
	top_mesh.material = Geo.mat(Color(0.50, 0.78, 0.38))
	var top_spots: Array[Vector3] = []
	for s in spots:
		top_spots.append(s + Vector3(0.35, 0.75, -0.25))
	var top_mm = _fill_multimesh(top_mesh, top_spots, 2.15, 0.8, 1.25)
	if top_mm != null:
		_tree_multimeshes.append({"mm": top_mm,
			"spots": top_spots.duplicate(),
			"offset": Vector3(0.35, 0.75, -0.25)})
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.42
	bush_mesh.height = 0.84
	bush_mesh.radial_segments = 8
	bush_mesh.rings = 5
	bush_mesh.material = Geo.mat(Color(0.34, 0.62, 0.30))
	_fill_multimesh(bush_mesh, bush_spots, 0.32, 0.7, 1.5)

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
		_hidden_ids[building_id] = true
		best.visible = false
		# Bangunan hancur tidak menyisakan dinding tak terlihat,
		# termasuk collider yang anak parent, bukan anak root.
		var stack: Array = [best]
		if best_entry.get("collider") != null:
			stack.append(best_entry["collider"])
		while not stack.is_empty():
			var node = stack.pop_back()
			if node is CollisionShape3D:
				(node as CollisionShape3D).disabled = true
			if node is StaticBody3D:
				(node as StaticBody3D).collision_layer = 0
				(node as StaticBody3D).collision_mask = 0
			for child in node.get_children():
				stack.append(child)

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
					Transform3D(Basis().scaled(Vector3.ZERO),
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


func _multimesh(mesh: CylinderMesh, spots: Array[Vector3], _cfg: Callable) -> void:
	mesh.top_radius = 0.13
	mesh.bottom_radius = 0.19
	mesh.height = 1.15
	mesh.radial_segments = 7
	mesh.material = Geo.mat(WOOD_DARK)
	var trunk_mm = _fill_multimesh(mesh, spots, 0.55, 0.85, 1.45)
	if trunk_mm != null:
		_tree_multimeshes.append({"mm": trunk_mm, "spots": spots.duplicate()})

func _fill_multimesh(mesh: Mesh, spots: Array[Vector3], y_off: float,
		s_min: float, s_max: float) -> MultiMesh:
	if spots.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := rng.randf_range(s_min, s_max)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(basis, spots[i] + Vector3(0, y_off * s, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)
	return mm

# -------------------------------------------------------------------- desa
func _build_village(center: Vector2, temple_heavy: bool) -> void:
	var village := Node3D.new()
	add_child(village)
	var base_y := _ground_y(center.x, center.y)
	var waypoints: Array[Vector3] = []
	var tag := "A" if temple_heavy else "B"
	# Alun-alun mengikuti terrain, sumur atau pompa uap di tengah.
	_plaza(village, center, 4.8)
	_build_well(village, Vector3(center.x, base_y, center.y), tag)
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
		var house = _build_house(village,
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
	_build_temple(village, Vector3(tp.x, _ground_y(tp.x, tp.y), tp.y), temple_s)
	_register_occupied(tp, 4.3 * temple_s, "kuil" + tag)
	waypoints.append(Vector3(tp.x, _ground_y(tp.x, tp.y), tp.y + 5.6))
	var sp := center + shop_off
	var shop_s := 0.82 if temple_heavy else 1.05
	var shop_rot := atan2(center.x - sp.x, center.y - sp.y)
	_build_workshop(village, Vector3(sp.x, _ground_y(sp.x, sp.y), sp.y),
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
	_build_market_stall(village,
		Vector3(stall_a.x, _ground_y(stall_a.x, stall_a.y), stall_a.y), 0.8, tag)
	_register_occupied(stall_a, 1.8, "pasar" + tag + "1")
	_build_market_stall(village,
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
		_ribbon(trail, 1.15, Color(0.78, 0.66, 0.47), village)
	if temple_heavy:
		waypoints_a = waypoints
	else:
		waypoints_b = waypoints

## Cakram alun-alun berlapis ring yang mengikuti tinggi terrain,
## bukan cakram datar yang dipotong lereng.
func _plaza(parent: Node3D, center: Vector2, radius: float) -> void:
	_ground_specs.append({"type": "plaza", "parent": parent,
		"center": center, "radius": radius})
	var rings := 4
	var segs := 24
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var ring_pts: Array = []
	for ring in rings + 1:
		var pts: Array[Vector3] = []
		var r := radius * float(ring) / float(rings)
		for i in segs:
			var ang := float(i) / float(segs) * TAU
			var x := center.x + cos(ang) * r
			var z := center.y + sin(ang) * r
			pts.append(Vector3(x, _ground_y(x, z) + 0.08, z))
		ring_pts.append(pts)
	for ring in rings:
		for i in segs:
			var j := (i + 1) % segs
			var quad: Array = [ring_pts[ring][i], ring_pts[ring][j],
				ring_pts[ring + 1][i], ring_pts[ring + 1][j]]
			var cobble = [Color(0.82, 0.70, 0.52), Color(0.74, 0.62, 0.46),
				Color(0.86, 0.74, 0.56), Color(0.70, 0.64, 0.52)][(ring + i) % 4]
			for tri in [[quad[0], quad[2], quad[1]], [quad[1], quad[2], quad[3]]]:
				var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				if n.y < 0.0:
					tri = [tri[0], tri[2], tri[1]]
					n = -n
				for v in tri:
					verts.append(v)
					normals.append(n)
					colors.append(cobble)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	parent.add_child(mi)
	_ground_meshes.append(mi)

func _build_house(parent: Node3D, pos: Vector3, rot_y: float, s: float, idx: int = 0) -> Node3D:
	var house := Node3D.new()
	house.position = pos + Vector3(0, -0.08, 0)
	house.rotation.y = rot_y
	house.scale = Vector3.ONE * s
	parent.add_child(house)
	var wall: Color = WALL_COLORS[rng.randi_range(0, WALL_COLORS.size() - 1)]
	var roof_color: Color = ROOF_COLORS[rng.randi_range(0, ROOF_COLORS.size() - 1)]
	_foundation(house, Vector2(3.95, 3.35))
	Geo.box(house, Vector3(0, 1.25, 0), Vector3(3.6, 2.5, 3.0), wall)
	# Rangka kayu medieval.
	for sx in [-1.72, 1.72]:
		Geo.box(house, Vector3(sx, 1.25, 1.52), Vector3(0.18, 2.5, 0.1), WOOD_DARK)
	Geo.box(house, Vector3(0, 2.42, 1.52), Vector3(3.65, 0.2, 0.1), WOOD_DARK)
	Geo.box(house, Vector3(0, 0.35, 1.52), Vector3(3.65, 0.2, 0.1), WOOD_DARK)
	# Atap duduk menembus sedikit ke atas dinding, tidak coplanar,
	# overhang disengaja. Material opak, fade kamera per instance.
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = roof_color
	roof_mat.roughness = 1.0
	Geo.prism(house, Vector3(0, 2.38, 0), Vector3(4.3, 1.7, 3.7),
		roof_color, Vector3.ZERO, roof_mat)
	Decor.house_ridge(house, roof_color)
	# Pintu dan jendela menyala.
	Geo.box(house, Vector3(-0.7, 0.95, 1.53), Vector3(0.85, 1.9, 0.1), WOOD_DARK)
	var win_mat := Geo.emissive_mat(Color(1.0, 0.80, 0.45), 0.25)
	window_mats.append(win_mat)
	Geo.box(house, Vector3(0.85, 1.45, 1.53), Vector3(0.75, 0.75, 0.1),
		Color(1, 0.85, 0.5), Vector3.ZERO, win_mat)
	Geo.box(house, Vector3(0.85, 1.45, 1.58), Vector3(0.08, 0.75, 0.05), WOOD_DARK)
	Geo.box(house, Vector3(0.85, 1.45, 1.58), Vector3(0.75, 0.08, 0.05), WOOD_DARK)
	# Cerobong batu sebagian rumah, menembus lereng atap dekat bubungan
	# dengan collar batu di titik tembus supaya terlihat terhubung.
	if rng.randf() < 0.6:
		Geo.box(house, Vector3(0.78, 3.45, -0.5), Vector3(0.55, 2.1, 0.55), STONE)
		Geo.box(house, Vector3(0.78, 3.62, -0.5), Vector3(0.85, 0.28, 0.85),
			STONE.darkened(0.14), Vector3(0, 0, -0.66))
		Geo.box(house, Vector3(0.78, 4.56, -0.5), Vector3(0.72, 0.18, 0.72),
			STONE.darkened(0.08))
		_add_smoke(house, Vector3(0.78, 4.85, -0.5), 0.55, 7)
	# Kotak dan tong menempel dinding samping, di dalam footprint.
	Geo.box(house, Vector3(2.05, 0.42, 0.85), Vector3(0.72, 0.84, 0.72), WOOD)
	Geo.cyl(house, Vector3(2.05, 0.45, -0.25), 0.36, 0.9, WOOD_DARK, Vector3.ZERO, 10)
	Decor.house_trim(house, idx)
	var collider = Geo.collider_box(parent, pos + Vector3(0, 1.6 * s, 0),
		Vector3(3.9, 4.4, 3.3) * s, rot_y)
	_register_fadeable(house, pos + Vector3(0, 2.0 * s, 0),
		Vector3(2.6, 2.3, 2.3) * s, collider)
	return house

func _build_temple(parent: Node3D, pos: Vector3, s: float) -> void:
	var temple := Node3D.new()
	temple.position = pos + Vector3(0, -0.08, 0)
	temple.scale = Vector3.ONE * s
	parent.add_child(temple)
	_foundation(temple, Vector2(7.9, 6.9), 0.30)
	Geo.box(temple, Vector3(0, 0.3, 0), Vector3(7.5, 0.6, 6.5), STONE)
	Geo.box(temple, Vector3(0, 0.75, 0), Vector3(6.4, 0.35, 5.4), STONE.lightened(0.08))
	for sx in [-2.7, -0.9, 0.9, 2.7]:
		Geo.cyl(temple, Vector3(sx, 2.4, 2.2), 0.30, 3.2, Color(0.90, 0.86, 0.76), Vector3.ZERO, 10)
		Geo.cyl(temple, Vector3(sx, 2.4, -2.2), 0.30, 3.2, Color(0.90, 0.86, 0.76), Vector3.ZERO, 10)
	Geo.box(temple, Vector3(0, 2.2, -2.55), Vector3(6.2, 3.4, 0.5), Color(0.88, 0.82, 0.70))
	# Balok entablature menghubungkan kolom dan dinding ke atap.
	Geo.box(temple, Vector3(0, 3.82, 2.2), Vector3(6.6, 0.42, 0.8), STONE.lightened(0.05))
	Geo.box(temple, Vector3(0, 3.82, -2.2), Vector3(6.6, 0.42, 0.8), STONE.lightened(0.05))
	Geo.box(temple, Vector3(-2.95, 3.82, 0), Vector3(0.8, 0.42, 5.2), STONE.lightened(0.05))
	Geo.box(temple, Vector3(2.95, 3.82, 0), Vector3(0.8, 0.42, 5.2), STONE.lightened(0.05))
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.20, 0.52, 0.52)
	roof_mat.roughness = 0.85
	Geo.prism(temple, Vector3(0, 3.92, 0), Vector3(7.6, 2.0, 6.4),
		Color(0.20, 0.52, 0.52), Vector3.ZERO, roof_mat)
	# Batu rune menyala dan kristal melayang.
	var rune_mat := Geo.emissive_mat(Color(0.35, 0.95, 0.90), 1.8)
	rune_mats.append(rune_mat)
	for sx in [-3.4, 3.4]:
		Geo.box(temple, Vector3(sx, 1.5, 3.1), Vector3(0.8, 3.0, 0.55), STONE.darkened(0.12),
			Vector3(0, 0, sx * 0.02))
		for i in 3:
			Geo.box(temple, Vector3(sx, 0.9 + i * 0.85, 3.42), Vector3(0.34, 0.16, 0.06),
				Color(0.4, 1, 0.95), Vector3(0, 0, 0.5 if i % 2 == 0 else -0.5), rune_mat)
	var crystal := Node3D.new()
	crystal.position = Vector3(0, 3.1, 0.4)
	temple.add_child(crystal)
	var cm := SphereMesh.new()
	cm.radius = 0.55
	cm.height = 1.5
	cm.radial_segments = 6
	cm.rings = 3
	cm.material = rune_mat
	var cmi := MeshInstance3D.new()
	cmi.mesh = cm
	crystal.add_child(cmi)
	crystals.append(crystal)
	Decor.temple_silhouette(temple, rune_mat)
	Decor.temple_pole(temple, rune_mats)
	var collider = Geo.collider_box(parent, pos + Vector3(0, 2.4 * s, 0),
		Vector3(7.0, 5.6, 6.0) * s, 0.0)
	_register_fadeable(temple, pos + Vector3(0, 2.7 * s, 0),
		Vector3(4.1, 3.0, 3.5) * s, collider)

func _build_workshop(parent: Node3D, pos: Vector3, rot_y: float, s: float, village_tag: String = "A") -> void:
	var shop := Node3D.new()
	shop.position = pos + Vector3(0, -0.08, 0)
	shop.rotation.y = rot_y
	shop.scale = Vector3.ONE * s
	parent.add_child(shop)
	_foundation(shop, Vector2(6.0, 4.8))
	Geo.box(shop, Vector3(0, 1.7, 0), Vector3(5.6, 3.4, 4.4), Color(0.78, 0.62, 0.50))
	Geo.box(shop, Vector3(0, 0.5, 0), Vector3(5.8, 1.0, 4.6), Color(0.62, 0.48, 0.40))
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.45, 0.42, 0.46)
	roof_mat.roughness = 0.7
	roof_mat.metallic = 0.35
	Geo.prism(shop, Vector3(0, 3.28, 0), Vector3(6.3, 1.7, 5.1),
		Color(0.45, 0.42, 0.46), Vector3.ZERO, roof_mat)
	# Pintu bengkel lebar dan jendela.
	Geo.box(shop, Vector3(-1.2, 1.25, 2.23), Vector3(2.2, 2.5, 0.12), WOOD_DARK)
	var win_mat := Geo.emissive_mat(Color(1.0, 0.76, 0.40), 0.3)
	window_mats.append(win_mat)
	Geo.box(shop, Vector3(1.6, 2.1, 2.23), Vector3(1.5, 1.1, 0.12),
		Color(1, 0.8, 0.45), Vector3.ZERO, win_mat)
	# Cerobong uap tinggi, pipa kuningan, tangki, roda gigi.
	Geo.cyl(shop, Vector3(2.2, 4.6, -1.2), 0.42, 4.6, IRON, Vector3.ZERO, 12)
	Geo.cyl(shop, Vector3(2.2, 6.95, -1.2), 0.58, 0.35, COPPER, Vector3.ZERO, 12)
	_add_smoke(shop, Vector3(2.2, 7.3, -1.2), 1.15, 16, "bengkel", village_tag)
	Geo.cyl(shop, Vector3(0.4, 3.1, 2.45), 0.17, 3.6, BRASS,
		Vector3(0, 0, PI * 0.5), 10)
	Geo.cyl(shop, Vector3(-1.35, 2.2, 2.45), 0.17, 1.9, BRASS, Vector3.ZERO, 10)
	Geo.cyl(shop, Vector3(2.15, 2.2, 2.45), 0.17, 1.9, COPPER, Vector3.ZERO, 10)
	# Tangki menempel bengkel: alas, kaki, dan pipa penghubung ke dinding.
	Geo.box(shop, Vector3(3.6, 0.16, 0.6), Vector3(2.6, 0.32, 2.6), STONE.darkened(0.08))
	for lx in [2.85, 4.35]:
		for lz in [-0.15, 1.35]:
			Geo.box(shop, Vector3(lx, 0.55, lz), Vector3(0.22, 0.8, 0.22), IRON)
	Geo.cyl(shop, Vector3(3.6, 2.05, 0.6), 1.05, 3.1, COPPER, Vector3.ZERO, 16)
	Geo.cyl(shop, Vector3(3.6, 3.72, 0.6), 1.12, 0.3, BRASS, Vector3.ZERO, 16)
	Geo.cyl(shop, Vector3(2.95, 2.6, 0.6), 0.20, 1.5, BRASS,
		Vector3(0, 0, PI * 0.5), 10)
	Geo.cyl(shop, Vector3(2.95, 1.1, 0.6), 0.16, 1.5, COPPER,
		Vector3(0, 0, PI * 0.5), 10)
	# Poros menghubungkan roda gigi ke dinding bengkel.
	Geo.cyl(shop, Vector3(1.7, 1.5, 2.32), 0.16, 0.55, IRON,
		Vector3(PI * 0.5, 0, 0), 10)
	var gear := Node3D.new()
	gear.set_meta("no_batch", true)
	gear.position = Vector3(1.7, 1.5, 2.55)
	shop.add_child(gear)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.78
	torus.rings = 18
	torus.ring_segments = 8
	torus.material = Geo.mat(BRASS, 0.55)
	var gmi := MeshInstance3D.new()
	gmi.mesh = torus
	gear.add_child(gmi)
	for i in 6:
		var ang := float(i) / 6.0 * TAU
		Geo.box(gear, Vector3(cos(ang) * 0.82, sin(ang) * 0.82, 0),
			Vector3(0.26, 0.26, 0.2), BRASS, Vector3(0, 0, ang))
	StaticBatcher.batch_direct(gear)
	gears.append({"node": gear, "village": village_tag})
	Decor.workshop_silhouette(shop)
	Decor.workshop_pole(shop, lamp_mats)
	var collider = Geo.collider_box(parent, pos + Vector3(0, 2.4 * s, 0),
		Vector3(7.6, 5.8, 5.0) * s, rot_y)
	_register_fadeable(shop, pos + Vector3(0, 2.6 * s, 0),
		Vector3(4.2, 2.9, 3.0) * s, collider)

func _build_well(parent: Node3D, pos: Vector3, village_tag: String = "A") -> void:
	var well := Node3D.new()
	well.position = pos
	parent.add_child(well)
	pos = Vector3.ZERO
	parent = well
	Decor.well_top(parent)
	for sx in [-1.05, 1.05]:
		Geo.box(parent, pos + Vector3(sx, 1.5, 0), Vector3(0.16, 2.2, 0.16), WOOD_DARK)
	Geo.box(parent, pos + Vector3(0, 2.52, 0), Vector3(2.3, 0.16, 0.28), WOOD_DARK)
	Geo.prism(parent, pos + Vector3(0, 2.78, 0), Vector3(1.85, 0.48, 1.45), ROOF_COLORS[0])
	# Pompa uap kecil di samping sumur, terhubung pipa ke sumur.
	Geo.box(parent, pos + Vector3(1.75, 0.5, 0.6), Vector3(0.68, 1.0, 0.68), COPPER)
	Geo.cyl(parent, pos + Vector3(1.9, 1.75, 0.6), 0.16, 1.0, BRASS, Vector3.ZERO, 10)
	Geo.cyl(parent, pos + Vector3(1.35, 0.85, 0.35), 0.11, 1.15, BRASS,
		Vector3(0, 0.42, PI * 0.5), 8)
	_add_smoke(parent, pos + Vector3(1.9, 2.4, 0.6), 0.4, 6, "pompa", village_tag)
	var collider = Geo.collider_box(parent, Vector3(0.4, 1.1, 0.2),
		Vector3(3.4, 2.4, 2.4), 0.0)
	_register_fadeable(well, well.position + Vector3(0.4, 1.6, 0.2),
		Vector3(2.0, 1.9, 1.5), collider)

func _build_lamp(parent: Node3D, pos: Vector3, with_light: bool) -> void:
	var lamp := Node3D.new()
	lamp.position = pos
	parent.add_child(lamp)
	Geo.cyl(lamp, Vector3(0, 0.15, 0), 0.23, 0.30, STONE, Vector3.ZERO, 9)
	Geo.cyl(lamp, Vector3(0, 1.35, 0), 0.07, 2.7, WOOD_DARK, Vector3.ZERO, 8)
	Geo.box(lamp, Vector3(0, 2.52, 0), Vector3(0.38, 0.08, 0.38), IRON)
	Geo.box(lamp, Vector3(0, 2.94, 0), Vector3(0.38, 0.08, 0.38), IRON)
	for lx in [-0.15, 0.15]:
		for lz in [-0.15, 0.15]:
			Geo.box(lamp, Vector3(lx, 2.73, lz),
				Vector3(0.06, 0.42, 0.06), IRON)
	var lamp_mat := Geo.emissive_mat(Color(1.0, 0.72, 0.38), 0.4)
	lamp_mats.append(lamp_mat)
	Geo.box(lamp, Vector3(0, 2.73, 0), Vector3(0.20, 0.28, 0.20),
		Color(1, 0.78, 0.44), Vector3.ZERO, lamp_mat)
	Geo.cone(lamp, Vector3(0, 3.10, 0), 0.27, 0.30, IRON, 8)
	var pole_body := StaticBody3D.new()
	var pole_shape := CollisionShape3D.new()
	var pole_cyl := CylinderShape3D.new()
	pole_cyl.radius = 0.20
	pole_cyl.height = 2.7
	pole_shape.shape = pole_cyl
	pole_shape.position = Vector3(0, 1.35, 0)
	pole_body.add_child(pole_shape)
	lamp.add_child(pole_body)
	_register_fadeable(lamp, pos + Vector3(0, 1.6, 0),
		Vector3(0.45, 1.7, 0.45))
	if with_light:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 2.75, 0)
		light.light_color = Color(1.0, 0.68, 0.36)
		light.light_energy = 0.0
		light.omni_range = 7.5
		light.omni_attenuation = 1.1
		light.shadow_enabled = false
		lamp.add_child(light)
		lamp_lights.append(light)

func _build_market_stall(parent: Node3D, pos: Vector3, rot_y: float,
		village_tag: String = "A") -> void:
	var stall := Node3D.new()
	stall.position = pos
	stall.rotation.y = rot_y
	parent.add_child(stall)
	Geo.box(stall, Vector3(0, 0.75, 0), Vector3(2.6, 0.18, 1.5), WOOD)
	for sx in [-1.15, 1.15]:
		for sz in [-0.6, 0.6]:
			Geo.box(stall, Vector3(sx, 0.36, sz), Vector3(0.14, 0.72, 0.14), WOOD_DARK)
	for sx in [-1.2, 1.2]:
		for sz in [-0.65, 0.65]:
			Geo.box(stall, Vector3(sx, 1.15, sz), Vector3(0.14, 2.3, 0.14), WOOD_DARK)
	var canopy_color: Color = [Color(0.80, 0.36, 0.32), Color(0.30, 0.58, 0.66),
		Color(0.88, 0.68, 0.30)][rng.randi_range(0, 2)]
	Geo.box(stall, Vector3(0, 2.30, 0.65), Vector3(2.7, 0.14, 0.14), WOOD_DARK)
	Geo.box(stall, Vector3(0, 2.30, -0.65), Vector3(2.7, 0.14, 0.14), WOOD_DARK)
	Geo.box(stall, Vector3(0, 2.42, 0), Vector3(3.1, 0.12, 2.0), canopy_color,
		Vector3(0.10, 0, 0))
	Decor.stall_trim(stall, canopy_color, lamp_mats)
	var fruit = Decor.stall_fruit_node(3)
	stall.add_child(fruit)
	stalls.append({"node": fruit, "root": stall,
		"village": village_tag, "trays": 3})
	var collider = Geo.collider_box(parent, pos + Vector3(0, 1.1, 0),
		Vector3(2.8, 2.4, 1.8), rot_y)
	_register_fadeable(stall, pos + Vector3(0, 1.4, 0),
		Vector3(1.8, 1.5, 1.2), collider)

func _add_smoke(parent: Node3D, pos: Vector3, scale_v: float, amount: int,
		kind: String = "rumah", village_tag: String = "") -> void:
	var particles := CPUParticles3D.new()
	particles.position = pos
	particles.amount = amount
	particles.lifetime = 2.6
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.22 * scale_v
	particles.direction = Vector3(0.25, 1, 0.08)
	particles.spread = 14.0
	particles.initial_velocity_min = 0.9 * scale_v
	particles.initial_velocity_max = 1.5 * scale_v
	particles.gravity = Vector3(0, 0.55, 0)
	particles.scale_amount_min = 0.34 * scale_v
	particles.scale_amount_max = 0.72 * scale_v
	var puff := SphereMesh.new()
	puff.radius = 0.42
	puff.height = 0.84
	puff.radial_segments = 8
	puff.rings = 5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.96, 0.97, 0.26)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = m
	particles.mesh = puff
	parent.add_child(particles)
	smokes.append({"node": particles, "kind": kind,
		"village": village_tag})

# -------------------------------------------------------------- ladang dll
