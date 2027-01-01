import sys; sys.path.insert(0,'.')
from glb import *
for f in ['town_streets','interchange','road_network','track_circuit']:
    g=G(f'ex/{f}.glb'); print('==',f, list(g.j), 'asset',str(g.j['asset'])[:200]);
    for src,o in [('asset',g.j['asset'].get('extras',{})),('root',g.j.get('extras',{}))]+[('scene',s.get('extras',{})) for s in g.j['scenes']]+[('node '+n.get('name',''),n['extras']) for n in g.j['nodes'] if len(json.dumps(n.get('extras',{})))>4000]:
        print(' ',src,len(json.dumps(o)),list(o)[:60])
g=G('ex/town_streets.glb')
def find(o,k,path=''):
    if isinstance(o,dict):
        for a,v in o.items():
            if a==k: yield path+'/'+a,v
            yield from find(v,k,path+'/'+a)
    elif isinstance(o,list):
        for i,v in enumerate(o): yield from find(v,k,path+f'/{i}')
for f in ['town_streets','interchange','road_network']:
    g=G(f'ex/{f}.glb')
    for p,r in list(find(g.j,'roads')):
        if not isinstance(r,list): continue
        print(f,p,len(r),list(r[0]))
        for x in r:
            for b in x.get('bridges',[]): print('  bridge',x.get('id'),json.dumps(b)[:700])
            L=x.get('lanes',[]); 
            for l in L[:2]:
                if isinstance(l,dict): print('  lane',x.get('id'),{k:(str(v)[:120]) for k,v in l.items()})
    print([ (p,str(v)[:200]) for p,v in list(find(g.j,'full'))[:4]])
