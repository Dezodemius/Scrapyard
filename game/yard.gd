extends "res://play.gd"

const HEADS = preload("res://heads.png")
const FINISHES = ["Заводская","Кармин","Бирюза","Кобальт","Котельная","Полюс","Броня","Беркут","Аметист","Дракон"]
const PAINT = ["304966","b53830","229b91","2a62bd","a65732","bacbd7","5e6b38","262938","694596","95271a"]
const TRIM = ["90a5bb","ff8962","96ffe7","85cbff","ffb957","60f5ff","c8d294","ffcc56","e684ff","ff782d"]
const NIGHT = preload("res://night.png")
const PARTS = preload("res://machines.png")
const FITTINGS = preload("res://metal.png")
const ORBIT = preload("res://orbit.png")
const HORIZON = preload("res://horizon.png")
const TYPE = preload("res://RussoOne.ttf")
const PART_UV = [
	Rect2(100,34,310,466),Rect2(559,55,417,411),Rect2(1070,42,434,447),
	Rect2(68,553,373,366),Rect2(498,703,531,132),Rect2(1047,549,470,381)
]
const BRASS = Color("ffc458")
const ICE = Color("8bddf5")
const PANEL = Color("091626ed")

func number(value):
	if value<10000: return str(int(value))
	var n = float(value)
	for unit in [""," тыс."," млн"," млрд"," трлн"," квадр."]:
		if n < 1000:
			return str(int(n)) if unit=="" else ("%.1f"%n).trim_suffix(".0")+unit
		n /= 1000
	return str(value)

func label(x,y,w,title,px=14,col=WHITE,align=HORIZONTAL_ALIGNMENT_CENTER):
	var f = TYPE if px>=14 else ThemeDB.fallback_font
	var pt = px
	while pt>9 and f.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
		pt-=1
	draw_string_outline(f,Vector2(x,y),title,align,w,pt,3,Color("06101de8"))
	draw_string(f,Vector2(x,y),title,align,w,pt,col)

func plate(rect,edge=Color("46627c")):
	draw_rect(rect,PANEL)
	draw_rect(rect,edge,false,1)
	draw_line(rect.position+Vector2(1,1),rect.position+Vector2(rect.size.x-1,1),Color("66859c"),1)

func sprite(k,p,dims):
	var half = PARTS.get_size()/2
	draw_texture_rect_region(PARTS,Rect2(p-dims*.5,dims),Rect2(Vector2(k%2,k/2)*half,half))

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	super()

func fitting(index,center,w,h=0.0,tint=Color.WHITE):
	var uv=PART_UV[index]
	var dims=Vector2(w,h if h>0 else w*uv.size.y/uv.size.x)
	draw_texture_rect_region(FITTINGS,Rect2(center-dims*.5,dims),uv,tint)

func metal_plate(rect,lit=false):
	# Nine-slice from the chipped enamel face. Preserve the bolt heads.
	var x=[0.,14.,rect.size.x-14.,rect.size.x]
	var y=[0.,14.,rect.size.y-14.,rect.size.y]
	var u=[562.,633.,905.,971.]
	var v=[58.,131.,387.,462.]
	for row in 3:
		for col in 3:
			draw_texture_rect_region(FITTINGS,Rect2(rect.position+Vector2(x[col],y[row]),Vector2(x[col+1]-x[col],y[row+1]-y[row])),Rect2(u[col],v[row],u[col+1]-u[col],v[row+1]-v[row]),Color("ffcf88") if lit else Color.WHITE)
	if lit: draw_rect(rect.grow(-3),BRASS,false,1.6)

func lamp(p,on,col=BRASS,r=3.3):
	draw_circle(p,r+2,INK)
	if on:
		draw_circle(p,r+4,Color(col,.13))
		draw_circle(p,r,col)
		draw_circle(p+Vector2(-.6,-.6),r*.58,col.lightened(.7))
	else: draw_circle(p,r,Color("334455"))

func _draw():
	draw_rect(Rect2(-600,top-600,1632,bottom-top+1200),INK)
	landscape()
	if album>=0:
		restored()
		return
	_draw_heap()
	if weight>0 and not workshop:
		draw_circle(BIN,75,Color("ffb01d56") if over_bin(target) else Color("ffb01d1b"))
		draw_arc(BIN+Vector2(0,-4),70,PI,TAU,32,Color("fac1579a"),2)
	sprite(2,BIN+Vector2(0,2+bench_lift()),Vector2(163,148))
	for drop in landing:
		var t=drop[2]/.32
		scrap(pieces[drop[0]],drop[1].lerp(BIN,1-t),t*.7)
	_draw_crane()
	for particle in sparks:
		draw_circle(particle[0],1.7,Color(1,.75,.3,minf(particle[2]*4,1)))
	draw_set_transform(Vector2.ZERO)
	weather()
	_draw_status()
	if not workshop: _draw_sale()
	for flight in gem_flights:
		var t=smoothstep(.18,1.25,flight[1])
		var loc=flight[0].lerp(Vector2(236,top+23),t)
		loc.y-=42*sin(PI*t)
		diamond(loc,14-5*t)
		if gems_earned>1 and t<.8: label(loc.x+12,loc.y+5,30,"+"+str(gems_earned),15,ICE)
	if slide<1: controls()
	if slide>0: bench()
	if map_open: world_map()
	if shop: _draw_shop()
	if settings: _draw_controls()

