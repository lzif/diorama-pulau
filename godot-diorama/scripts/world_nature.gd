extends RefCounted
## Ladang, dermaga, perahu, batu, dan bunga. Dipecah dari
## world_builder.gd supaya file produksi tidak membengkak.
## b adalah WorldBuilder pemilik footprint dan rng bersama.

const Geo = preload("res://scripts/geo.gd")
const WOOD = Color(0.52, 0.38, 0.25)
const WOOD_DARK = Color(0.40, 0.29, 0.19)

var b


func build_fields(center: Vector2, rot_y: float, village_tag: String = "A") -> void:
	var field = Node3D.new()
	field.position = Vector3(center.x, 0, center.y)
	field.rotation.y = rot_y
	b.add_child(field)
	b._register_occupied(center, 6.6, "ladang" + village_tag)
	var strip_colors: Array[Color] = [
		Color(0.90, 0.76, 0.38), Color(0.58, 0.78, 0.40),
		Color(0.82, 0.66, 0.42), Color(0.66, 0.82, 0.44),
	]
	# Strip ladang tersegmentasi mengikuti tinggi terrain di tiap segmen,
	# bukan papan datar besar yang melayang atau tenggelam di lereng.
	for i in 5:
		var lx = -5.0 + float(i) * 2.5
		for j in 6:
			var lz = -3.1 + float(j) * 1.25
			var wp = center + Vector2(lx, lz).rotated(-rot_y)
			Geo.box(field, Vector3(lx, b._ground_y(wp.x, wp.y) + 0.07, lz),
				Vector3(2.42, 0.16, 1.32), strip_colors[i % strip_colors.size()])
	# Tanaman kecil berbaris di atas strip.
	var crop_mesh = CylinderMesh.new()
	crop_mesh.top_radius = 0.03
	crop_mesh.bottom_radius = 0.28
	crop_mesh.height = 0.8
	crop_mesh.radial_segments = 7
	crop_mesh.material = Geo.mat(Color(0.48, 0.78, 0.30))
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = crop_mesh
	mm.instance_count = 100
	var n = 0
	for i in 5:
		for j in 20:
			var lx = -5.0 + float(i) * 2.5 + b.rng.randf_range(-0.85, 0.85)
			var lz = -3.3 + float(j % 10) * 0.72 + b.rng.randf_range(-0.2, 0.2)
			var wp = center + Vector2(lx, lz).rotated(-rot_y)
			var sc = b.rng.randf_range(0.8, 1.2)
			mm.set_instance_transform(n, Transform3D(
				Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * sc),
				Vector3(lx, b._ground_y(wp.x, wp.y) + 0.45, lz)))
			n += 1
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	field.add_child(mmi)
	# Pagar: tiang mengikuti tanah, palang tersegmentasi antar tiang.
	for side in [-4.1, 4.1]:
		var prev = Vector3.ZERO
		for i in 8:
			var lx = -6.3 + float(i) * 1.8
			var wp = center + Vector2(lx, side).rotated(-rot_y)
			var gy = b._ground_y(wp.x, wp.y)
			Geo.box(field, Vector3(lx, gy + 0.45, side),
				Vector3(0.16, 0.95, 0.16), WOOD_DARK)
			var top = Vector3(lx, gy + 0.72, side)
			if i > 0:
				var mid = (prev + top) * 0.5
				var length = prev.distance_to(top)
				var rail = Geo.box(field, mid, Vector3(length, 0.11, 0.11), WOOD)
				rail.rotation.z = atan2(top.y - prev.y, top.x - prev.x)
			prev = top


	# Orang-orangan sawah dan keranjang panen di tepi ladang.
	var sx = 5.6
	var sz = -3.4
	var swp = center + Vector2(sx, sz).rotated(-rot_y)
	var sy = b._ground_y(swp.x, swp.y)
	Geo.cyl(field, Vector3(sx, sy + 0.95, sz), 0.07, 1.9, WOOD_DARK,
		Vector3.ZERO, 7)
	Geo.box(field, Vector3(sx, sy + 1.45, sz), Vector3(1.25, 0.12, 0.12),
		WOOD_DARK)
	Geo.box(field, Vector3(sx, sy + 1.28, sz), Vector3(0.62, 0.85, 0.34),
		Color(0.36, 0.58, 0.66))
	Geo.cyl(field, Vector3(sx, sy + 1.92, sz), 0.46, 0.08,
		Color(0.88, 0.72, 0.42), Vector3.ZERO, 12)
	Geo.sphere(field, Vector3(sx, sy + 1.78, sz), 0.24,
		Color(0.94, 0.82, 0.62))
	Geo.cyl(field, Vector3(-5.8, b._ground_y(center.x - 5.8, center.y + 3.4) + 0.3, 3.4),
		0.42, 0.6, WOOD, Vector3.ZERO, 10)
	Geo.sphere(field, Vector3(-5.8, b._ground_y(center.x - 5.8, center.y + 3.4) + 0.68, 3.4),
		0.34, Color(0.94, 0.68, 0.30), Vector3(1, 0.75, 1))


	# Root ladang terdaftar seperti bangunan lain: hancur di sim,
	# strip dan tanaman view ikut hilang, bukan tinggal hamparan.
	b._register_fadeable(field, Vector3(center.x,
		b._ground_y(center.x, center.y) + 0.5, center.y),
		Vector3(6.2, 1.0, 4.2))

