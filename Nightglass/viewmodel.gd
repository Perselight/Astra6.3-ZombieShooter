extends Node3D

const F = preload("res://forms.gd")
const Kit = preload("res://equipment.gd")
const Weapon = preload("res://firearm.gd")
const REST := [
	Vector3(0.152,-0.101,-0.408),Vector3(0.169,-0.11,-0.437),Vector3(0.174,-0.114,-0.452),
	Vector3(0.189,-0.143,-0.411),Vector3(0.208,-0.168,-0.345),Vector3(0.222,-0.173,-0.364),Vector3(0.232,-0.184,-0.386)
]

var player
var camera := Camera3D.new()
var mount: Node3D
var gun
var weapons := {}
var hands: Array[Node3D] = []
var sleeves: Array[Node3D] = []
var glow: OmniLight3D
var cloth = F.finish("394545",0.01,0.87,F.WEAVE)
var rubber = F.finish("121619",0.08,0.78,F.RUBBER)
var leather = F.finish("222b33",0.05,0.66,F.WEAVE)
var seams = F.finish("707771",0.19,0.59)
var stripe = F.finish("edab39",0.09,0.48,F.WEAVE)
var metal = F.finish("5a6266",0.72,0.37)
var key: DirectionalLight3D
var rim: DirectionalLight3D

func setup(p) -> void:
	player = p
	add_child(camera)
	camera.current = true
	camera.near = 0.009
	camera.far = 3.8
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("516678")
	F.studio_reflections(env,p.game.arena.approach)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b0c3d8")
	env.ambient_light_energy = 0.37
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.96
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 0.063
	env.ssao_intensity = 2.8
	env.ssao_power = 1.95
	env.ssao_light_affect = 0.63
	camera.environment = env
	for settings in [[Vector3(-53,-35,0),"daefff",1.65],[Vector3(-22,141,0),"7bd8f5",1.47],
			[Vector3(-33,76,0),"ffd8a0",0.48],[Vector3(30,10,0),"96acc3",0.1]]:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.rotation_degrees = settings[0]
		light.light_color = Color(settings[1])
		light.light_energy = settings[2]
		if not key:
			key = light
			key.shadow_enabled = true
			key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			key.directional_shadow_max_distance = 1.34
			key.shadow_bias = 0.018
			key.shadow_normal_bias = 0.85
			key.light_angular_distance = 1.8
		elif not rim:
			rim = light
			if p.game.arena.approach: rim.light_color = Color("ffa465")
	mount = F.node(self)
	glow = F.light(self,Vector3.ZERO,"ff9835",0,1.65)
	make_arm(-1)
	make_arm(1)
	equip()

func joint(parent: Node3D, a: Vector3, b: Vector3, radius: float, finish) -> void:
	var pad := F.ball(parent,(a+b)*0.5,Vector3.ONE,finish,14)
	pad.basis = F.along(b-a).scaled_local(Vector3(2*radius,a.distance_to(b)+radius*1.35,2*radius))

