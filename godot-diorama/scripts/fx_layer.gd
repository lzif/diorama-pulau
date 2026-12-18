extends Node3D
## Efek hasil aksi dan penanda sasaran. Node dipakai ulang,
## jumlah terbatas supaya draw call tidak meledak.

const Geo = preload("res://scripts/geo.gd")

var world_data: RefCounted = null
var _marker: Node3D
var _marker_ring: MeshInstance3D
var _marker_tip: MeshInstance3D
var _player_ring: MeshInstance3D
var _ghost: Node3D
var _ghost_box: MeshInstance3D
var _ghost_ring: MeshInstance3D
var _effects: Array = []
var _elapsed := 0.0
var ghost_kind := ""
var ghost_radius := 0.0
var _hold_transfer := false
var _tip_base := 2.35


func _ground_y(x: float, z: float) -> float:
	return world_data.height_at(x, z) if world_data != null \
		else Geo.height_at(x, z)


func _ready() -> void:
	_marker = Node3D.new()
	add_child(_marker)
	_marker_ring = _flat_ring(_marker, 0.62, Color(0.35, 0.95, 0.88))
	_marker_tip = Geo.cone(_marker, Vector3(0, 2.28, 0), 0.26, 0.58,
		Color(1.0, 0.78, 0.30), 8)
	_marker_tip.rotation.x = PI
	_marker_tip.material_override = Geo.emissive_mat(
		Color(1.0, 0.78, 0.30), 2.4)
	_marker_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	_player_ring = _flat_ring(self, 0.55, Color(1.0, 0.92, 0.72))
	_ghost = Node3D.new()
	add_child(_ghost)
	_ghost_ring = _flat_ring(_ghost, 0.95, Color(0.55, 0.95, 0.85))
	_ghost_box = Geo.box(_ghost, Vector3(0, 0.45, 0),
		Vector3(0.95, 0.9, 0.8), Color(0.55, 0.95, 0.85))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.95, 0.82, 0.35)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_box.material_override = gm
	_ghost_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false


func _flat_ring(parent: Node3D, radius: float, color: Color) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.09
	torus.outer_radius = radius
	torus.rings = 28
	torus.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.4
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
		tip_height: float = 2.35) -> void:
	_marker.visible = true
	_marker.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 0.06, pos.y)
	var s = maxf(radius, 0.55) / 0.62
	_marker_ring.scale = Vector3(s, 1.0, s)
	(_marker_ring.mesh as TorusMesh).material.albedo_color = color
	(_marker_ring.mesh as TorusMesh).material.emission = color
	_tip_base = tip_height
	_marker_tip.position.y = tip_height
	_marker_tip.visible = radius < 2.0


func hide_marker() -> void:
	_marker.visible = false


func set_player_pos(pos: Vector3) -> void:
	_player_ring.position = Vector3(pos.x,
		_ground_y(pos.x, pos.z) + 0.07, pos.z)


## Bayangan titik bangun, sama persis dengan titik eksekusi.
func set_ghost(pos: Vector2, radius: float, valid: bool,
		kind: String = "") -> void:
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
	_ghost_box.position.y = height * 0.5
	var color = Color(0.45, 0.95, 0.82) if valid else Color(0.98, 0.45, 0.38)
	(_ghost_box.material_override as StandardMaterial3D).albedo_color = \
		Color(color, 0.35)
	(_ghost_ring.mesh as TorusMesh).material.albedo_color = color
	(_ghost_ring.mesh as TorusMesh).material.emission = color


func hide_ghost() -> void:
	_ghost.visible = false


func spawn_ring(pos: Vector2, color: Color) -> void:
	var node := Node3D.new()
	node.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 0.12, pos.y)
	add_child(node)
	_flat_ring(node, 0.8, color)
	_effects.append({"node": node, "t": 0.0, "life": 1.1, "kind": "ring"})


func spawn_float(pos: Vector2, text: String, color: Color) -> void:
	if text == "":
		return
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_size = 10
	label.outline_modulate = Color(0.10, 0.08, 0.05, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 2.3, pos.y)
	add_child(label)
	_effects.append({"node": label, "t": 0.0, "life": 2.2, "kind": "float"})


