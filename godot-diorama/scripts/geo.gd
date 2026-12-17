extends RefCounted
## Helper bersama: tinggi terrain analitik, material cache, primitif mesh.

const VILLAGE_A := Vector2(-21.0, -7.0)
const VILLAGE_B := Vector2(21.0, 11.0)
const VILLAGE_A_H := 3.4
const VILLAGE_B_H := 3.0

static var _mat_cache: Dictionary = {}


static func height_at(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var t := clampf(1.0 - r / 56.0, 0.0, 1.0)
	var h := 5.0 * pow(t, 0.65)
	# Bukit-bukit lembut, memudar di pantai.
	var hills := 1.05 * sin(x * 0.11 + 1.7) * cos(z * 0.09 - 0.6)
	hills += 0.55 * sin(x * 0.23 + 0.4) * sin(z * 0.19 + 2.0)
	h += hills * t
	# Gunung kecil di barat laut.
	var md := Vector2(x + 27.0, z + 27.0).length()
	h += 4.2 * exp(-(md * md) / 260.0)
	# Ratakan area desa supaya bangunan duduk rapi.
	h = _flatten(h, Vector2(x, z), VILLAGE_A, VILLAGE_A_H)
	h = _flatten(h, Vector2(x, z), VILLAGE_B, VILLAGE_B_H)
	# Dasar laut.
	if r > 56.0:
		h = lerpf(h, -3.2, clampf((r - 56.0) / 16.0, 0.0, 1.0))
	return h


static func _flatten(h: float, p: Vector2, center: Vector2, target: float) -> float:
	var d := p.distance_to(center)
	# Plateau desa cukup lebar untuk ring rumah dan kuil/bengkel di
	# tepi desa, supaya bangunan duduk di tanah yang hampir rata.
	var w := 1.0 - smoothstep(13.0, 24.0, d)
	return lerpf(h, target, w * 0.94)


static func mat(color: Color, roughness: float = 0.95) -> StandardMaterial3D:
	var key := "%s|%f" % [color.to_html(), roughness]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.0
	m.metallic_specular = 0.18
	_mat_cache[key] = m
	return m


static func emissive_mat(color: Color, energy: float = 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m


static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color,
		rot: Vector3 = Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material if material != null else mat(color)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color,
		rot: Vector3 = Vector3.ZERO, sides: int = 12, material: Material = null,
		radius_top: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if radius_top < 0.0 else radius_top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.material = material if material != null else mat(color)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, pos: Vector3, radius: float, color: Color,
		scale_v: Vector3 = Vector3.ONE, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mesh.material = material if material != null else mat(color)
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


static func cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color,
		sides: int = 10) -> MeshInstance3D:
	return cyl(parent, pos, radius, height, color, Vector3.ZERO, sides, null, 0.02)


## Atap prisma segitiga: lebar x, tinggi y, panjang z, bubungan sepanjang z.
## Tanpa bidang bawah: bidang bawah yang coplanar dengan atas dinding
## adalah sumber z-fighting putih berkedip di dalam atap.
static func prism(parent: Node3D, pos: Vector3, size: Vector3, color: Color,
		rot: Vector3 = Vector3.ZERO, material: Material = null,
		include_bottom: bool = false) -> MeshInstance3D:
	var w := size.x * 0.5
	var h := size.y
	var d := size.z * 0.5
	# Titik: A(-w,0,-d) B(w,0,-d) C(0,h,-d) D(-w,0,d) E(w,0,d) F(0,h,d)
	var a := Vector3(-w, 0, -d)
	var b := Vector3(w, 0, -d)
	var c := Vector3(0, h, -d)
	var dd := Vector3(-w, 0, d)
	var e := Vector3(w, 0, d)
	var f := Vector3(0, h, d)
	var tris: Array = [
		[a, c, b], [dd, e, f],        # ujung segitiga
		[a, dd, f], [a, f, c],        # lereng kiri
		[b, c, f], [b, f, e],         # lereng kanan
	]
	if include_bottom:
		tris.append_array([[a, b, e], [a, e, dd]])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for tri in tris:
		var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		# Godot: muka depan clockwise. Urutan tri di atas CCW dari luar,
		# jadi vertex dibalik saat ditulis, normal tetap menghadap keluar.
		# Tanpa ini lereng atap dekat kamera ter-cull dan atas dinding
		# putih terlihat menembus atap.
		for v in [tri[0], tri[2], tri[1]]:
			verts.append(v)
			normals.append(n)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material if material != null else mat(color))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Collider kotak statis di layer world (2), untuk pemain dan raycast kamera.
static func collider_box(parent: Node3D, pos: Vector3, size: Vector3,
		rot_y: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	body.position = pos
	body.rotation.y = rot_y
	parent.add_child(body)
	return body
