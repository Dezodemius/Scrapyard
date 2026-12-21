extends "res://play.gd"

const HEADS = preload("res://heads.png")
const FINISHES = ["Заводская","Кармин","Бирюза","Кобальт","Котельная","Полюс","Броня","Беркут","Аметист","Дракон"]
const PAINT = ["304966","b53830","229b91","2a62bd","a65732","bacbd7","5e6b38","262938","694596","95271a"]
const TRIM = ["90a5bb","ff8962","96ffe7","85cbff","ffb957","60f5ff","c8d294","ffcc56","e684ff","ff782d"]
const NIGHT = preload("res://night.png")
const PARTS = preload("res://machines.png")
const POSTER = preload("res://splash.png")
const BRASS = Color("ffc458")
const ICE = Color("8bddf5")
const PANEL = Color("091626ed")
const LABELS = ["Сила","Вылет","Объём","Скорость"]

func number(value):
	var n = float(value)
	for unit in [""," тыс."," млн"," млрд"," трлн"," квадр."]:
		if n < 1000:
			return str(int(n)) if unit=="" else ("%.1f"%n).trim_suffix(".0")+unit
		n /= 1000
	return str(value)

func label(x,y,w,title,px=14,col=WHITE,align=HORIZONTAL_ALIGNMENT_CENTER):
	var f = ThemeDB.fallback_font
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	super()

func _draw():
	if splash>0:
		var frame = get_viewport_rect().size/scale
		var poster_size = Vector2(frame.x,frame.x*POSTER.get_height()/POSTER.get_width())
		draw_texture_rect(POSTER,Rect2(Vector2(216,384)-poster_size*.5,poster_size),false,Color(1,1,1,minf(1,splash*7)))
		return
	var edge = get_viewport_rect().size.y/scale.y*.5
	var tint = [Color.WHITE,Color("e3e3ff"),Color("f7debd"),Color("b8e3ec")][(state.planet+state.area/3)%4]
	draw_texture_rect(NIGHT,Rect2(0,384-edge,432,edge*2),false,tint)
	for i in 54:
		var p = Vector2(fposmod(i*173-clock*29,432),fposmod(i*311+clock*226,edge*2)+384-edge)
		draw_line(p,p+Vector2(-1,7),Color("a2d4ff37"),1)
	_draw_heap()
	var ready_to_sell = weight>0 and hand.distance_to(BIN-Vector2(0,40))<89
	if ready_to_sell:
		draw_circle(BIN,78,Color("ffb01d37"))
	sprite(2,BIN+Vector2(0,9),Vector2(164,150))
	_draw_crane()
	for particle in sparks:
		draw_circle(particle[0],1.7,Color(1,.75,.3,minf(particle[2]*4,1)))
	_draw_status()
	_draw_sale()
	for flight in gem_flights:
		var t = smoothstep(.38,1.25,flight[1])
		var loc = flight[0].lerp(Vector2(151,top+23),t)
		loc.y -= 35*sin(PI*minf(1,flight[1]/1.25))
		diamond(loc,15-6*t)
	if shop:
		_draw_shop()
	if settings:
		_draw_controls()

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
			var p = item.pos
			var heap = state.legacy or state.area>=2
			var tilt = 0.0
			if heap:
				tilt = sin(item.id*37.3+state.area)*(.49 if item.mass>1 else 1.4)
				if item.mass==1 and pieces[i-i%11].gone:
					var fall = 1.0-collapse.get(item.pile,0.0)/.42
					p.y += minf(19,438-p.y)*fall*fall
				if collapse.has(item.pile):
					var t = collapse[item.pile]/.42
					p+=Vector2(sin(i)*8,-12*abs(sin(t*6)))*t
			if item.mass>1:
				draw_set_transform(p+Vector2(0,23),0,Vector2(1,.33))
				draw_circle(Vector2.ZERO,43,Color("05091096"))
			draw_set_transform(p,tilt)
			scrap(item,Vector2.ZERO,1.13 if heap and item.mass>1 else 1.0,.60 if buried else 1.0)
			draw_set_transform(Vector2.ZERO)
	if pulling>=0:
		var item = pieces[pulling]
		var t = clampf(strain,0,1)
		var dest = hand+Vector2(0,24)
		var start = item.pos
		if (state.legacy or state.area>=2) and item.mass==1 and pieces[pulling-pulling%11].gone:
			start.y+=minf(19,438-start.y)
		var p = start.lerp(dest,smoothstep(0,1,t))
		p.x+=sin(clock*45)*2*(1-t)
		for j in 3:
			var a = hand.lerp(p,(j+t)/3.0)
			draw_line(a,a+Vector2(0,4),ICE,1.5)
		scrap(item,p,1-t*.22)

