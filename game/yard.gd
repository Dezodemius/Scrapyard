extends Node2D

const ATLAS = preload("res://atlas.png")
const AREAS = ["Проходная","Гаражи","Эстакада","Стоянка","Погрузочная","Депо","Котельная","Ремзона","Ангары","Тупик","Причал","Дальний склад"]
const N = 220
const TOTAL = N*12
const BASE = Vector2(129,608)
const BIN = Vector2(336,551)
const COST = [[15,420],[12,20],[10,30]]
const NAMES = ["Магнит","Вылет","Захват"]
const INK = Color("091323")
const EDGE = Color("587697")
const METAL = Color("9bb4cc")
const GOLD = Color("ffbe36")
const WHITE = Color("fff0d4")
const FILE = "user://yard.dat"
var sound = preload("res://audio.gd").new()
var state = {area=0,levels=[1,1,1],cash=0,removed={},counts=[],vibrate=true,amb=2,fx=3}
var pieces = []
var hand = Vector2(219,466)
var target = hand
var finger = -1
var cargo = []
var weight = 0
var cooldown = 0.0
var strain = 0.0
var pulling = -1
var hint = ""
var fade = 0.0
var settings = false
var clock = 0.0
var squeak = 0.0
var sparks = []
var collapse = {}
var top = 0.0
var bottom = 768.0
var gain = 0
var flash = 0.0
var saved = true

func _ready():
	add_child(sound)
	state.counts.resize(12)
	state.counts.fill(0)
	for path in [FILE,FILE+".bak"]:
		if FileAccess.file_exists(path):
			var f = FileAccess.open(path,FileAccess.READ)
			if f:
				var data = f.get_var()
				if data is Dictionary and data.has("counts") and data.counts.size()==12:
					state = data
					break
	sound.ambient = state.amb
	sound.effects = state.fx
	layout()
	get_viewport().size_changed.connect(layout)
	build()

func layout():
	var size = get_viewport_rect().size
	var safe = Rect2(Vector2.ZERO,size)
	if OS.has_feature("android"):
		var ratio = size / Vector2(DisplayServer.screen_get_size())
		var rect = DisplayServer.get_display_safe_area()
		safe = Rect2(Vector2(rect.position)*ratio,Vector2(rect.size)*ratio)
		safe.position.y = maxf(safe.position.y,32)
		safe.size.y = minf(safe.size.y,size.y-safe.position.y-24)
	scale = Vector2.ONE*minf(safe.size.x/432,safe.size.y/706)
	position = safe.get_center()-Vector2(216,384)*scale
	top = (safe.position.y-position.y)/scale.y
	bottom = 768-top

func save():
	saved = false
	var f = FileAccess.open(FILE+".tmp",FileAccess.WRITE)
	if not f:
		return
	f.store_var(state)
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	if not ok:
		return
	var dir = DirAccess.open("user://")
	if dir.file_exists("yard.dat"):
		if dir.rename("yard.dat","yard.dat.bak")!=OK:
			return
	saved = dir.rename("yard.dat.tmp","yard.dat")==OK

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		cancel()
		save()

func build():
	pieces.clear()
	collapse.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = state.area+321
	for pile in 20:
		var center = Vector2(69+pile%5*74,210+floori(pile/5.0)*62)+Vector2(rng.randi_range(-6,6),rng.randi_range(-6,6))
		var heavy = rng.randi_range(6,10) if (pile+state.area)%3 else rng.randi_range(11,15)
		for j in 11:
			var id = state.area*N+pieces.size()
			var offset = Vector2.ZERO if j==0 else Vector2.RIGHT.rotated(j*2.4)*rng.randf_range(14,32)
			var k = heavy if j==0 else rng.randi_range(0,5)
			pieces.append({id=id,pile=pile,pos=center+offset,k=k,mass=3 if k>=11 else (2 if k>=6 else 1),gone=state.removed.has(id)})

func visible_piece(i):
	return not pieces[i].gone and (i%11<7 or pieces[i-i%11].gone)

