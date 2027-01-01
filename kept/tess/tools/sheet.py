import sys,glob,re
from PIL import Image,ImageDraw
d,a,b,o=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
fs=sorted(glob.glob(d+'/*.png'),key=lambda p:int(re.match(r'(\d+)',p.split('/')[-1])[1]))
fs=[f for f in fs if a<=int(re.match(r'(\d+)',f.split('/')[-1])[1])<=b]
W,H,c=480,418,4
s=Image.new('RGB',(W*c,(H+18)*((len(fs)+c-1)//c)))
g=ImageDraw.Draw(s)
for i,f in enumerate(fs):
    x,y=W*(i%c),(H+18)*(i//c); s.paste(Image.open(f).convert('RGB').resize((W,H)),(x,y+18)); g.text((x+4,y+3),f.split('/')[-1][:-4],fill=(255,255,0))
s.save(o); print(len(fs),s.size)
