extends Node3D

const F = preload("res://forms.gd")
const Kit = preload("res://equipment.gd")
const SIGHT := [0.035,0.041,0.048,0.0,0.083,0.088,0.091]
const TIP := [-0.182,-0.294,-0.347,0.0,-0.704,-0.752,-0.814]

var slot: int
var solid: Node3D
var moving: Node3D
var magazine: Node3D
var drum: Node3D
var swivel: Node3D
var cases: Node3D
var loader: Node3D
var cover: Node3D
var belt: Node3D
var flash: Node3D
var support: Vector3
var primary: Vector3
var carbon = F.finish("19212b",0.53,0.42)
var grip = F.finish("272e35",0.16,0.73,F.RUBBER)
var black = F.finish("090f15",0.46,0.39)
var steel = F.finish("6b7581",0.86,0.31)
var plate = F.finish("424c59",0.77,0.36)
var edge = F.finish("929ea9",0.79,0.26)
var chrome = F.finish("d8dfe7",0.9,0.25)
var gold = F.finish("f3af49",0.76,0.26)
var copper = F.finish("b96b44",0.78,0.35)
var rubber = F.finish("141a20",0.05,0.8,F.RUBBER)
var glow = F.mat("85ffda",0,0.42,2.5)
var amber = F.mat("ffb735",0,0.4,1.15)
var walnut = F.finish("a44820",0.11,0.32,F.WOOD)

func build(item: int) -> void:
	slot = item
	solid = F.node(self)
	moving = F.node(self)
	magazine = F.node(self)
	match slot:
		Kit.PISTOL: pistol()
		Kit.MAGNUM, Kit.TITAN: revolver()
		Kit.KNIFE: blade()
		Kit.AK, Kit.HEAVY: rifle()
		Kit.SAW: machine_gun()
	if slot!=Kit.KNIFE:
		flash = F.node(self,Vector3(0,0,TIP[slot]))
		for i in 3:
			var flame := F.instance(flash,QuadMesh.new(),Vector3.FORWARD*(0.035+i*0.061),F.flare())
			flame.scale = Vector3.ONE*(0.31-i*0.055)
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash.visible = false
	F.batch(solid)
	F.batch(moving)
	F.batch(magazine)

func barrel(parent: Node, y: float, front: float, rear: float, radius: float, finish, sides:=24) -> void:
	F.rod(parent,Vector3(0,y,rear),Vector3(0,y,front),radius,finish,sides)

func pin(parent: Node, y: float, z: float, width: float, radius: float, finish) -> void:
	F.rod(parent,Vector3(-width/2,y,z),Vector3(width/2,y,z),radius,finish,12)

func fastener(parent: Node, yz: Vector2, width: float, radius: float) -> void:
	pin(parent,yz.x,yz.y,width+0.0008,radius*1.28,black)
	pin(parent,yz.x,yz.y,width+0.002,radius,steel)
	F.rod(parent,Vector3(-width/2-0.0011,yz.x,yz.y),Vector3(width/2+0.0011,yz.x,yz.y),radius*0.59,black,6)

func insignia(parent: Node, at: Vector3, base: float, finish) -> void:
	for i in 3:
		var height := base*(0.69 if i==1 else 1.0)
		F.box(parent,at+Vector3(0,(height-base)/2,base*0.48*(i-1)),Vector3(0.00045,height,base*0.29),finish).rotation.x = 0.31

func plate_side(parent: Node, points: Array, width: float, finish) -> void:
	var verts := PackedVector2Array()
	for i in range(0,points.size(),2):
		verts.append(Vector2(points[i],points[i+1]))
	F.profile(parent,verts,width,finish)

