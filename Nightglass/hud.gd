extends Control

const F = preload("res://forms.gd")
const Kit = preload("res://equipment.gd")
const Walker = preload("res://walker.gd")
const BG := Color("0b1016")
const BLACK := Color("10161b")
const PANEL := Color("151e27")
const SURFACE := Color("1d2832")
const LINE := Color("35434e")
const WHITE := Color("edf4f5")
const DIM := Color("a6b5be")
const MUTED := Color("81929e")
const YELLOW := Color("ffbf48")
const GREEN := Color("62e4cf")
const DANGER := Color("ff735f")
const GLASS := Color("08111bea")

var game
var size_factor := 1.0
var offset := Vector2.ZERO
var vignette: GradientTexture2D

func rect(x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(x,y,width,height),color)

func border(r: Rect2, color: Color, width:=1.0) -> void:
	draw_rect(r,color,false,maxf(width,1.35),true)

func line(a: float, b: float, c: float, d: float, color: Color, width:=1.0) -> void:
	draw_line(Vector2(a,b),Vector2(c,d),color,width,true)

func txt(text: String, x: float, y: float, height: int, color:=WHITE, bold:=0.0, spacing:=0, width:=-1.0, align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(F.font(bold,spacing),Vector2(x,y),text,align,width,height,color)

func center(text: String, x: float, y: float, height: int, color:=WHITE, bold:=0.0, spacing:=0) -> void:
	txt(text,x-400,y,height,color,bold,spacing,800,HORIZONTAL_ALIGNMENT_CENTER)

func right(text: String, x: float, y: float, height: int, color:=WHITE, bold:=0.0, spacing:=0) -> void:
	txt(text,x-452,y,height,color,bold,spacing,452,HORIZONTAL_ALIGNMENT_RIGHT)

func arrow(x: float, y: float, color: Color, length:=22.0) -> void:
	line(x-length/2,y,x+length/2,y,color,2.0)
	line(x+length/2-7,y-7,x+length/2,y,color,2.0)
	line(x+length/2-7,y+7,x+length/2,y,color,2.0)

func keycap(key: String, x: float, y: float, width: float, color:=WHITE) -> void:
	border(Rect2(x,y,width,25),Color(color,0.48),1.2)
	center(key,x+width/2,y+17.4,12,color,0.55,1)

func meter(x: float,y: float,width: float,value: float, color: Color) -> void:
	rect(x,y,width,4,LINE)
	rect(x,y,width*clampf(value,0,1),4,color)

func value_line(x: float, y: float, width: float, label: String, value: String, color:=WHITE) -> void:
	txt(label,x,y,14,DIM)
	right(value,x+width,y,14,color,0.35)

func readout(x: float, y: float, width: float, height: float, accent: Color) -> void:
	var outline := PackedVector2Array([Vector2(x,y),Vector2(x+width-14,y),Vector2(x+width,y+14),
		Vector2(x+width,y+height),Vector2(x+12,y+height),Vector2(x,y+height-12),Vector2(x,y)])
	draw_colored_polygon(outline.slice(0,6),GLASS)
	draw_polyline(outline,Color(DIM,0.48),1.1,true)
	line(x,y,x,y+height-12,accent,3.0)
	line(x,y+height-12,x+12,y+height,accent,3.0)

func gameplay() -> void:
	var p = game.player
	var slot: int = p.slot
	var rounds: int = game.gear.rounds[slot]
	var ammo: String = Kit.TYPES[game.gear.ammo(slot)]
	draw_texture_rect(vignette,Rect2(-offset/size_factor,size/size_factor),false)
	if p.hurt_flash>0.0:
		var color := Color(DANGER,p.hurt_flash*0.39)
		for i in 4:
			var x := 1600*(1-i%2)
			var y := 900*(1-i/2)
			draw_texture_rect(F.soft_texture(),Rect2(x-917,y-608,1834,1216),false,color)
	if game.room==game.APPROACH:
		readout(1286,28,282,67,YELLOW)
		txt("NEXT GROUP",1304,50,12,DIM,0.57,2)
		txt(game.GROUPS[game.group_type]+"  /  %02d"%game.group_size,1304,79,21,WHITE,0.68)
		for i in 4:
			center(["V","-","+","Z"][i],1460+i*26,74,14,YELLOW,0.54)
			border(Rect2(1450+i*26,57,21,22),Color(YELLOW,0.36))
	if game.time<4.6 and not game.instruments:
		var fade := minf(1.0,(4.6-game.time)/1.2)
		var y := 32.0-18.0*(1.0-smoothstep(0,0.42,game.time))
		var tone := YELLOW if game.room==game.APPROACH else GREEN
		rect(534,y,532,78,Color(BLACK,fade*0.87))
		rect(534,y,532*fade,2,Color(tone,fade))
		center("%02d    /    %s" % [game.room+1,game.AREAS[game.room].to_upper()],800,y+32,18,Color(WHITE,fade),0.82,3)
		center("1 - 7   Weapons      /      F1   Instruments      /      Esc   Pause",800,y+59,14,Color(DIM,fade))
	if p.usable() and not p.reloading and p.aim<0.12:
		draw_circle(Vector2(800,450),3.1,Color(BLACK,0.74))
		draw_circle(Vector2(800,450),1.85,WHITE)
	if game.instruments:
		instruments()
	if not game.instruments or game.walkers.size()<26:
		var y := 788.0
		var tone: Color = [WHITE,GREEN,YELLOW][game.gear.ammo(slot)]
		readout(34,y,309,78,tone if p.usable() else DANGER)
		if not p.usable():
			txt("NO GRIP",54,y+34,21,DANGER,0.74,2)
			txt("Both arms impaired",54,y+60,15,DIM)
		elif slot==Kit.KNIFE:
			txt("04    /    Knife",54,y+32,19,WHITE,0.66)
			txt("LMB   Slash       RMB   Stab",54,y+60,15,DIM)
		else:
			txt(Kit.NAMES[slot],54,y+27,17,WHITE,0.62)
			txt(ammo.to_upper(),54,y+49,12,tone if ammo!="Normal" else DIM,0.43,2)
			right(str(rounds),322,y+33,31,WHITE if rounds else DANGER,0.89)
			right("/ %d" % Kit.CAPACITY[slot],322,y+51,13,DIM)
			if p.reloading:
				meter(54,y+62,268,p.progress,YELLOW)
			else:
				var count: int = Kit.CAPACITY[slot]
				var ticks := mini(count,40)
				for i in ticks:
					var filled := float(i)/ticks<float(rounds)/count
					var step := 268.0/ticks
					rect(54+i*step,y+62,step-1.8,4,tone if filled else LINE)
	var prompts := []
	if p.reloading:
		prompts.append("RELOADING   %d%%" % roundi(p.progress*100))
	elif rounds==0 and slot!=Kit.KNIFE and p.usable():
		prompts.append("EMPTY   /   R    Reload")
	if game.at_shop(): prompts.append("E    Weapon shop")
	if p.can_care(): prompts.append("F    Emergency care")
	if not prompts.is_empty():
		var text := "      |      ".join(prompts)
		var width := F.font(0.52).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44
		rect(800-width/2,798,width,41,GLASS)
		center(text,800,825,16,WHITE,0.52)
	if game.message_left>0:
		rect(598,743,404,38,GLASS)
		center(game.message,800,768,16,YELLOW,0.59)
	if p.loss>0 and not game.instruments:
		rect(35,751,185,30,GLASS)
		txt("%d  /  100" % ceili(p.condition),52,772,14,DANGER,0.58)
		right("-%.2f /s"%p.loss,205,772,13,DANGER)
		meter(35,779,185,p.condition/100.0,DANGER)

func instruments() -> void:
	var p = game.player
	var n: int = game.walkers.size()
	var row := minf(25.0,610.0/n)
	var f := mini(14,int(row-1))
	var subject = game.walkers[game.selected]
	var x := 46.0
	var w := 392.0
	rect(x-18,28,w+36,191+row*n,GLASS)
	rect(x-18,28,3,34,GREEN)
	txt("OPERATOR",x,52,13,GREEN,0.7,2)
	right("F1  /  LIVE",x+w,52,12,DIM,0.53,1)
	value_line(x,79,w,"Condition   /   Loss","%.2f   /   %.3f per s"%[p.condition,p.loss],DANGER if p.loss>0 else WHITE)
	value_line(x,101,w,"Care active","YES" if p.treated else "NO",GREEN if p.treated else DIM)
	var restrictions := []
	for i in 2:
		var side := "L " if i==0 else "R "
		if not p.arms[i]: restrictions.append(side+"arm")
		if not p.feet[i]: restrictions.append(side+"leg")
	value_line(x,123,w,"Restrictions",",  ".join(restrictions) if restrictions.size() else "None",DANGER if restrictions.size() else WHITE)
	var weapon: String = Kit.NAMES[p.slot]
	if p.slot!=Kit.KNIFE:
		weapon += "    %d/%d    %s    %.2f/s"%[game.gear.rounds[p.slot],Kit.CAPACITY[p.slot],Kit.TYPES[game.gear.ammo(p.slot)],game.gear.rate(p.slot)]
	txt(weapon,x,150,14,WHITE,0.32)
	rect(x,166,w,1,LINE)
	txt("SUBJECTS   /   %02d"%n,x,189,12,GREEN,0.65,2)
	right("CONDITION",x+w,189,11,MUTED,0.52,1)
	for i in n:
		var actor = game.walkers[i]
		var y := 208+i*row
		var current: bool = actor==subject
		var color := WHITE if current else DIM
		if current:
			rect(x-8,y-f-1,w+15,row,Color(GREEN,0.106))
			draw_colored_polygon([Vector2(x-5,y-10),Vector2(x+2,y-5),Vector2(x-5,y)],GREEN)
		txt("%02d   %s"%[i+1,game.GROUPS[actor.kind+1]],x+9,y,f,color,0.22)
		var status: String = actor.state()
		if actor.unconscious>0: status+=" %.1fs"%actor.unconscious
		if actor.exits>0: status+="   %d exits"%actor.exits
		txt(status,x+133,y,f-1,GREEN if current else DIM)
		right("%d / %d"%[ceili(actor.health),actor.maximum],x+w,y,f,color,0.44)
	x = 1181.0
	w = 364.0
	var top := 111.0 if game.room==game.APPROACH else 28.0
	rect(x-18,top,w+36,601,GLASS)
	rect(x-18,top,3,34,GREEN)
	txt("SUBJECT  %02d   /   %s"%[subject.number+1,game.GROUPS[subject.kind+1].to_upper()],x,top+26,14,GREEN,0.7,2)
	var broken := []
	for i in 4:
		if subject.fractures[i]:
			broken.append(["L arm","R arm","L leg","R leg"][i])
	value_line(x,top+55,w,"Fractures",", ".join(broken) if broken.size() else "None")
	value_line(x,top+78,w,"Bodies   /   Separations   /   Feet","%d   /   %d   /   %d"%[15-subject.parts.count(null),subject.separations,subject.support() if subject.fall<0.24 else 0])
	value_line(x,top+101,w,"Failed muscles","%d / 12   at 32.5%%"%subject.failures(),YELLOW)
	var last: int = subject.last_muscle
	var name_text := "No contact"
	var reading := "--"
	if last>=0:
		name_text = ("L  " if last<6 else "R  ")+Walker.MUSCLES[last%6]
		reading = "%.1f%%   /   %.1f%%   %s"%[subject.slice*100,subject.muscle[last]*100,"OFF" if subject.muscle[last]>=Walker.THRESHOLD else "ON"]
	value_line(x,top+124,w,"Muscle",name_text)
	value_line(x,top+147,w,"Slice   /   Peak",reading)
	rect(x,top+162,w,1,LINE)
	txt("SPACE   Flex       G   Curl",x,top+187,14,GREEN,0.38)
	right("L %d%%    R %d%%"%[subject.rig.closure[0]*100,subject.rig.closure[1]*100],x+w,top+187,14,WHITE)
	var shards: int = game.effects.fragments.get(subject.number,0)+subject.loose.size()
	value_line(x,top+215,w,"Hits   /   Fragments","%d   /   %d"%[subject.hits,shards])
	value_line(x,top+238,w,"Frame   /   Flex","%.1f%%   /   %.1f mm"%[subject.frame*100,subject.deformation*1000])
	value_line(x,top+261,w,"Impulse","%.1f"%subject.impulse,YELLOW)
	rect(x,top+278,w,1,LINE)
	for i in 6:
		var v: float = subject.organs[i] if i<5 else subject.stamina
		var y := top+304+i*24
		txt(Walker.ORGANS[i] if i<5 else "Stamina",x,y,14,DIM)
		meter(x+95,y-7,195,v,GREEN if v>0.58 else DANGER)
		right("%.1f%%"%(v*100),x+w,y,14)
	value_line(x,top+455,w,"Internal travel","%.2f mm"%(subject.travel.length()*1000))
	value_line(x,top+478,w,"Compression","%.2f%%"%(subject.compression*100))
	rect(x,top+495,w,1,LINE)
	value_line(x,top+521,w,"Fluid","%d moving   /   %d settled"%[game.effects.moving,game.effects.settled])
	var res := get_window().size
	value_line(x,top+546,w,"Display","%d x %d   /   VSync %s"%[res.x,res.y,"ON" if game.vsync else "OFF"])
	txt("F10   Sync       F11   Fullscreen",x,top+578,13,DIM,0.4)
	var point: Vector3 = subject.position+Vector3.UP*subject.size*lerpf(2.08,0.64,subject.fall)
	if not p.camera.is_position_behind(point):
		var mark: Vector2 = (p.camera.unproject_position(point)-offset)/size_factor
		if mark.x>475 and mark.x<1155 and mark.y>28 and mark.y<718:
			draw_colored_polygon([mark+Vector2(-6,-6),mark+Vector2(6,-6),mark+Vector2(0,2)],GREEN)
