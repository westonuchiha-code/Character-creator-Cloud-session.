import sys,glob,os
from PIL import Image,ImageDraw
d,a,b,o=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
f=sorted((p for p in glob.glob(d+'/*.png') if a<=int(os.path.basename(p).split('-')[0])<=b),key=lambda p:int(os.path.basename(p).split('-')[0]))
c,w,h=9,210,324; im=Image.new('RGB',(c*w,-(-len(f)//c)*(h+12)))
for i,p in enumerate(f):
    q=Image.open(p).convert('RGB').crop((0,0,618,952)).resize((w-2,h))
    x,y=i%c*w,i//c*(h+12); im.paste(q,(x,y+12)); ImageDraw.Draw(im).text((x,y),os.path.basename(p)[:30],fill='yellow')
im.save(o)