func landscape():
	var edge=384-get_viewport_rect().size.y/scale.y*.5
	var stop=lerpf(191.,bottom-172.,smoothstep(0,1,panorama))
	var h=stop-top-40
	var w=clampf(432./(h*2),.39,1.)
	var u=(1.-minf(.82,w))*sky_shift
	w=minf(w,.82)
	var sky=Rect2(u*1024,biome*512+4,1024*w,503)
	var tint=[Color.WHITE,Color("e5f0ff"),Color("ffdbbc"),Color("cfe9ff")][(view_planet/3+state.area/4)%4 if album<0 else 0]
	draw_texture_rect_region(HORIZON,Rect2(0,top+40,432,h),sky,tint)
	if album>=0: draw_texture_rect_region(HORIZON,Rect2(0,edge,432,top+41-edge),Rect2(sky.position,Vector2(sky.size.x,4)),tint)
	var sky_h=h*.42
	for j in 22+world_seed%20:
		var pt=Vector2(10+posmod(world_seed+j*163,415),top+47+fposmod(j*73+world_seed,sky_h))
		draw_circle(pt,.45+(j%3)*.17,Color(1,.96,.87,.42+.19*sin(clock*.91+j)))
	var m=Vector2(250+world_seed%92,top+41+h*.215)
	if biome==1: m.x=86+world_seed%54
	var size=clampf(h*.105,13,40)
	var diam=size*(3.7 if biome==2 else 2.35)
	draw_texture_rect_region(ORBIT,Rect2(m-Vector2.ONE*diam*.5,Vector2.ONE*diam),Rect2(biome*512,0,512,512),Color(1,1,1,.77))
	if biome==1 or view_planet%5==3:
		draw_texture_rect_region(ORBIT,Rect2(m+Vector2(size*1.37,size*.34),Vector2.ONE*size*.92),Rect2(512,0,512,512),Color(.8,.88,1,.59))
	var tone=[Color.WHITE,Color("a6d6ff"),Color("ffc4a7")][biome]
	draw_texture_rect_region(NIGHT,Rect2(0,stop-1,432,768-edge-stop+2),Rect2(0,329,941,1178),tone)
	for j in 2:
		var pos=Vector2(33+366*j,stop+39)
		draw_circle(pos,18,Color(1,.55,.15,.05+.03*sin(clock*1.3+j)))
	draw_rect(Rect2(0,stop-3,432,5),Color("0f1823"))
	draw_line(Vector2(0,stop-3),Vector2(432,stop-3),Color("4d6073"),1.5)
	for j in 8:
		var px=j*61+5
		draw_rect(Rect2(px,stop-7,5,25),Color("141f2a"))
		draw_rect(Rect2(px,stop-7,5,2),METAL)
	if biome==1:
		for i in 50:
			draw_circle(Vector2(fposmod(i*137.1,432),stop+fposmod(i*11.6,19)),1+i%4,Color("adcde266"))

func weather():
	if biome==0 and album<0 and not state.quiet:
		for i in 9:
			var cycle=clock*.92+i*.675
			var t=fposmod(cycle,1.)
			var pos=Vector2(23+posmod(i*119+int(cycle)*37,389),212+posmod(i*173+int(cycle)*29,353))
			draw_set_transform(pos,0,Vector2(1,.29))
			draw_arc(Vector2.ZERO,2+9*t,0,TAU,16,Color(.5,.73,.9,.48*(1-t)),1.3)
		draw_set_transform(Vector2.ZERO)
	var amount=32+world_seed%23
	if state.quiet: amount=16
	for i in amount:
		var s=clock*(.8+float(i%4)*.15)
		var p=Vector2(fposmod(i*173-s*[29,9,22][biome],432),top+fposmod(i*317+s*[216,33,7][biome],bottom-top))
		match biome:
			0: draw_line(p,p+Vector2(-1,7),Color("a2d4ff3a"),.85)
			1: draw_circle(p+Vector2(sin(s+i)*6,0),.65+i%3*.5,Color("effaff86"))
			2: draw_circle(p,.5+i%2*.45,Color("ffbf734d"))

