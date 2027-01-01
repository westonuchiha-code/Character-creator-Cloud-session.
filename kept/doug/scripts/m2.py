import sys; sys.path.insert(0,'.')
from glb import *
import glob
print('== 1 engines')
for f in sorted(glob.glob('ex/car_*.glb')):
    g=G(f); js=json.dumps(g.j)
    def find(o,k):
        if isinstance(o,dict):
            if k in o: yield o[k]
            for v in o.values(): yield from find(v,k)
        elif isinstance(o,list):
            for v in o: yield from find(v,k)
    e=[x for x in find(g.j,'engine') if isinstance(x,dict) and 'powerKw' in x][0]; m=[x for x in find(g.j,'mass') if isinstance(x,dict) and 'kerbKg' in x][0]
    print(f[7:-4],e['id'],e['powerClass'],e['powerKw'],m['kerbKg'],'sources',set(str(x)[:40] for x in find(g.j,'driven')))
print('== 2,4,6')
for f in ['town_streets','interchange','road_network','track_circuit']:
    g=G(f'ex/{f}.glb'); rx={}
    for n in g.j['nodes']:
        for k in n.get('extras',{}): rx.setdefault(k,n)
    ex=[n for n in g.j['nodes'] if 'roads' in n.get('extras',{})] or [{'extras':g.j['scenes'][0].get('extras',{})}]
    top=ex[0]['extras']; print(f,'keys',sorted(top.keys()))
    for r in top.get('roads',[]):
        for b in r.get('bridges',[]): print('  bridge',r['id'],b['deck'], list(b))
    if 'roads' in top: r=top['roads'][0]; print('  road keys',list(r)); print('  size',top.get('size'),top.get('width'))
    for r in top.get('roads',[])[:2]:
        for l in r.get('lanes',[])[:1]: print('  lane',{k:(str(v)[:160]) for k,v in l.items()})
    bs=[n for n in g.j['nodes'] if n.get('name','').startswith('building')]
    print('  building nodes',[ (n['name'],list(n.get('extras',{}))) for n in bs[:3]])
    os=[n for n in g.j['nodes'] if n.get('name','').startswith('obj_')]
    if os: print('  obj',len(os),os[0]['name'],str(os[0].get('extras'))[:600])
