import json,struct,sys,collections
import numpy as np
b=open(sys.argv[1],'rb').read()
n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);bin=b[28+n:]
A=j['accessors'];V=j['bufferViews']
D={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'};N={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1}
def arr(k):
    a=A[k];v=V[a['bufferView']];return np.frombuffer(bin,D[a['componentType']],a['count']*N[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
G=collections.defaultdict(lambda:[0,0,0,0,0])
def raw(x): return np.ascontiguousarray(x).view(np.uint8).reshape(len(x),-1)
for m in j['meshes']:
    for p in m['primitives']:
        at=p['attributes'];ks=sorted(at)
        full=np.hstack([raw(arr(at[k])) for k in ks])
        nonor=np.hstack([raw(arr(at[k])) for k in ks if k!='NORMAL'])
        u=len(np.unique(full,axis=0));w=len(np.unique(nonor,axis=0))
        mat=j['materials'][p['material']]
        g=G[('PINE ' if m['name'].startswith('woods') else '')+mat['name']+(' 2sided' if mat.get('doubleSided') else '')]
        g[0]+=len(full);g[1]+=u;g[2]+=w;g[3]+=full.shape[1]*len(full);g[4]+=full.shape[1]*(len(full)-u)
print('%-34s %8s %8s %8s %8s %8s'%('material','verts','distinct','no-nrm','KB','repeatKB'))
for k,g in sorted(G.items(),key=lambda x:-x[1][3])[:22]: print('%-34s %8d %8d %8d %8d %8d'%(k,*g[:3],g[3]//1024,g[4]//1024))
print('total',*[sum(g[i] for g in G.values()) for i in range(5)])
