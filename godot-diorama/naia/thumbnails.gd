extends SceneTree
## Rebuild from Godot at 512x512. Run --import again after generation.
const Design = preload("res://naia/design.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var stage = load("res://naia/runway.tscn").instantiate()
	root.add_child(stage)
	var actor = stage.get_node("Naia")
	actor.running = false
	var camera: Camera3D = stage.get_node("Camera")
	var dir := "res://naia/thumbs/"
	DirAccess.make_dir_recursive_absolute(dir)
	var only_kirana := OS.get_cmdline_user_args().has("kirana")
	var catalog := Design.KIRANA_CHOICES if only_kirana else Design.CHOICES
	for id in ["preset"]+catalog.keys():
		var options: Array = Design.PRESETS.keys() if id=="preset" else catalog[id]
		for option in options:
			if id=="preset" and only_kirana != (option=="Kirana"):
				continue
			var look: Dictionary = Design.PRESETS[option] if id=="preset" else {}
			if id != "preset":
				if only_kirana:
					look = Design.PRESETS.Kirana.duplicate()
				elif option in Design.SUNSET.values():
					look = Design.SUNSET.duplicate()
				look[id] = option
			actor.apply_design(look)
			var at := Vector3(0,actor.eye_height()-.03,1.13)
			var angle := 0.
			match id:
				"back":
					angle = 137
					at = Vector3(0,1.393,1.95)
				"top": at = Vector3(0,1.19,1.22)
				"bottom": at = Vector3(0,.77,1.53)
				"shoes":
					at = Vector3(0,.127,.986)
					angle = 39
				"accessory": at = Vector3(.26 if option=="Watch" else -.246,.86,.39)
			if only_kirana:
				match id:
					"preset","bangs": at = Vector3(0,1.563,.817)
					"back": at = Vector3(0,1.56,.9)
					"top": at = Vector3(0,1.32,.93)
					"bottom": at = Vector3(0,.95,1.26)
					"shoes": at = Vector3(0,.16,1.02)
					"accessory":
						at = Vector3(.058,1.523,.253)
						angle = -4
			camera.position = at
			actor.rotation_degrees.y = angle
			for i in 3:
				await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(160,160,Image.INTERPOLATE_LANCZOS)
			if img.save_png(dir+option+".png") != OK:
				quit(1)
				return
	quit()
