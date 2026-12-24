# Van poster: the creators' picture on a mountain bridge road with rocks and pines, low evening sun.
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, math, json
M=json.load(open('p7/marks.json'))
both=Image.open('p7/both.png').convert('RGBA'); bx=both.getbbox()
W,H=2400,1800
sc=1560/(bx[2]-bx[0]); c=both.crop(bx); art=c.resize((round(c.width*sc),round(c.height*sc)),Image.NEAREST)
ox=(W-art.width)//2-40; oy=1640-art.height
T=lambda p:(ox+(p[0]-bx[0])*sc, oy+(p[1]-bx[1])*sc)
kerb=T(M['kerb'][0])[1]; rail=T(M['railTop'][0])[1]
road=kerb
P=6  # chunky pixels for the painted background
w,h=W//P,H//P
rng=np.random.default_rng(5)
im=Image.new('RGB',(w,h)); d=ImageDraw.Draw(im)
# hillside: warm rock, darker up the slope
for y in range(h):
    t=y/h; d.line((0,y,w,y),fill=(int(92+70*t),int(80+52*t),int(58+34*t)))
# rock slabs and boulders
for _ in range(170):
    x=rng.integers(-20,w); y=rng.integers(0,int(rail/P)); s=rng.integers(8,34)
    k=rng.random(); col=(int(120+90*k),int(104+72*k),int(80+52*k))
    pts=[(x+rng.integers(-s,s),y+rng.integers(-s//2,s//2)) for _ in range(5)]
    d.polygon(pts,fill=col)
    d.polygon([(px,py+s//3) for px,py in pts[:3]],fill=(int(col[0]*0.62),int(col[1]*0.6),int(col[2]*0.6)))
# pines: trunks and layered dark green tiers
def pine(x,base,hh):
    d.rectangle((x-1,base-hh*0.55,x+1,base),fill=(84,50,30))
    for i in range(6):
        y=base-hh*0.3-i*hh*0.12; ww=hh*0.2*(1-i/7)
        g=rng.integers(0,30)
        d.polygon([(x-ww,y),(x+ww,y),(x,y-hh*0.22)],fill=(30+g//2,62+g,36+g//3))
for _ in range(46):
    x=rng.integers(0,w); base=rng.integers(20,int(rail/P)+4); pine(x,base,rng.integers(40,95))
# evening light: warm from the upper right
a=np.array(im).astype(float)
yy,xx=np.mgrid[0:h,0:w]
glow=np.clip(1-np.hypot(xx-w*0.95,yy-h*0.05)/(w*0.9),0,1)[...,None]
a=a*(0.78+0.5*glow)+np.array([40,22,0])*glow
im=Image.fromarray(np.clip(a,0,255).astype('uint8')); d=ImageDraw.Draw(im)
# bridge railing: pale concrete with posts and round-topped openings
ry=int(rail/P); rh=int((kerb-rail)/P)
d.rectangle((0,ry,w,ry+rh),fill=(214,202,176))
d.rectangle((0,ry,w,ry+6),fill=(232,222,198))
for x in range(-6,w,16):
    d.rectangle((x+3,ry+14,x+11,ry+rh-8),fill=(128,112,88))
    d.ellipse((x+3,ry+9,x+11,ry+19),fill=(128,112,88))
for x in range(40,w,150):
    d.rectangle((x,ry-8,x+14,ry+rh),fill=(224,212,186)); d.rectangle((x+10,ry-8,x+14,ry+rh),fill=(176,160,132))
# road
d.rectangle((0,ry+rh,w,h),fill=(96,94,96))
for y in range(ry+rh,h):
    for _ in range(40):
        x=rng.integers(0,w); v=rng.integers(-10,10); d.point((x,y),fill=(96+v,94+v,96+v))
d.rectangle((0,ry+rh,w,ry+rh+2),fill=(70,66,64))
bg=im.resize((W,H),Image.NEAREST).convert('RGBA')
# soft shadow under the van
sh=Image.new('RGBA',(W,H),(0,0,0,0)); sd=ImageDraw.Draw(sh)
sd.polygon([T(p) for p in M['foot']],fill=(18,14,12,190))
bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
bg.alpha_composite(art,(ox,oy))
bg.convert('RGB').save('poster7_van.png',optimize=True); print(bg.size)
