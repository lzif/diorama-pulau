extends Node3D
## Efek hasil aksi dan penanda sasaran. Node dipakai ulang,
## jumlah terbatas supaya draw call tidak meledak.

const DynamicView = preload("res://scripts/dynamic_view.gd")
const Sandbox = preload("res://scripts/sim/sim_sandbox.gd")
const Timber = preload("res://scripts/timber.gd")
const Geo = preload("res://scripts/geo.gd")
const HandProps = preload("res://scripts/hand_props.gd")

## Mesh transfer dibuat sekali lalu dipakai ulang: bungkusan
## pangan, bilah kayu, dan dua bagian mangkuk jatah.
static var _transfer_meshes := {}

var world_data: RefCounted = null
var _area := preload("res://scripts/area_preview.gd").new()
var _picks: Array[MeshInstance3D] = []
var _marker: Node3D
var _marker_ring: MeshInstance3D
var _marker_tip: MeshInstance3D
var _player_ring: MeshInstance3D
var _ghost: Node3D
var _ghost_fence: MeshInstance3D
var _fence_meshes := {}
var _locked_rails: Array[MeshInstance3D] = []
var _locked_stakes := PackedVector2Array()
var _model: Node3D
var _road_at := Vector2.INF
var _model_kind := ""
var _tint := ShaderMaterial.new()
var _outline := StandardMaterial3D.new()
var _ghost_box: MeshInstance3D
var _ghost_ring: MeshInstance3D
var _ghost_end: MeshInstance3D
var _effects: Array = []
var _elapsed := 0.0
var ghost_kind := ""
var ghost_radius := 0.0
var _hold_transfer := false
var _tip_base := 2.35


func _ground_y(x: float, z: float) -> float:
	return world_data.height_at(x, z) if world_data != null \
		else Geo.height_at(x, z)


func show_area(area, valid: bool, nodes: Dictionary) -> void:
	_area.refresh(world_data, area, valid, nodes)


func _ready() -> void:
	add_child(_area)
	_marker = Node3D.new()
	add_child(_marker)
	_marker_ring = _flat_ring(_marker, 0.62, Color(0.35, 0.95, 0.88))
	# Permata dengan dua lereng menangkap cahaya saat berputar.
	var jewel := Timber.new()
	jewel.turn(Vector3.ZERO,[Vector2(0.009,-0.263),Vector2(0.198,0.081),
		Vector2(0.091,0.211)],Color.WHITE,5)
	_marker_tip = jewel.mount(_marker,Geo.emissive_mat(Color("ffb622"),1.48))
	_marker_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	_player_ring = _flat_ring(self, 0.55, Color(1.0, 0.92, 0.72))
	_ghost = Node3D.new()
	add_child(_ghost)
	_ghost_ring = _flat_ring(_ghost, 0.95, Color(0.55, 0.95, 0.85))
	_ghost_end = _flat_ring(_ghost, 0.29, Color.WHITE)
	_ghost_box = Geo.box(_ghost, Vector3(0, 0.45, 0),
		Vector3(0.95, 0.9, 0.8), Color(0.55, 0.95, 0.85))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.95, 0.82, 0.35)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_box.material_override = gm
	var fence := Timber.new()
	preload("res://scripts/dynamic_view.gd").fence(fence)
	_ghost_fence = fence.mount(_ghost)
	_fence_meshes[4] = _ghost_fence.mesh
	_ghost_fence.material_override = gm
	_ghost_fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false


func _flat_ring(parent: Node3D, radius: float, color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.115
	torus.outer_radius = radius
	torus.rings = 28
	torus.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.position.y = 0.10
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Penanda di badan atau struktur sasaran terkunci.
func set_marker(pos: Vector2, radius: float, color: Color,
		tip_height: float = 2.35, above_obstacle := false) -> void:
	_marker.visible = true
	_marker.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 0.06, pos.y)
	var s = maxf(radius, 0.55) / 0.62
	_marker_ring.scale = Vector3(s, 1.0, s)
	var ring := (_marker_ring.mesh as TorusMesh).material as StandardMaterial3D
	ring.no_depth_test = above_obstacle
	ring.albedo_color = color
	ring.emission = color
	_tip_base = tip_height
	_marker_tip.position.y = tip_height
	_marker_tip.visible = radius < 2.0 and tip_height > 0.0


