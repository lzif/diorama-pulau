extends "res://naia/portrait.gd"

var elapsed := 0.0
var running := true


func _ready() -> void:
	super()
	motion.stop()
	animate(0.0)


func shape(part: String, key: String, value: float) -> void:
	var mesh: MeshInstance3D = rig.get_node(part)
	mesh.set_blend_shape_value(mesh.find_blend_shape_by_name(key), value)


func animate(t: float) -> void:
	var breath := sin(t * 1.72)
	var shift := .023+.005*sin(.91*t)
	rig.set_bone_pose_position(rig.find_bone("Hips"),Vector3(shift,.88,0))
	rig.set_bone_pose_rotation(rig.find_bone("Spine"),Quaternion(Vector3.BACK,shift*1.26))
	var turn := sin(t * 1.21) * 0.094 + sin(t * 2.31) * 0.025
	var blink := 1.0 - smoothstep(.012, .105, abs(fposmod(t, 4.15) - 1.85))
	rig.set_bone_pose_position(rig.find_bone("Chest"), Vector3(0, .18 + .004*breath, 0))
	rig.set_bone_pose_rotation(rig.find_bone("Chest"), Quaternion(Vector3.FORWARD, .018*sin(t*1.2)))
	rig.set_bone_pose_rotation(rig.find_bone("Head"), Quaternion.from_euler(Vector3(.024*breath,turn,-.036+.03*sin(t*1.4))))
	for side in ["Left", "Right"]:
		var sign_x := 1.0 if side == "Left" else -1.0
		var arm := rig.find_bone(side+"UpperArm")
		var sway := -.037*sign_x+.018*sin(t*1.23)
		var rotation := Basis.from_euler(Vector3(sway,0, .031*sign_x-.008))
		rig.set_bone_pose_rotation(arm,(rotation*rig.get_bone_rest(arm).basis).get_rotation_quaternion())
		var leg := rig.find_bone(side+"UpperLeg")
		var elbow := rig.find_bone(side+"LowerArm")
		var bend := -.19 if side == "Right" else -.042
		var flex := Basis(Vector3.RIGHT,bend+.023*breath)
		var basis := rig.get_bone_global_rest(arm).basis
		rig.set_bone_pose_rotation(elbow,(basis.inverse()*flex*basis*rig.get_bone_rest(elbow).basis).get_rotation_quaternion())
		var stance := -.073 if side == "Left" else -.018
		var toe := Basis.from_euler(Vector3(stance, .16*sign_x, -shift/.83))
		rig.set_bone_pose_rotation(leg,(toe*rig.get_bone_rest(leg).basis).get_rotation_quaternion())
		var ankle := rig.find_bone(side+"Foot")
		var shin := rig.get_bone_global_rest(rig.find_bone(side+"LowerLeg")).basis
		var flat := toe.inverse()*Basis(Vector3.UP,.16*sign_x)
		rig.set_bone_pose_rotation(ankle,(shin.inverse()*flat*shin*rig.get_bone_rest(ankle).basis).get_rotation_quaternion())
	shape("Eyes", "Blink", blink)
	eyes.set_instance_shader_parameter("blink", blink)
	eyes.set_instance_shader_parameter("gaze", .155*sin(1.21*t+.41))
	for part in ["Face","Features"]:
		shape(part,"Relax",.43+.4*sin(t*1.44))
	rig.get_node("Waves").set_instance_shader_parameter("drift",sin(t*1.21-.82))
	rig.get_node("Ribbon").set_instance_shader_parameter("drift",sin(t*1.72-.58))


func _process(delta: float) -> void:
	if running:
		elapsed += delta
		animate(elapsed)
