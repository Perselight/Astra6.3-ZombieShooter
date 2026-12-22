extends "res://hud.gd"

const Art = preload("res://illustration.gd")
const Weapon = preload("res://firearm.gd")
const DESCRIPTIONS := [
	["Face a pursuing group of walkers. Change the lineup", "or tune your weapons at the shop."],
	["Study a passive subject between two hazard lanes.", "Test how injuries affect your stride and grip."]
]
const PAUSE_BUTTONS := ["Resume","Restart room","Room select","Quit game"]
const MANUAL := [
	["MOVEMENT",["Mouse","Look around"],["W A S D","Move"],["Shift","Hold to sprint"],["Ctrl","Hold to crouch"],["F","Emergency care  /  once"]],
	["WEAPONS",["1 - 7","Select weapon"],["LMB","Fire or slash"],["RMB","Hold to aim or press to stab"],["R","Reload"],["E","Shop at the counter"]],
	["THE APPROACH",["V","Cycle next walker type"],["-   +","Adjust group size"],["Z","Replace walkers"],["F5","Restart room"],["Esc","Pause or resume"]],
	["INSTRUMENTS",["F1","Toggle live readings"],["Space","Hold to flex"],["G","Hold to curl fingers"],["F10","Toggle VSync"],["F11","Toggle fullscreen"]],
	["WEAPON SHOP",["1-3  5-7","Select a firearm"],["W S","Move between rows"],["A D","Change value"],["R","Reset selected gun"],["E   Esc","Equip or leave"]],
	["MENUS",["Arrows","Navigate  /  WASD"],["Tab","Next control"],["Enter","Select  /  Space"],["1   2","Choose a room"],["C","Open controls"]]
]

var focus := 1
var buttons := {}
var art: Array[Texture2D] = []
var grain: Texture2D
var card_focus := [0.0,0.0]
var clock := 0.0
var studio: SubViewport
var inspection: Camera3D
var sample

func setup(controller) -> void:
	game = controller
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var panel := SubViewport.new()
		panel.size = Vector2i(1360,584)
		panel.disable_3d = true
		panel.render_target_update_mode = SubViewport.UPDATE_ONCE
		panel.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		add_child(panel)
		var drawing := Art.new()
		drawing.cold = i==1
		panel.add_child(drawing)
		art.append(panel.get_texture())
	var noise := Image.create(196,196,false,Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = 901
	for i in 196:
		for j in 196:
			var c := random.randf()
			noise.set_pixel(i,j,Color(c,c,c,0.064))
	grain = ImageTexture.create_from_image(noise)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,0.43,0.73,1.0])
	gradient.colors = PackedColorArray([Color("01071100"),Color("01071100"),Color("02091518"),Color("02081362")])
	vignette = GradientTexture2D.new()
	vignette.width = 512
	vignette.height = 512
	vignette.gradient = gradient
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5,0.5)
	vignette.fill_to = Vector2.ONE

func _process(dt: float) -> void:
	if game.screen==game.SELECT or game.screen==game.CONTROLS:
		clock += dt
		for i in 2:
			card_focus[i] = move_toward(card_focus[i],1.0 if focus==i else 0.0,dt*4.6)
	elif game.screen==game.SHOP and (not sample or sample.slot!=game.shop_slot):
		show_weapon()

func show_weapon() -> void:
	if not studio:
		studio = SubViewport.new()
		studio.own_world_3d = true
		studio.transparent_bg = true
		studio.size = Vector2i(832,244)
		studio.msaa_3d = Viewport.MSAA_4X
		add_child(studio)
		inspection = Camera3D.new()
		inspection.projection = Camera3D.PROJECTION_ORTHOGONAL
		inspection.position.z = 2
		var env := Environment.new()
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("ccdfec")
		env.ambient_light_energy = 0.53
		F.studio_reflections(env,false)
		inspection.environment = env
		studio.add_child(inspection)
		for setting in [[Vector3(-48,34,0),"eaf8ff",2.8],[Vector3(-28,-140,0),"54d7ff",3.4],[Vector3(35,-42,0),"ffb35a",1.06]]:
			var light := DirectionalLight3D.new()
			studio.add_child(light)
			light.rotation_degrees = setting[0]
			light.light_color = Color(setting[1])
			light.light_energy = setting[2]
	if sample: sample.free()
	var slot: int = game.shop_slot
	sample = Weapon.new()
	studio.add_child(sample)
	sample.build(slot)
	sample.rotation = Vector3(0.047,1.37,0.0)
	sample.position = Vector3([0.055,0.091,0.116,0.0,0.163,0.189,0.221][slot],0.062 if slot<4 else 0.085,0)
	inspection.size = [0.236,0.278,0.279,0,0.494,0.41,0.489][slot]
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE

