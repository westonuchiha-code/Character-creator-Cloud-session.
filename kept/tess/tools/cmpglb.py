import json,struct,sys,os,hashlib
A="apps/creature_collector/assets/exports/";B="/tmp/scratch/build_try/"+A
def load(p):
    d=open(p,'rb').read();n=struct.unpack('<I',d[12:16])[0];return json.loads(d[20:20+n]),d[28+n:]
def walk(a,b,p='',o=None):
    if type(a)!=type(b): o.append((p,str(a)[:60],str(b)[:60]))
    elif isinstance(a,dict):
        for k in sorted(set(a)|set(b)):
            if k not in a or k not in b: o.append((p+'/'+k,'has' if k in a else 'MISSING','has' if k in b else 'MISSING'))
            else: walk(a[k],b[k],p+'/'+k,o)
    elif isinstance(a,list):
        if len(a)!=len(b): o.append((p,'len %d'%len(a),'len %d'%len(b)))
        for i,(x,y) in enumerate(zip(a,b)): walk(x,y,p+'/%d'%i,o)
    elif a!=b: o.append((p,str(a)[:70],str(b)[:70]))
    return o
for n in ['fireCat','waterCrab','poisonMushroom','burningPanther','giantCrab','thornyGiant','town','road_1']:
    (ja,ba),(jb,bb)=load(A+n+'.glb'),load(B+n+'.glb')
    o=walk(ja,jb,'',[])
    va,vb=ja['bufferViews'],jb['bufferViews']
    d=[i for i,(x,y) in enumerate(zip(va,vb)) if ba[x.get('byteOffset',0):x.get('byteOffset',0)+x['byteLength']]!=bb[y.get('byteOffset',0):y.get('byteOffset',0)+y['byteLength']]]
    print('##',n,os.path.getsize(A+n+'.glb'),os.path.getsize(B+n+'.glb'),'json diffs',len(o),'views',len(va),len(vb),'differing views',len(d)); 
    for x in o[:6]: print('   ',x)
for e in ['blunt_heavy','coat_embers']:
    a,b=(json.load(open(r+'effects/'+e+'.vfx.json')) for r in (A,B)); o=walk(a,b,'',[]); print('##',e,len(o)); [print('   ',x) for x in o[:5]]
