extends RefCounted
## Gambar struktur sandbox dinamis arah seni D: miniatur kayu
## dicat bersih, aksen teal kuil dan oranye bengkel.

const Paths = preload("res://scripts/path_view.gd")
const Building = preload("res://scripts/sim/building_record.gd")
const Geo = preload("res://scripts/geo.gd")
const Timber = preload("res://scripts/timber.gd")
const Props = preload("res://scripts/props.gd")
const Shingles = preload("res://scripts/shingles.gd")
const Flora = preload("res://scripts/flora.gd")
const WOOD := Color("a95c37")
const BEAM := Color("59332a")
const HONEY := Color("d3924c")
const CREAM := Color("ffdfa6")
const TERRA := Color("be4533")
const TEAL := Color("20797d")
const BRASS := Color("f5b744")
const STONE := Color("a99185")
const SLATE := Color("34445c")
const IRON := Color("423849")
const FACE := Basis(Vector3.RIGHT, PI/2)


static func collider_spec(kind: String) -> Array:
	if Building.SIZES.has(kind):
		var size: Vector3 = Building.SIZES[kind]
		return [Vector3.UP * size.y * 0.5, size]
	var sizes = {
		"pagar": [Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.35)],
		"peti": [Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 0.8)],
		"pohon-tanam": [Vector3(0, 0.8, 0), Vector3(0.5, 1.6, 0.5)],
	}
	return sizes.get(kind, [])


static func build_node(kind: String, condition: float, span := Vector2.ZERO, preview := false,
		world = null, center := Vector2.ZERO) -> Node3D:
	var node := Node3D.new()
	var m := Timber.new()
	match kind:
		"jalan": Paths.road(m, world.connections(center), center, world)
		"jembatan": Paths.bridge(m)
		"lentera": Paths.lantern(m, node, preview)
		"pagar":
			fence(m, span.length() if span != Vector2.ZERO else 1.9)
			node.rotation.y = -span.angle()
		"peti": _chest(m)
		"pohon-tanam":
			var crown := MeshInstance3D.new()
			crown.mesh = Flora.tree(false)
			crown.scale = Vector3.ONE * clampf(condition / 100.0, 0.25, 1.0)
			node.add_child(crown)
		"rumah-pemain", "gudang": _cottage(node, m, kind == "gudang")
		"menara": _tower(m)
		"tembok": _wall(m)
		"mesin": _engine(node, m)
		"tambang": _mine(m)
		"alat": _bench(m)
		_: return node
	if kind != "pohon-tanam":
		m.mount(node)
	if preview or kind in Building.SURFACES:
		return node
	var spec := collider_spec(kind)
	if kind == "pagar" and span != Vector2.ZERO:
		spec[1] = Vector3(span.length(), 1.0, 0.35)
	Geo.collider_box(node, spec[0], spec[1])
	return node


# Miringkan rel mengikuti ketinggian kedua ujung, tiang tetap tegak.
# Collider kotak memanjang sepanjang lereng tanpa meregangkan body fisika.
static func fit_fence(node: Node3D, world, pos: Vector2, span: Vector2) -> void:
	var a := pos - span * 0.5
	var b := pos + span * 0.5
	var low: float = world.height_at(a.x, a.y)
	var high: float = world.height_at(b.x, b.y)
	var rise := high - low
	node.position.y = (low + high) * 0.5
	var mesh := node.get_child(0) as MeshInstance3D
	mesh.basis.x.y = rise / span.length()
	if node.get_child_count() == 1:
		return # Model pratinjau tanpa collider.
	var body := node.get_child(1) as StaticBody3D
	body.rotation.z = atan2(rise, span.length())
	var shape := (body.get_child(0) as CollisionShape3D).shape as BoxShape3D
	shape.size.x = Vector2(span.length(), rise).length()


static func fence(m: Timber, length := 1.9) -> void:
	var half := length * 0.5 - 0.144
	var gaps := maxi(1, roundi(half * 2.0 / 0.403))
	for i in gaps + 1:
		var p := Vector3(lerpf(-half, half, float(i) / gaps), 0, 0)
		var h := 0.985 - (i%2)*0.12
		m.cut([p+Vector3(-0.097,-0.39,0.074),p+Vector3(0.097,-0.39,0.074),
			p+Vector3(0.097,h,0.074),p+Vector3(0,h+0.127,0.074),
			p+Vector3(-0.097,h,0.074)], Vector3.BACK*0.148, WOOD if i%2 else HONEY)
		if i%2 == 0:
			m.board(p+Vector3.UP*0.929,Vector3(0.208,0.079,0.162), TEAL)
		for y: float in [0.28,0.71]:
			m.post(p+Vector3(0,y,0.09),0.028,0.047,BRASS,6,FACE)
	for y: float in [0.28,0.71]:
		m.board(Vector3(0,y,0),Vector3(length,0.126,0.196),BEAM)
	m.beam(Vector3(-half,0.31,-0.08),Vector3(half,0.67,-0.08),0.098,0.068,WOOD)