func open(screen: int) -> void:
	buttons.clear()
	focus = game.room if screen==game.SELECT else (1 if screen==game.SHOP else 0)
	queue_redraw()

func point_to(id: int) -> void:
	if focus!=id:
		game.sound.play("over")
		focus = id

func pointer(pos: Vector2, click: bool) -> void:
	var at := (pos-offset)/size_factor
	for id in buttons:
		if buttons[id].has_point(at):
			point_to(id)
			if click: activate()
			return

func key(code: int, echo: bool) -> void:
	var horizontal := int(code in [KEY_RIGHT,KEY_D])-int(code in [KEY_LEFT,KEY_A])
	var vertical := int(code in [KEY_DOWN,KEY_S])-int(code in [KEY_UP,KEY_W])
	if echo and not (horizontal or vertical or code==KEY_TAB): return
	if code==KEY_TAB:
		var ids: Array = buttons.keys()
		if ids.size(): point_to(ids[(ids.find(focus)+1)%ids.size()])
		return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		activate()
		return
	match game.screen:
		game.SELECT:
			if horizontal: point_to(focus^1)
			if vertical: point_to(focus^2)
			if code==KEY_ESCAPE: point_to(3)
			if code in [KEY_1,KEY_2,KEY_C]:
				focus = [KEY_1,KEY_2,KEY_C].find(code)
				activate()
		game.CONTROLS:
			if code==KEY_ESCAPE: activate()
		game.PAUSE:
			if code==KEY_ESCAPE:
				game.set_screen(game.PLAY)
			elif focus>=4 and horizontal:
				point_to(4+posmod(focus-4+horizontal,4))
			elif horizontal or vertical:
				var row := mini(4,focus)
				point_to(posmod(row+(vertical if vertical else horizontal),5 if game.room==game.APPROACH else 4))
		game.SHOP:
			if code==KEY_ESCAPE:
				game.set_screen(game.PLAY)
			elif code==KEY_E:
				focus = 10
				activate()
			elif code==KEY_R:
				game.gear.reset(game.shop_slot)
				game.sound.play("tick")
			elif code in game.SLOTS:
				var item: int = game.SLOTS.find(code)
				if item!=Kit.KNIFE:
					game.shop_slot = item
					game.sound.play("tick")
			elif vertical:
				var row := focus/2 if focus<6 else (3 if focus<9 else (4 if focus<=10 else -1))
				row = posmod(row+vertical,5) if row>=0 else 0
				point_to([1,3,5,6+game.gear.ammo(game.shop_slot),10][row])
			elif horizontal:
				if focus<6:
					focus = (focus/2)*2+int(horizontal>0)
					activate()
				elif focus<=8:
					game.gear.adjust(game.shop_slot,Kit.AMMO,horizontal)
					point_to(6+game.gear.ammo(game.shop_slot))
				elif focus<=10: point_to(9 if focus==10 else 10)
				else: point_to(1)

func activate() -> void:
	if game.screen==game.SELECT:
		if focus<2:
			game.start(focus)
		elif focus==2:
			game.set_screen(game.CONTROLS)
		else:
			game.quit_game()
			return
	elif game.screen==game.CONTROLS:
		game.set_screen(game.SELECT)
	elif game.screen==game.PAUSE:
		match focus:
			0: game.set_screen(game.PLAY)
			1: game.restart()
			2: game.leave_room()
			3:
				game.quit_game()
				return
			_: game.group_edit(["type","-","+","spawn"][focus-4])
	elif game.screen==game.SHOP:
		var slot: int = game.shop_slot
		if focus<6: game.gear.adjust(slot,focus/2,1 if focus%2 else -1)
		elif focus<=8: game.gear.levels[slot][Kit.AMMO] = focus-6
		elif focus==9: game.gear.reset(slot)
		elif focus==10:
			game.player.equip(slot)
			game.set_screen(game.PLAY)
		else:
			game.shop_slot = Kit.GUNS[focus-11]
	game.sound.play("enter" if game.screen==game.PLAY else "tick")

