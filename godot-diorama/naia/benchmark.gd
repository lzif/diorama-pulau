extends SceneTree
## Wall time through frame_post_draw. Use a real rendering context without vsync.
var ui
const WARMUP := 24
const COUNT := 90


func _initialize() -> void:
	run.call_deferred()


func sample(title: String, slide:=false) -> void:
	var values := PackedFloat64Array()
	var total := 0.
	var start := Time.get_ticks_usec()
	if slide:
		ui.begin_drag()
	for i in WARMUP+COUNT:
		if slide:
			ui.sliders.jaw.value=round(85.*sin(i*.137))
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i>=WARMUP:
			var ms := (now-start)*.001
			values.append(ms)
			total+=ms
		start=now
	if slide:
		ui.end_drag()
	values.sort()
	var view: Viewport = ui.get_node("Preview/View")
	var count := view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	var calls := view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("%s fps=%.2f mean_ms=%.2f p95_ms=%.2f view_primitives=%d view_calls=%d static_MiB=%.1f"%
		[title,COUNT*1000./total,total/COUNT,values[ceili(COUNT*.95)-1],count,calls,OS.get_static_memory_usage()/1048576.])


func run() -> void:
	ui=load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	ui.change({})
	for i in 4:
		await RenderingServer.frame_post_draw
	print("screen=",root.size," preview=",ui.preview.size," warmup=",WARMUP," samples=",COUNT)
	var triangles:=0
	var surfaces:=0
	var morphs:=0
	var lods:=0
	for part in ui.actor.rig.get_children():
		if not part is MeshInstance3D or not part.visible:
			continue
		morphs+=part.mesh.get_blend_shape_count()
		for surface in part.mesh.get("_surfaces"):
			surfaces+=1
			triangles+=int(surface.index_count/3.)
			if surface.has("lods") and not surface.lods.is_empty():
				lods+=1
	print("visible_base_triangles=",triangles," surfaces=",surfaces," with_lods=",lods," shape_keys=",morphs)
	await sample("editor")
	ui.open_page("face")
	await sample("face")
	await sample("slider",true)
	ui.open_page("body")
	ui.change({})
	ui.world_toggle()
	await sample("plaza")
	ui.world_toggle()
	await process_frame
	quit()
