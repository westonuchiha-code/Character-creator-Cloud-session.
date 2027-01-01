import json,struct,sys
import numpy as np
b=open(sys.argv[1],'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['accessors'];V=j['bufferViews'];B=b[28+n:]
was={};
def arr(i):
    x=A[i];w={'VEC3':3,'SCALAR':1}[x['type']];return np.frombuffer(B,'<f4',x['count']*w,V[x['bufferView']]['byteOffset']+x['byteOffset']).reshape(-1,w)
for tol in(1e-4,3e-4):
    tot=new=0;seen=set()
    for a in j['animations'][::12]:
        for c in a['channels']:
            if c['target']['path']!='translation' or not j['nodes'][c['target']['node']]['name'].startswith('cloth'): continue
            s=a['samplers'][c['sampler']];
            if s['output'] in seen: continue
            seen.add(s['output']);t=arr(s['input'])[:,0];v=arr(s['output']);tot+=len(t);f=0;k=1
            for e in range(2,len(t)):
                m=np.arange(f+1,e);u=((t[m]-t[f])/(t[e]-t[f]))[:,None]
                if np.abs(v[f]+(v[e]-v[f])*u-v[m]).max()>tol: k+=1;f=e-1
            new+=k+1
    print('cloth places at %.1f mm: %d keys to %d (%.0f%%)'%(tol*1e3,tot,new,100*new/tot))