func sights(parent: Node, rear: float, front: float, base: float, rear_base: float) -> void:
	var h: float = SIGHT[slot]
	var long := slot>=Kit.AK
	F.box(parent,Vector3(0,h-0.014,rear),Vector3(0.043,0.012,0.023),carbon)
	F.box(parent,Vector3(0,(rear_base+h-0.013)/2,rear-0.005),Vector3(0.031,h-0.013-rear_base,0.049),plate)
	for s in [-1,1]:
		F.box(parent,Vector3(s*0.014,h-0.005,rear+0.001),Vector3(0.013,0.012,0.017),black)
		F.rod(parent,Vector3(s*0.012,h-0.004,rear+0.0094),Vector3(s*0.012,h-0.004,rear+0.01),0.0026,steel)
		F.ball(parent,Vector3(s*0.012,h-0.004,rear+0.0102),Vector3(0.0034,0.0034,0.001),glow)
		for i in 3:
			F.box(parent,Vector3(0.015*s,h-0.009-i*0.0027,rear+0.0116),Vector3(0.01,0.00065,0.00048),plate)
		if long:
			F.box(solid,Vector3(s*0.014,h-0.009,front),Vector3(0.004,0.039,0.018),carbon).rotation.z = s*0.17
	F.box(solid,Vector3(0,(h+base-0.008)/2,front),Vector3(0.012,h-base-0.008,0.027),carbon)
	F.box(solid,Vector3(0,h-0.0045,front),Vector3(0.006,0.009,0.014),black)
	F.box(solid,Vector3(0,h-0.0028,front+0.0073),Vector3(0.003,0.004,0.001),amber)

func handle(z: float, height: float, revolver_grip:=false) -> void:
	var anchor := F.node(solid,Vector3(0,height,z))
	anchor.rotation.x = -0.27 if not revolver_grip else -0.32
	plate_side(anchor,[-0.031,0,0.024,0,0.028,-0.102,0.031,-0.118,-0.031,-0.118],0.041,carbon)
	for s in [-1,1]:
		F.box(anchor,Vector3(s*0.021,-0.062,0),Vector3(0.008,0.092,0.047),grip)
		for i in 14:
			F.box(anchor,Vector3(s*0.026,-0.023-i*0.0057,0),Vector3(0.002,0.0026,0.044),rubber).rotation.x = -0.19
	for i in 4:
		F.rod(anchor,Vector3(-0.016,-0.035-i*0.02,-0.029),Vector3(0.016,-0.035-i*0.02,-0.029),0.008,grip)
	pin(anchor,-0.086,0,0.054,0.004,steel)
	primary = Vector3(0,height-0.066,z+0.015)
	F.box(solid,Vector3(0,height-0.029,z-0.052),Vector3(0.014,0.006,0.061),carbon)
	F.box(solid,Vector3(0,height-0.013,z-0.079),Vector3(0.014,0.036,0.007),carbon).rotation.x = -0.26
	F.box(solid,Vector3(0,height-0.013,z-0.047),Vector3(0.008,0.031,0.007),gold if slot==Kit.TITAN else steel).rotation.x = -0.31

