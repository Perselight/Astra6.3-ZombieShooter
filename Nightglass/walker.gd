extends Node3D

const Kit = preload("res://equipment.gd")
const Rig = preload("res://rig.gd")
const Section = preload("res://section.gd")
const FLAT := Vector3(1,0,1)
const THRESHOLD := 0.325
const MUSCLES := ["Elbow bend","Elbow extend","Hand close","Hand open","Knee bend","Knee extend"]
const ORGANS := ["Heart","L lung","R lung","Liver","Brain"]
const CENTERS := [Vector3(-0.044,0.325,-0.032), Vector3(-0.098,0.374,-0.005),
	Vector3(0.098,0.374,-0.005), Vector3(0.054,0.16,-0.032),Vector3(0,0.244,-0.016)]
const RADII := [0.039,0.078,0.078,0.072,0.076]
const PARENT := [-1,0,1,1,1,3,4,5,6,0,0,9,10,11,12]
const WINDUP := [0.9,0.9,1.27,0.74]
const PERIOD := [2.3,2.3,3.25,1.89]
const LOSS := [7.92,7.92,11.20,6.12]
const DRAIN := [0.106,0.106,0.149,0.082]
const SPEED := [1.56,1.56,1.73,3.12]

var game
var number: int
var kind: int
var passive: bool
var size: float
var radius: float
var maximum: float
var health: float
var windup: float
var reach: float
var rig := Rig.new()
var parts: Array
var loose: Array = []
var hits := 0
var exits := 0
var separations := 0
var impulse := 0.0
var frame := 1.0
var deformation := 0.0
var fractures := [false,false,false,false]
var muscle := PackedFloat64Array()
var last_muscle := -1
var slice := 0.0
var organs := [1.0,1.0,1.0,1.0,1.0]
var stamina := 1.0
var bleeding := 0.0
var travel := Vector3.ZERO
var internal_speed := Vector3.ZERO
var compression := 0.0
var torque := Vector3.ZERO
var angular := Vector3.ZERO
var thrust := Vector3.ZERO
var velocity := Vector3.ZERO
var stride := 0.0
var pace := 0.0
var balance := 1.0
var fall_dir := Vector3.BACK
var fall := 0.0
var grounded := false
var rest_time := 0.0
var rising := false
var incapacitated := false
var unconscious := 0.0
var attack := -1.0
var arm := -1
var last_hand := 0
var committed := Vector3.ZERO
var next_attack := 0.0
var path_timer := 0.0
var goal := Vector3.ZERO
var transfer_wait := 0.0

func setup(controller, index: int, variant: int, start: Vector3) -> void:
	game = controller
	number = index
	kind = variant
	passive = game.room==game.CONDITION
	size = 2.0 if kind==2 else 1.0
	radius = 0.307*size
	maximum = 100.0*size
	health = maximum
	windup = WINDUP[kind]
	reach = 2.0 if kind==2 else 1.36
	position = start
	var dir: Vector3 = game.player.position-start
	rotation.y = atan2(-dir.x,-dir.z)
	scale = Vector3.ONE*size
	stride = index*0.861
	muscle.resize(12)
	add_child(rig)
	rig.setup(self)
	parts = rig.parts
	rig.pose(0.0,false,false)

func dead() -> bool:
	return health <= 0

func state() -> String:
	if dead(): return "Dead"
	if unconscious>0: return "Knocked out"
	if incapacitated: return "Incapacitated"
	if rising: return "Getting up"
	if grounded: return "Down"
	if attack>=0: return "Attacking"
	if pace>0.13: return "Approaching"
	return "Standing"

func failed(side: int, action: int) -> bool:
	return muscle[side*6+action]>=THRESHOLD

func failures() -> int:
	var count := 0
	for peak in muscle:
		if peak>=THRESHOLD:
			count += 1
	return count

func actuate(current: float, target: float, side: int, action: int, dt: float) -> float:
	var section: int = [5,7,11][action/2]+side
	if not parts[section] or fractures[side+int(action==4)*2]:
		return 0.0
	if failed(side,action+int(target<current)):
		return current
	return move_toward(current,target,dt*4.2*organs[4])

