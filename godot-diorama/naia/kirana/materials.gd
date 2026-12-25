extends RefCounted

# Shader region, palette entry (or constant sRGB) and outline width in mm.
const FINISH := {
	"Skin":[1,"ffdfcd",.66], "Ear":[10,"ffddc3",.55],
	"Iris":[2,"iris"], "Ink":[0,"2a191b"], "Umber":[0,"713d30"],
	"Brow":[0,"403037"], "Blush":[0,"ebb09b"], "Rouge":[0,"e28b73"],
	"Coral":[3,"ffc2a8"], "Mouth":[4,"86392d"],
	"Navy":[5,"base",.47], "Side":[6,"base",.44], "Lagoon":[7,"base",.42],
	"Roots":[8,"base"], "Filigree":[19,"eda954",.45], "Pendant":[20,"e2b363",.38],
	"Binding":[21,"d7ad77",.34], "Enamel":[22,"accent"],
	"Gold":[9,"e8ba72",.37], "Gilt":[9,"ffe4a0"],
	"Body":[11,"f6d2bd",.95], "Abdomen":[18,"f6d2bd",.82], "Glove":[12,"383342",.66], "Rubber":[12,"302831"],
	"Porcelain":[13,"cloth",.75], "WrapCloth":[14,"fabric",.77], "Hide":[13,"leather",.74],
	"Sole":[15,"24535c",.69], "Tassel":[16,"accent",.54],
	"Braid":[13,"c89c55"], "Bronze":[9,"7a5339"], "Stitch":[13,"b6a39a"], "Zip":[17,"ffe69f"]
}


static func color(value: String) -> Vector3:
	var c := Color(value)
	return Vector3(c.r,c.g,c.b)


static func prepare(rig: Skeleton3D) -> void:
	for mesh in rig.get_children():
		if not mesh is MeshInstance3D:
			continue
		for i in mesh.mesh.get_surface_count():
			var id: String = mesh.mesh.surface_get_material(i).resource_name
			var spec: Array = FINISH[id]
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://naia/kirana/silk.gdshader")
			mat.resource_name = id
			mat.set_shader_parameter("region",spec[0])
			var hair: bool = spec[0] in [5,6,7]
			var motion := 1 if hair else (2 if id=="Tassel" else 0)
			mat.set_shader_parameter("motion",motion)
			if spec.size()>2:
				var edge := ShaderMaterial.new()
				edge.shader = preload("res://naia/kirana/edge.gdshader")
				edge.set_shader_parameter("motion",motion)
				edge.set_shader_parameter("width",spec[2]*.001)
				var ink := "6a483c"
				if hair:
					ink = "171528"
				elif spec[0] in [1,11,18]:
					ink = "944f41"
				elif spec[0] in [12,15]:
					ink = "221f31"
				edge.set_shader_parameter("ink",Color(ink))
				mat.next_pass = edge
			mesh.set_surface_override_material(i,mat)


static func dye(rig: Skeleton3D, data: Dictionary) -> void:
	for mesh in rig.get_children():
		if not mesh is MeshInstance3D:
			continue
		for i in mesh.mesh.get_surface_count():
			var mat: ShaderMaterial = mesh.get_active_material(i)
			var key: String = FINISH[mat.resource_name][1]
			mat.set_shader_parameter("paint",color(data.get(key,key)))
			mat.set_shader_parameter("tip",color(data.highlight))