func pistol() -> void:
	handle(0.012,-0.035)
	support = Vector3(-0.033,-0.097,-0.012)
	plate_side(solid,[-0.166,-0.011,0.068,-0.011,0.071,-0.026,0.03,-0.05,-0.067,-0.05,-0.086,-0.035,-0.166,-0.035],0.042,grip)
	plate_side(moving,[-0.176,-0.014,0.067,-0.014,0.068,0.009,0.059,0.02,-0.169,0.02,-0.176,0.013],0.045,plate)
	F.box(moving,Vector3(0,0.018,-0.053),Vector3(0.033,0.009,0.217),steel)
	F.box(moving,Vector3(0,0.021,-0.026),Vector3(0.025,0.006,0.054),black)
	F.box(solid,Vector3(0,0.022,-0.026),Vector3(0.021,0.006,0.048),steel)
	F.box(moving,Vector3(0,-0.002,0.068),Vector3(0.029,0.021,0.003),black)
	F.box(moving,Vector3(0,-0.002,0.0695),Vector3(0.024,0.018,0.001),carbon)
	for i in 6:
		F.box(moving,Vector3(0,-0.009+i*0.002,0.0702),Vector3(0.021,0.001,0.0005),plate)
	F.rod(moving,Vector3(0,0.003,0.069),Vector3(0,0.003,0.071),0.0025,black)
	F.rod(moving,Vector3(0,0.003,0.071),Vector3(0,0.003,0.0713),0.0014,copper)
	for i in 11:
		F.box(moving,Vector3(0,0.0226,-0.068-i*0.006),Vector3(0.014,0.0004,0.003),plate)
	barrel(solid,0,-0.182,-0.015,0.012,black)
	barrel(solid,0,-0.183,-0.18,0.007,rubber)
	barrel(solid,-0.022,-0.17,-0.115,0.006,steel)
	for s in [-1,1]:
		for j in 8:
			F.box(moving,Vector3(s*0.0226,0,0.015+j*0.006),Vector3(0.002,0.027,0.0028),carbon).rotation.x = 0.33
		for j in 4:
			F.box(moving,Vector3(s*0.0226,0,-0.155+j*0.006),Vector3(0.002,0.026,0.0028),carbon).rotation.x = 0.33
		F.box(solid,Vector3(0.023*s,-0.023,0.009),Vector3(0.006,0.008,0.034),steel)
		F.box(solid,Vector3(0.022*s,-0.028,-0.126),Vector3(0.003,0.007,0.067),carbon)
	insignia(moving,Vector3(-0.02269,0.002,-0.109),0.011,gold)
	F.label(moving,"NG-9   /   9x19",Vector3(-0.02294,0.003,-0.061),0.0063,"bec5c7",-PI/2,3)
	F.label(moving,"SVC   0713",Vector3(-0.02295,-0.005,-0.071),0.0031,"8b969f",-PI/2,9)
	F.box(moving,Vector3(-0.0226,0.011,0.001),Vector3(0.0006,0.002,0.011),gold)
	for j in 8:
		F.box(solid,Vector3(-0.0264,-0.023,0.021-j*0.003),Vector3(0.0018,0.006,0.0012),carbon)
	fastener(solid,Vector2(-0.024,-0.03),0.042,0.004)
	fastener(solid,Vector2(-0.025,0.046),0.042,0.0036)
	F.box(magazine,Vector3(0,-0.11,0.036),Vector3(0.034,0.109,0.045),steel).rotation.x = -0.27
	F.box(magazine,Vector3(0,-0.153,0.045),Vector3(0.049,0.013,0.061),grip).rotation.x = -0.27
	sights(moving,0.044,-0.15,0.014,0.018)

func revolver() -> void:
	var titan := slot==Kit.TITAN
	var metal = carbon if titan else chrome
	var trim = gold if titan else steel
	var top: float = TIP[slot]
	handle(0.058,-0.061,true)
	support = Vector3(-0.033,-0.119,0.023)
	plate_side(solid,[-0.114,0.021,0.067,0.021,0.095,-0.038,0.051,-0.084,0.009,-0.081,-0.012,-0.059,-0.117,-0.059],0.044,metal)
	plate_side(solid,[top+0.01,0.022,-0.102,0.022,-0.099,-0.047,top+0.042,-0.047,top+0.01,-0.022],0.043,metal)
	barrel(solid,0,top,-0.094,0.021,trim)
	barrel(solid,0,top-0.001,top+0.004,0.013,black)
	F.box(solid,Vector3(0,0.022,(top+0.072)*0.5),Vector3(0.023,0.011,0.065-top),trim)
	for i in range(10 if titan else 6):
		F.box(solid,Vector3(0,0.026,top+0.058+i*0.019),Vector3(0.025,0.005,0.007),metal)
	for s in [-1,1]:
		for j in 4:
			F.box(solid,Vector3(0.022*s,0.002,top+0.041+j*0.018),Vector3(0.003,0.017,0.009),black).rotation.x = 0.32
		F.box(solid,Vector3(0.022*s,-0.022,(top-0.07)*0.5),Vector3(0.004,0.007,-top-0.14),trim)
		F.box(solid,Vector3(0.022*s,-0.014,0.04),Vector3(0.007,0.021,0.024),trim)
	fastener(solid,Vector2(-0.04,0.059),0.044,0.005)
	fastener(solid,Vector2(-0.048,-0.096),0.044,0.006)
	for j in 5:
		F.box(solid,Vector3(-0.0261,-0.014,0.031+j*0.004),Vector3(0.0018,0.017,0.0019),carbon)
	insignia(solid,Vector3(-0.0222,-0.043,0.019),0.016,trim)
	plate_side(solid,[0.063,-0.034,0.067,0.005,0.095,0.009,0.117,0.015,0.119,0.004,0.092,-0.008,0.085,-0.029],0.016,trim)
	for j in 5:
		F.box(solid,Vector3(0,0.011+j*0.0012,0.097+j*0.0046),Vector3(0.019,0.0026,0.002),carbon)
	barrel(solid,-0.016,0.077,0.089,0.011,metal)
	swivel = F.node(self,Vector3(-0.016,-0.061,-0.107))
	drum = F.node(swivel,Vector3(0.016,0.036,0.049))
	cases = F.node(drum)
	loader = F.node(cases,Vector3(0,0,0.064))
	barrel(loader,0,-0.008,0.009,0.042,carbon,24)
	barrel(loader,0,0.009,0.043,0.014,trim,16)
	loader.visible = false
	barrel(drum,0,-0.045,0.046,0.051 if titan else 0.047,metal,40)
	barrel(drum,0,-0.047,-0.041,0.048,trim)
	barrel(drum,0,0.041,0.047,0.048,trim)
	barrel(drum,0,-0.05,0.05,0.007,trim)
	for i in 5:
		var angle := TAU*i/5
		var axis := Vector3(sin(angle),cos(angle),0)
		var hole := axis*0.028
		F.rod(drum,hole+Vector3.BACK*0.048,hole+Vector3.BACK*0.05,0.012,black)
		F.rod(cases,hole+Vector3.BACK*0.003,hole+Vector3.BACK*0.052,0.01,gold)
		F.rod(cases,hole+Vector3.BACK*0.052,hole+Vector3.BACK*0.0526,0.004,copper)
		F.rod(cases,hole+Vector3.FORWARD*0.013,hole+Vector3.BACK*0.003,0.006,copper,14,1.54)
		var rib := F.node(drum)
		rib.rotation.z = angle+PI/5
		F.ball(rib,Vector3(0,0.046 if not titan else 0.05,-0.008),Vector3(0.022,0.005,0.069),trim)
	sights(solid,0.045,top+0.031,0.018,0.021)
	F.label(solid,"5000   //   NG" if titan else ".500  MAG",Vector3(-0.024,-0.034,-0.161),0.008,"fcd790" if titan else "323d46",-PI/2)

