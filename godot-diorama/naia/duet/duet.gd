extends Node3D
signal finished
const Partner = preload("res://naia/duet/partner.gd")
const AVATAR = preload("res://naia/avatar.tscn")
const PHASES := ["Rayu","Gesek","Reda"]
const SHOTS := ["Penuh","Dekat","Wajah","Sisi"]
const POSES := ["Peluk","Rangkul","Tatap","Sangga"]
const TURN_SECONDS := 1.65
var pose_index := 0
var turn := 1.
var start := Vector3.ZERO
var support := 0.
var meet := 0.
var blend := 0.
var shot := 0
var adjusted := false
var hud := preload("res://naia/duet/hud.gd").new()
var pair: Array[Partner] = []
var phase := 0
var tempo := 1.
var paused := false
var pace := 1.
var intensity := 0.
var rest_weight := 0.
var beat := 0.
var time := 0.
var drive := 0.
var ease := 0.
var yaw := 0.
var pitch := .095
var zoom := 1.
var focus := .86
@onready var camera: Camera3D = $Camera


func _ready() -> void:
	get_window().content_scale_size = Vector2i(360,360)
	for behind in [false,true]:
		var actor := AVATAR.instantiate()
		add_child(actor)
		pair.append(Partner.new(actor,behind))
	add_child(hud)
	perform()


func _process(delta: float) -> void:
	if paused:
		return
	time += delta
	if turn<1.:
		advance_pose(delta)
	pace = move_toward(pace,tempo,delta*2.)
	intensity = move_toward(intensity,1. if phase==1 else 0.,delta*1.35)
	rest_weight = move_toward(rest_weight,1. if phase==2 else 0.,delta*1.35)
	drive = smoothstep(0.,1.,intensity)*minf(.41+.37*pace,1.)
	ease = smoothstep(0.,1.,rest_weight)
	beat += delta*pace*(1.86+1.98*drive-.78*ease)
	perform()


func advance_pose(delta: float) -> void:
	# Overlap the side step, turn and dip. Reverse the order when
	# unwinding, even if another pose was picked halfway through.
	var target := Vector3(float(pose_index>=1),float(pose_index>=2),float(pose_index>=3))
	var travel := (target-start).abs()
	var end := 1.+.60*maxf(0.,travel.x+travel.y+travel.z-1.)
	turn = move_toward(turn,1.,delta/(TURN_SECONDS*end))
	var cursor := turn*end
	var slide := .67*travel.x
	var pivot := .67*travel.y
	var dip := .67*travel.z
	blend = lerpf(start.x,target.x,smoothstep(pivot+dip if pose_index==0 else 0.,
			end-pivot-dip if pose_index>=1 else end,cursor))
	meet = lerpf(start.y,target.y,smoothstep(slide if pose_index>=2 else dip,
			end-dip if pose_index>=2 else end-slide,cursor))
	support = lerpf(start.z,target.z,smoothstep(slide+pivot if pose_index==3 else 0.,
			end-slide-pivot if pose_index<3 else end,cursor))


func perform() -> void:
	var gap := .225 + .012*(1.-drive) + .010*ease + .009*cos(beat)
	for partner in pair:
		if partner.actor.data.clothing == "full":
			gap += .019
	for partner in pair:
		partner.pose(beat,time,drive,ease,gap,blend,meet,support)
	for partner in pair:
		partner.arms(pair,beat,drive,ease,blend,meet,support)
	frame()


func switch_pose(index := -1) -> void:
	if index==pose_index:
		return
	start = Vector3(blend,meet,support)
	turn = 0.
	pose_index = (pose_index+1)%POSES.size() if index<0 else index
	paused = false


func choose(index: int) -> void:
	phase = index
	paused = false


func speed(amount: float) -> void:
	tempo = clampf(tempo+amount,.5,2.) if amount else 1.


func change(index: int) -> void:
	var partner := pair[index]
	var design := partner.actor.data.duplicate()
	var states := partner.actor.Design.CLOTHING.keys()
	design.clothing = states[(states.find(design.clothing)+1)%states.size()]
	partner.actor.apply_design(design)
	partner.rig.reset_bone_poses()
	perform()


func toggle_pause() -> void:
	paused = not paused


func angle(index := -1) -> void:
	shot = (shot+1)%SHOTS.size() if index<0 else index
	adjusted = false
	yaw = 0.
	pitch = [.095,.105,.02,.09][shot]
	zoom = [1.,1.45,1.96,1.][shot]
	focus = [.86,1.17,1.37,.86][shot]
	frame()


func orbit(motion: Vector2) -> void:
	adjusted = true
	hud.update_hint()
	yaw -= motion.x*.012
	pitch = clampf(pitch+motion.y*.008,-.38,.68)
	frame()


func magnify(factor: float) -> void:
	adjusted = true
	hud.update_hint()
	zoom = clampf(zoom*factor,.8,3.2)
	frame()


func frame() -> void:
	var area := hud.size
	var window := hud.stage
	camera.size = maxf(1.87/window.size.y,(1.15+.21*support)/window.size.x)*area.y/zoom
	var base := lerpf([.98,1.04,1.04,1.53][shot],[.06,.12,.04,.72][shot],blend)
	base = lerpf(base,[.03,.06,.01,.63][shot],meet)
	base = lerpf(base,[.05,.12,.07,.59][shot],support)
	camera.rotation = Vector3(-pitch,base+yaw,0)
	var offset := (area*.5-window.get_center())*camera.size/area.y
	var center := Vector3(.025*(1.-blend),focus,lerpf(-.10,.015,blend))
	center.x -= support*[.045,.10,.178,.038][shot]
	center.y -= support*[.045,.12,.133,.045][shot]
	# Keep a manual pinch anchored on the pair, even when starting from
	# a full-body view. Work in the rotated camera plane after orbit.
	if adjusted:
		var half := window.size*camera.size/(2.*area.y)
		var a := camera.basis.inverse()*(pair[0].joint("Head")-center)
		var b := camera.basis.inverse()*(pair[1].joint("Head")-center)
		var shift := Vector2.ZERO
		for axis in 2:
			var margin := .15 if axis==0 else .24
			var low := maxf(a[axis],b[axis])+margin-half[axis]
			var high := minf(a[axis],b[axis])-margin+half[axis]
			shift[axis] = clampf(0.,low,high) if low<=high else (low+high)*.5
		center += camera.basis*Vector3(shift.x,shift.y,0)
	camera.position = center+camera.basis*Vector3(offset.x,-offset.y,4.)