func build_dock() -> void:
	var dock = Node3D.new()
	b.add_child(dock)
	b._register_occupied(Vector2(3, 50), 3.6, "dermaga")
	# Papan dermaga menurun halus dari pantai ke laut, tiang sampai air.
	var prev_y = 0.0
	for i in 12:
		var z = 43.0 + float(i) * 1.35
		var ground = b._ground_y(3.0, z)
		var y = maxf(ground + 0.42, 1.05)
		if i > 0:
			y = clampf(y, prev_y - 0.22, prev_y + 0.05)
		prev_y = y
		Geo.box(dock, Vector3(3.0, y, z), Vector3(3.2, 0.22, 1.42), WOOD)
		if i % 2 == 0:
			for sx in [1.7, 4.3]:
				var leg_h = y + 0.9
				Geo.cyl(dock, Vector3(sx, y - leg_h * 0.5 + 0.1, z),
					0.16, leg_h, WOOD_DARK, Vector3.ZERO, 8)
	Geo.collider_box(dock, Vector3(3.0, 1.2, 50.5), Vector3(3.2, 0.5, 16.0), 0.0)
	b._build_lamp(dock, Vector3(4.35, prev_y + 0.1, 57.2), true)
	b._register_occupied(Vector2(4.35, 57.2), 0.55, "lampu-dermaga")
	# Perahu kecil tertambat di samping dermaga: lambung, dek, tiang,
	# layar, dan tali tambat ke tiang dermaga.
	var boat = Node3D.new()
	boat.position = Vector3(7.6, 0.18, 55.5)
	boat.rotation.y = 0.35
	dock.add_child(boat)
	b._register_occupied(Vector2(7.6, 55.5), 2.6, "perahu")
	Geo.prism(boat, Vector3(0, 1.05, 0), Vector3(2.1, 1.0, 5.4), WOOD_DARK,
		Vector3(PI, 0, 0), null, true)
	Geo.box(boat, Vector3(0, 1.08, 0), Vector3(1.85, 0.16, 4.9), WOOD)
	Geo.box(boat, Vector3(0, 1.32, -1.7), Vector3(1.5, 0.34, 0.9), WOOD_DARK)
	Geo.cyl(boat, Vector3(0, 2.9, 0.2), 0.09, 3.8, WOOD_DARK, Vector3.ZERO, 8)
	Geo.cyl(boat, Vector3(0.55, 1.95, 0.2), 0.06, 2.3, WOOD_DARK,
		Vector3(0, 0, PI * 0.5), 8)
	var sail = Geo.box(boat, Vector3(0.62, 3.05, 0.2), Vector3(0.07, 2.3, 1.9),
		Color(0.96, 0.92, 0.82), Vector3(0, 0, -0.10))
	sail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Geo.cyl(dock, Vector3(5.6, 1.05, 54.2), 0.045, 3.4, WOOD_DARK,
		Vector3(0, 0, PI * 0.5), 6)


