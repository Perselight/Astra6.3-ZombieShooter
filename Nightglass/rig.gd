extends Node3D

const F = preload("res://forms.gd")
const Part = preload("res://part.gd")
const DOWN := Vector3.DOWN
const UP := Vector3.UP
const RIGHT := Vector3.RIGHT
const BACK := Vector3.BACK

var w
var parts: Array = []
var shadow: MeshInstance3D
var feet: Array[MeshInstance3D] = []
var elbows := [0.0,0.0]
var knees := [0.0,0.0]
var closure := [0.0,0.0]
var hip := Vector3.ZERO
var spine := Basis.IDENTITY
var floor_dir := Vector3.BACK
var pose_time := 0.0
var head_roll := 0.0
var gait_bias := 0.0

func setup(subject) -> void:
	w = subject
	head_roll = 0.185*cos(w.number*2.16)
	gait_bias = sin(w.number*1.74)
	shadow = F.shadow(self,Vector3(0,0.014,0),1.42,1.08)
	for i in 2:
		feet.append(F.shadow(self,Vector3.ZERO,0.48,0.68))
	for id in 15:
		var piece := Part.new()
		add_child(piece)
		piece.setup(id,w.kind)
		parts.append(piece)

func place(id: int, origin: Vector3, basis_at: Basis) -> void:
	var part = parts[id]
	if part == null:
		return
	var angle: Vector3 = part.spring+part.permanent
	if angle.length_squared()>0.0000005:
		basis_at = Basis.from_euler(Vector3(-angle.z,angle.y,angle.x)*3.3)*basis_at
	part.transform = Transform3D(basis_at,origin+angle*0.4)

func link(id: int, a: Vector3, b: Vector3, back: Vector3) -> void:
	place(id,a,F.along(b-a,back))

func pose(dt: float, flex: bool, curl: bool) -> void:
	if not parts[0]:
		visible = false
		return
	var gait: float = w.stride
	var pace: float = w.pace
	var fall: float = smoothstep(0,1,w.fall)
	var getup: float = sin(w.fall*PI) if w.rising else 0.0
	if not w.dead() and w.unconscious<=0 and not w.incapacitated:
		pose_time = w.game.time + w.number*1.11
	var t := pose_time
	var sway := sin(gait)*pace*0.045+sin(t*1.47)*0.009
	var bounce := absf(sin(gait))*pace*0.033
	var lean: float = 0.115 + pace*(0.27 if w.kind==3 else 0.075)+sin(t*2.14)*0.019+gait_bias*0.044*pace
	floor_dir = (w.basis.inverse()*w.fall_dir).normalized()
	var tilt := Basis(UP.cross(floor_dir).normalized(),fall*1.49)
	var contact: float = w.strike_fraction()
	hip = Vector3(sway,lerpf(0.923+bounce,0.19,fall)-getup*0.153,-0.105*contact)
	var slump: Vector3 = w.torque
	spine = tilt*Basis.from_euler(Vector3(-lean*(1.0-fall)-getup*0.52-contact*0.23,0.09*sin(gait)*pace,
		-sway*1.6+0.035+0.06*sin(t))* (1.0-fall*0.64)+slump)
	var chest := hip + spine.y*0.047
	place(0,hip-tilt.y*0.125,tilt)
	place(1,chest,spine)
	var neck := chest+spine.y*0.54-spine.z*0.025
	var nod := 0.075+sin(t*1.28)*0.04-pace*0.08*sin(gait+0.23)
	var head := spine*Basis.from_euler(Vector3(nod,-0.08+cos(t)*0.08,head_roll+0.085*sin(t*1.47)))
	if fall>0.7:
		neck.y = maxf(neck.y,0.112-head.y.y*0.213)
	place(2,neck,head)
	shadow.scale = Vector3(0.61+0.38*fall,1.0,0.57+0.88*fall)
	shadow.rotation.y = atan2(floor_dir.x,floor_dir.z)
	for i in 2:
		var side := i*2-1
		var phase := gait+i*PI
		var active: bool = not w.dead() and w.unconscious<=0
		var request := 1.0 if flex and active else 0.0
		elbows[i] = w.actuate(elbows[i],request,i,0,dt)
		closure[i] = w.actuate(closure[i],1.0 if curl and active else 0.0,i,2,dt)
		knees[i] = w.actuate(knees[i],request,i,4,dt)
		leg(i,side,phase,tilt,pace,fall,getup)
		arm(i,side,phase,chest,pace,fall,contact,t)

