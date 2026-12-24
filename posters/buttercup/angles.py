import json, sys
from PIL import Image, ImageDraw, ImageFilter
for i in range(1,5):
    m=json.load(open(f'p3a{i}/marks.json'))
    art=Image.open(f'p3a{i}/both.png').convert('RGBA')
    b=art.getbbox(); pad=130
    x0,y0,x1,y1=max(0,b[0]-pad),max(0,b[1]-pad),min(art.width,b[2]+pad),min(art.height,b[3]+pad)
    art=art.crop((x0,y0,x1,y1)); W,H=art.size
    bg=Image.new('RGBA',(W,H),'#f7b6c8'); d=ImageDraw.Draw(bg)
    for k in range(-20,40):
        if k%2: d.polygon([(k*110,0),(k*110+110,0),(k*110+110-H*0.6,H),(k*110-H*0.6,H)],fill='#f9c4d3')
    pts=[(p[0]-x0,p[1]-y0) for p in m['carFoot']]
    hy=int(min(p[1] for p in pts)-0.06*H)
    d.rectangle((0,hy,W,H),fill='#fde9d0'); d.line((0,hy,W,hy),fill='#fff7ea',width=14)
    sh=Image.new('RGBA',(W,H),(0,0,0,0)); sd=ImageDraw.Draw(sh)
    sd.polygon(pts,fill=(120,60,70,150))
    gx,gy=m['seat'][0]-x0,m['seat'][1]-y0; sd.ellipse((gx-170,gy-60,gx+170,gy+60),fill=(120,60,70,130))
    bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(14)))
    bg.alpha_composite(art)
    bg.convert('RGB').save(f'buttercup_angle{i}.png')
ims=[Image.open(f'buttercup_angle{i}.png') for i in range(1,5)]
s=Image.new('RGB',(1600,1200),'white')
for i,im in enumerate(ims):
    t=im.copy(); t.thumbnail((800,600)); s.paste(t,((i%2)*800,(i//2)*600))
s.save('angles_sheet.png')
