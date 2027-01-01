import json,struct
b=open('assets/exports/town.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); N=j['nodes']
for x in N:
    e=x.get('extras',{})
    if 'Gate' in str(e.get('object')):
        print(x['name'],x['translation'],{k:v for k,v in e.items() if k not in('solids',)})
        for s in e['solids']: print('   ',s['bottom'],s['top'],[p for p in s['outline']][:4], {k:v for k,v in s.items() if k not in('outline','bottom','top')})
        for k in x['children']: print('   -',N[k]['name'],json.dumps(N[k].get('extras'))[:300],N[k].get('extensions'),[N[c]['name'] for c in N[k].get('children',[])])
