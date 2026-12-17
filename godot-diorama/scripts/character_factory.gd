extends RefCounted
## Pembuat badan chibi dari primitif. Mengembalikan dict berisi root dan
## bagian yang bergerak (tangan, kaki, badan) untuk animasi prosedural.

const Geo = preload("res://scripts/geo.gd")
const StaticBatcher = preload("res://scripts/static_batcher.gd")

const SKIN_TONES: Array[Color] = [
	Color(0.98, 0.80, 0.64), Color(0.92, 0.68, 0.50),
	Color(0.78, 0.54, 0.38), Color(0.62, 0.42, 0.30),
]
const CLOTHES: Array[Color] = [
	Color(0.78, 0.32, 0.28), Color(0.25, 0.48, 0.72), Color(0.35, 0.62, 0.38),
	Color(0.85, 0.62, 0.25), Color(0.55, 0.40, 0.72), Color(0.80, 0.52, 0.62),
	Color(0.30, 0.62, 0.64), Color(0.62, 0.45, 0.30),
]


## Warna tudung dan syal per wajah pemain. ID person yang sama
## selalu memberi ciri yang sama sebelum mati, sesudah bangkit,
## dan sesudah load, karena diturunkan dari ID, bukan acak sesi.
const HOOD_COLORS: Array[Color] = [
	Color(0.16, 0.55, 0.50), Color(0.72, 0.34, 0.30),
	Color(0.32, 0.42, 0.78), Color(0.78, 0.58, 0.22),
	Color(0.52, 0.36, 0.72), Color(0.30, 0.62, 0.34),
	Color(0.80, 0.48, 0.62), Color(0.36, 0.58, 0.72),
]
const SCARF_COLORS: Array[Color] = [
	Color(0.92, 0.72, 0.28), Color(0.30, 0.62, 0.64),
	Color(0.86, 0.44, 0.36), Color(0.42, 0.66, 0.40),
	Color(0.92, 0.82, 0.62), Color(0.62, 0.44, 0.78),
]


static func hood_color_for(person_id: int) -> Color:
	return HOOD_COLORS[abs(person_id - 1) % HOOD_COLORS.size()]


static func scarf_color_for(person_id: int) -> Color:
	return SCARF_COLORS[abs(person_id + 5) % SCARF_COLORS.size()]


