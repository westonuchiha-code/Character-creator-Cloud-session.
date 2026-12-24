# Night poster: the creators' picture on black, a red sun, a wet-ground reflection and the title.
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import numpy as np
R='/home/user/Character-creator-Cloud-session./apps/'
both=Image.open('p5/both.png').convert('RGBA'); ch=Image.open('p5/char.png').convert('RGBA')
bx=both.getbbox(); cb=ch.getbbox()
W,H=1800,2250
sc=1500/(bx[2]-bx[0])
def fit(im): 
    c=im.crop(bx); return c.resize((round(c.width*sc),round(c.height*sc)),Image.NEAREST)
art=fit(both); ox=(W-art.width)//2-10; ground=1560; oy=ground-art.height
bg=Image.new('RGBA',(W,H),(10,9,12,255)); d=ImageDraw.Draw(bg)
# red sun behind her head
hx=ox+((cb[0]+cb[2])/2-bx[0])*sc-40; hy=oy+(cb[1]-bx[1])*sc+150; rad=400
d.ellipse((hx-rad,hy-rad,hx+rad,hy+rad),fill=(206,32,34,255))
# reflection on the wet ground
ref=art.transpose(Image.FLIP_TOP_BOTTOM)
a=np.array(ref).astype(float)
fade=np.clip(1-np.arange(a.shape[0])/ (a.shape[0]*0.55),0,1)[:,None]
a[...,3]*=fade*0.34
ref=Image.fromarray(a.astype('uint8')).filter(ImageFilter.GaussianBlur(3))
bg.alpha_composite(ref,(ox,ground-6))
# red light streaks from the lit tail lamps, straight down into the reflection
arr=np.array(fit(Image.open('p5/car.png').convert('RGBA'))); red=(arr[...,0]>200)&(arr[...,1]<90)&(arr[...,3]>0)
cols=np.where(red.any(0))[0]
st=Image.new('RGBA',(W,H),(0,0,0,0)); sd=ImageDraw.Draw(st)
for x in cols:
    for k in range(0,300,22):
        al=int(150*(1-k/300))
        sd.line((ox+x,ground+18+k,ox+x,ground+18+k+12),fill=(214,36,38,al))
bg.alpha_composite(st.filter(ImageFilter.GaussianBlur(1.2)))
bg.alpha_composite(art,(ox,oy))
d=ImageDraw.Draw(bg)
# title, slanted, with the katakana under it
f1=ImageFont.truetype(R+'character_creator/assets/fonts/Barlow-700.ttf',170)
f2=ImageFont.truetype(R+'comic_maker/assets/fonts/DotGothic16-Regular.ttf',58)
t=Image.new('RGBA',(1100,460),(0,0,0,0)); td=ImageDraw.Draw(t)
td.text((60,0),'KNIGHT',font=f1,fill=(244,241,234,255))
td.text((60,160),'RIDERS',font=f1,fill=(244,241,234,255))
t=t.transform(t.size,Image.AFFINE,(1,0.22,-60,0,1,0),Image.BICUBIC)
bg.alpha_composite(t,(70,150))
d.text((104,530),'ナイト・ライダーズ',font=f2,fill=(214,36,38,255))
d.line((104,612,560,612),fill=(244,241,234,255),width=3)
bg.convert('RGB').save('poster5_knight_riders.png',optimize=True)
print(bg.size,hx,hy)
