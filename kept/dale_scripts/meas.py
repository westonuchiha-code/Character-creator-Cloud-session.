import os,sys,zlib,collections,re
root=sys.argv[1]
tot=collections.defaultdict(lambda:[0,0,0])
def cat(t,p):
    n=os.path.basename(p)
    if p.startswith('work/'): return 'work (not shipped)'
    if p.endswith('.md') : return None
    if p.startswith('pictures/'): return 'pictures'
    if '.wet.' in n or n.endswith('.wet.glb'): return 'rain'
    time='day'
    m=re.search(r'\.(dawn\.lightsoff|dawn|dusk|night)\.glb$',n)
    if m: time=m.group(1)
    kind='tiles'
    if '.far.' in n or p.startswith('far/'): kind='far'
    elif n.startswith(('sky','pieces','backdrop')): kind='sky+pieces'
    elif n.endswith('.json'): return 'map,race' if not 'design' in n else 'design.json'
    return kind+' '+time
for t in ['switchback','ridge_run','west_pass','east_pass','rally']:
    s=collections.defaultdict(lambda:[0,0,0])
    for d,_,fs in os.walk(f'{root}/{t}'):
        for f in fs:
            p=os.path.join(d,f); r=os.path.relpath(p,f'{root}/{t}'); c=cat(t,r)
            if not c: continue
            b=open(p,'rb').read(); z=len(b) if f.endswith('.png') else min(len(b),len(zlib.compress(b,6)))
            for a in (s[c],tot[c]): a[0]+=1;a[1]+=len(b);a[2]+=z
    sh=[v for k,v in s.items() if 'work' not in k]
    print(t,'shipped %.1f MB, zipped %.1f'%(sum(v[1] for v in sh)/1e6,sum(v[2] for v in sh)/1e6))
for k,v in sorted(tot.items()): print('%-24s %5d %8.1f %8.1f'%(k,v[0],v[1]/1e6,v[2]/1e6))
sh=[v for k,v in tot.items() if 'work' not in k]
print('ALL %.1f %.1f'%(sum(v[1] for v in sh)/1e6,sum(v[2] for v in sh)/1e6))
