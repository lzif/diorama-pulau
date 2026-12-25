extends SceneTree

var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		failed = true


func check_morph(instance: MeshInstance3D, key: String) -> void:
	var index := instance.find_blend_shape_by_name(key)
	check(index >= 0, key)
	if index < 0:
		return
	var initial := instance.get_blend_shape_value(index)
	check(is_zero_approx(initial), "default " + key)
	var samples := []
	for value in [0.0, 0.5, 1.0, 0.0]:
		instance.set_blend_shape_value(index, value)
		var got := instance.get_blend_shape_value(index)
		check(is_equal_approx(got, value), "nilai " + key)
		samples.append(got)
	print(instance.name, " ", instance.mesh.get_blend_shape_name(index),
		" default=", initial, " values=", samples)


func run() -> void:
	var actor = load("res://naia/portrait.tscn").instantiate()
	root.add_child(actor)
	var rig: Skeleton3D = actor.rig
	var motion: AnimationPlayer = actor.motion
	motion.play("Glance")
	motion.seek(0.0, true)
	var eyes: MeshInstance3D = rig.get_node("Eyes")
	check_morph(eyes, "Blink")
	check_morph(rig.get_node("Face"), "JawWidth")
	var outfit: MeshInstance3D = rig.get_node("Blouse")
	check(outfit.skin != null and outfit.get_node(outfit.skeleton) == rig, "binding")
	var mat := outfit.get_active_material(0) as ShaderMaterial
	check(mat != null and "mtoon" in mat.shader.resource_path, "MToon")
	for enabled in [false, true]:
		actor.set_blouse(enabled)
		check(outfit.is_visible_in_tree() == enabled, "outfit")
	print("Blouse off/on ", mat.shader.resource_path, " bones=", rig.get_bone_count())
	var head := rig.find_bone("Head")
	var start := rig.get_bone_pose_rotation(head)
	motion.seek(1.0, true)
	var angle := rad_to_deg(start.angle_to(rig.get_bone_pose_rotation(head)))
	check(angle > 5.0, "Glance")
	motion.seek(1.85, true)
	var blink := eyes.get_blend_shape_value(eyes.find_blend_shape_by_name("Blink"))
	check(blink > 0.99, "Glance blink")
	motion.seek(2.0, true)
	check(is_zero_approx(eyes.get_blend_shape_value(eyes.find_blend_shape_by_name("Blink"))), "open")
	print("Glance Head degrees=", angle, " blink=", blink, " ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