func restored():
	var ground=lerpf(191.,bottom-172.,smoothstep(0,1,panorama))
	var train=fmod(transit*22,610.)
	var p=Vector2(505-train,ground-(70 if biome==0 else 45))
	if biome==1:
		for i in 2: draw_line(Vector2(0,ground-19+i*4),Vector2(432,ground-19+i*4),Color("667689"),1.5)
	if biome==2: p.y-=104+sin(clock*2)*4
	var w=100 if biome==0 else 122
	draw_texture_rect_region(ORBIT,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),Rect2(biome*512,512,512,510))
	sprite(3,Vector2(45,ground+68),Vector2(74,61))
	rig(Vector2(45,ground+45),Vector2(25,ground+9),Vector2(81,ground+27),state.skin)
	head(state.skin,Vector2(81,ground+44),36)
	sprite(2,Vector2(365,ground+43),Vector2(116,98))
	weather()
	if visit_time<=7.0:
		label(16,top+45,400,scene_name(album).to_upper(),26,WHITE)
		metal_plate(Rect2(18,bottom-75,184,55))
		label(29,bottom-41,162,"Ко двору",16)
		if state.area==11 and done() and state.planet==album:
			metal_plate(Rect2(212,bottom-75,202,55),true)
			label(223,bottom-41,180,"Новая планета",16,BRASS)

# Trim the uneven transparent margins so each pickup stays centred.
const SCRAP_REGIONS = [
	Rect2(29,45,264,264), Rect2(333,95,284,168),
	Rect2(656,29,274,286), Rect2(967,45,260,264),
	Rect2(15,348,278,274), Rect2(319,393,294,179),
	Rect2(639,336,287,291), Rect2(965,338,262,286),
	Rect2(0,628,296,302), Rect2(319,638,299,291),
	Rect2(637,643,299,287), Rect2(939,680,315,221),
	Rect2(0,991,314,211), Rect2(316,1006,312,196),
	Rect2(630,990,306,217), Rect2(938,991,316,211)
]
const SCRAP_WIDTH = [20,26,23,20,22,27,49,46,52,51,55,97,103,102,92,104]

func scrap(item,p,factor=1.0,shade=1.0):
	if item.k==16:
		var side = 132 if state.area==0 else 96
		sprite(0,p,Vector2(side,side)*factor)
	else:
		var uv = SCRAP_REGIONS[item.k]
		var dims = uv.size * (SCRAP_WIDTH[item.k] * factor / uv.size.x)
		var light = (1.32 if item.k < 6 else 1.12)*shade
		draw_texture_rect_region(ATLAS,Rect2(p-dims*.5,dims),uv,Color(light,light,light))

func _draw_heap():
	# Buried metal is still visible beneath the playable layer.
	for buried in [true,false]:
		for i in pieces.size():
			if not surface_piece(i) or i in cargo or i==pulling or exposed(i)==buried:
				continue
			var item = pieces[i]
			var p = piece_pos(i)
			var heap = state.legacy or state.area>=2
			var tilt = 0.0
			if heap:
				tilt = sin(item.id*37.3+state.area)*(.49 if item.mass>1 else 1.4)
				if collapse.has(item.pile):
					var t = collapse[item.pile]/.42
					p+=Vector2(sin(i)*8,-12*abs(sin(t*6)))*t
			if item.mass>1:
				draw_set_transform(p+Vector2(0,23),0,Vector2(1,.33))
				draw_circle(Vector2.ZERO,43,Color("05091096"))
			draw_set_transform(p,tilt)
			var light=.56 if buried else 1.0
			if workshop: light*=.43
			scrap(item,Vector2.ZERO,1.13 if heap and item.mass>1 else 1.0,light)
			draw_set_transform(Vector2.ZERO)
			if not buried and not workshop and (need(item)>state.levels[0] or p.y<limit()-10) and item.mass>1:
				var badge=p+Vector2(17,-15)
				draw_circle(badge,10,INK)
				var lvl=need(item) if need(item)>state.levels[0] else state.levels[1]+1
				label(badge.x-9,badge.y+5,18,str(lvl),13,BRASS)
			elif not workshop and not buried and area_size(state.area)-state.counts[state.area]<=3 and weight==0 and state.area>1:
				draw_arc(p,16+sin(clock*3),0,TAU,22,Color("ffca686b"),1.4)
	if pulling>=0 and not workshop:
		var item = pieces[pulling]
		var t = clampf(strain,0,1)
		var dest = hand+Vector2(0,10)
		var start = piece_pos(pulling)
		var p = start.lerp(dest,smoothstep(0,1,t))
		p.x+=sin(clock*45)*2*(1-t)
		for j in 3:
			var a = (hand-Vector2(0,10)).lerp(p,(j+t)/3.0)
			draw_line(a,a+Vector2(0,4),ICE,1.5)
		scrap(item,p,1-t*.22)

