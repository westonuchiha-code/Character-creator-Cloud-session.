import sys
from PIL import Image, ImageDraw
U,O=sys.argv[1:3]
n='ad164f29 0c72431c c7181b64 cd3d0300 19878c4d 61b82577 7903b22f 808bec7e 610c2d09 93573520'.split()
for name,part in (('a',n[:3]),('b',n[3:])):
    rows=[]
    for k in part:
        w=Image.open(f'{U}/{k}-image.webp'); N=w.n_frames; fr=[];t=0
        for i in range(N):
            w.seek(i); w.load(); fr.append((t,w.convert('RGB'))); t+=w.info.get('duration',0) or 0
        print(k,w.size,N,t/1000); c=20 if N>45 else 10
        H=int(w.size[1]*188/w.size[0])
        for r in range(c//10):
            im=Image.new('RGB',(1900,H+2)); d=ImageDraw.Draw(im)
            for x in range(10):
                tt,f=fr[min(N-1,(r*10+x)*N//c)]; im.paste(f.resize((188,H)),(x*190,0)); d.text((x*190+3,2),f'{tt/1000:.2f}',fill='yellow')
            rows.append(im)
    o=Image.new('RGB',(1900,sum(r.size[1] for r in rows))); y=0
    for r in rows: o.paste(r,(0,y)); y+=r.size[1]
    o.save(f'{O}/{name}.png')