static func _chest(m: Timber) -> void:
	for i in 3:
		m.board(Vector3(0,0.106+i*0.162,0), Vector3(0.938,0.155,0.734),
			WOOD.lightened(i*0.067),Basis.IDENTITY,0.026)
	m.board(Vector3(0,0.523,0),Vector3(0.974,0.068,0.762),BEAM)
	# Cungkup peti terdiri dari bilah kayu melengkung dengan dua sabuk.
	for i in 7:
		var a := (i-3)*PI/7
		var b := Basis(Vector3.RIGHT,a)
		var at := Vector3.UP*0.551 + Vector3(0,cos(a)*0.247,sin(a)*0.358)
		m.board(at,Vector3(0.96,0.081,0.159),TEAL.lightened(0.016*i),b)
		for x in [-0.337,0.337]:
			m.board(at+Vector3.RIGHT*x,Vector3(0.086,0.109,0.162),BRASS,b)
	for x in [-0.337,0.337]:
		m.board(Vector3(x,0.274,0),Vector3(0.087,0.53,0.761),BEAM)
		m.post(Vector3(x,0.119,0.394),0.032,0.044,BRASS,6,FACE)
		m.board(Vector3(x*1.32,0.642,0),Vector3(0.061,0.215,0.543),TEAL)
	m.board(Vector3(0,0.465,0.404),Vector3(0.214,0.264,0.073),BRASS,Basis.IDENTITY,0.056)
	m.post(Vector3(0,0.491,0.446),0.046,0.013,BEAM,8,FACE)


static func _cottage(parent: Node3D, m: Timber, barn: bool) -> void:
	m.board(Vector3(0,0.014,0),Vector3(3.69,0.472,3.19),STONE)
	var y := 2.31 if barn else 2.47
	m.board(Vector3(0,y*0.5,0),Vector3(3.395,y,3.0),WOOD if barn else CREAM)
	for x in [-1.639,1.639]:
		for z in [-1.452,1.452]:
			m.board(Vector3(x,y/2,z),Vector3(0.167,y,0.225),BEAM)
		for z in [-0.64,0.64]:
			m.board(Vector3(x,1.412,z),Vector3(0.181,1.22,0.734),BEAM)
			for j in 4:
				m.board(Vector3(x,1.021+0.24*j,z),Vector3(0.215,0.156,0.61),HONEY)
	for h in [0.35,y-0.103]:
		m.board(Vector3(0,h,0),Vector3(3.555,0.18,3.159),BEAM)
	Shingles.roof(m,y,Vector3(4.14,1.631,3.74),
		SLATE if barn else TERRA, HONEY if barn else CREAM)
	var crest := Vector3(0,y+0.467,1.551)
	m.post(crest,0.292,0.103,BEAM,10,FACE)
	m.post(crest+Vector3.BACK*0.062,0.216,0.075,TEAL,10,FACE)
	m.board(crest+Vector3.BACK*0.117,Vector3(0.204,0.204,0.045),BRASS,Basis(Vector3.BACK,PI/4))
	if barn:
		for i in 13:
			m.board(Vector3((i-6)*0.246,1.26,0),Vector3(0.233,1.734,3.042),
				WOOD.lightened((i%3)*0.066))
		for x: float in [-0.468,0.468]:
			m.board(Vector3(x,1.22,1.578),Vector3(0.912,1.772,0.12),TERRA)
			for h in [0.492,1.946]:
				m.board(Vector3(x,h,1.651),Vector3(0.915,0.138,0.073),CREAM)
			m.beam(Vector3(0,0.5,1.65),Vector3(x*1.91,1.965,1.65),0.114,0.079,CREAM)
		Props.sack(parent,Vector3(1.264,0.03,1.742))
		Props.barrel(parent,Vector3(-1.321,0.019,1.674))
	else:
		var at := Vector3(-0.699,0.197,1.63)
		m.arch(at,1.293,2.067,0.163,BEAM)
		m.arch(at+Vector3.BACK*0.03,1.062,1.945,0.051,TEAL)
		m.post(at+Vector3(0,1.497,0.063),0.204,0.046,BRASS,10,FACE)
		m.post(at+Vector3(0.348,0.85,0.087),0.069,0.104,BRASS,8,FACE)
		m.board(Vector3(-0.699,0.093,1.647),Vector3(1.385,0.202,0.486),HONEY)
		at = Vector3(0.795,0.919,1.626)
		m.arch(at,1.044,1.321,0.153,BEAM)
		var glass := Timber.new()
		glass.arch(at+Vector3(0,0.087,0.022),0.829,1.105,0.046,Color.WHITE)
		glass.mount(parent,Geo.emissive_mat(Color("ffc360"),1.02))
		m.board(at+Vector3(0,0.573,0.057),Vector3(0.077,1.167,0.094),WOOD)
		m.board(at+Vector3(0,0.66,0.059),Vector3(1.086,0.083,0.097),WOOD)
		m.board(at,Vector3(1.229,0.132,0.408),HONEY)


