extends Node3D

const F = preload("res://forms.gd")
const Weapon = preload("res://firearm.gd")
const Kit = preload("res://equipment.gd")
const PanelShader = preload("res://panels.gdshader")
const STEEL := "52636a"
const CARBON := "202d36"
const INK := "121e28"
const PALE := "b4c8c8"
const CYAN := "64f2ef"
const GOLD := "ffb33e"
const RED := "fe6046"
const HIGH := 8.4
const SHOP := Vector3(-3.55, 0.55, 12.5)
const SHOP_SIZE := Vector3(1.65, 1.1, 5.0)

var game
var approach: bool
var half_x: float
var half_z: float
var start: Vector3
var structure: Node3D
var solids: Array[AABB] = []
var blocks: Array[AABB] = []
var moving_surfaces := {}
var routes: Array = []
var pads: Array = []
var route_clock := 0.0
var panels := {}
var white = F.mat("ddfaff", 0, 0.4, 3.6)
var aqua = F.mat(CYAN, 0, 0.3, 2.1)
var amber = F.mat(GOLD, 0, 0.3, 2.0)
var rail = F.finish(STEEL, 0.67, 0.34)
var iron = F.finish(CARBON, 0.6, 0.48)
var rubber = F.finish(INK,0.17,0.72,F.RUBBER)
var marking = F.finish("e8a738", 0.24, 0.52)
var zinc = F.finish("a4adae",0.75,0.25)
var red = F.mat("ff381c",0.2,0.32,3.4)
var fans: Array[Node3D] = []
var motes: GPUParticles3D
var status_lights: Array[OmniLight3D] = []
var range_markers: Array[MeshInstance3D] = []

func setup(controller) -> void:
	game = controller
	approach = game.room == game.APPROACH
	half_x = 12.0 if approach else 10.0
	half_z = 17.0 if approach else 12.5
	start = Vector3(0, 0, 12.5 if approach else 8.6)
	structure = F.node(self)
	lighting()
	shell()
	if approach:
		hall()
		routes = [graph(0.355), graph(0.68)]
	else:
		lanes()
	gantries()
	dust()
	F.batch(structure)

func lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("293946")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8ea3bd" if approach else "89b2c9")
	env.ambient_light_energy = 0.21
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.54
	env.glow_bloom = 0.028
	env.glow_hdr_threshold = 1.45
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.015 if approach else 0.012
	env.volumetric_fog_albedo = Color("ffdeba" if approach else "a9d5f0")
	env.volumetric_fog_length = 42
	env.volumetric_fog_ambient_inject = 0.11
	env.volumetric_fog_anisotropy = 0.34
	env.volumetric_fog_detail_spread = 1.5
	env.volumetric_fog_temporal_reprojection_amount = 0.78
	env.ssr_enabled = true
	env.ssr_max_steps = 56
	env.ssr_fade_out = 1.33
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.09
	env.adjustment_saturation = 1.06
	env.ssao_enabled = true
	env.ssao_radius = 0.78
	env.ssao_intensity = 2.25
	env.ssao_power = 1.72
	env.ssao_light_affect = 0.49
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffdcaf" if approach else "c6e4ff")
	key.light_energy = 0.61
	key.light_volumetric_fog_energy = 0.04
	key.light_angular_distance = 0.65
	key.shadow_enabled = true
	key.shadow_bias = 0.035
	key.directional_shadow_max_distance = 40
	add_child(key)
	key.rotation_degrees = Vector3(-61, -32, 0)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("80c4e7")
	fill.light_energy = 0.19
	fill.light_volumetric_fog_energy = 0.05
	add_child(fill)
	fill.rotation_degrees = Vector3(-29, 146, 0)
	for deck in [true, false]:
		var m := ShaderMaterial.new()
		m.shader = PanelShader
		m.set_shader_parameter("grain",F.grain())
		m.set_shader_parameter("paint", Color("46505a" if deck else "394958"))
		m.set_shader_parameter("warm", approach)
		m.set_shader_parameter("deck", deck)
		panels[deck] = m

func downlight(pos: Vector3, tone: String, angle: float, power: float, direction := Vector3(0,-1,-0.05)) -> void:
	var light := SpotLight3D.new()
	light.light_color = Color(tone)
	light.light_energy = power
	light.light_volumetric_fog_energy = 2.4
	light.spot_range = 11.0
	light.spot_angle = angle
	light.spot_angle_attenuation = 0.59
	light.spot_attenuation = 1.28
	add_child(light)
	light.position = pos
	light.look_at(pos+direction)

func dust() -> void:
	motes = GPUParticles3D.new()
	motes.amount = 760
	motes.lifetime = 14.0
	motes.preprocess = 6.0
	motes.position = Vector3(0,3,0)
	motes.visibility_aabb = AABB(Vector3(-half_x,-4,-half_z),Vector3(half_x*2,10,2*half_z))
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(half_x,3.4,half_z)
	motion.direction = Vector3(0.42,0.01,0.24)
	motion.gravity = Vector3(0,-0.006,0)
	motion.initial_velocity_min = 0.044
	motion.initial_velocity_max = 0.22
	motion.spread = 95
	motion.scale_min = 0.004
	motion.scale_max = 0.016
	motes.process_material = motion
	var speck := QuadMesh.new()
	var dust_mat := F.mat("eee1c169" if approach else "d9ffff6a",0,0.9,0.16)
	dust_mat.albedo_texture = F.soft_texture()
	dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dust_mat.billboard_keep_scale = true
	speck.material = dust_mat
	motes.draw_pass_1 = speck
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

