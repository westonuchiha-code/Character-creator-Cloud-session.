import math,random
from PIL import Image,ImageDraw,ImageFont
K=2; W,H=1100,1960
im=Image.new('RGB',(W*K,H*K),(24,30,30)); d=ImageDraw.Draw(im)
F=lambda s,b=True: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s*K)
sc=8.4; ox,oy=550,1190
P=lambda x,y:((ox+x*sc)*K,(oy-y*sc)*K)
rnd=random.Random(7); w=(240,232,205); O=(240,170,90); R=(226,104,92); B=(120,205,235)
def smooth(p,n=14):
  o=[];q=[p[0]]+p+[p[-1]]
  for i in range(1,len(q)-2):
    a,b,c,e=q[i-1:i+3]
    for k in range(n):
      t=k/n; o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-e[j])*t*t+(3*b[j]-a[j]-3*c[j]+e[j])*t**3) for j in(0,1)))
  return o+[p[-1]]
b1=lambda x:21+1.6*math.sin(x/9)+.8*math.sin(x/4)
b2=lambda x:86+1.4*math.sin(x/8+1)
L=-60;Rr=60
def poly(f,top,c): d.polygon([P(x,f(x)) for x in range(L,Rr+1)]+[P(Rr,top),P(L,top)],fill=c)
poly(lambda x:-2,134,(58,72,56)); poly(b1,134,(68,83,62))
for k in range(8):
  t=k/7; x0=6+9*t; c=tuple(round(u+(v-u)*t) for u,v in zip((68,83,62),(80,96,70)))
  d.polygon([P(x0+3*math.sin(y/6),y) for y in range(134,int(b2(14)),-1)]+[P(x,b2(x)) for x in range(int(x0),61)]+[P(60,134)],fill=c)
main=smooth([(0,-6),(1,8),(-5,20),(-7,34),(-6,46),(-5,58),(-2,72),(-7,88),(-6,104),(-2,118),(0,136)])
west=smooth([(-5,58),(-20,61),(-40,58),(-66,60)])
shop=smooth([(-5,58),(6,57),(17,56)]); heal=smooth([(-7,33),(1,33),(8,33)])
hall=smooth([(-6,106),(6,109),(20,111),(30,108)])
pond=smooth([(-7,40),(-18,43),(-24,40)])
h1=smooth([(-3,75),(5,75)]); h2=smooth([(-6,96),(-1,95),(4,95)])
nook=smooth([(-44,59),(-51,52),(-53,44),(-50,36)]); back=smooth([(-7,112),(-20,114),(-46,112),(-50,96),(-48,76),(-46,60)])
def path(l,wd,c,dash=False):
  pts=[P(*p) for p in l]
  if dash:
    for i in range(0,len(pts)-3,6): d.line(pts[i:i+4],fill=c,width=int(wd*sc*K))
    return
  d.line(pts,fill=c,width=int(wd*sc*K))
  for p in pts: r=wd*sc*K/2; d.ellipse([p[0]-r,p[1]-r,p[0]+r,p[1]+r],fill=c)
S=(142,134,118); D=(150,126,92)
path(nook,1.6,D); path(back,1.6,D)
path(main,4,S); path(west,3,D); path(shop,3,S); path(heal,3,S); path(hall,3.4,S); path(pond,2,D); path(h1,2,S); path(h2,2,S)
a=P(-5,58); r=8*sc*K; d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=S)
# pond
pts=[]
for i in range(48):
  t=i*math.pi/24; q=1+.1*math.sin(3*t)+.06*math.cos(5*t); pts.append(P(-34+11*q*math.cos(t),34+8*q*math.sin(t)))
d.polygon(pts,fill=(58,92,104),outline=(150,170,160),width=3*K)
for _ in range(60):
  t=rnd.uniform(2.2,5.6); p=P(-34+11.5*math.cos(t),34+8.6*math.sin(t)); d.line([p,(p[0]+rnd.randint(-2,2)*K,p[1]-9*K)],fill=(130,150,84),width=2*K)
