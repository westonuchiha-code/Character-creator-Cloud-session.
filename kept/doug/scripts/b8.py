import sys; sys.path.insert(0,'/tmp/claude-0/s/106461917821/scratchpad')
from glb import *
from PIL import Image, ImageDraw
g=G('ex/interchange.glb')
im=Image.new('RGB',(1500,700),'#203020'); d=ImageDraw.Draw(im)
col={'street_ground_phAsphalt':'#404048','street_ground_phAsphaltGrey':'#9a9aa0','street_ground_phPavement':'#c0a080','street_ground_phKerb':'#e0e0e0'}
import numpy as np
for i,n in enumerate(g.j['nodes']):
    if n.get('name') not in col or 'mesh' not in n: continue
    for p in g.j['meshes'][n['mesh']]['primitives']:
        P=np.array(g.acc(p['attributes']['POSITION'])).reshape(-1,3); I=np.array(g.acc(p['indices'])).reshape(-1,3)
        for t in I:
            q=P[t]; 
            for k,cx in enumerate((-21,21)):
                pts=[((v[0]-cx+7)*50+k*760,(v[2]+7)*50) for v in q]
                if min(a for a,_ in pts)>k*760+740 or max(a for a,_ in pts)<k*760: continue
                if min(a for a,_ in pts)<k*760-20 or max(a for a,_ in pts)>k*760+745: continue
                d.polygon(pts,fill=col[n['name']])
im.save('b8.png')
