extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var model = load("res://Godette_vrm_v4.vrm").instantiate()
	root.add_child(model)
	var count := 0
	for obj in model.find_children("*", "MeshInstance3D", true, false):
		for i in obj.mesh.get_surface_count():
			var mat = obj.get_active_material(i)
			if mat is ShaderMaterial:
				print(obj.name, " ", mat.resource_name, " ", mat.shader.resource_path)
				if "mtoon" in mat.shader.resource_path:
					count += 1
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 1.3, 2.2)
	if model.find_children("*", "Skeleton3D", true, false)[0].get_bone_count() < 1:
		quit(1)
		return
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-25, 35, 0)
	for i in 6:
		await RenderingServer.frame_post_draw
	var err = root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	print("MToon surfaces=", count, " frame=", error_string(err))
	quit(0 if count > 0 and err == OK else 1)
