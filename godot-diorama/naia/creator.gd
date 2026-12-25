extends Control

const Design = preload("res://naia/design.gd")
const TABS := {"preset":"Gaya","face":"Wajah","body":"Tubuh","hair":"Rambut","outfit":"Busana","pose":"Pose"}
const NAMES := {"Fringe":"Tirai","Sweep":"Samping","Waves":"Ikal","Bob":"Bob","Knot":"Cepol",
	"Blouse":"Kemeja","Knit":"Rajut","Wrap":"Lilit","Flare":"Lipit","Loafers":"Loafer",
	"Boots":"Bot","Cuff":"Gelang","Watch":"Jam",
	"Wave":"Sapu","Split":"Belah","Indigo":"Bob teal","Short":"Pendek",
	"Compass":"Kompas","Sail":"Layar","Tide":"Ombak","Mini":"Mini",
	"Laced":"Tali","Ankle":"Bot pendek","Drop":"Tetes","Stud":"Giwang"}
const INK := Color("502e37")
const ROSE := Color("9e4051")
const MILK := Color("fff7ed")
const CLAY := Color("f1ded4")
const PALETTE := ["fff4e9","f4c589","db9165","bc4657","632b41","362639","81789e","7ed4ff","246075","458375"]
const VIEWS := ["Wajah","Setengah","Penuh","Reset"]
@onready var actor = $Preview/View/Studio/Naia
@onready var camera: Camera3D = $Preview/View/Studio/Camera
@onready var panel: PanelContainer = $Sheet
@onready var column: VBoxContainer = $Sheet/Column
@onready var tools: HBoxContainer = $Tools
@onready var preview: SubViewportContainer = $Preview
@onready var toggle: Button = $Toggle
var book := preload("res://naia/album.gd").new()
var plaza
var studio_env: Environment
var notice := ""
var slot_label: Label
var page := "preset"
var focus := 2
var folded := false
var hidden_ui := false
var zoom := 1.
var pitch := 0.
var yaw := 0.
var portrait := false
var scroll: ScrollContainer
var items: VBoxContainer
var sliders := {}
var touches := {}
var tracking: HSlider
var finger := -1
var press_at := Vector2.ZERO
var moved := false
var mouse_drag := false
var current := "Naia"
var drafts := {}


func box(color: Color, radius := 14, margin := 9) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(margin)
	return b


func _ready() -> void:
	actor.studio_pose=true
	var skin := Theme.new()
	skin.default_font_size = 19
	skin.set_color("font_color","Label",INK)
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var active: bool = state in ["pressed","hover_pressed"]
		skin.set_color("font_"+state+"_color","Button", MILK if active else INK)
		skin.set_stylebox(state,"Button",box(ROSE if active else (Color("f7c8b7") if state=="hover" else CLAY)))
	skin.set_color("font_color","Button",INK)
	skin.set_constant("separation","HBoxContainer",8)
	skin.set_constant("separation","VBoxContainer",12)
	skin.set_stylebox("panel","PanelContainer",box(MILK,0,20))
	skin.set_stylebox("slider","HSlider",box(Color("ead1c6"),4,4))
	for state in ["grabber_area","grabber_area_highlight"]:
		skin.set_stylebox(state,"HSlider",box(ROSE,4,4))
	var knob := GradientTexture2D.new()
	knob.width=30
	knob.height=30
	knob.fill=GradientTexture2D.FILL_RADIAL
	knob.fill_from=Vector2(.5,.5)
	knob.fill_to=Vector2(1,.5)
	knob.gradient=Gradient.new()
	knob.gradient.offsets=PackedFloat32Array([0,.57,.61,.9,.97])
	knob.gradient.colors=PackedColorArray([MILK,MILK,ROSE,ROSE,Color.TRANSPARENT])
	skin.set_icon("grabber","HSlider",knob)
	skin.set_icon("grabber_highlight","HSlider",knob)
	theme=skin
	$Preview/View/Studio/WorldEnvironment.environment.background_mode=Environment.BG_CANVAS
	$Preview/View/Studio/WorldEnvironment.environment.background_canvas_max_layer=-1
	toggle.custom_minimum_size = Vector2(154,54)
	toggle.pressed.connect(hide_controls)
	for i in VIEWS.size():
		button(tools,VIEWS[i],set_view.bind(i),i==focus)
	get_window().size_changed.connect(layout)
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	studio_env=$Preview/View/Studio/WorldEnvironment.environment
	var stored := book.resume()
	if not stored.is_empty():
		apply_preview(stored)
	layout()