static func make_chibi(rng: RandomNumberGenerator, hooded: bool = false,
		cloth: Color = Color(0, 0, 0, 0), job: String = "",
		identity_id: int = 1) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	# Alas miniatur kayu dicat: kaki terbaca menapak tanah.
	var base := Node3D.new()
	root.add_child(base)
	Geo.cyl(base, Vector3(0, 0.035, 0), 0.46, 0.07,
		Color(0.62, 0.46, 0.30), Vector3.ZERO, 16)
	Geo.cyl(base, Vector3(0, 0.085, 0), 0.40, 0.04,
		Color(0.48, 0.68, 0.40), Vector3.ZERO, 16)
	var skin: Color = SKIN_TONES[rng.randi_range(0, SKIN_TONES.size() - 1)]
	var cloth_color: Color = cloth if cloth.a > 0.0 else CLOTHES[rng.randi_range(0, CLOTHES.size() - 1)]
	var pants := cloth_color.darkened(0.35)

	# Kaki: pivot di pinggul supaya bisa ayun.
	var leg_l := Node3D.new()
	leg_l.position = Vector3(-0.14, 0.52, 0)
	body.add_child(leg_l)
	Geo.box(leg_l, Vector3(0, -0.24, 0), Vector3(0.20, 0.48, 0.22), pants)
	Geo.box(leg_l, Vector3(0, -0.48, 0.05), Vector3(0.22, 0.10, 0.32), Color(0.35, 0.25, 0.18))
	var leg_r := Node3D.new()
	leg_r.position = Vector3(0.14, 0.52, 0)
	body.add_child(leg_r)
	Geo.box(leg_r, Vector3(0, -0.24, 0), Vector3(0.20, 0.48, 0.22), pants)
	Geo.box(leg_r, Vector3(0, -0.48, 0.05), Vector3(0.22, 0.10, 0.32), Color(0.35, 0.25, 0.18))

	# Badan dan sabuk.
	Geo.box(body, Vector3(0, 0.82, 0), Vector3(0.56, 0.62, 0.40), cloth_color)
	Geo.box(body, Vector3(0, 0.58, 0), Vector3(0.58, 0.12, 0.42), Color(0.42, 0.30, 0.20))

	# Tangan: pivot di bahu.
	var arm_l := Node3D.new()
	arm_l.position = Vector3(-0.36, 1.05, 0)
	body.add_child(arm_l)
	Geo.box(arm_l, Vector3(0, -0.22, 0), Vector3(0.17, 0.46, 0.19), cloth_color.darkened(0.12))
	Geo.sphere(arm_l, Vector3(0, -0.50, 0), 0.10, skin)
	var arm_r := Node3D.new()
	arm_r.position = Vector3(0.36, 1.05, 0)
	body.add_child(arm_r)
	Geo.box(arm_r, Vector3(0, -0.22, 0), Vector3(0.17, 0.46, 0.19), cloth_color.darkened(0.12))
	Geo.sphere(arm_r, Vector3(0, -0.50, 0), 0.10, skin)

	# Kepala besar chibi, mata, pipi.
	var head := Node3D.new()
	head.position = Vector3(0, 1.42, 0)
	body.add_child(head)
	Geo.sphere(head, Vector3.ZERO, 0.34, skin, Vector3(1.0, 0.94, 0.96))
	Geo.sphere(head, Vector3(-0.12, 0.02, 0.30), 0.045, Color(0.16, 0.13, 0.12))
	Geo.sphere(head, Vector3(0.12, 0.02, 0.30), 0.045, Color(0.16, 0.13, 0.12))
	Geo.sphere(head, Vector3(-0.20, -0.10, 0.27), 0.06, Color(0.96, 0.62, 0.58), Vector3(1, 0.7, 0.5))
	Geo.sphere(head, Vector3(0.20, -0.10, 0.27), 0.06, Color(0.96, 0.62, 0.58), Vector3(1, 0.7, 0.5))

	if hooded:
		# Tudung mencolok untuk pemain, plus syal dan ransel lentera.
		var hood_color := hood_color_for(identity_id)
		Geo.sphere(head, Vector3(0, 0.10, -0.06), 0.40, hood_color, Vector3(1.02, 0.95, 1.02))
		Geo.cone(head, Vector3(0, 0.48, -0.10), 0.20, 0.42, hood_color.darkened(0.1))
		# Wajah tetap terlihat: bola kulit sedikit di depan tudung.
		Geo.sphere(head, Vector3(0, -0.02, 0.10), 0.31, skin, Vector3(0.92, 0.90, 0.92))
		Geo.sphere(head, Vector3(-0.11, 0.02, 0.38), 0.045, Color(0.16, 0.13, 0.12))
		Geo.sphere(head, Vector3(0.11, 0.02, 0.38), 0.045, Color(0.16, 0.13, 0.12))
		Geo.cyl(body, Vector3(0, 1.16, 0), 0.30, 0.16,
			scarf_color_for(identity_id), Vector3.ZERO, 14)
		Geo.box(body, Vector3(0, 0.88, -0.32), Vector3(0.44, 0.52, 0.22), Color(0.55, 0.38, 0.24))
		var lamp_mat := Geo.emissive_mat(Color(1.0, 0.72, 0.36), 2.6)
		Geo.box(body, Vector3(0.38, 0.72, -0.34), Vector3(0.15, 0.20, 0.15),
			Color(1, 0.76, 0.42), Vector3.ZERO, lamp_mat)
		for lx in [0.30, 0.46]:
			for lz in [-0.42, -0.26]:
				Geo.box(body, Vector3(lx, 0.72, lz),
					Vector3(0.035, 0.26, 0.035), Color(0.28, 0.24, 0.20))
		Geo.box(body, Vector3(0.38, 0.87, -0.34), Vector3(0.22, 0.05, 0.22),
			Color(0.28, 0.24, 0.20))
	else:
		# Rambut atau topi acak untuk warga.
		var hair_colors: Array[Color] = [
			Color(0.25, 0.17, 0.12), Color(0.45, 0.30, 0.16), Color(0.72, 0.55, 0.32),
			Color(0.55, 0.55, 0.58), Color(0.75, 0.38, 0.25),
		]
		var hair: Color = hair_colors[rng.randi_range(0, hair_colors.size() - 1)]
		match rng.randi_range(0, 2):
			0:
				Geo.sphere(head, Vector3(0, 0.14, -0.05), 0.36, hair, Vector3(1.0, 0.82, 1.0))
			1:
				Geo.cyl(head, Vector3(0, 0.28, 0), 0.42, 0.07, Color(0.85, 0.70, 0.42), Vector3.ZERO, 16)
				Geo.cyl(head, Vector3(0, 0.40, 0), 0.26, 0.20, Color(0.80, 0.64, 0.38), Vector3.ZERO, 16)
			2:
				Geo.sphere(head, Vector3(0, 0.16, -0.04), 0.35, hair, Vector3(1.0, 0.78, 1.0))
				Geo.sphere(head, Vector3(0, 0.44, -0.10), 0.14, hair)

	if not hooded:
		_profession_props(body, head, job)
	# Satu draw call per pivot, bukan per primitif badan.
	for pivot in [leg_l, leg_r, arm_l, arm_r, body, head, base]:
		StaticBatcher.batch_direct(pivot)
	return {
		"root": root, "body": body, "head": head,
		"arm_l": arm_l, "arm_r": arm_r, "leg_l": leg_l, "leg_r": leg_r,
	}


