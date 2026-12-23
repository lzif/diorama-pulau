extends RefCounted
## Siluet profesi terbaca juga dari belakang dan dari atas. Semua aksesori
## mengikuti sendi kepala, badan atau tangan pada mesh figur yang sama.

const Carving = preload("res://scripts/carved_mesh.gd")
const BRASS := Color("ffbe52")
const LINEN := Color("ffe2ad")
const COPPER := Color("c76637")
const LEATHER := Color("8c4829")
const WALNUT := Color("58312a")
const INK := Color("392d34")
const JADE := Color("42d6bb")


static func color_for(job: String) -> Color:
	match job:
		"pendeta": return Color("169889")
		"tukang bengkel": return Color("ff802e")
		"pedagang": return Color("b93f4b")
		"penggembala": return Color("77a07c")
		"penjaga lumbung": return Color("3e6899")
		"tukang kayu": return Color("ba4836")
		"kepala desa": return Color("843446")
	return Color("efb239")


static func satchel(m: Carving) -> void:
	m.profile(Vector3(0, 0.819, -0.289), [[-0.25, 0.172, 0.111],
		[-0.183, 0.249, 0.151], [0.164, 0.233, 0.153], [0.228, 0.18, 0.13]],
		LEATHER, 10)
	m.profile(Vector3(0, 0.905, -0.322), [[-0.104, 0.15, 0.143],
		[-0.039, 0.243, 0.156], [0.101, 0.24, 0.141]], Color("c67736"), 10)
	m.bead(Vector3(0, 0.817, -0.468), Vector3(0.068, 0.068, 0.024), BRASS)
	m.rod(Vector3(-0.299, 1.034, -0.36), Vector3(0.299, 1.034, -0.36), 0.094, LINEN, -1, 10)
	for s in [-1.0, 1.0]:
		m.rod(Vector3(s * 0.142, 1.034, -0.36), Vector3(s * 0.194, 1.034, -0.36),
			0.099, WALNUT, -1, 10)
		m.rod(Vector3(s * 0.153, 0.687, -0.39), Vector3(s * 0.168, 1.043, -0.438),
			0.03, WALNUT)
	for y in [0.693, 0.91]:
		m.band(Vector3(0.311, y, -0.344), Vector3(0.101, 0.03, 0.101), BRASS, Vector3.ZERO, 6)
	for x in [0.24, 0.385]:
		m.rod(Vector3(x, 0.69, -0.391), Vector3(x, 0.928, -0.391), 0.015, INK)


static func hood(m: Carving, color: Color) -> void:
	# Tudung melipat ke belakang, jahitan tepi dan bintang penunjuk jalan.
	m.profile(Vector3.ZERO, [[-0.314, 0.257, 0.196, -0.124],
		[-0.191, 0.423, 0.322, -0.123], [0.052, 0.477, 0.423, -0.088],
		[0.209, 0.471, 0.461, -0.043], [0.374, 0.362, 0.389, -0.077],
		[0.487, 0.25, 0.258, -0.143, 0.031], [0.59, 0.129, 0.147, -0.261, 0.074],
		[0.62, 0.076, 0.076, -0.352, 0.116], [0.632, 0.022, 0.024, -0.518, 0.127]],
		color, 16)
	m.bead(Vector3(0.126, 0.594, -0.536), Vector3.ONE * 0.071, BRASS)
	m.band(Vector3(0, 0.227, -0.042), Vector3(0.474, 0.032, 0.467), color.darkened(0.39),
		Vector3.ZERO, 16)
	m.band(Vector3(0, 0.213, -0.042), Vector3(0.477, 0.012, 0.469), BRASS, Vector3.ZERO, 16)
	for s in [-1.0, 1.0]:
		m.bead(Vector3(s * 0.408, -0.052, 0.042), Vector3(0.079, 0.227, 0.099), color,
			Vector3(0.12, 0, -s * 0.172))
		m.rod(Vector3(s * 0.394, -0.234, 0.104), Vector3(s * 0.407, 0.196, 0.212),
			0.024, BRASS)
	_gem(m, Vector3(0, 0.251, 0.435), 0.078, BRASS)
	_gem(m, Vector3(0, 0.224, -0.537), 0.112, BRASS)


static func _gem(m: Carving, p: Vector3, size: float, color: Color) -> void:
	m.inlay(p, [Vector2(0, -size), Vector2(size * 0.66, 0), Vector2(0, size),
		Vector2(-size * 0.66, 0)], 0.056, color)


