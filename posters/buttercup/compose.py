import json, math, random
from PIL import Image, ImageDraw, ImageFilter
m=json.load(open('p3/marks.json'))
art=Image.open('p3/both.png').convert('RGBA')
x0,y0,x1,y1=440,130,2330,1570
art=art.crop((x0,y0,x1,y1)); W,H=art.size
bg=Image.new('RGBA',(W,H),'#f7b6c8'); d=ImageDraw.Draw(bg)
# candy stripes
for i in range(-20,40):
    if i%2: d.polygon([(i*110,0),(i*110+110,0),(i*110+110-H*0.6,H),(i*110-H*0.6,H)],fill='#f9c4d3')
# a soft floor band
d.rounded_rectangle((-80,int(H*0.60),W+80,H+80),90,fill='#fde9d0')
d.line((0,int(H*0.60),W,int(H*0.60)),fill='#fff7ea',width=14)
# sparkles and hearts
random.seed(7)
def sparkle(x,y,r,col):
    d.polygon([(x,y-r),(x+r*0.22,y-r*0.22),(x+r,y),(x+r*0.22,y+r*0.22),(x,y+r),(x-r*0.22,y+r*0.22),(x-r,y),(x-r*0.22,y-r*0.22)],fill=col)
def heart(x,y,s,col):
    d.ellipse((x-s,y-s,x,y),fill=col); d.ellipse((x,y-s,x+s,y),fill=col); d.polygon([(x-s*0.94,y-s*0.3),(x+s*0.94,y-s*0.3),(x,y+s*0.95)],fill=col)
for (x,y,r) in [(120,140,46),(330,420,24),(1700,110,54),(1560,330,22),(960,70,30),(90,700,26),(1790,560,30)]: sparkle(x,y,r,'#fffdf5')
for (x,y,s) in [(1420,150,34),(250,240,26),(1760,380,22)]: heart(x,y,s,'#ff6f91')
# shadows on the floor
sh=Image.new('RGBA',(W,H),(0,0,0,0)); sd=ImageDraw.Draw(sh)
sd.polygon([(p[0]-x0,p[1]-y0) for p in m['carFoot']],fill=(120,60,70,150))
gx,gy=m['seat'][0]-x0,m['seat'][1]-y0; sd.ellipse((gx-190,gy-70,gx+210,gy+60),fill=(120,60,70,130))
bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(14)))
bg.alpha_composite(art)
bg.convert('RGB').save('poster3_buttercup.png')
