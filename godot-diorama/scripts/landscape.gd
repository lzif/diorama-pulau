extends RefCounted
## Gambar permukaan dari heightfield yang juga dipakai aktor dan fisika.
## Posisi dan urutan RNG pohon dijaga agar save lama menunjuk objek yang sama.
const Geo = preload("res://scripts/geo.gd")
const Flora = preload("res://scripts/flora.gd")
const Paint = preload("res://scripts/island_mesh.gd")

var b
var _bushes: MultiMesh
var _shrubs: Array[Transform3D] = []


func _build_terrain() -> void:
	var size := 150.0
	var steps := 110
	var step := size / float(steps)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	var indices := PackedInt32Array()
	for iz in steps + 1:
		for ix in steps + 1:
			var x := -size * 0.5 + ix * step
			var z := -size * 0.5 + iz * step
			var h: float = b._ground_y(x, z)
			heights.append(h)
			verts.append(Vector3(x, h, z))
			colors.append(_terrain_color(x, h, z))
	for iz in steps + 1:
		for ix in steps + 1:
			var i := iz * (steps + 1) + ix
			var j := i + steps + 1
			var left := heights[maxi(i - 1, i - ix)]
			var right := heights[mini(i + 1, i + steps - ix)]
			var up := heights[i - steps - 1] if iz > 0 else heights[i]
			var down := heights[j] if iz < steps else heights[i]
			normals.append(Vector3(left - right, 2.0 * step, up - down).normalized())
			if iz < steps and ix < steps:
				indices.append_array(PackedInt32Array([i, i + 1, j, j, i + 1, j + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.1
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.set_meta("no_batch", true)
	mi.mesh = mesh
	# Perbukitan menerima bayangan objek. Hindari garis bayangan pada lereng
	# dangkal dan penggambaran kedua seluruh petak untuk shadow map.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)
	b._terrain_mi = mi
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var height_shape := HeightMapShape3D.new()
	height_shape.map_width = steps + 1
	height_shape.map_depth = steps + 1
	height_shape.map_data = heights
	shape.shape = height_shape
	shape.scale = Vector3(step, 1.0, step)
	body.add_child(shape)
	b.add_child(body)
	b._terrain_body = body


func _terrain_color(x: float, h: float, z: float) -> Color:
	var wave := sin(x * 0.56 + z * 0.36) * cos(x * 0.3 - z * 0.58)
	var meadow := 0.5 + 0.28 * wave + 0.22 * sin(x * 0.24 + cos(z * 0.32))
	var turf := Color("4f9153").lerp(Color("aabd57"), meadow)
	var slope := smoothstep(4.4, 6.5, h)
	turf = turf.lerp(Color("3f7d55"), 0.68 * slope)
	var sand := Color("d19d70").lerp(Color("f4d595"), smoothstep(0.12, 0.71, h))
	var beach := smoothstep(0.72, 1.19, h + wave * 0.21)
	return sand.lerp(turf, beach)


## Laut opak tunggal menutupi ujung petak heightfield. Ombak cat di atas
## gosong turquoise bergerak tanpa transparansi atau texture layar.
func _build_sea() -> void:
	var mi := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(1100, 1100)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform float night = 0.;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
}
void fragment(){
	float r = length(p);
	float swell = sin(dot(p,vec2(.42,.2)) + TIME * .8) + sin(dot(p,vec2(.11,-.48)) - TIME);
	float bay = sin(dot(p,vec2(.16,-.1))) + sin(p.y * .23 + 1.6);
	float depth = r + bay * 1.45 + swell * .38;
	vec3 sandbar = vec3(.15,.66,.60);
	vec3 lagoon = vec3(.038,.45,.52);
	vec3 offshore = vec3(.025,.212,.385);
	vec3 water = mix(sandbar,lagoon,smoothstep(56.,64.,depth));
	water = mix(water,offshore,smoothstep(62.,91.,depth));
	float wave = r + .37*swell + .26*sin(dot(p,vec2(-1.2,.77))) + .40*sin(TIME);
	// Buih hanya di pantai terbuka. Air di ceruk tetap biru.
	float surf = smoothstep(53.4,55.3,wave) * (1.-smoothstep(55.8,56.8,wave));
	water = mix(lagoon, water, smoothstep(47.,55.,depth));
	float lace = (1.-smoothstep(.04,.34,abs(wave - 57.15))) * (.32 + .22*swell);
	float crest = (1.-smoothstep(.04,.36,abs(depth - 61.))) * smoothstep(.45,1.5,swell);
	// Kilap pendek dengan pusat acak agar tak membentuk kisi dari jauh.
	vec2 cell = p / vec2(6.3,3.8) + .038 * swell;
	vec3 h = fract(floor(cell).xyx * vec3(.11369,.13787,.10991));
	h += dot(h, h.yzx + 23.87);
	vec3 seed3 = fract((h.xxy + h.yzz)*h.zyx);
	float seed = seed3.z;
	vec2 q = (fract(cell) - .5 + (seed3.xy-.5)*vec2(.37,.79)) * vec2(1.,3.);
	float shine = (1. - smoothstep(.028,.104,abs(q.y)+1.34*q.x*q.x)) * smoothstep(.42,.95,seed);
	float sparkle = shine * (.30 + .24*sin(seed*32. + TIME*1.8)) * (1.-smoothstep(85.,155.,r)) * (1. - .88*night);
	water *= 1. + swell * .032;
	water = mix(water, water*vec3(.16,.24,.42), night);
	ALBEDO = mix(water,vec3(.86,.97,.86)*(1.-.72*night),clamp(surf + lace + .65*crest + sparkle,0.,.90));
	ROUGHNESS = .63;
	SPECULAR = .13;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	mesh.material = material
	b.sea_mats.append(material)
	mi.mesh = mesh
	mi.position.y = 0.16
	mi.set_meta("no_batch", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)


func _build_paths() -> void:
	var main_road: Array[Vector2] = []
	for i in 61:
		var t := float(i) / 60.0
		var p := Geo.VILLAGE_A.lerp(Geo.VILLAGE_B, t)
		p.y += sin(t * PI) * 6.0 - 2.0
		main_road.append(p)
	_ribbon(main_road, 2.7, Color("ce9f6d"))
	var dock_road: Array[Vector2] = []
	for i in 41:
		var t := float(i) / 40.0
		dock_road.append(Vector2(lerpf(-4.0, 3.0, t), lerpf(2.0, 46.0, t)))
	_ribbon(dock_road, 2.4, Color("c49667"))


func _on_ground(p: Vector2, height: float) -> Vector3:
	return Vector3(p.x, b._ground_y(p.x, p.y) + height, p.y)


func _lay_mesh(parent: Node3D, tiles: Paint) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = tiles.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	parent.add_child(mi)
	b._ground_meshes.append(mi)


func _ribbon(points: Array[Vector2], width: float, color: Color,
		parent: Node3D = null) -> void:
	if parent == null:
		parent = b
	b._ground_specs.append({"type": "ribbon", "points": points.duplicate(),
		"width": width, "color": color, "parent": parent})
	b.path_points.append_array(points)
	var tiles := Paint.new()
	var trio: Array[Vector3] = []
	var wide := width > 2.0
	for i in points.size():
		var p := points[i]
		var ahead := points[mini(i + 1, points.size() - 1)]
		var behind := points[maxi(i - 1, 0)]
		var dir := (ahead - behind).normalized()
		var side := Vector2(-dir.y, dir.x) * width * 0.5
		var segment: Array[Vector3] = []
		var elevation := 0.036 if wide else 0.023
		for j in [-1.0, 0.0, 1.0]:
			var offset: Vector2 = side * (j + 0.1 * cos(i * 1.58 + j))
			segment.append(_on_ground(p + offset, elevation))
		if i > 0:
			for j in 2:
				tiles.quad(trio[j], trio[j + 1], segment[j + 1], segment[j],
					color.darkened(0.03 + 0.02 * sin(2.1 * i + j)))
			# Tepi tak beraturan, dengan batu pijakan pipih terselip di roda bekas gerobak.
			for k in [-1.0, 1.0]:
				if wide or cos(i * k + 0.38) > 0.25:
					var c: Vector2 = p + side * k * (0.86 if wide else 0.59)
					var tile := tiles.ring(_on_ground(c, elevation + 0.015),
						0.27 if wide else 0.19, 0.16, 6, i * k)
					for t in tile.size():
						tile[t].y = b._ground_y(tile[t].x, tile[t].z) + elevation + 0.015
					tiles.cap(tile, color.lightened(0.16 + 0.07 * cos(i * 2.4 + k)))
		trio = segment
	_lay_mesh(parent, tiles)


## Susun batu potong dengan nat hangat dan bingkai mata angin berwarna.
func _plaza(parent: Node3D, center: Vector2, radius: float) -> void:
	b._ground_specs.append({"type": "plaza", "parent": parent,
		"center": center, "radius": radius})
	var tiles := Paint.new()
	var paint := [Color("c7ae94"), Color("d4bd9c"), Color("be9f84"), Color("c2ab98")]
	var grout := Color("9e816d")
	var band := Color("9c674a") if center.x < 0.0 else Color("577f7b")
	for ring in 8:
		var n := 8 * (ring + 1)
		var lo := radius * ring / 8.0
		var hi := radius * (ring + 1) / 8.0
		for i in n:
			var a := Vector2.from_angle((float(i) + 0.5 * (ring % 2)) * TAU / n)
			var d := a.rotated(TAU / n)
			var pts := PackedVector3Array()
			var inset := PackedVector3Array()
			var mid := center + (a + d) * (lo + hi) * 0.25
			for off in [a * lo, a * hi, d * hi, d * lo]:
				pts.append(_on_ground(center + off, 0.051))
				inset.append(_on_ground((center + off).lerp(mid, 0.085), 0.063))
			var c: Color = paint[(i * 11 + ring * 13 + int(cos(i) * 7.0)) % 4]
			if ring == 7 or ring == 2:
				c = band.lerp(c, 0.36 if i % 2 == 0 else 0.17)
			tiles.join(pts, inset, grout.lerp(c, 0.12))
			tiles.cap(inset, c)
			if ring == 7 and i % 4 == 0:
				var diamond := PackedVector3Array()
				for j in 4:
					var tip := (inset[j] + inset[(j + 1) % 4]) * 0.5
					diamond.append(_on_ground(mid.lerp(Vector2(tip.x, tip.z), 0.7), 0.067))
				tiles.cap(diamond, Color("f0c479"))
	_lay_mesh(parent, tiles)


func _build_forest() -> void:
	var spots: Array[Vector3] = []
	var tries := 0
	while spots.size() < 110 and tries < 900:
		tries += 1
		var ang: float = b.rng.randf() * TAU
		var rad := sqrt(b.rng.randf()) * 49.0
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		var h: float = b._ground_y(x, z)
		if h < 0.9 or h > 7.6 or not b._is_clear(Vector2(x, z), 2.3):
			continue
		var too_close := false
		for s in spots:
			if Vector2(x, z).distance_to(Vector2(s.x, s.z)) < 2.6:
				too_close = true
				break
		if not too_close:
			spots.append(Vector3(x, h, z))
	b._tree_spots = spots.duplicate()
	# Dua angka per batang yang dulu untuk transform sendiri kini menjadi
	# skala dan orientasi pohon utuh. Dua angka tajuk untuk variasi cat.
	var transforms := {}
	for i in spots.size():
		b._register_occupied(Vector2(spots[i].x, spots[i].z), 0.9, "pohon" + str(i))
		var scale: float = b.rng.randf_range(0.81, 1.25)
		transforms[spots[i]] = Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * scale)
	var pine: Array[Vector3] = []
	var orchard: Array[Vector3] = []
	for s in spots:
		if b.rng.randf() < 0.55:
			pine.append(s)
		else:
			orchard.append(s)
	for group in [pine, orchard]:
		if group.is_empty():
			continue
		var mm := _instances(b, Flora.tree(group == pine), group.size(), true)
		for i in group.size():
			var s: Vector3 = group[i]
			mm.set_instance_transform(i, Transform3D(transforms[s], s))
			mm.set_instance_color(i, Color(b.rng.randf_range(0.81, 1.0),
				b.rng.randf_range(0.86, 1.0), 0.94))
		b._tree_multimeshes.append({"mm": mm, "spots": group.duplicate()})
	var bush_spots: Array[Vector3] = []
	for i in 700:
		if bush_spots.size() >= 110:
			break
		var ang: float = b.rng.randf() * TAU
		var rad := sqrt(b.rng.randf()) * 50.0
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		var h: float = b._ground_y(x, z)
		# Di ceruk, undi semak dari kontur lama supaya jumlah undian
		# sebelum batu (dan seluruh ID batu) tetap sama.
		var seed_height := Geo.height_at(x, z) if x > -14 and x < -6 and z > 40 else h
		if seed_height > 0.7 and b._is_clear(Vector2(x, z), 0.8):
			bush_spots.append(Vector3(x, h, z))
	# Rumpun rumput di bawah pohon memakai jatah RNG lapisan pucuk lama.
	var grass: Array[Vector3] = []
	for p in spots:
		grass.append(_on_ground(Vector2(p.x, p.z) + Vector2(0.48, -0.31), 0.0))
	_fill_multimesh(Flora.bouquet(true), grass, 0.0, 0.78, 1.23)
	_bushes = _fill_multimesh(Flora.bush(), bush_spots, 0.0, 0.7, 1.4)
	for i in bush_spots.size():
		_shrubs.append(_bushes.get_instance_transform(i))


# Pertahankan urutan RNG dan transform asli. Saat bongkar atau urung,
# hanya semak yang tidak lagi bersinggungan dengan jalur yang kembali.
func sync_shrubs(world) -> void:
	var inlet: bool = world.height_at(-10, 46) < 0.35
	var hidden := Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3.DOWN * 50)
	for i in _shrubs.size():
		var pos := _shrubs[i].origin
		var p := Vector2(pos.x, pos.z)
		var covered: bool = (inlet and Rect2(-15, 41, 10, 12).has_point(p)) or world.roads.has(p.snapped(Vector2(2, 2)))
		for bridge in world.bridges:
			if bridge.edge_distance(p) < 1.5:
				covered = true
				break
		_bushes.set_instance_transform(i, hidden if covered else _shrubs[i])


static func _instances(parent: Node3D, mesh: Mesh, count: int, tinted: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tinted
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mesh.get_aabb().size.y < 0.8:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mm


func _fill_multimesh(mesh: Mesh, spots: Array[Vector3], y_off: float,
		s_min: float, s_max: float) -> MultiMesh:
	if spots.is_empty():
		return null
	var mm := _instances(b, mesh, spots.size(), false)
	for i in spots.size():
		var s: float = b.rng.randf_range(s_min, s_max)
		var basis := Basis(Vector3.UP, b.rng.randf() * TAU).scaled(Vector3.ONE * s)
		mm.set_instance_transform(i, Transform3D(basis, spots[i] + Vector3.UP * y_off * s))
	return mm
