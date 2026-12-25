# Four panels stacked like the reference: each car-and-girl picture (the creators' own renders) on white,
# with a plain grey block behind it.
from PIL import Image
PW,PH=1200,640
out=Image.new('RGB',(PW,PH*4+40),'#ffffff')
for i in range(4):
    im=Image.open(f'p10/panel{i+1}.png').convert('RGBA')
    im=im.crop(im.getbbox())
    k=min(1040/im.width,580/im.height)
    im=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS)
    y0=20+PH*i
    x=(PW-im.width)//2; y=y0+PH-20-im.height
    # the grey block: wide, behind the upper part of the car, off to alternating sides
    gx0=40 if i%2==0 else 120; gx1=PW-120 if i%2==0 else PW-40
    block=Image.new('RGB',(gx1-gx0,round(im.height*0.62)),'#a9abb0')
    out.paste(block,(gx0,y+round(im.height*0.12)))
    out.paste(im,(x,y),im)
out.save('poster10_four_cars.png',optimize=True); print(out.size)
