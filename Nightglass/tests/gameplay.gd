extends SceneTree

const Main = preload("res://main.tscn")
const Kit = preload("res://equipment.gd")
const DT := 1.0/60
var game
var checks := 0
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func close(actual: float, expected: float, label: String, tolerance:=0.0001) -> void:
	check(absf(actual-expected)<tolerance,"%s: %.6f instead of %.6f"%[label,actual,expected])

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func tick(frames: int) -> void:
	for i in frames:
		game._physics_process(DT)

func run() -> void:
	game = Main.instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	await process_frame
	menu_and_loadout()
	movement_and_care()
	weapons()
	group_and_reset()
	attacks()
	obstacles()
	projectiles()
	physiology()
	game.leave_room()
	await process_frame
	print("Nightglass: %d checks, %d failures"%[checks,errors])
	quit(int(errors!=0))

func menu_and_loadout() -> void:
	check(game.screen==game.SELECT and game.hud.focus==1,"Condition selected at launch")
	key(KEY_C)
	check(game.screen==game.CONTROLS,"Controls shortcut")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(game.screen==game.SELECT and game.hud.focus==3,"Esc only selects Quit")
	key(KEY_1)
	check(game.at_shop() and game.walkers.size()==3,"Shop reachable at entry")
	check(game.walkers[0].kind==1 and game.walkers[1].kind==2 and game.walkers[2].kind==3,"Opening lineup")
	key(KEY_4)
	key(KEY_E)
	check(game.screen==game.SHOP and game.shop_slot==0,"Knife opens pistol settings")
	key(KEY_2)
	game.gear.rounds[1] = 2
	for i in 6: key(KEY_RIGHT)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	key(KEY_DOWN)
	for i in 3: key(KEY_RIGHT)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	var time: float = game.time
	tick(90)
	close(game.time,time,"Shop freezes encounter")
	close(game.gear.rate(1),4.88,"Five non-compounding fire-rate levels")
	close(game.gear.damage(1),56.4,"Independent damage setting")
	close(game.gear.force(1),132.8,"Impact setting")
	check(game.gear.ammo(1)==Kit.PIERCING and game.gear.passes(1)==4,"Active ammunition")
	key(KEY_ESCAPE)
	check(game.player.slot==3 and game.gear.rounds[1]==2,"Esc preserves held item, rounds and edits")
	key(KEY_E)
	key(KEY_2)
	key(KEY_E)
	check(game.player.slot==1 and game.gear.rounds[1]==2,"Equip without refilling")
	key(KEY_E)
	key(KEY_R)
	check(game.gear.rounds[1]==2 and game.gear.ammo(1)==Kit.NORMAL,"Reset gun does not reload")
	key(KEY_1)
	key(KEY_RIGHT)
	key(KEY_ESCAPE)
	key(KEY_F1)
	key(KEY_ESCAPE)
	key(KEY_S)
	key(KEY_S)
	key(KEY_ENTER)
	check(game.screen==game.SELECT and game.hud.focus==0,"Returning highlights previous room")
	key(KEY_2)
	check(not game.instruments and game.gear.rate(0)==7.5,"Loadout follows room selection; instruments close")
	game.gear.reset(0)

func movement_and_care() -> void:
	var p = game.player
	var start: Vector3 = p.position
	p.move(0.25,Vector2(1,-1),false,false)
	close(p.position.distance_to(start),3.9*0.25,"Diagonal normalized")
	p.move(0.1,Vector2.UP,false,true)
	close(p.speed,6.8,"Sprint speed")
	p.move(0.1,Vector2.UP,true,true)
	close(p.speed,1.92,"Crouch speed and sprint restriction")
	p.sights = true
	p.move(0.33,Vector2.UP,false,true)
	p.render_pose()
	close(p.speed,3.9*0.62,"Full aim movement")
	close(p.camera.fov,54,"Sighted field of view")
	p.sights = false
	p.position = Vector3(-6,0,0)
	tick(170)
	check(not p.feet[0] and not p.feet[1],"Opposing stride pads impair both legs")
	close(p.loss,1.46,"Stride pad latches prevent repeated contacts")
	var pad = game.arena.pads[0].node
	game.trace(pad.position+Vector3.BACK*1.25,Vector3.FORWARD,2.0)
	check(game.effects.pad_marks.has(pad),"Marks on retracting pads stay on their surface")
	p.move(DT,Vector2.UP,false,true)
	close(p.speed,1.16,"Crawl speed and sprint restriction")
	key(KEY_F)
	close(p.loss,0.292,"Emergency care leaves one fifth of loss")
	p.hurt(1,1,Vector3.ZERO)
	key(KEY_F)
	close(p.loss,1.292,"New loss not covered by prior care")
	key(KEY_F5)
	p = game.player
	p.position = Vector3(6,0,0)
	tick(160)
	check(not p.usable(),"Both opposing grip pads connect")
	key(KEY_7)
	p.button(MOUSE_BUTTON_LEFT,true)
	check(p.slot==0 and game.gear.rounds[0]==15,"No hands prevents switching and firing")
	p.position.z = 1.8
	tick(60)
	p.position.z = 0
	tick(175)
	close(p.loss,2.92,"Clearing and returning rearms the pads")
	key(KEY_F5)
	p = game.player
	p.impair(1,true)
	p.render_pose()
	check(p.view.mount.scale.x<0 and p.usable(),"Right arm loss shifts grip to left hand")
	p.button(MOUSE_BUTTON_LEFT,true)
	close(p.kick,Kit.KICK[0]*1.24,"One handed recoil")
	p.impair(0,false)
	p.move(DT,Vector2.UP,false,true)
	close(p.speed,1.95,"A limp prevents sprinting")
	p.condition = 0
	tick(1)
	close(game.player.condition,100,"Automatic restart on depletion")
	check(game.player.arms==[true,true] and not game.player.treated,"Restart restores limbs and care")
	game.player.position.y = -5
	tick(1)
	check(game.player.position==game.arena.start,"Out of bounds restarts")

