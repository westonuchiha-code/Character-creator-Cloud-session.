import sys
from PIL import Image, ImageDraw
S='/tmp/claude-0/s/954265419635/scratchpad/hands/wandfix2/'
n=sys.argv[1]; lab={'base':'e351b82','f5t':'f125082','copy':'now'}; ts=sys.argv[2].split(',')
i=[Image.open(S+'parts/%s_%s.png'%(n,t)).convert('RGB') for t in ts]
o=Image.new('RGB',(i[0].width,sum(x.height for x in i)));y=0
d=ImageDraw.Draw(o)
for x,t in zip(i,ts):
    o.paste(x,(0,y)); d.text((8,y+x.height//2),lab[t],fill=(255,220,120),font_size=22); y+=x.height
o.save(S+sys.argv[3])
