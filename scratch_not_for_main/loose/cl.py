from PIL import Image
import glob
S='/tmp/claude-0/s/657987531631/scratchpad'
im=Image.new('RGB',(8*240,2*240))
L=[(d,id,v,k) for id,ks in (('dramaFinger',(26,40)),('dramaHideFace',(20,65))) for d in ('d1','e1') for k in ks for v in ('front','side')]
for i,(d,id,v,k) in enumerate(L):
    l=sorted(glob.glob(f'{S}/{d}/{id}_{v}_*.png'))
    a=Image.open(l[min(k,len(l)-1)]).convert('RGB'); w,h=a.size
    f=.3 if 'Fin' in id else .34
    x=int(w*(.52 if 'Fin' in id and v=='front' else .5-f/2)); y=int(h*.14)
    im.paste(a.crop((x,y,x+int(w*f),y+int(w*f))).resize((238,238),0),(i%8*240,i//8*240))
im.save(S+'/close8.png')
