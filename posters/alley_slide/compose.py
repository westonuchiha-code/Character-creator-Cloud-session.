# Alley slide poster: the picture is taken inside the Room Creator's industrial town (room_kit industrialSample),
# the tyre smoke is the effects library's own (vfx_kit tyre_smoke_heavy), laid at the rear tyres as a game lays it.
# Then the whole picture is tilted and turned to black-and-white ink.
from PIL import Image, ImageFilter, ImageOps
import numpy as np, math, json
M=json.load(open('p8/marks.json'))
pic=Image.open('p8/both.png').convert('RGBA'); W,H=pic.size
car=Image.open('p8/car.png').convert('RGBA')
ppm=M['pxPerM'][0]
def smoke(frame,metres):
    s=Image.open(f'p8/tyre_smoke_heavy_{frame}.png').convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    k=metres*ppm/s.height
    return s.resize((round(s.width*k),round(s.height*k)),Image.BILINEAR)
def lay(base,s,at):
    base.alpha_composite(s,(round(at[0]-s.width*0.08),round(at[1]-s.height*0.95)))
big=Image.new('RGBA',(W+1600,H+800),(0,0,0,0)); OX,OY=800,400
big.alpha_composite(pic,(OX,OY))
ws=sorted(M['rearWheels'],key=lambda p:p[1])   # far wheel first (higher in the picture)
far=Image.new('RGBA',big.size,(0,0,0,0)); lay(far,smoke(8,3.4),(ws[0][0]+OX,ws[0][1]+OY))
# the far tyre's smoke goes behind the car
fa=np.array(far); cm=np.zeros(fa.shape[:2],bool); cm[OY:OY+H,OX:OX+W]=np.array(car)[...,3]>0
fa[cm,3]=0; big.alpha_composite(Image.fromarray(fa))
lay(big,smoke(10,3.0),(ws[1][0]+OX,ws[1][1]+OY))
full=big.crop((OX,OY,OX+W,OY+H)).convert('RGB')
# ink: flat greys and drawn edges
g=np.array(ImageOps.autocontrast(full.convert('L'),cutoff=1)).astype(float)
yy,xx=np.mgrid[0:H,0:W]
def dots(period,ang,r):
    c,s_=math.cos(ang),math.sin(ang); u=(xx*c+yy*s_)%period-period/2; v=(-xx*s_+yy*c)%period-period/2
    return (u*u+v*v)<(r*period)**2
out=np.select([g<45,g<95,g<150,g<205],[14,74,132,192],250)
e=np.array(full.convert('L').filter(ImageFilter.GaussianBlur(1.0)).filter(ImageFilter.FIND_EDGES)).astype(float)
out=np.where(e>24,8,out)
res=Image.fromarray(out.astype('uint8'))
cx,cy=(M['foot'][0][0]+M['foot'][2][0])/2,(M['foot'][0][1]+M['foot'][2][1])/2-420
res=res.rotate(-13,resample=Image.BICUBIC,center=(cx,cy),fillcolor=250)
pw,ph=1400,2100
x0=int(min(max(cx-pw/2,180),W-pw-180)); y0=int(min(max(cy-ph*0.5,150),H-ph-150))
res=res.crop((x0,y0,x0+pw,y0+ph)).resize((1500,2250),Image.LANCZOS).quantize(8)
res.save('poster8_alley.png',optimize=True); print(res.size)
full.resize((900,1200)).save('p8/colour_dbg.png')