func blade() -> void:
	primary = Vector3(0,0,0.021)
	support = Vector3(-0.31,0.055,-0.078)
	barrel(solid,0,-0.073,0.122,0.024,rubber,12)
	for i in 11:
		barrel(solid,0,-0.06+i*0.016,-0.052+i*0.016,0.026,grip,12)
	F.box(solid,Vector3(0,0.008,-0.079),Vector3(0.046,0.109,0.016),steel)
	F.box(solid,Vector3(0,0,-0.09),Vector3(0.029,0.06,0.017),carbon)
	plate_side(solid,[-0.093,0.027,-0.27,0.027,-0.36,0.014,-0.316,-0.013,-0.265,-0.028,-0.093,-0.028],0.008,chrome)
	plate_side(solid,[-0.093,0.025,-0.274,0.025,-0.358,0.014,-0.297,-0.008,-0.253,-0.014,-0.093,-0.014],0.011,steel)
	plate_side(solid,[-0.115,0.016,-0.268,0.016,-0.312,0.012,-0.254,0.005,-0.115,0.005],0.012,carbon)
	insignia(solid,Vector3(-0.006,0.001,-0.105),0.008,gold)
	F.label(solid,"NIGHTGLASS",Vector3(-0.0061,-0.003,-0.165),0.0054,"b6c1c3",-PI/2,8)
	fastener(solid,Vector2(0.047,-0.079),0.046,0.005)
	for i in 7:
		F.box(solid,Vector3(0,0.026,-0.114-i*0.011),Vector3(0.012,0.005,0.005),black)
	barrel(solid,0,0.104,0.118,0.025,edge,12)
	barrel(solid,0,0.079,0.088,0.027,gold,12)

func rail(parent: Node, y: float, z: float, count: int, width: float) -> void:
	F.box(parent,Vector3(0,y,z-0.007*(count-1)),Vector3(width*0.7,0.01,0.014*count),black)
	for i in count:
		F.box(parent,Vector3(0,y+0.006,z-i*0.014),Vector3(width,0.009,0.008),plate)

func stock(z: float, finish) -> void:
	plate_side(solid,[z,0.008,z+0.25,-0.042,z+0.24,-0.17,z+0.205,-0.157,z+0.11,-0.102,z,-0.069],0.054,finish)
	F.box(solid,Vector3(0,-0.106,z+0.244),Vector3(0.064,0.143,0.021),rubber).rotation.x = 0.081

