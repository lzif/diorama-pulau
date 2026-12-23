extends "res://naia/portrait.gd"

const Design = preload("res://naia/design.gd")
const MORPHS := {"JawWidth":"jaw","Chin":"chin","Cheeks":"cheek","EyeSize":"eyes",
	"EyeGap":"gap","EyeTilt":"tilt","Brow":"brow","Nose":"nose","Mouth":"mouth",
	"ShoulderWidth":"shoulders","Waist":"waist","HipWidth":"hips"}
var data: Dictionary
var leg_delta: float
var torso_delta: float
var elapsed := 0.0
var running := true


func _ready() -> void:
	super()
	motion.stop()
	apply_design({})


func apply_design(input: Dictionary) -> void:
	data = Design.clean(input)
	for part in rig.get_children():
		if part is MeshInstance3D:
			for i in part.get_blend_shape_count():
				var key := String(part.mesh.get_blend_shape_name(i))
				if MORPHS.has(key):
					part.set_blend_shape_value(i,data[MORPHS[key]])
	for id in Design.CHOICES:
		for name_id in Design.CHOICES[id]:
			rig.get_node(name_id).visible = name_id == data[id]
	rig.get_node("Bob").visible = data.back in ["Bob","Knot"]
	rig.get_node("Ribbon").visible = data.top == "Blouse"
	dye_clothes()
	var tint := Color(data.iris)
	for i in eyes.mesh.get_surface_count():
		eyes.get_active_material(i).set_shader_parameter("iris_color",Vector3(tint.r*.79,tint.g*.974,tint.b))
	leg_delta = data.legs*.036
	torso_delta = data.torso*.025
	$Avatar.scale = Vector3.ONE * (1.0+.047*data.height)
	for side in ["Left","Right"]:
		var shoulder := rig.find_bone(side+"UpperArm")
		var offset := rig.get_bone_rest(shoulder).origin
		offset.x *= 1.0+.078*data.shoulders
		rig.set_bone_pose_position(shoulder,offset)
		for bone in ["LowerLeg","Foot"]:
			var index := rig.find_bone(side+bone)
			rig.set_bone_pose_position(index,rig.get_bone_rest(index).origin*(1.0+leg_delta/.82))
	animate(elapsed)


func dye_clothes() -> void:
	var zones := {"Silk":"highlight","Honey":"base","Ocean":"fabric","Linen":"fabric",
		"Jersey":"cloth","Leather":"leather","Band":"accent","Lagoon":"accent"}
	for id in [data.back, "Bob", data.bangs, data.bottom, data.top, data.shoes, data.accessory]:
		var mesh: MeshInstance3D = rig.get_node(id)
		if not mesh.visible:
			continue
		for i in mesh.mesh.get_surface_count():
			var mat: ShaderMaterial = mesh.get_active_material(i)
			if id == "Blouse":
				if mesh.mesh.surface_get_material(i).resource_name == "Cotton":
					var tone := Color(data.cloth)
					mat.set_shader_parameter("_Color",tone)
					mat.set_shader_parameter("_ShadeColor",tone.darkened(.17))
			elif zones.has(mat.resource_name):
				var rgb := Color(data[zones[mat.resource_name]]).srgb_to_linear()
				if mat.resource_name == "Silk":
					rgb = rgb.lerp(Color(data.base).srgb_to_linear(),.24)
					mat.set_shader_parameter("lowlight",Color(data.base))
				mat.set_shader_parameter("dye",Vector3(rgb.r,rgb.g,rgb.b))


func eye_height() -> float:
	return (1.56+leg_delta+torso_delta)*$Avatar.scale.y


func shape(part: String, key: String, value: float) -> void:
	var mesh: MeshInstance3D = rig.get_node(part)
	mesh.set_blend_shape_value(mesh.find_blend_shape_by_name(key), value)


func animate(t: float) -> void:
	var breath := sin(t * 1.72)
	var shift := .023+.005*sin(.91*t)
	rig.set_bone_pose_position(rig.find_bone("Hips"),Vector3(shift,.88+leg_delta,0))
	rig.set_bone_pose_rotation(rig.find_bone("Spine"),Quaternion(Vector3.BACK,shift*1.26))
	var turn := sin(t * 1.21) * 0.094 + sin(t * 2.31) * 0.025
	var blink := 1.0 - smoothstep(.012, .105, abs(fposmod(t, 4.15) - 1.85))
	rig.set_bone_pose_position(rig.find_bone("Chest"), Vector3(0, .18 + torso_delta + .004*breath, 0))
	rig.set_bone_pose_rotation(rig.find_bone("Chest"), Quaternion(Vector3.FORWARD, .018*sin(t*1.2)))
	rig.set_bone_pose_rotation(rig.find_bone("Head"), Quaternion.from_euler(Vector3(.024*breath,turn,-.036+.03*sin(t*1.4))))
	for side in ["Left", "Right"]:
		var sign_x := 1.0 if side == "Left" else -1.0
		var arm := rig.find_bone(side+"UpperArm")
		var sway := -.037*sign_x+.018*sin(t*1.23)
		var clearance := .034 + maxf(0,data.hips*.023-data.shoulders*.022)
		if data.bottom == "Flare":
			clearance += .054
		var rotation := Basis.from_euler(Vector3(sway,0,clearance*sign_x-.008))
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
	for hair in [data.back,data.bangs]:
		rig.get_node(hair).set_instance_shader_parameter("drift",sin(t*1.21-.82))
	rig.get_node("Ribbon").set_instance_shader_parameter("drift",sin(t*1.72-.58))


func _process(delta: float) -> void:
	if running:
		elapsed += delta
		animate(elapsed)
