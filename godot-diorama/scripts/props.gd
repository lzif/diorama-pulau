extends RefCounted
## Perabot desa. Semua profil dibangun di ruang lokal, lalu digabung
## ke mesh bangunan induk sehingga ikut menghilang saat dibongkar.
const Timber = preload("res://scripts/timber.gd")
const WOOD := Color("ab6036")
const WALNUT := Color("60382d")
const HONEY := Color("d88c4b")
const BRASS := Color("f1b34c")
const IRON := Color("3d4152")
const LINEN := Color("f2d099")
const TEAL := Color("22736f")
const FRONT := Basis(Vector3.RIGHT, PI / 2)
static var _shared := {}


static func _place(parent: Node3D, at: Vector3, s: float, draw: Callable) -> MeshInstance3D:
	var key := draw.get_method()
	if not _shared.has(key):
		var wood := Timber.new()
		draw.call(wood)
		_shared[key] = wood.mesh()
	var item := MeshInstance3D.new()
	item.mesh = _shared[key]
	item.position = at
	item.scale = Vector3.ONE * s
	parent.add_child(item)
	return item


static func barrel(parent: Node3D, pos: Vector3, s := 1.0) -> MeshInstance3D:
	return _place(parent, pos, s, _barrel)


static func _barrel(m: Timber) -> void:
	m.turn(Vector3.ZERO, [Vector2(0.31,0), Vector2(0.366,0.28),
		Vector2(0.366,0.56), Vector2(0.31,0.84)], WOOD, 12)
	for y: float in [0.12, 0.42, 0.72]:
		m.post(Vector3.UP*y, 0.38 if y == 0.42 else 0.35, 0.074, IRON, 12)
	m.post(Vector3.UP*0.84, 0.326, 0.054, WALNUT, 12)
	for i in range(-2, 3):
		m.board(Vector3(i*0.106,0.874,0), Vector3(0.1,0.018,0.54-i*i*0.058),
			HONEY.darkened((i+2)*0.042))
	m.post(Vector3(0.12,0.896,0.1),0.05,0.04,WOOD)


static func sack(parent: Node3D, pos: Vector3, s := 1.0) -> MeshInstance3D:
	return _place(parent, pos, s, _sack)


static func _sack(m: Timber) -> void:
	m.turn(Vector3.ZERO, [Vector2(0.24,0), Vector2(0.32,0.13),
		Vector2(0.278,0.44), Vector2(0.097,0.62),
		Vector2(0.173,0.76), Vector2(0.125,0.794)], LINEN, 9)
	m.post(Vector3.UP*0.627,0.13,0.067,WALNUT)
	m.post(Vector3.UP*0.22,0.317,0.058,Color("ae5940"),9)
	# Cap tiga bulir padi.
	for i in range(-1,2):
		m.board(Vector3(0.063*i,0.36-absf(i)*0.034,0.274),
			Vector3(0.047,0.11,0.027),WOOD,Basis(Vector3.BACK,-i*0.46),0.021)


static func crate(parent: Node3D, pos: Vector3, s := 1.0) -> MeshInstance3D:
	return _place(parent, pos, s, _crate)


static func _crate(m: Timber) -> void:
	m.board(Vector3(0,0.37,0),Vector3(0.85,0.74,0.71),WALNUT)
	for i in 4:
		m.board(Vector3(0,0.137+0.17*i,0),Vector3(0.87,0.155,0.735),
			WOOD.lightened((i%3)*0.063))
	for x: float in [-0.39, 0.39]:
		m.board(Vector3(x,0.39,0),Vector3(0.10,0.77,0.786),HONEY)
	for y: float in [0.06,0.74]:
		m.board(Vector3(0,y,0),Vector3(0.905,0.106,0.796),HONEY)
	for z: float in [-0.367,0.367]:
		m.beam(Vector3(-0.36,0.11,z),Vector3(0.36,0.68,z),0.107,0.051,HONEY)


