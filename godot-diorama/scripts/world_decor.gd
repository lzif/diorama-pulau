extends RefCounted
## Rumah, kebun dan isi pasar. Semua ukuran di ruang lokal bangunan.
const Timber = preload("res://scripts/timber.gd")
const Geo = preload("res://scripts/geo.gd")
const WALNUT := Color("59382f")
const WOOD := Color("935139")
const HONEY := Color("d18a4b")
const BRASS := Color("edb455")
const BLUE := Color("28537a")
const CREAM := Color("ffe5b4")
const COLORS := [
	Color("218c85"), Color("d7583b"), Color("8e3841"), BLUE,
	Color("805085"), Color("db8831"), Color("6a8336"), Color("cc5263")
]
const LEAVES := [Color("628c35"), Color("acc646"), Color("388157")]
const FACING := Basis(Vector3.RIGHT, PI*0.5)
static var _stall_fruit_meshes: Array[Mesh] = []

## Bidang panji penawaran miring terhadap nok supaya terbaca dari
## alun-alun dan dari arah kamera awal. Garis luar juga dipakai saat tap.
const MARKET_FLAG := Transform3D(Basis(Vector3(0.8,0,0.6), Vector3.UP,
	Vector3(-0.6,0,0.8)), Vector3(-0.56,4.0,0.51))
const FLAG_OUTLINE := [Vector2(0,-0.79), Vector2(0.66,-0.45),
	Vector2(0.66,0.67), Vector2(-0.66,0.67), Vector2(-0.66,-0.45)]


## Tiang tertancap di palang nok. Panji tinggi terpisah dari lipatan
## kain per baki, tetap bisa dipasang walau semua baki sudah kosong.
static func market_flag(m) -> void:
	var pole := MARKET_FLAG * Vector3(-0.85,0,0)
	m.post(pole-Vector3.UP*0.18, 0.063, 2.08, WALNUT)
	for y: float in [-0.91,0.83]:
		m.post(pole+Vector3.UP*y, 0.09, 0.12, BRASS)
	m.turn(pole, [Vector2(0.052,0.88),Vector2(0.126,0.96),Vector2(0.02,1.08)], BRASS, 6)
	m.board(MARKET_FLAG * Vector3(-0.08,0.74,0), Vector3(1.84,0.105,0.114),
		HONEY, MARKET_FLAG.basis)
	for x: float in [-0.46,0.46]:
		m.board(MARKET_FLAG * Vector3(x,0.70,0), Vector3(0.15,0.23,0.14),
			BRASS, MARKET_FLAG.basis)
	var hem := PackedVector3Array()
	for p in FLAG_OUTLINE:
		hem.append(MARKET_FLAG * Vector3(p.x,p.y,0.035))
	m.cut(hem, MARKET_FLAG.basis.z*0.07, BRASS)
	# Lukisan bulir di kedua muka, dibalik di sumbu tegak.
	for angle: float in [0.0,PI]:
		var side := MARKET_FLAG * Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO)
		var cloth := PackedVector3Array()
		for p in FLAG_OUTLINE:
			cloth.append(side * Vector3(p.x*0.90,p.y*0.90,0.051))
		m.cut(cloth,side.basis.z*0.02,Color("ac2432"),false)
		m.board(side * Vector3(0,-0.21,0.060),Vector3(0.058,0.63,0.021),
			BRASS,side.basis)
		for row in 3:
			var y := -0.35 + row*0.214
			for s: float in [-1.0,1.0]:
				var seed := side * Vector3(0.218*s,y+0.12,0.077)
				var along := side.basis * Vector3(0.175*s,0.132,0)
				var wide := side.basis * Vector3(-0.056,0.091*s,0)
				m.cut([seed-along,seed-wide,seed+along,seed+wide],
					side.basis.z*0.028,CREAM,false)
		m.cut([side * Vector3(0,0.16,0.077),side * Vector3(0.095,0.34,0.077),
			side * Vector3(0,0.52,0.077),side * Vector3(-0.095,0.34,0.077)],
			side.basis.z*0.028,CREAM,false)