func weapons() -> void:
	var p = game.player
	p.yaw = PI
	p.render_pose()
	p.button(MOUSE_BUTTON_LEFT,true)
	tick(34)
	check(game.gear.rounds[0]==14,"Held single shot fires once")
	p.reload()
	tick(79)
	check(game.gear.rounds[0]==14 and p.reloading,"No partial reload refill")
	p.move(DT,Vector2.UP,false,true)
	tick(5)
	check(game.gear.rounds[0]==14 and not p.reloading,"Sprint interrupts reload")
	p.reload()
	tick(82)
	check(game.gear.rounds[0]==15 and not p.reloading,"Complete pistol reload")
	p.button(MOUSE_BUTTON_LEFT,true)
	p.equip(1)
	p.equip(0)
	p.button(MOUSE_BUTTON_LEFT,true)
	check(game.gear.rounds[0]==14,"Switching cannot bypass per-gun cooldown")
	p.reload()
	p.hurt(1,0.1,Vector3.ZERO)
	p.care()
	p.button(MOUSE_BUTTON_LEFT,true)
	check(not p.reloading and game.gear.rounds[0]==14 and not p.can_attack(),"Care cancels reload and temporarily blocks attacks")
	tick(66)
	p.equip(6)
	game.gear.levels[6][Kit.RATE] = 5
	p.button(MOUSE_BUTTON_LEFT,true)
	tick(59)
	p.button(MOUSE_BUTTON_LEFT,false)
	check(game.gear.rounds[6]==175,"Maximum M249 cyclic rate over one second")
	p.reload()
	tick(30)
	p.equip(1)
	check(game.gear.rounds[6]==175 and not p.reloading,"Switch cancels reload")
	p.equip(3)
	p.yaw = 0
	p.position = Vector3(0,0,-0.77)
	p.pitch = -0.25
	p.render_pose()
	p.button(MOUSE_BUTTON_RIGHT,true)
	var subject = game.walkers[0]
	check(subject.hits==0,"Stab is not instant")
	p.position.z = 2
	tick(35)
	check(subject.hits==0,"Target can leave knife reach")
	p.button(MOUSE_BUTTON_LEFT,true)
	p.position.z = -0.72
	tick(30)
	check(subject.hits==1,"Moving into a slash registers once")
	key(KEY_E)
	key(KEY_Z)
	check(game.screen==game.PLAY and game.walkers[0]==subject,"Condition has no shop or replacements")
	check(subject.passive and subject.attack<0,"Condition is passive")

