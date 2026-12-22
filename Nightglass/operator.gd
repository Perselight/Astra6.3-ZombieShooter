extends Node3D

const Kit = preload("res://equipment.gd")
const F = preload("res://forms.gd")
const Model = preload("res://viewmodel.gd")
const RADIUS := 0.295
const FLAT := Vector3(1,0,1)
const RELOAD_CUES := [
	[[0.12,"unclip"],[0.61,"insert"],[0.84,"slide"]],
	[[0.16,"cylinder"],[0.34,"cases"],[0.63,"load"],[0.84,"insert"]],
	[[0.16,"cylinder"],[0.34,"cases"],[0.63,"load"],[0.84,"insert"]], [],
	[[0.13,"unclip"],[0.58,"insert"],[0.81,"bolt"]],
	[[0.13,"unclip"],[0.58,"insert"],[0.81,"bolt"]],
	[[0.1,"cover"],[0.25,"unclip"],[0.47,"insert"],[0.63,"belt"],[0.84,"cover"],[0.92,"bolt"]]
]

var game
var camera := Camera3D.new()
var view := Model.new()
var body: Node3D
var torso: Node3D
var legs: Array = []
var limp_arms: Array = []
var condition := 100.0
var loss := 0.0
var treated := false
var applying := 0.0
var arms := [true,true]
var feet := [true,true]
var slot := Kit.PISTOL
var trigger := false
var sights := false
var aim := 0.0
var reloading := false
var progress := 0.0
var stroke := 0
var stroke_clock := 0.0
var knife_contact := -1.0
var sprinting := false
var sprint_pose := 0.0
var crouching := false
var crawling := false
var limping := false
var eye := 1.635
var pitch := 0.0
var yaw := 0.0
var stride := 0.0
var stride_power := 0.0
var motion := Vector3.ZERO
var speed := 0.0
var shove := Vector3.ZERO
var kick := 0.0
var rise := 0.0
var shot_age := 1.0
var hurt_flash := 0.0
var breathing := 0.0
var breath_timer := 1.3
var sway := Vector2.ZERO
var switch_time := 0.0

func setup(controller) -> void:
	game = controller
	position = game.arena.start
	camera.near = 0.032
	camera.far = 66.0
	add_child(camera)
	camera.current = true
	build_body()
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	layer.add_child(viewport)
	var image := TextureRect.new()
	image.texture = viewport.get_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resize_weapon(viewport)
	get_viewport().size_changed.connect(resize_weapon.bind(viewport))
	viewport.add_child(view)
	view.setup(self)
	render_pose()
	animate_body()

func resize_weapon(viewport: SubViewport) -> void:
	viewport.size = get_window().size.max(Vector2i(64,64))

func build_body() -> void:
	body = F.node(self)
	var cloth := F.finish("364852",0,0.84,F.WEAVE)
	var fabric := F.finish("25353c",0,0.8,F.WEAVE)
	var boot := F.finish("151e24",0.08,0.54,F.RUBBER)
	var line := F.finish("e49936",0.16,0.45,F.WEAVE)
	var steel := F.finish("64747b",0.58,0.33)
	torso = F.node(body)
	F.instance(torso,F.lathe([Vector4(0,0.185,0.117,0),Vector4(0.17,0.168,0.122,0),
		Vector4(0.33,0.225,0.135,0),Vector4(0.46,0.23,0.119,0)]),Vector3.ZERO,cloth)
	F.box(torso,Vector3(0,0.297,-0.089),Vector3(0.354,0.302,0.134),fabric)
	F.box(torso,Vector3(0,0.09,-0.035),Vector3(0.394,0.083,0.215),boot)
	F.box(torso,Vector3(0,0.09,-0.153),Vector3(0.093,0.071,0.028),steel)
	for i in 2:
		var s := i*2-1
		var x := s*0.108
		for h in [0.26,0.328,0.396]:
			F.box(torso,Vector3(x*0.74,h,-0.171),Vector3(0.135,0.033,0.019),boot)
		F.box(torso,Vector3(x*1.4,0.414,-0.125),Vector3(0.053,0.146,0.105),boot)
		F.box(torso,Vector3(x*1.4,0.44,-0.181),Vector3(0.056,0.019,0.012),line)
		var thigh := F.node(body)
		F.rod(thigh,Vector3.ZERO,Vector3.DOWN*0.428,0.103,cloth,16,0.77)
		F.box(thigh,Vector3(s*0.078,-0.192,0),Vector3(0.087,0.17,0.164),fabric)
		F.box(thigh,Vector3(s*0.092,-0.166,-0.01),Vector3(0.086,0.041,0.179),boot)
		var calf := F.node(thigh,Vector3.DOWN*0.404)
		F.rod(calf,Vector3.ZERO,Vector3.DOWN*0.39,0.083,fabric,16,0.75)
		F.ball(calf,Vector3(0,0,-0.055),Vector3(0.16,0.189,0.123),boot)
		F.box(calf,Vector3(0,0.033,-0.114),Vector3(0.097,0.016,0.011),steel)
		var sole := F.node(calf,Vector3.DOWN*0.384)
		F.rod(sole,Vector3.UP*0.117,Vector3.DOWN*0.046,0.076,boot)
		F.ball(sole,Vector3(0,-0.029,-0.076),Vector3(0.153,0.125,0.325),boot)
		F.box(sole,Vector3(0,-0.069,-0.069),Vector3(0.133,0.034,0.293),fabric)
		for j in 4:
			F.box(sole,Vector3(0,0.036,-0.065-j*0.023),Vector3(0.081,0.015,0.011),cloth)
		legs.append([thigh,calf,sole])
		var arm := F.node(body)
		F.rod(arm,Vector3.ZERO,Vector3.DOWN*0.355,0.086,cloth,14,0.78)
		F.rod(arm,Vector3.DOWN*0.315,Vector3(0,-0.625,-0.127),0.072,fabric,14,0.67)
		F.rod(arm,Vector3(0,-0.49,-0.076),Vector3(0,-0.523,-0.09),0.066,line)
		F.ball(arm,Vector3(0,-0.695,-0.139),Vector3(0.089,0.195,0.147),boot)
		limp_arms.append(arm)

