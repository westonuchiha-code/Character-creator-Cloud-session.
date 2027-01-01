import json,struct,sys,glob
def J(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j, j.get('extras') or j['asset'].get('extras') or j['scenes'][0]['extras']
j,x=J(sys.argv[1]); r=x.get('railRuns')
print(list(r) if r else None)
if r:
    for q in r['runs']: print({k:v for k,v in q.items() if k!='sections'}, sum(s.get('open',False) for s in q['sections']))
    print(json.dumps(r['runs'][0]['sections'][0])); print(json.dumps(r['runs'][-1]['sections'][0]))
    print(json.dumps(r.get('kinds'))[:3500]); print(json.dumps(r.get('pieces'))[:3000])
