extends Node2D

const ATLAS = preload("res://atlas.png")
const AREAS = ["Проходная","Гаражи","Эстакада","Стоянка","Погрузочная","Депо","Котельная","Ремзона","Ангары","Тупик","Причал","Дальний склад"]
const N = 220
const BASE = Vector2(66,531)
const BIN = Vector2(342,513)
const NAMES = ["Сила","Вылет","Объём","Скорость"]
const SKIN_COST = [0,8,10,12,25,30,40,65,90,150]
const PRICES = [[140,600,2600,8200], [120,560,2700,9000], [60,440,2000,7800], [100,500,2400,8000]]
const CAP = [3,6,10,15,22]
const REACH = [300,265,229,192,134]
const SPEED = [0.34,0.22,0.15,0.105,0.065]
const MK = ["I","II","III","IV","V"]
const DOCK = Rect2(268,445,152,119)
const PARK = Vector2(214,271)
const PANEL_H = 263
const WORLDS = ["Ливень","Иней","Охра","Каскад","Янтарь","Туман","Риф","Базальт","Полюс"]
const INK = Color("091323")
const EDGE = Color("587697")
const METAL = Color("9bb4cc")
const WHITE = Color("fff0d4")
const FILE = "user://yard.dat"
var sound = preload("res://audio.gd").new()
var state = {area=0,planet=0,prestige=0,levels=[1,1,1,1],cash=0,removed={},counts=[],legacy=false,vibrate=true,amb=2,fx=3}
var pieces = []
var hand = PARK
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
var confirming = false
var restarting = false
var workshop = false
var selected = 2
var slide = 0.0
var installed = 0.0
var active = false
var album = -1
var panorama = 0.0
var visit_time = 0.0
var transit = 0.0
var map_open = false
var index_page = 0
var world_seed = 0
var view_planet = 0
var biome = 0
var sky_shift = 0.0
var last_reject = ""
var help_timer = 0.0
var landing = []
var gems_earned = 0
var assist = -1
var clock = 0.0
var sparks = []
var collapse = {}
var top = 0.0
var bottom = 768.0
var gain = 0
var flash = 0.0
var saved = true
var loaded_backup = false
var shop = false
var preview_skin = 0
var gem_flights = []


func _ready():
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	add_child(sound)
	state.counts.resize(12)
	state.counts.fill(0)
	for path in [FILE,FILE+".bak"]:
		if FileAccess.file_exists(path):
			var f = FileAccess.open(path,FileAccess.READ)
			if f:
				var length=f.get_length()
				if length<8 or length>16*1024*1024:
					f.close()
					continue
				var stored_length=f.get_32()
				if stored_length!=length-4:
					f.close()
					continue
				f.seek(0)
				var data=f.get_var()
				f.close()
				if data is Dictionary and data.has("counts") and data.counts.size()==12:
					state=data
					loaded_backup=path==FILE+".bak"
					break
	_normalize_state()
	sound.ambient = state.amb
	set_volume()
	layout()
	get_viewport().size_changed.connect(layout)
	build()

func _normalize_state():
	state.planet = maxi(0,int(state.get("planet",0)))
	state.prestige = maxi(0,int(state.get("prestige",0)))
	state.legacy = bool(state.get("legacy",true))
	if not state.has("levels") or state.levels.size()<4:
		var old=state.get("levels",[1,1,1])
		state.levels=[old[0],old[1],old[2],1]
	state.area=clampi(int(state.get("area",0)),0,11)
	state.cash=maxi(0,int(state.get("cash",0)))
	if not state.has("removed"): state.removed={}
	if not state.has("spent"): state.spent=[0,0,0,0]
	if not state.has("base_levels"): state.base_levels=state.levels.duplicate()
	state.diamonds=maxi(0,int(state.get("diamonds",0)))
	if not state.has("owned"): state.owned=[0]
	if not 0 in state.owned: state.owned.append(0)
	state.skin=clampi(int(state.get("skin",0)),0,9)
	if not state.skin in state.owned: state.skin=0

	# v1.2 used uncapped levels and one layout for the first world. Keep
	# already removed piece IDs, owned cosmetics, exact cash and reset refunds.
	for key in ["levels","base_levels","spent"]:
		if state[key].size()<4: state[key]=[0,0,0,0] if key=="spent" else [1,1,1,1]
		for i in 4:
			state[key][i]=maxi(0,int(state[key][i])) if key=="spent" else clampi(int(state[key][i]),1,5)
	for pair in [["quiet",false],["left",false],["trained",state.removed.size()>0],["amb",2],["fx",3],["vibrate",true],["atlas_count",state.planet]]:
		if not state.has(pair[0]): state[pair[0]]=pair[1]
	state.atlas_count=maxi(int(state.atlas_count),state.planet+int(state.counts[11]>=area_size(11)))
	state.format=2

