extends SceneTree
## Gunakan data baru, renderer Mobile, --fixed-fps 60 dan -- /direktori/hasil.

const Factory = preload("res://scripts/character_factory.gd")
const Player = preload("res://scripts/player.gd")
const Ui = preload("res://tests/ui_tools.gd")
const YAW := -0.74
const CENTER := Vector3(-21, 3.4, -7)
const STATES := {
	"penuh": Factory.Outfit.FULL,
	"tersingkap": Factory.Outfit.LIFTED,
	"kain-lilit": Factory.Outfit.WRAP,
	"nude": Factory.Outfit.NUDE,
}

var game
var out: String
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _place(actor, x: float, z: float, turn: float) -> void:
	var at := CENTER + Vector3(x, 0, z).rotated(Vector3.UP, YAW)
	at.y = game._world_data.height_at(at.x, at.z) + 0.063  # Permukaan ubin alun-alun.
	actor.position = at
	actor._parts.root.rotation.y = YAW + turn
	Factory.update_skin(actor._parts)


func _capture(label: String) -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_save(frame, label)
	print(label, " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" nodes=", get_node_count(), " primitives=",
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	return frame


func _save(frame: Image, label: String) -> void:
	var err := frame.save_png(out.path_join(label + ".png"))
	if err != OK:
		push_error(label + " " + error_string(err))
		failed = true


# Dua baris dari framebuffer yang sama dengan PNG per state, tanpa penskalaan.
func _portraits() -> void:
	for npc in game._npc_nodes.values():
		npc.hide()
	var rig = game._camera_rig
	rig.yaw = YAW
	rig.set_preset("karakter")
	rig._process(1.0)
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	game._apply_time()
	var player = game._player
	var sheet: Image
	var row := 0
	const MODELS := {"cewek": 4, "cowok": 9}
	for model in MODELS:
		player.set_face_identity(MODELS[model])
		player._parts.arm_l.rotation.z = -0.2
		player._parts.arm_r.rotation.z = 0.2
		_place(player, -1.32, 4.2, 0.13)
		var camera: Camera3D = rig._camera
		camera.fov = 30.0
		camera.global_position = player.position + Vector3(0, 1.33, 3.78).rotated(Vector3.UP, YAW)
		camera.look_at(player.position + Vector3.UP * 0.814)
		var column := 0
		for label in STATES:
			if not player.set_outfit(STATES[label]):
				failed = true
			var frame := await _capture("%s-%s-karakter-pagi" % [model, label])
			var size := frame.get_size()
			if sheet == null:
				sheet = Image.create_empty(size.x * STATES.size(), size.y * MODELS.size(),
					false, frame.get_format())
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, size), Vector2i(column, row) * size)
			column += 1
		row += 1
	_save(sheet, "cewek-cowok-8-figur-karakter-pagi")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not Factory.ADULT or args.is_empty() or not args[0].is_absolute_path() \
			or DirAccess.dir_exists_absolute(OS.get_user_data_dir() + "/saves"):
		push_error("Gunakan ADULT, direktori data baru dan direktori output absolut.")
		quit(1)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(123)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game._hud.hide()
	await physics_frame
	await physics_frame
	if args.size() > 1 and args[1] == "duo":
		await _portraits()
		await Ui.release_scene(game)
		quit(1 if failed else 0)
		return
	var rig = game._camera_rig
	var npcs: Dictionary = game._npc_nodes
	var actors := npcs.values()
	actors.append(game._player)
	# Posisi dan gestur alun-alun dari probe 8a6b91d.
	for id in [107, 108, 109, 112, 113, 114]:
		var at := CENTER + Vector3(-4 + 1.35 * (id - 107), 0, 16.5)
		at.y = game._world_data.height_at(at.x, at.z)
		npcs[id].position = at
	npcs[103].play_gesture("sapa", 1.0)
	npcs[103]._gesture_start -= 560
	npcs[103]._apply_gesture()
	npcs[106]._work_pose(2.95)
	_place(npcs[104], -3.2, 2.18, 0.8)
	_place(npcs[101], -1.6, 3.15, 0.42)
	_place(game._player, 0, 4.0, 0)
	_place(npcs[103], 1.39, 3.37, -0.12)
	_place(npcs[106], 3.27, 2.06, -0.42)
	for time in ["pagi", "malam"]:
		game._set_time_preset(time)
		game._time_current = game._time_target.duplicate()
		for view in ["karakter", "dewa"]:
			rig.yaw = YAW
			rig.set_preset(view)
			rig.pitch_extra = -0.04 if view == "karakter" else 0.0
			rig._process(1.0)
			if view == "karakter":
				_close_up(2.9, 4.85)
			game._apply_time()
			for label in STATES:
				for actor in actors:
					if not actor.set_outfit(STATES[label]):
						failed = true
				await _capture("%s-%s-%s" % [label, view, time])
	await _lineup()
	await Ui.release_scene(game)
	quit(1 if failed else 0)


func _close_up(height: float, distance: float) -> void:
	var camera: Camera3D = game._camera_rig._camera
	camera.global_position = game._player.position + Vector3(0, height, distance).rotated(Vector3.UP, YAW)
	camera.look_at(game._player.position + Vector3.UP * 0.97)


func _lineup() -> void:
	for npc in game._npc_nodes.values():
		npc.hide()
	var rig = game._camera_rig
	rig.set_preset("karakter")
	rig._process(1.0)
	game._set_time_preset("pagi")
	game._time_current = game._time_target.duplicate()
	game._apply_time()
	# Sisakan ruang di antara kepala untuk pompa sumur.
	_place(game._player, 1.24, 3.11, 0)
	_close_up(1.91, 2.95)
	game._player.hide()
	var index := 0
	for state in STATES.values():
		var actor := Player.new()
		game.add_child(actor)
		actor.set_face_identity(game._player._identity_id)
		_place(actor, 1.24 + (index - 1.5) * 1.17, 3.11, 0.12)
		if not actor.set_outfit(state):
			failed = true
		index += 1
	await _capture("empat-state-berdampingan")
