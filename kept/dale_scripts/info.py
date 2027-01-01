import json,struct,sys,collections
for f in sys.argv[1:]:
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
    x=j['extras']; ns=j['nodes']; acc=j['accessors']
    hid=0; tri=0; clear=0; prims=0; opaque=0
    vis=[True]*len(ns)
    def walk(i,v):
        global hid,tri,clear,prims
        node=ns[i]
        if (node.get('extensions',{}).get('KHR_node_visibility',{}).get('visible') is False): v=False
        vis[i]=v
        if 'mesh' in node:
            for p in j['meshes'][node['mesh']]['primitives']:
                t=acc[p['indices']]['count']//3 if 'indices' in p else acc[p['attributes']['POSITION']]['count']//3
                if v:
                    prims+=1; tri+=t
                    if j['materials'][p['material']].get('alphaMode')=='BLEND': clear+=t
                else: hid+=t
        for c in node.get('children',[]): walk(c,v)
    for r in j['scenes'][0]['nodes']: walk(r,True)
    print(f.split('/')[-1],'nodes',len(ns),'prims',prims,'tris',tri,'clear',clear,'hidden',hid,'mats',len(j['materials']),'imgs',len(j.get('images',[])),'textureFilter',x.get('textureFilter'),x['textureSize'], j.get('samplers'))
    if x['kind']=='room':
        print({k:x.get(k) for k in('width','depth','height','sky','skyFade','breakables')}.__repr__()[:900])
        print(json.dumps(x.get('timeOfDay'))[:1500]); print(json.dumps(x.get('weather'))[:300])
        sm=x['skidMarks']; print({k:(v['size'],v['suffix'],v['widthPerTyreWidth'],v['strip']) for k,v in sm['sets'].items()}, sm['materials'])
        c=collections.Counter(''.join(ch for ch in n['name'] if not ch.isdigit())[:22] for n in ns if 'mesh' in n); print(c.most_common(40))
        for r in x.get('roads',[]): print(r['id'],r.keys(),r.get('bridges') and r['bridges'][0])
    else:
        print([ (ns[i]['name'],ns[i].get('extras',{}).get('lamp')) for i in range(len(ns)) if vis[i] and ('mesh' in ns[i] or ns[i].get('extras',{}).get('wheel') or ns[i].get('extras',{}).get('steer'))][:80]); print([(m['name'],m.get('alphaMode')) for m in j['materials']])