func _draw() -> void:
	if game==null: return
	size_factor = minf(size.x/1600.0,size.y/900.0)
	offset = (size-Vector2(1600,900)*size_factor)*0.5
	buttons.clear()
	if game.screen==game.SELECT or game.screen==game.CONTROLS:
		draw_rect(Rect2(Vector2.ZERO,size),BG)
	elif game.screen!=game.PLAY:
		draw_rect(Rect2(Vector2.ZERO,size),Color("050b12a8"))
	draw_set_transform(offset,0,Vector2.ONE*size_factor)
	match game.screen:
		game.SELECT: selector()
		game.CONTROLS: controls()
		game.PLAY: gameplay()
		game.PAUSE: pause_menu()
		game.SHOP: shop()
	if game.screen!=game.PLAY and game.message.begins_with("VSync") and game.message_left>0:
		center(game.message,800,862,14,GREEN,0.45)
	var fps_at := Vector2(1580,881)+offset/size_factor
	if game.screen==game.PLAY:
		rect(fps_at.x-86,fps_at.y-17,94,23,Color("070e19b8"))
	right("%d FPS"%Engine.get_frames_per_second(),fps_at.x,fps_at.y,12,Color("cfdee4"),0.5,1)

func logo(x: float, y: float) -> void:
	for i in 3:
		var a := x+i*13.0
		var cut := 10.0 if i==1 else 0.0
		draw_colored_polygon([Vector2(a,y+31),Vector2(a+10,y+31),Vector2(a+20-cut*0.32,y+cut),Vector2(a+10-cut*0.32,y+cut)],YELLOW)
	txt("NIGHTGLASS",x+62,y+25,22,WHITE,0.91,5)

func page_base(title: String, label: String) -> void:
	draw_texture_rect(F.soft_texture(),Rect2(114,-683,2260,1332),false,Color("28435648"))
	draw_texture_rect(F.soft_texture(),Rect2(-610,75,1650,961),false,Color("99402318"))
	if game.screen==game.SELECT:
		var left := Color("ec7134",0.038+0.052*card_focus[0])
		var right_tint := Color("4cd8d8",0.041+0.05*card_focus[1])
		draw_texture_rect(F.soft_texture(),Rect2(-96,32,1020,844),false,left)
		draw_texture_rect(F.soft_texture(),Rect2(664,32,1020,844),false,right_tint)
	for i in range(11):
		line(1240+i*37,112,1075+i*37,245,Color("22313d4a"),1.1)
	draw_texture_rect(grain,Rect2(0,0,1600,900),true,Color(1,1,1,0.32))
	logo(108,48)
	draw_circle(Vector2(1313,64),7.7,Color(GREEN,0.12+0.07*sin(clock*2.8)))
	draw_circle(Vector2(1313,64),3.5,GREEN)
	right("SINGLE PLAYER",1492,70,14,DIM,0.49,3)
	rect(108,108,1384,1,LINE)
	rect(108,107,46,3,YELLOW)
	txt(title,105,209,68,WHITE,0.86,-2)
	right(label,1492,202,14,DIM,0.49,2)

func small_button(id: int, x: float, y: float, width: float, key_name: String, label: String) -> void:
	var r := Rect2(x,y,width,52)
	buttons[id] = r
	var on := focus==id
	draw_rect(r,YELLOW if on else PANEL)
	border(r,YELLOW if on else LINE)
	var wide := 34.0 if key_name.length()<2 else 52.0
	keycap(key_name,x+15,y+14,wide,BLACK if on else DIM)
	txt(label,x+wide+29,y+33,17,BLACK if on else WHITE,0.54)

