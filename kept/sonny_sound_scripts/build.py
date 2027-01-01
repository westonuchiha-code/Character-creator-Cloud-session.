import json,re,sys,os
S=os.path.dirname(os.path.abspath(__file__)); out='sounds/'
def num(v):
    try: f=float(v); return int(f) if f==int(f) else f
    except: return v
def notes(t):
    r=[]
    for n in t.split(';'):
        p=n.split(':'); r.append({"note":p[0],"at":num(p[1]),"for":num(p[2]),"velocity":num(p[3]) if len(p)>3 else .8})
    return r
def line(ns,step,ln,v=None): return ';'.join(f"{n}:{round(i*step,3)}:{ln}:{(v or [.8,.6,.7,.95])[i%len(v or [1]*4)]}" for i,n in enumerate(ns))
def chord(ns,at,ln,v=.7): return ';'.join(f"{n}:{round(at+i*.02,3)}:{ln}:{v}" for i,n in enumerate(ns))
P={
'Bass':"E1:0:.4:.9;E1:.5:.2:.6;G1:.75:.22:.8;A1:1:.7:1;E2:1.75:.2:.7;D2:2:.4:.9;B1:2.5:.2:.7;A1:2.75:.2:.6;E1:3:1:1",
'Lead':"E4:0:.4:.8;G4:.4:.2:.7;A4:.6:.6:.9;C5:1.25:.2:.7;B4:1.5:.4:.8;G4:2:.4:.7;D5:2.5:1.5:1",
'Winds':"E4:0:.5:.7;G4:.55:.3:.7;A4:.9:.8:.9;C5:1.75:.3:.7;B4:2.1:.6:.8;E5:2.75:1.6:.95",
'Pad':chord(['C3','G3','Bb3','D4','Eb4'],0,3.2)+';'+chord(['Ab2','Eb3','C4','G4'],3.4,3.2),
'Voices':chord(['C3','G3','C4','E4'],0,2)+';'+chord(['F3','A3','C4','F4'],2.1,2),
'Strings':chord(['C3','G3','E4','C5'],0,1.6)+';'+chord(['A2','E3','C4','A4'],1.7,1.6)+';'+chord(['F2','C4','F4','A4'],3.4,2),
'Brass':chord(['F3','Bb3','D4'],0,.35,.9)+';'+chord(['F3','Bb3','D4'],.5,.2,.7)+';'+chord(['G3','C4','E4'],.75,1.6,1),
'Organ':chord(['C3','G3','C4','E4'],0,1.4)+';'+chord(['F3','A3','C4','F4'],1.5,.7)+';'+chord(['G3','B3','D4','G4'],2.25,.7)+';'+chord(['C3','G3','C4','E4'],3,1.5),
'Keys':chord(['D2','A3','C4','F4'],0,1.8,.6)+';E4:.9:.3:.7;G4:1.2:.3:.8;A4:1.5:.5:.95;'+chord(['G2','F3','B3','D4'],2.1,1.9,.75)+';C5:2.8:.3:.7;B4:3.1:.9:1',
'Pluck':line(['A3','E4','A4','C5','B4','G4','E4','D4','C4','E4','G4','B4','A4'],.22,.2),
'Bells':"C5:0:.3:.8;G5:.4:.3:.6;E5:.8:.3:.7;B4:1.2:.3:.6;D5:1.6:.3:.8;C6:2.1:.5:.9",
'Patterns':';'.join(f"{n}:0:4:.85" for n in ['A2','C3','E3','G3']),
'stabs':';'.join(chord(['C3','G3','C4','Eb4'] if a<1.4 else ['Ab2','Eb3','C4','Ab4'],a,l,v) for a,l,v in ((0,.2,.9),(.45,.15,.7),(.75,.2,.95),(1.5,.2,.9),(1.95,.15,.7),(2.25,.4,1))),
'kick':"C2:0:.3:1;C2:.5:.3:.8;C2:1:.3:1;C2:1.25:.2:.6;C2:1.5:.3:1",
'snare':"C4:0:.15:1;C4:.5:.15:.8;C4:.75:.1:.4;C4:1:.15:1;C4:1.5:.2:1",
'hat':"C4:0:.3:1;C4:.25:.1:.5;C4:.5:.3:.9;C4:.75:.1:.5;C4:1:.4:1",
'crash':"C4:0:2.5:1",
'toms':"C4:0:.2:.9;C4:.2:.2:.7;G3:.4:.2:.9;D3:.6:.2:.9;C3:.8:.2:1;G2:1:.3:1",
}
kit={"play":notes(';'.join([f"C2:{b*2+x}:.2:1" for b in(0,1) for x in(0,.75,1.25)]+[f"C3:{b*2+x}:.2:1" for b in(0,1) for x in(.5,1.5)]+[f"C4:{i*.25}:.05:{.9 if i%2==0 else .5}" for i in range(14)]+["C5:3.5:.4:.8"]))}
all_={}
def parse(f):
    cur=None
    for l in open(f):
        l=l.rstrip('\n')
        if not l: continue
        if l[0]=='@':
            i,n,k,a=l[1:].split('|'); cur={"format":"synth-sound/1","name":n,"about":a,"kind":k,"_play":P['Bass'] and P.get(k),"_id":i}; all_[i]=cur; continue
        if l[0]=='>':
            t=l.split()[1:]; d={"from":t[0],"to":t[1],"by":num(t[2])}
            if len(t)>3:d["through"]=t[3]
            cur.setdefault('links',[]).append(d); continue
        if '=' in l.split()[0]:
            k,v=l.split('=',1); cur['_'+k]=P.get(v,v); continue
        t=l.split(); sec=cur.setdefault(t[0],{})
        for x in t[1:]:
            k,v=x.split('=')
            sec[k]=[num(q) for q in v.split(',')] if t[0]=='seq' else num(v)
