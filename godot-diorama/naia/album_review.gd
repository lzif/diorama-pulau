extends "res://naia/ui_review.gd"

const Design = preload("res://naia/design.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var restart := args.has("restart")
	ui=load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	await settle()
	var dress: Dictionary=Design.PRESETS.Laras.duplicate()
	dress.merge(Design.SUNSET,true)
	dress.back="Bob"
	var expected := Design.clean(dress)
	var book = ui.book
	if not restart:
		if FileAccess.file_exists(book.FILE%1):
			push_error("Use a fresh test data directory")
			quit(2)
			return
		ui.change(expected)
		ui.save_design(false)
		check(book.read_slot()==expected,"json")
		ui.save_design(true)
		check(book.slot==2 and book.read_slot()==expected,"duplicate")
		ui.lock_group("hair")
		ui.randomize_design()
		for key in Design.GROUPS.hair:
			check(ui.actor.data[key]==expected[key],"lock "+key)
		var shuffled: Dictionary=ui.actor.data
		ui.recall(false)
		check(ui.actor.data==expected,"undo")
		ui.recall(true)
		check(ui.actor.data==shuffled,"redo")
		ui.open_page("face")
		ui.reset_group()
		check(ui.actor.data.jaw==0 and ui.actor.data.back==expected.back,"category reset")
		ui.open_page("preset")
		ui.step_slot(-1)
		ui.load_design()
		check(book.slot==1 and ui.actor.data==expected,"restore")
		await capture("saved")
		for id in Design.PRESETS:
			ui.actor.apply_design(Design.PRESETS[id])
			check(book.save(ui.actor.data,true)==OK,"save "+id)
			print("Wrote ",id," slot ",book.slot)
	else:
		check(ui.actor.data==expected,"restart")
		ui.actor.running=false
		ui.actor.animate(0)
		await capture("restart")
		ui.world_toggle()
		check(ui.plaza.actor.data==expected,"world")
		ui.plaza.actor.running=false
		ui.plaza.actor.animate(0)
		await capture("plaza")
		ui.world_toggle()
		ui.hide_controls()
		var a=ui.actor
		var b=load("res://naia/avatar.tscn").instantiate()
		a.get_parent().add_child(b)
		a.position.x=-.385
		b.position.x=.385
		b.running=false
		b.animate(0)
		var cloth=a.rig.get_node("Knit").get_active_material(0)
		var tone=cloth.get_shader_parameter("dye")
		b.apply_design({"top":"Knit","cloth":"368c96","jaw":-.6,"base":"322838","highlight":"786597"})
		check(tone==cloth.get_shader_parameter("dye"),"unchanged dye")
		check(a.rig.get_node("Face").get_blend_shape_value(0)>.8 and b.rig.get_node("Face").get_blend_shape_value(0)<0,"independent jaw")
		for part in ["Knit","Eyes","Blouse","Waves","Wrap","Face"]:
			var am=a.rig.get_node(part)
			var bm=b.rig.get_node(part)
			for i in am.mesh.get_surface_count():
				check(am.get_active_material(i)!=bm.get_active_material(i),"material "+part)
		await capture("pair")
		b.hide()
		a.position.x=0
		ui.set_view(0)
		for i in Design.PRESETS.size():
			var id: String=Design.PRESETS.keys()[i]
			book.slot=3+i
			ui.load_design()
			check(a.data==Design.clean(Design.PRESETS[id]),"load "+id)
			print("Restored ",id," slot ",book.slot)
			await capture("restored-"+id)
	var invalid:=Design.clean({"jaw":42,"legs":-80,"iris":"no","top":"bad","gap":INF})
	check(invalid.jaw==1 and invalid.legs==-1 and invalid.gap==0 and invalid.top=="Blouse" and invalid.iris==Design.COLORS.iris,"sanitize")
	print("ALBUM restart=",restart," failures=",failures)
	quit(1 if failures else 0)
