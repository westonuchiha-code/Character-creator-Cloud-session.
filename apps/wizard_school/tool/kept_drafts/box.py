import json,struct
b=open('assets/exports/things.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
i=next(k for k,x in enumerate(j['nodes']) if x.get('name')=='obj_sgMonitor1'); print(j['nodes'][i].get('scale'))
m=[]
def w(k):
    x=j['nodes'][k]
    if 'mesh' in x: m.extend(j['accessors'][p['attributes']['POSITION']] for p in j['meshes'][x['mesh']]['primitives'])
    for c in x.get('children',[]): w(c)
w(i); print([round(max(a['max'][d] for a in m)-min(a['min'][d] for a in m),3) for d in range(3)])
