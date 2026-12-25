extends "res://naia/ui_review.gd"
## Test real controls and rendered output. Write and restart need a fresh,
## shared XDG_DATA_HOME. Never run the write pass against a player's album.
const Design = preload("res://naia/design.gd")
const EXTREMES := {-100:"min", 0:"default", 100:"max"}
var view: SubViewport


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	ui = load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	view = ui.get_node("Preview/View")
	ui.actor.running = false
	ui.actor.expression = "Netral"
	ui.actor.elapsed = 0.
	ui.actor.animate(0.)
	await settle(6)
	if args.has("restart"):
		await restart()
	elif args.has("write"):
		if FileAccess.file_exists(ui.book.FILE%1) or ui.book.last_slot()!=1:
			push_error("Use an empty test album")
			quit(2)
			return
		await album()
	else:
		await presets()
		if not ui.portrait:
			await sliders("face")
			await sliders("body")
			await modules()
			await motions()
	print("KIRANA CREATOR ",args[-1]," failures=",failures)
	quit(1 if failures else 0)


func pixels() -> PackedByteArray:
	return view.get_texture().get_image().get_data()


func tap(title: String) -> void:
	for b: Button in ui.items.find_children("*","Button",true,false):
		if b.text == title:
			await press(b,title)
			return
	check(false,title+" missing")


func press(b: Button, title: String) -> void:
	ui.scroll.ensure_control_visible(b)
	await settle(2)
	var at := b.get_global_rect().get_center()
	check(ui.scroll.get_global_rect().has_point(at),title+" visible")
	touch(at,true)
	touch(at,false)
	await settle(3)


func swatch(index: int, shade: String) -> void:
	var grids: Array[Node] = ui.items.find_children("*","GridContainer",true,false)
	for b: Button in grids[index].get_children():
		var style := b.get_theme_stylebox("normal") as StyleBoxFlat
		if style.bg_color == Color(shade):
			await press(b,shade)
			return
	check(false,"swatch "+shade)


func presets() -> void:
	var before := pixels()
	for preset in ["Kirana","Naia","Suri","Kirana","Laras","Naia","Kirana"]:
		await tap(preset)
		check(ui.current==preset and ui.actor.data==Design.clean(Design.PRESETS[preset]),preset)
		check(ui.actor.rig.is_visible_in_tree(),preset+" visible")
		check(ui.actor.get_node("Avatar").visible == (preset!="Kirana"),preset+" VRM")
		check(ui.actor.kirana != null and ui.actor.kirana.visible == (preset=="Kirana"),preset+" GLB")
		check((pixels()==before)==(preset=="Naia"),preset+" original pixels")
	print("Preset touch and Naia pixels ",root.size)
	await capture("creator-phone" if ui.portrait else "creator")


func sliders(group: String) -> void:
	ui.open_page(group)
	if group=="face":
		ui.magnify(1.32)
	await settle()
	var original := pixels()
	for id in Design.GROUPS[group]:
		if id in Design.COLORS:
			continue
		var track: HSlider = ui.sliders[id]
		var minimum: PackedByteArray
		for value in [-100,0,100,0]:
			track.value = value
			await settle(2)
			check(is_equal_approx(ui.actor.data[id],value*.01),id+" design")
			for binding in ui.actor.targets.get(id,[]):
				check(is_equal_approx(binding[0].get_blend_shape_value(binding[1]),value*.01),id+" morph")
			var result := pixels()
			check((result==original)==(value==0),"%s viewport at %d"%[id,value])
			if value==-100:
				minimum = result
			elif value==100:
				check(result!=minimum,id+" min/max")
		print("Kirana slider ",id," -100, 0, 100, 0")
	for value in EXTREMES:
		for track in ui.sliders.values():
			track.value = value
		await capture(group+"-"+EXTREMES[value])
	await tap("Reset "+ui.TABS[group])
	check(ui.actor.data==Design.defaults(Design.PRESETS.Kirana),group+" reset")
	await settle()


