import sys,glob
from PIL import Image
D,O=sys.argv[1:3]
for n,id in (a.split(':') for a in sys.argv[3:]):
    s=sorted(glob.glob(f'{D}/{id}_side_*.png'));f=sorted(glob.glob(f'{D}/{id}_front_*.png'));fr=[]
    for a,b in zip(s,f):
        im=Image.new('RGB',(640,320))
        for k,x in enumerate((a,b)): im.paste(Image.open(x).convert('RGB').crop((0,0,400,400)).resize((320,320)),(320*k,0))
        fr.append(im)
    pal=fr[0].quantize(128)
    q=[x.quantize(palette=pal,dither=0) for x in fr]
    q[0].save(f'{O}/{n}.gif',save_all=True,append_images=q[1:],duration=[(30,30,40)[i%3] for i in range(len(q))],loop=0,disposal=1)
    g=Image.open(f'{O}/{n}.gif');print(n,g.n_frames)