func gantries() -> void:
	for s: int in [-1,1]:
		var x := (half_x-1.52)*s
		var depth := half_z*2.0-0.3
		piece(Vector3(x+0.58*s,4.35,0),Vector3(1.53,0.16,depth),iron)
		piece(Vector3(x-0.14*s,4.38,0),Vector3(0.12,0.29,depth),rail)
		for y in [4.88,5.32]:
			F.rod(structure,Vector3(x,y,-half_z),Vector3(x,y,half_z),0.032,marking,10)
		for z in range(-int(half_z)+1,int(half_z),2):
			piece(Vector3(x,4.84,z),Vector3(0.065,1.03,0.066),rail)
			piece(Vector3(x,4.53,z),Vector3(0.096,0.21,0.105),iron)
			piece(Vector3(x+0.68*s,3.82,z),Vector3(0.12,1.59,0.115),iron).rotation.z = s*0.92
			piece(Vector3(x-0.211*s,4.38,z),Vector3(0.04,0.055,1.87),marking)
		for z in range(-int(half_z)+3, int(half_z),8):
			var window := (half_x-0.085)*s
			piece(Vector3(window,4.94,z),Vector3(0.19,1.0,3.36),rubber)
			for j in 4:
				piece(Vector3(window-0.11*s,4.94,z-1.23+j*0.82),Vector3(0.036,0.84,0.74),F.mat("395b6c",0.41,0.18,0.42))
				piece(Vector3(window-0.14*s,5.28,z-1.23+j*0.82),Vector3(0.022,0.031,0.62),aqua)
			piece(Vector3(x,4.18,z),Vector3(0.39,0.19,1.48),rubber)
			piece(Vector3(x-0.12*s,4.1,z),Vector3(0.16,0.064,1.28),red if approach else aqua)
			downlight(Vector3(x,4.03,z),"ff603d" if approach else "63d8ff",32,5.7,Vector3(-0.31*s,-1,0))
		for z in range(-int(half_z)+1,int(half_z),8):
			var start_x := 3.0*s
			for k in 2:
				var prev := Vector3(start_x,7.01,z+k*0.07)
				for j in range(1,11):
					var t := j*0.1
					var v := Vector3(start_x,7.01-(0.82+k*0.24)*sin(t*PI),z+4.0*t+k*0.07)
					F.rod(structure,prev,v,0.027 if k==0 else 0.016,rubber,8)
					prev = v
		for z in [-half_z,half_z]:
			fan(Vector3(s*(half_x-1.27),5.92,z-signf(z)*0.39))

func fan(at: Vector3) -> void:
	var axis := Vector3.FORWARD*signf(at.z)
	F.rod(structure,at-axis*0.12,at,1.01,rubber,36)
	F.hoop(structure,at,0.96,0.066,rail).rotation.x = PI/2
	var rotor := F.node(self,at+axis*0.033)
	for i in 8:
		var blade := F.box(rotor,Vector3.UP.rotated(Vector3.BACK,i*PI/4)*0.51,Vector3(0.244,0.75,0.1),iron)
		blade.rotation = Vector3(0,0.41,i*PI/4+0.18)
	F.batch(rotor)
	fans.append(rotor)
	F.rod(structure,at,at+axis*0.19,0.19,rail,24)
	for i in 6:
		F.hoop(structure,at+axis*0.15,0.24+i*0.13,0.009,rail).rotation.x = PI/2
	for i in 4:
		piece(at+axis*0.177,Vector3(0.019,1.92,0.022),iron).rotation.z = i*PI/4

func piece(pos: Vector3, size: Vector3, material, solid := false) -> MeshInstance3D:
	if solid:
		var box := AABB(pos - size*0.5, size)
		solids.append(box)
		blocks.append(box)
	var mesh := F.box(structure, pos, size, material)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func surface(pos: Vector3, size: Vector3, material) -> MeshInstance3D:
	solids.append(AABB(pos-size*0.5,size))
	return piece(pos,size,material)

func paint(x: float, z: float, width: float, length: float, material, yaw := 0.0) -> void:
	piece(Vector3(x, 0.004, z), Vector3(width, 0.006, length), material).rotation.y = yaw

func bolt(center: Vector3, normal: Vector3, radius := 0.027) -> void:
	F.rod(structure,center,center+normal*0.011,radius,zinc,6)
	F.rod(structure,center+normal*0.011,center+normal*0.012,radius*0.51,rubber,6)

func corners(at: Vector3, span: Vector2, normal:=Vector3.BACK) -> void:
	for side in [-1,1]:
		for vertical in [-1,1]:
			bolt(at+normal.cross(Vector3.UP)*side*span.x+Vector3.UP*vertical*span.y,normal)

func floor_text(text: String, x: float, z: float, height: float, tone) -> void:
	F.label(structure, text, Vector3(x, 0.014, z), height, tone).rotation.x = -PI/2

func ring(center: Vector3, radius: float, glow, tone) -> void:
	F.hoop(structure, center + Vector3.UP*0.005, radius, 0.019, glow)
	F.hoop(structure, center, radius+0.14, 0.026, iron)
	for j in 32:
		var ang := j*PI/16
		var wide := j%4 == 0
		paint(center.x+sin(ang)*(radius+0.23), center.z+cos(ang)*(radius+0.23),
			0.052 if wide else 0.024, 0.30 if wide else 0.075, tone, ang)
		if wide:
			var at := center+Vector3(sin(ang),0,cos(ang))*(radius-0.105)
			paint(at.x,at.z,0.22,0.041,tone,ang)
			bolt(at,Vector3.UP,0.018)

