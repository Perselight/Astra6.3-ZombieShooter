extends Node3D

const F = preload("res://forms.gd")
const Kit = preload("res://equipment.gd")
enum { BLOOD, SPARK, CHIP, BRASS, SMOKE, MIST, FLASH }
const MARK_BATCH := 512
const GRAVITY := Vector3(0,-11.5,0)

var game
var particles: Array = []
var models: Array[MultiMesh] = []
var marks := [null,null]
var pad_marks := {}
var moving := 0
var settled := 0
var impacts := 0
var fragments := {}
var light: OmniLight3D
var strength := 0.0
var light_life := 0.0
var mark_finish := []
var sounds := []

func setup(controller) -> void:
	game = controller
	light = F.light(self,Vector3.ZERO,"ffa63f",0,4.2)
	var sphere := SphereMesh.new()
	sphere.radial_segments = 8
	sphere.rings = 4
	var cube := BoxMesh.new()
	var chip := F.lathe([Vector4(-0.42,0.12,0.22,-0.1),Vector4(0.08,0.61,0.42,0.04),
		Vector4(0.51,0.18,0.13,0.19)],5)
	var case := CylinderMesh.new()
	case.radial_segments = 10
	case.height = 1.0
	var quad := QuadMesh.new()
	var smoke := StandardMaterial3D.new()
	smoke.albedo_texture = F.plume_texture(false)
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke.billboard_keep_scale = true
	smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var finishes := [F.mat("790816",0.12,0.19),F.mat("ffbc46",0.2,0.29,4),F.mat("6a191a",0.2,0.35),
		F.mat("d8a049",0.65,0.32),smoke,smoke,F.flare()]
	for i in finishes.size():
		var template: Mesh = [sphere,cube,chip,case,quad,quad,quad][i]
		var finish: StandardMaterial3D = finishes[i].duplicate()
		finish.vertex_color_use_as_albedo = true
		models.append(batch(template,finish,64))
	for blood in [false,true]:
		mark_finish.append(stamp(blood))

func batch(mesh: Mesh, finish: Material, capacity: int, surface: Node3D = null) -> MultiMesh:
	var buffer := MultiMesh.new()
	buffer.transform_format = MultiMesh.TRANSFORM_3D
	buffer.use_colors = true
	buffer.mesh = mesh
	buffer.instance_count = capacity
	buffer.visible_instance_count = 0
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = buffer
	inst.material_override = finish
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var host := surface if surface else self
	host.add_child(inst)
	return buffer

func stamp(blood: bool) -> StandardMaterial3D:
	var img := Image.create(128,128,false,Image.FORMAT_RGBA8)
	for i in 128:
		for j in 128:
			var v := (Vector2(i,j)-Vector2(64,64))/64.0
			var angle := v.angle()
			var dist := v.length()+sin(angle*7.0)*0.056+cos(angle*13.0)*0.047+sin(angle*23.0)*0.021
			var fleck := randf_range(-0.038,0.038)
			if blood:
				if dist+fleck<0.61:
					var color := Color("640811").lerp(Color("310811"),minf(1,dist+fleck))
					img.set_pixel(i,j,color)
			else:
				if dist+fleck<0.39:
					img.set_pixel(i,j,Color("070b0d"))
				elif dist+fleck<0.58:
					img.set_pixel(i,j,Color("9c9690").darkened(randf()*0.38))
				elif dist+fleck<0.89:
					img.set_pixel(i,j,Color(0.09,0.11,0.12,0.3))
	if blood:
		for j in 24:
			var pos := Vector2(64,64)+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(32,60)
			var radius := randi_range(1,4)
			for x in range(-radius,radius+1):
				for y in range(-radius,radius+1):
					if x*x+y*y<=radius*radius:
						img.set_pixel(int(pos.x)+x,int(pos.y)+y,Color("650712"))
	img.generate_mipmaps()
	var finish := StandardMaterial3D.new()
	finish.albedo_texture = ImageTexture.create_from_image(img)
	finish.vertex_color_use_as_albedo = true
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.roughness = 0.2 if blood else 0.72
	finish.metallic = 0.09
	return finish

