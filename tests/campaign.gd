extends SceneTree
const Yard=preload("res://play.gd")
class TestYard extends Yard:
 func save(): pass
func _initialize(): call_deferred("run")
func run():
 var y=TestYard.new(); root.add_child(y); await process_frame
 y.state.area=0; y.state.planet=0; y.state.prestige=0; y.state.cash=0; y.state.levels=[1,1,1,1]; y.state.removed.clear(); y.state.counts.resize(12); y.state.counts.fill(0); y.state.legacy=false; y.build()
 var fails=[]
 # Shop transactions use the same press paths as the game.
 y.shop=false; y.settings=false; y.state.diamonds=0; y.state.owned=[0]; y.state.skin=0
 y.press(Vector2(170,y.top+21),0)
 if not y.shop: fails.append("shop button did not open shop")
 y.press(Vector2(100,338+76*2),0)
 y.press(Vector2(210,610),0)
 if y.state.diamonds!=0 or y.state.owned.size()!=1 or y.state.skin!=0: fails.append("insufficient diamonds changed shop state")
 y.state.diamonds=51
 for id in range(1,10):
  var col=(id-1)%3; var row=(id-1)/3
  y.press(Vector2(100+116*col,338+76*row),0)
  y.press(Vector2(210,610),0)
  if not id in y.state.owned or y.state.skin!=id: fails.append("skin purchase/equip failed id=%d"%id)
  var balance=y.state.diamonds
  y.press(Vector2(100+116*col,338+76*row),0)
  y.press(Vector2(210,610),0)
  if y.state.diamonds!=balance: fails.append("repeated skin tap charged twice id=%d"%id)
 if y.state.diamonds!=0 or y.state.owned.size()!=10: fails.append("nine skin costs did not total 51 diamonds")
 y.press(Vector2(100,534),0)
 y.press(Vector2(210,610),0)
 if y.state.skin!=0: fails.append("factory skin re-equip failed")
 y.shop=false; y.state.diamonds=17; y.state.owned=[0,1,2,3,4,5,6,7,8,9]; y.state.skin=8
 y.reset_run(false)
 if y.state.diamonds!=17 or y.state.skin!=8 or y.state.owned.size()!=10: fails.append("shop state lost on restart")
 y.state.area=1; y.reset_run(true)
 if y.state.diamonds!=17 or y.state.skin!=8 or y.state.owned.size()!=10: fails.append("shop state lost on prestige")
 y.state.diamonds=0; y.state.owned=[0]; y.state.skin=0
 y.state.diamonds=17; y.state.owned=[0,1,2,3,4,5,6,7,8,9]; y.state.skin=8
 y._normalize_state()
 if y.state.diamonds!=17 or y.state.skin!=8 or y.state.owned.size()!=10: fails.append("shop state lost during normalization")
 y.state.diamonds=0; y.state.owned=[0]; y.state.skin=0; y.state.prestige=0
 # Area 11 is a 20-pile heap. Removing a heavy upper pile exposes its base.
 y.state.area=11; y.state.legacy=false; y.build()
 if y.pieces.size()!=220 or y.covers.size()<1: fails.append("area 11 did not build a covered 20-pile heap")
 else:
  var base=-1; var upper=-1
  for pile in y.covers.keys():
   var top_index=y.covers[pile]
   if y.pieces[top_index].mass>1 and y.visible_piece(top_index):
    base=pile*11; upper=top_index; break
  if base<0: fails.append("area 11 has no heavy cover pair")
  elif not y.visible_piece(upper) or y.visible_piece(base): fails.append("heap cover visibility is incorrect")
  else:
   y.pieces[upper].gone=true
   if not y.visible_piece(base): fails.append("removing heavy cover did not expose heap base")
 y.state.area=0; y.state.prestige=0; y.build()
 if y.pieces.size()<7: fails.append("first area piece count")
 var first=y.pieces[1]; y.hand=first.pos; y.cooldown=0; y.pick(.01)
 if y.cargo.size()!=0 or y.pulling<0: fails.append("hold-time gate")
 y.pick(1.0)
 if y.cargo.is_empty(): fails.append("hold completion")
 y.release(Vector2(100,300))
 if y.state.cash!=0: fails.append("outside release scored")
 seed(214783)
 var heavy_sales=0
 var light_sales=0
 var guard=0
 while y.state.planet==0 and guard<3000:
  guard+=1
  if y.state.counts[y.state.area]==y.area_size(y.state.area):
   y.advance(); continue
  var found=-1
  var blocked_by_need=false
  for i in range(y.pieces.size()-1,-1,-1):
   var q=y.pieces[i]
   if !y.visible_piece(i): continue
   if q.pos.y<y.limit()-10: continue
   if y.need(q)>y.state.levels[0]:
    blocked_by_need=true; continue
   if q.k==16:
    var covered=false
    for j in y.pieces.size():
     if j!=i and !y.pieces[j].gone and y.pieces[j].pile==q.pile:
      covered=true; break
    if covered: continue
   found=i; break
  if found<0:
   var slot=0 if blocked_by_need else 1
   var old=y.state.levels[slot]
   y.press(Vector2(54+slot*108,y.bottom-40),0)
   if y.state.levels[slot]==old:
    fails.append("no accessible piece and slot purchase did not change level"); break
   continue
  var q=y.pieces[found]
  y.hand=q.pos; y.cooldown=0; y.pick(2)
  if y.cargo.is_empty():
   fails.append("accessible piece pickup failed"); break
  var diamonds_before=y.state.diamonds
  var sold_mass=q.mass
  y.release(y.BIN)
  var diamond_delta=y.state.diamonds-diamonds_before
  if sold_mass>1:
   heavy_sales+=1
   if diamond_delta<0 or diamond_delta>1: fails.append("heavy sale diamond award count invalid")
  else:
   light_sales+=1
   if diamond_delta!=0: fails.append("light sale awarded a diamond")
 if heavy_sales<=80 or y.state.diamonds<=0 or y.state.diamonds>=heavy_sales: fails.append("fixed-seed diamond chance distribution out of range")
 if guard>=3000: fails.append("planet progress guard exhausted")
 if y.state.planet<1: fails.append("planet advance not reached")
 if y.state.area!=0 or y.state.counts[0]!=0: fails.append("next planet reset")
 var planet_one_sales=0
 while y.state.counts[0]<y.area_size(0) and planet_one_sales<20:
  var chosen=-1
  for i in range(y.pieces.size()-1,-1,-1):
   var q=y.pieces[i]
   if y.visible_piece(i) and q.pos.y>=y.limit()-10 and y.need(q)<=y.state.levels[0]: chosen=i; break
  if chosen<0:
   fails.append("planet one area blocked before prestige")
   break
  var q=y.pieces[chosen]
  y.hand=q.pos; y.cooldown=0; y.pick(2)
  if y.cargo.is_empty(): fails.append("planet one pickup failed"); break
  y.release(y.BIN); planet_one_sales+=1
 if y.state.counts[0]<y.area_size(0): fails.append("planet one area not cleared")
 y.settings=true
 y.press(Vector2(200,490),0)
 if not y.confirming: fails.append("prestige confirmation not opened")
 y.press(Vector2(300,490),0)
 if y.state.prestige!=1 or y.state.planet!=0 or y.state.area!=0 or y.state.counts[0]!=0: fails.append("confirmed prestige did not reset run")
 # Legacy restart can be opened and cancelled without mutating progress.
 y.state.legacy=true; y.state.cash=99; y.state.levels=[2,3,2,4]; y.state.prestige=1; y.state.amb=3; y.state.fx=4; y.state.vibrate=false
 y.settings=true; y.press(Vector2(200,550),0)
 if not y.restarting: fails.append("restart confirmation did not open on legacy save")
 y.press(Vector2(130,490),0)
 if y.restarting or y.state.cash!=99 or y.state.legacy!=true or y.state.levels!=[2,3,2,4]: fails.append("cancel changed saved run")
 y.press(Vector2(200,550),0)
 y.press(Vector2(300,490),0)
 if y.state.legacy or y.state.cash!=0 or y.state.area!=0 or y.state.planet!=0 or y.state.levels!=[1,1,1,1] or y.state.counts[0]!=0 or y.state.prestige!=1: fails.append("restart did not reset run while preserving prestige")
 if y.pieces.size()!=7: fails.append("restart did not build first bucket area")
 if y.state.amb!=3 or y.state.fx!=4 or y.state.vibrate: fails.append("restart changed audio or vibration settings")
 if fails.is_empty(): print("PASS planet=1 area_cleared=true prestige=%d sales=%d restart=ok"%[y.state.prestige,planet_one_sales])
 else:
  for f in fails: push_error(f)
 # Finish the single-piece unload timers before removing the audio node.
 await create_timer(0.15).timeout
 y.queue_free()
 await process_frame
 # Let the audio thread release queued voices after the fast-forwarded campaign.
 await create_timer(0.25).timeout
 quit(fails.size())
