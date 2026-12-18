extends RefCounted
## Siluet tanaman dipahat sebagai satu mesh per spesies. MultiMesh pohon
## dan proksi tumbang memakai geometri dan tiupan angin yang sama.

const Paint = preload("res://scripts/island_mesh.gd")
const BARK := Color("744637")
const PINE := Color("2f7a5c")
const LEAF := Color("6fa344")
const FRUIT := Color("ee793b")
const GOLD := Color("f6bd55")

static var _trees := {}
static var _wind_material: ShaderMaterial


static func _wind() -> ShaderMaterial:
	if _wind_material == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform vec3 paint_tint = vec3(1.0);
void vertex(){
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = 1.7 * TIME + dot(world.xz, vec2(0.52, 0.33));
	float flex = max(0., VERTEX.y) * (0.022 * sin(phase) + 0.009 * sin(2.5 * phase));
	VERTEX.xz += vec2(flex, flex * 0.47);
	COLOR.rgb = pow(COLOR.rgb * paint_tint, vec3(2.2));
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.;
}
"""
		_wind_material = ShaderMaterial.new()
		_wind_material.shader = shader
	return _wind_material


## Tunas, mahkota buah atau batu berbentuk kepingan berbidang asimetris.
static func _bud(m: Paint, p: Vector3, s: Vector3, c: Color, sides := 7) -> void:
	var mid := m.ring(p, s.x, s.z, sides)
	var hi := m.ring(p + s * Vector3(0.1, 0.72, -0.12),
		s.x * 0.74, s.z * 0.68, sides, 0.24)
	m.join(mid, hi, c)
	for i in sides:
		var j := (i + 1) % sides
		m.tri(mid[i], mid[j], p - Vector3.UP * s.y, c.darkened(0.18))
		m.tri(hi[j], hi[i], p + Vector3.UP * s.y, c.lightened(0.1))


## Daun yang terlipat pada urat utama, ditutup di baliknya.
static func _leaf(m: Paint, base: Vector3, offset: Vector3, width: float, c: Color) -> void:
	var side := offset.cross(Vector3.UP).normalized() * width
	var center := base + offset * 0.55
	var ridge := center + Vector3.UP * width * 0.6
	var end := base + offset
	m.quad(center + side, end, ridge, base, c.lightened(0.09))
	m.quad(center - side, base, ridge, end, c)
	m.quad(base, center - side, end, center + side, c.darkened(0.15))


static func _pine(m: Paint) -> void:
	for layer in 3:
		var r := 1.18 - layer * 0.22
		var p := Vector3(0.06 * layer, 1.22 + 0.79 * layer, -0.03 * layer)
		var turn := 0.4 * layer
		var edge := m.ring(p, r, r * 0.96, 12, turn)
		var lip := m.ring(p + Vector3.UP * 0.16, r, r * 0.96, 12, turn)
		for i in range(0, 12, 2):
			edge[i] -= Vector3.UP * 0.23
			lip[i] -= Vector3.UP * 0.23
		var neck := m.ring(p + Vector3(0.08, 0.84, -0.04), 0.44 * r, 0.41 * r, 12, turn)
		var c := PINE.lerp(Color("8cb957"), layer * 0.30)
		m.join(edge, lip, c.darkened(0.15))
		m.join(lip, neck, c)
		for i in 12:
			var j := (i + 1) % 12
			m.tri(edge[i], edge[j], p, c.darkened(0.25))
			m.tri(neck[j], neck[i], p + Vector3(0.19, 1.65, -0.06), c.lightened(0.06))


static func _orchard(m: Paint) -> void:
	for i in 4:
		var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		var p := d * 0.70 + Vector3.UP * (1.76 + i * 0.29)
		m.rod(Vector3.UP * (0.72 + 0.21 * i), p, 0.138, 0.086, BARK)
		_bud(m, p, Vector3(0.75, 0.86, 0.74), LEAF.darkened(0.15 - i * 0.045))
		var fruit := p + d * 0.69 + Vector3.DOWN * 0.07
		_bud(m, fruit, Vector3.ONE * 0.144, FRUIT, 5)
		_leaf(m, fruit + Vector3.UP * 0.12, d * 0.19 + Vector3.UP * 0.1, 0.08, PINE)
	_bud(m, Vector3(0.07, 2.86, -0.13), Vector3(0.96, 0.9, 0.97), Color("95b84f"))
	for i in 3:
		_leaf(m, Vector3(0.07, 3.68, -0.13), Vector3(cos(i * 2.0), 0.8,
			sin(i * 2.0)) * 0.35, 0.15, Color("afc45a"))


static func tree(pine: bool) -> Mesh:
	if not _trees.has(pine):
		var m := Paint.new()
		m.rod(Vector3.DOWN * 0.35, Vector3.UP * 0.34, 0.4, 0.225, BARK.darkened(0.14), 8)
		m.rod(Vector3.UP * 0.32, Vector3(0.07, 2.7, 0), 0.226, 0.13, BARK, 8)
		for i in 3:
			var d := Vector3(cos(i * 2.1), 0, sin(i * 2.1))
			m.rod(Vector3.UP * 0.38, d * 0.61 - Vector3.UP * 0.12, 0.18, 0.05, BARK)
		if pine:
			_pine(m)
		else:
			_orchard(m)
		_trees[pine] = m.mesh(_wind())
	return _trees[pine]


## Pertahankan jenis, ukuran, arah serta warna pohon tepat saat beralih
## ke proksi yang berputar ke arah tebang. Interupsi memulihkan MultiMesh.
static func attach_falling_tree(pivot: Node3D, builder: Node3D, at: Vector2,
		kind: String, planted: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = tree(false)
	pivot.add_child(mi)
	var undo_yaw := Basis(Vector3.UP, -pivot.get_parent().rotation.y)
	mi.basis = undo_yaw
	if kind == "pohon-tanam" and is_instance_valid(planted):
		for child in planted.get_children():
			if child is MeshInstance3D and child.mesh == tree(false):
				mi.basis = undo_yaw * child.basis
				return
	if builder == null or kind != "pohon":
		return
	var key := "%0.2f,%0.2f" % [at.x, at.y]
	for entry in builder._hidden_trees.get(key, []):
		var mm: MultiMesh = entry["mm"]
		mi.mesh = mm.mesh
		mi.basis = undo_yaw * (entry["transform"] as Transform3D).basis
		if mm.use_colors:
			var tint := mm.get_instance_color(entry["index"])
			var paint := _wind().duplicate() as ShaderMaterial
			paint.set_shader_parameter("paint_tint", Vector3(tint.r, tint.g, tint.b))
			mi.material_override = paint
		break


static func rock() -> Mesh:
	var m := Paint.new()
	var base := m.ring(Vector3.DOWN * 0.31, 0.82, 0.65, 7)
	var rim := m.ring(Vector3(0.03, 0.39, 0.1), 0.77, 0.67, 7)
	var crest := m.ring(Vector3(-0.12, 0.82, 0.11), 0.41, 0.47, 7)
	crest[3] += Vector3.UP * 0.16
	rim[1] += Vector3.UP * 0.24
	m.join(base, rim, Color("777885"))
	m.join(rim, crest, Color("99979a"))
	m.cap(crest, Color("b9b4a4"))
	_bud(m, Vector3(0.6, 0.14, -0.36), Vector3(0.52, 0.48, 0.41), Color("888993"))
	_bud(m, Vector3(-0.46, 0.73, 0.05), Vector3(0.42, 0.21, 0.51), LEAF)
	return m.mesh()


static func bush() -> Mesh:
	var m := Paint.new()
	for i in 4:
		var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		var p := d * 0.27 + Vector3.UP * (0.15 + i * 0.105)
		_bud(m, p, Vector3(0.43, 0.44, 0.46), PINE.lerp(LEAF, i * 0.32), 5)
		_leaf(m, p + Vector3.UP * 0.33, d * 0.33 + Vector3.UP * 0.21, 0.15, LEAF)
		if i % 2 == 1:
			_bud(m, p + d * 0.35 + Vector3.UP * 0.21, Vector3.ONE * 0.115, FRUIT, 4)
	return m.mesh(_wind())


static func bouquet(grass_only := false) -> Mesh:
	var m := Paint.new()
	for i in 6:
		var d := Vector3(cos(i * 2.3), 0, sin(i * 2.3))
		var offset := d * (0.2 + i * 0.05) + Vector3.UP * (0.39 - i * 0.036)
		_leaf(m, d * 0.08 - Vector3.UP * 0.07, offset, 0.074, LEAF.lerp(Color("b9c25d"), i * 0.18))
	if not grass_only:
		for i in 2:
			var foot := Vector3(i * 0.23, -0.05, 0)
			var p := foot + Vector3(-0.04 + i * 0.14, 0.49 - 0.14 * i, 0)
			m.rod(foot, p, 0.027, 0.023, PINE, 4)
			var c := Color("fff0bb") if i == 0 else Color("eb7366")
			for j in 5:
				var tip := Vector3(cos(j * TAU / 5), 0.4, sin(j * TAU / 5)) * 0.175
				_leaf(m, p, tip, 0.067, c)
			_bud(m, p + Vector3.UP * 0.04, Vector3(0.077, 0.067, 0.077), GOLD, 5)
	return m.mesh(_wind())


static func crop(wheat: bool) -> Mesh:
	var m := Paint.new()
	for i in (4 if wheat else 6):
		var d := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		if wheat:
			var stem := d * 0.18
			var top := d * 0.29 + Vector3.UP * (0.71 + i * 0.077)
			m.rod(stem, top, 0.038, 0.022, Color("b78935"), 4)
			_bud(m, top, Vector3(0.108, 0.27, 0.093), GOLD.lerp(Color("ffe493"), i * 0.28), 5)
			_leaf(m, stem.lerp(top, 0.37), d * 0.23 + Vector3.UP * 0.29, 0.08, GOLD)
		else:
			_leaf(m, d * 0.12, d * 0.41 + Vector3.UP * 0.38, 0.18, LEAF)
	if not wheat:
		_bud(m, Vector3.UP * 0.24, Vector3(0.38, 0.36, 0.38), FRUIT, 9)
		m.rod(Vector3.UP * 0.54, Vector3(0.06, 0.72, 0), 0.056, 0.039, BARK)
		_leaf(m, Vector3.UP * 0.65, Vector3(0.25, -0.15, 0), 0.12, PINE)
	return m.mesh(_wind())
