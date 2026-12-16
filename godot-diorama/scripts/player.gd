extends CharacterBody3D
## Pemain chibi: joystick sentuh dari HUD atau WASD, relatif arah kamera.

const Factory = preload("res://scripts/character_factory.gd")

var joystick_vector := Vector2.ZERO
var camera_yaw := 0.0
## Kecepatan jatuh terakhir saat mendarat, dibaca main untuk bahaya.
var fall_impact := 0.0
var _was_on_floor := true
var _parts: Dictionary = {}
var _phase := 0.0
var _facing := 0.0

const SPEED := 7.5
const GRAVITY := 22.0


## Input layar ke arah dunia mengikuti yaw kamera.
## Analog ke atas (y negatif) = maju menjauhi kamera, analog ke bawah
## (y positif) = mundur mendekati kamera, x = kanan/kiri layar.
static func input_to_wish(input_v: Vector2, yaw: float) -> Vector3:
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	return right * input_v.x - forward * input_v.y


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
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_parts = Factory.make_chibi(rng, true, Color(0.16, 0.55, 0.50))
	add_child(_parts["root"])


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
	var wish := input_to_wish(input_v, camera_yaw)
	if wish.length() > 0.01:
		wish = wish.normalized()
	velocity.x = wish.x * SPEED * minf(input_v.length(), 1.0)
	velocity.z = wish.z * SPEED * minf(input_v.length(), 1.0)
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
	Factory.animate_walk(_parts, _phase, speed_amount)