func beam(a,b,w,skin):
	var d=b-a
	var n=d.normalized().orthogonal()
	var color=Color(TRIM[skin])
	var length=d.length()
	var piston=a.lerp(b,.68)
	var anchor=a.lerp(b,.14)
	var edge=n*w*.52
	draw_line(anchor,anchor+edge,INK,8.)
	draw_line(piston,piston+edge,INK,7.)
	draw_line(anchor+edge,piston+edge,INK,6.)
	draw_line(anchor+edge,piston+edge,METAL,3.)
	draw_line(anchor+edge,anchor.lerp(piston,.56)+edge,Color("64451e"),6.)
	draw_line(anchor+edge,anchor.lerp(piston,.56)+edge,BRASS,2.)
	draw_set_transform(a,d.angle())
	var caps=w*.22
	draw_texture_rect_region(FITTINGS,Rect2(-caps,-w*.39,length+caps*2,w),PART_UV[4],Color.WHITE if skin==0 else Color(PAINT[skin]).lightened(.51))
	draw_set_transform(Vector2.ZERO)
	if skin>0:
		draw_line(a.lerp(b,.18)+n*w*.27,a.lerp(b,.85)+n*w*.27,color,2.6)
	if skin>=7:
		for i in 4:
			var lead=a.lerp(b,.26+i*.12)+n*w*.32
			draw_colored_polygon(PackedVector2Array([lead,lead+n*10,lead+d.normalized()*11]),color)

func rig(foot,bend,wrist,skin):
	var width=27+generation()*1.5
	beam(foot,bend,width+6,skin)
	beam(bend,wrist,width,skin)
	var reach=preview_level(1)
	for i in reach-1:
		var middle=bend.lerp(wrist,.3+i*.09)
		var normal=bend.direction_to(wrist).orthogonal()
		draw_line(middle+normal*10,middle-normal*12,INK,5)
		draw_line(middle+normal*10,middle-normal*12,Color(TRIM[skin]) if skin else BRASS,2)
	for pivot in [foot,bend,wrist]:
		var r=18 if pivot!=wrist else 13
		draw_circle(pivot,r+1,INK)
		draw_circle(pivot,r-1,Color(PAINT[skin]))
		draw_arc(pivot,r-2,-PI,0,24,METAL,2.)
		draw_circle(pivot,r*.65,INK)
		draw_circle(pivot,r*.49,BRASS)
		draw_arc(pivot,r*.33,-3.1,-.2,9,WHITE,1.6)
		draw_line(pivot-Vector2(3,2),pivot+Vector2(3,2),INK,2)

func head(id,p,w):
	if id==0:
		fitting(5,p,w,w*.72)
	else:
		var index = id-1
		var cell = HEADS.get_size()/3
		var uv = Rect2(Vector2(index%3,index/3)*cell,cell)
		draw_texture_rect_region(HEADS,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),uv)

func bench_lift():
	return minf(0,bottom-PANEL_H-588)*slide