static func _tower(m: Timber) -> void:
	m.turn(Vector3.ZERO,[Vector2(1.19,-0.155),Vector2(1.185,0.398),
		Vector2(1.079,0.5),Vector2(0.874,3.502)],STONE,10)
	for h in [0.496,1.74,2.95]:
		m.post(Vector3.UP*h,1.174-0.071*h,0.135,BEAM,10)
	for i in 5:
		var b := Basis(Vector3.UP,TAU*i/5)
		m.board(Vector3.UP*2.319+b.z*0.944,Vector3(0.26,0.746,0.123),SLATE,b,0.087)
		m.board(Vector3.UP*2.319+b.z*1.011,Vector3(0.112,0.607,0.044),BRASS,b)
		m.post(Vector3.UP*3.918+b.z*1.012,0.114,1.485,WOOD)
		m.beam(Vector3.UP*2.85+b.z*0.875,Vector3.UP*3.309+b.z*1.315,0.125,0.132,WOOD)
	m.post(Vector3.UP*3.354,1.431,0.22,BEAM,10)
	m.post(Vector3.UP*3.654,1.267,0.39,HONEY,10)
	m.post(Vector3.UP*3.852,1.318,0.087,BEAM,10)
	m.turn(Vector3.UP*4.116,[Vector2(0.321,-0.148),Vector2(0.177,0.092),
		Vector2(0.15,0.312)],BRASS)
	for i in 3:
		var r := 1.653 - i*0.526
		m.turn(Vector3.UP*(4.421+i*0.487),[Vector2(r,0),Vector2(r,0.129),
			Vector2(r-0.587,0.618)],TEAL.lightened(i*0.067),10)
	m.post(Vector3.UP*6.277,0.056,0.835,BRASS)
	m.cut([Vector3(0,6.078,0),Vector3(1.074,6.373,0),Vector3(0,6.555,0)],
		Vector3.BACK*0.057,TERRA)


static func _wall(m: Timber) -> void:
	for j in 4:
		var count := 3+j%2
		for i in count:
			var w := 2.58/count
			var at := Vector3(-1.29+w*(i+0.5),0.187+j*0.377,0)
			m.board(at,Vector3(w-0.016,0.364,0.56),STONE.lightened(((i*7+j)%4)*0.048),
				Basis.IDENTITY,0.051)
	m.board(Vector3.UP*1.56,Vector3(2.603,0.138,0.618),BEAM)
	for x in [-1.036,-0.347,0.347,1.036]:
		m.board(Vector3(x,1.781,0),Vector3(0.482,0.329,0.621),STONE,Basis.IDENTITY,0.039)
		m.board(Vector3(x,1.935,0),Vector3(0.527,0.103,0.66),TERRA,Basis.IDENTITY,0.037)


