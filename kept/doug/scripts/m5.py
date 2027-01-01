import sys,io; sys.path.insert(0,'.')
from glb import *
import glob
for f in sorted(glob.glob('ex/car_*.glb')):
    g=G(f); W=g.world(); nm={i:g.j['nodes'][i].get('name','') for i in W}
    def anc(i):
        o=[]
        while i is not None: o.append(i); i=W[i][1]
        return o
    gd=[n['extras']['gameData'] for n in g.j['nodes'] if 'gameData' in n.get('extras',{})]; gd=gd[0] if gd else g.j['extras']['gameData']
    if 'keiTruck' in f: print(json.dumps(gd['drive'])[:1800]); print([nm[i] for i in W if 'wheel' in nm[i]][:20]); print({k:(json.dumps(v)[:300]) for k,v in g.j['extras'].items() if 'heel' in json.dumps(v)[:3000]})
    rows={}
    H={}
    for i,(M,par) in W.items():
        n=g.j['nodes'][i]
        if 'mesh' not in n: continue
        a=anc(i)
        if not all(g.j['nodes'][k].get('extensions',{}).get('KHR_node_visibility',{}).get('visible',True) for k in a): continue
        w=[nm[k] for k in a if nm[k].startswith('wheel.')]
        for p in g.j['meshes'][n['mesh']]['primitives']:
            P=g.acc(p['attributes']['POSITION']).astype('f8')@M[:3,:3].T+M[:3,3]; I=g.acc(p['indices'])[:,0].reshape(-1,3)
            if w: H.setdefault(w[-1],[]).append(P)
            else: rows.setdefault(nm[i],[]).append(P[I])
    for k,Ps in sorted(H.items()):
        P=np.vstack(Ps); lo,hi=P.min(0),P.max(0); c=(lo+hi)/2; R=(hi[1]-lo[1])/2; res=[]
        for name,Ts in rows.items():
            T=np.vstack(Ts); b=9
            for u in np.linspace(0,1,21):
                for v in np.linspace(0,1-u,max(2,int(21*(1-u)))):
                    q=T[:,0]*(1-u-v)+T[:,1]*u+T[:,2]*v; dz=q[:,2]-c[2]
                    m=(q[:,0]>lo[0]+.005)&(q[:,0]<hi[0]-.005)&(abs(dz)<R*.98)&(q[:,1]>c[1])
                    if m.any(): b=min(b,(q[m][:,1]-c[1]-np.sqrt(R*R-dz[m]**2)).min())
            if b<.3: res.append((round(b*100,1),name))
        print(f[7:-4],k,'R %.3f'%R,sorted(res)[:6])