func group_and_reset() -> void:
	game.start(game.APPROACH)
	var p = game.player
	var first = game.walkers[0]
	key(KEY_EQUAL)
	check(game.group_size==4 and game.walkers[0]==first,"Pending choices do not remove actors")
	key(KEY_Z)
	var variants := []
	for w in game.walkers: variants.append(w.kind)
	variants.sort()
	check(variants==[0,1,2,3],"Four mixed subjects cover all variants")
	for i in 6: key(KEY_KP_SUBTRACT)
	check(game.group_size==1,"Minimum group size")
	for i in 44: key(KEY_KP_ADD)
	for i in 3: key(KEY_V)
	check(game.group_size==40 and game.group_type==3,"Maximum group size and type cycling")
	for sign_z in [-1,1]:
		var places: Array = game.arena.formation(40,sign_z,false)
		check(places.size()==40 and places.all(func(pos): return pos.z*sign_z>0),"Forty clear positions opposite player")
	p.position = Vector3(0,0,-1)
	p.hurt(13,1,Vector3.ZERO)
	p.care()
	p.equip(6)
	game.gear.rounds[6] = 49
	game.effects.mark(Vector3.ZERO,Vector3.UP,0.14,true)
	key(KEY_ESCAPE)
	var start: Vector3 = first_position()
	tick(10)
	check(first_position()==start,"Pause freezes walker movement")
	game.hud.focus = 7
	key(KEY_ENTER)
	check(game.screen==game.PLAY and game.walkers.size()==40,"Spawn resumes with 40 walkers")
	check(game.walkers.all(func(w): return w.kind==2 and w.position.z>0),"Single type and opposite end")
	check(p.position.z==-1 and p.condition==87 and p.treated and p.slot==6 and game.gear.rounds[6]==49,"Replacement preserves player state")
	check(game.effects.settled==1,"Replacement preserves marks")
	tick(3)
	key(KEY_F5)
	check(game.walkers.size()==3 and game.group_type==0 and game.group_size==3 and game.effects.settled==0,"Restart clears room and restores lineup")
	check(game.player.slot==0 and game.gear.rounds[6]==200 and game.gear.rate(6)==25,"Restart refills but preserves upgrades")
	game.player.position = Vector3(10.91,0,8.7)
	game.player.move(DT,Vector2.ZERO,false,false)
	check(game.player.crouching,"Cannot stand inside low shelf")

func first_position() -> Vector3:
	return game.walkers[0].position

func arrange(kinds: Array):
	for w in game.walkers: w.free()
	game.walkers.clear()
	game.player.position = Vector3(0,0,1.15)
	for i in kinds.size():
		game.spawn(kinds[i],Vector3(0,0,-i*1.75))
	return game.walkers[0]

func attacks() -> void:
	for i in 4:
		var w = arrange([i])
		var p = game.player
		p.loss = 0
		p.condition = 100
		p.shove = Vector3.ZERO
		tick(1)
		check(w.attack==0 and w.arm>=0,"Committed attack")
		tick(floori(w.windup/DT)-1)
		close(p.condition,100,"Windup does not deal damage")
		tick(3)
		close(p.loss,[0.106,0.106,0.149,0.082][i],"Per-attacker drain")
		close(p.condition,100.0-[7.92,7.92,11.2,6.12][i],"Per-attacker impact",0.012)
		tick(20)
		check(p.condition>86 and w.attack>0,"No double hit in recovery")
	var w = arrange([0])
	game.player.loss = 0
	game.player.shove = Vector3.ZERO
	tick(8)
	game.player.position.x = 0.86
	tick(52)
	close(game.player.loss,0,"Move aside to avoid committed swing")
	w = arrange([0])
	tick(2)
	w.fractures[w.arm] = true
	tick(60)
	close(game.player.loss,0,"Arm failure cancels swing")
	w.fractures[0] = true
	w.fractures[1] = true
	tick(165)
	close(game.player.loss,0,"No attack with both arms disabled")

func obstacles() -> void:
	var w = arrange([3])
	game.player.position = game.arena.start
	w.position = Vector3(-4.682,0,12.5)
	game.arena.route_clock = 0
	check(not game.arena.clear(w.position+Vector3.UP,game.player.position+Vector3.UP),"Counter blocks the direct strike")
	for i in 420:
		tick(1)
		if w.attack>=0: break
	check(w.attack>=0,"A runner pushed flush against the counter can route around it")
	w = arrange([0,0])
	var other = game.walkers[1]
	other.position.z = -1.21
	w.push(w.parts[1],Vector3.FORWARD,830,w.parts[1].center())
	tick(45)
	check(w.grounded and other.grounded and other.hits==0,"Body collision can knock a second subject down without a hit")