static func _engine(parent: Node3D, m: Timber) -> void:
	m.board(Vector3.UP*0.168,Vector3(2.613,0.456,1.908),SLATE,Basis.IDENTITY,0.11)
	m.board(Vector3.UP*0.923,Vector3(2.406,1.162,1.571),IRON,Basis.IDENTITY,0.132)
	var boiler := Vector3(0.15,1.658,-0.063)
	var side := Basis(Vector3.BACK,-PI/2)
	m.post(boiler,0.64,1.996,TERRA,12,side)
	for x in [-0.845,0.12,1.105]:
		m.post(boiler+Vector3.RIGHT*(x-0.15),0.672,0.102,BRASS,12,side)
	for x in [-1.086,-0.053]:
		m.post(Vector3(x,1.046,0.827),0.055,1.287,BRASS)
	m.turn(Vector3(-0.559,1.976,0),[Vector2(0.347,0),Vector2(0.226,0.461),
		Vector2(0.226,1.056),Vector2(0.321,1.234)],SLATE)
	for y in [2.483,3.101]:
		m.post(Vector3(-0.559,y,0),0.286,0.082,BRASS)
	var dial := Vector3(0.703,1.754,0.601)
	m.post(dial,0.261,0.216,BRASS,12,FACE)
	m.post(dial+Vector3.BACK*0.112,0.218,0.026,CREAM,12,FACE)
	m.beam(dial+Vector3(0,0,0.15),dial+Vector3(0.104,0.126,0.15),0.032,0.048,TERRA)
	m.arch(Vector3(0.597,0.455,0.83),0.93,0.946,0.183,BRASS)
	var fire := Timber.new()
	fire.arch(Vector3(0.597,0.514,0.85),0.78,0.793,0.061,Color.WHITE)
	fire.mount(parent, Geo.emissive_mat(Color("ff7022"),1.8)).name = "Bara"
	for x in [0.316,0.5,0.694,0.878]:
		m.board(Vector3(x,0.848,0.877),Vector3(0.055,0.772,0.054),IRON)
	var gear := Timber.new()
	Props.wheel(gear,Vector3.ZERO,0.52,Basis.IDENTITY,BRASS,true)
	var spin := gear.mount(parent)
	spin.position = Vector3(-0.558,1.018,0.948)
	spin.name = "Roda"


## Syarat bahan bakar yang sama dengan produksi harian mesin desa.
static func drive(node: Node3D, coal: float, delta: float) -> void:
	node.get_node("Bara").visible = coal >= 2.0
	if coal >= 2.0:
		node.get_node("Roda").rotation.z += delta*1.15


static func _mine(m: Timber) -> void:
	m.arch(Vector3(0,0,0.019),2.65,2.018,0.782,BEAM)
	m.arch(Vector3(0,0,0.072),1.986,1.777,0.178,Color("211c2c"))
	for side: float in [-1,1]:
		var x := side*1.102
		m.board(Vector3(x,0.876,0.156),Vector3(0.252,1.932,0.404),WOOD)
		for y in [0.307,1.546]:
			m.board(Vector3(x,y,0.164),Vector3(0.303,0.133,0.443),IRON)
			m.post(Vector3(x,y,0.394),0.041,0.046,BRASS,6,FACE)
		m.beam(Vector3(x,1.045,0.193),Vector3(0.489*side,1.841,0.193),0.197,0.296,HONEY)
		m.board(Vector3(0.383*side,0.093,0.476),Vector3(0.083,0.107,1.181),SLATE)
		m.post(Vector3(side*0.45,0.242,0.738),0.144,0.13,IRON,10,Basis(Vector3.BACK,PI/2))
	m.board(Vector3(0,1.863,0.174),Vector3(2.778,0.299,0.43),HONEY,Basis.IDENTITY,0.09)
	m.board(Vector3(0,0.521,0.686),Vector3(1.024,0.448,0.669),SLATE,Basis.IDENTITY,0.062)
	for y in [0.366,0.732]:
		m.board(Vector3(0,y,0.691),Vector3(1.095,0.065,0.719),IRON)
	for i in 5:
		m.board(Vector3(0.163*(i-2),0.78,0.673+0.098*(i%2)),
			Vector3(0.349,0.205,0.343),IRON.lightened(0.067*(i%3)),
			Basis(Vector3.BACK,i*1.612),0.058)


static func _bench(m: Timber) -> void:
	for x in [-0.533,0.533]:
		for z in [-0.315,0.315]:
			m.board(Vector3(x,0.453,z),Vector3(0.14,0.922,0.155),BEAM)
			m.board(Vector3(x,0.23,z),Vector3(0.16,0.081,0.171),BRASS)
	for y in [0.318,0.905]:
		for i in 3:
			m.board(Vector3(0,y,0.3*(i-1)),Vector3(1.372,0.172,0.292),
				HONEY.darkened(i*0.064),Basis.IDENTITY,0.035)
	# Ragum besi dengan rahang terpisah dan engkol.
	for x in [-0.424,-0.082]:
		m.board(Vector3(x,1.145,0.215),Vector3(0.15,0.319,0.36),SLATE,Basis.IDENTITY,0.042)
	m.post(Vector3(-0.166,1.084,0.214),0.044,0.815,IRON,8,Basis(Vector3.BACK,PI/2))
	m.post(Vector3(0.221,1.09,0.214),0.031,0.494,BRASS)
	m.beam(Vector3(0.421,1.034,0.131),Vector3(0.194,1.034,-0.322),0.071,0.071,WOOD)
	m.board(Vector3(0.145,1.078,-0.289),Vector3(0.385,0.158,0.132),IRON,
		Basis(Vector3.UP,0.455),0.031)
