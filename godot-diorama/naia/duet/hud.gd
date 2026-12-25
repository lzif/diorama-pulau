extends Control

const INK := Color("302238")
const CREAM := Color("fff1da")
const ROSE := Color("ffb396")
const TEAL := Color("9fe6d4")
var scene
var buttons := {}
var bar: Panel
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
	b.add_theme_font_size_override("font_size",14)
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,style(ROSE if state=="pressed" else Color("47344d")))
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
	bar = Panel.new()
	add_child(bar)
	bar.add_theme_stylebox_override("panel",style(Color("251a30f7"),19))
	bar.size = Vector2(344,184)
	for i in scene.PHASES.size():
		button("phase%d"%i,scene.PHASES[i],scene.choose.bind(i),bar,Rect2(10+110*i,10,104,48))
	button("slower","−",scene.speed.bind(-.25),bar,Rect2(10,64,52,48))
	button("tempo","",scene.speed.bind(0.),bar,Rect2(68,64,114,48))
	button("faster","+",scene.speed.bind(.25),bar,Rect2(188,64,52,48))
	button("pause","",scene.toggle_pause,bar,Rect2(246,64,88,48))
	for i in 2:
		button("dress%d"%i,"",scene.change.bind(i),bar,Rect2(10+i*165,118,159,56))
	button("exit","‹  Keluar",scene.finished.emit,self,Rect2(0,0,88,48))
	button("pose","",scene.switch_pose,self,Rect2(0,0,100,48))
	button("angle","",scene.angle,self,Rect2(0,0,128,48))
	hint = Label.new()
	add_child(hint)
	hint.text = "Seret untuk memutar  ·  Cubit untuk zum"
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
	var area := get_viewport_rect().size
	var portrait := area.x <= area.y or area.x < 540.
	size = area
	bar.position = Vector2((size.x-344.)*.5,size.y-196.) if portrait else Vector2(size.x-352.,100.)
	buttons.exit.position = Vector2(12,12)
	buttons.pose.position = Vector2(size.x*.5-70.,12) if portrait else Vector2(size.x-250.,12)
	buttons.angle.position = Vector2(size.x-140.,12)
	hint.position = bar.position - Vector2(0,28) if portrait else bar.position+Vector2(0,190)
	stage = Rect2(0,64,size.x,size.y-292.) if portrait else Rect2(0,0,size.x-360.,size.y)
	footer.visible = portrait
	footer.position = Vector2(0,bar.position.y-30)
	footer.size = Vector2(size.x,226)
	scene.frame()


func refresh() -> void:
	for i in scene.PHASES.size():
		var b: Button = buttons["phase%d"%i]
		var active: bool = i==scene.phase
		for state in ["normal","hover"]:
			b.add_theme_stylebox_override(state,style(ROSE if active else Color("47344d")))
			b.add_theme_color_override("font_color" if state=="normal" else "font_hover_color",INK if active else CREAM)
	buttons.tempo.text = "Tempo  %s×"%str(scene.tempo).replace(".",",")
	buttons.pause.text = "Lanjut" if scene.paused else "Jeda"
	buttons.pose.text = scene.POSES[scene.pose_index]+"  ›"
	buttons.angle.text = "Sudut  ·  "+scene.SHOTS[scene.shot]
	for i in 2:
		var actor = scene.pair[i].actor
		var b: Button = buttons["dress%d"%i]
		b.text = ("Naia" if i==0 else "Kirana")+"  ›\n"+actor.Design.CLOTHING[actor.data.clothing]
		b.add_theme_color_override("font_color",TEAL)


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
