extends SceneTree
## Run on a real renderer. Arguments after -- give the output directory and
## optionally "all" to also open the existing Studio and island modes.
const Ui = preload("res://tests/ui_tools.gd")
var menu
var scene
var out: String
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)


func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(out.path_join(label+".png"))==OK,label)


func tap(id: String) -> void:
	Ui.tap(scene.hud.buttons[id])


func drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event,true)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	menu = load("res://naia/tes.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await capture("menu")
	var choices: VBoxContainer = menu.get_node("Menu/Center/Choices")
	var start: Button = choices.get_child(3)
	Ui.tap(start)
	await process_frame
	scene = menu.active
	if not scene:
		push_error("Tidak bisa masuk dari menu")
		quit(1)
		return
	scene.set_process(false)
	scene.beat = 0.
	scene.time = 0.
	scene.perform()
	var bounds := root.get_visible_rect()
	for b: Button in scene.hud.buttons.values():
		check(bounds.encloses(b.get_global_rect()) and b.size.y>=48.,b.name)
	await capture("rayu")
	var head: Vector3 = scene.pair[0].joint("Head")
	tap("phase1")
	for i in 2:
		tap("dress%d"%i)
		check(scene.pair[i].actor.parts.Bra.visible,"Pakaian dalam")
	tap("faster")
	tap("faster")
	check(scene.phase==1 and scene.tempo==1.5,"Gesek dan percepat")
	for i in 60:
		scene._process(1./60.)
	check(head.distance_to(scene.pair[0].joint("Head"))>.01,"Gerak kepala")
	await capture("gesek")
	tap("angle")
	await capture("dekat")
	tap("dress0")
	await capture("campur")
	tap("dress1")
	for p in scene.pair:
		check(p.actor.data.clothing=="bare" and not p.actor.parts.Bra.visible,"Telanjang")
	tap("angle")
	await capture("wajah")
	tap("angle")
	check(scene.shot==3,"Sudut")
	var feet := []
	for p in scene.pair:
		feet.append([p.joint("LeftFoot"),p.joint("RightFoot")])
	var low := 1.
	var high := 0.
	for i in 48:
		scene._process(1./40.)
		var blink: float = scene.pair[0].actor.eyes.get_blend_shape_value(scene.pair[0].actor.blink_index)
		low = minf(low,blink)
		high = maxf(high,blink)
		for j in 2:
			var p = scene.pair[j]
			for k in 2:
				var dist: float = p.joint(["LeftFoot","RightFoot"][k]).distance_to(feet[j][k])
				check(dist<.01,"Tumpuan kaki %d/%d %f"%[j,k,dist])
		if i in [6,20,34]:
			await capture("sisi-%02d"%i)
	check(high-low>.3,"Ekspresi berubah")
	tap("pause")
	var stopped: float = scene.beat
	scene._process(.5)
	check(scene.paused and scene.beat==stopped,"Jeda")
	var center: Vector2 = scene.hud.stage.get_center()*scene.hud.scale
	var angle: float = scene.yaw
	Ui.touch(root,center,true,0)
	drag(0,center+Vector2(45,25))
	check(scene.yaw!=angle and scene.pitch>.09,"Orbit")
	Ui.touch(root,center-Vector2(40,0),true,1)
	drag(1,center-Vector2(85,0))
	Ui.touch(root,center,false,1)
	Ui.touch(root,center,false,0)
	check(scene.zoom>1.2 and scene.hud.touches.is_empty(),"Cubit")
	await capture("jeda")
	tap("angle")
	tap("slower")
	check(scene.tempo==1.25,"Perlambat")
	tap("tempo")
	tap("phase2")
	for i in 60:
		scene._process(1./60.)
	check(scene.ease==1. and not scene.paused and scene.tempo==1.,"Reda")
	await capture("reda")
	for i in 2:
		tap("dress%d"%i)
		check(scene.pair[i].actor.data.clothing=="full","Lengkap")
	tap("exit")
	await process_frame
	check(menu.active==null and menu.get_node("Menu").visible,"Keluar")
	Ui.tap(start)
	await process_frame
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(menu.active==null and menu.get_node("Menu").visible,"Kembali")
	if args.has("all"):
		for i in 3:
			Ui.tap(choices.get_child(i+4))
			await process_frame
			await capture(["studio","pulau","slot"][i])
			if i==0:
				menu.active.world_toggle()
				await capture("plaza")
			menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await process_frame
	await Ui.release_scene(menu)
	print("DUET REVIEW failures=",failures)
	quit(1 if failures else 0)
