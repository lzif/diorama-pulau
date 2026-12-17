extends RefCounted
## Gambar struktur sandbox dinamis arah seni D: miniatur kayu
## dicat bersih, aksen teal kuil dan oranye bengkel.

const Geo = preload("res://scripts/geo.gd")
const WOOD := Color(0.52, 0.38, 0.25)
const WOOD_DARK := Color(0.40, 0.29, 0.19)
const CREAM := Color(0.95, 0.88, 0.72)
const TERRA := Color(0.72, 0.38, 0.26)
const TEAL := Color(0.20, 0.55, 0.52)
const ORANGE := Color(0.92, 0.52, 0.22)
const BRASS := Color(0.82, 0.60, 0.28)
const STONE := Color(0.68, 0.65, 0.58)


static func collider_spec(kind: String) -> Array:
	var sizes = {
		"pagar": [Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.35)],
		"peti": [Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 0.8)],
		"pohon-tanam": [Vector3(0, 0.8, 0), Vector3(0.5, 1.6, 0.5)],
		"rumah-pemain": [Vector3(0, 1.4, 0), Vector3(3.4, 2.8, 3.0)],
		"gudang": [Vector3(0, 1.2, 0), Vector3(3.6, 2.4, 3.0)],
		"menara": [Vector3(0, 2.2, 0), Vector3(2.0, 4.4, 2.0)],
		"tembok": [Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 0.6)],
		"mesin": [Vector3(0, 1.1, 0), Vector3(2.6, 2.2, 2.0)],
		"tambang": [Vector3(0, 0.9, 0), Vector3(2.8, 1.8, 1.6)],
		"alat": [Vector3(0, 0.6, 0), Vector3(1.3, 1.2, 0.9)],
	}
	return sizes.get(kind, [])