func set_volume():
	sound.ambient=state.amb
	sound.effects=mini(1,state.fx) if state.quiet else state.fx

func layout():
	var size = get_viewport_rect().size
	var safe = Rect2(Vector2.ZERO,size)
	if OS.has_feature("android"):
		var ratio = size / Vector2(DisplayServer.screen_get_size())
		var rect = DisplayServer.get_display_safe_area()
		safe = Rect2(Vector2(rect.position)*ratio,Vector2(rect.size)*ratio)
		safe.position.y = maxf(safe.position.y,32)
		safe.size.y = minf(safe.size.y,size.y-safe.position.y-24)
	scale = Vector2.ONE*minf(safe.size.x/432,safe.size.y/768)
	position = safe.get_center()-Vector2(216,384)*scale
	top = (safe.position.y-position.y)/scale.y
	bottom = 768-top

func save():
	if not is_node_ready(): return
	saved = false
	var f = FileAccess.open(FILE+".tmp",FileAccess.WRITE)
	if not f: return
	f.store_var(state)
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	if not ok: return
	var dir = DirAccess.open("user://")
	if not loaded_backup and dir.file_exists("yard.dat") and dir.rename("yard.dat","yard.dat.bak")!=OK: return
	saved = dir.rename("yard.dat.tmp","yard.dat")==OK
	if saved: loaded_backup=false

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		finger=-1
		target=hand
		save()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if what==NOTIFICATION_WM_GO_BACK_REQUEST and back(): return
		save()
		get_tree().quit()

func area_size(a):
	if state.legacy:
		return 220
	return [7,14,22,33,44,55,66,88,110,132,165,220][clampi(a,0,11)]

func price(slot):
	var lv=state.levels[slot]
	return PRICES[slot][lv-1] if lv<5 else 0

func generation():
	return state.levels.min()

func unlocked(lv):
	return state.planet>0 or lv<2 or state.counts[(lv-1)*3-1]>=area_size((lv-1)*3-1)

func requirement(slot):
	var lv=state.levels[slot]
	if not unlocked(lv): return "После участка %02d"%((lv-1)*3)
	if lv>=2 and generation()<lv: return "Сначала все модули до "+str(lv)
	if lv==4 and slot!=0 and state.levels[0]<5: return "Сначала сила до 5"
	if lv==4 and slot>=2 and state.levels[1]<5: return "Сначала вылет до 5"
	return ""

func affordable(slot):
	return price(slot)>0 and requirement(slot).is_empty() and state.cash>=price(slot)

func capacity():
	return CAP[state.levels[2]-1]

func limit():
	return float(REACH[state.levels[1]-1])

func need(item):
	if item.k==16 or item.k<6: return 1
	if state.legacy: return 2 if state.area<3 else 3
	# The same class of scrap can be reinforced on more distant planets.
	var minimum=2 if item.k<11 or state.area<4 else 3
	var phase=1+state.area/3+int(state.area==11 and item.k>=11)
	return mini(5,maxi(minimum,phase)+mini(2,state.planet))

func hold_time(item):
	return SPEED[state.levels[3]-1]+.055*(item.mass-1)

func can_reset():
	return state.planet>0 or state.counts[11]>=area_size(11)

func scene_name(p):
	return WORLDS[p%WORLDS.size()]+(" %d"%(p+1) if p>=WORLDS.size() else "")

func world_type(p):
	return p%3 if p<3 else (((p+1)*1000003+41)*7+p/3)%3

func set_scenery(p):
	view_planet=p
	world_seed=(p+1)*1000003+41
	biome=world_type(p)
	sound.environment=biome
	sky_shift=fposmod(0.15+float(world_seed%61)*.011+(state.area if album<0 else 11)*.318,1)

func done():
	return state.counts[state.area]>=area_size(state.area)

func inspect_world(p):
	album=p
	visit_time=0
	transit=0
	map_open=false
	settings=false
	workshop=false
	set_scenery(p)
	finger=-1

func close_album():
	album=-1
	set_scenery(state.planet)
	panorama=0
	visit_time=0