func _draw_crane():
	var foot=BASE-Vector2(0,30-bench_lift())
	var power=preview_level(0)
	var volume=preview_level(2)
	var speed=preview_level(3)
	var end=hand-Vector2(0,21)
	if workshop:
		end=Vector2(219,212)
		if selected==1: end=Vector2(314,REACH[preview_level(1)-1]+10)
	var wrist=end-Vector2(0,27)
	var bend=foot.lerp(wrist,.50)+Vector2(-78,-78)
	if wrist.distance_to(foot)<116: bend+=Vector2(99,-21)
	bend.x=maxf(32,bend.x)
	bend.y=maxf(top+84,bend.y)
	sprite(3,BASE-Vector2(0,6-bench_lift()),Vector2(116,96))
	rig(foot,bend,wrist,state.skin)
	if workshop and selected==1:
		draw_dashed_line(Vector2(30,limit()),Vector2(412,limit()),METAL,1,5)
		draw_dashed_line(Vector2(30,REACH[preview_level(1)-1]),Vector2(412,REACH[preview_level(1)-1]),BRASS,2,5)
	var twin=volume>=2
	var w=(50+volume*3 if twin else 72)+power*1.4
	var gap=w*.47 if twin else 0.
	if workshop and installed>.7 and selected==2:
		gap*=.52+.48*smoothstep(1.1,.7,installed)
	if twin:
		draw_line(wrist-Vector2(gap,0),wrist+Vector2(gap,0),INK,12.)
		draw_line(wrist-Vector2(gap,0),wrist+Vector2(gap,0),METAL,6.)
	for j in (2 if twin else 1):
		var c=end+Vector2((-1 if j==0 else 1)*gap,sin(clock*18)*float(pulling>=0))
		draw_line(c-Vector2(0,27),c,INK,6.)
		draw_line(c-Vector2(0,27),c,METAL,2.5)
		for k in power-1:
			draw_line(c+Vector2(-w*.32,-20+k*3),c+Vector2(w*.32,-20+k*3),Color("ec8949"),2.1)
		head(state.skin,c,w)
		var glow=Color(TRIM[state.skin]) if state.skin else ICE
		if state.skin>=7 and (weight or pulling>=0 or workshop):
			for v in 3:
				var t=fposmod(clock*1.9+v/3.,1.)
				var pos=c+Vector2(sin(clock*3+v*2)*w*.34,14+t*20)
				draw_circle(pos,2.5-t*1.8,Color(glow,1-t))
		for k in speed:
			lamp(c+Vector2((k-(speed-1)*.5)*6,w*.28),true,glow,1.3)
		if active or workshop or weight:
			for k in 3:
				var a=c+Vector2((k-1)*w*.25,w*.34)
				draw_line(a,a+Vector2(0,7+3*sin(clock*5+k)),Color(glow,.74),1.6)
	if workshop:
		if selected==2:
			var count=CAP[volume-1]
			var per_row=mini(8,ceili(count/2.0))
			for i in count:
				var cols=mini(per_row,count-(i/per_row)*per_row)
				var p=end+Vector2((i%per_row-(cols-1)*.5)*17,36+15*(i/per_row))
				draw_line(p,p-Vector2(0,14),Color("80e5ff77"),1.)
				nut(p,7)
		elif selected==3:
			var t=fmod(clock,.45+SPEED[speed-1]*3)/(.45+SPEED[speed-1]*3)
			for j in 3: nut(end+Vector2((j-1)*17,27+fposmod(t+j*.33,1.)*48),7)
		elif selected==0:
			scrap({k=[1,6,10,13,15][power-1]},end+Vector2(0,54),1)
		return
	for j in cargo.size():
		var dx=(j-(cargo.size()-1)*.5)*minf(16,(106 if twin else 70)/float(cargo.size()))
		scrap(pieces[cargo[j]],end+Vector2(dx,34+abs(dx)*.19+sin(clock*6+j)*2),.73)
	if pulling>=0 and strain>0:
		draw_arc(end,36,-PI/2,-PI/2+TAU*strain,32,BRASS,2)
	if active or weight>0:
		label(clampf(end.x-43,2,344),end.y-44,86,"%d / %d"%[weight,capacity()],14,WHITE)

func nut(p,r,col=BRASS):
	draw_arc(p,r*.75,0,TAU,6,Color("392512"),r*.67)
	draw_arc(p,r*.72,0,TAU,6,col,r*.48)
	draw_arc(p,r*.88,PI,TAU*5/6,2,col.lightened(.57),1.4)
	draw_circle(p,r*.42,INK if col!=INK else BRASS)

