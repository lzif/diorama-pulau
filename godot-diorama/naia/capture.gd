extends SceneTree
## Run with -- /absolute/output [movie] in a real rendering context.
const ANGLES := {"front": 0, "quarter": 45, "profile": 90, "back": 180}
const FPS := 24
var out: String
var failed := false


func _initialize() -> void:
	run.call_deferred()


func capture(label: String, frames := 4) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var err := frame.save_png(out.path_join(label + ".png"))
	if frames > 1:
		print(label, " ", frame.get_size(), " ", error_string(err))
	if err != OK:
		failed = true
		push_error(error_string(err))


func movie(actor, face: MeshInstance3D, jaw: int) -> void:
	for i in 20 * FPS:
		var seconds := float(i) / FPS
		actor.rotation.y = TAU * smoothstep(2.0, 16.0, seconds)
		actor.motion.seek(fmod(seconds, 4.0), true)
		var weight := smoothstep(16.0, 17.5, seconds) - smoothstep(18.0, 19.5, seconds)
		face.set_blend_shape_value(jaw, weight)
		await capture("%04d" % i, 4 if i == 0 else 1)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		push_error("Pass an absolute directory after --")
		quit(1)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var studio = load("res://naia/studio.tscn").instantiate()
	root.add_child(studio)
	var actor = studio.get_node("Naia")
	var face: MeshInstance3D = actor.rig.get_node("Face")
	var jaw := face.find_blend_shape_by_name("JawWidth")
	actor.motion.play("Glance")
	actor.motion.seek(0, true)
	actor.motion.pause()
	if args.has("movie"):
		await movie(actor, face, jaw)
	else:
		for label in ANGLES:
			actor.rotation_degrees.y = ANGLES[label]
			await capture(label)
		actor.rotation.y = 0
		var camera: Camera3D = studio.get_node("Camera")
		var neutral := camera.position
		camera.position = Vector3(0, 1.214, 1.115)
		await capture("blouse")
		camera.position = neutral
		face.set_blend_shape_value(jaw, 1)
		await capture("jaw")
		face.set_blend_shape_value(jaw, 0)
		actor.motion.seek(1, true)
		await capture("glance")
		actor.motion.seek(1.81, true)
		await capture("half")
		actor.motion.seek(1.85, true)
		await capture("blink")
	quit(1 if failed else 0)