func animate_body() -> void:
	var drop := clampf(1.635-eye,0.0,1.24)
	var squat := smoothstep(0.0,0.613,drop)
	var hip := lerpf(0.864,0.472,squat)-stride_power*0.032
	torso.position = Vector3(0,hip,0.076+0.34*drop)
	torso.rotation.x = 0.12-0.39*squat
	if crawling:
		torso.position = Vector3(0,0.176,0.61)
		torso.rotation.x = -1.47
	for i in 2:
		var s := i*2-1
		var step := sin(stride+PI*i)*stride_power
		var nodes: Array = legs[i]
		if crawling:
			nodes[0].position = Vector3(s*0.127,0.18,0.59)
			nodes[0].rotation = Vector3(-1.44,0,0)
			nodes[1].rotation = Vector3(-0.18,0,0)
			nodes[2].rotation = Vector3(0.38,0,0)
		else:
			var start := Vector3(s*0.127,hip,0.014+0.164*squat)
			var lift := maxf(0,-cos(stride+PI*i))*stride_power*0.112
			var foot := Vector3(s*0.134,0.087+lift,-0.074)+motion*step*0.235
			if not feet[i]:
				foot = Vector3(s*0.15,0.089,0.141)+motion*step*0.065
			var delta := foot-start
			var axis := delta.normalized()
			var span := minf(0.787,delta.length())
			var run := (0.404*0.404-0.384*0.384+span*span)/(2*span)
			var bend := Vector3(s*0.21,0,-1).slide(axis).normalized()
			var knee := start+axis*run+bend*sqrt(maxf(0,0.404*0.404-run*run))
			var shin := F.along(knee-foot)
			nodes[0].position = start
			nodes[0].basis = F.along(start-knee)
			nodes[1].basis = nodes[0].basis.inverse()*shin
			nodes[2].basis = shin.inverse()*Basis(Vector3.UP,-s*0.13)
		limp_arms[i].visible = not arms[i]
		limp_arms[i].position = Vector3(s*0.27,eye-0.22,-0.124)
		limp_arms[i].rotation.x = 1.2+step*0.018 if crawling else 0.22+step*0.19+drop*0.61

func usable() -> bool:
	return arms[0] or arms[1]

func can_care() -> bool:
	return loss>0 and not treated

func care() -> void:
	if not can_care(): return
	loss *= 0.2
	treated = true
	applying = 1.07
	cancel_action()
	game.sound.play("care")
	game.notify("Emergency care  /  Loss reduced 80%",1.8)

func hurt(amount: float, drain: float, blow: Vector3) -> void:
	condition = maxf(0,condition-amount)
	loss += drain
	shove += blow
	hurt_flash = 1.0
	game.sound.play("hit")