func shell() -> void:
	var x := half_x
	var z := half_z
	piece(Vector3(0,-0.2,0), Vector3(x*2,0.4,z*2), panels[true])
	piece(Vector3(0,HIGH+0.15,0), Vector3(x*2,0.3,z*2), iron)
	solids.append(AABB(Vector3(-x,-1,-z), Vector3(2*x,1,2*z)))
	solids.append(AABB(Vector3(-x,HIGH,-z), Vector3(2*x,1,2*z)))
	for s in [-1, 1]:
		piece(Vector3(s*(x+0.2),HIGH/2,0), Vector3(0.4,HIGH,z*2), panels[false])
		piece(Vector3(0,HIGH/2,s*(z+0.2)), Vector3(x*2,HIGH,0.4), panels[false])
		solids.append(AABB(Vector3(s*(x+0.5)-0.5,0,-z-1), Vector3(1,HIGH,2*z+2)))
		solids.append(AABB(Vector3(-x-1,0,s*(z+0.5)-0.5), Vector3(2*x+2,HIGH,1)))
		for h in [0.15, 2.95, 5.55, 7.45]:
			piece(Vector3(s*(x-0.12),h,0),Vector3(0.29,0.22,2*z),iron)
			if approach or s==1 or h!=2.95:
				piece(Vector3(0,h,s*(z-0.12)),Vector3(2*x,0.22,0.29),iron)
		for i in 4:
			var a := Vector3(s*(x-0.41), 5.92+i*0.26, -z)
			F.rod(structure,a,a+Vector3.BACK*2*z,0.105,rail if i!=2 else marking)
		piece(Vector3(s*(x-0.23),1.05,0), Vector3(0.12,0.084,2*z),marking)
		piece(Vector3(s*(x-0.26),0.39,0), Vector3(0.08,0.038,2*z),amber if approach else aqua)
		paint(s*(x-0.84), 0, 0.075, 2*z-0.7, marking)
		for i in range(-int(z)+2, int(z), 4):
			var post := Vector3(s*(x-0.25), 3.75, i)
			surface(post, Vector3(0.48,7.5,0.5),iron)
			piece(post - Vector3.RIGHT*s*0.22, Vector3(0.12,7.6,0.29),rail)
			piece(Vector3(s*(x-0.48),1.6,i),Vector3(0.13,1.35,0.087),white)
			for h in [0.51,2.57]:
				piece(Vector3(s*(x-0.38),h,i),Vector3(0.42,0.18,0.56),iron)
				bolt(Vector3(s*(x-0.59),h,i),Vector3.LEFT*s,0.048)
			piece(Vector3(s*(x-0.31),0.79,i+2),Vector3(0.083,0.46,0.72),rail)
			for l in 5:
				piece(Vector3(s*(x-0.356),0.65+l*0.069,i+2),Vector3(0.02,0.045,0.54),rubber)
			piece(Vector3(s*(x-0.5),3.55,i+2),Vector3(0.1,0.94,3.16),rubber)
			for j in 7:
				piece(Vector3(s*(x-0.59),3.2+j*0.119,i+2),Vector3(0.15,0.045,3.12),rail)
			for j in 6:
				paint(s*(x-0.64),i+0.24*j,0.3,0.086,marking,0.5*s)
			if i%8 < 1:
				F.light(self,Vector3(s*(x-1.0),2.1,i), "ff773c" if approach else "36c9de", 3.4,5.0)
		for h in [7.49, 7.86]:
			piece(Vector3(s*3,h,0),Vector3(0.11,0.11,2*z),rail)
	for i in range(-int(z)+1, int(z)+1,4):
		piece(Vector3(0,7.44,i),Vector3(x*2,0.64,0.42),iron)
		piece(Vector3(0,7.1,i),Vector3(x*2,0.11,0.69),rail)
		for s in [-1,1]:
			piece(Vector3(s*(x-1.25),6.36,i),Vector3(0.32,3.0,0.4),rail).rotation.z = -s*0.82
		for lx in [-6.0, 0.0, 6.0]:
			piece(Vector3(lx,6.96,i),Vector3(3.72,0.18,0.8),rubber)
			for line in [-0.22,0.22]:
				var lamp: StandardMaterial3D = F.mat("ffb678",0,0.5,4.5) if approach and i<2 else white
				piece(Vector3(lx,6.845,i+line),Vector3(3.4,0.075,0.13),lamp)
			for j in range(-3,4):
				piece(Vector3(lx+j*0.48,6.78,i),Vector3(0.027,0.066,0.74),iron)
			if i < z - 2:
				var tone := "ffa86a" if approach and i<2 else ("dcf6ff" if lx==0 else "96d8fa")
				F.light(self,Vector3(lx,5.8,i),tone,2.3,7.5).light_volumetric_fog_energy = 0.31
				if (i+int(z)-1)%8==0:
					downlight(Vector3(lx,6.58,i),tone,24.0 if lx==0 else 19.0,9.8,Vector3(-lx*0.038,-1,0.18))
	ring(start, 1.04, amber, marking)
	floor_text("ENTRY   /   0%d" % (game.room+1),0,start.z+1.86,0.25,GOLD)
	for s in [-1,1]:
		paint(s*0.21,start.z-1.67,0.08,0.64,marking,s*-0.88)
		if s==1 or not approach:
			for j in 6:
				paint(s*(1.69+j*0.177),start.z,0.093,0.68,marking,s*-0.52)
	surface(Vector3(0,3.12,z-0.22),Vector3(8.2,1.56,0.28),rubber)
	F.label(structure,"NIGHTGLASS",Vector3(0,3.21,z-0.38),0.54,PALE,PI,18)
	F.label(structure,"QUARANTINE    /    TESTING GROUNDS",Vector3(0,2.68,z-0.38),0.13,GOLD,PI,14)
	for s in [-1,1]:
		piece(Vector3(s*4.02,3.12,z-0.38),Vector3(0.07,1.58,0.05),amber)
		piece(Vector3(s*1.8,1.13,z-0.14),Vector3(0.12,2.26,0.28),rail)
		surface(Vector3(s*0.88,1.12,z-0.04),Vector3(1.7,2.24,0.12),iron)
		piece(Vector3(s*0.88,1.54,z-0.11),Vector3(1.27,0.44,0.04),rubber)