func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func label(parent: Control, title: String, font_size := 19) -> Label:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size",font_size)
	parent.add_child(l)
	return l


func button(parent: Control, title: String, action: Callable, active := false) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.text = title
	b.focus_mode=Control.FOCUS_NONE
	b.custom_minimum_size=Vector2(74,53)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	if active:
		b.add_theme_stylebox_override("normal",box(ROSE))
		b.add_theme_color_override("font_color",MILK)
	return b


func row(parent: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	return h


func layout() -> void:
	var span := get_window().size
	portrait = span.x<span.y
	var base := Vector2i(720,1280) if portrait else Vector2i(1280,720)
	if get_window().content_scale_size!=base:
		get_window().content_scale_size=base
		layout.call_deferred()
		return
	var area := get_viewport_rect().size
	var extent := 0.0 if hidden_ui else (86.0 if folded else minf(area.y*.46,734.0))
	var side := minf(area.x*.425,544.0)
	panel.visible=not hidden_ui
	tools.visible=not hidden_ui
	toggle.visible=not hidden_ui
	toggle.position=Vector2(20,18)
	if portrait:
		panel.position=Vector2(0,area.y-extent)
		panel.size=Vector2(area.x,extent)
		preview.size=Vector2(area.x,area.y-extent)
	else:
		panel.position=Vector2(area.x-side,0)
		panel.size=Vector2(side,area.y)
		preview.size=Vector2(area.x if hidden_ui else area.x-side,area.y)
	tools.size=Vector2(minf(preview.size.x-32,490),56)
	tools.position=Vector2((preview.size.x-tools.size.x)*.5,preview.size.y-74)
	rebuild()
	frame()


func rebuild(keep_scroll := false) -> void:
	var old := scroll.scroll_vertical if keep_scroll and is_instance_valid(scroll) else 0
	clear(column)
	sliders.clear()
	var head := row(column)
	var character := Design.character(actor.data)
	var heading := label(head,character+("   /   Plaza" if plaza else "   /   Studio"),25 if actor.using_kirana else 27)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if portrait:
		var fold := button(head,"Buka" if folded else "Lipat",fold_panel)
		fold.size_flags_horizontal=Control.SIZE_SHRINK_END
		if folded:
			return
	var history := row(head)
	history.size_flags_horizontal=Control.SIZE_SHRINK_END
	button(history,"Urung",recall.bind(false)).disabled=book.undo_stack.is_empty()
	button(history,"Ulang",recall.bind(true)).disabled=book.redo_stack.is_empty()
	button(history,"Studio" if plaza else "Plaza",world_toggle)
	var tabs := row(column)
	for id in TABS:
		var tab := button(tabs,TABS[id],open_page.bind(id),page==id)
		tab.custom_minimum_size.x=58
		tab.add_theme_font_size_override("font_size",18)
	scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	items=VBoxContainer.new()
	items.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(items)
	if page=="pose":
		label(items,"Ekspresi")
		var face := row(items)
		for option in ["Auto","Netral","Senyum","Kaget","Kedip"]:
			button(face,option,act.bind(option,true),actor.expression==option)
		label(items,"Gerak")
		var motion := row(items)
		for option in ["Idle","Jalan","Angkat"]:
			button(motion,"Angkat lengan" if option=="Angkat" else option,act.bind(option,false),actor.pose==option)
	elif page=="preset":
		var files := row(items)
		button(files,"Simpan",save_design.bind(false))
		button(files,"Duplikat",save_design.bind(true))
		button(files,"Muat",load_design)
		var select := row(items)
		button(select,"‹",step_slot.bind(-1))
		slot_label=label(select,"")
		slot_label.custom_minimum_size.x=248
		slot_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button(select,"›",step_slot.bind(1))
		status()
		label(items,"Pilih karakter",21)
		choices("preset",Design.PRESETS.keys(),current)
		label(items,"Paduan busana",21)
		var looks := row(items)
		button(looks,"Teluk",outfit.bind(false))
		button(looks,"Senja",outfit.bind(true))
		button(items,"Acak kategori terbuka",randomize_design)
		label(items,"Kunci saat diacak")
		var locks := row(items)
		for group in Design.GROUPS:
			button(locks,TABS[group],lock_group.bind(group),book.locked.get(group,false))
	else:
		if page=="outfit" and Design.has_body(actor.data):
			label(items,"Pakaian",21)
			var states := row(items)
			for state in Design.CLOTHING:
				var active: bool = actor.data.clothing==state
				var choice := button(states,Design.CLOTHING[state],pick.bind("clothing",state),active)
				choice.toggle_mode=true
				choice.set_pressed_no_signal(active)
			if actor.data.clothing!="full":
				return
		var options := row(items)
		button(options,"Reset "+TABS[page],reset_group)
		var locked: bool = book.locked.get(page,false)
		button(options,"Terkunci" if locked else "Kunci saat acak",lock_group.bind(page),locked)
		var options_for_model := Design.choices_for(actor.data)
		for id in Design.GROUPS[page]:
			var title: String=Design.GROUPS[page][id]
			if options_for_model.has(id):
				label(items,title)
				choices(id,options_for_model[id],actor.data[id])
			elif Design.COLORS.has(id):
				swatches(id,title)
			else:
				slider(id,title)
	scroll.set_deferred("scroll_vertical",old)
	layout_size.call_deferred()


func layout_size() -> void:
	if portrait:
		panel.size.y=get_viewport_rect().size.y-panel.position.y
	else:
		panel.size.x=get_viewport_rect().size.x-panel.position.x


func choices(id: String, options: Array, active: String) -> void:
	var line := row(items)
	for option in options:
		var b := button(line,NAMES.get(option,option),pick.bind(id,option),option==active)
		b.icon=load("res://naia/thumbs/"+option+".png")
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		b.expand_icon=true
		b.custom_minimum_size.y=150 if id=="preset" else 122


func swatches(id: String, title: String) -> void:
	label(items,title+"   #"+actor.data[id].to_upper())
	var grid := GridContainer.new()
	grid.columns=6
	items.add_child(grid)
	var colors: Array = [Design.colors_for(actor.data)[id]]
	for shade in PALETTE+[actor.data[id]]:
		if not colors.has(shade):
			colors.append(shade)
	for shade in colors:
		var b := button(grid,"",pick.bind(id,shade))
		b.custom_minimum_size=Vector2(55,52)
		var paint := box(Color(shade),18,2)
		paint.set_border_width_all(5 if actor.data[id]==shade else 1)
		paint.border_color=ROSE if actor.data[id]==shade else Color("dbbfae")
		b.add_theme_stylebox_override("normal",paint)


func slider(id: String, title: String) -> void:
	var line := row(items)
	label(line,title).custom_minimum_size.x=143
	var track := HSlider.new()
	line.add_child(track)
	sliders[id]=track
	track.custom_minimum_size=Vector2(100,56)
	track.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	track.min_value=-100
	track.max_value=100
	track.step=1
	track.scrollable=false
	track.value=round(actor.data[id]*100)
	var number := label(line,str(int(track.value)))
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	number.custom_minimum_size.x=52
	var pad := Control.new()
	pad.custom_minimum_size.x=8
	line.add_child(pad)
	track.drag_started.connect(begin_drag)
	track.drag_ended.connect(func(_changed): end_drag())
	track.value_changed.connect(func(value):
		number.text=str(int(value))
		var next: Dictionary = actor.data.duplicate()
		next[id]=value*.01
		change(next,false)
	)


func pick(id: String, option: String) -> void:
	if id=="preset":
		if option==current:
			var reset: Dictionary = Design.PRESETS[option].duplicate()
			reset.clothing = actor.data.clothing
			change(reset)
		else:
			change(drafts[option] if drafts.has(option) else book.preset(option))
	else:
		var next: Dictionary = actor.data.duplicate()
		next[id]=option
		change(next)


func outfit(sunset: bool) -> void:
	var next: Dictionary = actor.data.duplicate()
	var look := Design.defaults(actor.data,sunset)
	next.clothing="full"
	for id in Design.GROUPS.outfit:
		next[id]=look[id]
	change(next)


func change(next: Dictionary, refresh := true) -> void:
	var clean := Design.clean(next)
	if clean!=actor.data:
		book.remember(actor.data)
	apply_preview(clean)
	if not refresh:
		sync_history()
	if refresh:
		rebuild(true)


func act(option: String, facial: bool) -> void:
	for model in [actor,plaza.actor if plaza else null]:
		if not model:
			continue
		if facial:
			model.expression=option
		else:
			model.pose=option
		model.animate(model.elapsed)
	set_view(0 if facial else 2)
	rebuild(true)


func begin_drag() -> void:
	book.begin(actor.data)


func end_drag() -> void:
	book.finish(actor.data)
	sync_history()


func sync_history() -> void:
	var head := column.get_child(0)
	var history := head.get_child(-1)
	if history is HBoxContainer:
		history.get_child(0).disabled=book.undo_stack.is_empty()
		history.get_child(1).disabled=book.redo_stack.is_empty()


func apply_preview(next: Dictionary) -> void:
	actor.apply_design(next)
	if plaza:
		plaza.actor.apply_design(actor.data)
	current=Design.character(actor.data)
	drafts[current]=actor.data.duplicate()
	notice=""
	frame()


func recall(redo: bool) -> void:
	apply_preview(book.history(actor.data,redo))
	rebuild(true)


func reset_group() -> void:
	change(book.reset(actor.data,page))


func lock_group(group: String) -> void:
	book.locked[group]=not book.locked.get(group,false)
	rebuild(true)


func randomize_design() -> void:
	change(book.shuffle(actor.data,PALETTE))


func status() -> void:
	if is_instance_valid(slot_label):
		slot_label.text="Slot %03d   %s"%[book.slot,notice]


func step_slot(increment: int) -> void:
	book.slot=wrapi(book.slot+increment,1,book.last_slot()+1)
	notice=""
	status()


func save_design(copy: bool) -> void:
	var err := book.save(actor.data,copy)
	notice=("Tersalin" if copy else "Tersimpan") if err==OK else "Gagal disimpan"
	if err==OK and book.select(actor.data)!=OK:
		notice="Slot tak diingat"
	status()


func load_design() -> void:
	var stored := book.read_slot()
	if stored.is_empty():
		notice="Tidak tersedia"
	else:
		change(stored)
		notice="Dimuat" if book.select(stored)==OK else "Slot tak diingat"
	status()


func world_toggle() -> void:
	var stage := $Preview/View/Studio
	if not plaza:
		stage.hide()
		stage.get_node("WorldEnvironment").environment=null
		$Preview/View/Backdrop.hide()
		plaza=preload("res://naia/plaza_view.tscn").instantiate()
		$Preview/View.add_child(plaza)
		plaza.actor.apply_design(actor.data)
		plaza.actor.pose=actor.pose
		plaza.actor.expression=actor.expression
		actor.running=false
		camera=plaza.get_node("Camera")
	else:
		$Preview/View.remove_child(plaza)
		plaza.queue_free()
		plaza=null
		actor.running=true
		stage.get_node("WorldEnvironment").environment=studio_env
		stage.show()
		$Preview/View/Backdrop.show()
		camera=stage.get_node("Camera")
	camera.current=true
	frame()
	rebuild(true)


func open_page(id: String) -> void:
	page=id
	if id in ["hair","face"]:
		set_view(0)
	elif id in ["body","outfit","preset"]:
		set_view(2)
	rebuild()


func fold_panel() -> void:
	folded=not folded
	layout()


func hide_controls() -> void:
	hidden_ui=not hidden_ui
	layout()


func set_view(index: int) -> void:
	focus=index if index!=3 else 2
	zoom=1.
	yaw=0.
	pitch=0.
	for i in tools.get_child_count():
		var b: Button = tools.get_child(i)
		b.add_theme_stylebox_override("normal",box(ROSE if i==focus else MILK))
		b.add_theme_color_override("font_color",MILK if i==focus else INK)
	frame()


func frame() -> void:
	var model = plaza.actor if plaza else actor
	model.set_closeup(focus!=2 or zoom>1.3)
	var eye: float = actor.eye_height()
	# Keep a fixed ruler while editing proportions. Otherwise automatic framing
	# cancels the entire height slider in the empty studio.
	if page=="body" and focus==2 and Design.has_body(actor.data):
		eye = 1.59
	var height: float = [.62,1.10,eye*(1.26 if hidden_ui else 1.373)][focus]/zoom
	var target: float = [eye-.075,eye-.286,eye*(.555 if hidden_ui else .484)][focus]
	var distance := height/(2.*tan(deg_to_rad(camera.fov*.5)))
	var center := Vector3(0,target,0)
	var azimuth := yaw
	if focus==2 and not plaza and Design.has_body(actor.data):
		azimuth+=.43
	if plaza and focus==2:
		pitch=clampf(pitch,-.38,.24)
	if plaza:
		center+=plaza.origin
		azimuth+=plaza.YAW
	camera.position=center+Vector3(0,0,distance).rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,azimuth)
	camera.look_at(center)
	$Preview/View/Backdrop/Paper.material.set_shader_parameter("ground",.438 if hidden_ui else .352)
	$Preview/View/Backdrop/Paper.material.set_shader_parameter("floor_visible",focus==2 and is_equal_approx(zoom,1.) and absf(pitch)<.02)