## Daun lebar berujung lancip dari serpihan kayu tipis.
static func leaf(m, at: Vector3, ang: float, length: float, color: Color) -> void:
	var along := Vector3(cos(ang), 0, sin(ang)) * length
	var across := Vector3(-sin(ang), 0, cos(ang)) * length * 0.36
	var tip := at + along + Vector3.UP * length * 0.93
	var mid := at + along*0.48 + Vector3.UP * length * 0.66
	m.cut([at, mid+across, tip, mid-across], Vector3.UP*0.03, color)


static func window_box(m, x: float, paint: Color) -> void:
	m.board(Vector3(x,0.91,1.72), Vector3(1.12,0.23,0.38), WOOD)
	m.board(Vector3(x,1.03,1.72), Vector3(1.22,0.07,0.43), HONEY)
	for i in 3:
		var p := Vector3(x-0.36+i*0.36, 1.05, 1.77)
		for j in 3:
			leaf(m, p, j*2.0, 0.16, LEAVES[j])
		p += Vector3(0,0.19+0.065*(i%2),0.06)
		for j in 5:
			var a := j*TAU/5.0
			m.post(p+Vector3(cos(a)*0.069,sin(a)*0.069,0),0.061,0.05,
				paint if i != 1 else CREAM, 5, FACING)
		m.post(p+Vector3.BACK*0.03,0.058,0.05,BRASS,6,FACING)


## Jejak yang ikut hilang saat rumahnya roboh, termasuk jemuran dan bedeng.
static func garden(b, house: Node3D, village: Node3D, pos: Vector2,
		rot: float, idx: int, center: Vector2, house_y: float,
		scale_v: float) -> void:
	var m := Timber.new()
	var color: Color = COLORS[idx]
	var side := Vector2(cos(rot), -sin(rot)) * scale_v
	var forward := Vector2(sin(rot), cos(rot)) * scale_v
	var end := pos + side * 3.22 + forward
	var floor_y: float = (b._ground_y(end.x, end.y)-house_y)/scale_v
	var bed := Vector3(3.27,floor_y,0.15)
	m.board(bed+Vector3.UP*0.04,Vector3(0.87,0.28,2.84),Color("684638"))
	for x: float in [-0.45,0.45]:
		m.board(bed+Vector3(x,0.1,0),Vector3(0.09,0.36,2.9),WOOD)
	for z: float in [-1.4,1.4]:
		m.board(bed+Vector3(0,0.1,z),Vector3(0.96,0.36,0.09),WOOD)
	for i in 4:
		var stem := bed + Vector3(0.1*(-1 if i%2 else 1),0.16,0.66*(i-1.5))
		for j in 6:
			leaf(m,stem,j*1.05+i+idx,0.31+0.08*(j%2),LEAVES[j%3])
		if idx%3 != 0:
			m.turn(stem,[Vector2(0.08,0.2),Vector2(0.21,0.33),
				Vector2(0.15,0.47),Vector2(0.06,0.51)],
				Color("eb8934") if idx%3 == 1 else Color("abcf56"))
			m.post(stem+Vector3.UP*0.53,0.041,0.13,LEAVES[0],5)
	# Pagar berujung runcing, lubang masuk di sisi pintu.
	for z: float in [1.67,-1.67]:
		var edge := bed + Vector3(0,0,z)
		m.board(edge+Vector3.UP*0.38,Vector3(1.38,0.11,0.07),WALNUT)
		for j in 5:
			var p := edge + Vector3((j-2)*0.29,0,0.08)
			var h := 0.67 - 0.13*(j%2)
			m.cut([p+Vector3(-0.091,-0.08,0), p+Vector3(0.091,-0.08,0),
				p+Vector3(0.091,h,0), p+Vector3(0,h+0.12,0),
				p+Vector3(-0.091,h,0)],Vector3.BACK*0.09,HONEY.darkened(j%2*0.11))
	# Lampion kaca di gerbang kebun, redup di bawah matahari.
	if idx == 1 or idx == 5:
		var p := bed + Vector3(0,0,1.72)
		m.post(p+Vector3.UP*0.59,0.067,1.22,WALNUT)
		m.post(p+Vector3.UP*1.2,0.18,0.075,BRASS)
		m.turn(p,[Vector2(0.21,1.49),Vector2(0.04,1.67)],BLUE)
		var mat := Geo.emissive_mat(Color("ffae58"))
		b.lamp_mats.append(mat)
		var lamp_glass := Geo.cyl(house,p+Vector3.UP*1.35,0.129,0.29,
			Color.WHITE,Vector3.ZERO,6,mat)
		lamp_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp_glass.set_meta("no_shadow", true)
	var left := pos - side*2.7
	var y: float = (b._ground_y(left.x,left.y)-house_y)/scale_v
	if idx%2:
		_laundry(m,Vector3(-2.77,y,0),color)
	else:
		_logs(m,Vector3(-2.25,y,-0.2))
	m.mount(house)
	var stones := Timber.new()
	for i in 4:
		var p := pos.lerp(center,0.23+i*0.116) - side*(0.73-0.22*i)
		var h: float = b._ground_y(p.x,p.y)
		stones.post(Vector3(p.x,h+0.035,p.y),0.41-(i%2)*0.07,0.08,
			Color("b89c7c").lightened(0.065*(i%3)),7,Basis(Vector3.UP,i*2.31))
	stones.mount(village)


