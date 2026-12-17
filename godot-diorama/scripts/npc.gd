extends Node3D
## Warga yang berjalan sendiri antar titik desa, berhenti sesekali.

const Geo = preload("res://scripts/geo.gd")
const Factory = preload("res://scripts/character_factory.gd")

var _parts: Dictionary = {}
var _waypoints: Array[Vector3] = []
var _target = Vector3.ZERO
var _speed = 2.2
var _pause = 0.0
var _phase = 0.0
var _rng = RandomNumberGenerator.new()
var _carry: Node3D
var _obstacles: Array = []
var person: RefCounted = null
var _last_pos = Vector3.ZERO
## Interpolasi snapshot antar tick sim 0,5 detik: posisi sim melompat
## tiap tick, view berjalan konstan dari snapshot lama ke baru.
var _snap_from := Vector2.ZERO
var _snap_to := Vector2.ZERO
var _snap_t := 1.0
const SNAP_SECONDS := 0.5
## Heightfield data dunia, sumber tinggi tanah view warga.
var world_data: RefCounted = null


func _ground_y(x: float, z: float) -> float:
	return world_data.height_at(x, z) if world_data != null \
		else Geo.height_at(x, z)


## Laju fase animasi kaki sebanding kecepatan gerak nyata.
static func walk_phase_rate(speed: float) -> float:
	return speed * 4.6


static func walk_amplitude(speed: float) -> float:
	return clampf(speed / 2.4, 0.0, 0.85)


func setup(waypoints: Array, seed_value: int, obstacles: Array = []) -> void:
	_obstacles = obstacles
	_rng.seed = seed_value
	for w in waypoints:
		_waypoints.append(w)
	_parts = Factory.make_chibi(_rng, false)
	add_child(_parts["root"])
	var s = _rng.randf_range(0.88, 1.05)
	scale = Vector3.ONE * s
	_speed = _rng.randf_range(1.8, 2.7)
	if not _waypoints.is_empty():
		global_position = _waypoints[_rng.randi_range(0, _waypoints.size() - 1)]
		_pick_target()
	# Sebagian warga membawa kotak atau keranjang.
	if _rng.randf() < 0.45:
		_carry = Node3D.new()
		_carry.position = Vector3(0, 0.78, 0.42)
		(_parts["body"] as Node3D).add_child(_carry)
		Geo.box(_carry, Vector3.ZERO, Vector3(0.52, 0.4, 0.4), Color(0.66, 0.50, 0.32))
		Geo.sphere(_carry, Vector3(-0.12, 0.27, 0), 0.14, Color(0.94, 0.58, 0.30))
		Geo.sphere(_carry, Vector3(0.13, 0.27, 0.05), 0.14, Color(0.68, 0.84, 0.38))
		Geo.sphere(_carry, Vector3(-0.12, 0.26, 0), 0.14, Color(0.92, 0.50, 0.28))
		Geo.sphere(_carry, Vector3(0.13, 0.26, 0.05), 0.14, Color(0.65, 0.82, 0.35))


func _pick_target() -> void:
	if _waypoints.is_empty():
		return
	_target = _waypoints[_rng.randi_range(0, _waypoints.size() - 1)]
	_target.x += _rng.randf_range(-1.6, 1.6)
	_target.z += _rng.randf_range(-1.6, 1.6)


## View warga terikat person simulasi. Posisi dan aktivitas dari sim,
## node ini hanya menggambar dan menganimasikan.
func bind_person(p: RefCounted, seed_value: int) -> void:
	person = p
	_rng.seed = seed_value
	_parts = Factory.make_chibi(_rng, false, Color(0, 0, 0, 0), p.job)
	add_child(_parts["root"])
	var s = _rng.randf_range(0.88, 1.05)
	scale = Vector3.ONE * s
	global_position = Vector3(p.pos.x, _ground_y(p.pos.x, p.pos.y), p.pos.y)
	_last_pos = global_position
	_snap_from = p.pos
	_snap_to = p.pos
	if _rng.randf() < 0.45 and p.job in ["pedagang", "petani",
			"tukang kayu", "penjaga lumbung"]:
		_carry = Node3D.new()
		_carry.position = Vector3(0, 0.78, 0.42)
		(_parts["body"] as Node3D).add_child(_carry)
		Geo.box(_carry, Vector3.ZERO, Vector3(0.52, 0.4, 0.4), Color(0.66, 0.50, 0.32))
		Geo.sphere(_carry, Vector3(-0.12, 0.27, 0), 0.14, Color(0.94, 0.58, 0.30))
		Geo.sphere(_carry, Vector3(0.13, 0.27, 0.05), 0.14, Color(0.68, 0.84, 0.38))


