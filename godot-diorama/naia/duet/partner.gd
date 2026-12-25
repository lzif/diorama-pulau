extends RefCounted
## Solve in metres in the shared stage frame. The VRM and GLB have different
## bind axes, limb lengths and parent chains, even for identical bone names.
const Avatar = preload("res://naia/avatar.gd")
var actor: Avatar
var rig: Skeleton3D
var joints := {}
var rest := {}
var rear: bool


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


func pose(beat: float, time: float, drive: float, ease: float, gap: float) -> void:
	var t := beat - (.42 if rear else 0.)
	var wave := sin(t)
	var breath := sin(time*1.81 + (1.6 if rear else 0.) + drive*.38*wave)
	var sway := (.011 + .022*drive)*cos(t)
	var push := (.010 + .033*drive)*wave
	var dip := (.006 + .012*drive)*sin(t-(1.7 if rear else .58))
	var center := Vector3(sway, .837 + dip + .004*breath, push)
	if rear:
		center += Vector3(.045,-.014,-gap)
	else:
		center += Vector3(-.018,-.012,.008*drive*cos(beat*2.))
	rig.set_bone_pose_position(joints.Hips,center)
	var tilt := (.045+.089*drive)*sin(t-.54)
	orient("Hips",Basis.from_euler(Vector3(tilt,.064*cos(t),-.058*wave)))
	var lean := .065 if rear else .206
	lean += .028*breath + drive*.095*sin(t-1.05)
	orient("Spine",Basis.from_euler(Vector3(lean,0,.035*wave)))
	orient("Chest",Basis.from_euler(Vector3(lean*.73,.12 if not rear else -.09,.04*cos(t))))
	rig.set_bone_pose_position(joints.Chest,Vector3.UP*(rest.Chest.origin.y-rest.Spine.origin.y+.005*breath))
	var turn := .29-.34*ease if rear else .80-.27*ease
	var nod := .22 if rear else -.14
	var roll := .16 if rear else -.14
	var head := Vector3(nod+.09*breath+.12*drive*sin(t-.8),turn+.12*cos(t-.38),roll+.07*wave)
	orient("Neck",Basis.from_euler(head*.39))
	orient("Head",Basis.from_euler(head))
	for side in ["Left","Right"]:
		var s := 1. if side=="Left" else -1.
		var foot := Vector3(s*.14,.06,s*.041+.126)
		if rear:
			foot = Vector3(.045+s*.195,.12,-.273-s*.044)
		reach(side,false,foot,Vector3(s*.46,0,1),Basis(Vector3.UP,s*.16))
	face(t,time,drive,ease,breath)


func arms(front: Vector3, beat: float, drive: float) -> void:
	for side in ["Left","Right"]:
		var s := 1. if side=="Left" else -1.
		var goal := front + Vector3(s*.171,.143+.018*s,-.017)
		var pole := Vector3(s*.84,-.75,-.68)
		var wrist := Vector3(-1.17, -s*.33,0)
		if not rear:
			goal = front + Vector3(s*.205,.234+.015*s,.068)
			pole = Vector3(s*.68,-.8,-.57)
			wrist = Vector3(-1.08,-s*.64,-s*.19)
			if s < 0:
				goal = joint("Chest") + Vector3(-.14,.165,.147)
				pole = Vector3(-.56,-1.,.34)
				wrist = Vector3(-2.94,.16,.54)
		goal.y += (.018+.024*drive)*sin(beat-.5*s) if rear else .016*sin(beat-.5*s)
		reach(side,true,goal,pole,Basis.from_euler(wrist))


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
		actor.parts[hair].set_instance_shader_parameter("drift",.65*sin(t-.89)+.22*breath)
