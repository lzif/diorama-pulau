extends Node3D
## Makhluk kuno raksasa berlumut, berjalan pelan mengelilingi pulau.
## Acuh, bukan monster jahat.

const Geo = preload("res://scripts/geo.gd")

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
	var hide := Color(0.46, 0.58, 0.42)
	var hide_dark := Color(0.36, 0.48, 0.36)
	var moss := Color(0.34, 0.64, 0.32)
	# Badan besar membulat.
	Geo.sphere(_body, Vector3(0, 4.6, 0), 3.1, hide, Vector3(0.95, 0.82, 1.35))
	Geo.sphere(_body, Vector3(0, 5.6, -0.4), 2.5, moss, Vector3(1.0, 0.62, 1.25))
	# Batu dan pohon kecil di punggung.
	Geo.sphere(_body, Vector3(-1.2, 6.9, -1.6), 0.85, Color(0.62, 0.61, 0.59),
		Vector3(1, 0.8, 1))
	Geo.sphere(_body, Vector3(1.3, 6.7, 0.8), 0.65, Color(0.66, 0.65, 0.62),
		Vector3(1, 0.85, 1))
	for p in [Vector3(-0.7, 7.0, 1.4), Vector3(0.9, 7.1, -2.2), Vector3(0.1, 7.3, -0.4)]:
		Geo.cyl(_body, p + Vector3(0, 0.4, 0), 0.13, 0.9, Color(0.40, 0.29, 0.19),
			Vector3.ZERO, 7)
		Geo.cone(_body, p + Vector3(0, 1.55, 0), 0.85, 2.0, Color(0.26, 0.55, 0.30), 9)
	# Ekor panjang.
	for i in 4:
		var t := float(i) / 3.0
		Geo.sphere(_body, Vector3(0, 4.4 - t * 1.7, -3.9 - i * 1.15),
			lerpf(1.05, 0.38, t), hide_dark, Vector3(0.9, 0.85, 1.15))
	# Leher dan kepala tenang, mata setengah tertutup.
	_head = Node3D.new()
	_head.position = Vector3(0, 6.0, 3.9)
	_body.add_child(_head)
	Geo.cyl(_head, Vector3(0, -0.7, -0.8), 0.85, 2.6, hide,
		Vector3(0.85, 0, 0), 12)
	Geo.sphere(_head, Vector3(0, 0.35, 0.75), 1.25, hide, Vector3(0.92, 0.85, 1.12))
	Geo.sphere(_head, Vector3(0, 0.05, 1.85), 0.72, hide_dark, Vector3(0.95, 0.75, 0.95))
	Geo.sphere(_head, Vector3(-0.62, 0.62, 1.55), 0.17, Color(0.20, 0.17, 0.14))
	Geo.sphere(_head, Vector3(0.62, 0.62, 1.55), 0.17, Color(0.20, 0.17, 0.14))
	Geo.sphere(_head, Vector3(-0.62, 0.78, 1.58), 0.20, hide_dark, Vector3(1.15, 0.45, 0.8))
	Geo.sphere(_head, Vector3(0.62, 0.78, 1.58), 0.20, hide_dark, Vector3(1.15, 0.45, 0.8))
	# Tanduk tua melengkung sederhana dan lumut di kepala.
	for sx in [-0.85, 0.85]:
		Geo.cone(_head, Vector3(sx, 1.25, 0.35), 0.24, 1.5, Color(0.88, 0.82, 0.68), 9)
		(_head.get_child(_head.get_child_count() - 1) as Node3D).rotation.z = -sx * 0.55
	Geo.sphere(_head, Vector3(0, 1.28, 0.55), 0.62, moss, Vector3(1.15, 0.5, 1.0))
	# Empat kaki pilar, pivot di pinggul.
	for p in [Vector3(-1.75, 3.6, 2.15), Vector3(1.75, 3.6, 2.15),
			Vector3(-1.75, 3.6, -2.3), Vector3(1.75, 3.6, -2.3)]:
		var leg := Node3D.new()
		leg.position = p
		_body.add_child(leg)
		Geo.cyl(leg, Vector3(0, -1.65, 0), 0.72, 3.4, hide_dark, Vector3.ZERO, 12, null, 0.88)
		Geo.cyl(leg, Vector3(0, -3.35, 0.18), 0.92, 0.5, hide_dark, Vector3.ZERO, 12)
		_legs.append(leg)
	_update_transform(0.0)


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
	var swings := [0.0, PI, PI, 0.0]
	for i in _legs.size():
		_legs[i].rotation.x = sin(_phase + swings[i]) * 0.20
	_body.position.y = absf(sin(_phase)) * 0.16
	_body.rotation.z = sin(_phase) * 0.018
	_head.rotation.x = sin(_phase * 0.5) * 0.06
	_head.rotation.y = sin(_phase * 0.23) * 0.16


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
