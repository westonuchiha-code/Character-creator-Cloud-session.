import json,struct,re,sys,collections
b=open(sys.argv[1],'rb').read()
n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);bin=b[28+n:]
A=j['accessors'];V=j['bufferViews'];N=j['nodes'];S={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1};C={5126:4,5125:4,5123:2,5121:1};F={5126:'f',5125:'I',5123:'H',5121:'B'}
def raw(k):
    a=A[k];v=V[a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);return bin[o:o+a['count']*S[a['type']]*C[a['componentType']]]
def data(k):
    r=raw(k);f=F[A[k]['componentType']];return struct.unpack('<%d%s'%(len(r)//C[A[k]['componentType']],f),r)
by={x.get('name'):x for x in N}
def show(x,d=0):
    m=x.get('mesh'); t=sum(A[p['indices']]['count']//3 for p in j['meshes'][m]['primitives']) if m is not None else 0
    e=x.get('extras',{});print(' '*d,x.get('name'),t,{k:v for k,v in e.items() if k in('visible','inStates','state','when','look','shownAt','states')})
    for c in x.get('children',[]): show(N[c],d+2)
def meshes(x,o,path=''):
    if 'mesh' in x:o[re.sub(r'(lab|home)_\d+','',x['name'])]=j['meshes'][x['mesh']]
    for c in x.get('children',[]): meshes(N[c],o,path)
    return o
P=sys.argv[2:]
show(by[P[0]])
a=meshes(by[P[0]],{});c=meshes(by[P[1]],{})
for k in a:
    if k in c:
        for q,(p,r) in enumerate(zip(a[k]['primitives'],c[k]['primitives'])):
            for at in p['attributes']:
                u,w=data(p['attributes'][at]),data(r['attributes'][at])
                print(k,at,len(u),'same' if u==w else 'diff %d max %g'%(sum(s!=t for s,t in zip(u,w)),max(abs(s-t) for s,t in zip(u,w))))
seen=set();tot=collections.Counter()
for x in N:
    if 'fence' in x.get('name','') and 'mesh' in x:
        for p in j['meshes'][x['mesh']]['primitives']:
            for at,k in list(p['attributes'].items())+[('IDX',p['indices'])]:
                a_=A[k];key=(a_['bufferView'],a_.get('byteOffset',0))
                if key not in seen: seen.add(key);tot[at]+=len(raw(k))
print({k:v//1024 for k,v in tot.items()},'KB unique')