func link(a,b,w,skin):
	var n = (b-a).normalized().orthogonal()
	var paint = Color(PAINT[skin])
	var trim = Color(TRIM[skin])
	if skin>=4:
		draw_line(a-n*w*.8,b-n*w*.8,INK,7)
		draw_line(a-n*w*.8,b-n*w*.8,trim,3)
	draw_line(a,b,Color("050c17"),w+5)
	draw_line(a,b,paint,w)
	draw_line(a+n*w*.28,b+n*w*.28,trim,w*.23)
	draw_line(a-n*w*.35,b-n*w*.35,Color("172638"),3)
	draw_line(a.lerp(b,.1)-n*w*.58,a.lerp(b,.85)-n*w*.58,Color("d8a663"),2)
	if skin==4:
		for i in 6:
			var c = a.lerp(b,.31+i*.07)
			draw_line(c-n*w*.45,c+n*w*.45,trim,3)
	if skin==5 or skin==6:
		for t in [.32,.56]:
			var p = a.lerp(b,t)
			draw_line(p,a.lerp(b,t+.14),INK,w*1.4)
			draw_line(p,a.lerp(b,t+.14),paint,w*1.2)
			draw_line(p,a.lerp(b,t+.14),trim,3)
	if skin>=7:
		for i in 4:
			var tip = a.lerp(b,.28+.13*i)
			var apex = tip+n*w*(1.3-i*.14)
			var end = tip.direction_to(b)*13+tip
			draw_colored_polygon(PackedVector2Array([tip,apex,end]),trim)
			draw_colored_polygon(PackedVector2Array([tip.lerp(end,.38),apex,end]),paint)
			draw_line(apex,end,INK,1)
		draw_line(a,b,trim,2+sin(clock*4))
	for t in [.18,.77]:
		var p = a.lerp(b,t)
		draw_line(p-n*w*.5,p+n*w*.5,INK,4)
		draw_line(p-n*w*.42,p+n*w*.42,METAL,2)

func head(id,p,w):
	if id==0:
		sprite(1,p,Vector2(w,w*.77))
	else:
		var index = id-1
		var cell = HEADS.get_size()/3
		var uv = Rect2(Vector2(index%3,index/3)*cell,cell)
		draw_texture_rect_region(HEADS,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),uv)

func rig(foot,bend,wrist,skin):
	link(foot,bend,19,skin)
	link(bend,wrist,14,skin)
	for pivot in [foot,bend,wrist]:
		for pair in [[13,INK],[10,Color(TRIM[skin])],[8,Color("293b50")],[4,Color("db9a45")]]:
			draw_circle(pivot,pair[0],pair[1])

func _draw_crane():
	var foot = BASE-Vector2(0,33)
	var wrist = hand-Vector2(0,21)
	var bend = foot.lerp(wrist,.49)+Vector2(-59,-42)
	bend.x = maxf(24,bend.x)
	sprite(3,BASE-Vector2(0,10),Vector2(116,96))
	rig(foot,bend,wrist,state.skin)
	var size_px = minf(91,58+state.levels[0]*3)
	var push = Vector2(0,1.5*sin(clock*19)) if pulling>=0 else Vector2.ZERO
	for j in cargo.size():
		var a = j-(cargo.size()-1)*.5
		var dx = a*minf(16,87.0/cargo.size())
		scrap(pieces[cargo[j]],hand+Vector2(dx,25+abs(dx)*.22+sin(clock*7+j)*1.6),.74)
	head(state.skin,hand+push,size_px)
	if pulling>=0 and strain>0:
		draw_arc(hand,34,-PI/2,-PI/2+TAU*strain,32,BRASS,3)
	if finger!=-1:
		label(hand.x-39,hand.y-39,78,"%d / %d"%[weight,capacity()],13,BRASS)

