extends Node3D

var pieces: Array = []
var velocity := Vector3.ZERO
var spin := Vector3.ZERO
var radius := 0.1
var settled := false
var age := 0.0

func setup(group: Array, impulse: Vector3) -> void:
	top_level = true
	var center := Vector3.ZERO
	for part in group:
		center += part.center()
	global_position = center / group.size()
	for part in group:
		if part.loose != null:
			part.loose.pieces.erase(part)
		part.reparent(self)
		part.loose = self
		pieces.append(part)
		radius = maxf(radius,part.max_radius*part.global_basis.x.length()+part.position.length()*0.52)
	kick(impulse)

func kick(impulse: Vector3) -> void:
	velocity = (velocity+impulse).limit_length(18.0)
	spin += Vector3(impulse.z*1.8+1.6,impulse.x,-impulse.x*1.6-1.3)
	settled = false

func step(dt: float, game) -> void:
	if settled or pieces.is_empty():
		return
	age += dt
	velocity.y -= 12.0*dt
	position += velocity*dt
	var speed := spin.length()
	if speed > 0.01:
		basis = (Basis(spin/speed,speed*dt)*basis).orthonormalized()
	var min_y := INF
	var lever := Vector3.ZERO
	for p in pieces:
		var t: Transform3D = p.global_transform
		for r in p.profile:
			var y := clampf(r.x,p.low,p.high)
			var h: float = t.origin.y + t.basis.y.y*y + t.basis.z.y*r.w
			var edge := Vector2(t.basis.x.y*r.y,t.basis.z.y*r.z).length()
			if h-edge < min_y:
				min_y = h-edge
				lever = t*Vector3(0,y,r.w)-position
	if min_y<=0.012:
		position.y += 0.012-min_y
		if velocity.y < -2.5:
			game.sound.play("drop",position,-7.0)
		spin += lever.cross(Vector3.UP)*minf(3.0,absf(velocity.y))*4.0
		velocity.y = absf(velocity.y)*0.21
		velocity = velocity.move_toward(Vector3.ZERO,dt*5.8)
		spin = spin.move_toward(Vector3.ZERO,dt*14.0)
		if spin.length_squared()+velocity.length_squared()<0.02:
			settled = true
	var safe: Vector3 = game.arena.constrain(position,radius,radius)
	if safe.x!=position.x:
		velocity.x *= -0.35
	if safe.z!=position.z:
		velocity.z *= -0.35
	position = safe

func obstruct(pos: Vector3, other_radius: float) -> Vector3:
	if position.y > 1.55 or pieces.is_empty() or age<0.22:
		return pos
	var d := (pos-position)*Vector3(1,0,1)
	var sum := radius+other_radius
	if d.length_squared() >= sum*sum:
		return pos
	var push := d.normalized()*(sum-d.length())
	if push.length()>0.002:
		kick(-push*7.0)
	return pos+push*0.42
