extends Node3D

const Kit = preload("res://equipment.gd")
const Facility = preload("res://arena.gd")
const Operator = preload("res://operator.gd")
const Subject = preload("res://walker.gd")
const Interface = preload("res://interface.gd")
const Sound = preload("res://synth.gd")
const Feedback = preload("res://feedback.gd")

enum { SELECT, CONTROLS, PLAY, PAUSE, SHOP }
enum { APPROACH, CONDITION }
const AREAS := ["The Approach", "Condition"]
const GROUPS := ["Mixed", "Standard", "Armored", "Giant", "Runner"]
const WINDOW := Vector2i(2560, 1440)
const SLOTS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]

var screen := SELECT
var room := CONDITION
var gear := Kit.new()
var sound := Sound.new()
var hud := Interface.new()
var arena
var player
var effects
var walkers: Array = []
var selected := 0
var group_type := 0
var group_size := 3
var shop_slot := 0
var instruments := false
var vsync := false
var time := 0.0
var message := ""
var message_left := 0.0
var quitting := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	add_child(sound)
	var overlay := CanvasLayer.new()
	overlay.layer = 5
	add_child(overlay)
	overlay.add_child(hud)
	hud.setup(self)
	set_screen(SELECT)

func set_screen(next: int) -> void:
	screen = next
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if screen == PLAY else Input.MOUSE_MODE_VISIBLE
	if player:
		player.trigger = false
		player.sights = false
		arena.motes.speed_scale = 1.0 if screen==PLAY else 0.0
	sound.hold(screen != PLAY)
	hud.open(screen)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		quit_game()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if screen == PLAY and not quitting:
			set_screen(PAUSE)

func quit_game() -> void:
	if quitting: return
	quitting = true
	set_process_input(false)
	set_physics_process(false)
	sound.clear()
	sound.hum.stop()
	await get_tree().create_timer(0.1,true,false,true).timeout
	get_tree().quit()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		var key: int = event.keycode
		if not event.echo:
			match key:
				KEY_F10:
					vsync = not vsync
					DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
					notify("VSync  /  " + ("ON" if vsync else "OFF"))
					return
				KEY_F11:
					if get_window().mode == Window.MODE_WINDOWED:
						get_window().mode = Window.MODE_FULLSCREEN
					else:
						get_window().mode = Window.MODE_WINDOWED
						get_window().size = WINDOW
						get_window().move_to_center()
					return
				KEY_F5:
					if screen == PLAY or screen == PAUSE:
						restart()
					return
		if screen != PLAY:
			hud.key(key, event.echo)
		elif not event.echo:
			if key in SLOTS:
				player.equip(SLOTS.find(key))
			match key:
				KEY_ESCAPE: set_screen(PAUSE)
				KEY_F1: instruments = not instruments
				KEY_R: player.reload()
				KEY_F: player.care()
				KEY_E:
					if at_shop():
						shop_slot = player.slot if player.slot != Kit.KNIFE else Kit.PISTOL
						set_screen(SHOP)
				KEY_V: group_edit("type")
				KEY_MINUS, KEY_KP_SUBTRACT: group_edit("-")
				KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: group_edit("+")
				KEY_Z: group_edit("spawn")
	elif event is InputEventMouseMotion:
		if screen == PLAY:
			player.look(event.screen_relative)
		else:
			hud.pointer(event.position, false)
	elif event is InputEventMouseButton:
		if screen == PLAY:
			player.button(event.button_index, event.pressed)
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			hud.pointer(event.position, true)

func notify(text: String, duration := 1.5) -> void:
	message = text
	message_left = duration

func at_shop() -> bool:
	return room == APPROACH and arena.in_reach(player.position)

func group_edit(action: String) -> void:
	if room != APPROACH:
		return
	match action:
		"type": group_type = (group_type + 1) % GROUPS.size()
		"-": group_size = maxi(1, group_size - 1)
		"+": group_size = mini(40, group_size + 1)
		"spawn":
			replace()
			if screen == PAUSE:
				set_screen(PLAY)
	sound.play("tick")

func leave_room() -> void:
	set_screen(SELECT)
	walkers.clear()
	arena.free()
	arena = null
	player = null
	effects = null
	sound.clear()

func start(area: int) -> void:
	room = area
	instruments = false
	restart()

