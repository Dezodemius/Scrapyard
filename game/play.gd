extends Node2D

const ATLAS = preload("res://atlas.png")
const AREAS = ["Проходная","Гаражи","Эстакада","Стоянка","Погрузочная","Депо","Котельная","Ремзона","Ангары","Тупик","Причал","Дальний склад"]
const N = 220
const BASE = Vector2(129,608)
const BIN = Vector2(336,551)
const NAMES = ["Сила","Вылет","Объём","Скорость"]
const INK = Color("091323")
const EDGE = Color("587697")
const METAL = Color("9bb4cc")
const GOLD = Color("ffbe36")
const WHITE = Color("fff0d4")
const FILE = "user://yard.dat"
var sound = preload("res://audio.gd").new()
var state = {area=0,planet=0,prestige=0,levels=[1,1,1,1],cash=0,removed={},counts=[],legacy=false,vibrate=true,amb=2,fx=3}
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
var confirming = false
var restarting = false
var splash = 1.65
var clock = 0.0
var squeak = 0.0
var sparks = []
var collapse = {}
var top = 0.0
var bottom = 768.0
var gain = 0
var sale_values = []
var flash = 0.0
var saved = true
var loaded_backup = false
var fps_log_timer = 0.0

func _ready():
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
	sound.effects = state.fx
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
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		cancel()
		save()

func area_size(a):
	if state.legacy:
		return 220
	return [7,14,22,33,44,55,66,88,110,132,165,220][clampi(a,0,11)]

func price(slot):
	var base = [20,22,16,14][clampi(slot,0,3)]
	return mini(1000000000000000, maxi(1, roundi(base * pow(float(state.levels[slot]), 1.55))))

func capacity():
	return mini(20, 2 + state.levels[2])

func limit():
	return maxf(135.0, 306.0 - 40.0 * float(state.levels[1] - 1))

func need(item):
	if item.k == 16 or item.k < 6:
		return 1
	if state.legacy:
		return 3 if state.area > 2 else 2
	return 1 + state.planet * 2 + int(state.area / 3) + int(item.k >= 11)

func hold_time(item):
	return maxf(0.045, (0.27 + 0.11 * item.mass) / pow(float(state.levels[3]), 0.65))

func can_reset():
	return not state.counts.is_empty() and state.counts[0] >= area_size(0)

func build():
	if state.legacy:
		_legacy_build()
		return
	pieces.clear()
	collapse.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = int(state.planet * 1000003 + state.area * 7919 + 321)
	var piles = area_size(state.area) / (7 if state.area < 2 else 11)
	var first_tutorial = state.area == 0
	for pile in piles:
		var cols = mini(5, piles)
		var row = floori(float(pile) / float(cols))
		var col = pile % cols
		var center = Vector2(216.0 + (float(col) - float(cols - 1) / 2.0) * 72.0, 390.0 - float(row) * 61.0)
		center += Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-5.0, 5.0))
		if state.area < 2:
			center = Vector2(216 if state.area == 0 else (150 if pile == 0 else 282), 355)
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

func visible_piece(i):
	if state.planet == 0 and state.area < 2 and not state.legacy:
		return not pieces[i].gone
	if state.legacy:
		return not pieces[i].gone and (i % 11 < 7 or pieces[i - i % 11].gone)
	return not pieces[i].gone and (i % 11 < 7 or pieces[i - i % 11].gone)

func tell(msg): hint=msg; fade=1.65
func reject(msg):
	if fade<.65 or hint!=msg: sound.play("gear",.62); tell(msg)
func cancel(): finger=-1; cargo.clear(); weight=0; pulling=-1; strain=0

func advance():
	if state.counts[state.area]<area_size(state.area): return false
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
	if earn_prestige: state.prestige+=1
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
	sale_values.clear()
	flash=0
	sparks.clear()
	collapse.clear()
	hand=Vector2(219,466)
	target=hand
	build()
	save()

func press(p,id):
	if splash>0: splash=0
	if finger!=-1: return
	if settings:
		if p.x<48 or p.x>384 or p.y<212 or p.y>654:
			settings=false; confirming=false; restarting=false; return
		if confirming or restarting:
			if Rect2(221,468,143,54).has_point(p):
				reset_run(confirming)
			elif Rect2(65,468,143,54).has_point(p):
				confirming=false; restarting=false
			return
		if p.y>=288 and p.y<462:
			match floori((p.y-288)/58):
				0: state.amb=(state.amb+1)%5; sound.ambient=state.amb
				1: state.fx=(state.fx+1)%5; sound.effects=state.fx
				2: state.vibrate=not state.vibrate
			sound.play("click"); save()
		elif Rect2(68,580,296,48).has_point(p):
			state.cash+=int(state.spent[0])+int(state.spent[1])+int(state.spent[2])+int(state.spent[3])
			state.levels=state.base_levels.duplicate(); state.spent=[0,0,0,0]; settings=false; save()
		elif Rect2(68,526,296,48).has_point(p):
			restarting=true
		elif Rect2(68,468,296,48).has_point(p) and can_reset():
			confirming=true
		else:
			settings=false
		return
	if p.x>=370 and p.y<top+65: settings=true; return
	if p.y>bottom-90:
		var slot=clampi(int(p.x/108),0,3); var lv=state.levels[slot]
		if state.cash<price(slot): reject("Не хватает лома · %d"%(price(slot)-state.cash))
		else:
			var paid=price(slot); state.cash-=paid; state.levels[slot]+=1; state.spent[slot]=int(state.spent[slot])+paid; sound.play("ring",1.3); save()
		return
	if state.counts[state.area]>=area_size(state.area) and Rect2(95,438,242,48).has_point(p): advance(); return
	if p.y<top+119 and (p.x<76 or p.x>356):
		var next=state.area+(-1 if p.x<76 else 1)
		if next>=0 and next<12:
			if next>state.area and state.counts[state.area]<area_size(state.area): reject("Сначала очистите участок")
			else: state.area=next; build(); save()
		return
	finger=id; sound.play("on"); move_hand(p); hand=target; pick(0)