## Pinggir roda berongga supaya jari-jari terbaca dari kedua arah.
static func wheel(m: Timber, center: Vector3, r: float, frame: Basis,
		paint: Color, teeth := false) -> void:
	var axis := frame.z
	for i in 12:
		var spin := frame * Basis(Vector3.BACK, i * TAU / 12.0)
		m.board(center + r*spin.y, Vector3(r*0.56,r*0.167,0.107), paint, spin)
		if teeth:
			m.board(center + r*1.13*spin.y,Vector3(r*0.24,r*0.24,0.1),paint,spin,0.027)
		if i < 4:
			m.board(center,Vector3(0.053,r*1.9,0.06),paint,spin)
	m.post(center,0.099,0.195,IRON,8,frame*FRONT)
	m.post(center+axis*0.10,0.054,0.049,BRASS,8,frame*FRONT)


static func cart(parent: Node3D, p: Vector3, yaw: float) -> void:
	var base := Node3D.new()
	parent.add_child(base)
	base.position = p
	base.rotation.y = yaw
	var m := Timber.new()
	m.board(Vector3(0,0.54,0), Vector3(1.0,0.15,1.64), WALNUT)
	for side: float in [-1.0,1.0]:
		var x := 0.47 * side
		m.beam(Vector3(x,0.46,-0.61),Vector3(x*0.86,0.23,1.76),0.087,0.082,WOOD)
		for y in [0.68,0.86]:
			m.board(Vector3(x,y,0),Vector3(0.082,0.16,1.64),HONEY if y<0.8 else WOOD)
		for z in [-0.67,0.67]:
			m.board(Vector3(x*1.05,0.8,z),Vector3(0.09,0.56,0.095),WALNUT)
		wheel(m,Vector3(0.612*side,0.42,0),0.405,
			Basis(Vector3.UP, PI*side/2.0),WALNUT)
	m.post(Vector3(0,0.431,0),0.081,1.35,IRON,8,Basis(Vector3.BACK,PI/2))
	m.mount(base)
	crate(base, Vector3(0,0.617,-0.409),0.86)
	sack(base, Vector3(-0.17,0.617,0.317),0.91).rotation.z = 0.12
	sack(base, Vector3(0.22,0.617,0.412),0.77).rotation.z = -0.15


## Pancangan dua petunjuk dengan cap rune dan matahari bengkel.
static func sign(parent: Node3D, p: Vector3, yaw: float) -> void:
	var m := Timber.new()
	m.turn(Vector3.ZERO, [Vector2(0.155,-0.25),Vector2(0.135,0.38),
		Vector2(0.088,0.52),Vector2(0.092,1.97),Vector2(0.029,2.07)], WALNUT)
	m.post(Vector3.UP*1.9,0.123,0.078,BRASS)
	for side: float in [-1.0,1.0]:
		var root := Vector3(0.12*side,1.45-0.189*side,0.159)
		var b := Basis(Vector3.BACK,-side*0.062)
		var board := PackedVector3Array()
		for v in [Vector2(-0.66,-0.153),Vector2(0.45,-0.153),Vector2(0.656,0),
				Vector2(0.45,0.153),Vector2(-0.66,0.153)]:
			board.append(root+b*Vector3(side*v.x,v.y,0))
		if side<0:
			board.reverse()
		m.cut(board,Vector3.BACK*0.10,TEAL if side<0 else Color("bf542d"))
		for i in 3:
			m.board(root+b*Vector3((0.26-0.21*i)*side,0.0,0.014),
				Vector3(0.117,0.117,0.035),LINEN,Basis(Vector3.BACK,PI/4))
		m.post(root+b*Vector3(-0.435*side,0,0.01),0.048,0.047,BRASS,6,FRONT)
	var mi := m.mount(parent)
	mi.position = p
	mi.rotation.y = yaw
