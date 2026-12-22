extends Node2D

const F = preload("res://forms.gd")
const W := 680.0
const H := 292.0

var cold := false
var rng := RandomNumberGenerator.new()
var ink: Color
var shade: Color
var mid: Color
var lit: Color
var hot: Color
var rim: Color

func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x,y,w,h),color)

func line(x: float, y: float, u: float, v: float, color: Color, width:=1.0) -> void:
	draw_line(Vector2(x,y),Vector2(u,v),color,width,true)

func poly(points: Array, color: Color) -> void:
	var vertices := PackedVector2Array()
	for i in range(0,points.size(),2):
		vertices.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(vertices,color)

func fade(x: float, y: float, w: float, h: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)]),
		PackedColorArray([a,a,b,b]))

func haze(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_texture_rect(F.soft_texture(),Rect2(x-w,y-h,w*2,h*2),false,tint)

func text(value: String, x: float, y: float, width: float, size: int, color: Color) -> void:
	draw_string(F.font(1.15,1),Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func _draw() -> void:
	rng.seed = 1543 if cold else 9825
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*2.0)
	ink = Color("081622" if cold else "140f17")
	shade = Color("103042" if cold else "331923")
	mid = Color("1c6773" if cold else "903729")
	lit = Color("60cbc5" if cold else "ed7040")
	hot = Color("c2fff0" if cold else "ffd091")
	rim = Color("ebfff6" if cold else "ffede0")
	fade(0,0,W,H,ink,mid)
	haze(340,136,471,199,Color(lit,0.59))
	for i in 3:
		var x := 82+i*187
		var y := 43 if cold else 50
		rect(x,y,153,163,shade)
		fade(x+5,y+5,143,152,mid,lit)
		for j in 26:
			var h := y+j*6.1
			rect(x+5,h,143,1.75,Color(shade,0.54))
		for s: int in [0,1]:
			var a := x+6+s*139
			rect(a,y,3,166,lit)
			rect(a+1,y,1,166,hot)
			haze(a,y+93,34,142,Color(lit,0.51))
		if not cold or i!=1:
			text(["A","B","C"][i] if cold else "0%d"%(i+1),x,158,153,74,Color(shade,0.69))
		rect(x-4,y-8,161,12,ink)
		rect(x+24,y-1,105,3,hot)
		haze(x+76,y+4,113,20,Color(lit,0.74))
		if cold:
			poly([x+27,y+3,x+127,y+3,x+169,210,x-20,210],Color(hot,0.12))
		for j in 12:
			rect(x+6+j*12,y-7,7,2,mid)
	for x in [56.0,240.0,427.0,613.0]:
		rect(x,-1,26,219,ink)
		rect(x+4,17,3,195,mid)
		rect(x+18,8,4,209,shade)
		rect(x+24,8,1,190,lit)
		for j in 7:
			rect(x,65+j*21,26,2,shade)
		rect(x+10,37,4,28,lit)
	roof()
	ground()
	if cold: isolation()
	else: approach()
	for i in 340:
		var x := rng.randf()*W
		var y := rng.randf()*H
		var d := rng.randf_range(0.13,0.95)
		line(x,y,x+d,y-d*(0.6 if cold else 2.2),Color(hot,rng.randf_range(0.08,0.65)),d)
	fade(0,0,W,62,Color(ink,0.34),Color(ink,0))
	fade(0,H-34,W,34,Color(ink,0),Color(ink,0.53))
	for y in range(1,int(H),3):
		rect(0,y,W,0.35,Color(ink,0.18))

func roof() -> void:
	var h := 31 if cold else 44
	poly([0,0,W,0,W,5,548,h,129,h,0,9],ink)
	for x in range(-460,1200,71):
		line(x,-1,340+(x-340)*0.45,h,shade,6)
	for i in 3:
		var y := h-3-i*14
		line(0,y,680,y,shade,4.5)
		for x in range(-80,720,118):
			line(x,y-9,x+102,y,mid,0.8)
	for s: int in [-1,1]:
		var e := 340+340*s
		var end := 340+208*s
		poly([e,0,end,h,end,228,e,256],Color(ink,0.85))
		for j in 5:
			var k := j*0.18
			var x: float = lerpf(e,end,k)
			line(x,0,x,244-j*7,shade,6)
			line(x+4,16,x+4,244-j*7,mid,1)
		line(e,14,end,h+4,shade,15)
		line(e,18,end,h+9,lit,2)
		line(e,142,end,119,ink,10)
		line(e,137,end,116,mid,3)
		line(e,108,end,100,lit,1)
		for i in 13:
			line(e-s*i*10,108-0.57*i,e-s*i*10,137-1.54*i,mid,1.5)
		for i in 3:
			var x := 340+s*(86+i*80)
			line(x,-4,x-24*s,h-14,mid,12)
			line(x,-3,x-24*s,h-14,hot,4)
			haze(x-12*s,11,28,47,Color(lit,0.58))
		for j in 3:
			var a := e-s*(22+j*41)
			var b := 37+j*14
			rect(a,b,6,49-7*j,lit)
			rect(a+2,b,2,49-7*j,hot)
			haze(a,b+19,19,44,Color(lit,0.47))

func ground() -> void:
	fade(0,205,W,87,mid,ink)
	haze(340,205,347,36,Color(lit,0.56))
	for i in 8:
		var y := 207+i*i*1.95
		rect(0,y,W,1.4,Color(ink,0.62))
		rect(0,y+1.7,W,0.6,Color(lit,0.38))
	for i in range(-8,9):
		line(340+i*52,205,340+i*199,303,Color(ink,0.62),1.3)
	for i in 660:
		var y := 208+rng.randf()*83
		var x := rng.randf()*W
		var shiny := absf(fmod(x+130.0,187.0)-54.0)<32.0
		var tone := lit if shiny else shade
		rect(x,y,(y-189)*rng.randf_range(0.023,0.5),rng.randf_range(0.3,1.6),Color(tone,rng.randf_range(0.12,0.38)))
	for s: int in [-1,1]:
		var a := 340+s*88
		var b := 340+s*255
		line(a,207,b,292,lit,4.2)
		line(a,207,b,292,hot,1.2)
		line(a-s*10,207,b-s*29,292,mid,2.5)
		for j in 12:
			var f := j*j*0.007
			var start: float = lerpf(a,b,f)
			line(start,208+f*85,start+19*s,208+f*85,Color(hot,0.52),1.4)

func isolation() -> void:
	rect(263,57,152,150,shade)
	for i in 13:
		rect(266+i*11.5,61,1,137,Color(mid,0.53))
	for r in [24,43,61,65]:
		draw_arc(Vector2(340,133),r,0,TAU,80,Color(lit,0.69),1.2,true)
	line(340,58,340,203,lit)
	line(264,133,416,133,lit)
	for s: int in [-1,1]:
		var x := 340+76*s
		rect(x,56,4,151,hot)
		haze(x,116,40,172,Color(lit,0.63))
		for j in 17:
			rect(x-6*s,64+j*8,6*s,1,lit)
	haze(340,197,109,139,Color(lit,0.77))
	for s: int in [-1,1]:
		var x := 340+s*90
		var end := 340+s*238
		poly([x,166,end,126,end,275,x,211],shade)
		poly([x,166,end,126,end+45*s,128,x+s*13,169],mid)
		line(x,166,end,126,hot,3)
		line(x,170,end,132,lit,1)
		line(x,206,end,262,lit,2)
		for i in 7:
			var f := i*i/38.0
			var p := lerpf(x,end,f)
			line(p,168-f*40,p,207+f*63,ink,1.0+f*3.5)
		poly([end,125,end+s*49,128,end+s*55,283,end,275],ink)
		rect(end-1,125,3,150,lit)
		var y := 155 if s>0 else 200
		rect(end+44*s,y-16,78*s,44,shade)
		for i in 5:
			rect(end+(44+i*12)*s,y-11,6*s,32,mid)
		rect(end+39*s,y-18,20*s,49,ink)
		rect(end+41*s,y-14,15*s,42,Color("fcb14b"))
		for j in 4:
			line(end+42*s,y-6+j*9,end+55*s,y-13+j*9,ink,4.8)
		haze(end+51*s,y,29,47,Color("ffb34955"))
	draw_set_transform(Vector2(680,469),0,Vector2(2,0.41))
	draw_circle(Vector2.ZERO,113,shade)
	for k in [57,89,98,113]:
		draw_arc(Vector2.ZERO,k,0,TAU,110,hot if k==98 else mid,3.7,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2.0)
	haze(340,237,66,8,Color(ink,0.92))
	person(Vector2(340,64),1.02,0)
	haze(178,235,115,22,Color(lit,0.15))

func approach() -> void:
	for i in range(6):
		var x := 68+i*112
		haze(x,165,92,90,Color(lit,0.74))
		haze(x,197,135,34,Color(hot,0.48))
	for s: int in [-1,1]:
		var x := 340+s*295
		for j in 3:
			var y := 213+j*19
			rect(x-54,y,119,22,shade)
			rect(x-54,y,119,3,ink)
		for j in 5:
			line(x-47+j*21,225,x-57+j*21,238,lit,8)
		poly([x,65,x-16*s,65,x-129*s,227,x+52*s,227],Color(hot,0.081))
		haze(x,81,54,33,Color("fc401995"))
		rect(x-14,78,27,5,Color("ff7d49"))
		rect(x-8,78,13,3,hot)
	for j in 6:
		haze(135+j*89,rng.randf_range(187,234),122,42,Color("ff914040"))
	person(Vector2(161,119),0.93,1)
	person(Vector2(539,122),1.02,3)
	haze(344,131,148,129,Color("ffab4c8a"))
	person(Vector2(345,36),1.89,2)
	for s in [-1,1]:
		haze(340+s*106,238,98,93,Color("ff502519"))

func person(origin: Vector2, factor: float, type: int) -> void:
	var tilt := [-0.023,0.088,-0.076,0.28][type] as float
	draw_set_transform(origin*2,tilt,Vector2.ONE*factor*2)
	var skin := Color("b1d6c9" if cold else "c4a997")
	var flesh := Color("526e72" if cold else "5e3f3a")
	var jacket: Color = [Color("315861"),Color("271f26"),Color("8b4824"),Color("963027")][type]
	var highlight: Color = [Color("65968b"),Color("684941"),Color("da852f"),Color("dc553a")][type]
	var edge := Color(lit,0.9)
	var night := Color("091822" if cold else "1a1019")
	var dark := Color("0a252f" if cold else "371c20")
	for s in [-1,1]:
		var stride: float = (18 if s==1 else 11) if type!=3 else (32 if s==1 else -3)
		var x: float = s*stride
		var y := 166 if s==1 else 161
		poly([0,80,s*17,80,s*17,100,x+7*s,124,x+5*s,y-6,x-6*s,y-6,x-8*s,125,0,99],night)
		poly([s*7,100,s*17,92,x+6*s,119,x,129,x-6*s,122],dark)
		poly([x+5*s,123,x+8*s,129,x+4*s,151,x,146],jacket.darkened(0.43))
		poly([x+5*s,y-9,x+12*s,y-3,x+12*s,y+1,x-6*s,y+1,x-6*s,y-7],night)
		line(x+7*s,124,x+4*s,152,edge,0.8)
		line(x+5*s,y-8,x+11*s,y-4,edge)
		line(17*s,94,x+7*s,121,edge)
	poly([-5,15,7,14,8,31,18,34,10,50,-15,43,-11,28],flesh)
	poly([-6,19,8,17,7,30,2,38,-6,25],night)
	poly([-3,0,4,-1,10,3,11,12,8,20,3,25,-2,25,-8,18,-10,8,-8,3],flesh)
	poly([-3,0,4,-1,9,3,7,9,5,16,0,22,-6,17,-9,7,-8,3],skin)
	poly([-4,0,5,0,9,4,4,3,-6,8,-9,9,-8,3],Color(hot,0.69))
	poly([-9,7,-3,11,-2,19,1,22,-3,20,-7,16],Color(flesh,0.44))
	line(-10,7,-7,2,hot)
	line(9,5,11,12,hot,0.85)
	for s: int in [-1,1]:
		var x := 27*s
		var elbow := 34*s
		var y := 70 if s==1 else 62
		if type==2: y -= 15
		if type==3 and s==-1: y = 42
		var hand_x := 35*s
		var hand_y := y+27
		if type==2 or (s==-1 and type!=0):
			hand_x += 15*s
			hand_y = y+13
		if type==3 and s==-1: hand_y -= 24
		poly([11*s,30,x,36,x+3*s,43,elbow+5*s,y-2,elbow-4*s,y+6,18*s,51],jacket)
		poly([x,36,elbow+5*s,y,elbow-2*s,y+2,24*s,39],highlight)
		line(x,36,elbow+5*s,y-2,edge,1.3)
		var arm := Vector2(elbow,y)
		var wrist := Vector2(hand_x,hand_y)
		var n := arm.direction_to(wrist).orthogonal()*s
		draw_colored_polygon([arm-n*6,arm+n*5,wrist+n*3,wrist-n*4],flesh)
		draw_colored_polygon([arm,arm+n*5,wrist+n*3,wrist],skin.darkened(0.16))
		line(elbow+5*s,y-3,hand_x+3*s,hand_y-3,hot,0.87)
		draw_circle(Vector2(hand_x,hand_y),4.5,flesh)
		for j in 4:
			var tip := hand_y+(8 if j<2 else 6)
			line(hand_x-3*s+j*2*s,hand_y,hand_x-4*s+j*3*s,tip,skin.darkened(0.28),1.6)
			line(hand_x-4*s+j*3*s,tip,hand_x-6*s+j*3*s,tip+2,flesh,1.4)
		if type==3:
			line(x,36,elbow+2*s,y-3,skin,3)
	poly([-10,27,-25,34,-21,52,-16,66,-20,81,-17,96,0,91,17,96,21,82,16,70,24,37,9,28,3,35],jacket)
	poly([-11,27,1,35,9,28,17,38,12,61,17,88,-2,93,-13,80,-8,56],dark)
	poly([-8,29,1,36,9,29,5,54,7,85,-5,88,-3,60],night)
	poly([-24,34,-11,28,-15,46,-22,61],highlight)
	poly([10,28,23,36,18,57,14,43],highlight)
	for s in [-1,1]:
		line(9*s,27,24*s,35,edge,1.43)
		poly([9*s,28,16*s,33,9*s,38,12*s,43,5*s,55],jacket.lightened(0.1))
		line(s*19,58,s*9,65,night)
		line(s*18,65,s*12,70,dark,2)
		line(s*16,69,s*19,81,edge)
		line(8*s,46,5*s,79,Color(highlight,0.54))
		line(s*9,74,s*18,71,night,1.8)
		if type==3:
			line(13*s,32,10*s,75,skin,2)
	if type==1:
		poly([-17,37,17,37,14,82,-14,82],night)
		for j in 5:
			rect(-13,62+j*4,26,2,dark)
		line(-12,45,0,54,Color("f4b13d"),4)
		line(0,54,12,45,Color("f4b13d"),4)
	if type==2:
		for s in [-1,1]:
			poly([s*18,38,s*24,40,s*22,44,s*17,43],night)
			line(s*14,66,s*18,74,Color("663529"),1.6)
		for j in 5:
			rect(3,50+j*6,1.1,2.4,highlight)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
