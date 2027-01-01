import json,struct,sys,collections,re,hashlib
import numpy as np
b=open(sys.argv[1],'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['accessors'];V=j['bufferViews'];B=b[28+n:]
W={'SCALAR':1,'VEC3':3,'VEC4':4}
def arr(i):
    a=A[i];w=W[a['type']];o=V[a['bufferView']].get('byteOffset',0)+a.get('byteOffset',0);return np.frombuffer(B[o:o+4*w*a['count']],'<f4').reshape(-1,w).astype(float)
nm=[x.get('name','') for x in j['nodes']]
def slerp(p,q,f):
    d=float(p@q); 
    if d<0:q=-q;d=-d
    if d>0.9999999: r=p*(1-f)[:,None]+q*f[:,None]
    else:
        th=np.arccos(min(1,d));r=(p*np.sin((1-f)*th)[:,None]+q*np.sin(f*th)[:,None])/np.sin(th)
    return r/np.linalg.norm(r,axis=1)[:,None]
def thin(t,v,rot,tol):
    N=len(t);keep=[0];fr=0
    for k in range(2,N):
        f=(t[fr+1:k]-t[fr])/(t[k]-t[fr]);g=slerp(v[fr],v[k],f) if rot else v[fr]*(1-f)[:,None]+v[k]*f[:,None]
        if np.abs(g-v[fr+1:k]).max()>tol: keep.append(k-1);fr=k-1
    keep.append(N-1);return keep
tols=[1e-6,1e-5,5e-5,1e-4,1e-3]
res=collections.defaultdict(lambda:collections.Counter())
seen=set()
for a in j['animations'][::6]:
    for c in a['channels']:
        s=a['samplers'][c['sampler']];x=nm[c['target']['node']];p=c['target']['path'];g=('bend' if x.startswith('bend') else 'cloth' if x.startswith('cloth') else 'joint')+' '+p
        o=B[V[A[s['output']]['bufferView']]['byteOffset']+A[s['output']].get('byteOffset',0):][:A[s['output']]['count']*4*W[A[s['output']]['type']]]
        h=hashlib.md5(o).digest();v=arr(s['output']);res[g]['now']+=len(o)
        if h in seen: res[g]['repeat']+=len(o);continue
        seen.add(h)
        if (v==v[0]).all(): res[g]['still']+=len(o);continue
        t=arr(s['input'])[:,0]
        for tol in tols:
            k=thin(t,v,p=='rotation',tol);res[g][tol]+=min(len(o),len(k)*(v.shape[1]*4+4)+130)
for g,c in res.items(): print(g,{k:round(v*6/1e6,2) for k,v in c.items()})
