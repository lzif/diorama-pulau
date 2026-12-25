extends "res://naia/kirana/creator_review.gd"
## Run write and restart with the same fresh, isolated XDG_DATA_HOME.


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	ui=load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	view=ui.get_node("Preview/View")
	ui.actor.running=false
	ui.actor.expression="Netral"
	ui.actor.elapsed=0.
	ui.actor.animate(0.)
	await settle()
	if args.has("restart"):
		await restore()
	elif args.has("write"):
		if FileAccess.file_exists(ui.book.FILE%1) or ui.book.last_slot()!=1:
			push_error("Use an empty test album")
			quit(2)
			return
		await save_states()
	else:
		await states(args[-1])
	print("FIGURE REVIEW ",args[-1]," failures=",failures)
	quit(1 if failures else 0)


func verify(id: String, state: String) -> void:
	var a=ui.actor
	var full := state=="full"
	check(ui.current==id and a.data.clothing==state,id+" "+state)
	var body: Node3D=a.rig.get_node("Figure")
	check(body.is_visible_in_tree(),id+" body")
	for part: MeshInstance3D in body.get_children():
		check(part.get_node(part.skeleton)==a.rig and part.skin!=null,String(part.name)+" binding")
		var fit := part.get_blend_shape_value(part.find_blend_shape_by_name("NaiaFit"))
		check(fit==(0. if id=="Kirana" else 1.),String(part.name)+" fit")
	for part in [a.data.top,a.data.bottom,a.data.shoes]:
		check(a.parts[part].is_visible_in_tree()==full,part)
	for part in ["Belt","Trim","Gloves","Shorts"] if a.using_kirana else ["Ribbon",a.data.accessory]:
		check(a.parts[part].is_visible_in_tree()==full,part)
	for part in ["Yoke","Forearms","Digits","Thighs",a.data.back,a.data.bangs]:
		check(a.parts[part].is_visible_in_tree(),part)
	check(a.parts.Bra.visible==(state=="underwear"),"bra")
	check(a.parts.Briefs.visible==(state=="underwear" or (full and id=="Naia")),"briefs")
	for part in ["Bust","Feet"]:
		check(a.parts[part].visible!=full,part)
	if not full:
		check(a.parts.Belly.visible and a.parts.Pelvis.visible,"torso")


func states(mode: String) -> void:
	for id in ["Naia","Kirana"]:
		if mode in ["Naia","Kirana"] and mode!=id:
			continue
		ui.open_page("preset")
		await settle()
		await tap(id)
		for state in Design.CLOTHING:
			ui.open_page("outfit")
			await settle()
			await tap(Design.CLOTHING[state])
			verify(id,state)
			ui.open_page("body")
			await settle()
			var original := pixels()
			for key in Design.GROUPS.body:
				var track: HSlider=ui.sliders[key]
				var minimum: PackedByteArray
				for value in [-100,0,100,0]:
					track.value=value
					await settle(1)
					var result := pixels()
					check(is_equal_approx(ui.actor.data[key],value*.01),key+" design")
					check((original==result)==(value==0),"%s %s %s %d"%[id,state,key,value])
					if value==-100:
						minimum=result
					if value==100:
						check(result!=minimum,key+" range")
					for binding in ui.actor.targets.get(key,[]):
						check(is_equal_approx(binding[0].get_blend_shape_value(binding[1]),value*.01),key+" weight")
			var a=ui.actor
			a.expression="Auto"
			a.animate(0.)
			var chest: int=a.rig.find_bone("Chest")
			var position: Vector3=a.rig.get_bone_pose_position(chest)
			var drift: float=a.parts[a.data.back].get_instance_shader_parameter("drift")
			a.animate(1.85)
			check(a.eyes.get_blend_shape_value(a.blink_index)>.99,"blink")
			check(a.rig.get_bone_pose_position(chest)!=position,"breath")
			check(a.parts[a.data.back].get_instance_shader_parameter("drift")!=drift,"sway")
			for mood in ["Senyum","Kaget","Kedip","Netral"]:
				a.expression=mood
				a.animate(0.)
				check(a.eyes.get_blend_shape_value(a.blink_index)==(1. if mood=="Kedip" else 0.),mood+" eyelids")
				for part in ["Eyes","Features"]:
					var mesh: MeshInstance3D=a.parts[part]
					var surprise := mesh.get_blend_shape_value(mesh.find_blend_shape_by_name("Surprise"))
					check(surprise==(1. if mood=="Kaget" else 0.),mood+" "+part)
				var face: MeshInstance3D=a.parts.Face
				var relax := face.get_blend_shape_value(face.find_blend_shape_by_name("Relax"))
				check(relax==(0. if mood=="Senyum" else 1.),mood+" mouth")
			for pose in ["Jalan","Angkat","Idle"]:
				a.pose=pose
				a.animate(.277 if pose!="Idle" else 0.)
				await settle(1)
				check((pixels()==original)==(pose=="Idle"),id+" "+state+" "+pose)
			print(id," ",state," body sliders, motion, blink, breath, sway")
	check(Design.clean({"clothing":"bad"}).clothing=="full","bad state")
	check(Design.clean({"model":"Kirana"}).clothing=="full","legacy slot")


func save_states() -> void:
	ui.open_page("outfit")
	await settle()
	await tap("Pakaian dalam")
	ui.open_page("body")
	ui.sliders.waist.value=72
	ui.open_page("preset")
	await settle()
	await tap("Simpan")
	await tap("Kirana")
	ui.open_page("outfit")
	await settle()
	await capture("creator")
	await tap("Telanjang")
	ui.recall(false)
	verify("Kirana","full")
	ui.recall(true)
	verify("Kirana","bare")
	ui.open_page("body")
	ui.sliders.legs.value=-61
	ui.open_page("preset")
	await settle()
	await tap("Duplikat")
	check(ui.book.slot==2,"slot 2")
	for id in ["Laras","Suri","Naia","Kirana"]:
		await tap(id)
		if id in ["Laras","Suri"]:
			check(ui.actor.data==Design.clean(Design.PRESETS[id]),id)
			check(ui.actor.parts.Arms.is_visible_in_tree() and not ui.actor.parts.Bust.is_visible_in_tree(),id+" original")
		elif id=="Naia":
			verify(id,"underwear")
			check(is_equal_approx(ui.actor.data.waist,.72),"Naia waist")
		else:
			verify(id,"bare")
			check(is_equal_approx(ui.actor.data.legs,-.61),"Kirana legs")


func restore() -> void:
	verify("Kirana","bare")
	check(ui.book.slot==2 and is_equal_approx(ui.actor.data.legs,-.61),"restart last slot")
	await tap("Naia")
	verify("Naia","underwear")
	check(is_equal_approx(ui.actor.data.waist,.72),"restart Naia")
	await tap("Kirana")
	await tap("‹")
	await tap("Muat")
	verify("Naia","underwear")
	await tap("›")
	await tap("Muat")
	verify("Kirana","bare")
	ui.world_toggle()
	check(ui.plaza.actor.data==ui.actor.data,"Plaza restart")
	ui.open_page("outfit")
	await settle()
	await tap("Lengkap")
	check(ui.plaza.actor.data==ui.actor.data,"Plaza toggle")
	ui.plaza.actor.running=false
	ui.plaza.actor.animate(.32)
	await capture("plaza")
	ui.world_toggle()
	await settle()
