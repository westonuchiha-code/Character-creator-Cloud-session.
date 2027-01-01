import json,struct,sys,collections,hashlib
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); base=28+n
bv=j['bufferViews']; acc=j['accessors']
SZ={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def data(a):
    a=acc[a]; v=bv[a['bufferView']]; o=base+v.get('byteOffset',0)+a.get('byteOffset',0)
    s=v.get('byteStride'); w=SZ[a['componentType']]*NC[a['type']]
    assert not s or s==w
    return b[o:o+w*a['count']]
by=collections.defaultdict(int); uniq=collections.defaultdict(dict)
for m in j['meshes']:
    for p in m['primitives']:
        for k,a in [*p['attributes'].items(),('INDEX',p['indices'])]:
            d=data(a); by[k]+=len(d); uniq[k][hashlib.md5(d).digest()]=len(d)
for k in by: print(k,by[k]//1024,'KB, unique',sum(uniq[k].values())//1024,'KB', acc[j['meshes'][0]['primitives'][0]['attributes'].get(k,0)]['componentType'])
img=sorted(((bv[i['bufferView']]['byteLength'],i.get('name'),i['mimeType']) for i in j['images']),reverse=True); print(img[:14])