func build():
	cancel()
	hand=PARK
	target=hand
	active=false
	assist=-1
	landing.clear()
	set_scenery(state.planet)
	if state.legacy:
		_legacy_build()
		return
	pieces.clear()
	collapse.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = int(state.planet * 1000003 + state.area * 7919 + 321)
	var piles = area_size(state.area) / (7 if state.area < 2 else 11)
	for pile in piles:
		var cols = mini(5, piles)
		var row = floori(float(pile) / float(cols))
		var col = pile % cols
		var center = Vector2(216.0 + (float(col) - float(cols - 1) / 2.0) * 72.0, 390.0 - float(row) * 61.0)
		center += Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-5.0, 5.0))
		if state.area < 2:
			center = Vector2(216 if state.area == 0 else (150 if pile == 0 else 282), 370)
		var count = 7 if state.area < 2 else 11
		var heavy = 16 if state.area < 2 else rng.randi_range(6, 15)
		for j in count:
			var id = state.area * N + pieces.size()
			var k = heavy if j == 0 else rng.randi_range(0, 5)
			var mass = 2 if k == 16 else (3 if k >= 11 else (2 if k >= 6 else 1))
			var offset = Vector2.ZERO if j == 0 else Vector2(cos(float(j) * PI / 3.0) * 26.0, sin(float(j) * PI / 3.0) * 13.0 - 24.0)
			if j > 0:
				offset = offset.rotated(rng.randf_range(-0.2, 0.2))
				if state.area >= 2:
					offset = Vector2.RIGHT.rotated(j * 2.4) * rng.randf_range(14, 32)
			pieces.append({id=id,pile=pile,k=k,mass=mass,pos=center+offset,gone=state.removed.has(id)})
	arrange_heap()

func _legacy_build():
	pieces.clear()
	collapse.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = state.area + 321
	for pile in 20:
		var center = Vector2(69 + pile % 5 * 74, 210 + floori(pile / 5.0) * 62) + Vector2(rng.randi_range(-6, 6), rng.randi_range(-6, 6))
		var heavy = rng.randi_range(6, 10) if (pile + state.area) % 3 else rng.randi_range(11, 15)
		for j in 11:
			var id = state.area * N + pieces.size()
			var offset = Vector2.ZERO if j == 0 else Vector2.RIGHT.rotated(j * 2.4) * rng.randf_range(14, 32)
			var k = heavy if j == 0 else rng.randi_range(0, 5)
			pieces.append({id=id,pile=pile,pos=center+offset,k=k,mass=3 if k >= 11 else (2 if k >= 6 else 1),gone=state.removed.has(id)})
	arrange_heap()

var covers = {}
func arrange_heap():
	covers.clear()
	if state.area<2 and not state.legacy: return
	var rows={2:[1,1],3:[2,1],4:[3,1],5:[3,2],6:[3,2,1],8:[4,3,1],10:[4,3,2,1],12:[5,4,2,1],15:[5,4,3,2,1],20:[6,5,4,3,2]}[pieces.size()/11]
	var rng=RandomNumberGenerator.new()
	rng.seed=state.planet*1000003+state.area*7919+3214
	var lower=[]
	var pile=0
	for row in rows.size():
		var current=[]
		var drift=rng.randf_range(-28,28)
		for col in rows[row]:
			var x=216+drift+(col-(rows[row]-1)*.5)*minf(77,300.0/maxi(1,rows[row]-1))+rng.randf_range(-13,13)
			var center=Vector2(clampf(x,64,368),390-row*42+rng.randf_range(-11,11))
			if state.legacy: center.y=399-row*20+rng.randf_range(-3,3)
			var shift=center-pieces[pile*11].pos
			for j in 11:
				var item=pieces[pile*11+j]
				item.pos+=shift
				if not state.legacy:
					# Never bury a required upgrade behind the pile that pays for it.
					if state.area==11 and row==rows.size()-1:
						item.pos.y-=36
					item.pos.y=maxf(item.pos.y,143.0 if state.area==11 else [292,257,221,184][state.area/3])
			current.append(pile)
			pile+=1
		for base in lower:
			var best=INF
			for upper in current:
				var distance=absf(pieces[base*11].pos.x-pieces[upper*11].pos.x)
				if distance<best:
					covers[base]=upper*11
					best=distance
		lower=current

func exposed(i):
	var pile=pieces[i].pile
	return not covers.has(pile) or pieces[covers[pile]].gone

func surface_piece(i):
	return not pieces[i].gone and ((state.area<2 and not state.legacy) or i%11<7 or pieces[i-i%11].gone)

