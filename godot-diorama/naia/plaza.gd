extends SceneTree
## Also runs unchanged on an isolated archive of the old probe (pass "legacy").
const Factory = preload("res://scripts/character_factory.gd")
const YAW := -0.74


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DirAccess.dir_exists_absolute(OS.get_user_data_dir()+"/saves"):
		push_error("Use an output path and a fresh XDG_DATA_HOME")
		quit(1)
		return
	var legacy := args.has("legacy")
	seed(123)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game._hud.hide()
	await physics_frame
	await physics_frame
	for npc in game._npc_nodes.values():
		npc.hide()
	game._camera_rig.yaw = YAW
	game._camera_rig.set_preset("karakter")
	game._camera_rig._process(1.0)
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	game._apply_time()
	var origin := Vector3(-21,3.4,-7) + Vector3(-1.32,0,4.2).rotated(Vector3.UP,YAW)
	origin.y = game._world_data.height_at(origin.x,origin.z) + 0.063
	var player = game._player
	player.position = origin
	if legacy:
		player.set_face_identity(4)
		Factory.animate_walk(player._parts,0.0,0.0)
		player._parts.root.rotation.y = YAW - 0.233
		if args.has("match"):
			# The main game's carved head is much wider than the portrait.
			# Normalize portrait size and eye line without changing the camera.
			player._parts.root.scale=Vector3.ONE*.275
			player._parts.root.position.y=1.465-1.46*.275
			player._parts.eyes.scale.y=1.
			player._parts.head.position.y=1.5
			player._parts.head.rotation.x=0.
			player._parts.body.rotation.x=0.
		Factory.update_skin(player._parts)
	else:
		player.hide()
		var path_avatar := "res://naia/avatar.tscn" if args.has("creator") else "res://naia/portrait.tscn"
		var actor = load(path_avatar).instantiate()
		game.add_child(actor)
		if args.has("creator"):
			actor.running=false
			actor.animate(0)
		actor.scale = Vector3.ONE * 1.12
		actor.position = origin + Vector3.UP * (1.465 - 1.56 * 1.12)
		actor.rotation.y = YAW - 0.233
	var cam: Camera3D = game._camera_rig._camera
	cam.fov = 24.5
	cam.global_position = origin + Vector3(0,1.465,1.31).rotated(Vector3.UP,YAW)
	cam.look_at(origin + Vector3.UP * 1.435)
	for i in 6:
		await RenderingServer.frame_post_draw
	var path := args[0].path_join("plaza-old.png" if legacy else "plaza.png")
	if args.has("creator"):
		path=args[0].path_join("plaza-new.png")
	var err := root.get_texture().get_image().save_png(path)
	print(path, " ", cam.global_position, " ", error_string(err))
	await preload("res://tests/ui_tools.gd").release_scene(game)
	await process_frame
	quit(0 if err == OK else 1)
