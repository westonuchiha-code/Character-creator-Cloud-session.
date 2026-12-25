# Mountain bend poster: the picture is taken on the Room Creator's forest road (room_kit forestSample).
# Camera effect only: the road and trees (taken once more without the car) get a speed blur streaming out
# from the point the car is heading for; the car, from the same camera, stays sharp on top. A slight tilt.
from PIL import Image, ImageFilter
import numpy as np
pic=Image.open('p12/both.png').convert('RGB'); W,H=pic.size
bg=Image.open('p12/bg.png').convert('RGB')
car=Image.open('p12/car.png').convert('RGBA')
cx,cy=360,1000
acc=np.zeros((H,W,3),float); N=28
for i in range(N):
    k=1+0.09*i/(N-1)
    big=bg.resize((round(W*k),round(H*k)),Image.BILINEAR)
    x0=round(cx*k-cx); y0=round(cy*k-cy)
    acc+=np.asarray(big.crop((x0,y0,x0+W,y0+H)),float)
out=Image.fromarray((acc/N).astype('uint8')).convert('RGBA')
# the car's own shadow on the road comes with the car picture: keep a soft band under it from the full picture
mask=car.split()[3]
under=mask.filter(ImageFilter.MaxFilter(25)).filter(ImageFilter.GaussianBlur(10))
soft=pic.convert('RGBA'); soft.putalpha(under.point(lambda v:int(v*0.55))); out.alpha_composite(soft)
sharp=pic.convert('RGBA'); sharp.putalpha(mask.filter(ImageFilter.GaussianBlur(0.8))); out.alpha_composite(sharp)
out=out.convert('RGB').rotate(4,resample=Image.BICUBIC,center=(W/2,H/2)).crop((70,100,W-70,H-100)).resize((1000,1510),Image.LANCZOS)
out.quantize(255,dither=Image.Dither.NONE).save('poster12_mountain_bend.png',optimize=True); print(out.size)
