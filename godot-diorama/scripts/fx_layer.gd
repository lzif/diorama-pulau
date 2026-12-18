extends Node3D
## Efek hasil aksi dan penanda sasaran. Node dipakai ulang,
## jumlah terbatas supaya draw call tidak meledak.

const Timber = preload("res://scripts/timber.gd")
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
		tip_height: float = 2.35) -> void:
	_marker.visible = true
	_marker.position = Vector3(pos.x, _ground_y(pos.x, pos.y) + 0.06, pos.y)
	var s = maxf(radius, 0.55) / 0.62
	_marker_ring.scale = Vector3(s, 1.0, s)
	(_marker_ring.mesh as TorusMesh).material.albedo_color = color
	(_marker_ring.mesh as TorusMesh).material.emission = color
	_tip_base = tip_height
	_marker_tip.position.y = tip_height
	_marker_tip.visible = radius < 2.0 and tip_height > 0.0


func hide_marker() -> void:
	_marker.visible = false


func set_player_pos(pos: Vector3) -> void:
	_player_ring.position = Vector3(pos.x,
		_ground_y(pos.x, pos.z) + 0.109, pos.z)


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


## Satu bekal berpindah dari pemberi ke penerima. Jatah
## memakai mangkuk kayu rendah, transfer biasa bola emas.
func spawn_transfer(from_pos: Vector2, to_pos: Vector2,
		bowl: bool = false) -> void:
	var node := Node3D.new()
	add_child(node)
	if bowl:
		var turned := Timber.new()
		turned.turn(Vector3.ZERO,[Vector2(0.139,-0.131),Vector2(0.249,-0.047),
			Vector2(0.296,0.067)],Color("8f4530"),12)
		turned.post(Vector3.UP*0.071,0.302,0.041,Color("f6b352"),12)
		turned.mount(node)
		var meal := Timber.new()
		meal.turn(Vector3.ZERO,[Vector2(0.259,0.079),Vector2(0.198,0.162),
			Vector2(0.084,0.197)],Color("ffe1a2"),9)
		for i in 3:
			meal.post(Vector3(0.115*cos(i*2),0.175,0.115*sin(i*2)),0.055,
				0.061,Color("ec743b") if i == 0 else Color("769b3f"),6)
		meal.mount(node)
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
		match String(fx["kind"]):
			"chips":
				_scatter((node as MultiMeshInstance3D).multimesh, t)
			"ring":
				var s := 0.55 + 1.48*(1.0-pow(1.0-t,3))
				node.scale = Vector3(s, 1.0, s)
				(node.get_child(0) as MeshInstance3D).transparency = t*t
			"float":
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
				var p = a.lerp(b, t)
				node.position = Vector3(p.x,
					_ground_y(p.x, p.y) + 1.15 + sin(t * PI) * 0.55, p.y)
		alive.append(fx)
	_effects = alive
	while _effects.size() > 14:
		(_effects.pop_front()["node"] as Node3D).queue_free()
