extends Node3D
## Makhluk kuno raksasa berlumut, berjalan pelan mengelilingi pulau.
## Acuh, bukan monster jahat.

const Geo = preload("res://scripts/geo.gd")

const Carving = preload("res://scripts/carved_mesh.gd")
const HIDE := Color("548e80")
const SHELL := Color("32545b")
const BONE := Color("f6dca2")
const MOSS := Color("7eab41")
const OCHRE := Color("e69d43")
const BARK := Color("76503a")

var _tail: Node3D
var _angle := 2.4
var _legs: Array[Node3D] = []
## Heightfield data dunia dan menit sim, jadwal visual disamakan
## dengan dampak sim: makhluk melewati arah ladang desa A jam 09.00.
var world_data: RefCounted = null
var sim_minute := 420.0
var sim_radius := 46.0
const FIELD_ANGLE := 2.793  # arah ladang A (-33, 12) dari pusat
var _head: Node3D
var _body: Node3D
var _phase := 0.0

const RADIUS := 47.0


## Sudut makhluk pada menit sim tertentu. Satu putaran per hari
## game, jam 09.00 tepat di arah ladang saat sim menginjak ladang.
static func angle_at_minute(minute: float) -> float:
	return FIELD_ANGLE + (minute - 540.0) / 1440.0 * TAU


func _ready() -> void:
	_angle = angle_at_minute(sim_minute)
	_body = Node3D.new()
	add_child(_body)
	_shell()
	_head = Node3D.new()
	_head.position = Vector3(0, 5.4, 3.7)
	_body.add_child(_head)
	_antlered_head()
	_tail = Node3D.new()
	_tail.position = Vector3(0, 4.36, -3.49)
	_body.add_child(_tail)
	_tail_plume()
	var foot := _foot()
	for p in [Vector3(-1.75, 3.6, 2.15), Vector3(1.75, 3.6, 2.15),
			Vector3(-1.75, 3.6, -2.3), Vector3(1.75, 3.6, -2.3)]:
		var leg := MeshInstance3D.new()
		leg.position = p
		leg.mesh = foot
		_body.add_child(leg)
		_legs.append(leg)
	_update_transform(0.0)


func _shell() -> void:
	var m := Carving.new()
	m.profile(Vector3.ZERO, [[1.92, 0.71, 1.42], [2.57, 2.45, 3.45],
		[3.91, 2.94, 3.95], [5.07, 2.36, 3.19]], HIDE, 16)
	m.profile(Vector3.ZERO, [[3.54, 2.78, 3.82], [3.84, 3.28, 4.36],
		[4.32, 3.41, 4.53], [4.78, 3.24, 4.45]], BONE, 16)
	m.profile(Vector3.ZERO, [[4.24, 3.442, 4.532], [4.79, 3.37, 4.48],
		[5.12, 3.28, 4.32], [6.58, 2.6, 3.51], [7.14, 1.51, 2.44],
		[7.32, 0.45, 0.75]], SHELL, 16)
	# Lapisan sisik dan potongan lumut mengelilingi tempurung.
	for i in 16:
		var a := TAU * i / 16.0
		var d := Vector3(sin(a), 0, cos(a))
		var pos := d * Vector3(3.1, 0, 4.16) + Vector3.UP * (5.094 + 0.09 * sin(5.0 * a))
		var rot := Vector3(-0.41, a, 0.067 * sin(a * 3.0))
		m.bead(pos, Vector3(0.71, 0.89, 0.346), HIDE, rot)
		m.bead(pos + d * 0.32, Vector3(0.139, 0.212, 0.083), BONE, rot, 6)
		var clump := pos - d * 0.45 + Vector3.UP * (1.19 + 0.23 * sin(i * 4.0))
		m.bead(clump, Vector3(0.914, 0.658, 0.588), MOSS.darkened(0.12 * (i % 3)), rot)
	m.bead(Vector3(0, 6.75, 0), Vector3(2.61, 0.941, 3.32), Color("91ae55"), Vector3.ZERO, 12)
	for i in 9:
		var pos := Vector3(sin(i * 2.4) * 1.96, 7.01, cos(i * 2.4) * 2.63)
		m.bead(pos, Vector3(0.54, 0.41, 0.7), Color("b6c954") if i % 3 else MOSS)
		m.bead(pos + Vector3(0.29, 0.393, 0), Vector3(0.178, 0.123, 0.18), OCHRE)
	# Satu pohon tua dengan tajuk melebar, berakar pada tempurung.
	var fork := Vector3(-0.483, 8.87, -0.86)
	m.rod(Vector3(0.293, 7.14, -0.481), fork, 0.452, BARK, 0.329, 8)
	for i in 5:
		var d := Vector3(cos(i * 2.5), 0, sin(i * 2.5))
		m.rod(Vector3(0.196, 7.761, -0.51), d * 1.56 + Vector3(0, 7.29, -0.46), 0.23, BARK, 0.056)
		var p := fork + d * (1.48 - i * 0.149) + Vector3.UP * (0.623 + 0.371 * i)
		m.rod(fork, p, 0.267, BARK, 0.114)
		m.bead(p, Vector3(1.341, 0.752, 1.257), Color("348066").lightened(0.084 * i), Vector3.ZERO, 9)
		m.bead(p + d * 1.126, Vector3.ONE * 0.192, OCHRE)
	m.mount(_body)