static func apron(m: Carving, job: String, trim: Color) -> void:
	if job in ["tukang bengkel", "tukang kayu", "penjaga lumbung", "petani"]:
		var apron_color := LEATHER if job.begins_with("tukang") else Color("dfbe83")
		m.inlay(Vector3(0, 0.751, 0.245), [Vector2(-0.223, -0.294), Vector2(0.223, -0.294),
			Vector2(0.152, 0.296), Vector2(-0.152, 0.296)], 0.052, apron_color, Vector3(-0.06, 0, 0))
		m.rod(Vector3(-0.192, 0.642, 0.259), Vector3(0.192, 0.642, 0.259), 0.04, WALNUT)
		for s in [-1.0, 1.0]:
			m.rod(Vector3(s * 0.2, 0.625, -0.167), Vector3(-s * 0.132, 1.091, -0.224),
				0.041, apron_color)
			m.bead(Vector3(s * 0.127, 0.94, 0.262), Vector3.ONE * 0.029, BRASS)
		m.bead(Vector3(0.199, 0.614, -0.221), Vector3(0.11, 0.14, 0.073), LEATHER)
		if job == "tukang kayu":
			m.rod(Vector3(0.21, 0.674, -0.21), Vector3(0.351, 1.033, -0.244), 0.035, LINEN)
			m.rod(Vector3(0.241, 1.082, -0.24), Vector3(0.433, 0.996, -0.24), 0.081, WALNUT)
		elif job == "penjaga lumbung":
			m.rod(Vector3(0.141, 0.683, -0.29), Vector3(0.157, 0.434, -0.29), 0.026, BRASS)
			m.rod(Vector3(0.155, 0.474, -0.29), Vector3(0.219, 0.474, -0.29), 0.028, BRASS)
	else:
		m.inlay(Vector3(0, 0.778, -0.236), [Vector2(-0.296, -0.33), Vector2(0.296, -0.33),
			Vector2(0.217, 0.31), Vector2(-0.217, 0.31)], 0.056, trim, Vector3(0.155, 0, 0))
		_gem(m, Vector3(0, 0.783, -0.279), 0.136, BRASS)
		if job in ["pendeta", "penggembala"]:
			m.rod(Vector3(0.255, 0.251, -0.33), Vector3(0.574, 1.67, -0.298),
				0.033, WALNUT, 0.046)
			_gem(m, Vector3(0.574, 1.73, -0.299), 0.145, JADE if job == "pendeta" else LINEN)
			m.band(Vector3(0.574, 1.625, -0.298), Vector3(0.087, 0.032, 0.087), BRASS)


