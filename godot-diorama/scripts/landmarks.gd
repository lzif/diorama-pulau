extends RefCounted
## Dua kutub di tiap desa. Satu material cahaya untuk seluruh ukiran
## kuil, satu roda bergerak dan satu lidah api untuk tungku.
const Timber = preload("res://scripts/timber.gd")
const Geo = preload("res://scripts/geo.gd")
const Props = preload("res://scripts/props.gd")
const Shingles = preload("res://scripts/shingles.gd")
const WALNUT := Color("57312f")
const OAK := Color("a05237")
const BRASS := Color("f1b858")
const COPPER := Color("c76c39")
const TEAL := Color("19807e")
const DARK := Color("194551")
const INK := Color("28253a")
const CREAM := Color("fee6af")
const STONE := Color("b19382")
const FACING := Basis(Vector3.RIGHT, PI*0.5)
const SIDE := Basis(Vector3.FORWARD, PI*0.5)


static func _light(b, root: Node3D, at: Vector3, kind: String, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.set_meta("kutub",kind)
	light.position = at
	light.light_color = color
	light.omni_range = 6.7
	light.omni_attenuation = 1.24
	light.shadow_enabled = false
	root.add_child(light)
	b.lamp_lights.append(light)
	return light


## Panji berbentuk perisai. UV menandai jarak ke palang sehingga
## pangkal tidak lepas ketika ujung kain tertiup.
static func _flags(root: Node3D, anchors: Array, color: Color) -> void:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for anchor in anchors:
		for i in 7:
			for j in 5:
				var uv := Vector2(j/4.0,i/6.0)
				var drop := 1.34*uv.y
				if i == 6:
					drop += 0.37-absf(uv.x-0.5)*0.74
				cloth.set_uv(uv)
				cloth.set_normal(Vector3.BACK)
				cloth.add_vertex(anchor + Vector3((uv.x-0.5)*0.874,-drop,0))
				if i < 6 and j < 4:
					for k in [0,1,6,0,6,5]:
						cloth.add_index(index+k)
				index += 1
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/pennant.gdshader")
	mat.set_shader_parameter("dye",color)
	var flag := MeshInstance3D.new()
	flag.mesh = cloth.commit()
	flag.material_override = mat
	flag.set_meta("no_batch",true)
	root.add_child(flag)


static func _rune(m, anchor: Vector3, s: float) -> void:
	var x := Vector3.RIGHT*0.279*s
	var y := Vector3.UP*0.322*s
	for d: float in [-1.0,1.0]:
		m.beam(anchor+x*d,anchor+y,0.067*s,0.081*s,Color.WHITE)
		m.beam(anchor+x*d,anchor-y,0.067*s,0.081*s,Color.WHITE)
		m.beam(anchor+y*d,anchor+y*d*1.94,0.065*s,0.064*s,Color.WHITE)
		m.beam(anchor+y*d*1.65,anchor+y*d*2.03+x*d*0.54,0.065*s,0.064*s,Color.WHITE)
	m.post(anchor,0.093*s,0.104*s,Color.WHITE,4,FACING)


static func temple(b, root: Node3D) -> void:
	var m := Timber.new()
	var carving := Timber.new()
	for j in 3:
		m.board(Vector3(0,0.266+j*0.28,0),Vector3(7.74-j*0.458,0.319,6.74-j*0.425),
			STONE.lightened(0.074*j),Basis.IDENTITY,0.105)
	# Ambang bertatah kuningan dan relung gelap di belakang altar.
	m.board(Vector3(0,2.556,-2.211),Vector3(5.6,3.296,0.467),DARK)
	m.arch(Vector3(0,0.98,-1.921),3.8,3.263,0.235,BRASS)
	m.arch(Vector3(0,0.974,-1.846),3.56,3.145,0.11,INK)
	for x: float in [-2.66,2.66]:
		for z: float in [-2.21,0,2.21]:
			var foot := Vector3(x,0.94,z)
			m.turn(foot,[Vector2(0.53,0),Vector2(0.49,0.394),Vector2(0.324,0.52),
				Vector2(0.264,2.564),Vector2(0.48,2.86),Vector2(0.5,3.25)],CREAM)
			for y: float in [0.54,2.55]:
				m.post(foot+Vector3.UP*y,0.389,0.14,BRASS)
			m.post(foot+Vector3.UP*0.26,0.513,0.094,TEAL)
		m.board(Vector3(x,3.962,0),Vector3(0.682,0.58,5.24),WALNUT)
		m.board(Vector3(x,3.957,0),Vector3(0.728,0.102,5.276),BRASS)
		m.beam(Vector3(x,3.253,2.21),Vector3(x*0.48,4.218,2.21),0.34,0.251,DARK)
		# Pilar segel di luar tangga. Simbol terukir bercahaya.
		var p := Vector3(x*1.226,0.656,2.76)
		m.board(p+Vector3.UP,Vector3(0.708,2.262,0.617),DARK,Basis.IDENTITY,0.233)
		m.board(p+Vector3.UP*0.227,Vector3(0.84,0.289,0.768),BRASS)
		m.post(p+Vector3.UP*2.102,0.244,0.194,BRASS,4)
		carving.turn(p,[Vector2(0.054,2.143),Vector2(0.161,2.32),Vector2(0.021,2.56)],Color.WHITE,5)
		_rune(carving,p+Vector3(0,1.153,0.339),0.922)
	for z: float in [-2.21,2.21]:
		m.board(Vector3(0,4.168,z),Vector3(6.541,0.524,0.59),DARK)
		m.board(Vector3(0,4.106,z),Vector3(6.642,0.083,0.645),BRASS)
	# Dua atap bertepi mekar. Pinggang menara berkelir batu hijau.
	for j in 2:
		var origin := Vector3(0,4.219+2.013*j,0)
		var r := 4.239-2.274*j
		var pitch := 1.46+0.43*j
		m.turn(origin,[Vector2(r*0.935,0),Vector2(r,0.184),Vector2(r,0.296),
			Vector2(r*0.422,pitch*0.632),Vector2(r*0.274,pitch)],
			TEAL if j==0 else DARK,8)
		m.post(origin+Vector3.UP*0.215,r+0.043,0.109,BRASS)
		for i in 8:
			var angle := (i+0.5)*TAU/8
			var d := Vector3(cos(angle),0,sin(angle))
			var corner := origin+d*r+Vector3.UP*0.291
			var mid := origin+d*r*0.422+Vector3.UP*(pitch*0.63)
			m.beam(corner,mid,0.108,0.118,DARK if not j else BRASS)
			m.beam(mid,origin+d*r*0.274+Vector3.UP*pitch,0.112,0.115,BRASS)
			m.beam(corner,corner+d*0.18+Vector3.UP*0.38,0.128,0.135,BRASS)
	m.post(Vector3.UP*5.838,1.084,0.951,CREAM)
	m.post(Vector3.UP*5.621,1.22,0.158,DARK)
	carving.post(Vector3.UP*5.966,1.13,0.208,Color.WHITE)
	m.post(Vector3.UP*8.124,0.612,0.194,BRASS)
	m.turn(Vector3.ZERO,[Vector2(0.409,8.169),Vector2(0.217,8.63),Vector2(0.071,9.323)],DARK)
	carving.turn(Vector3.ZERO,[Vector2(0.065,8.483),Vector2(0.373,8.931),
		Vector2(0.019,9.61)],Color.WHITE,6)
	# Alas putar dan mata kristal di pusat altar.
	m.turn(Vector3.ZERO,[Vector2(1.44,0.936),Vector2(1.286,1.193),
		Vector2(0.896,1.407),Vector2(1.122,1.783)],DARK,12)
	m.post(Vector3.UP*1.799,1.139,0.166,BRASS,12)
	carving.post(Vector3.UP*1.862,0.939,0.093,Color.WHITE,12)
	for i in 12:
		var a := i*TAU/12
		carving.board(Vector3(sin(a)*1.978,1.016,cos(a)*1.978), Vector3(0.203,0.04,0.416),
			Color.WHITE, Basis(Vector3.UP,a),0.02)
	# Panji tergantung dari dua pasak di bawah lis depan.
	for x: float in [-2.357,2.357]:
		m.post(Vector3(x,3.95,2.778),0.066,1.189,BRASS,8,SIDE)
		m.post(Vector3(x,3.95,2.55),0.057,0.469,BRASS,8,FACING)
	_flags(root,[Vector3(-2.357,3.95,2.78),Vector3(2.357,3.95,2.78)],TEAL)
	m.mount(root)
	var rune := Geo.emissive_mat(Color("34f1d2"),1.8)
	b.rune_mats.append(rune)
	carving.mount(root,rune)
	var jewel := Timber.new()
	jewel.turn(Vector3.ZERO,[Vector2(0.021,-0.84),Vector2(0.53,-0.12),
		Vector2(0.529,0.131),Vector2(0.017,0.757)],Color.WHITE,5)
	var crystal := jewel.mount(root,rune)
	crystal.position = Vector3(0,3.1,0.35)
	crystal.set_meta("no_batch",true)
	b.crystals.append(crystal)
	_light(b,root,Vector3(0,2.666,1.463),"kuil",Color("2cefcf"))


static func shop(b, root: Node3D, village: String) -> void:
	var m := Timber.new()
	m.board(Vector3(0,1.783,0),Vector3(5.621,3.286,4.428),Color("c6714b"))
	m.board(Vector3(0,0.524,0),Vector3(5.787,0.526,4.572),STONE)
	for x: float in [-2.76,0.207,2.76]:
		m.board(Vector3(x,1.872,2.183),Vector3(0.238,3.144,0.324),WALNUT)
		for y: float in [0.865,2.882]:
			m.board(Vector3(x,y,2.188),Vector3(0.29,0.178,0.36),BRASS)
	for z: float in [-2.233,2.233]:
		m.board(Vector3(0,3.292,z),Vector3(5.866,0.398,0.279),WALNUT)
	Shingles.roof(m,3.41,Vector3(6.25,1.667,5.159),Color("473f56"),OAK,5,7,COPPER)
	# Tungku bata dengan kisi besi. Bentuk dan nyala ditambatkan ke lantai tungku.
	var fire := Vector3(-1.242,0.347,2.32)
	m.arch(fire,2.376,2.58,0.256,INK)
	m.arch(fire+Vector3.BACK*0.095,2.044,2.26,0.17,BRASS)
	m.arch(fire+Vector3.BACK*0.165,1.868,2.133,0.132,WALNUT)
	m.arch(fire+Vector3.BACK*0.193,1.659,1.957,0.06,INK)
	for i in 9:
		var a := PI*(i+0.5)/9
		m.board(fire+Vector3(1.107*cos(a),1.388+1.107*sin(a),0.067),
			Vector3(0.287,0.352,0.129),COPPER.lightened(0.09*(i%3)),Basis(Vector3.BACK,a),0.046)
	m.board(fire+Vector3(0,0.053,0.141),Vector3(2.478,0.247,0.765),INK)
	for i in 6:
		m.post(fire+Vector3((i-2.5)*0.313,0.48,0.413),0.041,0.59,INK)
	m.board(fire+Vector3(0,0.681,0.417),Vector3(1.827,0.083,0.112),INK)
	var flames := Timber.new()
	for i in 5:
		var height := 1.334-absf(i-2)*0.241
		flames.turn(Vector3(0.294*(i-2),0,0),[Vector2(0.173,0),Vector2(0.257,0.293),
			Vector2(0.154,height*0.664), Vector2(0.014,height)],Color.WHITE,6)
	var heat := ShaderMaterial.new()
	heat.shader = preload("res://scripts/forge_flame.gdshader")
	var blaze := flames.mount(root,heat)
	blaze.position = fire+Vector3(0,0.17,0.294)
	blaze.set_meta("no_batch",true)
	var glow := _light(b,root,fire+Vector3(0,0.951,0.682),"bengkel",Color("ff6f23"))
	# Cerobong berlapis pita kuningan.
	var stack := Vector3(2.19,0,-1.2)
	m.turn(stack,[Vector2(0.651,3.246),Vector2(0.442,5.371),Vector2(0.41,6.717),
		Vector2(0.541,6.964),Vector2(0.476,7.154)],INK,12)
	for j in 4:
		m.post(stack+Vector3.UP*(4.412+0.807*j),0.592-0.031*j,0.144,COPPER,12)
	m.post(stack+Vector3.UP*7.03,0.589,0.15,BRASS,12)
	# Ketel dan sambungan pipa.
	var tank := Vector3(3.424,0,0.352)
	m.post(tank+Vector3.UP*0.264,1.098,0.458,STONE,12)
	m.turn(tank,[Vector2(0.71,0.466),Vector2(0.981,0.84),Vector2(0.992,3.259),
		Vector2(0.846,3.599),Vector2(0.429,3.921),Vector2(0.281,3.978)],COPPER,12)
	for y: float in [0.83,1.347,2.905,3.27]:
		m.post(tank+Vector3.UP*y,1.036,0.124,BRASS,12)
	m.post(tank+Vector3.UP*4.173,0.179,0.46,BRASS)
	m.post(tank+Vector3(-0.891,4.394,0),0.152,2.093,BRASS,10,SIDE)
	m.post(tank+Vector3(-1.811,4.05,0),0.157,0.781,BRASS)
	m.post(tank+Vector3(0,2.276,0.98),0.382,0.274,INK,12,FACING)
	m.post(tank+Vector3(0,2.276,1.134),0.305,0.065,CREAM,12,FACING)
	m.beam(tank+Vector3(0,2.276,1.192),tank+Vector3(0.13,2.438,1.192),0.047,0.058,INK)
	# Roda yang benar-benar berongga, berputar pada poros dinding.
	var hub := Vector3(1.557,1.838,2.591)
	m.post(hub+Vector3.FORWARD*0.218,0.159,0.619,INK,10,FACING)
	m.post(hub+Vector3.FORWARD*0.31,1.074,0.172,WALNUT,16,FACING)
	var cog := Timber.new()
	Props.wheel(cog,Vector3.ZERO,0.886,Basis.IDENTITY,BRASS,true)
	var gear := cog.mount(root)
	gear.position = hub
	gear.set_meta("no_batch",true)
	b.gears.append({"node":gear,"village":village,"fire":blaze,"light":glow})
	# Lingkar kuningan di sekitar jendela dan panji oranye.
	m.post(Vector3(0,3.855,2.303),0.424,0.213,INK,12,FACING)
	var lamp := Geo.emissive_mat(Color("ff8a36"),1.8)
	b.lamp_mats.append(lamp)
	Geo.cyl(root,Vector3(0,3.855,2.418),0.326,0.079,Color.WHITE,Vector3(PI/2,0,0),12,lamp)
	for i in 3:
		m.board(Vector3(0,3.855,2.466),Vector3(0.762,0.059,0.048),COPPER,Basis(Vector3.BACK,i*PI/3))
	m.post(Vector3(-2.627,4.887,1.597),0.075,3.373,WALNUT)
	m.post(Vector3(-2.627,6.63,1.597),0.139,0.211,BRASS)
	m.post(Vector3(-2.176,6.349,1.597),0.067,1.197,BRASS,8,SIDE)
	_flags(root,[Vector3(-2.104,6.344,1.597)],Color("d55323"))
	m.mount(root)
