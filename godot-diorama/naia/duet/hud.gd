extends Control

const INK := Color("302238")
const CREAM := Color("fff1da")
const ROSE := Color("ffb396")
const TEAL := Color("9fe6d4")
const PLUM := Color("49354f")
var scene
var buttons := {}
var bar := Control.new()
var header := Control.new()
var footer := ColorRect.new()
var hint: Label
var touches := {}
var mouse_drag := false
var stage: Rect2


func style(color: Color, radius := 13) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(radius)
	box.bg_color = color
	return box


func button(id: String, title: String, action: Callable, parent: Control, rect: Rect2) -> void:
	var b := Button.new()
	parent.add_child(b)
	buttons[id] = b
	b.name = id
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",23 if id in ["slower","faster"] else 14)
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,style(ROSE if state=="pressed" else PLUM))
	b.add_theme_stylebox_override("disabled",style(Color("37293f")))
	b.add_theme_color_override("font_disabled_color",Color("967f92"))
	b.add_theme_color_override("font_color",CREAM)
	b.add_theme_color_override("font_hover_color",CREAM)
	b.add_theme_color_override("font_pressed_color",INK)
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(action)
	b.pressed.connect(refresh)


func _ready() -> void:
	scene = get_parent()
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(footer)
	footer.color = Color("251a30")
	add_child(header)
	add_child(bar)
	header.size = Vector2(344,102)
	bar.size = Vector2(344,166)
	button("exit","‹ Keluar",scene.finished.emit,header,Rect2(0,0,68,48))
	for i in scene.SHOTS.size():
		button("angle%d"%i,scene.SHOTS[i],scene.angle.bind(i),header,Rect2(74+i*69,0,63,48))
	for i in scene.POSES.size():
		button("pose%d"%i,scene.POSES[i],scene.switch_pose.bind(i),header,Rect2(i*87,54,83,48))
	for i in scene.PHASES.size():
		button("phase%d"%i,scene.PHASES[i],scene.choose.bind(i),bar,Rect2(116*i,0,112,50))
	button("slower","−",scene.speed.bind(-.25),bar,Rect2(0,56,56,48))
	button("tempo","",scene.speed.bind(0.),bar,Rect2(60,56,118,48))
	button("faster","+",scene.speed.bind(.25),bar,Rect2(182,56,56,48))
	button("pause","",scene.toggle_pause,bar,Rect2(244,56,100,48))
	for i in 2:
		button("dress%d"%i,"",scene.change.bind(i),bar,Rect2(i*175,110,169,56))
	hint = Label.new()
	add_child(hint)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",13)
	hint.add_theme_color_override("font_color",CREAM)
	hint.add_theme_constant_override("outline_size",5)
	hint.add_theme_color_override("font_outline_color",INK)
	hint.size = Vector2(344,24)
	refresh()
	get_viewport().size_changed.connect(layout)
	layout()


func layout() -> void:
	size = get_viewport_rect().size
	var portrait := size.x <= size.y or size.x < 540.
	var left := (size.x-344.)*.5 if portrait else size.x-352.
	header.position = Vector2(left,10. if portrait else (size.y-310.)*.5)
	bar.position = Vector2(left,size.y-178. if portrait else header.position.y+144.)
	hint.position = bar.position-Vector2(0,29)
	if portrait:
		stage = Rect2(0,118,size.x,size.y-326.)
		footer.position = Vector2(0,stage.end.y)
		footer.size = Vector2(size.x,208)
	else:
		stage = Rect2(0,0,size.x-360.,size.y)
		footer.position = Vector2(stage.end.x,0)
		footer.size = Vector2(360,size.y)
	scene.frame()


func mark(b: Button, active: bool, accent: Color) -> void:
	var box := style(accent if active else PLUM)
	for state in ["normal","hover"]:
		b.add_theme_stylebox_override(state,box)
		b.add_theme_color_override("font_color" if state=="normal" else "font_hover_color",INK if active else CREAM)


func update_hint() -> void:
	if scene.adjusted:
		hint.text = "Ketuk %s untuk memulihkan sudut"%scene.SHOTS[scene.shot]
	elif scene.tempo!=1.:
		hint.text = "Ketuk angka tempo untuk kembali ke 1×"
	else:
		hint.text = "Seret untuk putar  ·  Cubit untuk zum"


func refresh() -> void:
	update_hint()
	for i in scene.SHOTS.size():
		mark(buttons["angle%d"%i],i==scene.shot,TEAL)
	for i in scene.POSES.size():
		mark(buttons["pose%d"%i],i==scene.pose_index,ROSE)
	for i in scene.PHASES.size():
		mark(buttons["phase%d"%i],i==scene.phase,ROSE)
	buttons.tempo.text = "Tempo  %s×"%str(scene.tempo).replace(".",",")
	buttons.slower.disabled = scene.tempo<=.5
	buttons.faster.disabled = scene.tempo>=2.
	buttons.pause.text = "Lanjut" if scene.paused else "Jeda"
	mark(buttons.pause,scene.paused,TEAL)
	for i in 2:
		var actor = scene.pair[i].actor
		var b: Button = buttons["dress%d"%i]
		b.text = ("Naia" if i==0 else "Kirana")+"  ›\n"+actor.Design.CLOTHING[actor.data.clothing]
		mark(b,actor.data.clothing!="full",TEAL if actor.data.clothing=="underwear" else ROSE)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var point: Vector2 = event.position
		if event.pressed:
			if stage.has_point(point):
				touches[event.index] = point
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		var old: Vector2 = touches[event.index]
		var point: Vector2 = event.position
		touches[event.index] = point
		if touches.size()==1:
			scene.orbit(point-old)
		elif touches.size()==2:
			var other: Vector2 = touches.values()[1 if touches.keys()[0]==event.index else 0]
			scene.magnify(point.distance_to(other)/maxf(8.,old.distance_to(other)))
	elif event is InputEventMouseButton:
		var inside := stage.has_point(event.position)
		if event.button_index==MOUSE_BUTTON_LEFT:
			mouse_drag = event.pressed and inside
		elif event.pressed and inside and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			scene.magnify(1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.1)
	elif event is InputEventMouseMotion and mouse_drag:
		scene.orbit(event.relative)
