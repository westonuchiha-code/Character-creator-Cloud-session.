from PIL import Image,ImageDraw,ImageFont
P=[('sleeper','The old man in the road','Asleep across the road north'),('kin','His granddaughter','Beside the road, near him'),('hall','The one at the hall',"At the shut hall's door"),('pond','The pond watcher','At the edge of the pond'),('far_side','The one across the pond','On its far side, past a small tree'),('healer','By the healing house','Outside the healing house')]
B='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
f=ImageFont.truetype(B,30); g=ImageFont.truetype(B.replace('-Bold',''),23)
W=1000;H=1000
o=Image.new('RGB',(W*3,H*2),(112,120,124)); d=ImageDraw.Draw(o)
for i,(n,t,w) in enumerate(P):
  x=i%3*W; y=i//3*H
  a=[Image.open(f'town2_{n}_{k}.png').convert('RGB') for k in('front','back','face')]
  for k in(0,1): o.paste(a[k].resize((430,803)).crop((25,0,405,803)),(x+5+k*360,y+20))
  o.paste(a[2].resize((250,250)),(x+W-265,y+40))
  d.rectangle((x,y+H-120,x+W,y+H),fill=(38,42,46)); d.text((x+30,y+H-104),t,font=f,fill=(255,250,225)); d.text((x+30,y+H-58),w,font=g,fill=(205,210,205))
o.save('town_2_people_sheet.png')
