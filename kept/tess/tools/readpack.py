# opens every file of a pack, checks pack.json against the disk, and says where the bytes go
import json,struct,sys,os,io,collections,hashlib,zlib,re
from PIL import Image
root=sys.argv[1]; pj=json.load(open(root+'/pack.json')); disk={}
for d,_,fs in os.walk(root):
    for f in fs: p=os.path.join(d,f); disk[os.path.relpath(p,root)]=os.path.getsize(p)
named={}; 
def walk(o,key=''):
    if isinstance(o,dict):
        if isinstance(o.get('file'),str): named.setdefault(o['file'],o.get('bytes') if isinstance(o.get('bytes'),int) else None)
        if isinstance(o.get('body'),str) and '/' in o['body']: named.setdefault(o['body'],None)
        if isinstance(o.get('room'),str): named.setdefault(o['room'],None)
        if isinstance(o.get('files'),dict):
            for k,v in o['files'].items(): named[k]=v
        for k,v in o.items(): walk(v,k)
    elif isinstance(o,list):
        for v in o: walk(v,key)
walk(pj)
bad=[]
for f,n in named.items():
    if f not in disk: bad.append(('NAMED, NOT THERE',f))
    elif n is not None and n!=disk[f]: bad.append(('SIZE WRONG',f,n,disk[f]))
un=collections.Counter(re.sub(r'/[^/]*$','/',f) for f in disk if f not in named and f!='pack.json')
print(root.split('/')[-1],'files',len(disk),'%.1f MB'%(sum(disk.values())/1e6),'things',len(pj['things']),'errors',[t for t in pj['things'] if any('rror' in k for k in t)])
print('named and right',len(named)-len(bad),'bad',bad[:20]); print('on disk, not named:',dict(un))
S={5121:1,5123:2,5125:4,5126:4,5120:1,5122:2};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
allv=collections.defaultdict(int); info=[]; ext=collections.Counter()
for f in sorted(disk):
    b=open(os.path.join(root,f),'rb').read(); ext[f.rsplit('.',1)[-1]]+=1
    try:
        if f.endswith('.json') or f.endswith('.fnt') and b[:1]==b'{': json.loads(b)
        elif f.endswith('.png'): Image.open(io.BytesIO(b)).load()
        elif f.endswith('.ttf'):
            from fontTools.ttLib import TTFont; TTFont(io.BytesIO(b)).getGlyphOrder()
        elif f.endswith('.glb'):
            assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
            n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]; V=j.get('bufferViews',[]); A=j.get('accessors',[])
            use={}
            for m in j.get('meshes',[]):
                for p in m['primitives']:
                    for i in list(p['attributes'].values())+([p['indices']] if 'indices' in p else [])+[x for t in p.get('targets',[]) for x in t.values()]: use[A[i]['bufferView']]='mesh'
            for a in j.get('animations',[]):
                for s in a['samplers']: use[A[s['input']]['bufferView']]='moves'; use[A[s['output']]['bufferView']]='moves'
            for s in j.get('skins',[]):
                if 'inverseBindMatrices' in s: use[A[s['inverseBindMatrices']]['bufferView']]='skin'
            for im in j.get('images',[]):
                v=V[im['bufferView']]; use[im['bufferView']]='pictures'; o=v.get('byteOffset',0); Image.open(io.BytesIO(B[o:o+v['byteLength']])).load()
            for a in A:
                v=V[a['bufferView']]; assert a.get('byteOffset',0)+S[a['componentType']]*N[a['type']]*a['count']<=v['byteLength'] or v.get('byteStride')
            c=collections.Counter({'json':n}); seen=set(); rep=0
            for i,v in enumerate(V):
                o=v.get('byteOffset',0); assert o+v['byteLength']<=len(B); c[use.get(i,'other')]+=v['byteLength']; h=hashlib.md5(B[o:o+v['byteLength']]).digest()
                if h in seen: rep+=v['byteLength']
                seen.add(h); allv[h]=v['byteLength']
            info.append((len(b),f,c,rep,len(j.get('animations',[])),len(j.get('images',[])),len(zlib.compress(b,6))))
    except Exception as e: bad.append(('WILL NOT OPEN',f,repr(e)[:200]))
print('opened',dict(ext),'problems',bad)
print('%-52s %7s | %s'%('model','MB','moves mesh pictures json other | repeated | clips pics | zipped'))
for n,f,c,rep,a,im,z in sorted(info,reverse=True)[:int(sys.argv[2]) if len(sys.argv)>2 else 14]:
    print('%-52s %7.2f | %5.2f %5.2f %5.2f %5.2f %5.2f | %5.2f | %d %d | %.2f'%(f[-52:],n/1e6,c['moves']/1e6,c['mesh']/1e6,c['pictures']/1e6,c['json']/1e6,(c['other']+c['skin'])/1e6,rep/1e6,a,im,z/1e6))
g=collections.Counter()
for f,n in disk.items(): g[f.split('/')[0]]+=n
print('by folder',{k:round(v/1e6,2) for k,v in g.most_common()})