static func _laundry(m, p: Vector3, color: Color) -> void:
	for z: float in [-1.35,1.35]:
		m.post(p+Vector3(0,0.94,z),0.056,2.11,WOOD)
		m.post(p+Vector3(0,1.92,z),0.08,0.11,HONEY)
	for i in 3:
		var z := (i-1)*0.90
		var y := 1.79+absf(z)*0.09
		var dye: Color = [color,CREAM,Color("ed9c3c")][i]
		var top := p+Vector3(0,y,z)
		var bottom := top+Vector3(0.09,-0.67+0.13*(i%2),0)
		var side := Vector3.BACK*0.33
		m.beam(top+Vector3(0,-0.083*(i-1),-0.46), top+Vector3(0,0.083*(i-1),0.46),
			0.032,0.032,WALNUT)
		m.cut([top-side,top+side,bottom+side,bottom-side],Vector3.RIGHT*0.047,dye)
		m.board(bottom+Vector3(-0.018,0.065,0),Vector3(0.071,0.072,0.66),
			CREAM if i != 1 else color)
		for s: float in [-1.0,1.0]:
			m.board(top+Vector3(0,0,s*0.23),Vector3(0.095,0.18,0.06),HONEY)


static func _logs(m, p: Vector3) -> void:
	m.board(p+Vector3.UP*0.11,Vector3(0.79,0.25,1.83),WALNUT)
	for i in 3:
		for j in 3-i:
			var at := p+Vector3((j-1+i*0.5)*0.26,0.35+0.235*i,0)
			m.post(at,0.145,1.71,WOOD,7,FACING)
			m.post(at+Vector3.BACK*0.855,0.118,0.04,HONEY,7,FACING)


