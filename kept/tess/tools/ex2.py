import json,struct,sys,re,collections
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); N=j['nodes']
root=N[j['scenes'][0]['nodes'][0]]
print('root',root.get('translation'))
done=set()
for c in root['children']:
    n=N[c]; e=n.get('extras',{}); t=e.get('object') or re.sub(r'\d+','#',n['name'])
    if t in done: continue
    done.add(t)
    s=e.get('solids')
    kids=[N[k]['name'] for k in n.get('children',[])]
    if s is not None: print(t,n['name'],'solids',len(s),[(x['bottom'],x['top'],len(x['outline'])) for x in s][:5],kids[:3])
    elif not n['name'].startswith(('building','ground','path','edge')): print(t,{k:(v if len(json.dumps(v))<120 else '..') for k,v in e.items()},n.get('translation'),kids[:4],len(kids))
for nm in ('building_home','building_rival','building_lab'):
    n=[x for x in N if x['name']==nm]
    for x in n: print(nm,x.get('translation'),x.get('rotation'),[N[k]['name'] for k in x['children']][:3], 'solids' in x.get('extras',{}))
x=j.get('extras',{}); print({k:(v if len(json.dumps(v))<160 else '..') for k,v in x.items()})