func restart() -> void:
	if arena:
		arena.free()
		walkers.clear()
	sound.clear()
	time = 0
	message_left = 0
	group_type = 0
	group_size = 3
	gear.refill()
	arena = Facility.new()
	add_child(arena)
	arena.setup(self)
	effects = Feedback.new()
	arena.add_child(effects)
	effects.setup(self)
	player = Operator.new()
	arena.add_child(player)
	player.setup(self)
	replace(true)
	set_screen(PLAY)

func replace(opening := false) -> void:
	for subject in walkers:
		subject.free()
	walkers.clear()
	effects.clear_fragments()
	selected = 0
	if room == CONDITION:
		spawn(0, Vector3(0, 0, -1.5))
		return
	var end := -1 if player.position.z >= 0.0 else 1
	var places: Array[Vector3] = arena.formation(group_size, end, opening)
	var mixed := [1,2,3,0]
	for i in group_size:
		if group_type==0 and not opening and i%4==0:
			mixed.shuffle()
		var kind: int = mixed[i%4] if group_type == 0 else group_type - 1
		spawn(kind, places[i])

func spawn(kind: int, pos: Vector3) -> void:
	var w := Subject.new()
	arena.add_child(w)
	w.setup(self, walkers.size(), kind, pos)
	walkers.append(w)

func _process(dt: float) -> void:
	if screen == PLAY:
		player.render_pose()
	if screen == PLAY or screen == SELECT or screen == CONTROLS:
		message_left = maxf(0, message_left - dt)
	hud.queue_redraw()

func _physics_process(dt: float) -> void:
	if screen != PLAY:
		return
	time += dt
	player.step(dt)
	arena.step(dt)
	var flex := instruments and Input.is_key_pressed(KEY_SPACE)
	var curl := instruments and Input.is_key_pressed(KEY_G)
	for w in walkers:
		w.step(dt, flex, curl)
	effects.step(dt)
	if player.condition <= 0 or player.position.y < -3 or arena.outside(player.position):
		restart()

func trace(origin: Vector3, dir: Vector3, distance: float, stroke := 0) -> bool:
	var slot: int = player.slot
	var ammo := gear.ammo(slot)
	var force := gear.force(slot)
	var energy := gear.damage(slot)
	var passes := gear.passes(slot) if ammo == Kit.PIERCING else 0
	if stroke != 0:
		force = 7.0 if stroke == 1 else 11.0
		energy = 13.0 if stroke == 1 else 22.0
	var wall: Dictionary = arena.cast(origin, dir, distance)
	var limit: float = wall.get("dist", distance)
	var excluded := {}
	var previous = null
	var through := false
	while true:
		var hit := {}
		var nearest := limit
		for w in walkers:
			var contact: Dictionary = w.intersect(origin, dir, nearest, excluded)
			if not contact.is_empty():
				nearest = contact.dist
				hit = contact
		if hit.is_empty():
			break
		var w = hit.walker
		selected = w.number
		var unit = hit.part.loose if hit.part.loose != null else w
		if previous != unit:
			if previous != null:
				force *= 0.6
				energy *= 0.6
			through = passes > 0
			passes -= 1
		var blocked: bool = w.armored(hit.part) and slot != Kit.TITAN
		if blocked:
			w.deflect(hit, dir, force * (5.0 if ammo == Kit.EXPLOSIVE else 1.0))
			effects.armor(hit.pos, dir)
			notify("ARMOR  /  Deflected", 1.15)
		else:
			w.impact(hit, dir, slot, energy, force * (5.0 if ammo == Kit.EXPLOSIVE else 1.0),
				through, ammo == Kit.EXPLOSIVE, stroke)
			if through and previous != unit:
				w.exits += 1
		if ammo == Kit.EXPLOSIVE:
			detonate(hit.pos, dir, force, energy, w)
		if blocked or not through:
			return true
		excluded[hit.part] = true
		previous = unit
	if not wall.is_empty():
		effects.ricochet(wall, stroke != 0)
		if ammo == Kit.EXPLOSIVE:
			detonate(wall.pos, dir, force, energy, null)
		return true
	return previous != null

func detonate(point: Vector3, dir: Vector3, force: float, energy: float, direct) -> void:
	var radius := gear.radius(player.slot)
	var source := point - dir * 0.025
	effects.blast(source, radius)
	for w in walkers:
		if w == direct:
			continue
		var near: Dictionary = w.nearest(source, radius)
		if near.is_empty():
			continue
		var ray: Vector3 = near.pos - source
		if arena.clear(source, near.pos):
			var attenuation: float = 1.0 - near.dist / radius
			w.splash(near.part, ray.normalized(), energy * attenuation, force * 2.5 * attenuation)
