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


func _init(avatar: Avatar, behind: bool) -> void:
	actor = avatar
	rear = behind
	actor.running = false
	actor.apply_design({"model":"Kirana"} if rear else {"back":"Bob"})
	rig = actor.rig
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
	var d := clampf(line.length(),absf(a.length()-b.length())+.0001,a.length()+b.length()-.0001)
	var along := (a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var dir := line.normalized()
	var elbow := dir*along + pole.slide(dir).normalized()*sqrt(maxf(0.,a.length_squared()-along*along))
	orient(upper,Basis(Quaternion(a.normalized(),elbow.normalized())))
	orient(lower,Basis(Quaternion(b.normalized(),(dir*d-elbow).normalized())))
	orient(tip,tip_basis)


func pose(beat: float, time: float, drive: float, ease: float, gap: float, blend: float) -> void:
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
	var start := Vector3(.081,-.014,-gap) if rear else Vector3(-.025,-.012,0)
	var finish := Vector3(.183,-.014,-.05) if rear else Vector3(-.183,-.012,.016)
	center += start.lerp(finish,blend) + Vector3(.034*sign_x,0,-.024*sign_x)*arc
	rig.set_bone_pose_position(joints.Hips,center)
	facing = Basis(Vector3.UP,lerpf(.11 if rear else .19,-.33 if rear else .26,blend))
	var tilt := (.04+.065*drive)*sin(t-.54)
	orient("Hips",facing*Basis.from_euler(Vector3(tilt,.042*cos(t),-.042*wave)))
	var lean := lerpf(.036 if rear else .196,.064,blend)
	lean += .019*breath + drive*.063*sin(t-1.05)
	orient("Spine",facing*Basis.from_euler(Vector3(lean,0,.026*wave+.08*sign_x*blend)))
	orient("Chest",facing*Basis.from_euler(Vector3(lean*.73,0,.027*cos(t)+.08*sign_x*blend)))
	rig.set_bone_pose_position(joints.Chest,Vector3.UP*(rest.Chest.origin.y-rest.Spine.origin.y+.005*breath))
	var turn := lerpf(.69 if rear else .86,(-.52 if rear else .51),blend)
	var nod := (.064 if rear else -.055)+.05*breath+.068*drive*sin(t-.8)
	var roll := sign_x*lerpf(.105,.14,blend)+.043*wave
	var head := Vector3(nod,turn+.075*cos(t-.38)-.046*ease,roll)
	orient("Neck",facing.slerp(Basis.from_euler(head),.45))
	orient("Head",Basis.from_euler(head))
	for side in ["Left","Right"]:
		var s := 1. if side=="Left" else -1.
		var foot := Vector3(s*.14,.06,s*.041+.126)
		if rear:
			foot = Vector3(.081+s*.175,.12,-.273-s*.044)
		var step := smoothstep(0.,.67,blend) if s>0. else smoothstep(.33,1.,blend)
		var landing := Vector3(finish.x+s*.116,foot.y,finish.z+.068+s*sign_x*.047)
		foot = foot.lerp(landing,step)+Vector3.UP*.038*sin(PI*step)
		reach(side,false,foot,facing*Vector3(s*.39,0,1),facing*Basis(Vector3.UP,s*.13))
	face(t,time,drive,ease,breath)


# Outward normal of the contact surface and direction towards the fingertips.
# The two hand meshes share the same palm plane, but NaiaFit moves the
# bracelet and hand 8 mm towards the thumb relative to the wrist pivot.
func palm_basis(s: float, normal: Vector3, fingers: Vector3) -> Basis:
	var x := normal.normalized()*s
	var y := -fingers.slide(x).normalized()
	return Basis(x,y,x.cross(y))


func palm_offset(s: float) -> Vector3:
	return Vector3(-.010*s,-.054,.005) if rear else Vector3(-.014*s,-.054,.008)


func arms(pair: Array, beat: float, drive: float, ease: float, blend: float) -> void:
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
		var touch := hip + waist*Vector3(s*(.12 if full else .105),.119+lift,.034)
		var hand := waist*palm_basis(s,Vector3(s,.18,.4),Vector3(0,-.21,1))
		var pole := Vector3(s*.88,-.72,-.25)
		if not rear:
			pole = Vector3(s*.98,-.68,.14)
			if s>0:
				touch += waist*Vector3(.038,.023,.008)
				hand = waist*palm_basis(s,Vector3(1,.25,.41),Vector3(0,-.44,1))
			else:
				touch = joint("Chest")+facing*Vector3(-.081,.192+lift,.081)
				hand = facing*palm_basis(s,Vector3(-.25,.43,1),Vector3(.7,1,0))
				pole = Vector3(-.58,-1.,.51)

		var target := clasp + Vector3(0,.010 if rear else -.010,.007 if rear else -.007)
		var grip := palm_basis(s,Vector3(0,s,.64*s),Vector3(-s,0,0))
		var bend := Vector3(s*.75,-1.,.31)
		var arc := Vector3(s*.14,.065,.165)
		if rear and s<0:
			target = naia.joint("RightUpperArm")+waist*Vector3(-.017,.032,-.024)
			grip = waist*palm_basis(s,Vector3(-.32,1,-.32),Vector3(-.2,0,1))
			bend = Vector3(-.18,-.52,-1.)
			arc = Vector3(-.073,.05,-.17)
		elif not rear and s>0:
			target = kirana.joint("Hips")+kirana.facing*Vector3(.111,.13+lift,-.032)
			grip = kirana.facing*palm_basis(s,Vector3(1,.09,-.45),Vector3(0,-.29,1))
			bend = Vector3(.29,-.52,-1.)
			arc = Vector3(.225,-.02,-.21)
		var wrist := hand.slerp(grip,blend)
		var contact := touch.lerp(target,blend)+arc*sin(PI*blend)
		reach(side,true,contact-wrist*palm_offset(s),pole.lerp(bend,blend),wrist)
		for i in actor.parts.Digits.mesh.get_surface_count():
			var mat: ShaderMaterial = actor.parts.Digits.get_active_material(i)
			mat.set_shader_parameter("left_axis" if s>0 else "right_axis",wrist.x*s)
			mat.set_shader_parameter("left_down" if s>0 else "right_down",-wrist.y)
			mat.set_shader_parameter("curl",.52+.24*drive+.055*pulse-.15*ease+.12*blend)


func face(t: float, time: float, drive: float, ease: float, breath: float) -> void:
	var pulse := .5+.5*sin(t-.73)
	var blink := 1.-smoothstep(.014,.12,absf(fposmod(time,3.77 if rear else 4.2)-1.5))
	var lids := maxf(blink,clampf(.09+drive*(.23+.66*pulse)+ease*.71,0,1))
	actor.shape("Eyes","Blink",lids)
	actor.eyes.set_instance_shader_parameter("blink",lids)
	actor.eyes.set_instance_shader_parameter("gaze",(-.35 if rear else .45)+.09*breath)
	for part in ["Face","Features"]:
		actor.shape(part,"Relax",.12+.78*drive*pulse+.42*ease)
	var surprise := drive*(1.-lids)*(.2+.17*breath)
	for part in ["Eyes","Features"]:
		actor.shape(part,"Surprise",surprise)
		actor.parts[part].set_instance_shader_parameter("surprise",surprise)
	for hair in [actor.data.back, actor.data.bangs]:
		actor.parts[hair].set_instance_shader_parameter("drift",.28*sin(t-.89)+.12*breath)
