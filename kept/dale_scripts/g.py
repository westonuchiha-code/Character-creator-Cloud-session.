import json,struct,sys,collections
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n])
if __name__=='__main__':
  for p in sys.argv[1:]:
    j=load(p); x=j['extras'] if 'extras' in j else j['asset'].get('extras') or j['scenes'][0].get('extras')
    print('==',p, {k:x.get(k) for k in('kind','width','depth','bounds')}, sorted(x)[:80])
    par={}
    for i,n in enumerate(j['nodes']):
        for c in n.get('children',[]): par[c]=i
    c=collections.Counter(); no=collections.Counter()
    for i,n in enumerate(j['nodes']):
        e=n.get('extras',{}) or {}
        if 'object' in e:
            k=e['object']; c['obj']+=1
            br='breaks' in (e.get('logic') or {})
            if 'solids' not in e: no[(k,br)]+=1
        if 'building' in e: print(n['name'],'solids' in e, 'building')
        if e.get('solids') and 'object' not in e: c['solidnode']+=1; c['solids']+=len(e['solids'])
        if 'wall' in e: c['wall']+=1
        if 'ramp' in e: print(n['name'],{k:v for k,v in e.items() if k!='solids'})
    print(c,no)
    print(json.dumps(next((n['extras']['solids'] for n in j['nodes'] if 'object' in (n.get('extras')or{}) and 'solids' in n['extras']),None))[:300])
