# ba.py out.png before.rgba after.rgba frame,frame,...   (rows: before, after)
import sys,os
from PIL import Image,ImageDraw,ImageFont
out,a,b=sys.argv[1:4]; fr=[int(x) for x in sys.argv[4].split(',')]; fb=[int(x) for x in sys.argv[5].split(',')] if len(sys.argv)>5 else fr
W,H=640,480; w,h=480,360; T=40
S=Image.new('RGB',(w*len(fr),2*(h+T)),'white'); d=ImageDraw.Draw(S)
f=ImageFont.load_default(28)
for r,(p,fs,t) in enumerate([(a,fr,'Before'),(b,fb,'After')]):
    d.text((10,r*(h+T)+3),t,fill='black',font=f); n=os.path.getsize(p)//(W*H*4); print(t,n)
    with open(p,'rb') as q:
        for i,j in enumerate(fs):
            q.seek(min(j,n-1)*W*H*4); S.paste(Image.frombytes('RGBA',(W,H),q.read(W*H*4)).convert('RGB').resize((w,h)),(i*w,r*(h+T)+T))
S.save(out)