func mark_rails(points: PackedVector2Array) -> void:
	while _picks.size() < points.size() - 1:
		var ring := _flat_ring(self, 0.68, Color("ffb328"))
		ring.mesh.material.no_depth_test = true
		_picks.append(ring)
	for i in _picks.size():
		var ring := _picks[i]
		ring.visible = i + 1 < points.size()
		if ring.visible:
			var mid := (points[i] + points[i + 1]) * 0.5
			ring.position = Vector3(mid.x, _ground_y(mid.x, mid.y) + 0.18, mid.y)


func hide_marker() -> void:
	_marker.visible = false


func set_player_pos(pos: Vector3) -> void:
	_player_ring.position = Vector3(pos.x,
		_ground_y(pos.x, pos.z) + 0.109, pos.z)


## Bayangan titik bangun, sama persis dengan titik eksekusi.
func set_ghost(pos: Vector2, radius: float, valid: bool,
		kind: String = "", vertical := false, span := Vector2.ZERO, points := false,
		stakes := PackedVector2Array(), turns := 0, copying := false) -> void:
	_ghost.visible = true
	ghost_kind = kind
	ghost_radius = radius
	_ghost.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 0.05, pos.y)
	var s = maxf(radius, 0.6) / 0.95
	_ghost_ring.scale = Vector3(s, 1.0, s)
	# Kotak bayangan mengikuti tapak dan tinggi kind sebenarnya,
	# rumah besar tidak lagi digambar seukuran peti.
	var height = 2.6 if kind in ["rumah", "gudang", "menara"] \
		else 1.7 if kind == "pohon" else 0.9
	var footprint = maxf(radius, 0.6) * 1.5
	_ghost_box.scale = Vector3(footprint / 0.95, height / 0.9,
		footprint / 0.8)
	var structure := Sandbox.rotatable(kind)
	_ghost_box.visible = kind != "pagar" and not structure
	_ghost_ring.visible = not structure
	if _model != null:
		_model.visible = structure
	_ghost_fence.visible = kind == "pagar" and (not points or span.length() > 0.04)
	var orientation := -span.angle() if points else (PI / 2 if vertical else 0.0)
	_ghost.position.y = _fit_rail(_ghost_fence, pos, span, orientation, points)
	_show_locked_rails(stakes)
	_ghost_end.visible = points and span != Vector2.ZERO
	_ghost_ring.position = Vector3(0, 0.1, 0)
	if points:
		_ghost_ring.scale = Vector3(0.36, 1, 0.36)
		for ring in [_ghost_ring, _ghost_end]:
			var tip := pos + span * (-0.5 if ring == _ghost_ring else 0.5)
			ring.position = Vector3(tip.x, _ground_y(tip.x, tip.y) + 0.13, tip.y) - _ghost.position
	_ghost_box.position.y = height * 0.5
	var color = Color(0.45, 0.95, 0.82) if valid else Color(0.98, 0.45, 0.38)
	if kind == "pagar" or structure:
		color = Color("05bba0") if valid else Color("ef4231")
	if points:
		# Salinan dipasang utuh. Warna berlaku untuk semua ruasnya.
		for rail in _locked_rails:
			if rail.visible:
				rail.material_override.albedo_color = Color(color, 0.68) if copying else Color("ffb64ddd")
	if structure:
		# Di laut, tampilkan seluruh rancangan yang ditolak di atas air.
		_ghost.position.y = maxf(0.35, _ghost.position.y)
		_show_model(kind, turns, Color("008cca") if valid else Color("ed3926"))
	(_ghost_box.material_override as StandardMaterial3D).albedo_color = \
		Color(color, 0.68 if kind == "pagar" else 0.35)
	(_ghost_end.mesh as TorusMesh).material.albedo_color = color
	(_ghost_end.mesh as TorusMesh).material.emission = color
	(_ghost_ring.mesh as TorusMesh).material.albedo_color = color
	(_ghost_ring.mesh as TorusMesh).material.emission = color