func orbit(movement: Vector2) -> void:
	yaw-=movement.x*.009
	pitch=clampf(pitch+movement.y*.006,-.43,.43)
	frame()


func magnify(factor: float) -> void:
	zoom=clampf(zoom*factor,.62,1.55 if focus==0 else 2.35)
	frame()


func on_preview(point: Vector2) -> bool:
	return preview.get_rect().has_point(point) and not (toggle.visible and toggle.get_rect().has_point(point)) and not (tools.visible and tools.get_rect().has_point(point))


func slide_at(point: Vector2) -> void:
	var bounds := tracking.get_global_rect()
	var k := (point.x-bounds.position.x-15.)/maxf(1,bounds.size.x-30.)
	tracking.value=lerpf(tracking.min_value,tracking.max_value,clampf(k,0,1))


func _input(event: InputEvent) -> void:
	# Touch sliders must work with mouse emulation disabled in project.godot.
	if event is InputEventScreenTouch and event.pressed and finger==-1 and panel.visible and not (portrait and folded) and scroll.get_global_rect().has_point(event.position):
		for track in sliders.values():
			if track.get_global_rect().has_point(event.position):
				begin_drag()
				tracking=track
				finger=event.index
				press_at=event.position
				moved=false
				get_viewport().set_input_as_handled()
				return
	if (event is InputEventScreenDrag or event is InputEventScreenTouch) and event.index==finger:
		if event is InputEventScreenDrag:
			var motion: Vector2=event.position-press_at
			if not moved and absf(motion.y)>maxf(9,absf(motion.x)):
				tracking=null
			if is_instance_valid(tracking):
				moved=true
				slide_at(event.position)
			else:
				scroll.scroll_vertical-=int(event.relative.y)
		elif not event.pressed:
			if is_instance_valid(tracking):
				slide_at(event.position)
			end_drag()
			finger=-1
			tracking=null
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and on_preview(event.position):
			press_at=event.position
			moved=not touches.is_empty()
			touches[event.index]=event.position
		elif not event.pressed:
			if hidden_ui and touches.has(event.index) and not moved:
				hide_controls()
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		moved=true
		var old: Vector2=touches[event.index]
		touches[event.index]=event.position
		if touches.size()==1:
			orbit(event.position-old)
		elif touches.size()==2:
			var other: Vector2=touches.values()[0] if touches.keys()[1]==event.index else touches.values()[1]
			magnify(event.position.distance_to(other)/maxf(8,old.distance_to(other)))
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				press_at=event.position
			elif hidden_ui and mouse_drag and press_at.distance_to(event.position)<5.:
				hide_controls()
			mouse_drag=event.pressed and on_preview(event.position)
		elif event.pressed and on_preview(event.position):
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				magnify(1.09 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.09)
	elif event is InputEventMouseMotion and mouse_drag:
		orbit(event.relative)
	elif event is InputEventMagnifyGesture and on_preview(event.position):
		magnify(event.factor)