func visible_piece(i):
	return surface_piece(i) and exposed(i)

func tell(msg): hint=msg; fade=1.65
func cancel(): finger=-1; cargo.clear(); weight=0; pulling=-1; strain=0

func advance():
	if state.counts[state.area]<area_size(state.area): return false
	close_album()
	if state.area<11:
		state.area+=1
	else:
		state.planet+=1
		state.area=0
		state.counts.fill(0)
		state.removed={}
		state.legacy=false
	build(); save(); return true

func reset_run(earn_prestige: bool):
	if earn_prestige and can_reset(): state.prestige+=1
	state.area=0
	state.planet=0
	state.cash=0
	state.levels=[1,1,1,1]
	state.base_levels=[1,1,1,1]
	state.spent=[0,0,0,0]
	state.removed={}
	state.counts.fill(0)
	state.legacy=false
	confirming=false
	restarting=false
	settings=false
	cancel()
	hint=""
	fade=0
	gain=0
	gem_flights.clear()
	flash=0
	sparks.clear()
	collapse.clear()
	hand=PARK
	target=hand
	build()
	save()

func back():
	if confirming or restarting: confirming=false; restarting=false
	elif shop: shop=false
	elif settings: settings=false
	elif workshop: workshop=false
	elif map_open: map_open=false
	elif album>=0: close_album()
	else: return false
	return true

func console_top():
	return bottom-clampf((bottom-top)*.227,166,222)

func pad():
	return Rect2(97 if state.left else 38,console_top()+17,297,bottom-console_top()-34)

func wrench():
	return Rect2(10 if state.left else 347,console_top()+18,75,(bottom-console_top()-44)*.55)

func stick_xy():
	return (hand-Vector2(26,134))/Vector2(380,392)

func steer(p):
	var travel=pad().grow(-16)
	var pos=(p-travel.position)/travel.size
	target=Vector2(clampf(26+380*pos.x,26,406),clampf(134+392*pos.y,limit(),526))
	if p.y<travel.position.y and state.levels[1]<5:
		assist=1
		tell("Увеличьте вылет в мастерской")
	if DOCK.has_point(target): target=BIN-Vector2(0,22)
	active=true
	help_timer=0

func preview_level(slot):
	return mini(5,state.levels[slot]+int(workshop and slot==selected and installed<=0))

func purchase(slot):
	if not affordable(slot): return false
	var paid=price(slot)
	var old=generation()
	state.cash-=paid
	state.spent[slot]+=paid
	state.levels[slot]+=1
	installed=1.1
	sound.play("gear",.75)
	sound.play("ring",1.21)
	burst(Vector2(214,275),18)
	if state.vibrate and not state.quiet: Input.vibrate_handheld(28,.45)
	if generation()>old: tell("Новая серия   MK "+MK[generation()-1])
	save()
	return true

func open_workshop():
	workshop=true
	active=false
	pulling=-1
	strain=0
	target=hand
	installed=0
	if assist>=0 and state.levels[assist]<5 and not requirement(assist): selected=assist
	elif not affordable(selected):
		for i in [2,3,0,1]:
			if affordable(i): selected=i; break
	assist=-1
	fade=0
	sound.play("gear",.84)