func rifle() -> void:
	var heavy := slot==Kit.HEAVY
	var furniture = grip if heavy else walnut
	var end: float = TIP[slot]
	var width := 0.078 if heavy else 0.066
	handle(0,-0.072)
	stock(0.097,furniture)
	support = Vector3(-0.016,-0.047,-0.349)
	F.box(solid,Vector3(0,-0.029,-0.064),Vector3(width,0.087,0.328),plate if heavy else carbon)
	barrel(solid,0.007,-0.209,0.101,width*0.47,plate,16)
	barrel(solid,0.007,0.094,0.103,width*0.49,carbon,16)
	F.box(solid,Vector3(0,0.009,0.104),Vector3(0.023,0.012,0.009),steel)
	for j in 4:
		F.box(solid,Vector3(0,0.005+j*0.0027,0.1086),Vector3(0.021,0.0016,0.001),black)
	for z in [-0.19,-0.088,0.045]:
		fastener(solid,Vector2(-0.047,z),width,0.005)
	insignia(solid,Vector3(-width*0.5-0.0006,-0.018,0.012),0.016,gold if heavy else steel)
	F.label(solid,"NG   /   12.7" if heavy else "NG   /   7.62",Vector3(-width*0.5-0.001,-0.034,-0.031),0.0064,"bdc7c6",-PI/2)
	for i in 6:
		barrel(solid,0.007,-0.169+i*0.046,-0.163+i*0.046,width*0.49,steel,16)
	for s in [-1,1]:
		F.box(solid,Vector3(s*width/2,-0.009,-0.095),Vector3(0.003,0.023,0.157),black)
		F.box(solid,Vector3(s*width/2,-0.012,-0.105),Vector3(0.004,0.008,0.118),plate)
	F.box(moving,Vector3(width/2,0,-0.131),Vector3(0.008,0.024,0.101),steel)
	F.box(moving,Vector3(0.054,0,-0.111),Vector3(0.045,0.014,0.021),carbon)
	F.box(solid,Vector3(0.037,-0.026,-0.002),Vector3(0.009,0.016,0.134),plate).rotation.x = 0.14
	barrel(solid,0,end,-0.217,0.017 if heavy else 0.013,steel)
	barrel(solid,0.032,-0.492,-0.207,0.018,plate)
	F.box(solid,Vector3(0,0.012,-0.475),Vector3(0.039,0.059,0.054),carbon).rotation.x = -0.42
	plate_side(solid,[-0.442,0.008,-0.222,0.008,-0.222,-0.065,-0.412,-0.048,-0.442,-0.029],width+0.008,furniture)
	barrel(solid,0.024,-0.407,-0.251,0.026,furniture,12)
	for z in [-0.433,-0.237]:
		F.box(solid,Vector3(0,-0.021,z),Vector3(width+0.011,0.081,0.018),plate)
	for i in 6:
		pin(solid,0.001,-0.268-i*0.025,width+0.011,0.01,black)
	for i in 5:
		barrel(solid,0,end+i*0.015,end+0.006+i*0.015,0.026 if heavy else 0.02,carbon)
	if heavy:
		rail(solid,0.046,0.089,20,0.045)
		rail(solid,0.049,-0.246,12,0.045)
		F.box(solid,Vector3(0,0.025,0.108),Vector3(0.016,0.006,0.003),amber)
	else:
		F.box(solid,Vector3(0,0.044,-0.143),Vector3(0.033,0.011,0.116),plate)
		for j in 7:
			F.box(solid,Vector3(0,0.051,-0.097-j*0.014),Vector3(0.023,0.003,0.004),edge)
	sights(solid,-0.18,end+0.114,0.006,0.042)
	if heavy:
		plate_side(magazine,[-0.205,-0.057,-0.098,-0.057,-0.121,-0.235,-0.238,-0.226],0.058,grip)
	else:
		plate_side(magazine,[-0.198,-0.053,-0.102,-0.053,-0.123,-0.18,-0.171,-0.267,-0.221,-0.324,-0.296,-0.26,-0.231,-0.175],0.05,grip)
	for i in 4:
		for s in [-1,1]:
			var ridge := F.box(magazine,Vector3(s*(0.029 if heavy else 0.025),-0.145,-0.132-i*0.019),Vector3(0.007,0.133,0.009),plate)
			ridge.rotation.x = 0.15 if heavy else 0.29
	if heavy:
		F.box(magazine,Vector3(0,-0.194,-0.167),Vector3(0.065,0.025,0.127),gold)

