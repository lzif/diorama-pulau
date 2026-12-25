extends SceneTree
## Run on a real renderer. Arguments after -- give the output directory and
## "gallery" for motion strips or "all" to also open Studio and island modes.
const Ui = preload("res://tests/ui_tools.gd")
var menu
var scene
var out: String
var failures := 0
var previous := {}
var max_jump := 0.
var max_error := 0.
var rotations := {}
var max_spin := 0.


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)


func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(out.path_join(label+".png"))==OK,label)


func tap(id: String) -> void:
	if id=="pose":
		id += str((scene.pose_index+1)%scene.POSES.size())
	elif id=="angle":
		id += str((scene.shot+1)%scene.SHOTS.size())
	Ui.tap(scene.hud.buttons[id])


func drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event,true)


# Check motion at a fixed step independently of renderer speed. The palm
# error is to the authored anchor, not a mesh penetration measurement.
func advance(frames: int) -> void:
	for i in frames:
		scene._process(1./60.)
		for p in scene.pair:
			for joint in ["LeftHand","RightHand","LeftLowerArm","RightLowerArm",
					"LeftFoot","RightFoot","Head","Hips","LeftUpperArm","RightUpperArm",
					"LeftLowerLeg","RightLowerLeg"]:
				var key: String = str(p.rear)+joint
				var pos: Vector3 = p.joint(joint)
				max_jump = maxf(max_jump,pos.distance_to(previous.get(key,pos)))
				previous[key] = pos
				var basis: Basis = p.rig.get_bone_global_pose(p.joints[joint]).basis
				var rot := basis.get_rotation_quaternion()
				max_spin = maxf(max_spin,rot.angle_to(rotations.get(key,rot)))
				rotations[key] = rot
			if scene.turn==1.:
				for side in ["Left","Right"]:
					var hand: String = side+"Hand"
					var basis: Basis = p.rig.get_bone_global_pose(p.joints[hand]).basis*p.rest[hand].basis.inverse()
					var palm: Vector3 = p.joint(hand)+basis*p.palm_offset(1. if side=="Left" else -1.)
					max_error = maxf(max_error,palm.distance_to(p.contacts[side]))
			check(p.actor.parts.Bra.visible==(p.actor.data.clothing=="underwear"),"Lapisan dalam")
			check(p.actor.parts[p.actor.data.top].visible==(p.actor.data.clothing=="full"),"Atasan")


func strip(label: String, stride: int, phases := false) -> void:
	var row: Image
	for i in 6:
		if phases and i in [1,3,5]:
			tap({1:"phase1",3:"phase2",5:"phase0"}[i])
		if i>0:
			advance(stride)
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		var scale: Vector2 = Vector2(shot.get_size())/scene.hud.size
		var rect := Rect2i(scene.hud.stage.position*scale,scene.hud.stage.size*scale)
		if not row:
			row = Image.create_empty(rect.size.x*6,rect.size.y,false,shot.get_format())
		row.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
	check(row.save_png(out.path_join(label+".png"))==OK,label)


func check_sangga() -> void:
	var naia = scene.pair[0]
	var kirana = scene.pair[1]
	var across: Vector3 = scene.camera.global_basis.x
	check(across.dot(naia.contacts.Left-kirana.joint("Head")) > .09,
		"Tangan di bahu luar Kirana")
	check(naia.contacts.Left.distance_to(kirana.joint("LeftUpperArm")) < .055,
		"Telapak dekat bahu")
	for p in scene.pair:
		var face: Vector2 = scene.camera.unproject_position(p.joint("Head"))
		check(scene.hud.stage.grow(-28).has_point(face),"Ruang wajah Sangga")
	check(kirana.contacts.Right.y > naia.joint("RightUpperArm").y,
		"Sarung tangan di atas bahu Naia")
	check(kirana.joint("RightLowerArm").y > naia.joint("LeftLowerArm").y + .08,
		"Siku penyangga lebih tinggi dari lengan yang merangkul")
	check(kirana.contacts.Left.y-naia.contacts.Right.y>.072,"Pisah tangan di pinggang")
	check(naia.joint("LeftHand").y-naia.joint("LeftLowerArm").y>.105,
		"Lengan bawah terlihat di belakang bahu")
	var knees: Array[Vector3] = []
	var feet: Array[Vector3] = []
	for p in scene.pair:
		for side in ["Right","Left"]:
			knees.append(p.joint(side+"LowerLeg"))
			feet.append(p.joint(side+"Foot"))
	# Kirana's knee sits higher. Compare the inner legs at Naia's knee height.
	var shin := feet[2].lerp(knees[2],inverse_lerp(feet[2].y,knees[2].y,knees[1].y))
	for degrees in [-30,0,30]:
		var axis: Vector3 = scene.camera.global_basis.x.rotated(Vector3.UP,deg_to_rad(degrees))
		check(axis.dot(shin-knees[1])>.135,"Celah lutut dan betis %d"%degrees)
		for i in [0,2]:
			check(axis.dot(knees[i+1]-knees[i])>.11,"Celah lutut %d/%d"%[i,degrees])
		for i in range(1,feet.size()):
			check(axis.dot(feet[i]-feet[i-1])>.20,"Jarak kaki Sangga %d/%d"%[i,degrees])


