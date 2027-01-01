import json,glob,struct
from PIL import Image
S='/tmp/claude-0/s/295714559589/scratchpad/'
rows=[]
for f in sorted(glob.glob('assets/exports/effects/*.json')):
  d=json.load(open(f)); print(f.split('/')[-1], {k:d.get(k) for k in('frameWidth','frameHeight','frameCount','columns','rows','fps','loop','blend','billboardMetres','pivot','aimDegrees','endingFrames')})
  im=Image.open(f.replace('.vfx.json','.png')).convert('RGBA'); w=d['frameWidth'];h=d['frameHeight'];n=d['frameCount'];c=d['columns']
  row=Image.new('RGBA',(8*130,130),(60,110,60,255))
  for i in range(8):
    k=i*(n-1)//8; t=im.crop((k%c*w,k//c*h,k%c*w+w,k//c*h+h)).resize((128,128*h//w),0).crop((0,0,128,128)); row.alpha_composite(t,(i*130,0))
  rows.append(row)
o=Image.new('RGB',(1040,130*len(rows)))
for i,r in enumerate(rows): o.paste(r.convert('RGB'),(0,i*130))
o.save(S+'fx.png')
b=open('assets/exports/yard.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); print(j['extras'].get('breakables')); print([(i,x['name'],x.get('children'),x.get('translation')) for i,x in enumerate(j['nodes']) if 'crate' in x['name']])