func mark(pos: Vector3, normal: Vector3, width: float, blood: bool, surface: Node3D = null) -> void:
	var index := int(blood)
	var stamps := marks
	if surface:
		if not pad_marks.has(surface):
			pad_marks[surface] = [null,null]
		stamps = pad_marks[surface]
		pos = surface.to_local(pos)
	var mm: MultiMesh = stamps[index]
	if mm==null or mm.visible_instance_count==mm.instance_count:
		mm = batch(QuadMesh.new(),mark_finish[index],MARK_BATCH,surface)
		stamps[index] = mm
	var z := normal.normalized()
	var x := (Vector3.RIGHT if absf(z.y)>0.91 else Vector3.UP).cross(z).normalized()
	var axis := Basis(x,z.cross(x),z)*Basis(Vector3.BACK,randf()*TAU)
	axis = axis.scaled_local(Vector3(width,width*randf_range(0.71,1.27),1))
	var i := mm.visible_instance_count
	mm.set_instance_transform(i,Transform3D(axis,pos+z*randf_range(0.009,0.013)))
	mm.set_instance_color(i,Color.WHITE)
	mm.visible_instance_count += 1
	if blood: settled += 1
	else: impacts += 1

func particle(type: int, pos: Vector3, velocity: Vector3, width: float, life: float, subject := -1) -> void:
	particles.append({"type":type,"p":pos,"v":velocity,"width":width,"life":life,"total":life,
		"angle":randf()*TAU, "subject":subject, "rest":false})
	if type==CHIP:
		fragments[subject] = fragments.get(subject,0)+1

func clear_fragments() -> void:
	fragments.clear()
	for i in range(particles.size()-1,-1,-1):
		if particles[i].type==CHIP:
			particles.remove_at(i)
	models[CHIP].visible_instance_count = 0

func jitter() -> Vector3:
	return Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1)).normalized()

func spark(pos: Vector3, normal: Vector3, count: int) -> void:
	for i in count:
		particle(SPARK,pos,(normal+jitter())*randf_range(0.83,4.0),randf_range(0.003,0.009),randf_range(0.13,0.47))

func ricochet(hit: Dictionary, blade: bool) -> void:
	mark(hit.pos,hit.normal,0.048 if blade else 0.106,false,hit.surface)
	spark(hit.pos,hit.normal,5 if blade else 9)
	game.sound.play("clank",hit.pos,-2.0 if blade else -5.0)
	particle(SMOKE,hit.pos,hit.normal*0.35,0.34,0.55)

func armor(pos: Vector3, direction: Vector3) -> void:
	game.sound.play("ping",pos,0.5)
	spark(pos,-direction,21)

func spray(pos: Vector3, axis: Vector3, count: int, speed: float) -> void:
	for i in count:
		var dir := (axis+jitter()*0.73).normalized()+Vector3.UP*0.18
		particle(BLOOD,pos,dir*speed*randf_range(0.52,1.32),randf_range(0.006,0.023),4.0)

func wound(subject, pos: Vector3, dir: Vector3, force: float, heavy: bool, blade: bool) -> void:
	game.sound.play("slice" if blade else "flesh",pos)
	spray(pos,-dir,5 if blade else 9,clampf(sqrt(force)*0.6,1.4,6.7))
	if heavy:
		spray(pos,dir,34,11.2)
		for i in 8:
			particle(MIST,pos,dir*randf_range(0.68,2.9)+jitter(),randf_range(0.45,0.99),randf_range(0.3,0.66))
	var chips := clampi(int(sqrt(force)*0.66),1,18)
	for i in chips:
		particle(CHIP,pos,(jitter()-dir*0.5)*randf_range(1.0,4.7),randf_range(0.011,0.043),4.0,subject.number)

func drip(pos: Vector3) -> void:
	if pos.y>0.023:
		particle(BLOOD,pos,jitter()*0.08,0.014,3.0)

func pulse(pos: Vector3, width: float, power: float) -> void:
	light.position = pos
	light.omni_range = width
	strength = power
	light.light_energy = power
	light_life = 0.11

func blast(pos: Vector3, radius: float) -> void:
	pulse(pos,4.6+radius,17.0)
	particle(FLASH,pos,Vector3.ZERO,2.58*radius,0.19)
	for j in 9:
		var v := jitter()
		particle(FLASH,pos+v*0.04,v*4.73*radius,randf_range(0.87,1.83)*radius,randf_range(0.12,0.27))
	game.sound.play("blast",pos,4.0)
	spark(pos,Vector3.UP*0.62,48)
	for j in 12:
		particle(SMOKE,pos,(jitter()+Vector3.UP*0.76)*1.6,1.64*radius,1.24)

