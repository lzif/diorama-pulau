extends Node3D
## Same plaza geometry and daylight as the game, independent of simulation saves.
const Builder = preload("res://scripts/world_builder.gd")
const Light = preload("res://scripts/daylight.gd")
const Album = preload("res://naia/album.gd")
const YAW := -.74
var light := Light.new()
var island := Builder.new()
var world: Dictionary
var origin: Vector3
@onready var actor = $Naia


func _ready() -> void:
	add_child(island)
	world=island.build()
	light.setup(self)
	light.apply(Light.PRESETS.pagi,world,1.,0.)
	origin=Vector3(-21,3.4,-7)+Vector3(-1.32,0,4.2).rotated(Vector3.UP,YAW)
	origin.y=island.world_data.height_at(origin.x,origin.z)+.071
	actor.position=origin
	actor.rotation.y=YAW-.233
	actor.apply_design(Album.new().read_slot())
	$Camera.position=origin+Vector3(0,1.04,2.43).rotated(Vector3.UP,YAW)
	$Camera.look_at(origin+Vector3.UP*.86)
