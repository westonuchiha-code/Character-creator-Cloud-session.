import json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
m=json.load(open('p4b/marks.json'))
A=np.array(Image.open('p4a/both.png').convert('RGBA')).astype(int)
B=np.array(Image.open('p4b/both.png').convert('RGBA')).astype(int)
C=np.array(Image.open('p4c/both.png').convert('RGBA')).astype(int)
out=B.copy()  # the creator's own picture, nothing drawn onto the character
art=Image.fromarray(out.astype('uint8'),'RGBA')
bx=art.getbbox(); pad=170
cx0,cy0,cx1,cy1=bx[0]-pad,bx[1]-pad-60,bx[2]+pad,bx[3]+pad
art=art.crop((cx0,cy0,cx1,cy1)); W,H=art.size
bg=Image.new('RGBA',(W,H),'#f1ead6'); d=ImageDraw.Draw(bg)
# a big faded disc and dots
d.ellipse((W*0.30,H*0.02,W*1.02,H*0.80),fill='#f6c9a0')
random.seed(4)
for gy in range(0,int(H*0.5),34):
    for gx in range(0,int(W*0.42),34):
        rr=max(0,7-(gx+gy)/150)
        if rr>1: d.ellipse((gx+20-rr,gy+20-rr,gx+20+rr,gy+20+rr),fill='#8fb8b0')
# ground shadow, hatched like pen lines
sh=Image.new('L',(W,H),0); sd=ImageDraw.Draw(sh)
pts=[(p[0]-cx0,p[1]-cy0) for p in m['carFoot']]
sd.polygon([(x+90,y+50) for x,y in pts],fill=255); sd.polygon(pts,fill=255)
gx,gy=m['seat'][0]-cx0,m['seat'][1]-cy0; sd.ellipse((gx-150,gy-10,gx+330,gy+170),fill=255)
sh=sh.filter(ImageFilter.GaussianBlur(6))
hat=Image.new('RGBA',(W,H),(0,0,0,0)); hd=ImageDraw.Draw(hat)
hd.rectangle((0,0,W,H),fill=(124,104,160,255))
for k in range(-H,W,26): hd.line((k,0,k+H,H),fill=(150,132,186,255),width=5)
for k in range(0,W+H,52): hd.line((k,0,k-H,H),fill=(104,86,140,255),width=3)
bg.paste(hat,(0,0),sh)
bg.alpha_composite(art)
bg.convert('RGB').save('poster4_maroon.png')
print(W,H)
