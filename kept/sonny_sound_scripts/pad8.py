import json,re,glob,collections,sys
ids=set(json.load(open('SCRATCH/ids8.json')))
n=collections.Counter()
def g(j,s,k,d=0): return j.get(s,{}).get(k,d)
def tone(j):
    osc=[g(j,'osc1','level',.8),g(j,'osc2','level'),g(j,'osc3','level')]
    return max(osc),g(j,'fm','level'),g(j,'morph','level')
def picks(j,kind):
    if g(j,'string','level')>0:
        y=('room.mix',.4) if g(j,'room','mix')>0 else ('string.body',.6)
        return [{'from':'padx','to':'string.hard','by':.45},{'from':'pady','to':y[0],'by':y[1]}]
    o,fm,mo=tone(j); pitched=max(o,fm,mo)>.12
    x=('fm.depth',.3) if fm>.3 and g(j,'fm','depth',1)>=1.1 and o<.2 and mo<.2 and g(j,'mix','noise')<.3 else ('filter.cutoff',.22)
    y={'Bass':('dirt.drive',.3),'Lead':('echo.mix',.35),'Keys':('phaser.mix',.5),'Pluck':('echo.mix',.35),'Bells':('room.mix',.4),'Pad':('phaser.mix',.5),'Strings':('ensemble.mix',.5),'Brass':('filter.drive',.4),
       'Organ':('rotor.rate',.4) if g(j,'rotor','mix')>0 else ('room.mix',.4),'Voices':('vowel.place',.35) if g(j,'vowel','mix')>0 else ('room.mix',.4),'Winds':('room.mix',.4),'Patterns':('echo.mix',.35)}.get(kind) or (('voice.tune',.2) if pitched else ('filter.resonance',.35))
    return [{"from":"padx","to":x[0],"by":x[1]},{"from":"pady","to":y[0],"by":y[1]}]
def row(l): return json.dumps(l)
def nested(o):  # a layer or second sound, a section on a line each
    return '{\n'+',\n'.join('      '+json.dumps(a)+': '+json.dumps(b) for a,b in o.items())+'\n    }'
for f in sorted(glob.glob('sounds/*.synth.json')):
    if f.split('/')[-1].split('.')[0] not in ids: continue
    t=open(f).read(); j=json.loads(t); k=j['kind']; assert not any(l['from'][:3]=='pad' for l in j.get('links',[]))
    L=picks(j,k)
    if len(j.get('links',[]))>22: print('FULL',f); continue
    # top level
    rows=',\n'.join('    '+row(l) for l in L)
    if re.search(r'(?m)^  "links": \[\n',t):
        i=re.search(r'(?m)^  "links": \[\n',t).end(); e=t.index('\n  ]',i); t=t[:e]+',\n'+rows+t[e:]
    elif re.search(r'(?m)^  "links": \[.',t): print('INLINE',f); continue
    else:
        m=re.search(r'(?m)^  "(second|layers|play)": ',t); t=t[:m.start()]+'  "links": [\n'+rows+'\n  ],\n'+t[m.start():]
    j['links']=j.get('links',[])+L
    for sub in ('layers','second'):
        if sub not in j: continue
        each=j[sub] if sub=='layers' else [j[sub]]
        for o in each: o['links']=o.get('links',[])+[l for l in picks(o,k)]
        m=re.search(r'(?m)^  "'+sub+r'": [\[{]',t); close='\n  ]' if sub=='layers' else '\n  }'
        e=t.index(close,m.start())+len(close)
        new='  "layers": [\n    '+',\n    '.join(nested(o) for o in each)+'\n  ]' if sub=='layers' else '  "second": '+nested(each[0]).replace('\n      ','\n    ').replace('\n    }','\n  }')
        t=t[:m.start()]+new+t[e:]; n[sub]+=1
    assert json.loads(t)==j,f
    open(f,'w').write(t); n[tuple(l['to'] for l in L)]+=1
for a,b in n.most_common(): print(b,a)
f='sounds/rubber_twang.synth.json'; t=open(f).read(); open(f,'w').write(t.replace('"string.hard", "by": 0.45','"string.hard", "by": 0.25'))
