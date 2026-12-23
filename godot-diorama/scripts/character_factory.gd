extends RefCounted
## Boneka bubut. Satu surface berwarna untuk seluruh figur, termasuk
## alas dan kedipan. Pivot lokal juga dipakai alat yang bisa berganti.

const Carving = preload("res://scripts/carved_mesh.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Geo = preload("res://scripts/geo.gd")

const SKIN_TONES := [Color("ffcf9b"), Color("edaf79"), Color("d88958"), Color("a86144")]
const CLOTHES := [Color("b54440"), Color("4674a0"), Color("65946a"), Color("dc8b35"),
	Color("826094"), Color("c06472"), Color("358c87"), Color("974a39")]
const HAIR := [Color("482c2a"), Color("763f2d"), Color("ad5936"), Color("d9ba94"),
	Color("4e3434"), Color("343039")]
const HOOD_COLORS := [Color("158e86"), Color("c34b3e"), Color("416fa3"), Color("df902f"),
	Color("8465a4"), Color("568052"), Color("c06078"), Color("4a879c")]
const SCARF_COLORS := [Color("fbbf43"), Color("53aeac"), Color("ec634b"),
	Color("74ae67"), Color("fbd492"), Color("b182db")]

const WALNUT := Color("58312a")
const LEATHER := Color("985132")
const BRASS := Color("ffc461")
const LINEN := Color("ffdfaa")
const INK := Color("301f26")
const JOINTS := ["base", "body", "head", "arm_l", "arm_r", "leg_l", "leg_r", "eyes"]


# Sakelar probe. Matikan untuk merender ulang seluruh dunia dengan figur asli.
const ADULT := true
enum Outfit { FULL, LIFTED, WRAP, NUDE }
const HIP_Y := 0.62 if ADULT else 0.55
const HEAD_Y := 1.32 if ADULT else 1.5
const LIFT := 0.18
const COAT_FIT := Transform3D(
	Basis(Vector3(0.74, 0, 0), Vector3(0, 0.77, 0), Vector3(0, 0, 0.74)),
	Vector3(0, 0.19, 0))


static func hood_color_for(person_id: int) -> Color:
	return HOOD_COLORS[abs(person_id - 1) % HOOD_COLORS.size()]


static func scarf_color_for(person_id: int) -> Color:
	return SCARF_COLORS[abs(person_id + 5) % SCARF_COLORS.size()]


static func make_chibi(rng: RandomNumberGenerator, hooded: bool = false,
		cloth: Color = Color(0, 0, 0, 0), job: String = "",
		identity_id: int = 1) -> Dictionary:
	var skel := Skeleton3D.new()
	var binding := Skin.new()
	var parts := {"root": skel, "identity_id": identity_id, "offset": identity_id * 0.77}
	var origins := [Vector3.ZERO, Vector3.ZERO, Vector3(0, HEAD_Y, 0),
		Vector3(-0.32, 1.03, 0), Vector3(0.32, 1.03, 0),
		Vector3(-0.145, HIP_Y, 0), Vector3(0.145, HIP_Y, 0), Vector3(0, -0.04, 0)]
	for i in JOINTS.size():
		skel.add_bone(JOINTS[i])
		binding.add_bind(i, Transform3D.IDENTITY)
		if i == 0:
			continue
		var pivot := Node3D.new()
		pivot.position = origins[i]
		parts[JOINTS[i]] = pivot
		var parent := 2 if i == 7 else 1 if i > 1 else 0
		skel.set_bone_parent(i, parent)
		if parent == 0:
			skel.add_child(pivot)
		else:
			parts[JOINTS[parent]].add_child(pivot)
	if ADULT:
		# Naikkan titik genggam bersama bahu. Alas tetap di tanah, busana
		# dan aksesori badan memakai satu transform tanpa mengubah sendi anak.
		parts.step_lift = 0.0
		skel.position.y = LIFT
		binding.set_bind_pose(0, Transform3D(Basis.IDENTITY, Vector3.DOWN * LIFT))
		binding.set_bind_pose(1, COAT_FIT)
		parts.head.scale = Vector3(0.445, 0.48, 0.455)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			parts[JOINTS[3 + i]].position.x = side * 0.258
			parts[JOINTS[5 + i]].position.x = side * 0.109
			binding.set_bind_pose(3 + i, Transform3D.IDENTITY.scaled(Vector3(0.7, 1, 0.7)))
	var skin: Color = SKIN_TONES[rng.randi_range(0, SKIN_TONES.size() - 1)]
	var tunic: Color = cloth if cloth.a > 0.0 else CLOTHES[rng.randi_range(0, CLOTHES.size() - 1)]
	var hair: Color = HAIR[rng.randi_range(0, HAIR.size() - 1)]
	var style := rng.randi_range(0, 5)
	# Ikat hasil undian sekali. Berganti pakaian tidak menyentuh RNG atau pose.
	parts.carve = _carve.bind(skin, tunic, hair, style, job, hooded, identity_id)
	parts.outfit = Outfit.FULL
	if hooded:
		var lamp := Vector3(0.311, 0.803, -0.344)
		parts.lamp = Geo.sphere(parts.body, COAT_FIT * lamp if ADULT else lamp,
			0.054 if ADULT else 0.073, BRASS, Vector3(1, 1.32, 1),
			Geo.emissive_mat(Color("ffb54e"), 2.8))
	var carving: Carving = parts.carve.call(parts.outfit)
	parts.figure = carving.mount(skel, binding)
	update_skin(parts)
	return parts


## Ganti hanya resource mesh. Pivot, Skin, alat dan kedipan tetap di tempat.
static func set_outfit(parts: Dictionary, state: int) -> bool:
	if state < Outfit.FULL or state > Outfit.NUDE or (not ADULT and state != Outfit.FULL):
		return false
	if parts.outfit == state:
		return true
	var carving: Carving = parts.carve.call(state)
	parts.figure.mesh = carving.build_mesh(true)
	parts.outfit = state
	if parts.has("lamp"):
		parts.lamp.visible = state in [Outfit.FULL, Outfit.LIFTED]
	return true


static func _carve(state: int, skin: Color, tunic: Color, hair: Color, style: int,
		job: String, hooded: bool, identity_id: int) -> Carving:
	var dressed := state in [Outfit.FULL, Outfit.LIFTED]
	var trim := scarf_color_for(identity_id) if hooded else Wardrobe.color_for(job)
	var m := Carving.new()
	# Alas tipis berpinggir emas supaya sepatu terlihat utuh saat melangkah.
	m.profile(Vector3.ZERO, [[-0.015, 0.42, 0.42], [0.017, 0.455, 0.455],
		[0.062, 0.438, 0.438]], WALNUT, 16)
	m.band(Vector3(0, 0.052, 0), Vector3(0.443, 0.011, 0.443), BRASS, Vector3.ZERO, 16)
	m.profile(Vector3.ZERO, [[0.06, 0.435, 0.435], [0.084, 0.406, 0.406],
		[0.087, 0.032, 0.032]], Color("607d60"), 16)
	for i in 2:
		m.joint = 5 + i
		if not ADULT:
			_boot(m)
		elif dressed:
			_long_boot(m, state == Outfit.LIFTED)
		else:
			_bare_leg(m, skin)
		m.joint = 3 + i
		if dressed:
			_sleeve(m, tunic, trim)
		else:
			m.profile(Vector3.ZERO, [[-0.405, 0.078, 0.076, 0.06],
				[-0.31, 0.093, 0.096, 0.03], [-0.22, 0.098, 0.095],
				[-0.09, 0.11, 0.112], [0.009, 0.115, 0.114],
				[0.054, 0.082, 0.079], [0.067, 0.041, 0.04]], skin)
		m.bead(Vector3(0, -0.435, 0.065), Vector3(0.098, 0.111, 0.111), skin)
	m.joint = 1
	if ADULT:
		m.profile(Vector3.ZERO, [[1.14, 0.146, 0.14], [1.26, 0.114, 0.11],
			[1.36, 0.12, 0.12]], skin, 10)
	if dressed:
		_coat(m, tunic, trim, state == Outfit.LIFTED)
		if hooded:
			Wardrobe.satchel(m)
		elif state == Outfit.FULL:
			Wardrobe.apron(m, job, trim)
		if state == Outfit.LIFTED:
			# Pinggang celana di atas kedua pangkal kaki.
			m.profile(Vector3.ZERO, [[0.44, 0.24, 0.164], [0.52, 0.293, 0.21],
				[0.618, 0.267, 0.195]], Color("3f424f"), 12)
			m.band(Vector3(0, 0.61, 0), Vector3(0.288, 0.034, 0.221), WALNUT, Vector3.ZERO, 12)
			m.band(Vector3(0, 0.61, 0.225), Vector3(0.063, 0.02, 0.046), BRASS, Vector3(PI / 2, 0, 0), 6)
			m.profile(Vector3.ZERO, [[0.59, 0.245, 0.18], [0.7, 0.23, 0.169],
				[0.93, 0.272, 0.2]], skin, 12)
	else:
		# Pahatan polos, dari panggul ke leher dalam ruang lokal COAT_FIT.
		m.profile(Vector3.ZERO, [[0.434, 0.147, 0.131], [0.512, 0.269, 0.194],
			[0.585, 0.279, 0.199], [0.707, 0.23, 0.169], [0.862, 0.259, 0.193],
			[0.985, 0.302, 0.217], [1.083, 0.346, 0.184], [1.147, 0.31, 0.14],
			[1.198, 0.133, 0.125]], skin, 16)
		if state == Outfit.WRAP:
			_wrap(m, tunic, trim)
	m.joint = 2
	_portrait(m, skin, hair, style, job)
	if hooded and dressed:
		Wardrobe.hood(m, hood_color_for(identity_id))
	else:
		if ADULT and (not dressed or job in ["penggembala", "tukang kayu", ""]):
			m.bead(Vector3(0, 0.256, 0), Vector3(0.396, 0.181, 0.374), hair, Vector3.ZERO, 12)
		if dressed:
			Wardrobe.hat(m, job, trim, hair, style)
		else:
			if not hooded and job in ["penggembala", "tukang kayu", ""]:
				m.bead(Vector3(0, 0.449, -0.206), Vector3(0.161, 0.194, 0.178), hair)
			Wardrobe.back_hair(m, hair, style)
	_eyes(m, style)
	return m


static func _bare_leg(m: Carving, skin: Color) -> void:
	# Bidang telapak memakai titik kontak yang sama dengan _plant.
	m.profile(Vector3.ZERO, [[-0.714, 0.075, 0.131, 0.041],
		[-0.689, 0.081, 0.134, 0.043], [-0.659, 0.074, 0.116, 0.039],
		[-0.61, 0.059, 0.069], [-0.55, 0.059, 0.066],
		[-0.415, 0.081, 0.086, -0.009], [-0.323, 0.075, 0.08],
		[-0.165, 0.094, 0.101], [-0.081, 0.102, 0.115],
		[-0.022, 0.091, 0.093], [0.019, 0.048, 0.05]], skin, 12)


static func _wrap(m: Carving, cloth: Color, trim: Color) -> void:
	m.profile(Vector3.ZERO, [[0.333, 0.354, 0.316], [0.493, 0.331, 0.268],
		[0.592, 0.315, 0.252], [0.714, 0.265, 0.2]], cloth, 16)
	m.band(Vector3(0, 0.364, 0), Vector3(0.357, 0.019, 0.313), LINEN, Vector3.ZERO, 16)
	m.band(Vector3(0, 0.682, 0), Vector3(0.306, 0.05, 0.245), trim, Vector3.ZERO, 16)
	# Ujung simpul mengikuti lengkung kain dari kelim ke pinggang.
	m.profile(Vector3.ZERO, [[0.36, 0.018, 0.016, 0.306, 0.031],
		[0.401, 0.06, 0.026, 0.289, 0.061], [0.51, 0.055, 0.029, 0.253, 0.103],
		[0.61, 0.046, 0.029, 0.223, 0.135], [0.667, 0.032, 0.022, 0.218, 0.141]],
		trim, 10)
	m.bead(Vector3(0.138, 0.664, 0.214), Vector3(0.09, 0.066, 0.073), trim.lightened(0.15))


static func _long_boot(m: Carving, lifted: bool) -> void:
	m.profile(Vector3.ZERO, [[-0.492, 0.078, 0.085], [-0.348, 0.089, 0.096],
		[-0.284, 0.084, 0.096], [-0.12, 0.104, 0.113],
		[-0.035, 0.083, 0.085] if lifted else [0.035, 0.104, 0.114]],
		Color("3f424f"), 10)
	m.profile(Vector3.ZERO, [[-0.714, 0.091, 0.131, 0.041],
		[-0.676, 0.099, 0.15, 0.048], [-0.632, 0.096, 0.14, 0.042],
		[-0.583, 0.082, 0.095], [-0.429, 0.098, 0.109]], LEATHER, 8)
	m.band(Vector3(0, -0.69, 0.048), Vector3(0.101, 0.021, 0.152), WALNUT, Vector3.ZERO, 8)
	m.band(Vector3(0, -0.445, 0), Vector3(0.104, 0.029, 0.115), Color("bd7641"), Vector3.ZERO, 8)


static func _boot(m: Carving) -> void:
	m.band(Vector3(0, -0.134, 0), Vector3(0.113, 0.165, 0.113), Color("3f424f"))
	m.profile(Vector3.ZERO, [[-0.464, 0.113, 0.158, 0.045],
		[-0.432, 0.129, 0.19, 0.055], [-0.38, 0.128, 0.192, 0.06],
		[-0.338, 0.117, 0.172, 0.059], [-0.31, 0.111, 0.124],
		[-0.212, 0.127, 0.135]], LEATHER, 8)
	m.band(Vector3(0, -0.433, 0.055), Vector3(0.131, 0.025, 0.194), WALNUT, Vector3.ZERO, 8)
	m.band(Vector3(0, -0.227, 0), Vector3(0.134, 0.036, 0.145), Color("bd7641"), Vector3.ZERO, 8)


static func _sleeve(m: Carving, cloth: Color, trim: Color) -> void:
	m.profile(Vector3.ZERO, [[-0.367, 0.091, 0.1, 0.046], [-0.294, 0.119, 0.12, 0.02],
		[-0.11, 0.132, 0.135], [0.045, 0.121, 0.123], [0.098, 0.055, 0.057]],
		cloth.darkened(0.06), 8)
	m.band(Vector3(0, -0.327, 0.04), Vector3(0.115, 0.05, 0.12), LINEN, Vector3.ZERO, 8)
	m.band(Vector3(0, -0.29, 0.04), Vector3(0.119, 0.021, 0.122), trim, Vector3.ZERO, 8)


static func _coat(m: Carving, cloth: Color, trim: Color, lifted: bool) -> void:
	if lifted:
		m.profile(Vector3.ZERO, [[0.836, 0.304, 0.236], [0.893, 0.32, 0.241],
			[1.051, 0.297, 0.218], [1.134, 0.165, 0.144]], cloth, 12)
		m.profile(Vector3(0, 0.85, 0), [[-0.04, 0.301, 0.233], [-0.018, 0.328, 0.253],
			[0.022, 0.33, 0.254], [0.043, 0.31, 0.234]], trim, 12, Vector3(0, 0, 0.062))
		m.bead(Vector3(0, 0.943, 0.235), Vector3(0.031, 0.031, 0.025), BRASS)
	else:
		m.profile(Vector3.ZERO, [[0.43, 0.288, 0.231], [0.475, 0.325, 0.255],
			[0.705, 0.278, 0.213], [0.895, 0.302, 0.225],
			[1.051, 0.297, 0.218], [1.134, 0.165, 0.144]], cloth, 12)
		m.band(Vector3(0, 0.497, 0), Vector3(0.324, 0.026, 0.253), trim, Vector3.ZERO, 12)
		m.band(Vector3(0, 0.675, 0), Vector3(0.302, 0.055, 0.231), WALNUT, Vector3.ZERO, 12)
		m.band(Vector3(0, 0.675, 0.23), Vector3(0.076, 0.024, 0.065), BRASS, Vector3(PI / 2, 0, 0), 6)
		for y in [0.82, 0.93]:
			m.bead(Vector3(0, y, 0.224), Vector3(0.031, 0.031, 0.025), BRASS)
	m.profile(Vector3.ZERO, [[1.024, 0.215, 0.235], [1.077, 0.353, 0.29],
		[1.155, 0.357, 0.305], [1.226, 0.235, 0.203]], trim, 12)
	m.bead(Vector3(-0.14, 1.092, 0.266), Vector3(0.096, 0.082, 0.059), trim.lightened(0.08))
	m.inlay(Vector3(-0.168, 0.988, 0.225), [Vector2(-0.043, -0.163), Vector2(0.047, -0.133),
		Vector2(0.052, 0.124), Vector2(-0.038, 0.125)], 0.042, trim, Vector3(0.3, -0.42, -0.33))


static func _portrait(m: Carving, skin: Color, hair: Color, style: int, job: String) -> void:
	m.profile(Vector3.ZERO, [[-0.348, 0.142, 0.16], [-0.292, 0.283, 0.267],
		[-0.195, 0.376, 0.357], [-0.079, 0.409, 0.391], [0.045, 0.414, 0.39],
		[0.212, 0.365, 0.353], [0.33, 0.246, 0.265], [0.37, 0.123, 0.12]], skin, 16)
	var blush := skin.lerp(Color("d25142"), 0.22 if ADULT else 0.47)
	for s in [-1.0, 1.0]:
		m.bead(Vector3(s * 0.395, -0.084, 0.025), Vector3(0.081, 0.105, 0.082), skin)
		m.bead(Vector3(s * 0.236, -0.13, 0.305), Vector3(0.073, 0.042, 0.021),
			blush, Vector3(0.1, s * 0.57, 0))
		m.rod(Vector3(s * 0.103, 0.071, 0.374),
			Vector3(s * 0.189, 0.059 + (style % 3) * 0.014, 0.341),
			0.018, hair.darkened(0.38), 0.01)
		m.rod(Vector3(0, -0.184, 0.364), Vector3(s * 0.051, -0.157, 0.369),
			0.013, WALNUT, 0.009)
		if job == "penjaga lumbung" or style == 3 and job == "petani":
			m.bead(Vector3(s * 0.057, -0.146, 0.38), Vector3(0.071, 0.034, 0.028),
				hair, Vector3(0.2, s * 0.153, s * 0.238))
		elif style > 3:
			m.bead(Vector3(s * 0.188, -0.132, 0.342), Vector3.ONE * 0.014, WALNUT)
	m.bead(Vector3(0, -0.114, 0.382), Vector3(0.041, 0.033, 0.042), skin.lerp(blush, 0.4))
	# Poni miring dan ikal tepi wajah, rambut belakang tetap terbaca dari kamera bahu.
	m.bead(Vector3(0, 0.073, -0.083), Vector3(0.431, 0.358, 0.362), hair, Vector3.ZERO, 12)
	for s in [-1.0, 1.0]:
		m.bead(Vector3(s * 0.363, 0.094, 0.159), Vector3(0.076, 0.17, 0.109), hair,
			Vector3(0.32, s * 0.33, s * 0.13))
	var side := 1 if style % 2 == 0 else -1
	m.bead(Vector3(side * 0.105, 0.164, 0.284), Vector3(0.226, 0.078, 0.098), hair,
		Vector3(-0.39, side * 0.24, -0.32 * side))
	m.bead(Vector3(-side * 0.185, 0.183, 0.239), Vector3(0.174, 0.082, 0.115),
		hair.lightened(0.04), Vector3(-0.4, -side * 0.37, 0.52 * side))


static func _eyes(m: Carving, style: int) -> void:
	m.joint = 7
	var height := (0.052 if ADULT else 0.067) + (style % 3) * 0.006
	for s in [-1.0, 1.0]:
		m.bead(Vector3(s * 0.15, 0, 0.363), Vector3(0.047, height, 0.025), INK,
			Vector3(0, s * 0.42, 0), 8)
		m.bead(Vector3(s * 0.151 - 0.009, 0.025, 0.384), Vector3(0.017, 0.019, 0.011),
			Color("fff3cd"), Vector3.ZERO, 5)


static func animate_walk(parts: Dictionary, phase: float, amount: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + float(parts.offset)
	var swing := sin(phase) * amount
	var rise := cos(phase) * amount
	var idle := (1.0 - amount) * sin(t * 2.47)
	var bob := 0.018 if ADULT else 0.067
	parts.body.position = Vector3(0.036 * swing, bob * absf(rise), 0)
	parts.body.rotation = Vector3(0.086 * amount + 0.016 * idle, -0.115 * swing, 0.043 * swing)
	parts.arm_l.rotation = Vector3(0.64 * swing - 0.09 - idle * 0.056, 0, -0.105)
	parts.arm_r.rotation = Vector3(-0.64 * swing - 0.09 + idle * 0.056, 0, 0.105)
	var stride := 0.42 if ADULT else 0.69
	parts.leg_l.rotation.x = -stride * swing
	parts.leg_r.rotation.x = stride * swing
	if ADULT:
		parts.step_lift = rise * 0.056
	else:
		parts.leg_l.position.y = HIP_Y + maxf(rise, 0.0) * 0.056
		parts.leg_r.position.y = HIP_Y + maxf(-rise, 0.0) * 0.056
	parts.head.rotation = Vector3(0.058 * idle + 0.055 * rise, 0.118 * swing, -0.08 * swing)
	parts.head.position.y = HEAD_Y + 0.017 * idle
	var blink := fposmod(t, 3.8 + fposmod(float(parts.offset), 1.5))
	parts.eyes.scale.y = maxf(0.11, smoothstep(0.0, 0.086, absf(blink - 0.12)))


# Bahu lebih sempit. Jaga telapak di depan dada saat menghindar
# dan batasi silang tangan saat mendekap atau menabur.
static func _fit_arms(left: Node3D, right: Node3D) -> void:
	if left.rotation.z > 0.8 and right.rotation.z < -0.8:
		left.rotation = Vector3(-1.13, 0.33, -0.06)
		right.rotation = Vector3(-1.13, -0.33, 0.06)
	left.rotation.y = minf(left.rotation.y, 0.56)
	right.rotation.y = maxf(right.rotation.y, -0.56)
	right.rotation.z = maxf(right.rotation.z, -0.29)


# Jepit sol pada alas saat badan membungkuk. Hitung titik terendah
# dari tumit dan ujung sepatu setelah rotasi badan serta kaki.
static func _plant(body: Node3D, leg: Node3D, lift: float) -> void:
	leg.position.y = HIP_Y
	var pose := body.transform * leg.transform
	var sole := pose * Vector3(0, -0.714, 0.041)
	var low := sole.y - 0.131 * absf(pose.basis.z.y)
	leg.position.y += (0.086 + lift - LIFT - low) / body.basis.y.y


## Salin sekali per frame, setelah langkah, aktivitas dan gestur jatah.
static func update_skin(parts: Dictionary) -> void:
	if ADULT:
		_fit_arms(parts.arm_l, parts.arm_r)
		# Pertahankan angkatan kaki saat jalan dan lompatan pesta.
		var step: float = parts.step_lift
		var jump := maxf(0.0, parts.body.position.y) if step == 0.0 else 0.0
		_plant(parts.body, parts.leg_l, jump + maxf(step, 0.0))
		_plant(parts.body, parts.leg_r, jump + maxf(-step, 0.0))
	var skel := parts.root as Skeleton3D
	for i in range(1, JOINTS.size()):
		skel.set_bone_pose(i, parts[JOINTS[i]].transform)
