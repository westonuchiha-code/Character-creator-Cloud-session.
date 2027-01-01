import json,struct,sys,collections,zlib,io
import numpy as np
from PIL import Image
f=sys.argv[1];b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['accessors'];V=j['bufferViews'];B=b[28+n:];nm=[x.get('name','') for x in j['nodes']]
W={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16};DT={5126:'<f4',5123:'<u2',5121:'u1'}
def arr(i):
    a=A[i];o=V[a['bufferView']].get('byteOffset',0)+a.get('byteOffset',0);return np.frombuffer(B[o:],DT[a['componentType']],W[a['type']]*a['count']).reshape(-1,W[a['type']])
used=set()
for x in j['nodes']:
    if 'skin' in x and 'mesh' in x:
        sk=j['skins'][x['skin']]['joints']
        for p in j['meshes'][x['mesh']]['primitives']:
            J=arr(p['attributes']['JOINTS_0']);w=arr(p['attributes']['WEIGHTS_0']);used|={sk[k] for k in np.unique(J[w>0])}
allj={k for s in j['skins'] for k in s['joints']};un=sorted(nm[k] for k in allj-used);print('joints no skin follows:',un)
g=collections.Counter();seen={};js=0
usedacc=collections.Counter()
for a in j['animations']:
    for c in a['channels']:
        s=a['samplers'][c['sampler']];dead=nm[c['target']['node']] in un and nm[c['target']['node']].startswith('bend')
        for i in(s['input'],s['output']): seen.setdefault(i,True); seen[i]=seen[i] and dead
        js+=dead
d=sum(4*W[A[i]['type']]*A[i]['count'] for i,v in seen.items() if v);print('dead bend channels',js,'only-theirs keys %.2f MB'%(d/1e6),'json ~%.2f'%((js*105+sum(v for v in seen.values())*105)/1e6))
r=sum(16*A[i]['count'] for i,v in seen.items() if not v and A[i]['type']=='VEC4');print('rotation keys left %.2f MB; int16 saves %.2f'%(r/1e6,r/2e6))
def pack(im,adapt):
    a=np.asarray(im).astype(int);h,w,c=a.shape;row=a.reshape(h,-1);L=np.zeros_like(row);L[:,c:]=row[:,:-c];U=np.zeros_like(row);U[1:]=row[:-1];UL=np.zeros_like(row);UL[1:,c:]=row[:-1,:-c]
    p=L+U-UL;pa,pb,pc=abs(p-L),abs(p-U),abs(p-UL);pae=np.where((pa<=pb)&(pa<=pc),L,np.where(pb<=pc,U,UL));F=[row,row-L,row-U,row-(L+U)//2,row-pae];F=[(x%256).astype('u1') for x in F]
    best=10**9
    cands=[np.hstack([np.full((h,1),k,'u1'),F[k]]) for k in range(5)]
    c2=np.stack([np.abs(x.astype('i1').astype(int)).sum(1) for x in F]).argmin(0);cands.append(np.vstack([np.hstack([[k],F[k][y]]) for y,k in enumerate(c2)]).astype('u1'))
    for x in cands:
        for st in(0,1):
            z=zlib.compressobj(9,8,15,9,st);best=min(best,len(z.compress(x.tobytes())+z.flush()))
    return best+57
t0=t1=0;pal=0
ims=j['images'][::9]
for i in ims:
    v=V[i['bufferView']];x=B[v['byteOffset']:v['byteOffset']+v['byteLength']];im=Image.open(io.BytesIO(x));t0+=len(x);t1+=pack(im,1);pal+=len(im.getcolors(1<<20))<=256
print('pictures sample %d: %d to %d (%.1f%% less), 256 colours or fewer: %d'%(len(ims),t0,t1,100-100*t1/t0,pal))
q=Image.open(io.BytesIO(x));print(len(q.getcolors(1<<20)),q.size, x[:60])
