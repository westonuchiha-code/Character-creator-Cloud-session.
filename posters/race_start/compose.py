# Race girl poster: the creators' picture in front of a night glass tower seen from below, on wet ground.
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, math
both=Image.open('p6/both.png').convert('RGBA'); bx=both.getbbox()
W,H=1800,2400
sc=min(1620/(bx[2]-bx[0]),1750/(bx[3]-bx[1])); c=both.crop(bx); art=c.resize((round(c.width*sc),round(c.height*sc)),Image.NEAREST)
ground=2090; ox=(W-art.width)//2; oy=ground+110-art.height
bg=Image.new('RGBA',(W,H),(7,9,20,255)); d=ImageDraw.Draw(bg)
# night sky, a little lighter low down
for y in range(ground):
    t=y/ground; d.line((0,y,W,y),fill=(int(7+10*t),int(9+16*t),int(20+34*t),255))
# camera low on the street, looking up
pitch=math.radians(24); f=1500; cx,cy=W*0.5,ground-330
def pr(x,y,z):
    y2=y*math.cos(pitch)-z*math.sin(pitch); z2=y*math.sin(pitch)+z*math.cos(pitch)
    return (cx+f*x/z2, cy-f*y2/z2)
rng=np.random.default_rng(11)
def face(p0,ux,uz,nu,nv,cell,base):
    for i in range(nu):
        for j in range(nv):
            def P(u,v): return pr(p0[0]+ux*u*cell, v*cell*1.25, p0[2]+uz*u*cell)
            q=[P(i,j),P(i+1,j),P(i+1,j+1),P(i,j+1)]
            k=rng.random(); lit=rng.random()<0.07
            h=j/nv
            col=(int(base[0]+26*k+30*h),int(base[1]+48*k+50*h),int(base[2]+70*k+60*h),255)
            if lit: col=(150,214,238,255)
            d.polygon(q,fill=col)
            d.line(q+[q[0]],fill=(120,190,225,255) if j%3==0 else (30,62,104,255),width=3 if j%3==0 else 2)
# a tower behind and to the right: front face, and a side face going back on the left
face((-3,0,22),1,0,14,26,3.0,(10,26,58))
face((-3,0,22),0,1,8,26,3.0,(6,16,40))
# a dark low block on the left with a lit railing line
d.polygon([pr(-30,0,30),pr(-9,0,30),pr(-9,9,30),pr(-30,9,30)],fill=(9,11,22,255))
a,b=pr(-30,9,30),pr(-9,9,30); d.line((a,b),fill=(60,84,120,255),width=5)
bg=bg.filter(ImageFilter.GaussianBlur(0.8)); d=ImageDraw.Draw(bg)
# wet pavement with the tower's blue in it
d.rectangle((0,ground,W,H),fill=(9,11,24,255))
sh=bg.crop((0,ground-420,W,ground)).transpose(Image.FLIP_TOP_BOTTOM).filter(ImageFilter.GaussianBlur(9))
a=np.array(sh).astype(float); a[...,3]=np.clip(1-np.arange(a.shape[0])/a.shape[0],0,1)[:,None]*120
bg.alpha_composite(Image.fromarray(a.astype('uint8')),(0,ground))
ref=art.transpose(Image.FLIP_TOP_BOTTOM); a=np.array(ref).astype(float)
a[...,3]*=np.clip(1-np.arange(a.shape[0])/(a.shape[0]*0.3),0,1)[:,None]*0.3
bg.alpha_composite(Image.fromarray(a.astype('uint8')).filter(ImageFilter.GaussianBlur(4)),(ox,ground+60))
bg.alpha_composite(art,(ox,oy))
bg.convert('RGB').save('poster6_race_flag.png',optimize=True); print(bg.size)
