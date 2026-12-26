# The Polaroid version: the same picture, cropped square on the woman and the TV, in an instant-photo card.
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
im=Image.open('tv_perch.png').convert('RGB')
W,H=im.size; s=W; y=H-s-60
ph=im.crop((0,y,s,y+s)).resize((1000,1000),Image.LANCZOS)
ph=ImageEnhance.Contrast(ph).enhance(0.93); ph=ImageEnhance.Color(ph).enhance(0.95)
warm=Image.new('RGB',ph.size,'#fff3dc'); ph=Image.blend(ph,warm,0.07)
v=Image.new('L',(1000,1000),0); ImageDraw.Draw(v).ellipse((-220,-220,1220,1220),fill=255)
v=v.filter(ImageFilter.GaussianBlur(120)); dark=ImageEnhance.Brightness(ph).enhance(0.82)
ph=Image.composite(ph,dark,v)
card=Image.new('RGB',(1000+2*70,1000+70+270),'#fbf8f0')
d=ImageDraw.Draw(card); d.rectangle((66,66,70+1003,70+1003),fill='#e4dfd2')
card.paste(ph,(70,70))
d.rectangle((0,0,card.width-1,card.height-1),outline='#e6e1d5',width=3)
card.save('tv_perch_polaroid.png')