## Panji kain tebal terlipat di atas nok, satu per baki terisi.
## Bidang merah tua dan cap tiga bulir krem terbaca dari dua sisi,
## ujung bawah bergerigi. Semua masuk mesh isi lapak yang dicache,
## jadi tidak ada node atau draw call tambahan.
static func _stall_pennant(m, center_x: float) -> void:
	var cloth := Color("7e2f2b")
	var cream := Color("ffe5b4")
	# Gulungan lipatan di puncak nok, sedikit menonjol dari garis atap.
	m.board(Vector3(center_x,3.075,0),Vector3(0.65,0.13,0.20),cloth,
		Basis.IDENTITY,0.045)
	m.board(Vector3(center_x,3.145,0),Vector3(0.65,0.035,0.12),cream,
		Basis.IDENTITY,0.015)
	for side: float in [-1.0,1.0]:
		# Panel mengikuti lereng tenda. Titik bawah dibuat bergerigi
		# supaya siluetnya tetap kain walau dilihat dari kamera dewa.
		var top_y := 3.045
		var top_z := side * 0.055
		var panel := PackedVector3Array()
		panel.append(Vector3(center_x - 0.325, top_y, top_z))
		panel.append(Vector3(center_x + 0.325, top_y, top_z))
		for i in range(6,-1,-1):
			var fx := -0.325 + float(i) * 0.65 / 6.0
			var tooth := 0.075 if i % 2 == 0 else 0.0
			panel.append(Vector3(center_x + fx,
				2.60 + tooth, side * (0.50 - tooth * 0.72)))
		# Ekstrusi ke arah dalam tenda memberi ketebalan kain.
		var inward := Vector3(0,0.055,-side * 0.075)
		m.cut(panel, inward, cloth)
		# Cap tiga bulir: batang krem miring dan tiga biji lonjong
		# sebagai belah ketupat kecil di permukaan luar panel.
		var normal := Vector3(0,0.72,side * 0.69).normalized()
		var face := Vector3(center_x,2.84,side * 0.29) + normal * 0.012
		var along := Vector3(0,-0.69,side * 0.72).normalized()
		for i in 3:
			var grain := face + Vector3.RIGHT * (float(i) - 1.0) * 0.145 \
				+ along * (0.055 - absf(float(i) - 1.0) * 0.075)
			var up := along * 0.105
			var wide := Vector3.RIGHT * 0.052
			m.cut([grain - up, grain + wide, grain + up, grain - wide],
				-normal * 0.018, cream)
		m.beam(face + along * 0.16, face - along * 0.17,
			0.035,0.018,cream)


## Tiga mesh persediaan dipakai ulang. Baki tengah terisi lebih dulu.
## Buah dibuat dua tinggi dengan celah, satu menonjol di atas tumpukan,
## dan tiap baki terisi mendapat satu panji di atas nok.
static func stall_fruit_mesh(trays: int) -> Mesh:
	if trays <= 0:
		return null
	while _stall_fruit_meshes.size() < 3:
		var count := _stall_fruit_meshes.size()+1
		var m := Timber.new()
		for t in count:
			var x: float = [0.0,-0.85,0.85][t]
			var color: Color = [Color("eb5538"),Color("a4c739"),Color("ffb42e")][t]
			# Tiga buah bawah bercelah dan satu buah atas. Pola lama
			# enam buah kembar tertutup tenda dan terlihat selalu penuh.
			var spots := [
				Vector3(x - 0.19,1.02,-0.10),
				Vector3(x + 0.20,1.02,0.02),
				Vector3(x - 0.05,1.02,0.36),
				Vector3(x + 0.03,1.245,0.12),
			]
			for i in spots.size():
				var fruit: Vector3 = spots[i]
				var lift := 0.035 * float(i % 3)
				m.turn(fruit,[Vector2(0.112,0), Vector2(0.168,0.125),
					Vector2(0.136,0.238),Vector2(0.061,0.272)],
					color.lightened(lift))
				if i == 1 or i == 3:
					leaf(m,fruit+Vector3.UP*0.245,i*2.34+1,0.14,LEAVES[i%3])
			_stall_pennant(m,x)
		_stall_fruit_meshes.append(m.mesh())
	return _stall_fruit_meshes[mini(trays,3)-1]


static func stall_fruit_node(trays: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "StallFruit"
	mi.set_meta("no_batch", true)
	mi.mesh = stall_fruit_mesh(trays)
	mi.visible = trays > 0
	return mi
