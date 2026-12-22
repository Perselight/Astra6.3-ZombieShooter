extends Node3D

const F = preload("res://forms.gd")
const Surface = preload("res://subject.gdshader")
const STATIONS := 32
const RESOLUTION := 16
const FABRICS := ["6a826b","536270","e79d31","bf2d25"]
const SHAPES := [
	[Vector4(0,.11,.075,0),Vector4(.06,.17,.116,0),Vector4(.15,.186,.13,.006),Vector4(.215,.164,.12,0),Vector4(.23,.14,.1,0)],
	[Vector4(0,.159,.115,0),Vector4(.034,.18,.124,0),Vector4(.13,.157,.113,0),Vector4(.22,.173,.132,-.008),Vector4(.37,.222,.147,-.006),Vector4(.477,.236,.133,.002),Vector4(.525,.204,.107,.003),Vector4(.571,.103,.081,0),Vector4(.586,.067,.064,0)],
	[Vector4(0,.059,.062,.007),Vector4(.074,.055,.068,0),Vector4(.101,.049,.071,-.044),Vector4(.147,.076,.099,-.037),Vector4(.21,.092,.112,-.023),Vector4(.256,.095,.109,-.018),Vector4(.303,.084,.094,-.016),Vector4(.334,.059,.068,-.018),Vector4(.35,.027,.032,-.019),Vector4(.353,.009,.011,-.02)],
	[Vector4(0,.048,.058,0),Vector4(.037,.081,.088,0),Vector4(.104,.078,.079,-.003),Vector4(.18,.061,.074,-.005),Vector4(.206,.065,.076,0),Vector4(.269,.054,.058,0),Vector4(.31,.055,.059,0),Vector4(.344,.04,.047,0)],
	[Vector4(0,.048,.05,0),Vector4(.06,.059,.064,.001),Vector4(.084,.054,.057,0),Vector4(.09,.047,.053,0),Vector4(.135,.046,.049,0),Vector4(.212,.034,.037,0),Vector4(.27,.026,.032,0),Vector4(.304,.029,.028,0)],
	[Vector4(0,.025,.031,0),Vector4(.047,.024,.045,-.006),Vector4(.089,.021,.044,-.008),Vector4(.108,.017,.039,-.01)],
	[Vector4(0,.079,.094,0),Vector4(.068,.097,.109,0),Vector4(.17,.093,.102,-.004),Vector4(.273,.083,.089,-.006),Vector4(.34,.071,.072,0),Vector4(.41,.068,.068,0),Vector4(.46,.053,.053,0)],
	[Vector4(0,.063,.064,0),Vector4(.068,.065,.077,.008),Vector4(.141,.07,.083,.02),Vector4(.23,.058,.062,.013),Vector4(.27,.053,.056,.006),Vector4(.29,.059,.064,0),Vector4(.35,.05,.058,0),Vector4(.398,.045,.051,0)],
	[Vector4(0,.044,.052,0),Vector4(.043,.053,.075,-.014),Vector4(.077,.061,.122,-.059),Vector4(.106,.066,.144,-.078),Vector4(.132,.067,.145,-.078),Vector4(.155,.065,.14,-.075)]
]

static var models := {}
static var finishes := {}
static var samples := PackedVector2Array()

var id: int
var kind: int
var shape: int
var profile: Array
var rest: Mesh
var bounds: AABB
var finish: ShaderMaterial
var visual: GeometryInstance3D
var length: float
var low := 0.0
var high: float
var max_radius: float
var loose
var cuts: Array = []
var stains := PackedVector4Array()
var holes := PackedByteArray()
var counts := PackedInt32Array()
var damage := 0.0
var permanent := Vector3.ZERO
var spring := Vector3.ZERO
var speed := Vector3.ZERO
var fingers: Array[Node3D] = []
var drip := 0.0
var drip_wait := 0.0
var wound := Vector3.ZERO

func setup(index: int, variant: int) -> void:
	id = index
	kind = variant
	shape = id if id<3 else 3+(id-3)/2
	profile = SHAPES[shape]
	length = profile.back().x
	high = length
	if not models.has(shape):
		models[shape] = F.lathe(profile,36 if shape<3 else 20)
	rest = models[shape]
	bounds = rest.get_aabb().grow(0.001)
	max_radius = maxf(bounds.size.x,bounds.size.z)*0.5
	var key := Vector2i(kind,id)
	if not finishes.has(key):
		var dye := ShaderMaterial.new()
		dye.shader = Surface
		dye.set_shader_parameter("section",id)
		dye.set_shader_parameter("kind",kind)
		dye.set_shader_parameter("fabric",Color(FABRICS[kind]))
		dye.set_shader_parameter("skin",Color("c8caba"))
		dye.set_shader_parameter("grain",F.grain())
		finishes[key] = dye
	finish = finishes[key]
	visual = F.instance(self,rest,Vector3.ZERO,finish)
	if shape == 5:
		make_fingers()
	if samples.is_empty():
		for y in RESOLUTION:
			for x in RESOLUTION:
				var v := (Vector2(x,y)+Vector2(0.5,0.5))*2.0/RESOLUTION-Vector2.ONE
				if v.length_squared() <= 1.0:
					samples.append(v)