func make_arm(side: int) -> void:
	var sleeve := F.node(mount)
	sleeves.append(sleeve)
	F.instance(sleeve,F.lathe([Vector4(0,.074,.077,0),Vector4(.14,.081,.083,0),
		Vector4(.29,.072,.072,0),Vector4(.38,.068,.064,0),Vector4(.43,.073,.073,0),
		Vector4(.48,.066,.06,0),Vector4(.64,.059,.059,0),Vector4(.69,.066,.064,0),
		Vector4(.74,.061,.057,0),Vector4(.83,.052,.056,0),Vector4(1,.045,.044,0)]),Vector3.ZERO,cloth)
	for y in [0.59,0.68,0.81,0.89]:
		var r := 0.065 if y<0.73 else 0.058
		F.rod(sleeve,Vector3.UP*y,Vector3.UP*(y+0.056),r,stripe if y==0.68 else leather,20,0.96)
	F.rod(sleeve,Vector3.UP*0.93,Vector3.UP*1.05,0.053,rubber,20,0.91)
	for i in 9:
		var h := 0.732+i*0.02
		F.rod(sleeve,Vector3.UP*h,Vector3.UP*(h+0.009),0.058,rubber,24,0.98)
	F.box(sleeve,Vector3(0.023*side,0.806,0.054),Vector3(0.059,0.25,0.023),leather)
	for j in 4:
		F.box(sleeve,Vector3(0.023*side,0.723+j*0.031,0.066),Vector3(0.044,0.022,0.008),rubber)
		F.box(sleeve,Vector3(0.023*side,0.719+j*0.031,0.071),Vector3(0.034,0.004,0.003),seams)
	for s in [-1,1]:
		for j in 11:
			F.box(sleeve,Vector3(0.023*side+s*0.026,0.703+j*0.02,0.066),Vector3(0.0012,0.012,0.002),seams)
	F.box(sleeve,Vector3(0.023*side,0.876,0.067),Vector3(0.045,0.052,0.006),metal)
	F.box(sleeve,Vector3(0.023*side,0.876,0.071),Vector3(0.042,0.042,0.004),rubber)
	for i in 3:
		F.box(sleeve,Vector3(0.023*side+0.009*(i-1),0.876,0.073),Vector3(0.005,0.025,0.003),stripe).rotation.z = -0.34
	var hand := F.node(mount)
	hands.append(hand)
	F.ball(hand,Vector3(side*0.027,0,0.014),Vector3(0.058,0.109,0.092),leather)
	F.ball(hand,Vector3(side*0.036,-0.003,0.021),Vector3(0.043,0.099,0.075),rubber)
	F.ball(hand,Vector3(side*0.046,0.003,0.026),Vector3(0.028,0.072,0.049),cloth,24)
	joint(hand,Vector3(side*0.021,-0.037,0.028),Vector3(side*0.017,0.028,0.035),0.027,leather)
	var patch := F.node(hand,Vector3(side*0.024,-0.005,0.056))
	patch.rotation = Vector3(-0.144,side*0.42,0)
	F.box(patch,Vector3.ZERO,Vector3(0.039,0.047,0.01),leather)
	F.box(patch,Vector3(0,-0.001,0.006),Vector3(0.034,0.039,0.005),rubber)
	for row in 3:
		joint(hand,Vector3(side*0.058,-0.023+row*0.014,0.021),Vector3(side*0.057,-0.017+row*0.014,0.037),0.0036,rubber)
		F.box(patch,Vector3((row-1)*0.007,0,0.009),Vector3(0.0045,0.019,0.002),stripe).rotation.z = -0.33
	for i in 8:
		F.box(patch,Vector3(-0.014+i*0.004,-0.018,0.008),Vector3(0.002,0.001,0.001),seams)
	F.batch(patch)
	for i in 4:
		var y := 0.034-i*0.021
		var knuckle := Vector3(0.038*side,y,-0.017)
		var first := Vector3(0.024*side,y,-0.037)
		var second := Vector3(-0.008*side,y,-0.039)
		var tip := Vector3(-0.027*side,y+0.001,-0.02)
		if i==0 and side>0:
			first += Vector3(0,0.009,-0.014)
			second += Vector3(0,0.009,-0.015)
		joint(hand,knuckle+Vector3.BACK*0.026,knuckle,0.016,leather)
		joint(hand,knuckle,first,0.0135,leather)
		joint(hand,first,second,0.0125,leather)
		joint(hand,second,tip,0.012,rubber)
		joint(hand,knuckle+Vector3(0.009*side,0,-0.008),knuckle+Vector3(0.01*side,0,0.009),0.0108,rubber)
		F.ball(hand,first,Vector3(0.024,0.023,0.026),rubber)
		for z in [-0.026,-0.018,-0.01]:
			F.box(hand,Vector3(0.053*side,y,z),Vector3(0.004,0.015,0.003),leather)
	var base := Vector3(side*0.02,0.003,0.046)
	var thumb := Vector3(-side*0.023,0.029,0.035)
	joint(hand,base,thumb,0.021,leather)
	joint(hand,thumb,Vector3(-side*0.035,0.037,0.009),0.016,leather)
	joint(hand,Vector3(-side*0.035,0.037,0.009),Vector3(-side*0.033,0.038,-0.014),0.015,rubber)
	F.ball(hand,thumb,Vector3(0.036,0.034,0.036),leather)
	F.batch(hand)
	F.batch(sleeve)

func equip() -> void:
	if gun: gun.visible = false
	if not weapons.has(player.slot):
		var model := Weapon.new()
		mount.add_child(model)
		model.build(player.slot)
		weapons[player.slot] = model
	gun = weapons[player.slot]
	gun.visible = true

