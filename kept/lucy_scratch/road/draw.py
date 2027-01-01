import math,random
from PIL import Image,ImageDraw,ImageFont
K=2; W,H=1100,1900
im=Image.new('RGB',(W*K,H*K),(24,30,30)); d=ImageDraw.Draw(im)
F=lambda s,b=True: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s*K)
sc=7.6; ox,oy=550,1500
P=lambda x,y:((ox+x*sc)*K,(oy-y*sc)*K)
rnd=random.Random(4)
edge=lambda y:40+4*math.sin(y/17)+2*math.sin(y/6)
def smooth(p,n=14):
  o=[]
  q=[p[0]]+p+[p[-1]]
  for i in range(1,len(q)-2):
    a,b,c,e=q[i-1:i+3]
    for k in range(n):
      t=k/n
      o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-e[j])*t*t+(3*b[j]-a[j]-3*c[j]+e[j])*t**3) for j in(0,1)))
  return o+[p[-1]]
bank=[34,70,104,138,168]; ramp=[-26,29,-22,26,14]
by=lambda i,x:bank[i]+2.4*math.sin(x/11+i*2)+1.2*math.sin(x/5+i)
# shelves, lighter as they climb
for y in range(0,192):
  n=sum(y>b for b in bank); c=(52+n*7,66+n*7,50+n*5)
  e=edge(y); d.polygon([P(-e,y),P(e,y),P(e,y+1.2),P(-e,y+1.2)],fill=c)
for i in range(5):
  xs=[x/2 for x in range(-96,97)]
  up=[(x,by(i,x)) for x in xs if abs(x)<edge(by(i,x))]
  n=i+1; d.polygon([P(*p) for p in up]+[P(x,y+6) for x,y in reversed(up)],fill=(52+n*7,66+n*7,50+n*5))
def grass(x0,x1,y0,y1,hi):
  for _ in range(int((x1-x0)*(y1-y0)*1.0)):
    x,y=rnd.uniform(x0,x1),rnd.uniform(y0,y1)
    if (abs((x-(x0+x1)/2)/(x1-x0)*2)**4+abs((y-(y0+y1)/2)/(y1-y0)*2)**4)>1 or abs(x)>edge(y)-1: continue
    if near(x,y): continue
    a=P(x,y); h=(7 if hi else 4.5)*K; c=(118,142,72) if hi else (100,126,70)
    c=tuple(v+rnd.randint(-12,12) for v in c)
    for s in(-3,0,3): d.line([a,(a[0]+s*K,a[1]-h)],fill=c,width=K+1)
main=smooth([(0,-4),(1,8),(-10,18),(-24,26),(-26,38),(-16,48),(4,52),(20,57),(29,66),(29,76),(16,85),(-6,88),(-20,95),(-22,108),(-15,117),(2,122),(20,130),(26,143)])
long_=smooth([(26,143),(14,146),(-10,146),(-28,148),(-32,155),(-24,161),(-6,161),(8,163),(14,172)])
short=smooth([(26,143),(31,152),(24,162),(14,172)])
top=smooth([(14,172),(12,180),(2,186),(0,196)])
clear=[main[:210],long_,top]
def near(x,y):
  if any((x-a)**2+(y-b)**2<7 for l in clear for a,b in l): return True
  return False
clear=[l for l in clear]
def path(l,w,c,dash=False):
  pts=[P(*p) for p in l]
  if dash:
    for i in range(0,len(pts)-3,6): d.line(pts[i:i+4],fill=c,width=int(w*sc*K),joint='curve')
  else:
    d.line(pts,fill=c,width=int(w*sc*K),joint='curve')
    for p in pts: r=w*sc*K/2; d.ellipse([p[0]-r,p[1]-r,p[0]+r,p[1]+r],fill=c)