func make_fingers() -> void:
	var side := 1 if id==7 else -1
	for i in 4:
		var finger := F.node(self,Vector3(0,0.096,0.019*(i-2.04)))
		finger.rotation.x = (i-1.4)*0.095
		var h := 0.079 - absf(i-1.0)*0.011
		var root := F.instance(finger,digit(false),Vector3.ZERO,finish)
		root.scale.y = h*0.56
		var tip := F.node(finger,Vector3(0,h*0.55,0))
		var end := F.instance(tip,digit(true),Vector3.ZERO,finish)
		end.scale.y = h*0.48
		fingers.append(finger)
	var thumb := F.instance(self,digit(true),Vector3(side*0.007,0.034,-0.028),finish)
	thumb.basis = F.along(Vector3(side*0.024,0.041,-0.034)).scaled_local(Vector3(1.44,0.065,1.46))

func digit(tip: bool) -> Mesh:
	var key := "distal" if tip else "proximal"
	if not models.has(key):
		var shape_points := [Vector4(-0.09,0.007,0.007,0),Vector4(0.08,0.01,0.0097,0),
			Vector4(0.38,0.0086,0.0089,0),Vector4(0.69,0.008,0.0082,0),
			Vector4(0.86,0.0085,0.0084,0)]
		if tip:
			shape_points.append_array([Vector4(0.96,0.0067,0.0065,0),Vector4(1.01,0.0025,0.0025,0)])
		else:
			shape_points.append(Vector4(1.03,0.009,0.0089,0))
		models[key] = F.lathe(shape_points,10)
	return models[key]

func curl(value: float) -> void:
	var turn := 1.0 if id==7 else -1.0
	for i in fingers.size():
		var f := fingers[i]
		f.rotation.z = turn*(0.15+0.042*i+value*1.21)
		f.get_child(1).rotation.z = turn*(0.28+0.087*i+value*1.13)

func ring(y: float) -> Vector4:
	for i in range(1,profile.size()):
		var upper: Vector4 = profile[i]
		if y <= upper.x:
			var lower: Vector4 = profile[i-1]
			return lower.lerp(upper,clampf((y-lower.x)/(upper.x-lower.x),0,1))
	return profile.back()

func contains(p: Vector3) -> bool:
	if p.y < low or p.y > high:
		return false
	var r := ring(p.y)
	var nx := p.x/r.y
	var nz := (p.z-r.w)/r.z
	if nx*nx + nz*nz > 1.0:
		return false
	for c in cuts:
		var q: Vector3 = p-c.a
		if (q-c.axis*clampf(q.dot(c.axis),0,c.span)).length_squared() < c.r2:
			return false
	return true

func intersect(origin: Vector3, dir: Vector3, limit: float) -> Dictionary:
	var inv := global_transform.affine_inverse()
	var a := inv*origin
	var ray := inv.basis*dir
	var start = bounds.intersects_segment(a,a+ray*limit)
	if start == null:
		return {}
	var scale_factor := ray.length()
	var axis := ray / scale_factor
	var t := maxf(0.0,(start-a).dot(axis))
	var max_t := minf(limit*scale_factor,t+bounds.size.length())
	var step := 0.005
	while t <= max_t:
		var point := a+axis*t
		if contains(point):
			for j in 4:
				step *= 0.5
				if t>step and contains(a+axis*(t-step)):
					t -= step
			return {"part":self, "dist":t/scale_factor, "local":a+axis*t, "axis":axis,
				"pos":origin+dir*t/scale_factor}
		t += step
		if not bounds.has_point(a+axis*t):
			break
	return {}

func center() -> Vector3:
	return to_global(Vector3(0,(low+high)*0.5,0))

func closest(world: Vector3) -> Vector3:
	var p := to_local(world)
	var r := ring(clampf(p.y,low,high))
	var v := Vector2(p.x/r.y,(p.z-r.w)/r.z).limit_length()
	return to_global(Vector3(v.x*r.y,r.x,v.y*r.z+r.w))

func channel_end(p: Vector3, axis: Vector3) -> Vector3:
	var tip := p
	var q := p
	while bounds.has_point(q):
		if contains(q):
			tip = q
		q += axis*0.005
	return tip