func animate() -> void:
	if not gun: return
	mount.visible = player.usable()
	if not mount.visible: return
	mount.scale.x = 1.0 if player.arms[1] else -1.0
	var slot: int = player.slot
	var sight: float = smoothstep(0,1,player.aim)
	var t: float = player.game.time
	var location: Vector3 = player.position
	var lamp := cos(location.z*PI/2.0)
	key.light_energy = 1.45+0.32*lamp
	key.rotation.y = -0.55+sin(player.yaw)*0.31+location.x*0.024
	rim.light_energy = 1.06+0.35*cos(location.x*PI/3.0)
	rim.rotation.y = 2.41+sin(player.yaw+1.3)*0.41
	if player.game.arena.approach:
		key.light_color = Color("ffbb86").lerp(Color("dbf0fc"),smoothstep(-2.0,8.0,location.z))
	var reload_t: float = player.progress if player.reloading else 0.0
	var handling := smoothstep(0,0.16,reload_t)-smoothstep(0.82,1.0,reload_t)
	var step: float = player.stride_power*(1.0-sight)
	var phase: float = player.stride
	var low: float = player.sprint_pose
	low += (smoothstep(0,0.21,player.applying)-smoothstep(0.94,1.07,player.applying))+player.switch_time*3.6
	var aimed := Vector3(0,-Weapon.SIGHT[slot]-0.0015,-0.385 if slot<4 else -0.344)
	var pos: Vector3 = REST[slot].lerp(aimed,sight)
	var rot := Vector3(0.059,0.131,-0.076)*(1.0-sight)
	if slot>=Kit.AK:
		rot.y += 0.026*(1.0-sight)
	camera.fov = lerpf(57.0,50.0,sight)
	var sway: Vector2 = player.sway*(1.0-sight)
	pos += Vector3(0.014*sin(phase)*step-sway.x*0.52,0.009*cos(phase*2)*step+sway.y*0.5,0)
	pos.y += sin(t*2.23)*0.0027*(1.0+player.breathing)*(1.0-sight)
	pos += Vector3(-0.026,-0.137,0.021)*low
	rot += Vector3(-0.29,0.38,-0.32)*low
	rot.z += sin(phase)*step*0.052
	rot.x += player.kick
	pos.z += player.kick*0.39
	pos.y += player.kick*0.05
	pos += Vector3(-0.063,0.052,-0.065)*handling
	rot += Vector3(0.39,0.49,-0.72)*handling
	if slot==Kit.SAW:
		rot += Vector3(-0.57,-0.41,0.56)*handling
		pos += Vector3(0.016,0.042,-0.095)*handling
	elif slot==Kit.MAGNUM or slot==Kit.TITAN:
		rot += Vector3(-0.21,-0.34,0.41)*handling
		pos += Vector3(0.014,-0.025,-0.062)*handling
	if slot==Kit.KNIFE:
		rot += Vector3(0.84,0.06,-0.28)
		if player.stroke:
			var f: float = player.stroke_clock
			if player.knife_contact>=0:
				f = minf(f,player.knife_contact)
			var extension := sin(smoothstep(0.06,0.85,f)*PI)
			var back := 1.0-smoothstep(0.68,1.0,player.stroke_clock)
			if player.stroke==1:
				var sweep := smoothstep(0.15,0.69,f)
				pos += Vector3(0.061-0.343*sweep,0.088*extension,-0.192*extension)*back
				rot += Vector3(-0.55*extension,-0.61+sweep*1.27,-1.31*extension)*back
			else:
				pos += Vector3(-0.174,0.123,-0.302)*extension*back
				rot += Vector3(-0.875,-0.17,0.84)*extension*back
	gun.position = pos
	gun.rotation = rot
	gun.cycle(player,reload_t)
	if gun.flash and gun.flash.visible:
		glow.position = gun.flash.global_position
		glow.light_energy = 1.15
	else:
		glow.light_energy = 0
	var hold: Vector3 = gun.support
	if handling>0:
		var destination: Vector3 = Vector3(-0.025,-0.14,0.043)+gun.magazine.position
		if slot==1 or slot==2:
			var loading := smoothstep(0.38,0.58,reload_t)-smoothstep(0.64,0.74,reload_t)
			destination = Vector3(-0.113,-0.159,0.021)
			destination += Vector3(0,0.065,0.057)*loading
		elif slot>=4:
			destination = Vector3(-0.047,-0.131,-0.162)+gun.magazine.position
			if slot==Kit.SAW:
				var feed := 1.0-smoothstep(0.16,0.23,reload_t)+smoothstep(0.48,0.57,reload_t)
				destination = destination.lerp(Vector3(-0.121,0.041,-0.185),feed)
				destination.y += 0.095*(smoothstep(0.65,0.72,reload_t)-smoothstep(0.74,0.88,reload_t))
			else:
				destination = destination.lerp(Vector3(0.078,-0.004,-0.132+gun.moving.position.z),smoothstep(0.62,0.75,reload_t))
		hold = hold.lerp(destination,handling)
	var one_hand: bool = not player.arms[0] or not player.arms[1]
	for i in 2:
		var active: bool = i==1 or not one_hand
		sleeves[i].visible = active
		hands[i].visible = active
		if not active: continue
		var grip: Vector3 = gun.primary if i==1 else hold
		var palm: Vector3 = gun.transform*grip
		var angle := -0.24 if i==1 else -0.13
		hands[i].basis = gun.basis*Basis(Vector3.RIGHT,angle)
		if i==0 and slot<Kit.KNIFE:
			hands[i].basis *= Basis(Vector3.UP,-0.14)*Basis(Vector3.BACK,0.27)
		if i==0 and slot>=4:
			hands[i].basis = gun.basis*Basis(Vector3.RIGHT,-1.43)*Basis(Vector3.FORWARD,-0.27)
			palm += Vector3(-0.013,0.016,0)*(1.0-handling)
		if slot==Kit.KNIFE:
			if i==0:
				hands[i].basis = Basis.from_euler(Vector3(-0.51,-0.9,-0.45))
				palm = Vector3(-0.201,-0.195,-0.427)+Vector3(0.005*step*sin(phase),-low*0.108,0)
			else:
				hands[i].basis = gun.basis*Basis(Vector3.RIGHT,-PI/2)
		hands[i].position = palm
		var side := i*2-1
		var wrist: Vector3 = palm+hands[i].basis*Vector3(side*0.025,-0.029,0.034)
		var elbow := Vector3(0.249*side,-0.299,-0.103)
		var axis := wrist-elbow
		sleeves[i].position = elbow
		sleeves[i].basis = F.along(axis).scaled_local(Vector3(1.0,axis.length(),1.0))
