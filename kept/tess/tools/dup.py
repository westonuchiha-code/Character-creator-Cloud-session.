import json,struct,glob,os,collections
R=open('/tmp/scratch/race/pack_at.txt').read().strip()
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n])
for f in sorted(glob.glob(R+'/cars/*.glb')):
    g=load(f); ns=g['nodes']; by=collections.defaultdict(list)
    for i,n in enumerate(ns): by[n.get('name')].append(i)
    par={c:i for i,n in enumerate(ns) for c in n.get('children',[])}
    d={k:v for k,v in by.items() if len(v)>1}
    ops=[n['name'] for n in ns if (n.get('extras')or{}).get('opens')]
    dam={n for p in g['extras']['damage']['parts'].values() for l in p['nodes'].values() for n in l}
    print(os.path.basename(f),'opens',ops,'dups',sorted(d), 'dups in damage lists',sorted(set(d)&dam))
    if 'Hot' in f:
        for k,v in d.items():
            for i in v: print('  ',k,i,'mesh' in ns[i],'children',len(ns[i].get('children',[])),json.dumps(ns[i].get('extras'))[:160],'parent',ns[par[i]].get('name') if i in par else None)