func stain(p: Vector3, radius: float) -> void:
	if stains.is_empty():
		finish = finish.duplicate()
	if stains.size() == 24:
		stains.remove_at(0)
	stains.append(Vector4(p.x,p.y,p.z,radius))
	finish.set_shader_parameter("stain_count",stains.size())
	finish.set_shader_parameter("dye",stains)
	wound = p
	drip = 4.2
	drip_wait = 0.05

func new_surface() -> void:
	visual.free()
	var body := CSGMesh3D.new()
	body.mesh = rest
	body.material = finish
	add_child(body)
	visual = body
	for cut in cuts:
		subtract(cut)
	for bound in [low,high]:
		if bound <= 0.0 or bound >= length:
			continue
		var plane := CSGBox3D.new()
		plane.operation = CSGShape3D.OPERATION_SUBTRACTION
		plane.size = Vector3.ONE*2.0
		plane.position.y = bound + (-1.0 if bound == low else 1.0)
		plane.material = F.mat("760e15",0.06,0.22)
		visual.add_child(plane)
	for f in fingers:
		f.visible = high >= 0.098

func subtract(cut: Dictionary) -> void:
	var wet := F.mat("780b13",0.07,0.19)
	if cut.span > 0.0001:
		var core := CSGCylinder3D.new()
		core.operation = CSGShape3D.OPERATION_SUBTRACTION
		core.radius = cut.radius
		core.height = cut.span
		core.sides = 18
		core.smooth_faces = true
		core.material = wet
		core.basis = F.along(cut.axis)
		core.position = cut.a+cut.axis*cut.span*0.5
		visual.add_child(core)
	for center_at in [cut.a,cut.a+cut.axis*cut.span] if cut.span>0.0001 else [cut.a]:
		if not bounds.grow(cut.radius).has_point(center_at):
			continue
		var scoop := CSGSphere3D.new()
		scoop.operation = CSGShape3D.OPERATION_SUBTRACTION
		scoop.radius = cut.radius
		scoop.radial_segments = 20
		scoop.rings = 12
		scoop.smooth_faces = true
		scoop.material = wet
		scoop.position = center_at
		visual.add_child(scoop)

# Material removal and muscle readings use the same local cut. The section mask
# is a union, not a sum, so a second cut cannot charge the same fibre twice.
func carve(a: Vector3, b: Vector3, radius: float) -> Dictionary:
	var span := a.distance_to(b)
	var axis := a.direction_to(b)
	var cut := {"a":a,"axis":axis,"span":span,"r2":radius*radius,"radius":radius}
	cuts.append(cut)
	if cuts.size()==1:
		holes.resize(STATIONS*samples.size())
		counts.resize(STATIONS*2)
		new_surface()
	else:
		subtract(cut)
	var report := {"front":0.0,"back":0.0,"weakest":0.0,"bottom":INF,"top":-INF,"lost":true}
	var lower := minf(a.y,b.y)-radius
	var upper := maxf(a.y,b.y)+radius
	var size := samples.size()
	for station in STATIONS:
		var y := (station+0.5)*length/STATIONS
		if y <= low or y >= high:
			continue
		var n := station*2
		if y >= lower and y <= upper:
			var r := ring(y)
			for i in size:
				var offset := station*size+i
				if holes[offset]:
					continue
				var sample := samples[i]
				var d := Vector3(sample.x*r.y,y,sample.y*r.z+r.w)-a
				var proj := clampf(d.dot(axis),0.0,span)
				if (d-axis*proj).length_squared() <= radius*radius:
					holes[offset] = 1
					counts[n+int(sample.y>=0)] += 1
			report.front = maxf(report.front,2.0*counts[n]/size)
			report.back = maxf(report.back,2.0*counts[n+1]/size)
		var total := float(counts[n]+counts[n+1])/size
		if total >= 1.0:
			report.bottom = minf(report.bottom,y)
			report.top = maxf(report.top,y)
		else:
			report.lost = false
		if total > damage:
			damage = total
			report.weakest = y
	return report

func tail(from: float):
	var piece = get_script().new()
	piece.setup(id,kind)
	piece.low = from
	piece.high = high
	piece.finish = finish.duplicate()
	piece.stains = stains.duplicate()
	piece.cuts = cuts.duplicate()
	piece.holes = holes.duplicate()
	piece.counts = counts.duplicate()
	piece.wound = wound
	piece.drip = drip
	piece.new_surface()
	return piece

func react(dt: float) -> void:
	speed += (-140.0*spring-14.0*speed)*dt
	spring = (spring+speed*dt).limit_length(0.071)
	if drip > 0:
		drip -= dt
		drip_wait -= dt
