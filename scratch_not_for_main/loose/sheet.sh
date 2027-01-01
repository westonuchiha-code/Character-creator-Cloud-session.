S=/tmp/claude-0/s/657987531631/scratchpad
B="Realistic man,Large frame"
TIMES=0,0.5,0.95,1.4,1.8,2.8 BODIES="$B" CELL=330 bash $S/ph.sh | tail -1
MOVES=phoneListen VIEWS=fr,right,fl TIMES=0,1.5 ZOOM=0,0.72,0.03,0.7 BODIES="$B" CELL=330 bash $S/ph.sh | tail -1
MOVES=phoneTalk VIEWS=fl TIMES=0,0.4,1.0,2.1,2.8,3.6 ZOOM=0,0.72,0.03,0.7 BODIES="$B" CELL=330 bash $S/ph.sh | tail -1
MOVES=phoneHangUpLeft VIEWS=fl TIMES=0,0.8,1.3,1.7,2.1,2.6 BODIES="$B" CELL=330 bash $S/ph.sh | tail -1
cd $S/ph; python3 -c "
from PIL import Image,ImageDraw,ImageFont
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',30)
n=[('phonePickUp','Pick up'),('phoneListen','Listen (still, small nods)'),('phoneTalk','Talk'),('phoneHangUpLeft','Hang up (left hand)')]
i=[Image.open(a+'.png') for a,_ in n]
o=Image.new('RGB',(i[0].width,sum(x.height+44 for x in i)),(28,31,36));y=0;d=ImageDraw.Draw(o)
for a,(_,t) in zip(i,n):d.text((10,y+4),t,font=f,fill='white');o.paste(a,(0,y+44));y+=a.height+44
o.save('phone_calls_2.png');print(o.size)"
