extends RefCounted
## Pilih ID saat jari turun. Sinar berakhir di dinding atau tanah
## pertama. Warga, pohon MultiMesh, ladang dan makhluk tidak punya
## collider sendiri, jadi uji juga bentuknya sampai batas sinar ini.

const Decor = preload("res://scripts/world_decor.gd")


static func focus_point(m) -> Vector3:
	if m._sheet_open == "Lainnya":
		var npc := m._npc_nodes.get(m._lock_person_id) as Node3D
		if is_instance_valid(npc):
			return npc.global_position + Vector3.UP * 1.1
		if m._lock_kind == "makhluk":
			return m._creature.global_position + Vector3.UP * 4.0
		var b = m._sim.building_by_id(m._lock_building_id)
		if b != null:
			return Vector3(b.pos.x, m._world_data.height_at(b.pos.x, b.pos.y), b.pos.y)
	return m._player.global_position + Vector3.UP * 1.35


## Titik tanah di bawah jari untuk menggeser ghost Bangun.
static func ground_at(m, pos: Vector2) -> Vector2:
	var cam := m._camera_rig._camera as Camera3D
	var origin := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	var t := 0.0
	var low := 0.0
	for i in 24:
		var p := origin + dir * t
		var ground := maxf(0.16, m._world_data.height_at(p.x, p.z))
		if p.y <= ground or t > cam.far:
			# Perhalus potongan terakhir agar dua ujung mengikuti sentuhan.
			for j in 8:
				var mid := (low + t) * 0.5
				p = origin + dir * mid
				if p.y > maxf(0.16, m._world_data.height_at(p.x, p.z)):
					low = mid
				else:
					t = mid
			return Vector2(p.x, p.z)
		low = t
		t += maxf(0.4, (p.y - ground) * 0.7)
	var end := origin + dir * t
	return Vector2(end.x, end.z)


static func at(m, pos: Vector2) -> Dictionary:
	var cam := m._camera_rig._camera as Camera3D
	var origin := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	var space := cam.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * cam.far, 2)
	var hit := space.intersect_ray(query)
	var limit := cam.far
	var target := {}
	if not hit.is_empty():
		limit = origin.distance_to(hit.position)
		var id := _building_at_hit(m, hit)
		if id > 0:
			target = {"building_id": id}
	# Panji tinggi melampaui collider lapak. Hanya bidang kainnya
	# yang menerima ketukan, tanpa memperbesar dinding untuk kamera.
	for stall in m._world.stalls:
		if stall.canopy.mesh != stall.with_flag or not stall.root.is_visible_in_tree():
			continue
		var flag: Transform3D = stall.root.global_transform * Decor.MARKET_FLAG
		var local := flag.affine_inverse()
		var point = Plane(Vector3.BACK).intersects_ray(local * origin, local.basis * dir)
		if point == null or not Geometry2D.is_point_in_polygon(
				Vector2(point.x,point.y), PackedVector2Array(Decor.FLAG_OUTLINE)):
			continue
		var distance := origin.distance_to(flag * point)
		if distance < limit:
			limit = distance
			target = {"building_id": int(stall.roof.building_id)}
	if m._sim.creature_alive:
		# Kepala dan tempurung mengikuti putaran model.
		var local: Transform3D = m._creature.global_transform.affine_inverse()
		var start := local * origin
		var ray := local.basis * dir
		var shell := _box_distance(start, ray, Vector3(0, 4.4, 0), Vector3(6.2, 6.4, 8.6))
		var head := _box_distance(start, ray, Vector3(0, 5.8, 5.0), Vector3(3.0, 3.0, 3.4))
		if minf(head, shell) < limit:
			limit = minf(head, shell)
			target = {"creature": true}
	for b in m._sim.world.buildings:
		if b.kind not in ["pohon", "pohon-tanam"] or b.condition <= 0.0:
			continue
		var size := clampf(b.condition / 100.0, 0.25, 1.0)
		var base := Vector3(b.pos.x, m._world_data.height_at(b.pos.x, b.pos.y), b.pos.y)
		var d := _box_distance(origin, dir, base + Vector3.UP * 2.35 * size,
			Vector3(1.9, 2.6, 1.9) * size)
		d = minf(d, _box_distance(origin, dir, base + Vector3.UP * 0.7 * size,
			Vector3(0.56, 1.4, 0.56) * size))
		if d < limit:
			limit = d
			target = {"building_id": b.building_id}
	var best := INF
	for person in m._sim.persons:
		if not person.alive or person.person_id == m._sim.player_person_id:
			continue
		var node := m._npc_nodes.get(person.person_id) as Node3D
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var body := node.global_position + Vector3.UP * 1.1
		if cam.is_position_behind(body) or origin.distance_to(body) > limit + 0.4:
			continue
		# Toleransi jempol ikut ukuran figur. Pada kamera jauh
		# badan kecil tidak menutupi pilihan bangunan sekitarnya.
		var center := cam.unproject_position(body)
		var top := cam.unproject_position(body + Vector3.UP * 0.7)
		var bottom := cam.unproject_position(body - Vector3.UP * 0.7)
		var gap := Geometry2D.get_closest_point_to_segment(pos, top, bottom).distance_to(pos)
		if gap > clampf(center.distance_to(top), 9.0, 54.0):
			continue
		var d := center.distance_to(pos)
		if d >= best:
			continue
		# Toleransi tepi jari tidak boleh memilih warga di balik tembok.
		query.to = body
		if not space.intersect_ray(query).is_empty():
			continue
		best = d
		target = {"person_id": person.person_id}
	return target


static func _building_at_hit(m, hit: Dictionary) -> int:
	for entry in m._world.roofs:
		if entry.collider == hit.collider:
			return int(entry.building_id)
	for id in m._dynamic_nodes:
		if m._dynamic_nodes[id].is_ancestor_of(hit.collider):
			return int(id)
	if hit.collider == m._builder._terrain_body:
		for b in m._sim.world.buildings:
			if b.kind == "jalan" and b.condition > 0 and b.edge_distance(Vector2(hit.position.x, hit.position.z)) <= 0:
				return b.building_id
			if b.kind != "ladang" or b.condition <= 0.0:
				continue
			var field := m._builder.structure_root(b.building_id) as Node3D
			if field != null:
				var local := field.to_local(hit.position)
				if absf(local.x) <= 6.3 and absf(local.z) <= 4.1:
					return b.building_id
	return -1


static func _box_distance(origin: Vector3, dir: Vector3, center: Vector3,
		size: Vector3) -> float:
	var hit = AABB(center - size * 0.5, size).intersects_ray(origin, dir)
	return origin.distance_to(hit) if hit != null else INF