# banks
def bank(f,x0,x1,gaps):
  xs=[x/2 for x in range(x0*2,x1*2+1)]; l=[(x,f(x)) for x in xs if all(abs(x-g)>h for g,h in gaps)]
  for x,y in l:
    p=P(x,y); d.line([p,(p[0]+rnd.uniform(-2,2)*K,p[1]+rnd.uniform(10,15)*K)],fill=(92+rnd.randint(-10,10),70,50),width=5*K)
  for p,q in zip(l,l[1:]):
    if q[0]-p[0]<1: d.line([P(*p),P(*q)],fill=(196,190,130),width=3*K)
bank(b1,L,Rr,[(-5,3.6)]); bank(b2,14,Rr,[])
def pine(x,y,s=1):
  p=P(x,y); r=rnd.uniform(1.7,2.7)*s*sc*K; c=rnd.randint(-6,6); d.ellipse([p[0]-r,p[1]-r,p[0]+r,p[1]+r],fill=(26+c,44+c,37+c),outline=(16,26,24),width=K)
# the wood in the town
for _ in range(190):
  x,y=rnd.uniform(-42,-14),rnd.uniform(69,107)
  if ((x+28)/14)**4+((y-88)/19)**4<1: pine(x,y)
# pines between the buildings
for x,y in [(-16,30),(-17,51),(7,47),(9,44),(34,30),(38,33),(36,45),(41,48),(44,27),(8,66),(27,72),(38,74),(43,70),(46,60),(25,93),(26,97),(49,98),(50,94),(22,8),(27,12),(-22,10),(-28,13),(40,10),(-40,8),(-46,22),(12,14),(-54,24),(-20,64.5)]: pine(x,y)
# what makes the two small trees really close their paths
for y in range(105,131,2):
  if abs(y-113)>2.5: pine(-17+rnd.uniform(-.8,.8),y,.9)
for x in range(-57,-42,2):
  if abs(x+52)>1.6: pine(x,49+rnd.uniform(-.6,.6),.9)
for x,y in((-43,46),(-42,43.5),(-45,27),(-46,24.5),(-47,22.5)): pine(x,y,.9)
# rim, with the three ways out
for y in range(-6,137):
  for s in(-1,1):
    if s<0 and 55<y<65: continue
    for k in range(3): pine(s*(57+k*5+rnd.uniform(0,2)),y+rnd.uniform(-1,1),1.05)
for x in range(-62,63):
  for y,sg in((0,-1),(130,1)):
    if abs(x)<5: continue
    for k in range(2): pine(x,y+sg*k*4+rnd.uniform(-1,1))
def house(x,y,wd,dp,c,door,lit=True,tw=None):
  p,q=P(x-wd/2,y+dp/2),P(x+wd/2,y-dp/2); e=5*K
  d.rectangle([p[0]+e,p[1]+e,q[0]+e,q[1]+e],fill=(20,24,24))
  d.rectangle([*p,*q],fill=c,outline=(18,20,20),width=3*K)
  m=P(x,y+dp/2),P(x,y-dp/2); d.line([(p[0],(p[1]+q[1])/2),(q[0],(p[1]+q[1])/2)],fill=tuple(v-22 for v in c),width=3*K)
  if tw:
    tx,ty,r=tw; a=P(x+tx,y+ty); r*=sc*K; d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=tuple(v+14 for v in c),outline=(18,20,20),width=3*K)
  a=P(*door); s=8*K; d.rectangle([a[0]-s,a[1]-s,a[0]+s,a[1]+s],fill=(255,214,120) if lit else (30,30,34),outline=(18,20,20),width=2*K)
