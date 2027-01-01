import json,struct,sys,collections,re,hashlib,zlib
W={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16};SZ={5126:4,5123:2,5121:1,5125:4,5122:2}
for f in sys.argv[1:]:
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);A=j['accessors'];V=j['bufferViews'];B=b[28+n:]
    nm=[x.get('name','') for x in j['nodes']];sz=lambda i:SZ[A[i]['componentType']]*W[A[i]['type']]*A[i]['count']
    seen=set();g=collections.Counter();still=collections.Counter();ch=collections.Counter()
    for a in j['animations']:
        for c in a['channels']:
            s=a['samplers'][c['sampler']];x=nm[c['target']['node']];k='bend' if x.startswith('bend') else 'cloth' if x.startswith('cloth') else 'joint'
            ch[k]+=1
            for lab,i in((c['target']['path'],s['output']),('times',s['input'])):
                if i not in seen: seen.add(i);g[k+' '+lab]+=sz(i)
    L=lambda x:len(json.dumps(x,separators=(',',':')))
    print('\n==',f.split('/')[-1],'%.2f MB'%(len(b)/1e6),'zipped %.1f'%(len(zlib.compress(b,6))/1e6));print(' keys',{k:round(v/1e6,2) for k,v in g.most_common()},'channels',dict(ch))
    m=collections.Counter()
    for q in j['meshes']:
        for p in q['primitives']:
            for k,i in list(p['attributes'].items())+[('idx',p['indices'])]: m[k]+=sz(i)
    print(' mesh',{k:round(v/1e6,3) for k,v in m.items()})
    print(' json %.2f'%(n/1e6),{k:round(L(v)/1e6,2) for k,v in j.items() if L(v)>20000},'anim parts',{k:round(sum(L(a[k]) for a in j['animations'])/1e6,2) for k in('extras','samplers','channels')},'extras',sorted(((round(L(v)/1e6,3),k) for k,v in j['extras'].items()),reverse=True)[:5])
    ims=[(V[i['bufferView']]['byteLength'],i.get('name') or '',hashlib.md5(B[V[i['bufferView']]['byteOffset']:][:V[i['bufferView']]['byteLength']]).digest(),B[V[i['bufferView']]['byteOffset']:][:26]) for i in j['images']]
    d=collections.Counter();u=set();rep=0
    for z,na,h,_ in ims:
        d[re.split(r'[_@ ]',na)[0]]+=z
        if h in u: rep+=z
        u.add(h)
    print(' pictures',len(ims),'%.2f MB'%(sum(x[0] for x in ims)/1e6),'repeated %.2f'%(rep/1e6),{k:round(v/1e6,2) for k,v in d.most_common(9)},'colour type',collections.Counter((x[3][25],struct.unpack('>I',x[3][16:20])[0]) for x in ims).most_common(4))
    u=set();rep=0;tot=0
    for v in V:
        x=B[v['byteOffset']:v['byteOffset']+v['byteLength']];h=hashlib.md5(x).digest();tot+=len(x)
        if h in u: rep+=len(x)
        u.add(h)
    print(' views',len(V),'%.2f'%(tot/1e6),'whole views repeated %.2f'%(rep/1e6),'accessors',len(A))
