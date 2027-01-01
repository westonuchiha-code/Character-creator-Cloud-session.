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
def bit(name,vol,ar,**k):
    d={"name":name,"voice":{"volume":vol,"notes":4},"osc1":{"wave":"sine","level":.8}}; d.update(k)
    d["tempo"]=ar.pop("tempo"); d["arp"]=ar; return d
R=lambda bpm,ln,ch,g=.4:{"tempo":{"bpm":bpm},"mode":"together","length":ln,"gate":g,"chance":ch}
CH=lambda by,pan=.4,p="osc1.pan":[{"from":"chance","to":"voice.tune","by":by},{"from":"chance","to":p,"by":pan}]
A=lambda a,d:{"attack":a,"decay":d,"sustain":0,"release":d}
LY['twinkle']=bit('Twinkle',-11,R(90,'1/16',.35),osc1={"wave":"sine","level":.8,"semis":24},amp=A(.002,.35),links=CH(.15),echo={"mix":.35,"time":.29,"feedback":.5},room={"mix":.5,"time":4,"shimmer":.3})
LY['third_up']={"name":"Above","voice":{"volume":-7,"notes":6,"tune":4},"osc1":{"wave":"saw","level":.6},"filter":{"cutoff":2600},"amp":{"attack":.005,"decay":.25,"sustain":.7,"release":.35},"tempo":{"bpm":160},"arp":{"mode":"together","length":"1/16","gate":1},"seq":{"touch":[.9,.7,.7,1,0,.8,1,1,1,1,0,0,0,0,0,0],"shift":[0,0,0,3,0,3,8,8,8,8],"tie":[0,0,0,0,0,0,1,1,1]}}
LY['horns']=bit('Horns',-6,R(50,'1/4',.28,.35),osc1={"wave":"pulse","level":.5,"width":.3,"semis":16},osc2={"wave":"pulse","level":.4,"width":.3,"semis":20},filter={"type":"smooth_low","cutoff":2200},amp={"attack":.02,"decay":.1,"sustain":.9,"release":.08},links=CH(.08,.7),room={"mix":.6,"time":2.4})
LY['lavabubbles']=bit('Thick bubbles',-3,R(80,'1/16',.22,.7),osc1={"wave":"sine","level":.9,"semis":17},filter={"cutoff":900},amp=A(.012,.13),menv={"attack":.12,"decay":.1,"pitch":11},links=CH(.3))
LY['faraway']=bit('Far systems',-5,R(60,'1/8',.3),osc1={"wave":"sine","level":.8,"semis":36},amp=A(.003,.07),links=CH(.12,.8),echo={"mix":.4,"time":.4,"feedback":.55},room={"mix":.6,"time":4})
LY['smallbell']=bit('Small bell',-11,R(40,'1/4',.25,1),osc1={"level":0},fm={"level":.8},op1={"level":1,"ratio":4,"decay":2.5,"sustain":0,"release":2},op2={"level":.3,"ratio":7,"fine":.1,"decay":.8,"sustain":0},amp={"attack":.001,"decay":4,"sustain":0,"release":2.5},links=CH(.05,.6,"fm.pan"),room={"mix":.7,"time":7,"size":1})
LY['creaks']=bit('Wood',2,R(50,'1/8',.3,1.4),osc1={"wave":"pulse","level":.9,"width":.12,"semis":-14},filter={"type":"smooth_band","cutoff":950,"resonance":.35,"keys":0},amp={"attack":.08,"decay":.5,"sustain":.3,"release":.15},lfo1={"shape":"wander","rate":4,"pitch":7,"level":.6},links=CH(.25,.8),room={"mix":.4,"time":2})
LY['snaps']=bit('Snaps',3,R(140,'1/32',.24,.5),osc1={"level":0},mix={"noise":1,"colour":.9},filter={"type":"smooth_band","cutoff":2400,"resonance":.3,"keys":0},amp=A(.001,.022),links=[{"from":"chance","to":"filter.cutoff","by":.2},{"from":"chance","to":"voice.volume","by":.2}],room={"mix":.12,"time":.4})

def late(name,vol,by,**k):
    d={"name":name,"voice":{"volume":vol,"notes":6,"delay":by}}; d.update(k); return d