house(16,34,14,11,(150,84,78),(9,33),tw=(4,2.5,4)); house(25,57,14,12,(84,110,138),(18,56),tw=(-3,-4,3))
house(11,76,10,8,(150,122,70),(6,75)); house(9,96,9,8,(112,92,128),(4.6,95),tw=(1.5,2,3))
house(41,108,22,16,(74,72,80),(30,108),False,tw=(7,4,5.5))
def cut(x,y):
  a=P(x,y); r=13*K; d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=(96,150,80),outline=R,width=4*K)
cut(-52,49); cut(-17,113.5)
def arrow(x,f):
  y=f(x); a,b=P(x,y+4),P(x,y-5); d.line([a,b],fill=B,width=5*K); d.polygon([(b[0]-9*K,b[1]-4*K),(b[0]+9*K,b[1]-4*K),(b[0],b[1]+11*K)],fill=B)
arrow(-18,b1); arrow(16,b1); arrow(34,b2)
def man(x,y):
  a=P(x,y); r=8*K; d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=O,outline=(20,20,20),width=2*K)
for x,y in((-2,114),(-9,100),(27,104),(-17,46),(-48,38),(30,43)): man(x,y)
# what blocks the north road
d.line([P(-5,116.5),P(3,116.5)],fill=R,width=7*K)
def tag(x,y,t,c=w):
  a=P(x,y); r=19*K; d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=c,outline=(20,20,20),width=2*K); d.text(a,t,font=F(20),fill=(20,20,20),anchor='mm')
for a in [(6,5,'1'),(18,31,'2'),(27,54,'3'),(43,106,'4',R),(12,72,'5'),(12,92,'5'),(-34,33,'6'),(-28,88,'7'),(6,120,'8',R),(-52,64,'9'),(-47,48,'10',R),(-22,118,'10',R)]: tag(*a)
def txt(x,y,t,s,c=w,b=True,an='lm'): d.text((x*K,y*K),t,font=F(s,b),fill=c,anchor=an)
d.rectangle([0,0,W*K,66*K],fill=(24,30,30)); txt(550,22,'THE SECOND TOWN: A PLAN, NOTHING BUILT',22,an='mm'); txt(550,50,'road north, to the forest',18,b=False,an='mm')
d.rectangle([0,1236*K,W*K,H*K],fill=(24,30,30)); txt(550,1254,'the road you came up, from the first town',18,b=False,an='mm')
rows=[('1','Way in. The healing house is lit ahead of you, the dark hall high behind it.'),
('2','Healing house: your creatures are healed here, free.'),
('3','Shop. First it hands you a parcel for the lab; after that it sells to you.'),
('4','The big hall, up on its bank, shut and unlit. It opens last of all of them.'),
('5','Two homes, with people to talk to.'),
('6','The pond, below the street.'),
('7','A wood left standing in the middle of the town, too thick to walk into.'),
('8','An old man lies across the road north until the parcel is delivered.'),
('9','Road west: open from the start, with tall grass to catch creatures in.'),
('10','Two small trees each close a gap in the pines. Later you can cut them down.')]
for i,(n,t) in enumerate(rows):
  y=1300+i*36; txt(62 if len(n)>1 else 54,y,n,20,R if n in('4','8','10') else w,an='mm'); txt(92,y,t,19,b=False)
y=1300+len(rows)*36+16
for c,t in((R,'Red: closed when you first come.'),(O,'Orange dots: the six people outdoors.'),(B,'Blue arrows: jump down the bank, one way.')):
  d.ellipse([44*K,(y-10)*K,64*K,(y+10)*K],fill=c); txt(92,y,t,19,b=False); y+=34
y+=14
for t in ('How it feels: a town the pines never quite left. They stand between the houses,','so it is dim even by day, the lamps are always lit, and mist lies on the pond.','You climb through it: the way in, the street, then the hall over everything.','About 115 m across and 130 m from the way in to the road north.'):
  txt(40,y,t,19,b=False); y+=32
im.resize((W,H),Image.LANCZOS).crop((0,0,W,int(y)+10)).save('town2.png')