## Hujan singkat: garis air miring dan cincin genangan,
## tanpa batang petir dan tanpa bekas hangus.
func spawn_rain(pos: Vector2) -> void:
	var node := Node3D.new()
	var gy = _ground_y(pos.x, pos.y)
	node.position = Vector3(pos.x, gy, pos.y)
	add_child(node)
	var rain_mat := Geo.emissive_mat(Color(0.55, 0.82, 1.0), 1.6)
	for i in 14:
		var ang = float(i) * 2.39996
		var rad = 0.5 + float(i % 5) * 0.55
		Geo.box(node, Vector3(cos(ang) * rad, 2.6 + float(i % 3) * 0.8,
			sin(ang) * rad), Vector3(0.045, 1.15, 0.045),
			Color(0.55, 0.82, 1.0), Vector3(0.18, 0, 0.10), rain_mat)
	_flat_ring(node, 1.7, Color(0.45, 0.78, 0.98))
	Geo.cyl(node, Vector3(0, 0.06, 0), 1.15, 0.05,
		Color(0.25, 0.58, 0.78), Vector3.ZERO, 16)
	_effects.append({"node": node, "t": 0.0, "life": 2.4, "kind": "rain"})


## Titik sambaran petir diperlihatkan: batang cahaya, cincin,
## dan bekas hangus singkat di koordinat nyata sim.
func spawn_lightning(pos: Vector2) -> void:
	var node := Node3D.new()
	var gy = _ground_y(pos.x, pos.y)
	node.position = Vector3(pos.x, gy, pos.y)
	add_child(node)
	var bolt_mat := Geo.emissive_mat(Color(0.75, 0.92, 1.0), 4.0)
	Geo.box(node, Vector3(0, 5.0, 0), Vector3(0.16, 10.0, 0.16),
		Color(0.8, 0.95, 1.0), Vector3(0, 0, 0.06), bolt_mat)
	Geo.box(node, Vector3(0.35, 7.2, 0), Vector3(0.10, 3.4, 0.10),
		Color(0.8, 0.95, 1.0), Vector3(0, 0, -0.5), bolt_mat)
	_flat_ring(node, 1.5, Color(0.75, 0.92, 1.0))
	Geo.cyl(node, Vector3(0, 0.05, 0), 0.85, 0.08,
		Color(0.16, 0.13, 0.11), Vector3.ZERO, 14)
	_effects.append({"node": node, "t": 0.0, "life": 1.6, "kind": "bolt"})


## Satu bekal berpindah dari pemberi ke penerima. Jatah
## memakai mangkuk kayu rendah, transfer biasa bola emas.
func spawn_transfer(from_pos: Vector2, to_pos: Vector2,
		bowl: bool = false) -> void:
	var node := Node3D.new()
	add_child(node)
	if bowl:
		Geo.cyl(node, Vector3.ZERO, 0.20, 0.14,
			Color(0.52, 0.36, 0.20), Vector3.ZERO, 12, null, 0.27)
		Geo.sphere(node, Vector3(0, 0.09, 0), 0.16,
			Color(0.94, 0.72, 0.34), Vector3(1, 0.55, 1))
	else:
		Geo.sphere(node, Vector3.ZERO, 0.17, Color(0.95, 0.72, 0.32))
	_effects.append({"node": node, "t": 0.0, "life": 0.9,
		"kind": "transfer", "from": from_pos, "to": to_pos,
		"bowl": bowl})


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
		_marker_ring.rotation.y += delta * 0.8
	var alive: Array = []
	for fx in _effects:
		if not (_hold_transfer and String(fx["kind"]) == "transfer"):
			fx["t"] = float(fx["t"]) + delta
		var t = float(fx["t"]) / float(fx["life"])
		var node = fx["node"] as Node3D
		if t >= 1.0:
			node.queue_free()
			continue
		match String(fx["kind"]):
			"ring":
				var s = 0.6 + t * 2.2
				node.scale = Vector3(s, 1.0, s)
			"float":
				node.position.y += delta * 0.75
				(node as Label3D).modulate.a = 1.0 - t * t
			"bolt":
				node.visible = t < 0.35 or (t > 0.5 and t < 0.7) or t > 0.85
			"rain":
				node.position.y -= delta * 1.4
			"transfer":
				var a: Vector2 = fx["from"]
				var b: Vector2 = fx["to"]
				var p = a.lerp(b, t)
				node.position = Vector3(p.x,
					_ground_y(p.x, p.y) + 1.15 + sin(t * PI) * 0.55, p.y)
		alive.append(fx)
	_effects = alive
	while _effects.size() > 14:
		(_effects.pop_front()["node"] as Node3D).queue_free()