func capacity():
	return 1+state.levels[2]*2

func limit():
	return [0,306,242,135][state.levels[1]]

func tell(msg):
	hint = msg
	fade = 1.65

func reject(msg):
	if fade<.65 or hint!=msg:
		sound.play("gear",.62)
		tell(msg)

func cancel():
	finger = -1
	cargo.clear()
	weight = 0
	pulling = -1
	strain = 0

func press(p,id):
	if finger!=-1:
		return
	if settings:
		if p.x>=68 and p.x<=364 and p.y>=288 and p.y<462:
			match floori((p.y-288)/58):
				0:
					state.amb = (state.amb+1)%5
					sound.ambient = state.amb
				1:
					state.fx = (state.fx+1)%5
					sound.effects = state.fx
				2: state.vibrate = not state.vibrate
			sound.play("click")
			save()
		else:
			settings = false
		return
	if p.y<top+65 and p.x>370:
		settings = true
		return
	if p.y>bottom-87:
		var slot = clampi(int(p.x/144),0,2)
		var level = state.levels[slot]
		if level==3:
			tell("Максимальный уровень")
		elif state.cash<COST[slot][level-1]:
			reject("Не хватает лома · %d" % (COST[slot][level-1]-state.cash))
		else:
			state.cash -= COST[slot][level-1]
			state.levels[slot]+=1
			sound.play("ring",1.3)
			tell(NAMES[slot]+" · ур. "+str(level+1))
			save()
		return
	if p.y<top+119 and (p.x<76 or p.x>356):
		var next = state.area+(-1 if p.x<76 else 1)
		if next>=0 and next<12:
			if next>0 and state.counts[next-1]<N:
				reject("Сначала очистите участок")
			else:
				state.area = next
				build()
				save()
		return
	finger = id
	sound.play("on")
	move_hand(p)
	hand = target
	pick(0)

func move_hand(p):
	target = Vector2(clampf(p.x,30,402),clampf(p.y-44,limit(),607))
	if p.y<limit()-5:
		reject("Нужен вылет ур. "+str(state.levels[1]+1)) if state.levels[1]<3 else null

func over_bin(p):
	return Rect2(260,494,165,146).has_point(p)

func release(p):
	if cargo.size()>0 and over_bin(p):
		var kinds = []
		gain = 0
		for i in cargo:
			var item = pieces[i]
			item.gone = true
			state.removed[item.id] = true
			state.counts[state.area]+=1
			gain += item.mass
			kinds.append(item.k)
			if item.mass>1:
				collapse[item.pile] = .42
				burst(item.pos,9)
		state.cash += gain
		flash = .85
		burst(BIN,5+weight*3)
		sound.unload(kinds)
		if state.vibrate:
			Input.vibrate_handheld(12+weight*4,.42)
		fade = 0
		save()
	elif weight:
		tell("Отпустите над жёлтым лотком")
	cancel()

func _input(e):
	var id = -2
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		id = e.index
	elif not (e is InputEventMouseButton or e is InputEventMouseMotion):
		return
	var p = to_local(e.position)
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.canceled:
			if id==finger:
				cancel()
		elif e.pressed:
			press(p,id)
		elif id==finger:
			release(p)
	elif id==finger:
		move_hand(p)

func need(item):
	if item.k<6:
		return 1
	return 3 if state.area>2 else 2

func pick(dt):
	if weight>=capacity() or hand.y>471 or cooldown>0:
		return
	var best = -1
	var score = 999.0
	var blocked = ""
	for i in N:
		if not visible_piece(i) or i in cargo:
			continue
		var item = pieces[i]
		var dist = hand.distance_to(item.pos)
		if dist>43+state.levels[0]*4:
			continue
		if item.pos.y<limit()-10:
			if state.levels[1]<3:
				blocked = "Нужен вылет ур. "+str(state.levels[1]+1)
			continue
		if need(item)>state.levels[0]:
			blocked = "Нужен магнит ур. "+str(need(item))
			continue
		if item.mass+weight>capacity():
			continue
		dist += item.mass*18
		if dist<score:
			score = dist
			best = i
	if best<0:
		pulling = -1
		if blocked and weight==0:
			reject(blocked)
		return
	var piece = pieces[best]
	if piece.mass>1:
		if pulling!=best:
			pulling = best
			strain = 0
			sound.play("gear",.8)
		strain+=dt
		if strain<.115*piece.mass:
			return
	cargo.append(best)
	weight+=piece.mass
	sound.play("click" if piece.mass==1 else "thud",1.2)
	burst(piece.pos,3)
	pulling = -1
	cooldown = .065

