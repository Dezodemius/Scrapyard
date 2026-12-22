extends SceneTree
# Offline controller regression. Never read or write a player's save.
class TestYard extends "res://play.gd":
	func save(): pass
	func _ready():
		add_child(sound)
		sound.effects=0
		sound.ambient=0
		state.vibrate=false
		state.counts.resize(12)
		state.counts.fill(0)
		_normalize_state()
		layout()
		build()

var fails=[]
var y
func check(ok,what):
	if not ok: fails.append(what)

func _initialize(): call_deferred("run")

func tap(p,pressed=true,id=1):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=y.to_global(p)
	e.pressed=pressed
	y._input(e)

func to_pad(p):
	var r=y.pad().grow(-16)
	return r.position+r.size*((p-Vector2(26,134))/Vector2(380,392)).clamp(Vector2.ZERO,Vector2.ONE)

func touch(p):
	tap(p)
	tap(p,false)

func move_to(p):
	touch(to_pad(p))
	for j in 12: y._process(.08)

func bench_buy(slot):
	var before=y.state.levels[slot]
	touch(y.wrench().get_center())
	y._process(.3)
	touch(Vector2(61+104*slot,y.bottom-y.PANEL_H+84))
	check(y.state.levels[slot]==before,"preview spent money")
	touch(Vector2(205,y.bottom-42))
	check(y.state.levels[slot]==before+1,"purchase %d"%slot)
	touch(Vector2(390,y.bottom-y.PANEL_H+24))
	y._process(.26)

func run():
	y=TestYard.new()
	root.add_child(y)
	await process_frame
	y.set_process(false)
	var initial=y.hand
	touch(y.pieces[0].pos)
	check(y.hand==initial and not y.active,"field captured the thumb")
	tap(to_pad(Vector2(216,348)))
	tap(Vector2(400,y.top+22),true,7)
	check(not y.settings and y.finger==1,"second finger opened a panel")
	tap(Vector2(0,0),false)
	for n in 40: y._process(.08)
	check(y.weight==3 and y.finger==-1,"release lost load")
	var with_load=y.hand
	y._process(1.)
	check(y.hand==with_load and y.state.cash==0,"hand drifted on release")
	move_to(y.BIN)
	check(y.state.cash==30 and y.weight==0,"auto unload")
	move_to(Vector2(216,346))
	for n in 12: y._process(.1)
	move_to(y.BIN)
	check(y.state.counts[0]==6,"bucket should stay until empty")
	move_to(Vector2(216,370))
	for n in 10: y._process(.1)
	move_to(y.BIN)
	check(y.done() and y.state.cash==80 and y.state.diamonds==2,"first yard income")
	check(not y.can_reset(),"prestige too soon")
	bench_buy(2)
	check(y.capacity()==6 and y.state.cash==20,"3 -> 6")
	touch(Vector2(200,348))
	check(y.state.area==1 and not y.done(),"advance")
	move_to(Vector2(150,346))
	for n in 30: y._process(.1)
	check(y.weight==6,"six bolts in one lift")
	touch(y.BIN)
	y._process(1.)
	check(y.state.counts[1]==6,"tap bin shortcut")
	touch(Vector2(397,y.top+20))
	touch(Vector2(180,149))
	check(y.state.left,"left buttons")
	touch(Vector2(180,200))
	check(y.state.quiet and y.sound.effects<=1,"quiet mode")
	touch(Vector2(200,606))
	check(y.state.cash==164 and y.capacity()==3,"refund")
	y.reset_run(false)
	y.state.trained=true
	y.state.diamonds=0
	y.sound.effects=0
	var calls=0
	for world in 3:
		for area in 12:
			var count=0
			while not y.done() and count<360:
				count+=1
				# Deliberately prioritise convenience upgrades.
				for slot in [2,3,1,0]:
					if y.affordable(slot): y.purchase(slot)
				var found=-1
				for i in range(y.pieces.size()-1,-1,-1):
					var item=y.pieces[i]
					if not y.visible_piece(i) or y.need(item)>y.state.levels[0] or y.piece_pos(i).y<y.limit()-10: continue
					if item.k==16 and y.pieces.any(func(q):return q.pile==item.pile and q.k<16 and not q.gone): continue
					found=i
					break
				if found<0:
					check(false,"blocked p=%d a=%d levels=%s cash=%d remaining=%d"%[world,area,y.state.levels,y.state.cash,y.area_size(area)-y.state.counts[area]])
					await finish()
					return
				move_to(y.piece_pos(found))
				for n in 11: y._process(.28)
				check(y.weight>0,"pickup via pad area=%d part=%d"%[area,found])
				move_to(y.BIN)
				calls+=1
				if fails.size()>8: await finish(); return
			check(y.done(),"timeout")
			if area==11:
				touch(Vector2(200,350))
				check(y.album==world and y.can_reset(),"restored view")
				check(y.state.diamonds==100*(world+1),"100 diamonds per planet")
				check(y.generation()==5 and not y.purchase(1),"max level cap")
				touch(Vector2(330,y.bottom-49))
			else: touch(Vector2(210,346))
			check(y.state.area==(area+1)%12,"advance failed")
		print("planet=",world+1,"  diamonds=",y.state.diamonds,"  levels=",y.state.levels,"  trips=",calls)
	check(y.state.planet==3 and y.state.atlas_count==3,"planet history")
	touch(Vector2(91,y.top+23))
	touch(Vector2(165,513))
	check(y.album==1 and y.biome==1,"visit planet")
	touch(Vector2(85,y.bottom-51))
	check(y.album==-1 and y.state.planet==3,"return")
	touch(Vector2(248,y.top+23))
	touch(Vector2(320,477))
	check(y.shop and y.preview_skin==9,"paint menu")
	touch(Vector2(210,610))
	touch(Vector2(210,610))
	check(y.state.skin==9 and y.state.diamonds==150,"skin bought once")
	y.back()
	y.reset_run(true)
	check(y.state.prestige==1 and y.state.skin==9 and y.state.diamonds==150 and y.state.atlas_count==3,"prestige reset")
	y.state.diamonds=0
	y.shop=true
	y.preview_skin=7
	touch(Vector2(210,610))
	check(y.state.skin==9,"insufficient gems")
	y.back()
	y.state.levels=[25,26,12,22]
	y.state.legacy=true
	y.state.counts[0]=1
	y.state.removed[1]=true
	y._normalize_state()
	y.build()
	check(y.pieces.size()==220 and y.pieces[1].gone and y.state.skin==9 and y.state.levels==[5,5,5,5],"legacy save")
	y.settings=true
	touch(Vector2(200,554))
	touch(Vector2(120,489))
	check(y.state.counts[0]==1,"cancel restart")
	touch(Vector2(200,554))
	touch(Vector2(305,491))
	check(y.pieces.size()==7 and y.state.prestige==1 and y.state.left and y.state.quiet,"manual restart")
	finish()

func finish():
	for f in fails: push_error(f)
	if fails.is_empty(): print("PASS: campaign, pad, unlocks, upgrades, legacy, skins and prestige")
	y.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(fails.size())
