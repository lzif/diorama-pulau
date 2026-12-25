extends SceneTree

var ui
var out: String
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func settle(n:=4) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func capture(id: String) -> void:
	await settle()
	var err := root.get_texture().get_image().save_png(out.path_join(id+".png"))
	check(err==OK,id)


func check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ",what)
		failures+=1


func touch(point: Vector2, pressed: bool, index:=0) -> void:
	var e := InputEventScreenTouch.new()
	e.index=index
	e.position=point
	e.pressed=pressed
	root.push_input(e,true)


func drag(point: Vector2, delta: Vector2, index:=0) -> void:
	var e := InputEventScreenDrag.new()
	e.position=point
	e.relative=delta
	e.index=index
	root.push_input(e,true)


func run() -> void:
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	ui=load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	await settle(7)
	var vertical: bool = ui.portrait
	await capture("phone" if vertical else "studio")
	var btn: Button=ui.column.get_child(1).get_child(1)
	var at := btn.get_global_rect().get_center()
	touch(at,true)
	touch(at,false)
	await settle()
	check(ui.page=="face","touch tab")
	if ui.page!="face":
		ui.open_page("face")
		await settle()
	var rect: Rect2=ui.sliders.jaw.get_global_rect()
	at=rect.get_center()
	var delta := Vector2(rect.size.x*.28,0)
	touch(at,true)
	drag(at+delta,delta)
	touch(at+delta,false)
	await settle()
	check(ui.actor.data.jaw>.2 and ui.yaw==0,"touch slider")
	await capture("mobile-face" if vertical else "face")
	var origin: Vector2 = ui.scroll.get_global_rect().get_center()-Vector2(158,0)
	touch(origin,true)
	for i in 8:
		drag(origin+Vector2(0,-18*(i+1)),Vector2(0,-18))
		await settle(1)
	touch(origin+Vector2(0,-144),false)
	check(ui.scroll.scroll_vertical>0,"touch scroll")
	at=ui.preview.size*.5
	touch(at,true)
	drag(at+Vector2(60,0),Vector2(60,0))
	touch(at+Vector2(180,0),true,1)
	drag(at+Vector2(204,0),Vector2(24,0),1)
	touch(at,false)
	touch(at,false,1)
	check(ui.zoom>1 and absf(ui.yaw)>.3,"orbit/pinch")
	ui.set_view(3)
	check(ui.yaw==0 and ui.zoom==1 and ui.focus==2,"reset camera")
	ui.open_page("hair")
	ui.pick("bangs","Sweep")
	ui.pick("base","632b41")
	ui.pick("highlight","bc4657")
	if vertical:
		ui.fold_panel()
		await capture("fold")
		ui.fold_panel()
	else:
		await capture("hair")
	ui.open_page("outfit")
	ui.outfit(true)
	await capture("mobile-look" if vertical else "look")
	ui.hide_controls()
	if not vertical:
		await capture("hidden")
	await settle()
	touch(at,true)
	touch(at,false)
	check(not ui.hidden_ui,"restore")
	print("UI failures ",failures)
	quit(1 if failures else 0)
