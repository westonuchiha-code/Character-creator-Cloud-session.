# close.py DIR id:t,t.. ... : those moments, front + side, 250 px
import sys,glob
from PIL import Image,ImageDraw
D=sys.argv[1];rows=[]
for a in sys.argv[2:]:
    i,ts=a.split(':');r=[]
    for t in ts.split(','):
        for v in ('front','side'):
            fs=sorted(glob.glob(f'{D}/{i}_{v}_*.png'));f=min(fs,key=lambda f:abs(int(f[-7:-4])/30-float(t)))
            im=Image.open(f).convert('RGB').crop((50,40,350,340)).resize((225,225));ImageDraw.Draw(im).text((4,4),f'{i[4:]} {t}',fill='yellow');r.append(im)
    rows.append(r)
W=max(map(len,rows));s=Image.new('RGB',(W*227,len(rows)*227))
for y,r in enumerate(rows):
    for x,im in enumerate(r): s.paste(im,(x*227,y*227))
s.save(f'{D}/close.png')