func projectiles() -> void:
	var a = arrange([0,0,0])
	var b = game.walkers[1]
	for w in game.walkers: w.passive = true
	game.player.equip(0)
	game.gear.levels[0][Kit.AMMO] = Kit.PIERCING
	var origin := Vector3(0,1.22,1)
	game.trace(origin,Vector3.FORWARD,40.0)
	check(a.exits==1 and a.hits==1 and b.hits==1 and b.exits==0 and game.walkers[2].hits==0,"One pass stops in second subject")
	close(b.impulse,7.5,"Piercing retains 60 percent force")
	check(a.intersect(origin,Vector3.FORWARD,2.0,{}).is_empty(),"Shot can travel through open channel")
	check(not b.intersect(origin,Vector3.FORWARD,4.0,{}).is_empty(),"Last contact has a solid bottom")
	game.gear.reset(0)
	game.trace(origin,Vector3.FORWARD,40.0)
	check(b.hits==2 and a.hits==1,"Subsequent shot reaches subject behind hole")
	a = arrange([1,0])
	b = game.walkers[1]
	for gun in [0,1,4,5,6]:
		game.player.equip(gun)
		for type in 3:
			game.gear.levels[gun] = [5,5,5,type]
			game.trace(origin,Vector3.FORWARD,40.0)
			check(a.health==100 and b.hits==0,"Vest blocks direct hits and piercing at maximum levels")
	game.player.equip(2)
	game.trace(origin,Vector3.FORWARD,40.0)
	check(a.health<100 and a.impulse==830,"Only the 5000 Magnum penetrates the vest")
	a = arrange([0,0])
	b = game.walkers[1]
	b.position.x = 0.5
	b.position.z = 0.0
	game.player.equip(5)
	var before: float = game.player.condition
	game.trace(origin,Vector3.FORWARD,40.0)
	close(a.impulse,1250,"Explosive direct impulse")
	check(b.hits==1 and b.parts[1].cuts.is_empty(),"Splash damages without direct cavity")
	close(game.player.condition,before,"No explosion self damage")
	game.gear.reset(5)
	a = arrange([0])
	a.position = Vector3(6.42,0,3.24)
	game.trace(Vector3(6.42,0.95,6.0),Vector3.FORWARD,40.0)
	check(a.hits==0 and game.effects.impacts>0,"Solid cover stops rounds")
	game.player.equip(2)
	game.gear.levels[2] = [0,0,5,Kit.EXPLOSIVE]
	game.trace(Vector3(6.42,0.95,6.0),Vector3.FORWARD,40.0)
	check(a.hits==0,"Solid cover also blocks blast force and damage")

func physiology() -> void:
	var w = arrange([0])
	w.passive = true
	w.muscle[2] = 0.32499
	check(not w.failed(0,2),"Muscle works immediately below the threshold")
	w.muscle[2] = 0.325
	check(w.failed(0,2) and not w.failed(0,3),"32.5 percent disables closing but not opening")
	var upper = w.parts[3]
	var point := Vector3(0,0.138,-0.035)
	var first: Dictionary = upper.carve(point,point,0.026)
	w.record_slice(upper,first)
	var peak: float = w.muscle[0]
	w.record_slice(upper,upper.carve(point,point,0.026))
	close(w.muscle[0],peak,"Repeated cut counts once")
	var other := Vector3(0,0.215,-0.035)
	w.record_slice(upper,upper.carve(other,other,0.022))
	check(not w.failed(0,0),"Cuts at different heights are not summed")
	var adjacent := point+Vector3.RIGHT*0.029
	w.record_slice(upper,upper.carve(adjacent,adjacent,0.027))
	check(w.failed(0,0) and not w.failed(0,1),"Same slice can disable bending but not extension")
	var middle := Vector3(0,0.15,0)
	w.damage_part(w.parts[6],middle,middle,0.077,Vector3.RIGHT,80.0)
	check(w.loose.size()==1 and w.loose[0].pieces.size()==2 and w.parts[8]==null,"Mid-forearm separation carries the hand")
	var chunk = w.loose[0].pieces[0]
	var target: Vector3 = chunk.center()
	var shot: Dictionary = chunk.intersect(target+Vector3.BACK,Vector3.FORWARD,2.0)
	check(not shot.is_empty(),"Detached section still obstructs fire")
	var hp: float = w.health
	if not shot.is_empty():
		w.impact(shot,Vector3.FORWARD,0,19,12.5,false,false,0)
	close(w.health,hp,"No duplicate damage from a detached part")
	w.unconscious = 4.0
	w.fall_over(Vector3.BACK,0.6)
	tick(220)
	check(w.state()=="Knocked out" and w.fall==1.0,"Knockout persists for four seconds")
	tick(130)
	check(w.state()=="Standing" and w.parts[8]==null and w.health==hp,"Recovery preserves injuries")
	w.damage_part(w.parts[11],middle,middle,0.119,Vector3.RIGHT,90)
	check(w.support()==1,"Severed lower leg no longer supports body")
	w = arrange([2])
	var chest = w.parts[1]
	w.injure_organs(chest,Vector3(-0.117,0.39,-0.14),Vector3(-0.117,0.39,-0.01),0.019,26,25)
	check(w.organs[1]<1.0 and w.organs[2]==1.0,"Independent lung damage")
	w.injure_organs(chest,Vector3(-0.044,0.325,-0.13),Vector3(-0.044,0.325,0),0.016,14,12.5)
	check(w.dead(),"Critical heart hit is fatal even to a giant")