func leg(i: int, side: int, phase: float, tilt: Basis, pace: float, fall: float, getup: float) -> void:
	var thigh := hip+tilt*Vector3(side*0.097,-0.013,0)
	var lift := maxf(0,sin(phase))*(0.11 if i==0 else 0.068)*pace
	var stride := (0.34 if w.kind==3 else 0.252)*pace
	if w.failed(i,4):
		stride *= 0.34
		lift = 0.0
	var step_z := cos(phase)*stride + side*0.061
	var ankle := Vector3(side*(0.119+0.055*fall),0.132+lift,step_z)
	var laid := thigh-tilt.y*0.787+RIGHT*side*0.125+BACK*side*0.058
	laid.y = 0.104
	ankle = ankle.lerp(laid,fall)
	ankle.y = maxf(0.105,ankle.y-getup*0.22)
	ankle += BACK*getup*0.235
	ankle += (tilt.z*0.31+tilt.y*0.31)*knees[i]
	var reach := (ankle-thigh).limit_length(0.791)
	ankle = thigh+reach
	ankle.y = maxf(ankle.y,0.092)
	var bend := -tilt.z + RIGHT*side*0.26
	bend = bend.slide(reach.normalized()).normalized()
	var length := reach.length()
	var along := (0.422*0.422-0.376*0.376+length*length)/(2.0*maxf(length,0.05))
	var knee := thigh+reach.normalized()*along + bend*sqrt(maxf(0.0,0.422*0.422-along*along))
	knee.y = maxf(knee.y,0.087)
	link(9+i,thigh+tilt.y*0.025,knee,tilt.z)
	link(11+i,knee+tilt.y*0.016,ankle,tilt.z)
	var sole := F.along(DOWN, BACK).slerp(tilt*F.along(DOWN,BACK),fall)
	sole = Basis(UP,-side*0.12)*sole
	place(13+i,ankle+tilt.y*0.025,sole)
	feet[i].visible = parts[13+i]!=null and ankle.y<0.29
	feet[i].position = Vector3(ankle.x,0.012,ankle.z-0.046)

func arm(i: int, side: int, phase: float, chest: Vector3, pace: float, fall: float, contact: float, t: float) -> void:
	var shoulder := chest+spine*Vector3(side*0.216,0.46+i*0.012,0)
	var reach := 0.32+0.21*i + pace*(0.28+0.3*cos(phase))+0.064*sin(t*2+i)
	var bend := 0.27+i*0.29+0.11*sin(t*1.8)
	var spread := 0.16+0.07*pace*sin(phase*0.5+t*0.33)
	reach += side*gait_bias*pace*0.31
	var broken: bool = not w.arm_usable(i)
	if w.arm==i and w.attack>=0:
		var wind: float = smoothstep(0.0,w.windup*0.62,w.attack)
		var rec: float = 1.0-smoothstep(w.windup,w.windup+0.54,w.attack)
		reach = lerpf(reach,1.04+contact*0.62,wind*rec)
		bend = lerpf(bend,1.59*(1.0-contact),wind*rec)
		spread = lerpf(spread,0.92-contact*1.27,wind*rec)
	if broken:
		reach = 0.06+0.11*cos(phase)*pace
		bend = 0.06
		spread = 0.108
	bend += elbows[i]*1.42
	var upper := Vector3(side*spread,-cos(reach),-sin(reach)).normalized()
	var lower := Vector3(-side*0.08,-cos(reach+bend),-sin(reach+bend)).normalized()
	if w.arm==i and contact>0:
		var aim: Vector3 = (w.to_local(w.committed)-shoulder).normalized()
		upper = upper.lerp(aim,contact).normalized()
		lower = lower.lerp(aim,contact).normalized()
	upper = upper.lerp(Vector3(side*0.82,-0.5,0.23),fall).normalized()
	lower = lower.lerp(Vector3(side*0.73,-0.7,-0.45),fall).normalized()
	var elbow := shoulder+upper*0.31
	elbow.y = maxf(0.072,elbow.y)
	var wrist := elbow+lower*0.28
	wrist.y = maxf(wrist.y,0.063)
	link(3+i,shoulder-upper*0.029,elbow,spine.z)
	link(5+i,elbow-lower*0.012,wrist,spine.z)
	var hand := wrist+(lower+DOWN*0.21).normalized()*0.16
	hand.y = maxf(0.041,hand.y)
	link(7+i,wrist-lower*0.009,hand,spine.z)
	if parts[7+i]:
		parts[7+i].curl(closure[i])