func _antlered_head() -> void:
	var m := Carving.new()
	m.profile(Vector3.ZERO, [[-2.39, 0.84, 0.74, -1.43], [-1.182, 1.151, 1.212, -0.65],
		[0.23, 1.005, 1.02, 0.343], [0.889, 0.799, 0.841, 0.64]], SHELL, 12)
	m.bead(Vector3(0, -0.246, 0.569), Vector3(0.815, 1.664, 0.783), HIDE,
		Vector3(0.612, 0, 0), 10)
	m.profile(Vector3.ZERO, [[-0.398, 0.579, 0.761, 1.16], [-0.195, 1.11, 1.31, 1.037],
		[0.559, 1.449, 1.524, 0.884], [1.197, 1.382, 1.356, 0.818],
		[1.715, 1.014, 1.109, 0.703], [1.931, 0.425, 0.437, 0.509]], HIDE, 14)
	m.bead(Vector3(0, 0.057, 2.146), Vector3(1.167, 0.589, 0.929), BONE, Vector3.ZERO, 12)
	m.bead(Vector3(0, 0.344, 2.243), Vector3(1.09, 0.51, 0.854), Color("87a586"), Vector3.ZERO, 12)
	m.bead(Vector3(0, 1.757, 0.617), Vector3(1.02, 0.422, 1.109), MOSS)
	for s in [-1.0, 1.0]:
		m.bead(Vector3(0.458 * s, 0.474, 2.963), Vector3(0.129, 0.087, 0.049), SHELL,
			Vector3(0, s * 0.421, -s * 0.25))
		var rot := Vector3(0, s * 0.753, 0)
		m.bead(Vector3(s * 0.991, 0.84, 1.947), Vector3(0.233, 0.216, 0.101), Color("322829"), rot)
		m.bead(Vector3(s * 1.056, 0.883, 2.011), Vector3.ONE * 0.061, BONE)
		m.bead(Vector3(s * 0.979, 1.015, 1.978), Vector3(0.356, 0.142, 0.166), HIDE, rot)
		m.bead(Vector3(s * 1.011, 1.213, 1.831), Vector3(0.388, 0.095, 0.143), BONE,
			Vector3(0, s * 0.686, -s * 0.24))
		m.bead(Vector3(s * 1.571, 1.11, 0.629), Vector3(0.757, 0.307, 0.274), SHELL,
			Vector3(0, s * 0.526, s * 0.372))
		m.bead(Vector3(s * 1.759, 1.177, 0.679), Vector3(0.46, 0.159, 0.154), OCHRE,
			Vector3(0, s * 0.526, s * 0.372))
		# Tanduk layaknya ranting kering, ujung gading bertunas lagi.
		var a := Vector3(s * 0.857, 1.561, 0.724)
		var b := Vector3(s * 1.492, 2.279, 0.328)
		var c := Vector3(s * 1.847, 2.981, -0.561)
		m.rod(a, b, 0.247, OCHRE, 0.183, 8)
		m.rod(b, c, 0.196, BONE, 0.109, 8)
		m.rod(c, Vector3(s * 1.619, 3.621, -0.688), 0.114, BONE, 0.024)
		m.rod(b, Vector3(s * 1.202, 3.095, 0.876), 0.146, BONE, 0.038)
		m.rod(b.lerp(c, 0.45), Vector3(s * 2.216, 3.103, 0.176), 0.13, BONE, 0.025)
		m.bead(c + Vector3(s * 0.168, 0.09, 0), Vector3(0.268, 0.118, 0.153),
			MOSS, Vector3(0, 0, s * 0.436))
		for j in 3:
			m.bead(Vector3(s * (1.164 + 0.077 * j), 0.517, 1.789 - j * 0.176),
				Vector3.ONE * (0.097 - j * 0.013), OCHRE)
	m.mount(_head)