func pose_review(gallery: bool) -> void:
	var peluk: Vector3 = scene.pair[1].joint("Hips")-scene.pair[0].joint("Hips")
	tap("phase0")
	advance(60)
	tap("pose")
	check(scene.pose_index==1 and scene.turn==0.,"Mulai tanpa loncatan")
	if gallery:
		await strip("alih",20)
	else:
		advance(100)
	check(scene.meet==0. and scene.blend==1. and scene.pose_index==1,"Rangkul")
	var rangkul: Vector3 = scene.pair[1].joint("Hips")-scene.pair[0].joint("Hips")
	check(rangkul.x-peluk.x>.18 and rangkul.z-peluk.z>.13,"Siluet kedua")
	check(scene.pair[0].contacts.Right.distance_to(scene.pair[1].contacts.Left)<.015,"Telapak Rangkul")
	await capture("rangkul-rayu")
	tap("phase1")
	for i in 5:
		tap("faster")
	advance(60)
	check(scene.drive==1. and scene.tempo==2.,"Batas cepat Rangkul")
	await capture("rangkul-gesek")
	if gallery:
		await strip("gerak-rangkul",10)
	for angle in 4:
		tap("angle")
		check(scene.shot==(angle+1)%4,"Sudut Rangkul")
		if gallery and angle<3:
			await capture("rangkul-"+scene.SHOTS[scene.shot].to_lower())
	tap("phase2")
	tap("tempo")
	advance(60)
	check(scene.ease==1. and scene.drive==0.,"Reda Rangkul")
	await capture("rangkul-reda")
	tap("phase0")
	advance(60)
	tap("pose")
	if gallery:
		await strip("alih-tatap",20)
	else:
		advance(100)
	check(scene.meet==1. and scene.pose_index==2,"Tatap")
	var naia = scene.pair[0]
	var kirana = scene.pair[1]
	check(naia.facing.z.dot(kirana.facing.z)<-.6,"Saling menghadap")
	var stagger: Vector3 = kirana.contacts.Left-naia.contacts.Right
	check(naia.contacts.Right.y>naia.joint("Hips").y+.38 and stagger.y>.02 and
			Vector2(stagger.x,stagger.z).length()<.008,"Telapak terangkat")
	await capture("tatap-rayu")
	tap("phase1")
	advance(60)
	await capture("tatap-gesek")
	if gallery:
		await strip("gerak-tatap",16)
		for i in 4:
			tap("angle")
			if i<3:
				await capture("tatap-"+scene.SHOTS[scene.shot].to_lower())
	tap("phase2")
	advance(60)
	check(scene.ease==1. and scene.drive==0.,"Reda Tatap")
	await capture("tatap-reda")
	tap("pose")
	if gallery:
		await strip("alih-sangga",20)
	else:
		advance(100)
	check(scene.support==1. and scene.pose_index==3,"Sangga")
	check(naia.joint("Head").x<naia.joint("Hips").x-.18,"Bersandar")
	check(kirana.contacts.Left.distance_to(naia.contacts.Right)<.095,"Tangan di pinggang")
	tap("phase0")
	advance(60)
	check_sangga()
	await capture("sangga-rayu")
	tap("phase1")
	advance(60)
	# Compare silhouettes along the full shot's horizontal axis, in metres.
	var across: Vector3 = scene.camera.global_basis.x
	var shoulder: Vector3 = naia.joint("RightUpperArm")
	var glove: Vector3 = kirana.contacts.Right - shoulder
	check(glove.length()<.1 and glove.dot(across)<-.025,"Sarung tangan di luar bahu")
	check_sangga()
	await capture("sangga-gesek")
	for degrees in [-30,30]:
		scene.yaw = deg_to_rad(degrees)
		scene.frame()
		await capture("sangga-orbit%d"%degrees)
	scene.angle(0)
	if gallery:
		await strip("gerak-sangga",14)
	for i in 4:
		tap("angle")
		if i<3:
			await capture("sangga-"+scene.SHOTS[scene.shot].to_lower())
	tap("phase2")
	advance(60)
	check_sangga()
	await capture("sangga-reda")
	tap("pose0")
	if gallery:
		await strip("alih-peluk",44)
	else:
		advance(220)
	check(scene.blend==0. and scene.meet==0. and scene.support==0.,"Kembali ke Peluk")
	tap("phase1")
	advance(60)
	if gallery:
		await strip("gerak-peluk",14)
	tap("pose")
	advance(36)
	tap("pause")
	var held: float = scene.turn
	advance(3)
	check(scene.turn==held and held>0. and held<1.,"Jeda di antara pose")
	tap("pose")
	advance(45)
	tap("pose0")
	advance(220)
	check(scene.blend==0. and scene.meet==0.,"Ganti tujuan saat melangkah")
	if gallery:
		tap("phase0")
		advance(60)
		for pose in scene.POSES:
			await strip("fase-"+pose.to_lower(),24,true)
			advance(30)
			tap("pose")
			advance(220)
		tap("phase1")
		advance(60)
	# Interrupt a long dip as well as the return. A change of phase or
	# destination must preserve the current frame and view.
	tap("pose3")
	advance(157)
	check(scene.support>0. and scene.support<1.,"Mulai merendah")
	tap("phase2")
	tap("pose0")
	advance(15)
	tap("phase0")
	tap("pose1")
	advance(220)
	tap("pose0")
	advance(110)
	# Every directed edge once, including non-neighbours and reversals.
	for dest in [1,2,3,2,0,3,1,3,0,2,1,0]:
		tap("pose%d"%dest)
		advance(220)
		check(scene.pose_index==dest and scene.turn==1. and
				is_equal_approx(scene.blend+scene.meet+scene.support,float(dest)),"Pose langsung %d"%dest)
	for i in 4:
		tap("faster")
	# Change outfits only between runs. Preserve the mixed pair through
	# a complete transition at top speed, then test the remaining states.
	for i in 6:
		previous.clear()
		rotations.clear()
		tap("dress%d"%(i%2))
		var outfits := [scene.pair[0].actor.data.clothing,scene.pair[1].actor.data.clothing]
		tap("pose")
		advance(220)
		for j in 2:
			check(scene.pair[j].actor.data.clothing==outfits[j],"Busana tetap")
	print("DUET rotasi per 1/60 s maks=",rad_to_deg(max_spin)," derajat")
	check(max_spin<.35,"Rotasi sendi terlalu besar")
	print("DUET posisi per 1/60 s maks=",max_jump," m, galat target telapak maks=",max_error," m")
	check(max_jump<.035,"Langkah sendi terlalu besar")
	check(max_error<.005,"Target telapak di luar jangkauan")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	menu = load("res://naia/tes.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await capture("menu")
	var choices: VBoxContainer = menu.get_node("Menu/Center/Choices")
	var start: Button = choices.get_child(3)
	Ui.tap(start)
	await process_frame
	scene = menu.active
	if not scene:
		push_error("Tidak bisa masuk dari menu")
		quit(1)
		return
	scene.set_process(false)
	scene.beat = 0.
	scene.time = 0.
	scene.perform()
	var bounds := root.get_visible_rect()
	for b: Button in scene.hud.buttons.values():
		check(bounds.encloses(b.get_global_rect()) and b.size.y>=48.,b.name)
		check(b.size.x>=48. and not b.get_global_rect().intersects(scene.hud.stage),"Area sentuh "+b.name)
		for other: Button in scene.hud.buttons.values():
			if other!=b:
				check(not b.get_global_rect().intersects(other.get_global_rect()),"Tumpang tindih "+b.name)
	await capture("rayu")
	var head: Vector3 = scene.pair[0].joint("Head")
	tap("phase1")
	for i in 2:
		tap("dress%d"%i)
		check(scene.pair[i].actor.parts.Bra.visible,"Pakaian dalam")
	tap("faster")
	tap("faster")
	check(scene.phase==1 and scene.tempo==1.5,"Gesek dan percepat")
	for i in 60:
		scene._process(1./60.)
	check(head.distance_to(scene.pair[0].joint("Head"))>.01,"Gerak kepala")
	await capture("gesek")
	tap("angle")
	await capture("dekat")
	tap("dress0")
	await capture("campur")
	tap("dress1")
	for p in scene.pair:
		check(p.actor.data.clothing=="bare" and not p.actor.parts.Bra.visible,"Telanjang")
	tap("angle")
	await capture("wajah")
	tap("angle")
	check(scene.shot==3,"Sudut")
	var feet := []
	for p in scene.pair:
		feet.append([p.joint("LeftFoot"),p.joint("RightFoot")])
	var low := 1.
	var high := 0.
	for i in 48:
		scene._process(1./40.)
		var blink: float = scene.pair[0].actor.eyes.get_blend_shape_value(scene.pair[0].actor.blink_index)
		low = minf(low,blink)
		high = maxf(high,blink)
		for j in 2:
			var p = scene.pair[j]
			for k in 2:
				var dist: float = p.joint(["LeftFoot","RightFoot"][k]).distance_to(feet[j][k])
				check(dist<.01,"Tumpuan kaki %d/%d %f"%[j,k,dist])
		if i in [6,20,34]:
			await capture("sisi-%02d"%i)
	check(high-low>.3,"Ekspresi berubah")
	tap("pause")
	var stopped: float = scene.beat
	scene._process(.5)
	check(scene.paused and scene.beat==stopped,"Jeda")
	var center: Vector2 = scene.hud.stage.get_center()*scene.hud.scale
	var angle: float = scene.yaw
	Ui.touch(root,center,true,0)
	drag(0,center+Vector2(45,25))
	check(scene.yaw!=angle and scene.pitch>.09,"Orbit")
	Ui.touch(root,center-Vector2(40,0),true,1)
	drag(1,center-Vector2(85,0))
	Ui.touch(root,center,false,1)
	Ui.touch(root,center,false,0)
	check(scene.adjusted and scene.zoom>1.2 and scene.hud.touches.is_empty(),"Cubit")
	for partner in scene.pair:
		var head_point: Vector2 = scene.camera.unproject_position(partner.joint("Head"))
		check(scene.hud.stage.grow(-30.).has_point(head_point),"Wajah di dalam panggung saat zum")
	await capture("jeda")
	tap("angle3")
	check(scene.shot==3 and not scene.adjusted and scene.yaw==0. and scene.zoom==1.,"Pulihkan sudut")
	for i in 6:
		tap("slower")
	check(scene.tempo==.5 and scene.hud.buttons.slower.disabled,"Batas lambat")
	tap("tempo")
	tap("faster")
	tap("faster")
	tap("angle")
	tap("slower")
	check(scene.tempo==1.25,"Perlambat")
	tap("tempo")
	tap("phase2")
	for i in 60:
		scene._process(1./60.)
	check(scene.ease==1. and not scene.paused and scene.tempo==1.,"Reda")
	await capture("reda")
	for i in 2:
		tap("dress%d"%i)
		check(scene.pair[i].actor.data.clothing=="full","Lengkap")
	await pose_review(args.has("gallery"))
	tap("exit")
	await process_frame
	check(menu.active==null and menu.get_node("Menu").visible,"Keluar")
	Ui.tap(start)
	await process_frame
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(menu.active==null and menu.get_node("Menu").visible,"Kembali")
	if args.has("all"):
		for i in 3:
			Ui.tap(choices.get_child(i+4))
			await process_frame
			await capture(["studio","pulau","slot"][i])
			if i==0:
				menu.active.world_toggle()
				await capture("plaza")
			menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await process_frame
	await Ui.release_scene(menu)
	print("DUET REVIEW failures=",failures)
	quit(1 if failures else 0)
