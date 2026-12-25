extends "res://scripts/main.gd"
## Opt-in playable scene. Keep main.tscn and its default identity system intact.
const Album = preload("res://naia/album.gd")
var avatar = preload("res://naia/avatar.tscn").instantiate()


func _ready() -> void:
	super()
	var album := Album.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("slot="):
			album.slot=clampi(arg.trim_prefix("slot=").to_int(),1,999)
	_player.add_child(avatar)
	avatar.apply_design(album.read_slot())
	avatar.set_closeup(false)
	avatar.position.y=.039
	sync_visual()


func _process(delta: float) -> void:
	super(delta)
	# Keep the island overview unchanged and bring the slot portrait closer.
	_camera_rig._camera.fov = lerpf(50., 38., _camera_rig.zoom_t)
	sync_visual()


func sync_visual() -> void:
	# Keep the existing tool and meal animation until Naia has grip poses.
	var action: bool=_player.is_working() or _player._meal_left>0
	_player._parts.root.visible=action
	avatar.visible=not action
	avatar.running=not action
	avatar.rotation.y=_player._facing
	var speed := Vector2(_player.velocity.x,_player.velocity.z).length()
	avatar.pose="Jalan" if speed>.22 else "Idle"
