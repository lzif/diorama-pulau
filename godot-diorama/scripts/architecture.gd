extends RefCounted
## Bengkel miniatur. Posisi, skala, collider dan kait simulasi tetap
## ditentukan di sini. Pembuat profil hanya perlu ruang lokal model.
const Geo = preload("res://scripts/geo.gd")
const Props = preload("res://scripts/props.gd")
const Timber = preload("res://scripts/timber.gd")
const Decor = preload("res://scripts/world_decor.gd")
const Shingles = preload("res://scripts/shingles.gd")
const Landmarks = preload("res://scripts/landmarks.gd")

const WALNUT := Color("55332d")
const HONEY := Color("d69250")
const OAK := Color("945338")
const IRON := Color("36374a")
const BRASS := Color("f4b958")
const COPPER := Color("bd623a")
const STONE := Color("ae9490")
const BUTTER := Color("ffe5ad")
const PLASTER := [Color("ffe1a3"), Color("fbcb99"), Color("f9e8bc"), Color("ffda9b")]
const ROOFS := [Color("b43c30"),Color("d76039"),Color("35577a"),Color("a53c38")]
const FACING := Basis(Vector3.RIGHT, PI*0.5)
const SIDE := Basis(Vector3.FORWARD, PI*0.5)

var b


func _root(parent: Node3D, pos: Vector3, angle := 0.0, size := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = angle
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	return root


func _build_house(parent: Node3D, pos: Vector3, rot_y: float, s: float, idx: int = 0) -> Node3D:
	var house := _root(parent,pos+Vector3.DOWN*0.08,rot_y,s)
	# Pertahankan urutan undian dunia. Tata letak pohon dan ID sim
	# bergantung pada seed setelah dua desa selesai digambar.
	var plaster: Color = PLASTER[b.rng.randi_range(0,3)]
	var roof: Color = ROOFS[(b.rng.randi_range(0,3)+idx)%4]
	var chimney: bool = b.rng.randf() < 0.6
	var accent: Color = Decor.COLORS[idx]
	var rise: float = [1.49,1.89,1.68,2.12][idx%4]
	var eave := 2.49 + 0.19*(idx%2)
	var m := Timber.new()
	var glass := Timber.new()
	b._foundation(house,Vector2(3.93,3.36))
	m.board(Vector3(0,0.34,0),Vector3(4.03,0.19,3.49),WALNUT)
	m.board(Vector3(0,eave*0.5,0),Vector3(3.6,eave,3.02),plaster)
	Shingles.roof(m,eave,Vector3(4.37,rise,3.76),roof,plaster)
	# Sudut rangka, lis, dan jendela samping juga terbaca dari luar desa.
	for sign_x: float in [-1.0,1.0]:
		for z: float in [-1.47,1.47]:
			m.board(Vector3(sign_x*1.76,eave*0.5,z),Vector3(0.20,eave,0.21),WALNUT)
			m.beam(Vector3(sign_x*1.77,eave-0.68,z),
				Vector3(sign_x*1.77,eave,z*0.58),0.125,0.145,OAK)
		m.board(Vector3(sign_x*1.81,1.53,0),Vector3(0.10,1.09,0.83),WALNUT)
		glass.board(Vector3(sign_x*1.864,1.53,0),Vector3(0.034,0.92,0.67),Color.WHITE)
		m.board(Vector3(sign_x*1.89,1.53,0),Vector3(0.04,0.96,0.071),HONEY)
		m.board(Vector3(sign_x*1.89,1.62,0),Vector3(0.04,0.072,0.7),HONEY)
		m.board(Vector3(sign_x*1.77,eave-0.1,0),Vector3(0.19,0.22,3.04),WALNUT)
		m.board(Vector3(0,eave-0.11,sign_x*1.534), Vector3(3.6,0.23,0.18),WALNUT)
		# Jendela loteng bundar dalam bingkai kayu.
		var eye := Vector3(0,eave+0.32,sign_x*1.562)
		m.post(eye,0.322,0.16,OAK,12,FACING)
		glass.post(eye+Vector3.BACK*sign_x*0.08,0.232,0.053,Color.WHITE,12,FACING)
		for a in 2:
			m.board(eye+Vector3.BACK*sign_x*0.13,Vector3(0.055,0.49,0.056),HONEY,
				Basis(Vector3.BACK,PI*a/2.0))
	# Silang bingkai di belakang. Pintu lengkung, engsel, dan dua anak tangga.
	for x: float in [-0.92,0.92]:
		m.beam(Vector3(x*1.84,0.43,-1.521),Vector3(0,eave-0.14,-1.521),0.14,0.097,OAK)
	var mirror := 1.0 if idx%3 else -1.0
	var door := Vector3(-0.74*mirror,0.42,1.63)
	m.arch(door,1.22,1.90,0.15,WALNUT)
	m.arch(door+Vector3.BACK*0.036,1.0,1.79,0.045,accent)
	for i in 2:
		m.board(door+Vector3(0,-0.28+i*0.15,0.49-i*0.17),
			Vector3(1.54-i*0.18,0.25,0.39),HONEY.darkened(i*0.13),Basis.IDENTITY,0.056)
		m.board(door+Vector3(-0.32*mirror,0.28+0.87*i,0.054),Vector3(0.37,0.077,0.057),IRON)
	m.post(door+Vector3(0.326*mirror,0.72,0.091),0.073,0.12,BRASS,8,FACING)
	m.post(door+Vector3(0,1.37,0.062),0.191,0.07,HONEY,8,FACING)
	glass.post(door+Vector3(0,1.37,0.105),0.14,0.023,Color.WHITE,8,FACING)
	var x := 0.77*mirror
	m.board(Vector3(x,1.56,1.561),Vector3(1.04,1.13,0.14),WALNUT,Basis.IDENTITY,0.09)
	glass.board(Vector3(x,1.56,1.633),Vector3(0.86,0.94,0.038),Color.WHITE)
	m.board(Vector3(x,1.55,1.682),Vector3(0.069,0.98,0.074),HONEY)
	m.board(Vector3(x,1.67,1.682),Vector3(0.87,0.066,0.074),HONEY)
	for d: float in [-1.0,1.0]:
		m.board(Vector3(x+d*0.659,1.55,1.573),Vector3(0.25,1.02,0.11),accent,
			Basis.IDENTITY,0.055)
		for k in 2:
			m.board(Vector3(x+d*0.659,1.22+k*0.65,1.638),Vector3(0.24,0.074,0.052),OAK)
	Decor.window_box(m,x,Decor.COLORS[(idx+2)%8])
	if chimney:
		var p := Vector3(0.85*mirror,eave+rise,-0.68)
		m.board(p+Vector3.DOWN*0.61,Vector3(0.54,2.14,0.55),Color("9a5142"))
		for j in 4:
			m.board(p+Vector3.UP*(0.4-j*0.36),Vector3(0.584,0.085,0.594),OAK)
		m.board(p+Vector3.UP*0.54,Vector3(0.71,0.16,0.71),BUTTER)
		m.board(p+Vector3.UP*0.615,Vector3(0.421,0.035,0.42),IRON)
		_add_smoke(house,p+Vector3.UP*0.67,0.54,7)
	m.mount(house)
	if idx%2 == 0:
		Props.crate(house,Vector3(2.28,0.09,0.66),0.83)
	else:
		Props.barrel(house,Vector3(2.21,0.09,0),0.88)
	var win := Geo.emissive_mat(Color("ffaf52"),0.25)
	b.window_mats.append(win)
	glass.mount(house,win)
	var collider := Geo.collider_box(parent,pos+Vector3.UP*1.6*s,Vector3(3.9,4.4,3.3)*s,rot_y)
	b._register_fadeable(house,pos+Vector3.UP*2.0*s,Vector3(2.6,2.3,2.3)*s,collider)
	return house


func _build_temple(parent: Node3D, pos: Vector3, s: float) -> void:
	var temple := _root(parent,pos+Vector3.DOWN*0.08,0,s)
	b._foundation(temple,Vector2(7.9,6.9),0.30)
	Landmarks.temple(b,temple)
	var collider := Geo.collider_box(parent,pos+Vector3.UP*2.4*s,Vector3(7,5.6,6)*s)
	b._register_fadeable(temple,pos+Vector3.UP*2.7*s,Vector3(4.1,3.0,3.5)*s,collider)


func _build_workshop(parent: Node3D, pos: Vector3, rot_y: float,
		s: float, village_tag: String = "A") -> void:
	var shop := _root(parent,pos+Vector3.DOWN*0.08,rot_y,s)
	b._foundation(shop,Vector2(6.0,4.8))
	Landmarks.shop(b,shop,village_tag)
	Props.cart(shop,Vector3(-3.62,0.09,0.41),-0.08)
	_add_smoke(shop,Vector3(2.19,7.25,-1.2),1.16,15,"bengkel",village_tag)
	var collider := Geo.collider_box(parent,pos+Vector3.UP*2.4*s,Vector3(7.6,5.8,5.0)*s,rot_y)
	b._register_fadeable(shop,pos+Vector3.UP*2.6*s,Vector3(4.2,2.9,3.0)*s,collider)


func _build_well(parent: Node3D, pos: Vector3, village_tag: String = "A") -> void:
	var well := _root(parent,pos)
	var m := Timber.new()
	# Tiga lapis batu berselang membentuk cincin berongga.
	for j in 3:
		var r := 1.27 if j == 2 else 1.18
		var y := [0.46,0.76,0.965][j] as float
		for i in 14:
			var a := (i+j*0.5)*TAU/14
			var p := Vector3(sin(a-0.216),0,cos(a-0.216))
			var q := Vector3(sin(a+0.216),0,cos(a+0.216))
			var h := Vector3.UP * y
			var block := STONE.lightened(0.051*((i*7+j)%5)+0.14*(j/2))
			m.cut([p*r+h,q*r+h,q*0.855+h,p*0.855+h],
				Vector3.UP*[0.42,0.292,0.2][j],block)
	# Gelombang kecil di bawah tali ember, air tidak menutup bibir batu.
	var mat := Geo.emissive_mat(Color("257f99"),0.19)
	var water := Geo.cyl(well,Vector3(0,0.792,0),0.88,0.07,Color.WHITE,Vector3.ZERO,24,mat)
	var shimmer := ShaderMaterial.new()
	shimmer.shader = preload("res://scripts/well_water.gdshader")
	water.material_override = shimmer
	water.set_meta("no_batch",true)
	for x: float in [-1.055,1.055]:
		m.board(Vector3(x,1.76,0),Vector3(0.194,1.96,0.23),OAK)
		m.board(Vector3(x,1.12,0),Vector3(0.244,0.25,0.269),WALNUT)
		m.board(Vector3(x,1.27,0),Vector3(0.259,0.06,0.282),BRASS)
		m.beam(Vector3(x,2.22,0),Vector3(x*0.55,2.7,0),0.125,0.131,HONEY)
	m.board(Vector3(0,2.68,0),Vector3(2.56,0.165,0.57),WALNUT)
	m.post(Vector3(0,2.21,0),0.087,2.7,WALNUT,10,SIDE)
	m.post(Vector3(-1.34,2.21,0),0.145,0.11,BRASS,8,SIDE)
	m.board(Vector3(-1.426,1.99,0),Vector3(0.1,0.54,0.11),IRON)
	m.post(Vector3(-1.531,1.78,0),0.073,0.35,HONEY,8,SIDE)
	for i in 7:
		m.post(Vector3(0.08*i,2.21,0),0.136,0.078,HONEY.lightened(0.15*(i%2)),8,SIDE)
	m.post(Vector3(0.463,1.895,0.1),0.026,0.607,HONEY,6)
	var tub := Vector3(0.463,1.09,0.1)
	m.turn(tub,[Vector2(0.164,0),Vector2(0.225,0.32),
		Vector2(0.192,0.337),Vector2(0.141,0.117)],OAK)
	for i in 2:
		m.post(tub+Vector3.UP*(0.048+i*0.228),0.188+i*0.041,0.042,IRON)
		m.beam(tub+Vector3(-0.202+0.404*i,0.31,0),tub+Vector3.UP*0.56,0.028,0.03,IRON)
	Shingles.roof(m,2.74,Vector3(2.85,0.71,1.33),
		ROOFS[0] if village_tag == "A" else ROOFS[2],HONEY,3,4)
	# Pompa uap berkelir pernis hijau dengan manometer kuningan.
	var pump := Vector3(1.79,0.08,0.49)
	m.post(pump+Vector3.UP*0.085,0.481,0.24,IRON)
	m.turn(pump,[Vector2(0.361,0.17),Vector2(0.33,0.89),Vector2(0.28,1.02),
		Vector2(0.155,1.08),Vector2(0.149,1.87)],Color("187069"),10)
	for i in 2:
		m.post(pump+Vector3.UP*(0.25+i*0.618),0.36,0.089,BRASS,10)
	m.post(pump+Vector3.UP*1.85,0.194,0.105,COPPER,10)
	m.post(pump+Vector3(0,0.68,0.36),0.193,0.114,BRASS,12,FACING)
	m.post(pump+Vector3(0,0.68,0.424),0.14,0.05,BUTTER,12,FACING)
	m.beam(pump+Vector3(0,0.68,0.463),pump+Vector3(-0.066,0.78,0.463),0.025,0.021,IRON)
	m.post(pump+Vector3(-0.48,1.28,0),0.083,1.05,COPPER,8,SIDE)
	m.post(pump+Vector3(-0.94,1.121,0),0.086,0.44,COPPER)
	m.mount(well)
	_add_smoke(well,pump+Vector3.UP*1.947,0.38,6,"pompa",village_tag)
	var collider := Geo.collider_box(well,Vector3(0.4,1.1,0.2),Vector3(3.4,2.4,2.4))
	b._register_fadeable(well,pos+Vector3(0.4,1.6,0.2),Vector3(2.0,1.9,1.5),collider)


func _build_lamp(parent: Node3D, pos: Vector3, with_light: bool) -> void:
	var lamp := _root(parent,pos)
	var m := Timber.new()
	m.turn(Vector3.ZERO,[Vector2(0.288,-0.04),Vector2(0.255,0.25),
		Vector2(0.157,0.36),Vector2(0.122,0.56)],IRON)
	m.post(Vector3.UP*1.452,0.092,2.055,OAK)
	for z in [0.43,2.16]:
		m.post(Vector3.UP*z,0.133,0.086,BRASS)
	m.turn(Vector3.ZERO,[Vector2(0.087,2.23),Vector2(0.209,2.37),
		Vector2(0.21,2.433)],IRON,6)
	m.post(Vector3.UP*2.452,0.223,0.056,BRASS,6)
	for i in 6:
		var a := TAU * (i + 0.5) / 6
		var d := Vector3(cos(a),0,sin(a))
		m.beam(d*0.182+Vector3.UP*2.45,d*0.237+Vector3.UP*2.929,0.042,0.042,IRON)
	m.turn(Vector3.ZERO,[Vector2(0.27,2.89),Vector2(0.342,2.953),
		Vector2(0.138,3.063),Vector2(0.044,3.201)],IRON,6)
	m.post(Vector3.UP*2.894,0.285,0.051,BRASS,6)
	m.turn(Vector3.ZERO,[Vector2(0.047,3.15),Vector2(0.084,3.234),Vector2(0.023,3.306)],BRASS)
	m.mount(lamp)
	var glass := Geo.emissive_mat(Color("ffae4a"),0.4)
	b.lamp_mats.append(glass)
	Geo.cyl(lamp,Vector3(0,2.681,0),0.177,0.437,Color.WHITE,Vector3.ZERO,6,glass,0.219)
	var center := Geo.VILLAGE_A if pos.x < 0 else Geo.VILLAGE_B
	if absf(pos.x-center.x-5.2) < 0.01 and absf(pos.z-center.y) < 0.01:
		Props.sign(lamp, Vector3(0.24,0,1.18), 0.0 if pos.x < 0 else PI)
	var pole_body := StaticBody3D.new()
	var pole_shape := CollisionShape3D.new()
	var pole_cyl := CylinderShape3D.new()
	pole_cyl.radius = 0.20
	pole_cyl.height = 2.7
	pole_shape.shape = pole_cyl
	pole_shape.position = Vector3(0,1.35,0)
	pole_body.add_child(pole_shape)
	lamp.add_child(pole_body)
	b._register_fadeable(lamp,pos+Vector3.UP*1.6,Vector3(0.45,1.7,0.45))
	if with_light:
		var light := OmniLight3D.new()
		light.position = Vector3(0,2.75,0)
		light.light_color = Color("ffaa51")
		light.light_energy = 0.0
		light.omni_range = 7.5
		light.omni_attenuation = 1.1
		light.shadow_enabled = false
		lamp.add_child(light)
		b.lamp_lights.append(light)


func _build_market_stall(parent: Node3D,pos: Vector3,rot_y: float,
		village_tag: String = "A") -> void:
	var stall := _root(parent,pos,rot_y)
	var m := Timber.new()
	var canopy: Color = [Color("d44d37"),Color("248682"),
		Color("e79b2a")][b.rng.randi_range(0,2)]
	for x: float in [-1.236,1.236]:
		for z: float in [-0.645,0.645]:
			m.board(Vector3(x,1.263,z),Vector3(0.13,2.55,0.13),WALNUT)
			m.board(Vector3(x,0.23,z),Vector3(0.179,0.396,0.179),OAK)
			m.board(Vector3(x,2.24,z),Vector3(0.164,0.13,0.164),BRASS)
		m.beam(Vector3(x,2.41,-0.88),Vector3(x,2.91,0),0.115,0.105,OAK)
		m.beam(Vector3(x,2.41,0.88),Vector3(x,2.91,0),0.115,0.105,OAK)
	for z: float in [-0.704,0.704]:
		m.board(Vector3(0,2.438,z),Vector3(2.78,0.143,0.151),HONEY)
		for i in 3:
			m.board(Vector3(0,0.342+0.166*i,z),Vector3(2.53,0.156,0.078),
				OAK.lightened(i*0.053))
		for x: float in [-1.19,0,1.19]:
			m.board(Vector3(x,0.50,z*1.08),Vector3(0.103,0.63,0.079),HONEY)
	m.post(Vector3(0,2.843,0),0.083,3.211,WALNUT,8,SIDE)
	for i in 5:
		m.board(Vector3(0,0.805,-0.67+i*0.334),Vector3(2.89,0.13,0.33),
			HONEY.darkened(0.07*(i%3)))
	# Tenda kain melengkung dan pinggir bergelombang di kedua sisi.
	for i in 7:
		var color := canopy if i%2 == 0 else BUTTER
		var x := (i-3)*0.447
		for sign_z: float in [-1.0,1.0]:
			for j in 4:
				var za := j*0.25
				var zb := za+0.25
				var a := Vector3(x,2.43+0.564*pow(1-za,1.55),sign_z*za)
				var c := Vector3(x,2.43+0.564*pow(1-zb,1.55),sign_z*zb)
				var dx := Vector3.RIGHT*0.2235*sign_z
				m.cut([a-dx,c-dx,c+dx,a+dx],Vector3.UP*0.075,color)
			var edge := Vector3(x,2.43,sign_z)
			var hem := PackedVector3Array()
			hem.append(edge+Vector3.LEFT*0.224)
			for k in 7:
				var ang := k*PI/6
				hem.append(edge+Vector3(-0.224*cos(ang),-0.125-0.131*sin(ang),0))
			hem.append(edge+Vector3.RIGHT*0.224)
			m.cut(hem,Vector3.BACK*0.053,color)
	# Talinya dilengkungkan oleh berat panji. Baki kosong tetap tampak.
	for i in 5:
		var a := Vector3((i-2)*0.448,1.932+0.041*(i-2)*(i-2),0.88)
		m.cut([a+Vector3.LEFT*0.166,a+Vector3.DOWN*0.244,a+Vector3.RIGHT*0.166],
			Vector3.BACK*0.042,Decor.COLORS[(i+1)%8])
		m.beam(a-Vector3(0.248,0.039*(i-2),0),a+Vector3(0.248,0.039*(i-2),0),0.041,0.052,WALNUT)
	for x: float in [-0.85,0,0.85]:
		m.board(Vector3(x,0.942,0.13),Vector3(0.8,0.15,1.009),WALNUT)
		for i: float in [-1.0,1.0]:
			m.board(Vector3(x+i*0.371,1.017,0.13),Vector3(0.055,0.185,1.03),HONEY)
			m.board(Vector3(x,1.017,0.13+i*0.482),Vector3(0.741,0.185,0.076),OAK)
	var hook := Vector3(1.307,1.926,0.867)
	m.post(hook+Vector3.UP*0.368,0.025,0.487,WALNUT)
	for j in 2:
		m.post(hook+Vector3.UP*(j*0.297-0.149),0.143,0.064,IRON)
	m.mount(stall)
	var mat := Geo.emissive_mat(Color("ffa244"))
	b.lamp_mats.append(mat)
	Geo.cyl(stall,hook,0.122,0.266,Color.WHITE,Vector3.ZERO,8,mat)
	Props.sack(stall,Vector3(1.492,0.036,-0.169),0.87)
	var fruit := Decor.stall_fruit_node(3)
	stall.add_child(fruit)
	b.stalls.append({"node":fruit,"root":stall,"village":village_tag,"trays":3})
	var collider := Geo.collider_box(parent,pos+Vector3.UP*1.1,Vector3(2.8,2.4,1.8),rot_y)
	b._register_fadeable(stall,pos+Vector3.UP*1.4,Vector3(1.8,1.5,1.2),collider)


func _add_smoke(parent: Node3D, pos: Vector3, scale_v: float, amount: int,
		kind: String = "rumah", village_tag: String = "") -> void:
	var particles := CPUParticles3D.new()
	particles.position = pos
	particles.amount = amount
	particles.lifetime = 2.85
	particles.preprocess = 2.4
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.07 * scale_v
	particles.direction = Vector3(0.4,1,0.15)
	particles.spread = 13.0
	particles.initial_velocity_min = 0.88*scale_v
	particles.initial_velocity_max = 1.52*scale_v
	particles.gravity = Vector3(0.42,0.17,0.093)
	particles.scale_amount_min = scale_v*0.82
	particles.scale_amount_max = scale_v*1.35
	var growth := Curve.new()
	growth.add_point(Vector2(0,0.19))
	growth.add_point(Vector2(0.57,0.84))
	growth.add_point(Vector2(1,1))
	particles.scale_amount_curve = growth
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0,0.24,1])
	fade.colors = PackedColorArray([Color(0.82,0.66,0.54,0.06),Color(1,0.92,0.8,0.38),Color(1,1,1,0)])
	particles.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 0.48
	puff.height = 0.87
	puff.radial_segments = 6
	puff.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = mat
	particles.mesh = puff
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	b.smokes.append({"node":particles,"kind":kind,"village":village_tag})
