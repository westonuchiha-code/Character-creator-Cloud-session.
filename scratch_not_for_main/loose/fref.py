# sheets of dance references: at most 60 evenly spaced frames, 12 a row
from PIL import Image,ImageDraw
U='/root/.claude/uploads/a7b3f89e-bee9-5d5a-86a3-5dbab5c77fb8/'
for f in '433edd70 2b6e6650 af60ef1a 204c6506 ec59b354 2b14e50d 0d4d2de6 d8249d09 35a6127f 2718ed98 c0561917 fb9031b3 5050082c 93c9ed9a c813997f 668ab399'.split():
    im=Image.open(U+f+'-image.webp');fr=[];ts=[];t=0
    for i in range(im.n_frames):
        im.seek(i);im.load();fr.append(im.convert('RGB').copy());ts.append(t);t+=im.info.get('duration',0)
    w,h=im.size;W=160;H=h*W//w;step=0.1 if t<2500 else 0.17;rows=6 if H>200 else 8
    pick=[];k=0
    while k*step*1000<t:
        pick.append(max(i for i in range(len(ts)) if ts[i]<=k*step*1000+1));k+=1
    per=12*(3 if H>200 else 6)
    for p in range(0,len(pick),per):
        q=pick[p:p+per];sh=Image.new('RGB',(12*W,(len(q)+11)//12*H));d=ImageDraw.Draw(sh)
        for j,i in enumerate(q):
            x,y=j%12*W,j//12*H;sh.paste(fr[i].resize((W,H)),(x,y));d.text((x+3,y+2),f'{ts[i]/1000:.2f}',fill=(255,255,0),stroke_width=1,stroke_fill=(0,0,0))
        sh.save(f'fref/{f}_{p//per}.png')