func hall() -> void:
	for lane in 3:
		var x := (lane-1)*6.8
		var z := -half_z
		piece(Vector3(x,2.6,z+0.19),Vector3(5.65,5.2,0.36),iron)
		solids.append(AABB(Vector3(x-2.82,0,z),Vector3(5.64,5.2,0.424)))
		for j in 25:
			piece(Vector3(x,0.1+j*0.19,z+0.37),Vector3(5.17,0.17,0.1),rail)
		var tone := GOLD if lane==1 else RED
		var strips := F.mat(tone,0.12,0.35,3.4)
		for side in [-1,1]:
			piece(Vector3(x+side*2.82,2.6,z+0.3),Vector3(0.34,5.2,0.43),rubber)
			piece(Vector3(x+side*2.77,2.6,z+0.53),Vector3(0.067,4.98,0.056),strips)
			for y in [0.32,1.72,3.21,4.63]:
				piece(Vector3(x+side*2.97,y,z+0.44),Vector3(0.14,0.45,0.27),rail)
				bolt(Vector3(x+side*2.97,y,z+0.58),Vector3.BACK,0.038)
			for j in 7:
				piece(Vector3(x+side*2.56,0.22+j*0.32,z+0.44),Vector3(0.25,0.134,0.054),marking).rotation.z = side*0.62
			piece(Vector3(x+side*1.69,4.98,z+0.55),Vector3(1.61,0.26,0.086),iron)
			for j in 4:
				piece(Vector3(x+side*(1.27+j*0.26),4.99,z+0.609),Vector3(0.183,0.084,0.054),red)
			paint(x+side*1.91,z+1.33,0.24,1.97,rail)
			for j in range(1,7):
				paint(x+side*(0.4+j*0.2),z+0.87,0.09,0.55,marking,side*0.65)
		F.label(structure, "0%d" % (lane+1),Vector3(x,2.65,z+0.45),1.72,PALE)
		F.label(structure, "BULKHEAD   /   LOCKED",Vector3(x,1.43,z+0.455),0.17,tone)
		piece(Vector3(x,4.94,z+0.32),Vector3(5.68,0.48,0.47),rubber)
		piece(Vector3(x,4.85,z+0.56),Vector3(3.65,0.071,0.07),white)
		var alarm := F.light(self,Vector3(x,4.58,z+1.69),tone,8.0,7.9)
		alarm.light_volumetric_fog_energy = 1.3
		status_lights.append(alarm)
		F.light(self,Vector3(x,0.61,z+3.1),tone,2.4,4.7)
		ring(Vector3(x,0,z+3.3),1.25,strips,rail)
		paint(x,z+7,0.09,4.3,rail)
		for side in [-1,1]:
			paint(x+side*2.85,z+6.1,0.09,11.9,marking)
		F.label(structure,"Q  /  0%d" % (lane+1),Vector3(x,6.11,z+0.3),0.5,PALE)
	for side in [-1,1]:
		paint(side*2.38,1.1,0.036,21.9,amber)
		for j in range(-9,11,2):
			paint(side*2.18,j,0.12,0.55,marking)
			paint(side*1.99,j-0.29,0.43,0.043,marking)
			if j%4==1 and j<8: floor_text("%02d M"%(13-j),side*1.75,j,0.113,PALE)
		for z in [-4.2,4.2]:
			crate(Vector3(side*6.42,0,z),Vector3(2.9,1.34,1.48))
		crate(Vector3(side*9.74,0,0),Vector3(1.75,1.86,3.0))
		for z in [-9,-1,7]:
			F.label(structure,"Q  //  APPROACH",Vector3(side*(half_x-0.28),2.2,z),0.19,PALE,-side*PI/2)
			piece(Vector3(side*(half_x-0.21),1.88,z),Vector3(0.055,0.04,2.24),marking)
	# A low maintenance shelf provides a real crouch-height clearance.
	piece(Vector3(10.92,1.42,8.7),Vector3(2.15,0.32,4.6),iron,true)
	piece(Vector3(9.84,1.43,8.7),Vector3(0.065,0.14,4.6),marking)
	floor_text("APPROACH   //   01",0,8.82,0.237,PALE)
	counter()

func crate(base: Vector3, size: Vector3) -> void:
	var center := base + Vector3.UP*size.y*0.5
	var main := piece(center,size,iron,true)
	main.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	F.shadow(structure,base+Vector3.UP*0.011,size.x+1.5,size.z+1.5)
	var half := size*0.5
	for i in 5:
		piece(base+Vector3(0,size.y+0.014,size.z*(0.14*i-0.28)),Vector3(size.x-0.73,0.027,0.054),rail)
	piece(center+Vector3.UP*size.y*0.28,Vector3(size.x+0.055,0.074,size.z+0.04),marking)
	for s: int in [-1,1]:
		piece(center+Vector3.UP*s*(size.y*0.5-0.1),Vector3(size.x+0.045,0.18,size.z+0.045),rail)
		piece(center+Vector3.RIGHT*s*(size.x/2-0.2),Vector3(0.12,size.y+0.025,size.z+0.065),rubber)
		surface(center+Vector3.BACK*s*size.z*0.5,Vector3(size.x-0.7,size.y-0.58,0.04),rubber)
		surface(center+Vector3.RIGHT*s*size.x*0.5,Vector3(0.056,size.y-0.57,size.z-0.44),rail)
		var front := Vector3.BACK*s
		var inset := center+front*(half.z+0.024)
		var side := center+Vector3.RIGHT*s*(half.x+0.036)
		corners(inset,Vector2(half.x-0.41,half.y-0.38),front)
		corners(side,Vector2(half.z-0.307,half.y-0.35),Vector3.RIGHT*s)
		for t in [-1,1]:
			var clasp := inset+Vector3((half.x-0.204)*t,half.y-0.239,0)
			piece(clasp,Vector3(0.21,0.349,0.083),rail)
			piece(clasp+front*0.042,Vector3(0.12,0.23,0.02),rubber)
			piece(clasp+front*0.06+Vector3.DOWN*0.04,Vector3(0.09,0.111,0.021),zinc)
			piece(inset+Vector3((half.x-0.211)*t,0.055,0.027*s),Vector3(0.051,0.142,0.011),amber)
			var brace := inset+Vector3((half.x-0.693)*t,0.0,0.012*s)
			if size.x>2.0:
				piece(brace,Vector3(0.083,size.y-0.53,0.056),iron).rotation.z = -t*0.62
			for j in 4:
				piece(side+Vector3(0,0.106*j-0.163,(half.z-0.43)*t),Vector3(0.014,0.052,0.169),rubber)
		piece(inset,Vector3(0.74,0.36,0.069),iron)
		F.label(structure,"N / 04",inset+front*0.039+Vector3.UP*0.013,0.105,PALE,0 if s==1 else PI)
		for i in 7:
			piece(inset+Vector3((i-3)*0.087,-0.112,s*0.038),Vector3(0.061,0.025,0.014),marking)
		piece(side,Vector3(0.021,0.25,0.38),iron)
		piece(side+Vector3.RIGHT*s*0.02,Vector3(0.022,0.065,0.275),rubber)
		piece(side+Vector3.UP*(half.y-0.136),Vector3(0.049,0.096,0.71),marking)

