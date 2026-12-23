extends SceneTree

var out: String
var actor
var camera: Camera3D


func _initialize() -> void:
	run.call_deferred()


func snap(label: String, angle: float, t: float) -> void:
	actor.rotation_degrees.y = angle
	actor.animate(t)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(out.path_join(label+".png"))
	if err != OK:
		push_error(error_string(err))
		quit(1)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stage = load("res://naia/runway.tscn").instantiate()
	root.add_child(stage)
	actor = stage.get_node("Naia")
	actor.running = false
	camera = stage.get_node("Camera")
	if args.has("clothes"):
		var looks := {"dusk":actor.Design.SUNSET,"day":{},
			"mix":{"back":"Knot","cloth":"69b3ca","bottom":"Flare","fabric":"963555",
				"accessory":"Watch","base":"2c253b","highlight":"81789e","hips":1,"waist":-.88,"shoulders":-.93},
			"mix2":{"top":"Knit","cloth":"58a69c","bangs":"Sweep","back":"Bob","shoes":"Boots",
				"leather":"d79261","accent":"de4563","base":"65314c","highlight":"a95678",
				"hips":-.8,"waist":.87,"shoulders":.93}}
		for id in looks:
			actor.apply_design(looks[id])
			await snap(id,15,1)
			await snap(id+"-rear",147,2.5)
		quit()
		return
	if args.has("presets"):
		for id in actor.Design.PRESETS:
			actor.apply_design(actor.Design.PRESETS[id])
			camera.position = Vector3(0,actor.eye_height()-.045,1.33)
			await snap(id,0,0)
			camera.position = Vector3(0,actor.eye_height()*.55,4.62)
			await snap(id+"-body",27,.7)
		quit()
		return
	if args.has("spin"):
		for i in 96:
			await snap("%03d"%i,360.0*i/96.0,i/16.0)
		quit()
		return
	await snap("front",0,.05)
	await snap("side",90,1.46)
	await snap("back",180,2.56)
	camera.position = Vector3(.227,.78,.84)
	await snap("hand",0,0)
	camera.position = Vector3(0,1.515,1.135)
	await snap("smile",0,3.22)
	await snap("blink",0,1.85)
	quit()
