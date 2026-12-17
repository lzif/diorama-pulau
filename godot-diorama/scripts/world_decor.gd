extends RefCounted
## Arah seni D gabungan: fondasi miniatur kayu dicat bersih,
## jejak hidup buku cerita, dua kutub cahaya teal rune kuil
## lawan oranye api bengkel dan lentera. Semua code-drawn dan
## masuk batch statis yang sama, tanpa footprint baru.

const Geo = preload("res://scripts/geo.gd")
const WOOD := Color(0.52, 0.38, 0.25)
const WOOD_DARK := Color(0.40, 0.29, 0.19)
const CREAM := Color(0.96, 0.90, 0.76)
const TEAL := Color(0.20, 0.58, 0.54)
const TEAL_GLOW := Color(0.35, 0.95, 0.88)
const ORANGE := Color(0.94, 0.54, 0.22)
const ORANGE_GLOW := Color(1.0, 0.66, 0.28)
const BRASS := Color(0.82, 0.60, 0.28)
const STONE := Color(0.68, 0.65, 0.58)
const ACCENTS: Array[Color] = [
	Color(0.20, 0.58, 0.54), Color(0.88, 0.52, 0.26),
	Color(0.82, 0.36, 0.34), Color(0.36, 0.52, 0.78),
	Color(0.55, 0.42, 0.72), Color(0.86, 0.68, 0.28),
	Color(0.42, 0.66, 0.38), Color(0.80, 0.52, 0.62),
]


## Trim rumah dicat: bubungan, lis atap, pintu berwarna,
## kotak bunga, dan alas miniatur kayu di kaki dinding.
static func house_trim(house: Node3D, idx: int) -> void:
	var accent: Color = ACCENTS[idx % ACCENTS.size()]
	Geo.box(house, Vector3(0, 0.10, 0), Vector3(4.15, 0.20, 3.55),
		Color(0.62, 0.46, 0.30))
	Geo.box(house, Vector3(0, 4.12, 0), Vector3(0.26, 0.20, 3.85),
		WOOD_DARK)
	for sx in [-2.08, 2.08]:
		Geo.box(house, Vector3(sx, 2.42, 0), Vector3(0.16, 0.18, 3.75),
			accent.darkened(0.12))
	Geo.box(house, Vector3(-0.7, 0.98, 1.56), Vector3(0.78, 1.82, 0.08),
		accent)
	Geo.sphere(house, Vector3(-0.42, 0.98, 1.64), 0.055, BRASS)
	Geo.box(house, Vector3(0.85, 1.02, 1.62), Vector3(0.95, 0.18, 0.24),
		WOOD)
	for i in 3:
		Geo.sphere(house, Vector3(0.57 + i * 0.28, 1.20, 1.64), 0.11,
			[Color(0.94, 0.50, 0.54), Color(0.98, 0.78, 0.36),
			Color(0.72, 0.55, 0.92)][i])
	Geo.box(house, Vector3(-1.55, 1.55, 1.56), Vector3(0.42, 0.62, 0.07),
		accent.lightened(0.18))


## Kebun kain dan jalur aus di samping rumah: pagar rendah,
## baris tanaman, jemuran, dan batu pijakan ke plaza.
static func garden(b, parent: Node3D, pos: Vector2, rot: float,
		idx: int, center: Vector2) -> void:
	var side = Vector2(cos(rot), -sin(rot))
	var front = Vector2(sin(rot), cos(rot))
	var base = pos + side * 3.1 + front * 0.6
	var accent: Color = ACCENTS[idx % ACCENTS.size()]
	for i in 4:
		var p = base + front * (float(i) - 1.5) * 0.85
		Geo.box(parent, Vector3(p.x, b._ground_y(p.x, p.y) + 0.32, p.y),
			Vector3(0.13, 0.64, 0.13), WOOD_DARK, Vector3(0, rot, 0))
		var crop = p + side * 0.55
		Geo.sphere(parent,
			Vector3(crop.x, b._ground_y(crop.x, crop.y) + 0.34, crop.y),
			0.30, Color(0.40, 0.72, 0.34), Vector3(1, 0.75, 1))
		Geo.sphere(parent,
			Vector3(crop.x, b._ground_y(crop.x, crop.y) + 0.58, crop.y),
			0.13, Color(0.94, 0.55, 0.30))
	var pole_a = pos - side * 2.9 + front * 1.4
	var pole_b = pos - side * 2.9 - front * 1.4
	for p in [pole_a, pole_b]:
		Geo.cyl(parent, Vector3(p.x, b._ground_y(p.x, p.y) + 1.05, p.y),
			0.06, 2.1, WOOD_DARK, Vector3.ZERO, 7)
	for i in 3:
		var p = pole_a.lerp(pole_b, 0.22 + float(i) * 0.28)
		Geo.box(parent, Vector3(p.x, b._ground_y(p.x, p.y) + 1.78, p.y),
			Vector3(0.62, 0.72, 0.05),
			[accent, CREAM, Color(0.94, 0.70, 0.36)][i],
			Vector3(0, rot + PI / 2.0, 0.04))
	for i in 4:
		var p = pos.lerp(center, 0.16 + float(i) * 0.13)
		Geo.cyl(parent, Vector3(p.x, b._ground_y(p.x, p.y) + 0.07, p.y),
			0.42, 0.10, STONE.lightened(0.10), Vector3.ZERO, 9)


