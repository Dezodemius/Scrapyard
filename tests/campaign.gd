extends SceneTree
const Yard=preload("res://play.gd")
class TestYard extends Yard:
 func save(): pass
func _initialize(): call_deferred("run")
func run():
 var y=TestYard.new(); root.add_child(y); await process_frame
 y.state.area=0; y.state.planet=0; y.state.prestige=0; y.state.cash=0; y.state.levels=[1,1,1,1]; y.state.removed.clear(); y.state.counts.resize(12); y.state.counts.fill(0); y.state.legacy=false; y.build()
 var fails=[]
 if y.pieces.size()<7: fails.append("first area piece count")
 var first=y.pieces[1]; y.hand=first.pos; y.cooldown=0; y.pick(.01)
 if y.cargo.size()!=0 or y.pulling<0: fails.append("hold-time gate")
 y.pick(1.0)
 if y.cargo.is_empty(): fails.append("hold completion")
 y.release(Vector2(100,300))
 if y.state.cash!=0: fails.append("outside release scored")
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
  y.release(y.BIN)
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
 quit(fails.size())
