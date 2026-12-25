# Ink drift poster: the picture is taken on the Room Creator's forest road (room_kit forestSample); the smoke is
# the Effects library's own tyre smoke (vfx_kit tyre_smoke_heavy), laid at the rear tyres trailing behind the car.
# Cropped in on the car. Then the whole picture is turned to black-and-white ink: flat greys and drawn edges.
from PIL import Image, ImageFilter, ImageOps
import numpy as np, json
M=json.load(open('p14/marks.json'))
pic=Image.open('p14/both.png').convert('RGBA'); W,H=pic.size
ppm=M['pxPerM'][0]
def smoke(frame,metres):
    s=Image.open(f'p8/tyre_smoke_heavy_{frame}.png').convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    k=metres*ppm/s.height
    return s.resize((round(s.width*k),round(s.height*k)),Image.BILINEAR)
big=Image.new('RGBA',(W+1600,H+800),(0,0,0,0)); OX,OY=800,400
big.alpha_composite(pic,(OX,OY))
ws=sorted(M['rearWheels'],key=lambda p:p[0])
for at,fr,m in [(ws[1],8,3.6),(ws[0],10,3.0)]:
    s=smoke(fr,m); big.alpha_composite(s,(round(at[0]+OX-s.width*0.08),round(at[1]+OY-s.height*0.95)))
full=big.crop((OX,OY,OX+W,OY+H)).convert('RGB')
full.resize((900,675)).save('p14/colour_dbg.png')
full=full.crop((330,260,1730,1310))
soft=full.filter(ImageFilter.MedianFilter(3))
g=np.array(ImageOps.autocontrast(soft.convert('L'),cutoff=1)).astype(float)
out=np.select([g<45,g<95,g<150,g<205],[20,96,160,214],246)
e=np.array(soft.convert('L').filter(ImageFilter.GaussianBlur(0.8)).filter(ImageFilter.FIND_EDGES)).astype(float)
out=np.where(e>30,10,out)
res=Image.fromarray(out.astype('uint8')).resize((1600,1200),Image.LANCZOS).quantize(8)
res.save('poster14_ink_drift.png',optimize=True); print(res.size)
