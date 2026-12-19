extends RefCounted
## Pegangan alat di titik genggam tangan. Mata kapak dan sekop punya
## kontur sendiri, tepi baja terang serta pasak kuningan.

const Carving = preload("res://scripts/carved_mesh.gd")
const WALNUT := Color("603127")
const OAK := Color("b66a36")
const BRASS := Color("ffbb54")
const STEEL := Color("516375")
const EDGE := Color("cbdfdd")
const LINEN := Color("ffdda8")
## Warna mangkuk satu sumber: mangkuk di tangan dan mangkuk
## terbang jatah di fx_layer membaca konstanta yang sama.
const BOWL_OUTER := Color("436d77")
const BOWL_RIM := LINEN
const BOWL_MEAL := Color("ffe9c4")


static func tool(arm: Node3D, kind: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0, -0.439, 0.066)
	arm.add_child(pivot)
	var m := Carving.new()
	var h := 0.57 if kind == "palu" else 0.828
	m.rod(Vector3(0, 0.173, 0), Vector3(0, -h, 0), 0.048, OAK, 0.039, 8)
	m.rod(Vector3(0, 0.159, 0), Vector3(0, -0.225, 0), 0.054, WALNUT)
	for y in [0.164, -0.219, -h + 0.145]:
		m.band(Vector3(0, y, 0), Vector3(0.061, 0.028, 0.061), BRASS, Vector3.ZERO, 8)
	match kind:
		"kapak":
			# Mata ke -Z lokal lengan: saat ayunan kontak lengan
			# miring ke depan, mata menghadap bawah-depan ke batang,
			# bukan ke atas seperti sebelumnya.
			var rot := Vector3(0, PI * 0.5, 0)
			m.inlay(Vector3(0, -h, 0), [Vector2(-0.12, -0.072),
				Vector2(0.252, -0.161), Vector2(0.285, 0.187),
				Vector2(-0.12, 0.078)], 0.136, STEEL, rot)
			m.inlay(Vector3(0, -h, 0), [Vector2(0.201, -0.15), Vector2(0.3, -0.184),
				Vector2(0.346, -0.058), Vector2(0.344, 0.084),
				Vector2(0.293, 0.211), Vector2(0.21, 0.17)], 0.145, EDGE, rot)
			m.rod(Vector3(-0.087, -h, 0), Vector3(0.087, -h, 0), 0.057, BRASS)
		"palu":
			m.rod(Vector3(0, -h, -0.174), Vector3(0, -h, 0.178), 0.154, STEEL, -1, 8)
			for z in [-0.177, 0.177]:
				m.band(Vector3(0, -h, z), Vector3(0.171, 0.043, 0.171), BRASS,
					Vector3(PI * 0.5, 0, 0), 8)
			m.rod(Vector3(-0.163, -h, 0), Vector3(0.163, -h, 0), 0.061, EDGE)
		"sekop":
			m.inlay(Vector3(0, -h, 0), [Vector2(-0.161, -0.08), Vector2(0, -0.221),
				Vector2(0.161, -0.08), Vector2(0.161, 0.15),
				Vector2(-0.161, 0.15)], 0.061, STEEL)
			m.inlay(Vector3(0, -h, 0), [Vector2(-0.159, -0.108), Vector2(0, -0.247),
				Vector2(0.159, -0.108), Vector2(0.16, -0.043),
				Vector2(-0.16, -0.043)], 0.068, EDGE)
			m.rod(Vector3(0, -h + 0.225, 0.027), Vector3(0, -h - 0.08, 0.046), 0.042, BRASS, 0.009)
	m.mount(pivot)
	pivot.visible = false
	return pivot


static func bowl(body: Node3D) -> Node3D:
	var m := Carving.new()
	m.profile(Vector3.ZERO, [[-0.113, 0.096, 0.096], [-0.072, 0.132, 0.132],
		[0.045, 0.163, 0.163], [0.059, 0.149, 0.149]], BOWL_OUTER)
	m.band(Vector3(0, 0.021, 0), Vector3(0.161, 0.018, 0.161), BOWL_RIM)
	m.bead(Vector3(0, 0.044, 0), Vector3(0.141, 0.067, 0.141), BOWL_MEAL)
	var node := m.mount(body)
	node.visible = false
	return node


static func sip(parts: Dictionary, dish: Node3D, amount: float) -> void:
	parts.arm_r.rotation = Vector3(-1.48 - 0.65 * amount, -0.43, 0)
	parts.arm_l.rotation = Vector3(-1.48 - 0.65 * amount, 0.43, 0)
	parts.head.rotation.x = 0.135 - 0.22 * amount
	dish.visible = true
	dish.position = Vector3(0, 0.993 + 0.249 * amount, 0.425)
	dish.rotation.x = -0.316 * amount


static func basket(body: Node3D) -> Node3D:
	var m := Carving.new()
	m.profile(Vector3.ZERO, [[-0.137, 0.198, 0.131], [-0.09, 0.231, 0.144],
		[0.091, 0.282, 0.173]], OAK, 12)
	for y in [-0.082, 0.056]:
		m.band(Vector3(0, y, 0), Vector3(0.27 + y * 0.261, 0.024, 0.169 + y * 0.15),
			BRASS, Vector3.ZERO, 12)
	for i in 3:
		var fruit: Color = [Color("d63e2c"), Color("8fad39"), Color("ff832b")][i]
		var pos := Vector3((i - 1) * 0.153, 0.108, -0.049 if i == 1 else 0.04)
		m.bead(pos, Vector3(0.096, 0.086, 0.094), fruit)
		m.rod(pos, pos + Vector3(0.031, 0.119, 0), 0.019, WALNUT)
	var node := m.mount(body)
	node.position = Vector3(0, 0.806, 0.389)
	return node
