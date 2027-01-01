import sys
from PIL import Image, ImageDraw
U,O=sys.argv[1:3]
def sheet(out,rows,cols,size):
    im=Image.new('RGB',(cols*size,sum(r[2] for r in rows))); d=ImageDraw.Draw(im); y=0
    for k,(a,b),h in rows:
        w=Image.open(f'{U}/{k}-image.webp'); N=w.n_frames
        for c in range(cols):
            i=min(N-1,round(a+(b-a)*c/(cols-1))); w.seek(i); f=w.convert('RGB').resize((size-2,int(w.size[1]*(size-2)/w.size[0])))
            f=f.point(lambda v:min(255,int((v/255)**.6*255))); im.paste(f,(c*size,y)); d.text((c*size+3,y+2),str(i),fill='yellow')
        y+=h
    im.save(f'{O}/{out}.png')
sheet('a',[('5c61ec76',(0,22),240),('5c61ec76',(23,44),240),('f64801f0',(0,16),195),('8bab5cdd',(9,29),195)],10,192)
sheet('b',[('6a9a0e73',(0,38),195),('27c1d334',(0,9),112),('27c1d334',(10,18),112),('c4dd9cad',(0,13),112),('5586b362',(0,15),195),('59bd3f83',(14,50),195)],10,192)