func build_rocks_and_flowers() -> void:
	var rock_mesh = SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.6
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 5
	rock_mesh.material = Geo.mat(Color(0.62, 0.61, 0.59))
	var spots: Array[Vector3] = []
	var rock_tries = 0
	while spots.size() < 55 and rock_tries < 600:
		rock_tries += 1
		var ang = b.rng.randf() * TAU
		var rad = 18.0 + sqrt(b.rng.randf()) * 34.0
		var x = cos(ang) * rad
		var z = sin(ang) * rad
		var h = b._ground_y(x, z)
		if h > 0.35 and b._is_clear(Vector2(x, z), 2.1):
			var too_close = false
			for other in spots:
				if Vector2(x, z).distance_to(Vector2(other.x, other.z)) < 2.2:
					too_close = true
					break
			if not too_close:
				spots.append(Vector3(x, h - 0.25, z))
	# Batu besar jadi record data dunia seperti pohon.
	for i in spots.size():
		b._register_occupied(Vector2(spots[i].x, spots[i].z), 0.9,
			"batu" + str(i))
	b._fill_multimesh(rock_mesh, spots, 0.1, 0.45, 1.45)
	var moss_mesh = SphereMesh.new()
	moss_mesh.radius = 0.55
	moss_mesh.height = 1.1
	moss_mesh.radial_segments = 8
	moss_mesh.rings = 5
	moss_mesh.material = Geo.mat(Color(0.42, 0.70, 0.36))
	var moss_spots: Array[Vector3] = []
	for s in spots:
		moss_spots.append(s + Vector3(0.15, 0.42, -0.1))
	b._fill_multimesh(moss_mesh, moss_spots, 0.1, 0.45, 1.2)
	# Bunga warna-warni dekat desa dan jalan.
	var flower_mesh = SphereMesh.new()
	flower_mesh.radius = 0.14
	flower_mesh.height = 0.28
	flower_mesh.radial_segments = 7
	flower_mesh.rings = 4
	flower_mesh.material = Geo.mat(Color(0.96, 0.62, 0.72))
	var fspots: Array[Vector3] = []
	var flower_tries = 0
	while fspots.size() < 150 and flower_tries < 900:
		flower_tries += 1
		var center = Geo.VILLAGE_A if flower_tries % 2 == 0 else Geo.VILLAGE_B
		var ang = b.rng.randf() * TAU
		var rad = 5.5 + b.rng.randf() * 16.0
		var x = center.x + cos(ang) * rad
		var z = center.y + sin(ang) * rad
		var h = b._ground_y(x, z)
		if h > 0.8 and b._is_clear(Vector2(x, z), 0.35):
			fspots.append(Vector3(x, h, z))
	b._fill_multimesh(flower_mesh, fspots, 0.30, 0.65, 1.05)
	# Daun rendah di bawah tiap bunga, rumpun bukan manik tunggal.
	var leaf_mesh = SphereMesh.new()
	leaf_mesh.radius = 0.24
	leaf_mesh.height = 0.48
	leaf_mesh.radial_segments = 7
	leaf_mesh.rings = 4
	leaf_mesh.material = Geo.mat(Color(0.36, 0.68, 0.34))
	b._fill_multimesh(leaf_mesh, fspots, 0.12, 0.8, 1.3)
