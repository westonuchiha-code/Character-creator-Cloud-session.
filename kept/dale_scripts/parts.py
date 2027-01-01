import json,sys,struct,collections,re
f=sys.argv[1]; c0,r0=int(sys.argv[2]),int(sys.argv[3])
des=json.load(open(sys.argv[4])); ty={o['id']:o['type'] for o in des['objects' if 'objects' in des else 'items']}
bt={b['id']:b['form']+'/'+b['ground']+str(b['floors']) for b in des['buildings']}
T=collections.Counter();M=collections.Counter();MT=collections.defaultdict(int);names=collections.Counter()
for a in(-1,0,1):
  for b in(-1,0,1):
    try:d=open(f'{f}/tiles/{c0+a}_{r0+b}.glb','rb').read()
    except: continue
    n=struct.unpack('<I',d[12:16])[0];g=json.loads(d[20:20+n]);mats=set()
    st=[(c,'') for k in g['scenes'][0]['nodes'] for c in g['nodes'][k].get('children',[])]
    while st:
        k,own=st.pop();q=g['nodes'][k];nm=q.get('name','')
        m=re.match(r'obj_(o\d+)$',nm)
        if m: own='O:'+ty.get(m[1],'?')
        elif re.match(r'(building|bld)_?',nm) and not own: own='B'
        elif not own: own=re.sub(r'[\d_]+.*','',nm) if not nm.startswith('street') else '_'.join(nm.split('_')[:2])
        if q.get('extensions',{}).get('KHR_node_visibility',{}).get('visible',True) is False: continue
        if 'mesh' in q:
            for p in g['meshes'][q['mesh']]['primitives']:
                t=g['accessors'][p['indices']]['count']//3;T[own]+=t;M[own]+=1
                mt=g['materials'][p['material']].get('name','?') if 'material' in p else '-'
                if mt not in mats: mats.add(mt);MT[own]+=1;names[re.sub(r'[~:].*','',mt)]+=1
        st+=[(c,own) for c in q.get('children',[])]
print(sum(T.values()),sum(M.values()))
for k,v in T.most_common(22):print(f'{k:28}{v:8}{M[k]:6}{MT[k]:5}')
print(collections.Counter({k:v for k,v in names.items()}).most_common(12))
