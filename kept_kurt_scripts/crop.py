import sys
from PIL import Image
# in out female-only big rows
a=Image.open(sys.argv[1]); cw=(a.width-6)//3-0
rows=round((a.height-56)/316); n=int(sys.argv[3]) if len(sys.argv)>3 else 0
cell=1290
out=Image.new('RGB',(3*632,rows*300),(20,22,26))
for r in range(rows):
  for c in range(3):
    x=6+c*cell
    if x>=a.width: continue
    out.paste(a.crop((x,56+r*316,x+630,56+r*316+300)),(c*632,r*300))
out.save(sys.argv[2])
