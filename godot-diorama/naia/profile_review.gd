extends "res://naia/ui_review.gd"

const Design = preload("res://naia/design.gd")
const FACE := {
	"jaw": ["JawWidth", "Face"], "chin": ["Chin", "Face"],
	"cheek": ["Cheeks", "Face", "Features"], "eyes": ["EyeSize", "Eyes", "Features"],
	"gap": ["EyeGap", "Eyes", "Features"], "tilt": ["EyeTilt", "Eyes", "Features"],
	"brow": ["Brow", "Features"], "nose": ["Nose", "Face", "Features"],
	"mouth": ["Mouth", "Face", "Features"]
}

var camera: Camera3D


func verify(actor, design: Dictionary) -> void:
	for id in FACE:
		var expected: float = design.get(id, 0.0)
		check(is_equal_approx(actor.data[id], expected), id)
		var shape: String = FACE[id][0]
		for part in FACE[id].slice(1):
			var mesh: MeshInstance3D = actor.parts[part]
			var index := mesh.find_blend_shape_by_name(shape)
			check(index >= 0 and is_equal_approx(mesh.get_blend_shape_value(index), expected),
				"%s.%s = %s" % [part, shape, expected])


func editor() -> void:
	ui = load("res://naia/creator.tscn").instantiate()
	root.add_child(ui)
	await settle()
	ui.pick("preset", "Naia")
	ui.open_page("face")
	ui.actor.running = false
	ui.actor.elapsed = 0
	ui.actor.expression = "Netral"
	ui.actor.animate(0)
	ui.magnify(1.5)
	await settle()
	# Sample only the 3D preview. The labels and sliders change even if a morph is empty.
	var preview: Viewport = ui.get_node("Preview/View")
	var baseline := preview.get_texture().get_image().get_data()
	for id in FACE:
		var slider: HSlider = ui.sliders[id]
		var minimum: PackedByteArray
		for value in [-100, 0, 100, 0]:
			slider.value = value
			verify(ui.actor, {id: value * .01})
			await settle(2)
			var pixels := preview.get_texture().get_image().get_data()
			check((pixels == baseline) == (value == 0), "%s preview %d" % [id, value])
			if value == -100:
				minimum = pixels
			elif value == 100:
				check(pixels != minimum, id + " min/max")
		print("Slider ", id, " -100 / 0 / 100 / 0")
	for value in [-100, 0, 100]:
		var design := {}
		for id in FACE:
			ui.sliders[id].value = value
			design[id] = value * .01
		verify(ui.actor, design)
		await capture("slider-" + {-100:"min", 0:"default", 100:"max"}[value])
	for preset in Design.PRESETS:
		ui.pick("preset", preset)
		verify(ui.actor, Design.PRESETS[preset])
		print("Preset ", preset)


func pose(actor, design: Dictionary) -> void:
	actor.running = false
	actor.expression = "Netral"
	actor.apply_design(design)
	actor.animate(0)
	# Remove the idle lean without changing any facial weights.
	var rig: Skeleton3D = actor.rig
	var hips := rig.find_bone("Hips")
	var p := rig.get_bone_pose_position(hips)
	p.x = 0
	rig.set_bone_pose_position(hips, p)
	for bone in ["Spine", "Head"]:
		rig.set_bone_pose_rotation(rig.find_bone(bone), Quaternion.IDENTITY)
	verify(actor, design)


func portraits(actor) -> void:
	pose(actor, Design.PRESETS.Naia)
	camera.size = .395
	camera.position = Vector3(0, actor.eye_height() - .012, 1.1)
	for angle in [0, 45, 90]:
		actor.rotation_degrees.y = angle
		await capture({0:"front", 45:"quarter", 90:"profile"}[angle])
	camera.size = .220
	camera.position.y = actor.eye_height() - .034
	for value in [-1, 0, 1]:
		var design := {}
		for id in FACE:
			design[id] = float(value)
		pose(actor, design)
		var prefix: String = {-1:"min-", 0:"", 1:"max-"}[value]
		actor.rotation_degrees.y = 0
		camera.position.x = 0
		await capture(prefix + "close")
		actor.rotation_degrees.y = 90
		camera.position.x = .053
		await capture(prefix + "detail")


func trios(stage) -> void:
	var actors := [stage.get_node("Naia")]
	for i in 2:
		var actor = load("res://naia/avatar.tscn").instantiate()
		stage.add_child(actor)
		actors.append(actor)
	camera.size = .418
	camera.position = Vector3(0, 1.570, 1.1)
	for group in ["presets", "extremes"]:
		for i in 3:
			var design := {}
			if group == "presets":
				design = Design.PRESETS[["Naia", "Laras", "Suri"][i]]
			else:
				for id in FACE:
					design[id] = float(i - 1)
			pose(actors[i], design)
			actors[i].position = Vector3(.335 * (i - 1), 1.56 - actors[i].eye_height(), 0)
		for angle in [0, 90]:
			for actor in actors:
				actor.rotation_degrees.y = angle
			await capture(group + ("-side" if angle else ""))


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	if args.has("editor"):
		await editor()
	else:
		var stage = load("res://naia/runway.tscn").instantiate()
		root.add_child(stage)
		camera = stage.get_node("Camera")
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		if args.has("trios"):
			await trios(stage)
		else:
			await portraits(stage.get_node("Naia"))
	print("PROFILE failures ", failures)
	quit(1 if failures else 0)