func arm_usable(side: int) -> bool:
	return parts[3+side]!=null and parts[5+side]!=null and parts[7+side]!=null and not fractures[side] and not (
		failed(side,0) or failed(side,1) or failed(side,2) or failed(side,3))

func support() -> int:
	var count := 0
	for i in 2:
		if parts[9+i] and parts[11+i] and parts[13+i] and not fractures[2+i] and not failed(i,5):
			count += 1
	return count

func strike_fraction() -> float:
	if attack<0: return 0.0
	return smoothstep(windup-0.24,windup,attack)*(1.0-smoothstep(windup,windup+0.34,attack))

func stop_attack() -> void:
	attack = -1
	arm = -1

func strike(dt: float) -> void:
	if not arm_usable(arm) or balance<0.45 or grounded:
		stop_attack()
		return
	var before := attack
	attack += dt
	if before < windup-0.18 and attack >= windup-0.18:
		game.sound.play("swing",position+Vector3.UP*size,0.0,0.75 if kind==2 else 1.0)
	if before < windup and attack>=windup:
		var pos: Vector3 = game.player.position+Vector3.UP*game.player.eye*0.79
		var delta := (pos-position)*FLAT
		var facing := ((committed-position)*FLAT).normalized()
		var source := position+Vector3.UP*1.36*size
		if delta.length()<=reach+0.045 and pos.distance_to(committed)<0.64*sqrt(size) and \
				delta.normalized().dot(facing)>0.77 and game.arena.clear(source,pos):
			game.player.hurt(LOSS[kind],DRAIN[kind],facing*(2.5 if kind!=2 else 4.3))
	if attack>=PERIOD[kind]:
		stop_attack()

func pursue(dt: float) -> Vector3:
	if passive or grounded:
		return Vector3.ZERO
	if attack>=0:
		strike(dt)
		return Vector3.ZERO
	var player = game.player
	var delta: Vector3 = (player.position-position)*FLAT
	var distance := delta.length()
	var to_player := delta.normalized()
	var eye: Vector3 = player.position+Vector3.UP*player.eye*0.79
	var near := distance<reach+0.015
	var can_hit: bool = near and game.arena.clear(position+Vector3.UP*1.36*size,eye)
	path_timer -= dt
	if path_timer<=0:
		goal = game.arena.waypoint(position,kind==2)
		path_timer = 0.16+0.008*(number%7)
	var direction := to_player if can_hit else ((goal-position)*FLAT).normalized()
	if not can_hit:
		var avoid := Vector3.ZERO
		for other in game.walkers:
			if other==self: continue
			var gap: Vector3 = position-other.position
			var range_to: float = radius+other.radius+0.53
			if gap.length_squared()<range_to*range_to and direction.dot(gap)<0:
				var tangent := gap.slide(direction)
				if tangent.length_squared()<0.001:
					tangent = direction.cross(Vector3.UP)*(1 if number%2 else -1)
				avoid += tangent.normalized()*(1.0-gap.length()/range_to)
		direction = (direction+avoid.limit_length(0.78)).normalized()
	var yaw := atan2(-direction.x,-direction.z)
	rotation.y = rotate_toward(rotation.y,yaw,dt*4.15*(0.3+0.7*organs[4]))
	var facing := -basis.z.normalized()
	if can_hit and game.time>=next_attack and balance>=0.54 and facing.dot(to_player)>0.91:
		var which := 1-last_hand
		if not arm_usable(which):
			which = last_hand
		if arm_usable(which):
			committed = eye
			last_hand = which
			arm = which
			attack = 0.0
			next_attack = game.time+PERIOD[kind]
			stamina = maxf(0,stamina-0.054)
			return Vector3.ZERO
	if can_hit and distance<reach*0.83:
		return Vector3.ZERO
	var effort: float = (0.58+0.42*stamina)*(0.48+0.52*organs[4])
	var plant := clampf((distance-reach*0.68)/1.35,0.34,1.0)
	var uneven := 0.94+0.12*sin(stride)+0.05*cos(2.0*stride)
	if failed(0,4) or failed(1,4):
		uneven *= 0.54
	return facing*maxf(facing.dot(direction),0.0)*SPEED[kind]*plant*uneven*effort

