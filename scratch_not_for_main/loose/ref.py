import sys,glob,os
from PIL import Image,ImageDraw
S=sys.argv[1]
for f in sorted(glob.glob('/root/.claude/uploads/a7b3f89e-bee9-5d5a-86a3-5dbab5c77fb8/*-image.webp')):
    im=Image.open(f);n=getattr(im,'n_frames',1);d=[];fr=[]
    for i in range(n):
        im.seek(i);fr.append(im.convert('RGB').copy());d.append(im.info.get('duration',0))
    k=os.path.basename(f)[:8];print(k,im.size,n,'frames',sum(d)/1000,'s',sorted(set(d)))
    w,h=im.size;s=min(1,190/w);W,H=int(w*s),int(h*s);per=40;c=10
    for p in range(0,n,per):
        part=range(p,min(n,p+per));r=(len(part)+c-1)//c
        sh=Image.new('RGB',(c*W,r*H));dr=ImageDraw.Draw(sh)
        for j,i in enumerate(part):
            x,y=j%c*W,j//c*H;sh.paste(fr[i].resize((W,H)),(x,y));dr.text((x+3,y+2),f'{i} {sum(d[:i])/1000:.2f}s',fill=(255,255,0),stroke_width=1,stroke_fill=(0,0,0))
        o=f'{S}/ref/{k}_{p//per}.png';sh.save(o);print(' ',o,sh.size)
