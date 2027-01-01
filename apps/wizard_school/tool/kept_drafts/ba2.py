import sys
from PIL import Image,ImageDraw,ImageFont
out,a,b=sys.argv[1:4]; cells=[int(x) for x in sys.argv[4].split(',')]
A,B=Image.open(a).convert('RGB'),Image.open(b).convert('RGB'); T=40; f=ImageFont.load_default(28)
o=Image.new('RGB',(640*len(cells),2*(480+T)),'white'); d=ImageDraw.Draw(o)
for r,(im,t) in enumerate([(A,'Before'),(B,'After')]):
    d.text((10,r*(480+T)+3),t,fill='black',font=f)
    for i,c in enumerate(cells):
        x,y=c%3*640,c//3*480; o.paste(im.crop((x,y,x+640,y+480)),(i*640,r*(480+T)+T))
o.save(out)