static func hat(m: Carving, job: String, trim: Color, hair: Color, style: int,
		long_hair: bool = false) -> void:
	match job:
		"petani":
			var straw := Color("ebb34e").lightened((style % 3) * 0.104)
			m.profile(Vector3.ZERO, [[0.167, 0.589, 0.551], [0.201, 0.586, 0.549],
				[0.326, 0.398, 0.383], [0.526, 0.141, 0.13], [0.563, 0.056, 0.057]], straw, 16)
			m.band(Vector3(0, 0.178, 0), Vector3(0.599, 0.018, 0.556), Color("ad6335"), Vector3.ZERO, 16)
			m.band(Vector3(0, 0.333, 0), Vector3(0.409, 0.035, 0.392), Color("aa482f"), Vector3.ZERO, 16)
			_sprig(m, Vector3(0.364, 0.317, 0.173))
		"pendeta":
			m.profile(Vector3.ZERO, [[0.189, 0.425, 0.423], [0.365, 0.33, 0.336],
				[0.463, 0.227, 0.232], [0.668, 0.047, 0.062, -0.078]], trim, 10)
			m.band(Vector3(0, 0.225, 0), Vector3(0.424, 0.038, 0.425), LINEN)
			_gem(m, Vector3(0, 0.25, 0.43), 0.106, JADE)
			m.bead(Vector3(0, 0.662, -0.077), Vector3.ONE * 0.072, BRASS)
		"tukang bengkel":
			m.profile(Vector3.ZERO, [[0.191, 0.432, 0.411], [0.365, 0.383, 0.352],
				[0.502, 0.294, 0.265], [0.549, 0.178, 0.178]], COPPER, 12)
			m.band(Vector3(0, 0.271, 0), Vector3(0.432, 0.059, 0.419), WALNUT, Vector3.ZERO, 12)
			for s in [-1.0, 1.0]:
				var rot := Vector3(1.37, s * 0.36, 0)
				m.band(Vector3(s * 0.159, 0.255, 0.379), Vector3(0.143, 0.061, 0.143), BRASS, rot)
				m.band(Vector3(s * 0.177, 0.267, 0.422), Vector3(0.114, 0.034, 0.114), Color("25505a"), rot)
				m.bead(Vector3(s * 0.188, 0.306, 0.452), Vector3(0.043, 0.02, 0.021), JADE)
		"kepala desa":
			m.profile(Vector3.ZERO, [[0.154, 0.447, 0.415], [0.287, 0.465, 0.439],
				[0.417, 0.411, 0.379], [0.498, 0.235, 0.227]], trim, 12)
			m.band(Vector3(0, 0.217, 0), Vector3(0.462, 0.031, 0.434), BRASS, Vector3.ZERO, 12)
			m.band(Vector3(0, 0.471, 0), Vector3(0.311, 0.021, 0.296), BRASS, Vector3.ZERO, 12)
			_gem(m, Vector3(0, 0.255, 0.437), 0.136, BRASS)
			_gem(m, Vector3(0, 0.256, 0.451), 0.08, JADE)
		"penjaga lumbung", "pedagang":
			var rot := Vector3(0, 0, 0.172 if job == "pedagang" else -0.125)
			m.profile(Vector3.ZERO, [[0.153, 0.431, 0.419], [0.328, 0.489, 0.449],
				[0.429, 0.452, 0.406], [0.511, 0.234, 0.252]], trim, 12, rot)
			m.band(Vector3(0, 0.212, 0), Vector3(0.469, 0.034, 0.454), BRASS, rot, 12)
			if job == "pedagang":
				_sprig(m, Vector3(0.34, 0.349, 0.212))
			else:
				m.bead(Vector3(0.061, 0.505, 0), Vector3.ONE * 0.07, BRASS)
				m.bead(Vector3(0, 0.156, 0.362), Vector3(0.344, 0.044, 0.129), trim)
				_grain_mark(m)
		_:
			m.band(Vector3(0, 0.213, -0.021), Vector3(0.467, 0.077, 0.439), trim,
				Vector3(-0.017, 0, -0.031), 12)
			m.bead(Vector3(0, 0.449, -0.206), Vector3(0.161, 0.194, 0.178), hair)
			m.band(Vector3(0, 0.362, -0.151), Vector3(0.19, 0.026, 0.223), BRASS)
			if job == "penggembala":
				_sprig(m, Vector3(0.34, 0.209, 0.197))
	if not long_hair:
		back_hair(m, hair, style)


static func back_hair(m: Carving, hair: Color, style: int) -> void:
	for i in (3 if style < 3 else 5):
		var a := (i - (1 if style < 3 else 2)) * 0.4
		m.bead(Vector3(0.35 * sin(a), -0.058, -0.329 * cos(a)),
			Vector3(0.122, 0.156 + style * 0.017, 0.101), hair)


## Tanda penjaga lumbung: tiga bulir krem menyembul miring di
## sisi topi, satu noda merah tua di pangkalnya. Motif yang sama
## dengan cap karung dan bungkusan upah, terbaca dari samping
## dan belakang-samping, bukan cuma dari depan.
static func _grain_mark(m: Carving) -> void:
	var base := Vector3(0.40, 0.27, 0.02)
	m.bead(base, Vector3(0.055, 0.075, 0.14), Color("7a2e2a"))
	for i in range(-1, 2):
		var tip := base + Vector3(0.13, 0.30 - absf(i) * 0.055,
			i * 0.105)
		m.rod(base + Vector3(0.01, 0.02, i * 0.045), tip, 0.026,
			Color("c9a45c"), 0.014)
		m.bead(tip + Vector3(0.015, 0.045, i * 0.012),
			Vector3(0.048, 0.115, 0.048), LINEN,
			Vector3(i * 0.30, 0, -0.42))


static func _sprig(m: Carving, p: Vector3) -> void:
	m.rod(p, p + Vector3(0.129, 0.284, -0.047), 0.017, LEATHER)
	m.bead(p + Vector3(0.037, 0.166, -0.023), Vector3(0.067, 0.112, 0.031),
		Color("7eb459"), Vector3(0, 0, 0.211))
	m.bead(p + Vector3(0.159, 0.232, -0.031), Vector3(0.069, 0.143, 0.042),
		LINEN, Vector3(0, 0, -0.846))