func fall_over(dir: Vector3, wait: float) -> void:
	var flat := dir*FLAT
	if flat.length_squared()>0.0001:
		fall_dir = flat.normalized()
	grounded = true
	rising = false
	rest_time = maxf(rest_time,wait)
	stop_attack()

func balance_step(dt: float) -> void:
	if not grounded:
		balance = move_toward(balance,1.0,dt*(0.24+0.34*stamina))
		return
	if rising:
		fall = move_toward(fall,0.0,dt*0.69)
		if fall==0:
			rising = false
			grounded = false
			balance = 0.76
			path_timer = 0.0
			stamina = maxf(0.0,stamina-0.16)
		return
	var old := fall
	fall = move_toward(fall,1.0,dt*1.65)
	if old<0.87 and fall>=0.87:
		game.sound.play("fall",position,0,1.0/sqrt(size))
	if fall>=1.0:
		rest_time -= dt
		if rest_time<=0 and not dead() and unconscious<=0 and not incapacitated and thrust.length()<0.42:
			rising = true

func obstruct(pos: Vector3, r: float, fraction := 1.0) -> Vector3:
	if parts[0]:
		var center := position
		if fall>0.01:
			var upper := 0.72 if parts[2] else (0.38 if parts[1] else 0.07)
			var lower := 0.72 if parts[11] or parts[12] else (0.33 if parts[9] or parts[10] else 0.07)
			center += fall_dir*clampf(fall_dir.dot(pos-position),-lower*fall*size,upper*fall*size)
		var d := (pos-center)*FLAT
		var min_d := r+radius
		if d.length_squared() < min_d*min_d:
			if d.is_zero_approx(): d = Vector3.RIGHT*0.0001
			pos += d.normalized()*(min_d-d.length())*fraction
	for group in loose:
		pos = group.obstruct(pos,r)
	return pos

func move_body(dt: float) -> void:
	if not parts[0]: return
	var intent := pursue(dt)
	velocity = velocity.move_toward(intent,dt*(14.0 if attack>=0 or grounded else 9.0))
	pace = move_toward(pace,minf(1.0,velocity.length()/SPEED[kind]),dt*5.5)
	var before := stride
	stride += dt*(velocity.length()*4.66/size+pace*1.8)
	if int(before/PI)!=int(stride/PI) and not grounded:
		game.sound.play("step",position+Vector3.UP*0.14,-3.8,0.67 if kind==2 else 0.91)
	var next := position+(velocity+thrust)*dt
	transfer_wait -= dt
	for other in game.walkers:
		if other==self:
			for group in loose:
				next = group.obstruct(next,radius)
			continue
		var delta: Vector3 = other.position-next
		if delta.length_squared()>16.0 and other.loose.is_empty():
			continue
		var pushed: Vector3 = other.obstruct(next,radius,0.55)
		if not pushed.is_equal_approx(next):
			var dir := delta.normalized()
			var transfer := thrust.dot(dir)
			if transfer>1.9 and transfer_wait<=0 and other.transfer_wait<=0:
				other.thrust += dir*transfer*0.76*size/other.size
				other.balance -= transfer*0.29*size/other.size
				if other.balance<=0:
					other.fall_over(dir,1.16)
				thrust *= 0.46
				transfer_wait = 0.29
				other.transfer_wait = 0.13
			next = pushed
	next = game.player.block(next,radius)
	position = game.arena.constrain(next,radius,1.84*size)
	thrust *= exp(-dt*(3.65 if not grounded else 3.14))
	if fall>0.1:
		for end in [-0.73,0.82]:
			var point: Vector3 = position+fall_dir*end*size*fall
			position += game.arena.constrain(point,radius*0.67,0.33*size)-point

