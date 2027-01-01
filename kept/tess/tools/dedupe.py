import json,struct,sys,hashlib,time
def load(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return b,json.loads(b[20:20+n]),b[28+n:]
SZ={5121:1,5123:2,5125:4,5126:4};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def run(f,mesh=False,light=True):
    b,j,B=load(f);t=time.time()
    seen={};out=bytearray();nv=[];vm={}
    acol={i for m in j['meshes'] for p in m['primitives'] for k,i in p['attributes'].items() if k.startswith('COLOR')}; vcol={j['accessors'][i]['bufferView'] for i in acol}
    for i,v in enumerate(j['bufferViews']):
        o=v.get('byteOffset',0); d=B[o:o+v['byteLength']]; k=(hashlib.sha1(d).digest(),v.get('target'),v.get('byteStride'))
        if not light and i in vcol:k=i
        if k not in seen:
            while len(out)%4: out.append(0)
            seen[k]=len(nv); w=dict(v,byteOffset=len(out)); nv.append(w); out+=d
        vm[i]=seen[k]
    # accessors: same view and same everything
    na=[];am={};sa={}
    for i,a in enumerate(j['accessors']):
        a=dict(a,bufferView=vm[a['bufferView']]);k=json.dumps(a,sort_keys=True)
        if k not in sa: sa[k]=len(na);na.append(a)
        am[i]=sa[k]
    for m in j['meshes']:
        for p in m['primitives']: p['indices']=am[p['indices']];p['attributes']={k:am[i] for k,i in p['attributes'].items()}
    for im in j.get('images',[]): im['bufferView']=vm[im['bufferView']]
    old=len(j['meshes'])
    if mesh:
        sm={};nm=[];mm={}
        for i,m in enumerate(j['meshes']):
            k=json.dumps(m['primitives'],sort_keys=True)
            if k not in sm: sm[k]=len(nm);nm.append(m)
            mm[i]=sm[k]
        j['meshes']=nm
        for x in j['nodes']:
            if 'mesh' in x:x['mesh']=mm[x['mesh']]
    j['bufferViews'],j['accessors']=nv,na; j['buffers'][0]['byteLength']=len(out)
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); out+=b'\0'*(-len(out)%4)
    g=struct.pack('<III',0x46546C67,2,28+len(js)+len(out))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(out),0x004E4942)+out
    return g,old,len(j['meshes']),len(js)
def content(raw):
    n=struct.unpack('<I',raw[12:16])[0]; j=json.loads(raw[20:20+n]);B=raw[28+n:]
    r=[]
    def g(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);return hashlib.sha1(B[o:o+a['count']*SZ[a['componentType']]*N[a['type']]]).digest()
    for x in j['nodes']:
        if 'mesh' in x: r.append((x.get('name'),[(sorted((k,g(i)) for k,i in p['attributes'].items()),g(p['indices']),p.get('material')) for p in j['meshes'][x['mesh']]['primitives']]))
    return r
for f in sys.argv[1:]:
    raw=open(f,'rb').read(); a,o,_,jn=run(f); s,_,_,_=run(f,light=False); m,_,k,_=run(f,True); assert content(raw)==content(a)==content(m)
    print('%-28s now %6.2f MB | shapes only %6.2f | shapes+baked light %6.2f (%.0f%%) | + shared meshes %6.2f, meshes %d -> %d | decoded the same: yes'%(f.split('/')[-1],len(raw)/1e6,len(s)/1e6,len(a)/1e6,100*len(a)/len(raw),len(m)/1e6,o,k))
    open('/tmp/scratch/rooms2/fixed_'+f.split('/')[-1],'wb').write(m)
