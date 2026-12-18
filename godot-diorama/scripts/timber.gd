extends RefCounted
## Potongan kayu, bilah, dan profil bubut. Setiap bidang ditulis langsung
## ke mesh berwarna yang sama, termasuk ratusan keping sirap per atap.
const Batcher = preload("res://scripts/static_batcher.gd")

var _xyz := PackedVector3Array()
var _normal := PackedVector3Array()
var _paint := PackedColorArray()
var _index := PackedInt32Array()


func mesh(mat: Material = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _xyz
	arrays[Mesh.ARRAY_NORMAL] = _normal
	arrays[Mesh.ARRAY_COLOR] = _paint
	arrays[Mesh.ARRAY_INDEX] = _index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, mat if mat != null else Batcher._material())
	return m


func mount(parent: Node3D, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(mat)
	parent.add_child(mi)
	return mi


## Garis luar cembung berlawanan arah jarum jam. Indeks Godot searah.
func face(points: PackedVector3Array, paint: Color) -> void:
	var first := _xyz.size()
	var n := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	for v in points:
		_xyz.append(v)
		_normal.append(n)
		_paint.append(paint)
	for i in range(2, points.size()):
		_index.append(first)
		_index.append(first + i)
		_index.append(first + i - 1)


## Ekstrusi ke arah belakang. Serat di sisi potong lebih tua.
func cut(front: PackedVector3Array, depth: Vector3, color: Color,
		back := true) -> void:
	face(front, color)
	var rear := PackedVector3Array()
	for v in front:
		rear.append(v - depth)
	var edge := color.darkened(0.1)
	for i in front.size():
		var j := (i + 1) % front.size()
		face([front[i], rear[i], rear[j], front[j]], edge)
	if back:
		rear.reverse()
		face(rear, color)


func board(at: Vector3, size: Vector3, paint: Color,
		frame := Basis.IDENTITY, bevel := 0.0) -> void:
	var x := size.x * 0.5
	var y := size.y * 0.5
	var d := frame.z * size.z
	var center := at + d * 0.5
	var front := PackedVector3Array()
	var r := minf(bevel, minf(x, y) * 0.8)
	if r > 0.0:
		for s in [Vector2(-x+r, -y), Vector2(x-r, -y), Vector2(x, -y+r),
				Vector2(x, y-r), Vector2(x-r, y), Vector2(-x+r, y),
				Vector2(-x, y-r), Vector2(-x, -y+r)]:
			front.append(center + frame.x * s.x + frame.y * s.y)
	else:
		var a := frame.x * x
		var b := frame.y * y
		front = [center - a - b, center + a - b, center + a + b, center - a + b]
	cut(front, d, paint)


## Sambungan dari titik ke titik dengan sisi datar sepanjang papan.
func beam(a: Vector3, b: Vector3, width: float, thickness: float, paint: Color) -> void:
	var along := a.direction_to(b)
	var ref := Vector3.UP if absf(along.z) > 0.99 else Vector3.BACK
	var side := ref.cross(along).normalized()
	board((a+b)*0.5, Vector3(a.distance_to(b), width, thickness),
		paint, Basis(along, side, along.cross(side)))


## Profil berurutan dari dasar ke puncak, tiap pasangan = (radius, tinggi).
func turn(at: Vector3, profile: PackedVector2Array, paint: Color,
		sides := 8, frame := Basis.IDENTITY) -> void:
	var last := PackedVector3Array()
	for step in profile:
		var ring := PackedVector3Array()
		for i in sides:
			var angle := (i + 0.5) * TAU / sides
			ring.append(at + frame * Vector3(cos(angle) * step.x, step.y, sin(angle) * step.x))
		if last.is_empty():
			face(ring, paint.darkened(0.18))
		else:
			for i in sides:
				var j := (i + 1) % sides
				face([last[i], ring[i], ring[j], last[j]],
					paint.darkened(0.036 * float(i % 2)))
		last = ring
	last.reverse()
	face(last, paint.lightened(0.055))


func post(at: Vector3, radius: float, height: float, paint: Color,
		sides := 8, frame := Basis.IDENTITY) -> void:
	turn(at, [Vector2(radius, -height*0.5), Vector2(radius, height*0.5)],
		paint, sides, frame)


## Bukaan melengkung di dinding. Titik asal di kaki bukaan.
func arch(at: Vector3, width: float, height: float, depth: float, paint: Color) -> void:
	var r := width * 0.5
	var edge := PackedVector3Array([at - Vector3.RIGHT*r, at + Vector3.RIGHT*r])
	for i in 11:
		var a := PI * i / 10.0
		edge.append(at + Vector3(r*cos(a), height - r + r*sin(a), 0))
	cut(edge, Vector3.BACK*depth, paint, false)