func move_hand(p):
	target=Vector2(clampf(p.x,30,402),clampf(p.y-44,limit(),607))
	if p.y<limit()-5 and state.levels[1]<100: reject("Нужен вылет ур. "+str(state.levels[1]+1))
func over_bin(p): return Rect2(260,494,165,146).has_point(p)

func release(p):
	if cargo.size()>0 and over_bin(p):
		var kinds=[]; gain=0; sale_values.clear()
		for i in cargo:
			var item=pieces[i]; item.gone=true; state.removed[item.id]=true; state.counts[state.area]+=1
			var payout=maxi(1,int(10*item.mass*(state.planet+1)*(state.planet+1)*(1+state.area*.45)*prestige()*(1+.025*(state.levels[0]+state.levels[1]+state.levels[2]+state.levels[3]-4))))
			gain+=payout; sale_values.append(payout); kinds.append(item.k)
			if item.mass>1: collapse[item.pile]=.42; burst(item.pos,9)
		state.cash+=gain; flash=1.05; burst(BIN,5+weight*3); sound.unload(kinds)
		if state.vibrate: Input.vibrate_handheld(12+weight*4,.42)
		fade=0; save()
	elif weight: tell("Отпустите над жёлтым лотком")
	cancel()

func _input(e):
	var id=-2
	if e is InputEventScreenTouch or e is InputEventScreenDrag: id=e.index
	elif not (e is InputEventMouseButton or e is InputEventMouseMotion): return
	var p=to_local(e.position)
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.canceled:
			if id==finger: cancel()
		elif e.pressed: press(p,id)
		elif id==finger: release(p)
	elif id==finger: move_hand(p)

func pick(dt):
	if hand.y>471:
		pulling=-1; strain=0
		return
	if weight>=capacity() or cooldown>0: return
	var best=-1; var score=INF; var blocked=""
	if pulling>=0 and pulling<pieces.size():
		var locked=pieces[pulling]
		if not locked.gone and hand.distance_to(locked.pos)<=minf(92,43+state.levels[0]*2+state.levels[1]*2):
			best=pulling
		else:
			pulling=-1; strain=0
	for i in pieces.size():
		if pulling>=0 or not visible_piece(i) or i in cargo: continue
		var item=pieces[i]; var dist=hand.distance_to(item.pos)
		if item.k==16:
			var pile_blocked=false
			for j in pieces.size():
				if pieces[j].pile==item.pile and pieces[j].k<16 and not pieces[j].gone: pile_blocked=true
			if pile_blocked: continue
		if dist>minf(92,43+state.levels[0]*2+state.levels[1]*2): continue
		if item.pos.y<limit()-10:
			blocked="Нужен вылет ур. "+str(state.levels[1]+1); continue
		if need(item)>state.levels[0]: blocked="Нужна сила ур. "+str(need(item)); continue
		if item.mass+weight>capacity(): continue
		dist+=item.mass*18
		if dist<score: score=dist; best=i
	if best<0:
		pulling=-1
		if blocked and weight==0: reject(blocked)
		return
	var piece=pieces[best]
	if pulling!=best: pulling=best; strain=0; sound.play("gear",.8)
	strain=clampf(strain+dt/hold_time(piece),0,1)
	if strain<1: return
	cargo.append(best); weight+=piece.mass; sound.play("click" if piece.mass==1 else "thud",1.2); burst(piece.pos,3); pulling=-1; strain=0; cooldown=.065

func burst(p,n):
	for j in mini(n,54-sparks.size()): sparks.append([p,Vector2(randf_range(-100,100),randf_range(-146,-36)),randf_range(.15,.43)])

func prestige(): return 1.0+state.prestige*.25

func _process(dt):
	fps_log_timer+=dt
	if fps_log_timer>=5.0 and OS.is_debug_build() and OS.has_feature("android"): fps_log_timer=0; print("Scrapyard FPS ",Engine.get_frames_per_second())
	clock+=dt; flash=maxf(0,flash-dt); fade-=dt; cooldown=maxf(0,cooldown-dt); squeak-=dt; splash=maxf(0,splash-dt)
	if finger!=-1:
		if hand.distance_to(target)>22 and squeak<=0: sound.play("gear",1.12,-26); squeak=.74
		hand=hand.lerp(target,1-exp(-dt*(maxf(14,44-weight*3)))); pick(dt)
	else: hand=hand.lerp(Vector2(219,466),1-exp(-dt*7))
	sound.drive(finger!=-1,float(weight)/capacity())
	for i in range(sparks.size()-1,-1,-1):
		var a=sparks[i]; a[0]+=a[1]*dt; a[1].y+=490*dt; a[2]-=dt
		if a[2]<=0: sparks.remove_at(i)
	for key in collapse.keys():
		collapse[key]-=dt
		if collapse[key]<=0: collapse.erase(key)
	queue_redraw()
