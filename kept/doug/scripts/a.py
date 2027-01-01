import sys,io,glob; sys.path.insert(0,'.')
from glb import *
from PIL import Image
for f in sorted(glob.glob('ex/*.glb')):
    g=G(f)
    for m in g.j['materials']:
        if m.get('alphaMode')!='BLEND': continue
        t=m.get('pbrMetallicRoughness',{}).get('baseColorTexture') or m.get('emissiveTexture')
        if not t: continue
        im=Image.open(io.BytesIO(g.view(g.j['images'][g.j['textures'][t['index']]['source']]['bufferView']))).convert('RGBA'); a=np.array(im)
        part=(a[...,3]>8)&(a[...,3]<247)
        if part.any(): print(f[3:],m['name'],im.size,'partial %.2f'%part.mean(),'mean colour there',a[part][:,:3].mean(0).round(),str(m.get('extras',{}).get('clear')))
