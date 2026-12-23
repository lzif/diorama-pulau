extends "res://naia/ui_review.gd"
## Reproducible Godot frame sequence, driven through the editor's own handlers.
const FPS := 16


func run() -> void:
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	ui=load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	if FileAccess.file_exists(ui.book.FILE%1):
		push_error("Run with a fresh XDG_DATA_HOME")
		quit(2)
		return
	ui.actor.running=false
	await settle()
	var saved: Dictionary
	for i in FPS*26:
		var t:=i/float(FPS)
		match i:
			0: ui.hide_controls()
			96:
				ui.hide_controls()
				ui.open_page("pose")
				ui.act("Netral",true)
			112: ui.act("Senyum",true)
			128: ui.act("Kaget",true)
			144: ui.act("Kedip",true)
			150: ui.act("Auto",true)
			160: ui.open_page("hair")
			168: ui.pick("bangs","Sweep")
			180: ui.pick("back","Bob")
			190:
				ui.pick("base","632b41")
				ui.pick("highlight","bc4657")
			204:
				ui.open_page("face")
				ui.begin_drag()
			236:
				ui.end_drag()
				ui.open_page("body")
				ui.begin_drag()
			264:
				ui.end_drag()
				ui.open_page("preset")
			272: ui.outfit(true)
			288:
				ui.open_page("pose")
				ui.act("Jalan",false)
			320: ui.act("Angkat",false)
			344:
				ui.act("Idle",false)
				ui.open_page("preset")
				ui.save_design(false)
				saved=ui.actor.data.duplicate()
			360: ui.pick("preset","Naia")
			376:
				ui.load_design()
				check(ui.actor.data==saved,"movie reload")
			392: ui.world_toggle()
		if i<96:
			ui.yaw=TAU*smoothstep(.18,5.83,t)
			ui.frame()
		if i>=204 and i<236:
			ui.sliders.jaw.value=round(91*smoothstep(204.,219.,i))
			ui.sliders.eyes.value=round(-76*smoothstep(219.,235.,i))
		if i>=236 and i<264:
			ui.sliders.height.value=round(52*smoothstep(236.,248.,i))
			ui.sliders.shoulders.value=round(72*smoothstep(248.,263.,i))
		ui.actor.animate(t)
		if ui.plaza:
			ui.plaza.actor.running=false
			ui.plaza.actor.animate(t)
		await settle(3 if i in [96,160,204,236,264,288,344,392] else 1)
		var image := root.get_texture().get_image()
		if image.save_png(out.path_join("%04d.png"%i))!=OK:
			quit(1)
			return
	print("DEMO frames=",FPS*26," failures=",failures)
	quit(1 if failures else 0)