func press(p,id):
	if finger!=-1: return
	if album>=0:
		if visit_time>7:
			visit_time=0
			return
		if p.y>bottom-92:
			if p.x>=211 and state.area==11 and done() and album==state.planet:
				advance()
			else: close_album()
		else: visit_time=0
		return
	if map_open:
		if not Rect2(32,121,368,520).has_point(p) or p.y<181: map_open=false
		elif p.y<389:
			var a=int((p.x-36)/90)+4*int((p.y-181)/69)
			if a>=0 and a<12 and (a==0 or state.counts[a-1]>=area_size(a-1)):
				if state.area!=a: state.area=a; build(); save()
				map_open=false
		elif p.y>=435 and p.y<591:
			var num=index_page*3+int((p.y-435)/52)
			if num<state.atlas_count: inspect_world(num)
		elif p.y>=591:
			index_page=clampi(index_page+(-1 if p.x<216 else 1),0,maxi(0,(state.atlas_count-1)/3))
		return
	if shop:
		if not Rect2(24,108,384,555).has_point(p) or (p.x>347 and p.y<168):
			shop=false; save(); return
		if Rect2(42,300,348,228).has_point(p):
			var column=clampi(int((p.x-42)/116),0,2)
			var row=clampi(int((p.y-300)/76),0,2)
			preview_skin=1+row*3+column
			return
		if Rect2(42,534,348,40).has_point(p): preview_skin=0; return
		if Rect2(75,587,282,52).has_point(p):
			if preview_skin in state.owned:
				state.skin=preview_skin; save()
			elif state.diamonds>=SKIN_COST[preview_skin]:
				state.diamonds-=SKIN_COST[preview_skin]
				state.owned.append(preview_skin); state.skin=preview_skin; save()
			return
		return
	if settings:
		if p.x<48 or p.x>384 or p.y<120 or p.y>693:
			settings=false; confirming=false; restarting=false; return
		if confirming or restarting:
			if Rect2(221,468,143,54).has_point(p):
				reset_run(confirming)
			elif Rect2(65,468,143,54).has_point(p):
				confirming=false; restarting=false
			return
		if Rect2(68,126,296,45).has_point(p):
			state.left=not state.left; save()
		elif Rect2(68,178,296,45).has_point(p):
			state.quiet=not state.quiet; set_volume(); save()
		elif p.y>=288 and p.y<462:
			match floori((p.y-288)/58):
				0: state.amb=(state.amb+1)%5; sound.ambient=state.amb
				1: state.fx=(state.fx+1)%5; sound.effects=state.fx
				2: state.vibrate=not state.vibrate
			set_volume(); sound.play("click"); save()
		elif Rect2(68,580,296,48).has_point(p):
			state.cash+=int(state.spent[0])+int(state.spent[1])+int(state.spent[2])+int(state.spent[3])
			cancel(); active=false; hand=PARK; target=hand; state.levels=state.base_levels.duplicate(); state.spent=[0,0,0,0]; settings=false; save()
		elif Rect2(68,526,296,48).has_point(p):
			restarting=true
		elif Rect2(68,468,296,48).has_point(p) and can_reset():
			confirming=true
		else:
			settings=false
		return
	if workshop:
		var local=p-Vector2(0,bottom-PANEL_H)
		if local.y<0 or (local.y<51 and local.x>=364):
			workshop=false
			sound.play("gear",1.1)
		elif local.y>=50 and local.y<135:
			selected=clampi(int((local.x-8)/104),0,3)
			installed=0
			sound.play("click")
		elif Rect2(16,194,400,58).has_point(local) and slide>.8 and installed<=0:
			purchase(selected)
		return
	if p.y<=top+52:
		if p.x>=375: settings=true
		elif p.x>=299: open_workshop()
		elif p.x>=216: shop=true; preview_skin=state.skin
		else: map_open=true; index_page=maxi(0,(state.atlas_count-1)/3)
		return
	if done() and Rect2(80,318,272,68).has_point(p):
		if state.area==11: inspect_world(state.planet)
		else: advance()
		return
	if p.y>=console_top():
		if pad().grow(7).has_point(p):
			finger=id
			sound.play("on")
			steer(p)
		elif p.x>342 and not state.left or p.x<90 and state.left:
			if p.y<wrench().end.y+6: open_workshop()
			else:
				state.quiet=not state.quiet; set_volume(); save()
				tell("Тихая смена" if state.quiet else "Обычный звук")
		return
	if weight>0 and DOCK.has_point(p):
		target=BIN-Vector2(0,22); active=true
	elif not done(): tell("Двигайте рычаг на пульте")

func over_bin(p):
	return DOCK.has_point(p)

func sale_price(item):
	return maxi(1,int(10*item.mass*(state.planet+1)*(1+state.area*.45)*prestige()))

func sell():
	if cargo.is_empty() or not over_bin(hand): return
	var kinds=[]
	gain=0
	gems_earned=0
	for i in cargo:
		var item=pieces[i]
		item.gone=true
		state.removed[item.id]=true
		state.counts[state.area]+=1
		if item.mass>1:
			gems_earned+=1
			collapse[item.pile]=.42
			burst(item.pos,9)
		var payout=sale_price(item)
		gain+=payout
		kinds.append(item.k)
		if landing.size()<12: landing.append([i,hand+Vector2(randf_range(-31,31),18),.32])
	if done():
		gems_earned+=1
		if state.area==11: state.atlas_count=maxi(state.atlas_count,state.planet+1)
	if gems_earned:
		state.diamonds+=gems_earned
		gem_flights.append([BIN,0.0])
		sound.play("ring",1.25)
	state.trained=true
	state.cash+=gain
	flash=1.05
	burst(BIN,5+mini(16,weight*3))
	sound.unload(kinds)
	if state.vibrate and not state.quiet: Input.vibrate_handheld(12+weight*3,.42)
	fade=0
	cargo.clear()
	weight=0
	pulling=-1
	strain=0
	active=false
	save()