path(main,2.8,(150,126,92)); path(long_,2.8,(150,126,92)); path(top,2.8,(150,126,92))
# grass: beside the way, and right across it on shelf 4 and the short way
grass(6,36,8,29,0); grass(-38,-14,2,14,0)
grass(-6,22,58,66,0); grass(-12,20,40,47,0)
grass(-14,26,91,100,0)
clear=[]
grass(-60,60,111,126,1)
clear=[long_,main]
grass(12,60,143,166,1); grass(-22,10,149,158,1); path(short,1.4,(176,170,96),True)
# banks
for i in range(5):
  xs=[x/2 for x in range(-96,97)]
  l=[(x,by(i,x)) for x in xs if abs(x)<edge(by(i,x)) and abs(x-ramp[i])>3.4]
  for (x,y) in l: 
    a=P(x,y); d.line([a,(a[0]+rnd.uniform(-2,2)*K,a[1]+rnd.uniform(11,17)*K)],fill=(92+rnd.randint(-10,10),70,50),width=5*K)
  for a,b in zip(l,l[1:]):
    if b[0]-a[0]<1: d.line([P(*a),P(*b)],fill=(196,190,130),width=3*K)
# woods
for y in range(-3,193):
  for s in(-1,1):
    for k in range(3):
      x=s*(edge(y)+rnd.uniform(0,3)+k*6); r=rnd.uniform(2,3.6)*sc*K/1.3
      a=P(x,y+rnd.uniform(-1,1)); c=rnd.randint(-6,6)
      d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=(26+c,42+c,36+c),outline=(16,26,24),width=K)
# jump-down arrows
def arrow(x,i):
  y=by(i,x); a,b=P(x,y+4),P(x,y-5)
  d.line([a,b],fill=(120,205,235),width=5*K); d.polygon([(b[0]-9*K,b[1]-4*K),(b[0]+9*K,b[1]-4*K),(b[0],b[1]+11*K)],fill=(120,205,235))
for x,i in((4,0),(-8,1),(8,2),(-14,3),(-10,4)): arrow(x,i)
def tag(x,y,t,c):
  a=P(x,y); r=19*K; d.ellipse([a[0]-r,a[1]-r,a[0]+r,a[1]+r],fill=c,outline=(20,20,20),width=2*K); d.text(a,t,font=F(22),fill=(20,20,20),anchor='mm')
w=(240,232,205)
tag(7,5,'1',w); tag(-20,50,'2',(240,170,90)); tag(33,90,'3',w); tag(6,118,'4',w); tag(12,133,'5',(240,170,90)); tag(36,156,'6',w); tag(-32,131,'7',w); tag(-7,184,'8',w)
def txt(x,y,t,s,c=w,b=True,an='lm'): d.text((x*K,y*K),t,font=F(s,b),fill=c,anchor=an)
d.rectangle([0,0,W*K,46*K],fill=(24,30,30)); txt(550,24,'THE SECOND TOWN (yours to plan first)',22,an='mm')
d.rectangle([0,1512*K,W*K,H*K],fill=(24,30,30)); txt(550,1532,'THE FIRST TOWN',22,an='mm')
rows=[('1','Town gate and sign. The whole hill stands above you.'),('2','Someone resting by the way: gives you a healing item.'),('3','Dead end behind boulders: something to find.'),('4','Tall grass right across the road: no way round it.'),('5','Someone who tells you about jumping down.'),('6','Short way through grass over your head, or round it.'),('7','Dead end under a dead tree: something to find.'),('8','Top of the hill: look back over the first town.')]
for i,(n,t) in enumerate(rows):
  y=1572+i*31; txt(40,y,n,20,(240,170,90) if n in '25' else w); txt(72,y,t,19,b=False)
txt(40,1838,'Blue arrows: jump down the bank, one way. Going home is quick.',19,(120,205,235),b=False)
txt(40,1870,'About 200 m long. Each bank is 1.5 m high, so the road climbs 7.5 m.',19,b=False)
im.resize((W,H),Image.LANCZOS).save('road.png')
L=lambda l:sum(math.dist(a,b) for a,b in zip(l,l[1:]))
print('up long',L(main)+L(long_)+L(top),'short',L(main)+L(short)+L(top))
