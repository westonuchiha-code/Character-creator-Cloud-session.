import sys,glob
from PIL import Image,ImageDraw
D=sys.argv[1]
for id in sys.argv[2:]:
    f={v:sorted(glob.glob(f'{D}/{id}_{v}_*.png')) for v in('side','front')};n=len(f['side'])
    sh=Image.new('RGB',(8*230,460))
    for j in range(8):
        for r,v in enumerate(f): sh.paste(Image.open(f[v][j*n//8]).convert('RGB').resize((230,230)),(j*230,r*230))
    sh.save(f'{D}/strip_{id}.png')