func _process(delta: float) -> void:
	if person != null:
		if not person.alive:
			# Mayat terbaring, tidak berjalan atau beranimasi.
			global_position = Vector3(person.pos.x,
				_ground_y(person.pos.x, person.pos.y) + 0.25, person.pos.y)
			(_parts["root"] as Node3D).rotation.x = -PI / 2.0
			Factory.animate_walk(_parts, _phase, 0.0)
			return
		if person.pos != _snap_to:
			# Tick sim baru: mulai dari posisi view sekarang, bukan
			# lompat ke snapshot lama, supaya tidak ada hentakan.
			_snap_from = Vector2(global_position.x, global_position.z)
			_snap_to = person.pos
			_snap_t = 0.0
			if _snap_from.distance_to(_snap_to) > 3.5:
				_snap_from = _snap_to
				_snap_t = 1.0
		_snap_t = minf(_snap_t + delta / SNAP_SECONDS, 1.0)
		var interp := _snap_from.lerp(_snap_to, _snap_t)
		var target = Vector3(interp.x,
			_ground_y(interp.x, interp.y), interp.y)
		var before = global_position
		global_position = target
		var step = global_position - before
		step.y = 0.0
		var speed = step.length() / maxf(delta, 0.001)
		var moving = speed > 0.15
		if moving:
			_phase += delta * walk_phase_rate(speed)
			var root = _parts["root"] as Node3D
			root.rotation.y = lerp_angle(root.rotation.y,
				atan2(step.x, step.z), clampf(delta * 8.0, 0, 1))
		Factory.animate_walk(_parts, _phase,
			walk_amplitude(speed) if moving else 0.0)
		return
	if _pause > 0.0:
		_pause -= delta
		Factory.animate_walk(_parts, _phase, 0.0)
		# Ngobrol: kepala menoleh pelan.
		(_parts["head"] as Node3D).rotation.y = sin(Time.get_ticks_msec() * 0.0016 + _phase) * 0.45
		return
	var to = _target - global_position
	to.y = 0.0
	if to.length() < 0.7:
		_pause = _rng.randf_range(1.2, 4.5)
		_pick_target()
		return
	var dir = to.normalized()
	# Hindari footprint bangunan supaya warga tidak jalan menembus rumah,
	# pasar, kuil, atau bengkel saat menuju waypoint seberang desa.
	var pos2 = Vector2(global_position.x, global_position.z)
	for entry in _obstacles:
		var center: Vector2 = entry["pos"]
		var radius: float = float(entry["radius"]) + 0.55
		var away = pos2 - center
		var dist = away.length()
		if dist > 0.01 and dist < radius + 1.1:
			var push = away.normalized() * (1.0 - (dist - radius) / 1.1)
			dir = (dir + Vector3(push.x, 0, push.y) * 1.6).normalized()
	global_position += dir * _speed * delta
	global_position.y = _ground_y(global_position.x, global_position.z)
	_phase += delta * 9.0
	Factory.animate_walk(_parts, _phase, 0.75)
	var target_facing = atan2(dir.x, dir.z)
	var root = _parts["root"] as Node3D
	root.rotation.y = lerp_angle(root.rotation.y, target_facing, clampf(delta * 8.0, 0, 1))
	(_parts["head"] as Node3D).rotation.y = lerpf(
		(_parts["head"] as Node3D).rotation.y, 0.0, clampf(delta * 6.0, 0, 1))
