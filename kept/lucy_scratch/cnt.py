import json,struct,collections,re,sys
for f in sys.argv[1:]:
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); N=j['nodes'];A=j['accessors'];V=j['bufferViews']
    def tr(x): return sum(A[p['indices']]['count']//3 for p in j['meshes'][x['mesh']]['primitives']) if 'mesh' in x else 0
    c=collections.Counter()
    def w(i,k,top=False):
        x=N[i]
        if (x.get('extras')or{}).get('visible')==False: return
        nm=x.get('name',''); k=k or (None if top else re.sub(r'[\d]+.*$','',nm.replace('obj_','',1)))
        c[k]+=tr(x)
        for q in x.get('children',[]): w(q,k)
    w(j['scenes'][0]['nodes'][0],None,True)
    print(len(b),sum(c.values()),c.most_common(12)); 
    print('  images',sorted([(V[i['bufferView']]['byteLength']//1024,i.get('name')) for i in j['images']],reverse=True)[:12],len(j['images']))
    e=j['extras']; print('  ',e['size'],e['bounds'],{k:v for k,v in e['textureSizes'].items() if 'terrain' in k})
