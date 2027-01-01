import json,struct,sys,hashlib,collections,re,zlib
import numpy as np
SZ={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4};TN={5121:'u8',5123:'u16',5125:'u32',5126:'f32',5120:'i8',5122:'i16'};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
DT={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}
for f in sys.argv[1:]:
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]; A=j['accessors']; V=j['bufferViews']
    def raw(i):
        a=A[i]; v=V[a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); s=SZ[a['componentType']]*N[a['type']]; assert v.get('byteStride') in (None,s); return B[o:o+s*a['count']],a
    def h(x): return hashlib.md5(x).digest()
    print('\n==',f.split('/')[-1],'%.1f MB'%(len(b)/1e6),'json %.1f'%(n/1e6),'meshes',len(j['meshes']),'nodes',len(j['nodes']),'mesh refs',sum('mesh' in x for x in j['nodes']),'accessors',len(A),'images %.1f MB'%(sum(V[i['bufferView']]['byteLength'] for i in j.get('images',[]))/1e6))
    att=collections.Counter();typ={};verts=0;idx=0;tris=0;K=[]
    used=collections.Counter()
    for m in j['meshes']:
        full=[];shape=[];sz=0;csz=0;nv=0;pn=[]
        for p in m['primitives']:
            for k,i in sorted(p['attributes'].items()):
                r,a=raw(i); used[i]+=1; att[k]+=len(r); typ[k]=TN[a['componentType']]+'x'+str(N[a['type']])+(' norm' if a.get('normalized') else ''); sz+=len(r); full.append(h(r))
                if k.startswith('COLOR'): csz+=len(r)
                else: shape.append(h(r))
                if k=='POSITION': nv+=a['count']; P=np.frombuffer(r,'<f4').reshape(-1,3); pn.append(np.round(P-P.mean(0),3).tobytes())
            r,a=raw(p['indices']); used[p['indices']]+=1; idx+=len(r); tris+=a['count']//3; typ['idx '+TN[a['componentType']]]=typ.get('idx '+TN[a['componentType']],0)+len(r); sz+=len(r); full.append(h(r)); shape.append(h(r))
            full.append(p.get('material')); shape.append(p.get('material'))
        verts+=nv; K.append((m.get('name') or '',tuple(full),tuple(shape),sz,csz,nv))
    tot=sum(k[3] for k in K); print('  mesh bytes %.1f MB'%(tot/1e6),'verts',verts,'tris',tris,'verts/tri %.2f'%(verts/max(tris,1)),'accessors shared',sum(v>1 for v in used.values()),'bytes/vertex %.0f'%((tot-idx)/verts))
    print('  attrs',{k:(typ[k],'%.1f MB'%(v/1e6)) for k,v in att.items()},{k:'%.1f MB'%(v/1e6) for k,v in typ.items() if k.startswith('idx')})
    for lab,q in(('same in everything incl. baked light',1),('same shape, own baked light',2)):
        g=collections.defaultdict(list)
        for k in K:g[k[q]].append(k)
        d=sum(sum(x[3] for x in v[1:]) for v in g.values()); dc=sum(sum(x[3]-x[4] for x in v[1:]) for v in g.values())
        print('  %s: %d distinct, %d copies, %.1f MB repeated%s'%(lab,len(g),len(K)-len(g),d/1e6,'' if q==1 else ', of that %.1f MB not light'%(dc/1e6)))
        if q==2:
            for v in sorted(g.values(),key=lambda v:-sum(x[3]-x[4] for x in v[1:]))[:8]: print('      x%d %.0f kB each  %s'%(len(v),v[0][3]/1e3,v[0][0][:60]), 'distinct lights',len({x[1] for x in v}))
    fam=collections.defaultdict(lambda:[0,0,0])
    ow={}
    for x in j['nodes']:
        if 'mesh' in x: ow[x['mesh']]=x.get('name','')
    for i,k in enumerate(K):
        nm=re.sub(r'\d+','#',ow.get(i,''))
        fam[nm][0]+=1;fam[nm][1]+=k[3];fam[nm][2]+=k[5]
    for nm,(c,s,v) in sorted(fam.items(),key=lambda x:-x[1][1])[:9]: print('      by node %-42s x%-4d %.2f MB'%(nm[:42],c,s/1e6))
