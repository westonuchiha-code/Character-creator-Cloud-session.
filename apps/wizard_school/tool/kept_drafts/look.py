import json,struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n])
N=g['nodes']; ex=g['scenes'][0].get('extras') or g.get('extras') or g['asset'].get('extras') or {}
tri=0
for i,x in enumerate(N):
    e=x.get('extras') or {}
    if 'school' in x.get('name','') and not x['name'].startswith('fc'):
        t=sum(g['accessors'][p['indices']]['count']//3 for p in g['meshes'][x['mesh']]['primitives']) if 'mesh' in x else 0
        tri+=t
        print(x['name'],'tris',t,'t',x.get('translation'),'r',x.get('rotation'),json.dumps(e)[:420])
print('triangles',tri)
for k,v in ex.items():
    if k=='solids':
        for s in v:
            if 'school' in json.dumps(s): print(json.dumps(s)[:260])
    elif k=='buildings': print([json.dumps(q)[:900] for q in v if 'school' in json.dumps(q)][:1])
print(list(ex))