func modules() -> void:
	for group in ["face","hair","outfit"]:
		ui.open_page(group)
		await settle()
		var index := 0
		for id in Design.GROUPS[group]:
			var old: Dictionary = ui.actor.data
			if id in Design.KIRANA_CHOICES:
				var options: Array = Design.KIRANA_CHOICES[id]
				for option in [options[1],options[0]]:
					var before := pixels()
					await tap(ui.NAMES[option])
					check(ui.actor.data[id]==option and ui.actor.parts[option].visible,id+" choice")
					for part in options:
						check(ui.actor.parts[part].visible==(part==option),part+" visibility")
					check(pixels()!=before,id+" visible change")
				print("Kirana module ",id," ",options)
			elif id in Design.COLORS:
				var before := pixels()
				await swatch(index,"bc4657")
				check(ui.actor.data[id]=="bc4657" and pixels()!=before,id+" color")
				await swatch(index,old[id])
				index += 1
				check(pixels()==before,id+" color restored")
				print("Kirana color ",id)
		if group!="face":
			ui.scroll.scroll_vertical = 0
			await capture(group)
	ui.open_page("preset")
	await settle()
	for sunset in [true,false]:
		await tap("Senja" if sunset else "Teluk")
		check(ui.actor.data==Design.defaults(Design.PRESETS.Kirana,sunset),"look "+str(sunset))


func motions() -> void:
	ui.open_page("pose")
	await settle()
	var actor = ui.actor
	for id in ["Senyum","Kaget","Kedip","Netral","Auto"]:
		await tap(id)
		check(actor.expression==id,"expression "+id)
		var closed: float = actor.eyes.get_blend_shape_value(actor.blink_index)
		check(is_equal_approx(closed,1. if id=="Kedip" else 0.),"lid "+id)
	var chest: int = actor.rig.find_bone("Chest")
	var origin: Vector3 = actor.rig.get_bone_pose_position(chest)
	var gaze: float = actor.eyes.get_instance_shader_parameter("gaze")
	var drift := {}
	for part in ["Wave","Indigo","Trim"]:
		drift[part] = actor.parts[part].get_instance_shader_parameter("drift")
	actor.animate(1.85)
	check(actor.eyes.get_blend_shape_value(actor.blink_index)>.99,"auto blink")
	check(actor.rig.get_bone_pose_position(chest)!=origin,"breathing")
	check(actor.eyes.get_instance_shader_parameter("gaze")!=gaze,"gaze")
	for part in drift:
		check(actor.parts[part].get_instance_shader_parameter("drift")!=drift[part],part+" drift")
	actor.elapsed = .277
	for pose in ["Jalan","Angkat","Idle"]:
		await tap("Angkat lengan" if pose=="Angkat" else pose)
		check(actor.pose==pose,"pose "+pose)
		await capture("pose-"+pose)
	print("Kirana auto blink, gaze, breath, sway, expressions and poses")


func custom() -> Dictionary:
	var design := Design.defaults(Design.PRESETS.Kirana,true)
	design.merge({"jaw":-.41,"eyes":.61,"legs":.33,"height":.72,"back":"Short",
		"bangs":"Split","iris":"458375","accent":"7ed4ff"},true)
	return design


func album() -> void:
	await tap("Kirana")
	await tap("Simpan")
	check(ui.book.read_slot()==ui.actor.data,"Kirana saved")
	await tap("Naia")
	ui.recall(false)
	check(ui.actor.using_kirana,"undo switch")
	ui.recall(true)
	check(not ui.actor.using_kirana,"redo switch")
	await settle()
	await tap("Muat")
	check(ui.actor.using_kirana,"loaded")
	ui.change(custom())
	await settle()
	await tap("Duplikat")
	check(ui.book.slot==2 and ui.book.read_slot()==custom(),"copy custom")
	await tap("Rambut")
	await tap("Acak kategori terbuka")
	check(ui.actor.data.back=="Short" and ui.actor.data.bangs=="Split","lock hair")
	check(Design.is_kirana(ui.actor.data) and ui.actor.data==Design.clean(ui.actor.data),"shuffle catalog")
	ui.recall(false)
	check(ui.actor.data==custom(),"undo shuffle")
	await settle()
	await tap("‹")
	await tap("Muat")
	check(ui.actor.data==Design.defaults(Design.PRESETS.Kirana),"load slot 1")
	await capture("save")


func restart() -> void:
	check(ui.current=="Kirana" and ui.actor.data==Design.defaults(Design.PRESETS.Kirana),"startup")
	await capture("restart")
	await tap("›")
	await tap("Muat")
	check(ui.actor.data==custom() and ui.actor.using_kirana,"slot 2 restart")
	await capture("restart-custom")
	ui.world_toggle()
	check(ui.plaza.actor.data==custom(),"plaza custom")
	ui.pick("preset","Naia")
	check(not ui.plaza.actor.using_kirana,"plaza Naia")
	ui.pick("preset","Kirana")
	check(ui.plaza.actor.using_kirana and ui.plaza.actor.data==ui.actor.data,"plaza Kirana")
	ui.plaza.actor.running = false
	ui.plaza.actor.animate(.36)
	await capture("plaza")
	ui.world_toggle()
	await settle()
