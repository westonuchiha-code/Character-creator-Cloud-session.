import sys,glob
from PIL import Image
out,cols,*fs=sys.argv[1:]
ims=[Image.open(f).convert('RGB') for f in fs]; c=int(cols); w,h=ims[0].size; r=-(-len(ims)//c)
o=Image.new('RGB',(c*(w+6),r*(h+6)),'white')
for i,m in enumerate(ims): o.paste(m,(i%c*(w+6),i//c*(h+6)))
o.save(out)
