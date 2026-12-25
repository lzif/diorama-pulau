extends "res://naia/portrait.gd"

const Figure = preload("res://naia/figure.gd")
const Design = preload("res://naia/design.gd")
const KiranaMaterials = preload("res://naia/kirana/materials.gd")
const MORPHS := {"JawWidth":"jaw","Chin":"chin","Cheeks":"cheek","EyeSize":"eyes",
	"EyeGap":"gap","EyeTilt":"tilt","Brow":"brow","Nose":"nose","Mouth":"mouth",
	"ShoulderWidth":"shoulders","Waist":"waist","HipWidth":"hips"}
var data: Dictionary
var leg_delta: float
var torso_delta: float
var elapsed := 0.0
var running := true
var studio_pose := false
var pose := "Idle"
var expression := "Auto"
var targets := {}
var parts := {}
var outline_passes := {}
var detail_near := true
var kirana: Node3D
var using_kirana := false
@onready var model: Node3D = $Avatar


func _ready() -> void:
	super()
	motion.stop()
	Figure.attach(rig,false)
	index_rig()
	apply_design({})


func select_model(use_kirana: bool) -> void:
	# Import lazily. Keep the original VRM instance, its own materials and its
	# animation tracks intact when changing rigs in the same preview.
	if use_kirana and not kirana:
		kirana = load("res://naia/kirana/kirana.glb").instantiate()
		add_child(kirana)
		KiranaMaterials.prepare(kirana.get_node("Skeleton3D"))
		Figure.attach(kirana.get_node("Skeleton3D"),true)
	var close := detail_near
	set_closeup(true)
	model.hide()
	using_kirana = use_kirana
	model = kirana if use_kirana else $Avatar
	model.show()
	rig = kirana.get_node("Skeleton3D") if use_kirana else $Avatar/Rig/GeneralSkeleton
	eyes = rig.get_node("Eyes")
	blink_index = eyes.find_blend_shape_by_name("Blink")
	index_rig()
	set_closeup(close)


func index_rig() -> void:
	parts.clear()
	targets.clear()
	outline_passes.clear()
	for part in rig.get_children()+rig.get_node("Figure").get_children():
		if not part is MeshInstance3D:
			continue
		parts[part.name]=part
		# Godot chooses imported index LODs by projected size. Protect facial landmarks.
		part.lod_bias=2.0 if part.name in [&"Face",&"Eyes",&"Features"] else .69
		for i in part.get_blend_shape_count():
			var key := String(part.mesh.get_blend_shape_name(i))
			if MORPHS.has(key):
				targets.get_or_add(MORPHS[key],[]).append([part,i])
		for i in part.mesh.get_surface_count():
			var mat: Material=part.get_active_material(i)
			if mat.next_pass and part.name!=&"Face":
				outline_passes[mat]=mat.next_pass


func set_closeup(active: bool) -> void:
	if detail_near==active:
		return
	detail_near=active
	for mat in outline_passes:
		mat.next_pass=outline_passes[mat] if active else null


