import json,os,subprocess,sys
S=os.path.dirname(os.path.abspath(__file__)); sys.argv=[sys.argv[0]]
src=open(S+'/build9.py').read(); src=src[src.index('def num('):src.index('kit={')]; exec(src)
names={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def key(n):
    if not isinstance(n,str): return n
    return names[n[0]]+n.count('#')-n[1:].count('b')+12*(int(n.lstrip('ABCDEFG#b'))+1)
def nm(k): return ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'][k%12]+str(k//12-1)
def sec(t):
    d={}
    for x in t.split():
        k,v=x.split('='); d[k]=num(v)
    return d
PLAY={'LINE':'A4:0:.5:.6;C5:.5:.25:.7;E5:.75:1:.95;D5:1.75:.25:.7;C5:2:.25:.7;B4:2.25:.75:.8;G4:3:.25:.6;A4:3.25:1.5:.9','HOLD':'C3:0:5:.8','HOLDC':chord(['C3','G3','Eb4'],0,5),'HIGH':'C5:0:3:.8','ONE':'C4:0:2:.9','SHORT':'C4:0:.5:.9;C4:1.1:.5:.7;G4:1.8:.6:.9','LOWP':chord(['C2','G2','C3'],0,3.4)+';'+chord(['Ab1','Eb2','C3'],3.6,3.4)}
E={'Pad':(.7,1.6),'Atmosphere':(1.2,2),'Strings':(.12,.4),'Voices':(.1,.5),'Winds':(.06,.25),'Brass':(.06,.3),'Organ':(.02,.15),'Bass':(.006,.12),'Lead':(.01,.18),'Keys':(.003,.4),'Pluck':(.002,.3),'Bells':(.002,1.2),'Patterns':(.005,.15),'Game effects':(.004,.35),'Machines':(.15,.5),'Drums':(.001,.15)}
vol=json.load(open(S+'/vol10.json')) if os.path.exists(S+'/vol10.json') else {}
git=set(x.split('/')[-1].split('.')[0] for x in subprocess.check_output(['git','ls-files','sounds'],text=True).split())
old={x['name'].lower() for x in json.loads(subprocess.check_output(['git','show','HEAD:./sounds/sounds.json'],text=True))}
def source(spec):
    p=spec.split('@'); j=json.load(open(f'sounds/{p[0]}.synth.json')); assert 'recording' not in j,p
    n=j['play'][0]; note=p[1] if len(p)>1 and p[1] else n['note']; ln=num(p[2]) if len(p)>2 else 4
    for k in ('format','about','kind','pad'): j.pop(k,None)
    def clean(o):
        if 'links' in o:
            o['links']=[l for l in o['links'] if l['from'] not in('padx','pady')]
            if not o['links']: o.pop('links')
    clean(j); [clean(o) for o in j.get('layers',[])+([j['second']] if 'second' in j else [])]
    whole=len(p)>3
    if not whole: j['play']=[{"note":note,"at":0,"for":ln,"velocity":.85}]
    return j,key(note)
def dump(j,ind='  '):
    out=[]
    for k,v in j.items():
        if k=='recording': t=dump(v,ind+'  ')
        elif k=='second': t=dump(v,ind+'  ')
        elif k=='layers': t='[\n'+',\n'.join(ind+'  '+dump(o,ind+'    ') for o in v)+'\n'+ind+']'
        elif k in('links','play'): t='[\n'+',\n'.join(ind+'  '+json.dumps(o) for o in v)+'\n'+ind+']'
        else: t=json.dumps(v)
        out.append(f'{ind}"{k}": {t}')
    return '{\n'+',\n'.join(out)+'\n'+ind[:-2]+'}'
ids=[]; seen=set()
for l in open(S+'/rows10.txt'):
    l=l.strip()
    if not l or l[0]=='#': continue
    i,n,k,a,sp,gr,rest=[x.strip() for x in l.split('|')]
    if i in git or n.lower() in old or i in seen: sys.exit('TAKEN '+i+' '+n)
    seen.add(i); made,root=source(sp); at,rl=E[k]; play=None; links=[]; extra={}; pads=None
    for x in rest.split(';'):
        x=x.strip()
        if not x: continue
        if x.startswith('play='): play=x[5:]; continue
        if play and ':' in x: play+=';'+x; continue
        if x.startswith('>'): 
            t=x[1:].split(); d={"from":t[0],"to":t[1],"by":num(t[2])}
            if len(t)>3: d["through"]=t[3]
            links.append(d); continue
        s,*r=x.split(None,1); extra.setdefault(s,{}).update(sec(r[0]) if r else {})
    j={"format":"synth-sound/1","name":n,"about":a,"kind":k,"recording":made,"voice":{"volume":vol.get(i,0)},"osc1":{"level":0},"rec":{"root":root},"grain":{"level":.8,**sec(gr)},
       "filter":{"type":"smooth_low","keys":0,"envelope":0,"cutoff":15000},"amp":{"attack":at,"sustain":1,"release":rl}}
    for s,d in extra.items(): j.setdefault(s,{}).update(d)
    used={x['to'] for x in links}
    px=[{"from":"padx","to":"grain.place","by":.3},{"from":"pady","to":"grain.scatter" if 'grain.spray' in used else "grain.spray","by":.25}]
    if k=='Drums' or 'rec' in extra and extra['rec'].get('level') : px=[{"from":"padx","to":"grain.place","by":.25},{"from":"pady","to":"filter.cutoff","by":-.35}]
    if k in('Bass','Lead','Keys','Winds','Strings','Organ','Brass','Voices','Pluck','Bells'): px[1]={"from":"pady","to":"filter.cutoff","by":-.35}
    if i=='swarm_of_arrows': px=[{'from':'padx','to':'grain.many','by':.3},{'from':'pady','to':'filter.cutoff','by':-.35}]
    if not any(x['from']=='wheel' for x in links): links.append({"from":"wheel","to":"grain.travel" ,"by":.25})
    j['links']=links+px
    t=play or (k if k in P else 'ONE'); t=PLAY.get(t,P.get(t,t)); j['play']=notes(t)
    if k in('Game effects','Machines','Atmosphere','Drums') and gr.find('keys=')<0:
        for q in j['play']: q['note']=nm(key(q['note'])+root-60)
    if gr.find('keys=')>=0:
        for q in j['play']: q['note']='C4'
    open(f'sounds/{i}.synth.json','w').write(dump(j)+'\n'); ids.append(i)
json.dump(ids,open(S+'/ids10.json','w')); json.dump(ids,open(S+'/ids9.json','w')); print(len(ids))
