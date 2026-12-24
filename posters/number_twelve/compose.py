import json, numpy as np
from PIL import Image, ImageDraw, ImageFilter
m=json.load(open('p2/marks.json'))
A=Image.open('p2/both.png').convert('RGBA'); C=Image.open('p2n/both.png').convert('RGBA')
a=np.asarray(A).astype(np.int32); c=np.asarray(C).astype(np.int32)
# the wide arches: what the picture with them has that the one without lacks
diff=(np.abs(a-c).sum(axis=2)>40)
mask=Image.fromarray((diff*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
mk=np.asarray(mask)>0
lum=a[...,:3].mean(axis=2)/255.0
light=(lum>0.45)&mk
g=np.array([70,176,116]); out=a.copy()
for i in range(3): out[...,i]=np.where(light,np.clip(g[i]*(0.35+0.85*lum),0,255),a[...,i])
art=Image.fromarray(out.astype(np.uint8),'RGBA')
S=2000
# the floor: workshop tiles laid on the ground the car stands on (ground metres -> pixels)
HL,HW=1.6975,0.7375
src=[(HL,HW),(HL,-HW),(-HL,-HW),(-HL,HW)]; dst=m['carFoot']
M=[];b=[]
for (x,y),(u,v) in zip(src,dst):
    M.append([x,y,1,0,0,0,-u*x,-u*y]); b.append(u)
    M.append([0,0,0,x,y,1,-v*x,-v*y]); b.append(v)
h=np.append(np.linalg.solve(np.array(M),np.array(b)),1).reshape(3,3)
def W(x,y): return (h@np.array([x,y,1.0]))[2]
def P(x,y):
    q=h@np.array([x,y,1.0]); return (q[0]/q[2],q[1]/q[2])
bg=Image.new('RGBA',(S,S),'#2c3350'); d=ImageDraw.Draw(bg)
T=0.6
for i in range(-14,14):
    for j in range(-14,14):
        col='#3a4470' if (i+j)%2 else '#262c47'
        if min(W(i*T,j*T),W((i+1)*T,j*T),W((i+1)*T,(j+1)*T),W(i*T,(j+1)*T))<0.25: continue
        d.polygon([P(i*T,j*T),P((i+1)*T,j*T),P((i+1)*T,(j+1)*T),P(i*T,(j+1)*T)],fill=col)
# a painted bay round the car, and a stripe
def line(p,q,w,col): d.line([P(*p),P(*q)],fill=col,width=w)
for (p,q) in [((-2.6,-1.5),(2.6,-1.5)),((-2.6,1.5),(2.6,1.5)),((2.6,-1.5),(2.6,1.5))]: line(p,q,16,'#ffd23c')
for k in range(8):
    x=-2.6+k*0.65; d.polygon([P(x,2.1),P(x+0.33,2.1),P(x+0.33,2.5),P(x,2.5)],fill='#ff5a3c')
sh=Image.new('RGBA',(S,S),(0,0,0,0)); sd=ImageDraw.Draw(sh)
sd.polygon([P(HL+0.05,HW+0.05),P(HL+0.05,-HW-0.05),P(-HL-0.05,-HW-0.05),P(-HL-0.05,HW+0.05)],fill=(8,10,24,190))
gx,gy=m['seat']; sd.ellipse((gx-90,gy-45,gx+90,gy+45),fill=(8,10,24,170))
bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(12)))
bg.alpha_composite(art)
bg=bg.crop((0,110,1850,1790))
bg.convert('RGB').save('poster2_number_twelve.png')