## Lapak kain bergaris, baki dagangan, bunting, lentera oranye.
static func stall_trim(stall: Node3D, canopy: Color,
		lamp_mats: Array) -> void:
	for i in 5:
		var x = -1.24 + float(i) * 0.62
		Geo.box(stall, Vector3(x, 2.50, 0), Vector3(0.60, 0.10, 2.05),
			canopy if i % 2 == 0 else CREAM, Vector3(0.10, 0, 0))
	for i in 7:
		var x = -1.35 + float(i) * 0.45
		Geo.sphere(stall, Vector3(x, 2.34, 1.02), 0.13,
			canopy if i % 2 == 0 else CREAM, Vector3(1, 0.7, 0.5))
	for tray in [-0.85, 0.0, 0.85]:
		Geo.box(stall, Vector3(tray, 0.92, 0.28), Vector3(0.78, 0.14, 0.62),
			WOOD_DARK)
		for i in 4:
			Geo.sphere(stall,
				Vector3(tray - 0.22 + float(i % 2) * 0.44, 1.10,
					0.14 + float(i / 2) * 0.30),
				0.16, [Color(0.94, 0.52, 0.28), Color(0.68, 0.84, 0.36),
				Color(0.96, 0.78, 0.32)][i % 3])
	for i in 5:
		var x = -1.1 + float(i) * 0.55
		Geo.box(stall, Vector3(x, 2.08, 0.78), Vector3(0.34, 0.42, 0.04),
			ACCENTS[i % ACCENTS.size()], Vector3(0, 0, 0.12))
	var lamp_mat := Geo.emissive_mat(ORANGE_GLOW, 1.6)
	lamp_mats.append(lamp_mat)
	Geo.box(stall, Vector3(1.28, 1.92, 0.72), Vector3(0.22, 0.30, 0.22),
		ORANGE_GLOW, Vector3.ZERO, lamp_mat)


## Kutub teal: panji, lingkaran batu rune, lentera rune.
static func temple_pole(temple: Node3D, rune_mats: Array) -> void:
	for sx in [-2.2, 2.2]:
		Geo.cyl(temple, Vector3(sx, 2.1, 3.0), 0.07, 4.2,
			WOOD_DARK, Vector3.ZERO, 8)
		Geo.box(temple, Vector3(sx + (0.42 if sx < 0 else -0.42), 3.55, 3.0),
			Vector3(0.84, 1.25, 0.06), TEAL)
	var rune_mat := Geo.emissive_mat(TEAL_GLOW, 2.0)
	rune_mats.append(rune_mat)
	for i in 10:
		var ang = float(i) / 10.0 * TAU
		var p = Vector3(cos(ang) * 2.5, 0.72, 0.4 + sin(ang) * 2.5)
		Geo.box(temple, p, Vector3(0.42, 0.16, 0.30),
			TEAL_GLOW, Vector3(0, -ang, 0), rune_mat)


## Kutub oranye: mulut tungku menyala, tumpukan bara, lentera.
static func workshop_pole(shop: Node3D, lamp_mats: Array) -> void:
	var glow := Geo.emissive_mat(ORANGE_GLOW, 2.6)
	lamp_mats.append(glow)
	Geo.box(shop, Vector3(-1.2, 0.95, 2.32), Vector3(1.35, 1.35, 0.10),
		ORANGE, Vector3.ZERO, glow)
	Geo.box(shop, Vector3(-1.2, 1.72, 2.34), Vector3(1.7, 0.22, 0.12),
		WOOD_DARK)
	for i in 5:
		Geo.sphere(shop, Vector3(2.9 + float(i % 3) * 0.42, 0.28,
			2.15 + float(i / 3) * 0.42), 0.30, Color(0.16, 0.15, 0.17))
	Geo.box(shop, Vector3(-2.85, 0.45, 1.9), Vector3(0.85, 0.9, 0.85), WOOD)
	Geo.cyl(shop, Vector3(-2.85, 1.15, 1.9), 0.34, 0.5, WOOD_DARK,
		Vector3.ZERO, 10)
	var lamp_mat := Geo.emissive_mat(ORANGE_GLOW, 1.8)
	lamp_mats.append(lamp_mat)
	for sx in [-2.45, 0.35]:
		Geo.box(shop, Vector3(sx, 2.85, 2.42), Vector3(0.26, 0.36, 0.26),
			ORANGE_GLOW, Vector3.ZERO, lamp_mat)


## Sumur terbuka: cincin batu, air terlihat, ember dan tali.
static func well_top(well: Node3D) -> void:
	for i in 10:
		var ang = float(i) / 10.0 * TAU
		Geo.box(well, Vector3(cos(ang) * 1.02, 0.62, sin(ang) * 1.02),
			Vector3(0.62, 1.05, 0.34), STONE.darkened(0.05 * float(i % 2)),
			Vector3(0, -ang + PI / 2.0, 0))
	Geo.cyl(well, Vector3(0, 1.16, 0), 1.22, 0.16, STONE.lightened(0.08),
		Vector3.ZERO, 14, null, 1.22)
	Geo.cyl(well, Vector3(0, 0.92, 0), 0.88, 0.08,
		Color(0.22, 0.62, 0.72), Vector3.ZERO, 14)
	Geo.cyl(well, Vector3(0, 1.95, 0), 0.035, 1.15, WOOD_DARK,
		Vector3.ZERO, 6)
	Geo.cyl(well, Vector3(0, 1.28, 0), 0.24, 0.34, WOOD,
		Vector3.ZERO, 10, null, 0.19)