func selector() -> void:
	page_base("Testing grounds","SELECT A ROOM")
	for i in 2:
		var x := 108.0+i*704.0
		var active := focus==i
		var hover := smoothstep(0,1,card_focus[i])
		var bounds := Rect2(x,255,680,452)
		buttons[i] = bounds
		draw_rect(Rect2(x+4,263,680,452),Color("01040673"))
		draw_rect(bounds,PANEL.lerp(Color("202a32"),hover))
		var img := Rect2(x,255,680,292)
		var crop := Vector2(19,8)*hover
		var source := Rect2(crop,Vector2(1360,584)-2.0*crop)
		draw_texture_rect_region(art[i],img,source,Color(0.84,0.85,0.88).lerp(WHITE,hover))
		draw_texture_rect(grain,img,true)
		for j in 26:
			var u := fmod(j*73.37+sin(clock*0.57+j*1.29)*6.0+24.0,645.0)
			var v := fposmod(j*21.8-clock*(3.1+j%8),267.0)
			var intensity := sin(PI*v/267.0)*hover
			draw_circle(Vector2(x+u+12,268+v),0.5+0.38*(j%3),Color(WHITE,intensity*0.56),true,-1,true)
		rect(x+22,277,62,42,YELLOW if active else Color("0c151eef"))
		center("0%d"%(i+1),x+53,306,21,BLACK if active else WHITE,0.84,1)
		var status := "HOSTILE" if i==0 else "PASSIVE"
		var tone := DANGER if i==0 else GREEN
		rect(x+535,282,122,30,Color("07121de8"))
		draw_circle(Vector2(x+553,297),3.5,tone)
		txt(status,x+567,302,12,WHITE,0.55,2)
		rect(x,547,680,2,YELLOW if active else LINE)
		txt(game.AREAS[i],x+29,603,35,WHITE,0.83,-1)
		for j in 2:
			txt(DESCRIPTIONS[i][j],x+31,643+j*27,18,DIM,0.12)
		var button := Rect2(x+592,595,55,55)
		if active: draw_rect(button,YELLOW)
		else: border(button,Color("455560"),1.5)
		arrow(x+619+hover*1.9,622,BLACK if active else DIM,19+hover*5)
		border(bounds,YELLOW if active else LINE,3.0 if active else 1.4)
		if active:
			rect(x,703,680,5,YELLOW)
	small_button(2,108,763,184,"C","Controls")
	small_button(3,312,763,193,"ESC","Quit game")
	keycap("W A S D",1089,777,85,DIM)
	txt("Navigate",1189,795,16,DIM,0.2)
	rect(1295,777,1,25,LINE)
	keycap("ENTER",1323,777,76,DIM)
	txt("Select",1415,795,16,DIM,0.2)

func controls() -> void:
	page_base("Controls","FIELD MANUAL   /   INPUT")
	for i in MANUAL.size():
		var x := 108+(i%3)*468
		var y := 249+(i/3)*253
		rect(x,y,447,229,PANEL)
		rect(x,y,3,44,YELLOW)
		txt(MANUAL[i][0],x+20,y+29,14,YELLOW,0.64,2)
		for j in range(1,6):
			var entry: Array = MANUAL[i][j]
			keycap(entry[0],x+22,y+53+33*(j-1),90,DIM)
			txt(entry[1],x+129,y+71+33*(j-1),16,WHITE,0.22)
	small_button(0,108,765,164,"ESC","Back")
	right("Hold the trigger for automatic fire. Single shots require a new click.",1492,798,15,DIM)

func button(id: int, bounds: Rect2, title: String, font_size:=17, selected:=false) -> void:
	buttons[id] = bounds
	var on := focus==id
	draw_rect(bounds,YELLOW if on else (Color("283739") if selected else SURFACE))
	border(bounds,YELLOW if on else (GREEN if selected else LINE))
	center(title,bounds.get_center().x,bounds.get_center().y+font_size*0.34,font_size,BLACK if on else (GREEN if selected else WHITE),0.56)

func pause_menu() -> void:
	var approach: bool = game.room==game.APPROACH
	var y := 126.0 if approach else 204.0
	var h := 647.0 if approach else 493.0
	rect(516,y,568,h,GLASS)
	border(Rect2(516,y,568,h),LINE,1.5)
	rect(516,y,83,4,YELLOW)
	txt(game.AREAS[game.room].to_upper(),556,y+51,14,YELLOW,0.57,3)
	txt("Paused",552,y+113,51,WHITE,0.85,-1)
	for i in 4:
		button(i,Rect2(556,y+151+i*69,488,56),PAUSE_BUTTONS[i],18)
	if approach:
		rect(556,y+444,488,1,LINE)
		txt("NEXT GROUP",556,y+481,13,DIM,0.68,2)
		button(4,Rect2(556,y+502,198,53),"Walker type:  "+game.GROUPS[game.group_type],15)
		button(5,Rect2(766,y+502,46,53),"-",22)
		center(str(game.group_size),840,y+535,19,WHITE,0.58)
		button(6,Rect2(868,y+502,46,53),"+",22)
		button(7,Rect2(926,y+502,118,53),"Spawn",17,true)
	center("ESC   Resume       /       F5   Restart room",800,y+h-31,14,DIM,0.24)

