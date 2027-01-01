import sys,io; sys.path.insert(0,'.')
from glb import *
from PIL import Image
import glob
print('== 13 bed over rear tyre')
for f in sorted(glob.glob('ex/car_*.glb')):
    g=G(f); W=g.world(); wheels={}
    nm={i:g.j['nodes'][i].get('name','') for i in W}
    def anc(i):
        while i is not None: yield i; i=W[i][1]
    gd=g.j['extras'].get('gameData') or [n['extras']['gameData'] for n in g.j['nodes'] if 'gameData' in n.get('extras',{})][0]
    if f.endswith('keiTruck.glb'): print(list(gd)); print(json.dumps(gd.get('wheels',gd.get('suspension','')))[:1500])
    parts=[]
    for i,(M,par) in W.items():
        n=g.j['nodes'][i]
        if 'mesh' not in n: continue
        a=[nm[k] for k in anc(i)]
        vis=all(g.j['nodes'][k].get('extensions',{}).get('KHR_node_visibility',{}).get('visible',True) for k in anc(i))
        for p in g.j['meshes'][n['mesh']]['primitives']:
            P=g.acc(p['attributes']['POSITION']).astype('f8')@M[:3,:3].T+M[:3,3]; I=g.acc(p['indices'])[:,0].reshape(-1,3); parts.append((a,vis,P,I))
    wh=[(a,P) for a,v,P,I in parts if v and any('wheel' in x.lower() for x in a[:4])]
    body=[(a,P,I) for a,v,P,I in parts if v and not any('wheel' in x.lower() for x in a)]
    if not wh: print(f,'no wheels',[x[0][:3] for x in parts[:5]]);continue
    # group by top wheel ancestor
    G4={}
    for a,P in wh:
        k=[x for x in a if 'wheel' in x.lower()][-1]; G4.setdefault(k,[]).append(P)
    for k,Ps in G4.items():
        P=np.vstack(Ps); lo,hi=P.min(0),P.max(0)
        c=(lo+hi)/2; top=hi[1]
        # min body height over a patch round tyre's top, sample points inside triangles
        best=9
        for a,B,I in body:
            T=B[I]; 
            for u in np.linspace(0,1,9):
                for v in np.linspace(0,1-u,max(2,int(9*(1-u)))):
                    q=T[:,0]*(1-u-v)+T[:,1]*u+T[:,2]*v
                    m=(abs(q[:,0]-c[0])<.06)&(q[:,2]>lo[2]+.01)&(q[:,2]<hi[2]-.01)&(q[:,1]>c[1])
                    if m.any():
                        j=q[m][:,1].min()
                        if j<best: best=j; who=a[:2]
        print(f[7:-4],k,'top %.3f'%top,'clear above %.3f'%(best-top),who,'x span',(hi-lo).round(2))