# Satu model tanpa fisika. Seret dan putar hanya memindahkan induknya.
func _show_model(kind: String, turns: int, color: Color) -> void:
	if _tint.shader == null:
		_tint.shader = preload("res://scripts/build_preview.gdshader")
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.no_depth_test = true
		_outline.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_outline.render_priority = 1
	var center := Vector2(_ghost.position.x, _ghost.position.z)
	if kind != _model_kind or (kind == "jalan" and _road_at != center):
		_road_at = center
		if _model != null:
			_model.hide()
			_model.queue_free()
		_model_kind = kind
		var record := Sandbox.record_name(kind)
		_model = DynamicView.build_node(record, 100.0, Vector2.ZERO, true, world_data, center)
		_ghost.add_child(_model)
		for part in _model.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _tint
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var half := Sandbox.BuildingRecord.half_size(record, 0)
		var frame := Timber.new()
		for side in [-1.0, 1.0]:
			frame.board(Vector3(half.x * side, 0.04, 0), Vector3(0.06, 0.04, half.y * 2), Color.WHITE)
			frame.board(Vector3(0, 0.04, half.y * side), Vector3(half.x * 2, 0.04, 0.06), Color.WHITE)
		frame.mount(_model, _outline).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var arrow := Timber.new()
		var x := -0.7 if kind == "rumah" else 0.0
		for side in [-1.0, 1.0]:
			arrow.beam(Vector3(x + 0.36 * side, 0.07, half.y + 0.31),
				Vector3(x, 0.07, half.y + 0.68), 0.14, 0.14, Color.WHITE)
		var tip := _outline.duplicate() as StandardMaterial3D
		tip.albedo_color = Color("fff6cf")
		tip.render_priority = 2
		var pointer := arrow.mount(_model, tip)
		pointer.visible = kind not in Sandbox.BuildingRecord.SURFACES
		pointer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.rotation.y = 0 if kind == "jalan" else turns * PI / 2
	if kind == "jembatan":
		DynamicView.Paths.fit_bridge(_model, world_data, center, turns, true)
		_ghost.position.y = _model.position.y
		_model.position.y = 0
	var border := Color(color.darkened(0.35), 1.0)
	if _outline.albedo_color != border:
		_outline.albedo_color = border
		_tint.set_shader_parameter("tint", color)


func _fit_rail(rail: MeshInstance3D, pos: Vector2, span: Vector2, orientation: float, points: bool) -> float:
	var pos_y := _ghost.position.y
	# Cache satu mesh per jumlah sela. Seretan berikutnya cukup mengubah skala.
	var gaps := clampi(roundi((span.length() - 0.288) / 0.403), 1, 13) if points else 4
	var length := gaps * 0.403 + 0.288
	if not _fence_meshes.has(gaps):
		var timber := Timber.new()
		preload("res://scripts/dynamic_view.gd").fence(timber, length)
		_fence_meshes[gaps] = timber.mesh()
	rail.mesh = _fence_meshes[gaps]
	var frame := Basis(Vector3.UP, orientation)
	if points:
		var a := pos - span * 0.5
		var b := pos + span * 0.5
		var low := _ground_y(a.x, a.y)
		var high := _ground_y(b.x, b.y)
		pos_y = (low + high) * 0.5 + 0.05
		frame.x *= maxf(0.01, span.length() / length)
		frame.x.y = (high - low) / length
	rail.basis = frame
	return pos_y


# Rel terkunci berwarna emas. Posisi dunia tetap selama ujung aktif digeser.
func _show_locked_rails(stakes: PackedVector2Array) -> void:
	if stakes == _locked_stakes:
		return
	_locked_stakes = stakes.duplicate()
	while _locked_rails.size() < stakes.size() - 1:
		var rail := MeshInstance3D.new()
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rail.material_override = _ghost_fence.material_override.duplicate()
		rail.material_override.albedo_color = Color("ffb64ddd")
		add_child(rail)
		_locked_rails.append(rail)
	for i in _locked_rails.size():
		var rail := _locked_rails[i]
		rail.visible = i + 1 < stakes.size()
		if rail.visible:
			var mid := (stakes[i] + stakes[i + 1]) * 0.5
			var delta := stakes[i + 1] - stakes[i]
			var y := _fit_rail(rail, mid, delta, -delta.angle(), true)
			rail.position = Vector3(mid.x, y, mid.y)


func hide_ghost() -> void:
	_ghost.visible = false
	if not _locked_stakes.is_empty():
		_show_locked_rails(PackedVector2Array())


func spawn_ring(pos: Vector2, color: Color) -> void:
	var node := Node3D.new()
	node.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 0.12, pos.y)
	add_child(node)
	_flat_ring(node, 0.8, color)
	_effects.append({"node": node, "t": 0.0, "life": 1.1, "kind": "ring"})


