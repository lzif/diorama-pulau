extends Node3D
signal finished
const Partner = preload("res://naia/duet/partner.gd")
const AVATAR = preload("res://naia/avatar.tscn")
const PHASES := ["Rayu","Gesek","Reda"]
const SHOTS := ["Penuh","Dekat","Wajah","Sisi"]
const POSES := ["Peluk","Rangkul"]
const TURN_SECONDS := 1.65
var pose_index := 0
var turn := 0.
var blend := 0.
var shot := 0
var hud := preload("res://naia/duet/hud.gd").new()
var pair: Array[Partner] = []
var phase := 0
var tempo := 1.
var paused := false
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
	turn = move_toward(turn,float(pose_index),delta/TURN_SECONDS)
	blend = smoothstep(0.,1.,turn)
	drive = move_toward(drive,clampf(.41+.37*tempo,0.,1.) if phase==1 else 0.,delta*1.35)
	ease = move_toward(ease,1. if phase==2 else 0.,delta*1.35)
	beat += delta*tempo*(1.86+1.98*drive-.78*ease)
	perform()


func perform() -> void:
	var gap := .238 + .017*(1.-drive) + .014*ease + .009*cos(beat)
	for partner in pair:
		if partner.actor.data.clothing == "full":
			gap += .026
	for partner in pair:
		partner.pose(beat,time,drive,ease,gap,blend)
	for partner in pair:
		partner.arms(pair,beat,drive,ease,blend)
	frame()


func switch_pose() -> void:
	pose_index = 1-pose_index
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


func angle() -> void:
	shot = (shot+1)%SHOTS.size()
	yaw = 0.
	pitch = [.095,.105,.02,.09][shot]
	zoom = [1.,1.56,2.04,1.][shot]
	focus = [.86,1.17,1.43,.86][shot]
	frame()


func orbit(motion: Vector2) -> void:
	yaw -= motion.x*.012
	pitch = clampf(pitch+motion.y*.008,-.38,.68)
	frame()


func magnify(factor: float) -> void:
	zoom = clampf(zoom*factor,.8,3.2)
	frame()


func frame() -> void:
	var area := hud.size
	var window := hud.stage
	camera.size = maxf(1.87/window.size.y,1.15/window.size.x)*area.y/zoom
	var base := lerpf([.98,1.04,1.04,-1.46][shot],[.06,.12,.04,-.69][shot],blend)
	camera.rotation = Vector3(-pitch,base+yaw,0)
	var offset := (area*.5-window.get_center())*camera.size/area.y
	camera.position = Vector3(.025*(1.-blend),focus,lerpf(-.10,.015,blend))+camera.basis*Vector3(offset.x,-offset.y,4.)
