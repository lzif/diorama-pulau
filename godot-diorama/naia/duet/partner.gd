extends RefCounted
## Solve in metres in the shared stage frame. The VRM and GLB have different
## bind axes, limb lengths and parent chains, even for identical bone names.
const Avatar = preload("res://naia/avatar.gd")
var actor: Avatar
var rig: Skeleton3D
var joints := {}
var rest := {}
var rear: bool
var facing := Basis.IDENTITY
var contacts := {}
var digits: Array[ShaderMaterial] = []


func _init(avatar: Avatar, behind: bool) -> void:
	actor = avatar
	rear = behind
	actor.running = false
	actor.apply_design({"model":"Kirana","bangs":"Split"} if rear else {"back":"Bob"})
	rig = actor.rig
	for i in actor.parts.Digits.mesh.get_surface_count():
		digits.append(actor.parts.Digits.get_active_material(i))
	for i in rig.get_bone_count():
		var key := String(rig.get_bone_name(i))
		joints[key] = i
		rest[key] = rig.get_bone_global_rest(i)
	rig.reset_bone_poses()


func joint(key: String) -> Vector3:
	return rig.get_bone_global_pose(joints[key]).origin


func orient(key: String, delta: Basis) -> void:
	var i: int = joints[key]
	var parent := rig.get_bone_parent(i)
	var axes: Basis = delta * rest[key].basis
	if parent >= 0:
		axes = rig.get_bone_global_pose(parent).basis.inverse() * axes
	rig.set_bone_pose_rotation(i, axes.orthonormalized().get_rotation_quaternion())


