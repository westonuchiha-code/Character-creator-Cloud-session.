import sys,glob
from PIL import Image,ImageDraw
D=sys.argv[1]
for id in sys.argv[2:]:
    a=sorted(glob.glob(f'{D}/{id}_side_*.png'));b=sorted(glob.glob(f'{D}/{id}_front_*.png'));n=len(a)
    if not n: print('none',id);continue
    k=max(1,round(n/24)) if n>24 else 1;pick=list(range(0,n,k))[:26];c=13
    im=Image.new('RGB',(c*140,2*2*160));d=ImageDraw.Draw(im)
    for j,i in enumerate(pick):
        for r,l in enumerate((b,a)):
            x=j%c*140;y=(j//c*2+r)*160
            im.paste(Image.open(l[i]).convert('RGB').crop((40,20,360,386)).resize((140,160)),(x,y))
        d.text((x+3,j//c*2*160+2),f'{int(a[i][-7:-4])/30:.2f}',fill=(255,255,0))
    im.save(f'{D}/s_{id}.png')
