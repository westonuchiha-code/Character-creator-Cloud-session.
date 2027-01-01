# out hairs : front and side and back at 3x
B=/tmp/claude-0/s/954265419635/scratchpad; bash $B/hq.sh $B/$1 $2 ${3:-false} $4 | tail -1
python3 - $1 <<'P'
import sys
from PIL import Image
B='/tmp/claude-0/s/954265419635/scratchpad/'
im=Image.open(B+sys.argv[1]+'/hair_1.png').convert('RGB').crop((0,56,99999,330)) if 0 else Image.open(B+sys.argv[1]+'/hair_1.png').convert('RGB')
im=im.crop((0,100,im.width,330)); w=872; n=-(-im.width//w)
o=Image.new('RGB',(w*2,n*460))
for i in range(n): o.paste(im.crop((i*w,0,(i+1)*w,230)).resize((w*2,460),1),(0,i*460))
o.save(B+'beard/z.png'); print(o.size)
P
