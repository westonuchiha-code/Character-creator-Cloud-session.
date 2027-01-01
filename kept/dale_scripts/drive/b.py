import json,struct,sys,math
def load(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j,b[28+n:]
C={5121:('B',1),5123:('H',2),5125:('I',4),5126:('f',4)}
def acc(j,bn,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t,s=C[a['componentType']]; k={'SCALAR':1,'VEC3':3}[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride') or s*k
    return [struct.unpack_from('<%d%s'%(k,t),bn,o+q*st) for q in range(a['count'])]
j,bn=load(sys.argv[1]); x=j.get('extras') or j['asset'].get('extras') or j['scenes'][0]['extras']
nn={n['name']:n for n in j['nodes']}
def geo(name):
    p=j['meshes'][nn[name]['mesh']]['primitives']; assert len(p)==1
    return acc(j,bn,p[0]['attributes']['POSITION']),[q[0] for q in acc(j,bn,p[0]['indices'])]
for r in x['railRuns']['runs']:
    s=r['sections'][len(r['sections'])//2]; P,I=geo(s.get('node') or r['node'])
    f,c=s['triangles']; fx,_,fz=s['front']; a=s['from'];b=s['to']
    pts=[P[i] for i in I[f*3:(f+c)*3]]
    d=[(p[0]-a[0])*fx+(p[2]-a[2])*fz for p in pts]; y=[p[1]-a[1] for p in pts]
    L=s['length']; al=[((p[0]-a[0])*(b[0]-a[0])+(p[2]-a[2])*(b[2]-a[2]))/L for p in pts]
    print(r['id'],r['kind'],r['solid'],'front %.2f..%.2f y %.2f..%.2f along %.2f..%.2f of %.2f'%(min(d),max(d),min(y),max(y),min(al),max(al),L),'line' in s)
for n in nn:
    if n.startswith('railpiece'):
        P,_=geo(n); print(n,[('%.2f..%.2f'%(min(p[k] for p in P),max(p[k] for p in P))) for k in range(3)])
