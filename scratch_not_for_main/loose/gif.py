import sys,glob
from PIL import Image,ImageDraw,ImageFont
S=sys.argv[1]
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',20)
def pair(id,i,lab=True):
    a=Image.open(f'{S}/gb/{id}_{i:03d}.png').convert('RGB');b=Image.open(f'{S}/ga/{id}_{i:03d}.png').convert('RGB')
    im=Image.new('RGB',(970,510),(28,31,36));im.paste(a,(0,30));im.paste(b,(490,30))
    d=ImageDraw.Draw(im);d.text((8,4),f'Before   {i/30:.2f} s',font=F,fill=(240,240,240));d.text((498,4),'After',font=F,fill=(240,240,240));return im
for id,lo,hi,name in(('throwWindup',24,52,'Mini, big'),('energyHand',10,28,'Mini'),('selectIdle',12,34,'Small')):
    fr=[pair(id,i) for i in range(lo,hi)]
    fr[0].save(f'{S}/{id}_before_after.gif',save_all=True,append_images=fr[1:],duration=[100]*(len(fr)-1)+[700],loop=0)
    c=Image.new('RGB',(240*8,490))
    k={'throwWindup':35,'energyHand':14,'selectIdle':18}[id]
    for j in range(8):
        for r,d in enumerate(('gb','ga')):
            c.paste(Image.open(f'{S}/{d}/{id}_{k+j:03d}.png').convert('RGB').resize((240,240)),(240*j,r*245))
    c.save(f'{S}/{id}_strip.png')