func burst(p,n):
	for j in mini(n,54-sparks.size()):
		sparks.append([p,Vector2(randf_range(-100,100),randf_range(-146,-36)),randf_range(.15,.43)])

var fps_log_timer = 0.0

func _process(dt):
	fps_log_timer+=dt
	if fps_log_timer>=5.0 and OS.is_debug_build() and OS.has_feature("android"):
		fps_log_timer=0.0
		print("Scrapyard FPS ",Engine.get_frames_per_second())
	clock+=dt
	flash-=dt
	fade-=dt
	cooldown-=dt
	squeak-=dt
	if finger!=-1:
		if hand.distance_to(target)>22 and squeak<=0:
			sound.play("gear",1.12,-26)
			squeak = .74
		hand = hand.lerp(target,1-exp(-dt*(44-weight*3)))
		pick(dt)
	else:
		hand = hand.lerp(Vector2(219,466),1-exp(-dt*7))
	sound.drive(finger!=-1,float(weight)/capacity())
	for i in range(sparks.size()-1,-1,-1):
		var a = sparks[i]
		a[0]+=a[1]*dt
		a[1].y+=490*dt
		a[2]-=dt
		if a[2]<=0:
			sparks.remove_at(i)
	for key in collapse.keys():
		collapse[key]-=dt
		if collapse[key]<=0:
			collapse.erase(key)
	queue_redraw()


func _draw():
	_draw_scene()
	_draw_bin()
	_draw_yard()
	_draw_machine()
	_draw_hud()
	_draw_effects()
	if settings:
		_draw_settings()

func _draw_scene():
	var src = Rect2((state.area%2)*432,0,432,768)
	draw_texture_rect_region(ATLAS,Rect2(0,0,432,768),src)
	draw_rect(Rect2(0,768,432,120),Color("17263a"))
	for i in 84:
		var x = int(i*71+clock*35)%432
		var y = 154+(i*113+int(clock*150))%700
		draw_line(Vector2(x,y),Vector2(x-3,y+11),Color(0.55,0.68,0.8,0.38),1)

func _draw_bin():
	draw_circle(BIN+Vector2(0,22),68,Color(0.05,0.75,0.9,0.12))
	draw_rect(Rect2(258,494,158,132),Color("080f1c"))
	draw_rect(Rect2(264,500,146,119),Color("64788a"))
	draw_rect(Rect2(270,506,134,91),Color("0b1524"))
	draw_rect(Rect2(264,594,146,25),Color("e9a82e"))
	for x in range(267,406,18):
		draw_colored_polygon(PackedVector2Array([Vector2(x,595),Vector2(x+9,595),Vector2(x+1,618),Vector2(x-8,618)]),Color("182334"))
	draw_string(ThemeDB.fallback_font,Vector2(318,581),"СЮДА",HORIZONTAL_ALIGNMENT_LEFT,72,12,Color("fff0d4"))

func _draw_yard():
	for i in N:
		if not visible_piece(i) or i in cargo: continue
		var item = pieces[i]
		var p = item.pos
		if collapse.has(item.pile): p += Vector2(randf_range(-4,4),randf_range(-5,5))
		if pulling==i: p += Vector2(randf_range(-2,2),randf_range(-2,2))
		var src = Rect2((item.k%8)*128,768+int(item.k/8)*112,128,112)
		draw_texture_rect_region(ATLAS,Rect2(p-Vector2(64,56),Vector2(128,112)),src)

