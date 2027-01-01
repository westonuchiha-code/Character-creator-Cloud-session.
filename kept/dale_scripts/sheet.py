import sys
from PIL import Image
out,cols,h=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); ims=[Image.open(f).convert('RGB') for f in sys.argv[4:]]
ims=[i.resize((round(i.width*h/i.height),h),Image.LANCZOS) if h else i for i in ims]
rows=[ims[i:i+cols] for i in range(0,len(ims),cols)]
W=max(sum(i.width+8 for i in r) for r in rows)+8; H=sum(max(i.height for i in r)+8 for r in rows)+8
s=Image.new('RGB',(W,H),(24,24,28)); y=8
for r in rows:
  x=8
  for i in r: s.paste(i,(x,y)); x+=i.width+8
  y+=max(i.height for i in r)+8
s.save(out)