func step(dt: float, flex: bool, curl: bool) -> void:
	if not dead():
		health = maxf(0,health-dt*bleeding*(1.0+(1.0-organs[3])*4.0))
		if dead():
			fall_over(basis.z,1.0)
		var breath: float = (organs[1]+organs[2])*0.5
		var ceiling: float = organs[0]*(0.36+0.64*breath)
		stamina = clampf(stamina+dt*(breath*organs[0]*0.12-pace*(0.092 if kind!=3 else 0.136)),0.0,ceiling)
	unconscious = maxf(0,unconscious-dt)
	balance_step(dt)
	move_body(dt)
	angular += (-52.0*torque-9.0*angular)*dt
	torque = (torque+angular*dt).limit_length(0.53)
	internal_speed += (-130.0*travel-13.0*internal_speed)*dt
	travel = (travel+internal_speed*dt).limit_length(0.054)
	compression *= exp(-dt*2.75)
	deformation = 0
	for p in parts:
		if p:
			update_part(p,dt)
	rig.pose(dt,flex,curl)
	for i in range(loose.size()-1,-1,-1):
		var group = loose[i]
		if group.pieces.is_empty():
			group.free()
			loose.remove_at(i)
			continue
		group.step(dt,game)
		for p in group.pieces:
			update_part(p,dt)

func update_part(p, dt: float) -> void:
	p.react(dt)
	deformation = maxf(deformation,(p.spring+p.permanent).length()*size)
	if p.drip>0 and p.drip_wait<=0:
		p.drip_wait = randf_range(0.17,0.68)
		if p.wound.y>=p.low and p.wound.y<=p.high:
			game.effects.drip(p.to_global(p.wound))

func intersect(origin: Vector3, dir: Vector3, limit: float, excluded: Dictionary) -> Dictionary:
	var hit := {}
	var center := position+Vector3.UP*(0.93-0.73*fall)*size
	var closest := origin+dir*clampf((center-origin).dot(dir),0,limit)
	if closest.distance_squared_to(center)<2.12*size*size:
		for p in parts:
			if p==null or excluded.has(p): continue
			var h: Dictionary = p.intersect(origin,dir,limit)
			if not h.is_empty():
				hit = h
				limit = h.dist
	for group in loose:
		for p in group.pieces:
			if excluded.has(p): continue
			var h: Dictionary = p.intersect(origin,dir,limit)
			if not h.is_empty():
				hit = h
				limit = h.dist
	if not hit.is_empty():
		hit.walker = self
	return hit

func nearest(point: Vector3, limit: float) -> Dictionary:
	var hit := {}
	if point.distance_to(position)>limit+2.4*size:
		return hit
	for p in parts:
		if not p: continue
		var near: Vector3 = p.closest(point)
		var dist := near.distance_to(point)
		if dist<limit:
			hit = {"part":p,"pos":near,"dist":dist}
			limit = dist
	return hit

func armored(part) -> bool:
	return kind==1 and part.id<2

func push(p, dir: Vector3, force: float, point: Vector3) -> void:
	impulse = force
	var intensity := pow(force/12.5,0.63)/pow(size,1.3)
	var drive := (dir*FLAT).normalized()
	if drive.is_zero_approx(): drive = basis.z.normalized()
	if p.loose:
		p.loose.kick((dir+Vector3.UP*0.34)*minf(13,1.7*intensity))
		return
	var local_dir := (basis.inverse()*dir).normalized()
	var lever := to_local(point)-Vector3.UP*0.93
	p.speed += local_dir*minf(2.5,0.25*intensity)
	angular += lever.cross(local_dir)*minf(7.2,1.8*intensity)
	internal_speed += local_dir*minf(1.8,0.152*intensity)
	compression = minf(0.94,compression+0.103*intensity)
	thrust = (thrust+drive*minf(23,1.04*intensity)).limit_length(27)
	balance -= intensity*(0.32 if p.id==2 or p.id>=9 else 0.252)
	if balance<0.45:
		stop_attack()
	if grounded or balance<=0.0 or rising:
		fall_over(drive,clampf(0.5+intensity*0.24,0.83,3.25))