func _input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if not back(): settings=true
		return
	var id=-2
	if e is InputEventScreenTouch or e is InputEventScreenDrag: id=e.index
	elif not (e is InputEventMouseButton or e is InputEventMouseMotion): return
	var p=to_local(e.position)
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.canceled:
			if id==finger: finger=-1; target=hand
		elif e.pressed: press(p,id)
		elif id==finger: finger=-1
	elif id==finger: steer(p)

func piece_pos(i):
	var item=pieces[i]
	var p=item.pos
	if (state.legacy or state.area>=2) and item.mass==1 and pieces[i-i%11].gone:
		var fall = 1.0-collapse.get(item.pile,0.0)/.42
		p.y+=minf(19,427-p.y)*fall*fall
	return p

func pick(dt):
	if hand.y>=445 or weight>=capacity() or cooldown>0:
		pulling=-1; strain=0
		return
	var best=-1
	var score=INF
	var blocked=-1
	var radius=48+state.levels[0]*3+generation()*2
	if pulling>=0 and hand.distance_to(piece_pos(pulling))<radius+9:
		best=pulling
	else:
		pulling=-1
		strain=0
		for i in pieces.size():
			if not visible_piece(i) or i in cargo: continue
			var item=pieces[i]
			var dist=hand.distance_to(piece_pos(i))
			if dist>radius: continue
			if item.k==16:
				var full=false
				for j in pieces.size():
					if pieces[j].pile==item.pile and pieces[j].k<16 and not pieces[j].gone: full=true; break
				if full: continue
			if piece_pos(i).y<limit()-10:
				blocked=1; continue
			if need(item)>state.levels[0]:
				blocked=0; continue
			if item.mass+weight>capacity(): continue
			dist+=item.mass*14
			if dist<score: score=dist; best=i
	if best<0:
		if blocked!=-1 and weight==0:
			assist=blocked
			if last_reject!=str(blocked) or fade< -3:
				tell("Увеличьте вылет" if blocked==1 else "Усильте магнит в мастерской")
				last_reject=str(blocked)
		return
	last_reject=""
	var piece=pieces[best]
	if pulling!=best:
		pulling=best
		strain=0
		sound.play("gear",.8,-24)
	strain=clampf(strain+dt/hold_time(piece),0,1)
	if strain<1: return
	cargo.append(best)
	weight+=piece.mass
	sound.play("click" if piece.mass==1 else "thud",1.17)
	burst(piece.pos,3)
	pulling=-1
	strain=0
	cooldown=.055

func burst(p,n):
	for j in mini(n,54-sparks.size()): sparks.append([p,Vector2(randf_range(-100,100),randf_range(-146,-36)),randf_range(.15,.43)])

func prestige(): return 1.0+state.prestige*.25

func _process(dt):
	clock+=dt
	flash=maxf(0,flash-dt)
	fade-=dt
	help_timer+=dt
	cooldown=maxf(0,cooldown-dt)
	installed=maxf(0,installed-dt)
	slide=move_toward(slide,1.0 if workshop else 0.0,dt*5.6)
	if album>=0:
		panorama=move_toward(panorama,1,dt*.58)
		visit_time+=dt
		transit+=dt
	var driving=false
	if not (shop or settings or workshop or map_open or album>=0):
		driving=hand.distance_to(target)>1
		hand=hand.move_toward(target,dt*(565+25*state.levels[3]-minf(weight*5,85)))
		if over_bin(hand) and DOCK.has_point(target): sell()
		elif active and hand.distance_to(target)<28: pick(dt)
		elif pulling>=0:
			pulling=-1
			strain=0
	sound.drive(driving,float(weight)/capacity())
	for i in range(landing.size()-1,-1,-1):
		landing[i][2]-=dt
		if landing[i][2]<=0: landing.remove_at(i)
	for i in range(sparks.size()-1,-1,-1):
		var a=sparks[i]; a[0]+=a[1]*dt; a[1].y+=490*dt; a[2]-=dt
		if a[2]<=0: sparks.remove_at(i)
	for key in collapse.keys():
		collapse[key]-=dt
		if collapse[key]<=0: collapse.erase(key)
	for i in range(gem_flights.size()-1,-1,-1):
		gem_flights[i][1]+=dt
		if gem_flights[i][1]>=1.25: gem_flights.remove_at(i)
	queue_redraw()
