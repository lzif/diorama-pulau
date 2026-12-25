extends SceneTree
## Uses an isolated test directory containing the album fixture.
const Design=preload("res://naia/design.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if DirAccess.dir_exists_absolute(OS.get_user_data_dir()+"/saves") or args.is_empty():
		push_error("Run with a fresh test directory after album_review")
		quit(2)
		return
	var scene=load("res://naia/world.tscn").instantiate()
	root.add_child(scene)
	var dress: Dictionary=Design.PRESETS.Laras.duplicate()
	dress.merge(Design.SUNSET,true)
	dress.back="Bob"
	if args.has("kirana"):
		dress=Design.PRESETS.Kirana
	var ok: bool=scene.avatar.data==Design.clean(dress)
	for i in 6:
		await RenderingServer.frame_post_draw
	var player=scene._player
	var before: Vector3=player.position
	player.joystick_vector=Vector2.RIGHT
	player._physics_process(1./60.)
	scene.sync_visual()
	ok=ok and scene.avatar.pose=="Jalan" and scene.avatar.get_parent()==player and player.position.distance_to(before)>.01
	player.joystick_vector=Vector2.ZERO
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	scene._hud.hide()
	var yaw:=-.74
	var spot := Vector3(-21,3.4,-7)+Vector3(-1.32,0,4.2).rotated(Vector3.UP,yaw)
	spot.y=scene._world_data.height_at(spot.x,spot.z)+.031
	player.position=spot
	player._facing=yaw-.233
	player.velocity=Vector3.ZERO
	scene.sync_visual()
	scene.avatar.animate(0)
	ok=ok and not player._parts.root.visible and scene.avatar.visible and scene.avatar.pose=="Idle"
	var cam: Camera3D=scene._camera_rig._camera
	cam.fov=46.
	cam.global_position=spot+Vector3(0,1.14,2.4).rotated(Vector3.UP,yaw)
	cam.look_at(spot+Vector3.UP*.88)
	scene._set_time_preset("pagi")
	scene._time_current=scene._time_target.duplicate()
	scene._apply_time()
	for i in 6:
		await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(args[0].path_join("world.png"))
	print("WORLD spawn=",before," same_slot_and_pose=",ok," capture=",error_string(err))
	await preload("res://tests/ui_tools.gd").release_scene(scene)
	await process_frame
	quit(0 if ok and err==OK else 1)
