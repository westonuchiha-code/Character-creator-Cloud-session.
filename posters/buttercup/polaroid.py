from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
for i in range(1,5):
    im=Image.open(f'buttercup_angle{i}.png').convert('RGB')
    W,H=im.size; s=min(W,H); x=0 if i==3 else (W-s)//2; y=(H-s)//2
    ph=im.crop((x,y,x+s,y+s)).resize((1000,1000),Image.LANCZOS)
    # a slightly faded instant-photo look
    ph=ImageEnhance.Contrast(ph).enhance(0.93); ph=ImageEnhance.Color(ph).enhance(0.95)
    warm=Image.new('RGB',ph.size,'#fff3dc'); ph=Image.blend(ph,warm,0.07)
    # soft dark corners
    v=Image.new('L',(1000,1000),0); ImageDraw.Draw(v).ellipse((-220,-220,1220,1220),fill=255)
    v=v.filter(ImageFilter.GaussianBlur(120)); dark=ImageEnhance.Brightness(ph).enhance(0.82)
    ph=Image.composite(ph,dark,v)
    card=Image.new('RGB',(1000+2*70,1000+70+270),'#fbf8f0')
    d=ImageDraw.Draw(card); d.rectangle((66,66,70+1003,70+1003),fill='#e4dfd2')
    card.paste(ph,(70,70))
    d.rectangle((0,0,card.width-1,card.height-1),outline='#e6e1d5',width=3)
    card.save(f'buttercup_angle{i}_polaroid.png')
ims=[Image.open(f'buttercup_angle{i}_polaroid.png') for i in range(1,5)]
sh=Image.new('RGB',(1240,1420),'#888')
for i,im in enumerate(ims):
    t=im.copy(); t.thumbnail((600,700)); sh.paste(t,(15+(i%2)*615,10+(i//2)*705))
sh.save('polaroid_sheet.png')
