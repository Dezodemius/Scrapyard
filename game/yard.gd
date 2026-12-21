extends "res://play.gd"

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
	label(281,551,110,"ОТПУСТИТЕ" if ready_to_sell else "ПРИЁМ",13,BRASS)
	_draw_crane()
	for particle in sparks:
		draw_circle(particle[0],1.7,Color(1,.75,.3,minf(particle[2]*4,1)))
	_draw_status()
	_draw_sale()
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

func scrap(item,p,factor=1.0):
	if item.k==16:
		var side = 132 if state.area==0 else 96
		sprite(0,p,Vector2(side,side)*factor)
	else:
		var uv = SCRAP_REGIONS[item.k]
		var dims = uv.size * (SCRAP_WIDTH[item.k] * factor / uv.size.x)
		var light = 1.32 if item.k < 6 else 1.12
		draw_texture_rect_region(ATLAS,Rect2(p-dims*.5,dims),uv,Color(light,light,light))

func _draw_heap():
	for i in pieces.size():
		if not visible_piece(i) or i in cargo or i==pulling:
			continue
		var item = pieces[i]
		var p = item.pos
		if collapse.has(item.pile):
			var t = collapse[item.pile]/.42
			p+=Vector2(sin(i)*9,-16*abs(sin(t*6)))*t
		if item.mass>1:
			draw_set_transform(p+Vector2(0,26),0,Vector2(1,.29))
			draw_circle(Vector2.ZERO,44,Color("05091096"))
			draw_set_transform(Vector2.ZERO)
		scrap(item,p)
	if pulling>=0:
		var item = pieces[pulling]
		var t = clampf(strain,0,1)
		var dest = hand+Vector2(0,24)
		var p = item.pos.lerp(dest,smoothstep(0,1,t))
		p.x+=sin(clock*45)*2*(1-t)
		for j in 3:
			var a = hand.lerp(p,(j+t)/3.0)
			draw_line(a,a+Vector2(0,4),ICE,1.5)
		scrap(item,p,1-t*.22)

func link(a,b,w):
	var normal = (b-a).normalized().orthogonal()
	draw_line(a,b,Color("050c17"),w+5)
	draw_line(a,b,Color("304966"),w)
	draw_line(a+normal*w*.28,b+normal*w*.28,Color("90a5bb"),w*.25)
	draw_line(a-normal*w*.35,b-normal*w*.35,Color("172638"),3)
	draw_line(a.lerp(b,.1)-normal*w*.58,a.lerp(b,.85)-normal*w*.58,Color("d8a663"),2)
	for t in [.18,.77]:
		var p = a.lerp(b,t)
		draw_line(p-normal*w*.5,p+normal*w*.5,INK,4)
		draw_line(p-normal*w*.42,p+normal*w*.42,METAL,2)

func _draw_crane():
	var foot = BASE-Vector2(0,33)
	var wrist = hand-Vector2(0,21)
	var bend = foot.lerp(wrist,.49)+Vector2(-59,-42)
	bend.x = maxf(24,bend.x)
	sprite(3,BASE-Vector2(0,10),Vector2(116,96))
	link(foot,bend,19)
	link(bend,wrist,14)
	for pivot in [foot,bend,wrist]:
		for pair in [[13,INK],[10,METAL],[8,Color("293b50")],[4,Color("db9a45")]]:
			draw_circle(pivot,pair[0],pair[1])
	var size_px = minf(91,58+state.levels[0]*3)
	var push = Vector2(0,1.5*sin(clock*19)) if pulling>=0 else Vector2.ZERO
	for j in cargo.size():
		var a = j-(cargo.size()-1)*.5
		var dx = a*minf(16,87.0/cargo.size())
		scrap(pieces[cargo[j]],hand+Vector2(dx,25+abs(dx)*.22+sin(clock*7+j)*1.6),.74)
	sprite(1,hand+push,Vector2(size_px,size_px*.77))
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
	label(24,top+30,158,"ПЛАНЕТА %02d"%[state.planet+1],13,ICE,HORIZONTAL_ALIGNMENT_LEFT)
	label(174,top+30,175,number(maxi(0,state.cash-roundi(gain*clampf((flash-.04)/.78,0,1)))),18,BRASS,HORIZONTAL_ALIGNMENT_RIGHT)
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
	elif state.removed.is_empty() and finger==-1 and not state.legacy and state.planet==0:
		plate(Rect2(83,231,266,45))
		label(88,250,256,"Удерживайте магнит над ломом",14)
		label(88,268,256,"Отпустите груз над приёмником",13,BRASS)
		for j in 9:
			var t = fposmod(clock*.45+j/9.0,1.0)
			var p = Vector2(253,355).lerp(BIN-Vector2(0,29),t)
			p.x+=sin(t*PI)*34
			draw_circle(p,1.8,BRASS)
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