func deflect(hit: Dictionary, dir: Vector3, force: float) -> void:
	push(hit.part,dir,force,hit.pos)

func splash(part, dir: Vector3, damage: float, force: float) -> void:
	push(part,dir,force,part.center())
	hits += 1
	health = maxf(0,health-damage)
	if dead(): fall_over(dir,1.0)

func injure_organs(p, a: Vector3, b: Vector3, radius_at: float, damage: float, force: float) -> void:
	if p.id!=1 and p.id!=2:
		return
	for i in ORGANS.size():
		if (i==4)!=(p.id==2):
			continue
		var center: Vector3 = CENTERS[i]+travel
		var closest := Geometry3D.get_closest_point_to_segment(center,a,b)
		var distance := center.distance_to(closest)
		var reach_in: float = RADII[i]+radius_at*0.72
		if distance>=reach_in: continue
		var factor := clampf((reach_in-distance)/RADII[i],0.0,1.0)
		var loss := damage*factor*(0.026 if i==4 else 0.021)
		if i==0 and (distance<=RADII[0]*0.61 or radius_at>distance):
			loss = 1.0
		organs[i] = maxf(0,organs[i]-loss)
		if i==3: bleeding += loss*0.72
		if i==4 and (loss>=0.33 or force>=68):
			unconscious = 4.0
		if (i==4 or i==0) and organs[i]<=0:
			health = 0

func impact(hit: Dictionary, dir: Vector3, slot: int, energy: float, force: float, through: bool, blast: bool, stroke: int) -> void:
	var p = hit.part
	var location: int = p.id
	var attached: bool = p.loose==null
	var a: Vector3 = hit.local
	var axis: Vector3 = hit.axis
	var radius_at := (0.0135+0.001*sqrt(energy)+0.0029*pow(force,0.39))/size
	var start := a+axis*radius_at*0.19
	var end := start
	var exit := a
	if blast:
		radius_at = minf(0.58,0.087*pow(force/62.5,0.39))/size
		start = a+axis*radius_at*0.39
		end = start
	elif through:
		radius_at *= 1.14
		exit = p.channel_end(a,axis)
		start = a-axis*0.9
		end = exit+axis*0.9
		p.stain(exit,radius_at*1.9)
	elif stroke==1:
		var cut: Vector3 = (p.global_basis.inverse()*game.player.camera.global_basis.x).normalized()
		start = a-cut*0.073/size
		end = a+cut*0.092/size
		radius_at = 0.014/size
	elif stroke==2:
		radius_at = 0.021/size
		start = a-axis*0.02
		end = a+axis*0.078/size
	p.stain(a,radius_at*2.0)
	var heavy: bool = location==2 and slot in [Kit.MAGNUM,Kit.TITAN,Kit.HEAVY]
	game.effects.wound(self,hit.pos,dir,force,heavy,stroke!=0)
	if through:
		game.effects.spray(p.to_global(exit),dir,5,2.7)
	push(p,dir,force,hit.pos)
	if attached:
		hits += 1
		var multiplier := 0.54 if location>=3 else 1.0
		if location==2: multiplier = 1.78
		health = maxf(0,health-energy*multiplier*(1.0+p.damage*0.24))
		bleeding += energy*0.002*multiplier
		stamina = maxf(0,stamina-0.042)
		var depth := clampf(0.117+force*0.00064,0.11,0.28)/sqrt(size)
		if stroke: depth = 0.045 if stroke==1 else 0.15
		if through: depth = a.distance_to(exit)
		injure_organs(p,a,a+axis*depth,radius_at,energy,force)
		p.permanent = (p.permanent+((basis.inverse()*dir).normalized()*radius_at*0.11)).limit_length(0.019)
	var affected: Array = parts.duplicate() if attached else p.loose.pieces.duplicate()
	var epicenter: Vector3 = p.to_global(start)
	damage_part(p,start,end,radius_at,dir,force)
	if blast:
		for neighbor in affected:
			if not neighbor or neighbor==p or not neighbor.visible: continue
			if neighbor.closest(epicenter).distance_to(epicenter) >= radius_at*size:
				continue
			var center: Vector3 = neighbor.to_local(epicenter)
			neighbor.stain(center,radius_at*1.33)
			if attached and not neighbor.loose:
				injure_organs(neighbor,center,center+axis*0.001,radius_at,energy,force)
			damage_part(neighbor,center,center,radius_at,dir,force)
	if not attached: return
	if arm>=0 and not arm_usable(arm): stop_attack()
	if support()<2:
		incapacitated = true
	if dead() or unconscious>0 or incapacitated:
		fall_over(dir,1.25)
	if dead(): unconscious = 0.0