LY['sonar_far']=late('Far answer',4,1.4,osc1={"wave":"sine","level":.7,"cents":-14},filter={"type":"smooth_low","cutoff":1400},amp={"attack":.02,"decay":1.6,"sustain":0,"release":1.4},room={"mix":.8,"time":7,"size":1})
LY['late_thunder']=late('Thunder',4,.8,osc1={"wave":"sine","level":.5},mix={"noise":1,"colour":.3},filter={"type":"smooth_low","cutoff":260,"envelope":2.4,"keys":0},fenv={"attack":.05,"decay":1.2,"sustain":0,"release":1.5},lfo1={"shape":"wander","rate":7,"level":.7,"filter":.8},amp={"attack":.03,"decay":2.6,"sustain":0,"release":2.6},room={"mix":.4,"time":5,"size":1})
LY['answer_up']=late('Answer',-6,.17,osc1={"wave":"saw","level":.45},osc2={"wave":"pulse","level":.35,"width":.35,"semis":12},filter={"type":"smooth_low","cutoff":4200},amp={"attack":.003,"hold":.2,"decay":.6,"sustain":.2,"release":.5},room={"mix":.3,"time":2})
LY['answer_up']['voice']['tune']=5
LY['late_choir']=late('Choir',-7,.9,osc1={"wave":"saw","level":.5},filter={"type":"smooth_band","cutoff":700,"resonance":.55,"keys":0},filter2={"type":"smooth_band","route":"beside","cutoff":1200,"resonance":.6,"keys":0},amp={"attack":.8,"decay":1,"sustain":.9,"release":1.6},room={"mix":.5,"time":5})
LY['late_choir']['voice'].update(unison=4,detune=14,spread=.8,notes=8)
LY['fifth_joins']=late('Above',-9,.45,osc1={"wave":"triangle","level":.6,"semis":7},filter={"type":"smooth_low","cutoff":3000},amp={"attack":.25,"decay":.3,"sustain":.9,"release":.2},echo={"mix":.25,"sync":"1/8d","feedback":.35})
LY['shadow_keys']=late('Shadow',-9,.22,osc1={"wave":"triangle","level":.5,"semis":12},filter={"type":"smooth_low","cutoff":1600},amp={"attack":.03,"decay":1.1,"sustain":0,"release":.4},room={"mix":.5,"time":3})
LY['shadow_keys']['voice']['notes']=10
LY['second_string']=late('Second string',0,.085,osc1={"wave":"saw","level":.5,"semis":12,"cents":6},filter={"type":"smooth_low","cutoff":1100,"envelope":2.6},fenv={"attack":.001,"decay":.1,"sustain":0},amp={"attack":.001,"decay":.35,"sustain":0,"release":.25})
LY['far_bell']=late('Across town',3,.8,osc1={"level":0},fm={"level":.8,"semis":-5},op1={"level":1,"decay":3,"sustain":0,"release":2.4},op2={"level":.4,"ratio":3,"fine":.4,"decay":1.5,"sustain":0},filter={"type":"smooth_low","cutoff":1500},amp={"attack":.01,"decay":4,"sustain":0,"release":2.6},room={"mix":.8,"time":6,"size":1})
LY['swell_behind']=late('Swell',-2,.3,osc1={"wave":"saw","level":.6},filter={"cutoff":400,"envelope":3.4},fenv={"attack":1.3,"rise":.7,"decay":.3,"sustain":.8},amp={"attack":1.2,"rise":.6,"decay":.3,"sustain":1,"release":.25},room={"mix":.25,"time":1.8})
LY['swell_behind']['voice'].update(unison=3,detune=14)
LY['late_breath']=late('Breath',-5,.6,osc1={"level":0},mix={"noise":1,"colour":.8},filter={"type":"smooth_band","cutoff":800,"resonance":.6,"keys":0},filter2={"type":"smooth_band","route":"beside","cutoff":1300,"resonance":.6,"keys":0},amp={"attack":.2,"decay":.6,"sustain":.3,"release":.6},room={"mix":.5,"time":4})
LY['follower']=late('Follower',-3,.14,osc1={"wave":"pulse","level":.5,"width":.25,"semis":7,"pan":.5},filter={"type":"smooth_low","cutoff":1500},amp={"attack":.002,"decay":.2,"sustain":0,"release":.12},tempo={"bpm":108},arp={"mode":"up","length":"1/8","octaves":2,"gate":.4},room={"mix":.35,"time":2})
LY['late_clap']=late('Late hands',-3,.018,osc1={"level":0},mix={"noise":1,"colour":.7},filter={"type":"smooth_band","cutoff":1700,"resonance":.4,"keys":0},amp=A(.001,.08),links=[{"from":"chance","to":"voice.delay","by":.002}],dirt={"drive":12,"tone":8000})
LY['second_stick']=late('Second stick',-1,.045,osc1={"wave":"sine","level":.8,"semis":1},mix={"noise":.1,"colour":.6},menv={"attack":.001,"decay":.07,"pitch":6},amp=A(.001,.25))
LY['cavedrops']={**LY['drops'],'voice':{'volume':-5,'notes':4}}
LY['pipeticks']={**LY['snaps'],'voice':{'volume':-9,'notes':4}}
LY['brook']={**LY['bubbles'],'voice':{'volume':6,'notes':6}}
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
import subprocess
_old=set(subprocess.run(['git','ls-files','sounds'],capture_output=True,text=True).stdout.split())
_names={json.load(open(f))['name'].lower() for f in _old if f.endswith('.synth.json')}
_bad=[i for i,c in all_.items() if 'sounds/'+i+'.synth.json' in _old or c['name'].lower() in _names]
if _bad: sys.exit('TAKEN: '+', '.join(_bad))
for i,c in all_.items():
    if '_kit' in c:
        base=body('tight_kick',0,47); base['voice']=dict(base['voice'])
        parts=[body('snap_snare',48,59),body('closed_hat',60,71),body('open_hat',72,127)]
        # each part keeps its own pitch on the key it sits on
        for p,t in zip(parts,(12,0,-12)): p['voice']={**p['voice'],'tune':t}
        for p,n in zip([base]+parts,('tight_kick','snap_snare','closed_hat','open_hat')): p['voice']={**p['voice'],'volume':vol.get(n,-6)-(3 if n=='tight_kick' else 5 if n=='snap_snare' else 9)}
        c={"format":c['format'],"name":c['name'],"about":c['about'],"kind":c['kind'],**{k:v for k,v in base.items() if k!='name'},"layers":parts,"play":kit['play']}
    elif '_kitof' in c:
        ps=c['_kitof'].split(','); cuts=[0]+[48+12*n if len(ps)>2 else 72 for n in range(len(ps)-1)]+[128]
        parts=[body(n,cuts[k],cuts[k+1]-1) for k,n in enumerate(ps)]
        for k,(p,n) in enumerate(zip(parts,ps)):
            p['voice']={**p['voice'],'volume':round(vol.get(n,-6)-(3,5,9)[k if len(ps)>2 else 0],1)}
            if len(ps)>2 and k==1: p['voice']['tune']=12
        c={"format":c['format'],"name":c['name'],"about":c['about'],"kind":c['kind'],**{k:v for k,v in parts[0].items() if k!='name'},"layers":parts[1:],"play":notes(c['_play'])}
    else:
        if c['kind'] in('Lead','Winds','Strings','Brass','Voices','Pad'):
            c.setdefault('links',[]).insert(0,{"from":"finger","to":"blow.push","by":.35})
            if 'pitch' in c.get('lfo1',{}) and c['kind'] in('Lead','Winds','Strings'): c['links'].insert(1,{"from":"finger","to":"lfo1.pitch","by":.015})
        pl=notes(c['_play']); ly=c.get('_layer'); c=clean(c)
        v=c.pop('voice',{}); c2={}
        for k in('format','name','about','kind'): c2[k]=c.pop(k)
        c2['voice']={'volume':vol.get(i,-6),**v}; l=c.pop('links',None); c2.update(c)
        if l: c2['links']=l
        if ly: c2['layers']=[LY[ly]]
        c2['play']=pl; c=c2
    dump(c,out+i+'.synth.json')
print(len(all_))
json.dump(list(all_),open(S+'/ids9.json','w'))