## Serpih yang terpental dari titik hantam, satu draw call per ayunan.
func impact(pos: Vector2, chopping: bool) -> void:
	var chips := MultiMesh.new()
	chips.transform_format = MultiMesh.TRANSFORM_3D
	chips.instance_count = 8
	var shard := Timber.new()
	shard.cut([Vector3(-0.032,-0.073,0),Vector3(0.042,-0.062,0),
		Vector3(0.032,0.058,0),Vector3(-0.027,0.094,0)],Vector3.BACK*0.048,
		Color("e6a35c") if chopping else Color("ffce62"))
	chips.mesh = shard.mesh()
	var burst := MultiMeshInstance3D.new()
	burst.multimesh = chips
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.position = Vector3(pos.x, _ground_y(pos.x,pos.y)+0.53, pos.y)
	add_child(burst)
	_effects.append({"node": burst, "t": 0.0, "life": 0.56, "kind": "chips"})


func _scatter(chips: MultiMesh, t: float) -> void:
	for i in chips.instance_count:
		chips.set_instance_transform(i, shard_transform(i,t))


static func shard_transform(i: int, t: float) -> Transform3D:
	var a := float(i)*2.39996
	var radius := 0.17 + t*(0.84 + 0.28*(i%3))
	var h := t*(1.98 + 0.31*(i%4)) - 3.42*t*t
	var p := Vector3(radius*cos(a), maxf(h, -0.392), radius*sin(a))
	var spin := Basis.from_euler(Vector3(a+t*6.0, a, t*8.0))
	return Transform3D(spin.scaled(Vector3.ONE*(1.0-t*t)),p)


## Label melayang. Bila follow diisi, label mengikuti posisi
## node itu selama masih valid, misalnya di atas warga yang
## bergerak; node hilang mengakhiri labelnya.
func hide_floats() -> void:
	for effect in _effects:
		if effect.kind == "float":
			effect.node.hide()


func spawn_float(pos: Vector2, text: String, color: Color,
		follow: Node3D = null) -> void:
	if text == "":
		return
	var label := Label3D.new()
	label.text = text
	label.no_depth_test = true
	label.font_size = 64
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_size = 10
	label.outline_modulate = Color(0.10, 0.08, 0.05, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 2.3, pos.y)
	add_child(label)
	_effects.append({"node": label, "t": 0.0, "life": 2.2,
		"kind": "float", "follow": follow,
		"follow_id": follow.get_instance_id() if follow != null else 0})


## Hujan singkat: garis air miring dan cincin genangan,
## tanpa batang petir dan tanpa bekas hangus.
func spawn_rain(pos: Vector2) -> void:
	var node := Node3D.new()
	var gy = _ground_y(pos.x, pos.y)
	node.position = Vector3(pos.x, gy, pos.y)
	add_child(node)
	var drops := Timber.new()
	for i in 34:
		var a := float(i)*2.39996
		var r := 0.66 + float(i%7)*0.40
		var p := Vector3(cos(a)*r, 0.84 + float(i%9)*0.64, sin(a)*r)
		drops.beam(p,p+Vector3(-0.065,0.552,0.065),0.032,0.028,Color.WHITE)
	var shower := drops.mount(node,Geo.emissive_mat(Color("7dcaff"),1.04))
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := _flat_ring(node, 1.7, Color(0.45, 0.78, 0.98))
	_effects.append({"node": node, "t": 0.0, "life": 2.4, "kind": "rain",
		"shower": shower, "ring": ring})


