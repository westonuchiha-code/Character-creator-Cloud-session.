import sys,glob
from PIL import Image
D=sys.argv[1];f=[x for i in sys.argv[2].split(',') for x in sorted(glob.glob(f'{D}/{i}_*.png'))];page=[];h=0;k=0
def out():
    global page,h,k
    im=Image.new('RGB',(1920,h+8*len(page)),'red');y=0
    for x in page: im.paste(x,(0,y));y+=x.height+8
    im.save(f'{D}/page{k}.png');k+=1;page=[];h=0
for p in f:
    x=Image.open(p);print(p,x.size)
    if page and h+x.height>1900: out()
    page.append(x);h+=x.height
out();print(k)
