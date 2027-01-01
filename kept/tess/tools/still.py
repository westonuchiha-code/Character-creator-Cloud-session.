import json,struct,sys,collections
import numpy as np
for f in sys.argv[1:]:
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['accessors'];V=j['bufferViews'];B=b[28+n:];N=j['nodes'];rest={};st=collections.defaultdict(lambda:[0,True])
    for a in j['animations']:
        for c in a['channels']:
            s=a['samplers'][c['sampler']];i=s['output'];x=A[i];w={'VEC3':3,'VEC4':4}[x['type']];t=np.dtype({5126:'<f4',5122:'<i2'}[x['componentType']])
            v=np.frombuffer(B,t,x['count']*w,V[x['bufferView']]['byteOffset']+x['byteOffset']).reshape(-1,w).astype(float)
            if t.itemsize==2:v=v/32767
            k=(c['target']['node'],c['target']['path']);r=np.array(N[k[0]].get(k[1],[0,0,0,1] if w==4 else [0,0,0] if k[1]=='translation' else [1,1,1]))
            st[k][0]+=1;st[k][1]&=bool(np.abs(v-r).max()<1e-6)
    d=[(k,q[0]) for k,q in st.items() if q[1]];g=collections.Counter()
    for k,q in d:g[N[k[0]]['name'].split('_')[0]+' '+k[1]]+=1
    print(f.split('/')[-1],'channels',sum(q[0] for q in st.values()),'always at rest',sum(q for _,q in d),'json ~%.2f MB'%(sum(q for _,q in d)*105/1e6),dict(g))
