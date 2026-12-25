extends "res://naia/ui_review.gd"
## Orthographic elevations from the creator's actual avatar. Freeze the
## idle lean and secondary motion for the registration views only.
const Design = preload("res://naia/design.gd")
const UNIT := 1.56 / 664.
const ANGLES := {0:"front", -90:"left", 90:"right", 180:"back"}
var actor
var camera: Camera3D


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage = load("res://naia/runway.tscn").instantiate()
	root.add_child(stage)
	stage.get_node("WorldEnvironment").environment.background_color = Color("d9dbe6")
	actor = stage.get_node("Naia")
	actor.running = false
	actor.expression = "Netral"
	actor.apply_design(Design.PRESETS.Kirana)
	camera = stage.get_node("Camera")
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	if args.has("action"):
		await motion()
	else:
		actor.rig.reset_bone_poses()
		actor.eyes.set_instance_shader_parameter("gaze",0.)
		for id in [actor.data.back,actor.data.bangs,"Trim"]:
			actor.parts[id].set_instance_shader_parameter("drift",0.)
		var head := args.has("head")
		camera.size = UNIT*(400./2.92 if head else 760.)
		camera.position = Vector3(0,1.56-UNIT*18./2.92 if head else UNIT*352,2.1)
		for angle in ANGLES:
			actor.rotation_degrees.y = angle
			await capture(("head-" if head else "body-")+ANGLES[angle])
	print("KIRANA RENDER failures=",failures)
	quit(1 if failures else 0)


func motion() -> void:
	camera.size = .36
	camera.position = Vector3(0,1.546,1.1)
	actor.rotation_degrees.y = -28
	for expression in ["Netral","Senyum","Kedip","Kaget"]:
		actor.expression = expression
		actor.animate(.33)
		await capture(expression.to_lower())
	actor.expression = "Auto"
	camera.size = 1.94
	camera.position = Vector3(0,.88,2.1)
	for pose in ["Idle","Jalan","Angkat"]:
		actor.pose = pose
		actor.animate(.277)
		await capture(pose.to_lower())
	actor.pose = "Idle"
	actor.apply_design(Design.KIRANA_SUNSET)
	actor.animate(1.05)
	await capture("senja")
