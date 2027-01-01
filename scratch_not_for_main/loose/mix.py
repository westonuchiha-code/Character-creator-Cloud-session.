import sys
from PIL import Image
# mix.py out file[:n] ... : frames narrow, 8 across
out=sys.argv[1]; rows=[]
for a in sys.argv[2:]:
    im=Image.open('/tmp/claude-0/s/657987531631/scratchpad/st/'+a+'.png'); n=im.size[1]//270*4
    rows.append((im,n))
H=sum((n+7)//8*240 for _,n in rows); o=Image.new('RGB',(1920,H)); y=0
for im,n in rows:
    for i in range(n):
        o.paste(im.crop((i%4*480+110,i//4*270,i%4*480+370,i//4*270+270)).resize((240,240)),(i%8*240,y+i//8*240))
    y+=(n+7)//8*240
o.save('/tmp/claude-0/s/657987531631/scratchpad/st/'+out+'.png')
