extends RefCounted
## Permukaan setapak menyatu hingga batas ruas. Dek dan badan fisika
## memakai profil yang sama, termasuk setelah diputar seperempat putaran.
const Geo = preload("res://scripts/geo.gd")
const Timber = preload("res://scripts/timber.gd")
const World = preload("res://scripts/sim/world_data.gd")


static func road(m: Timber, mask: int, center: Vector2, world) -> void:
	# Sambungkan dua lengan berurutan dengan sudut dalam serong.
	var rim := PackedVector2Array()
	for i in 4:
		var d: Vector2 = World.DIRECTIONS[i]
		var n: Vector2 = World.DIRECTIONS[(i + 1) % 4]
		var open := (mask & (1 << i)) != 0
		var bend := (mask & (1 << ((i + 1) % 4))) != 0
		if open:
			rim.append(d - n * 0.69)
			rim.append(d + n * 0.69)
		else:
			rim.append(d * 0.71 - n * 0.32)
			rim.append(d * 0.71 + n * 0.32)
		if open and bend:
			rim.append(d * 0.78 + n * 0.69)
			rim.append(d * 0.69 + n * 0.78)
		elif open:
			rim.append(d * 0.34 + n * 0.71)
		elif bend:
			rim.append(d * 0.71 + n * 0.34)
	var base: float = world.height_at(center.x, center.y)
	for i in rim.size():
		var a := rim[i - 1]
		var b := rim[i]
		var end := absf(a.x + b.x) == 2 or absf(a.y + b.y) == 2
		# Pertahankan lebar penuh pada potongan yang menyambung.
		var inset_a := a - a.sign() * Vector2(0 if absf(a.x) == 1 else 0.065, 0 if absf(a.y) == 1 else 0.065)
		var inset_b := b - b.sign() * Vector2(0 if absf(b.x) == 1 else 0.065, 0 if absf(b.y) == 1 else 0.065)
		var u := _point(world, center, inset_a, base, 0.077)
		var v := _point(world, center, inset_b, base, 0.077)
		m.face([Vector3.UP * 0.081, v, u], Color("d79a58"))
		if not end:
			m.face([u, v, _point(world, center, b, base, 0.034),
				_point(world, center, a, base, 0.034)], Color("99613c"))
	var angle := 0.91 * center.x + 0.21 * center.y
	for i in 5:
		var p := Vector2.from_angle(angle + i * 1.38) * (0.41 if i > 0 else 0.05)
		m.post(_point(world, center, p, base, 0.087), 0.09 if i > 0 else 0.16,
			0.021, Color("f1c884") if i % 2 else Color("e5ae71"), 6)


static func _point(world, center: Vector2, p: Vector2, base: float, lift: float) -> Vector3:
	var h: float = world.height_at(center.x + p.x, center.y + p.y)
	return Vector3(p.x, h - base + lift, p.y)


static func bridge(m: Timber) -> void:
	for i in 18:
		var x := (i - 8.5) / 3.0
		m.board(Vector3(x, -0.08, 0), Vector3(0.326, 0.16, 2),
			[Color("ce874c"), Color("de9d59"), Color("d99250")][i % 3], Basis.IDENTITY, 0.018)
		for side in [-0.68, 0.68]:
			m.post(Vector3(x, 0, side), 0.026, 0.012, Color("614036"), 6)
	for side in [-0.89, 0.89]:
		m.board(Vector3(0, -0.23, side), Vector3(6, 0.2, 0.17), Color("64352d"))
		m.board(Vector3(0, 0.64, side), Vector3(5.88, 0.115, 0.12), Color("a4442d"))
		for x in [-2.8, -0.95, 0.95, 2.8]:
			var p := Vector3(x, 0, side)
			m.post(p - Vector3.UP * 0.42, 0.103, 2.5, Color("743d31"))
			m.post(p + Vector3.UP * 0.78, 0.125, 0.12, Color("efb75b"))
			m.post(p + Vector3.UP * 0.88, 0.135, 0.09, Color("20797d"))


static func fit_bridge(node: Node3D, world, center: Vector2, turns: int, preview := false) -> void:
	var ends: Vector2 = world.deck_ends(center, turns)
	if preview:
		ends = ends.max(Vector2.ONE * 0.38)
	node.position.y = (ends.x + ends.y) * 0.5
	var slope := (ends.y - ends.x) / 6.0
	var mesh := node.get_child(0) as MeshInstance3D
	mesh.basis.x.y = slope
	if preview:
		return
	var deck := Geo.collider_box(node, Vector3(0, -0.1, 0), Vector3(6 * sqrt(1 + slope * slope), 0.2, 2))
	deck.rotation.z = atan(slope)
	for side in [-0.89, 0.89]:
		var rail := Geo.collider_box(node, Vector3(0, 0.34, side), Vector3(5.8, 0.74, 0.16))
		rail.rotation.z = atan(slope)


static func lantern(m: Timber, node: Node3D, preview: bool) -> void:
	m.turn(Vector3.ZERO, [Vector2(0.28, -0.12), Vector2(0.28, 0.15),
		Vector2(0.19, 0.26), Vector2(0.12, 0.34)], Color("807278"))
	m.post(Vector3.UP, 0.086, 1.58, Color("733c29"))
	for y in [0.41, 1.51, 1.65, 2.09]:
		m.post(Vector3.UP * y, 0.14 if y < 1.6 else 0.26, 0.08, Color("d49940"))
	m.turn(Vector3.ZERO, [Vector2(0.36, 2.12), Vector2(0.29, 2.18),
		Vector2(0.085, 2.33)], Color("17696a"))
	m.post(Vector3.UP * 2.35, 0.062, 0.1, Color("ffbf47"))
	for i in 6:
		var angle := TAU * i / 6
		m.post(Vector3(cos(angle) * 0.21, 1.87, sin(angle) * 0.21), 0.024, 0.43, Color("553634"))
	if preview:
		m.post(Vector3.UP * 1.87, 0.205, 0.42, Color("ffe09d"))
		return
	var glass := Geo.emissive_mat(Color("ffcd74"), 0)
	var bulb := Geo.cyl(node, Vector3.UP * 1.87, 0.205, 0.42, Color.WHITE, Vector3.ZERO, 8, glass)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position.y = 1.83
	light.light_color = Color("ffb55d")
	light.light_energy = 3.5
	light.omni_range = 4.6
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22
	node.add_child(light)
	node.set_meta("light", light)
	node.set_meta("glass", glass)


static func illuminate(node: Node3D, minute: float) -> void:
	var lit := World.night(minute)
	node.get_meta("light").visible = lit
	node.get_meta("glass").emission_energy_multiplier = 3.0 if lit else 0.0