func counter() -> void:
	piece(SHOP,SHOP_SIZE,rubber,true)
	piece(SHOP+Vector3.UP*0.52,Vector3(1.75,0.12,5.12),rail)
	piece(SHOP+Vector3.UP*0.59,Vector3(1.51,0.04,4.82),iron)
	piece(SHOP+Vector3.RIGHT*0.847+Vector3.UP*0.4,Vector3(0.04,0.055,5.1),amber)
	piece(SHOP+Vector3.RIGHT*0.84-Vector3.UP*0.47,Vector3(0.05,0.09,5.1),aqua)
	F.label(structure,"ARMORY   /   01",Vector3(-2.69,0.57,12.5),0.24,GOLD,PI/2)
	corners(Vector3(-2.716,0.55,12.5),Vector2(2.31,0.32),Vector3.RIGHT)
	for s in [-1,1]:
		for j in 9:
			piece(Vector3(-2.704,0.55,12.5+s*(1.57+j*0.082)),Vector3(0.052,0.4,0.041),rail).rotation.x = 0.27*s
	for z in [10.1,14.9]:
		piece(Vector3(-4.09,1.96,z),Vector3(0.11,1.83,0.11),rail,true)
		piece(Vector3(-4.0,2.08,z),Vector3(0.04,1.42,0.055),amber)
	piece(Vector3(-4.09,2.82,12.5),Vector3(0.24,0.62,4.92),iron,true)
	F.label(structure,"WEAPON  SHOP",Vector3(-3.954,2.82,12.5),0.26,GOLD,PI/2)
	piece(Vector3(-3.51,2.41,8.51),Vector3(2.31,0.54,0.14),rubber,true)
	piece(Vector3(-3.51,2.15,8.59),Vector3(2.31,0.038,0.035),amber)
	corners(Vector3(-3.51,2.41,8.581),Vector2(1.059,0.19))
	for x in [-4.5,-2.52]:
		piece(Vector3(x,4.95,8.51),Vector3(0.052,4.95,0.052),rail)
	F.label(structure,"SHOP   /   E",Vector3(-3.51,2.4,8.59),0.2,GOLD)
	F.label(structure,"SHOP   /   E",Vector3(-3.51,2.4,8.43),0.2,GOLD,PI)
	piece(Vector3(-4,2.48,12.5),Vector3(0.095,0.028,4.67),white)
	var rack := Vector3(-4.08,1.85,12.5)
	surface(rack,Vector3(0.085,1.32,4.64),rubber)
	for j in 13:
		piece(rack+Vector3(0.064,(j-6)*0.091,0),Vector3(0.052,0.043,4.51),iron)
	for j in 4:
		piece(rack+Vector3(0.089,0,j*1.454-2.18),Vector3(0.044,1.29,0.074),rail)
	var slots := [Kit.PISTOL,Kit.MAGNUM,Kit.TITAN,Kit.AK,Kit.HEAVY,Kit.SAW]
	for j in slots.size():
		var z := 12.5+(1-j%3)*1.45
		var display := Weapon.new()
		structure.add_child(display)
		display.build(slots[j])
		display.position = Vector3(-3.82,1.658+0.608*int(j>=3),z+(0.226 if j>=3 else 0.062))
		var plate := Vector3(-3.922,display.position.y-(0.366 if j>=3 else 0.206),z)
		piece(plate,Vector3(0.048,0.104,1.19),rail)
		F.label(structure,"%02d     %s"%[slots[j]+1,Kit.NAMES[slots[j]].to_upper()],plate+Vector3.RIGHT*0.026,0.049,PALE,PI/2)
		piece(plate+Vector3(0.029,0,-0.543),Vector3(0.012,0.046,0.041),aqua)
		for t in [-1,1]:
			piece(Vector3(-3.9,display.position.y-0.055,z+0.12*t),Vector3(0.26,0.026,0.024),rail)
	for s: int in [-1,1]:
		var z := 12.5+s*1.54
		piece(Vector3(-3.3,1.25,z),Vector3(0.51,0.162,0.79),iron)
		for i in 2:
			for j in 9:
				var a := Vector3(-3.39+i*0.166,1.313,z-0.31+j*0.074)
				F.rod(structure,a,a+Vector3.UP*0.106,0.022,F.finish("d4a245",0.87,0.28),12)
				F.rod(structure,a+Vector3.UP*0.106,a+Vector3.UP*0.146,0.017,F.finish("bb6940",0.75,0.28),12,0.1)
	var terminal := F.node(structure,Vector3(-3.23,1.326,11.831))
	terminal.rotation.z = 0.64
	F.box(terminal,Vector3.ZERO,Vector3(0.098,0.498,0.785),rail)
	F.box(terminal,Vector3.RIGHT*0.052,Vector3(0.009,0.453,0.738),rubber)
	F.label(terminal,"[ E ]     LOADOUT",Vector3(0.06,0.046,0),0.064,CYAN,PI/2)
	for i in 11:
		F.box(terminal,Vector3(0.062,-0.106,0.053*(i-5)),Vector3(0.018,0.031,0.034),aqua if i<8 else iron)
	F.light(self,Vector3(-3.14,2.41,12.5),"ffc281",1.92,3.0).light_specular = 0.21
	for z in [11.02,13.98]:
		F.light(self,Vector3(-3.08,2.38,z),"d6eeff",1.39,2.13).light_specular = 0.26
	for j in 13:
		paint(-2.08,10.25+j*0.38,0.46,0.135,marking,0.65)

