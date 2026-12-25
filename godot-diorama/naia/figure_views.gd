extends "res://naia/ui_review.gd"
## Capture the real skinned avatar. Only the registration shots freeze motion.
const Design = preload("res://naia/design.gd")
const UNIT := 1.56/664.
const ANGLES := {0:"front",90:"side",180:"back"}
var actor
var camera: Camera3D


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage=load("res://naia/runway.tscn").instantiate()
	root.add_child(stage)
	stage.get_node("WorldEnvironment").environment.background_color=Color("d9dbe6")
	actor=stage.get_node("Naia")
	camera=stage.get_node("Camera")
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	actor.running=false
	actor.expression="Netral"
	for id in ["Naia","Kirana"]:
		for state in Design.CLOTHING:
			var design: Dictionary = Design.PRESETS[id].duplicate()
			design.clothing=state
			actor.apply_design(design)
			var prefix: String = id.to_lower()+"-"+state+"-"
			if args.has("stress"):
				await extremes(design,prefix)
				continue
			actor.rig.reset_bone_poses()
			actor.eyes.set_instance_shader_parameter("gaze",0.)
			for part in [actor.data.back,actor.data.bangs,"Trim" if actor.using_kirana else "Ribbon"]:
				actor.parts[part].set_instance_shader_parameter("drift",0.)
			if args.has("detail"):
				if state!="full":
					frame(182.,166.)
					await capture(prefix+"chest")
					frame(320.,138.)
					await capture(prefix+"pelvis")
					if state=="bare":
						frame(178.,116.,-65)
						camera.position.x=-UNIT*29.
						await capture(prefix+"chest-profile")
						frame(337.,81.,28)
						var focus := Vector3(12,395,20)*UNIT
						camera.position=focus+Vector3(0,-.63,1.9)
						camera.look_at(focus)
						await capture(prefix+"pelvis-angle")
					frame(370. if actor.using_kirana else 414.,108.,-72)
					camera.position.x=UNIT*(36. if actor.using_kirana else 17.)
					await capture(prefix+"hand")
					frame(705.,161.,28)
					var target := Vector3(12,27,22)*UNIT
					camera.position=target+Vector3(0,1.14,1.8)
					camera.look_at(target)
					await capture(prefix+"feet")
			else:
				for angle in ANGLES:
					frame(366.,760.,angle)
					await capture(prefix+ANGLES[angle])
	print("FIGURE failures=",failures)
	quit(1 if failures else 0)


func frame(center: float, height: float, angle := 0) -> void:
	camera.position=Vector3(0,(732.-center)*UNIT,2.1)
	camera.rotation=Vector3.ZERO
	camera.size=height*UNIT
	actor.rotation_degrees.y=angle


func extremes(design: Dictionary, prefix: String) -> void:
	for value in [-1,1]:
		for id in Design.GROUPS.body:
			design[id]=value
		actor.apply_design(design)
		actor.pose="Jalan" if value<0 else "Angkat"
		actor.animate(.277)
		frame(342.,890.,-32 if value<0 else 21)
		await capture(prefix+("min" if value<0 else "max"))
