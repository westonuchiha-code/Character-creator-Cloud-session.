import sys
from PIL import Image, ImageDraw
U,O=sys.argv[1:3]
n="5c61ec76 16ca3a65 59bd3f83 076f914b 6a9a0e73 f64801f0 27c1d334 5586b362 8bab5cdd c4dd9cad".split()
for part in (0,5):
    im=Image.new('RGB',(12*160,5*170)); d=ImageDraw.Draw(im)
    for r,k in enumerate(n[part:part+5]):
        w=Image.open(f'{U}/{k}-image.webp'); N=getattr(w,'n_frames',1); fr=[];t=0
        for i in range(N):
            w.seek(i); w.load(); fr.append((t,w.convert('RGB'))); t+=w.info.get('duration',0) or 0
        print(part+r+1,k,w.size,N,'frames',t/1000,'s')
        for c in range(12):
            tt,f=fr[min(N-1,c*N//12)]
            f=f.copy(); f.thumbnail((158,158)); im.paste(f,(c*160,r*170+10)); d.text((c*160+2,r*170),f'{part+r+1}  {tt/1000:.2f}',fill='yellow')
    im.save(f'{O}/r{part}.png')
