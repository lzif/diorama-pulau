extends RefCounted
## Ladang, pesisir dan pelabuhan. Semua detail tetap pada induk model
## supaya penghancuran atau fade struktur ikut memengaruhi isinya.

const Geo = preload("res://scripts/geo.gd")
const Flora = preload("res://scripts/flora.gd")
const Paint = preload("res://scripts/island_mesh.gd")
const WOOD := Color("b97843")
const DARK := Color("714738")
const ROPE := Color("e3b465")
const TEAL := Color("297773")
const LINEN := Color("f6dfb4")
const RED := Color("c64e30")
var b


func _ground(root: Node3D, x: float, z: float) -> float:
	var p := root.transform * Vector3(x, 0, z)
	return b._ground_y(p.x, p.z)


func _bake(root: Node3D, paint: Paint) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = paint.mesh()
	root.add_child(mi)


func build_fields(center: Vector2, rot_y: float, village_tag: String = "A") -> void:
	var field := Node3D.new()
	field.position = Vector3(center.x, 0, center.y)
	field.rotation.y = rot_y
	b.add_child(field)
	b._register_occupied(center, 6.6, "ladang" + village_tag)
	var m := Paint.new()
	for i in 5:
		var x := -5.0 + float(i) * 2.5
		_bed(m, field, x)
	# Gandum emas dan labu masak berbeda antardesa, tetap empat
	# pengambilan RNG per tanaman supaya posisi hutan tidak bergeser.
	var crops := [[], []]
	for i in 5:
		for j in 20:
			var x: float = -5.0 + i * 2.5 + (-0.54 if j < 10 else 0.54) + b.rng.randf_range(-0.1, 0.1)
			var z: float = -3.3 + (j % 10) * 0.73 + b.rng.randf_range(-0.1, 0.1)
			var y := _ground(field, x, z)
			var s: float = b.rng.randf_range(0.84, 1.13)
			var basis := Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * s)
			var kind := int((i % 2 == 0) == (village_tag == "A"))
			crops[kind].append(Transform3D(basis, Vector3(x, y + 0.075, z)))
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Flora.crop(k == 1)
		mm.instance_count = crops[k].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, crops[k][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		field.add_child(mmi)
	_fence(field, m)
	_scarecrow(field)
	_bake(field, m)
	b._register_fadeable(field, Vector3(center.x,
		b._ground_y(center.x, center.y) + 0.5, center.y), Vector3(6.2, 1.0, 4.2))


func _bed(m: Paint, field: Node3D, x: float) -> void:
	var back: Array[Vector3] = []
	var soil := [Color("97603c"), Color("784432"), Color("956140"), Color("734532")]
	for row in 11:
		var front: Array[Vector3] = []
		var z := -3.8 + 0.76 * row
		for j in 5:
			var lx := x + (j - 2) * 0.58
			var ly := _ground(field, lx, z)
			var edge := row in [0, 10] or j in [0, 4]
			front.append(Vector3(lx, ly + (0.02 if edge else (0.07 if j == 2 else 0.135)), z))
		if row > 0:
			for j in 4:
				m.quad(back[j], front[j], front[j + 1], back[j + 1], soil[j])
		back = front


func _fence(field: Node3D, m: Paint) -> void:
	for z in [-4.1, 4.1]:
		var prev := Vector3.ZERO
		for i in 8:
			var x := -6.3 + float(i) * 1.8
			var y := _ground(field, x, z)
			var p := Vector3(x, y, z)
			var top := p + Vector3.UP * (0.9 if i % 7 else 1.12)
			m.rod(p - Vector3.UP * 0.13, top, 0.143, 0.126, DARK, 5)
			m.rod(top, top + Vector3.UP * 0.15, 0.135, 0.068, ROPE, 5)
			for height in [0.72, 0.35]:
				var nail: Vector3 = p + Vector3.UP * height + Vector3.BACK * signf(z) * 0.11
				if i > 0:
					var start := nail - p + prev
					var mid := start.lerp(nail, 0.5)
					var rail := Geo.box(field, mid, Vector3(nail.distance_to(start), 0.155, 0.10), WOOD)
					rail.rotation.z = atan2(p.y - prev.y, p.x - prev.x)
				m.rod(nail, nail + Vector3.BACK * signf(z) * 0.065, 0.035, 0.035, ROPE, 5)
			prev = p


func _scarecrow(field: Node3D) -> void:
	var doll := Node3D.new()
	doll.position = Vector3(5.6, _ground(field, 5.6, -3.4), -3.4)
	doll.rotation.y = -0.4
	field.add_child(doll)
	Geo.cyl(doll, Vector3.UP, 0.069, 2.2, DARK, Vector3.ZERO, 7)
	Geo.cyl(doll, Vector3.UP * 1.35, 0.46, 0.88, TEAL, Vector3.ZERO, 7, null, 0.28)
	Geo.box(doll, Vector3.UP * 1.65, Vector3(1.85, 0.10, 0.09), DARK)
	for side in [-1.0, 1.0]:
		Geo.cyl(doll, Vector3(0.45 * side, 1.63, 0), 0.19, 0.55, TEAL,
			Vector3(0, 0, PI * 0.5), 7)
		Geo.cyl(doll, Vector3(0.71 * side, 1.63, 0), 0.19, 0.10, LINEN,
			Vector3(0, 0, PI * 0.5), 7)
		Geo.sphere(doll, Vector3(0.115 * side, 2.04, 0.29), 0.043, DARK)
	Geo.sphere(doll, Vector3.UP * 2.01, 0.32, LINEN)
	Geo.cyl(doll, Vector3.UP * 1.79, 0.29, 0.15, RED)
	Geo.box(doll, Vector3(-0.22, 1.55, 0.35), Vector3(0.17, 0.53, 0.07),
		RED, Vector3(-0.19, 0, -0.45))
	Geo.cyl(doll, Vector3.UP * 2.21, 0.53, 0.09, ROPE)
	Geo.cyl(doll, Vector3.UP * 2.36, 0.32, 0.26, ROPE, Vector3.ZERO, 12, null, 0.22)
	Geo.cyl(doll, Vector3.UP * 2.29, 0.32, 0.06, DARK)
	var basket := Vector3(-5.8, _ground(field, -5.8, 3.4), 3.4)
	Geo.cyl(field, basket + Vector3.UP * 0.33, 0.38, 0.66, WOOD, Vector3.ZERO, 10, null, 0.48)
	for h in [0.14, 0.38, 0.63]:
		Geo.cyl(field, basket + Vector3.UP * h, 0.41 + h * 0.15, 0.05, ROPE, Vector3.ZERO, 10)
	for i in 3:
		var veg := basket + Vector3(0.2 * sin(2.1 * i), 0.69, 0.21 * cos(2.1 * i))
		Geo.sphere(field, veg, 0.22, Flora.FRUIT)
		Geo.cyl(field, veg + Vector3.UP * 0.23, 0.036, 0.13, TEAL, Vector3.ZERO, 5)


func build_dock() -> void:
	var dock := Node3D.new()
	b.add_child(dock)
	b._register_occupied(Vector2(3, 50), 3.6, "dermaga")
	var m := Paint.new()
	var prev_y := 0.0
	var posts := {}
	for i in 36:
		var z := 42.55 + float(i) * 0.45
		var y := maxf(b._ground_y(3.0, z) + 0.31, 1.245)
		if i > 0:
			y = clampf(y, prev_y - 0.082, prev_y + 0.015)
		prev_y = y
		var length := 3.24 + sin(i * 3.74) * 0.083
		var paint := WOOD.lerp(ROPE, 0.21 + 0.15 * sin(i * 2.17))
		Geo.box(dock, Vector3(3.0, y, z), Vector3(length, 0.22, 0.425), paint)
		for x in [1.56, 4.44]:
			if i % 6 != 1:
				m.rod(Vector3(x, y + 0.11, z), Vector3(x, y + 0.12, z), 0.043, 0.038, DARK, 5)
				continue
			var top := Vector3(x, y + 0.76, z)
			m.rod(Vector3(x, -0.65, z), top, 0.18, 0.15, DARK, 9)
			m.rod(top, top + Vector3.UP * 0.066, 0.162, 0.135, LINEN, 9)
			for h in [0.12, 0.17, 0.22]:
				m.rod(top - Vector3.UP * h, top - Vector3.UP * (h - 0.042), 0.17, 0.17, ROPE, 9)
			if posts.has(x) and (x < 3.0 or z < 54.0):
				_rope(m, posts[x], top - Vector3.UP * 0.16)
			posts[x] = top - Vector3.UP * 0.16
	Geo.collider_box(dock, Vector3(3.0, 1.2, 50.5), Vector3(3.2, 0.5, 16.0), 0.0)
	b._build_lamp(dock, Vector3(4.35, prev_y + 0.1, 57.2), true)
	b._register_occupied(Vector2(4.35, 57.2), 0.55, "lampu-dermaga")
	var boat := Node3D.new()
	boat.position = Vector3(7.6, 0.18, 55.5)
	boat.rotation.y = 0.35
	dock.add_child(boat)
	b._register_occupied(Vector2(7.6, 55.5), 2.6, "perahu")
	_boat(boat)
	_rope(m, posts[4.44], boat.transform * Vector3(-1.04, 0.93, 0.16))
	_bake(dock, m)


func _rope(m: Paint, start: Vector3, end: Vector3) -> void:
	var prev := start
	for i in range(1, 7):
		var t := i / 6.0
		var p := start.lerp(end, t) - Vector3.UP * sin(PI * t) * 0.29
		m.rod(prev, p, 0.038, 0.038, ROPE, 5)
		prev = p


func _hull(y: float, scale: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for p in [Vector2(0, -2.92), Vector2(0.69, -1.96), Vector2(1.04, -0.65),
			Vector2(1.04, 0.78), Vector2(0.74, 2.18), Vector2(-0.74, 2.18),
			Vector2(-1.04, 0.78), Vector2(-1.04, -0.65), Vector2(-0.69, -1.96)]:
		pts.append(Vector3(p.x * scale, y + pow(p.y, 2.0) * 0.04, p.y * scale))
	return pts


func _boat(boat: Node3D) -> void:
	var m := Paint.new()
	var keel := _hull(-0.48, 0.51)
	for band in [[0.18, 0.85, DARK], [0.63, 0.99, TEAL], [0.72, 1.0, ROPE],
			[0.86, 1.02, RED], [0.94, 1.06, DARK], [0.94, 0.92, ROPE], [0.65, 0.92, DARK]]:
		var rim := _hull(band[0], band[1])
		m.join(keel, rim, band[2])
		keel = rim
	m.cap(keel, WOOD)
	for z in [-1.18, 0.61, 1.5]:
		Geo.box(boat, Vector3(0, 0.92, z), Vector3(1.78, 0.13, 0.34), WOOD)
	m.rod(Vector3(0, 0.63, 0), Vector3(0, 4.55, 0), 0.105, 0.066, DARK, 8)
	m.rod(Vector3(-1.44, 1.41, 0), Vector3(1.43, 1.41, 0), 0.069, 0.069, DARK, 8)
	m.rod(Vector3.UP * 4.44, Vector3.UP * 4.59, 0.096, 0.083, ROPE, 8)
	m.rod(Vector3.UP * 4.31, Vector3(0, 1.22, -2.89), 0.022, 0.022, ROPE, 4)
	# Layar melengkung dan panji ekor walet, terlihat dari dua sisi.
	for i in 8:
		var lo := i / 8.0
		var hi := (i + 1) / 8.0
		var c := RED if i in [1, 6] else LINEN
		for side in [-1.0, 1.0]:
			m.quad(_sail(lo, side), _sail(hi, side), _sail(hi, -side), _sail(lo, -side), c)

	var center := Vector3(0.04, 4.31, 0)
	for j in [-1.0, 1.0]:
		var a: Vector3 = center + Vector3.UP * j * 0.19
		var tip := center + Vector3(1.05, j * 0.14, 0)
		var cut := center + Vector3(0.6, 0, 0)
		m.quad(a, tip, cut, center, RED)
		m.quad(center, cut, tip, a, RED)
	_bake(boat, m)


func _sail(t: float, side: float) -> Vector3:
	return Vector3(side * (1.31 - t * 1.24), 1.47 + t * 2.61, -0.1 - sin(t * PI) * 0.40)


func build_rocks_and_flowers() -> void:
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
	b._fill_multimesh(Flora.rock(), spots, 0.09, 0.54, 1.38)
	var plants: Array[Vector3] = []
	for p in spots:
		plants.append(Vector3(p.x + 0.43, b._ground_y(p.x + 0.43, p.z), p.z))
	b._fill_multimesh(Flora.bouquet(true), plants, 0.0, 0.68, 1.2)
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
	b._fill_multimesh(Flora.bouquet(), fspots, 0.0, 0.63, 1.05)
	for i in fspots.size():
		fspots[i] += Vector3(0.44, 0.0, 0.23)
		fspots[i].y = b._ground_y(fspots[i].x, fspots[i].z)
	b._fill_multimesh(Flora.bouquet(true), fspots, 0.0, 0.7, 1.13)
	_shoals()


## Karang di luar jangkauan daratan, kerikil dan kerang pasang di tepi.
func _shoals() -> void:
	var m := Paint.new()
	for i in 24:
		var angle := TAU * i / 24.0 + 0.08 * cos(i * 2.1)
		var d := Vector3(cos(angle), 0, sin(angle))
		if d.z > 0.95:
			continue
		var p := d * (56.0 + 3.1 * sin(i * 1.87))
		for j in 3:
			var height := 0.56 + 0.31 * sin(i * 1.013) + j * 0.22
			var at := p + Vector3(j * 0.93, 0, sin(j * 4.0))
			var base := m.ring(at - Vector3.UP * 0.24, height, height * 0.82, 6)
			var rim := m.ring(at + Vector3.UP * height, height * 0.5, height * 0.37, 6, 0.24)
			m.join(base, rim, Color("847d7f"))
			m.cap(rim, Color("bba597"))
		for j in 5:
			var a := d.rotated(Vector3.UP, j * 0.032)
			var at := a * (51.26 + cos(i * 2.4 + j) * 2.1)
			at.y = b._ground_y(at.x, at.z)
			m.rod(at - Vector3.UP * 0.09, at + Vector3.UP * 0.089, 0.19, 0.12,
				LINEN if j % 2 else Color("b97a59"), 5)
	_bake(b, m)
