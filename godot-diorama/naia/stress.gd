extends "res://naia/review.gd"
const Design = preload("res://naia/design.gd")


func run() -> void:
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var studio=load("res://naia/runway.tscn").instantiate()
	root.add_child(studio)
	actor=studio.get_node("Naia")
	actor.running=false
	camera=studio.get_node("Camera")
	var failure := false
	var kirana := OS.get_cmdline_user_args().has("kirana")
	for id in ["min","base","max","cross","inverse"]:
		var input := {}
		var sign_x := 1.
		for group in ["face","body"]:
			for key in Design.GROUPS[group]:
				if key=="iris":
					continue
				input[key]={"min":-1.,"max":1.,"base":0.,"cross":sign_x,"inverse":-sign_x}[id]
				sign_x*=-1
		if kirana:
			input.model="Kirana"
			if id in ["min","inverse"]:
				input.merge(Design.KIRANA_SUNSET,true)
			if id in ["cross","inverse"]:
				input.bangs="Split"
				input.back="Short"
		elif id in ["min","inverse"]:
			input.merge(Design.SUNSET,true)
			input.back="Bob"
		elif id=="cross":
			input.bottom="Flare"
			input.back="Knot"
		actor.apply_design(input)
		print(id," eye_height=",actor.eye_height())
		for key in input:
			if input[key]!=actor.data[key]:
				failure=true
		for key in actor.targets:
			for bind in actor.targets[key]:
				if not is_equal_approx(bind[0].get_blend_shape_value(bind[1]),actor.data[key]):
					failure=true
		actor.set_closeup(true)
		camera.position=Vector3(0,actor.eye_height()-.049,1.29)
		for mood in ["Netral","Senyum","Kaget","Kedip"]:
			actor.expression=mood
			await snap(id+"-"+mood,0,.0)
		actor.expression="Senyum"
		if id=="base":
			camera.position=Vector3(0,1.518,1.065)
			for key in ["front","quarter","profile"]:
				await snap(key,{"front":0,"quarter":45,"profile":90}[key],0)
		actor.expression="Auto"
		camera.position=Vector3(0,actor.eye_height()*.555,actor.eye_height()*3.05)
		actor.set_closeup(false)
		for motion in ["Idle","Jalan","Angkat"]:
			actor.pose=motion
			await snap(id+"-"+motion,0,.278)
			await snap(id+"-"+motion+"-side",72,.821)
		actor.pose="Idle"
	print("EXTREMES ", "FAIL" if failure else "PASS")
	quit(1 if failure else 0)