func _draw_machine():
	draw_rect(Rect2(86,594,105,14),Color("070d18"))
	draw_rect(Rect2(90,592,92,7),Color("52677c"))
	draw_circle(BASE,24,Color("080e19")); draw_circle(BASE,18,Color("34465c")); draw_circle(BASE,11,Color("8193a1")); draw_circle(BASE,5,Color("182334"))
	var elbow = Vector2(158,516).lerp(hand,0.38)
	var wrist = hand+Vector2(0,22)
	_draw_link(BASE+Vector2(0,-12),elbow,20)
	_draw_link(elbow,wrist,15)
	draw_circle(elbow,13,Color("101a28")); draw_circle(elbow,8,Color("8190a0")); draw_circle(elbow,3,Color("e2a947"))
	draw_line(wrist,hand+Vector2(0,12),Color("080e18"),8)
	var head = Rect2(hand+Vector2(-24,5),Vector2(48,18))
	draw_rect(head,Color("0a1018")); draw_rect(Rect2(head.position+Vector2(2,2),Vector2(44,13)),Color("f1aa32"))
	for k in 5:
		draw_colored_polygon(PackedVector2Array([head.position+Vector2(4+k*9,2),head.position+Vector2(10+k*9,2),head.position+Vector2(4+k*9,15)]),Color("202638"))
	draw_rect(Rect2(hand+Vector2(-27,20),Vector2(54,5)),Color("a5b8c2"))
	for i in cargo.size():
		var item = pieces[cargo[i]]
		var src = Rect2((item.k%8)*128,768+int(item.k/8)*112,128,112)
		draw_texture_rect_region(ATLAS,Rect2(hand+Vector2(-64+(i-(cargo.size()-1)*0.5)*15,-26),Vector2(128,112)),src)

func _draw_link(a,b,w):
	draw_line(a,b,Color("080e18"),w+5); draw_line(a,b,Color("455a70"),w); draw_line(a+Vector2(-2,-2),b+Vector2(-2,-2),Color("9aa8ad"),2)
	for t in [0.2,0.82]:
		var p=a.lerp(b,t)
		draw_circle(p,w*0.34,Color("111b29")); draw_circle(p,w*0.19,Color("d39a3c"))

