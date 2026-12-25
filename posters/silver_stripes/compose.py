# Silver stripes poster: four pictures of one Car Creator coupe (main view and three close-ups) on a
# navy and blue graphic layout: three slanted strips above, the whole car below. No words.
from PIL import Image, ImageDraw
W,H=1400,1800
out=Image.new('RGB',(W,H),'#0b1238')
d=ImageDraw.Draw(out)
# blue slashes behind
d.polygon([(0,330),(W,150),(W,1020),(0,1200)],fill='#1c3fd0')
d.polygon([(0,1420),(W,1240),(W,1330),(0,1510)],fill='#2a5cff')
def strip(name,x0,x1,top,bot,lean=110):
    quad=[(x0+lean,top),(x1+lean,top),(x1,bot),(x0,bot)]
    mask=Image.new('L',(W,H),0); ImageDraw.Draw(mask).polygon(quad,fill=255)
    panel=Image.new('RGB',(W,H),'#e9edf5')
    pd=ImageDraw.Draw(panel); pd.polygon([(x0,bot-360),(x1+lean,bot-520),(x1+lean,bot),(x0,bot)],fill='#3f6cf0')
    im=Image.open(f'p13/{name}.png').convert('RGBA'); im=im.crop(im.getbbox())
    bw,bh=x1+lean-x0,bot-top
    k=max(bw/im.width,bh/im.height)*1.02
    im=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS)
    panel.paste(im,(x0+(bw-im.width)//2,top+(bh-im.height)//2),im)
    out.paste(panel,(0,0),mask)
    ImageDraw.Draw(out).line(quad+[quad[0]],fill='#0b1238',width=10)
strip('lamp',70,430,90,980); strip('wheel',490,850,90,980); strip('tail',910,1270,90,980)
car=Image.open('p13/main.png').convert('RGBA'); car=car.crop(car.getbbox())
k=1260/car.width; car=car.resize((1260,round(car.height*k)),Image.LANCZOS)
out.paste(car,((W-car.width)//2,H-90-car.height),car)
out.save('poster13_silver_stripes.png',optimize=True); print(out.size)
