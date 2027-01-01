import json,struct,sys,re
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); N=j['nodes']
seen=set()
def walk(i,d,path):
    n=N[i]; nm=n.get('name',''); e=n.get('extras',{})
    key=re.sub(r'[\d]+','#',nm)
    if key not in seen and d<5:
        seen.add(key); print('  '*d+nm, n.get('translation'), n.get('rotation'), json.dumps(e)[:330], 'mesh' if 'mesh' in n else '', n.get('extensions',''))
    for c in n.get('children',[]): walk(c,d+1,path)
for r in j['scenes'][0]['nodes']: walk(r,0,'')
x=j.get('extras',{}); print({k:(v if len(json.dumps(v))<200 else '...') for k,v in x.items()})