func lanes() -> void:
	for s in [-1,1]:
		var x: float = 3.0*s
		piece(Vector3(x,0.88,-1.65),Vector3(0.32,1.76,11.8),iron,true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		piece(Vector3(x,1.78,-1.65),Vector3(0.39,0.075,11.88),rail)
		piece(Vector3(x,1.824,-1.65),Vector3(0.17,0.028,11.88),aqua)
		for t in [-1,1]:
			piece(Vector3(x+t*0.17,0.36,-1.65),Vector3(0.04,0.04,11.8),aqua)
			for i in 6:
				var center := Vector3(x+t*0.17,1.0,3.14-i*1.91)
				surface(center,Vector3(0.041,1.08,1.69),panels[false])
				corners(center+Vector3.RIGHT*t*0.021,Vector2(.749,0.437),Vector3.RIGHT*t)
				piece(center+Vector3(t*0.03,0.21,0),Vector3(0.022,0.012,1.658),rail)
				piece(center+Vector3(t*0.03,0.339,0.387),Vector3(0.022,0.144,0.452),rubber)
				F.label(structure,"B   /   %02d"%(i+1),center+Vector3(t*0.045,0.34,0.387),0.056,PALE,t*PI/2)
				for j in 7:
					piece(center+Vector3(t*0.031,-.29,-.57+j*.075),Vector3(0.019,.218,.035),iron).rotation.x = .55
		for i in 7:
			piece(Vector3(x,0.97,4.2-i*1.94),Vector3(0.49,1.94,0.188),rail)
		piece(Vector3(x,1.02,4.31),Vector3(0.37,1.64,0.081),rubber)
		piece(Vector3(x,1.02,4.36),Vector3(0.066,1.35,0.039),white)
		piece(Vector3(x,1.713,4.31),Vector3(0.42,0.27,0.207),iron)
		piece(Vector3(x,1.689,4.42),Vector3(0.265,0.137,0.044),rubber)
		piece(Vector3(x,1.713,4.444),Vector3(0.16,0.022,0.012),aqua)
		for j in 5:
			piece(Vector3(x,0.24+j*0.083,4.393),Vector3(0.178,0.039,0.033),rail)
		corners(Vector3(x,1.05,4.353),Vector2(0.122,0.74))
	for i in 3:
		var x := (i-1)*6.0
		var tone: String = [GOLD,CYAN,RED][i]
		var code: String = ["A", "B", "C"][i]
		var title: String = ["STRIDE","ISOLATION","GRIP"][i]
		var glow := F.mat(tone,0.1,0.45,1.86)
		surface(Vector3(x,4.61,-5.3),Vector3(5.27,1.3,0.21),rubber)
		corners(Vector3(x,4.61,-5.189),Vector2(2.48,0.511))
		piece(Vector3(x-1.214,4.61,-5.182),Vector3(0.021,1.09,0.034),rail)
		piece(Vector3(x,3.997,-5.186),Vector3(5.24,0.031,0.039),glow)
		for s in [-1,1]:
			piece(Vector3(x+s*2.38,6.34,-5.3),Vector3(0.07,2.26,0.07),rail)
			piece(Vector3(x+s*2.61,4.59,-5.18),Vector3(0.067,1.29,0.11),glow)
			paint(x+s*2.48,-2.15,0.078,14.0,glow)
			for j in range(-7,5):
				paint(x+s*2.3,j,0.28 if j%3==0 else 0.18,0.038,tone)
		F.label(structure,code,Vector3(x-1.85,4.64,-5.16),0.78,tone)
		F.label(structure,title,Vector3(x+0.56,4.72,-5.16),0.37,PALE)
		F.label(structure,["LOW   /   MOTION","SUBJECT   /   01","HIGH   /   MOTION"][i],Vector3(x+0.56,4.28,-5.16),0.135,tone)
		floor_text(code+"   /   "+title, x,4.09,0.36,tone)
		paint(x,4.71,4.95,0.056,glow)
		F.light(self,Vector3(x,3.85,-4.0),tone,4.9,6.1)
		if i == 1:
			backstop()
			continue
		for s in [-1,1]:
			pad(x,s,i==2)
		for j in range(-6,7):
			for z in [-1.6,1.6]:
				paint(x+j*0.342,z,0.127,0.54,marking,-0.58)
		floor_text("CONTACT   ZONE",x,2.36,0.18,PALE)
		surface(Vector3(x,2.5,-half_z+0.088),Vector3(4.36,4.39,0.168),iron)
		for k in range(12):
			piece(Vector3(x+1.16,0.88+k*0.29,-half_z+0.188),Vector3(0.41 if k%2==0 else 0.24,0.047,0.029),marking)
		F.label(structure,code,Vector3(x-0.37,2.62,-half_z+0.212),2.07,tone)
		downlight(Vector3(x,5.0,-half_z+0.97),tone,32,4.8,Vector3(0,-1,-0.34))

func backstop() -> void:
	piece(Vector3(0,2.1,-7.0),Vector3(5.66,4.2,0.48),rubber,true)
	for i in 7:
		surface(Vector3((i-3)*0.78,2.0,-6.76),Vector3(0.74,3.73,0.035),iron)
	for s in [-1,1]:
		piece(Vector3(s*2.56,2.0,-6.72),Vector3(0.056,3.66,0.05),white)
		piece(Vector3(0,2.0+s*1.84,-6.72),Vector3(5.1,0.065,0.044),aqua)
		for i in 14:
			piece(Vector3(s*2.2,0.48+i*0.23,-6.7),Vector3(0.23 if i%2==0 else 0.12,0.024,0.034),PALE)
	for radius in [0.53,1.0,1.46]:
		F.hoop(structure,Vector3(0,1.91,-6.71),radius,0.016,rail).rotation.x = PI/2
	for j in 48:
		var a := TAU*j/48
		var at := Vector3(sin(a)*1.53,1.91+cos(a)*1.53,-6.694)
		piece(at,Vector3(0.022,0.17 if j%4==0 else 0.055,0.018),aqua if j%4==0 else rail).rotation.z = -a
	for s in [-1,1]:
		var post := Vector3(1.945*s,1.91,-6.693)
		piece(post,Vector3(.031,2.91,.019),rail)
		var marker := F.box(self,post,Vector3(.28,.036,.027),aqua)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		range_markers.append(marker)
		F.label(structure,"CAL   /   01",post+Vector3(0,1.616,.015),0.068,CYAN)
	ring(Vector3(0,0,-1.5),1.18,aqua,PALE)
	floor_text("SUBJECT   /   01",0,0.51,0.14,CYAN)
	F.light(self,Vector3(0,2.45,-2.75),"a2fcff",2.55,4.5)
	downlight(Vector3(0,5.4,0.04),"ccf7fa",19.0,7.2,Vector3(0,-1,-0.34))

func pad(x: float, side: int, high: bool) -> void:
	var y := 1.27 if high else 0.4
	var base := x+side*2.33
	piece(Vector3(base,0.87,0),Vector3(0.72,1.74,1.58),iron,true)
	piece(Vector3(base,1.72,0),Vector3(0.75,0.18,1.7),rail)
	F.shadow(structure,Vector3(base,0.013,0),1.44,2.6)
	var beacon: StandardMaterial3D = F.mat("fa481b",0,0.45,1.96) if high else amber
	for z in [-0.788,0.788]:
		var face_z := signf(z)
		var dir := Vector3.BACK*face_z
		piece(Vector3(base,0.864,z),Vector3(0.636,1.44,0.073),rail)
		piece(Vector3(base,0.82,z*1.052),Vector3(0.563,1.27,0.035),rubber)
		piece(Vector3(base,1.517,z*1.06),Vector3(0.49,0.034,0.035),beacon)
		corners(Vector3(base,0.86,z)+dir*0.047,Vector2(0.266,0.656),dir)
		F.label(structure,"GRIP" if high else "STRIDE",Vector3(base,1.292,z)+dir*0.065,0.083,PALE,0 if z>0 else PI)
		F.label(structure,"C  //  02" if high else "A  //  01",Vector3(base,1.123,z)+dir*0.065,0.047,RED if high else GOLD,0 if z>0 else PI)
		for i in 7:
			piece(Vector3(base,0.32+i*0.066,z*1.078),Vector3(0.39,0.039,0.029),rail).rotation.x = 0.48
		for j in 5:
			piece(Vector3(base+0.091*(j-2),0.881,z*1.087),Vector3(0.049,0.137,0.038),marking).rotation.z = -0.42
	var lamps := []
	for i in [-1,1]:
		piece(Vector3(base-side*0.366,0.846,0.68*i),Vector3(0.082,1.646,0.082),zinc)
		piece(Vector3(base-side*0.35,y,0.43*i),Vector3(0.18,0.33,0.27),rubber)
		piece(Vector3(base,1.858,0.55*i),Vector3(0.53,0.1,0.18),iron)
		lamps.append(F.box(self,Vector3(base,1.879,0.55*i),Vector3(0.36,0.08,0.2),beacon))
	var indicator := F.light(self,Vector3(base-side*0.68,1.96,0),RED if high else GOLD,1.43,2.75)
	var unit := F.node(self,Vector3(base,y,0))
	F.box(unit,Vector3.ZERO,Vector3(0.36,0.57,1.26),iron)
	var face := F.box(unit,Vector3(-side*0.15,0,0),Vector3(0.16,0.5,1.19),amber)
	var lamp := F.box(unit,Vector3(0,0,0.644),Vector3(0.25,0.39,0.035),amber)
	for i in [-1,1]:
		F.box(unit,Vector3(0,i*0.192,0.662),Vector3(0.3,0.06,0.036),rubber)
		F.box(unit,Vector3(0,i*0.252,0),Vector3(0.405,0.089,1.34),rail)
		F.box(unit,Vector3(-side*0.226,0,0.559*i),Vector3(0.032,0.425,0.091),iron)
	for i in range(-4,5):
		F.box(unit,Vector3(-side*0.231,0,i*0.106),Vector3(0.017,0.381,0.048),rubber).rotation.x = 0.38
	F.batch(unit)
	var piston := F.box(self,Vector3(base,y,0),Vector3(0.1,0.22,0.6),rail)
	for t in [-1,1]:
		F.rod(piston,Vector3(-0.5,0,0.706*t),Vector3(0.5,0,0.706*t),0.168,zinc)
	pads.append({"node":unit,"lane":x,"base":base,"high":high,"side":side,"lamp":lamp,"face":face,
		"piston":piston,"locked":false,"extension":0.0,"solid":solids.size(),"indicator":indicator,
		"lamps":lamps,"beacon":beacon})
	moving_surfaces[solids.size()] = unit
	solids.append(AABB(Vector3(base-0.23,y-0.28,-0.63),Vector3(0.46,0.56,1.26)))

func step(dt: float) -> void:
	for rotor in fans:
		rotor.rotate_z(dt*0.64)
	if approach:
		for i in status_lights.size():
			status_lights[i].light_energy = 7.2+3.1*sin(game.time*2.7+i*0.42)
		route_clock -= dt
		if route_clock <= 0:
			route_clock = 0.25
			for route in routes:
				update_graph(route,game.player.position)
		return
	for marker in range_markers:
		marker.position.y = 1.91+1.38*sin(game.time*1.26)
	var player = game.player
	for p in pads:
		var clear_of_lane: bool = absf(player.position.z)>1.06 or absf(player.position.x-p.lane)>2.48
		if clear_of_lane and p.locked:
			p.locked = false
		var phase: float = 0.5+0.5*sin(game.time*2.67+p.side*PI/2)
		var goal: float = 0.0 if p.locked else phase
		p.extension = move_toward(p.extension,goal,dt*2.5)
		var x: float = p.lane+p.side*(1.88-1.655*p.extension)
		p.node.position.x = x
		p.piston.position.x = (x+p.base)*0.5
		p.piston.scale.x = absf(x-p.base)
		var hitbox := AABB(p.node.position-Vector3(0.23,0.28,0.63),Vector3(0.46,0.56,1.26))
		solids[p.solid] = hitbox
		if not p.locked and not clear_of_lane:
			var side := -1
			var best := INF
			for i in 2:
				var limb: Vector3 = player.limb_point(i,p.high)
				var dist := limb.distance_squared_to(p.node.position)
				if hitbox.grow(0.094).has_point(limb) and dist < best:
					side = i
					best = dist
			if side >= 0:
				player.impair(side,p.high)
				p.locked = true
		var finish = aqua if p.locked else p.beacon
		p.face.material_override = finish
		p.lamp.material_override = finish
		for lamp in p.lamps:
			lamp.material_override = finish
		p.indicator.light_color = finish.emission
		p.indicator.light_energy = 1.36 if p.locked else 0.94+p.extension*1.65

func formation(count: int, end: int, opening: bool) -> Array[Vector3]:
	var places: Array[Vector3] = []
	if opening:
		places.assign([Vector3(-5.75,0,-10.7), Vector3(0,0,-11.6), Vector3(5.75,0,-10.7)])
		return places
	var columns := mini(count,9)
	for row in 7:
		var z := end*(14.62-row*1.75)
		for j in columns:
			var pos := Vector3((j-(columns-1)*0.5)*minf(4.8,19.2/maxi(1,columns-1)),0,z)
			if can_fit(pos,0.66,3.9):
				places.append(pos)
			if places.size()==count:
				return places
	push_error("Not enough clear arrival positions for the requested group")
	return places

func in_reach(pos: Vector3) -> bool:
	var d := (pos-SHOP).abs()-SHOP_SIZE*0.5
	return Vector2(maxf(0,d.x),maxf(0,d.z)).length() <= 3.7

func outside(pos: Vector3) -> bool:
	return absf(pos.x)>half_x+1.0 or absf(pos.z)>half_z+1.0

func can_fit(pos: Vector3, r: float, height: float) -> bool:
	for a in blocks:
		if pos.y+height > a.position.y and pos.y < a.end.y:
			var closest := pos.clamp(a.position,a.end)
			if Vector2(closest.x-pos.x,closest.z-pos.z).length_squared() < r*r-0.00001:
				return false
	return true

func constrain(pos: Vector3, r: float, height: float) -> Vector3:
	var x := half_x-0.35-r
	var z := half_z-0.38-r
	pos.x = clampf(pos.x,-x,x)
	pos.z = clampf(pos.z,-z,z)
	for a in blocks:
		if pos.y+height <= a.position.y or pos.y >= a.end.y:
			continue
		var contact := pos.clamp(a.position,a.end)
		var d := Vector2(pos.x-contact.x,pos.z-contact.z)
		if d.length_squared() >= r*r:
			continue
		if d.length_squared() < 0.000001:
			var c := pos - a.get_center()
			if a.size.x*0.5-absf(c.x) < a.size.z*0.5-absf(c.z):
				pos.x = a.end.x+r if c.x >= 0 else a.position.x-r
			else:
				pos.z = a.end.z+r if c.z >= 0 else a.position.z-r
		else:
			d = d.normalized()*r
			pos.x = contact.x+d.x
			pos.z = contact.z+d.y
	return pos

func cast(origin: Vector3, dir: Vector3, limit: float) -> Dictionary:
	var hit := {}
	var target := origin + dir*limit
	for index in solids.size():
		var b := solids[index]
		var contact = b.intersects_segment(origin,target)
		if contact == null:
			continue
		target = contact
		var offset := target - b.get_center()
		var faces := offset.abs() / b.size
		var axis := faces.max_axis_index()
		var normal := Vector3.ZERO
		normal[axis] = signf(offset[axis])
		hit = {"pos":target,"normal":normal,"dist":target.distance_to(origin),"surface":moving_surfaces.get(index)}
	return hit

func clear(a: Vector3, b: Vector3) -> bool:
	for box in solids:
		if box.intersects_segment(a,b) != null:
			return false
	return true

# Each body size shares a visibility graph. The only moving endpoint is the player.
func graph(radius: float) -> Dictionary:
	var obstacles: Array[Rect2] = []
	var points: Array[Vector2] = []
	for box in blocks:
		if box.position.y > (3.7 if radius>0.5 else 1.85):
			continue
		var b := Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(radius)
		obstacles.append(b)
		var outer := b.grow(0.11)
		for x in [outer.position.x,outer.end.x]:
			for z in [outer.position.y,outer.end.y]:
				if absf(x) < half_x-radius-0.35 and absf(z) < half_z-radius-0.38:
					points.append(Vector2(x,z))
	var edges := []
	for i in points.size():
		var links := {}
		for j in points.size():
			if j!=i and path_clear(obstacles,points[i],points[j]):
				links[j] = points[i].distance_to(points[j])
		edges.append(links)
	return {"obs":obstacles,"points":points,"edges":edges,"cost":[],"goal":Vector2.ZERO}

func path_clear(obstacles: Array, start_at: Vector2, end_at: Vector2) -> bool:
	var middle := (start_at+end_at)*0.5
	var half := (end_at-start_at)*0.5
	var normal := half.orthogonal()
	for b: Rect2 in obstacles:
		var d := middle-b.get_center()
		var extent := b.size*0.5
		var reach := extent + half.abs()
		if absf(d.x)<=reach.x and absf(d.y)<=reach.y and absf(d.dot(normal))<=extent.dot(normal.abs()):
			return false
	return true

# A shove or a tight turn can leave an actor inside the route's safety margin.
func path_endpoint(route: Dictionary, pos: Vector3) -> Vector2:
	var point := Vector2(pos.x,pos.z)
	for b: Rect2 in route.obs:
		if b.has_point(point):
			var d := point-b.get_center()
			var axis := (b.size*0.5 - d.abs()).min_axis_index()
			point[axis] = b.end[axis]+0.01 if d[axis]>0 else b.position[axis]-0.01
	return point

func update_graph(route: Dictionary, pos: Vector3) -> void:
	var goal := path_endpoint(route,pos)
	route.goal = goal
	route.cost.clear()
	var unvisited := {}
	for i in route.points.size():
		var p: Vector2 = route.points[i]
		route.cost.append(p.distance_to(goal) if path_clear(route.obs,p,goal) else INF)
		unvisited[i] = true
	while not unvisited.is_empty():
		var best := INF
		var current := -1
		for i in unvisited:
			if route.cost[i] < best:
				best = route.cost[i]
				current = i
		if current == -1:
			break
		unvisited.erase(current)
		for j in route.edges[current]:
			route.cost[j] = minf(route.cost[j],best+route.edges[current][j])

func waypoint(pos: Vector3, giant: bool) -> Vector3:
	var r: Dictionary = routes[1 if giant else 0]
	var at := path_endpoint(r,pos)
	var point: Vector2 = r.goal
	if not path_clear(r.obs,at,r.goal):
		var best := INF
		for i in r.points.size():
			var p: Vector2 = r.points[i]
			var cost: float = r.cost[i] + at.distance_to(p)
			if cost<best and at.distance_squared_to(p)>0.002 and path_clear(r.obs,at,p):
				point = p
				best = cost
	return Vector3(point.x,0,point.y)
