extends RefCounted

# Both imports have named humanoid joints. The VRM has different rest axes
# (particularly wrists and knees), so rebuild its inverse bind matrices once.
const Design = preload("res://naia/design.gd")
const BASE = preload("res://naia/kirana/adult.glb")
const SKIN = preload("res://naia/figure.gdshader")


static func attach(rig: Skeleton3D, kirana: bool) -> void:
	var source := BASE.instantiate()
	var original: Skeleton3D = source.get_node("Skeleton3D")
	var first: MeshInstance3D = original.get_child(0)
	var skin: Skin = first.skin.duplicate()
	for index in skin.get_bind_count():
		var bone := rig.find_bone(skin.get_bind_name(index))
		assert(bone>=0)
		skin.set_bind_pose(index,rig.get_bone_global_rest(bone).affine_inverse())
	var body := Node3D.new()
	body.name="Figure"
	rig.add_child(body)
	# Keep the overrides alive until every child instance has been released.
	# The headless renderer can still query them while freeing sibling meshes.
	var materials: Array[ShaderMaterial] = []
	body.set_meta(&"_figure_materials",materials)
	for mesh: MeshInstance3D in original.get_children():
		mesh.owner=null
		original.remove_child(mesh)
		mesh.skeleton=^"../.."
		mesh.skin=skin
		body.add_child(mesh)
		var fit := mesh.find_blend_shape_by_name("NaiaFit")
		mesh.set_blend_shape_value(fit,0. if kirana else 1.)
		for i in mesh.mesh.get_surface_count():
			var mat := ShaderMaterial.new()
			mat.shader=SKIN
			mat.resource_name=mesh.mesh.surface_get_material(i).resource_name
			mat.set_shader_parameter("kirana",kirana)
			mat.set_shader_parameter("region",["Skin","Limb","Nail","Satin","Strap"].find(mat.resource_name))
			materials.append(mat)
			mesh.set_surface_override_material(i,mat)
	source.free()


static func dress(rig: Skeleton3D, parts: Dictionary, data: Dictionary) -> void:
	var kirana := Design.is_kirana(data)
	var shared := Design.has_body(data)
	var full: bool = data.clothing=="full"
	if not kirana:
		for id in ["Fringe","Sweep"]:
			parts[id].set_instance_shader_parameter("clearance",.024 if shared else 0.)
		for id in ["Blouse","Knit","Ribbon"]:
			parts[id].scale=Vector3(1.065,1.,1.15) if shared else Vector3.ONE
		for id in ["Wrap","Flare"]:
			parts[id].scale=Vector3(1.095,1.,1.139) if shared else Vector3.ONE
		for id in ["Shoulders","Arms","Legs"]:
			parts[id].visible=not shared
	rig.get_node("Figure").visible=shared
	if not shared:
		return
	# Cull the portions entirely covered by the fitted pieces. The same
	# skin and morph weights stay bound during a change of clothes.
	parts.Yoke.set_blend_shape_value(parts.Yoke.find_blend_shape_by_name("Armhole"),1. if full and kirana else 0.)
	for id in ["Pelvis","Thighs","Briefs"]:
		var part: MeshInstance3D=parts[id]
		part.set_blend_shape_value(part.find_blend_shape_by_name("Tucked"),1. if full and not kirana else 0.)
	parts.Bust.visible=not full
	parts.Belly.visible=not full or kirana
	parts.Pelvis.visible=not full or not kirana
	parts.Ankles.visible=not full or not kirana
	parts.Feet.visible=not full
	parts.Bra.visible=data.clothing=="underwear"
	parts.Briefs.visible=data.clothing=="underwear" or (full and not kirana)
	for id in ["Forearms","Yoke","Belly","Thighs"]:
		parts[id].get_active_material(0).set_shader_parameter("covered",full)
	if kirana:
		for id in ["Belt","Trim","Gloves","Shorts"]:
			parts[id].visible=full
