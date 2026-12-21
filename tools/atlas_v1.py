from PIL import Image,ImageDraw,ImageFont
import random as r,math
r.seed(42)
R=r.randint
C=r.choice
A=Image.new('RGBA',(1024,1024))
def box(x,y,w,h,c):d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def line(a,b,c,w=1):d.line([a,b],'#'+c,w)
def poly(p,c):d.polygon(p,'#'+c)
def oval(x,y,w,h,c):d.ellipse((x-w,y-h,x+w,y+h),'#'+c)
def glow(x,y,radius):
 for i in range(radius,0,-2):d.ellipse((x-i,y-i,x+i,y+i),(255,145,44,int(16*(1-i/radius))))
ink='080f20';s='243754';b='425c7e';l='829baf';gold='ffaf47'
for v in range(2):
 im=Image.new('RGB',(432,768));d=ImageDraw.Draw(im,'RGBA')
 for i in range(220): box(0,i,432,1,'%02x%02x%02x'%(15+i//5,29+i//4,54+i//3))
 for i in range(60):
  x=R(0,432);y=R(54,130);box(x,y,R(9,43),145,C([s,'162542','192b4a']))
  box(x+3,y-R(3,24),4,30,s)
  for j in range(5):box(x+R(1,6)*3,y+R(1,8)*5,2,3,C(['a27155',b,s]))
 for x in range(0,432,11):
  y=149+int(abs(x-216)*.14)
  box(x,y-38,11,65,ink);box(x+1,y-36,9,55,s);line((x,y-38),(x+11,y-38),l)
  box(x+2,y-35,3,50,'192942')
 box(0,171,432,597,'182740')
 for y in range(175,830,55):
  for x in range(-120,550,116):
   x+=58*((y//55)%2)
   p=[(x,y),(x+57,y-27),(x+114,y),(x+57,y+27)]
   poly(p,C(['22334c','203148','1c2b43','1e304b']))
   line(p[0],p[1],'334560')
 for i in range(4800):
  x=R(0,432);y=R(172,765)
  box(x,y,R(1,7),1,C(['172539','31435c','253851']))
 for i in range(50):
  x=R(0,432);y=R(200,720)
  for j in range(25):box(x+R(-32,32),y+R(-8,8),R(3,20),2,C(['121e33','172439']))
 for x in [71,358]:
  for j in range(580):
   y=R(175,680);a=R(-40,40)
   if R(0,600)>y+abs(a)*5:box(x+a,y,R(2,15),1,C(['a87246','654c44','ffbc67','83604a']))
 for flip in range(2):
  if flip:im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT);d=ImageDraw.Draw(im,'RGBA')
  for x,y in [(19,120),(96,106)]:
   box(x,y-89,6,104,ink);box(x,y-88,2,99,b)
   for k in range(3):
    for i in range(302):
     h=y-71+k*7+int(35*math.sin(i*.012))
     box(x+i,h,2,2,ink)
  for x,y,w,h in [(-45,98,111,135),(-65,211,95,160),(-83,473,100,170)]:
   color=[s,'623c39'][(flip+v)%2]
   poly([(x,y),(x+w,y+26),(x+w,y+h+26),(x,y+h)],ink)
   for i in range(w-4):
    a=y+int(i*.24)
    box(x+i,a+3,1,h-6,[b,color,color,color,color,ink,'182337'][i%7])
    box(x+i,a,1,2,l)
   poly([(x,y),(x+w,y+26),(x+w+34,y+8),(x+34,y-18)],b)
   for i in range(0,w,6):line((x+i,y+i*.24),(x+i+32,y+i*.24-17),s,3)
   box(x+w,y+26,6,h,ink);box(x+w+1,y+27,2,h-4,b)
  box(6,140,51,39,ink)
  for x in range(10,55,12):
   for y in (144,160):box(x,y,10,14,C([gold,'b76336','f89240']))
  for y in range(230,366,14):box(11,y,16,2,'b0774c')
  for x in [10,25]:box(x,226,2,147,'e2974a')
  box(68,109,4,126,ink);box(72,110,1,121,gold)
  box(64,106,28,12,ink);box(67,109,22,6,'fff5ad');glow(78,115,53);glow(32,161,49)
  if flip:im=im.transpose(Image.Transpose.FLIP_LEFT_RIGHT);d=ImageDraw.Draw(im,'RGBA')
 for i in range(53):
  x=R(70,357);y=R(145,180)
  oval(x,y,13,12,ink);oval(x,y-2,11,10,s);oval(x,y,8,7,ink)
 A.paste(im,(432*v,0))
def wheel(x,y,n):
 for a,c in [(0,ink),(2,b),(3,'161e2d'),(6,ink),(7,l),(9,s)]:
  if n>a:oval(x,y,n-a,n-a,c)
 for j in range(6):
  t=j*math.pi/3;line((x,y),(x+math.cos(t)*n*.55,y+math.sin(t)*n*.55),l,2)
 oval(x,y,3,3,ink)
for k in range(16):
 im=Image.new('RGBA',(128,112));d=ImageDraw.Draw(im)
 x,y=64,56
 c=C(['a55838','697f9a','557578','ac7449'])
 if k<6:
  if k%3==0:
   for n,m in [(11,ink),(9,l),(7,b),(4,ink)]:d.regular_polygon((x,y,n),6,rotation=12,fill='#'+m)
  elif k%3==1:
   for i in range(6):
    box(51+i*4,50,5,15,ink);box(52+i*4,51,2,11,l);box(52+i*4,52,2,3,'d9d4bd')
  else:
   box(49,50,30,12,ink);box(50,52,28,7,c);box(50,52,28,2,'ebbc80');box(50,46,7,20,ink);box(51,47,5,16,l)
  im=im.rotate(R(-65,65))
 elif k<8:wheel(x,y,22)
 elif k<11:
  box(35,36,58,43,ink);box(38,39,52,34,c);box(38,39,52,3,l)
  for i in range(42,88,6):box(i,45,4,23,s);box(i,45,1,20,ink)
  im=im.rotate(R(-22,22))
 else:
  oval(64,77,59,12,ink)
  for a,m in [(3,ink),(0,c)]:
   poly([(7-a,54),(35,46-a),(48,25-a),(89,25-a),(112+a,45),(121+a,51),(118+a,73+a),(8-a,76+a)],m)
  poly([(40,46),(50,28),(68,28),(67,45)],ink);poly([(72,28),(87,28),(104,45),(71,45)],ink)
  line((48,25),(89,25),l,3);line((10,55),(116,48),l,2);line((69,48),(70,71),s)
  box(11,58,10,5,'ffd892');box(110,53,8,4,'ef6932')
  for i in range(80):box(R(12,115),R(55,70),R(1,4),2,C([s,'754537',c]))
  wheel(34,74,15);wheel(95,71,15)
  im=im.rotate(R(-14,14))
 A.paste(im,(128*(k%8),768+k//8*112))
A.save('atlas.png')