func apply_design(input: Dictionary) -> void:
	var previous := data
	data = Design.clean(input)
	if using_kirana != Design.is_kirana(data):
		select_model(Design.is_kirana(data))
		previous = {}
	var palette_changed := previous.is_empty()
	for id in data:
		if data[id]==previous.get(id):
			continue
		if id in Design.CHOICES or id in Design.COLORS or id=="clothing":
			palette_changed=true
		for binding in targets.get(id,[]):
			binding[0].set_blend_shape_value(binding[1],data[id])
	var choices := Design.choices_for(data)
	var full: bool = data.clothing=="full"
	for id in choices:
		for name_id in choices[id]:
			parts[name_id].visible = name_id == data[id] and (full or id in ["bangs","back"] or (using_kirana and id=="accessory"))
	Figure.dress(rig,parts,data)
	if using_kirana:
		if palette_changed:
			KiranaMaterials.dye(rig,data)
	else:
		parts.Bob.visible = data.back in ["Bob","Knot"]
		parts.Ribbon.visible = full and data.top == "Blouse"
		if palette_changed:
			dye_clothes()
		var tint := Color(data.iris)
		for i in eyes.mesh.get_surface_count():
			eyes.get_active_material(i).set_shader_parameter("iris_color",Vector3(tint.r*.79,tint.g*.974,tint.b))
	leg_delta = data.legs*.036
	torso_delta = data.torso*.025
	model.scale = Vector3.ONE * (1.0+.047*data.height)
	for side in ["Left","Right"]:
		var shoulder := rig.find_bone(side+"UpperArm")
		var offset := rig.get_bone_rest(shoulder).origin
		offset.x *= 1.0+.078*data.shoulders
		rig.set_bone_pose_position(shoulder,offset)
		var length := .82
		if using_kirana:
			var thigh := rig.get_bone_global_rest(rig.find_bone(side+"UpperLeg")).origin
			var foot := rig.get_bone_global_rest(rig.find_bone(side+"Foot")).origin
			length = thigh.y-foot.y
		for bone in ["LowerLeg","Foot"]:
			var index := rig.find_bone(side+bone)
			rig.set_bone_pose_position(index,rig.get_bone_rest(index).origin*(1.0+leg_delta/length))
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
	return (1.56+leg_delta+torso_delta)*model.scale.y


func shape(part: String, key: String, value: float) -> void:
	var mesh: MeshInstance3D = parts[part]
	mesh.set_blend_shape_value(mesh.find_blend_shape_by_name(key), value)