func machine_gun() -> void:
	handle(0.017,-0.082)
	stock(0.117,grip)
	support = Vector3(-0.016,-0.074,-0.422)
	F.box(solid,Vector3(0,-0.036,-0.103),Vector3(0.097,0.11,0.436),plate)
	F.box(solid,Vector3(0,-0.048,-0.155),Vector3(0.11,0.068,0.29),carbon)
	F.box(solid,Vector3(0,-0.006,0.093),Vector3(0.092,0.078,0.058),carbon)
	for s in [-1,1]:
		F.box(solid,Vector3(0.049*s,-0.02,0.02),Vector3(0.01,0.036,0.16),black)
		for i in 6:
			pin(solid,-0.062,0.077-i*0.065,0.115,0.006,steel)
		F.box(solid,Vector3(0.058*s,-0.049,-0.412),Vector3(0.014,0.067,0.194),carbon)
	for i in 9:
		pin(solid,-0.045,-0.334-i*0.02,0.131,0.006,steel)
	F.box(moving,Vector3(0.076,-0.023,-0.084),Vector3(0.073,0.018,0.027),steel)
	F.box(moving,Vector3(0.111,-0.023,-0.083),Vector3(0.024,0.025,0.063),black)
	cover = F.node(self,Vector3(0,0.024,-0.318))
	F.box(cover,Vector3(0,0.015,0.188),Vector3(0.1,0.038,0.376),carbon)
	F.box(cover,Vector3(0,0.034,0.19),Vector3(0.086,0.012,0.327),plate)
	F.box(cover,Vector3(0,-0.004,0.191),Vector3(0.066,0.006,0.32),black)
	for s in [-1,1]:
		F.box(cover,Vector3(s*0.033,-0.008,0.188),Vector3(0.007,0.011,0.301),steel)
		F.box(cover,Vector3(s*0.017,-0.012,0.151),Vector3(0.014,0.017,0.12),plate)
		F.box(cover,Vector3(s*0.027,-0.012,0.066),Vector3(0.014,0.02,0.024),edge)
	F.box(cover,Vector3(0,-0.011,0.246),Vector3(0.043,0.016,0.063),steel)
	for i in 7:
		F.box(cover,Vector3(0,-0.021,0.22+0.008*i),Vector3(0.037,0.005,0.004),carbon)
	for i in 2:
		F.box(solid,Vector3(-0.016,0.022,-0.235+i*0.123),Vector3(0.111,0.016,0.014),steel)
	F.box(solid,Vector3(0,0.019,-0.055),Vector3(0.063,0.008,0.075),black)
	F.box(solid,Vector3(0,0.024,-0.055),Vector3(0.021,0.008,0.068),steel)
	rail(cover,0.044,0.344,22,0.046)
	for i in 6:
		F.box(cover,Vector3(0,0.039,0.023+i*0.053),Vector3(0.097,0.006,0.01),steel)
	pin(solid,0.025,-0.319,0.122,0.014,steel)
	barrel(solid,0,-0.814,-0.294,0.022,steel)
	barrel(solid,-0.047,-0.627,-0.309,0.019,plate)
	barrel(solid,0,-0.801,-0.739,0.032,carbon)
	F.box(solid,Vector3(0,-0.02,-0.609),Vector3(0.067,0.109,0.065),carbon)
	for s in [-1,1]:
		F.rod(solid,Vector3(0.026*s,-0.067,-0.635),Vector3(0.054*s,-0.095,-0.318),0.011,steel)
	for j in 8:
		barrel(solid,0,-0.778+j*0.026,-0.77+j*0.026,0.026,black)
	F.rod(solid,Vector3(0.058,0.006,-0.335),Vector3(0.093,0.092,-0.342),0.011,steel)
	F.rod(solid,Vector3(0.093,0.092,-0.342),Vector3(0.093,0.092,-0.51),0.019,rubber)
	plate_side(solid,[0.064,0.015,0.105,0.015,0.096,0.059,0.068,0.059],0.042,carbon)
	fastener(solid,Vector2(0.042,0.083),0.042,0.006)
	sights(solid,0.083,-0.657,0.008,0.053)
	F.box(magazine,Vector3(-0.078,-0.171,-0.178),Vector3(0.191,0.176,0.225),F.finish("455041",0.32,0.58))
	for h in [-0.087,-0.244]:
		F.box(magazine,Vector3(-0.078,h,-0.178),Vector3(0.202,0.027,0.231),carbon)
	for j in 4:
		F.box(magazine,Vector3(-0.079,-0.168,-0.107-j*0.047),Vector3(0.194,0.134,0.011),grip)
	F.label(magazine,"200  /  LINK",Vector3(-0.078,-0.168,-0.063),0.014,"bac598")
	belt = F.node(self,Vector3(0,0,-0.173))
	var prev := Vector3.ZERO
	for i in 17:
		var bend := clampf((i-6)*PI/10,0,PI/2)
		var x := -0.009-mini(i,6)*0.014-sin(bend)*0.044
		var y := -0.016+cos(bend)*0.044-maxi(0,i-11)*0.014
		var point := Vector3(x,y,0)
		if i>0: F.rod(belt,prev,point,0.0065,plate,8)
		var bullet := F.node(belt,point)
		prev = point
		barrel(bullet,0,-0.032,0.04,0.007,gold,12)
		barrel(bullet,0,0.035,0.041,0.0074,edge,12)
		barrel(bullet,0,-0.01,0.011,0.008,black,12)
		F.rod(bullet,Vector3(0,0,-0.029),Vector3(0,0,-0.055),0.006,copper,12,0.05)
	F.batch(belt)

