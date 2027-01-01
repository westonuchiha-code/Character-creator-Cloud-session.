import sys
from PIL import Image
D='/home/user/Character-creator-Cloud-session./review/world/drive/ui/'
a=[Image.open(D+f+'.png').convert('RGB') for f in sys.argv[3:]]; H=int(sys.argv[2])
a=[i.resize((int(i.size[0]*H/i.size[1]),H)) for i in a]
rows=[a[i:i+2] for i in range(0,len(a),2)]
W=max(sum(i.size[0]+10 for i in r) for r in rows); o=Image.new('RGB',(W,(H+10)*len(rows)))
for y,r in enumerate(rows):
    x=0
    for i in r: o.paste(i,(x,y*(H+10))); x+=i.size[0]+10
o.save(sys.argv[1])