for f in sys.argv[1:]: parse(f)
LY={'drops':{"name":"Drops","voice":{"volume":-16,"notes":4},"osc1":{"wave":"sine","level":.8,"semis":24},"filter":{"type":"smooth_low","cutoff":6000},"amp":{"attack":.001,"decay":.12,"sustain":0,"release":.1},"menv":{"attack":.05,"decay":.1,"pitch":14},"tempo":{"bpm":70},"arp":{"mode":"together","length":"1/8","gate":.3,"chance":.22},"links":[{"from":"chance","to":"voice.tune","by":.2},{"from":"chance","to":"osc1.pan","by":.4}],"echo":{"mix":.4,"time":.47,"feedback":.5},"room":{"mix":.6,"time":7,"size":1}},
'bubbles':{"name":"Bubbles","voice":{"volume":-16,"notes":6},"osc1":{"wave":"sine","level":.8,"semis":24},"filter":{"type":"smooth_low","cutoff":2500},"amp":{"attack":.004,"decay":.1,"sustain":0,"release":.08},"menv":{"attack":.09,"decay":.1,"pitch":13},"arp":{"mode":"together","length":"1/16","gate":.5,"chance":.3},"links":[{"from":"chance","to":"voice.tune","by":.22},{"from":"chance","to":"osc1.pan","by":.45}],"room":{"mix":.4,"time":3,"size":.8,"dark":.6}}}
def clean(c): return {k:v for k,v in c.items() if k[0]!='_'}
def body(i,lo,hi):
    c=clean(all_[i]); c['zone']={**({"low":lo} if lo else {}),**({"high":hi} if hi<127 else {})}
    for k in('format','kind','about','play'): c.pop(k,None)
    return c
def dump(c,f):
    # sections on a line each, as the first sounds are written
    L=[]
    for k,v in c.items():
        if k in('play','links') : L.append(f'  "{k}": [\n'+',\n'.join('    '+json.dumps(x) for x in v)+'\n  ]')
        elif k=='layers': L.append('  "layers": ['+','.join('\n    {\n'+',\n'.join('      '+json.dumps(a)+': '+json.dumps(b) for a,b in x.items())+'\n    }' for x in v)+'\n  ]')
        else: L.append(f'  {json.dumps(k)}: {json.dumps(v)}')
    open(f,'w').write('{\n'+',\n'.join(L)+'\n}\n')
# volumes found by the leveller, kept beside this script
vol=json.load(open(S+'/vol.json')) if os.path.exists(S+'/vol.json') else {}
for i,c in all_.items():
    if '_kit' in c:
        base=body('tight_kick',0,47); base['voice']=dict(base['voice'])
        parts=[body('snap_snare',48,59),body('closed_hat',60,71),body('open_hat',72,127)]
        # each part keeps its own pitch on the key it sits on
        for p,t in zip(parts,(12,0,-12)): p['voice']={**p['voice'],'tune':t}
        for p,n in zip([base]+parts,('tight_kick','snap_snare','closed_hat','open_hat')): p['voice']={**p['voice'],'volume':vol.get(n,-6)-(3 if n=='tight_kick' else 5 if n=='snap_snare' else 9)}
        c={"format":c['format'],"name":c['name'],"about":c['about'],"kind":c['kind'],**{k:v for k,v in base.items() if k!='name'},"layers":parts,"play":kit['play']}
    else:
        pl=notes(c['_play']); ly=c.get('_layer'); c=clean(c)
        v=c.pop('voice',{}); c2={}
        for k in('format','name','about','kind'): c2[k]=c.pop(k)
        c2['voice']={'volume':vol.get(i,-6),**v}; l=c.pop('links',None); c2.update(c)
        if l: c2['links']=l
        if ly: c2['layers']=[LY[ly]]
        c2['play']=pl; c=c2
    dump(c,out+i+'.synth.json')
print(len(all_))
json.dump(list(all_),open(S+'/ids.json','w'))