func _draw_status():
	var done = state.counts[state.area]
	var total = area_size(state.area)
	var all = 0
	for i in 12:
		all+=area_size(i)
	plate(Rect2(10,top+7,412,83))
	label(20,top+30,104,"ПЛАНЕТА %02d"%[state.planet+1],13,ICE,HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(129,top+10,112,27),Color("18334a"))
	diamond(Vector2(143,top+23),8)
	label(155,top+28,35,number(state.diamonds),13,ICE)
	label(190,top+28,48,"Скины",12,WHITE)
	label(246,top+30,103,number(maxi(0,state.cash-roundi(gain*clampf((flash-.04)/.78,0,1)))),18,BRASS,HORIZONTAL_ALIGNMENT_RIGHT)
	var coin = Vector2(365,top+23)
	draw_arc(coin,7,0,TAU,6,BRASS,4)
	for j in 3:
		draw_line(Vector2(382,top+16+j*6),Vector2(401,top+16+j*6),WHITE,2)
	draw_line(Vector2(21,top+40),Vector2(411,top+40),Color("354861"),1)
	label(12,top+71,38,"‹",27,METAL)
	label(382,top+71,38,"›",27,BRASS)
	label(53,top+63,215,"%02d   %s"%[state.area+1,"Первая смена" if state.area==0 and not state.legacy else AREAS[state.area]],15,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	label(273,top+63,103,"%d / %d"%[done,total],14,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(54,top+72,224,4),Color("374963"))
	draw_rect(Rect2(54,top+72,224.0*done/total,4),BRASS)
	label(285,top+81,91,"Мир %.1f%%"%(100.0*state.removed.size()/all),11,ICE,HORIZONTAL_ALIGNMENT_RIGHT)
	var y = bottom-86
	plate(Rect2(6,y,420,81))
	for i in 4:
		var x = 7+i*105
		var cost = price(i)
		var active = state.cash>=cost
		if i>0:
			draw_line(Vector2(x,y+9),Vector2(x,y+72),Color("435166"),1)
		label(x+3,y+22,97,LABELS[i],15,WHITE)
		label(x+3,y+42,97,"ур. "+number(state.levels[i]),12,ICE)
		if active:
			draw_rect(Rect2(x+8,y+50,89,24),Color("67421d"))
		label(x+6,y+68,92,number(cost)+" Б",14,BRASS if active else METAL)
	if done>=total:
		plate(Rect2(95,438,242,48),BRASS)
		label(100,468,232,"Новая планета  ›" if state.area==11 else "Дальше  ·  участок %02d  ›"%(state.area+2),16,BRASS)
	if fade>0 or not saved:
		plate(Rect2(32,top+100,368,35))
		label(38,top+123,356,hint if saved else "Не удалось записать прогресс",14,BRASS)

func _draw_sale():
	if flash<=0:
		return
	var count = mini(10,sale_values.size())
	for i in count:
		var t = clampf((1.05-flash-.28*i/maxi(1,count))/.73,0,1)
		if t<=0 or t>=1:
			continue
		var p = BIN.lerp(Vector2(348,top+42),t*t)
		p.x-=sin(t*PI)*(42+(i%4)*37)
		label(p.x-42,p.y-23,84,"+"+number(sale_values[i]),15,BRASS)
	label(247,480,174,"+"+number(gain)+" Б",21,BRASS)

func _draw_controls():
	draw_rect(Rect2(-80,-250,592,1268),Color("030916b8"))
	plate(Rect2(48,212,336,442))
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
	label(60,249,312,"Настройки",20)
	label(60,274,312,"Бонус цикла  +%d%%"%(25*state.prestige),14,BRASS)
	var rows = ["Фон","Эффекты","Вибрация"]
	var values = [str(state.amb)+" / 4",str(state.fx)+" / 4","Вкл." if state.vibrate else "Выкл."]
	for i in 3:
		var y = 288+i*58
		draw_rect(Rect2(68,y,296,49),Color("1c3046"))
		label(82,y+31,176,rows[i],16,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
		label(262,y+31,87,values[i],16,ICE,HORIZONTAL_ALIGNMENT_RIGHT)
	plate(Rect2(68,468,296,48))
	label(72,498,288,"Престиж  ·  +25%" if can_reset() else "Престиж после первого участка",15,BRASS if can_reset() else METAL)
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
	plate(Rect2(24,108,384,555))
	label(43,141,178,"Мастерская",21,WHITE,HORIZONTAL_ALIGNMENT_LEFT)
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