func muzzle(camera: Camera3D, slot: int, right: bool, aim: float) -> void:
	var model = game.player.view
	var muzzle_pos: Vector3 = model.gun.flash.global_position
	var expansion := tan(deg_to_rad(camera.fov)*0.5)/tan(deg_to_rad(model.camera.fov)*0.5)
	muzzle_pos.x *= expansion
	muzzle_pos.y *= expansion
	var pos := camera.to_global(muzzle_pos)
	if light_life<=0 or strength<8.0:
		pulse(pos,3.85,3.1)
	for j in 3:
		particle(SMOKE,pos,jitter()*0.23+Vector3.UP*0.33-camera.global_basis.z*0.16,0.31,randf_range(0.41,0.83))
	if slot!=Kit.MAGNUM and slot!=Kit.TITAN:
		var velocity := camera.global_basis*Vector3(2.3 if right else -2.3,1.46,-0.4)+jitter()*0.4
		particle(BRASS,camera.to_global(Vector3((1-aim)*0.132,-0.1,-0.48)),velocity,0.012,2.0)
		sounds.append([0.044,"slide" if slot==Kit.PISTOL else "bolt"])
	else:
		sounds.append([0.09,"cylinder"])

func tick_particle(p: Dictionary, dt: float) -> bool:
	if p.rest: return true
	p.life -= dt
	var kind: int = p.type
	if p.life<=0: return false
	var delta: Vector3 = p.v*dt
	if kind>=SMOKE:
		p.p += delta
		p.v *= exp(-dt*1.35)
		return true
	p.v += GRAVITY*dt
	if kind==BLOOD:
		var contact: Dictionary = game.arena.cast(p.p,delta.normalized(),delta.length())
		if not contact.is_empty():
			mark(contact.pos,contact.normal,p.width*randf_range(3.8,7.5),true,contact.surface)
			return false
		moving += 1
	p.p += delta
	if p.p.y<=0.014 and kind!=BLOOD:
		p.p.y = 0.015
		p.v.y = absf(p.v.y)*0.35
		p.v *= 0.62
		if kind==CHIP and p.v.length_squared()<0.16:
			p.rest = true
	return true

func step(dt: float) -> void:
	for i in range(sounds.size()-1,-1,-1):
		sounds[i][0] -= dt
		if sounds[i][0]<=0:
			game.sound.play(sounds[i][1],null,-6.8)
			sounds.remove_at(i)
	if light_life>0:
		light_life = maxf(0,light_life-dt)
		light.light_energy = strength*pow(light_life/0.11,2)
	moving = 0
	var counts := [0,0,0,0,0,0,0]
	for i in range(particles.size()-1,-1,-1):
		var p: Dictionary = particles[i]
		if not tick_particle(p,dt):
			particles.remove_at(i)
			continue
		counts[p.type] += 1
	for kind in models.size():
		var mm := models[kind]
		if counts[kind]>mm.instance_count:
			mm.instance_count = counts[kind]*2
		mm.visible_instance_count = counts[kind]
	for p in particles:
		var kind: int = p.type
		var left: float = p.life/p.total
		var width: float = p.width
		var color := Color.WHITE
		var axis := Basis.IDENTITY
		var shape := Vector3.ONE*width
		match kind:
			BLOOD, SPARK:
				shape.y *= 1.72 if kind==BLOOD else 2.7+left*8.7
				if kind==SPARK:
					color = Color("ef290a").lerp(Color("fff5c0"),left)
					shape.x *= left
					shape.z *= left
				if p.v.length_squared()>0.001: axis = F.along(p.v)
			CHIP, BRASS:
				axis = Basis.from_euler(Vector3(p.angle,p.life*15.0,0.21))
				shape.y *= 0.65 if kind==CHIP else 2.4
			SMOKE, MIST:
				shape *= 1.14-left*0.97
				color = Color(0.66,0.71,0.77,0.56*left) if kind==SMOKE else Color(0.55,0.019,0.044,0.87*left)
				if kind==SMOKE and p.total>1.0:
					color = Color(0.18,0.19,0.21,0.78*left).lerp(Color(1.0,0.5,0.08,0.97),smoothstep(0.73,1.0,left))
			FLASH:
				shape *= 1.11-left*left
				color = Color("ff5223").lerp(Color("fff3b5"),left)
				color.a = smoothstep(0,0.68,left)
		var mm := models[kind]
		counts[kind] -= 1
		mm.set_instance_transform(counts[kind],Transform3D(axis.scaled_local(shape),p.p))
		mm.set_instance_color(counts[kind],color)
