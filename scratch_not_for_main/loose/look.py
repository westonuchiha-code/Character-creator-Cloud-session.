# seven moments of each move, big enough to judge, both views
import sys,glob
from PIL import Image,ImageDraw
D=sys.argv[1]+'/';ids=sys.argv[2].split(',');W=7
for p in range(0,len(ids),7):
    g=ids[p:p+7];im=Image.new('RGB',(W*2*140,len(g)*160),'red');d=ImageDraw.Draw(im)
    for y,i in enumerate(g):
        a=sorted(glob.glob(f'{D}{i}_side_*.png'));b=sorted(glob.glob(f'{D}{i}_front_*.png'));n=len(a)
        for x in range(W):
            k=round((x+0.6)*(n-1)/(W-0.4))
            for v,l in enumerate((a,b)): im.paste(Image.open(l[k]).convert('RGB').resize((158,158)).crop((10,0,148,158)),((x+v*W)*140,y*160))
            d.text((x*140+3,y*160+2),f'{int(a[k][-7:-4])/30:.1f}',fill=(255,255,0))
        d.text((40,y*160+2),i,fill='white')
    im.save(f'{D}look{p//7}.png')