func _draw_hud():
	var f = ThemeDB.fallback_font
	var done = state.counts[state.area]
	draw_rect(Rect2(14,top+8,404,103),Color(0.035,0.06,0.1,0.91)); draw_rect(Rect2(14,top+8,3,103),Color("f2ae3b"))
	draw_string(f,Vector2(28,top+32),"НОЧНАЯ СМЕНА",HORIZONTAL_ALIGNMENT_LEFT,170,11,Color("87a1b7"))
	draw_string(f,Vector2(28,top+58),AREAS[state.area].to_upper(),HORIZONTAL_ALIGNMENT_LEFT,280,18,Color("fff0d4"))
	draw_string(f,Vector2(28,top+83),"ЛОМ %d"%state.cash,HORIZONTAL_ALIGNMENT_LEFT,120,13,Color("ffc14a"))
	draw_string(f,Vector2(160,top+83),"УЧАСТОК %d/%d"%[done,N],HORIZONTAL_ALIGNMENT_LEFT,150,12,Color("b8cad5"))
	draw_string(f,Vector2(85,top+101),"ВСЕГО %d/%d"%[state.removed.size(),TOTAL],HORIZONTAL_ALIGNMENT_LEFT,160,11,Color("55d9de"))
	draw_rect(Rect2(373,top+14,38,38),Color("30455c")); draw_circle(Vector2(392,top+33),10,Color("fff0d4")); draw_circle(Vector2(392,top+33),4,Color("30455c"))
	draw_string(f,Vector2(26,top+101),"‹",HORIZONTAL_ALIGNMENT_LEFT,25,24,Color("ffc14a"))
	draw_string(f,Vector2(389,top+101),"›",HORIZONTAL_ALIGNMENT_LEFT,25,24,Color("ffc14a"))
	draw_rect(Rect2(14,bottom-76,404,68),Color(0.03,0.055,0.09,0.95))
	for i in 3:
		var x=20+i*132; var level=state.levels[i]; var cost=COST[i][mini(level-1,1)]; var affordable=level==3 or state.cash>=cost
		draw_rect(Rect2(x,bottom-70,124,56),Color("263a50"))
		draw_circle(Vector2(x+17,bottom-49),10,Color("f0b13c") if affordable else Color("627386"))
		draw_string(f,Vector2(x+10,bottom-45),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,16,10,Color("172238"))
		draw_string(f,Vector2(x+32,bottom-48),NAMES[i].to_upper(),HORIZONTAL_ALIGNMENT_LEFT,88,10,Color("e0e8e8"))
		draw_string(f,Vector2(x+9,bottom-27),"МАКС" if level==3 else "УР.%d · %d¤"%[level,cost],HORIZONTAL_ALIGNMENT_LEFT,108,11,Color("ffc14a") if affordable else Color("8290a0"))
	if fade>0:
		draw_rect(Rect2(52,top+145,328,32),Color(0.02,0.04,0.07,0.9)); draw_string(f,Vector2(60,top+167),hint,HORIZONTAL_ALIGNMENT_CENTER,312,13,Color("fff0d4"))
	if gain>0 and flash>0: draw_string(f,Vector2(337,486),"+%d¤"%gain,HORIZONTAL_ALIGNMENT_CENTER,80,16,Color("ffe272"))
	if done>=N:
		draw_rect(Rect2(69,top+185,294,44),Color("173d47"))
		draw_string(f,Vector2(216-137,top+213),"УЧАСТОК ОЧИЩЕН · ДАЛЬШЕ ›",HORIZONTAL_ALIGNMENT_LEFT,274,12,Color("8ef0da"))
		if state.area==11: draw_string(f,Vector2(216-100,top+239),"СМЕНА ЗАВЕРШЕНА · МАСТЕР!",HORIZONTAL_ALIGNMENT_LEFT,200,12,Color("ffd46b"))
	if done==0 and not settings and finger==-1 and state.cash==0:
		draw_rect(Rect2(142,431,148,30),Color(0.025,0.045,0.075,0.9))
		draw_string(f,Vector2(170,450),"Ведите лом в лоток",HORIZONTAL_ALIGNMENT_LEFT,170,13,Color("fff0d4"))
		for dot in 9:
			var t=fposmod(float(dot)/8.0+clock*0.24,1.0)
			var p=Vector2(216,390).lerp(Vector2(336,545),t)
			draw_circle(p,2.4,Color("ffe08a",0.78))
		draw_line(Vector2(336,545),Vector2(327,531),Color("ffe08a"),2)
		draw_line(Vector2(336,545),Vector2(341,529),Color("ffe08a"),2)

func _draw_effects():
	for s in sparks: draw_circle(s[0],2.2,Color("ffcb61",clampf(s[2]*2,0,1)))

func _draw_settings():
	var f=ThemeDB.fallback_font
	draw_rect(Rect2(43,230,346,230),Color(0.025,0.045,0.075,0.98)); draw_rect(Rect2(43,230,346,3),Color("ffc14a"))
	draw_string(f,Vector2(66,266),"НАСТРОЙКИ",HORIZONTAL_ALIGNMENT_LEFT,220,17,Color("fff0d4"))
	var rows=["Фоновый звук · %d"%state.amb,"Эффекты · %d"%state.fx,"Вибрация · %s"%("вкл" if state.vibrate else "выкл")]
	for i in 3:
		var y=288+i*58
		draw_rect(Rect2(61,y,310,45),Color("1b2b3e")); draw_string(f,Vector2(77,y+28),rows[i],HORIZONTAL_ALIGNMENT_LEFT,270,13,Color("d6e0e5"))
	draw_string(f,Vector2(250,455),"FPS %d"%Engine.get_frames_per_second(),HORIZONTAL_ALIGNMENT_LEFT,110,12,Color("55d9de"))