func _draw_status():
	var n=state.counts[state.area]
	var total=area_size(state.area)
	var y=top
	draw_rect(Rect2(0,y-4,432,51),Color("091525"))
	draw_line(Vector2(0,y+47),Vector2(432,y+47),EDGE,1)
	for x in [214,293,373]:
		draw_line(Vector2(x,y+9),Vector2(x,y+36),Color("35475c"),1.4)
	label(10,y+21,99,scene_name(state.planet).to_upper(),15,ICE,HORIZONTAL_ALIGNMENT_LEFT)
	label(10,y+38,112,"%02d  %s"%[state.area+1,AREAS[state.area]],12,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	label(124,y+23,79,"%d / %d"%[n,total],14)
	draw_rect(Rect2(125,y+31,76,5),Color("394f62"))
	draw_rect(Rect2(125,y+31,76*float(n)/total,5),BRASS)
	diamond(Vector2(233,y+23),10)
	label(246,y+29,40,number(state.diamonds),15)
	nut(Vector2(308,y+23),8.5)
	label(320,y+29,48,number(state.cash),15,BRASS)
	for i in 2: draw_rect(Rect2(393+i*10,y+15,5,17),WHITE)
	if done() and not workshop:
		metal_plate(Rect2(80,318,272,68),true)
		label(92,349,248,"Посмотреть двор" if state.area==11 else "Дальше   ›   "+AREAS[state.area+1],17,BRASS)
		label(100,371,232,"Планета очищена" if state.area==11 else "Участок очищен",13)
	elif not workshop and not state.trained and not active and not weight:
		label(68,console_top()-9,296,"Двигайте рычаг внизу" if help_timer>5 else "Подведите магнит к ведру",14)
	elif weight and not workshop:
		label(23,console_top()-9,386,"Груз в жёлтый лоток" if not state.trained else "Груз   %d / %d"%[weight,capacity()],15,BRASS)
	if fade>0 or not saved:
		label(12,y+77,408,hint if saved else "Не удалось записать прогресс",16,BRASS)

func _draw_sale():
	if flash<=0: return
	var t=1-flash/1.05
	var p=BIN.lerp(Vector2(319,top+49),t*t)
	p.x-=sin(t*PI)*71
	label(p.x-66,p.y-41,132,"+"+number(gain),22,BRASS)

func controls():
	draw_set_transform(Vector2(0,234*slide))
	var y=console_top()
	metal_plate(Rect2(-2,y,436,bottom-y+6))
	var r=pad()
	draw_rect(r.grow(4),INK)
	draw_rect(r.grow(2),Color("738088"),false,1.4)
	draw_rect(r,[Color("0c2833"),Color("0f3039"),Color("173138"),Color("202d3b"),Color("12363e")][generation()-1])
	for j in generation():
		draw_line(Vector2(r.position.x+10+j*9,r.end.y+10),Vector2(r.position.x+14+j*9,r.end.y+5),BRASS,2.6)
	for i in 22:
		for j in int(r.size.y/13):
			draw_circle(r.position+Vector2(12+i*13,9+j*13),.8,Color("36565c"))
	for a in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var c=r.get_center()+a*(r.size*.5-Vector2(11,10))
		draw_polyline(PackedVector2Array([c+a.orthogonal()*6-a*4,c,c-a.orthogonal()*6-a*4]),Color("accbd2"),2.4)
	var stick=r.grow(-16)
	var point=stick.position+stick_xy()*stick.size
	var reach_y=stick.position.y+stick.size.y*(limit()-134)/392
	if state.levels[1]<5:
		draw_rect(Rect2(r.position,r.size.x*Vector2.RIGHT+Vector2(0,reach_y-r.position.y)),Color("020d195b"))
		draw_dashed_line(Vector2(r.position.x+19,reach_y),Vector2(r.end.x-19,reach_y),Color("dea74bbb"),1.5,6)
	draw_line(Vector2(point.x,r.position.y+7),Vector2(point.x,r.end.y-7),Color("86ddf22c"),1)
	draw_line(Vector2(r.position.x+8,point.y),Vector2(r.end.x-8,point.y),Color("86ddf22c"),1)
	var grip=point.clamp(r.position+Vector2(31,37),r.end-Vector2(31,37))
	draw_circle(grip+Vector2(0,17),27,Color("050b13bb"))
	fitting(0,grip,54 if finger==-1 else 52)
	var x=411 if state.left else 19
	for i in 6:
		var pos=Vector2(x,y+38+(5-i)*(r.size.y-43)/5.)
		var lit=weight*6>i*capacity()
		var col=ICE if i<3 else (BRASS if i<5 else Color("ff9463"))
		draw_rect(Rect2(pos-Vector2(8,4),Vector2(16,8)),INK)
		draw_rect(Rect2(pos-Vector2(6,2),Vector2(12,4)),col if lit else Color("415868"))
	label(x-17,bottom-17,34,"MK "+MK[generation()-1],11,BRASS)
	var w=wrench()
	metal_plate(w)
	fitting(2,w.get_center(),minf(44,w.size.y*.63))
	var ready=false
	for i in 4: ready=ready or affordable(i)
	lamp(Vector2(w.get_center().x,w.position.y-4),ready,BRASS,4.1)
	var mute=Rect2(w.position.x,w.end.y+7,w.size.x,bottom-w.end.y-22)
	metal_plate(mute,state.quiet)
	var c=mute.get_center()
	draw_colored_polygon(PackedVector2Array([c+Vector2(-15,-5),c+Vector2(-9,-5),c+Vector2(-2,-12),c+Vector2(-2,12),c+Vector2(-9,5),c+Vector2(-15,5)]),BRASS)
	if state.quiet: draw_line(c+Vector2(5,-5),c+Vector2(14,5),WHITE,3)
	else:
		for radius in [8,14]: draw_arc(c,radius,-.78,.78,14,BRASS,2.6)
	draw_set_transform(Vector2.ZERO)
func bench():
	draw_set_transform(Vector2(0,bottom-PANEL_H*slide))
	metal_plate(Rect2(-1,0,434,PANEL_H+3))
	fitting(2,Vector2(31,26),24)
	label(54,33,234,"Мастерская",20,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	label(283,32,71,"MK "+MK[generation()-1],16,BRASS)
	label(372,35,44,"×",26)
	for i in 4:
		var x=60+i*104
		metal_plate(Rect2(x-48,51,96,79),selected==i)
		var c=Vector2(x,81)
		match i:
			0: fitting(5,c,41)
			1:
				draw_set_transform(c+Vector2(0,bottom-PANEL_H*slide),-.63)
				fitting(4,Vector2.ZERO,53,16)
				draw_set_transform(Vector2(0,bottom-PANEL_H*slide))
			2:
				for d in [Vector2(-9,6),Vector2(9,6),Vector2(0,-9)]: nut(c+d,8)
			3: draw_colored_polygon(PackedVector2Array([c+Vector2(10,-19),c+Vector2(-12,2),c+Vector2(-1,2),c+Vector2(-7,19),c+Vector2(12,-4),c+Vector2(2,-4)]),BRASS)
		label(x-42,117,84,NAMES[i],14,BRASS if selected==i else WHITE)
		if affordable(i): lamp(Vector2(x,54),true,BRASS,2.8)
		for j in 5:
			draw_rect(Rect2(x-19+j*8,121,6,2),BRASS if j<state.levels[i] else INK)
	var lv=state.levels[selected]
	var info=[
		["Болты","Детали","Моторы","Кузова","Тяжёлый лом"],
		["1 секция","2 секции","3 секции","4 секции","5 секций"],
		["3","6","10","15","22"],
		["0,34 с","0,22 с","0,15 с","0,11 с","0,07 с"]
	][selected]
	var current=info[lv-1]
	var next=info[mini(lv,4)]
	var cost=price(selected)
	var changed=installed>0
	var action="Улучшить за "+str(cost)
	if changed: action="Установлено"
	elif not cost: action="Предел достигнут"
	elif not requirement(selected).is_empty(): action=requirement(selected)
	elif cost>state.cash: action="Не хватает "+number(cost-state.cash)+" болтов"
	var detail=["доступный груз","длина стрелы","единиц за рейс","захват детали"][selected]
	if changed or lv==5: detail="Ступень %d из 5"%lv
	label(13,159,406,current if changed or lv==5 else current+"    →    "+next,21,WHITE)
	label(20,184,392,detail,14,ICE)
	var button=Rect2(16,194,400,54)
	if affordable(selected) and not changed:
		draw_rect(button,Color("874619"))
		draw_rect(button.grow(-3),Color("ffb432"))
		draw_line(Vector2(22,198),Vector2(410,198),WHITE,1.3)
		nut(Vector2(374,221),10,INK)
		draw_string(TYPE,Vector2(32,228),action,HORIZONTAL_ALIGNMENT_CENTER,350,18,INK)
	else:
		metal_plate(button)
		label(32,228,368,action,17,ICE if changed else METAL)
	draw_set_transform(Vector2.ZERO)

func world_map():
	draw_rect(Rect2(-100,-250,632,1268),Color("010814be"))
	metal_plate(Rect2(32,121,368,520))
	var total=0
	for a in 12: total+=area_size(a)
	label(48,157,288,"%02d    %s     %d%%"%[state.planet+1,scene_name(state.planet),floori(100.0*state.removed.size()/total)],20,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	label(349,157,38,"×",24)
	for i in 12:
		var x=36+90*(i%4)
		var y=181+69*int(i/4)
		var open=i==0 or state.counts[i-1]>=area_size(i-1)
		if state.area==i: draw_rect(Rect2(x+4,y+4,82,60),Color("ae7a26a1"))
		label(x+4,y+28,82,"%02d"%(i+1),16,BRASS if open else METAL)
		label(x+4,y+45,82,AREAS[i],12,WHITE if open else METAL)
		draw_rect(Rect2(x+12,y+51,66*float(state.counts[i])/area_size(i),3),ICE)
	label(49,420,338,"Очищенные планеты",18,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	if state.atlas_count==0: label(50,471,332,"Здесь останутся виды готовых дворов",14,METAL)
	for i in 3:
		var p=i+index_page*3
		if p>=state.atlas_count: break
		var k=world_type(p)
		draw_texture_rect_region(HORIZON,Rect2(51,438+i*52,86,43),Rect2(0,k*512+4,1024,503))
		label(151,465+i*52,209,scene_name(p)+"   ›",16,BRASS,HORIZONTAL_ALIGNMENT_LEFT)
	if state.atlas_count>3: label(50,619,332,"‹      %d / %d      ›"%[index_page+1,ceili(state.atlas_count/3.)],16)

func _draw_controls():
	draw_rect(Rect2(-80,-250,592,1268),Color("030916b8"))
	metal_plate(Rect2(48,113,336,552))
	if confirming or restarting:
		var accent = Color("ffab86") if restarting else BRASS
		label(61,271,310,"Начать заново?" if restarting else "Начать новый цикл?",21,accent)
		label(61,313,310,"Вы вернётесь к первому ведру.",15)
		label(61,342,310,"Прогресс, болты и улучшения",15)
		label(61,364,310,"будут сброшены.",15)
		if restarting:
			label(61,408,310,"Престиж останется прежним",15,ICE)
			label(61,432,310,"Бонус  +%d%%"%(25*state.prestige),15,ICE)
		else:
			label(61,408,310,"Бонус престижа",15,BRASS)
			label(61,432,310,"+%d%%  →  +%d%%"%[25*state.prestige,25*(state.prestige+1)],17,BRASS)
		plate(Rect2(65,468,143,54),METAL)
		plate(Rect2(221,468,143,54),accent)
		label(68,501,137,"Отмена",16)
		label(225,501,135,"Начать заново" if restarting else "Новый цикл",15,accent)
		return
	metal_plate(Rect2(68,126,296,45))
	label(74,154,284,"Кнопки слева" if state.left else "Кнопки справа",15)
	metal_plate(Rect2(68,178,296,45))
	label(74,207,284,"Тихая смена   "+("Вкл." if state.quiet else "Выкл."),15)
	label(60,251,312,"Звук и вибрация",18)
	label(60,274,312,"В тихой смене эффекты приглушены" if state.quiet else "Бонус цикла  +%d%%"%(25*state.prestige),14,BRASS)
	var rows = ["Фон","Эффекты","Вибрация"]
	var values = [str(state.amb)+" / 4",str(state.fx)+" / 4","Вкл." if state.vibrate else "Выкл."]
	for i in 3:
		var y = 288+i*58
		draw_rect(Rect2(68,y,296,49),Color("1c3046"))
		label(82,y+31,176,rows[i],16,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
		label(262,y+31,87,values[i],16,ICE,HORIZONTAL_ALIGNMENT_RIGHT)
	plate(Rect2(68,468,296,48))
	label(72,498,288,"Престиж  ·  +25%" if can_reset() else "Престиж после планеты",15,BRASS if can_reset() else METAL)
	plate(Rect2(68,526,296,48),Color("b47357"))
	label(72,556,288,"Начать заново",16,Color("ffb28b"))
	plate(Rect2(68,580,296,48))
	label(72,610,288,"Сбросить уровни и вернуть болты",14,ICE)
	label(61,645,310,"Для выхода коснитесь за пределами окна",12,METAL)

func diamond(p,r):
	var points = PackedVector2Array()
	for v in [Vector2(-1,-.22),Vector2(-.52,-.75),Vector2(.52,-.75),Vector2(1,-.22),Vector2(0,.92)]:
		points.append(p+v*r)
	draw_colored_polygon(points,Color("2597d6"))
	draw_colored_polygon(PackedVector2Array([points[0],points[1],points[2],points[3]]),Color("b5fbff"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-.49,-.22)*r,p+Vector2(.49,-.22)*r,points[4]]),Color("63ebff"))

func _draw_shop():
	draw_rect(Rect2(-100,-300,632,1400),Color("020912c9"))
	metal_plate(Rect2(24,108,384,555))
	label(43,141,178,"Покраска",21,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	diamond(Vector2(264,134),10)
	label(279,140,61,number(state.diamonds),16,ICE,HORIZONTAL_ALIGNMENT_LEFT)
	label(351,144,43,"×",27)
	draw_line(Vector2(42,156),Vector2(390,156),EDGE,1)
	var skin = preview_skin
	var paint = Color(TRIM[skin])
	sprite(3,Vector2(92,250),Vector2(82,60))
	rig(Vector2(92,236),Vector2(155,187),Vector2(304,194),skin)
	head(skin,Vector2(304,229),100)
	var series = ["Серия","Цвет","Модификация","Премиум"][int((skin+2)/3)]
	label(44,289,344,series+"   /   "+FINISHES[skin],16,paint.lightened(.28))
	for i in 9:
		var id = i+1
		var x = 42+i%3*116
		var y = 300+i/3*76
		var box = Rect2(x+3,y+2,110,71)
		draw_rect(box,Color("233b51") if skin==id else Color("102335"))
		if skin==id:
			draw_rect(box,paint,false,2)
		head(id,Vector2(x+58,y+28),54)
		if id in state.owned:
			label(x+4,y+67,108,"Надет" if state.skin==id else "Куплен",12,ICE)
		else:
			diamond(Vector2(x+48,y+61),6)
			label(x+56,y+66,26,str(SKIN_COST[id]),13,ICE)
	plate(Rect2(42,534,348,40),BRASS if skin==0 else EDGE)
	head(0,Vector2(80,554),37)
	label(110,560,259,"Заводская рука",15)
	var owned = skin in state.owned
	var cost = SKIN_COST[skin]
	var available = owned or state.diamonds>=cost
	var action = "Надето" if state.skin==skin else "Надеть"
	if not owned:
		action = "Купить и надеть  ·  %d"%cost if available else "Не хватает алмазов  ·  %d"%(cost-state.diamonds)
	var button = Rect2(75,587,282,52)
	draw_rect(button,Color("644212") if available else Color("203347"))
	draw_rect(button,BRASS if available else EDGE,false,1)
	label(81,620,270,action,16,BRASS if available else METAL)
