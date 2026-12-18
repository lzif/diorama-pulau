extends Node3D
## Warga yang berjalan sendiri antar titik desa, berhenti sesekali.

const Geo = preload("res://scripts/geo.gd")
const Factory = preload("res://scripts/character_factory.gd")
const Props = preload("res://scripts/hand_props.gd")

var _parts: Dictionary = {}
var _waypoints: Array[Vector3] = []
var _target = Vector3.ZERO
var _speed = 2.2
var _pause = 0.0
var _phase = 0.0
var _rng = RandomNumberGenerator.new()
var _carry: Node3D
var _bowl: Node3D
var _job := ""
var _look_seed := 0
var _obstacles: Array = []
var person: RefCounted = null
## Interpolasi snapshot antar tick sim 0,5 detik: posisi sim melompat
## tiap tick, view berjalan konstan dari snapshot lama ke baru.
var _snap_from := Vector2.ZERO
var _snap_to := Vector2.ZERO
var _snap_t := 1.0
const SNAP_SECONDS := 0.5
## Heightfield data dunia, sumber tinggi tanah view warga.
var world_data: RefCounted = null
var _gesture_kind := ""
var _gesture_until := 0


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
	if _rng.randf() < 0.45:
		_carry = Props.basket(_parts.body)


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
	_look_seed = seed_value
	_dress()
	global_position = Vector3(p.pos.x, _ground_y(p.pos.x, p.pos.y), p.pos.y)
	_snap_from = p.pos
	_snap_to = p.pos


## Penunjukan jabatan mengganti busana saja, bukan posisi atau jadwal.
func _dress() -> void:
	var facing := 0.0
	if not _parts.is_empty():
		facing = _parts.root.rotation.y
		_parts.root.hide()
		_parts.root.queue_free()
	_job = person.job
	_rng.seed = _look_seed
	_parts = Factory.make_chibi(_rng, false, Color.TRANSPARENT, _job, person.person_id)
	add_child(_parts.root)
	_parts.root.rotation.y = facing
	scale = Vector3.ONE * _rng.randf_range(0.88, 1.05)
	_carry = null
	_bowl = null
	if _rng.randf() < 0.45 and _job in ["pedagang", "petani", "penjaga lumbung"]:
		_carry = Props.basket(_parts.body)


## Gestur sesaat jatah: penjaga mengulurkan lengan, penerima
## menahan pose suap sampai mangkuk tiba. Jalan tetap jalan,
## gestur hanya menimpa lengan selama durasinya.
func play_gesture(kind: String, seconds: float = 1.2) -> void:
	_gesture_kind = kind
	_gesture_until = Time.get_ticks_msec() + int(seconds * 1000.0)


func _apply_gesture() -> void:
	if _gesture_kind == "":
		return
	if Time.get_ticks_msec() > _gesture_until:
		_gesture_kind = ""
		return
	var arm_l := _parts["arm_l"] as Node3D
	var arm_r := _parts["arm_r"] as Node3D
	var body := _parts["body"] as Node3D
	var head := _parts["head"] as Node3D
	if _gesture_kind == "ulur":
		body.rotation.x = 0.10
		arm_r.rotation.x = -1.30
		arm_l.rotation.x = -0.40
		head.rotation.x = 0.08
	elif _gesture_kind == "terima":
		arm_r.rotation.x = -1.85
		arm_l.rotation.x = -0.55
		head.rotation.x = 0.16


func _process(delta: float) -> void:
	if person != null and person.job != _job:
		_dress()
	if _bowl != null:
		_bowl.visible = false
	if _carry != null:
		_carry.visible = false
	_animate(delta)
	Factory.update_skin(_parts)


func _hold_basket() -> void:
	if _carry == null or _gesture_kind != "":
		return
	_carry.visible = true
	_parts.arm_r.rotation = Vector3(-0.984, -0.217, 0)
	_parts.arm_l.rotation = Vector3(-0.984, 0.217, 0)


