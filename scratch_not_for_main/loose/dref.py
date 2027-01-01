# sheets of dance references: at most 60 evenly spaced frames, 12 a row
from PIL import Image,ImageDraw
U='/root/.claude/uploads/a7b3f89e-bee9-5d5a-86a3-5dbab5c77fb8/'
for f in 'a0b56016 d5b6a17b c614bc77 f29aa6d7 10c9c3be 11dc0be9 e2fb7187 6c05c726 8eed62ff 6b8f0594 1818ab78 64f7af73 f8c26b5e'.split():
    im=Image.open(U+f+'-image.webp');fr=[];ts=[];t=0
    for i in range(im.n_frames):
        im.seek(i);im.load();fr.append(im.convert('RGB').copy());ts.append(t);t+=im.info.get('duration',0)
    w,h=im.size;W=160;H=h*W//w;step=0.1 if t<7000 else 0.2;rows=6 if H>200 else 8
    pick=[];k=0
    while k*step*1000<t:
        pick.append(max(i for i in range(len(ts)) if ts[i]<=k*step*1000+1));k+=1
    per=12*(3 if H>200 else 6)
    for p in range(0,len(pick),per):
        q=pick[p:p+per];sh=Image.new('RGB',(12*W,(len(q)+11)//12*H));d=ImageDraw.Draw(sh)
        for j,i in enumerate(q):
            x,y=j%12*W,j//12*H;sh.paste(fr[i].resize((W,H)),(x,y));d.text((x+3,y+2),f'{ts[i]/1000:.2f}',fill=(255,255,0),stroke_width=1,stroke_fill=(0,0,0))
        sh.save(f'dref/{f}_{p//per}.png')