## Titik sambaran petir diperlihatkan: batang cahaya, cincin,
## dan bekas hangus singkat di koordinat nyata sim.
func spawn_lightning(pos: Vector2) -> void:
	var node := Node3D.new()
	var gy = _ground_y(pos.x, pos.y)
	node.position = Vector3(pos.x, gy, pos.y)
	add_child(node)
	var bolt_mat := Geo.emissive_mat(Color(0.75, 0.92, 1.0), 4.0)
	var fork := Timber.new()
	var prev := Vector3.ZERO
	for i in 10:
		var end := Vector3(0.62*sin(i*2.154), i+1, 0.274*cos(i*2.173))
		fork.beam(prev,end,0.112,0.079,Color.WHITE)
		if i == 3 or i == 6:
			var elbow := end + Vector3(0.83,-0.63,-0.17)
			fork.beam(end,elbow,0.066,0.042,Color.WHITE)
			fork.beam(elbow,elbow+Vector3(0.275,-0.799,0.196),0.039,0.041,Color.WHITE)
		prev = end
	fork.mount(node,bolt_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flat_ring(node, 1.5, Color(0.75, 0.92, 1.0))
	Geo.cyl(node, Vector3(0, 0.05, 0), 0.85, 0.08,
		Color(0.16, 0.13, 0.11), Vector3.ZERO, 14)
	_effects.append({"node": node, "t": 0.0, "life": 1.6, "kind": "bolt"})


## Barang berpindah dari pemberi ke penerima dalam 0,9 detik.
## bowl=true mangkuk jatah, warnanya sama dengan mangkuk di
## tangan. kind "pangan" bungkusan segitiga linen berikat,
## kind "kayu" dua bilah berikat, kind kosong bola emas lama.
## to_node dan from_node opsional: ujung lintasan mengikuti
## node itu selama valid, node hilang mengakhiri efeknya.
func spawn_transfer(from_pos: Vector2, to_pos: Vector2,
		bowl: bool = false, kind: String = "",
		to_node: Node3D = null, from_node: Node3D = null) -> void:
	var node := Node3D.new()
	add_child(node)
	if bowl:
		_mount_cached(node, "bowl")
		_mount_cached(node, "meal")
	elif kind in ["pangan", "kayu"]:
		_mount_cached(node, kind)
	else:
		kind = ""
		Geo.sphere(node, Vector3.ZERO, 0.17, Color(0.95, 0.72, 0.32))
	_effects.append({"node": node, "t": 0.0, "life": 0.9,
		"kind": "transfer", "from": from_pos, "to": to_pos,
		"bowl": bowl, "item": kind,
		"to_node": to_node, "from_node": from_node,
		"to_id": to_node.get_instance_id() if to_node != null else 0,
		"from_id": from_node.get_instance_id()
			if from_node != null else 0})


## Dua lintasan melengkung agar bayaran dan barang tidak saling menutup.
func spawn_exchange(player_pos: Vector2, stall_pos: Vector2, buying: bool) -> void:
	spawn_transfer(player_pos, stall_pos, false, "kayu" if buying else "pangan")
	_effects.back()["side"] = (stall_pos - player_pos).normalized().orthogonal() * 0.6
	spawn_transfer(stall_pos, player_pos, false, "pangan" if buying else "kayu")
	_effects.back()["side"] = (player_pos - stall_pos).normalized().orthogonal() * 0.6


static func _mount_cached(parent: Node3D, key: String) -> MeshInstance3D:
	if not _transfer_meshes.has(key):
		_transfer_meshes[key] = _build_transfer_mesh(key)
	var item := MeshInstance3D.new()
	item.mesh = _transfer_meshes[key]
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item


static func _build_transfer_mesh(key: String) -> ArrayMesh:
	var m := Timber.new()
	match key:
		"bowl":
			# Ukuran besar dari mangkuk hand_props, cat yang sama:
			# luar biru kehijauan, bibir krem.
			m.turn(Vector3.ZERO, [Vector2(0.139, -0.131),
				Vector2(0.249, -0.047), Vector2(0.296, 0.067)],
				HandProps.BOWL_OUTER, 12)
			m.post(Vector3.UP * 0.071, 0.302, 0.041,
				HandProps.BOWL_RIM, 12)
		"meal":
			m.turn(Vector3.ZERO, [Vector2(0.259, 0.079),
				Vector2(0.198, 0.162), Vector2(0.084, 0.197)],
				HandProps.BOWL_MEAL, 9)
			for i in 3:
				m.post(Vector3(0.115 * cos(i * 2), 0.175,
					0.115 * sin(i * 2)), 0.055, 0.061,
					Color("ec743b") if i == 0 else Color("769b3f"), 6)
		"pangan":
			# Bungkusan segitiga linen, simpul merah bata di
			# puncak dan cap tiga bulir di muka, seperti karung.
			m.cut([Vector3(-0.27, -0.20, 0), Vector3(0.27, -0.20, 0),
				Vector3(0, 0.30, 0)], Vector3.BACK * 0.24,
				Color("f2d099"))
			m.beam(Vector3(0, 0.28, 0.012), Vector3(0, -0.18, 0.012),
				0.045, 0.03, Color("d9b878"))
			m.post(Vector3(0, 0.31, -0.12), 0.075, 0.11,
				Color("ae5940"), 8)
			for i in range(-1, 2):
				m.board(Vector3(0.075 * i, -0.06 - absf(i) * 0.035, 0.0),
					Vector3(0.05, 0.13, 0.03), Color("ab6036"),
					Basis(Vector3.BACK, -i * 0.46), 0.02)
		"kayu":
			# Dua bilah kayu bertumpuk miring, diikat dua tali
			# gelap. Siluet lebar rendah, beda jelas dari segitiga.
			m.board(Vector3(-0.02, 0.095, -0.045),
				Vector3(0.64, 0.13, 0.075), Color("b66a36"),
				Basis(Vector3.BACK, 0.06), 0.02)
			m.board(Vector3(0.02, -0.095, 0.045),
				Vector3(0.64, 0.13, 0.075), Color("96522c"),
				Basis(Vector3.BACK, -0.05), 0.02)
			for x in [-0.19, 0.19]:
				m.board(Vector3(x, 0, -0.085), Vector3(0.075, 0.36, 0.17),
					Color("58312a"), Basis.IDENTITY, 0.015)
	return m.mesh()


## Tahan transfer di pertengahan lintasan, khusus screenshot
## bukti seperti nebang ditahan di tengah ayunan.
func hold_transfer_mid() -> void:
	_hold_transfer = true
	for fx in _effects:
		if String(fx["kind"]) == "transfer":
			fx["t"] = float(fx["life"]) * 0.5


func _process(delta: float) -> void:
	_elapsed += delta
	if _marker.visible:
		_marker_tip.position.y = _tip_base + sin(_elapsed * 5.0) * 0.12
		_marker_tip.rotation.y += delta * 1.9
	var alive: Array = []
	for fx in _effects:
		if not (_hold_transfer and String(fx["kind"]) == "transfer"):
			fx["t"] = float(fx["t"]) + delta
		var t = float(fx["t"]) / float(fx["life"])
		var node = fx["node"] as Node3D
		if t >= 1.0:
			node.queue_free()
			continue
		# Node yang diikuti hilang di tengah jalan: efek selesai
		# di situ, tidak diganti tetangga dan tidak melompat.
		var follow = fx.get("follow", null)
		var to_node = fx.get("to_node", null)
		var from_node = fx.get("from_node", null)
		# Referensi node yang sudah bebas terbaca null, jadi ID
		# yang membedakan tidak pernah diisi dari sudah hilang.
		if (int(fx.get("follow_id", 0)) != 0
				and not is_instance_valid(follow)) \
				or (int(fx.get("to_id", 0)) != 0
					and not is_instance_valid(to_node)) \
				or (int(fx.get("from_id", 0)) != 0
					and not is_instance_valid(from_node)):
			node.queue_free()
			continue
		match String(fx["kind"]):
			"chips":
				_scatter((node as MultiMeshInstance3D).multimesh, t)
			"ring":
				var s := 0.55 + 1.48*(1.0-pow(1.0-t,3))
				node.scale = Vector3(s, 1.0, s)
				(node.get_child(0) as MeshInstance3D).transparency = t*t
			"float":
				if follow != null:
					var gp = (follow as Node3D).global_position
					node.position.x = gp.x
					node.position.z = gp.z
				node.position.y += delta * 0.75
				(node as Label3D).modulate.a = 1.0 - t * t
			"bolt":
				node.visible = t < 0.35 or (t > 0.5 and t < 0.7) or t > 0.85
			"rain":
				fx.shower.position.y = -fmod(t*12.0, 4.1)
				var ripple := fmod(t*3.0,1.0)
				fx.ring.scale = Vector3.ONE*(0.5+ripple)
				fx.ring.transparency = ripple*ripple
			"transfer":
				var a: Vector2 = fx["from"]
				var b: Vector2 = fx["to"]
				if from_node != null:
					var gp = (from_node as Node3D).global_position
					a = Vector2(gp.x, gp.z)
				if to_node != null:
					var gp = (to_node as Node3D).global_position
					b = Vector2(gp.x, gp.z)
				var p = a.lerp(b, t)
				if fx.has("side"):
					p += fx.side * sin(t * PI)
				node.position = Vector3(p.x,
					_ground_y(p.x, p.y) + 1.15 + sin(t * PI) * 0.55, p.y)
				if String(fx.get("item", "")) != "":
					node.rotation.y = sin(t * PI) * 0.7
					node.rotation.z = sin(t * PI) * 0.16
		alive.append(fx)
	_effects = alive
	while _effects.size() > 14:
		(_effects.pop_front()["node"] as Node3D).queue_free()
