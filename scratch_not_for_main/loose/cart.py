from PIL import Image
import glob,sys
S='/tmp/claude-0/s/657987531631/scratchpad'
o=Image.new('RGB',(12*160,4*200*1+400))
y=0
for d in ('i1','i2'):
    l=sorted(glob.glob(f'{S}/{d}/dramaCartwheel_side_*.png')); n=len(l)
    for i in range(24):
        a=Image.open(l[min(n-1,int((i+.5)*n/24))]).convert('RGB').resize((400,400))
        if d=='i2': a=a.crop((0,60,400,400))
        o.paste(a.resize((160,136 if d=='i2' else 160)),(i%12*160,y+i//12*200))
    y+=400
for i,(d,v) in enumerate((('i1','front'),('i1','side'),('i2','front'),('i2','side'))):
    l=sorted(glob.glob(f'{S}/{d}/dramaFinger_{v}_*.png')); a=Image.open(l[int(len(l)*.55)]).convert('RGB'); w,h=a.size
    f=.3; x=int(w*(.52 if v=='front' else .5)); yy=int(h*.14)
    o.paste(a.crop((x,yy,x+int(w*f),yy+int(w*f))).resize((398,398),0),(i*400,800))
o.save(S+'/cart.png')