func impair(side: int, high: bool) -> void:
	if high:
		arms[side] = false
		cancel_action()
		switch_time = 0.29
	else:
		feet[side] = false
	hurt(10.0,0.73,Vector3.ZERO)
	var label := "Left" if side==0 else "Right"
	game.notify(label+(" arm impaired" if high else " leg impaired"),1.8)

func limb_point(side: int, high: bool) -> Vector3:
	var y := eye*0.793 if high else minf(0.407,eye*0.39)
	return to_global(Vector3((side*2-1)*(0.257 if high else 0.118),y,-0.107 if high else 0.0))

func block(pos: Vector3, r: float) -> Vector3:
	var d := (pos-position)*FLAT
	var sum := r+RADIUS
	if d.length_squared()<sum*sum:
		if d.is_zero_approx(): d = Vector3.RIGHT*0.00001
		return pos+d.normalized()*(sum-d.length())
	return pos

func look(relative: Vector2) -> void:
	var sensitivity := 0.00203*lerpf(1,0.56,aim)
	yaw = wrapf(yaw-relative.x*sensitivity,-PI,PI)
	pitch = clampf(pitch-relative.y*sensitivity,-1.526,1.5)
	sway = (sway+relative*0.00031).limit_length(0.048)
	render_pose()

func render_pose() -> void:
	rotation.y = yaw
	var limp := 0.0
	if limping:
		limp = (0.045+0.04*stride_power*sin(stride))*(1 if feet[0] else -1)
	var bob := sin(stride*2.0)*stride_power*0.018*(1.0-aim*0.73)
	var breath := sin(game.time*(2.19+breathing))*0.004*(1.0+breathing)
	var lean := smoothstep(0.62,1.53,-pitch)
	camera.position = Vector3(0.023*stride_power*sin(stride),eye+bob+breath,-0.098-0.16*lean)
	var shake := hurt_flash*0.064
	camera.rotation = Vector3(pitch+rise+shake*sin(game.time*47),shake*0.68*cos(game.time*36),
		limp+sin(stride)*0.008*stride_power+shake*sin(game.time*24))
	camera.fov = lerpf(76.0,54.0,aim)
	view.animate()

func cancel_action() -> void:
	trigger = false
	reloading = false
	progress = 0
	stroke = 0
	knife_contact = -1

func equip(item: int) -> void:
	if not usable() or item==slot: return
	cancel_action()
	slot = item
	aim = 0
	kick = 0
	shot_age = 1
	switch_time = 0.21
	view.equip()
	game.sound.play("equip")

func reload() -> void:
	if slot==Kit.KNIFE or not usable() or reloading or sprinting or applying>0:
		return
	if game.gear.rounds[slot]==Kit.CAPACITY[slot]: return
	cancel_action()
	reloading = true
	aim = 0

func button(index: int, down: bool) -> void:
	if index==MOUSE_BUTTON_RIGHT:
		sights = down and slot!=Kit.KNIFE
		if slot==Kit.KNIFE and down:
			knife(2)
	elif index==MOUSE_BUTTON_LEFT:
		if not down:
			trigger = false
		elif slot==Kit.KNIFE:
			knife(1)
		elif can_attack():
			trigger = slot>=Kit.AK
			fire(false)

func can_attack() -> bool:
	return usable() and not reloading and not sprinting and applying<=0

func knife(style: int) -> void:
	if not can_attack() or stroke!=0 or game.time<game.gear.ready_at[slot]: return
	stroke = style
	stroke_clock = 0.0
	knife_contact = -1
	game.gear.ready_at[slot] = game.time+(0.48 if style==1 else 0.56)
	game.sound.play("slash",null,0.0,1.0 if style==1 else 0.76)

func advance_blade(dt: float) -> void:
	var old := stroke_clock
	stroke_clock = minf(1.0,stroke_clock+dt/(0.48 if stroke==1 else 0.56))
	if knife_contact<0 and stroke_clock>=0.18 and old<0.69:
		var samples := maxi(1,ceili((stroke_clock-old)*68.0))
		for i in samples:
			var t := lerpf(old,stroke_clock,float(i+1)/samples)
			var sweep := smoothstep(0.18,0.69,t)
			var reach := sin(sweep*PI)
			var dir := -camera.global_basis.z
			if stroke==1:
				dir = (dir+camera.global_basis.x*(0.52-sweep)*(1.04 if arms[1] else -1.04)).normalized()
			var length := 0.56+reach*(0.44 if stroke==1 else 0.565)
			if game.trace(camera.global_position,dir,length,stroke):
				knife_contact = t
				break
	if stroke_clock>=1.0:
		stroke = 0
		knife_contact = -1.0