func animate(t: float) -> void:
	var breath := sin(t * 1.72)
	var walking := pose=="Jalan"
	var posing := studio_pose and pose=="Idle" and Design.has_body(data)
	var phase := t*5.7
	var step := sin(phase) if walking else 0.
	var shift := .016*cos(phase) if walking else .023+.005*sin(.91*t)
	var bounce := -.025*step*step
	if using_kirana:
		shift *= .48
	if posing:
		shift += .017
	var root_bone := rig.find_bone("Hips")
	var hips := rig.get_bone_rest(root_bone).origin if using_kirana else Vector3(0,.88,0)
	rig.set_bone_pose_position(root_bone,hips+Vector3(shift,leg_delta+bounce,0))
	rig.set_bone_pose_rotation(rig.find_bone("Spine"),Quaternion(Vector3.BACK,shift*1.26))
	var turn := sin(t * 1.21) * 0.094 + sin(t * 2.31) * 0.025
	if posing:
		turn += .24
	var blink := 1.0 - smoothstep(.012, .105, abs(fposmod(t, 4.15) - 1.85))
	if expression!="Auto":
		blink=1.0 if expression=="Kedip" else 0.
	var surprise := 1.0 if expression=="Kaget" else 0.0
	var relax := .43+.4*sin(t*1.44)
	if expression!="Auto":
		relax=0. if expression=="Senyum" else 1.
	var wrap: bool = data.bottom=="Wrap" and data.clothing=="full" and Design.has_body(data)
	shape(data.bottom,"Stride",absf(step)*(1.36 if wrap else 1.))
	if using_kirana:
		shape("Trim","Stride",absf(step))
		parts.Trim.set_instance_shader_parameter("drift",.73*sin(t*1.72-.58)+step*.48)
	eyes.set_instance_shader_parameter("surprise",surprise)
	parts.Features.set_instance_shader_parameter("surprise",surprise)
	shape("Eyes","Surprise",surprise)
	shape("Features","Surprise",surprise)
	# Counter the open-eye size delta as the two lid margins converge.
	shape("Eyes","EyeSize",data.eyes*(1.-blink))
	shape("Features","EyeSize",data.eyes*(1.-blink))
	var chest := rig.find_bone("Chest")
	var rest_height := rig.get_bone_rest(chest).origin.y if using_kirana else .18
	rig.set_bone_pose_position(chest,Vector3.UP*(rest_height + torso_delta + .004*breath))
	rig.set_bone_pose_rotation(rig.find_bone("Chest"), Quaternion(Vector3.FORWARD, .018*sin(t*1.2)+(.065 if posing else 0.)))
	rig.set_bone_pose_rotation(rig.find_bone("Head"), Quaternion.from_euler(Vector3(.024*breath,turn,-.036+.03*sin(t*1.4))))
	for side in ["Left", "Right"]:
		var sign_x := 1.0 if side == "Left" else -1.0
		var arm := rig.find_bone(side+"UpperArm")
		var sway := -.037*sign_x+.018*sin(t*1.23)
		var clearance := .034 + maxf(0,data.hips*.023-data.shoulders*.022)
		if using_kirana:
			clearance *= .25
		if data.bottom == "Flare":
			clearance += .054
		var raised: bool = pose=="Angkat" and side=="Left"
		sway+=step*.21*sign_x
		var lift := .91+.042*breath if raised else clearance*sign_x-.008
		if posing:
			lift += .075 if side=="Left" else .043
			sway += .12*sign_x
		var rotation := Basis.from_euler(Vector3(sway,-.36 if raised else 0.,lift))
		rig.set_bone_pose_rotation(arm,(rotation*rig.get_bone_rest(arm).basis).get_rotation_quaternion())
		var leg := rig.find_bone(side+"UpperLeg")
		var elbow := rig.find_bone(side+"LowerArm")
		var bend := -.19 if side == "Right" else -.042
		if using_kirana:
			bend *= .38
		if posing:
			bend -= .22 if side=="Left" else .08
		var flex := Basis.from_euler(Vector3(bend+.023*breath,0,1.57+.15*sin(t*2.3) if raised else 0.))
		var basis := rig.get_bone_global_rest(arm).basis
		rig.set_bone_pose_rotation(elbow,(basis.inverse()*flex*basis*rig.get_bone_rest(elbow).basis).get_rotation_quaternion())
		var wrist := rig.find_bone(side+"Hand")
		var wrist_axis := rig.get_bone_global_rest(elbow).basis
		var wave := Basis.from_euler(Vector3(.08,-.56,-.31+.17*sin(t*4.6))) if raised else Basis.IDENTITY
		rig.set_bone_pose_rotation(wrist,(wrist_axis.inverse()*wave*wrist_axis*rig.get_bone_rest(wrist).basis).get_rotation_quaternion())
		var stance := -.073 if side == "Left" else -.018
		if using_kirana:
			stance *= .24
		var knee := rig.find_bone(side+"LowerLeg")
		var flexion := 0.
		if posing and side=="Left":
			stance -= .046 if wrap else .14
			flexion = .08 if wrap else .17
		if walking:
			var swing := maxf(0.,sign_x*cos(phase))
			flexion=.41*swing*swing
			stance= -sign_x*step*(.185 if wrap else .237)-flexion*.44
		var thigh := rig.get_bone_global_rest(leg).basis
		var bend_knee := Basis(Vector3.RIGHT,flexion)
		rig.set_bone_pose_rotation(knee,(thigh.inverse()*bend_knee*thigh*rig.get_bone_rest(knee).basis).get_rotation_quaternion())
		var spread := (.035 if using_kirana else .16)*sign_x
		var toe := Basis.from_euler(Vector3(stance, spread, -shift/.83))
		rig.set_bone_pose_rotation(leg,(toe*rig.get_bone_rest(leg).basis).get_rotation_quaternion())
		var ankle := rig.find_bone(side+"Foot")
		var shin := rig.get_bone_global_rest(rig.find_bone(side+"LowerLeg")).basis
		var flat := (toe*bend_knee).inverse()*Basis(Vector3.UP,spread)
		rig.set_bone_pose_rotation(ankle,(shin.inverse()*flat*shin*rig.get_bone_rest(ankle).basis).get_rotation_quaternion())
	shape("Eyes", "Blink", blink)
	eyes.set_instance_shader_parameter("blink", blink)
	eyes.set_instance_shader_parameter("gaze", .155*sin(1.21*t+.41))
	for part in ["Face","Features"]:
		shape(part,"Relax",relax)
	for hair in [("Bob" if data.back=="Knot" else data.back),data.bangs]:
		parts[hair].set_instance_shader_parameter("drift",sin(t*1.21-.82))
	if not using_kirana:
		parts.Ribbon.set_instance_shader_parameter("drift",sin(t*1.72-.58))


func _process(delta: float) -> void:
	if running:
		elapsed += delta
		animate(elapsed)
