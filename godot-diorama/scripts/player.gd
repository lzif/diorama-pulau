extends CharacterBody3D
## Pemain chibi: joystick sentuh dari HUD atau WASD, relatif arah kamera.

const Factory = preload("res://scripts/character_factory.gd")
const Props = preload("res://scripts/hand_props.gd")

var world_data: RefCounted
var joystick_vector := Vector2.ZERO
var camera_yaw := 0.0
## Kecepatan jatuh terakhir saat mendarat, dibaca main untuk bahaya.
var fall_impact := 0.0
var _was_on_floor := true
var _parts: Dictionary = {}
var _phase := 0.0
var _facing := 0.0
## Animasi kerja fisik: ayunan alat berulang, badan ikut
## condong. Alat hanya terlihat selama aksi berjalan.
var _work_tool := ""
var _work_phase := 0.0
var work_phase_hold := false
var _tools: Dictionary = {}
var _bowl: Node3D
var _meal_left := 0.0

const SPEED := 7.5
const GRAVITY := 22.0


## Input layar ke arah dunia mengikuti yaw kamera.
## Analog ke atas (y negatif) = maju menjauhi kamera, analog ke bawah
## (y positif) = mundur mendekati kamera, x = kanan/kiri layar.
static func input_to_wish(input_v: Vector2, yaw: float) -> Vector3:
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	return right * input_v.x - forward * input_v.y


var _identity_id := -1


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.35
	shape.shape = capsule
	shape.position.y = 0.72
	add_child(shape)
	set_face_identity(1)


## Ciri badan mengikuti ID person: wajah baru sesudah mati
## terlihat beda, ID yang sama sesudah load terlihat sama.
func set_face_identity(person_id: int) -> void:
	if person_id == _identity_id:
		return
	_identity_id = person_id
	_meal_left = 0.0
	_bowl = null
	if _parts.has("root"):
		(_parts["root"] as Node3D).queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + person_id * 7919
	var cloth: Color = Factory.CLOTHES[
		abs(person_id * 5 + 2) % Factory.CLOTHES.size()]
	_parts = Factory.make_chibi(rng, true, cloth, "", person_id)
	add_child(_parts["root"])
	_build_tools()
	for key in _tools:
		(_tools[key] as Node3D).visible = key == _work_tool


func _build_tools() -> void:
	var arm_r := _parts["arm_r"] as Node3D
	for kind in ["kapak", "palu", "sekop"]:
		_tools[kind] = Props.tool(arm_r, kind)


## Hasil makan sudah diputuskan simulasi. Gestur ini tidak
## mengunci input, dan langsung memberi jalan pada aksi fisik.
func play_meal() -> void:
	if _bowl == null:
		_bowl = Props.bowl(_parts.body)
	_meal_left = 1.08


## Mulai ayunan kerja menghadap titik sasaran.
func start_work(tool: String, target: Vector2) -> void:
	_work_tool = tool
	_meal_left = 0.0
	if _bowl != null:
		_bowl.visible = false
	_work_phase = 0.0
	for key in _tools:
		(_tools[key] as Node3D).visible = key == tool
	var flat := Vector2(global_position.x, global_position.z)
	var to := target - flat
	if to.length() > 0.05:
		_facing = atan2(to.x, to.y)
		(_parts["root"] as Node3D).rotation.y = _facing


func stop_work() -> void:
	_work_tool = ""
	for tool in _tools.values():
		(tool as Node3D).visible = false
	if not _parts.is_empty():
		Factory.animate_walk(_parts, 0.0, 0.0)
		Factory.update_skin(_parts)


func is_working() -> bool:
	return _work_tool != ""


## Satu ayunan penuh sekitar 0,65 detik: angkat pelan, hantam
## cepat, tahan sebentar. Badan condong mengikuti hantaman.
func _animate_work(delta: float) -> void:
	if not work_phase_hold:
		_work_phase += delta / 0.65
	var t := fposmod(_work_phase, 1.0)
	Factory.animate_walk(_parts, 0.0, 0.0)
	# Ayun ke +Z, sepanjang arah hadap badan. Saat kontak, mata alat
	# berada di depan pemain. Hantaman serempak dengan WorkAction.hit.
	var lift := smoothstep(0.0, 0.45, t)
	var strike := smoothstep(0.45, 0.62, t)
	var recover := smoothstep(0.64, 1.0, t)
	var pull := lift - strike
	var push := strike - recover
	var low := 0.76 if _work_tool == "sekop" else 1.37
	var kick := sin((t - 0.62) * 37.0) * push * 0.073
	var swing := -1.18 - pull * 1.58 + (1.18 - low) * push - kick
	_parts.arm_r.rotation = Vector3(swing, -0.17, 0.16 + 0.26 * pull)
	_parts.arm_l.rotation = Vector3(-0.75 - pull * 0.25 + push * 0.55, 0, -0.25 - push * 0.23)
	_parts.leg_l.rotation.x = 0.237
	_parts.leg_r.rotation.x = -0.293
	_parts.body.rotation = Vector3(-0.114 * pull + 0.34 * push, 0.22 * pull - 0.18 * push, 0.07 * push)
	_parts.body.position = Vector3(0, -0.026 * push, 0.146 * push)
	_parts.head.rotation = Vector3(0.14 + 0.06 * pull - 0.15 * push, -0.12 * pull, kick)


func _physics_process(delta: float) -> void:
	var input_v := joystick_vector
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_v.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_v.x += 1.0
	if input_v.length() > 1.0:
		input_v = input_v.normalized()
	if _work_tool != "":
		input_v = Vector2.ZERO
	var wish := input_to_wish(input_v, camera_yaw)
	if wish.length() > 0.01:
		wish = wish.normalized()
	var speed := SPEED * minf(input_v.length(), 1.0)
	if world_data != null:
		speed *= world_data.walk_speed(Vector2(global_position.x, global_position.z))
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	var fall_speed = -velocity.y
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if is_on_floor() and not _was_on_floor and fall_speed > 9.0:
		fall_impact = fall_speed
	_was_on_floor = is_on_floor()
	# Jangan keluar pulau terlalu jauh atau jatuh ke laut dalam.
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > 54.0:
		flat = flat.normalized() * 54.0
		global_position.x = flat.x
		global_position.z = flat.y
	if global_position.y < 0.4:
		global_position.y = 0.4
		velocity.y = 0.0

	var speed_amount := clampf(Vector2(velocity.x, velocity.z).length() / SPEED, 0.0, 1.0)
	if speed_amount > 0.05:
		_phase += delta * 11.0 * speed_amount
		var target_facing := atan2(velocity.x, velocity.z)
		_facing = lerp_angle(_facing, target_facing, clampf(delta * 12.0, 0, 1))
		(_parts["root"] as Node3D).rotation.y = _facing
	if _work_tool != "":
		_animate_work(delta)
	else:
		Factory.animate_walk(_parts, _phase, speed_amount)
		if _meal_left > 0.0:
			_meal_left = maxf(_meal_left - delta, 0.0)
			var t := 1.08 - _meal_left
			var amount := smoothstep(0, 0.44, t) - smoothstep(0.75, 1.08, t)
			Props.sip(_parts, _bowl, amount)
			_bowl.visible = _meal_left > 0.0
	Factory.update_skin(_parts)
