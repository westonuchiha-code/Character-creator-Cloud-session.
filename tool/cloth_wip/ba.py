import sys
from PIL import Image, ImageDraw
b,a,out=sys.argv[1:4]
B=Image.open(b).convert('RGB'); A=Image.open(a).convert('RGB')
w=max(B.width,A.width); bar=26
im=Image.new('RGB',(w,B.height+A.height+2*bar),(20,20,24))
d=ImageDraw.Draw(im)
d.text((8,6),'BEFORE (HEAD)',fill=(255,120,120)); im.paste(B,(0,bar))
d.text((8,B.height+bar+6),'AFTER',fill=(120,255,140)); im.paste(A,(0,B.height+2*bar))
im.save(out)
