import json,os,subprocess,sys
S=os.path.dirname(os.path.abspath(__file__)); sys.argv=[sys.argv[0]]
src=open(S+'/build9.py').read(); src=src[src.index('def num('):src.index('kit={')]; exec(src)
P['kick']=P['kick']
vol=json.load(open(S+'/vol11.json')) if os.path.exists(S+'/vol11.json') else {}
git=set(x.split('/')[-1].split('.')[0] for x in subprocess.check_output(['git','ls-files','sounds'],text=True).split())
old={x['name'].lower() for x in json.loads(subprocess.check_output(['git','show','HEAD:./sounds/sounds.json'],text=True))}
all_=[];cur=None
for l in open(S+'/rows11.txt'):
    l=l.strip()
    if not l: continue
    if l[0]=='@':
        i,n,k,a=l[1:].split('|')
        if i in git or n.lower() in old or any(i==x[0] or n==x[1]['name'] for x in all_): sys.exit('TAKEN '+i+' '+n)
        cur={"format":"synth-sound/1","name":n,"about":a,"kind":k,"voice":{"volume":vol.get(i,-6),"notes":16},"links":[]}; all_.append((i,cur,[None])); continue
    if l[0]=='>':
        t=l.split()[1:]; cur['links'].append({"from":t[0],"to":t[1],"by":num(t[2])}); continue
    if l.startswith('play='): all_[-1][2][0]=l[5:]; continue
    t=l.split()
    for x in t[1:]:
        k,v=x.split('='); cur.setdefault(t[0],{})[k]=[num(q) for q in v.split(',')] if ',' in v else num(v)
def dump(j):
    o=[]
    for k,v in j.items():
        t='[\n'+',\n'.join('    '+json.dumps(x) for x in v)+'\n  ]' if k in('links','play') else json.dumps(v)
        o.append(f'  "{k}": {t}')
    return '{\n'+',\n'.join(o)+'\n}\n'
PAD=json.load(open(S+'/pad11.json')) if os.path.exists(S+'/pad11.json') else {}
for i,j,pl in all_:
    x,y=PAD.get(i,[['filter.cutoff',.25],['room.mix' if 'room' in j else 'filter.resonance',.35]])
    l=j.pop('links')+[{"from":"padx","to":x[0],"by":x[1]},{"from":"pady","to":y[0],"by":y[1]}]
    j['links']=l
    t=pl[0] or j['kind']; j['play']=notes(P.get(t,t))
    open(f'sounds/{i}.synth.json','w').write(dump(j))
ids=[x[0] for x in all_]; json.dump(ids,open(S+'/ids11.json','w')); json.dump(ids,open(S+'/ids9.json','w')); print(len(ids))