func shop() -> void:
	var gear = game.gear
	var slot: int = game.shop_slot
	var ammo: int = gear.ammo(slot)
	rect(108,66,1384,765,Color("0b121bf9"))
	border(Rect2(108,66,1384,765),LINE,1.6)
	rect(108,66,85,4,YELLOW)
	txt("Weapon shop",145,144,47,WHITE,0.83,-1)
	right("SESSION LOADOUT    /    FREE ADJUSTMENTS",1454,134,13,GREEN,0.6,2)
	rect(145,172,1310,1,LINE)
	txt("FIREARMS",146,211,13,DIM,0.7,2)
	for i in Kit.GUNS.size():
		var item: int = Kit.GUNS[i]
		var y := 229+i*82
		var bounds := Rect2(146,y,395,72)
		var active := item==slot
		buttons[11+i] = bounds
		draw_rect(bounds,SURFACE if active else PANEL)
		if focus==11+i: border(bounds,YELLOW,1.5)
		if active: rect(146,y,4,72,YELLOW)
		keycap(str(item+1),165,y+23,36,YELLOW if active else DIM)
		txt(Kit.NAMES[item],219,y+30,18,WHITE,0.58)
		txt("%d rounds   /   %s"%[Kit.CAPACITY[item],Kit.TYPES[gear.ammo(item)]],219,y+54,14,DIM,0.2)
		if active: arrow(510,y+36,YELLOW,16.0)
	rect(580,206,1,501,LINE)
	txt(Kit.NAMES[slot],623,246,34,WHITE,0.8,-1)
	txt("%s   /   %d rounds   /   %.2f s reload"%[gear.mode(slot),Kit.CAPACITY[slot],Kit.RELOAD[slot]],624,281,17,DIM,0.24)
	if studio:
		draw_texture_rect(F.soft_texture(),Rect2(980,183,517,121),false,Color("3457696b"))
		for j in 16: rect(1050+26*j,190,1,100,Color("7696aa18"))
		for j in 4: rect(1039,200+26*j,411,1,Color("7696aa18"))
		for x in [1038,1450]:
			for y in [194,285]:
				rect(x-4,y,9,1,MUTED)
				rect(x,y-4,1,9,MUTED)
		draw_texture_rect(studio.get_texture(),Rect2(1036,178,416,122),false)
	for i in 3:
		var y := 305+i*70
		var level: int = gear.levels[slot][i]
		var caption: String = ["%.2f /s"%gear.rate(slot),"%.1fx"%gear.mult(slot,Kit.DAMAGE),"%.1f"%gear.force(slot)][i]
		rect(624,y,830,60,SURFACE if focus<6 and focus/2==i else PANEL)
		txt(Kit.STATS[i],644,y+37,18,WHITE,0.51)
		right(caption,934,y+37,18,GREEN,0.56)
		for j in 5:
			rect(986+j*34,y+25,28,10,YELLOW if level>j else LINE)
		right("LV %d   +%d%%"%[level,level*20],1288,y+35,14,DIM,0.49)
		button(2*i,Rect2(1317,y+8,55,44),"-",22)
		button(2*i+1,Rect2(1385,y+8,55,44),"+",22)
	txt("AMMUNITION",624,551,13,DIM,0.65,2)
	for i in 3:
		button(6+i,Rect2(624+i*281,568,268,50),Kit.TYPES[i],17,i==ammo)
	var summary := "Stops on first contact.  /  %.1f impact"%gear.force(slot)
	if ammo==Kit.PIERCING:
		var count: int = gear.passes(slot)
		summary = "%d piercing %s   /   60%% retained force per pass   /   %.1f initial impact"%[count,"pass" if count==1 else "passes",gear.force(slot)]
	elif ammo==Kit.EXPLOSIVE:
		summary = "%.2f m blast radius   /   %.1f direct impact   /   No self damage"%[gear.radius(slot),gear.force(slot)*5]
	txt(summary,625,655,16,WHITE,0.36)
	txt("Defeats armored vests" if slot==Kit.TITAN else "Torso armor stops direct hits",625,686,15,YELLOW,0.38)
	rect(145,733,1310,1,LINE)
	txt("ESC   Leave without equipping   /   Changes apply immediately",146,788,15,DIM,0.23)
	button(9,Rect2(950,755,208,52),"R    Reset gun",16)
	button(10,Rect2(1173,755,281,52),"E    Equip & return",17,true)
