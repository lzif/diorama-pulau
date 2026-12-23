extends Node3D

@onready var rig: Skeleton3D = $Avatar/Rig/GeneralSkeleton
@onready var motion: AnimationPlayer = $Motion
@onready var eyes: MeshInstance3D = rig.get_node("Eyes")
@onready var blink_index := eyes.find_blend_shape_by_name("Blink")


func set_blouse(enabled: bool) -> void:
	rig.get_node("Blouse").visible = enabled


func _ready() -> void:
	rig.get_node("Knot").hide()
	for extra in ["Boots","Watch","Flare","Knit"]:
		rig.get_node(extra).hide()
	rig.get_node("Bob").hide()
	rig.get_node("Sweep").hide()
	var palette := {}
	var shirt: MeshInstance3D = rig.get_node("Blouse")
	for i in shirt.mesh.get_surface_count():
		var cloth: ShaderMaterial = shirt.get_active_material(i).duplicate()
		var tone: Color = cloth.get_shader_parameter("_Color")
		if cloth.resource_name == "Cotton":
			tone = Color("d9d9e6").srgb_to_linear()
			cloth.set_shader_parameter("_ShadeShift", 0.58)
			cloth.set_shader_parameter("_ShadeToony", 0.67)
		if cloth.resource_name == "Collar":
			tone = Color("f4f3fb").srgb_to_linear()
			cloth.set_shader_parameter("_ShadeShift", 0.44)
			cloth.set_shader_parameter("_ShadeToony", 0.78)
		if cloth.resource_name in ["Cotton", "Collar"]:
			cloth.set_shader_parameter("_LightColorAttenuation", 0.34)
			cloth.set_shader_parameter("_ReceiveShadowRate", 0.25)
		cloth.set_shader_parameter("_Color", tone.linear_to_srgb())
		cloth.set_shader_parameter("_ShadeColor", (tone * Color(0.71, 0.666, 0.738)).linear_to_srgb())
		shirt.set_surface_override_material(i, cloth)
	for obj in rig.get_children():
		if not obj is MeshInstance3D or obj.name == &"Blouse":
			continue
		for i in obj.mesh.get_surface_count():
			var source: ShaderMaterial = obj.get_active_material(i)
			var key := String(obj.name) + source.resource_name
			if not palette.has(key):
				var mat := ShaderMaterial.new()
				mat.resource_name = source.resource_name
				mat.shader = preload("res://naia/portrait.gdshader")
				var region := 0
				match obj.name:
					&"Face": region = 1
					&"Shoulders", &"Arms", &"Legs": region = 2
					&"Wrap", &"Loafers", &"Cuff", &"Boots", &"Watch", &"Flare": region = 5
					&"Knit": region = 7 if source.resource_name == "Jersey" else 5
					&"Ribbon": region = 6
					&"Features":
						match source.resource_name:
							"LipLine": region = 8
							"Coral": region = 9
					&"Waves", &"Bob", &"Knot", &"Fringe", &"Sweep": region = 4
					&"Eyes": region = 3 if source.resource_name == "Glass" else 0
				mat.set_shader_parameter("region", region)
				var dye: Color = source.get_shader_parameter("_Color")
				mat.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
				if region in [1, 4] or obj.name in [&"Legs", &"Arms"] and source.resource_name == "Rose":
					var line := ShaderMaterial.new()
					line.shader = preload("res://naia/outline.gdshader")
					line.set_shader_parameter("line", Color("78313b" if region == 1 else ("9a5f49" if region == 4 else "ab5d64")))
					line.set_shader_parameter("thickness", 0.00083 if region == 1 else 0.00051)
					line.set_shader_parameter("hair",region == 4)
					mat.next_pass = line
				palette[key] = mat
			obj.set_surface_override_material(i, palette[key])


# Match iris coordinates to the closing lids instead of compressing the pupil.
func _process(_delta: float) -> void:
	eyes.set_instance_shader_parameter("blink", eyes.get_blend_shape_value(blink_index))
