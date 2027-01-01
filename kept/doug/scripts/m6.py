import sys,io; sys.path.insert(0,'.')
from glb import *
print('== 9 gaps: near-miss vertices (0.2 to 20 mm apart) in rail meshes; 10 texel size')
for f in ['track_circuit','interchange','road_network','town_streets']:
    g=G(f'ex/{f}.glb')
    for n,nd,p,P,I in g.meshes():
        if not ('barriers' in n or 'rails' in n): continue
        U=np.unique(np.round(P,5),axis=0); 
        
        d=np.array([np.sort(np.linalg.norm(U-u,axis=1))[1] for u in U])
        m=(d>2e-4)&(d<.0065); print(f,n,'verts',len(U),'near misses',m.sum(), U[m][:3])
        uv=g.acc(p['attributes']['TEXCOORD_0']); e=np.linalg.norm(P[I[:,0]]-P[I[:,1]],axis=1); eu=np.linalg.norm(uv[I[:,0]]-uv[I[:,1]],axis=1); k=e>.05; print('   metres a repeat',np.percentile((e[k]/np.maximum(eu[k],1e-6)),[5,50,95]).round(3))
print('== 11')
g=G('ex/track_circuit.glb'); ex=g.j['extras']; t=ex['tracks'][0]; print(list(t))