func cycle(p, reload_fraction: float) -> void:
	var action := sin(clampf(p.shot_age/0.082,0.0,1.0)*PI)
	var t := reload_fraction
	var release := smoothstep(0.14,0.38,t)-smoothstep(0.43,0.64,t)
	var bolt := smoothstep(0.73,0.79,t)-smoothstep(0.82,0.89,t)
	match slot:
		Kit.PISTOL:
			var locked: bool = p.game.gear.rounds[slot]==0 and t<0.84
			moving.position.z = 0.045 if locked else 0.043*maxf(action,bolt)
			magazine.position = Vector3(0,-0.325,0.089)*release
		Kit.MAGNUM, Kit.TITAN:
			var out := smoothstep(0.09,0.23,t)-smoothstep(0.76,0.86,t)
			var ejection := smoothstep(0.25,0.39,t)
			var insert := 1.0-smoothstep(0.45,0.64,t)
			swivel.rotation.z = out*1.82
			swivel.position.x = -0.016-out*0.048
			drum.rotation.z = (5-p.game.gear.rounds[slot]-1.0+smoothstep(0.06,0.28,p.shot_age))*TAU/5+smoothstep(0.65,0.84,t)*TAU
			cases.visible = t<0.39 or t>=0.45
			loader.visible = t>=0.45 and t<0.677
			if t<0.45:
				cases.position = Vector3(-0.078,0,0.152)*ejection
			else:
				cases.position = Vector3(-0.136*insert,0,0.165)*insert
		Kit.AK, Kit.HEAVY:
			moving.position.z = 0.101*maxf(action,bolt)
			magazine.position = Vector3(-0.04,-0.374,-0.053)*release
			magazine.rotation.x = 0.39*release
		Kit.SAW:
			cover.rotation.x = -1.43*(smoothstep(0.05,0.18,t)-smoothstep(0.74,0.86,t))
			var change := smoothstep(0.21,0.34,t)-smoothstep(0.37,0.49,t)
			magazine.position = Vector3(-0.12,-0.36,0)*change
			belt.position = Vector3(-0.093,-0.159,0)*(smoothstep(0.16,0.23,t)-smoothstep(0.53,0.68,t))+magazine.position
			belt.position.x += 0.013*action
			moving.position.z = 0.123*maxf(action,smoothstep(0.86,0.91,t)-smoothstep(0.94,0.98,t))
	if flash:
		flash.visible = p.shot_age<0.044
		if flash.visible:
			flash.rotation.z = p.shot_age*94.0+p.game.gear.rounds[slot]*2.87
			flash.scale = Vector3.ONE*(1.0 if slot!=Kit.TITAN else 1.65)*(1.0-p.shot_age*14.0)
