import sys,glob
from PIL import Image,ImageDraw
d,out,names=sys.argv[1],sys.argv[2],sys.argv[3:]
fs=[f'{d}/{n}.png' for n in names]
ims=[Image.open(f).convert('RGB') for f in fs]
w,h=ims[0].size; c=2
o=Image.new('RGB',(w*c,h*((len(ims)+c-1)//c)))
for i,m in enumerate(ims):
    ImageDraw.Draw(m).text((8,8),names[i],fill=(255,255,0)); o.paste(m,((i%c)*w,(i//c)*h))
o.save(out)
