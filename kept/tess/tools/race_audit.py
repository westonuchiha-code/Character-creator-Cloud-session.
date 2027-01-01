import json,struct,glob,os,math,sys
R=open('/tmp/scratch/race/pack_at.txt').read().strip()
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n])
pack=json.load(open(R+'/pack.json')); print('pack keys',list(pack)); 
for t in pack['things']:
    if t['kind']!='effect': print(t['kind'],t['name'],{k:(v if len(json.dumps(v))<90 else type(v).__name__+str(len(v))) for k,v in t.items() if k not in('kind','name')})
eff={os.path.basename(f)[:-9] for f in glob.glob(R+'/effects/*.vfx.json')}
rigs={os.path.basename(f)[:-15]:json.load(open(f)) for f in glob.glob(R+'/effects/*.racingrig.json')}
fr={os.path.basename(f)[:-13]:json.load(open(f)) for f in glob.glob(R+'/effects/*.firerig.json')}
print('effects',len(eff),'rigs',len(rigs),'firerigs',len(fr))
bad=[]
for n,r in {**rigs,**fr}.items():
    for c in r['cards']+r.get('trails',[]):
        if c['effect'] not in eff: bad.append((n,c['effect']))
    h=r.get('handOver')
    if h: print('handOver',n,h)
ch={c:load(f'{R}/characters/{c}.glb') for c in('Juno','Kei')}
for c,g in ch.items():
    x=g['extras']; an={a['name'] for a in g['animations']}
    print(c,'carSeats',len(x.get('carSeats',[])),'driverMoves',len(x.get('driverMoves',[])),'nofit',[(s['body'],s['seat'],s.get('why')) for s in x.get('carSeats',[]) if not s['fits']],'nogrip',[s['body'] for s in x.get('carSeats',[]) if 'right' in s['seat'] and 'front' in s['seat'] and not s['grips']])
    for s in x.get('carSeats',[]):
        if s['clip'] not in an: bad.append((c,s['clip']))
    from collections import Counter
    print(Counter((m['move'],m['marker']) for m in x['driverMoves']))
for f in sorted(glob.glob(R+'/cars/*.glb')):
    g=load(f); x=g['extras']; N={n['name']:n for n in g['nodes'] if 'name' in n}; nm=os.path.basename(f)
    need=lambda n,w: n in N or bad.append((nm,w,n))
    for p,d in x['damage']['parts'].items():
        for st,l in d['nodes'].items():
            if not l: bad.append((nm,p,st,'empty'))
            for n in l: need(n,'damage '+p)
    for w,d in x['tyres']['wheels'].items():
        for l in d['nodes'].values():
            for n in l: need(n,'tyre')
        print('  ',nm,w,'room',round(d['room'],3),round(d['roomInside'],3),'steers',d['steers'])if '-r' in sys.argv else 0
    for l in x['gameData']['lights']:
        need(l['node'],'light')
        if l.get('litNode'): need(l['litNode'],'lit')
    bo=x['racing']['breakOff']
    if isinstance(bo,dict) and nm.startswith('Hot'): print('breakOff',{k:type(v).__name__ for k,v in bo.items()}, json.dumps(bo)[:900])
    for b in (bo['pieces'] if isinstance(bo,dict) and 'pieces' in bo else bo if isinstance(bo,list) else []):
        for n in b['nodes']: need(n,'breakoff')
    op=[(n,N[n]['extras'].get('axis'),N[n]['extras'].get('openAngle',N[n]['extras'].get('slide'))) for n in N if (N[n].get('extras')or{}).get('opens')]
    print(nm,x['body'],'opens',[o[0] for o in op],'pipe',len(x['racing']['seats']['pipe']['tips']),'seats',x['seats'],'drive',x['gameData']['drive'],x['bay'].get('shownWhenOpen'))
    bodies={s['seat'] for s in ch['Juno']['extras']['carSeats'] if s['body']==x['body']}
    if bodies!={s['id'] if 'id' in s else s['node'].replace('seat_','') for s in x['gameData']['seats']}: bad.append((nm,'seats',bodies))
    for r in x['racing']['rigs'].values():
        if not any(k.startswith(r) for k in rigs): bad.append((nm,'rig',r))
t=load(glob.glob(R+'/rooms/Track*circuit.glb')[0]); x=t['extras']; k=x['tracks'][0]
print('room keys',list(x)); print({a:(v if len(json.dumps(v))<160 else type(v).__name__+str(len(v))) for a,v in k.items()})
N={n['name']:n for n in t['nodes'] if 'name' in n}
print('skid',{a:(v if len(json.dumps(v))<300 else type(v).__name__+str(len(v))) for a,v in x['skidMarks'].items()})
print(k['start']); print(k['grid'][:3]); print(k['boostZones'][0].keys(),k['rampZones'])
print('times',[ (l['name'],l['file'],l.get('fileLightsOff'),l['lightsOn']) for l in x['timeOfDay']['looks']], sorted(os.listdir(R+'/rooms')))
print('BAD',len(bad),bad[:30])