# Two-link IK with a pole for the bend plane. Clamp reach instead of scaling
# the limbs as the pelvis changes height.
func reach(side: String, arm: bool, goal: Vector3, pole: Vector3, tip_basis: Basis) -> void:
	var upper := side + ("UpperArm" if arm else "UpperLeg")
	var lower := side + ("LowerArm" if arm else "LowerLeg")
	var tip := side + ("Hand" if arm else "Foot")
	var a: Vector3 = rest[lower].origin - rest[upper].origin
	var b: Vector3 = rest[tip].origin - rest[lower].origin
	var line := goal - joint(upper)
	var limit := a.length()+b.length()-.0001
	var d := clampf(line.length(),absf(a.length()-b.length())+.0001,limit)
	# Approach extension gradually while reaching around a moving partner.
	# The square root in the IK solution otherwise snaps the elbow straight.
	if arm and line.length()>limit-.022:
		d = limit-.022*exp((limit-.022-line.length())/.022)
	var along := (a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var dir := line.normalized()
	var elbow := dir*along + pole.slide(dir).normalized()*sqrt(maxf(0.,a.length_squared()-along*along))
	orient(upper,Basis(Quaternion(a.normalized(),elbow.normalized())))
	orient(lower,Basis(Quaternion(b.normalized(),(dir*d-elbow).normalized())))
	orient(tip,tip_basis)


func pose(beat: float, time: float, drive: float, ease: float, gap: float, blend: float, meet: float, support: float) -> void:
	var t := beat - (.42 if rear else 0.)
	var wave := sin(t)
	var breath := sin(time*1.81 + (1.6 if rear else 0.) + drive*.38*wave)
	var sway := (.010 + .014*drive)*cos(t)
	var push := (.008 + .021*drive)*wave
	var dip := (.005 + .010*drive)*sin(t-(1.7 if rear else .58))
	var center := Vector3(sway, .837 + dip + .004*breath, push)
	# Open a little space for the inner elbows while stepping sideways.
	var arc := sin(PI*blend)
	var sign_x := 1. if rear else -1.
	var start := Vector3(.064,-.019,-gap) if rear else Vector3(-.025,-.012,0)
	var finish := Vector3(.183,-.014,-.05) if rear else Vector3(-.183,-.012,.016)
	center += start.lerp(finish,blend) + Vector3(.077 if rear else -.039,0,.044 if rear else 0.)*arc
	# The near hands rise together as the hips turn. The two torsos
	# follow slightly different beats while the far arms stay wrapped.
	var opposite := Vector3(sign_x*(.180-.009*wave*drive),-.016,-.025*sign_x)
	var rock := Vector3(.013*cos(t),.837+dip+.004*breath,push*.53)
	center = center.lerp(opposite+rock,meet)
	center.x += .035*sign_x*sin(PI*meet)
	# Kirana widens her stance to catch Naia. Her shoulder follows the
	# weight shift a fraction later than Naia's bent knee.
	var depth := .5+.5*sin(t-.63)
	var sink := (.025+.042*drive)*depth+.018*ease
	var brace := Vector3(.134,.782-sink*.65,-.070) if rear else Vector3(-.122,.767-sink*.68,.064)
	center = center.lerp(brace+Vector3(.016*wave,.005*breath,push*.41),support)
	rig.set_bone_pose_position(joints.Hips,center)
	var heading := lerpf(.11 if rear else .19,-.33 if rear else .26,blend)
	heading = lerpf(heading,-sign_x*1.25,meet)
	facing = Basis(Vector3.UP,lerpf(heading,-.77 if rear else 1.16,support))
	var tilt := (.035+.042*drive)*sin(t-.54)
	if not rear:
		tilt -= .134
		actor.shape("Wrap","Stride",1.04+.4*arc+.12*drive+.39*meet-.38*support)
		actor.shape("Wrap","HipWidth",1.+arc+.75*meet-.36*support)
		actor.parts.Wrap.set_instance_shader_parameter("wrap_lift",Vector2(support*(.152+.29*sink),center.y))
	else:
		for part in [actor.data.bottom,"Trim"]:
			actor.shape(part,"Stride",support*1.45)
	orient("Hips",facing*Basis.from_euler(Vector3(tilt,.042*cos(t),-.042*wave)))
	var lean := lerpf(.036 if rear else .196,.064,blend)
	lean = lerpf(lean,.146+.013*wave,meet)
	lean += .019*breath + drive*(.063-.029*meet)*sin(t-1.05)
	lean = lerpf(lean,.115 if rear else -.10,support)
	# The chest opens at the bottom of the dip instead of tilting
	# the whole upper body as one rigid segment.
	var curve := (.33 if rear else .407)+(.08 if rear else .13)*depth+.018*breath
	var incline := Basis(Vector3.BACK,support*curve)
	orient("Spine",incline*facing*Basis.from_euler(Vector3(lean,0,.026*wave+.08*sign_x*blend*(1.-meet))))
	incline = Basis(Vector3.BACK,support*(curve-.115+.035*wave))
	orient("Chest",incline*facing*Basis.from_euler(Vector3(lean*.73,0,.027*cos(t)+.08*sign_x*blend*(1.-meet))))
	rig.set_bone_pose_position(joints.Chest,Vector3.UP*(rest.Chest.origin.y-rest.Spine.origin.y+.005*breath))
	var turn := lerpf(.69 if rear else .86,(-.52 if rear else .51),blend)
	turn = lerpf(turn,-sign_x*(.73+.074*wave),meet)
	var nod := (.064 if rear else -.055)+.05*breath+.068*drive*sin(t-.8)
	nod += sign_x*.025*meet
	var roll := sign_x*(lerpf(.105,.14,blend)+meet*.036*breath)+.043*wave
	var head := Vector3(nod,turn+.075*cos(t-.38)-.046*ease,roll)
	head = head.lerp(Vector3(.19 if rear else -.19,-.67 if rear else .98,
			.16 if rear else -.095)+Vector3(.07*wave,.06*breath,.065*wave),support)
	orient("Neck",facing.slerp(Basis.from_euler(head),.45))
	orient("Head",Basis.from_euler(head))
	for side in ["Left","Right"]:
		var s := 1. if side=="Left" else -1.
		var foot := Vector3(s*.14,.06,s*.041+.126)
		if rear:
			foot = Vector3(.081+s*.175,.12,-.273-s*.044)
		var leading := (s>0.) == rear
		var step := smoothstep(0.,.58,blend)
		if not leading:
			step = smoothstep(.29,1.,blend) if rear else smoothstep(.16,.91,blend)
		var landing := Vector3(finish.x+s*.116,foot.y,finish.z+.068+s*sign_x*.047)
		var knee := facing*Vector3(s*(.28 if rear else .13),0,1)
		if rear and s<0:
			# Keep Kirana's inside knee outside the flared hem of Naia's wrap.
			landing += Vector3(.028,0,-.031)
			knee = knee.lerp(Vector3(.17,0,1),blend)
		foot = foot.lerp(landing,step)+Vector3.UP*.038*sin(PI*step)
		var pivot := smoothstep(0.,.82,meet) if leading else smoothstep(.20,1.,meet)
		var step_out := Vector3(sign_x*(.233+.045*s*sign_x),foot.y,.14*sign_x*s-.018*sign_x)
		foot = foot.lerp(step_out,pivot)+Vector3.UP*.031*sin(PI*pivot)
		knee = knee.lerp(Vector3(-sign_x*.85,0,s*sign_x*(.67 if rear else .26)),meet)
		# Sangga: spread the feet sideways with little depth stagger.
		# Bend the inner knee less toward Kirana's supporting shin.
		var anchor := Vector3(.354+s*.155,foot.y,.1+s*.024) if rear else \
			Vector3(-.39+s*.15,foot.y,.008+s*.043)
		var plant := smoothstep(0.,.78,support) if leading else smoothstep(.24,1.,support)
		foot = foot.lerp(anchor,plant)+Vector3.UP*.024*sin(PI*plant)
		var brace_knee := Vector3(.36 if leading else .19,0,1) if rear else Vector3(.84-s*.39,0,1)
		knee = knee.lerp(brace_knee,support)
		var toe := s*.13 + support*(.34 if rear else -.34)
		reach(side,false,foot,knee,facing*Basis(Vector3.UP,toe))
	face(t,time,drive,ease,breath,blend,meet,support)


# Outward normal of the contact surface and direction towards the fingertips.
# The two hand meshes share the same palm plane, but NaiaFit moves the
# bracelet and hand 8 mm towards the thumb relative to the wrist pivot.
func palm_basis(s: float, normal: Vector3, fingers: Vector3) -> Basis:
	var x := normal.normalized()*s
	var y := -fingers.slide(x).normalized()
	return Basis(x,y,x.cross(y))


func palm_offset(s: float) -> Vector3:
	return Vector3(-.010*s,-.054,.005) if rear else Vector3(-.014*s,-.054,.008)


func arms(pair: Array, beat: float, drive: float, ease: float, blend: float, meet: float, support: float) -> void:
	var naia = pair[0]
	var kirana = pair[1]
	var hip: Vector3 = naia.joint("Hips")
	var waist: Basis = naia.facing
	var pulse := sin(beat-.55)
	var lift := .009*pulse*(1.+drive)-.012*ease
	var full: bool = naia.actor.data.clothing=="full"
	var clasp: Vector3 = hip.lerp(kirana.joint("Hips"),.5)+Vector3(.012,.242+lift,.217)
	for side in ["Left","Right"]:
		var s := 1. if side=="Left" else -1.
		var touch := hip + waist*Vector3(s*(.12 if full else .123),.168+lift*.45,.014 if s>0 else -.012)
		var hand := waist*palm_basis(s,Vector3(s,.22,.38 if s>0 else .23),Vector3(0,-.13,1))
		var pole := Vector3(s*.88,-.72,-.25)
		if not rear:
			pole = Vector3(s*.98,-.68,.52)
			if s>0:
				touch += waist*Vector3(.035,.012,.014)
				hand = waist*palm_basis(s,Vector3(1,.25,.41),Vector3(0,-.44,1))
			else:
				touch = joint("Chest")+facing*Vector3(-.060,.137+lift*.42,.122 if full else .107)
				hand = facing*palm_basis(s,Vector3(-.30,.31,1),Vector3(1,.32+.08*pulse,-.08))
				pole = Vector3(-.52,-1.,.62)

		var target := clasp + Vector3(.004*s,.004*s,.004*s)
		var grip := palm_basis(s,Vector3(0,s,.64*s),Vector3(-s,.08*s+.08*pulse,.27*s))
		var bend := Vector3(s*.75,-1.,.31)
		var arc := Vector3(s*.14,.065,.165)
		if rear and s<0:
			target = naia.joint("RightUpperArm")+waist*Vector3(.011,.027,.004)
			grip = waist*palm_basis(s,Vector3(-.19,1,.23),Vector3(-.17+.10*pulse,-.48,1))
			bend = Vector3(-.18,-.52,-1.)
			arc = Vector3(-.039,.05,-.15)
		elif not rear and s>0:
			target = kirana.joint("Hips")+kirana.facing*Vector3(.13,.206+lift*.35,.006)
			grip = kirana.facing*palm_basis(s,Vector3(1,.32,.18),Vector3(0,-.23,1))
			bend = Vector3(.09,-.79,-1.)
			# Pass through the gap before folding around Kirana's back.
			arc = Vector3(-.137,.012,-.224)
		var progress := blend
		var elbow := pole.lerp(bend,blend)
		if not rear and s>0:
			# Keep the pole clear of the shoulder-wrist axis on the backswing.
			elbow += Vector3(.68,1.,-.61)*sin(PI*blend)
			progress = smoothstep(.17,1.,blend)
		var wrist := hand.slerp(grip,progress)
		var contact := touch.lerp(target,progress)+arc*sin(PI*progress)
		# Near palms meet in a vertical plane. Keep the far elbow behind
		# each back and slide along the partner's shoulder or ribs.
		var high := hip.lerp(kirana.joint("Hips"),.5)
		high += Vector3(-.002*s+.017*pulse+.022,.415+lift*.78-.017*ease+.012*s,.328+.012*cos(beat)+.003*s)
		var upright := palm_basis(s,Vector3(s,s*(.37-.035*pulse),.03),Vector3(0,1.,.08*s+.14+.09*pulse))
		var sweep := Vector3(s*.081,.023*s,.023)
		var pivot_pole := Vector3(s*.54,-1.,.44+.31*s)
		if rear and s<0:
			high = naia.joint("LeftUpperArm")+waist*Vector3(-.015,.014,-.039)
			upright = waist*palm_basis(s,Vector3(.48,.75,-.75),Vector3(.78,-.57,0))
			sweep = waist*Vector3(.035,.016,-.107)
			pivot_pole = Vector3(.19,-.48,-1.)
		elif not rear and s>0:
			high = kirana.joint("Hips")+kirana.facing*Vector3(-.083,.221+lift*.6,-.074)
			upright = kirana.facing*palm_basis(s,Vector3(-.65,.21,-1.),Vector3(1,-.32,-.38))
			sweep = kirana.facing*Vector3(.028,0,-.104)
			pivot_pole = Vector3(-.13,-.67,-1.)
		wrist = wrist.slerp(upright,meet)
		contact = contact.lerp(high,meet)+sweep*sin(PI*meet)
		elbow = elbow.lerp(pivot_pole,meet)
		if support>0.:
			# Curl the far hand around the outer shoulder, the near arm
			# around the waist. Naia rests her hand just below the glove.
			var hold: Vector3
			var palm: Basis
			var support_pole: Vector3
			if rear and s<0:
				hold = naia.joint("RightUpperArm")+Vector3(-.029,.018,-.062)
				palm = palm_basis(s,Vector3(-.55,.91,.32),Vector3(.045,-.59+.08*pulse,1.))
				support_pole = Vector3(.82,.285,-.07)
			elif rear:
				hold = hip+Vector3(-.011,.220+lift*.45,.109)
				palm = palm_basis(s,Vector3(.24,.15,1.),Vector3(-1,-.06+.07*pulse,0))
				support_pole = Vector3(1.,-.92,.55)
			elif s>0:
				hold = kirana.joint("LeftUpperArm")+Vector3(.009,.026,.003)
				palm = palm_basis(s,Vector3(.42,1.,.24),Vector3(.18,-.76,1.))
				support_pole = Vector3(-.55,-1.,-.40)
			else:
				hold = hip+Vector3(-.038,.138+lift*.45,.112)
				palm = palm_basis(s,Vector3(-.17,.16,1.),Vector3(1,-.11+.06*pulse,0))
				support_pole = Vector3(-.96,-.55,.21)
			wrist = wrist.slerp(palm,support)
			contact = contact.lerp(hold,support)+Vector3(.048*s,.04,.053 if rear==(s>0) else -.10)*sin(PI*support)
			elbow = elbow.lerp(support_pole,support)
		contacts[side] = contact
		reach(side,true,contact-wrist*palm_offset(s),elbow,wrist)
		var key := "left_" if s>0 else "right_"
		var knuckle := joint(side+"Hand").dot(wrist.z)+(.007 if rear else .010)
		var curl := .57+.17*drive+.095*pulse-.13*ease
		if rear == (s>0):
			curl = lerpf(curl,lerpf(.33 if rear else .22,.19 if rear else .12,meet)+.043*pulse,blend)
		else:
			curl += .18*blend
		curl = lerpf(curl,.57+.15*drive+.12*pulse,support)
		for mat in digits:
			mat.set_shader_parameter(key+"axis",wrist.x*s)
			mat.set_shader_parameter(key+"knuckle",knuckle)
			mat.set_shader_parameter(key+"curl",curl)
			mat.set_shader_parameter(key+"down",-wrist.y)
		var upper := joint(side+"UpperArm")
		var lower := joint(side+"LowerArm")
		var flex := (lower-upper).normalized().dot((joint(side+"Hand")-lower).normalized())
		actor.parts.Forearms.get_active_material(0).set_shader_parameter(key+"elbow",Vector4(lower.x,lower.y,lower.z,1.-flex))


func face(t: float, time: float, drive: float, ease: float, breath: float, blend: float, meet: float, support: float) -> void:
	var pulse := .5+.5*sin(t-.73)
	var blink := 1.-smoothstep(.014,.12,absf(fposmod(time,3.77 if rear else 4.2)-1.5))
	# Soften the gaze as the foreheads draw close, then look up again.
	var soften := meet*.18*smoothstep(.42,1.,pulse)
	var lids := maxf(blink,clampf(.09+soften+drive*(.23+.66*pulse)+ease*.71,0,1))
	actor.shape("Eyes","Blink",lids)
	actor.eyes.set_instance_shader_parameter("blink",lids)
	actor.eyes.set_instance_shader_parameter("gaze",(-.35 if rear else .45)*(1.+.39*meet)+.09*breath)
	for part in ["Face","Features"]:
		actor.shape(part,"Relax",.12+.78*drive*pulse+.42*ease)
	var surprise := drive*(1.-lids)*(.2+.17*breath)
	for part in ["Eyes","Features"]:
		actor.shape(part,"Surprise",surprise)
		actor.parts[part].set_instance_shader_parameter("surprise",surprise)
	if not rear:
		actor.parts[actor.data.bangs].set_instance_shader_parameter("tuck",.091-.040*blend+.054*meet-.037*support)
	for hair in [actor.data.back, actor.data.bangs]:
		actor.parts[hair].set_instance_shader_parameter("drift",.28*sin(t-.89)+.12*breath)
