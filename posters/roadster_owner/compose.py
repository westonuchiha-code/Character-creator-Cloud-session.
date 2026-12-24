import json
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F='/home/user/Character-creator-Cloud-session./apps/character_creator/assets/fonts/'
W,H=2400,1600
m=json.load(open('p1/marks.json'))
art=Image.open('p1/both.png').convert('RGBA')
bg=Image.new('RGBA',(W,H),'#17b3a3')
d=ImageDraw.Draw(bg)
# sun disc and stripes
d.ellipse((1250,230,2290,1270),fill='#ffd23c')
for i in range(5):
    y=700+i*58; d.rectangle((1200,y,2350,y+16+i*5),fill='#17b3a3')
# ground
d.rectangle((0,980,W,H),fill='#f3ead2')
d.rectangle((0,980,W,994),fill='#16202a')
# halftone dots on the left
for r in range(14):
    for c in range(10):
        s=max(0,16-c*1.6-r*0.3)
        x=60+c*56+(r%2)*28; y=330+r*50
        d.ellipse((x-s,y-s,x+s,y+s),fill='#0f9488')
# place the art: scale and shift
k=1.08; ox,oy=-150,-70
a=art.resize((int(W*k),int(H*k)),Image.NEAREST)
def P(p): return (p[0]*k+ox,p[1]*k+oy)
# shadows
sh=Image.new('RGBA',(W,H),(0,0,0,0)); sd=ImageDraw.Draw(sh)
cf=[P(p) for p in m['carFoot']]
sd.polygon(cf,fill=(20,24,40,150))
sx,sy=P(m['seat']); sd.ellipse((sx-210,sy-10,sx+250,sy+150),fill=(20,24,40,140))
sh=sh.filter(ImageFilter.GaussianBlur(14))
bg.alpha_composite(sh)
# sticker outline round the art
al=a.split()[3]
canvas=Image.new('L',(W,H),0); canvas.paste(al,(ox,oy))
edge=canvas.filter(ImageFilter.MaxFilter(21))
white=Image.new('RGBA',(W,H),'#fffdf5'); white.putalpha(edge)
bg.alpha_composite(white)
layer=Image.new('RGBA',(W,H),(0,0,0,0)); layer.paste(a,(ox,oy)); bg.alpha_composite(layer)
# words
d=ImageDraw.Draw(bg)
big=ImageFont.truetype(F+'Barlow-700.ttf',250); small=ImageFont.truetype(F+'Barlow-700.ttf',76)
def word(t,x,y,f,fill,sh='#16202a',o=12):
    d.text((x+o,y+o),t,font=f,fill=sh); d.text((x,y),t,font=f,fill=fill)

tag=Image.new('RGBA',(520,120),(0,0,0,0)); td=ImageDraw.Draw(tag)
td.rounded_rectangle((0,0,519,119),18,fill='#16202a'); td.text((260,56),'(MOSTLY)',font=small,fill='#ffd23c',anchor='mm')

bg.convert('RGB').save('poster1_no_text.png')