func _animate(delta: float) -> void:
	if person != null:
		if not person.alive:
			# Mayat terbaring, tidak berjalan atau beranimasi.
			global_position = Vector3(person.pos.x,
				_ground_y(person.pos.x, person.pos.y) + 0.25, person.pos.y)
			(_parts["root"] as Node3D).rotation.x = -PI / 2.0
			_parts.body.rotation = Vector3.ZERO
			_parts.head.rotation = Vector3.ZERO
			_parts.eyes.scale.y = 0.09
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
		if moving:
			_hold_basket()
		else:
			_activity_pose()
		_apply_gesture()
		return
	if _pause > 0.0:
		_pause -= delta
		Factory.animate_walk(_parts, _phase, 0.0)
		_hold_basket()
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
	_hold_basket()
	var target_facing = atan2(dir.x, dir.z)
	var root = _parts["root"] as Node3D
	root.rotation.y = lerp_angle(root.rotation.y, target_facing, clampf(delta * 8.0, 0, 1))
	(_parts["head"] as Node3D).rotation.y = lerpf(
		(_parts["head"] as Node3D).rotation.y, 0.0, clampf(delta * 6.0, 0, 1))


## Pose aktivitas terbaca tanpa HUD: kerja mengayun, makan tangan
## ke mulut, pesta tangan ke atas sambil melompat kecil, kumpul
## gestur ngobrol, tidur kepala tertunduk, menghindar condong
## menjauh. Hanya saat berhenti, jalan tetap animasi langkah.
func _reset_pose() -> void:
	(_parts["body"] as Node3D).rotation = Vector3.ZERO
	(_parts["arm_l"] as Node3D).rotation.z = 0.0
	(_parts["arm_r"] as Node3D).rotation.z = 0.0
	(_parts["head"] as Node3D).rotation.y = 0.0


func _activity_pose() -> void:
	var t := Time.get_ticks_msec() * 0.001 \
		+ float(person.person_id) * 0.7
	var body := _parts["body"] as Node3D
	var arm_l := _parts["arm_l"] as Node3D
	var arm_r := _parts["arm_r"] as Node3D
	var head := _parts["head"] as Node3D
	_reset_pose()
	match String(person.activity):
		"kerja":
			var effort := pow(0.5 + 0.5 * sin(t * 4.91), 2.4)
			body.rotation = Vector3(0.088 + effort * 0.226, -0.094 + 0.14 * effort, 0)
			body.position.y = -0.039 * effort
			head.rotation.x = 0.154 - effort * 0.08
			arm_r.rotation.x = -1.59 + effort * 0.97
			arm_l.rotation.x = -0.61 + cos(t * 4.91) * 0.3
		"makan", "sarapan", "makan siang", "makan di kuil":
			var sip := smoothstep(-0.45, 0.8, sin(t * 2.63))
			if _bowl == null:
				_bowl = Props.bowl(body)
			if _gesture_kind == "":
				Props.sip(_parts, _bowl, sip)
		"pesta panen":
			body.position.y = absf(sin(t * 6.0)) * 0.16
			arm_l.rotation.z = -2.35 + sin(t * 6.0) * 0.25
			arm_r.rotation.z = 2.35 - cos(t * 6.0) * 0.25
			head.rotation.z = sin(t * 3.0) * 0.10
		"kumpul", "kumpul di kuil":
			head.rotation.y = sin(t * 0.9) * 0.50
			arm_r.rotation.x = -0.70 + sin(t * 2.2) * 0.35
			arm_l.rotation.x = -0.25 + cos(t * 1.7) * 0.20
		"tidur":
			_parts.eyes.scale.y = 0.09
			head.rotation.x = 0.42
			body.rotation.x = 0.10
		"menghindar":
			body.rotation.x = -0.16
			arm_l.rotation.z = 0.85
			arm_r.rotation.z = -0.85
		"belajar sembuh", "merawat warga", "disembuhkan pendeta":
			body.rotation.x = 0.14
			arm_r.rotation.x = -0.85 + sin(t * 1.8) * 0.12
			head.rotation.x = 0.22
		"istirahat":
			body.rotation.z = sin(t * 0.8) * 0.04
			head.rotation.y = sin(t * 0.5) * 0.30