static func animate_walk(parts: Dictionary, phase: float, amount: float) -> void:
	var swing := sin(phase) * 0.65 * amount
	(parts["arm_l"] as Node3D).rotation.x = swing
	(parts["arm_r"] as Node3D).rotation.x = -swing
	(parts["leg_l"] as Node3D).rotation.x = -swing
	(parts["leg_r"] as Node3D).rotation.x = swing
	(parts["body"] as Node3D).position.y = absf(cos(phase)) * 0.07 * amount
	(parts["head"] as Node3D).rotation.z = sin(phase) * 0.05 * amount


## Satu bentuk profesi yang terbaca dari belakang dan atas.
static func _profession_props(body: Node3D, head: Node3D, job: String) -> void:
	match job:
		"petani", "penggembala":
			Geo.cyl(head, Vector3(0, 0.34, 0), 0.52, 0.07,
				Color(0.88, 0.72, 0.42), Vector3.ZERO, 16)
			Geo.cone(head, Vector3(0, 0.52, 0), 0.30, 0.34,
				Color(0.82, 0.66, 0.38), 14)
			Geo.box(body, Vector3(0, 0.86, -0.30), Vector3(0.46, 0.52, 0.18),
				Color(0.72, 0.58, 0.36))
		"pendeta":
			Geo.box(body, Vector3(0, 0.88, -0.23), Vector3(0.20, 0.66, 0.08),
				Color(0.20, 0.62, 0.58), Vector3(0, 0, 0.5))
			Geo.cyl(body, Vector3(0.48, 0.95, -0.10), 0.045, 1.7,
				Color(0.40, 0.29, 0.19), Vector3.ZERO, 7)
			Geo.sphere(body, Vector3(0.48, 1.88, -0.10), 0.13,
				Color(0.35, 0.95, 0.88))
		"tukang bengkel":
			Geo.box(body, Vector3(0, 0.80, 0.23), Vector3(0.50, 0.62, 0.08),
				Color(0.55, 0.36, 0.22))
			Geo.box(body, Vector3(0, 0.86, -0.24), Vector3(0.52, 0.14, 0.08),
				Color(0.94, 0.54, 0.22))
			Geo.cyl(head, Vector3(0, 0.30, 0), 0.37, 0.12,
				Color(0.38, 0.34, 0.30), Vector3.ZERO, 14)
		"pedagang":
			Geo.box(body, Vector3(0.34, 0.72, -0.18), Vector3(0.34, 0.42, 0.22),
				Color(0.82, 0.58, 0.28))
			Geo.box(body, Vector3(0, 1.02, -0.23), Vector3(0.58, 0.13, 0.08),
				Color(0.82, 0.36, 0.34), Vector3(0, 0, -0.45))
		"kepala desa":
			Geo.box(body, Vector3(0, 0.92, -0.23), Vector3(0.22, 0.72, 0.08),
				Color(0.90, 0.70, 0.28), Vector3(0, 0, 0.5))
			Geo.cyl(head, Vector3(0, 0.36, 0), 0.34, 0.14,
				Color(0.72, 0.38, 0.30), Vector3.ZERO, 14)
		"tukang kayu":
			Geo.box(body, Vector3(0, 0.60, -0.24), Vector3(0.56, 0.16, 0.08),
				Color(0.40, 0.29, 0.19))
			Geo.box(body, Vector3(0.30, 0.78, -0.28), Vector3(0.10, 0.44, 0.08),
				Color(0.78, 0.62, 0.40), Vector3(0, 0, 0.35))
		"penjaga lumbung":
			Geo.box(body, Vector3(0, 0.88, -0.24), Vector3(0.54, 0.18, 0.08),
				Color(0.36, 0.52, 0.78))
			Geo.sphere(body, Vector3(0.32, 0.62, -0.24), 0.10,
				Color(0.82, 0.60, 0.28))