static func build_node(kind: String, condition: float) -> Node3D:
	var node := Node3D.new()
	match kind:
		"pagar":
			for sx in [-0.8, 0.0, 0.8]:
				Geo.box(node, Vector3(sx, 0.5, 0), Vector3(0.15, 1.0, 0.15), WOOD_DARK)
				Geo.sphere(node, Vector3(sx, 1.04, 0), 0.10, TERRA)
			Geo.box(node, Vector3(0, 0.72, 0), Vector3(1.9, 0.13, 0.11), WOOD)
			Geo.box(node, Vector3(0, 0.38, 0), Vector3(1.9, 0.13, 0.11), WOOD)
		"peti":
			Geo.box(node, Vector3(0, 0.35, 0), Vector3(0.95, 0.7, 0.7), WOOD)
			Geo.box(node, Vector3(0, 0.76, 0), Vector3(1.04, 0.15, 0.78), WOOD_DARK)
			for sx in [-0.34, 0.34]:
				Geo.box(node, Vector3(sx, 0.42, 0.37), Vector3(0.10, 0.78, 0.05), BRASS)
			Geo.box(node, Vector3(0, 0.55, 0.39), Vector3(0.20, 0.24, 0.06), BRASS)
		"pohon-tanam":
			var grow = clampf(condition / 100.0, 0.25, 1.0)
			Geo.cyl(node, Vector3(0, 0.55 * grow, 0), 0.14, 1.1 * grow,
				WOOD_DARK, Vector3.ZERO, 7)
			Geo.cone(node, Vector3(0, 1.55 * grow, 0),
				0.95 * grow, 2.1 * grow, Color(0.30, 0.60, 0.32), 9)
			Geo.sphere(node, Vector3(0.3, 1.15 * grow, 0.2),
				0.34 * grow, Color(0.42, 0.72, 0.34))
		"rumah-pemain":
			Geo.box(node, Vector3(0, 0.16, 0), Vector3(3.7, 0.32, 3.3), STONE)
			Geo.box(node, Vector3(0, 1.25, 0), Vector3(3.4, 2.2, 3.0), CREAM)
			Geo.prism(node, Vector3(0, 2.3, 0), Vector3(4.0, 1.6, 3.6), TERRA)
			Geo.box(node, Vector3(0, 3.92, 0), Vector3(0.24, 0.18, 3.7), WOOD_DARK)
			Geo.box(node, Vector3(-0.7, 0.95, 1.53), Vector3(0.85, 1.9, 0.1), TEAL)
			Geo.box(node, Vector3(0.85, 1.5, 1.53), Vector3(0.75, 0.75, 0.1),
				Color(1.0, 0.82, 0.48))
			Geo.box(node, Vector3(0.85, 1.06, 1.60), Vector3(0.9, 0.16, 0.2), WOOD)
			for i in 3:
				Geo.sphere(node, Vector3(0.58 + i * 0.27, 1.22, 1.62),
					0.10, Color(0.92, 0.48, 0.52))
		"gudang":
			Geo.box(node, Vector3(0, 1.0, 0), Vector3(3.6, 2.0, 3.0),
				Color(0.76, 0.58, 0.38))
			Geo.prism(node, Vector3(0, 2.0, 0), Vector3(4.1, 1.4, 3.5),
				Color(0.50, 0.36, 0.24))
			Geo.box(node, Vector3(0, 0.85, 1.53), Vector3(1.5, 1.7, 0.1), WOOD_DARK)
			Geo.box(node, Vector3(1.45, 0.4, 1.2), Vector3(0.7, 0.8, 0.7), WOOD)
			Geo.sphere(node, Vector3(1.45, 0.95, 1.2), 0.30,
				Color(0.92, 0.68, 0.30), Vector3(1, 0.8, 1))
		"menara":
			Geo.cyl(node, Vector3(0, 2.2, 0), 1.1, 4.4, STONE, Vector3.ZERO, 10)
			Geo.cyl(node, Vector3(0, 4.45, 0), 1.28, 0.3, WOOD_DARK, Vector3.ZERO, 10)
			Geo.cone(node, Vector3(0, 5.35, 0), 1.7, 1.8, TEAL, 10)
			Geo.box(node, Vector3(0, 3.4, 1.02), Vector3(0.55, 0.8, 0.12),
				Color(1.0, 0.82, 0.48))
			Geo.box(node, Vector3(0.55, 6.15, 0), Vector3(1.0, 0.42, 0.05), ORANGE)
		"tembok":
			Geo.box(node, Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 0.5), STONE)
			for sx in [-1.05, -0.35, 0.35, 1.05]:
				Geo.box(node, Vector3(sx, 1.78, 0), Vector3(0.5, 0.36, 0.55),
					STONE.darkened(0.08))
		"mesin":
			Geo.box(node, Vector3(0, 0.9, 0), Vector3(2.6, 1.8, 2.0),
				Color(0.38, 0.40, 0.44))
			Geo.cyl(node, Vector3(0.8, 2.4, 0), 0.32, 1.6,
				Color(0.62, 0.42, 0.28), Vector3.ZERO, 10)
			Geo.cyl(node, Vector3(-0.7, 1.0, 1.05), 0.75, 0.25,
				BRASS, Vector3(PI / 2, 0, 0), 14)
			var glow := Geo.emissive_mat(Color(1.0, 0.55, 0.20), 2.4)
			Geo.box(node, Vector3(0.55, 0.75, 1.03), Vector3(0.8, 0.9, 0.08),
				ORANGE, Vector3.ZERO, glow)
		"tambang":
			Geo.box(node, Vector3(0, 0.8, 0), Vector3(2.8, 1.6, 0.4),
				Color(0.32, 0.26, 0.22))
			for sx in [-1.2, 1.2]:
				Geo.box(node, Vector3(sx, 0.9, 0), Vector3(0.3, 1.8, 0.5), WOOD)
			Geo.box(node, Vector3(0, 1.78, 0), Vector3(2.9, 0.3, 0.55), WOOD_DARK)
			Geo.box(node, Vector3(0, 0.35, 1.2), Vector3(1.2, 0.7, 0.9),
				Color(0.20, 0.20, 0.22))
			Geo.sphere(node, Vector3(-0.25, 0.82, 1.2), 0.28, Color(0.14, 0.14, 0.16))
			Geo.sphere(node, Vector3(0.3, 0.80, 1.1), 0.24, Color(0.18, 0.18, 0.20))
		"alat":
			Geo.box(node, Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.9),
				Color(0.42, 0.44, 0.48))
			Geo.cyl(node, Vector3(0, 1.25, 0), 0.42, 0.7, BRASS, Vector3.ZERO, 12)
			Geo.box(node, Vector3(0, 0.95, 0.48), Vector3(0.7, 0.16, 0.08), ORANGE)
	var spec = collider_spec(kind)
	if not spec.is_empty():
		Geo.collider_box(node, spec[0], spec[1])
	return node