func record_slice(p, report: Dictionary) -> void:
	if p.id<3 or p.id>12 or maxf(report.front,report.back)==0:
		return
	var side: int = (p.id-3)%2
	var pair := 0 if p.id<5 else (2 if p.id<9 else 4)
	var first := side*6+pair
	var anterior: float = report.front
	var posterior: float = report.back
	if pair==4:
		anterior = report.back
		posterior = report.front
	muscle[first] = maxf(muscle[first],anterior)
	muscle[first+1] = maxf(muscle[first+1],posterior)
	last_muscle = first+int(posterior>anterior)
	slice = maxf(anterior,posterior)

func damage_part(p, start: Vector3, end: Vector3, radius_at: float, dir: Vector3, force: float) -> void:
	var report: Dictionary = p.carve(start,end,radius_at)
	var id: int = p.id
	if not p.loose:
		record_slice(p,report)
		frame = minf(frame,1.0-p.damage)
		if id>=3 and p.damage>0.57 and force>44.0:
			fractures[(id-3)%2+int(id>=9)*2] = true
	var complete: bool = report.lost
	var bottom: float = report.bottom
	var top: float = report.top
	if bottom==INF and force>170 and p.damage>0.81 and report.weakest>0.0:
		bottom = report.weakest
		top = bottom
	if bottom==INF: return
	var kick := (dir+Vector3.UP*0.34)*clampf(0.48*sqrt(force),1.25,12.0)
	sever(p,bottom,top,complete,kick)

func descendant(child: int, ancestor: int) -> bool:
	while child>=0:
		child = PARENT[child]
		if child==ancestor: return true
	return false

func detach(group: Array, kick: Vector3) -> void:
	if group.is_empty(): return
	var chunk := Section.new()
	add_child(chunk)
	for p in group:
		if not p.loose and parts[p.id]==p:
			parts[p.id] = null
	chunk.setup(group,kick)
	loose.append(chunk)

func sever(p, bottom: float, top: float, complete: bool, kick: Vector3) -> void:
	var original = p.loose
	var group: Array = parts if not original else original.pieces
	var below := []
	for child in group:
		if child and descendant(child.id,p.id):
			below.append(child)
	var proximal: bool = not complete and bottom-p.low>0.011
	var distal: bool = not complete and p.high-top>0.011
	if original==null:
		separations += 1
		if p.id<=2:
			health = 0.0
		else:
			fractures[(p.id-3)%2+int(p.id>=9)*2] = true
	if distal:
		var tail = p.tail(top)
		add_child(tail)
		tail.global_transform = p.global_transform
		below.push_front(tail)
	if proximal:
		p.high = bottom
		p.new_surface()
	else:
		if original:
			original.pieces.erase(p)
		else:
			parts[p.id] = null
		p.visible = false
		p.queue_free()
	if not distal and p.id<=1:
		for branch in below:
			if PARENT[branch.id]!=p.id: continue
			var sub := [branch]
			for child in below:
				if descendant(child.id,branch.id):
					sub.append(child)
			detach(sub,kick)
	else:
		detach(below,kick)
