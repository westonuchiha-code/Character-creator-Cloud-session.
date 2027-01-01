import sys
from PIL import Image
# mont.py out crop cell file...   crops cells to 'crop' px wide, 2 sheets side by side
out,crop,cell=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
def sq(f):
    im=Image.open(f).convert('RGB'); n=(im.width-4)//(cell+4)
    r=Image.new('RGB',(n*crop+6,im.height))
    r.paste(im.crop((0,0,n*crop,34)),(0,0))
    for i in range(n):
        x=4+i*(cell+4)+(cell-crop)//2
        r.paste(im.crop((x,34,x+crop,im.height)),(i*crop,34))
    return r
ims=[sq(f) for f in sys.argv[4:]]
w=ims[0].width;h=ims[0].height
R=Image.new('RGB',(w*2,h*((len(ims)+1)//2)))
for i,m in enumerate(ims): R.paste(m,((i%2)*w,(i//2)*h))
R.save(out)
