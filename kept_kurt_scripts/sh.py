import sys
from PIL import Image
B='/tmp/claude-0/s/954265419635/scratchpad/'
L=[]; w=1293
import glob
for p in sorted(glob.glob(B+sys.argv[1]+'/hair_*.png')):
  i=Image.open(p).convert('RGB')
  for r in range((i.height-56)//316):
    for c in range(round(i.width/w)): L.append(i.crop((c*w,56+r*316,(c+1)*w,56+r*316+316)))
L=[m for m in L if m.resize((1,1)).getpixel((0,0))[0]>45]
o=Image.new('RGB',(w*2,316*((len(L)+1)//2)))
for n,m in enumerate(L):o.paste(m,(n%2*w,n//2*316))
o.save(B+'beard/c.png');print(o.size)