func fire(held: bool) -> void:
	var gear = game.gear
	if not can_attack() or gear.ready_at[slot]>game.time+0.000001:
		return
	if gear.rounds[slot]<=0:
		trigger = false
		game.sound.play("dry")
		return
	var interval: float = 1.0/gear.rate(slot)
	var from: float = maxf(game.time-1.0/60.0,gear.ready_at[slot]) if held else game.time
	gear.ready_at[slot] = from+interval
	gear.rounds[slot] -= 1
	if gear.rounds[slot]==0:
		trigger = false
	var origin := camera.global_position
	var direction := -camera.global_basis.z
	game.trace(origin,direction,40.0)
	var force: float = Kit.KICK[slot]*(1.0 if arms[0] and arms[1] else 1.24)*(1.0-aim*0.53)
	kick = minf(0.55,kick+force)
	rise = minf(0.21,rise+force*0.32)
	shot_age = 0
	game.sound.play("gun%d" % slot)
	game.effects.muzzle(camera,slot,arms[1],aim)

func handle_weapon(dt: float) -> void:
	applying = maxf(0,applying-dt)
	switch_time = maxf(0,switch_time-dt)
	kick *= exp(-dt*10.7)
	rise *= exp(-dt*8.9)
	shot_age += dt
	sway *= exp(-dt*12.0)
	if reloading:
		var before := progress
		progress = minf(1.0,progress+dt/Kit.RELOAD[slot])
		for cue in RELOAD_CUES[slot]:
			if before<cue[0] and progress>=cue[0]:
				game.sound.play(cue[1])
		if progress>=0.999999:
			game.gear.rounds[slot] = Kit.CAPACITY[slot]
			reloading = false
			progress = 0
	elif stroke:
		advance_blade(dt)
	elif trigger and slot>=Kit.AK:
		fire(true)

func move(dt: float, input: Vector2, crouch: bool, sprint: bool) -> void:
	limping = feet[0]!=feet[1]
	crawling = not feet[0] and not feet[1]
	crouching = not crawling and (crouch or not game.arena.can_fit(position,RADIUS,1.78))
	var aiming := sights and slot!=Kit.KNIFE and can_aim()
	if slot!=Kit.KNIFE:
		aim = move_toward(aim,1.0 if aiming else 0.0,dt/Kit.AIM_TIME[slot])
	sprinting = sprint and input.length_squared()>0 and not (limping or crawling or crouching or aiming or aim>0.01)
	sprint_pose = move_toward(sprint_pose,1.0 if sprinting else 0.0,dt*7.8)
	if sprinting:
		cancel_action()
	var target_eye := 0.428 if crawling else (1.022 if crouching else 1.635)
	eye = move_toward(eye,target_eye,dt*3.83)
	speed = 6.8 if sprinting else 3.9
	if limping: speed *= 0.5
	if crouching: speed = minf(1.92,speed)
	if crawling: speed = 1.16
	speed *= 1.0-aim*0.38
	if input.is_zero_approx(): speed = 0
	motion = Vector3(input.x,0,input.y).normalized()
	var world_motion := basis*motion
	var proposed := position+(world_motion*speed+shove)*dt
	shove *= exp(-dt*6.2)
	for w in game.walkers:
		proposed = w.obstruct(proposed,RADIUS)
	var height := 0.55 if crawling else (1.17 if crouching else 1.78)
	var next: Vector3 = game.arena.constrain(proposed,RADIUS,height)
	var dist := position.distance_to(next)
	position = next
	var old := stride
	stride += dist*(1.56 if sprinting else (2.94 if limping else 2.08))
	stride_power = move_toward(stride_power,clampf(dist/dt/3.9,0,1.37),dt*8.0)
	if int(old/PI)!=int(stride/PI):
		game.sound.play("step",null,-1.0 if sprinting else -5.0,1.09 if sprinting else 1.0)

func can_aim() -> bool:
	return usable() and applying<=0 and not reloading

func step(dt: float) -> void:
	condition = maxf(0.0,condition-loss*dt)
	hurt_flash = maxf(0.0,hurt_flash-2.4*dt)
	var input := Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	move(dt,input,Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	breathing = move_toward(breathing,minf(2.0,loss*0.72+(1.2 if sprinting else 0.0)),dt*0.79)
	breath_timer -= dt
	if breath_timer<=0:
		game.sound.play("breath",null,-12.0+breathing*6.0,0.93+breathing*0.12)
		breath_timer = 2.86-breathing*0.68
	animate_body()
	render_pose()
	handle_weapon(dt)