func _tail_plume() -> void:
	var m := Carving.new()
	m.profile(Vector3.ZERO, [[-0.25, 0.856, 0.797], [0.889, 1.054, 0.867],
		[1.971, 0.726, 0.612, -0.095], [3.234, 0.406, 0.379, -0.186, 0.341],
		[4.226, 0.131, 0.176, -0.507, 0.52]], HIDE, 10, Vector3(-1.984, 0, 0))
	for i in 4:
		m.bead(Vector3(i * 0.131, 0.322 - i * 0.517, -i * 0.861 - 0.976),
			Vector3(0.464, 0.461, 0.686) * (1.0 - i * 0.129), MOSS)
	m.mount(_tail)


func _foot() -> Mesh:
	var m := Carving.new()
	m.profile(Vector3.ZERO, [[-3.623, 0.794, 0.905, 0.171],
		[-3.406, 0.984, 1.135, 0.196], [-2.952, 0.889, 1.029, 0.131],
		[-2.259, 0.702, 0.832], [-1.017, 0.866, 0.936], [0.1, 1.061, 1.147]], SHELL, 12)
	m.band(Vector3(0, -2.635, 0.103), Vector3(0.853, 0.111, 0.963), HIDE)
	for i in [-1, 0, 1]:
		m.bead(Vector3(i * 0.554, -3.391, 1.196 - absf(i) * 0.169),
			Vector3(0.258, 0.217, 0.233), BONE)
	var instance := m.mount(_body)
	var mesh := instance.mesh
	instance.free()
	return mesh


func _process(delta: float) -> void:
	# Menit sim melompat tiap tick 0,5 detik, sudut view mengejar
	# dengan laju konstan supaya langkah tidak putus-putus.
	var target_angle := angle_at_minute(sim_minute)
	var diff := wrapf(target_angle - _angle, -PI, PI)
	# Lompatan waktu besar langsung snap, smoothing hanya tick normal.
	if absf(diff) > TAU / 1440.0 * 3.0:
		_angle = target_angle
	else:
		var max_step := TAU / 1440.0 / 0.5 * delta
		_angle += clampf(diff, -max_step, max_step)
	_phase += delta * 1.55
	_update_transform(delta)
	_body.position.y = absf(sin(_phase)) * 0.11
	_body.rotation.z = sin(_phase) * 0.024
	_head.rotation.x = sin(_phase * 0.5) * 0.077
	_head.rotation.y = sin(_phase * 0.23) * 0.16
	_tail.rotation.y = sin(_phase * 0.61) * 0.293
	_tail.rotation.x = sin(_phase * 0.82) * 0.086
	# Empat kaki mengikuti permukaan pantai. Langkah pendek dan
	# bergantian, dua kaki diagonal menahan beban di puncak ayunan.
	for i in _legs.size():
		var leg := _legs[i]
		var t := _phase + (PI if i == 1 or i == 2 else 0.0)
		leg.rotation.x = sin(t) * 0.108
		var foot := leg.to_global(Vector3(0, -3.6, 0))
		var ground: float = world_data.height_at(foot.x, foot.z) if world_data != null 			else Geo.height_at(foot.x, foot.z)
		var lift := maxf(0, -cos(t)) * 0.26
		leg.position.y += clampf(maxf(-0.43, ground) + lift - foot.y, -0.29, 0.29)


func _radius_at(angle: float) -> float:
	# Jalur di luar desa dan ladang, menyempit ke darat saat melewati
	# dermaga di selatan supaya tidak menembus papan dan perahu.
	var dock_diff := absf(wrapf(angle - 1.48, -PI, PI))
	return sim_radius - 7.5 * exp(-(dock_diff * dock_diff) / 0.045)


func _update_transform(_delta: float) -> void:
	var radius := _radius_at(_angle)
	var x := cos(_angle) * radius
	var z := sin(_angle) * radius
	var ground: float = world_data.height_at(x, z) if world_data != null else Geo.height_at(x, z)
	global_position = Vector3(x, maxf(ground, -0.4), z)
	# Menghadap arah jalan mengelilingi pulau.
	var dir := Vector3(-sin(_angle), 0, cos(_angle))
	rotation.y = atan2(dir.x, dir.z)
