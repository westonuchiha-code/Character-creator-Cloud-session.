import sys
from PIL import Image
out,cell=sys.argv[1],int(sys.argv[2])+3;ims=[Image.open(f).convert('RGB') for f in sys.argv[3:]]
n=ims[0].height//cell;k=len(ims);o=Image.new('RGB',(ims[0].width,n*(k*cell+6)))
for i in range(n):
  for j,m in enumerate(ims): o.paste(m.crop((0,i*cell,m.width,i*cell+cell)),(0,i*(k*cell+6)+j*cell))
o.save(out)
